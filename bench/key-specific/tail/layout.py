# SPDX-License-Identifier: MIT
"""Memory map and parameters of the tail layouts.

Every address is a constant, for both verify overloads:

  [0, 2104)        work area of the inline inverse: row output (64 words from
                   24, whole or fragment by fragment), hint mask word at 2072
  2104             return address of the ML-DSA-87 inverse
  STASH            terminal, helper, c_tilde words, the two reply words,
                   row contract addresses, tr
  P                preimage of the final hash: mu, then the w1 rows
  P + mask_off     hint masks (read before the w1 rows that overwrite them)
  ZS = P + pre     forward outputs, 2048 bytes per response, then the challenge;
                   the terminal writes the row input over them
  ZS + siga        copy of c_tilde and the responses, inside the forward area:
                   response i is read before forward output i - 1 reaches it
  T0               transcript, hashed to mu right after decode; the SampleInBall
                   refill, which comes later, may overwrite it
"""

# Row program sizes (rows.py asserts them).
ROW65, ROW44, ROW87 = 16680, 14593, 20225
LEVELS = {
    65: dict(sig=3309, ct=48, zstep=640, zin=644, zpad=4, L=5, K=6, w1=128, pre=832, mask_off=640,
             term=[(0, 12288, 0, 11907)], row_in=11907, row=ROW65),
    44: dict(sig=2420, ct=32, zstep=576, zin=582, zpad=6, L=4, K=4, w1=192, pre=832, mask_off=704,
             term=[(0, 10240, 0, 8192)], row_in=8192, row=ROW44),
    87: dict(sig=4627, ct=64, zstep=640, zin=644, zpad=4, L=7, K=8, w1=128, pre=1088, mask_off=832,
             term=[(8192, 8192, 8192, 8192), (0, 8192, 0, 8192)], row_in=16384, row=ROW87),
}
# G65 and G44 run the terminal in the host frame, in place: Z word 4n + t
# replaces word n of forward output t (kernels.terminal_relocate). Row
# programs follow.
INLINE_TERMINAL = {('G', 65): dict(row_in=13088, row=ROW65), ('G', 44): dict(row_in=8192, row=ROW44 + 9)}

# Two-lane words of the rows: low lane at bit 0, high lane at bit LANE. With
# LANE = 183 the constants of the first two inverse layers fit 12 bytes
# (rows.factors): the cross term of high lanes leaves at 2^256 exactly.
LANE = 183
# 65: a challenge pair word holds c[4n + odd] at bit 0 and c[4n + odd + 2]
# at bit PAIR, 17 bytes above; the t1 pair constant of the row holds its two
# residues at bits 0 and T1, so that both products land in the two lanes.
PAIR = 136
T1 = LANE - PAIR
# The called 65 terminal (X) writes at TERM65 + row offset and returns from there.
TERM65 = 17
RECORD = 58


def z_offset(level, fork, i, group=0):
    """Calldata offset of Z word i in a row input."""
    if (fork, level) in INLINE_TERMINAL:
        return 2048 * (i % 4) + 32 * (i // 4)
    return {65: RECORD * 64 + 3, 44: 0, 87: 8192 * group}[level] + 32 * i


def record65(fork, n):
    """65: row offset of the record of quartet n, 58 bytes for four residues.

    X: records from 0, Z words behind them. G, in place: the records of
    quartets 0 to 33 fill the fifth forward output, which no Z word
    replaces, those of 34 to 63 go above the challenge words still to be
    read. Record n is written at quartet n, when word n of every input has
    been read and words below n have not."""
    if fork == 'G':
        return (8192 + 17 if n < 34 else 10240 + 32 * 34 + 17 - RECORD * 34) + RECORD * n
    return RECORD * n


def challenge_offset(fork, n, odd):
    """65: calldata offset of the pair word (c[4n + odd], c[4n + odd + 2])."""
    return record65(fork, n) + 29 * odd


def challenge_store(fork, n, index):
    """65: row offset of the MSTORE that writes residue c[4n + index]. The
    terminal stores index 1, 3, 0, 2 for n = 63 down to 0: within a pair the
    low residue first, then the high one 17 bytes below, which clears only
    bytes of words that are written later."""
    return record65(fork, n) + {0: 0, 2: -17, 1: 29, 3: 12}[index]


# Rows per contract. X: Osaka, one row per 24,576-byte contract. G: 65,536-byte contracts.
PER = {'X': {65: 1, 44: 1, 87: 1}, 'G': {65: 3, 44: 4, 87: 3}}
# X: the last row has no contract of its own. It is cut in fragments
# (contract, first quartet, end quartet), each behind the row of a child
# contract, as many quartets as fit under the code limit (rows.plan).
FRAGMENTS = {65: [(1, 34, 64), (2, 4, 34), (3, 0, 4)],
             44: [(1, 21, 64), (2, 0, 21)],
             87: [(1, 51, 64), (2, 38, 51), (3, 25, 38), (4, 12, 25), (5, 0, 12)]}
LIMIT = {'X': 24576, 'G': 65536}
SPEC = {'X': 'OSAKA', 'G': 'AMSTERDAM'}
WORK = 2104
RETURN_SLOT = 2104
STASH = 2144


def slab_shape(level, fork):
    """The key as slabs (slab/): what the tail needs, offsets relative to ZS.

      calls    (contract, input offset, input size, output offset, output size), in call order
      copies   (offset of row 0, distance between rows, bytes) for every run of row words
      row0     offset of the row 0 word of each of the 64 quartets
      term     the terminal calls, as in LEVELS
      size     code size of the first key contract, where the directory starts

    65 (slab/gen.py): slabs of 16 quartets, one per contract on Osaka and two
    under the 65,536-byte limit. Slab s owns `region` bytes of the terminal
    output and returns six rows of 16 words over them.

    44 (slab/gen4487.py): a contract owns the records of its quartets and
    returns its four rows over them.

    87: the two terminal calls return the Z words of the two groups in two
    blocks of 8,192 bytes. A contract reads from its first word of the first
    block to its last word of the second, and returns eight rows, more than
    it read. The contracts are called from the last one down and their
    outputs are placed over Z words that have been read (place)."""
    import json
    from pathlib import Path
    slab = Path(__file__).resolve().parent.parent / 'slab'
    if level == 65:
        s = json.loads((slab / 'slab.json').read_text())
        shape = s if fork == 'X' else s['wide']
        units = shape.get('units', 1)
        contracts, span = s['slabs'] // units, s['region'] * units
        return dict(contracts=contracts, size=shape['size'], term=[(0, 12288, 0, s['record'] * 64)],
                    calls=[(c, span * c, span, span * c + s['out'], span - s['region'] + s['out_size']) for c in range(contracts)],
                    copies=[(s['region'] * u + s['out'], s['stride'], 512) for u in range(s['slabs'])],
                    row0=[s['region'] * (n // 16) + s['out'] + 32 * (n % 16) for n in range(64)])
    s = json.loads((slab / f'slab{level}.json').read_text())
    K, record = s['rows'], s['record']
    counts = [nq for nq, _, _ in s['contracts'][fork]]
    stride = [st for _, st, _ in s['contracts'][fork]]
    n = len(counts)
    first = [sum(counts[:c]) for c in range(n)]
    size = [stride[c] * (K - 1) + 32 * counts[c] for c in range(n)]
    if s['groups'] == 1:
        # In place: the rows of a contract over its own records, behind a free word.
        assert all(s['out'] + size[c] <= record * counts[c] for c in range(n))
        ret = [record * q + s['out'] for q in first]
        calls = [(c, record * first[c], record * counts[c], ret[c], size[c]) for c in range(n)]
        term = [(0, 2048 * (s['columns'] + 1), 0, record * 64)]
    else:
        assert s['groups'] == 2 and record == 128 and s['late'] <= 32
        ret = place([record * q for q in first], size)
        span = lambda c: set(range(ret[c], ret[c] + size[c]))
        words = lambda k, g: set(range(8192 * g + record * first[k], 8192 * g + record * (first[k] + counts[k])))
        for c in range(n):
            # Output c covers no word that a contract below c still has to
            # read, in either block, and no other output.
            assert all(not span(c) & words(k, g) for k in range(c) for g in (0, 1)), (level, fork, c, 'unread word')
            assert all(not span(c) & span(k) for k in range(c)), (level, fork, c, 'other output')
        for c in range(1, n):
            # A contract loads its Z words `late` bytes late. Behind the last
            # word of contract c - 1 in the first block, these bytes are the
            # top of the first Z word of contract c, which are zero: no output
            # written before that call, those of c and above, covers that
            # word. Behind its last word of the second block they are past
            # the end of its input.
            head = set(range(record * first[c], record * first[c] + 32))
            assert all(not span(k) & head for k in range(c, n)), (level, fork, c, 'zeros behind a last word')
        calls = [(c, record * first[c], 8192 + record * counts[c], ret[c], size[c]) for c in reversed(range(n))]
        term = LEVELS[level]['term']
    # The generator gives every contract the same distance between rows when
    # the tail copies them with one subroutine (87 on Osaka, for its code size).
    shared = any(stride[c] != 32 * counts[c] + 32 for c in range(n))
    assert not shared or len(set(stride)) == 1
    return dict(contracts=n, size=s['shapes'][s['contracts'][fork][0][2]]['size'], term=term, calls=calls,
                copies=[(ret[c], stride[c], 32 * counts[c]) for c in range(n)], shared=shared,
                row0=[ret[c] + 32 * m for c in range(n) for m in range(counts[c])])


def place(release, size):
    """87 slabs: offsets of the outputs of the key contracts, lowest end first.

    Contract c reads its Z words at release[c] in the first block and at
    8192 + release[c] in the second. The contracts are called from the last
    one down, and a call hands its input over before its output is written,
    so output c may cover any word of contracts c and above. It must leave
    the words of the contracts below and the other outputs alone: it lies
    in [release[c], 8192) or at 8192 + release[c] and above. In the first
    block it also leaves its own first word alone, whose top bytes the
    contract below reads as zeros behind its last word (slab_shape).

    Every choice of the outputs that stay in the first block is tried. In
    each area the outputs are packed by increasing release, which gives the
    lowest end for that choice."""
    n, best = len(size), None
    assert list(release) == sorted(release)
    for low in range(1 << n):
        end, at = [0, 8192], []
        for c in range(n):
            area = 0 if low >> c & 1 else 1
            at.append(max(end[area], 8192 * area + release[c] + (32 if c and not area else 0)))
            end[area] = at[c] + size[c]
        if end[0] <= 8192 and (best is None or (end[1], at) < best):
            best = (end[1], at)
    return best[1]


def layout(level, fork, key='rows', gen=2):
    """key: 'rows' (one program per matrix row) or 'slabs' (slab/).
    gen: 2, or 3 for the G layouts with the forward kernel of deep/ (EIP-8024).
    The memory map and the key contracts do not depend on it."""
    assert gen == 2 or (gen == 3 and fork == 'G')
    c = dict(LEVELS[level])
    c['term_inline'] = (fork, level) in INLINE_TERMINAL
    c.update(INLINE_TERMINAL.get((fork, level), {}))
    per = PER[fork][level]
    fragments = FRAGMENTS[level] if fork == 'X' else []
    contracts = -(-c['K'] // per) - (1 if fragments else 0)
    if key == 'slabs':
        shape = slab_shape(level, fork)
        per, fragments, contracts = 0, [], shape['contracts']
        # The terminal is a call that returns the Z words over its input.
        # 44: UseHint and the w1 packing of slab/pack44.py end the inverse.
        c.update(term_inline=False, term=shape['term'], slabs=shape, pack=level == 44)
    assert all(0 < host < contracts for host, _, _ in fragments)
    a = dict(level=level, fork=fork, key=key, gen=gen, per=per, contracts=contracts, fragments=fragments)
    names = ['A_TERM', 'A_HELPER', 'CT0', 'CT1', 'RET_OK', 'RET_FAIL', 'A_ROOT']
    for i, n in enumerate(names):
        a[n] = STASH + 32 * i
    a['TR'] = a['A_ROOT'] + 32 * contracts
    a['P'] = a['TR'] + 64
    a['MASKS'] = a['P'] + c['mask_off']
    a['ZS'] = a['P'] + c['pre']
    a['SLOT'] = a['ZS'] + 2048 * c['L']
    a['T0'] = a['SLOT'] + 2176
    # Old and new base of the signature copy, relative to ZS.
    a['sig_old'] = 2048 * c['L'] + 32
    a['siga'] = (2048 - c['zstep']) * (c['L'] - 1) + 32
    size = c['ct'] + c['zstep'] * c['L']
    assert a['siga'] + size <= 2048 * c['L'], 'the copy stays inside the forward area'
    for i in range(c['L'] - 1):
        # Forward output i ends below the marker word of response i + 1,
        # which starts 28 bytes before that response's input.
        assert 2048 * (i + 1) <= a['siga'] + c['ct'] - c['zpad'] - 28 + c['zstep'] * (i + 1), (level, i)
    # Row contracts: prologue, rows behind a JUMPDEST each, directory in the root.
    if key == 'slabs':
        a['rows_end'] = c['slabs']['size']
    elif per == 1:
        a['base'], a['stride'] = 0, c['row']
        a['rows_end'] = c['row']
    else:
        a['base'], a['stride'] = 13, c['row'] + 1
        a['rows_end'] = 13 + per * (c['row'] + 1)
    a['dir'] = 32 * (contracts - 1) + 64
    a['root_size'] = a['rows_end'] + a['dir']
    assert a['root_size'] <= LIMIT[fork], (level, fork, a['root_size'])
    c.update(a)
    return c


if __name__ == '__main__':
    for fork in 'XG':
        for level in (65, 44, 87):
            l = layout(level, fork)
            print(fork, level, {k: l[k] for k in ('contracts', 'per', 'P', 'MASKS', 'ZS', 'SLOT', 'T0', 'siga', 'rows_end', 'root_size')})
