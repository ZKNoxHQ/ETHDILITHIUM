"""Check ML-DSA-44/87 packed z and strict norms at every coefficient position.

Run from the repository root with solc 0.8.30, eth_abi, eth_utils and pyrevm.
The harness poisons free memory and the bytes adjacent to the z slice.
"""

from pathlib import Path
from shutil import copytree
from subprocess import run
from tempfile import TemporaryDirectory

from eth_abi import encode
from eth_utils import keccak
import pyrevm


def compile_decoder(level):
    suffix = "" if level == 44 else str(level)
    harness = f"""// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;
import {{_unpackZRotCalldata{level}}} from "./src/ZKNOX_dilithium{suffix}_core_dot.sol";
contract Decoder {{
    function eval(bytes calldata raw) external pure returns (bool, uint256[][] memory) {{
        assembly ("memory-safe") {{
            let end := add(mload(0x40), 0xa200)
            for {{ let p := mload(0x40) }} lt(p, end) {{ p := add(p, 32) }} {{ mstore(p, not(0)) }}
        }}
        (uint256[][] memory z, bool ok) = _unpackZRotCalldata{level}(raw[32:raw.length-32]);
        return (ok, z);
    }}
}}
"""
    with TemporaryDirectory() as work:
        for directory in ("src", "lib"):
            copytree(directory, Path(work) / directory)
        (Path(work) / "Decoder.sol").write_text(harness)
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
                "Decoder.sol",
            ],
            cwd=work,
            check=True,
        )
        return bytes.fromhex((Path(work) / "out/Decoder.bin-runtime").read_text())


def check(level, rows, bits, beta):
    evm = pyrevm.EVM(spec_id="CANCUN")
    address = "0x" + format(65170, "040x")
    sender = "0x" + format(65171, "040x")
    code = compile_decoder(level)
    evm.insert_account_info(address, pyrevm.AccountInfo(code=code))
    selector = keccak(text="eval(bytes)")[:4]
    unit = 1 << bits
    lo, hi = beta + 1, unit - beta - 1
    q = 8380417
    base = q + unit // 2
    # The entire encoded range, including rejected fields, fits in the
    # positive lazy interval consumed by the bounded forward transform.
    assert 0 < base - (unit - 1) <= base < 2 * q
    count = 256 * rows
    raw0 = sum((lo if i % 2 == 0 else hi) << (bits * i) for i in range(count))
    word = sum((base - f) << (64 * i) for i, f in enumerate((lo, hi, lo, hi)))
    ref = bytearray(encode(["bool", "uint256[][]"], [True, [[word] * 64 for _ in range(rows)]]))
    guard = b"\xff" * 32
    fields = (0, lo - 1, lo, hi, hi + 1, unit - 1)
    for i in range(count):
        poly, pos = divmod(i, 256)
        # bool, dynamic offset, array length, row offsets, then the
        # length and 64 words of each row. uint64 lanes start at the LSB.
        start = (3 + rows + 65 * poly + 1 + pos // 4) * 32 + 8 * (3 - pos % 4)
        for f in fields:
            raw = (raw0 & ~((unit - 1) << (bits * i))) | (f << (bits * i))
            blob = guard + raw.to_bytes(count * bits // 8, "little") + guard
            payload = selector + encode(["bytes"], [blob])
            expected = ref.copy()
            expected[31] = int(lo <= f <= hi)
            expected[start : start + 8] = (base - f).to_bytes(8, "big")
            result = evm.message_call(sender, address, payload, gas=5000000)
            assert result == expected, (level, i, f, result[:32].hex(), start)
    print(
        f"OK: ML-DSA-{level}, {count * len(fields)} full decoder comparisons, "
        f"{count} positions x {len(fields)} endpoints, dirty memory and adjacent calldata, "
        f"all lanes in [{base - unit + 1}, {base}] within (0, 2q)"
    )


if __name__ == "__main__":
    check(44, 4, 18, 78)
    check(87, 7, 20, 120)
