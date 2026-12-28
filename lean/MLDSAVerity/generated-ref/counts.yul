let d := sub(counts, shr(8, counts))
let badCounts := and(or(counts, d), 0x808080808080)
