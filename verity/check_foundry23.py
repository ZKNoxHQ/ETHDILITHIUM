#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare Forge case names and counts across complete, possibly sharded runs."""
from collections import Counter
from pathlib import Path
import re
import sys


def cases(log):
    text = log.read_text()
    totals = re.findall(r"^Ran (\d+) test suites? in .+?: (\d+) tests? passed, "
                        r"0 failed, 0 skipped \(\d+ total tests?\)$", text, re.M)
    assert totals and "[FAIL" not in text and "[SKIP" not in text, log
    suite = None
    ids = Counter()
    for line in text.splitlines():
        if line.startswith("Ran ") and " for " in line:
            suite = line.split(" for ", 1)[1]
        elif line.startswith("[PASS] "):
            assert suite
            case = re.split(r" \((?:gas|runs): ", line[7:])[0]
            ids[suite, case] += 1
    assert ids and set(ids.values()) == {1}, (log, ids.most_common(3))
    assert len(ids) == sum(int(n) for _, n in totals)
    suites = len({suite for suite, _ in ids})
    assert suites == sum(int(n) for n, _ in totals)
    print(f"{log.name}: {len(ids)} cases in {suites} suites, zero failures or skips")
    return ids


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    root = Path(__file__).resolve().parent
    archived = root / "resultsV23/extras"
    reference = cases(root / "resultsV22/extras/forge.log")
    assert len(reference) == 313
    paths = [Path(p) for p in sys.argv[1:]]
    known = {suite for suite, _ in reference}
    for log in paths or [archived / "forge.log", archived / "forge-lite.log"]:
        actual = cases(log)
        # Suites added after V23 are counted apart. A suite of the reference
        # must still hold exactly its cases.
        added = Counter({case: n for case, n in actual.items() if case[0] not in known})
        actual -= added
        if added:
            print(f"{log.name}: {len(added)} more cases in {len({suite for suite, _ in added})} suites "
                  "added after V23")
        assert reference == actual, (log, reference - actual, actual - reference)
        assert "SHAKE256 lengths 1404 x 14 helpers, raw states 64" in log.read_text()
    if not paths:
        fuzz = archived / "fuzz-rows.log"
        assert len(cases(fuzz)) == 3 and fuzz.read_text().count("runs: 2048,") == 3
        for level, count in [(65, 10), (87, 2)]:
            kat = cases(archived / f"kat100-{level}.log")
            assert len(kat) == count and not (kat - reference)
    print("Forge case IDs agree with V22")
