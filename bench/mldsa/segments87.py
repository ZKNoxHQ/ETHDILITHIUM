#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Measure the ML-DSA-87 matrix stages and SHAKE round bodies in isolation.

Run from the root with a completed V17 paired replay. By default the old
matrix comes from the source ZIP's referenceV16 directory or Git history.
The sums are checked against the actual cold Anvil call traces.
"""
import csv
from pathlib import Path
import re
import subprocess
import sys
import tempfile

import pyrevm

from matrix_compare import generated

sys.path.insert(0, str(Path("pythonref").resolve()))
import gen_f1600_65_v16 as before
import gen_f1600_65 as after


def meter(code, data=b""):
    vm = pyrevm.EVM(spec_id="CANCUN")
    target = "0x" + "22" * 20
    vm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    vm.message_call("0x" + "11" * 20, target, data, gas=5000000, is_static=True)
    return vm.result.gas_used - 21000 - 16 * len(data) + 12 * data.count(0)


def dot_end(code):
    pos = stores = 0
    while stores < 256:
        op = code[pos]
        assert op not in (0x56, 0x57, 0xf3)
        stores += op == 0x52
        pos += 1 + (op - 0x5f if 0x60 <= op <= 0x7f else 0)
    return pos


def measure(root, generator, fixture):
    code = generated(87, root)
    source = (root / "src/ZKNOX_matrix87.sol").read_text()
    phase = int(re.search(r"MATRIX87_PHASE_END\s*=\s*(\d+);", source)[1])
    dot = dot_end(code)
    assert 0 < dot < phase < len(code)
    # Truncate only at instruction boundaries. A STOP at end of code is free.
    row = bytes(33088)
    partial = [meter(code[:pos], row) for pos in (dot, phase, len(code))]
    assert partial == [meter(code[:pos], b"\xff" * len(row)) for pos in (dot, phase, len(code))]
    kernel = {
        "dot_and_first_inverse_steps": 8 * partial[0],
        "remaining_inverse": 8 * (partial[1] - partial[0]),
        "hint_and_encoding": 8 * (partial[2] - partial[1]),
    }
    # Recreate the 24 unrolled rounds. Verify literal byte equality and
    # measure their marginal gas with memory pre-expanded to 288 bytes.
    deployed, labels = generator.build()
    assert deployed == bytes.fromhex(fixture.read_text())
    e = generator.Packed()
    e.initialize()
    for _ in range(8):
        e.push(0)
    e.base += 1  # saved return address under the seven state words
    e.push(0)
    e.store(256)
    start = len(e.code)
    for i, rc in enumerate(generator.RC):
        shift = ((23 - i) * 6 + 32) % 64
        rotated = ((rc << shift) | (rc >> (64 - shift))) & generator.M64
        generator.inner(e, rotated, i == 0)
    offset = labels["R0"] + 1
    assert deployed[offset:offset+len(e.code)-start] == e.code[start:]
    assert e.msize == 288 and len(generator.RC) == 24
    perm = meter(bytes(e.code)) - meter(bytes(e.code[:start]))
    costs = [meter(deployed, bytes(n)) for n in (64, 98, 1088)]
    # SHAKE pads a multiple of the rate with a separate final block.
    rounds = perm * sum(n // 136 + 1 for n in (64, 98, 1088))
    return {**kernel, "permutation_bodies": rounds, "sponge_and_dispatch": sum(costs) - rounds}


def main(reference, profile):
    values = (measure(reference, before, Path("test/f1600_65_v16.hex")),
              measure(Path("."), after, Path("test/f1600_65.hex")))
    with profile.open() as stream:
        traces = {r["stage"]: r for r in csv.DictReader(stream) if r["level"] == "87"}
    for m, k in zip(values, ("v16_mean", "v17_mean"), strict=True):
        assert sum(list(m.values())[:3]) == float(traces["matrix"][k])
        assert sum(list(m.values())[3:]) == sum(float(traces[name][k])
                                                for name in ("shake_seed", "shake_mu", "shake_final"))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["segment", "v16", "v17", "saved"])
    for name in values[0]:
        x, y = (v[name] for v in values)
        writer.writerow([name, x, y, x-y])


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    profile = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("verity/resultsV17/profile.csv")
    if len(sys.argv) > 1 or Path("referenceV16/src").is_dir():
        main(Path(sys.argv[1]) if len(sys.argv) > 1 else Path("referenceV16"), profile)
    else:
        base = "08112a32ebc4f543603c1e4d2b550d63aef31ad4"
        with tempfile.TemporaryDirectory() as tmp:
            path = "src/ZKNOX_matrix87.sol"
            (Path(tmp) / "src").mkdir()
            (Path(tmp) / path).write_bytes(subprocess.check_output(["git", "show", f"{base}:{path}"]))
            main(Path(tmp), profile)
