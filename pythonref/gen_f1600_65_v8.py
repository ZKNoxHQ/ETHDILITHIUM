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
"""
import sys

from gen_f1600_170 import (
    Emitter as Base, K8, K16, K32, M02, M64, PAIR, RC, REP,
    W256, packed,
)


def emit_grev(e):
    # The selected differences have disjoint shifted copies. MUL by
    # 1 + 2**s duplicates them before they are XORed into both halves.
    for mask, shift in ((K8, 8), (K16, 16)):
        e.dup(1)
        e.dup(1)
        e.shr(shift)
        e.xor()
        e.push(W256 ^ mask)
        e.and_()
        e.mul((1 << shift) + 1)
        e.xor()


class Packed(Base):
    """Cache repeated constants below the state, relative to its stack base."""
    base = 0
    values = (160, 223, 215, 0x100000001, PAIR << 2, W256 ^ K32, M64, REP, M64 << 192, REP ^ W256,
              W256 ^ (PAIR << 129), W256 ^ K16, M02, W256 ^ K8)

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
SCR = 72
OFF_SLOT = 288
order = 'geadcfb'
perm = [list(reversed([d['lane'] for d in x['sublanes']])) for x in packed(order, 0)]


def pack_sponge(e, n=17):
    # Read the padded rate block and reverse bytes within each 32-bit half.
    for k in range((n+3)//4):
        e.load(SCR + 32*k)
        emit_grev(e)
        e.store(SCR + 32*k)
    # XOR rate into recurring packed diagonal rows.
    for i, lanes in enumerate(perm):
        j = 6-i
        if all(lane >= n and lane != 16 for lane in lanes):
            continue
        if j:
            e.swap(j)
        for t, lane in enumerate(lanes):
            # The G word uses only the low and third lanes, at bit
            # offsets 0 and 128. The other row-1 lanes live in F.
            if i == 0 and t in (0, 2):
                continue
            if lane < n:
                e.load(SCR + 8*(lane-t))
                e.push(M64 << (192-64*t))
                e.and_()
                e.xor()
            elif lane == 16:
                e.push(0x80 << (216-64*t))
                e.xor()
        if j:
            e.swap(j)


def half_swap(e):
    e.dup(1)
    e.dup(1)
    e.shr(32)
    e.xor()
    e.push(W256 ^ K32)
    e.and_()
    e.mul((1 << 32) + 1)
    e.xor()


def build():
    e = Packed()
    e.initialize()
    # The unaligned theta load at 48 sees the sentinel as bit 127.
    # The rho store at 24 ends at 56 with its low 101 bits clear.
    # No other round or absorb write reaches [48,72).
    e.push(1 << 63)
    e.store(40)
    # An 800-byte message selects the raw permutation of 25 clean lanes.
    e.op(0x36, 1)
    e.push(800)
    e.op(0x03, -1)
    e.jumpi("SPONGE")
    for t, lanes in enumerate(perm):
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
    e.jump("R0")

    e.h = e.base
    # The fresh EVM frame provides offset zero. The core preserves the offset.
    e.label("SPONGE")
    for _ in range(7):
        e.push(0)
    # A full block records the next offset. A partial block consumes the
    # 0x1f domain byte and sets OFF_SLOT to zero to signal termination.
    # The raw entry has a fresh zero slot and exits after one permutation.
    e.push(0)
    e.label("LOOP")
    e.push(136)
    e.dup(2)
    e.push(SCR)
    e.op(0x37, -3)
    e.op(0x36, 1)
    e.op(0x03, -1)
    e.dup(1)
    e.push(136)
    e.op(0x11, -1)
    e.jumpi("SHORT")
    e.op(0x50, -1)
    e.load(OFF_SLOT)
    e.push(136)
    e.op(0x01, -1)
    e.store(OFF_SLOT)
    e.label("FULL")
    pack_sponge(e)
    # Start with effective rotation +10, then use -6 for each later
    # round. The round constants carry the same rotation as the state.
    e.label('R0')
    for iteration, value in enumerate(RC):
        shift = ((23 - iteration) * 6 + 32) % 64
        rc = ((value << shift) | (value >> (64 - shift))) & M64
        inner(e, rc, iteration == 0)
    assert e.h == e.base + 7
    e.load(OFF_SLOT)
    e.dup(1)
    e.jumpi('LOOP')
    e.op(0x50, -1)
    e.op(0x36, 1)
    e.push(800)
    e.op(0x03, -1)
    e.jumpi('OUTPUT')
    for t in reversed(range(len(perm))):
        half_swap(e)
        for k, lane in enumerate(perm[t]):
            if t == 0 and k in (0, 2):
                continue
            if k != 3:
                e.dup(1)
            e.shr(192 - 64 * k)
            if k:
                e.push(M64)
                e.and_()
            e.store(32 * lane)
    e.op(0x36, 1)
    e.push(0)
    e.op(0xF3, -2)
    e.h = e.base+7
    # Extract the first 17 lanes from the packed diagonal words.
    e.label('OUTPUT')
    # Lanes 0..5 already occupy the low 64 bits of a packed word.
    # Write lanes 15..0 in descending order. Each overlapping MSTORE
    # overwrites the preceding three cells before they are filled.
    for lane in reversed(range(16)):
        t, k = next((t, lanes.index(lane)) for t, lanes in enumerate(perm) if lane in lanes and (t or lane not in (8, 9)))
        e.copy(t)
        e.shr((3-k)*64)
        e.store(8*lane)
    for i in range(5):
        if i < 4:
            e.load(24 + 32*i)
        else:
            assert perm[6][0] == 16
            e.copy(6)
        emit_grev(e)
        e.store(24+32*i)
    e.push(136)
    e.push(24)
    e.op(0xF3, -2)
    e.h = e.base + 8
    e.label("SHORT")
    e.push(0)
    e.store(OFF_SLOT)
    e.dup(1)
    e.push(0x1F)
    e.swap(1)
    e.push(SCR)
    e.op(0x01, -1)
    e.op(0x53, -2)
    # If padding fits in the first n lanes, the remaining lanes vanish
    # except for the last padding bit. Skip the empty words in pack_sponge.
    for n in (3, 7, 13):
        e.dup(1)
        e.push(8*n)
        e.op(0x11, -1)
        e.jumpi(f"LAST{n}")
    e.load(SCR+104)
    e.push(0x80)
    e.xor()
    e.store(SCR+104)
    e.op(0x50, -1)
    e.jump("FULL")
    for n in (3, 7, 13):
        e.h = e.base+8
        e.label(f"LAST{n}")
        if n == 3:
            # A multiple of the rate (including the 1088-byte final
            # transcript on ML-DSA-87) absorbs only the two padding bits
            # and the SHAKE domain. The rotated lanes are 0 and 16.
            e.jumpi("PARTIAL3")
            e.swap(5)
            e.push(0x1f << 32)
            e.xor()
            e.swap(5)
            e.push(0x80 << 216)
            e.xor()
            e.jump("R0")
            e.label("PARTIAL3")
        else:
            e.op(0x50, -1)
        pack_sponge(e, n)
        e.jump('R0')
    e.patch()
    return bytes(e.code), e.labels


def middle_chi(e, a, b, edge, wrap, rc, c=72, d=0):
    # Complemented inputs allow OR to implement the five main chi terms.
    e.load(a)
    e.load(edge[0])
    e.dup(1)
    e.store(wrap)
    e.load(edge[2])
    e.load(d)
    e.load(edge[4])
    e.dup(3)
    e.inv()
    e.dup(5)
    e.or_()
    e.xor()
    e.load(b)
    e.load(c)
    e.dup(7)
    e.dup(3)
    e.inv()
    e.dup(3)
    e.or_()
    e.xor()
    e.swap(6)
    e.dup(4)
    e.dup(6)
    e.dup(11)
    e.dup(10)
    e.dup(7)
    e.or_()
    e.xor()
    e.dup(1)
    # This copy of E becomes the final state. The adjacent uncorrected
    # E stays available for chi of D, before the iota adjustment.
    e.push(rc)
    e.xor()
    e.swap(11)
    e.or_()
    e.xor()
    e.swap(7)
    e.or_()
    e.shr(64)
    e.xor()
    e.swap(8)
    e.dup(6)
    e.or_()
    e.xor()
    e.dup(1)
    e.swap(4)
    e.or_()
    e.xor()


def inner(e, rc, first):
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
    middle_chi(e, 160, 199, (117-off, 125-off, 133-off, 141-off, 149-off), 157-off, rc)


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
