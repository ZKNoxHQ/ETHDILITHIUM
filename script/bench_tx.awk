# formats `forge test -vv --match-test test_gasPerVerification`: one line per parameter set
function commas(n,    s, out) {
    s = sprintf("%d", n); out = ""
    while (length(s) > 3) { out = "," substr(s, length(s) - 2) out; s = substr(s, 1, length(s) - 3) }
    return s out
}
/^Ran .* for test\// { set = "ML-DSA-44"; if ($0 ~ /65/) set = "ML-DSA-65"; if ($0 ~ /87/) set = "ML-DSA-87" }
/^\[FAIL/ { failed = 1; print }
/calldata bytes [0-9]/ { bytes = $3 }
/calldata gas [0-9]/ { cd = $3; ex = $5 }
/transaction total/ { rows[set] = sprintf("  %-10s %10s %12s %12s %12s", set, commas(bytes), commas(ex), commas(cd), commas($3)) }
END {
    printf "  %-10s %10s %12s %12s %12s\n", "", "calldata B", "execution", "calldata", "total"
    n = split("ML-DSA-44 ML-DSA-65 ML-DSA-87", order, " ")
    for (i = 1; i <= n; i++) if (order[i] in rows) print rows[order[i]]
    if (failed) exit 1
}
