"""Generate the shared Lean and Solidity example fixtures from Noble 0.5.4."""
import json
from pathlib import Path
from subprocess import check_output

examples = json.loads(check_output(["node", "bench/mldsa/trace/noble.mjs", "--examples"]))
assert [v["level"] for v in examples] == [44, 65, 87]
for v in examples:
    level = str(v["level"])
    file = Path("out/inputs", level, f"mldsa{level}_vectors.json")
    kat = json.loads(file.read_text())["vectors"][0]
    for key in ["pk", "msg", "sig", "ctx"]:
        assert kat[key] == "0x" + v[key]
    assert v["sig"].startswith(v["c2"])
    fixture = {k: "0x"+v[k] for k in ("sig", "msg", "pk", "mu", "w1", "c2", "ctx")}
    fixture["blob"] = kat["blob"]
    fixture["challenge"] = [int(x) % 8380417 for x in v["c"]]
    Path(f"test/KAT/noble{level}.json").write_text(json.dumps(fixture, indent=2)+"\n")
    print("Matched KAT 0 and Noble components for ML-DSA-"+level)
