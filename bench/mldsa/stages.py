"""Measure isolated batches of all forward transforms or all inverse rows.

Run from the repository root, optionally passing a reference tree.
Timed regions include loop and stack work, helper calls and per-row key
copies. Caller memory is pre-expanded in both paths and the reference
twiddles are already loaded. Cold = first access cold, later calls warm.
Batch costs use a different memory layout from end-to-end verification.
All inputs to the fused forward kernel take its 2048-byte raw challenge
path. Decoding the packed response and compact draws is measured only
by the end-to-end replay, outside this isolated transform comparison.
The reference uses the Solidity routines retained in the source tree.
"""

from argparse import ArgumentParser
from pathlib import Path
from random import Random
import re
from shutil import copytree
from subprocess import run
from tempfile import TemporaryDirectory

from eth_abi import encode, decode
from eth_utils import keccak
import pyrevm

from matrix_compare import address, generated, phase_code

HERE = Path(__file__).resolve().parent

Q = 8380417


def compile_harness(source, level, rows, slots):
    template = (HERE / "Stages.sol.in").read_text()
    params = {
        "SUFFIX": "" if level == 44 else str(level),
        "ROWS": rows,
        "SLOTS": slots,
        "SPLIT_BYTES": slots * 4096,
        "FRAME_BYTES": slots * (4096 + 1056),
        "INPUT_SIZE": slots * 3080,
        "WORD_BIAS": hex((2**64 - 2**33) * sum(1 << (64*i) for i in range(4))),
        "CALL_SIZE": slots * (3080 + 1056),
        "A_ROW": (slots - 1) * 1056,
        "A_BYTES": rows * (slots - 1) * 1056,
    }
    for key, value in params.items():
        template = template.replace(key, str(value))
    with TemporaryDirectory() as work:
        path = Path(work)
        for directory in ("src", "lib"):
            copytree(source / directory, path / directory)
        (path / "Stages.sol").write_text(template)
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
                "Stages.sol",
            ],
            cwd=path,
            check=True,
        )
        return bytes.fromhex((path / "out/Stages.bin-runtime").read_text())


def payload(rng, rows, slots, stage):
    if stage == "forward":
        return b"".join(rng.randrange(Q).to_bytes(8, "big") for _ in range(slots * 256))
    split = b"".join(
        (rng.randrange(Q) | (rng.randrange(Q) << 64)).to_bytes(32, "big")
        for _ in range(slots * 128)
    )
    key = b"".join(
        (32).to_bytes(32, "big") + b"".join(rng.randrange(Q).to_bytes(4, "big") for _ in range(256))
        for _ in range(rows * slots)
    )
    return split + key


def report(source, level):
    rows = level // 10
    slots = level % 10 + 1
    code = compile_harness(source, level, rows, slots)
    fw = Path(f"src/ZKNOX_fused{level}.sol").read_text()
    symbol = f"FUSED{level}_CODE"
    forward = bytes.fromhex(re.search(symbol + r'\s*=\s*hex"([0-9a-f]+)"', fw)[1])
    # For every level, stop the kernel before hints to keep the phase-only comparison.
    row = phase_code(level, generated(level), unbias=False)
    rng = Random(level * 10000 + 13)

    def evaluate(stage, raw, modern, warm):
        # Never reuse warm accounts across measurements.
        evm = pyrevm.EVM(spec_id="CANCUN")
        for addr, runtime in ((0x5000, forward), (0x5001, row), (0x5002, code)):
            evm.insert_account_info(address(addr), pyrevm.AccountInfo(code=runtime))
        selector = keccak(text=f"{stage}(bytes,bool,bool)")[:4]
        data = selector + encode(["bytes", "bool", "bool"], [raw, modern, warm])
        output = evm.message_call(address(30001), address(0x5002), data, gas=5000000)
        return decode(["uint256", "bytes32"], output)

    for stage, count in (("forward", slots), ("matrix", rows)):
        costs = set()
        for _ in range(8):
            raw = payload(rng, rows, slots, stage)
            old, before = evaluate(stage, raw, False, False)
            cold, after = evaluate(stage, raw, True, False)
            warm, again = evaluate(stage, raw, True, True)
            assert before == after == again
            assert cold - warm == 2500, (stage, cold, warm)
            costs.add((old, cold, warm))
        assert len(costs) == 1, costs
        old, cold, warm = costs.pop()
        print(
            f"ML-DSA-{level} {stage} x{count}: reference {old}, cold {cold}, "
            f"warm {warm}, saved (cold) {old - cold}",
            flush=True,
        )


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("reference", nargs="?", type=Path, default=Path.cwd())
    args = parser.parse_args()
    for level in (44, 65, 87):
        report(args.reference, level)
