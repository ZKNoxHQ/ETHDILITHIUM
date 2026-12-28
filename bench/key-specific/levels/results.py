"""Reconcile raw receipts and compute per-key and fresh-deployment crossovers."""

import json, csv, sys
from pathlib import Path

logs = Path(__file__).resolve().parent / "logs"


def read(name):
    return json.loads((logs / (name + ".json")).read_text())


def threshold(cost, delta):
    assert delta > 0 and cost > 0
    n = (cost + delta - 1) // delta
    assert (n - 1) * delta < cost <= n * delta
    return n


def summary(fork, l):
    data = read(fork + str(l))
    assert data["fork"] == fork and data["level"] == l
    rows = data["samples"]
    anvil = read("anvilDFX" + str(l))
    assert len(rows) == len(anvil) == 100
    v20, sha, ref, impl = data["deployed"]
    for i, r in enumerate(rows):
        assert r["count"] == anvil[i]["count"] == i
        assert sum(r["rows"]) == r["install"] and len(r["rows"]) == int(str(l)[0])
        x, y = r["generic"], r["dfx"]
        assert x["exec"] > y["exec"] and x["receipt"] > y["receipt"]
        assert x["bytes"] - y["bytes"] == (21216 if l == 44 else 67680)
        assert y["receipt"] == y["exec"] + y["intrinsic"]
        assert x["receipt"] >= x["exec"] + x["intrinsic"]
        if fork == "Osaka":
            assert (
                y["receipt"] == anvil[i]["receipt"]
                and y["exec"] == anvil[i]["execution"]
            )
    total = lambda path, metric: sum(r[path][metric] for r in rows)
    setup = sum(r["install"] for r in rows)
    x, y = [total(p, "exec") for p in ["generic", "dfx"]]
    a, b = [total(p, "receipt") for p in ["generic", "dfx"]]
    delta = a - b
    return dict(
        level=l,
        fork=fork,
        generic_exec=x / 100,
        dfx_exec=y / 100,
        exec_saved=(x - y) / 100,
        generic_tx=a / 100,
        dfx_tx=b / 100,
        tx_saved=delta / 100,
        saved_percent=round(100 * delta / a, 2),
        key=setup / 100,
        implementation=impl,
        helper=sha,
        first_key=(setup + 100 * (impl + sha)) / 100,
        shared_tx=threshold(setup, delta),
        both_fresh_tx=threshold(setup + 100 * (impl + sha - v20 - ref), delta),
        generic_sunk_tx=threshold(setup + 100 * (impl + sha), delta),
    )


rows = [summary(f, l) for l in [44, 87] for f in ["Osaka", "Bogota"]]
w = csv.DictWriter(sys.stdout, fieldnames=rows[0], lineterminator="\n")
w.writeheader()
w.writerows(rows)
