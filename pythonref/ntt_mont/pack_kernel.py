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


def pack_creation(source, *, overhead=195):
    """Emit u16 literal size, u16 match offset, u8 match size, literal.
    The match names a completed slice in the uncompressed image. Empty
    copies are legal. Optimize a dynamic estimate of transaction gas.
    """
    data = bytes(source)
    n = len(data)
    assert n < 65536
    price = [0]
    for b in data:
        price.append(price[-1] + (16 if b else 4))
    # A token may consume an arbitrarily large literal prefix. Carry
    # the best later match backwards instead of enumerating all literal
    # lengths. Each additional block of 32 bytes costs 3 gas.
    # Keep the original estimate for archived SHAKE images.
    # Matrix and fused seeds select 180 based on the Osaka replays.
    cost = [0] * (n + 1)
    token = [None] * n
    best, at, size, pos = price[n] + overhead - 48, n, 0, 0
    for i in reversed(range(n)):
        if (at-i) % 32 == 1:
            best += 3
        if at-i == 256:
            best += 12
        if n-i >= 8:
            where = data.find(data[i:i+8], 0, i)
            if where >= 0:
                lo, hi = 8, min(i, n-i, 255)
                while lo < hi:
                    mid = (lo+hi+1)//2
                    match = data.find(data[i:i+mid], 0, i)
                    if match < 0:
                        hi = mid-1
                    else:
                        lo, where = mid, match
                fixed = overhead - 12 * (int(where < 256) + int(where % 256 == 0))
                for k in range(8, lo+1):
                    candidate = price[i] + cost[i+k] + fixed + 3*((k+31)//32)
                    if k < 256:
                        candidate -= 12
                    if candidate < best:
                        best, at, size, pos = candidate, i, k, where
        token[i] = at, size, pos
        cost[i] = best - price[i]
    out = bytearray()
    i = count = 0
    while i < n:
        at, size, pos = token[i]
        assert pos + size <= at and data[pos:pos+size] == data[at:at+size]
        for x in (at-i, pos):
            out.extend(x.to_bytes(2, 'big'))
        out.append(size)
        count += 1
        out.extend(data[i:at])
        i = at + size
    if count % 2:
        out.extend(bytes(5))
    return bytes(out)
