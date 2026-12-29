# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""SHAKE256 helpers of the hinted key-specific verifiers.

The last hash of a verification, c~' = SHAKE256(mu || w1), is a chain of
permutations. The signer sends three intermediate sponge states with the
signature (the hint, 600 bytes, hinted/hint.mjs). With them the chain is cut in
pieces that run side by side in one four-way permutation (../keccak4x), and every
state of the hint is recomputed and compared in full. The digest is accepted
only if the three states are the ones of the chain, so nothing is assumed
about Keccak-f: by induction from block 1, c~' is SHAKE256(mu || w1).

Notation. I_k is the state that enters permutation k (block k absorbed),
S_k the state that leaves it, B_k the padded block k: I_k = S_{k-1} ^ B_k.

ML-DSA-44 and 65 (832 bytes, seven blocks): hint I_2, I_4, I_6

  state        0            1            2            3
  pass 1       transcript   I_2          I_4          I_6
  pass 2       I_1 (mu)     S_2 ^ B_3    S_4 ^ B_5    S_6 ^ B_7
  result       S_1^B_2=I_2  S_3^B_4=I_4  S_5^B_6=I_6  S_7 -> c~'

ML-DSA-87 (1,088 bytes, nine blocks): hint I_3, I_6, I_9

  pass 1       transcript   I_3          I_6          SampleInBall
  pass 2       I_1 (mu)     S_3 ^ B_4    S_6 ^ B_7    (unused)
  pass 3       S_1 ^ B_2    S_4 ^ B_5    S_7 ^ B_8    I_9
  result       S_2^B_3=I_3  S_5^B_6=I_6  S_8^B_9=I_9  S_9 -> c~'

The four states are interleaved bit by bit, one lane of each in a word
(lanes.py). Every piece stays in its state from one pass to the next.

The hint, 600 bytes, comes in the same layout. H_i, i = 0 .. 24, is the word of
lane i of the three hinted states, in states 1, 2, 3 (state 0 left free):

  bytes 96 q + 32 j, q < 6, j < 3    H_{4q+j}; bit 0 of its nibbles is state
                                     j + 1 of H_{4q+3}
  bytes 576 .. 599                   nibbles 16 .. 63 of H_24; bit 0 of nibble
                                     n is bit n mod 16 of state n / 16

Interfaces (calldata -> returndata):

  helper 44/65
    w1 (768) || hint (600) || transcript (66 bytes or more)
        -> c~' (48, the verifier of 44 reads 32) || zeros (16) || differ (32)
    any shorter input: the committed helper fast/f1600_65.hex, embedded on
    Osaka. On Bogota the verifiers embed it themselves and the helper reverts.
  helper 87
    tag 1 (32) || c~ (64) || hint (600) || transcript
        -> first SampleInBall block (136, zero padded to 160) || pass 1 state (800)
    tag 2 (32) || w1 (1024) || hint (600) || pass 1 state (800)
        -> c~' (64) || differ (32)
    64 bytes: SHAKE256 of the input, one block of 136 bytes
    800 bytes, first byte zero: Keccak-f[1600] on 25 words of one lane

differ is zero if and only if the three states of the hint are right. A tag is
the first byte of its word. A transcript of more than 127 bytes goes through
its own sponge before pass 1.
"""
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path[:0] = [str(ROOT / 'tail'), str(ROOT / 'glam')]
from asm import Asm
from lanes import FULL, MASK, ONES, UNWEAVE, compress, gather, scatter, spread, weave

# Opcodes and their stack effect (pops, pushes).
EFFECT = dict(ADD=(0x01, 2, 1), MUL=(0x02, 2, 1), SUB=(0x03, 2, 1), LT=(0x10, 2, 1), GT=(0x11, 2, 1), EQ=(0x14, 2, 1), ISZERO=(0x15, 1, 1),
              AND=(0x16, 2, 1), OR=(0x17, 2, 1), XOR=(0x18, 2, 1), BYTE=(0x1A, 2, 1), SHL=(0x1B, 2, 1), SHR=(0x1C, 2, 1), NOT=(0x19, 1, 1),
              ADDRESS=(0x30, 0, 1), CALLDATALOAD=(0x35, 1, 1), CALLDATASIZE=(0x36, 0, 1), CALLDATACOPY=(0x37, 3, 0),
              POP=(0x50, 1, 0), MLOAD=(0x51, 1, 1), MSTORE=(0x52, 2, 0), MSTORE8=(0x53, 2, 0), JUMP=(0x56, 1, 0),
              JUMPI=(0x57, 2, 0), GAS=(0x5A, 0, 1), MCOPY=(0x5E, 3, 0), RETURN=(0xF3, 2, 0), STATICCALL=(0xFA, 6, 1),
              REVERT=(0xFD, 2, 0))
RATE = 17                                                       # lanes per block
HINTED = ONES * 14                                              # states 1, 2, 3
DIFFER = ONES * 7                                               # states 0, 1, 2
CONSTANTS = tuple(MASK[7::-1]) + (ONES, HINTED)                   # bottom of the stack
BYTES = [(8, 0x00FF00FF00FF00FF), (16, 0x0000FFFF0000FFFF), (32, 0x00000000FFFFFFFF)]


class Code(Asm):
    """Assembler that knows its stack height. CONSTANTS stay at the bottom:
    a push of one of them is a DUP while it can be reached."""

    def __init__(self, small=False):
        super().__init__()
        self.h, self.calls = 0, 0
        self.small, self.shared = small, {}

    def do(self, *names):
        for n in names:
            code, pops, pushes = EFFECT[n]
            assert self.h >= pops, (n, self.h)
            self.op(code)
            self.h += pushes - pops
        return self

    def constants(self):
        assert self.h == 0
        if self.small:
            # MASK[d] = MASK[d + 1] ^ (MASK[d + 1] << 2^d) from d = 6 down, then ONES and its complement
            assert CONSTANTS[:3] == (MASK[7], MASK[6], MASK[5])
            super().push(MASK[7])
            self.h = 1
            for d in reversed(range(7)):
                self.dup().dup().push(1 << d, 'SHL', 'XOR')
            self.dup().dup(3).do('AND').dup().do('NOT')
        else:
            for v in CONSTANTS:
                super().push(v)
        self.h = len(CONSTANTS)

    def share(self, name, emit, results, anywhere=False):
        """emit() replaces the top item by `results` items. If the code has to
        be small the uses share one copy, which returns with the top result
        moved below the others. The copy sees the constants at one height, or
        does not use them (anywhere)."""
        if not self.small:
            emit()
            return
        self.calls += 1
        back, height = f'back{self.calls}', None if anywhere else self.h
        assert self.shared.setdefault(name, (emit, results, height))[1:] == (results, height)
        self.ref(back).swap().jump(f'shared {name}').label(back)
        self.h += results - 2

    def routines(self):
        """The shared copies: [return address, item] -> [results]."""
        for name, (emit, results, height) in self.shared.items():
            self.h = height + 1 if height else 2
            self.label(f'shared {name}')
            emit()
            self.swap(results).do('JUMP')

    def push(self, v, *names):
        if v in CONSTANTS and len(CONSTANTS) <= self.h <= 16 + CONSTANTS.index(v):
            self.dup(self.h - CONSTANTS.index(v))
        elif self.small and FULL ^ v in CONSTANTS and self.h <= 14:
            self.push(FULL ^ v, 'NOT')
        elif self.small and v >> 200 and not v & (1 << 200) - 1:
            self.push(v >> 200).push(200, 'SHL')
        else:
            super().push(v)
            self.h += 1
        return self.do(*names)

    def dup(self, n=1):
        assert 1 <= n <= 16 and self.h >= n
        self.op(0x7F + n)
        self.h += 1
        return self

    def swap(self, n=1):
        assert 1 <= n <= 16 and self.h > n
        self.op(0x8F + n)
        return self

    def ref(self, name):
        self.to(name)
        self.h += 1
        return self

    def jump(self, name):
        return self.ref(name).do('JUMP')

    def jumpi(self, name):
        return self.ref(name).do('JUMPI')

    def copy(self, dst, src, size, op='MCOPY'):
        return self.push(size).push(src).push(dst).do(op)

    def permute(self):
        self.calls += 1
        self.ref(f'back{self.calls}').ref('permute').do('JUMP').label(f'back{self.calls}')
        self.h -= 1

    def store(self, at):
        return self.push(at, 'MSTORE')


class Message:
    """The padded message mu || w1 of one level, w1 being in the calldata at
    `base`. mu is already in the state when block 1 is absorbed."""

    def __init__(self, c, base, w1):
        self.c, self.base, self.lanes = c, base, 8 + w1 // 8
        self.blocks = self.lanes // RATE + 1

    def group(self, blocks, g):
        """For gather: lanes g .. g + 3 of the blocks {state: block}."""
        load = {}
        for state, block in blocks.items():
            k = RATE * (block - 1) + g
            if 8 <= k < self.lanes:
                load[state] = lambda k=k: self.load(k)
        return load

    def load(self, k):
        self.c.push(self.base + 8 * (k - 8), 'CALLDATALOAD')
        if self.lanes - k < 4:
            self.c.push(lanes_of(range(self.lanes - k)), 'AND')

    def sixteenth(self, blocks):
        """Push lane 16 of the blocks, interleaved."""
        n = 0
        for state, block in blocks.items():
            k, t = RATE * block - 1, state ^ 2
            if k < self.lanes:
                self.c.push(self.base + 8 * (k - 8 - t), 'CALLDATALOAD').push(lanes_of([t]), 'AND')
                n += 1
                if n > 1:
                    self.c.do('OR')
        if n:
            self.c.share('weave', lambda: weave(self.c), 1, True)
        return n > 0

    def padding(self, blocks, i):
        """The padding in lane i of the blocks, interleaved."""
        v = 0
        for state, block in blocks.items() if i < RATE else ():
            k = RATE * (block - 1) + i
            v |= (FIRST if k == self.lanes else 0) << state
            v |= (LAST if k == RATE * self.blocks - 1 else 0) << state
        return v


FIRST, LAST = 0x11111, 1 << 252                                 # 0x1f and 0x80 << 56, state 0


def lanes_of(ts):
    """Mask of the lanes ts of a word, lane 0 first."""
    return sum((1 << 64) - 1 << 64 * (3 - t) for t in ts)


def each_lane(c, loads, sink, msg=None, blocks=None):
    """sink(i, there, padding) for the 25 lanes; `there`: the message is on the
    top of the stack. loads(g): what gather takes for lanes g .. g + 3."""
    for g in range(0, 16, 4):
        load = loads(g)
        if load:
            (scatter if list(load) == [0] else gather)(c, load, lambda t: sink(g + t, True))
        else:
            for t in range(4):
                sink(g + t, False)
    sink(16, msg is not None and msg.sixteenth(blocks))
    for i in range(17, 25):
        sink(i, False)


class Hint:
    """The words H_i of the hint at `at` in the calldata."""

    def __init__(self, c, at, kept):
        self.c, self.at, self.kept, self.done = c, at, kept, set()

    def push(self, i):
        """Push H_i; bit 0 of its nibbles is arbitrary."""
        c, q, j = self.c, i // 4, i % 4
        if j < 3 and i < 24:
            c.push(self.at + 96 * q + 32 * j, 'CALLDATALOAD')
            return
        slot = self.kept + 32 * q + (32 if i == 24 else 0)
        if i in self.done:
            c.push(slot, 'MLOAD')
            return
        self.done.add(i)
        if i < 24:
            for k in range(3):
                c.push(self.at + 96 * q + 32 * k, 'CALLDATALOAD').push(ONES, 'AND').push(k + 1, 'SHL')
                if k:
                    c.do('OR')
        else:
            free = ONES & (1 << 64) - 1
            c.push(self.at + 568, 'CALLDATALOAD').push(64, 'SHL')
            c.dup().push(HINTED, 'AND')
            for k in range(3):
                c.dup(2).push(63 * (k + 1), 'SHR').push(free << k + 1, 'AND', 'OR')
            c.swap().do('POP')
        c.dup().store(slot)


def loop(c, name, count, body):
    """body with the offset 32 i on top, i = 0 .. count - 1; it must leave it there."""
    c.push(0).label(name)
    body()
    c.push(32, 'ADD').dup().push(32 * count, 'XOR').jumpi(name).do('POP')


def long_transcript(c, m, start):
    """A transcript of 128 bytes or more, by the four-way permutation. Leaves
    its last bytes in BUF and the state they are absorbed in, with lane 16, at
    m.RAW (state 0, interleaved)."""
    def row(i):
        c.push(m.A + 32 * i, 'MLOAD', 'XOR').store(m.A + 32 * i)
    c.label('long').push(start)
    c.push(start + 135).do('CALLDATASIZE', 'GT', 'ISZERO').jumpi('last')
    c.label('block')                                                             # [p]
    for g in range(0, 16, 4):
        gather(c, {0: lambda: c.dup().push(8 * g, 'ADD', 'CALLDATALOAD')}, lambda t: row(g + t))
    c.dup().push(112, 'ADD', 'CALLDATALOAD').push(lanes_of([2]), 'AND')
    weave(c)
    row(16)
    c.permute()
    c.push(136, 'ADD')
    c.push(135).dup(2).do('CALLDATASIZE', 'SUB', 'GT').jumpi('block')
    c.label('last')
    c.push(136).dup(2).push(m.BUF, 'CALLDATACOPY')                               # zeros behind the calldata
    c.push(0x1F).swap().do('CALLDATASIZE', 'SUB').push(m.BUF, 'ADD', 'MSTORE8')
    c.push(m.BUF + 112, 'MLOAD').push(lanes_of([2]), 'AND')
    weave(c)
    row(16)

    def keep():
        c.dup().push(m.A, 'ADD', 'MLOAD').push(ONES, 'AND').dup(2).push(m.RAW, 'ADD', 'MSTORE')
    loop(c, 'keep', 25, keep)
    c.jump('assemble')
    chained(c, m, lambda c: None)


def long_transcript_by_call(c, m, start):
    """The same with one call of the embedded helper per full block. The whole
    last block goes to the 25 clean lanes at m.RAW, but for the padding of lane
    16, and BUF stays empty."""
    c.label('long')
    c.push(start).dup().do('CALLDATASIZE', 'SUB').label('block')                 # [p, n]
    c.push(136).dup(3).push(m.BLOCK, 'CALLDATACOPY')                             # zeros behind the calldata
    c.push(135).dup(2).do('GT').jumpi('full')
    c.push(0x1F).dup(2).push(m.BLOCK, 'ADD', 'MSTORE8').label('full')

    def absorb():
        c.dup().push(2, 'SHR').push(m.BLOCK, 'ADD', 'MLOAD').push(192, 'SHR')
        for bits, mask in BYTES:
            c.dup().dup().push(bits, 'SHR', 'XOR').push(mask, 'AND').push((1 << bits) + 1, 'MUL', 'XOR')
        c.dup(2).push(m.RAW, 'ADD').dup().do('MLOAD').dup(3).do('XOR').swap().do('MSTORE', 'POP')
    loop(c, 'absorb', RATE, absorb)
    c.dup().push(136, 'GT').jumpi('absorbed')
    c.push(800).push(m.RAW).push(800).push(m.RAW).do('ADDRESS', 'GAS', 'STATICCALL', 'ISZERO').jumpi('fail')
    c.push(136).swap().do('SUB').swap().push(136, 'ADD').swap()
    c.jump('block')
    c.label('absorbed').do('POP', 'POP')
    c.jump('assemble')
    chained(c, m, spread)


def chained(c, m, convert):
    """The transcript was long: XOR the state at m.RAW into state 0."""
    c.label('chained')

    def row():
        c.dup().push(m.RAW, 'ADD', 'MLOAD')
        convert(c)
        c.dup(2).push(m.A, 'ADD').dup().do('MLOAD').dup(3).do('XOR').swap().do('MSTORE', 'POP')
    loop(c, 'chain', 25, row)
    c.jump('first')


def raw_permutation(c, m):
    """Keccak-f on the 25 clean lanes at m.RAW, through the four-way one."""
    n = c.calls

    def enter():
        c.dup().push(m.RAW, 'ADD', 'MLOAD')
        spread(c)
        c.dup(2).push(m.A, 'ADD', 'MSTORE')

    def leave():
        c.dup().push(m.A, 'ADD', 'MLOAD')
        compress(c)
        c.dup(2).push(m.RAW, 'ADD', 'MSTORE')
    loop(c, f'enter{n}', 25, enter)
    c.permute()
    loop(c, f'leave{n}', 25, leave)


def seed_words(c, at):
    """For gather: the 64 bytes of c~ in state 3."""
    return lambda g: {3: lambda: c.push(at + 8 * g, 'CALLDATALOAD')} if g < 8 else {}


def pass_one(c, m, start, hint, ball=None):
    """Transcript, hint and (87) SampleInBall seed to the state, then the permutation."""
    c.push(start + 127).do('CALLDATASIZE', 'GT').jumpi('long')
    c.push(128).push(start).push(m.BUF, 'CALLDATACOPY')                          # zeros behind the calldata
    c.push(0x1F).push(start).do('CALLDATASIZE', 'SUB').push(m.BUF, 'ADD', 'MSTORE8')
    c.label('assemble')
    seed = seed_words(c, ball) if ball is not None else lambda g: {}

    def loads(g):
        return {0: lambda: c.push(m.BUF + 8 * g, 'MLOAD')} | seed(g)

    def sink(i, there):
        hint.push(i)
        c.push(HINTED if ball is None else ONES * 6, 'AND')
        if there:
            c.do('OR')
        v = LAST if i == RATE - 1 else 0
        if ball is not None:
            v |= (v | (FIRST if i == 8 else 0)) << 3
        if v:
            c.push(v, 'OR')
        c.store(m.A + 32 * i)
    each_lane(c, loads, sink)
    c.push(start + 127).do('CALLDATASIZE', 'GT').jumpi('chained')
    c.label('first')
    c.permute()


def absorb(c, m, msg, blocks, prepare):
    """A ^= blocks, after prepare(i) has pushed lane i; then the permutation."""
    def sink(i, there):
        prepare(i)
        if there:
            c.do('XOR')
        if msg.padding(blocks, i):
            c.push(msg.padding(blocks, i), 'XOR')
        c.store(m.A + 32 * i)
    each_lane(c, lambda g: msg.group(blocks, g), sink, msg, blocks)
    c.permute()


def first_block(c, read, at):
    """Pass 1 left mu in lanes 0 .. 7 of state 0; the rest of it starts at zero."""
    def prepare(i):
        c.push(at + 32 * i, read)
        if i >= 8:
            c.push(HINTED, 'AND')
    return prepare


def compare(c, m, msg, blocks, hint):
    """Push a word that is zero if and only if the recomputed states are the hint."""
    c.push(0)
    at = c.h

    def sink(i, there):
        hint.push(i)
        c.push(1, 'SHR').push(m.A + 32 * i, 'MLOAD', 'XOR')
        if there:
            c.do('XOR')
        if msg.padding(blocks, i):
            c.push(msg.padding(blocks, i), 'XOR')
        n = c.h - at                                                             # depth of the sum
        if n > 1:
            c.dup(n + 1).do('OR').swap(n).do('POP')
        else:
            c.do('OR')
    each_lane(c, lambda g: msg.group(blocks, g), sink, msg, blocks)
    c.push(DIFFER, 'AND')


def squeeze(c, m, lanes, out):
    """The first lanes of state 3 as bytes at `out`, zeros to the end of the last word."""
    for g in range(0, lanes, 4):
        for t in range(min(4, lanes - g)):
            c.push(m.A + 32 * (g + t), 'MLOAD')
            if t != 1:
                c.push(3 - (t ^ 2), 'SHR')
            c.push(ONES << (t ^ 2), 'AND')
            if t:
                c.do('OR')
        c.share('unweave', lambda: weave(c, UNWEAVE), 1, True)
        c.store(out + 8 * g)


class Memory65:
    A, B = 0, 800
    OUT = 800                       # over the work area, after the last permutation
    BUF = 1600                      # last block of the transcript, 160 bytes
    KEPT = 1760                     # the words of the hint in pieces
    RAW = 2048
    BLOCK = RAW + 800


class Memory87:
    OUT = 0                         # pass 1 returns OUT || A
    A, B = 160, 960
    BUF, KEPT, RAW = 1760, 1920, 2208
    BLOCK = RAW + 800


def finish(c, m, lanes):
    """[differ] -> return digest (64 bytes) || differ."""
    c.store(m.OUT + 64)
    squeeze(c, m, lanes, m.OUT)
    c.push(96).push(m.OUT, 'RETURN')


def helper65(c, self_call):
    m, at = Memory65, 768
    msg, hint = Message(c, 0, 768), Hint(c, at, m.KEPT)
    c.constants()
    pass_one(c, m, at + 600, hint)
    absorb(c, m, msg, {0: 1, 1: 3, 2: 5, 3: 7}, first_block(c, 'MLOAD', m.A))
    compare(c, m, msg, {0: 2, 1: 4, 2: 6}, hint)
    finish(c, m, 6)
    c.h = len(CONSTANTS)
    (long_transcript_by_call if self_call else long_transcript)(c, m, at + 600)
    c.label('fail').push(0).push(0).do('REVERT')


def helper87(c):
    m, w1 = Memory87, 1024
    c.push(64, 'CALLDATASIZE', 'EQ').jumpi('seed')
    c.push(0, 'CALLDATALOAD').push(248, 'SHR').dup().push(2, 'EQ').jumpi('second')
    c.push(1, 'EQ').jumpi('one')
    c.push(800, 'CALLDATASIZE', 'XOR').jumpi('fail')
    # raw permutation
    c.constants()
    c.push(800).push(0).push(m.RAW, 'CALLDATACOPY')
    raw_permutation(c, m)
    c.push(800).push(m.RAW, 'RETURN')
    c.h = 0
    c.label('fail').push(0).push(0).do('REVERT')
    # SHAKE256 of 64 bytes
    c.label('seed')
    c.constants()
    for g in (0, 4):
        gather(c, seed_words(c, 0)(g), lambda t: c.store(m.A + 32 * (g + t)))
    c.push(FIRST << 3).store(m.A + 32 * 8).push(LAST << 3).store(m.A + 32 * 16)
    c.permute()
    squeeze(c, m, RATE, m.OUT)
    c.push(136).push(m.OUT, 'RETURN')
    # pass 1
    c.h = 0
    c.label('one')
    c.constants()
    pass_one(c, m, 696, Hint(c, 96, m.KEPT), ball=32)
    squeeze(c, m, RATE, m.OUT)
    c.push(960).push(m.OUT, 'RETURN')
    c.h = len(CONSTANTS)
    long_transcript(c, m, 696)
    # passes 2 and 3
    c.h = 1
    c.label('second').do('POP')
    c.constants()
    msg, hint = Message(c, 32, w1), Hint(c, 32 + w1, m.KEPT)
    absorb(c, m, msg, {0: 1, 1: 4, 2: 7}, first_block(c, 'CALLDATALOAD', 32 + w1 + 600))

    def prepare(i):
        # I_9 enters in the free state.
        c.push(m.A + 32 * i, 'MLOAD').push(DIFFER, 'AND')
        hint.push(i)
        c.push(ONES << 3, 'AND', 'OR')
    absorb(c, m, msg, {0: 2, 1: 5, 2: 8}, prepare)
    compare(c, m, msg, {0: 3, 1: 6, 2: 9}, hint)
    finish(c, m, 8)


def build(kind, permutation, legacy=None):
    """Runtime of a helper. kind: 65 (levels 44 and 65) or 87.
    permutation(A, B): (code, relocations) of the four-way Keccak-f.
    legacy: (code, relocations) of fast/f1600_65.hex (65 only)."""
    m = Memory65 if kind == 65 else Memory87
    kernel, rels = permutation(m.A, m.B)
    c = Code(small=legacy is not None)
    if kind == 65:
        c.push(1434, 'CALLDATASIZE', 'LT')
        if legacy:
            # Shorter inputs go to the embedded helper.
            c.ref('legacy').do('JUMPI')
        else:
            c.jumpi('fail')
        helper65(c, legacy is not None)
    else:
        helper87(c)
    c.routines()
    if legacy:
        c.label('legacy')
        c.raw(relocate(*legacy, c.size()))
    c.label('permute')
    c.raw(relocate(kernel, rels, c.size())).op(0x56)
    return c.bytes()


def relocate(code, rels, base):
    out = bytearray(code)
    for p in rels:
        out[p:p + 2] = (int.from_bytes(code[p:p + 2], 'big') + base).to_bytes(2, 'big')
    return bytes(out)
