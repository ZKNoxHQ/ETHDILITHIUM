# SPDX-License-Identifier: MIT
"""Compile the two stored-key paths from V23 and the DF generators."""

import json, re, sys
from pathlib import Path as P
from eth_utils import keccak

sys.path.insert(0, "kronecker")
from generate import EVM, Q, TW
from precompose import factors, scales, B
from pack_kernel import pack_creation
from gen_forward65 import build, opposite, scaled_key, M
import gen_fused65 as fused
from importlib.util import spec_from_file_location, module_from_spec

spec = spec_from_file_location("v23hint", "levels/hint4487.py")
h = module_from_spec(spec)
spec.loader.exec_module(h)
fused.hint_code4487 = h.hint_code
dst = P("levels/generated")


def read(name):
    return bytes.fromhex(P("verity/generated/" + name + ".hex").read_text())


def terminal(width):
    # 44 absorbs 11 bits into PUSH29. 87 shifts its inputs by 60 to fit PUSH22.
    e = EVM()
    for n in reversed(range(64)):
        base = e.h
        for j in range(width):
            e.load(2048 * j + 32 * n)
        e.reg("q", Q)
        b, c = TW[16 + n] & M, (TW[16 + n] >> 32) & M
        for i, k in enumerate([b, opposite(b), c, opposite(c)]):
            root = e.h
            e.push(scaled_key(k, n))
            for j in range(width):
                e.dup("q")
                e.dup(e.h - base - j)
                e.dup(e.h - root)
                e.op(2, 6)
                if width == 4 or j < width - 1:
                    e.push(49 * (width - 1 - j) + (60 if width == 4 else 0))
                    e.op(0x1B)
                if j:
                    e.op(0x17)
            e.store(32 * (4 * n + i))
        assert e.h == base + width + 5 and e.h + 8 < 1024
    e.push(8192)
    e.push(0)
    e.op(0xF3)
    return bytes(e.code)


def program(width):
    e = EVM()
    patches = []
    # All cross terms below the target fit in 49 bits even across both groups.
    groups = 1 if width == 5 else 2
    assert width * groups * (Q - 1) ** 2 < Q * 2**26 < 2**49
    assert 4 * (Q << 26) * Q < B
    e.reg("q", Q)
    e.reg("bias", (Q << 26) * (1 + B))

    def dot(i):
        for j in range(groups):
            patches.append((len(e.code) + 1, i, j))
            e.push(0, 29 if width == 5 else 22)
            e.load(32 * i + 8192 * j)
            e.op(2)
            if j:
                e.op(1)
        e.push(207)
        e.op(0x1C)

    for n in reversed(range(64)):
        e.dup("q")
        for odd in (1, 0):
            dot(4 * n + odd + 2)
            e.push(128)
            e.op(0x1B)
            dot(4 * n + odd)
            e.op(1)
        e.dup("q")
        e.dup(3)
        e.dup(3)
        e.op(1)
        _, k = factors(n)
        for i in [0, 2, 1, 3]:
            if i == 1:
                e.dup("bias")
                e.op(1, 3)
            if i < 2:
                e.dup("q")
                e.dup(2)
            if i != 1:
                e.push(k[i])
                e.op(2)
            e.op(6)
            e.store(32 * n + 24 - 8 * (2 * (i % 2) + i // 2))
        assert e.h == 2
    e.push(2072)
    e.push(0)
    e.op(0xF3)
    return bytes(e.code), patches


def inverse(level):
    m = read("matrix" + level)
    tag = b"\x7b" + (16 * Q * sum(1 << (64 * i) for i in range(4))).to_bytes(28, "big")
    tail = bytearray(m[m.index(tag, 14000) :])
    i = 0
    loads = []
    hints = 0
    while i < len(tail):
        op = tail[i]
        if op == 81 and len(loads) < 64:
            loads.append(prev)
            tail[i] = 53
        if op == 53:
            assert prev == {"44": 15400, "87": 24640}[level]
            tail[i - 2 : i] = (2072).to_bytes(2, "big")
            hints += 1
        n = op - 95 if 95 <= op <= 127 else 0
        prev = int.from_bytes(tail[i + 1 : i + 1 + n], "big")
        i += 1 + n
    assert sorted(loads) == list(range(24, 2072, 32)) and hints == 1
    return b"\x5f" * 7 + bytes(tail)


def combined(level):
    src = P("reference/src/ZKNOX_fused" + level + ".sol").read_text()
    ref = bytes.fromhex(re.search(r'_CODE\s*=\s*hex"([a-f0-9]+)"', src)[1])
    packed = read("packed" + level)
    assert fused.link(packed, bytes.fromhex(build(3, lifted=True)), level) == ref
    fw = fused.link(
        packed, bytes.fromhex(build(3, lifted=True, defer_roots=True)), level
    )
    # Intercept the non-response branch, leaving all other labels unchanged.
    assert fw[5] == 97 and fw[8] == 87
    new = fw[:6] + len(fw).to_bytes(2, "big") + fw[8:]
    return new + bytes.fromhex("5b366108381861") + fw[6:9] + inverse(level)


def images(level):
    width = 5 if level == "44" else 4
    code, patches = program(width)
    print(level, "row", len(code), "directory", 32 * (int(level[0]) + 1))
    (dst / f"row{level}.json").write_text(
        json.dumps(dict(code=code.hex(), patches=patches, scales=scales, width=width))
    )
    for name, b in [("engine", combined(level)), ("pack", terminal(width))]:
        print(level, name, len(b), len(pack_creation(b)))
        assert len(b) <= 24576
        (dst / f"{name}{level}.hex").write_text(b.hex())
    return len(code)


def host(level, offset):
    k, L, stride = (4, 4, 192) if level == "44" else (8, 7, 128)
    old = "ZKNOX_dilithium" + ("87" if k == 8 else "")
    v = P("reference/src/" + old + ".sol").read_text()

    def section(a, b):
        return v[v.index(a) : v.index(b, v.index(a) + len(a))]

    header = section("contract " + old + " is", "        // Each kernel is constructed")
    header = header.replace(old, "DFX" + level)
    header = re.sub(
        r"        // Check the generated sizes.*?bytes32 runtimeHash",
        "        bytes32 runtimeHash",
        header,
        flags=re.S,
    )
    header = header.replace("matrix" + level, "terminal")
    header = header.replace(
        "runtimeHash != V20_CODEHASH" + level,
        "runtimeHash != V20_CODEHASH"
        + level
        + " && runtimeHash != 0x"
        + keccak(bytes.fromhex(P("fast/f1600_65.hex").read_text())).hex(),
    )
    init = ""
    for name, var in [("engine", "forward" + level), ("pack", "terminal")]:
        code = bytes.fromhex((dst / f"{name}{level}.hex").read_text())
        digest = keccak(code).hex()
        init += f"        if ({len(code)} > 24576) revert BadLength();\n"
        init += f'        {var} = _createKernel65(_inflate65(hex"{pack_creation(code).hex()}", {len(code)}, 0x{digest}), 0x{digest});\n'
    verify = section(
        "    function verify(bytes calldata pk, bytes calldata m,",
        "    function _parseSignature",
    )
    verify = verify[: verify.rindex("    /**")]
    verify = re.sub(r"    /\*\*.*?\*/\n", "", verify, flags=re.S)
    verify = verify.replace(
        "_verifyTranscript(pk, transcript, signature, true)",
        "_verifyTranscript(transcript, signature)",
    )
    validate = section("    function _validate", "        if (pk.length != KEY_BYTES")
    body = section(
        "    function _verifyTranscript", "        // The helper interprets 800"
    )
    body = re.sub(
        "bytes calldata pk, bytes memory transcript, bytes calldata signature, bool keyChecked",
        "bytes memory transcript, bytes calldata signature",
        body,
    )
    body = body[
        : body.index(
            "        // Frames.standardArena87"
            if k == 8
            else "        _matrixRowsAt44("
        )
    ]
    if k == 8:
        body = (
            body[: body.index("                switch first")]
            + body[
                body.index("                default {")
                + len("                default ") :
            ]
        )
    # Allocate contiguous partial transforms. Keep the signature copy above them.
    # Move the signature copy as a unit so the challenge follows its length word.
    body = re.sub(
        r"add\(first, (\d+)\)",
        lambda m: (
            f"add(first, {int(m[1])-1032*L})"
            if 3080 * L < int(m[1]) < 3080 * L + 5000
            else m[0]
        ),
        body,
    )
    body = re.sub(
        r"\b(3080|6160|9240|12320|15400|18480|21560)\b",
        lambda m: str(int(m[1]) // 3080 * 2048),
        body,
    )
    body = body.replace("BEGIN VERITY SIGNATURE", "Adapted from V23 SIGNATURE").replace(
        "END VERITY SIGNATURE", "End of adapted SIGNATURE"
    )
    end = section("        // The helper interprets 800", "    /**")
    groups = 1 if k == 4 else 2
    # Reserve scratch for the returned quartet frame, then packed inputs and directory.
    base = 2112
    table = base + groups * 8192
    assert table + 32 * (k + 1) < (20704 if k == 4 else 33088)
    # Group 1 must be consumed first because the first output overlaps its input.
    calls = ""
    for g in reversed(range(groups)):
        calls += f"""            if iszero(staticcall(gas(), packer, add(zs, {8192*g}), {10240 if k==4 else 8192}, add(zs, {base+8192*g}), 8192)) {{ fail() }}
            if xor(returndatasize(), 8192) {{ fail() }}
"""
    return f"""// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// Generated by levels/build.py from the V23 verifier.
pragma solidity ^0.8.25;
import {{_createKernel65, _inflate65}} from "./ZKNOX_dilithium65.sol";
import {{BadLength, BadPubKeyBlob}} from "./ZKNOX_dilithium_core_packed.sol";
import {{HelperCallFailed}} from "./ZKNOX_shake_fast.sol";
import {{_prepareChallenge{level}}} from "./ZKNOX_draw4487.sol";
import {{_shake256Prefix64Compact}} from "./ZKNOX_shake_compact.sol";
import {{ISigVerifier}} from "InterfaceVerifier/IVerifier.sol";

/// @notice Experimental ML-DSA-{level}. Slot zero must bind the trusted row directory.
{header}{init}    }}

    /// @dev Registration is external. Both verify overloads expect empty pk.
    function setKey(bytes calldata pubkey) external pure returns (bytes memory pk) {{
        revert BadKeyLength();
    }}

{verify}
{validate}        if (pk.length != 0) revert BadPubKeyBlob();
    }}

{body}
        address packer = terminal;
        assembly ("memory-safe") {{
            function fail() {{ mstore(0, 0x914d75c0) revert(28, 4) }}
{calls}            let row := sload(0)
            if iszero(eq(extcodesize(row),{offset+32*(k+1)})) {{ fail() }}
            let directory := add(zs,{table})
            extcodecopy(row, directory, {offset}, {32*(k+1)})
            mcopy(add(transcript,32), add(directory,{32*(k-1)}), 64)
            for {{ let i := 0 }} lt(i,{k}) {{ i := add(i,1) }} {{
                mstore(add(zs,2072), mload(add(masks,mul(32,i))))
                if iszero(staticcall(gas(),row,add(zs,{base}),{8192*groups},zs,2072)) {{ fail() }}
                if xor(returndatasize(),2072) {{ fail() }}
                if iszero(staticcall(gas(),fw,zs,2104,add(add(preimage,64),mul(i,{stride})),{stride})) {{ fail() }}
                if xor(returndatasize(),{stride}) {{ fail() }}
                row := mload(add(directory,mul(i,32)))
            }}
        }}
{end}}}
"""


if __name__ == "__main__":
    for l in ["44", "87"]:
        offset = images(l)
        assert offset + 32 * (int(l[0]) + 1) <= 24576
        P(f"levels/DFX{l}.sol").write_text(
            host(l, offset).replace('from "./ZKNOX_', 'from "../reference/src/ZKNOX_')
        )
