#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L4d: the kernel routes of DFQ65G2/G3 on revm (pyrevm, Cancun), as evidence that the deployed bytes
satisfy what L4d states or leaves open. Not part of any proof. Run from KSROOT with a python that has
pyrevm (e.g. /home/user/l0/evm/venv/bin/python).

  * SHAKE256 route: a call of the implementation with 0xface6504 (word) ‖ J returns SHAKE256(J, 136)
    (hashlib) for |J| in 0..LMAX and a few longer lengths: `ShakeImgG (callee K) (shakeK J)` on bytes.
  * Terminal route: a call with 12,288 bytes whose first three bytes are zero returns what
    slab/generated/terminal.hex returns as a contract of its own (`runCode termImage`).
"""
import hashlib
import random
import sys
from pathlib import Path

import pyrevm

ROOT = Path.cwd()
LMAX = int(sys.argv[1]) if len(sys.argv) > 1 else 600
IMPL = "0x" + "11" * 20
TERM = "0x" + "22" * 20
WHO = "0x" + "33" * 20


def main():
    rnd = random.Random(4)
    term = bytes.fromhex((ROOT / "slab/generated/terminal.hex").read_text().strip())
    bad = 0
    for name in ("DFQ65G2", "DFQ65G3"):
        run = bytearray(bytes.fromhex((ROOT / f"artifacts/{name}.bin").read_text().strip())[45:])
        assert run[0] == 0x7F and run[1:33] == bytes(32)
        run[1:33] = int(IMPL, 16).to_bytes(32, "big")
        vm = pyrevm.EVM(spec_id="CANCUN")
        vm.set_balance(WHO, 10**20)
        vm.insert_account_info(IMPL, pyrevm.AccountInfo(code=bytes(run)))
        vm.insert_account_info(TERM, pyrevm.AccountInfo(code=term))
        mark = (0xFACE6504 << 224).to_bytes(32, "big")
        lens = list(range(LMAX + 1)) + [799, 800, 801, 831, 832, 833, 1087, 1088, 1089, 2080, 4000, 12288]
        ns = 0
        for n in lens:
            J = bytes(rnd.randrange(256) for _ in range(n))
            got = bytes(vm.message_call(WHO, IMPL, mark + J, gas=30_000_000, is_static=True))
            if got != hashlib.shake_256(J).digest(136):
                bad += 1
                print(f"{name}: SHAKE MISMATCH at |J| = {n}")
            ns += 1
        nt = 0
        for _ in range(4):
            I = bytes(3) + bytes(rnd.randrange(256) for _ in range(12288 - 3))
            got = bytes(vm.message_call(WHO, IMPL, I, gas=30_000_000, is_static=True))
            ref = bytes(vm.message_call(WHO, TERM, I, gas=30_000_000, is_static=True))
            if got != ref or len(got) != 13248:
                bad += 1
                print(f"{name}: TERMINAL MISMATCH")
            nt += 1
        print(f"l4d_route_sim: {name}: SHAKE256 route {ns} lengths, terminal route {nt} inputs, "
              f"{'OK' if not bad else 'FAIL'}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
