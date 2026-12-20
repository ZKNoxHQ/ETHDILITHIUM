#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the Verity Yul, its jump table and the scalar ML-DSA-87 hint mask."""
from pathlib import Path
from random import Random
from subprocess import check_output

import pyrevm


GENERATED = Path(__file__).resolve().parent / "generated"


def runtimes():
    body = (GENERATED / "shortMask87.yul").read_text()
    harness = "{ " + body + " mstore(0, shortMask87(calldataload(0), calldataload(32))) return(0,32) }"
    result = check_output(["solc", "--strict-assembly", "--optimize", "--evm-version", "osaka",
                           "--bin", "-"], input=harness, text=True)
    yield bytes.fromhex(result.strip().splitlines()[-1])

    # Same six live stack slots as the fused kernel, bottom to top:
    # one, three unused words, the calldata window, and the empty mask.
    steps = bytes.fromhex((GENERATED / "shortMask87.hex").read_text())
    assert len(steps) == 31 * 8
    setup = bytes.fromhex("60015f5f5f5f355f60203560031b61")
    end = len(setup) + 4 + len(steps)
    yield setup + end.to_bytes(2, "big") + bytes.fromhex("0356") + steps + bytes.fromhex("5b5f5260205ff3")


def main():
    vm = pyrevm.EVM(spec_id="CANCUN")
    sender = "0x" + "11" * 20
    targets = ["0x" + x * 20 for x in ("22", "33")]
    for addr, code in zip(targets, runtimes(), strict=True):
        vm.insert_account_info(addr, pyrevm.AccountInfo(code=code))
    rng = Random(87016)
    words = [bytes([v]) * 32 for v in range(256)]
    words.extend(rng.randbytes(32) for _ in range(256))
    for word in words:
        mask = 0
        for n in range(32):
            if n:
                mask |= 1 << word[-n]
            payload = word + n.to_bytes(32, "big")
            for addr in targets:
                assert vm.message_call(sender, addr, payload, gas=100000) == mask.to_bytes(32, "big")
    print("ML-DSA-87 Yul, jump table and scalar masks agree on", 32 * len(words), "cases, widths 0 to 31")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    main()
