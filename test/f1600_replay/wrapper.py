# SPDX-License-Identifier: MIT
"""Parameterized bytecode wrapper proof, factoring out EVM CALLDATACOPY.

The checker models fixed concrete offsets in the generic interpreter. At the
copy cut we instead check the actual prefix and apply the EVM copy semantics:
scratch byte j is calldata[offset+j] for j < remaining and zero otherwise.
The proof of every subsequent instruction uses arbitrary size and offset.
"""
from fixture import load
import z3

code, raw_cuts, labels = load()
from ratchet import evm_staged_keccak as checker

cuts = checker.parse_cuts(raw_cuts, code)
S = checker.S
RATE, SCR, OFFSET = 136, 0x360, 0x400
words = 1056 // 32
size, offset = z3.BitVecs("size offset", 256)
remaining = size - offset
lanes = [z3.BitVec(f"lane{i}", 64) for i in range(25)]
payload = [z3.BitVec(f"payload{i}", 8) for i in range(RATE)]
zero = z3.BitVecVal(0, 8)
ordinary = [size != 800, z3.ULE(offset, size)]


def prove(assumptions, differences, label):
    solver = z3.Solver()
    solver.add(*assumptions)
    solver.add(z3.Or(differences))
    result = solver.check()
    assert result == z3.unsat, (label, result)


def run(start, end):
    S._VARS.clear()
    calldata = checker.FixedCalldata([])
    calldata.size = size
    machine = checker.StageMachine(code, S.Shared(calldata), "parameterized wrapper")
    machine.cut = (end, 1) if end is not None else None
    with S.unflattened():
        out = machine.run(start)
    assert len(out) == 1, (start.pc, end, len(out))
    return out[0]


def verify_copy_prefix():
    instructions, _ = checker.D.disassemble(code)
    start = next(i for i, t in enumerate(instructions) if t[0] == labels["LOOP"])
    prefix = [(op, arg) for _, op, arg in instructions[start:start + 7]]
    assert prefix == [(0x5B, None), (0x61, OFFSET), (0x51, None), (0x60, RATE),
                      (0x81, None), (0x61, SCR), (0x37, None)]
    return instructions[start + 7][0]


def check_absorb(rem, copy_end):
    guard = z3.UGE(remaining, RATE) if rem is None else remaining == rem
    count = RATE if rem is None else rem
    block = [payload[j] if j < count else zero for j in range(RATE)]
    frame = checker.Frame(cuts[0], lanes, "in")
    memory = frame.mem
    checker.store_word(memory, OFFSET, offset)
    memory.update({SCR + j: v for j, v in enumerate(block)})
    assumptions = [*ordinary, guard]
    st = S.State(copy_end, [offset], memory, words, assumptions, 0, 0)
    out = run(st, cuts[0]["pc"])
    assert out.reason == "cut"
    if rem is not None:
        block[rem] ^= 0x1F
        block[-1] ^= 0x80
    absorbed = [lane ^ z3.Concat(*reversed(block[8*i:8*i+8])) if i < 17
                else lane for i, lane in enumerate(lanes)]
    diffs = checker.cut_groups(out.state, cuts[0], absorbed, "absorb")
    prove(out.path, [p for _, group in diffs for p in group] +
          [checker.word_at(out.state.mem, OFFSET) != offset], ("absorb", rem))


def check_exit(final):
    frame = checker.Frame(cuts[-1], lanes, "out")
    checker.store_word(frame.mem, OFFSET, offset)
    condition = z3.ULT(remaining, RATE) if final else z3.UGE(remaining, RATE)
    st = S.State(cuts[-1]["pc"], frame.stack, frame.mem, words,
                 [*ordinary, condition], 0, 0)
    out = run(st, None if final else labels["LOOP"])
    assert out.ok
    if final:
        assert out.reason == "return" and len(out.ret) == RATE
        diffs = [S.byte_term(byte) != z3.Extract(8 * (i % 8) + 7, 8 * (i % 8),
                                               lanes[i // 8])
                 for i, byte in enumerate(out.ret)]
    else:
        assert out.reason == "cut" and not out.state.stack and out.state.msize == words
        next_offset = checker.word_at(out.state.mem, OFFSET)
        diffs = [next_offset != offset + RATE, z3.ULT(next_offset, offset),
                 z3.UGT(next_offset, size), z3.UGE(size - next_offset, remaining)]
        diffs.extend(checker.word_at(out.state.mem, 32 * i) != z3.ZeroExt(192, lane)
                     for i, lane in enumerate(lanes))
    prove(out.path, diffs, ("exit", final))


def check_initial():
    st = S.State(0, [], {}, 0, [size != 800], 0, 0)
    out = run(st, labels["LOOP"])
    assert out.reason == "cut" and not out.state.stack and out.state.msize == words
    assert [checker.word_at(out.state.mem, 32 * i) for i in range(25)] == [0] * 25
    assert checker.word_at(out.state.mem, OFFSET) == 0


def check_core_offset():
    # The raw proof specializes calldata length to 800. Confirm that the
    # only length-dependent operations inside the core copy from exactly
    # the end of calldata, hence write zeros at every possible length.
    instructions, _ = checker.D.disassemble(code)
    body = [(op, arg) for pc, op, arg in instructions
            if cuts[0]["pc"] <= pc < cuts[-1]["pc"]]
    reads = [i for i, (op, _) in enumerate(body) if op in (0x35, 0x36, 0x37)]
    assert len(reads) == 4
    for i, j, expected in zip(reads[::2], reads[1::2], [
        [(0x60, 192), (0x36, None), (0x60, 88), (0x37, None)],
        [(0x61, 288), (0x36, None), (0x61, 504), (0x37, None)],
    ]):
        assert body[i - 1:j + 1] == expected

    for index, (start, end) in enumerate(zip(cuts, cuts[1:])):
        frame = checker.Frame(start, lanes, f"core{index}")
        checker.store_word(frame.mem, OFFSET, offset)
        st = S.State(start["pc"], frame.stack, frame.mem, words, [], 0, 0)
        out = run(st, end["pc"])
        assert out.reason == "cut" and out.state.msize == words
        prove(out.path, [checker.word_at(out.state.mem, OFFSET) != offset], ("core", index))


copy_end = verify_copy_prefix()
check_initial()
for rem in range(RATE):
    check_absorb(rem, copy_end)
check_absorb(None, copy_end)
check_exit(True)
check_exit(False)
check_core_offset()
print("UNSAT: arbitrary length and offset, 136 final cases plus full-block case, both exits, offset preservation through every core stage")
