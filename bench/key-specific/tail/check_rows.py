# SPDX-License-Identifier: MIT
"""Differential test of the tail row programs against the committed rows.

python3 tail/check_rows.py [COUNT]   (from bench/key-specific, after tail/rows.py)

A random key is compiled twice: for the committed row with the committed
lane scales, for the tail row with the scales of its template. Both rows get
the same Z words and the same challenge residues, each in its own layout
(layout.z_offset, layout.challenge_store), on a background of random bytes:
the committed row of 65 is the DF row of pre.json, those of 44 and 87 are
levels/generated/row*.json. The 2,072 output bytes must be identical.

The 65 challenge residues are written as the terminal writes them, one
32-byte store per residue in its order, so a pair word carries exactly the
stray bytes it will carry on chain. Each packed contract is also run through
its prologue for every row index, and each Osaka contract that carries a
fragment is run both ways: the row for a row input, and for one more byte the
fragment, whose output must be the words of its quartets in the whole row.
"""
import json, sys
from pathlib import Path as P
from random import Random
import pyrevm

HERE = P(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from rows import prologue, fragment_prologue, Q
from layout import layout, z_offset, challenge_store

# Raw residues: all zero, random, or chosen so that the scaled constants of
# one of the two rows are all Q - 1.
KINDS = ('zero', 'max-new', 'max-old', 'random')


def runner(code):
    vm = pyrevm.EVM(spec_id='CANCUN')
    target, sender = '0x' + '11' * 20, '0x' + '22' * 20
    vm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    return lambda data: bytes(vm.message_call(sender, target, data, gas=5_000_000, is_static=True))


def raw(rng, kind, i, old, new):
    """A raw residue for coefficient i."""
    if kind == 'zero':
        return 0
    if kind == 'max-new':
        return (Q - 1) * pow(new[i], -1, Q) % Q
    if kind == 'max-old':
        return (Q - 1) * pow(old[i], -1, Q) % Q
    return rng.randrange(Q)


def value(rng, kind):
    return 0 if kind == 'zero' else Q - 1 if kind.startswith('max') else rng.randrange(Q)


def z_words(rng, kind, terms, low):
    return [sum(value(rng, kind) << (low + 49 * j) for j in range(terms)) for _ in range(256)]


def background(l, rng, groups):
    data = bytearray(rng.randbytes(l['row_in']))
    for g, words in enumerate(groups):
        for i, w in enumerate(words):
            at = z_offset(l['level'], l['fork'], i, g)
            data[at:at + 32] = w.to_bytes(32, 'big')
    return data


def old_challenge65(c):
    """The 3,080 challenge bytes of the committed row input."""
    buf = bytearray(3080)
    for k in range(256):
        n, i = divmod(k, 4)
        o = 48 * n + 24 * (i % 2) + 24 - 8 * (i // 2)
        buf[o:o + 8] = c[k].to_bytes(8, 'big')
    return bytes(buf)


def store_challenge65(data, fork, c):
    """The terminal's stores, in its order, on the row input."""
    for n in reversed(range(64)):
        for index in (1, 3, 0, 2):
            at = challenge_store(fork, n, index)
            word = c[4 * n + index].to_bytes(32, 'big')
            lo = max(at, 0)
            data[lo:at + 32] = word[lo - at:]


def check_fragments(l, new, compile_new, key, data, label):
    """X: every contract that carries a fragment of the last row."""
    if not l['fragments']:
        return ''
    last, row = key('random'), key('random')
    whole = runner(compile_new(new, *last))(data)
    plain = runner(compile_new(new, *row))(data)
    size = len(compile_new(new, *row))
    for host, lo, hi in l['fragments']:
        tpl = json.loads((HERE / f'generated/row{l["level"]}_{lo}_{hi}.json').read_text())
        code = fragment_prologue(l['row_in'], size) + compile_new(new, *row) + b'\x5b' + compile_new(tpl, *last)
        assert len(code) <= 24576
        contract = runner(code)
        assert contract(data) == plain, (label, 'row behind the prologue', host)
        assert contract(data + b'\x00') == whole[24 + 32 * lo:24 + 32 * hi], (label, 'fragment', lo, hi)
    return f', {len(l["fragments"])} fragments rebuild the last row'


def check65(count, rng):
    old = json.loads((ROOT / 'pre.json').read_text())
    for fork in 'XG':
        l = layout(65, fork)
        packing = json.loads((HERE / 'generated/packing.json').read_text())[f'{fork}65']
        new = json.loads((HERE / 'generated' / packing['template']).read_text())

        def compile_old(a, t):
            code = bytearray.fromhex(old['prefix'])
            for dst, src, n in old['patches']:
                if n == 28:
                    i = (src - 3) // 31
                    y = sum((a[i][j] * old['scales'][i] % Q) << (49 * j) for j in range(5))
                    code[dst:dst + 28] = y.to_bytes(28, 'big')
                else:
                    # Field of 11 bytes ending at the slot of coefficient i:
                    # -t1[i + 2] in its first three bytes, -t1[i] in its last three.
                    end = src + 11 - 7936
                    i = 8 * ((end - 1) // 32) + 7 - ((end - 1) % 32) // 4
                    f = lambda k: (Q - t[k]) * old['scales'][k] % Q
                    code[dst:dst + 11] = f(i + 2).to_bytes(3, 'big') + bytes(5) + f(i).to_bytes(3, 'big')
            return bytes(code)

        def compile_new(tpl, a, t):
            code = bytearray.fromhex(tpl['prefix'])
            for dst, src, n in tpl['patches']:
                i = (src - 3) // 31
                y = sum((a[i][j] * tpl['scales'][i] % Q) << (49 * j) for j in range(5))
                code[dst:dst + 28] = y.to_bytes(28, 'big')
            f = lambda k: (Q - t[k]) * tpl['scales'][k] % Q
            for dst, i in tpl['pairs']:
                code[dst:dst + 9] = ((f(i + 2) << tpl['t1']) | f(i)).to_bytes(9, 'big')
            return bytes(code)

        def key(kind):
            a = [[raw(rng, kind, i, old['scales'], new['scales']) for _ in range(5)] for i in range(256)]
            # The scaled t1 residue is the opposite of the raw one.
            t = [(Q - raw(rng, kind, i, old['scales'], new['scales'])) % Q for i in range(256)]
            return a, t

        for case in range(count):
            kind = KINDS[min(case, 3)]
            a, t = key(kind)
            z = z_words(rng, kind, 5, 11)
            c = [value(rng, kind) for _ in range(256)]
            want = runner(compile_old(a, t))(bytes(7208) + b''.join(w.to_bytes(32, 'big') for w in z) + old_challenge65(c))
            data = background(l, rng, [z])
            store_challenge65(data, fork, c)
            got = runner(compile_new(new, a, t))(bytes(data))
            assert len(want) == 2072 and want == got, ('65', fork, case)
        note = check_fragments(l, new, compile_new, lambda kind: key(kind), bytes(data), '65')
        if l['per'] > 1:
            rows = [compile_new(new, *key('random')) for _ in range(l['per'])]
            pro, stride, base = prologue(l['row_in'], len(rows[0]))
            code = pro + b''.join(b'\x5b' + r for r in rows)
            assert len(code) == l['rows_end']
            packed = runner(code)
            data = background(l, rng, [z_words(rng, 'random', 5, 11)])
            store_challenge65(data, fork, [rng.randrange(Q) for _ in range(256)])
            for k, r in enumerate(rows):
                assert packed(bytes(data) + bytes(k)) == runner(r)(bytes(data)), ('65 packed', k)
            note = f', prologue selects {l["per"]} rows ({len(code)} bytes)'
        print(f'ML-DSA-65 {fork}: {count} rows identical to the DF row, {len(rows65_size(new))} bytes{note}')


def rows65_size(tpl):
    return bytes.fromhex(tpl['prefix'])


def check4487(level, count, rng):
    old = json.loads((ROOT / f'levels/generated/row{level}.json').read_text())
    for fork in 'XG':
        l = layout(level, fork)
        packing = json.loads((HERE / 'generated/packing.json').read_text())[f'{fork}{level}']
        new = json.loads((HERE / 'generated' / packing['template']).read_text())
        width = new['width']
        size = 29 if width == 5 else 22
        groups = 1 if width == 5 else 2

        def fill(tpl, r):
            code = bytearray.fromhex(tpl['code'])
            for at, i, g in tpl['patches']:
                assert code[at - 1] == 0x5F + size
                v = sum((x * tpl['scales'][i] % Q) << (49 * j) for j, x in enumerate(r[i, g])) << (11 if width == 5 else 0)
                code[at:at + size] = v.to_bytes(size, 'big')
            return bytes(code)

        def key(kind):
            return {(i, g): [raw(rng, kind, i, old['scales'], new['scales']) for _ in range(width)] for at, i, g in new['patches']}

        for case in range(count):
            kind = KINDS[min(case, 3)]
            r = key(kind)
            zs = [z_words(rng, kind, width, 0 if width == 5 else 60) for _ in range(groups)]
            want = runner(fill(old, r))(b''.join(w.to_bytes(32, 'big') for g in zs for w in g))
            data = bytes(background(l, rng, zs))
            got = runner(fill(new, r))(data)
            assert len(want) == 2072 and want == got, (level, fork, case)
        note = check_fragments(l, new, lambda tpl, r: fill(tpl, r), lambda kind: (key(kind),), data, level)
        if l['per'] > 1:
            rows = [fill(new, key('random')) for _ in range(l['per'])]
            pro, stride, base = prologue(l['row_in'], len(rows[0]))
            code = pro + b''.join(b'\x5b' + r for r in rows)
            assert len(code) == l['rows_end']
            packed = runner(code)
            data = bytes(background(l, rng, [z_words(rng, 'random', width, 0 if width == 5 else 60) for _ in range(groups)]))
            for k, r in enumerate(rows):
                assert packed(data + bytes(k)) == runner(r)(data), (level, 'packed', k)
            note = f', prologue selects {l["per"]} rows ({len(code)} bytes)'
        print(f'ML-DSA-{level} {fork}: {count} rows identical to the levels row, {len(bytes.fromhex(new["code"]))} bytes{note}')


if __name__ == '__main__':
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 48
    rng = Random(0x7A12)
    check65(count, rng)
    check4487(44, count, rng)
    check4487(87, count, rng)
