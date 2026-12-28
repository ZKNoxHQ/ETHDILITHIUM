#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Concrete interpreter of the helper image (the opcodes it uses), for tracing its paths.
Not part of any proof: the Lean checks re-run every piece against the image."""
import sys, hashlib
from pathlib import Path

M = (1 << 256) - 1


def run(code, cd, trace=None):
    st, mem, pc = [], bytearray(4096), 0
    jds = set()
    i = 0
    while i < len(code):
        if code[i] == 0x5b:
            jds.add(i)
        i += 1 + (code[i] - 0x5f if 0x60 <= code[i] <= 0x7f else 0)
    def cdl(o):
        return int.from_bytes(bytes(cd[o + k] if o + k < len(cd) else 0 for k in range(32)), 'big')
    steps = 0
    while True:
        o = code[pc] if pc < len(code) else 0
        if trace is not None:
            trace.append(pc)
        steps += 1
        if 0x5f <= o <= 0x7f:
            w = o - 0x5f
            st.append(int.from_bytes(code[pc + 1:pc + 1 + w], 'big')); pc += 1 + w; continue
        if 0x80 <= o <= 0x8f:
            st.append(st[-(o - 0x7f)])
        elif 0x90 <= o <= 0x9f:
            k = o - 0x8f; st[-1], st[-1 - k] = st[-1 - k], st[-1]
        elif o == 0x01: a, b = st.pop(), st.pop(); st.append((a + b) & M)
        elif o == 0x02: a, b = st.pop(), st.pop(); st.append((a * b) & M)
        elif o == 0x03: a, b = st.pop(), st.pop(); st.append((a - b) & M)
        elif o == 0x06: a, b = st.pop(), st.pop(); st.append(a % b if b else 0)
        elif o == 0x10: a, b = st.pop(), st.pop(); st.append(int(a < b))
        elif o == 0x11: a, b = st.pop(), st.pop(); st.append(int(a > b))
        elif o == 0x14: a, b = st.pop(), st.pop(); st.append(int(a == b))
        elif o == 0x15: a = st.pop(); st.append(int(a == 0))
        elif o == 0x16: a, b = st.pop(), st.pop(); st.append(a & b)
        elif o == 0x17: a, b = st.pop(), st.pop(); st.append(a | b)
        elif o == 0x18: a, b = st.pop(), st.pop(); st.append(a ^ b)
        elif o == 0x19: a = st.pop(); st.append(M ^ a)
        elif o == 0x1b: a, b = st.pop(), st.pop(); st.append((b << a) & M if a < 256 else 0)
        elif o == 0x1c: a, b = st.pop(), st.pop(); st.append(b >> a if a < 256 else 0)
        elif o == 0x35: a = st.pop(); st.append(cdl(a))
        elif o == 0x36: st.append(len(cd))
        elif o == 0x37:
            d, off, n = st.pop(), st.pop(), st.pop()
            for k in range(n):
                mem[d + k] = cd[off + k] if off + k < len(cd) else 0
        elif o == 0x50: st.pop()
        elif o == 0x51: a = st.pop(); st.append(int.from_bytes(mem[a:a + 32], 'big'))
        elif o == 0x52: a, v = st.pop(), st.pop(); mem[a:a + 32] = v.to_bytes(32, 'big')
        elif o == 0x53: a, v = st.pop(), st.pop(); mem[a] = v & 255
        elif o == 0x56:
            d = st.pop(); assert d in jds, d; pc = d; continue
        elif o == 0x57:
            d, c = st.pop(), st.pop()
            if c:
                assert d in jds, d; pc = d; continue
        elif o == 0x5b: pass
        elif o == 0xf3:
            a, n = st.pop(), st.pop(); return bytes(mem[a:a + n]), steps
        else:
            raise ValueError('opcode %x at %d' % (o, pc))
        pc += 1


if __name__ == '__main__':
    code = bytes.fromhex(Path(sys.argv[1]).read_text().strip())
    import random
    random.seed(65)
    bad = 0
    for n in list(range(0, 1500)):
        if n == 800: continue
        msg = bytes(random.randrange(256) for _ in range(n))
        out, _ = run(code, msg)
        if out != hashlib.shake_256(msg).digest(136):
            print('MISMATCH', n); bad += 1
    print('helper image = hashlib shake_256(136) on lengths 0..1499 except 800: %d mismatches' % bad)
    if bad:
        raise SystemExit(1)
