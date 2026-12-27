# SPDX-License-Identifier: MIT
"""The tail of DFS44G3: everything after the SampleInBall draw, in the host frame.

  responses   decode (sring/fwd.py: decode) and forward kernel, one subroutine
              called four times; the 64 outputs go to ZS + 2048 j
  challenge   the 39 draws of the record on a zeroed area of 7-byte slots, then
              the same forward kernel; output to ZS + 8192
  slab        one call of the key contract: 10240 bytes in, the junction words
              of the four rows out (sring/slab.py)
  rows        inverse kernel (sring/inv.py), one subroutine called four times
              on the row at ZS (rows 1 to 3 are copied there)
  final hash  SHAKE256(mu || w1) and the reply, as tail/tailgen.py

Stack: the constants of the kernels are pushed once and stay under the
operands (DUPN reaches them). A subroutine takes its return address under its
operands and leaves its results in an order the caller knows. The forward
kernel copies its 64 input words and leaves them: the caller pops them with
the outputs.

Memory below 2104 is free in the tail: sign patterns at 0, assembly scratch at
S, the challenge area at DA, then the w1 bytes of a row from 0.
"""
from gen import *
import smath as m
import fwd, inv

Q = m.Q
PAT, S, DA, OUT = 0, 160, 256, 0
SLOT7 = 7
ISZERO, RETURN, REVERT = 0x15, 0xF3, 0xFD
GAS, STATICCALL, RETURNDATASIZE = 0x5A, 0xFA, 0x3D
FAILED = 0x914D75C0  # HelperCallFailed()
SIGNS = ((Q - 1) << 32 << 200) | (1 << 32 << 136)      # slot of -c: c = +1 at byte 0, c = -1 at byte 8


def slot_index(j):
    """Slot of coefficient j: word j mod 64, lanes from the top."""
    return 4 * (j & 63) + 3 - (j >> 6)


def record_byte(j):
    """What sring/Draw44S.sol records for a sample j."""
    return (((j << 2) & 0xFC) | (j >> 6)) ^ 3


assert all(record_byte(j) == slot_index(j) for j in range(256))


def residents():
    _, kf, _ = fwd.body()
    _, ki, _ = inv.body(OUT)
    assert all(kf[k] == ki[k] for k in kf if k in ki)
    vals = {**dict(HI=m.HIGH, LOU=m.LOW << m.L, NP=m.NP), **kf, **ki}
    names = list(vals) + [f'ACC{i}' for i in range(4)]
    vals.update({f'ACC{i}': 0 for i in range(4)})
    return names, vals


def sub_forward(resid, ZB):
    """Items of the decode + forward subroutine; (order of the inputs of 'fwd', order of the outputs)."""
    g = Gen()
    Pd, order = fwd.decode(ZB, S)
    Pb, _, _ = fwd.body()
    g.label('s_dec')
    g.st = resid + ['ret']
    sched(g, Pd, set(resid))
    assert g.st[:len(resid) + 1] == resid + ['ret'] and sorted(g.st[len(resid) + 1:]) == sorted(order)
    order = g.st[len(resid) + 1:]           # the moves of the decoder may have exchanged words
    gas_dec = g.gas
    g.label('s_fwd')
    sched(g, Pb + [('jump', 'ret')], set(resid) | set(order))      # the input words are copied, not consumed
    g.flush()
    return g.items, order, g.st[len(resid):], dict(decode=gas_dec, forward=g.gas - gas_dec, peak=g.peak)


def sub_inverse(resid, base):
    g = Gen()
    P, _, _ = inv.body(OUT, base)
    g.label('s_inv')
    g.st = resid + ['ret', 'M']
    sched(g, P + [('jump', 'ret')], set(resid))
    assert g.st == resid
    g.flush()
    return g.items, dict(inverse=g.gas, peak=g.peak)


def challenge(g, resid, order_in, CB, SIZE):
    """The 64 input words of the forward kernel for the challenge, then the jump
    to it (return address 's_rc'): the record of sring/Draw44S.sol at CB when
    mload(SIZE) is 128, else the polynomial of a SampleInBall refill ('s_refill')."""
    g.push(SIZE); g.op(MLOAD, 1); g.push(128); g.op(XOR, 2); g.ref('s_refill'); g.op(JUMPI, 2, push=False)
    g.push(SIGNS); g.push(PAT); g.op(MSTORE, 2, push=False)
    for k, t in enumerate(('R0', 'S0', 'R1', 'S1')):
        g.push(CB + 32 * k); g.op(MLOAD, 1, t)
    for k in range(m.TAU):
        wi, bi = (0, k) if k < 24 else (1, k - 24)
        g.push(SLOT7)
        g.dup(f'S{wi}'); g.push(bi); g.op(BYTE, 2, 'sg')
        g.dup(f'R{wi}'); g.push(bi); g.op(BYTE, 2); g.push(SLOT7); g.op(MUL, 2); g.push(DA); g.op(ADD, 2, 'aj')
        g.push(SLOT7); g.dupd(2); g.push(DA + SLOT7 * slot_index(256 - m.TAU + k)); g.op(MCOPY, 3, push=False)
        g.op(MCOPY, 3, push=False)
        g.gas += 6
    for _ in range(4):
        g.op(POP, 1, push=False)
    g.label('s_load')
    assert g.st == resid
    g.ref('s_rc', 'ret')
    for name in order_in:
        v = int(name[1:])
        g.push(DA + 28 * v - 4); g.op(MLOAD, 1, name)
        sh = 32 - fwd.SHIFT[v % 8]
        if sh:
            g.push(abs(sh)); g.op(SHR if sh > 0 else SHL, 2, name)
    g.ref('s_fwd'); g.op(JUMP, 1, push=False)


def refill(g, resid, CB):
    # SampleInBall refill (not seen in practice): coefficient u, 8 bytes at CB + 8 (u ^ 3), to its slot as -c
    g.label('s_refill')
    g.st = list(resid)
    g.push(0, 'i')
    g.label('s_rl')
    g.dupd(1); g.push(2); g.op(SHR, 2)                                       # word
    g.dupd(2); g.push(3); g.op(AND, 2); g.push(3); g.op(SUB, 2)              # 3 - (i & 3): lane
    g.push(6); g.op(SHL, 2); g.op(ADD, 2); g.push(3); g.op(XOR, 2)           # u ^ 3
    g.push(3); g.op(SHL, 2); g.push(CB - 24); g.op(ADD, 2); g.op(MLOAD, 1)
    g.push((1 << 64) - 1); g.op(AND, 2)                                      # c: 0, 1 or q - 1
    g.push(Q); g.swapd(1); g.push(Q); g.op(SUB, 2); g.op(MOD, 2)             # (q - c) mod q
    g.push(232); g.op(SHL, 2)
    g.dupd(2); g.push(SLOT7); g.op(MUL, 2); g.push(DA); g.op(ADD, 2); g.op(MSTORE, 2, push=False)
    g.push(1); g.op(ADD, 2, 'i'); g.dupd(1); g.push(256); g.op(XOR, 2); g.ref('s_rl'); g.op(JUMPI, 2, push=False)
    g.op(POP, 1, push=False)
    g.ref('s_load'); g.op(JUMP, 1, push=False)


def staticcall(g, target_slot, arg, arg_size, ret, ret_size, expect=None):
    for v in (ret_size, ret, arg_size, arg, target_slot):
        g.push(v)
    g.op(MLOAD, 1); g.op(GAS, 0); g.op(STATICCALL, 6)
    g.op(ISZERO, 1); g.op(RETURNDATASIZE, 0); g.push(ret_size if expect is None else expect)
    g.op(XOR, 2); g.op(OR, 2); g.ref('fail'); g.op(JUMPI, 2, push=False)


def build(l, slab_in, slab_out, shake_marker):
    """Items of the tail (tail/asm.py format) and facts. l: the layout of sring/make.py."""
    ZS, CB, SIZE = l['ZS'], l['SLOT'] + 2048, l['A_TERM']
    ZB = ZS + l['zcopy']
    resid, vals = residents()
    sub_f, order_in, order_out, facts_f = sub_forward(resid, ZB)
    cs = set(resid)
    sub_i, facts_i = sub_inverse(resid, ZS)
    g = Gen()
    gas = {}
    g.label('tail')
    for r in resid:
        g.push(vals[r], r)

    def store_outputs(col):
        prog = []
        for name in reversed(g.st[len(resid):]):
            prog.append(('mstore', name, ZS + 2048 * col + 32 * int(name[1:])) if name[0] == 'E' else ('pop', name))
        sched(g, prog, cs)
        assert g.st == resid

    # responses
    g0 = g.gas
    for j in range(4):
        if j:
            g.push(608); g.push(ZB + 576 * j); g.push(ZB); g.op(MCOPY, 3, push=False); g.gas += 3 * 19
        g.ref(f's_r{j}', 'ret'); g.ref('s_dec'); g.op(JUMP, 1, push=False)
        g.label(f's_r{j}')
        g.st = resid + order_out
        store_outputs(j)
    # A coefficient of a response out of range: the reply is the one of a wrong hash.
    for i in range(4):
        g.dup(f'ACC{i}'); g.push(fwd.GUARDS[i]); g.op(AND, 2)
        if i:
            g.op(OR, 2)
    g.ref('differs'); g.op(JUMPI, 2, push=False)
    gas['response calls'] = g.gas - g0

    # challenge: the record of sring/Draw44S.sol, or the polynomial after a SampleInBall refill
    g0 = g.gas
    challenge(g, resid, order_in, CB, SIZE)
    g.label('s_rc')
    g.st = resid + order_out
    store_outputs(4)
    gas['challenge'] = g.gas - g0

    # slab, rows, final hash
    g0 = g.gas
    staticcall(g, l['A_ROOT'], ZS, slab_in, ZS, slab_out)
    for i in range(4):
        if i:
            g.push(2048); g.push(ZS + 2048 * i); g.push(ZS); g.op(MCOPY, 3, push=False); g.gas += 3 * 64
        g.ref(f's_w{i}', 'ret')
        g.push(l['MASKS'] + 32 * i); g.op(MLOAD, 1, 'M')
        g.ref('s_inv'); g.op(JUMP, 1, push=False)
        g.label(f's_w{i}')
        g.st = list(resid)
        g.push(l['w1']); g.push(OUT); g.push(l['P'] + 64 + l['w1'] * i); g.op(MCOPY, 3, push=False); g.gas += 3 * 6
    size = 64 + l['w1'] * 4
    g.push(shake_marker << 224); g.push(l['P'] - 32); g.op(MSTORE, 2, push=False)
    staticcall(g, l['A_HELPER'], l['P'] - 32, size + 32, 0, l['ct'], expect=136)
    g.push(l['CT0']); g.op(MLOAD, 1); g.push(0); g.op(MLOAD, 1); g.op(XOR, 2)
    g.ref('differs'); g.op(JUMPI, 2, push=False)
    g.push(l['RET_OK']); g.op(MLOAD, 1); g.push(0); g.op(MSTORE, 2, push=False); g.push(32); g.push(0); g.op(RETURN, 2, push=False)
    g.label('differs')
    g.push(l['RET_FAIL']); g.op(MLOAD, 1); g.push(0); g.op(MSTORE, 2, push=False); g.push(32); g.push(0); g.op(RETURN, 2, push=False)
    g.label('fail')
    g.push(FAILED); g.push(0); g.op(MSTORE, 2, push=False); g.push(4); g.push(28); g.op(REVERT, 2, push=False)
    gas['row calls and reply'] = g.gas - g0

    refill(g, resid, CB)
    g.flush()
    items = g.items + sub_f + sub_i
    facts = dict(gas=dict(gas, **{k: v for k, v in facts_f.items() if k != 'peak'}, inverse=facts_i['inverse']),
                 peak=max(g.peak, facts_f['peak'], facts_i['peak']), residents=len(resid), order_in=order_in, order_out=order_out)
    return items, facts


def assemble(items, base=0, external=None):
    labels, pos = {}, base
    for i in items:
        if isinstance(i, tuple):
            if i[0] == 'label':
                assert i[1] not in labels, i[1]
                labels[i[1]] = pos
                pos += 1
            else:
                pos += 3
        else:
            pos += len(i)
    out = bytearray()
    for i in items:
        if not isinstance(i, tuple):
            out += i
        elif i[0] == 'label':
            out.append(0x5B)
        else:
            out += b'\x61' + (labels[i[1]] if i[1] in labels else external[i[1]]).to_bytes(2, 'big')
    return bytes(out), labels


if __name__ == '__main__':
    l = dict(ZS=3264, SLOT=11456, A_TERM=2144, zcopy=7648, A_ROOT=2336, MASKS=3136, P=2432, w1=192, A_HELPER=2176, ct=32,
             CT0=2208, RET_OK=2272, RET_FAIL=2304)
    items, facts = build(l, 10240, 8192, 0xFACE6504)
    code, labels = assemble(items)
    print('bytes', len(code), 'peak stack', facts['peak'], 'residents', facts['residents'])
    print(facts['gas'])
    f = facts['gas']
    print('static total', 4 * (f['decode'] + f['forward']) + f['forward'] + 4 * f['inverse'] + f['response calls'] + f['challenge'] + f['row calls and reply'])
