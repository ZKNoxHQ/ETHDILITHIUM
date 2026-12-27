#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Summarize like-for-like execution gas and Osaka transaction receipts."""
import csv
from pathlib import Path
from statistics import mean
import sys


def load(path):
    with path.open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    data = {x["input"]: x for x in rows}
    assert len(data) == len(rows) == 335
    return data


def main(directory):
    execution = load(directory / "execution.csv")
    receipts = load(directory / "receipts.csv")
    assert execution.keys() == receipts.keys()
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["inputs", "meter", "route", "n", "old_mean", "new_mean",
                     "mean_saving", "saving_percent", "min_saving", "max_saving", "lower", "equal", "higher"])
    for label in ("Wallet32", "Digest32", "PQCsignKAT"):
        keys = [k for k in execution if k.startswith(label)]
        assert len(keys) == 100 and all(execution[k]["expected"] == "1" for k in keys)
        for meter, data in (("execution", execution), ("receipt", receipts)):
            for route in ("direct", "proxy"):
                before, after = ([int(data[k][tag + "_" + route]) for k in keys]
                                 for tag in ("previous", "current"))
                saved = [a-b for a, b in zip(before, after)]
                if meter == "receipt":
                    for k, old, new in zip(keys, before, after):
                        row = execution[k]
                        base = int(row["intrinsic"])
                        floor = 21000 + (base - 21000) // 4 * 10
                        assert [old, new] == [max(floor, base + int(row[tag + "_" + route]))
                                              for tag in ("previous", "current")]
                writer.writerow([label, meter, route, len(keys), f"{mean(before):.2f}",
                                 f"{mean(after):.2f}", f"{mean(saved):.2f}",
                                 f"{100 * sum(saved)/sum(before):.4f}", min(saved), max(saved),
                                 sum(x > 0 for x in saved), saved.count(0), sum(x < 0 for x in saved)])


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent / "results")
