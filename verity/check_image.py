#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compile the constructor Yul in isolation and compare it with the generated matrix."""
from pathlib import Path
from struct import unpack_from
import re
import sys
from subprocess import check_output
from tempfile import TemporaryDirectory

from eth_utils import keccak
import pyrevm


ROOT = Path(__file__).resolve().parents[1]
level = int(sys.argv[1]) if __name__ == "__main__" and len(sys.argv)>1 else 65
head, stride = {44: (111,227), 65: (111,251), 87: (111,299)}[level]
end = head + 62*stride
suffix = "" if level == 65 else str(level)
SOL = (ROOT / f"src/ZKNOX_matrix{level}.sol").read_text()


def const(name):
    value = re.search(rf'\bMATRIX{level}_{name}\s*=\s*(?:hex"([a-f0-9]+)"|0x([a-f0-9]+)|(\d+));', SOL)
    if value[3] is not None:
        return int(value[3])
    return bytes.fromhex(value[1] or value[2])


def decode(data):
    out = bytearray()
    p = 0
    while p < len(data):
        tag = data[p]
        assert tag
        p += 1
        if tag < 128:
            out.extend(data[p:p+tag])
            p += tag
        else:
            pos = int.from_bytes(data[p:p+2], "big")
            p += 2
            assert pos + tag - 124 <= len(out)
            out.extend(out[pos:pos+tag-124])
    assert p == len(data)
    return bytes(out)


def inflate(data):
    """Check all paired MCOPY records independently of the generator."""
    out = bytearray()
    p = records = 0
    while p < len(data):
        literal, pos, size = unpack_from(">HHB", data, p)
        records += 1
        p += 5
        assert p + literal <= len(data)
        assert literal + size or (p == len(data) and pos == 0)
        out.extend(data[p:p+literal])
        p += literal
        assert pos + size <= len(out)
        out.extend(out[pos:pos+size])
    assert p == len(data) and records % 2 == 0
    return bytes(out)


def program(inplace):
    body = (ROOT / f"verity/generated/image{suffix}.yul").read_text()
    # Test the original disjoint layout as well as constructor aliasing.
    # In the latter the seed tail extends beyond the emitted runtime.
    size = const("SIZE")
    saved = 6 * (327 - 104) if level != 44 else 5 * (334 - 104)
    saved += 26*59 if level == 44 else 0
    if level == 65:
        saved -= 26
    gap = (const("BLOCK_BYTES") + 63) & ~31
    assert const("BLOCK_BYTES") == 62 * stride + saved
    assert 61*stride + saved == size - const("SEED_SIZE") + 31*37 + 2 + 48
    image, seed = (97, 97 + gap) if inplace else (12347, 97)
    guard = seed + const("SEED_SIZE") + 32 if inplace else image + size + 32
    source = f"""{{
        let seed := {seed}
        let image := {image}
        mstore(seed, calldatasize())
        calldatacopy(add(seed,32),0,calldatasize())
        mstore(image,{size})
        mstore({guard},not(0))
    """ + body + f"""
        mstore(add(image,{size+32}),mload({guard}))
        return(image,{size+64})
    }}"""
    with TemporaryDirectory() as work:
        path = Path(work) / "Image.yul"
        path.write_text(source)
        result = check_output(["solc", "--strict-assembly", "--optimize", "--evm-version",
                               "osaka", "--bin", str(path)], text=True)
    return bytes.fromhex(result.split("Binary representation:")[-1].strip())


def verify_forward(seed, expected):
    # Check the emitted expander in place, including the final overlapping
    # stores. Word-aligned input is not required by the Yul program.
    size = len(expected)
    body = (ROOT / "verity/generated/forward.yul").read_text()
    source = f"""{{
        let packed := 97
        mstore(packed,3266)
        let image := add(packed,3330)
        let seed := add(image, 4184)
        mstore(sub(image,32),not(0))
        mstore(image,{size})
        mstore(seed,calldatasize())
        calldatacopy(add(seed,32),0,calldatasize())
        mstore(add(image,{size+32}),not(0))
    """ + body + f"""
        if iszero(eq(mload(packed),3266)) {{ revert(0,0) }}
        return(sub(image,32),{size+96})
    }}"""
    with TemporaryDirectory() as work:
        path = Path(work) / "Forward.yul"
        path.write_text(source)
        result = check_output(["solc", "--strict-assembly", "--optimize", "--evm-version",
                               "osaka", "--bin", str(path)], text=True)
    code = bytes.fromhex(result.split("Binary representation:")[-1].strip())
    evm = pyrevm.EVM(spec_id="CANCUN")
    target = "0x" + "22"*20
    evm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    guard = b"\xff"*32

    def run(data, want):
        output = evm.message_call("0x"+"11"*20, target, bytes(data), gas=5_000_000, is_static=True)
        assert output == guard + size.to_bytes(32, "big") + bytes(want) + guard

    run(seed, expected)
    # The constructor must overwrite every filler byte and stop at
    # each descriptor boundary even if the following bytes are live.
    changed = bytearray(seed)
    previous = 0
    for pos in (3464, 3468):
        start, stop = unpack_from(">HH", seed, pos)
        assert previous <= start < start+18 < stop <= len(seed)-3472-32
        assert (stop-start) % 18 == 0
        changed[3472+start+18:3472+stop] = bytes([0xff]) * (stop-start-18)
        previous = stop
    run(changed, expected)
    for value in (0x000000, 0x7fffff, 0x555555, 0x2aaaaa):
        changed, want = bytearray(seed), bytearray(expected)
        src, dst = 3472, 0
        for group in range(58):
            length = int.from_bytes(seed[src:src+2], "big")
            if group in (8, 16, 24, 32):
                record = 3248 + (group//8 - 1)*54
                assert int.from_bytes(seed[record:record+2], "big") + 3472 == src+2
                assert length >= 402
                for pos, byte in enumerate(expected[dst:dst+402]):
                    if seed[src+2+pos] != byte:
                        assert seed[src+2+pos] == 0
                        changed[src+2+pos] = 0xff
            src += 2 + length
            dst += length
            assert src + 4184 - dst == (58-group)*132 + 2
            for index, off in enumerate((0, 36, 72, 106)):
                for lane, field in enumerate((0, 8, 3, 11)):
                    v = ((value ^ (16*group + 4*index + lane)) & 0x7fffff).to_bytes(3, "big")
                    p = group*56 + index*14 + field
                    q = dst + off + 8*lane
                    assert seed[p:p+3] == expected[q:q+3]
                    changed[p:p+3] = want[q:q+3] = v
            # The two unaligned stores must retain just their top four
            # bytes. Exercise every byte of the link independently of
            # the real opcode pattern and of the following record.
            link = ((value << 8) ^ (group * 0x01010101)).to_bytes(4, "big")
            changed[src:src+4] = link
            for off in (32, 68):
                assert seed[src:src+4] == expected[dst+off:dst+off+4]
                want[dst+off:dst+off+4] = link
            src += 4
            dst += 138
        assert src + 4184 == dst
        run(changed, want)
    print("OK: 232 PUSH27 words, 116 links, four alternate tables and in-place guard words")


def verify_inverse(seed, expected, run):
    # Recover the PUSH8 positions independently. Identify repeated words
    # by their value instead of assuming offsets in the output template.
    start = head + stride + 31*37
    prefix = int.from_bytes(seed[start:start+2], "big")
    block, record, constants = (327 if level != 44 else 334), 104, 13
    assert prefix >= block
    src, dst = start + 2 + prefix, end + prefix
    assert seed[start+2:src] == expected[end:dst]
    fields = []
    for lane in range(6, 0 if level != 44 else 1, -1):
        words = [seed[src+i:src+i+8] for i in range(0, record, 8)]
        assert len(set(words)) == record // 8
        p = dst
        roots = addresses = 0
        short = level == 65 and lane == 1
        used = block - 26 if short else block
        while p < dst+used:
            op = expected[p]
            p += 1
            if op == 0x67:
                k = words.index(expected[p:p+8])
                fields.append((src+8*k, p))
                roots += 1
            if op == 0x61:
                assert expected[p] == lane and expected[p+2] in (0x51, 0x52)
                addresses += 1
            if 0x60 <= op <= 0x7f:
                p += op-95
        assert p == dst+used and roots == constants
        assert addresses == (13 if short else 16)
        src, dst = src+record, p
    width, count, rest = (59, 26, 60) if level == 44 else (0, 0, 4)
    # The directory covers exactly 14 address bytes per column.
    literal = expected[dst:-(count*width + rest)]
    normalized = seed[src:-rest-48]
    assert len(literal) == len(normalized)
    edits = [(i, b) for i, b in enumerate(literal) if b != normalized[i]]
    assert sorted(b for _, b in edits) == [24+32*i for i in range(8) for _ in range(14)]
    changed = bytearray(seed)
    for i, b in edits:
        assert normalized[i] == 0 and literal[i+1] in (0x51, 0x52)
        changed[src+i] = 0xff
    run(changed, expected)
    assert seed[-rest-48:-48] == expected[-rest:]
    for value in (0, 0xffffffffffffffff, 0x5555555555555555, 0xaaaaaaaaaaaaaaaa):
        changed, want = bytearray(seed), bytearray(expected)
        for pos, off in fields:
            v = (value ^ pos).to_bytes(8, "big")
            changed[pos:pos+8] = want[off:off+8] = v
        run(changed, want)
    print(f"OK: {len(fields)} inverse PUSH8 words, four alternate tables and guard words")


def main():
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    seed = inflate(const("SEED"))
    fused = (ROOT / f"src/ZKNOX_fused{level}.sol").read_text()

    def forward(name):
        return bytes.fromhex(re.search(rf'FUSED{level}_{name}\s*=\s*hex"([a-f0-9]+)"', fused)[1])

    packed = forward("PACKED")
    assert len(packed) >= 3266
    raw = inflate(packed)
    want = forward("CODE")
    pin = re.search(rf'FUSED{level}_SEED_HASH\s*=\s*0x([a-f0-9]+)', fused)[1]
    assert len(raw) + 58 * 76 - 224 == len(want) and keccak(raw).hex() == pin
    verify_forward(raw, want)
    print(f"OK: {len(packed)} packed bytes, {len(raw)} seed bytes, {len(want)} fused runtime bytes")
    expected = const("CODE")
    assert len(seed) == const("SEED_SIZE") < 12218 and keccak(seed) == const("SEED_HASH")
    assert len(expected) == const("SIZE") <= 24576 and keccak(expected) == const("HASH")
    assert decode(const("PACKED")) == expected
    evm = pyrevm.EVM(spec_id="CANCUN")
    targets = ("0x" + "22"*20, "0x" + "33"*20)
    for inplace, target in enumerate(targets):
        evm.insert_account_info(target, pyrevm.AccountInfo(code=program(inplace)))

    def run(data, want):
        for target in targets:
            out = evm.message_call("0x"+"11"*20, target, bytes(data), gas=5_000_000, is_static=True)
            assert out == len(want).to_bytes(32, "big") + bytes(want) + b"\xff"*32

    run(seed, expected)
    print(f"OK: {len(const('SEED'))} packed bytes, {len(seed)} seed bytes, "
          f"{len(expected)} runtime bytes, 0x{keccak(expected).hex()}")
    verify_inverse(seed, expected, run)
    # Locate every large immediate by parsing PUSH instructions instead
    # of borrowing the six field offsets from the constructor.
    p = head
    positions = []
    while p < end:
        op = expected[p]
        p += 1
        if op == 0x72:
            positions.extend((p, p+16))
        if 0x60 <= op <= 0x7f:
            p += op-95
    assert len(positions) == 62*6 and p == end
    for value in (0x000000, 0xffffff, 0x555555, 0xaaaaaa):
        changed, want = bytearray(seed), bytearray(expected)
        for j, off in enumerate(positions):
            v = ((value + j) & 0xffffff).to_bytes(3, "big")
            record, limb = divmod(j, 12)
            offset = head + stride + record * 37
            offset += (16 * (limb % 2) + 3 * (limb // 2)) if limb < 10 else 31 + 3 * (limb-10)
            changed[offset:offset+3] = v
            want[off:off+3] = v
        run(changed, want)
    print("OK: 62 programs, 372 root fragments, four alternate tables and guard words")


if __name__ == "__main__":
    main()
