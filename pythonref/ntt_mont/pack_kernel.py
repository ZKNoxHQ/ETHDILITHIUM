# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
# Pack repeated byte sequences for the constructor only. A byte below
# 128 gives a literal length. Larger bytes copy (tag-124) bytes from
# the absolute 16-bit offset that follows. All references are backwards
# to complete earlier fragments, compatible with MCOPY's memmove semantics.
def pack(source, threshold=8):
    assert 4 <= threshold <= 127
    out = bytearray()
    start = i = 0

    def flush(end):
        nonlocal start
        while start < end:
            n = min(end - start, 127)
            out.append(n)
            out.extend(source[start : start + n])
            start += n

    while i < len(source):
        n = min(131, len(source) - i)
        where = source.find(source[i : i + threshold], 0, i)
        if where == -1 or n < threshold:
            i += 1
            continue
        lo, hi = threshold, n
        while lo < hi:
            m = (lo + hi + 1) // 2
            j = source.find(source[i : i + m], 0, i)
            if j < 0:
                hi = m - 1
            else:
                lo, where = m, j
        flush(i)
        out.append(lo + 124)
        out.extend(where.to_bytes(2, "big"))
        i += lo
        start = i
    flush(i)
    return bytes(out)
