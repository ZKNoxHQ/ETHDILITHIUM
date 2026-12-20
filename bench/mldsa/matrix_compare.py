"""Cross-check the three matrix kernels against the original Solidity.

Run from the repository root. Optionally pass the path to a reference tree
as a positional argument. The default uses the retained Solidity kernels.
The reference returns all 64 phase words. Check both the recovered coefficients
and the complete row using independent scalar hint oracles for all levels.
Pass --wide original to compare each packed result and its execution
gas directly against a second tree using 4096-byte matrix input slots.
"""

from argparse import ArgumentParser
from pathlib import Path
from random import Random
import re
from shutil import copytree
from subprocess import run
from tempfile import TemporaryDirectory

from eth_utils import keccak
import pyrevm


Q = 8380417
POLY_BYTES = 32 + 1024
OUT_BYTES = 64 * 32
# Number of z polynomials. c and t1 occupy one more slot on each side.
COLUMNS = {44: 4, 65: 5, 87: 7}

HARNESS = """// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;
import {_matvecRowDotCalldataSUFFIX} from "./src/ZKNOX_dilithiumSUFFIX_core_dot.sol";
import {_tablesDot, nttInvPhaseTailTb} from "./src/ZKNOX_NTT_dilithium_dot.sol";

contract RowReference {
    function eval(bytes calldata raw) external pure returns (bytes memory) {
        require(raw.length == INPUT_BYTES);
        uint256 a;
        uint256 t;
        uint256 z;
        assembly ("memory-safe") {
            z := mload(0x40)
            mstore(0x40, add(z, SPLIT_BYTES))
            calldatacopy(z, raw.offset, SPLIT_BYTES)
            // Skip the length word of A[row][0] and of t1[row].
            a := add(add(raw.offset, SPLIT_BYTES), 32)
            t := add(a, A_BYTES)
        }
        (, uint256 ti) = _tablesDot();
        uint256[] memory output = new uint256[](64);
        _matvecRowDotCalldataSUFFIX(a, z, t, output, ti + 256);
        nttInvPhaseTailTb(output, ti);
        assembly ("memory-safe") { return(add(output, 32), 2048) }
    }
}
"""


def reference(source, level):
    cols = COLUMNS[level]
    harness = (
        HARNESS.replace("SUFFIX", "" if level == 44 else str(level))
        .replace("SPLIT_BYTES", str((cols + 1) * 4096))
        .replace("INPUT_BYTES", str((cols + 1) * (4096 + POLY_BYTES)))
        .replace("A_BYTES", str(cols * POLY_BYTES))
    )
    with TemporaryDirectory() as work:
        path = Path(work)
        for directory in ("src", "lib"):
            copytree(source / directory, path / directory)
        (path / "RowReference.sol").write_text(harness)
        run(
            [
                "solc",
                "--via-ir",
                "--optimize",
                "--optimize-runs",
                "1000000",
                "--evm-version",
                "osaka",
                "--bin-runtime",
                "-o",
                "out",
                "InterfaceVerifier/=lib/InterfaceVerifier/src/",
                "forge-std/=lib/forge-std/src/",
                "sstore2/=lib/sstore2/contracts/",
                "RowReference.sol",
            ],
            cwd=path,
            check=True,
        )
        return bytes.fromhex((path / "out/RowReference.bin-runtime").read_text())


def generated(level, root=Path(".")):
    source = (root / f"src/ZKNOX_matrix{level}.sol").read_text()
    match = re.search(
        rf'bytes\s+constant\s+MATRIX{level}_CODE\s*=\s*((?:hex"[0-9a-fA-F]+"\s*)+);', source
    )
    assert match, f"MATRIX{level}_CODE missing"
    bytecode = bytes.fromhex("".join(re.findall(r'hex"([0-9a-fA-F]+)"', match.group(1))))
    assert 0 < len(bytecode) <= 24576
    return bytecode


def inputs(slots, mode, index, rng):
    # For each mode use zero, saturation and 1024 independently drawn rows.
    def arbitrary(n):
        return bytes([255 * index]) * n if index < 2 else rng.randbytes(n)

    def field():
        return (Q - 1) * index if index < 2 else rng.randrange(Q)

    if mode == "unrestricted":
        split = arbitrary(slots * 4096)
    else:
        split = b"".join(
            (field() | (field() << 64)).to_bytes(32, "big") for _ in range(slots * 128)
        )
    key = bytearray()
    for _ in range(slots):
        # Unrestricted inputs also test that length words are ignored here.
        key += arbitrary(32) if mode == "unrestricted" else (32).to_bytes(32, "big")
        if mode == "canonical":
            key += b"".join(field().to_bytes(4, "big") for _ in range(256))
        else:
            key += arbitrary(1024)
    return split + key


def extreme(slots, high_odd):
    # Saturate one parity for all A.z terms and the opposite one for c.t1.
    # This maximizes the absolute difference. In level 87 the difference is
    # only just below the additive bias q * 2^26.
    split = ((Q - 1) * (1 + (1 << 64))).to_bytes(32, "big") * (slots * 128)

    def poly(odd):
        # The low 32 bits of each pair of fields are the even coefficient.
        block = ((Q - 1) << (32 * int(odd))).to_bytes(8, "big")
        return (32).to_bytes(32, "big") + block * 128

    return split + poly(high_odd) * (slots - 1) + poly(not high_odd)


def address(n):
    return "0x" + format(n, "040x")


def phase_code(level, code, *, unbias=True):
    # Attach RETURN(24, 2048) to the exact prefix preceding hint processing.
    text = Path(f"src/ZKNOX_matrix{level}.sol").read_text()
    end = int(re.search(rf"MATRIX{level}_PHASE_END\s*=\s*(\d+)", text)[1])
    prefix = bytearray(code[:end])
    if unbias:
        # Only the test probe converts the biased words back to the
        # pre-bias representation of the retained Solidity oracle.
        bias = ((1 << 64) - (1 << 33)) * sum(1 << (64*i) for i in range(4))
        prefix.extend(b"\x7f" + ((-bias) % 2**256).to_bytes(32, "big"))
        for i in range(64):
            addr = b"\x61" + (24 + i*32).to_bytes(2, "big")
            prefix.extend(addr + b"\x51\x81\x01" + addr + b"\x52")
    return bytes(prefix) + bytes.fromhex("6108006018f3")


def check_bias44():
    """Cover both endpoints of the phase-error interval for every residue."""
    # model_ntt_dot.py §6 bounds the phase error by 2**30. Allow one
    # more unit for the carry from adding the bias to an adjacent lane.
    # A shift and one multiplication give floor((phase / 2**64) * 88)
    # after discarding the low 32 bits. Check the actual truncated rule.
    unit = 1 << 64
    bias = unit - (1 << 33)
    error = 1 << 30
    gamma = (Q - 1) // 88
    for r in range(Q):
        high = ((r + gamma - 1) // (2 * gamma)) % 44
        low = r - high * (2 * gamma)
        if low > (Q - 1) // 2:
            low -= Q
        expected = (2 * high + (low > 0) - 1) % 88
        shifted = (r << 64) // Q + bias
        for frac in (shifted - error, shifted + error + 1):
            actual = (((frac >> 32) & 0xFFFFFFFF) * 88) >> 32
            assert actual == expected, (r, frac, actual, expected)
    # Check every code with and without a hint. The multiplication by
    # 11 produces 88 shifted left by four in exactly the wraparound case.
    for cell in range(88):
        for hint in (0, 1):
            v = (((cell - 1) % 88) ^ hint) + 1
            adjusted = (v ^ ((((v + 40) & 128) * 11) >> 4)) >> 1
            expected = ((cell >> 1) + (hint if cell & 1 else -hint)) % 44
            assert adjusted == expected, (cell, hint)
    print("OK:", Q, "ML-DSA-44 residues at both phase bounds and all 176 cell/hint pairs")


def pack44(phase, mask):
    """Use the original positive half-interval bias and signed hint correction."""
    result = 0
    bias = 0x02E8BA2C8BA2E8BA * sum(1 << (64 * j) for j in range(4))
    for i in range(64):
        word = int.from_bytes(phase[32 * i : 32 * (i + 1)], "big") + bias
        for lane in range(4):
            k = 4 * i + lane
            fraction = (word >> (64 * lane + 32)) & 0xFFFFFFFF
            f = (fraction * 88) >> 32
            delta = (1 if f & 1 else -1) * ((mask >> k) & 1)
            result |= (((f >> 1) + delta) % 44) << (6 * k)
    return result.to_bytes(192, "little")


def pack65(phase, mask):
    """Scalar oracle for a 256-coefficient row, from the raw Q0.64 phases."""
    result = bytearray(128)
    bias = 0x07FFFFFE00000000 * sum(1 << (64 * j) for j in range(4))
    for i in range(64):
        word = int.from_bytes(phase[32 * i : 32 * (i + 1)], "big") + bias
        for lane in range(4):
            k = 4 * i + lane
            f = (word >> (64 * lane + 59)) & 31
            delta = (1 if f & 1 else -1) * ((mask >> k) & 1)
            result[k // 2] |= (((f >> 1) + delta) & 15) << (4 * (k % 2))
    return bytes(result)


def compare(source, level, wide=None, compact=None):
    if level == 44:
        check_bias44()
    slots = COLUMNS[level] + 1
    input_bytes = slots * (4096 + POLY_BYTES)
    code = generated(level)
    evm = pyrevm.EVM(spec_id="CANCUN")
    caller, target, oracle = map(address, (30001, 20000, 20001))
    evm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    evm.insert_account_info(oracle, pyrevm.AccountInfo(code=reference(source, level)))
    pack = pack44 if level == 44 else pack65
    start = slots * 4096
    probe = address(20002)
    evm.insert_account_info(probe, pyrevm.AccountInfo(code=phase_code(level, code)))
    prefix = (
        keccak(text="eval(bytes)")[:4] + (32).to_bytes(32, "big") + input_bytes.to_bytes(32, "big")
    )
    costs = set()
    prior_costs = set()
    if wide is not None or compact is not None:
        baseline = address(20003)
        evm.insert_account_info(baseline, pyrevm.AccountInfo(code=generated(level, wide or compact)))

    def check(mode, i, raw):
        assert len(raw) == input_bytes
        # Keep disjoint reference words for the oracle. The matrix
        # receives overlapping words with arbitrary prefix bytes.
        frame = b"".join(raw[p:p+8] + b"".join(raw[i+8:i+32]
                         for i in range(p, p+4096, 32)) for p in range(0, start, 4096)) + raw[start:]
        assert len(frame) == slots * (3080 + 1056)
        got = evm.message_call(caller, target, frame, gas=5000000)
        costs.add(evm.result.gas_used - 21000 - 16 * len(frame) + 12 * frame.count(0))
        if wide is not None or compact is not None:
            old = raw if wide is not None else frame
            prior = evm.message_call(caller, baseline, old, gas=5000000)
            prior_costs.add(evm.result.gas_used - 21000 - 16 * len(old) + 12 * old.count(0))
            assert prior == got, (level, mode, i, "reference kernel")
        want = evm.message_call(caller, oracle, prefix + raw, gas=5000000)
        mask = int.from_bytes(raw[start : start + 32], "big")
        assert got == pack(want, mask), (level, mode, i, "packed row")
        got = evm.message_call(caller, probe, frame, gas=5000000)
        assert len(got) == len(want) == OUT_BYTES, (level, mode, i, len(got), len(want))
        if level == 87:
            # The deployed packing tail undoes the transposition directly.
            # Only the test probe converts the raw, unbiased phase words.
            got = b"".join(got[p+off:p+off+8] for p in range(0, OUT_BYTES, 32)
                           for off in (0, 16, 8, 24))
        # A fused pair can differ from the scalar intermediate by
        # an integer multiple of q. Require matching decoded phases
        # and a bounded error for every coefficient independently.
        b = 1 << 64
        for j in range(0, OUT_BYTES, 8):
            r = (int.from_bytes(want[j:j+8], "big") * Q + b//2) // b % Q
            lane = int.from_bytes(got[j:j+8], "big")
            delta = (lane - b*r//Q + b//2) % b - b//2
            assert -128*Q-1 <= delta <= 128*Q+2, (mode, i, j, delta)
            assert (lane * Q + b//2) // b % Q == r, (mode, i, j, r)

    print(f"MATRIX{level}_CODE", len(code), "bytes, keccak256", "0x" + keccak(code).hex())
    for odd in (False, True):
        check("extreme difference", odd, extreme(slots, odd))
    print("OK: 2 matching extreme canonical differences")
    for seed, mode in enumerate(("unrestricted", "canonical", "canonical split, unrestricted key")):
        rng = Random(level * 10000 + 13 + seed)
        for i in range(1026):
            check(mode, i, inputs(slots, mode, i, rng))
        print("OK:", mode, "1026 matching decoded phase rows", flush=True)
    row = extreme(slots, True)
    for i in range(256):
        check("single hint", i, row[:start] + (1 << i).to_bytes(32, "big") + row[start + 32 :])
    print("OK: 256 isolated hint bits, 3336 matching packed and decoded phase rows")
    if wide is not None or compact is not None:
        assert len(prior_costs) == 1, prior_costs
        print("Reference kernel: all 3336 outputs match, previous row execution gas", prior_costs.pop())
    assert len(costs) == 1, costs
    print("Row kernel execution gas, excluding intrinsic and caller overhead", costs.pop())


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("reference", nargs="?", type=Path, default=Path.cwd())
    parser.add_argument("--level", type=int, choices=COLUMNS)
    formats = parser.add_mutually_exclusive_group()
    formats.add_argument("--compact", type=Path, help="reference tree with 3080-byte split slots")
    formats.add_argument("--wide", type=Path, help="reference tree with 4096-byte split slots")
    args = parser.parse_args()
    for level in [args.level] if args.level else COLUMNS:
        compare(args.reference, level, args.wide, args.compact)
