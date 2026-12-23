# SPDX-License-Identifier: MIT
"""The tail: everything after the challenge transform, as one program that
runs in the host frame and never returns to the Solidity code.

  terminal                     forward outputs at ZS -> row input at ZS:
                               a call, or in this frame for G65 and G44
  per row i                    hint mask -> 2072, row call -> [0, 2072),
                               inverse subroutine, w1 row -> P + 64 + w1*i.
                               X: the last row comes from its fragments,
                               words 24 + 32 a to 24 + 32 b each
  final hash                   SHAKE256(mu || w1) -> [0, ct)
  reply                        RET_OK if it equals c_tilde, else RET_FAIL

65 with a slab key (slab/): every key contract is called once after the
terminal and returns the six rows of its quartets. The inverse reads row 0
where the slabs returned it; the words of rows 1 to 5 are copied over it.

A row contract with several rows selects row k by calldata size row_in + k.
Every kernel call checks success and the returned size; a failure reverts
with HelperCallFailed, as the committed hosts do.
"""
from asm import Asm, H
from kernels import inverse_inline, return_in_memory, terminal_inline, inverse_depth, LEFT, SHAKE
from asm import trace
from layout import RETURN_SLOT

FAILED = 0x914D75C0  # HelperCallFailed()
GAS, STATICCALL, MLOAD, MSTORE, MCOPY, JUMP, JUMPI, POP = 0x5A, 0xFA, 0x51, 0x52, 0x5E, 0x56, 0x57, 0x50
ISZERO, XOR, OR, RETURNDATASIZE, RETURN, REVERT = 0x15, 0x18, 0x17, 0x3D, 0xF3, 0xFD


def staticcall(a, target_slot, arg, arg_size, ret, ret_size, expect=None):
    """STATICCALL(gas, mload(target_slot), arg, arg_size, ret, ret_size), then
    revert unless it succeeded and returned `expect` bytes."""
    a.push(ret_size).push(ret).push(arg_size).push(arg).push(target_slot).op(MLOAD, GAS, STATICCALL)
    a.op(ISZERO, RETURNDATASIZE).push(ret_size if expect is None else expect).op(XOR, OR).to('fail').op(JUMPI)


def tail(l, terminal=None):
    """`terminal`: the committed terminal code, for the layouts that run it here."""
    level, fork = l['level'], l['fork']
    a = Asm()
    a.label('tail')
    zs = l['ZS']
    depth = 0
    if l['term_inline']:
        # Straight-line, in place. It leaves its dead operands on the stack:
        # nothing below is read again and the reply ends the frame.
        code = terminal_inline(terminal, level, zs)
        depth = trace(code)[3]
        a.raw(code)
    else:
        for arg, arg_size, ret, ret_size in l['term']:
            staticcall(a, l['A_TERM'], zs + arg, arg_size, zs + ret, ret_size)
    # Stack bound: Solidity frame (64 at most), the terminal's dead words,
    # the words each inverse leaves, the working stack of the last inverse.
    assert 64 + depth + LEFT[level] * l['K'] + inverse_depth(level) + 8 < 1024
    in_memory = return_in_memory(level)
    s = l.get('slabs')
    if s:
        # 65, slabs: every contract is called once, for its regions of the
        # terminal output, and returns the six rows of its quartets over them.
        span = s['region'] * s['units']
        for c in range(l['contracts']):
            staticcall(a, l['A_ROOT'] + 32 * c, zs + span * c, span, zs + span * c + s['out'], span - s['region'] + s['out_size'])
    for i in range(l['K']):
        c, k = divmod(i, l['per']) if not s else (0, 0)
        a.push(l['MASKS'] + 32 * i).op(MLOAD).push(2072).op(MSTORE)
        if s:
            # The inverse reads row 0 where the slabs returned it, 16 words
            # per slab. The words of the other rows are copied over it first.
            for u in range(s['count'] if i else 0):
                at = zs + s['region'] * u + s['out']
                a.push(512).push(at + s['stride'] * i).push(at).op(MCOPY)
        elif c == l['contracts']:
            # X: the last row, fragment by fragment. A fragment takes one
            # more input byte than a row and returns the words of its quartets.
            assert l['fragments'] and sorted(q for _, lo, hi in l['fragments'] for q in range(lo, hi)) == list(range(64))
            for host, lo, hi in l['fragments']:
                staticcall(a, l['A_ROOT'] + 32 * host, zs, l['row_in'] + 1, 24 + 32 * lo, 32 * (hi - lo))
        else:
            staticcall(a, l['A_ROOT'] + 32 * c, zs, l['row_in'] + k, 0, 2072)
        a.to(f'r{i}')
        if in_memory:
            a.push(RETURN_SLOT).op(MSTORE)
        a.to('inverse').op(JUMP)
        a.label(f'r{i}')
        a.push(l['w1']).push(0).push(l['P'] + 64 + l['w1'] * i).op(MCOPY)
    size = 64 + l['w1'] * l['K']
    if fork == 'G':
        # A SHAKE256 input of the single-contract layouts follows its marker
        # word, which replaces the dead tr word under P.
        a.push(SHAKE << 224).push(l['P'] - 32).op(MSTORE)
        staticcall(a, l['A_HELPER'], l['P'] - 32, size + 32, 0, l['ct'], expect=136)
    else:
        staticcall(a, l['A_HELPER'], l['P'], size, 0, l['ct'], expect=136)
    a.push(l['CT0']).op(MLOAD).push(0).op(MLOAD, XOR)
    if l['ct'] > 32:
        a.push(l['CT1']).op(MLOAD).push(l['ct'] - 32).op(MLOAD, XOR, OR)
    a.to('differs').op(JUMPI)
    a.push(l['RET_OK']).op(MLOAD).push(0).op(MSTORE).push(32).push(0).op(RETURN)
    a.label('differs')
    a.push(l['RET_FAIL']).op(MLOAD).push(0).op(MSTORE).push(32).push(0).op(RETURN)
    a.label('fail')
    a.push(FAILED).push(0).op(MSTORE).push(4).push(28).op(REVERT)
    a.label('inverse')
    a.raw(inverse_inline(level, s and (lambda n: zs + s['region'] * (n // 16) + s['out'] + 32 * (n % 16))))
    return a
