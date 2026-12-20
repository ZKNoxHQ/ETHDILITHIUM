#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Exercise the V16 signature staging Yul in dirty memory with a frame oracle."""
from random import Random

import pyrevm
from check_v10_words import CALLER, GEN, compile_yul

HOST = "0x" + "31"*20
KERNEL = "0x" + "33"*20


def word(value):
    return value.to_bytes(32, "big")


def test(level, k, rows, c, step, pad, hint, cap, masks=512):
    first = masks + 32*k
    ptr = first + 3080*rows
    end = first + cap
    sig_len = c + step*rows + hint - 32
    # Exercise the actual inlined decode and marker validation block.
    suffix = "" if level == 44 else str(level)
    source = (GEN.parents[1] / "src" / f"ZKNOX_dilithium{suffix}.sol").read_text()
    block = source.split(f"// BEGIN VERITY SIGNATURE{level}")[1].split(f"// END VERITY SIGNATURE{level}")[0]
    generated = (GEN / f"signature{level}.yul").read_text()
    assert "".join(block.split()) == "".join(generated.split())
    # Return the free pointer, challenge pointer and output arena on success.
    host = compile_yul(f"""
        {block}
        mstore(64, {masks})
        for {{ let p := 128 }} lt(p, {end+32}) {{ p := add(p,32) }} {{ mstore(p, not(0)) }}
        let r := decode({first}, {masks}, 19, {KERNEL})
        if or(iszero(eq(mload({masks-32}),not(0))),iszero(eq(mload({end}),not(0)))) {{ revert(0,0) }}
        if iszero(r) {{ mstore(0, mload(64)) return(0,32) }}
        mstore({masks-64}, mload(64))
        mstore({masks-32}, r)
        return({masks-64}, {ptr+32+c-masks+64})
    """)
    # Successful calls echo the frame and zero-fill the requested output.
    # The first live byte of each input selects failure modes for that row.
    kernel = compile_yul(f"""
        let prefix := {pad}
        let size := 3080
        if eq(calldatasize(), {hint}) {{ prefix := 32 size := {k*32} }}
        switch byte(0, calldataload(prefix))
        case 1 {{ mstore(0, 1) return(0,32) }}
        case 2 {{ mstore(0, 1) revert(0,32) }}
        case 3 {{ mstore(0, 2) return(0,32) }}
        case 4 {{ return(0,sub(size,1)) }}
        case 5 {{ return(0,add(size,1)) }}
        case 6 {{ revert(0,size) }}
        calldatacopy(0,0,calldatasize())
        return(0,size)
    """)
    vm = pyrevm.EVM(spec_id="CANCUN")
    vm.insert_account_info(HOST, pyrevm.AccountInfo(code=host))
    vm.insert_account_info(KERNEL, pyrevm.AccountInfo(code=kernel))

    def run(data):
        return vm.message_call(CALLER, HOST, bytes(19) + bytes(data), gas=5_000_000)

    rng = Random(level)
    starts = [c + i*step for i in range(rows+1)]
    for _ in range(128):
        data = bytearray(rng.randbytes(sig_len))
        for start in starts:
            data[start] = 0
        expected = word(end) + word(ptr) + data[-hint:].ljust(32*k, bytes(1))
        for start in starts[:-1]:
            expected += data[start-pad:start+step].ljust(3080, bytes(1))
        expected += word(c) + data[:c]
        assert run(data) == expected
    for start in starts:
        data[start] = 1
        assert run(data) == word(masks), start
        for mode in range(2, 7):
            data[start] = mode
            try:
                run(data)
            except RuntimeError as err:
                assert "914d75c0" in str(err).lower(), err
            else:
                raise AssertionError((level, start, mode))
        data[start] = 0
    print(f"ML-DSA-{level} masks at {masks} passed 128 staged signatures, {rows+1} marker exits and {5*(rows+1)} helper errors")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    test(44, 4, 4, 32, 576, 6, 116, 20704)
    test(65, 6, 5, 48, 640, 4, 93, 24832)
    test(87, 8, 7, 64, 640, 4, 115, 33088)
    # A 98-byte transcript places masks at 258+832 and the first response at 1346.
    test(87, 8, 7, 64, 640, 4, 115, 33088, masks=1090)
