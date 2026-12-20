#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the rare SampleInBall fallback against V13 with identical mocked streams."""
from pathlib import Path
import sys
import json
from hashlib import sha256
from statistics import mean

from eth_abi import encode
from eth_utils import keccak
import pyrevm
from check_draw4487 import ROOT, address, harness, sample


def run(reference):
    hosts = [harness(reference.resolve()), harness()]
    # The first block comes from the fixture, later permutations return 0x01 bytes.
    code = bytes.fromhex("61032036146012576088601f5f3960885ff35b61032060a75f396103205ff3")
    for level, weight, challenge in ((44, 39, 32), (65, 49, 48), (87, 60, 64)):
        fixtures = json.loads((ROOT / "test/KAT/oracle" / f"sib_stream{level}.json").read_text())
        blocks = bytes.fromhex(fixtures["block"][2:])
        digests = bytes.fromhex(fixtures["digest"][2:])
        payload = keccak(text="draws(bytes)")[:4] + encode(["bytes"], [bytes(challenge)])
        delta = []
        for i in range(fixtures["cases"]):
            stream = blocks[136*i:136*i+136] + bytes([1])*800
            if sample(stream, weight)[1] <= 136:
                continue
            costs = []
            for host in hosts:
                vm = pyrevm.EVM(spec_id="CANCUN")
                vm.insert_account_info(address(12345), pyrevm.AccountInfo(code=code + stream))
                vm.insert_account_info(address(12346), pyrevm.AccountInfo(code=host))
                raw = vm.message_call(address(12347), address(12346), payload, gas=5_000_000)
                assert len(raw) == 2048 and sha256(raw).digest()[:8] == digests[8*i:8*i+8]
                costs.append(vm.result.gas_used)
            delta.append(costs[1] - costs[0])
        print(f"ML-DSA-{level} crafted refills {len(delta)}, V14 minus V13 gas with the same mock "
              f"mean {mean(delta):+.2f}, range [{min(delta):+}, {max(delta):+}]")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    run(Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "referenceV13")
