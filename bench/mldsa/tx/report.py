# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Tables of the whole-transaction study, from the runs of sweep.py.

    python3 bench/mldsa/tx/report.py OUT

Reads OUT/runs/*.json and writes, next to receipts.csv and deployment.csv:

  best.csv     the cheapest transport of each level under each rule set, and
               the cheapest one of the first release of the front end
  payload.csv  the same choice when the transaction also executes a payload
  proxy.csv    transports called through an ERC-1967 fixture, and the cheapest
               route through it under each rule set
  key_specific.csv
               the cheapest route through the fixture next to the key-specific
               figures of the README of main, which are quoted
  frame.csv    EIP-8141 model: signature and wire key in the proof of a PROOF frame
  reference.csv  model only: a frame transfer under the leanSPHINCS protocol
               verifier, and a transaction calling an ML-DSA precompile priced
               as in EIP-8051
  tables.md    the tables of verity/V25.md, from the files above

The payload and frame tables are computed with txgas.py from the measured
calldata and execution of every call; nothing in them is replayed.
"""
import csv
import json
import math
import sys
from pathlib import Path
from statistics import mean

import txgas
from common import LEVELS, inputs
from mkscen_wire import variant

PAYLOADS = (0, 50_000, 100_000, 200_000, 400_000, 800_000, 1_600_000)
# Cheapest transport of zip 1.0.0 of this release (whole polynomials only, t1 unpacked
# in memory before the transform), from its best.csv: the point this pass starts from.
FIRST = {
    (44, "osaka"): ("v23 direct", 795389.26), (44, "amsterdam"): ("f0", 1022872.00),
    (65, "osaka"): ("e0", 1217157.71), (65, "amsterdam"): ("f2", 1688472.00),
    (87, "osaka"): ("e1", 2061697.20), (87, "amsterdam"): ("f6", 2849688.00),
}
# Execution of its two all-explicit keys under the Amsterdam rules, from its receipts.csv:
# `f0` (10-bit t1) and `e0` (23-bit t1). The same bytes travel as t10b0 and t23b0 here.
FIRST_EXPLICIT = {44: (691872.78, 552546.78), 65: (927872.31, 720008.31), 87: (1337031.96, 1060193.96)}
# Key-specific verifiers, which compile the key into contracts: figures published in the README
# of main at 37b6312 for the branch keyspecific2 at 78d1298 (2026-12-23). Quoted, not measured
# here. Layout, mean receipt of a standalone transaction through a cold ERC-1967 proxy,
# deployment gas per key, and the transactions per key that README gives to recover it against
# the expanded key when both verifiers are deployed. The Amsterdam entries are its Bogota rows.
KEY_SPECIFIC = {
    (44, "osaka"): ("DFQ44X2", 484859, 11258331, 36), (44, "amsterdam"): ("DFQ44G3", 466621, 80280898, 75),
    (65, "osaka"): ("DFQ65X2", 566231, 19023757, 24), (65, "amsterdam"): ("DFQ65G3", 547637, 136420454, 65),
    (87, "osaka"): ("DFQ87X2", 747298, 29640323, 19), (87, "amsterdam"): ("DFQ87G3", 724691, 212354757, 55),
}
# gas an account spends in its VERIFY frame to test the claim against a stored
# hash and approve: one cold SLOAD, HASCLAIM, APPROVE (model)
VERIFY_FRAME_GAS = 2_500
# A single-contract verifier no longer opens the helper and the two kernels, nor
# the verifier behind the front end, and the proof frame pays the access of its
# own target.
PURE_ACCOUNTS = {"v23": 3, "wire": 4}


def load(out, level, rules):
    calls = {}
    for kind in ("v23", "wire"):
        doc = json.loads((out / "runs" / f"{kind}-{level}-{rules}.json").read_text())
        for c in doc["calls"]:
            calls.setdefault(c["label"], []).append(c)
        if kind == "wire":
            deploys = doc["deploys"]
    return calls, deploys


def total(rule, calls, payload=0):
    return mean(rule(c["len"], c["zeros"], c["exec"] + payload)[0] for c in calls)


def transports(calls):
    """Routes whose key travels in the calldata of the transaction, called directly."""
    return [k for k in calls if k == "v23 direct" or (k.startswith("wire ") and not k.endswith("proxy"))]


def write(path, header, rows):
    with open(path, "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(header)
        w.writerows(rows)


def references():
    """Points of comparison under the same rules. Nothing here is measured."""
    rows = []

    def transfer(name, verifier, k, m, proof_bytes, limit):
        key = bytes(k - 20) + b"\x11" * 20 if k == 32 else b"\x11" * k
        proof = txgas.frame(txgas.PROOF, verifier, limit, bytes([k, m]) + key + bytes(m) + b"\x22" * proof_bytes)
        verify = txgas.frame(txgas.VERIFY, None, 50_000, b"", flags=3)
        send = txgas.frame(txgas.SENDER, b"\x33" * 20, 10_000, b"", value=10**12)
        # 2,500 and 3,000: what the approval and the transfer frames are taken to spend;
        # they do not show in a floor-bound total
        used, floor, standard = txgas.frame_tx([proof, verify, send], used=[limit, VERIFY_FRAME_GAS, 3_000])
        assert used == floor
        rows.append([name, used, floor, standard])

    transfer("frame transfer, leanSPHINCS verifier (6,772-byte signature)", txgas.LEANSPHINCS_VERIFIER, 40, 40,
             6_772, 23_600)
    # EIP-8051 at 255a0b1: input = 32-byte message, signature, FIPS 204 key; 17,000 and 27,000 gas
    for name, size, gas in (("ML-DSA-65", 5_293, 17_000), ("ML-DSA-87", 7_251, 27_000)):
        used, floor = txgas.amsterdam(size, 0, gas)
        rows.append([f"type-2 call of an EIP-8051 precompile, {name} ({size} bytes)", used, floor,
                     15_000 + txgas.standard(size, 0) + gas])
    return rows


def _read(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f))


def _n(x, digits=2):
    """1234567.5 -> 1,234,567.50; whole numbers without decimals."""
    v = float(x)
    return f"{v:,.0f}" if v == int(v) else f"{v:,.{digits}f}"


def _table(header, rows, right=1):
    lines = ["| " + " | ".join(header) + " |",
             "|" + "|".join("---" if i < right else "---:" for i in range(len(header))) + "|"]
    lines += ["| " + " | ".join(str(c) for c in r) + " |" for r in rows]
    return "\n".join(lines) + "\n"


def tables(out):
    """Markdown of the report tables. Every figure comes from the CSV files of `out`."""
    receipts = _read(out / "receipts.csv")
    deployment = _read(out / "deployment.csv")
    best = _read(out / "best.csv")
    payload = _read(out / "payload.csv")
    proxy = _read(out / "proxy.csv")
    frame = _read(out / "frame.csv")
    reference = _read(out / "reference.csv")

    def row(level, rules, route):
        return next(r for r in receipts if (r["level"], r["rules"], r["route"]) == (str(level), rules, route))

    def bound(r):
        return f"{r['floor_bound']}/{r['n']}"

    parts = []
    rows = []
    for level in (44, 65, 87):
        o, a = row(level, "osaka", "v23 direct"), row(level, "amsterdam", "v23 direct")
        op, ap = row(level, "osaka", "v23 proxy"), row(level, "amsterdam", "v23 proxy")
        rows.append([f"ML-DSA-{level}", _n(a["calldata_bytes"]), _n(o["execution_mean"]), _n(o["receipt_mean"]),
                     _n(a["execution_mean"]), _n(ap["execution_mean"]), _n(a["before_floor_mean"]),
                     _n(a["receipt_mean"]), bound(a),
                     f"{float(a['receipt_mean']) / float(o['receipt_mean']):.2f}"])
        assert a["receipt_mean"] == ap["receipt_mean"] and bound(a) == bound(ap) == "100/100"
    parts.append(("v23", _table(["Level", "Calldata, bytes", "Osaka execution", "Osaka receipt",
                                 "Amsterdam execution", "through ERC-1967", "Amsterdam before floor",
                                 "Amsterdam receipt", "At the floor", "Ratio"], rows)))

    rows = []
    for b in best:
        rows.append([f"ML-DSA-{b['level']}", b["rules"].capitalize(), _n(b["v23_receipt"]), b["route"],
                     _n(b["calldata_bytes"]), _n(b["execution_mean"]), _n(b["receipt_mean"]),
                     f"{float(b['change_percent']):+.2f} %", f"{b['floor_bound']}/100"])
    parts.append(("best", _table(["Level", "Rules", "V23 receipt", "Cheapest route", "Calldata, bytes",
                                  "Execution", "Receipt", "Change", "At the floor"], rows, right=2)))

    rows = []
    for b in best:
        if b["rules"] != "amsterdam":
            continue
        rows.append([f"ML-DSA-{b['level']}", b["first_route"], _n(b["first_receipt"]), b["route"],
                     _n(b["receipt_mean"]), _n(b["receipt_min"]), _n(b["receipt_max"]),
                     f"{float(b['change_from_first_percent']):+.2f} %"])
    parts.append(("first", _table(["Level", "Zip 1.0.0: route", "receipt", "This release: route", "receipt, mean",
                                   "least", "most", "Change"], rows)))

    rows = []
    for level in (44, 65, 87):
        f0, e0 = FIRST_EXPLICIT[level]
        t10 = float(row(level, "amsterdam", "wire t10b0")["execution_mean"])
        t23 = float(row(level, "amsterdam", "wire t23b0")["execution_mean"])
        rows.append([f"ML-DSA-{level}", _n(e0), _n(t23), _n(t23 - e0), _n(f0), _n(t10), _n(t10 - f0)])
    parts.append(("explicit", _table(["Level", "23-bit t1: zip 1.0.0", "this release", "difference",
                                      "10-bit t1: zip 1.0.0", "this release", "difference"], rows)))

    for level in (44, 65, 87):
        rows = []
        cheapest = next(b for b in best if (b["level"], b["rules"]) == (str(level), "amsterdam"))["route"]
        centre = int(cheapest.split("b")[1])
        names = [r["route"] for r in receipts if r["level"] == str(level) and r["rules"] == "amsterdam"
                 and r["route"].startswith("wire ") and not r["route"].endswith("proxy")]
        for name in names:
            form, blocks = name[5:].split("b")
            # the 23-bit t1 at no block and around its balance; the 10-bit t1 at no block,
            # every fourth count and the counts around the cheapest one
            if form == "t10" and int(blocks) % 4 and abs(int(blocks) - centre) > 2:
                continue
            a = row(level, "amsterdam", name)
            rows.append([name[5:], _n(a["calldata_bytes"]), _n(a["execution_mean"]), _n(a["before_floor_mean"]),
                         _n(a["floor_mean"]), _n(a["receipt_mean"]), bound(a)])
        parts.append((f"split{level}", _table(["Transport", "Calldata, bytes", "Execution", "Before floor", "Floor",
                                               "Amsterdam receipt", "At the floor"], rows)))

    rows = []
    for level in (44, 65, 87):
        cheapest = next(b for b in best if (b["level"], b["rules"]) == (str(level), "amsterdam"))["route"]
        # no block, one block, the last counts of the 23-bit t1, and the Amsterdam choice
        for name in dict.fromkeys(("wire t23b0", "wire t23b1", "wire t23b8", "wire t23b9", "wire t10b0",
                                   "wire t10b1", cheapest)):
            o = row(level, "osaka", name)
            rows.append([f"ML-DSA-{level}", name[5:], _n(o["calldata_bytes"]), _n(o["execution_mean"]),
                         _n(o["before_floor_mean"]), _n(o["floor_mean"]), _n(o["receipt_mean"]), bound(o)])
    parts.append(("osaka", _table(["Level", "Transport", "Calldata, bytes", "Execution", "Before floor", "Floor",
                                   "Osaka receipt", "At the floor"], rows, right=2)))

    rows = []
    for p in PAYLOADS:
        line = [_n(p)]
        for level in (44, 65, 87):
            r = next(x for x in payload if (x["level"], x["rules"], x["payload_execution"]) ==
                     (str(level), "amsterdam", str(p)))
            line += [r["route"], _n(r["total"]), f"{float(r['change_percent']):+.2f} %"]
        rows.append(line)
    parts.append(("payload", _table(["Payload execution", "44: route", "total", "change", "65: route", "total",
                                     "change", "87: route", "total", "change"], rows)))

    rows = [[f"ML-DSA-{r['level']}", r["route"], _n(r["direct_receipt"]), _n(r["proxy_execution"]),
             _n(r["proxy_receipt"]), f"{r['floor_bound']}/100"] for r in proxy if r["rules"] == "amsterdam"]
    parts.append(("proxy", _table(["Level", "Transport", "Called directly", "Execution through ERC-1967",
                                   "Receipt through ERC-1967", "At the floor"], rows, right=2)))

    rows = [[f"ML-DSA-{r['level']}", r["rules"].capitalize(),
             "expanded key" if r["route"] == "v23" else r["route"][5:], _n(r["v23_proxy_receipt"]),
             _n(r["calldata_bytes"]), _n(r["execution_mean"]), _n(r["receipt_mean"]),
             f"{float(r['change_percent']):+.2f} %", f"{r['floor_bound']}/100"]
            for r in _read(out / "proxy_cheapest.csv")]
    parts.append(("proxycheapest", _table(["Level", "Rules", "Cheapest route", "V23 through ERC-1967", "Calldata, bytes",
                                           "Execution", "Receipt through ERC-1967", "Change", "At the floor"], rows,
                                          right=3)))

    rows = [[f"ML-DSA-{r['level']}", r["rules"].capitalize(), r["layout"], _n(r["key_specific_receipt"]),
             _n(r["deployment_per_key"]), _n(r["v23_proxy_receipt"]), r["break_even_v23"], _n(r["wire_proxy_receipt"]),
             _n(r["saved_against_wire"]), r["break_even_wire"]] for r in _read(out / "key_specific.csv")]
    parts.append(("keyspecific", _table(["Level", "Rules", "Layout", "Key in code: receipt", "deployment per key",
                                         "Expanded key: receipt", "transactions to break even", "Wire key: receipt",
                                         "saved per transaction", "transactions to break even"], rows, right=3)))

    rows = []
    for contract in ("helper", "verifier44", "verifier65", "verifier87", "wire"):
        o = next(d for d in deployment if d["contract"] == contract and d["rules"] == "osaka")
        a = next(d for d in deployment if d["contract"] == contract and d["rules"] == "amsterdam")
        rows.append([contract, _n(o["init_bytes"]), _n(o["gas"]), _n(a["gas"]), _n(a["state_gas"]),
                     f"{float(a['gas']) / float(o['gas']):.2f}"])
    parts.append(("deployment", _table(["Creation", "Creation code, bytes", "Osaka", "Amsterdam", "of which state gas",
                                        "Ratio"], rows)))

    rows = [[f"ML-DSA-{r['level']}", r["route"], _n(r["proof_bytes"]), _n(r["proof_frame_limit"]),
             _n(r["standard_side"]), _n(r["floor"]), _n(r["frame_tx_gas"]), _n(r["type2_receipt"])] for r in frame]
    parts.append(("frame", _table(["Level", "Key in the proof", "Proof, bytes", "PROOF frame limit", "Standard side",
                                   "Floor", "Frame transaction", "Type-2 receipt"], rows, right=2)))

    rows = [[r["case"], _n(r["gas"]), _n(r["floor"]), _n(r["standard_side"])] for r in reference]
    parts.append(("reference", _table(["Case", "Gas", "Floor", "Standard side"], rows)))
    return "\n".join(f"<!-- {name} -->\n{text}" for name, text in parts)


def main():
    out = Path(sys.argv[1])
    best, payload, proxies, cheapest_proxy, frames = [], [], [], [], []
    for level in (44, 65, 87):
        for rules, rule in (("osaka", txgas.osaka), ("amsterdam", txgas.amsterdam)):
            calls, _ = load(out, level, rules)
            v23 = total(rule, calls["v23 direct"])
            for p in PAYLOADS:
                costs = {k: total(rule, calls[k], p) for k in transports(calls)}
                name = min(costs, key=costs.get)
                row = [level, rules, p, f"{total(rule, calls['v23 direct'], p):.2f}", name, f"{costs[name]:.2f}",
                       f"{100 * (costs[name] / total(rule, calls['v23 direct'], p) - 1):.2f}"]
                payload.append(row)
                if p == 0:
                    c = calls[name]
                    first_route, first = FIRST[level, rules]
                    best.append([level, rules, f"{v23:.2f}", name, f"{mean(x['len'] for x in c):.1f}",
                                 f"{mean(x['exec'] for x in c):.2f}", f"{costs[name]:.2f}",
                                 min(x["receipt"] for x in c), max(x["receipt"] for x in c),
                                 f"{100 * (costs[name] / v23 - 1):.2f}",
                                 sum(x["receipt"] == x["floor"] for x in c),
                                 first_route, f"{first:.2f}", f"{100 * (costs[name] / first - 1):.2f}"])
                    cheapest_name = name
            # Through the ERC-1967 fixture: the routes replayed that way, then the cheapest of
            # them, V23 included.
            through = {"v23 proxy": total(rule, calls["v23 proxy"])}
            for label in [k for k in calls if k.endswith(" proxy") and k.startswith("wire ")]:
                c = calls[label]
                through[label] = total(rule, c)
                proxies.append([level, rules, label[5:-6], f"{total(rule, calls[label[:-6]]):.2f}",
                                f"{mean(x['exec'] for x in c):.2f}", f"{through[label]:.2f}",
                                sum(x["receipt"] == x["floor"] for x in c)])
            name = min(through, key=through.get)
            c = calls[name]
            cheapest_proxy.append([level, rules, f"{through['v23 proxy']:.2f}", name[:-6],
                                   f"{mean(x['len'] for x in c):.1f}", f"{mean(x['exec'] for x in c):.2f}",
                                   f"{through[name]:.2f}", f"{100 * (through[name] / through['v23 proxy'] - 1):.2f}",
                                   sum(x["receipt"] == x["floor"] for x in c)])
            if rules != "amsterdam":
                continue
            # EIP-8141: proof = signature || wire key, claim = two lengths, key hash, 32 zero bytes
            rows = inputs(level)
            for label in dict.fromkeys(("v23 direct", "wire t23b0", "wire t10b0", cheapest_name)):
                assert len(calls[label]) == len(rows)
                gas, sizes, limits, standards, floors = [], [], [], [], []
                for c, key in zip(calls[label], rows):
                    key_bytes = LEVELS[level]["key"] if label == "v23 direct" else len(variant(level, key, label[5:]))
                    proof_bytes = LEVELS[level]["sig"] + key_bytes
                    limit = c["exec"] - (PURE_ACCOUNTS[label.split()[0]] - 1) * txgas.COLD_ACCOUNT_ACCESS
                    proof = txgas.frame(txgas.PROOF, b"\x11" * 20, limit,
                                        bytes([32, 32]) + b"\x22" * 32 + bytes(32) + b"\x33" * proof_bytes)
                    verify = txgas.frame(txgas.VERIFY, None, 50_000, b"", flags=3)
                    used, floor, standard = txgas.frame_tx([proof, verify], used=[limit, VERIFY_FRAME_GAS])
                    gas.append(used)
                    sizes.append(proof_bytes)
                    limits.append(limit)
                    standards.append(standard)
                    floors.append(floor)
                frames.append([level, label, f"{mean(sizes):.1f}", f"{mean(limits):.2f}", f"{mean(standards):.2f}",
                               f"{mean(floors):.2f}", f"{mean(gas):.2f}", f"{total(rule, calls[label]):.2f}"])
    write(out / "best.csv", ["level", "rules", "v23_receipt", "route", "calldata_bytes", "execution_mean",
                             "receipt_mean", "receipt_min", "receipt_max", "change_percent", "floor_bound",
                             "first_route", "first_receipt", "change_from_first_percent"], best)
    write(out / "payload.csv", ["level", "rules", "payload_execution", "v23_total", "route", "total",
                                "change_percent"], payload)
    write(out / "proxy.csv", ["level", "rules", "route", "direct_receipt", "proxy_execution", "proxy_receipt",
                              "floor_bound"], proxies)
    write(out / "proxy_cheapest.csv", ["level", "rules", "v23_proxy_receipt", "route", "calldata_bytes",
                                       "execution_mean", "receipt_mean", "change_percent", "floor_bound"],
          cheapest_proxy)
    stored = []
    for level, rules, v23, _, _, _, wire, _, _ in cheapest_proxy:
        layout, receipt, per_key, published = KEY_SPECIFIC[level, rules]
        against_v23 = math.ceil(per_key / (float(v23) - receipt))
        assert against_v23 == published, (level, rules, against_v23, published)
        saved = float(wire) - receipt
        stored.append([level, rules, layout, receipt, per_key, v23, against_v23, wire, f"{saved:.2f}",
                       math.ceil(per_key / saved)])
    write(out / "key_specific.csv", ["level", "rules", "layout", "key_specific_receipt", "deployment_per_key",
                                     "v23_proxy_receipt", "break_even_v23", "wire_proxy_receipt", "saved_against_wire",
                                     "break_even_wire"], stored)
    write(out / "frame.csv", ["level", "route", "proof_bytes", "proof_frame_limit", "standard_side", "floor",
                              "frame_tx_gas", "type2_receipt"], frames)
    write(out / "reference.csv", ["case", "gas", "floor", "standard_side"], references())
    (out / "tables.md").write_text(tables(out))
    for name in ("best", "payload", "proxy", "proxy_cheapest", "key_specific", "frame", "reference"):
        print(f"== {name}.csv")
        print((out / f"{name}.csv").read_text())


if __name__ == "__main__":
    main()
