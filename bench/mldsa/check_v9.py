#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the V8 baseline with the archive and summarize V9 proxy budgets."""
from pathlib import Path
import sys

from check_v8 import budget_writer, check_deployments, check_level, verity


def check_baseline(root, baseline):
    # Reproduce every deployment measurement, including fresh helper creation.
    for new, old in zip(check_deployments(root), check_deployments(baseline), strict=True):
        expected = [r for r in old if r["version"] == "current"]
        reference = [dict(r, version="current") for r in new if r["version"] == "previous"]
        assert reference == expected, (reference, expected)

    writer = budget_writer()
    for level in (44, 65, 87):
        paired = baseline / str(level)
        check_level(root, level, paired, paired / "digests.csv", writer)


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else verity / "resultsV9"
    check_baseline(target, verity / "resultsV8")
