#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L12: deploy the pinned generic verifiers (tests/generic/*.bin) in pyrevm as check_wire.py does (helper
test/f1600_170.hex at 0x22..22, deployer 0x11..11) and compare:
  * the deployed runtime = the solc runtime with its immutables written;
  * the code of the two kernels created by the constructor (nonces 1 and 2: matrix, forward) =
    tests/generic/matrix{44,65,87}.hex and forward{44,65,87}.hex;
  * keccak256 of each kernel = the MATRIX*_HASH / FUSED*_HASH constant of the sources.
pyrevm's `get_code` returns revm's analyzed bytecode, which carries 33 zero bytes of padding; the code of an
account is that minus the padding, as its code hash (`basic(a).code_hash` = keccak256 of the code) confirms.
Usage: l12_deploy.py ROOT GENERIC"""
import re
import sys
from pathlib import Path

import pyrevm
from eth_abi import encode
from eth_utils import keccak, to_checksum_address

root, gen = Path(sys.argv[1]), Path(sys.argv[2])
CALLER, HELPER = "0x" + "1" * 40, "0x" + "2" * 40
# PUSH32 of the immutables in the solc runtime (pc of the opcode)
IMM = {"44": [142, 867, 900, 1854, 1898, 2021], "65": [142, 867, 900, 2301, 2345, 2469],
       "87": [142, 870, 903, 3342, 3386, 3515, 4194]}


def hexfile(p):
    return bytes.fromhex(p.read_text().strip())


def code_of(a):
    c = m.get_code(a)
    assert c[-33:] == bytes(33)
    c = c[:-33]
    assert keccak(c) == bytes(m.basic(a).code_hash), a
    return c


def const(name, sol):
    return bytes.fromhex(re.search(name + r"\s*=\s*0x([0-9a-f]{64})", (root / "src" / sol).read_text()).group(1))


m = pyrevm.EVM(spec_id="CANCUN")
m.insert_account_info(CALLER, pyrevm.AccountInfo(balance=10 ** 30))
m.insert_account_info(HELPER, pyrevm.AccountInfo(code=hexfile(root / "test/f1600_170.hex")))
for lv in ("44", "65", "87"):
    name = "ZKNOX_dilithium" + ("" if lv == "44" else lv)
    a = m.deploy(CALLER, hexfile(gen / f"{name}.bin") + encode(["address"], [HELPER]), gas=16_000_000)
    rt, sol_rt = code_of(a), hexfile(gen / f"{name}.bin-runtime")
    assert len(rt) == len(sol_rt), lv
    free = bytearray(rt)
    for p in IMM[lv]:
        assert sol_rt[p] == 0x7F and sol_rt[p + 1:p + 33] == bytes(32), (lv, p)
        free[p + 1:p + 33] = bytes(32)
    assert bytes(free) == sol_rt, lv
    for n, kind, hname, sol in ((1, "matrix", f"MATRIX{lv}_HASH", f"ZKNOX_matrix{lv}.sol"),
                                (2, "forward", f"FUSED{lv}_HASH", f"ZKNOX_fused{lv}.sol")):
        k = to_checksum_address(keccak(bytes([0xD6, 0x94]) + bytes.fromhex(a[2:]) + bytes([n]))[12:])
        code = code_of(k)
        assert code == hexfile(gen / f"{kind}{lv}.hex"), (lv, kind)
        assert keccak(code) == const(hname, sol), (lv, kind, "hash")
    print(f"l12_deploy: ML-DSA-{lv}: runtime and both kernels match tests/generic")
