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


def slab_shape(fork):
    """65 with the key as slabs (slab/gen.py): one slab per contract on Osaka,
    two under the 65,536-byte limit. Slab s owns `region` bytes of the terminal
    output at ZS and returns six rows of 16 words over them, `stride` apart,
    from `out`. A contract of several slabs takes their regions in one call."""
    import json
    from pathlib import Path
    s = json.loads((Path(__file__).resolve().parent.parent / 'slab/slab.json').read_text())
    shape = s if fork == 'X' else s['wide']
    units = shape.get('units', 1)
    return dict(units=units, contracts=s['slabs'] // units, count=s['slabs'], region=s['region'], stride=s['stride'],
                out=s['out'], out_size=s['out_size'], size=shape['size'], arena=s['record'] * 64)


def layout(level, fork, key='rows', gen=2):
    """key: 'rows' (one program per matrix row) or, for 65, 'slabs' (slab/).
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
        assert level == 65
        shape = slab_shape(fork)
        per, fragments, contracts = 0, [], shape['contracts']
        # The terminal is a call that returns the quartet records over its input.
        c.update(term_inline=False, term=[(0, 12288, 0, shape['arena'])], slabs=shape)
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
