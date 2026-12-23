# SPDX-License-Identifier: MIT
"""Row programs of the tail layouts.

A row computes, for each quartet of coefficients, the four dot products of
its matrix row with the Z words of the terminal, adds the challenge term and
applies the first two inverse layers (kronecker/precompose.py, levels/build.py).
The instruction sequence is the committed one. Three things differ:

  * the two-lane words that carry a pair of dot products keep their high
    lane at bit LANE = 183 instead of 128. The constant k of each inverse
    functional then has its lanes at 0 and 73 and fits 12 bytes instead of 19
    (factors below). Same instructions, 21 bytes less per quartet;
  * 65: a t1 pair constant has its lanes at 0 and 47 (9 bytes instead of 11)
    and multiplies a challenge pair word whose lanes are at 0 and 136
    (layout.record65), so that both products land in the two lanes;
  * 44 and 87: the two shift amounts sit in stack registers (DUP instead of
    PUSH1), 384 bytes less per row.

A packed contract starts with prologue(): row k is selected by the calldata
size, input size plus k, so the host writes no selector byte.
"""
import json, sys
from pathlib import Path as P

HERE = P(__file__).resolve().parent
ROOT = HERE.parent
sys.path[:0] = [str(HERE), str(ROOT / 'kronecker'), str(ROOT / 'pythonref/ntt_mont')]
from generate import EVM, Q, TW  # kronecker/generate.py
import precompose

from layout import layout, z_offset, challenge_offset, LANE, T1

OUT = HERE / 'generated'
BETA = Q << 26  # bound of a dot product lane, and the bias of a difference
assert 8 * (Q - 1) ** 2 < BETA < 1 << 49


def factors(n, lane=LANE):
    """Lane scales and the four constants of quartet n.

    A row word is W = lo + 2^lane hi, with lo and hi below 2 BETA. A constant
    k = u + 2^(256-lane) v gives, after the 256-bit MUL and MOD q,

        W k mod 2^256 mod q = (u + T v) lo + (S u) hi,   S = 2^lane, T = 2^(256-lane):

    the term hi v leaves at 2^256 and nothing else is cut. The weights
    (a, d) wanted on (lo, hi) are those of the committed matrix kernel
    (kronecker/precompose.py: factors); the scale of each lane goes into the
    key so that the second constant is 1."""
    B = precompose.B
    cut = 256 - lane
    k = [0x44E62F00000000000000000000000000011F13] + [
        (TW[96 + 3 * (n // 4) + i] >> (32 * (n % 4))) & (0xffffffff * (1 + B)) for i in range(3)]

    def weights(x, high):
        u, v = x % B, x // B
        return (v, u) if high else ((u + B * v) % Q, B * u % Q)

    old = [weights(x, i % 2) for i, x in enumerate(k)]
    S, T = pow(2, lane, Q), pow(2, cut, Q)
    c, b = old[1]
    scale = (c, b * pow(S, -1, Q) % Q)
    new = []
    for a, d in old:
        u = d * pow(scale[1] * S, -1, Q) % Q
        v = (a * pow(scale[0], -1, Q) - u) * pow(T, -1, Q) % Q
        assert (scale[0] * (u + T * v) % Q, scale[1] * S * u % Q) == (a, d)
        new.append(u + (v << cut))
    assert new[1] == 1
    return scale, new


assert all(factors(n, 128) == precompose.factors(n) for n in range(64)), 'kronecker/precompose.py'
# The largest product keeps below 2^256: only hi v is cut.
assert (2 * BETA - 1) * (Q - 1) * ((1 << LANE) + (1 << (256 - LANE)) + 1) < 1 << 256
SCALES = [x for n in range(64) for x in factors(n)[0] for _ in range(2)]


def row65(fork, a=0, b=64):
    """Quartets a to b - 1. The whole row returns its 64 words behind 24 bytes
    of padding; a fragment returns words a to b - 1 only (epilogue)."""
    e = EVM()
    patches, pairs = [], []
    hi = 1 << LANE
    e.reg('shift', LANE)
    e.reg('bias', BETA * (1 + hi))
    e.reg('q', Q)
    # c t1 of the two coefficients, below 2^46 each. The other products of
    # the pair word lie between the two lanes or above the high one.
    e.reg('keep', ((1 << 46) - 1) * (1 + hi))
    e.reg('dot', 207)

    def dot(i):
        patches.append([len(e.code) + 1, 31 * (i + 1) - 28, 28])
        e.push(0, 28)
        e.push(z_offset(65, fork, i), 2)
        e.op(0x35, 2)
        e.dup('dot')
        e.op(0x1C)

    for n in reversed(range(a, b)):
        e.dup('q')
        for odd in (1, 0):
            # -t1 of coefficients 4n + odd (bit 0) and 4n + odd + 2 (bit T1).
            pairs.append([len(e.code) + 1, 4 * n + odd])
            e.push(0, 9)
            e.push(challenge_offset(fork, n, odd), 2)
            e.op(0x35)
            e.op(2)
            e.dup('keep')
            e.op(0x16)
            dot(4 * n + odd + 2)
            e.dup('shift')
            e.op(0x1B, 1)
            dot(4 * n + odd)
            e.op(1)
        e.dup('q')
        e.dup(3)
        e.dup(3)
        e.op(1)
        _, k = factors(n)
        for i in [0, 2, 1, 3]:
            if i == 1:
                e.dup('bias')
                e.op(1, 3)
            if i < 2:
                e.dup('q')
                e.dup(2)
            if i != 1:
                e.push(k[i], 12)
                e.op(2)
            e.op(6)
            e.store(32 * (n - a) + 24 - 8 * (2 * (i % 2) + i // 2))
        assert e.h == len(e.regs)
    epilogue(e, a, b)
    return bytes(e.code), patches, pairs


def row4487(level, fork, a=0, b=64):
    width = 5 if level == 44 else 4
    scattered = layout(level, fork)['term_inline']
    groups = 1 if width == 5 else 2
    assert width * groups * (Q - 1) ** 2 < BETA
    e = EVM()
    patches = []
    e.reg('q', Q)
    e.reg('bias', BETA * (1 + (1 << LANE)))
    e.reg('dot', 207)
    e.reg('shift', LANE)

    def dot(i):
        for j in range(groups):
            patches.append([len(e.code) + 1, i, j])
            e.push(0, 29 if width == 5 else 22)
            if scattered:
                e.push(z_offset(level, fork, i, j), 2)
                e.op(0x35)
            else:
                e.load(z_offset(level, fork, i, j))
            e.op(2)
            if j:
                e.op(1)
        e.dup('dot')
        e.op(0x1C)

    for n in reversed(range(a, b)):
        e.dup('q')
        for odd in (1, 0):
            dot(4 * n + odd + 2)
            e.dup('shift')
            e.op(0x1B)
            dot(4 * n + odd)
            e.op(1)
        e.dup('q')
        e.dup(3)
        e.dup(3)
        e.op(1)
        _, k = factors(n)
        for i in [0, 2, 1, 3]:
            if i == 1:
                e.dup('bias')
                e.op(1, 3)
            if i < 2:
                e.dup('q')
                e.dup(2)
            if i != 1:
                e.push(k[i], 12)
                e.op(2)
            e.op(6)
            e.store(32 * (n - a) + 24 - 8 * (2 * (i % 2) + i // 2))
        assert e.h == 4
    epilogue(e, a, b)
    return bytes(e.code), patches, width


def epilogue(e, a, b):
    """The whole row: RETURN(0, 2072), the padding and the 64 words. A
    fragment: RETURN(24, 32 (b - a)), the words of its quartets, which the
    host places at 24 + 32 a of the work area."""
    if (a, b) == (0, 64):
        e.code += bytes.fromhex('6108185ff3')
    else:
        e.push(32 * (b - a))
        e.push(24)
        e.code.append(0xF3)


def fragment_prologue(row_in, row_size):
    """PUSH2 in CALLDATASIZE GT PUSH2 fragment JUMPI: the row for an input of
    row_in bytes, the fragment behind it for a longer one."""
    code = bytes.fromhex('61%04x361161%04x57' % (row_in, 9 + row_size))
    assert len(code) == 9
    return code


def plan(level):
    """Osaka: the last row in fragments, one behind the row of each of the
    first child contracts, as many quartets as the code limit allows."""
    from layout import LIMIT
    l = layout(level, 'X')
    make = (lambda a, b: row65('X', a, b)[0]) if level == 65 else (lambda a, b: row4487(level, 'X', a, b)[0])
    room = LIMIT['X'] - 9 - l['row'] - 1
    out, b, c = [], 64, 1
    while b:
        a = b - 1
        while a and len(make(a - 1, b)) <= room:
            a -= 1
        assert len(make(a, b)) <= room
        out.append((c, a, b))
        b, c = a, c + 1
    return out


def prologue(row_in, row_size):
    """PUSH2 in CALLDATASIZE SUB PUSH2 stride MUL PUSH1 base ADD JUMP: row
    calldatasize - in starts at base + k*stride, behind a JUMPDEST."""
    stride, base = row_size + 1, 13
    code = bytes.fromhex('61%04x360361%04x0260%02x0156' % (row_in, stride, base))
    assert len(code) == base
    return code, stride, base


def template(level, fork, a=0, b=64):
    """(file name, json, code) of the template of a row, or of its quartets a to b - 1."""
    l = layout(level, fork)
    whole = (a, b) == (0, 64)
    suffix = ('g' if l['term_inline'] else '') + ('' if whole else f'_{a}_{b}')
    if level == 65:
        code, patches, pairs = row65(fork, a, b)
        old = json.loads((ROOT / 'pre.json').read_text())
        if whole:
            assert [p[1:] for p in old['patches'] if p[2] == 28] == [p[1:] for p in patches] and len(pairs) == 128
        doc = dict(prefix=code.hex(), patches=patches, pairs=pairs, t1=T1, scales=SCALES)
    else:
        code, patches, width = row4487(level, fork, a, b)
        old = json.loads((ROOT / f'levels/generated/row{level}.json').read_text())
        if whole:
            assert [p[1:] for p in patches] == [p[1:] for p in old['patches']]
        doc = dict(code=code.hex(), patches=patches, scales=SCALES, width=width)
    assert not whole or len(code) == l['row'], (level, fork, len(code))
    return f'row{level}{suffix}.json', doc, code


def main():
    from layout import LIMIT
    OUT.mkdir(exist_ok=True)
    for old in OUT.glob('row*.json'):
        old.unlink()
    packing = {}
    for fork in 'XG':
        for level in (65, 44, 87):
            l = layout(level, fork)
            file, doc, code = template(level, fork)
            (OUT / file).write_text(json.dumps(doc))
            pro = ''
            fragments = []
            if l['per'] > 1:
                p, stride, base = prologue(l['row_in'], len(code))
                assert (l['base'], l['stride']) == (base, stride)
                pro = p.hex()
            if l['fragments']:
                assert l['fragments'] == plan(level), plan(level)
                pro = fragment_prologue(l['row_in'], len(code)).hex()
                for host, a, b in l['fragments']:
                    name, d, c = template(level, fork, a, b)
                    (OUT / name).write_text(json.dumps(d))
                    assert 9 + len(code) + 1 + len(c) <= LIMIT[fork]
                    fragments.append(dict(contract=host, template=name, size=len(c)))
            # What the key compiler (tail/key.mjs) needs about each row contract.
            packing[f'{fork}{level}'] = dict(template=file, per=l['per'], contracts=l['contracts'], rows=l['K'], prologue=pro,
                                             fragments=fragments, rows_end=l['rows_end'], root_size=l['root_size'])
            print(fork, level, file, 'row', len(code), 'contracts', l['contracts'], 'root', l['root_size'],
                  'fragments', [(f['contract'], f['size']) for f in fragments])
    (OUT / 'packing.json').write_text(json.dumps(packing, indent=1))


if __name__ == '__main__':
    main()
