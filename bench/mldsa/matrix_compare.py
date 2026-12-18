"""Cross-check the three matrix kernels against the original Solidity.

Run from the repository root. Optionally pass the path to a reference tree
as a positional argument. The default uses the retained Solidity kernels.
The reference consumes exactly the same bytes and returns all 64 inverse phase
words before any hint, packing, or hash. No signature codec or RPC is involved.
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


def generated(level):
    source = Path(f"src/ZKNOX_matrix{level}.sol").read_text()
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


def compare(source, level):
    slots = COLUMNS[level] + 1
    input_bytes = slots * (4096 + POLY_BYTES)
    code = generated(level)
    evm = pyrevm.EVM(spec_id="CANCUN")
    caller, target, oracle = map(address, (30001, 20000, 20001))
    evm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    evm.insert_account_info(oracle, pyrevm.AccountInfo(code=reference(source, level)))
    prefix = (
        keccak(text="eval(bytes)")[:4] + (32).to_bytes(32, "big") + input_bytes.to_bytes(32, "big")
    )
    costs = set()

    def check(mode, i, raw):
        assert len(raw) == input_bytes
        got = evm.message_call(caller, target, raw, gas=5000000)
        costs.add(evm.result.gas_used - 21000 - 16 * len(raw) + 12 * raw.count(0))
        want = evm.message_call(caller, oracle, prefix + raw, gas=5000000)
        assert len(got) == len(want) == OUT_BYTES, (level, mode, i, len(got), len(want))
        if got != want:
            pos = next(k for k in range(OUT_BYTES) if got[k] != want[k]) // 32
            word = slice(32 * pos, 32 * pos + 32)
            raise AssertionError((level, mode, i, pos, got[word].hex(), want[word].hex()))

    print(f"MATRIX{level}_CODE", len(code), "bytes, keccak256", "0x" + keccak(code).hex())
    for odd in (False, True):
        check("extreme difference", odd, extreme(slots, odd))
    print("OK: 2 matching extreme canonical differences")
    for seed, mode in enumerate(("unrestricted", "canonical", "canonical split, unrestricted key")):
        rng = Random(level * 10000 + 13 + seed)
        for i in range(1026):
            check(mode, i, inputs(slots, mode, i, rng))
        print("OK:", mode, "1026 matching 64-word outputs", flush=True)
    assert len(costs) == 1, costs
    print("Row kernel execution gas, excluding intrinsic and caller overhead", costs.pop())


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("reference", nargs="?", type=Path, default=Path.cwd())
    parser.add_argument("--level", type=int, choices=COLUMNS)
    args = parser.parse_args()
    for level in [args.level] if args.level else COLUMNS:
        compare(args.reference, level)
