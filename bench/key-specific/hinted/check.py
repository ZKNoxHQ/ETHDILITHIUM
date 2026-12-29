# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""python3 hinted/check.py [COUNT]   (from bench/key-specific, after hinted/build.py)

1. lanes.py on integers: the interleaving of the code generator is the one of
   its definition.
2. hint.mjs against hint.py on COUNT (default 8) signatures per level. The two
   share no code; hint.py takes Keccak from the text of FIPS 202 and checks
   its digest against c_tilde.
3. The four helpers in revm (glam/ksbench) against hashlib: transcripts of 24
   lengths around the block boundaries: digest, hint accepted, SampleInBall
   block and state of pass 1, SHAKE256 of 64 bytes, raw permutation, embedded
   helper on short inputs. Wrong hints are in scen.mjs, bit by bit.
"""
import hashlib, json, os, random, subprocess as sp, sys, tempfile
from multiprocessing import Pool
from pathlib import Path as P

HERE = P(__file__).resolve().parent
os.chdir(HERE.parent)
sys.path.insert(0, str(HERE))
import helper, hint, lanes

KSBENCH = os.environ.get('KSBENCH', 'glam/ksbench/target/release/ksbench')
LENGTHS = [66, 67, 98, 103, 104, 119, 120, 127, 128, 133, 134, 135, 136, 137, 200, 271, 272, 273, 407, 408, 500, 800, 801, 1360]
shake = lambda m, n: hashlib.shake_256(m).digest(n)
unhex = lambda x: bytes.fromhex(x.removeprefix('0x'))


# --- 1 -----------------------------------------------------------------------

def evaluate(code, stack):
    """The straight-line code of an Asm on a stack of integers."""
    from asm import ops
    two = {0x16: lambda a, b: a & b, 0x17: lambda a, b: a | b, 0x18: lambda a, b: a ^ b,
           0x1B: lambda a, b: b << a & lanes.FULL if a < 256 else 0, 0x1C: lambda a, b: b >> a}
    for _, op, v, _ in ops(code):
        if 0x5F <= op <= 0x7F:
            stack.append(v)
        elif 0x80 <= op <= 0x8F:
            stack.append(stack[0x7F - op])
        elif 0x90 <= op <= 0x9F:
            k = op - 0x8E
            stack[-1], stack[-k] = stack[-k], stack[-1]
        elif op == 0x50:
            stack.pop()
        else:
            stack.append(two[op](stack.pop(), stack.pop()))
    return stack


def check_lanes(rng):
    for present in range(1, 16):
        states = [k for k in range(4) if present >> k & 1]
        rows = [[rng.getrandbits(64) if k in states else 0 for k in range(4)] for _ in range(4)]
        word = {k: int.from_bytes(b''.join(r[k].to_bytes(8, 'little') for r in rows), 'big') for k in states}
        c, got = helper.Code(), []

        def sink(t):
            got.append((t, evaluate(c.bytes(), [])[-1]))
            c.do('POP')
        lanes.gather(c, {k: lambda k=k: c.push(word[k]) for k in states}, sink)
        assert sorted(got) == [(t, lanes.interleave(rows[t])) for t in range(4)], states
    row = [rng.getrandbits(64) for _ in range(4)]
    word = int.from_bytes(b''.join(row[t].to_bytes(8, 'little') for t in range(4)), 'big')
    inter = lanes.interleave([row[k ^ 2] for k in range(4)])
    for start, end, steps in ((word, inter, lanes.WEAVE), (inter, word, lanes.UNWEAVE)):
        c = helper.Code().push(start)
        lanes.weave(c, steps)
        assert evaluate(c.bytes(), []) == [end]
    for f, start, end in ((lanes.spread, row[0], lanes.interleave([row[0], 0, 0, 0])), (lanes.compress, inter, row[2])):
        c = helper.Code()
        c.push(start)
        f(c)
        assert evaluate(c.bytes(), []) == [end]
    print('lanes: gather for the 15 sets of states, weave, unweave, spread, compress')


# --- 2 -----------------------------------------------------------------------

def one_hint(case):
    level, pk, sig, message, js = case
    w1 = hint.w1_of(level, pk, sig)
    mu = hint.mu_of(pk, message)
    assert shake(mu + w1, len(sig[:hint.P[level]['ct']])) == sig[:hint.P[level]['ct']]
    return hint.hint_of(level, mu, w1) == js


def check_hints(count):
    cases = []
    for level in (44, 65, 87):
        vectors = json.loads(P(f'out/inputs/{level}/mldsa{level}_vectors.json').read_text())['vectors']
        wallet = json.loads(P(f'out/inputs/{level}/wallet{level}.json').read_text())[:count]
        items = [(unhex(vectors[w['count']]['pk']), unhex(w['sig']), unhex(w['hash'])) for w in wallet]
        js = sp.run(['node', '--input-type=module', '-e', '''
import {computeHint} from './hinted/hint.mjs'
import fs from 'node:fs'
const b = x => Uint8Array.from(Buffer.from(x, 'hex'))
for (const [level, pk, sig, m] of JSON.parse(fs.readFileSync(0, 'utf8')))
  console.log(Buffer.from(computeHint(level, b(pk), b(sig), b(m))).toString('hex'))
'''], input=json.dumps([[level, *(x.hex() for x in i)] for i in items]), text=True, capture_output=True, check=True).stdout.split()
        cases += [(level, *i, unhex(h)) for i, h in zip(items, js, strict=True)]
    with Pool() as pool:
        assert all(pool.map(one_hint, cases))
    print(f'hints: hint.mjs = hint.py on {len(cases)} signatures')


# --- 3 -----------------------------------------------------------------------

def check_helpers(fork, rng):
    at = {65: '0x' + '65' * 20, 87: '0x' + '87' * 20}
    runtime = {k: P(f'hinted/generated/helper{k}{fork}.hex').read_text() for k in at}
    calls = []
    call = lambda kind, data, out: calls.append({'to': at[kind], 'data': '0x' + data.hex(), 'expect': out if isinstance(out, str) else '0x' + out.hex(), 'label': str(kind)})
    for n in LENGTHS:
        t = rng.randbytes(n)
        mu = shake(t, 64)
        w = rng.randbytes(768)
        h = hint.hint_of(65, mu, w)
        call(65, w + h + t, shake(mu + w, 48) + bytes(48))
        w87, c = rng.randbytes(1024), rng.randbytes(64)
        h87 = hint.hint_of(87, mu, w87)
        # Pass 1: the state is the four chains after one permutation, interleaved.
        def after(message, k):
            return hint.keccak_f(hint.entering(message)[0][k - 1])
        chains = [hint.keccak_f(hint.entering(t)[0][-1]), after(mu + w87, 3), after(mu + w87, 6), hint.keccak_f(hint.entering(c)[0][0])]
        state = b''.join(lanes.interleave([s[i] for s in chains]).to_bytes(32, 'big') for i in range(25))
        call(87, b'\1' + bytes(31) + c + h87 + t, shake(c, 136) + bytes(24) + state)
        call(87, b'\2' + bytes(31) + w87 + h87 + state, shake(mu + w87, 64) + bytes(32))
        call(87, c, shake(c, 136))
    raw = [rng.getrandbits(64) for _ in range(25)]
    words = lambda s: b''.join(x.to_bytes(32, 'big') for x in s)
    call(87, words(raw), words(hint.keccak_f(raw)))
    if fork == 'x':
        call(65, words(raw), words(hint.keccak_f(raw)))
        for n in (0, 32, 48, 64, 98, 832, 1088, 1367, 1433):
            m = rng.randbytes(n)
            call(65, m, shake(m, 136))
    else:
        call(65, bytes(1433), 'revert')
    call(87, bytes(799), 'revert')
    call(87, b'\3' + bytes(900), 'revert')
    scenario = {'sender': '0x' + '11' * 20, 'spec': 'OSAKA' if fork == 'x' else 'AMSTERDAM', 'deploy': [],
                'accounts': [{'addr': at[k], 'code': '0x' + runtime[k]} for k in at], 'calls': calls}
    with tempfile.NamedTemporaryFile('w', suffix='.json') as fh:
        json.dump(scenario, fh)
        fh.flush()
        r = sp.run([KSBENCH, 'bench', fh.name], text=True, capture_output=True)
    assert r.returncode == 0, r.stdout[-2000:] + r.stderr[-2000:]
    print(f'helpers {fork}: {len(calls)} calls')


if __name__ == '__main__':
    rng = random.Random(1)
    check_lanes(rng)
    check_hints(int(sys.argv[1]) if len(sys.argv) > 1 else 8)
    for fork in 'xg':
        check_helpers(fork, rng)
