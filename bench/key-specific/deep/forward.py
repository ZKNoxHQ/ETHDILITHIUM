# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""The forward kernels with their temporaries on the stack (EIP-8024).

fast/forward.hex (65) and the 44 and 87 engines decode a response into 64
memory words, transform them and spill 52 words between the passes. Here the
response path (decoder, range check, transform) is rewritten by
resident.translate: those 116 words stay on the stack and are read where
they lie with DUPN, SWAPN and EXCHANGE. The challenge path keeps its code and
its memory image: before the transform it pushes the 64 words in the order
the response path leaves them.
"""
from pathlib import Path

from resident import translate, check, ops, run, Dag, Machine, gas, decode_single, decode_pair, DUPN, SWAPN, EXCHANGE

ROOT = Path(__file__).resolve().parents[1]
HEADER = 9            # CALLDATASIZE PUSH2 size XOR PUSH2 other JUMPI


def split(fw):
    """Offsets of a kernel: range check, transform, reject, the jump of the
    challenge path to the transform."""
    dest = {pc for pc, op, v, n in ops(fw) if op == 0x5B}
    fix = [(pc, v) for pc, op, v, n in ops(fw) if op == 0x61 and v in dest]
    assert fw[:1] == b'\x36' and fw[HEADER - 1] == 0x57
    transform = min(dest)
    assert fw[transform - 4] == 0x61 and fw[transform - 1] == 0x57, 'range check before the transform'
    reject = int.from_bytes(fw[transform - 3:transform - 1], 'big')
    assert fw[reject - 1] == 0xF3 and fw[reject] == 0x5B, 'RETURN of the transform, then the reject block'
    back = [pc for pc, v in fix if v == transform]
    assert len(back) == 1 and fw[back[0] + 3] == 0x56, 'one jump to the transform'
    return dict(fix=fix, transform=transform, reject=reject, back=back[0])


def deep(fw, horizon=16):
    """Returns (code, jump operand positions, facts)."""
    s = split(fw)
    tr, rj, back = s['transform'], s['reject'], s['back']
    path = fw[HEADER:rj]
    info, stats = {}, {}
    marks = {tr - HEADER, tr - 4 - HEADER}
    body = translate(path, init=0, msize=0, horizon=horizon, marks=marks, info=info, stats=stats)
    check(path, body)
    assert all(op != 0x59 for _, op, _, _ in ops(body)), 'no MSIZE left'
    where = info['where']
    entry = where[tr - HEADER]
    assert body[entry] == 0x5B
    shape, floor = info['shapes'][tr - HEADER], info['floor'][tr - HEADER]
    words = shape[floor:]
    # Everything the transform reads below its own values is a decoded word.
    assert all(x.store is not None for x in words), 'something else than decoded words under the transform'
    addresses = [info['stores'][x.store][0] for x in words]
    assert sorted(addresses) == list(range(32, 2080, 32))
    adapter = b''.join(b'\x61' + a.to_bytes(2, 'big') + b'\x51' for a in addresses)
    delta = len(body) - len(path)
    code = fw[:HEADER] + body + fw[rj:back] + adapter + fw[back:]

    def moved(pc):
        """New offset of an original instruction that is a jump operand or target."""
        if pc < HEADER:
            return pc
        if pc < rj:
            return HEADER + where[pc - HEADER]
        return pc + delta + (len(adapter) if pc >= back else 0)

    rels = []
    out = bytearray(code)
    for pc, target in s['fix']:
        p = moved(pc)
        assert out[p] == 0x61 and int.from_bytes(out[p + 1:p + 3], 'big') == target, (pc, target)
        t = moved(target)
        assert out[t] == 0x5B, (pc, target)
        out[p + 1:p + 3] = t.to_bytes(2, 'big')
        rels.append(p + 1)
    code = bytes(out)
    # Challenge path: the same 64 memory words give the same output.
    dag = Dag()
    old = run(fw[tr:rj], dag, [], 2080)
    new = run(adapter + body[entry:], dag, [dag.get('in', k) for k in range(floor)], 2080)
    assert old.log == new.log and old.log[-1][0] == 'return', 'challenge path differs'
    peak = 0
    m = Machine(Dag(), [])
    for pc, op, v, n in ops(body):
        m.step(op, v)
        peak = max(peak, len(m.stack))
    facts = dict(stats, saved=gas(path) - gas(body), adapter=len(adapter), size=len(code), grown=len(code) - len(fw),
                 entry=HEADER + entry, floor=floor, depth=len(shape), peak=peak)
    return code, rels, facts


def naive(b):
    """The parse of tools that do not know EIP-8024 (tail/asm.py, glam/common.py)."""
    i = 0
    while i < len(b):
        n = b[i] - 0x5F if 0x5F <= b[i] <= 0x7F else 0
        yield i, b[i], int.from_bytes(b[i + 1:i + 1 + n], 'big'), n
        i += 1 + n
    assert i == len(b)


def census(code):
    """Uses of the three EIP-8024 instructions and the deepest stack item they reach."""
    out = dict(dupn=0, swapn=0, exchange=0, deepest=0)
    for pc, op, v, n in ops(code):
        if op in (DUPN, SWAPN):
            d = decode_single(v) + (op == SWAPN)
            out['dupn' if op == DUPN else 'swapn'] += 1
        elif op == EXCHANGE:
            d = decode_pair(v)[1] + 1
            out['exchange'] += 1
        else:
            continue
        out['deepest'] = max(out['deepest'], d)
    return out


def portable(code, rels):
    """The rules the linker of tail/build.py applies with its own parser hold
    on the new code: an immediate never reads as a jump, a JUMPDEST or code
    introspection, and the jump operands are the PUSH2 of a JUMPDEST."""
    for parse in (ops, naive):
        seen = list(parse(code))
        dest = {pc for pc, op, v, n in seen if op == 0x5B}
        assert all(op not in (0x38, 0x39, 0x58) for pc, op, v, n in seen), 'code introspection'
        assert sorted(rels) == [pc + 1 for pc, op, v, n in seen if op == 0x61 and v in dest]
    jumps = lambda parse: [(pc, op) for pc, op, v, n in parse(code) if op in (0x56, 0x57, 0x5B)]
    assert jumps(ops) == jumps(naive)
    return True


def sources():
    """{level: (code, jump operands)}: the forward kernel of 65 and the 44 and
    87 engines, as tail/build.py links them into the G2 layouts."""
    import importlib.util
    spec = importlib.util.spec_from_file_location('tail_build', ROOT / 'tail/build.py')
    tail = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(tail)
    return {65: tail.forward65(), 44: tail.engine(44), 87: tail.engine(87)}


def forwards(horizon=16):
    """{level: (code, jump operands, facts)} for the G3 layouts."""
    out = {}
    for level, (fw, rels) in sorted(sources().items()):
        assert sorted(rels) == [pc + 1 for pc, v in split(fw)['fix']], level
        code, new_rels, facts = deep(fw, horizon)
        assert portable(code, new_rels)
        facts.update(census(code), gas=gas(fw[HEADER:split(fw)['reject']]))
        out[level] = code, new_rels, facts
    return out
