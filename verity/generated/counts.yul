let badCounts := and(or(counts, not(sub(or(counts, 0x808080808080), shr(8, counts)))), 0x808080808080)
