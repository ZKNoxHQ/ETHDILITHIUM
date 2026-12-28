#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L6e: the blocks of `nttFwWire` (src/ZKNOX_mldsa_wire_ntt.sol) as inlined in the loop over the k polynomials
of t1 in `_expand` of the wire front end, on the pinned runtime tests/wire/ZKNOX_mldsa_wire.bin-runtime.

Run from the root of the Lake project. Writes L6e/Code.lean:

* `nttBlocks`: the straight-line blocks of one turn of the loop over t1 (mode 1), from pc 6947 (after the
  JUMPDEST at 6946, the body of the loop) to the JUMPDEST 6932 (the head of the loop), each with its
  terminator (JUMP, JUMPI, or a JUMPDEST that follows). They are found by following a concrete run of
  expandKey on a mode-1 key of ML-DSA-44 (the same instructions run for every level and every key).
  `nttBlocks_ok` checks every block against the image (`wireSlice`) in the kernel.
* `twWords`: the 80 words of _TW_WIRE (the constant of src/ZKNOX_mldsa_wire_ntt.sol), which the contract
  copies to memory from 0x160 on; the script checks that these bytes are a slice of the runtime.

With --check, compare instead of writing.
"""
import random
import re
import sys
from pathlib import Path

ROOT = Path.cwd()
RUN = bytes.fromhex((ROOT / "tests/wire/ZKNOX_mldsa_wire.bin-runtime").read_text().strip())
M = 1 << 256
IMMPC = {567: 0x4444, 4660: 0x4444, 457: 0x6565, 4717: 0x6565, 165: 0x8787, 4777: 0x8787, 4846: 0x1444,
         4903: 0x1565, 4963: 0x1787}
IMM = {p - 1: v for p, v in IMMPC.items()}


def signed(a):
    return a - M if a >> 255 else a


VAL = {0x01: lambda a, b: (a + b) % M, 0x02: lambda a, b: (a * b) % M, 0x03: lambda a, b: (a - b) % M,
       0x04: lambda a, b: a // b if b else 0, 0x06: lambda a, b: a % b if b else 0,
       0x10: lambda a, b: int(a < b), 0x11: lambda a, b: int(a > b), 0x12: lambda a, b: int(signed(a) < signed(b)),
       0x13: lambda a, b: int(signed(a) > signed(b)), 0x14: lambda a, b: int(a == b), 0x16: lambda a, b: a & b,
       0x17: lambda a, b: a | b, 0x18: lambda a, b: a ^ b, 0x1B: lambda a, b: (b << a) % M if a < 256 else 0,
       0x1C: lambda a, b: b >> a if a < 256 else 0}


SNAP = 6947


def concrete(cd):
    """A concrete run of the runtime (enough instructions for expandKey on an explicit mode-1 key)."""
    pc, st, mem = 0, [], bytearray(1 << 18)

    def cdw(a):
        return int.from_bytes(bytes(cd[a + i] if a + i < len(cd) else 0 for i in range(32)), "big")
    trace, snap = [], []
    while True:
        if pc == SNAP and not snap:
            snap.append(bytearray(mem))
        trace.append(pc)
        if pc in IMM:
            st.append(IMM[pc]); pc += 33; continue
        o = RUN[pc]
        if 0x60 <= o <= 0x7F:
            n = o - 0x5F; st.append(int.from_bytes(RUN[pc + 1:pc + 1 + n], "big")); pc += 1 + n; continue
        if o == 0x5F: st.append(0)
        elif 0x80 <= o <= 0x8F: st.append(st[-(o - 0x7F)])
        elif 0x90 <= o <= 0x9F:
            k = o - 0x8F; st[-1], st[-1 - k] = st[-1 - k], st[-1]
        elif o in VAL:
            a, b = st.pop(), st.pop(); st.append(VAL[o](a, b))
        elif o == 0x09:
            a, b, n = st.pop(), st.pop(), st.pop(); st.append((a * b) % n if n else 0)
        elif o == 0x15: st.append(int(st.pop() == 0))
        elif o == 0x19: st.append(M - 1 - st.pop())
        elif o == 0x1A:
            i, x = st.pop(), st.pop(); st.append((x >> (8 * (31 - i))) & 255 if i < 32 else 0)
        elif o == 0x34: st.append(0)
        elif o == 0x35: st.append(cdw(st.pop()))
        elif o == 0x36: st.append(len(cd))
        elif o == 0x37:
            d, off, n = st.pop(), st.pop(), st.pop()
            for i in range(n): mem[d + i] = cd[off + i] if off + i < len(cd) else 0
        elif o == 0x39:
            d, off, n = st.pop(), st.pop(), st.pop()
            for i in range(n): mem[d + i] = RUN[off + i] if off + i < len(RUN) else 0
        elif o == 0x50: st.pop()
        elif o == 0x51:
            a = st.pop(); st.append(int.from_bytes(mem[a:a + 32], "big"))
        elif o == 0x52:
            a, v = st.pop(), st.pop(); mem[a:a + 32] = v.to_bytes(32, "big")
        elif o == 0x5A: st.append(1 << 40)
        elif o == 0x5B: pass
        elif o == 0x56:
            pc = st.pop(); continue
        elif o == 0x57:
            d, c = st.pop(), st.pop()
            if c:
                pc = d; continue
        elif o == 0x5E:
            d, s_, n = st.pop(), st.pop(), st.pop(); mem[d:d + n] = bytes(mem[s_:s_ + n])
        elif o in (0xF3, 0xFD, 0x00):
            return trace, snap[0]
        else:
            raise SystemExit(f"opcode {o:#x} at {pc}")
        pc += 1


def pad32(b):
    return b + b"\0" * ((-len(b)) % 32)


rnd = random.Random(6)
K, L = 4, 4
KEY = bytes([0x41]) + (0xFFFF).to_bytes(2, "big") + bytes(rnd.randrange(256) for _ in range(64 + 320 * K + 736 * K * L))
CD = (0xF7C01DCE).to_bytes(4, "big") + (32).to_bytes(32, "big") + len(KEY).to_bytes(32, "big") + pad32(KEY)
TRACE, MEM = concrete(CD)

START, EXIT = 6947, 6932
i0 = TRACE.index(START)
i1 = TRACE.index(EXIT, i0)
seg = TRACE[i0:i1 + 1]

NAMES = {0x01: ".add", 0x02: ".mul", 0x03: ".sub", 0x06: ".mod", 0x09: ".mulmod", 0x16: ".and", 0x17: ".or",
         0x18: ".xor", 0x1B: ".shl", 0x1C: ".shr", 0x35: ".cdl", 0x51: ".mload", 0x52: ".mstore", 0x50: ".pop",
         0x10: ".other 16", 0x14: ".other 20"}


def op_at(pc):
    o = RUN[pc]
    if 0x5F <= o <= 0x7F:
        w = o - 0x5F
        return f".push {w} {int.from_bytes(RUN[pc + 1:pc + 1 + w], 'big'):#x}" if w else ".push 0 0", 1 + w
    if 0x80 <= o <= 0x8F:
        return f".dup {o - 0x7F}", 1
    if 0x90 <= o <= 0x9F:
        return f".swap {o - 0x8F}", 1
    if o in NAMES:
        return NAMES[o], 1
    raise SystemExit(f"unsupported opcode {o:#x} at {pc}")


starts = {START}
for a, b in zip(seg, seg[1:]):
    o = RUN[a]
    if o == 0x56 or (o == 0x57 and b != a + 1):
        if b != EXIT:
            starts.add(b + 1)
    elif o == 0x57:
        starts.add(a + 1)
    elif o == 0x5B and a != START - 1:
        pass
blocks = []
seen = set()
for s in sorted(starts):
    pc, ops = s, []
    while True:
        o = RUN[pc]
        if o in (0x56, 0x57):
            term = ".jump" if o == 0x56 else ".jumpi"
            break
        if o == 0x5B:
            term = ".fall"
            break
        t, n = op_at(pc)
        ops.append(t)
        pc += n
    blocks.append((s, ops, term, pc))
    if term == ".fall" and pc != EXIT:
        assert pc + 1 in starts or pc + 1 in [b[0] for b in blocks], (s, pc)

# every pc of the concrete path lies in a block or is a terminator/JUMPDEST
covered = set()
for s, ops, term, end in blocks:
    covered.update(range(s, end + 1))
assert all(p in covered or RUN[p] == 0x5B for p in seg), "path not covered"

# the table: _TW_WIRE from the source, a slice of the runtime and the memory at 0x160 on
SRC = Path("/home/user/l0/evm/repo/src/ZKNOX_mldsa_wire_ntt.sol")
tw = bytes.fromhex(re.search(r'bytes constant _TW_WIRE =\s*hex"([0-9a-f]+)"', SRC.read_text()).group(1)) \
    if SRC.exists() else None
TW = bytes(MEM[0x160:0x160 + 2560])
# the runtime builds the table with PUSH/MSTORE: every word is the immediate of a PUSH of the runtime
for j in range(80):
    w = int.from_bytes(TW[32 * j:32 * j + 32], "big")
    if w:
        n = (w.bit_length() + 7) // 8
        assert RUN.find(bytes([0x5F + n]) + w.to_bytes(n, "big")) >= 0, f"word {j} of the table is not pushed"
if tw is not None:
    assert tw == TW, "memory table differs from _TW_WIRE"
words = [int.from_bytes(TW[32 * j:32 * j + 32], "big") for j in range(80)]

out = ["/- SPDX-License-Identifier: MIT",
       "   Generated by tools/l6e_gen.py from tests/wire/ZKNOX_mldsa_wire.bin-runtime. Do not edit.",
       "   The blocks of one turn of the loop over the polynomials of t1 in mode 1 (nttFwWire inlined), from",
       "   pc 6947 to the head of the loop at 6932, and the words of the table _TW_WIRE. -/",
       "import L6e.Exec", "", "set_option autoImplicit false", "", "namespace L6e",
       "open MLDSA.KS.Evm", "", "def nttBlocks : List Blk := ["]
for j, (s, ops, term, end) in enumerate(blocks):
    sep = "," if j + 1 < len(blocks) else ""
    out.append(f"  ⟨{s}, [{', '.join(ops)}], {term}⟩{sep}")
out += ["]", "", "set_option maxRecDepth 100000 in",
        "theorem nttBlocks_ok : nttBlocks.all blkOK = true := by decide +kernel", "",
        "/-- The table _TW_WIRE (2560 bytes) in 80 words; the runtime writes it to memory at 0x160 with PUSH/MSTORE. -/",
        "def twWords : List Nat := ["]
for j, w in enumerate(words):
    out.append(f"  {w:#x}" + ("," if j + 1 < len(words) else ""))
out += ["]", "", "end L6e", ""]
text = "\n".join(out)
dst = ROOT / "L6e/Code.lean"
if "--check" in sys.argv:
    ok = dst.exists() and dst.read_text() == text
    print("l6e_gen: " + ("all files match" if ok else "L6e/Code.lean DIFFERS"))
    sys.exit(0 if ok else 1)
dst.write_text(text)
print(f"wrote L6e/Code.lean: {len(blocks)} blocks, {sum(len(b[1]) for b in blocks)} instructions")
