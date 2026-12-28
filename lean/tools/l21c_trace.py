# SPDX-License-Identifier: MIT
"""L21c: a small concrete EVM (the subset of Osaka that the runtime of ZKNOX_ethdilithium uses) to run the pinned
runtime on a calldata and an EXTCODE world, with a hook called before every instruction (pc, opcode, stack with
the top last, memory). Used by tools/l21c_gen.py (concrete states at the starts of the generated pieces) and
tools/l21c_kernels.py (the kernel interface checked on real runs). KECCAK256: pycryptodome."""
import sys
from pathlib import Path
from Crypto.Hash import keccak as _k


def keccak(b):
    return _k.new(digest_bits=256, data=bytes(b)).digest()

M = 1 << 256
RT = bytes.fromhex((Path(__file__).resolve().parent.parent / "tests/eth/ZKNOX_ethdilithium.bin-runtime").read_text().strip())
def sgn(x): return x - M if x >> 255 else x
class Mem:
    def __init__(s): s.b = bytearray()
    def ext(s, a, n):
        if n and a + n > len(s.b): s.b += bytes(a + n - len(s.b))
    def r(s, a, n): s.ext(a, n); return bytes(s.b[a:a+n])
    def w(s, a, d): s.ext(a, len(d)); s.b[a:a+len(d)] = d
def run(cd, ext, hook=None, maxsteps=10**8):
    pc, st, mem, rd = 0, [], Mem(), b""
    def cdl(a): return int.from_bytes(bytes(cd[a+i] if a+i < len(cd) else 0 for i in range(32)), "big")
    for step in range(maxsteps):
        o = RT[pc]
        if hook: hook(pc, o, st, mem)
        npc = pc + 1
        if 0x60 <= o <= 0x7f:
            n = o - 0x5f; st.append(int.from_bytes(RT[pc+1:pc+1+n], "big")); npc = pc + 1 + n
        elif o == 0x5f: st.append(0)
        elif 0x80 <= o <= 0x8f: st.append(st[-(o - 0x7f)])
        elif 0x90 <= o <= 0x9f: k = o - 0x8f; st[-1], st[-1-k] = st[-1-k], st[-1]
        elif o == 0x50: st.pop()
        elif o == 0x01: a, b = st.pop(), st.pop(); st.append((a + b) % M)
        elif o == 0x02: a, b = st.pop(), st.pop(); st.append((a * b) % M)
        elif o == 0x03: a, b = st.pop(), st.pop(); st.append((a - b) % M)
        elif o == 0x04: a, b = st.pop(), st.pop(); st.append(a // b if b else 0)
        elif o == 0x06: a, b = st.pop(), st.pop(); st.append(a % b if b else 0)
        elif o == 0x09: a, b, n = st.pop(), st.pop(), st.pop(); st.append((a * b) % n if n else 0)
        elif o == 0x08: a, b, n = st.pop(), st.pop(), st.pop(); st.append((a + b) % n if n else 0)
        elif o == 0x10: a, b = st.pop(), st.pop(); st.append(int(a < b))
        elif o == 0x11: a, b = st.pop(), st.pop(); st.append(int(a > b))
        elif o == 0x12: a, b = st.pop(), st.pop(); st.append(int(sgn(a) < sgn(b)))
        elif o == 0x13: a, b = st.pop(), st.pop(); st.append(int(sgn(a) > sgn(b)))
        elif o == 0x14: a, b = st.pop(), st.pop(); st.append(int(a == b))
        elif o == 0x15: st.append(int(st.pop() == 0))
        elif o == 0x16: a, b = st.pop(), st.pop(); st.append(a & b)
        elif o == 0x17: a, b = st.pop(), st.pop(); st.append(a | b)
        elif o == 0x18: a, b = st.pop(), st.pop(); st.append(a ^ b)
        elif o == 0x19: st.append(M - 1 - st.pop())
        elif o == 0x1a: i, x = st.pop(), st.pop(); st.append((x >> (8 * (31 - i))) & 255 if i < 32 else 0)
        elif o == 0x1b: s, x = st.pop(), st.pop(); st.append((x << s) % M if s < 256 else 0)
        elif o == 0x1c: s, x = st.pop(), st.pop(); st.append(x >> s if s < 256 else 0)
        elif o == 0x20: a, n = st.pop(), st.pop(); st.append(int.from_bytes(keccak(mem.r(a, n)), "big"))
        elif o == 0x34: st.append(0)
        elif o == 0x35: st.append(cdl(st.pop()))
        elif o == 0x36: st.append(len(cd))
        elif o == 0x37:
            d, s, n = st.pop(), st.pop(), st.pop(); mem.w(d, bytes(cd[s+i] if s+i < len(cd) else 0 for i in range(n)))
        elif o == 0x3b: a = st.pop(); st.append(len(ext.get(a, b"")))
        elif o == 0x3c:
            a, d, s, n = st.pop(), st.pop(), st.pop(), st.pop(); c = ext.get(a, b"")
            mem.w(d, bytes(c[s+i] if s+i < len(c) else 0 for i in range(n)))
        elif o == 0x3d: st.append(len(rd))
        elif o == 0x51: a = st.pop(); st.append(int.from_bytes(mem.r(a, 32), "big"))
        elif o == 0x52: a, v = st.pop(), st.pop(); mem.w(a, v.to_bytes(32, "big"))
        elif o == 0x53: a, v = st.pop(), st.pop(); mem.w(a, bytes([v & 255]))
        elif o == 0x59: st.append(len(mem.b))
        elif o == 0x5e: d, s, n = st.pop(), st.pop(), st.pop(); mem.w(d, mem.r(s, n))
        elif o == 0x56: npc = st.pop(); assert RT[npc] == 0x5b
        elif o == 0x57:
            d, c = st.pop(), st.pop()
            if c: npc = d; assert RT[npc] == 0x5b
        elif o == 0x5b: pass
        elif o == 0xf3: a, n = st.pop(), st.pop(); return ("ret", mem.r(a, n), step)
        elif o == 0xfd: a, n = st.pop(), st.pop(); return ("rev", mem.r(a, n), step)
        elif o == 0x00: return ("stop", b"", step)
        else: raise Exception(f"op {o:#x} at {pc}")
        pc = npc
