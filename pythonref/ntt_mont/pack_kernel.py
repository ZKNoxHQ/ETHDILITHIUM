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


def pack_creation(source, *, literal_weight=1):
    """Same format, with dynamic programming for estimated deploy gas.
    Include 4/16 for zero/nonzero bytes and 3 per MCOPY word. Token
    overhead approximates the literal and reference decoder paths.
    A weight above one favors smaller initcode at the cost of more copies.
    """
    data = bytes(source)
    n = len(data)
    assert n < 65536
    price = [0]
    for b in data:
        price.append(price[-1] + literal_weight * (16 if b else 4))
    cost = [0] * (n + 1)
    token = [None] * n
    for i in reversed(range(n)):
        best, size = min((cost[j] + price[j] - price[i] + 130 + 3*((j-i+31)//32), j-i)
                         for j in range(i+1, min(i+127, n)+1))
        token[i], cost[i] = (size, None), best
        if n-i < 4:
            continue
        pos = data.find(data[i:i+4], 0, i)
        if pos < 0:
            continue
        # Find one longest earlier match. All shorter prefixes of it
        # are also legal nonoverlapping copies.
        low, high = 4, min(131, n-i)
        while low < high:
            mid = (low+high+1)//2
            match = data.find(data[i:i+mid], 0, i)
            if match < 0:
                high = mid-1
            else:
                low, pos = mid, match
        overhead = 181 - 12 * (int(pos < 256) + int(pos % 256 == 0))
        for size in range(4, low+1):
            candidate = cost[i+size] + overhead + 3*((size+31)//32)
            if candidate < best:
                best = candidate
                token[i] = size, pos
        cost[i] = best
    packed = bytearray()
    i = 0
    while i < n:
        size, pos = token[i]
        if pos is None:
            packed.append(size)
            packed.extend(data[i:i+size])
        else:
            assert pos+size <= i and data[pos:pos+size] == data[i:i+size]
            packed.append(124+size)
            packed.extend(pos.to_bytes(2, "big"))
        i += size
    return bytes(packed)
