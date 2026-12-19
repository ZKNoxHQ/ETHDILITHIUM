"""Compare the inverse stages of two generated ML-DSA-65 matrix images.

Usage: python bench/mldsa/matrix_equivalence.py <reference>/src/ZKNOX_matrix65.sol

Compare all instructions in the dot stage up to calldata relocation.
Then assume 64 arbitrary words after its 256 overlapping stores. Check
that the phase bias is included once for both legacy and compact inputs.
Normalize affine expressions
modulo 2**256, treating AND, MULMOD and variable products as opaque.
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


def dot_stage(code, compact):
    """Normalize literal calldata addresses to the original 4096-byte slots.

    Each split load preserves its low 192 bits (Compact65.dot_eq).
    Include every other literal and opcode in the comparison.
    """
    stride = 3080 if compact else 4096
    step = 24 if compact else 32
    pc, stores, keys = 0, 0, 0
    ops, splits = [], set()
    while stores < 256:
        op = code[pc]
        pc += 1
        if 0x5F <= op <= 0x7F:
            size = op - 0x5F
            value = int.from_bytes(code[pc:pc+size], "big")
            pc += size
            if code[pc] == 0x35:
                if value < 6*stride:
                    slot, start = divmod(value, stride)
                    pair, extra = divmod(start, step)
                    assert not extra and pair < 128
                    value = 4096*slot + 32*pair
                    assert value not in splits
                    splits.add(value)
                else:
                    value += 6 * (4096 - stride)
                    keys += 1
            ops.append(("push", value))
        else:
            if op == 0x35:
                assert ops[-1][0] == "push"
            stores += op == 0x52
            ops.append((op,))
    assert len(splits) == keys == 768
    return pc, ops


def evaluate(path):
    source = path.read_text()
    image = re.search(r'MATRIX65_CODE\s*=\s*((?:hex"[0-9a-fA-F]+"\s*)+);', source)[1]
    code = bytes.fromhex("".join(re.findall(r'hex"([0-9a-fA-F]+)"', image)))
    end = int(re.search(r"MATRIX65_PHASE_END\s*=\s*(\d+);", source)[1])
    assert 0 < end < len(code)
    # The first key word follows six input slots, at offset 6288.
    # Older, 4096-byte slots also predate folding the phase bias into the inverse.
    assert code[110] == 0x61 and code[113] == 0x35
    first = int.from_bytes(code[111:113], "big")
    compact = {6*3080 + 6288: True, 6*4096 + 6288: False}[first]
    pc, dot = dot_stage(code, compact)
    assert pc < end
    memory = {24 + 32*i: atom("input", i) for i in range(64)}
    stack = []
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
        elif op == 0x51:
            stack.append(memory[literal(stack.pop())])
        elif op == 0x52:
            offset = literal(stack.pop())
            assert offset in memory
            writes.add(offset)
            memory[offset] = stack.pop()
        else:
            assert op in (1, 2, 3, 9, 0x16), (pc, op)
            stack.append(node(op, *(stack.pop() for _ in range(3 if op == 9 else 2))))
        assert len(stack) <= 1024
    assert pc == end and writes == memory.keys()
    return dot, memory, compact


if __name__ == "__main__":
    prior_dot, previous, prior_compact = evaluate(Path(sys.argv[1]))
    new_dot, current, compact = evaluate(Path("src/ZKNOX_matrix65.sol"))
    assert compact
    expected_bias = 0 if prior_compact else BIAS
    assert prior_dot == new_dot, "unexpected change to dot-stage arithmetic"
    print("OK: identical dot instructions after relocating 768 split and 768 key loads")
    for offset, (before, terms) in previous.items():
        after, new_terms = current[offset]
        assert new_terms == terms, (offset, "changed symbolic terms")
        assert (after - before) & MASK == expected_bias, (offset, "incorrect phase bias")
    if prior_compact:
        print("OK: all 64 symbolic inverse outputs are unchanged")
    else:
        print("OK: all 64 symbolic inverse outputs include exactly one additional phase bias")
