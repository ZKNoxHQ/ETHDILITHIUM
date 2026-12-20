"""Regression test for callers inheriting the internal calldata overload."""
from pathlib import Path
import json
import sys
from shutil import copytree
from subprocess import run
from tempfile import TemporaryDirectory

from eth_abi import encode
from eth_utils import keccak
import pyrevm

CONTRACT = """// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;
import {ZKNOX_dilithium65} from "./src/ZKNOX_dilithium65.sol";
contract Inherited65 is ZKNOX_dilithium65 {
    constructor(address helper) ZKNOX_dilithium65(helper) {}

    function check(bytes calldata pk, bytes calldata m, bytes calldata sig)
        external view returns (bool)
    {
        return verifyInternal(pk, abi.encodePacked(hex"0000", m), sig);
    }

    function outcome(bytes calldata pk, bytes calldata m, bytes calldata sig)
        external view returns (uint256)
    {
        try this.check(pk, m, sig) returns (bool valid) {
            return valid ? 1 : 0;
        } catch (bytes memory data) {
            require(data.length == 0);
            return 2;
        }
    }
}
"""

level = int(sys.argv[1]) if len(sys.argv) > 1 else 65
assert level in (44, 65, 87)
suffix = "" if level == 44 else str(level)
CONTRACT = CONTRACT.replace("ZKNOX_dilithium65", f"ZKNOX_dilithium{suffix}").replace(
    "Inherited65", f"Inherited{level}"
)

with TemporaryDirectory() as work:
    for folder in ("lib", "src"):
        copytree(folder, Path(work) / folder)
    (Path(work) / f"Inherited{level}.sol").write_text(CONTRACT)
    run(
        [
            "solc", "--via-ir", "--optimize", "--optimize-runs", "1000000",
            "--evm-version", "osaka", "--bin", "-o", "out",
            "InterfaceVerifier/=lib/InterfaceVerifier/src/", "forge-std/=lib/forge-std/src/",
            "sstore2/=lib/sstore2/contracts/", f"Inherited{level}.sol",
        ],
        check=True, cwd=work,
    )
    bytecode = bytes.fromhex((Path(work) / f"out/Inherited{level}.bin").read_text())

evm = pyrevm.EVM(spec_id="CANCUN")
caller = "0x" + format(12347, "040x")
helper = "0x" + format(12345, "040x")
evm.insert_account_info(helper, pyrevm.AccountInfo(code=bytes.fromhex(Path("test/f1600_170.hex").read_text())))
target = evm.deploy(caller, bytecode + encode(["address"], [helper]), gas=16000000)
if len(sys.argv) > 1:
    kat = json.loads(Path(f"out/inputs/{level}/mldsa{level}_vectors.json").read_text())["vectors"][0]
else:
    kat = json.loads(Path("test/KAT/mldsa65_kat0.json").read_text())
key, msg, sig = (bytes.fromhex(kat[k].removeprefix("0x")) for k in ("blob", "msg", "sig"))
sel = keccak(text="outcome(bytes,bytes,bytes)")[:4]
bad_hint = sig[:-1] + b"\xff"
cases = [
    (key, msg, sig, 1),
    (key, msg + b"!", sig, 0),
    (key, msg, bad_hint, 0),
    (key[:-1], msg, bad_hint, 0),
    (key + b"!", msg, sig, 1),
    # These are slice bounds on the inherited path. External callers
    # retain the exact-length rule and their distinct error behavior.
    (key, msg, sig + b"!", 1),
    (key, msg, b"", 2),
    (key, msg, sig[:1], 2),
    (key, msg, sig[:-1], 2),
    (key, msg, bad_hint[:-1], 2),
]
for n in (0, 1, len(key) - 96, len(key) - 64, len(key) - 1):
    cases.append((key[:n], msg, sig, 2))
for pk, message, signature, result in cases:
    data = sel + encode(["bytes"] * 3, [pk, message, signature])
    got = evm.message_call(caller, target, data, gas=7000000)
    assert got == encode(["uint256"], [result]), (len(pk), result, got.hex())
print(f"ML-DSA-{level}, derived initcode {len(bytecode)+32} bytes. OK: {len(cases)} inherited calls including early rejection, signature and tr slice bounds")
