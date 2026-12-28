#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Cross-check challenge lifts and every header bit in the emitted Yul."""
from pathlib import Path
from random import Random
from subprocess import check_output
from tempfile import TemporaryDirectory

import pyrevm

GEN = Path(__file__).resolve().parent / "generated"
CALLER = "0x" + "39"*20


def compile_yul(body):
    with TemporaryDirectory() as work:
        source = Path(work) / "words.yul"
        source.write_text("{\n" + body + "\n}\n")
        result = check_output(["solc", "--strict-assembly", "--optimize", "--evm-version",
                               "osaka", "--bin", str(source)], text=True)
    return bytes.fromhex(result.split("Binary representation:")[-1].strip())


def install(code):
    vm = pyrevm.EVM(spec_id="CANCUN")
    target = "0x" + "31"*20
    vm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    return lambda data: vm.message_call(CALLER, target, data, gas=5_000_000)


def lift():
    rng = Random(2048)
    body = (GEN / "challengeLift.yul").read_text()
    yul = install(compile_yul("calldatacopy(32,0,2048)\n" + body + "\nreturn(32,2048)"))
    code = bytes.fromhex((GEN / "challengeLift.hex").read_text())
    linked = install(bytes.fromhex("6108005f602037") + code + bytes.fromhex("6108006020f3"))
    for data in [bytes(2048), b"\xff"*2048] + [rng.randbytes(2048) for _ in range(512)]:
        expected = bytearray(data)
        lanes = sum(1 << (64*i) for i in range(4))
        correction = (lanes << 33)*pow(0x92E0BB0900CA2087, -1, 1 << 256)
        for i in [*range(24), 32, 33]:
            delta = correction if i >= 32 else (7 if i < 8 else 2048)*8380417*lanes
            pos = slice(32*i, 32*(i+1))
            value = (int.from_bytes(data[pos], "big") + delta) % (1 << 256)
            expected[pos] = value.to_bytes(32, "big")
        assert yul(data) == linked(data) == bytes(expected)
    print("Challenge lift passed 514 comparisons of Yul, linked code and scalar reference")


def headers(level, count):
    body = (GEN / f"headers{level}.yul").read_text()
    assert body.count("key.offset") == 1
    # Model an unaligned key after an arbitrary ignored prefix.
    run = install(compile_yul("let ok := 0\n" + body.replace("key.offset", "13")
                              + "\nmstore(0,ok) return(0,32)"))
    data = bytearray(Random(level).randbytes(13 + count*1056 + 96))
    for i in range(count+1):
        p = 13 + 1056*i
        data[p:p+32] = (32 if i < count else 64).to_bytes(32, "big")
    assert run(bytes(data)) == (1).to_bytes(32, "big")
    for i in range(count+1):
        for bit in range(256):
            pos = 13 + 1056*i + bit//8
            data[pos] ^= 1 << (bit%8)
            assert run(bytes(data)) == bytes(32), (i, bit)
            data[pos] ^= 1 << (bit%8)
    # Equal corruptions in both groups must never cancel.
    data[13] ^= 1
    data[13 + 1056*(count//2)] ^= 1
    assert run(bytes(data)) == bytes(32)
    print(f"ML-DSA-{level} passed positive, {(count+1)*256} bit flips and paired corruption")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    lift()
    for params in [(44, 20), (65, 36), (87, 64)]:
        headers(*params)
