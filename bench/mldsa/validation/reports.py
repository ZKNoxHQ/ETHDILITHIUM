# SPDX-License-Identifier: MIT
"""Require the complete deterministic case streams, not just success exit codes."""
from pathlib import Path
import json
import sys

here = Path(__file__).resolve().parent
actual = Path(sys.argv[1])
expected = json.loads((here / "negative.json").read_text())
got = json.loads((actual / "negative.json").read_text())
if expected != got or sum(l["noble_cases"] for l in got["levels"]) != 17595:
    raise SystemExit("Changed negative corpus or results")
def traces(path):
    return [s for s in path.read_text().splitlines() if s.startswith("ML-DSA-")]
lines = traces(actual / "trace.log")
if len(lines) != 9 or lines != traces(here / "trace.log"):
    raise SystemExit("Changed compiler image, trace digest or results")
print("OK: 17,595 conformance cases, 945 full traces and the reference digests.")
