#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Link the Verity response decoder with the statically scheduled forward NTT."""
import sys
from pathlib import Path
from gen_forward65 import build, const
from pack_kernel import pack_creation
from eth_utils import keccak
from hint65 import hint_code
from hint4487 import hint_code as hint_code4487

ROOT = Path(__file__).resolve().parents[2]


def memory_input(ntt):
    """Check that the 64 input words can alias the NTT's scratch space."""
    code = bytearray(ntt)
    unread = set(range(16, 2064, 32))
    pos, literal = 0, None
    while pos < len(code):
        op = code[pos]
        pos += 1
        if 0x5f <= op <= 0x7f:
            size = op - 0x5f
            literal = int.from_bytes(code[pos:pos+size], "big")
            pos += size
            continue
        if op == 0x35:  # CALLDATALOAD -> MLOAD
            unread.remove(literal)
            code[pos-1] = 0x51
        elif op == 0x52 and unread:
            assert literal is not None
            assert all(abs(word - literal) >= 32 for word in unread)
        literal = None
    assert not unread and pos == len(code)
    return bytes(code)


def push2(n):
    return b"\x61" + n.to_bytes(2, "big")


def challenge(entry, suffix=""):
    # The response decoder includes the two NTT biases in its subtractions.
    # Apply both and the row-4 phase correction to the raw challenge.
    draw = bytes.fromhex((ROOT / f"verity/generated/draw{suffix}.hex").read_text())
    # Select 128-byte packed draws or the raw 2048-byte full refill output.
    out = bytearray.fromhex("5b36608014") + push2(entry + 20) + b"\x57"
    out.extend(bytes.fromhex("6108005f60103761") + (entry + 21 + len(draw)).to_bytes(2, "big") + bytes.fromhex("565b"))
    assert len(out) == 21
    out.extend(draw)
    out.extend(b"\x5b")
    # Reserve 16 bytes at the bottom of both NTT inputs for the sign
    # table. The other 32 words need neither correction nor relocation.
    row4 = (const("FW_BIAS") * pow(0x92E0BB0900CA2087, -1, 1 << 256)) % (1 << 256)
    for start, end, bias in ((0, 8, const("Q4_7")), (8, 24, const("FW_PRE")), (32, 34, row4)):
        out.extend(b"\x7f" + bias.to_bytes(32, "big"))
        for j in range(start, end):
            addr = push2(32*j + 16)
            out.extend(addr + b"\x51\x81\x01" + addr + b"\x52")
    return bytes(out)


def link(packed, ntt, level="65"):
    # Each row has an ignored prefix for unaligned loads, followed by
    # either 256 x 18 or 256 x 20 bits. The two challenge entry points
    # take 128 bytes of draws or the raw 2048-byte refill.
    size = {"44": 582, "65": 644, "87": 644}[level]
    # Decode straight into NTT scratch. A rejected row returns the word 1.
    reject = bytes.fromhex("60015f5260205ff3")
    entry = 9 + len(packed) + 5 + len(reject)
    # Dispatch hint records on the non-response branch only.
    frame = {"44": 116, "65": 93, "87": 115}[level]
    body = memory_input(ntt)
    raw = challenge(entry + 8, "" if level == "65" else level)
    hints = entry + len(raw) + 8 + 1 + len(body)
    raw = raw[:1] + bytes((0x36, 0x60, frame, 0x14)) + push2(hints) + b"\x57" + raw[1:]
    header = b"\x36" + push2(size) + b"\x18" + push2(entry) + b"\x57"
    check = b"\x15" + push2(entry + len(raw)) + b"\x57"
    hint = hint_code(hints) if level == "65" else hint_code4487(hints, level)
    code = header + packed + check + reject + raw + b"\x5b" + body + hint
    assert len(code) <= 24576, (level, len(code))
    return code


def forward_seed(code):
    """Fold 56 full groups of four PUSH27 immediates in the forward NTT.

    Each record stores u16 literal size, the literal, one DUP opcode,
    and four 14-byte payloads. The next 138 bytes of output are generated
    by the constructor. The final eight groups use mixed-width offsets
    and PUSH sizes and stay in the literal tail.
    """
    pos = 0
    data = bytearray()
    for i in range(56):
        off = (63 - i) * 48
        p = code.index(b"\x02\x06\x61" + (off + 32).to_bytes(2, "big") + b"\x52", pos) - 27
        assert p > pos and code[p - 1] == 0x7a
        link = code[p + 32:p + 36]
        assert link[0] == 0x52 and link[2:] == b"\x81\x7a"
        data.extend((p - pos).to_bytes(2, "big"))
        data.extend(code[pos:p])
        data.append(link[1])
        for a, b in [(0, 32), (36, 24), (72, 8), (106, 0)]:
            k = code[p + a:p + a + 27]
            assert code[p + a - 1] == 0x7a and k[3:8] == k[11:16] == k[19:24] == bytes(5)
            assert all(k[j] < 128 for j in (0, 8, 16, 24))
            assert code[p + a + 27:p + a + 33] == b"\x02\x06\x61" + (off + b).to_bytes(2, "big") + b"\x52"
            # The 13-byte shift in ForwardImage.lean recovers A B C D.
            data.extend(k[:3] + k[16:19] + bytes(2) + k[8:11] + k[24:27])
        assert code[p + 68:p + 72] == link
        pos = p + 138
    assert len(code) - pos >= 18  # word load on the last 14-byte payload
    data.extend(code[pos:])
    assert len(data) == len(code) - 56 * 79
    return bytes(data)


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    level = sys.argv[1] if len(sys.argv) > 1 else "65"
    suffix = "" if level == "65" else level
    prefix = bytes.fromhex((ROOT / f"verity/generated/packed{suffix}.hex").read_text())
    forward = bytes.fromhex(build(3, lifted=True))
    fused = link(prefix, forward, level)
    print("// SPDX-License-Identifier: MIT\n// Copyright (C) 2026 - ZKNOX")
    print("// Generated by pythonref/ntt_mont/gen_fused65.py from the Verity decoder and forward NTT.")
    print("pragma solidity ^0.8.25;")
    print(f'bytes constant FUSED{level}_CODE = hex"' + fused.hex() + '";')
    seed = forward_seed(fused)
    print(f"bytes32 constant FUSED{level}_SEED_HASH = 0x" + keccak(seed).hex() + ";")
    print(f'bytes constant FUSED{level}_PACKED = hex"' + pack_creation(seed).hex() + '";')
    print(f"uint256 constant FUSED{level}_SIZE = {len(fused)};")
    print(f"bytes32 constant FUSED{level}_HASH = 0x" + keccak(fused).hex() + ";")
