#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Link the Verity response decoder with the statically scheduled forward NTT."""
import sys
from pathlib import Path
from gen_forward65 import build
from pack_kernel import pack_creation
from eth_utils import keccak
from hint65 import hint_code
from hint4487 import hint_code as hint_code4487

ROOT = Path(__file__).resolve().parents[2]


def memory_input(ntt):
    """Check that the 64 input words can alias the NTT's scratch space."""
    code = bytearray(ntt)
    unread = set(range(32, 2080, 32))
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
    out.extend(bytes.fromhex("6108005f60203761") + (entry + 21 + len(draw)).to_bytes(2, "big") + bytes.fromhex("565b"))
    assert len(out) == 21
    out.extend(draw)
    out.extend(b"\x5b")
    # The Verity emitter shares the row-4 correction with the response path.
    out.extend(bytes.fromhex((ROOT / "verity/generated/challengeLift.hex").read_text()))
    return bytes(out)


def link(packed, ntt, level="65"):
    # Each row has an ignored prefix for unaligned loads, followed by
    # either 256 x 18 or 256 x 20 bits. The two challenge entry points
    # take 128 bytes of draws or the raw 2048-byte refill.
    size = {"44": 582, "65": 644, "87": 644}[level]
    # Decode straight into NTT scratch. A rejected row returns the word 1.
    # Valid responses fall through without an ISZERO. The lone
    # challenge per verification jumps back to this same transform.
    reject = bytes.fromhex("5b60015f5260205ff3")
    transform = 9 + len(packed) + 4
    invalid = transform + 1 + len(ntt)
    entry = invalid + len(reject)
    # Dispatch hint records on the non-response branch only.
    frame = {"44": 116, "65": 93, "87": 115}[level]
    body = memory_input(ntt)
    raw = challenge(entry + 8, "" if level == "65" else level)
    hints = entry + len(raw) + 8 + 4
    raw = raw[:1] + bytes((0x36, 0x60, frame, 0x14)) + push2(hints) + b"\x57" + raw[1:]
    header = b"\x36" + push2(size) + b"\x18" + push2(entry) + b"\x57"
    check = push2(invalid) + b"\x57"
    hint = hint_code(hints) if level == "65" else hint_code4487(hints, level)
    code = header + packed + check + b"\x5b" + body + reject + raw + push2(transform) + b"\x56" + hint
    assert len(code) <= 24576, (level, len(code))
    return code


def forward_seed(code):
    """Fold 58 full groups of four PUSH27 immediates in the forward NTT.

    Collect all four 14-byte payloads per group at the front. The 58
    literal records (u16 length, literal, four-byte link) can then share
    long MCOPY matches. Each 138-byte block of output is generated
    by the constructor. The final six groups use mixed-width offsets
    and PUSH sizes and stay in the literal tail.
    """
    pos = 0
    data = bytearray()
    roots = bytearray()
    blocks = []
    for i in range(58):
        off = (63 - i) * 48
        p = code.index(b"\x02\x06\x61" + (off + 32).to_bytes(2, "big") + b"\x52", pos) - 27
        assert p > pos and code[p - 1] == 0x7a
        link = code[p + 32:p + 36]
        assert link[0] == 0x52 and link[2:] == b"\x81\x7a"
        data.extend((p - pos).to_bytes(2, "big"))
        if i in (8, 16, 24, 32):
            assert p - pos >= 402
            blocks.append(len(data))
        data.extend(code[pos:p])
        data.extend(link)
        for a, b in [(0, 32), (36, 24), (72, 8), (106, 0)]:
            k = code[p + a:p + a + 27]
            assert code[p + a - 1] == 0x7a and k[3:8] == k[11:16] == k[19:24] == bytes(5)
            assert all(k[j] < 128 for j in (0, 8, 16, 24))
            assert code[p + a + 27:p + a + 33] == b"\x02\x06\x61" + (off + b).to_bytes(2, "big") + b"\x52"
            # The 13-byte shift in ForwardImage.lean recovers A B C D.
            roots.extend(k[:3] + k[16:19] + bytes(2) + k[8:11] + k[24:27])
        assert code[p + 68:p + 72] == link
        pos = p + 138
    assert pos + 28 <= len(code)  # Final link MLOAD has 28 bytes of lookahead.
    assert len(roots) == 58 * 56
    data.extend(code[pos:])
    assert len(roots) + len(data) == len(code) - 58 * 76
    # Keep one template per regular draw run. Fill the space the
    # constructor overwrites from the root prefix, so the existing
    # MCOPY encoder can reference it without new literal bytes.
    # The two ranges are offsets in the original literal stream.
    runs = bytearray()
    for prefix in (0x82, 0x83):
        anchor = bytes([prefix, 0x81, 0x60, 9, 0x1a, 0x61, 8, 10])
        start = data.index(anchor)
        word = int.from_bytes(data[start:start+18], "big")
        end = start + 18
        while data[end:end+3] == anchor[:3]:
            bump = 56 if word >> 16 & 31 == 0 else -8
            word += (1 << 112) + (1 << 80) + (bump << 16)
            if word != int.from_bytes(data[end:end+18], "big"):
                break
            end += 18
        assert end > start+18 and end+32 <= len(data)
        data[start+18:end] = roots[:end-start-18]
        runs.extend(start.to_bytes(2, "big") + end.to_bytes(2, "big"))
    # Four regular forward stages share a literal prefix. Gather the
    # five distinct PUSH8 constants and six two-byte operands in each.
    # A single MCOPY match supplies every repeated instruction sequence.
    records = bytearray()
    for lane, start in zip(range(6, 2, -1), blocks):
        buf = data[start:start+402]
        fields = bytearray()
        for j in (47, 112, 123, 154, 165):
            assert buf[j-1] == 0x67
            fields.extend(buf[j:j+8])
        for j in (143, 149, 185, 191, 360, 366):
            assert buf[j-1] == 0x61
            fields.extend(buf[j:j+2])
        for j in (6, 43, 69, 106, 196, 233, 259, 296):
            assert buf[j-1] == 0x61 and buf[j] == lane + (j == 296)
            buf[j] = 0
        for j, k in zip((237, 302, 313, 371, 382), (0, 4, 3, 2, 1)):
            assert buf[j-1] == 0x67 and buf[j:j+8] == fields[k*8:k*8+8]
        for j in (47, 112, 123, 154, 165, 237, 302, 313, 371, 382):
            buf[j:j+8] = bytes(8)
        for j in (143, 149, 185, 191, 360, 366):
            buf[j:j+2] = bytes(2)
        assert len(fields) == 52
        records.extend(start.to_bytes(2, "big") + fields)
        data[start:start+402] = buf
    return bytes(roots + records + runs + data)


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
    print(f'bytes constant FUSED{level}_PACKED = hex"' + pack_creation(seed, overhead=180).hex() + '";')
    print(f"uint256 constant FUSED{level}_SIZE = {len(fused)};")
    print(f"bytes32 constant FUSED{level}_HASH = 0x" + keccak(fused).hex() + ";")
