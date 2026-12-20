#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Measure the ML-DSA-87 matrix stages and SHAKE round bodies in isolation.

Run from the root with --v23 and a completed V23 paired replay.
Without a version flag, replay the archived V20 inputs. By default the old
matrix comes from the source ZIP's referenceV19 directory or Git history.
Pass --v19 to verify the archived V18 to V19 segmentation.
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
import gen_f1600_65_v19 as before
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
        if generator is after:
            generator.inner(e, rotated, i == 0, i == 23)
        else:
            generator.inner(e, rotated, i == 0)
    offset = labels["R0"] + 1
    assert deployed[offset:offset+len(e.code)-start] == e.code[start:]
    assert e.msize == 288 and len(generator.RC) == 24
    perm = meter(bytes(e.code)) - meter(bytes(e.code[:start]))
    costs = [meter(deployed, bytes(n)) for n in (64, 98, 1088)]
    # SHAKE pads a multiple of the rate with a separate final block.
    rounds = perm * sum(n // 136 + 1 for n in (64, 98, 1088))
    return {**kernel, "permutation_bodies": rounds, "sponge_and_dispatch": sum(costs) - rounds}


def main(reference, profile, archived=None, *, v23=False, v20_source=None):
    if v23:
        columns = ("v22", "v23")
        # V22 and V23 reuse the identical SHAKE image.
        values = tuple(measure(root, after, Path("test/f1600_65.hex")) for root in (reference, Path(".")))
    elif archived is not None:
        import gen_f1600_65_v18 as previous
        columns = ("v18", "v19")
        values = (measure(reference, previous, Path("test/f1600_65_v18.hex")),
                  measure(archived, before, Path("test/f1600_65_v19.hex")))
    else:
        columns = ("v19", "v20")
        values = (measure(reference, before, Path("test/f1600_65_v19.hex")),
                  measure(v20_source, after, Path("test/f1600_65.hex")))
    with profile.open() as stream:
        traces = {r["stage"]: r for r in csv.DictReader(stream) if r["level"] == "87"}
    for m, k in zip(values, (c+"_mean" for c in columns), strict=True):
        assert sum(list(m.values())[:3]) == float(traces["matrix"][k])
        assert sum(list(m.values())[3:]) == sum(float(traces[name][k])
                                                for name in ("shake_seed", "shake_mu", "shake_final"))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["segment", *columns, "saved"])
    for name in values[0]:
        x, y = (v[name] for v in values)
        writer.writerow([name, x, y, x-y])


def matrix_source(revision, commit, tmp):
    path = Path("src/ZKNOX_matrix87.sol")
    root = Path("reference" + revision)
    if (root/path).is_file():
        return root
    root = Path(tmp)/revision
    (root/path).parent.mkdir(parents=True)
    (root/path).write_bytes(subprocess.check_output(["git", "show", f"{commit}:{path}"]))
    return root


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    with tempfile.TemporaryDirectory() as tmp:
        v19 = "bf888c189f78c5b09c7cffdba1bcda06f063e3de"
        if sys.argv[1:2] == ["--v23"]:
            v22 = "6823afd8ba4dd491bc32a40e3add1b7988ed9784"
            reference = Path(sys.argv[2]) if len(sys.argv) > 2 else matrix_source("V22", v22, tmp)
            profile = Path(sys.argv[3]) if len(sys.argv) > 3 else Path("verity/resultsV23/profile.csv")
            main(reference, profile, v23=True)
        elif sys.argv[1:] == ["--v19"]:
            v18 = "8120c5720e82289d7ddfc09293fdb65915dc96ae"
            main(matrix_source("V18", v18, tmp), Path("verity/resultsV19/profile.csv"),
                 matrix_source("V19", v19, tmp))
        else:
            profile = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("verity/resultsV20/profile.csv")
            reference = Path(sys.argv[1]) if len(sys.argv) > 1 else matrix_source("V19", v19, tmp)
            v20 = "aa9870a521341cbe36f4777510d23ca8a85496b8"
            main(reference, profile, v20_source=matrix_source("V20", v20, tmp))
