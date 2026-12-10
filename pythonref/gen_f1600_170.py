#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Current 24-round Keccak-f[1600] core: Evgeniy Kamyshev (@evgk), shared-rho
# PR #213 (keccak-shared-rho-products, CC0-1.0 OR MIT OR Apache-2.0, MIT
# elected here):
# https://github.com/MuncleUscles/pq-ratchets/blob/4cd088954c4bba97c2c97f1deb3d3d77faf62142/research/submissions/keccak-shared-rho-products.json
# Extends @playfaculty's clean-room 7-word diagonal SWAR generator in PR #204
# (keccak-diagonal-swar-23843, CC0-1.0 OR MIT OR Apache-2.0, MIT elected here):
# https://github.com/MuncleUscles/pq-ratchets/blob/24609c19b0e109a4cb6a600acc73b70ccf667b86/research/submissions/keccak-diagonal-swar-23843.json
# PR #213 also references @instasamer's top-aligned replication (PR #65) as
# related work, and PR #204 contextualizes prior rungs PR #201 (@luclu),
# PR #153 (@M1kuW1ll), PR #139 (@banse), and PR #127 (@riudor), all recorded
# under CC0-1.0 OR MIT OR Apache-2.0.
# Dual-entry relocation & parameterized Z3 wrapper proof design: @using-system
# (commit 533f731, MIT), integrating the MIT SHAKE256 sponge wrapper from
# @MuncleUscles (ETHDILITHIUM PR #44, 92db3e48) with tightened scratch layout
# ([864, 1056) directly above the [0, 864) diagonal core).
#
# Provenance of the preceding helper and its retained SHAKE wrapper:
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
# Copyright (c) 2026 ZKNox & pq-ratchets contributors (@evgk, @playfaculty, @using-system, @riudor, @kirilaa, @instasamer, @akwayi20)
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
import json
import sys
"""Keccak-f[1600] generator with shared two-lane rho products.
Based on the diagonal layout and generator published by playfaculty in PR 204.
For masked words with A at bits 128..191 and B at bits 0..63, multiplying
by (1 + 2^64) * 2^r duplicates and rotates A while also duplicating B.
The high 64 bits immediately give rotl(A,r). Shifting that same product
left by 128+s-r yields rotl(B,s) in the high lane. Only that high lane
survives the overlapping stores. The two products of the input by the
unshifted multiplier fill disjoint 64-bit slots, so no carries intervene.

Architecture:
  - State at round boundaries I_1 .. I_23 resides on the EVM stack (7 live state words + 1 global mask M_02)
    plus one invariant zero word at mem[736..767] (enabling unaligned MLOAD(744) = [0, 0, 0, C_0]):
      Stack top-to-bottom order at I_t (matching exact LIFO consumption order in round t):
        [-1] E_0_q3 = [rotl(A[4, 4], s_t), any, any, any]
        [-2] W_0    = [rotl(A[0, 0], s_t), rotl(A[1, 1], s_t), rotl(A[2, 2], s_t), rotl(A[3, 3], s_t)]
        [-3] W_3    = [rotl(A[3, 0], s_t), rotl(A[4, 1], s_t), rotl(A[0, 2], s_t), rotl(A[1, 3], s_t)]
        [-4] W_2    = [rotl(A[2, 0], s_t), rotl(A[3, 1], s_t), rotl(A[4, 2], s_t), rotl(A[0, 3], s_t)]
        [-5] E_PACK = [rotl(A[0, 4], s_t), rotl(A[1, 4], s_t), rotl(A[2, 4], s_t), rotl(A[3, 4], s_t)]
        [-6] W_1    = [rotl(A[1, 0], s_t), rotl(A[2, 1], s_t), rotl(A[3, 2], s_t), rotl(A[4, 3], s_t)]
        [-7] W_4    = [rotl(A[4, 0], s_t), rotl(A[0, 1], s_t), rotl(A[1, 2], s_t), rotl(A[2, 3], s_t)]
        [-8] M_02   = 0x0000000000000000ffffffffffffffff0000000000000000ffffffffffffffff
  - Each round consumes all 7 live input state words. At I_1 .. I_23,
    five unconstrained dead words sit below M_02. The raw exit has six
    dead words. M_02 is pushed once in R00 and carried through R23.
  - Non-trivial per-round uniform cut rotation schedule s_t (s_0 = 0, s_24 = 0, delta_0 = 0,
    delta_1..21 = +2, delta_22 = 50, delta_23 = 36) places an effective r == 0 fast path on a q3 lane
    in every single round while shrinking bytecode below 23,900 bytes.
  - Each replication multiplier contains two set bits.
"""


U256 = 1 << 256
W256 = U256 - 1
M64 = (1 << 64) - 1
REP4 = 0x0000000000000001000000000000000100000000000000010000000000000001
M_02 = (M64 << 128) | M64
M_1 = M64 << 64
D4_MUL = ((1 << 193) | (1 << 129)) & W256

RHO_OFFSETS = (
    0, 1, 62, 28, 27,
    36, 44, 6, 55, 20,
    3, 10, 43, 25, 39,
    41, 45, 15, 21, 8,
    18, 2, 61, 56, 14,
)
RHO = [[RHO_OFFSETS[x + 5 * y] for y in range(5)] for x in range(5)]

ROUND_CONSTANTS = (
    0x0000000000000001, 0x0000000000008082, 0x800000000000808A, 0x8000000080008000,
    0x000000000000808B, 0x0000000080000001, 0x8000000080008081, 0x8000000000008009,
    0x000000000000008A, 0x0000000000000088, 0x0000000080008009, 0x000000008000000A,
    0x000000008000808B, 0x800000000000008B, 0x8000000000008089, 0x8000000000008003,
    0x8000000000008002, 0x8000000000000080, 0x000000000000800A, 0x800000008000000A,
    0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008,
)

# Core scratch lies below byte 864. Both deployed entry paths have msize = 1056 at all cuts.
#   [0..71]    : E-ring (address 0 uses PUSH0 3x/round)
#   [72..143]  : D-ring (PUSH1 offsets 72..112)
#   [144..367] : NEW_W_1..NEW_W_4 at stride 56 (144, 200, 256, 312)
#   [736..767] : Zero invariant word across I_1..I_23 (enables MLOAD(744) == [0, 0, 0, C_0])
#   [768..839] : C-ring (CRING + 32 = literal 800)
#   [800..855] : NEW_W_0 (written after C-ring dies; address is literal 800)
ERING = 0
DRING = 72
ZWORD = 736
CRING = 768
W_ADDRS = (800, 144, 200, 256, 312)

# Per-round uniform rotation deltas summing to 128 == 0 (mod 64):
#   delta_0  = 0  -> R00 hits r == 0 on (0, 0)
#   delta_1..21 = 2 -> R01..R21 hit r == 0 on k=2 q3 lane (2, 0)
#   delta_22 = 50 -> R22 hits r == 0 on E_0' q3 lane (4, 4)
#   delta_23 = 36 -> R23 hits r == 0 on k=3 q3 lane (3, 0)
ROUND_DELTAS = (0,) + (2,) * 21 + (50, 36)


def rotl64(v, r):
    r %= 64
    return (((v << r) | (v >> (64 - r))) & M64) if r else (v & M64)


def w_addr(k):
    return W_ADDRS[k]


def mul_q0_to_q3(r):
    return ((1 << (192 + r)) | (1 << (128 + r))) & W256


def mul_q1_to_q3(r):
    return ((1 << (128 + r)) | (1 << (64 + r))) & W256


def mul_q2_to_q3(r):
    return ((1 << (64 + r)) | (1 << r)) & W256


class CoreEmitter:
    def __init__(self):
        self.code = bytearray()
        self.h = 0
        self.top = 0

    @property
    def pc(self):
        return len(self.code)

    @property
    def msize(self):
        return ((self.top + 31) // 32) * 32

    def op(self, b, delta):
        self.code.append(b)
        self.h += delta

    def dup(self, d):
        if not (1 <= d <= 16):
            raise ValueError(f"DUP{d} out of range (h={self.h})")
        self.op(0x7F + d, 1)

    def swap(self, d):
        if not (1 <= d <= 16):
            raise ValueError(f"SWAP{d} out of range (h={self.h})")
        self.op(0x8F + d, 0)

    def dup_abs(self, idx):
        self.dup(self.h - idx)

    def mload_at(self, addr):
        self.push(addr)
        self.op(0x51, 0)
        self.top = max(self.top, addr + 32)

    def mstore_at(self, addr):
        self.push(addr)
        self.op(0x52, -2)
        self.top = max(self.top, addr + 32)

    def add(self):
        self.op(0x01, -1)

    def xor(self):
        self.op(0x18, -1)

    def and_(self):
        self.op(0x16, -1)

    def not_(self):
        self.op(0x19, 0)

    def shl(self, s):
        if s == 1:
            self.dup(1)
            self.add()
        elif s:
            self.push(s)
            self.op(0x1B, -1)

    def shr(self, s):
        if s:
            self.push(s)
            self.op(0x1C, -1)

    def mul(self, k):
        assert 0 < k.bit_count() <= 8, f"MUL constant popcount {k.bit_count()} > 8"
        self.push(k)
        self.op(0x02, -1)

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


def clean_mem_spec():
    return [
        {"off": 32 * i, "word": {"sublanes": [{"lane": i}, "zero", "zero", "zero"]}}
        for i in range(25)
    ]


def sublane_spec(lane, rot):
    return {"lane": lane, "rotl": rot} if rot else {"lane": lane}


def diag_cut_spec(pc, h, msize, w_out, epack_out, e0_out, m02_idx, rot=0, rounds=1):
    stack = ["any"] * h
    for k in range(5):
        stack[w_out[k]] = {
            "sublanes": [
                sublane_spec(((k + 3) % 5) + 15, rot),
                sublane_spec(((k + 2) % 5) + 10, rot),
                sublane_spec(((k + 1) % 5) + 5, rot),
                sublane_spec(((k + 0) % 5) + 0, rot),
            ]
        }
    stack[epack_out] = {
        "sublanes": [
            sublane_spec(23, rot),
            sublane_spec(22, rot),
            sublane_spec(21, rot),
            sublane_spec(20, rot),
        ]
    }
    stack[e0_out] = {"sublanes": ["any", "any", "any", sublane_spec(24, rot)]}
    stack[m02_idx] = {"const": hex(M_02)}
    return {
        "pc": pc,
        "msize": msize,
        "rounds": rounds,
        "stack": stack,
        "mem": [{"off": ZWORD, "word": {"const": "0x0"}}],
    }


def rot_q0_to_q3(e, r):
    if r == 0:
        e.shl(192)
    else:
        e.mul(mul_q0_to_q3(r))


def rot_q1_to_q3(e, r):
    if r == 0:
        e.shl(128)
    else:
        e.mul(mul_q1_to_q3(r))


def rot_q2_to_q3(e, r):
    if r == 0:
        e.shl(64)
    else:
        e.mul(mul_q2_to_q3(r))


def emit_epack_from_ering(e, er_base):
    """Pushes OUT_E_PACK onto stack from er_base[0..39] (writing er_base + 40)."""
    e.mload_at(er_base + 0)
    e.dup(1)
    e.mstore_at(er_base + 40)
    e.mload_at(er_base + 16)
    e.mload_at(er_base + 8)
    e.not_()
    e.and_()
    e.xor()


def emit_interleaved_chi(e, er_base, rc_val=0):
    """Consumes [B1, B2, OUT_E_PACK, B3, B4, B0] -> [O4, O1, OUT_E_PACK, O2, O3, O0, OUT_E_0_q3]."""
    base = e.h - 6
    # O1 = B1 ^ (~B2 & B3), bury into B2 slot via SWAP5
    e.dup(5)
    e.not_()
    e.dup(4)
    e.and_()
    e.dup(7)
    e.xor()
    e.swap(5)
    # O2 = B2 ^ (~B3 & B4), bury into B3 slot via SWAP4
    e.dup(4)
    e.not_()
    e.dup(4)
    e.and_()
    e.dup(2)
    e.xor()
    e.swap(4)
    # O3 = B3 ^ (~B4 & B0), bury into B4 slot via SWAP3
    e.dup(4)
    e.not_()
    e.dup(4)
    e.and_()
    e.xor()
    e.swap(3)
    # O4 = B4 ^ (~B0 & B1), bury into B1 slot via SWAP7
    e.dup(3)
    e.not_()
    e.dup(9)
    e.and_()
    e.xor()
    e.swap(7)
    # O0 = B0 ^ (~B1 & B2) ^ rc_val
    e.not_()
    e.and_()
    e.xor()
    if rc_val:
        e.push(rc_val)
        e.xor()
    # OUT_E_0_q3 = B4_e ^ (~B0_e & B1_e) placed at top of cut stack
    e.mload_at(er_base + 32)
    e.mload_at(er_base + 8)
    e.mload_at(er_base + 0)
    e.not_()
    e.and_()
    e.xor()
    w_out = {4: base + 0, 1: base + 1, 2: base + 3, 3: base + 4, 0: base + 5}
    return w_out, base + 2, base + 6


def rotate_pair(e, first, second, first_addr, second_addr):
    """The four lanes initially hold [0, A, 0, B] from high to low."""
    # Product with (1 + 2^64) * 2^first creates two adjacent copies of
    # each lane. The top 64 bits are rotl(A, first). A second shift picks
    # the requested 64-bit B window out of the same product.
    e.mul((1 + (1 << 64)) << first)
    e.dup(1)
    e.mstore_at(first_addr)
    e.shl(128 + second - first)
    e.mstore_at(second_addr)


def unpack_rotate_4lanes(e, k, yp, m02_idx, delta):
    """Unpack 4-lane word W_k' on top of stack, rotate each lane to q3, and MSTORE."""
    x0, x1, x2, x3 = (k + 0) % 5, (k + 1) % 5, (k + 2) % 5, (k + 3) % 5
    r0 = (RHO[x0][0] + delta) % 64
    r1 = (RHO[x1][1] + delta) % 64
    r2 = (RHO[x2][2] + delta) % 64
    r3 = (RHO[x3][3] + delta) % 64
    if yp < 4:
        kp0, kp1, kp2, kp3 = (0 - yp) % 5, (1 - yp) % 5, (2 - yp) % 5, (3 - yp) % 5
        if r0 == 0:
            e.dup(1)
            e.mstore_at(w_addr(kp0) + 8 * yp)
            e.dup(1)
            if r2 == 0:
                e.shl(128)
            else:
                e.push(M_1)
                e.and_()
                e.mul(mul_q1_to_q3(r2))
            e.mstore_at(w_addr(kp2) + 8 * yp)
            e.dup_abs(m02_idx)
            e.and_()
            rotate_pair(e, r1, r3, w_addr(kp1) + 8 * yp, w_addr(kp3) + 8 * yp)
        else:
            e.dup(1)
            e.shr(64)
            e.dup_abs(m02_idx)
            e.and_()
            rotate_pair(e, r0, r2, w_addr(kp0) + 8 * yp, w_addr(kp2) + 8 * yp)
            e.dup_abs(m02_idx)
            e.and_()
            rotate_pair(e, r1, r3, w_addr(kp1) + 8 * yp, w_addr(kp3) + 8 * yp)
    else:
        if r0 == 0:
            e.dup(1)
            e.mstore_at(ERING + 0)
        else:
            e.dup(1)
            e.shr(192)
            e.mul(mul_q0_to_q3(r0))
            e.mstore_at(ERING + 0)
        e.dup(1)
        e.dup_abs(m02_idx)
        e.and_()
        e.mul((1 + (1 << 64)) << r1)
        e.dup(1)
        e.mstore_at(ERING + 8)
        e.swap(1)
        if r2 == 0:
            e.shl(128)
        else:
            e.push(M_1)
            e.and_()
            e.mul(mul_q1_to_q3(r2))
        e.mstore_at(ERING + 16)
        e.shl(128 + r3 - r1)
        e.mstore_at(ERING + 24)


def emit_entry_and_r00(e, cuts, s1):
    delta0 = s1 % 64
    cuts.append({
        "pc": e.pc,
        "msize": e.msize,
        "rounds": 1,
        "stack": [],
        "mem": clean_mem_spec(),
    })

    # Stage 0 (R00): column parities retain the cyclic order of the diagonal core.
    col_order = (4, 0, 1, 2, 3)
    row_orders = (
        (0, 1, 2, 3, 4),
        (0, 1, 2, 3, 4),
        (0, 1, 2, 3, 4),
        (0, 1, 2, 3, 4),
        (1, 0, 2, 3, 4),
    )
    for x, ys in zip(col_order, row_orders):
        e.mload_at(32 * (x + 5 * ys[0]))
        for y in ys[1:]:
            e.mload_at(32 * (x + 5 * y))
            e.xor()

    base = e.h - 5
    st = list(range(5))
    theta_prog = "D1D5RX0S4D3RX2S2D6RX4S5D4RX1S3S1RX3"
    i = 0
    while i < len(theta_prog):
        ch = theta_prog[i]
        if ch == "R":
            e.mul(D4_MUL)
            e.shr(192)
            i += 1
        else:
            k = int(theta_prog[i + 1])
            i += 2
            if ch == "D":
                e.dup(k)
                st.append(st[-k])
            elif ch == "S":
                e.swap(k)
                st[-1], st[-1 - k] = st[-1 - k], st[-1]
            elif ch == "X":
                e.xor()
                st.pop()
                st[-1] = ("D", (4 + k) % 5)
    d_idx = {v[1]: base + idx for idx, v in enumerate(st)}

    # Push M_02 once for the entire 24-round permutation.
    e.push(M_02)
    m02_idx = e.h - 1

    def assemble_w(kp):
        for yp in range(4):
            xp = (kp + yp) % 5
            y = xp
            x = (3 * yp + xp) % 5
            r = (RHO[x][y] + delta0) % 64
            e.mload_at(32 * (x + 5 * y))
            e.dup_abs(d_idx[x])
            e.xor()
            rot_q0_to_q3(e, r)
            e.mstore_at(800 + 8 * yp)
        e.mload_at(800)

    # Assemble B1 and B2 first; lanes 19 and 20 at mem[608..671] are now dead and reused for R00 E-ring.
    assemble_w(1)
    assemble_w(2)

    er0 = 608
    for y in range(4):
        x = (2 + y) % 5
        r = (RHO[x][y] + delta0) % 64
        e.mload_at(32 * (x + 5 * y))
        e.dup_abs(d_idx[x])
        e.xor()
        rot_q0_to_q3(e, r)
        e.mstore_at(er0 + 8 * y)
    e.mload_at(32 * 21)
    e.dup_abs(d_idx[1])
    e.xor()
    rot_q0_to_q3(e, (RHO[1][4] + delta0) % 64)
    e.mstore_at(er0 + 32)
    emit_epack_from_ering(e, er0)

    assemble_w(3)
    assemble_w(4)
    assemble_w(0)

    rc0 = rotl64(ROUND_CONSTANTS[0], s1) << 192
    w_out, epack_out, e0_out = emit_interleaved_chi(e, er0, rc_val=rc0)

    # Establish zero invariant at mem[736..767] once for stages 1..23.
    e.push(0)
    e.mstore_at(ZWORD)

    cuts.append(diag_cut_spec(e.pc, e.h, e.msize, w_out, epack_out, e0_out, m02_idx, rot=s1, rounds=1))
    return w_out, epack_out, e0_out, m02_idx


def emit_diag_round(e, t, w_idx, epack_idx, e0_idx, m02_idx, s_in, s_out, cuts, final=False):
    delta = (s_out - s_in) % 64

    # 1. Horner-shared column parities C_4_q3 (at CRING + 32 = 800) and C_0123.
    e.dup_abs(w_idx[3])
    e.shr(64)
    e.dup_abs(w_idx[2])
    e.xor()
    e.shr(64)
    e.dup_abs(w_idx[1])
    e.xor()
    e.dup(1)
    e.shl(192)
    e.dup_abs(w_idx[4])
    e.xor()
    e.dup_abs(e0_idx)
    e.xor()
    e.mstore_at(CRING + 32)
    e.shr(64)
    e.dup_abs(w_idx[2])
    e.shl(64)
    e.dup_abs(w_idx[3])
    e.xor()
    e.shl(64)
    e.dup_abs(w_idx[4])
    e.xor()
    e.shl(64)
    e.xor()
    e.dup_abs(w_idx[0])
    e.xor()
    e.dup_abs(epack_idx)
    e.xor()

    # 2. Store C_0123 at CRING + 0 and CRING + 40; compute D_4_q3 via zero-prefixed MLOAD(744); consume E_0_q3 (#1).
    e.dup(1)
    e.mstore_at(CRING + 0)
    e.mstore_at(CRING + 40)

    e.mload_at(CRING - 24)
    e.mul(D4_MUL)
    e.mload_at(CRING + 24)
    e.xor()
    e.dup(1)
    e.mstore_at(DRING + 32)
    e.xor()
    r44 = (RHO[4][4] + delta) % 64
    if r44 != 0:
        e.shr(192)
        e.mul(mul_q0_to_q3(r44))
    e.mstore_at(w_addr(4) + 0)

    # Single-mask MUX 4-way SIMD rotl1 -> D_0123 -> D-ring at DRING = 72..143.
    e.mload_at(CRING + 32)
    e.mload_at(CRING + 8)
    e.dup(1)
    e.shl(1)
    e.swap(1)
    e.shr(63)
    e.dup(2)
    e.xor()
    e.push(REP4)
    e.and_()
    e.xor()
    e.xor()
    e.dup(1)
    e.mstore_at(DRING + 0)
    e.dup(1)
    e.mstore_at(DRING + 40)

    # 3. Consume W_0 (#2), W_3 (#3), and W_2 (#4) directly from top of stack in LIFO order.
    e.xor()
    unpack_rotate_4lanes(e, 0, 0, m02_idx, delta)

    e.mload_at(DRING + 24)
    e.xor()
    unpack_rotate_4lanes(e, 3, 1, m02_idx, delta)

    e.mload_at(DRING + 16)
    e.xor()
    unpack_rotate_4lanes(e, 2, 4, m02_idx, delta)

    # 4. Consume E_PACK (#5), emit E_13s lanes ((2,4) and (0,4)), and mask exposed E_PACK' to E_02.
    e.mload_at(DRING + 0)
    e.xor()
    e.dup(1)
    e.shr(64)
    e.dup_abs(m02_idx)
    e.and_()
    rotate_pair(e, (RHO[0][4] + delta) % 64, (RHO[2][4] + delta) % 64,
                w_addr(2) + 16, w_addr(3) + 8)
    e.dup_abs(m02_idx)
    e.and_()

    if not final:
        # 5. Pre-store B4 to ERING + 32, 1-SWAP1 consume W_1 (#6), consume E_02 for (3,4), 0-SWAP1 consume W_4 (#7).
        r1e = (RHO[1][4] + delta) % 64
        r3e = (RHO[3][4] + delta) % 64
        e.mul((1 + (1 << 64)) << r1e)
        e.dup(1)
        e.mstore_at(ERING + 32)

        e.swap(1)
        e.mload_at(DRING + 8)
        e.xor()
        unpack_rotate_4lanes(e, 1, 2, m02_idx, delta)

        e.shl(128 + r3e - r1e)
        e.mstore_at(w_addr(1) + 24)

        e.mload_at(DRING + 32)
        e.xor()
        unpack_rotate_4lanes(e, 4, 3, m02_idx, delta)

        # 6. Interleaved OUT_E_PACK + 5-word consuming W-chi + OUT_E_0_q3 -> exact 7-word LIFO cut frame.
        e.mload_at(w_addr(1))
        e.mload_at(w_addr(2))
        emit_epack_from_ering(e, ERING)
        e.mload_at(w_addr(3))
        e.mload_at(w_addr(4))
        e.mload_at(w_addr(0))
        rc_t = rotl64(ROUND_CONSTANTS[t], s_out) << 192
        w_out, epack_out, e0_out = emit_interleaved_chi(e, ERING, rc_val=rc_t)
        cuts.append(diag_cut_spec(e.pc, e.h, e.msize, w_out, epack_out, e0_out, m02_idx, rot=s_out, rounds=1))
        return w_out, epack_out, e0_out, m02_idx

    # Final round (t == 23, s_out == 0): write clean 800-byte output to mem[0..799] -> cut I_24 -> RETURN.
    e.swap(1)
    e.mload_at(DRING + 8)
    e.xor()
    unpack_rotate_4lanes(e, 1, 2, m02_idx, delta)

    e.dup(1)
    rot_q0_to_q3(e, (RHO[3][4] + delta) % 64)
    e.mstore_at(w_addr(1) + 24)

    e.swap(1)
    e.mload_at(DRING + 32)
    e.xor()
    unpack_rotate_4lanes(e, 4, 3, m02_idx, delta)

    rot_q2_to_q3(e, (RHO[1][4] + delta) % 64)
    e.dup(1)
    e.mstore_at(ERING + 32)
    e.mload_at(ERING + 8)
    e.mload_at(ERING + 0)
    e.not_()
    e.and_()
    e.xor()
    e.shr(192)
    e.mstore_at(32 * 24)

    e.push(M64)
    m64_idx = e.h - 1
    emit_epack_from_ering(e, ERING)

    e.dup(1)
    e.shr(192)
    e.mstore_at(32 * 20)
    e.dup(1)
    e.shr(128)
    e.dup_abs(m64_idx)
    e.and_()
    e.mstore_at(32 * 21)
    e.dup(1)
    e.shr(64)
    e.dup_abs(m64_idx)
    e.and_()
    e.mstore_at(32 * 22)
    e.dup_abs(m64_idx)
    e.and_()
    e.mstore_at(32 * 23)

    # 10-DUP consuming W-chi: load [B0, B2, B1, B4, B3], emit O_1, O_2, O_3, O_4, O_0.
    for k in (0, 2, 1, 4, 3):
        e.mload_at(w_addr(k))

    def unpack_ok(k, consume_m64=False):
        e.dup(1)
        e.shr(192)
        if k == 0:
            e.push(ROUND_CONSTANTS[t])
            e.xor()
        e.mstore_at(32 * (((k + 0) % 5) + 0))
        e.dup(1)
        e.shr(128)
        e.dup_abs(m64_idx)
        e.and_()
        e.mstore_at(32 * (((k + 1) % 5) + 5))
        e.dup(1)
        e.shr(64)
        e.dup_abs(m64_idx)
        e.and_()
        e.mstore_at(32 * (((k + 2) % 5) + 10))
        if not consume_m64:
            e.dup_abs(m64_idx)
        e.and_()
        e.mstore_at(32 * (((k + 3) % 5) + 15))

    e.dup(4)
    e.not_()
    e.dup(2)
    e.and_()
    e.dup(4)
    e.xor()
    unpack_ok(1)

    e.dup(1)
    e.not_()
    e.dup(3)
    e.and_()
    e.dup(5)
    e.xor()
    unpack_ok(2)

    e.dup(2)
    e.not_()
    e.dup(6)
    e.and_()
    e.xor()
    unpack_ok(3)

    e.dup(4)
    e.not_()
    e.dup(3)
    e.and_()
    e.xor()
    unpack_ok(4)

    e.not_()
    e.and_()
    e.xor()
    unpack_ok(0, consume_m64=True)

    cuts.append({
        "pc": e.pc,
        "msize": e.msize,
        "stack": ["any"] * e.h,
        "mem": clean_mem_spec(),
    })

    return None, None, None, None


K8 = 0xFF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00
K16 = 0xFFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000
K32 = 0xFFFFFFFF00000000FFFFFFFF00000000FFFFFFFF00000000FFFFFFFF00000000
SCR = 0x360       # 160-byte SHAKE256 rate block buffer in [864, 1024), disjoint from [0, 864)
OFF_SLOT = 0x400  # current calldata offset for batched SHAKE256 in [1024, 1056)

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


class Emitter(CoreEmitter):
    def __init__(self):
        CoreEmitter.__init__(self)
        self.labels = {}
        self.fixups = []

    def push(self, value):
        # The dual entry does not imply CALLDATASIZE == 800. PC and MSIZE
        # shortcuts are intentionally disabled so all core constants are literal.
        size = (value.bit_length() + 7) // 8
        self.op(0x5F + size, 1)
        self.code += value.to_bytes(size, "big")


def build():
    e = Emitter()
    cuts = []
    # Dispatch: calldatasize == 800 -> raw 25-lane Keccak-f[1600], else batched SHAKE256
    e.op(0x36, 1)
    e.push(800)
    e.op(0x03, -1)
    e.jumpi("SPONGE")
    # Raw 800-byte entry: copy the 25 clean lanes to memory words 0..24 (calldatasize == 800 here)
    e.op(0x36, 1)
    e.push(0)
    e.push(0)
    e.op(0x37, -3)
    # Give raw and sponge paths the same memory size at the shared cut.
    e.push(0)
    e.mstore_at(OFF_SLOT)
    e.label("BODY")
    rotation = 0
    e.top = OFF_SLOT + 32
    w, ep, e0, mask = emit_entry_and_r00(e, cuts, 0)
    for t, delta in enumerate(ROUND_DELTAS[1:], 1):
        next_rotation = (rotation + delta) % 64
        w, ep, e0, mask = emit_diag_round(
            e, t, w, ep, e0, mask, rotation, next_rotation, cuts, final=(t == 23))
        rotation = next_rotation
    assert rotation == 0
    dead = e.h
    # Exit dispatch: calldatasize == 800 returns [0, 800) directly; else continue sponge
    e.op(0x36, 1)
    e.push(800)
    e.op(0x03, -1)
    e.jumpi("SPONGE_CONT")
    e.op(0x36, 1)  # calldatasize == 800 here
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
    return bytes(e.code), cuts, e.labels


if __name__ == "__main__":
    code, cuts, labels = build()
    if sys.argv[1:] == ["--cuts"]:
        print(json.dumps(cuts, indent=2))
    elif sys.argv[1:] == ["--labels"]:
        print(json.dumps(labels, indent=2))
    else:
        sys.stdout.write(code.hex())
