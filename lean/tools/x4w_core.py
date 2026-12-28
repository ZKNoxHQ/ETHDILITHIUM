#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""The wire front end src/ZKNOX_mldsa_wire4x.sol on its pinned runtime (tests/wire4x): a concrete run of the
bytecode, with the two Keccak helpers and the verifier computed here, and wire keys to choose paths with.
Used by tools/x4w_gen.py."""
import functools
import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RUN = bytes.fromhex((ROOT / "tests/wire4x/ZKNOX_mldsa_wire4x.bin-runtime").read_text().strip())
M = 1 << 256
U64 = (1 << 64) - 1
Q = 8380417

# PUSH32 whose operands the constructor writes (solc immutableReferences, minus one)
IMM = {695: "v44", 6917: "v44", 585: "v65", 6974: "v65", 176: "v87", 7034: "v87",
       7103: "h44", 7160: "h65", 7220: "h87", 475: "k4", 13020: "k4", 13243: "k4"}
IMMS = {"v44": 0x4444, "v65": 0x6565, "v87": 0x8787, "h44": 0x1444, "h65": 0x1565, "h87": 0x1787, "k4": 0x4444444}
for _p in IMM:
    assert RUN[_p] == 0x7F and not any(RUN[_p + 1:_p + 33]), _p

META = int.from_bytes(RUN[-2:], "big") + 2
CODE_END = len(RUN) - META
DESTS, _j = [], 0
while _j < CODE_END:
    if RUN[_j] == 0x5B:
        DESTS.append(_j)
    _j += 1 + (RUN[_j] - 0x5F if 0x60 <= RUN[_j] <= 0x7F else 0)


def sint(x):
    return x if x < (1 << 255) else x - M


VAL = {0x01: lambda a, b: (a + b) % M, 0x02: lambda a, b: a * b % M, 0x03: lambda a, b: (a - b) % M,
       0x04: lambda a, b: a // b if b else 0, 0x06: lambda a, b: a % b if b else 0,
       0x10: lambda a, b: int(a < b), 0x11: lambda a, b: int(a > b), 0x12: lambda a, b: int(sint(a) < sint(b)),
       0x13: lambda a, b: int(sint(a) > sint(b)), 0x14: lambda a, b: int(a == b),
       0x16: lambda a, b: a & b, 0x17: lambda a, b: a | b, 0x18: lambda a, b: a ^ b,
       0x1B: lambda a, b: (b << a) % M if a < 256 else 0, 0x1C: lambda a, b: b >> a if a < 256 else 0}

RC = [0x0000000000000001, 0x0000000000008082, 0x800000000000808A, 0x8000000080008000, 0x000000000000808B,
      0x0000000080000001, 0x8000000080008081, 0x8000000000008009, 0x000000000000008A, 0x0000000000000088,
      0x0000000080008009, 0x000000008000000A, 0x000000008000808B, 0x800000000000008B, 0x8000000000008089,
      0x8000000000008003, 0x8000000000008002, 0x8000000000000080, 0x000000000000800A, 0x800000008000000A,
      0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]
ROT = [[0, 36, 3, 41, 18], [1, 44, 10, 45, 2], [62, 6, 43, 15, 61], [28, 55, 25, 21, 56], [27, 20, 39, 8, 14]]


def rol(x, n):
    return ((x << n) | (x >> (64 - n))) & U64 if n else x


def keccakf(A):
    A = list(A)
    for rc in RC:
        C = [A[x] ^ A[x + 5] ^ A[x + 10] ^ A[x + 15] ^ A[x + 20] for x in range(5)]
        D = [C[(x - 1) % 5] ^ rol(C[(x + 1) % 5], 1) for x in range(5)]
        A = [A[i] ^ D[i % 5] for i in range(25)]
        B = [0] * 25
        for x in range(5):
            for y in range(5):
                B[y + 5 * ((2 * x + 3 * y) % 5)] = rol(A[x + 5 * y], ROT[x][y])
        A = [B[i] ^ ((~B[(i % 5 + 1) % 5 + 5 * (i // 5)]) & B[(i % 5 + 2) % 5 + 5 * (i // 5)]) for i in range(25)]
        A[0] ^= rc
    return A


def weave(L):
    return sum(((L[k] >> z) & 1) << (4 * z + k) for k in range(4) for z in range(64))


def lane4(w, k):
    return sum(((w >> (4 * z + k)) & 1) << z for z in range(64))


@functools.lru_cache(maxsize=None)
def helper1(inp):
    out = keccakf([int.from_bytes(inp[32 * i:32 * i + 32], "big") for i in range(25)])
    return b"".join(x.to_bytes(32, "big") for x in out)


@functools.lru_cache(maxsize=None)
def helper4(inp):
    W = [int.from_bytes(inp[32 * i:32 * i + 32], "big") for i in range(25)]
    S = [keccakf([lane4(w, k) for w in W]) for k in range(4)]
    out = [weave([S[k][i] for k in range(4)]) for i in range(25)]
    out += [sum(S[k][i] << (64 * k) for k in range(4)) for i in range(21)]
    return b"".join(x.to_bytes(32, "big") for x in out)


def reply(addr, inp, imms=IMMS):
    if addr == imms["k4"] and addr:
        assert len(inp) == 800
        return helper4(inp)
    if addr in (imms["h44"], imms["h65"], imms["h87"]):
        assert len(inp) == 800
        return helper1(inp)
    return None


VREPLY = {}    # calldata -> (success, return data) of the verifier; default: the accepting word
ACCEPT = (1, (0x024AD318).to_bytes(4, "big") + bytes(28))


class Machine:
    """The state before one instruction. The stack has its top at the end."""

    def __init__(self, cd, imms=IMMS):
        self.cd, self.imms = cd, imms
        self.pc, self.st, self.mem, self.rd, self.halt = 0, [], bytearray(1 << 17), b"", None

    def copy(self):
        m = Machine(self.cd, self.imms)
        m.pc, m.st, m.mem, m.rd, m.halt = self.pc, list(self.st), bytearray(self.mem), self.rd, self.halt
        return m

    def cdbytes(self, a, n):
        return bytes(self.cd[a + i] if a + i < len(self.cd) else 0 for i in range(n))

    def ml(self, a):
        return int.from_bytes(self.mem[a:a + 32], "big")

    def step(self):
        st, mem, pc = self.st, self.mem, self.pc
        if pc in IMM:
            st.append(self.imms[IMM[pc]])
            self.pc += 33
            return
        o = RUN[pc]
        if 0x5F <= o <= 0x7F:
            n = o - 0x5F
            st.append(int.from_bytes(RUN[pc + 1:pc + 1 + n], "big"))
            self.pc += 1 + n
            return
        if 0x80 <= o <= 0x8F:
            st.append(st[-(o - 0x7F)])
        elif 0x90 <= o <= 0x9F:
            k = o - 0x8F
            st[-1], st[-1 - k] = st[-1 - k], st[-1]
        elif o in VAL:
            a, b = st.pop(), st.pop()
            st.append(VAL[o](a, b))
        elif o == 0x09:
            a, b, n = st.pop(), st.pop(), st.pop()
            st.append(a * b % n if n else 0)
        elif o == 0x15:
            st.append(int(st.pop() == 0))
        elif o == 0x19:
            st.append(M - 1 - st.pop())
        elif o == 0x1A:
            i, x = st.pop(), st.pop()
            st.append((x >> (8 * (31 - i))) & 255 if i < 32 else 0)
        elif o == 0x34:
            st.append(0)
        elif o == 0x35:
            st.append(int.from_bytes(self.cdbytes(st.pop(), 32), "big"))
        elif o == 0x36:
            st.append(len(self.cd))
        elif o == 0x37:
            d, a, n = st.pop(), st.pop(), st.pop()
            mem[d:d + n] = self.cdbytes(a, n)
        elif o == 0x39:
            d, a, n = st.pop(), st.pop(), st.pop()
            mem[d:d + n] = (RUN[a:a + n]).ljust(n, b"\0")
        elif o == 0x3D:
            st.append(len(self.rd))
        elif o == 0x3E:
            d, a, n = st.pop(), st.pop(), st.pop()
            mem[d:d + n] = self.rd[a:a + n]
        elif o == 0x50:
            st.pop()
        elif o == 0x51:
            st.append(self.ml(st.pop()))
        elif o == 0x52:
            a, v = st.pop(), st.pop()
            mem[a:a + 32] = v.to_bytes(32, "big")
        elif o == 0x53:
            a, v = st.pop(), st.pop()
            mem[a] = v & 255
        elif o == 0x5A:
            st.append(1 << 40)
        elif o == 0x5B:
            pass
        elif o == 0x56:
            self.pc = st.pop()
            assert self.pc in DEST_SET
            return
        elif o == 0x57:
            d, c = st.pop(), st.pop()
            if c:
                assert d in DEST_SET
                self.pc = d
                return
        elif o == 0x5E:
            d, s, n = st.pop(), st.pop(), st.pop()
            mem[d:d + n] = bytes(mem[s:s + n])
        elif o == 0x20:
            a, n = st.pop(), st.pop()
            st.append(int.from_bytes(hashlib.sha3_256(bytes(mem[a:a + n])).digest(), "big"))
        elif o == 0xFA:
            _, a, ao, an, ro, rn = [st.pop() for _ in range(6)]
            out = reply(a, bytes(mem[ao:ao + an]), self.imms)
            ok, self.rd = VREPLY.get(self.cd, ACCEPT) if out is None else (1, out)
            n = min(rn, len(self.rd))
            mem[ro:ro + n] = self.rd[:n]
            st.append(ok)
        elif o in (0xF3, 0xFD):
            a, n = st.pop(), st.pop()
            self.halt = ("ret" if o == 0xF3 else "rev", bytes(mem[a:a + n]))
            return
        elif o == 0x00:
            self.halt = ("stop", b"")
            return
        else:
            raise SystemExit(f"opcode {o:#x} at {pc}")
        self.pc += 1


DEST_SET = set(DESTS)
TRACES = {}


SNAP = {}
EVERY = 4000


def trace(cd):
    """The pcs of the run on cd."""
    if cd not in TRACES:
        m, tr, SNAP[cd] = Machine(cd), [], []
        while not m.halt:
            if len(tr) % EVERY == 0:
                SNAP[cd].append(m.copy())
            tr.append(m.pc)
            m.step()
        TRACES[cd] = (tr, m.halt)
    return TRACES[cd]


def state(cd, t):
    """The state before step t of the run on cd."""
    trace(cd)
    m = SNAP[cd][t // EVERY].copy()
    for _ in range(t % EVERY):
        m.step()
    return m


POPS = {0x09: (3, 1), 0x15: (1, 1), 0x19: (1, 1), 0x20: (2, 1), 0x30: (0, 1), 0x34: (0, 1), 0x35: (1, 1), 0x36: (0, 1),
        0x37: (3, 0), 0x39: (3, 0), 0x3D: (0, 1), 0x3E: (3, 0), 0x50: (1, 0), 0x51: (1, 1), 0x52: (2, 0), 0x53: (2, 0),
        0x56: (1, 0), 0x57: (2, 0), 0x5A: (0, 1), 0x5B: (0, 0), 0x5E: (3, 0), 0xF3: (2, 0), 0xFA: (6, 1), 0xFD: (2, 0)}


def depth(path):
    """The number of stack elements that the instructions at the pcs `path` read."""
    h = low = 0
    for pc in path:
        o = RUN[pc]
        if pc in IMM or 0x5F <= o <= 0x7F:
            a, b = 0, 1
        elif 0x80 <= o <= 0x8F:
            a, b = o - 0x7F, o - 0x7E
        elif 0x90 <= o <= 0x9F:
            a = b = o - 0x8E
        else:
            a, b = POPS.get(o, (2, 1))
        low = min(low, h - a)
        h += b - a
    return max(1, -low)


# ------------------------------------------------------------------ keys
LEVELS = {44: (4, 4, 0x40), 65: (6, 5, 0x80), 87: (8, 7, 0xC0)}
EXPAND, SETKEY, VERIFY = 0xf7c01dce, 0x218ebfa3, 0x024ad318


def rej_prefix(rho, col, row, blocks):
    stream = hashlib.shake_128(rho + bytes([col, row])).digest(168 * blocks)
    out = []
    for t in range(0, len(stream), 3):
        z = stream[t] | (stream[t + 1] << 8) | ((stream[t + 2] & 0x7F) << 16)
        if z < Q:
            out.append(z)
            if len(out) == 256:
                break
    return out


def wire_key(lv, blocks, rnd, rho=None, mode=0):
    """A wire key: rho, tr, t1 and the fields random, polynomial f derived from blocks[f] blocks, or explicit."""
    k, l, b0 = LEVELS[lv]
    nA = k * l
    m = (nA + 7) // 8
    mask = sum(1 << f for f in range(nA) if f not in blocks)
    rho = rho or bytes(rnd.randrange(256) for _ in range(32))
    out = bytes([b0 | mode]) + mask.to_bytes(m, "big") + (rho if blocks else b"")
    out += bytes(rnd.randrange(256) for _ in range(64 + (320 if mode else 736) * k))
    out += bytes(blocks[f] for f in sorted(blocks))
    for f in range(nA):
        w = len(rej_prefix(rho, f % l, f // l, blocks[f])) // 8 if f in blocks else 0
        out += bytes(rnd.randrange(256) for _ in range(23 * (32 - w)))
    return out


def pad32(b):
    return b + b"\0" * ((-len(b)) % 32)


def w32(x):
    return x.to_bytes(32, "big")


def call_key(sel, key):
    return sel.to_bytes(4, "big") + w32(32) + w32(len(key)) + pad32(key)


def call_verify(key, h, sig):
    a = 96
    b = a + 32 + len(pad32(key))
    return VERIFY.to_bytes(4, "big") + w32(a) + h + w32(b) + w32(len(key)) + pad32(key) + w32(len(sig)) + pad32(sig)
