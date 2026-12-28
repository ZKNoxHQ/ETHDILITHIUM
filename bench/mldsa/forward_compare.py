"""Compare the unrolled forward transform against the packed Solidity kernel.
Run from the repository root. Optional argument points at the reference
tree. The default uses the retained Solidity implementation.
"""

from pathlib import Path
from random import Random
from tempfile import TemporaryDirectory
from shutil import copytree
from subprocess import run, check_output
import re
import sys
import pyrevm
from eth_utils import keccak

HARNESS = """// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;
import {nttFwMontPackedDotTb, _tablesDot} from "./src/ZKNOX_NTT_dilithium_dot.sol";

contract Forward {
    function eval(uint256[64] calldata values) external pure returns (uint256[128] memory split) {
        uint256[] memory first = new uint256[](64);
        uint256 dst;
        assembly ("memory-safe") {
            calldatacopy(add(first, 32), values, 2048)
            dst := split
        }
        (uint256 tb,) = _tablesDot();
        nttFwMontPackedDotTb(first, tb, dst);
    }
}
"""


def compiled(path, source):
    for subdir in ["src", "lib"]:
        copytree(source / subdir, path / subdir)
    (path / "Forward.sol").write_text(HARNESS)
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
            "Forward.sol",
        ],
        cwd=path,
        check=True,
    )
    return bytes.fromhex((path / "out/Forward.bin-runtime").read_text())


def address(i):
    return "0x" + format(i, "040x")


def code(text):
    return bytes.fromhex(re.search(r'FORWARD65_FAST_CODE\s*=\s*hex"([0-9a-f]+)"', text)[1])


new = code(Path("src/ZKNOX_forward65.sol").read_text())
assert new == code(check_output([sys.executable, "pythonref/ntt_mont/gen_forward65.py"], text=True))
print("Forward kernel runtime bytes", len(new))
evm = pyrevm.EVM(spec_id="CANCUN")
evm.insert_account_info(address(20001), pyrevm.AccountInfo(code=new))
assert len(sys.argv) in (1, 2)
source = Path(sys.argv[1]) if len(sys.argv) == 2 else Path.cwd()
with TemporaryDirectory() as work:
    old = compiled(Path(work), source)
evm.insert_account_info(address(20000), pyrevm.AccountInfo(code=old))
sel = keccak(text="eval(uint256[64])")[:4]
rng = Random(650010)
q = 8380417
costs = set()
for i in range(1026):
    if i < 2:
        raw = bytes([255 * i]) * 2048
    elif i < 514:
        bound = q if i < 258 else 2 * q
        raw = b"".join(rng.randrange(bound).to_bytes(8, "big") for _ in range(256))
    else:
        raw = rng.randbytes(2048)
    a = evm.message_call(address(30001), address(20000), sel + raw, gas=5000000)
    b = evm.message_call(address(30001), address(20001), raw, gas=5000000)
    costs.add(evm.result.gas_used - 21000 - 16 * len(raw) + 12 * raw.count(0))
    assert len(b) == 4096 and a == b, i
assert len(costs) == 1
print("Forward kernel execution gas, excluding intrinsic and caller overhead", costs.pop())
print("OK: 1026 fully matching forward transforms over 4096 output bytes each")

# Compare the deployed schedule with the same Solidity implementation.
# The z decoder and challenge always have lanes strictly below 2q. Use
# that entire range including its extrema for all 256 coefficients.
source_text = Path("src/ZKNOX_forward65.sol").read_text()
deployed = bytes.fromhex(re.search(r'FORWARD65_BOUNDED_CODE\s*=\s*hex"([a-f0-9]+)"', source_text)[1])
assert deployed == bytes.fromhex(re.search(
    r'FORWARD65_BOUNDED_CODE\s*=\s*hex"([a-f0-9]+)"',
    check_output([sys.executable, "pythonref/ntt_mont/gen_forward65.py"], text=True),
)[1])
evm.insert_account_info(address(20002), pyrevm.AccountInfo(code=deployed))
costs = set()
edges = [0, 1, q-1, q, q+1, 2*q-1]
for i in range(2054):
    if i < len(edges):
        lanes = [edges[i]] * 256
    elif i < len(edges) + 256:
        lanes = [0] * 256
        lanes[i - len(edges)] = 2*q-1
    elif i < len(edges) + 1024:
        lanes = rng.choices(edges, k=256)
    else:
        lanes = [rng.randrange(2*q) for _ in range(256)]
    raw = b"".join(v.to_bytes(8, "big") for v in lanes)
    a = evm.message_call(address(30001), address(20000), sel + raw, gas=5000000)
    b = evm.message_call(address(30001), address(20002), raw, gas=5000000)
    costs.add(evm.result.gas_used - 21000 - 16 * len(raw) + 12 * raw.count(0))
    assert len(b) == 4096 and a == b, i
assert len(costs) == 1
print("Deployed forward kernel runtime bytes", len(deployed))
print("Deployed forward kernel execution gas, excluding intrinsic and caller overhead", costs.pop())
print("OK: 2054 matching deployed forward transforms, including every individual lane")
