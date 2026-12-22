"""Recompute the first profitable transaction from paired gas measurements."""
from pathlib import Path
import json

root = Path(__file__).resolve().parent

def load(path):
    return json.loads((root / path).read_text())

for fork in ("Osaka", "Bogota"):
    rows = load(f"fast/logs/{fork}.json")
    generic = load(f"fast/logs/{fork}-generic.json")
    kf = load(f"logs/{fork}.json")
    shared = load(f"fast/logs/{fork}-shared.json")
    shared_delta = sum(int(shared[i]["gasUsed"], 16) for i in [1, 4]) - sum(generic["deploy"])
    n = len(rows)
    assert n == len(generic["samples"]) == len(kf) == 100
    for i, (x, y, z) in enumerate(zip(rows, generic["samples"], kf)):
        assert x["count"] == y["count"] == z["count"] == i
        assert y["bytes"] == 41604 and x["Kinstall"] == z["Kinstall"]
        assert x["Dinstall"] == z["Dinstall"] and x["DFReceipt"] == z["DFReceipt"]
    dfx = sum(x["DFXReceipt"] for x in rows)
    setup = sum(x["Dinstall"] for x in rows)
    print(f"{fork}  DFX setup {setup/n:,.2f}  receipt {dfx/n:,.2f}")
    for name, extra, baseline in [
        ("V22", setup, sum(x["receipt"] for x in generic["samples"])),
        ("V22 incl. fresh shared contracts", setup + shared_delta*n, sum(x["receipt"] for x in generic["samples"])),
        ("KF", setup - sum(x["Kinstall"] for x in rows), sum(x["KFReceipt"] for x in kf)),
    ]:
        saving = baseline - dfx
        assert saving > 0 and extra > 0
        count = (extra + saving - 1) // saving
        assert (count-1)*saving < extra <= count*saving
        print(f"  {name}  receipt {baseline/n:,.2f}  extra {extra/n:,.2f}  saved/tx {saving/n:,.2f}  crossover {count:,}")
