"""Check the packed z result and norm at every ML-DSA-65 coefficient position."""

from pathlib import Path
from subprocess import run
from shutil import copytree
from tempfile import TemporaryDirectory
from eth_abi import encode
from eth_utils import keccak
import pyrevm

HARNESS = """// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;
import {_unpackZRotCalldata65} from "./src/ZKNOX_dilithium65_core_dot.sol";
contract Decoder65 {
    function eval(bytes calldata raw) external pure returns (bool, uint256[][] memory) {
        // The decoder must also work if scratch from a previous operation
        // is still present in free memory.
        assembly ("memory-safe") {
            let end := add(mload(0x40), 0x7980)
            for { let p := mload(0x40) } lt(p, end) { p := add(p, 32) } { mstore(p, not(0)) }
        }
        (uint256[][] memory z, bool ok) = _unpackZRotCalldata65(raw);
        return (ok, z);
    }
}
"""

with TemporaryDirectory() as work:
    for subdir in ["src", "lib"]:
        copytree(subdir, Path(work) / subdir)
    (Path(work) / "Decoder65.sol").write_text(HARNESS)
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
            "Decoder65.sol",
        ],
        cwd=work,
        check=True,
    )
    code = bytes.fromhex((Path(work) / "out/Decoder65.bin-runtime").read_text())

evm = pyrevm.EVM(spec_id="CANCUN")
address = "0x" + format(65170, "040x")
evm.insert_account_info(address, pyrevm.AccountInfo(code=code))
sel = keccak(text="eval(bytes)")[:4]
unit = 1 << 20
lo, hi = 197, unit - 197
base = 8380417 + (1 << 19)
# All other fields alternate between both valid endpoints. Construct the
# expected dynamic-array encoding once and update exactly one uint64.
raw0 = sum((lo if i % 2 == 0 else hi) << (20 * i) for i in range(1280))
word = sum((base - f) << (64 * i) for i, f in enumerate((lo, hi, lo, hi)))
ref = bytearray(encode(["bool", "uint256[][]"], [True, [[word] * 64 for _ in range(5)]]))
for i in range(1280):
    poly, pos = divmod(i, 256)
    start = (8 + 65 * poly + 1 + pos // 4) * 32 + 8 * (3 - pos % 4)
    for f in (lo - 1, lo, hi, hi + 1):
        raw = (raw0 & ~((unit - 1) << (20 * i))) | (f << (20 * i))
        payload = sel + encode(["bytes"], [raw.to_bytes(3200, "little")])
        expected = ref.copy()
        expected[31] = int(lo <= f <= hi)
        expected[start : start + 8] = (base - f).to_bytes(8, "big")
        result = evm.message_call("0x" + format(65171, "040x"), address, payload, gas=5000000)
        assert result == expected, (i, f, result[:32].hex(), start)
print(
    "OK: all 5120 boundary cases, 1280 positions x 4 field values, full output checked on dirty memory"
)
