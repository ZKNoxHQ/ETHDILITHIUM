"""Summarize like-for-like verification calls separately from their transaction receipts."""
import csv
from pathlib import Path
import re
from statistics import mean
import sys


def read(path):
    with path.open() as stream:
        return list(csv.DictReader(stream))


def report(root, levels=(44, 65, 87)):
    for level in levels:
        folder = root / str(level)
        rows = read(folder / "execution.csv")
        receipts = read(folder / "receipts.csv")
        assert len(rows) == len(receipts) == 335
        assert [x["input"] for x in rows] == [x["input"] for x in receipts]
        assert sum(x["expected"] == "0" for x in rows) == 19
        assert rows[0]["input"] == "setKey"
        for name, prefix in [
            ("wallet", "Wallet32 "), ("digest", "Digest32 "), ("KAT", "PQCsignKAT"), ("setKey", "setKey")
        ]:
            group = [i for i, row in enumerate(rows) if row["input"].startswith(prefix)]
            assert len(group) == (1 if name == "setKey" else 100)
            for path in ("direct", "proxy"):
                for metric, data in (("execution", rows), ("receipt", receipts)):
                    old, new = (
                        [int(data[i][version + "_" + path]) for i in group]
                        for version in ("previous", "current")
                    )
                    delta = [a - b for a, b in zip(old, new)]
                    yield [
                        level, name, path, metric, len(group), f"{mean(old):.2f}", f"{mean(new):.2f}",
                        f"{mean(delta):.2f}", f"{100 * mean(delta) / mean(old):.2f}",
                        min(delta), max(delta), sum(x > 0 for x in delta), sum(x < 0 for x in delta),
                    ]


def deployments(root, levels):
    with (root / "deployment.csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["level", "version", "osaka_creation_gas", "init_with_argument",
                         "runtime", "matrix", "forward", "runtime_total",
                         "fresh_helper_gas", "fresh_verifier_gas", "fresh_total_gas"])
        for level in levels:
            log = (root / str(level) / "upgrade.log").read_text()
            assert "Matched 1340 transaction receipts and eth_call results" in log
            sizes = re.findall(r"^(previous|current) runtime bytes (\d+) creation gas (\d+)\n"
                               r"initcode bytes with argument (\d+)\n"
                               r"matrix runtime bytes (\d+) .*\nforward runtime bytes (\d+) ",
                               log, re.MULTILINE)
            assert [v[0] for v in sizes] == ["previous", "current"]
            for name, runtime, predicted, init, matrix, forward in sizes:
                # Check the contract-creation transaction as well as both call routes.
                [receipt] = re.findall(rf"^{name} creation gas (\d+)$", log, re.MULTILINE)
                assert predicted == receipt
                total = int(runtime) + int(matrix) + int(forward)
                fresh = re.findall(rf"^{name} fresh CREATE helper (\d+) verifier (\d+) total (\d+)$",
                                   log, re.MULTILINE)
                if fresh:
                    [(helper, verifier, combined)] = fresh
                    assert int(helper) + int(verifier) == int(combined)
                else:
                    assert "Current implementation uses packed SHAKE" not in log
                    helper = verifier = combined = ""
                writer.writerow([level, name, receipt, init, runtime, matrix, forward, total,
                                 helper, verifier, combined])
                print(level, name, "creation gas", receipt, "initcode bytes", init,
                      "deployed bytes including kernels", total)


if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("out/validation")
    levels = (44, 87) if sys.argv[2:] == ["--4487"] else (44, 65, 87)
    if len(levels) == 2 or sys.argv[2:] in (["--v8"], ["--v9"], ["--v10"], ["--v11"], ["--v12"], ["--v13"], ["--v14"]):
        deployments(root, levels)
    with (root / "summary.csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["level", "case", "path", "metric", "n", "previous_mean", "current_mean",
                         "saved_mean", "saved_percent", "min_saved", "max_saved", "improved", "regressed"])
        for row in report(root, levels):
            writer.writerow(row)
            if row[1] == "wallet":
                print(f"{row[0]} {row[2]:6} {row[3]:9} {row[5]} -> {row[6]}  saved {row[7]} ({row[8]}%)")
