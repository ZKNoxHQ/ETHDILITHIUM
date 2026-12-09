#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# gen_f1600_170.py -- emits test/f1600_170.hex: the external Keccak-f[1600] and
# batched SHAKE256 helper contract (21,554 bytes of EVM runtime; 29,145 frame
# gas on the 800-byte permutation interface, 29,102 gas for the 24-round core).
#
#   python3 -I -B pythonref/gen_f1600_170.py > test/f1600_170.hex
#
# Two calldata interfaces, matching ZKNOX_shake_fast.sol / ZKNOX_shake_compact.sol:
#   800 bytes   25 clean 64-bit lanes in (word i = lane x + 5y), 25 clean lanes out
#   != 800 B    SHAKE256(calldata), first 136 squeezed bytes out (one STATICCALL)
#
# Provenance & credits:
# - 24-round Keccak-f[1600] body from @akwayi20, MuncleUscles/pq-ratchets PR #92
#   (https://github.com/MuncleUscles/pq-ratchets/pull/92): replication-rotated
#   kind-0 theta parities (chunk 3 of C * (REP4 << 1)) and exact dynamic
#   programme over carried-lane stack depths, refresh copies and chi row order.
# - Built on MuncleUscles/pq-ratchets PR #68 (@using-system, zero-gap 64-byte
#   lane slots), PR #65 (@instasamer, fused MUL replicate-and-rotate), PR #58
#   (@kirilaa, cross-round stack carry), and PR #57 (David Riudor / @riudor,
#   one-shift rho, in-place slot permutation, complement pattern and searched
#   theta/chi schedules).
# - Licensing & relicensing record: upstream MuncleUscles/pq-ratchets PRs #57,
#   #58, #65, #68, and #92 were originally covered by that repository's
#   pre-cutoff Apache-2.0 notice (Apache License, Version 2.0,
#   https://www.apache.org/licenses/LICENSE-2.0). All five contributors
#   explicitly granted their contributions under `CC0-1.0 OR MIT OR Apache-2.0
#   (at the recipient's choice)` in
#   https://github.com/MuncleUscles/pq-ratchets/issues/112:
#     * PR #57 (@riudor):       issuecomment-7523491828
#     * PR #58 (@kirilaa):      issuecomment-7522743987
#     * PR #65 (@instasamer):   issuecomment-7523601835
#     * PR #68 (@using-system): issuecomment-7524312142
#     * PR #92 (@akwayi20):     issuecomment-7523292239
#   MIT is elected here to match ZKNoxHQ/ETHDILITHIUM (SPDX-License-Identifier: MIT).
# - Descends from ZKNoxHQ/ETHFALCON pythonref/gen_keccak_helper.py (Q-form
#   replicated-lane helper and dual raw-permutation / SHAKE256 calldata
#   interface, MIT).
#
# MIT License
#
# Copyright (c) 2018 Thomas Prest
# Copyright (c) 2026 ZKNox & pq-ratchets contributors (@riudor, @kirilaa, @instasamer, @using-system, @akwayi20)
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
import sys

RC = [
    0x0000000000000001, 0x0000000000008082, 0x800000000000808A, 0x8000000080008000,
    0x000000000000808B, 0x0000000080000001, 0x8000000080008081, 0x8000000000008009,
    0x000000000000008A, 0x0000000000000088, 0x0000000080008009, 0x000000008000000A,
    0x000000008000808B, 0x800000000000008B, 0x8000000000008089, 0x8000000000008003,
    0x8000000000008002, 0x8000000000000080, 0x000000000000800A, 0x800000008000000A,
    0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008,
]
RHO = [[0, 36, 3, 41, 18], [1, 44, 10, 45, 2], [62, 6, 43, 15, 61], [28, 55, 25, 21, 56], [27, 20, 39, 8, 14]]
REP4 = 0x0000000000000001000000000000000100000000000000010000000000000001
M64 = 0xFFFFFFFFFFFFFFFF
K8 = 0xFF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00
K16 = 0xFFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000
K32 = 0xFFFFFFFF00000000FFFFFFFF00000000FFFFFFFF00000000FFFFFFFF00000000
W256 = (1 << 256) - 1
SB = 0            # 25 zero-gap 64-byte round slots in [0, 1600)
SCR = 0x640       # 160-byte SHAKE256 rate block buffer in [1600, 1760), disjoint from [0, 1600)
OFF_SLOT = 0x6E0  # current calldata offset for batched SHAKE256 in [1760, 1792)

# Physical slot of each logical in-place slot, chosen by bipartite matching so
# round 0 never overwrites an input lane in [0, 800) before reading it and
# round 23 never overwrites a slot before reading it.
PI = [7, 19, 8, 24, 0, 6, 23, 3, 5, 20, 22, 11, 21, 13, 4, 15, 2, 9, 18, 17, 16, 10, 14, 1, 12]
# Lanes (x + 5y) stored complemented between rounds
LC = (0, 4, 8, 9, 13, 14, 18, 20)
# Theta schedule: Lk = column parity k, Di = DUPi, Si = SWAPi, R = rotl 1, Xk = xor -> D[k]
THETA = "L0L1L2L3L4D4RD2X0D4RD7X1D4RD7X2D4RD7X3D9RD7X4"
# Chi rows for round 0 (plain in, LC out), rounds 1..22, and round 23 (LC in, plain out)
ROWS = {
    "first": [
        (20, "OAOAA", "----1", "L0L1L2D1L3D1D3T1D5X1L4D1D7T3D3X3D5D7NT4D2X4T2X2T0X0"),
        (10, "AOAAO", "---1-", "L0L1L2D1L3D1D3T1D5X1L4D1ND7T3D3X3D5D7T4D2X4T2X2T0X0"),
        (10, "AOAAO", "---1-", "L0L1L2D1L3D1D3T1D5X1L4D1ND7T3D3X3D5D7T4D2X4T2X2T0X0"),
        (5, "OAOOA", "--2--", "L0L1L2D1L3D1D3T1D5X1L4D1D7T3D3X3D5D7T4D2X4NT2X2T0X0"),
        (20, "OAOAO", "----2", "L0L1L2D1L3L4D1D3T2D4X2D1D7T3D3X3D5ND7T4X4T1D3X1T0X0"),
    ],
    "mid": [
        (0, "OAOAA", "----1", "L0L1L2D1L3D1D3T1D5X1L4D1D7T3D3X3D5D7NT4D2X4T2X2T0X0"),
        (0, "OAOOA", "---1-", "L0L1L2D1L3D1D3T1D5X1L4D1ND7T3D3X3D5D7T4D2X4T2X2T0X0"),
        (0, "AOAAO", "---1-", "L0L1L2D1L3D1D3T1D5X1L4D1ND7T3D3X3D5D7T4D2X4T2X2T0X0"),
        (0, "AOAAO", "--2--", "L0L1L2D1L3D1D3T1D5X1L4D1D7T3D3X3D5D7T4D2X4NT2X2T0X0"),
        (0, "AOAOA", "1o---", "L0L2L1D1D4T4L4L3D1D3T2D6X2D1D6T1D5X1D2D7T3X3X4NT0X0"),
    ],
    "last": [
        (0, "OAOAO", "o---2", "L0L1L2D1L3D1D3T1D5X1L4D1D7T3D3X3D5ND7T4D2X4T2X2T0X0"),
        (0, "OAOAA", "---2o", "L0L1L2D1L3D1D3T1D5X1L4D1D7NT3D3X3D5D7T4D2X4T2X2T0X0"),
        (0, "AOAOO", "---2o", "L0L1L2D1L3D1D3T1D5X1L4D1D7NT3D3X3D5D7T4D2X4T2X2T0X0"),
        (0, "AOAAO", "--2o-", "L0L1L2D1L3D1D3T1D5X1L4D1D7T3D3X3D5D7T4D2X4NT2X2T0X0"),
        (0, "OOAOA", "2o---", "L0L1L2D1L3L4D1D3T2D4X2D1D7T3D3X3D5D7T4X4T1D3X1NT0X0"),
    ],
}


def natural(x, y):
    return x + 5 * y


def sigma(x, y):
    k = (2 * x + 3 * y) % 5
    return (3 * (y - 3 * k)) % 5 + 5 * k


def steps(s):
    out = []
    i = 0
    while i < len(s):
        if s[i] in "RN":
            out.append((s[i], 0))
            i += 1
        else:
            out.append((s[i], int(s[i + 1], 16)))
            i += 2
    return out


class Emit:
    def __init__(self):
        self.code = bytearray()
        self.h = 0
        self.labels = {}
        self.fixups = []

    def op(self, b, delta):
        self.code.append(b)
        self.h += delta

    def push(self, v):
        n = (v.bit_length() + 7) // 8
        self.code.append(0x5F + n)
        self.code += v.to_bytes(n, "big")
        self.h += 1

    def label(self, name):
        self.labels[name] = len(self.code)
        self.op(0x5B, 0)

    def push_label(self, name):
        self.code.append(0x61)
        self.fixups.append((len(self.code), name))
        self.code += b"\x00\x00"
        self.h += 1

    def jump(self, name):
        self.push_label(name)
        self.op(0x56, -1)

    def jumpi(self, name):
        self.push_label(name)
        self.op(0x57, -2)

    def patch(self):
        for pos, name in self.fixups:
            off = self.labels[name]
            assert self.code[off] == 0x5B
            self.code[pos] = off >> 8
            self.code[pos + 1] = off & 0xFF

    def dup(self, d):
        assert 1 <= d <= 16, d
        self.op(0x7F + d, 1)

    def swap(self, d):
        assert 1 <= d <= 16, d
        self.op(0x8F + d, 0)

    def dup_abs(self, idx):
        self.dup(self.h - idx)

    def mload_at(self, addr):
        self.push(addr)
        self.op(0x51, 0)

    def mstore_at(self, addr):
        self.push(addr)
        self.op(0x52, -2)


# Per-round (keep rows, refresh rows, chi row order) from exact DP over carry depths
SCHED = [
    ((0, 1, 2, 3), (), (1, 0, 2, 3, 4)),
    ((0, 1, 2, 3, 4), (), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3), (3, 4), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3, 4), (3,), (3, 4, 1, 0, 2)),
    ((0, 1, 2, 3), (4, 3), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3, 4), (3,), (3, 4, 1, 0, 2)),
    ((0, 1, 2, 3), (4, 3), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3, 4), (3,), (3, 4, 1, 0, 2)),
    ((0, 1, 2, 3), (4, 3), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3, 4), (3,), (3, 4, 1, 0, 2)),
    ((0, 1, 2, 3), (4, 3), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3, 4), (3,), (3, 4, 1, 0, 2)),
    ((0, 1, 2, 3), (4, 3), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3, 4), (3,), (3, 4, 1, 0, 2)),
    ((0, 1, 2, 3), (4, 3), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3, 4), (3,), (3, 4, 1, 0, 2)),
    ((0, 1, 2, 3), (4, 3), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3, 4), (3,), (3, 4, 1, 0, 2)),
    ((0, 1, 2, 3), (4, 3), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3, 4), (3,), (3, 4, 1, 0, 2)),
    ((0, 1, 2, 3), (4, 3), (4, 3, 1, 0, 2)),
    ((0, 1, 2, 3, 4), (3,), (3, 0, 1, 4, 2)),
    ((0, 1, 2, 4), (4, 3), (3, 0, 1, 2, 4)),
    ((), (), (1, 2, 4, 0, 3)),
]


def round_schedule(t):
    return SCHED[t]


def keccak_round(e, t, incoming):
    keep, refresh, order = round_schedule(t)
    outgoing = {}
    first, last = t == 0, t == 23
    kind = t % 3  # 0: fused replicate-and-rotate, 1: shift, 2: shift then clean
    src = natural if t % 2 == 0 else sigma
    dst = sigma if t % 2 == 0 else natural

    def load_lane(x, y):
        if (x, y) in incoming:
            e.dup_abs(incoming[x, y])
        elif first:
            e.mload_at(32 * natural(x, y))           # clean 64-bit words at [0, 800)
        elif kind == 0:
            e.mload_at(SB + 64 * PI[src(x, y)])      # zero gap + chunk 3: clean lane
        else:
            e.mload_at(SB + 64 * PI[src(x, y)] + 24)

    base = e.h
    st = []
    for a, k in steps(THETA):
        if a == "L":
            load_lane(k, 0)
            for y in range(1, 5):
                load_lane(k, y)
                e.op(0x18, -1)
            st.append("c")
        elif a == "D":
            e.dup(k)
            st.append(st[-k])
        elif a == "S":
            e.swap(k)
            st[-1], st[-1 - k] = st[-1 - k], st[-1]
        elif a == "R":
            if kind == 0:  # exact rotl(C, 1) of clean 64-bit C: chunk 3 of C * (REP4 << 1)
                e.push((REP4 << 1) & W256)
                e.op(0x02, -1)
                e.push(192)
                e.op(0x1C, -1)
            else:
                e.push(1)
                e.op(0x1B, -1)
        else:
            e.op(0x18, -1)
            st.pop()
            st[-1] = k
    assert e.h == base + len(st)
    d = dict((st[i], base + i) for i in range(len(st)) if st[i] != "c")
    assert len(d) == 5
    for row in refresh:
        key = (0, row)
        e.dup_abs(incoming[key])
        incoming[key] = e.h - 1
    for yp in order:
        pre, ops, nots, sched = ROWS["first" if first else "last" if last else "mid"][yp]
        h0 = e.h
        for a, k in steps(sched):
            if a == "L":
                y = k
                x = (3 * (yp - 3 * k)) % 5
                load_lane(x, y)
                e.dup_abs(d[x])
                e.op(0x18, -1)
                if kind == 0:
                    e.push((REP4 << RHO[x][y]) & W256)
                    e.op(0x02, -1)
                elif RHO[x][y]:
                    e.push(RHO[x][y])
                    e.op(0x1B, -1)
                if (pre >> k) & 1:
                    e.op(0x19, 0)
            elif a == "D":
                e.dup(k)
            elif a == "S":
                e.swap(k)
            elif a == "N":
                e.op(0x19, 0)
            elif a == "T":
                e.op(0x16 if ops[k] == "A" else 0x17, -1)
            else:
                e.op(0x18, -1)
                if k == 0 and yp == 0:
                    e.push(RC[t] << 192 if kind == 2 else RC[t] * (REP4 - 1))
                    e.op(0x18, -1)
                if nots[k] == "o":
                    e.op(0x19, 0)
                carried = k == 0 and yp in keep
                if kind == 2 and (carried or last):
                    e.push(192)
                    e.op(0x1C, -1)
                if carried:
                    outgoing[k, yp] = e.h - 1
                elif last:
                    e.mstore_at(32 * dst(k, yp))     # clean words at [0, 800)
                else:
                    e.mstore_at(SB + 64 * PI[dst(k, yp)] + 24)
        assert e.h == h0 + int(yp in keep)
    return outgoing


def emit_grev(e, k8_idx, k16_idx, k32_idx):
    """Reverse byte order within each of the four 64-bit lanes of top-of-stack."""
    for k_idx, s in ((k8_idx, 8), (k16_idx, 16), (k32_idx, 32)):
        e.dup(1)
        e.dup_abs(k_idx)
        e.op(0x16, -1)
        e.dup(1)
        e.push(s)
        e.op(0x1C, -1)
        e.swap(2)
        e.op(0x18, -1)
        e.push(s)
        e.op(0x1B, -1)
        e.op(0x17, -1)


def build():
    e = Emit()
    cuts = []
    # Dispatch: calldatasize == 800 -> raw 25-lane Keccak-f[1600], else batched SHAKE256
    e.op(0x36, 1)
    e.push(800)
    e.op(0x03, -1)
    e.jumpi("SPONGE")
    # Raw 800-byte entry: copy the 25 clean lanes to memory words 0..24
    e.push(800)
    e.push(0)
    e.push(0)
    e.op(0x37, -3)
    e.label("BODY")
    incoming = {}
    for t in range(24):
        cuts.append((len(e.code), e.h, incoming.copy()))
        incoming = keccak_round(e, t, incoming)
    cuts.append((len(e.code), e.h, incoming))
    dead = e.h
    # Exit dispatch: calldatasize == 800 returns [0, 800) directly; else continue sponge
    e.op(0x36, 1)
    e.push(800)
    e.op(0x03, -1)
    e.jumpi("SPONGE_CONT")
    e.push(800)
    e.push(0)
    e.op(0xF3, -2)

    # ---- Batched SHAKE256(calldata) -> first 136 squeezed bytes ----
    e.h = 0
    e.label("SPONGE")
    e.push(0)
    e.mstore_at(OFF_SLOT)
    e.label("LOOP")
    e.mload_at(OFF_SLOT)
    e.push(136)
    e.dup(2)
    e.push(SCR)
    e.op(0x37, -3)             # CALLDATACOPY(SCR, off, 136), zero-filled past calldatasize
    e.op(0x36, 1)
    e.op(0x03, -1)             # rem = calldatasize - off
    e.dup(1)
    e.push(136)
    e.op(0x11, -1)             # 136 > rem
    e.op(0x15, 0)              # rem >= 136
    e.jumpi("FULL_BLK")
    # Final block (0 <= rem <= 135): FIPS 202 SHAKE domain 0x1f at rem, ^= 0x80 at byte 135
    e.push(0x1F)
    e.swap(1)
    e.push(SCR)
    e.op(0x01, -1)
    e.op(0x53, -2)
    e.mload_at(SCR + 104)
    e.push(0x80)
    e.op(0x18, -1)
    e.mstore_at(SCR + 104)
    e.jump("ABSORB")

    e.h = 1
    e.label("FULL_BLK")
    e.op(0x50, -1)

    e.label("ABSORB")
    assert e.h == 0
    e.push(M64)
    e.push(K8)
    e.push(K16)
    e.push(K32)
    for k in range(4):
        e.mload_at(SCR + 32 * k)
        emit_grev(e, 1, 2, 3)
        for m in range(3):
            e.dup(1)
            e.push(192 - 64 * m)
            e.op(0x1C, -1)
            if m > 0:
                e.dup_abs(0)
                e.op(0x16, -1)
            e.mload_at(32 * (4 * k + m))
            e.op(0x18, -1)
            e.mstore_at(32 * (4 * k + m))
        e.dup_abs(0)
        e.op(0x16, -1)
        e.mload_at(32 * (4 * k + 3))
        e.op(0x18, -1)
        e.mstore_at(32 * (4 * k + 3))
    e.mload_at(SCR + 128)
    emit_grev(e, 1, 2, 3)
    e.push(192)
    e.op(0x1C, -1)
    e.mload_at(32 * 16)
    e.op(0x18, -1)
    e.mstore_at(32 * 16)
    for _ in range(4):
        e.op(0x50, -1)
    assert e.h == 0
    e.jump("BODY")

    e.h = dead
    e.label("SPONGE_CONT")
    e.mload_at(OFF_SLOT)
    e.dup(1)
    e.op(0x36, 1)
    e.op(0x03, -1)
    e.push(136)
    e.op(0x11, -1)
    e.jumpi("SQUEEZE")
    e.push(136)
    e.op(0x01, -1)
    e.mstore_at(OFF_SLOT)
    for _ in range(dead):
        e.op(0x50, -1)
    assert e.h == 0
    e.jump("LOOP")

    e.h = dead + 1
    e.label("SQUEEZE")
    base = e.h
    e.push(K8)
    e.push(K16)
    e.push(K32)
    for k in range(4):
        e.mload_at(32 * (4 * k))
        e.push(192)
        e.op(0x1B, -1)
        e.mload_at(32 * (4 * k + 1))
        e.push(128)
        e.op(0x1B, -1)
        e.op(0x17, -1)
        e.mload_at(32 * (4 * k + 2))
        e.push(64)
        e.op(0x1B, -1)
        e.op(0x17, -1)
        e.mload_at(32 * (4 * k + 3))
        e.op(0x17, -1)
        emit_grev(e, base, base + 1, base + 2)
        e.mstore_at(SCR + 32 * k)
    e.mload_at(32 * 16)
    e.push(192)
    e.op(0x1B, -1)
    emit_grev(e, base, base + 1, base + 2)
    e.mstore_at(SCR + 128)
    e.push(136)
    e.push(SCR)
    e.op(0xF3, -2)

    e.patch()
    return bytes(e.code), cuts


if __name__ == "__main__":
    sys.stdout.write(build()[0].hex())
