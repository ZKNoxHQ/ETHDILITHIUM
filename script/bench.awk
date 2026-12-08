# formats `forge test -vv` of test/benchmarks.t.sol: one line per benchmark
function commas(n,    s, out) {
    s = sprintf("%d", n); out = ""
    while (length(s) > 3) { out = "," substr(s, length(s) - 2) out; s = substr(s, 1, length(s) - 3) }
    return s out
}
/^\[PASS\] test/ { name = $2; sub(/^test/, "", name); sub(/\(\).*/, "", name) }
/^\[FAIL/ { failed = 1; print }
/Gas used:/ { printf "  %-18s %12s\n", name, commas($NF) }
END { if (failed) exit 1 }
