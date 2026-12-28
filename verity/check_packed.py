#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the packed response decoder and both entry paths of the fused NTT."""
from pathlib import Path
from random import Random
from subprocess import check_output
from tempfile import TemporaryDirectory
import re
import pyrevm
import sys

HERE = Path(__file__).resolve().parent
GEN = HERE / "generated"
SRC = HERE.parent / "src"
LEVEL = int(sys.argv[1]) if __name__ == "__main__" and len(sys.argv) > 1 else 65
BITS, PREFIX, LO, TAU = {44: (18, 6, 79, 39), 65: (20, 4, 197, 49), 87: (20, 4, 121, 60)}[LEVEL]
NAME = "packed" if LEVEL == 65 else f"packed{LEVEL}"
UNIT = 1 << BITS
HI = UNIT - LO
Q = 8380417
INVALID = (1).to_bytes(32, "big")


def lanes(coefficients):
    # Each word places the first coefficient in its least significant lane.
    return b"".join(coefficients[i ^ 3].to_bytes(8, "big") for i in range(256))


def reference(data, *, lifted=False):
    assert len(data) == PREFIX + 32*BITS
    row = int.from_bytes(data[PREFIX:], "little")
    fields = [(row >> (BITS * i)) & (UNIT - 1) for i in range(256)]
    if not all(LO <= f <= HI for f in fields):
        return INVALID
    coeffs = [Q + (UNIT // 2) - f for f in fields]
    if lifted:
        for i in range(96):
            coeffs[i] += Q * (7 if i < 32 else 2048)
        raw = bytearray(lanes(coeffs))
        bias = sum(1 << (64*i + 33) for i in range(4))
        correction = bias * pow(0x92E0BB0900CA2087, -1, 1 << 256)
        for pos in range(1024, 1088, 32):
            v = int.from_bytes(raw[pos:pos+32], "big")
            raw[pos:pos+32] = ((v + correction) % (1 << 256)).to_bytes(32, "big")
        return bytes(raw)
    return lanes(coeffs)


def check_store_offsets(code):
    """Check that MSIZE equals the next Yul destination in the linked decoder."""
    # The only operations accessing memory are these 64 aligned stores.
    # The dispatcher uses only CALLDATASIZE, pushes, XOR and JUMPI.
    i, stores = 0, 0
    previous = b""
    while i < len(code):
        op = code[i]
        end = i + 1 + (op - 0x5F if 0x60 <= op <= 0x7F else 0)
        if op == 0x52:
            assert previous == (b"\x59" if stores else b"\x60\x20"), i
            stores += 1
        else:
            assert (0x5F <= op <= 0x9F or
                    op in (1, 2, 3, 9, 0x16, 0x17, 0x18, 0x1C, 0x35, 0x50, 0x59)), (i, op)
        previous = code[i:end]
        i = end
    assert i == len(code) and stores == 64


def decoder_programs():
    code = bytes.fromhex((GEN / f"{NAME}.hex").read_text())
    check_store_offsets(code)
    # Consume the norm flag left on the stack. A valid row returns 2048
    # bytes. A nonzero flag jumps over that return and yields uint256(1).
    valid = bytes.fromhex("6108006020f3")
    invalid = bytes.fromhex("5b60015f5260205ff3")
    dest = len(code) + 4 + len(valid)
    suffix = b"\x61" + dest.to_bytes(2, "big") + b"\x57" + valid + invalid
    with TemporaryDirectory() as work:
        source = Path(work) / "packed.yul"
        source.write_text("{\n" + (GEN / f"{NAME}.yul").read_text() + "}\n")
        # Compile without optimization. solc 0.8.30 hoists window temporaries
        # across blocks with --optimize and exceeds the EVM stack limit.
        result = check_output(["solc", "--strict-assembly", "--evm-version",
                               "osaka", "--bin", str(source)], text=True)
    return code + suffix, bytes.fromhex(result.split("Binary representation:")[-1].strip())


def embedded(filename, name):
    source = (SRC / filename).read_text()
    return bytes.fromhex(re.search(rf'\b{name}\s*=\s*hex"([0-9a-f]+)"', source)[1])


def cases(rng):
    # The neighbours sit on opposite norm boundaries even at window edges.
    base = [LO, HI] * 128
    for i in range(256):
        for f in (0, LO - 1, LO, HI, HI + 1, UNIT - 1):
            fields = base.copy()
            fields[i] = f
            yield fields
    for _ in range(1024):
        fields = [rng.randint(LO, HI) for _ in range(256)]
        yield fields
        # Mix norm failures in multiple lanes, including neighbouring fields.
        for i in rng.sample(range(256), rng.randint(1, 16)):
            fields[i] = rng.choice((rng.randrange(LO), rng.randrange(HI + 1, UNIT)))
        yield fields


def unpack(compact):
    assert len(compact) == 3080
    return b"".join(bytes(8) + compact[i+8:i+32] for i in range(0, 3072, 24))


def main():
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    print(f"ML-DSA-{LEVEL} {BITS}-bit response, accepted range [{LO}, {HI}]")
    vm = pyrevm.EVM(spec_id="CANCUN")

    def install(tag, code):
        addr = "0x" + tag * 20
        vm.insert_account_info(addr, pyrevm.AccountInfo(code=code))
        return lambda data: vm.message_call("0x" + "39"*20, addr, data, gas=2_000_000)

    decoder, yul = decoder_programs()
    direct = install("31", decoder)
    compiled = install("32", yul)
    fused_code = embedded(f"ZKNOX_fused{LEVEL}.sol", f"FUSED{LEVEL}_CODE")
    prefix = bytes.fromhex((GEN / f"{NAME}.hex").read_text())
    assert fused_code[:6] == b"\x36\x61" + (PREFIX + 32*BITS).to_bytes(2, "big") + b"\x18\x61"
    assert fused_code[8:9+len(prefix)] == b"\x57" + prefix
    fused = install("33", fused_code)
    original = install("34", embedded("ZKNOX_forward65.sol", "FORWARD65_BOUNDED_CODE"))

    rng = Random(650644)
    valid = 0
    for k, fields in enumerate(cases(rng), 1):
        packed = sum(f << (BITS*i) for i, f in enumerate(fields))
        data = rng.randbytes(PREFIX) + packed.to_bytes(32*BITS, "little")
        want = reference(data, lifted=True)
        assert direct(data) == want, ("packed.hex", k)
        assert compiled(data) == want, ("packed.yul", k)
        if want == INVALID:
            assert fused(data) == INVALID, ("fused norm", k)
        else:
            valid += 1
            raw = reference(data)
            transformed = original(raw)
            assert len(transformed) == 4096
            assert unpack(fused(data)) == transformed, ("fused response", k)
            assert unpack(fused(raw)) == transformed, ("raw response", k)
    for i in range(256):
        challenge = [0] * 256
        for j in rng.sample(range(256), TAU):
            challenge[j] = rng.choice((1, Q - 1))
        raw = lanes(challenge)
        expected = original(raw)
        assert len(expected) == 4096 and unpack(fused(raw)) == expected, ("raw challenge", i)
    # The arithmetic schedule is valid on the full [0,2q) interval.
    # Exercise the largest differences independently of the decoder.
    # Stride 32 joins the eight input words of one first-pass column.
    for pattern in range(256):
        row = [(2*Q-1) * ((pattern >> (i//32)) & 1) for i in range(256)]
        raw = lanes(row)
        assert unpack(fused(raw)) == original(raw), ("raw endpoints", pattern)
        raw = lanes([rng.randrange(2*Q) for _ in range(256)])
        assert unpack(fused(raw)) == original(raw), ("raw interval", pattern)
    print("OK: 256 endpoint patterns and 256 random raw rows with all coefficients below 2q")
    print(f"OK: {k} packed rows ({valid} valid, {k-valid} invalid), all 256 positions and dirty prefixes")
    print(f"OK: {valid} packed and raw forward responses plus 256 raw challenges match FORWARD65_BOUNDED_CODE")


if __name__ == "__main__":
    main()
