# SPDX-License-Identifier: MIT
"""Kernels of the tail layouts, derived from the committed generators.

inverse_inline(level): the last six inverse layers, UseHint and the w1
packing as a subroutine of the host frame. It is the inverse of fast/ and
levels/ with every CALLDATALOAD turned back into the MLOAD of the Verity
matrix tail it comes from: the 64 row words are read at [24, 2072) and the
hint mask at 2072, where the host puts the row output and the mask. The
closing RETURN is replaced by a jump to the return address that the caller
left under the seven register slots. With pack=True (ML-DSA-44, slab
layouts) the UseHint and packing stage is the one of slab/pack44.py, which
works on 32 coefficients at a time; the transform before it is unchanged.

terminal_relocate(code, level, fork, zs): the terminal of fusion/ (65) or
levels/ (44) with its addresses moved. Instructions are unchanged.

  G, in the host frame, in place: quartet n reads word n of every forward
  output, then writes Z word 4n + t over word n of forward output t.
  X (65), still a call: Z words behind the challenge records.

The 65 challenge residues go where layout.record65 puts them: a pair word
holds its two residues 17 bytes apart, and a third one, if any, in its top
three bytes only, above every bit the row keeps. The function proves it on
the store sequence.

join65x(): constructor constants of the X terminal (tail/Join65.sol).
"""
from pathlib import Path as P
import sys

HERE = P(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from asm import ops, straight, trace

W1 = {65: 128, 44: 192, 87: 128}
WORK = 2104  # row output [0, 2072) and the hint mask word at 2072
# Words the inverse leaves on the stack, and the memory word that holds the
# return address when they are out of SWAP reach.
LEFT = {65: 7, 44: 9, 87: 35}
RETURN_SLOT = 2104


def left(level, pack=False):
    """Words the inverse leaves on the stack."""
    if pack:
        return _pack44().LEFT
    return LEFT[level]


def _pack44():
    """slab/pack44.py: the UseHint and packing stage of the 44 slab layouts."""
    import importlib.util
    name = 'slab_pack44'
    if name not in sys.modules:
        spec = importlib.util.spec_from_file_location(name, ROOT / 'slab/pack44.py')
        sys.modules[name] = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(sys.modules[name])
    return sys.modules[name]


def committed_inverse(level):
    """The calldata inverse of DFX65 (fast/inverse.hex) or of the 44/87 engine."""
    if level == 65:
        return bytes.fromhex((ROOT / 'fast/inverse.hex').read_text())
    engine = bytes.fromhex((ROOT / f'levels/generated/engine{level}.hex').read_text())
    tag = b'\x5f' * 7 + b'\x7b'
    at = engine.rindex(tag)
    return engine[at:]


def inverse_inline(level, rows=None, pack=False):
    """rows(n): where the caller leaves row word n when the row does not sit
    in the work area (slabs). Those 64 loads move, nothing else does.
    pack: the committed transform followed by the stage of slab/pack44.py."""
    assert not pack or level == 44
    code = bytearray(_pack44().kernel() if pack else committed_inverse(level))
    assert code[:7] == b'\x5f' * 7 and straight(code)
    size = W1[level]
    # PUSH1 size PUSH0 RETURN
    assert code[-4:] == bytes([0x60, size, 0x5F, 0xF3]), code[-4:].hex()
    loads, at = [], set()
    for pc, op, v, n in ops(bytes(code)):
        if op == 0x35:
            loads.append(prev)
            at.add(pc)
            code[pc] = 0x51
        prev = v
    assert sorted(loads) == list(range(24, 2104, 32)), 'row words and the hint mask'
    moved = set()
    if rows:
        # Straight-line code: a wider PUSH moves no jump target.
        out = bytearray()
        listing = list(ops(bytes(code)))
        for k, (pc, op, v, n) in enumerate(listing):
            if k + 1 < len(listing) and listing[k + 1][0] in at and v != 2072:
                moved.add(rows((v - 24) // 32))
                out += b'\x61' + rows((v - 24) // 32).to_bytes(2, 'big')
            else:
                out += code[pc:pc + 1 + n]
        assert len(moved) == 64 and min(moved) >= WORK
        code = out
    body = bytes(code[:-4])
    events, height, low, high = trace(body)
    # Nothing below the seven register slots is read, and every memory
    # access is a constant inside the work area or one of the moved loads.
    assert low == 0 and height == left(level, pack), (height, low)
    assert sum(op == 0x51 and args[0] in moved for pc, op, args in events) == len(moved)
    for pc, op, args in events:
        assert op in (0x51, 0x52), hex(op)
        if op == 0x51 and args[0] in moved:
            continue
        assert args[0] is not None and 0 <= args[0] and args[0] + 32 <= WORK, (pc, args[0])
    if height <= 16:
        # [ret, dead words] -> SWAPn JUMP
        return body + bytes([0x8F + height, 0x56])
    # Too deep for SWAP16: the caller stores the return address at RETURN_SLOT.
    return body + b'\x61' + RETURN_SLOT.to_bytes(2, 'big') + bytes([0x51, 0x56])


def return_in_memory(level, pack=False):
    return left(level, pack) > 16


SHAKE = 0xFACE6504  # route marker of a SHAKE256 input, which starts at calldata offset 32


def shake_marker():
    """The SHAKE256 helper of shake/gen_f1600_65.py built for marked inputs.

    Returns (code, relocations, raw entry items). A SHAKE256 input follows a
    32-byte marker word; the raw permutation takes the 800 unmarked bytes of
    25 clean lanes and enters through the stub: the register prefix of the
    helper, then a jump to its RAW label."""
    import os
    sys.path[:0] = [str(ROOT / 'shake'), str(ROOT / 'pythonref')]
    cwd = os.getcwd()
    os.chdir(ROOT)
    try:
        import gen_f1600_65 as g
        code, labels = g.build(32)
        fixups = list(g.FIXUPS)
        plain = g.build()[0]
    finally:
        os.chdir(cwd)
    assert plain == bytes.fromhex((ROOT / 'fast/f1600_65.hex').read_text()), 'generator differs from fast/f1600_65.hex'
    rels = [pos for pos, name in fixups]
    for pos, name in fixups:
        if name != 'TAIL16':
            assert code[int.from_bytes(code[pos:pos + 2], 'big')] == 0x5B, (pos, name)
    assert all(op not in (0x38, 0x39, 0x58) for _, op, _, _ in ops(code))
    end = labels['INIT_END']
    assert min(rels) > end and code[labels['RAW']] == 0x5B and code[:end] == plain[:end]
    return code, rels, code[:end], labels['RAW']


def inverse_depth(level, pack=False):
    """Highest stack of the inverse above its return address."""
    return trace(inverse_inline(level, pack=pack)[:-2 if left(level, pack) <= 16 else -5])[3]


def terminal_relocate(code, level, fork, zs=0):
    from layout import z_offset, challenge_store, challenge_offset, TERM65, layout
    assert (level, fork) in ((65, 'G'), (44, 'G'), (65, 'X')) and straight(code)
    inplace = fork == 'G'
    listing = list(ops(code))
    # PUSH size PUSH offset RETURN
    assert listing[-1][1] == 0xF3 and all(0x5F <= x[1] <= 0x7F for x in listing[-3:-1])
    listing = listing[:-3]
    z_base = 3088 if level == 65 else 0
    base = zs if inplace else TERM65
    kind = {}

    def store(v):
        if v >= z_base:
            w, r = divmod(v - z_base, 32)
            assert r == 0 and w < 256
            a = base + z_offset(level, fork, w)
            kind[a] = ('z', w)
            return a
        # Committed records: residue 4n + index at 48n + delta.
        n, delta = divmod(v, 48)
        index = {32: 1, 24: 3, 8: 0, 0: 2}[delta]
        a = base + challenge_store(fork, n, index)
        kind[a] = ('c', 4 * n + index)
        return a

    out = bytearray()
    for k, (pc, op, v, n) in enumerate(listing):
        nxt = listing[k + 1][1] if k + 1 < len(listing) else None
        if op in (0x35, 0x52):
            assert 0x5F <= listing[k - 1][1] <= 0x7F, 'address pushed right before its use'
        if 0x5F <= op <= 0x7F and nxt == 0x35:
            out += b'\x61' + ((zs + v) if inplace else v).to_bytes(2, 'big')
        elif 0x5F <= op <= 0x7F and nxt == 0x52:
            out += b'\x61' + store(v).to_bytes(2, 'big')
        elif op == 0x35 and inplace:
            out.append(0x51)
        else:
            out += code[pc:pc + 1 + n]
    out = bytes(out)
    events, height, low, high = trace(out)
    assert low == 0
    # Who wrote each byte last. A challenge store writes 29 zero bytes and a
    # residue; a Z store writes a full word.
    owner = {}
    reads = set()
    for pc, op, args in events:
        a = args[0]
        assert op in (0x35, 0x51, 0x52) and a is not None
        if op == 0x52:
            assert a in kind
            for b in range(a, a + 32):
                owner[b] = a
        else:
            if inplace:
                # No word is read after a store reached it.
                assert all(b not in owner for b in range(a, a + 32)), ('read after write', a - zs)
            reads.add(a)
    assert len(reads) == (384 if level == 65 else 320)
    for a, (what, i) in kind.items():
        if what == 'z':
            assert all(owner.get(b) == a for b in range(a, a + 32)), ('Z word overwritten', i)
        else:
            assert all(owner.get(b) == a for b in range(a + 29, a + 32)), ('residue overwritten', i)
    if level == 65:
        residue = {a + 29 + j for a, (what, i) in kind.items() if what == 'c' for j in range(3)}
        at = {i: a for a, (what, i) in kind.items() if what == 'c'}
        for n in range(64):
            for odd in (0, 1):
                w = base + challenge_offset(fork, n, odd)
                lo, hi = at[4 * n + odd], at[4 * n + odd + 2]
                assert (lo, hi) == (w, w - 17)
                for b in range(w, w + 32):
                    o = owner.get(b)
                    # In place, unwritten bytes hold forward outputs: none in a pair word.
                    assert (o is None and not inplace) or (o is not None and kind[o][0] == 'c'), (n, odd, b - w)
                    if b in residue:
                        # lo in the last three bytes, hi 17 bytes above, or a
                        # stray residue in the top three bytes (bits 232 and up).
                        assert (o == lo and b >= w + 29) or (o == hi and w + 12 <= b < w + 15) or b < w + 3, (n, odd, b - w)
    if inplace:
        return out
    size = layout(level, fork)['row_in']
    assert max(owner) + 1 == TERM65 + size and min(owner) == 0
    return out + b'\x61' + size.to_bytes(2, 'big') + bytes([0x60, TERM65, 0xF3])


def terminal_inline(code, level, zs):
    return terminal_relocate(code, level, 'G', zs)


def terminal_depth(code, level, zs):
    return trace(terminal_inline(code, level, zs))[3]


def join65x():
    """The called 65 terminal of the X layout and its constructor constants.

    src/DFX.sol rebuilds the terminal from one quartet template, four
    records per quartet and per-quartet address increments
    (_buildTerminal65K). The relocated terminal differs from the committed
    one by addresses only, so the same constructor code rebuilds it from a
    template with the new addresses and a challenge increment of 58 instead
    of 48. Returns (code, packed, params)."""
    import importlib.util
    spec = importlib.util.spec_from_file_location('fusion_generate', ROOT / 'fusion/generate.py')
    fusion = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(fusion)
    from layout import RECORD
    code, packed, params = fusion._terminal(31)
    new = terminal_relocate(code, 65, 'X')
    chunk, step, first = params['JOIN_CHUNK'], params['JOIN_STEP'], params['JOIN_FIRST']
    assert len(new) == len(code) == 64 * chunk + 6
    offsets = [first, first + step, first + 2 * step, first + 3 * step - 1]
    records = packed[chunk + 6:-18]
    assert len(records) == 64 * 4 * 14 and packed[-18:] == bytes(18)
    template = bytearray(new[63 * chunk:])
    for off in offsets:
        assert code[63 * chunk + off - 1] == 0x60 + 26
        template[off:off + 27] = bytes(27)
    inc = params['JOIN_HEADER_INC']
    reg_inc, last_inc = (128 << 64) + (RECORD << 8), (128 << 56) + (RECORD << 8)
    assert (params['JOIN_REG_INC'], params['JOIN_LAST_INC']) == ((128 << 64) + (48 << 8), (128 << 56) + (48 << 8))
    # _buildTerminal65K, as fusion/generate.py checks it.
    image = bytearray()
    for n in reversed(range(64)):
        block = bytearray(template[:chunk])

        def add_word(pos, delta):
            word = int.from_bytes(block[pos:pos + 32], 'big')
            block[pos:pos + 32] = (word + delta).to_bytes(32, 'big')

        add_word(0, inc * n)
        for i, off in enumerate(offsets):
            r = 14 * (4 * (63 - n) + i)
            restored = (int.from_bytes(records[r:r + 14], 'big') * (((1 << 104) + 1) << 40)) & (fusion.M23 << 40)
            add_word(off, restored)
            end = (offsets[i] + step - 2) if i < 3 else chunk
            add_word(end - 32, n * (reg_inc if i < 3 else last_inc))
        image += block
    image += template[chunk:]
    assert bytes(image) == new, 'constructor template'
    params = dict(params, JOIN_REG_INC=reg_inc, JOIN_LAST_INC=last_inc)
    return new, bytes(template) + records + bytes(18), params


def join65x_source():
    """tail/Join65.sol: the constants src/DFX.sol takes from DFConstants.sol
    for its terminal, for the relocated one."""
    from eth_utils import keccak
    code, packed, params = join65x()
    out = ['// SPDX-License-Identifier: MIT',
           '// Generated by tail/build.py (tail/kernels.py: join65x). The terminal of',
           '// fusion/generate.py with the challenge pairs of the tail layouts.',
           'pragma solidity ^0.8.25;']
    out += [f'uint256 constant {k} = {v};' for k, v in params.items()]
    out += [f'uint256 constant K_JOIN_SIZE = {len(code)};',
            f'bytes32 constant K_JOIN_HASH = 0x{keccak(code).hex()};',
            f'bytes constant K_JOIN_PACKED =\n    hex"{packed.hex()}";']
    return '\n'.join(out) + '\n'


if __name__ == '__main__':
    for level in (65, 44, 87):
        b = inverse_inline(level)
        print(level, 'inverse', len(committed_inverse(level)), 'inline', len(b))
