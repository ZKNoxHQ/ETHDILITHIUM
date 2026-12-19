"""Differential checks of both SampleInBall variants, including forced refills."""
from hashlib import shake_256
from pathlib import Path
from random import Random
from subprocess import run
from tempfile import TemporaryDirectory
import re

from eth_abi import encode
from eth_utils import keccak
import pyrevm

HARNESS = """// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;
import {_sampleChallengeInPlace44, _sampleChallengeInPlace87} from "./src/ZKNOX_sample4487.sol";

contract Check {
    function eval(bytes memory m, address helper) external view returns (uint256[] memory c) {
        require(m.length == 32 || m.length == 64);
        uint256 span = m.length == 32 ? 0x4880 : 0x78e0;
        uint256[][] memory z;
        bytes32 original = keccak256(m);
        assembly ("memory-safe") {
            z := mload(0x40)
            let first := add(z,span)
            let last := add(first,2080)
            mstore(0x40,add(last,32))
            // Poison the challenge and guard one word on either side.
            for { let j := sub(first,32) } iszero(gt(j,last)) { j := add(j,32) } {
                mstore(j,not(0))
            }
        }
        c = m.length == 32 ? _sampleChallengeInPlace44(z,m,helper) : _sampleChallengeInPlace87(z,m,helper);
        assert(c.length == 64 && original == keccak256(m));
        assembly ("memory-safe") {
            if iszero(eq(c,add(z,span))) { revert(0,0) }
            if not(and(mload(sub(c,32)),mload(add(c,2080)))) { revert(0,0) }
        }
    }
}

// Byte 0 of the seed chooses the number of initial 0xff candidates, byte 1
// forces a second all-0xff block. The third block always contains zeroes.
// The first raw permutation also returns the seed parameters in lane 24.
contract Synthetic {
    fallback() external {
        assembly ("memory-safe") {
            let p := mload(0x40)
            if iszero(eq(calldatasize(),800)) {
                let n := byte(0,calldataload(0))
                for { let j := 0 } lt(j,136) { j := add(j,32) } { mstore(add(p,j),not(0)) }
                for { let j := add(8,n) } lt(j,136) { j := add(j,1) } { mstore8(add(p,j),j) }
                return(p,136)
            }
            // Only the second and third raw permutations are used for
            // additional blocks. The first is replayed by the sponge.
            let index := calldataload(768)
            let flag := and(shr(8,calldataload(0)),1)
            calldatacopy(p,800,800)
            switch index
            case 0 { mstore(add(p,768),add(1,flag)) }
            case 1 { }
            case 2 {
                for { let j := 0 } lt(j,544) { j := add(j,32) } {
                    mstore(add(p,j),0xffffffffffffffff)
                }
                mstore(add(p,768),3)
            }
            case 3 { }
            default { revert(0,0) }
            return(p,800)
        }
    }
}
"""


def address(n):
    return '0x' + format(n, '040x')


def sample(stream, weight):
    signs = int.from_bytes(stream[:8], 'little')
    a = [0] * 256
    candidates = iter(stream[8:])
    for i in range(256 - weight, 256):
        j = next(candidates)
        while j > i:
            j = next(candidates)
        a[i] = a[j]
        a[j] = 8380416 if signs & 1 else 1
        signs >>= 1
    return b''.join(x.to_bytes(8, 'big') for i in range(0, 256, 4) for x in reversed(a[i:i+4]))


def verify_constants():
    # The low nibble of the last byte ends the 20-lane batch.
    packed = re.sub(r"\s+", "", Path("src/ZKNOX_sample4487.sol").read_text())
    part = packed.split("letsigns:=and(")[1].split("bits:=shr(20,bits)")[0]
    factors = re.findall(r"mul\(byte\((\d+),bits\),(0x[0-9a-f]+)\)", part)
    assert [n for n, _ in factors] == ["31", "30", "29"]
    mask = int(re.search(r",(0x[0-9a-f]+)\)$", part)[1], 16)
    for lane, (_, mult) in enumerate(factors):
        for b in range(256):
            expected = sum(((b >> j) & 1) << (253 - 64*lane - 8*j) for j in range((8, 8, 4)[lane]))
            assert ((b * int(mult, 16)) & mask) == expected

    # Earlier lanes may receive a carry from their neighbours. Every byte
    # to the right of the rightmost failure passes and propagates no carry.
    start = int(re.search(r"letcarry:=sub\((0x[0-9a-f]+)", packed)[1], 16)
    step = int(re.search(r"letstep:=(0x[0-9a-f]+)", packed)[1], 16)
    assert "not(add(samples,carry))" in packed
    for batch in range(3):
        values = (start - batch*step).to_bytes(32, "big")
        assert values[20:] == bytes(12)
        for lane, addend in enumerate(values[:20]):
            bound = 196 + 20*batch + lane
            assert addend == 255-bound
            for b in range(256):
                rejected = b & ~(b + addend) & 128
                assert bool(rejected) == (b > bound) == (b + addend >= 256)
    print("OK: 768 sign-byte projections and 15360 rejection/zero-carry cases")


verify_constants()
evm = pyrevm.EVM(spec_id='CANCUN')
with TemporaryDirectory() as work:
    run(['solc', '--via-ir', '--optimize', '--optimize-runs', '1000000',
         '--evm-version', 'osaka', '--bin-runtime', '-o', work, '--base-path', '.', '-'],
        input=HARNESS, text=True, check=True)
    for name, addr in [('Check', 12346), ('Synthetic', 12348)]:
        code = bytes.fromhex((Path(work) / (name + '.bin-runtime')).read_text())
        evm.insert_account_info(address(addr), pyrevm.AccountInfo(code=code))
helper = bytes.fromhex(Path('test/f1600_170.hex').read_text())
evm.insert_account_info(address(12345), pyrevm.AccountInfo(code=helper))
rng = Random(448716)
selector = keccak(text='eval(bytes,address)')[:4]


def compare(message, helper_addr, stream, weight):
    call = selector + encode(['bytes', 'address'], [message, address(helper_addr)])
    out = evm.message_call(address(12347), address(12346), call, gas=5000000)
    assert len(out) == 2112 and out[64:] == sample(stream, weight), (message.hex(), weight)


for size, weight in [(32, 39), (64, 60)]:
    for _ in range(4096):
        message = rng.randbytes(size)
        compare(message, 12345, shake_256(message).digest(272), weight)
    for n in range(129):
        for flag in (0, 1):
            seed = bytes((n, flag)) + bytes(size-2)
            stream = b'\xff'*(8+n) + bytes(range(8+n, 136)) + b'\xff'*(136*flag) + bytes(136)
            compare(seed, 12348, stream, weight)
    print(f'OK: weight {weight}, 4096 SHAKE256 comparisons, 258 synthetic streams, guard words checked')
