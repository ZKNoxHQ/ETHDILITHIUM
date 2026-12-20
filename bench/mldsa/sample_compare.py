"""Check packed SampleInBall output and adjacent guards against scalar SHAKE256."""
from hashlib import shake_256
from pathlib import Path
from random import Random
from shutil import copytree
from subprocess import run
from tempfile import TemporaryDirectory

from eth_abi import decode, encode
from eth_utils import keccak
import pyrevm

HARNESS = """// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;
import {_sampleChallengeInPlace65, _prepareChallenge65} from "./src/ZKNOX_dilithium65.sol";

contract Check {
    function draws(bytes memory m) external view {
        uint256 slot;
        assembly ("memory-safe") {
            slot := mload(0x40)
            for { let j := slot } lt(j, add(slot,4096)) { j := add(j,32) } { mstore(j,not(0)) }
            mstore(0x40,add(slot,4096))
        }
        uint256 n = _prepareChallenge65(slot,m,address(12345));
        assembly ("memory-safe") { return(add(slot,2048),n) }
    }
    function eval(bytes memory m, uint256 t) external view returns (uint256[] memory c) {
        require(t==49 && m.length==48);
        uint256[][] memory z;
        assembly ("memory-safe") {
            z := mload(0x40)
            for { let k := z } lt(k, add(z,0x60c0)) { k := add(k,32) } { mstore(k, not(0)) }
            mstore(0x40, add(z,0x60c0))
        }
        bytes32[2] memory guard;
        guard[0] = keccak256(m);
        guard[1] = ~guard[0];
        c = _sampleChallengeInPlace65(z, m, address(12345));
        assert(c.length == 64 && guard[0] == keccak256(m) && guard[1] == ~guard[0]);
    }
}
"""


def address(n):
    return '0x' + format(n, '040x')


def sample(message, weight):
    return from_stream(shake_256(message).digest(272), weight)


def from_stream(stream, weight):
    signs = int.from_bytes(stream[:8], 'little')
    a = [0] * 256
    pos = 8
    for i in range(256 - weight, 256):
        while stream[pos] > i:
            pos += 1
        j = stream[pos]
        pos += 1
        a[i] = a[j]
        a[j] = 8380416 if signs & 1 else 1
        signs >>= 1
    return a


with TemporaryDirectory() as work:
    for folder in ['src', 'lib']:
        copytree(folder, Path(work) / folder)
    (Path(work) / 'Check.sol').write_text(HARNESS)
    run(['solc', '--via-ir', '--optimize', '--optimize-runs', '1000000',
         '--evm-version', 'osaka', '--bin-runtime', '-o', 'out',
         'InterfaceVerifier/=lib/InterfaceVerifier/src/', 'forge-std/=lib/forge-std/src/',
         'sstore2/=lib/sstore2/contracts/', 'Check.sol'], cwd=work, check=True)
    code = bytes.fromhex((Path(work) / 'out/Check.bin-runtime').read_text())

evm = pyrevm.EVM(spec_id='CANCUN')
helper = bytes.fromhex(Path('test/f1600_170.hex').read_text())
evm.insert_account_info(address(12345), pyrevm.AccountInfo(code=helper))
evm.insert_account_info(address(12346), pyrevm.AccountInfo(code=code))
# Execute the exact Verity draw block separately, returning all 256
# coefficients before the shared lifts and forward transform.
draw = bytes.fromhex(Path("verity/generated/draw.hex").read_text())
import re
fused = Path("src/ZKNOX_fused65.sol").read_text()
assert draw in bytes.fromhex(re.search(r'FUSED65_CODE\s*=\s*hex"([0-9a-f]+)"', fused)[1])
evm.insert_account_info(address(12348), pyrevm.AccountInfo(code=draw + bytes.fromhex("6108006020f3")))
rng = Random(65100)
selector = keccak(text='eval(bytes,uint256)')[:4]


def eval_sampler(message, weight, *, refill=False):
    call = selector + encode(['bytes', 'uint256'], [message, weight])
    out = evm.message_call(address(12347), address(12346), call, gas=5000000)
    payload = keccak(text='draws(bytes)')[:4] + encode(['bytes'], [message])
    packed = evm.message_call(address(12347), address(12346), payload, gas=5000000)
    if refill:
        assert len(packed) == 2048
        raw = packed
    else:
        assert len(packed) == 128
        raw = evm.message_call(address(12347), address(12348), packed, gas=5000000)
    assert raw == out[64:]
    words = decode(['uint256[]'], out)[0]
    lanes = [(words[i // 4] >> (64 * (i % 4))) & ((1 << 64) - 1) for i in range(256)]
    return lanes


for k in range(4096):
    weight = 49
    message = rng.randbytes(48)
    assert eval_sampler(message, weight) == sample(message, weight), (k, weight)
print('OK: 4096 SampleInBall outputs compared with scalar SHAKE256, weight 49 and guard words verified')

# Drive the in-place rejection loop with long runs at every bounded
# position. At 79 rejections, the last draw uses the last available byte.
# Return the selected 136-byte stream using CODECOPY and RETURN.
prefix = bytes.fromhex("6088600a5f3960885ff3")
for index in range(48):
    draws = bytes(rng.randrange(i+1) for i in range(207, 256))
    for count in (1, 8, 9, 24, 32, 55, 79):
        rejected = bytes([208 + index]) * count
        stream = (rng.randbytes(8) + draws[:index] + rejected + draws[index:]).ljust(136, b"\xff")
        evm.insert_account_info(address(12345), pyrevm.AccountInfo(code=prefix + stream))
        assert eval_sampler(bytes(48), 49) == from_stream(stream, 49), (index, count)
print('OK: 336 rejection runs up to 79 bytes across all 48 bounded positions')
for j in range(256):
    stream = rng.randbytes(8) + bytes(min(j,i) for i in range(207,256)) + bytes(79)
    evm.insert_account_info(address(12345), pyrevm.AccountInfo(code=prefix + stream))
    assert eval_sampler(bytes(48), 49) == from_stream(stream, 49), j
print('OK: 256 forced collisions and self-copies, including all final indices')

# Force a refill. The fixture returns a programmed first SHAKE block
# and an all-zero state for every 800-byte permutation call.
refill_prefix = bytes.fromhex("6103203614601257608860185f3960885ff35b6103205ff3")
assert len(refill_prefix) == 24
for count in range(80, 129):
    stream = rng.randbytes(8) + bytes([255]) * count + rng.randbytes(128-count)
    evm.insert_account_info(address(12345), pyrevm.AccountInfo(code=refill_prefix + stream))
    assert eval_sampler(bytes(48), 49, refill=True) == from_stream(stream + bytes(136), 49), count
print('OK: 49 forced SHAKE refills with raw 2048-byte results')

# Check the actual spread constants for all 256 values of each byte.
# Sign words combine the three terms with OR, so disjoint projected
# outputs prove the identity also for all 2^24 combinations.
import re

sampler = Path("src/ZKNOX_dilithium65.sol").read_text().split("function _prepareChallenge65")[1]
packed = re.sub(r"\s+", "", sampler)
parts = packed.split("letsigns:=and(")[1:]
assert len(parts) == 2
for batch, part in enumerate(parts):
    part = part.split("samples:=xor(")[0]
    factors = re.findall(r"mul\(byte\(([0-5]),signWord\),(0x[0-9a-f]+)\)", part)
    assert [int(n) for n, _ in factors] == [3*batch+i for i in range(3)]
    mask = int(re.search(r",(0x[0-9a-f]+)\)$", part)[1], 16)
    for lane, (_, mult) in enumerate(factors):
        for b in range(256):
            expected = sum(((b >> j) & 1) << (251 - 64*lane - 8*j) for j in range(8))
            assert ((b * int(mult, 16)) & mask) == expected

# Every passing byte has zero borrow, so the rightmost failing byte
# is detected exactly. The last eight bounds are 255 and always pass.
limits = re.findall(r"filterDraws\(pos,(0x[0-9a-f]+)\)", packed)
assert len(limits) == 2
# The Verity loop emits two identical attempts with independent early exits.
# Require the complete body twice, including the cursor update between tests.
test = "and(window,sub(bounds,window))"
attempt = ("{letrejected:=and(0x" + "80"*32 + "," + test + ")"
           "ifiszero(rejected){leave}mstore(cursor,window)"
           "letmask:=xor(rejected,sub(rejected,1))cursor:=add(1,cursor)"
           "window:=xor(window,and(xor(window,mload(cursor)),mask))}")
assert packed.count(test) == 2
assert packed.count("for{}1{}{" + attempt*2 + "}") == 1
# The final sign moves from bit 200 to bit 59 (byte 24, bit 3).
shift, mask = re.search(r"or\(signs,and\(shr\((\d+),signWord\),(0x[0-9a-f]+)\)\)", packed).groups()
for b in range(256):
    assert (((b << 200) >> int(shift)) & int(mask, 16)) == ((b & 1) << 59)
for batch, limit in enumerate(limits):
    values = int(limit, 16).to_bytes(32, "big")
    for lane, bound in enumerate(values):
        assert bound == (207 + 24*batch + lane if lane < 24 else 255)
        for b in range(256):
            rejected = b & (bound - b) & 128
            assert bool(rejected) == (b > bound) == (b + (255 - bound) >= 256)
print("OK: 1536 sign-byte projections and 16384 rejection/zero-borrow cases")
