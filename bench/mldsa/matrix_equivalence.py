"""Compare the inverse stages of two generated ML-DSA matrix images of the same level.

Run python bench/mldsa/matrix_equivalence.py original/src/ZKNOX_matrix44.sol
for ML-DSA-44. Replace 44 with 65 or 87 to check those levels.

Compare all dot instructions up to calldata relocation and reuse of the
constant 128. When the schedules differ in the order of the middle two
lanes, compare all 256 reduced expressions with the former image after
the corresponding permutation. This check assumes overlapping split loads have the same low
192 bits and that the masked product ignores the upper 64 bits.
Then assume 64 arbitrary words after its 256 overlapping stores. Check
that the phase bias is included once for both legacy and compact inputs.
The exact path normalizes affine expressions modulo 2**256. For the
merged butterflies, compare the projected field maps as well.
This second check assumes the fixed-point recovery bounds. The row
oracle checks those bounds separately on the actual EVM words.
"""
from pathlib import Path
import re
import sys


MASK = (1 << 256) - 1
BIAS = ((1 << 64) - (1 << 33)) * sum(1 << (64 * i) for i in range(4))
atoms = {}


def atom(op, *args):
    # A word is (constant, sorted (atom ID, coefficient) pairs).
    # Intern a nonlinear operation with its entire argument expressions,
    # including their offsets. Bias cannot move through this boundary.
    i = atoms.setdefault((op, args), len(atoms))
    return 0, ((i, 1),)


def literal(word):
    value, terms = word
    assert not terms, "memory address must be constant"
    return value


def combine(x, y, scale):
    """Return x + scale*y in the EVM word ring."""
    coeff = dict(x[1])
    for i, c in y[1]:
        coeff[i] = (coeff.get(i, 0) + scale * c) & MASK
    return (x[0] + scale * y[0]) & MASK, tuple(sorted((i, c) for i, c in coeff.items() if c))


def node(op, x, y, *rest):
    if op == 1 or op == 3:
        return combine(x, y, 1 if op == 1 else -1)
    if op in (2, 9, 0x16) and y < x:
        x, y = y, x
    if op == 2:
        if not x[1]:
            return combine((0, ()), y, x[0])
        if not y[1]:
            return combine((0, ()), x, y[0])
    return atom(op, x, y, *rest)


def dot_stage(code, compact, slots, cached_shift):
    """Normalize literal calldata addresses to the original 4096-byte slots.

    Each split load preserves its low 192 bits (Compact65.dot_eq).
    Replace a DUP of the cached shift by the matching literal.
    Include every other literal and opcode in the comparison.
    """
    stride = 3080 if compact else 4096
    step = 24 if compact else 32
    pc, stores, keys = 0, 0, 0
    ops, splits = [], set()
    # Record the constants that survive into the inverse stage. None
    # represents an arbitrary intermediate, which must be consumed.
    stack = []
    if cached_shift:
        assert code[:2] == b"\x60\x80"
        stack.append(128)
        pc = 2
    while stores < 256:
        op = code[pc]
        pc += 1
        if 0x5F <= op <= 0x7F:
            size = op - 0x5F
            value = int.from_bytes(code[pc:pc+size], "big")
            pc += size
            stack.append(value)
            if code[pc] == 0x35:
                if value < slots*stride:
                    slot, start = divmod(value, stride)
                    pair, extra = divmod(start, step)
                    assert not extra and pair < 128
                    value = 4096*slot + 32*pair
                    assert value not in splits
                    splits.add(value)
                else:
                    value += slots * (4096 - stride)
                    keys += 1
            ops.append(("push", value))
        else:
            if op == 0x35:
                assert ops[-1][0] == "push"
                stack[-1] = None
            elif 0x80 <= op <= 0x8F:
                depth = op - 0x7F
                from_cache = cached_shift and depth == len(stack)
                stack.append(stack[-depth])
                if from_cache:
                    assert stack[-1] == 128
                    ops.append(("push", 128))
                    continue
            elif 0x90 <= op <= 0x9F:
                idx = 0x8E - op
                assert not cached_shift or idx > -len(stack)
                stack[idx], stack[-1] = stack[-1], stack[idx]
            elif op == 0x52:
                stack.pop()
                stack.pop()
                stores += 1
            else:
                assert op in (1, 2, 3, 6, 0x16, 0x1C)
                stack.pop()
                stack[-1] = None
            ops.append((op,))
    assert len(splits) == keys == slots * 128
    assert len(stack) == 6 + int(cached_shift) and None not in stack
    return pc, ops, [(value, ()) for value in stack]


def dot_words(ops):
    """Symbolically execute the normalized prefix up to all 256 MSTOREs.

    The canonical inputs are words at relocated calldata offsets. Retain
    every nonlinear operation, including MOD and SHR, as an opaque atom.
    ADD, SUB and constant multiplication normalize in the EVM word ring.
    Each result is reduced modulo q and hence fits in the surviving low
    eight bytes of its overlapping store. Store order must be descending.
    """
    stack, words = [], []
    for i, (op, *args) in enumerate(ops):
        if op == "push":
            stack.append((args[0], ()))
        elif op == 0x35:
            stack.append(atom("load", literal(stack.pop())))
        elif 0x80 <= op <= 0x8F:
            stack.append(stack[0x7F-op])
        elif 0x90 <= op <= 0x9F:
            j = 0x8E - op
            stack[j], stack[-1] = stack[-1], stack[j]
        elif op == 0x52:
            assert ops[i-2] == (6,) and ops[i-1][0] == "push"
            assert literal(stack.pop()) == 8*(255-len(words))
            words.append(stack.pop())
        else:
            assert op in (1, 2, 3, 6, 0x16, 0x1C)
            x, y = stack.pop(), stack.pop()
            if op == 6:
                assert literal(y) == 8380417
            stack.append(node(op, x, y))
        assert len(stack) < 1024
    assert len(words) == 256 and len(stack) == 6 and all(not terms for _, terms in stack)
    return words


def evaluate(path, level):
    slots = level % 10 + 1
    source = path.read_text()
    image = re.search(rf'MATRIX{level}_CODE\s*=\s*((?:hex"[0-9a-fA-F]+"\s*)+);', source)[1]
    code = bytes.fromhex("".join(re.findall(r'hex"([0-9a-fA-F]+)"', image)))
    end = int(re.search(rf"MATRIX{level}_PHASE_END\s*=\s*(\d+);", source)[1])
    assert 0 < end < len(code)
    # The first product uses the final key polynomial, group 63.
    cached_shift = code[:2] == b"\x60\x80"
    start = 110 + 2 * cached_shift
    assert code[start] == 0x61 and code[start + 3] == 0x35
    first = int.from_bytes(code[start + 1:start + 3], "big")
    key_offset = 1056 * (slots - 1) + 1008
    # The transposed schedule begins with the odd key, four bytes earlier.
    if first == slots*3080 + key_offset - 4:
        first += 4
    compact = {slots * 3080: True, slots * 4096: False}[first - key_offset]
    pc, dot, stack = dot_stage(code, compact, slots, cached_shift)
    assert pc < end
    memory = {24 + 32*i: atom("input", i) for i in range(64)}
    writes = set()
    while pc < end:
        op = code[pc]
        pc += 1
        if 0x5F <= op <= 0x7F:
            size = op - 0x5F
            stack.append((int.from_bytes(code[pc:pc+size], "big"), ()))
            pc += size
        elif 0x80 <= op <= 0x8F:
            stack.append(stack[0x7F-op])
        elif 0x90 <= op <= 0x9F:
            i = 0x8E-op
            stack[i], stack[-1] = stack[-1], stack[i]
        elif op == 0x50:
            stack.pop()
        elif op == 0x19:
            stack.append((MASK ^ literal(stack.pop()), ()))
        elif op in (0x1B, 0x1C, 0x17):
            x, y = literal(stack.pop()), literal(stack.pop())
            if op == 0x17:
                result = x | y
            else:
                assert x < 256
                result = y << x if op == 0x1B else y >> x
            stack.append((result & MASK, ()))
        elif op == 0x51:
            stack.append(memory[literal(stack.pop())])
        elif op == 0x52:
            offset = literal(stack.pop())
            assert offset in memory
            writes.add(offset)
            memory[offset] = stack.pop()
        elif op == 4:
            numerator, divisor = literal(stack.pop()), literal(stack.pop())
            assert divisor > 0 and numerator % divisor == 0
            stack.append((numerator // divisor, ()))
        elif op == 0x16 and not stack[-1][1] and not stack[-2][1]:
            stack.append((literal(stack.pop()) & literal(stack.pop()), ()))
        else:
            assert op in (1, 2, 3, 9, 0x16), (pc, op)
            stack.append(node(op, *(stack.pop() for _ in range(3 if op == 9 else 2))))
        assert len(stack) <= 1024
    assert pc == end and writes == memory.keys()
    return dot, memory, compact


def field_map(word, ids):
    """Project the complete affine map of a packed phase onto F_q.

    A recovery has exactly three nonlinear nodes: AND(hi), MULMOD by
    q*2^192 modulo 2^256-1, AND(lo). Reconstruct each input coefficient
    from its low phase lane and reject any unrecognized nonlinear form.
    """
    from functools import lru_cache

    q, b = 8380417, 1 << 64
    lo = 0xffffffff * sum(b**k for k in range(4))

    def unpack(expr, opcode, fixed):
        assert expr[0] == 0 and len(expr[1]) == 1 and expr[1][0][1] == 1
        op, args = ids[expr[1][0][0]]
        assert op == opcode, (op, opcode)
        args = list(args)
        if opcode == 9:
            assert literal(args.pop()) == MASK
        args.remove((fixed, ()))
        assert len(args) == 1
        return args[0]

    @lru_cache(maxsize=None)
    def value(index):
        op, args = ids[index]
        if op == "input":
            return {args[0]: 1}
        inner = unpack((0, ((index, 1),)), 0x16, lo)
        high = unpack(inner, 9, q << 192)
        return projection(unpack(high, 0x16, MASK ^ lo))

    def projection(expr):
        # The low-lane constant comes from q-lifts times fixed-point
        # factors. Its nonnegative rounding residue cannot reach 1/q.
        assert (expr[0] % b) * q < b, hex(expr[0])
        out = {}
        for index, factor in expr[1]:
            k = ((factor % b) * q + b // 2) // b % q
            for source, c in value(index).items():
                out[source] = (out.get(source, 0) + k*c) % q
        return {key: val for key, val in out.items() if val}

    return projection(word)


if __name__ == "__main__":
    previous_path = Path(sys.argv[1])
    level = int(re.search(r"MATRIX(44|65|87)_CODE", previous_path.read_text())[1])
    prior_dot, previous, prior_compact = evaluate(previous_path, level)
    new_dot, current, compact = evaluate(Path(f"src/ZKNOX_matrix{level}.sol"), level)
    assert compact
    expected_bias = 0 if prior_compact else BIAS
    if prior_dot != new_dot:
        old, new = map(dot_words, (prior_dot, new_dot))
        for i, word in enumerate(new):
            j = (i & ~3) + (0, 2, 1, 3)[i % 4]
            assert word == old[j], ("unexpected dot expression", i, j)
        print("OK: 256 equivalent dot expressions with lanes 1 and 2 transposed")
    else:
        assert prior_dot == new_dot, "unexpected change to dot-stage arithmetic"
    count = (level % 10 + 1) * 128
    print(f"OK: ML-DSA-{level} normalized dot checks ({count} splits, {count} key loads)")
    ids = {v: k for k, v in atoms.items()}
    if level == 65:
        # Both signed transforms share exactly the same inverse polynomial
        # on 64 arbitrary packed words, including every nonlinear recovery.
        _, reference, _ = evaluate(Path("src/ZKNOX_matrix87.sol"), 87)
        assert current == reference, "signed inverse differs from ML-DSA-87"
        print("OK: 64 exact symbolic phase words against the signed ML-DSA-87 inverse")
    projected = 0
    for offset, (before, terms) in previous.items():
        after, new_terms = current[offset]
        if (new_terms != terms or (after - before) & MASK != expected_bias):
            a = field_map(((before + expected_bias - BIAS) & MASK, terms), ids)
            b = field_map(((after - BIAS) & MASK, new_terms), ids)
            assert len(a) == 64 and a == b, (offset, "changed projected linear form")
            projected += 1
            continue
        assert new_terms == terms, (offset, "changed symbolic terms")
        assert (after - before) & MASK == expected_bias, (offset, "incorrect phase bias")
    if projected:
        assert projected == (48 if level == 44 else 63), projected
        print(f"OK: {64-projected} exact symbolic phase words after bias and {projected} matching projected linear forms")
    elif prior_compact:
        print("OK: all 64 symbolic inverse outputs are unchanged")
    else:
        print("OK: all 64 symbolic inverse outputs include exactly one additional phase bias")
