#!/usr/bin/env python3
"""Compare the proposed constant substitution with both row templates.

This is an isolated arithmetic regression test. It never writes release artifacts.
"""
import sys
from pathlib import Path
import pyrevm

sys.path.insert(0,str(Path("bench/mldsa").resolve()))
from matrix_compare import generated, address
from direct87 import instructions

Q, B = 8380417, 1 << 128
BIAS = Q << 26


def substitution(p):
    """The high half of (x+B*y)*(a+B*b) is a*y+b*x when no lane overflows.
    For nonnegative x,y < 2**65 and a,b,L,H < Q all products and cross
    sums fit in 128 bits. The truncated replacement is x*L + B*(x*H+y*L).
    The two coefficient identities below suffice exactly in this domain.
    """
    a, b = p % B, p // B
    L = a * pow(B, -1, Q) % Q
    H = (b-L) * pow(B, -1, Q) % Q
    assert max(a,b,L,H) < Q and 2*(1 << 65)*Q < B
    assert (L + H*B) % Q == b and B*L % Q == a
    return L+B*H


def candidate(code):
    out, start, n, stores = bytearray(), 0, 0, 0
    for pc, op in instructions(code):
        if op == 0x52:
            stores += 1
            if stores == 256:
                break
        if not (0x60 <= op <= 0x72):
            continue
        width = op-0x5f
        end = pc+1+width
        if code[end:end+4] not in (bytes.fromhex("028a1c06"), bytes.fromhex("028c1c06"),
                                   bytes.fromhex("02881c06")):
            continue
        p = int.from_bytes(code[pc+1:end], "big")
        k = substitution(p)
        out.extend(code[start:pc])
        out.append(0x72)
        out.extend(k.to_bytes(19, "big"))
        out.append(2)
        start = end+3
        n += 1
    assert n == 128 and stores == 256
    return bytes(out)+code[start:]


def frame(level, sign):
    # Row zero uses two positive products, all other polynomials zero.
    # Both split words have canonical coefficients. The key field 16*q
    # fits in 32 bits but is deliberately outside the field.
    slots = level%10+1
    raw = bytearray(slots*(3080+1056))
    def split(j, parity, word):
        start = 3080*j + 24*parity + 8
        raw[start:start+24] = word.to_bytes(24,"big")
    def key(j, lane, value):
        start = slots*3080 + 1056*j + 32 + 28 - 4*lane
        raw[start:start+4] = value.to_bytes(4,"big")
    split(0, 1, (1 << 22)*(1+(1 << 64)))
    key(0, 1, 16*Q)
    key(0, 3, 16*Q)
    split(1, 0, 1)
    split(1, 1, 1)
    key(1, 0 if sign > 0 else 1, 1)
    return bytes(raw)


def prefix(code):
    end = [p for p,x in instructions(code) if x == 0x52][255]+1
    return code[:end]+bytes.fromhex("60206018f3")


def run(level):
    before = generated(level)
    transposed = before.count(bytes.fromhex("8682820188818b0206")) == 64
    after = candidate(before)
    vm = pyrevm.EVM(spec_id="CANCUN")
    for i, program in enumerate([before, after, prefix(before), prefix(after)]):
        vm.insert_account_info(address(20000+i), pyrevm.AccountInfo(code=program))
    sums = [0,0]
    for sign in [1,-1]:
        request = frame(level, sign)
        def call(i):
            return vm.message_call(address(30001),address(20000+i),request,gas=5000000,is_static=True)
        words = [int.from_bytes(call(i+2),"big") for i in [0,1]]
        lane = [(w >> (128 if transposed else 64)) % (1 << 64) for w in words]
        assert lane[0] != lane[1] or sign > 0
        packed = call(0) == call(1)
        print(level, f"D={sign:+}", "old/new y1", *lane, "same packed output", packed)
        assert packed == (sign > 0)
        sums = [(x+y)%Q for x,y in zip(sums, lane, strict=True)]
    assert sums == [(B-1)%Q,B**2%Q] and sums[0] != sums[1]


if __name__ == "__main__":
    for n in (44,65,87):
        run(n)
