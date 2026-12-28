#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Packed core adapted from evgk, pq-ratchets PR #943, revision
# 4cbbf925e33218d49451dcee0a054873360b7002 (MIT elected).
# Thanks to banse for PR #652 and the preceding work referenced there.
# The shared dual-entry emitter and byte reversal come from gen_f1600_170.py.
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

"""Dual Keccak-f[1600] and SHAKE256 helper for ML-DSA-44, 65 and 87.

Each permutation retains seven packed state words on the EVM stack.
The sponge stores every 64-bit lane rotated by 32 bits. This makes the
input and output byte shuffles simple 32-bit byte reversals. The raw
entry and exit explicitly swap the two halves instead. The rho schedule
adds ten bits on the first round and subtracts six on each of the 23
remaining rounds. The net rotation of -128 bits preserves the layout.
Use python3 pythonref/gen_f1600_65.py to reproduce test/f1600_65.hex.
Add --init to reproduce the compressed deployment image test/f1600_65_init.hex.

build(base) with base > 0 emits the variant linked into single-contract
runtimes (bench/key-specific/tail): a SHAKE256 input starts at calldata
offset `base`, behind a route marker word, and the raw permutation has its
own entry (label RAW) instead of the 800-byte size test. That variant is
not compared with the Lean sponge object; base 0 is unchanged.
"""
import sys

from gen_f1600_170 import (
    Emitter as Base, K8, K16, K32, M02, M64, PAIR, RC, REP,
    W256, packed,
)


# Calldata offset of a SHAKE256 input. Set by build() for the marker variant.
CD = 0
# Label fixups of the last build(), for relocation by a linker.
FIXUPS = []


def load_grev(e, addr):
    # Read each 16-bit pair with its upper and lower bytes exchanged.
    # The unaligned reads extend one byte past each end of the word.
    # Both external bytes are masked, even if a neighbour was overwritten.
    # Select bytes from the two windows using their masked difference,
    # leaving a stack slot for a repeated rho multiplier.
    e.load(addr - 1)
    e.push(K8)
    e.dup(2)
    e.load(addr + 1)
    e.xor()
    e.and_()
    e.xor()
    swap_halves(e)


def read_grev(e, offset):
    # For complete fixed length blocks, read both shifted windows
    # directly from calldata. The byte outside either end is masked.
    offset += CD
    if offset == 0:
        e.push(0)
        e.op(0x35, 0)
        e.shr(8)
    else:
        e.push(offset - 1)
        e.op(0x35, 0)
    e.push(K8)
    e.dup(2)
    e.push(offset + 1)
    e.op(0x35, 0)
    e.xor()
    e.and_()
    e.xor()
    swap_halves(e)


def swap_halves(e):
    # Duplicate each 16-bit difference into its adjacent half using
    # a multiplication with disjoint copies, then apply both with XOR.
    e.dup(1)
    e.dup(1)
    e.shr(16)
    e.xor()
    e.push(W256 ^ K16)
    e.and_()
    e.mul(0x10001)
    e.xor()


class Packed(Base):
    """Cache repeated constants below the state, relative to its stack base."""
    base = 0
    values = (PAIR << 2, M64 << 128, K8, REP, W256 ^ K16,
              M64 << 192, REP ^ W256, W256 ^ (PAIR << 129), M02)

    def initialize(self):
        self.base = 0
        for v in self.values:
            self.push(v)
        self.base = len(self.values)

    def push(self, v):
        if self.base and v in self.values and self.h - self.values.index(v) <= 16:
            self.dup(self.h - self.values.index(v))
        else:
            super().push(v)

    def copy(self, slot):
        self.dup(self.h - slot - self.base)



# Absorb starts above the sentinel at [64,72). Squeeze may overwrite
# that sentinel after the last round. The loop offset lives at [288,320).
SCR = 80
OFF_SLOT = 288
order = 'geadcfb'
perm = [list(reversed([d['lane'] for d in x['sublanes']])) for x in packed(order, 0)]


def pack_sponge(e, n=17, start=0):
    # Offset partial windows by one lane. The three suffixes handle
    # [7,13), [3,7) and [0,3) on disjoint words. The last window starts
    # at byte 72 and leaves the theta sentinel at [64,72) intact.
    pad = 0 if n == 17 else 1
    assert (start + pad) % 4 == 0 or start == 0
    if n < 17:
        for k in range((start + pad) // 4, (n + pad + 3) // 4):
            addr = SCR + 32*k - 8
            load_grev(e, addr)
            e.store(addr)
    else:
        # Keep the last reversed lane on the stack. Window 8 must
        # precede windows 0 and 4, which absorb lanes 11 and 10.
        load_grev(e, SCR + 128)
        e.push(M64 << 192)
        e.and_()
        e.xor()
        for addr in (SCR + 64, SCR + 96):
            load_grev(e, addr)
            e.store(addr)
    if n < 17 and not start:
        # The final partial window sets the terminal bit in lane 16.
        e.push(1)
        e.shl(223)
        e.xor()
    # The G word uses only the low and third lanes. The other
    # row-1 lanes live in F. Skip swaps on untouched stack words.
    # C,D,A,E emerge in one cycle. The first update on full blocks
    # must cover lanes 0 and 4 before their windows are shared.
    order = {17: (1, 4, 3, 2, 0, 5, 6), 3: (4, 3, 2, 1, 6)}.get(n, range(7))
    state = [0, 4, 1, 2, 3, 5, 6] if n in (17, 7, 3) else list(range(7))
    for i in order:
        lanes = perm[i]
        cells = [(t, lane) for t, lane in enumerate(lanes)
                 if (i or t % 2) and start <= lane < min(n, 16)]
        if not cells and n != 3:
            continue
        j = state.index(i)
        if j != 6:
            e.swap(6-j)
            state[-1], state[j] = state[j], state[-1]
        if n == 17 and i in (1, 3):
            # First use of windows 0 and 4 consumes the reversed
            # word directly. Keep a copy for later cells.
            t, lane = cells.pop()
            assert t == 3 and lane in (0, 4)
            addr = SCR + 8*lane
            load_grev(e, addr)
            e.dup(1)
            e.store(addr)
            e.shr(192)
            e.xor()
        for t, lane in cells:
            # The low cell can be taken from the high end of a
            # shifted window. SHR avoids materializing a mask.
            if t == 3:
                e.load(SCR + 8*lane)
                e.shr(192)
            else:
                e.push(M64 << (192-64*t))
                e.load(SCR + 8*(lane-t))
                e.and_()
            e.xor()
        j = j if n == 7 else i
        if j != 6:
            e.swap(6-j)
            state[-1], state[j] = state[j], state[-1]
    if n != 7:
        assert state == list(range(7))


def half_swap(e):
    e.dup(1)
    e.dup(1)
    e.shr(32)
    e.xor()
    e.copy(0)
    e.and_()
    e.mul((1 << 32) + 1)
    e.xor()


def block_words(e, block, target=None):
    # At most five contiguous 32-byte windows intersect a 136-byte
    # rate block. The last window may also supply the initial lanes
    # of the next block. Keep it above the permutation workspace.
    start = 17 * block

    # Spacing the reversed windows brings two lanes of a state
    # word into a single MLOAD. Bytes 288 and 320 hold the split
    # windows that must survive the round scratch writes.
    # Keep narrow zero gaps between persistent scratch windows.
    # No permutation writes above 285, so all four blocks reuse the
    # gaps without clearing stale lane data between permutations.
    slots_by_phase = (
        (448, 360, 408, 496, 288),
        (288, 448, 72, 408, 320),
        (320, 160, 72, 120, 288),
        (288, 160, 408, 216, 120),
    )
    starts = slots_by_phase[block % 4]

    def address(lane):
        index, slot = divmod(block % 4 + lane, 4)
        return starts[index] + 8*slot

    pending = set(range((start + 3)//4, (start + 20)//4))
    # The final chi returns B,G,C,E,A,D,F. Swapping the updated C
    # into its normal position exposes D, then A and E. Start this
    # cycle at the word that best reuses the newly reversed inputs.
    # B stays below G until SWAP7 exchanges it for the continuation.
    orders = ((5, 4, 3, 2, 1, 0, 6), (5, 3, 2, 1, 4, 0, 6),
              (5, 1, 0, 4, 3, 2, 6), (4, 3, 2, 1, 5, 0, 6))
    order = orders[block % 4] if block else range(7)
    assert sorted(order) == list(range(7))
    state = [6, 0, 4, 1, 2, 3, 5]
    for i in order:
        if block and i == 6:
            if block == 5:
                # The only callers have lengths 832 and 1088. The two
                # continuations are placed exactly 256 bytes apart.
                e.push_label("TAIL16")
                e.op(0x36, 1)
                e.op(0x01, -1)
            else:
                e.push_label(target)
            e.swap(7)
        elif block and state[-1] != i:
            pos = state.index(i)
            e.swap(6-pos)
            state[-1], state[pos] = state[pos], state[-1]
        first = not block
        slots = range(4)
        if i == 5 and block == 4:
            slots = (1, 2, 0, 3)
        if i == 5 and block % 4 == 3:
            slots = (3, 0, 1, 2)
        windows = {}
        for t in slots:
            lane = perm[i][t]
            if (i == 0 and t % 2 == 0) or lane > 16:
                continue
            windows.setdefault(address(lane) - 8*t, []).append((t, lane))
        for at, cells in windows.items():
            direct = False
            bare = block % 4 == 0 and at in (384, 520)
            if bare:
                assert cells == ([(0, 7), (3, 8)] if at == 384 else [(0, 15)])
            # G's two live lanes only need the other live slot zero.
            if i == 0 and (block % 4, cells[0][1]) in ((0, 5), (0, 6), (1, 6), (3, 5)):
                bare = True
            for t, lane in cells:
                word, slot = divmod(start + lane, 4)
                if word in pending:
                    pending.remove(word)
                    direct = not bare and len(cells) == 1 and (slot == t or (slot == 0 and t == 3))
                    read_grev(e, 32*word)
                    if direct:
                        e.dup(1)
                    e.store(address(lane) - 8*slot)
            if bare:
                e.load(at)
            elif len(cells) == 1 and t == 3 and not (direct and slot == 3):
                if not direct:
                    e.load(at + 24)
                e.shr(192)
            else:
                e.push(sum(M64 << (192 - 64*t) for t, _ in cells))
                if not direct:
                    e.load(at)
                e.and_()
            if not first:
                e.xor()
            first = False
        if block and i not in (5, 6):
            pos = i + 1
            e.swap(6-pos)
            state[-1], state[pos] = state[pos], state[-1]
    if block:
        assert state == [6, 0, 1, 2, 3, 4, 5]
    assert not pending


def continuation(e, block, target):
    # The return jump put B below G, leaving F on top. Absorb in
    # this order to keep the cached byte masks within DUP16 reach.
    block_words(e, block, target)
    e.jump("R0")


def fresh(e, n, direct=False):
    # Build all seven words directly, without swaps or XORs into
    # a zero state. Only the low and third lanes of G are live.
    assert n in (7, 8, 12, 13, 17)
    pad = 1 if n == 7 else 0
    if direct:
        # On the 98-byte path one load supplies lanes 7 and 8 and
        # another supplies lanes 11 and 0. For the 64-byte path zero
        # gaps isolate lanes 0, 4 and 7 without shifts or masks.
        assert n in (8, 12)
        starts = (168, 80, 128) if n == 12 else (160, 104)
    for i in range((n + 3) // 4):
        addr = SCR + 32*i - 8*pad
        if direct:
            addr = starts[i]
            read_grev(e, 32*i)
        else:
            load_grev(e, addr)
        e.store(addr)
    for i, lanes in enumerate(perm):
        first = True
        for t, lane in enumerate(lanes):
            if (not i and t % 2 == 0) or lane >= n:
                continue
            if direct:
                if n == 12 and lane in (8, 0):
                    continue
                addr = starts[lane // 4] + (lane % 4)*8 - 8*t
                if i == 0:
                    # Only slots 1 and 3 of G survive. Each unmasked
                    # load has zeroes in the other live slot.
                    assert (t, lane) in ((1, 6), (3, 5))
                    e.load(addr)
                elif n == 12 and lane == 11:
                    e.load(addr)
                    e.push(M02)
                    e.and_()
                elif (n == 12 and lane == 7) or (n == 8 and lane in (0, 4, 7)):
                    e.load(addr)
                elif t == 3:
                    e.load(addr + 24)
                    e.shr(192)
                else:
                    e.load(addr)
                    e.push(M64 << (192 - 64*t))
                    e.and_()
            elif lane == 16:
                e.load(SCR + 8*lane)
                assert not direct
            elif t == 3:
                e.load(SCR + 8*lane)
                e.shr(192)
            else:
                e.push(M64 << (192 - 64*t))
                e.load(SCR + 8*(lane - t))
                e.and_()
            if not first:
                e.or_()
            first = False
        if i == 2 and n == 12:
            # The last two message bytes and the delimiter form lane 12
            # in A. Replication by 0x10001 exposes the two middle bytes
            # in reversed order at bits 160..175.
            e.push(96 + CD)
            e.op(0x35, 0)
            e.shr(240)
            e.mul(0x10001 << 152)
            e.push(0xffff << 160)
            e.and_()
            e.push(0x1f << 176)
            e.or_()
            e.or_()
        if i == 5 and n == 8:
            # The 64-byte path puts the delimiter in lane 8 directly.
            e.push(0x1f << 32)
            e.or_()
        if n < 17 and i == 6:
            e.push(1 << 223)
            if not first:
                e.or_()
            first = False
        if first:
            e.push(0)


def copy_input(e):
    """CALLDATACOPY of a whole short input to the scratch block."""
    if CD:
        e.push(CD)
        e.op(0x36, 1)
        e.op(0x03, -1)
        e.push(CD)
    else:
        e.op(0x36, 1)
        e.push(0)
    e.push(SCR)
    e.op(0x37, -3)


def link_sponge(emitter, obj):
    """Relocate Lean PUSH2 references once and check against the Python oracle."""
    header, *records = obj.read_text().splitlines()
    tag, *targets = header.split()
    assert tag == "targets" and len(set(targets)) == len(targets)
    expected = {"DISPATCH", "SHORT48", "SHORT98", "FIRST", "OUTPUT", "TAIL16"}
    expected.update(f"BLOCK{i}" for i in range(1, 9))
    linked = bytearray(emitter.code)
    for record in records:
        name, raw = record.split()
        expected.remove(name)
        start = 0 if name == "DISPATCH" else emitter.labels[name]+1
        body = bytearray.fromhex(raw)
        pc = 0
        while pc < len(body):
            opcode = body[pc]
            width = opcode-0x5f if 0x60 <= opcode <= 0x7f else 0
            pc += 1
            if width == 2:
                label = int.from_bytes(body[pc:pc+2], "big")
                if label >= 0xf000:
                    target = targets[label-0xf000]
                    location = emitter.labels[target]
                    assert emitter.code[location] == 0x5b
                    if target == "TAIL16":
                        assert name == "BLOCK5"
                        location -= 832
                        assert location+1088 == emitter.labels["BLOCK6"]
                    body[pc:pc+2] = location.to_bytes(2, "big")
            pc += width
        assert pc == len(body)
        prior = emitter.code[start:start+len(body)]
        if prior != body:
            pos = next(i for i, (a, b) in enumerate(zip(prior, body)) if a != b)
            raise ValueError(f"{name}+{pos}: Lean {body[pos:pos+12].hex()} vs Python {prior[pos:pos+12].hex()}")
        linked[start:start+len(body)] = body
        if name != "DISPATCH":
            assert start+len(body) == len(linked) or linked[start+len(body)] == 0x5b
    assert not expected and len(linked) <= 24576
    return bytes(linked)


def build(base=0):
    global CD
    CD = base
    try:
        return _build()
    finally:
        CD = 0


def _build():
    e = Packed()
    e.initialize()
    # The unaligned theta load at 48 sees the sentinel as bit 127.
    # The rho store at 24 ends at 56 with its low 101 bits clear.
    # No other round or absorb write reaches [48,72).
    e.push(0x80)
    e.push(64)
    e.op(0x53, -2)
    # The common ML-DSA-65 path hashes a 48-byte
    # challenge, a 98-byte transcript and an 832-byte commitment.
    if CD:
        e.labels["INIT_END"] = len(e.code)
    e.push(98 + CD)
    e.op(0x36, 1)
    e.op(0x14, -1)
    e.jumpi("SHORT98")
    # x = calldatasize - 832 has only bit 8 allowed.
    e.push(832 + CD)
    e.op(0x36, 1)
    e.op(0x03, -1)
    e.push(W256 ^ 256)
    e.and_()
    e.op(0x15, 0)
    e.jumpi("FIRST")
    for size, name in ((48, "SHORT48"), (64, "FRESH64"), (32, "FRESH32")):
        e.push(size + CD)
        e.op(0x36, 1)
        e.op(0x14, -1)
        e.jumpi(name)
    # Single-block inputs with room for the delimiter in the first
    # thirteen lanes start from the zero state. Build the first seven
    # words directly, skipping the initial zero pushes, swaps and XORs.
    e.push(104 + CD)
    e.op(0x36, 1)
    e.op(0x10, -1)
    e.jumpi("FRESH")
    if CD:
        # Marked inputs are always hashed. The raw permutation of 25 clean
        # lanes, unmarked, enters at RAW after the same register prefix.
        e.jump("SPONGE")
        e.h = e.base
        e.label("RAW")
    else:
        # An 800-byte message selects the raw permutation of 25 clean lanes.
        e.op(0x36, 1)
        e.push(800)
        e.op(0x03, -1)
        e.jumpi("SPONGE")
    # Reserve G's stack slot for the mask while converting the
    # other words. Convert G last, then put it back in its own slot.
    e.push_label("RAW_RETURN")
    e.base += 1
    e.push(W256 ^ K32)
    e.dup(1)
    e.store(OFF_SLOT + 32)
    for t in (*range(1, 7), 0):
        lanes = perm[t]
        first = True
        for i, lane in enumerate(lanes):
            if t == 0 and i in (0, 2):
                continue
            e.push(32 * lane)
            e.op(0x35, 0)
            e.shl(192 - 64 * i)
            if not first:
                e.or_()
            first = False
        half_swap(e)
    e.swap(7)
    e.op(0x50, -1)
    e.jump("R0")

    e.h = e.base - 1
    e.label("SPONGE")
    e.push(136 + CD)
    e.op(0x36, 1)
    e.op(0x10, -1)
    e.jumpi("MEDIUM")
    e.push_label("CONTINUE")
    # The loop offset is a calldata offset.
    e.push(136 + CD)
    e.store(OFF_SLOT)
    e.jump("COPY_FIRST")
    e.h = e.base - 1
    e.label("MEDIUM")
    e.push_label("OUTPUT")
    # At lengths 104..135 the delimiter and final bit fit in the
    # last rate window. They may occupy the same byte.
    copy_input(e)
    e.push(0x1F)
    e.op(0x36, 1)
    e.push(SCR - CD)
    e.op(0x01, -1)
    e.op(0x53, -2)
    e.load(SCR + 104)
    e.push(0x80)
    e.xor()
    e.store(SCR + 104)
    e.jump("FIRST_FULL")
    e.h = e.base + 6
    e.label("CONTINUE")
    e.push_label("CONTINUE")
    e.swap(7)
    e.load(OFF_SLOT)
    e.push(136)
    e.dup(2)
    e.push(SCR)
    e.op(0x37, -3)
    # Retain this offset so a partial block can compute its length
    # directly. Full blocks advance it after checking the boundary.
    e.dup(1)
    e.push(136)
    e.op(0x01, -1)
    e.op(0x36, 1)
    e.op(0x10, -1)
    e.jumpi("SHORT")
    e.push(136)
    e.op(0x01, -1)
    e.store(OFF_SLOT)
    e.label("FULL")
    pack_sponge(e)
    # Start with effective rotation +10, then use -6 for each later
    # round. The round constants carry the same rotation as the state.
    e.label('R0')
    # The Lean backend owns the entire straight-line permutation. Run
    # the independent Python emitter from the same boundary and verify
    # every byte, including immediate widths and rotated round constants.
    from pathlib import Path
    directory = Path(__file__).resolve().parent / "generated"
    core = bytes.fromhex((directory/"keccak65.hex").read_text())
    rows = (directory/"keccak65.map").read_text().splitlines()
    assert len(rows) == len(RC) == 24 and e.h == e.base + 7
    check = Packed()
    check.base, check.h, check.top = e.base, e.h, e.top
    for iteration, value in enumerate(RC):
        shift = ((23 - iteration) * 6 + 32) % 64
        rc = ((value << shift) | (value >> (64 - shift))) & M64
        index, start, end, gas, constant = map(int, rows[iteration].split())
        assert (index, start, constant) == (iteration, len(check.code), rc)
        inner(check, rc, iteration == 0, iteration == 23)
        assert check.h == e.h and len(check.code) == end
    if check.code != core:
        raise ValueError("Lean and Python differ on the Keccak-f[1600] body")
    e.labels["THETA48"] = len(e.code)+check.labels["THETA48"]
    e.code.extend(core)
    e.top = check.top
    assert e.h == e.base + 7
    # Each call stacks a constant return label just below the seven
    # state words. SWAP7 and JUMP consume it. A continuation restores
    # the seventh word by pushing the next label and doing SWAP7.
    e.swap(7)
    e.op(0x56, -1)
    e.label("RAW_RETURN")
    e.push(0)
    e.swap(7)
    # Move G and C to the top, keeping both masks in their slots
    # until RETURN. The saved mask is read before output overwrites it.
    e.load(OFF_SLOT + 32)
    e.swap(7)
    e.push(M64)
    e.swap(7)
    for t in (4, 0, 6, 5, 3, 2, 1):
        half_swap(e)
        for k, lane in enumerate(perm[t]):
            if t == 0 and k in (0, 2):
                continue
            if k != 3:
                e.dup(1)
            e.shr(192 - 64 * k)
            if k:
                e.copy(1)
                e.and_()
            e.store(32 * lane)
    e.op(0x36, 1)
    e.push(0)
    e.op(0xF3, -2)
    e.h = e.base + 6
    e.label("OUTPUT")
    # SWAP7 left B below the six other words. Read it in place.
    # Write lane 6 from G, then the low lanes 5 through 0, and lane 7
    # from the top of F. Each store leaves the earlier lanes intact.
    e.dup(6)
    e.store(64)
    # Keep the five squeeze windows independent until byte reversal.
    # The second slot of F gives lane 9 at 120, then its low slot
    # supplies lane 8 at 112 without disturbing lane 7 at 80.
    # Window 168 starts at lane 12 and window 216 repeats the last
    # output slot at lane 15. Consume F, D, A, E and C in their last stores.
    for lane in reversed(range(6)):
        t = next(i for i, ls in enumerate(perm) if ls[3] == lane)
        e.dup((6, 4, 3, 2, 5, 1, 7)[t])
        e.store(8*lane)
    e.dup(1)
    e.store(80)
    e.dup(1)
    e.store(112)
    e.store(88)
    e.shl(64)
    e.store(128)
    # Keep the lane 12..14 window beyond E's last scratch write.
    # This allows A, E and C to be consumed in their own final stores.
    e.dup(1)
    e.store(160)
    e.store(216)
    e.shl(64)
    e.store(136)
    e.dup(3)
    e.shl(64)
    e.store(176)
    e.shl(64)
    e.store(184)
    e.dup(2)
    e.store(224)
    for i, addr in enumerate((24, 56, 112, 168, 216)):
        load_grev(e, addr)
        e.store(min(120, 32*i))
    e.push(136)
    e.push(0)
    e.op(0xF3, -2)
    e.h = e.base + 8
    e.label("SHORT")
    # Remaining length = calldatasize - current offset.
    e.op(0x36, 1)
    e.op(0x03, -1)
    # Replace CONTINUE by OUTPUT for the last, partial block.
    e.swap(8)
    e.op(0x50, -1)
    e.push_label("OUTPUT")
    e.swap(8)
    e.push(0x1F)
    e.dup(2)
    e.push(SCR)
    e.op(0x01, -1)
    e.op(0x53, -2)
    # Finish tiny tails directly. Longer tails append lanes 7..12
    # only when needed, sharing that suffix with the fresh-state path.
    e.dup(1)
    e.push(24)
    e.op(0x11, -1)
    e.jumpi("LAST3")
    e.push(104)
    e.op(0x11, -1)
    e.jumpi("PACK7")
    e.load(SCR + 104)
    e.push(0x80)
    e.xor()
    e.store(SCR + 104)
    e.jump("FULL")
    e.h = e.base + 8
    e.label("LAST3")
    e.jumpi("PACK3")
    # Rotate C,D,A,E back in order while applying the padding.
    for depth in (5, 2, 3, 4):
        e.swap(depth)
    e.push(0x1f << 32)
    e.xor()
    e.swap(5)
    e.push(1)
    e.shl(223)
    e.xor()
    e.jump("R0")
    e.label("PACK7")
    pack_sponge(e, 7, 3)
    e.label("PACK3")
    pack_sponge(e, 3, 0)
    e.push(56)
    e.push(136)
    if CD:
        e.push(CD)
        e.op(0x36, 1)
        e.op(0x03, -1)
    else:
        e.op(0x36, 1)
    e.op(0x06, -1)
    e.op(0x10, -1)
    e.jumpi("R0")
    e.jump("PACK13")
    e.h = e.base - 1
    e.label("FRESH")
    e.push_label("OUTPUT")
    # Fresh memory is zero above the sentinel, including the rest of
    # the partial rate block. OFF_SLOT is already zero.
    copy_input(e)
    e.push(0x1F)
    e.op(0x36, 1)
    e.push(SCR - CD)
    e.op(0x01, -1)
    e.op(0x53, -2)
    e.push(56 + CD)
    e.op(0x36, 1)
    e.op(0x10, -1)
    e.jumpi("FRESH7")
    fresh(e, 13)
    e.jump("R0")
    e.h = e.base
    e.label("FRESH7")
    fresh(e, 7)
    e.jump("R0")
    e.label("PACK13")
    pack_sponge(e, 13, 7)
    e.jump('R0')
    # The two fixed-size final hashes share the first six full
    # blocks. Only the return address and calldata offset change.
    e.h = e.base - 1
    e.label("FIRST")
    e.push_label("BLOCK1")
    block_words(e, 0)
    e.jump("R0")
    e.h = e.base
    e.label("COPY_FIRST")
    e.push(136)
    e.push(CD)
    e.push(SCR)
    e.op(0x37, -3)
    e.label("FIRST_FULL")
    fresh(e, 17)
    e.jump("R0")
    for block in range(1, 6):
        e.h = e.base + 6
        e.label(f"BLOCK{block}")
        continuation(e, block, f"BLOCK{block+1}")
    gap = len(e.code)
    e.h = e.base + 6
    # 832 = 6 * 136 + 16. The two remaining lanes occupy E and A.
    # Both padding bits belong to B, in lanes 2 and 16.
    e.label("TAIL16")
    # The final half of the 800..831 word is still in the spill
    # at byte 320. Recover lanes 102 and 103 directly from memory.
    e.swap(4)
    e.swap(1)
    for depth in (2, 3):
        e.swap(depth)
        e.load(336 + 8*(3 - depth))
        e.shr(192)
        e.xor()
    e.swap(4)
    e.push_label("OUTPUT")
    e.swap(7)
    e.push((1 << 223) | (0x1f << 32))
    e.xor()
    e.jump("R0")
    # Exactly eight blocks still need a separate padding block.
    e.h = e.base + 6
    e.label("BLOCK8")
    e.swap(4)
    e.swap(1)
    e.swap(2)
    e.swap(3)
    e.push(0x1f << 32)
    e.xor()
    e.swap(4)
    e.push_label("OUTPUT")
    e.swap(7)
    e.push(1 << 223)
    e.xor()
    e.jump("R0")
    # Four data lanes and an immediate delimiter in lane 4.
    e.label("FRESH32")
    e.h = e.base - 1
    e.push_label("OUTPUT")
    read_grev(e, 0)
    e.store(104)
    e.push(0)
    for lane in (0, 1, -1, 3, -2, 2):
        if lane < 0:
            e.push(0 if lane == -2 else 0x1f << 32)
        elif lane == 0:
            e.load(80)
        else:
            e.load(104 + 8*lane)
            e.shr(192)
    e.push(1 << 223)
    e.or_()
    e.jump("R0")
    # Unreachable STOP padding keeps the two destinations in sync with
    # the respective calldata lengths, independent of the round body.
    assert len(e.code) - gap <= 256
    e.code.extend(bytes(256 - (len(e.code)-gap)))
    for block in (6, 7):
        e.h = e.base + 6
        e.label(f"BLOCK{block}")
        continuation(e, block, f"BLOCK{block+1}")
    assert e.labels["BLOCK6"] - e.labels["TAIL16"] == 256
    e.label("FRESH64")
    e.h = e.base - 1
    e.push_label("OUTPUT")
    fresh(e, 8, direct=True)
    e.jump("R0")
    # Six complete lanes. The delimiter belongs to lane 6 in G and F.
    e.h = e.base - 1
    e.label("SHORT48")
    e.push_label("OUTPUT")
    for i, addr in enumerate((160, 104)):
        read_grev(e, 32*i)
        e.store(addr)
    for lane in (5, 0, 1, 4, 3, 6, 2):
        if lane == 6:
            e.push(0x1f << 96)
        elif lane in (0, 4, 5):
            e.load({0: 136, 4: 80, 5: 88}[lane])
            if lane == 5:
                # The opposite live slot of G starts at 96, still zero.
                e.push(0x1f << 160)
                e.or_()
        else:
            e.load((160, 104)[lane // 4] + (lane % 4)*8)
            e.shr(192)
    e.push(1 << 223)
    e.or_()
    e.dup(3)
    e.store(80)
    e.dup(5)
    e.push((0x1f<<32)+(1<<31))
    e.xor()
    e.store(72)
    e.dup(4)
    e.store(64)
    e.dup(1)
    e.store(56)
    e.dup(7)
    e.dup(7)
    e.xor()
    e.push(M64)
    e.and_()
    e.push(1<<127)
    e.or_()
    e.store(48)
    e.load(72)
    e.jump("THETA48")
    e.h = e.base - 1
    e.label("SHORT98")
    e.push_label("OUTPUT")
    fresh(e, 12, direct=True)
    e.jump("R0")
    e.patch()
    pos, = (pos for pos, name in e.fixups if name == "TAIL16")
    origin = e.labels["TAIL16"] - 832 - CD
    assert origin + 1088 + CD == e.labels["BLOCK6"]
    e.code[pos:pos+2] = origin.to_bytes(2, "big")
    FIXUPS[:] = e.fixups
    if CD:
        return bytes(e.code), e.labels
    return link_sponge(e, directory/"sponge65.obj"), e.labels


def middle_chi(e, a, b, edge, wrap, rc, c=72, d=0, last=False):
    # Complemented inputs allow OR to implement the five main chi terms.
    # Loading D first on the last round changes the output order from
    # G,E,A,D,C,F,B to G,C,E,A,D,F,B without any extra instructions.
    if last:
        e.load(d)
    e.load(a)
    e.load(edge[0])
    e.dup(1)
    e.store(wrap)
    e.load(edge[2])
    if not last:
        e.load(d)
    e.load(edge[4])
    e.dup(2 if last else 3)
    e.inv()
    e.dup(4 if last else 5)
    e.or_()
    e.xor()
    e.load(b)
    e.load(c)
    e.dup(6 if last else 7)
    e.dup(3)
    e.inv()
    e.dup(3)
    e.or_()
    e.xor()
    e.swap(5 if last else 6)
    e.dup(4)
    e.dup(9 if last else 6)
    e.dup(11)
    e.dup(9 if last else 10)
    e.dup(7)
    e.or_()
    e.xor()
    e.dup(1)
    # This copy of E becomes the final state. The adjacent uncorrected
    # E stays available for chi of D, before the iota adjustment.
    e.push(rc)
    e.xor()
    e.swap(10 if last else 11)
    e.or_()
    e.xor()
    e.swap(6 if last else 7)
    e.or_()
    e.shr(64)
    e.xor()
    e.swap(8)
    e.dup(5 if last else 6)
    e.or_()
    e.xor()
    e.dup(1)
    e.swap(7 if last else 4)
    e.or_()
    e.xor()


def inner(e, rc, first, last=False):
    # The C/F pair overwrites three slots of G, retaining its low lane.
    # Each successive word overlaps a shifted four-lane parity window.
    # The second correction word is stored at offset 144 in both paths.
    base = 80
    e.copy(0)
    e.store(base+128)
    e.copy(5)
    e.copy(4)
    e.xor()
    e.store(base+120)
    e.copy(1)
    e.load(base+128)
    e.xor()
    e.store(base+88)
    e.copy(6)
    e.load(base+96)
    e.xor()
    e.store(base+56)
    e.copy(3)
    e.load(base+64)
    e.xor()
    e.store(base+24)
    e.copy(2)
    e.load(base+32)
    e.xor()
    e.dup(1)
    e.store(base-8)
    # The dense correction uses C0,C2,C4,C1 and rol1(C2,C4,C1,C3).
    if first: e.label("THETA48")
    e.load(base)
    e.shl(1)
    e.push(REP)
    e.or_()
    e.load(base)
    e.shr(63)
    e.push(REP ^ W256)
    e.or_()
    e.xor()
    e.xor()
    e.dup(1)
    e.store(base+32)
    e.xor()
    # The high lane of the shifted window receives the fifth correction.
    # G reads only the two even lanes, so the resulting complete window
    # is also its correction. Keep it on the stack for E and G.
    e.load(base+24)
    # For x = C0, the sentinel makes the operand 2**127 + x.
    # Multiplication by 1 + (PAIR << 129) has top word rol1(x)
    # modulo 2**256. Its low 192 bits are strictly between 0 and
    # 2**192 since they are (x mod 2**63)*2**129 + 2**127 + x.
    # Negation thus complements the top word, as required by theta.
    e.load(base-32)
    e.push(W256 ^ (PAIR << 129))
    e.op(2, -1)
    e.push(M64 << 192)
    e.and_()
    e.xor()
    e.dup(1)
    e.store(base+64)
    e.dup(2)
    e.push(M02)
    e.and_()
    # Relative to the later rounds, the first rho uses sixteen extra
    # bits of rotation. When this moves the second replicated lane one
    # cell earlier, compensate by moving the memory window eight bytes.
    bias = 16 if first else 0
    off = 8 if first else 0
    e.mul(PAIR << (19+bias))
    e.swap(6)
    e.load(base+48)
    e.xor()
    e.load(base+56)
    e.dup(2)
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((37+bias)%64))
    e.swap(9)
    e.dup(4)
    e.xor()
    e.swap(5)
    e.dup(2)
    e.xor()
    e.swap(6)
    e.xor()
    e.dup(5)
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((4+bias)%64))
    e.swap(7)
    e.load(base+40)
    e.xor()
    e.dup(2)
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((33+bias)%64))
    e.swap(5)
    e.shr(64)
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((39+bias)%64))
    e.dup(8)
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((14+bias)%64))
    e.dup(3)
    e.shr(64)
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((15+bias)%64))
    e.dup(11)
    e.store(72)
    e.dup(3)
    e.shl(101)
    e.store(80)
    e.dup(2)
    e.shl(163-8*off)
    e.store(88)
    e.store(96)
    e.store(125-off)
    e.store(133-off)
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((61+bias)%64))
    e.dup(5)
    e.shl(117)
    e.store(141-off)
    e.store(149-off)
    e.shr(64)
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((9+bias)%64))
    e.dup(1)
    e.store(0)
    e.dup(8)
    e.store(168)
    e.shl(179-8*off)
    e.store(176)
    e.shr(64)
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((35+bias)%64))
    e.swap(8)
    e.xor()
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((38+bias)%64))
    e.store(184)
    e.dup(6)
    e.shl(150-8*off)
    e.store(8)
    e.store(16)
    e.shr(64)
    e.push(M02)
    e.and_()
    e.mul(PAIR << ((2+bias)%64))
    e.store(207)
    if first:
        e.shr(192)
        e.mul(PAIR << 144)
    e.store(237-off)
    e.dup(4)
    e.store(245-off)
    e.shl(182-8*off)
    e.store(253-off)
    e.load(229-off)
    e.swap(3)
    e.shl(101)
    e.store(24)
    e.shl(165-8*off)
    e.store(215)
    e.store(223)
    middle_chi(e, 160, 199, (117-off, 125-off, 133-off, 141-off, 149-off), 157-off, rc, last=last)


def initcode(runtime):
    """Compile the shared Verity inflater with the packed image as Yul data."""
    from pathlib import Path
    from subprocess import check_output
    from tempfile import TemporaryDirectory
    from eth_utils import keccak
    from ntt_mont.pack_kernel import pack_creation

    root = Path(__file__).resolve().parents[1]
    inflater = (root / "verity/generated/inflate.yul").read_text()
    source = f'''object "CreateShake65" {{
        code {{
            if iszero(eq(codesize(), add(dataoffset("records"), datasize("records")))) {{ revert(0, 0) }}
            let packed := 0
            mstore(packed, datasize("records"))
            codecopy(32, dataoffset("records"), datasize("records"))
            let image := add(32, datasize("records"))
            mstore(image, {len(runtime)})
            let ok := 0
            {inflater}
            if iszero(ok) {{ revert(0, 0) }}
            if iszero(eq(keccak256(start, mload(image)), 0x{keccak(runtime).hex()})) {{ revert(0, 0) }}
            return(start, mload(image))
        }}
        data "records" hex"{pack_creation(runtime).hex()}"
    }}'''
    with TemporaryDirectory() as work:
        path = Path(work) / "CreateShake65.yul"
        path.write_text(source)
        result = check_output(["solc", "--strict-assembly", "--optimize", "--evm-version",
                               "osaka", "--bin", str(path)], text=True)
    return bytes.fromhex(result.split("Binary representation:")[-1].strip())


if __name__ == "__main__":
    if sys.argv[1:] not in ([], ["--init"]):
        raise SystemExit("usage: gen_f1600_65.py [--init]")
    runtime = build()[0]
    sys.stdout.write((initcode(runtime) if sys.argv[1:] else runtime).hex())
