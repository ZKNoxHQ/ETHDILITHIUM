# SPDX-License-Identifier: MIT
"""ML-DSA-44 and ML-DSA-87: fewer accounts per verification.

python3 glam/levels.py   (from bench/key-specific, after levels/build.py)

DFX{44,87}X (Osaka, 24,576-byte code): the host of levels/DFX{44,87}.sol with
the engine (responses, hints, challenge, inverse) linked into the runtime, as
DFX65 already does for its forward kernel.

DFX{44,87}G (EIP-7954, 65,536-byte code): the engine, the terminal and the
SHAKE256 helper are all in the implementation. The rows are packed: four in
one contract for 44, two per contract for 87. A 16-byte prologue jumps to the
row named by the byte that follows the row input.

Kernel mode requires ADDRESS == SELF and a route marker (see common.py and
glam/README.md): every engine call carries 0xface6501, SHAKE256 inputs go
through the 0xface6503 trampoline, and only the terminal input and raw
permutation states are routed on three leading zero bytes. ABI selectors
always reach the Solidity dispatcher.

PUSH2 jump targets of the engine and the helper are relocated to their final
offsets; the terminal is straight-line code.
"""
from pathlib import Path as P
import os, re, sys

HERE = P(__file__).resolve().parent
ROOT = HERE.parent
os.chdir(ROOT)
sys.path.insert(0, str(HERE))
from common import ir_object, immutable_id, ops, shake, straight, link_safe, size_switch, trampoline, H

# Calldata sizes per level: engine entries, terminal input, row input,
# row size, rows per contract.
LEVELS = {
    44: dict(engine=(582, 2104, 116, 128, 2048), term=10240, row_in=8192, row=16311, per=4, k=4, w1=192),
    87: dict(engine=(644, 2104, 115, 128, 2048), term=8192, row_in=16384, row=21943, per=2, k=8, w1=128),
}


def prologue(level):
    c = LEVELS[level]
    stride, base = c['row'] + 1, 16
    # PUSH2 row_in CALLDATALOAD PUSH1 248 SHR PUSH2 stride MUL PUSH2 base ADD JUMP
    code = '61%04x3560f81c61%04x0261%04x0156' % (c['row_in'], stride, base)
    assert len(code) == 2 * base
    return code, stride, base


def engine_with_word(level):
    """The 44/87 engine with the challenge entry of fast/build.py: a 32-byte
    dispatch word precedes the 128 draw bytes (size 160) or the raw 2048-byte
    challenge. Rewrites the size test, the raw CALLDATACOPY source and the four
    draw loads, then remaps every PUSH2 jump target."""
    b = bytearray.fromhex(P(f'levels/generated/engine{level}.hex').read_text())
    start = b.index(bytes.fromhex('3660801461'))
    assert b[start + 8:start + 14].hex() == '6108005f6020'
    draw = bytes.fromhex(P(f'verity/generated/draw{level}.hex').read_text())
    lift = bytes.fromhex(P('verity/generated/challengeLift.hex').read_text())
    end = b.index(draw) + len(draw) + 1 + len(lift)
    assert b[end - len(lift):end] == lift
    b[start + 2] = 160
    out = bytearray(); fix = []; positions = {}; loads = 0
    code = list(ops(bytes(b)))
    dest = {i for i, o, v in code if o == 0x5B}
    for k, (i, op, v) in enumerate(code):
        positions[i] = len(out)
        if op == 0x61 and v in dest:
            fix.append((len(out) + 1, v))
        if i == start + 11:
            assert op == 0x5F
            out.extend(bytes.fromhex('6020')); continue
        if start < i < end and op in (0x5F, 0x60) and code[k + 1][1] == 0x35:
            out.extend((0x60, v + 32)); loads += 1; continue
        out.extend(b[i:i + 1 + (op - 0x5F if 0x5F <= op <= 0x7F else 0)])
    assert loads == 4, loads
    positions[len(b)] = len(out)
    for p_, v in fix:
        out[p_:p_ + 2] = positions[v].to_bytes(2, 'big')
    return bytes(out), [p_ for p_, v in fix]


def sizes(level):
    c = LEVELS[level]
    _, stride, base = prologue(level)
    rows_end = base + c['per'] * stride
    contracts = c['k'] // c['per']
    directory = 32 * (contracts - 1) + 64
    return rows_end, directory, contracts


def host_x(level):
    src = P(f'levels/DFX{level}.sol').read_text()
    src = re.sub(rf'forward{level} = _createKernel65\(.*?\);', f'forward{level} = address(this);', src, flags=re.S)
    assert f'forward{level} = address(this);' in src
    src = src.replace(f'contract DFX{level} ', f'contract DFX{level}X ')
    src = markers(level, src, shake=False)
    return '// Build with glam/levels.py only. The final Yul links the engine kernel.\n' + src


def host_g(level):
    c = LEVELS[level]
    src = P(f'levels/DFX{level}.sol').read_text()
    src = src.replace(f'contract DFX{level} ', f'contract DFX{level}G ')
    a = src.index('    constructor(address helper) {')
    b = src.index('    /// @dev Registration is external.')
    src = src[:a] + f'''    constructor() {{
        f1600Helper = address(this);
        terminal = address(this);
        forward{level} = address(this);
    }}

''' + src[b:]
    src = re.sub(rf'    bytes32 private immutable selectedHash{level};\n', '', src)
    a = src.index('    function _validate(bytes calldata pk) private view {')
    b = src.index('    function _verifyTranscript(')
    src = src[:a] + '''    function _validate(bytes calldata pk) private pure {
        if (pk.length != 0) revert BadPubKeyBlob();
    }

''' + src[b:]
    rows_end, directory, contracts = sizes(level)
    total = rows_end + directory
    a = src.index('            let row := sload(0)')
    b = src.index('        // The helper interprets 800 input bytes as a raw permutation.')
    idx = f'add(zs,{2112 + c["row_in"]})'
    if contracts == 1:
        rows = f'''            let root := sload(0)
            if iszero(eq(extcodesize(root),{total})) {{ fail() }}
            extcodecopy(root, add(transcript,32), {rows_end}, 64)
            mstore({idx}, 0)
            for {{ let i := 0 }} lt(i,{c["k"]}) {{ i := add(i,1) }} {{
                mstore(add(zs,2072), mload(add(masks,mul(32,i))))
                mstore8({idx}, i)
                if iszero(staticcall(gas(),root,add(zs,2112),{c["row_in"] + 32},zs,2072)) {{ fail() }}
                if xor(returndatasize(),2072) {{ fail() }}
                if iszero(staticcall(gas(),fw,zs,2104,add(add(preimage,64),mul(i,{c["w1"]})),{c["w1"]})) {{ fail() }}
                if xor(returndatasize(),{c["w1"]}) {{ fail() }}
            }}
        }}
'''
    else:
        dirp = f'add(zs,{2112 + c["row_in"] + 32})'
        rows = f'''            let row := sload(0)
            if iszero(eq(extcodesize(row),{total})) {{ fail() }}
            let directory := {dirp}
            extcodecopy(row, directory, {rows_end}, {directory})
            mcopy(add(transcript,32), add(directory,{directory - 64}), 64)
            mstore({idx}, 0)
            for {{ let i := 0 }} lt(i,{c["k"]}) {{ i := add(i,1) }} {{
                mstore(add(zs,2072), mload(add(masks,mul(32,i))))
                mstore8({idx}, mod(i,{c["per"]}))
                if iszero(staticcall(gas(),row,add(zs,2112),{c["row_in"] + 32},zs,2072)) {{ fail() }}
                if xor(returndatasize(),2072) {{ fail() }}
                if iszero(staticcall(gas(),fw,zs,2104,add(add(preimage,64),mul(i,{c["w1"]})),{c["w1"]})) {{ fail() }}
                if xor(returndatasize(),{c["w1"]}) {{ fail() }}
                if eq(mod(i,{c["per"]}),{c["per"] - 1}) {{ row := mload(add(directory,mul(div(i,{c["per"]}),32))) }}
            }}
        }}
'''
    src = src[:a] + rows + src[b:]
    src = markers(level, src)
    return '// Build with glam/levels.py only. The final Yul links the engine, terminal and SHAKE256 helper.\n' + src


# Input layout of the 44/87 decoders: c_tilde offset and length in the arena,
# first response input, response stride, hint frame length.
DECODE = {44: dict(ct=8224, ctlen=32, z0=8250, zstep=576, hint=116),
          87: dict(ct=14368, ctlen=64, z0=14428, zstep=640, hint=115)}


def markers(level, src, shake=True):
    """Engine calls carry 0xface6501 in a prefix the engine ignores (responses,
    hints, inverse) or in a dispatch word (challenge). With shake, SHAKE256
    calls go through the trampoline (0xface6503 word)."""
    d, c = DECODE[level], LEVELS[level]
    old = f'                    let success := staticcall(gas(), kernel, p, {d["hint"]}, p,'
    assert src.count(old) == 1
    src = src.replace(old, f'                    mstore(p, shl(224, 0xface6501))\n' + old)
    nz = {44: 4, 87: 7}[level]
    for i in range(nz):
        a = d['z0'] + d['zstep'] * i
        pat = f'let success := staticcall(gas(), kernel, add(first, {a}),'
        assert src.count(pat) == 1, (level, i, a)
        src = src.replace(pat, f'mstore(add(first, {a - 28}), 0xface6501)\n                    ' + pat)
    # Restore c_tilde, which the first marker overwrites, before it is used.
    old = f'                    mstore(add(first, {d["ct"] - 32}), {d["ctlen"]})' if level == 87 else f'                mstore(add(first, {d["ct"] - 32}), {d["ctlen"]})'
    assert src.count(old) == 1, old
    src = src.replace(old, old.replace(f'mstore(add(first, {d["ct"] - 32}), {d["ctlen"]})', f'calldatacopy(add(first, {d["ct"]}), src, {d["ctlen"]})\n' + ' ' * (20 if level == 87 else 16) + f'mstore(add(first, {d["ct"] - 32}), {d["ctlen"]})'))
    old = '            ok := staticcall(gas(), fw, add(slot, 2048), size, slot, 2048)'
    assert src.count(old) == 1
    # The challenge entry of engine_with_word takes a dispatch word first.
    src = src.replace(old, '            mstore(add(slot, 2016), shl(224, 0xface6501))\n'
                           '            ok := staticcall(gas(), fw, add(slot, 2016), add(size, 32), slot, 2048)')
    # The inverse ignores the 24 zero bytes in front of the row output.
    old = 'if iszero(staticcall(gas(),fw,zs,2104,'
    assert src.count(old) == 1
    src = src.replace(old, 'mstore(zs, or(shl(224, 0xface6501), and(mload(zs), 0xffffffffffffffff)))\n                ' + old)
    if not shake:
        return src
    old = '                ok := staticcall(gas(), helper, add(transcript, 32), mload(transcript), preimage, 64)'
    assert src.count(old) == 1
    src = src.replace(old, '''                let n := mload(transcript)
                mstore(transcript, shl(224, 0xface6503))
                ok := staticcall(gas(), helper, transcript, add(n, 32), preimage, 64)
                mstore(transcript, n)''')
    w1, out = (832, 32) if level == 44 else (1088, 64)
    old = f'            ok := staticcall(gas(), helper, preimage, {w1}, 0, {out})'
    assert src.count(old) == 1
    src = src.replace(old, f'''            mstore(sub(preimage, 32), shl(224, 0xface6503))
            ok := staticcall(gas(), helper, sub(preimage, 32), {w1 + 32}, 0, {out})''')
    old = f'import {{_prepareChallenge{level}}} from "../reference/src/ZKNOX_draw4487.sol";'
    assert old in src
    src = src.replace(old, f'import {{_prepareChallenge{level}G as _prepareChallenge{level}}} from "./Draw4487G.sol";')
    src = src.replace('import {_createKernel65, _inflate65} from "../reference/src/ZKNOX_dilithium65.sol";\n', '')
    return src


def build_x(level):
    name = f'DFX{level}X'
    P(f'glam/{name}.sol').write_text(host_x(level))
    engine, erels = engine_with_word(level)
    ir = ir_object(f'glam/{name}.sol', name)
    fid = immutable_id(ir, f'forward{level} = address(this)')
    # Kernel mode: every engine call carries 0xface6501, every ABI selector
    # goes to Solidity.
    disp = [H('5f3560e01c63face650114'), ('push2', 'e'), H('57'), ('push2', 'end'), H('56')]
    bin2, rt2, final = link_safe(ir, fid, disp, [('e', engine, erels)], f'glam/{name}.yul', 'OSAKA', 24576, helper_first=True)
    P(f'artifacts/{name}.bin').write_text(bin2.hex())
    print(name, 'runtime', len(rt2), 'spare', 24576 - len(rt2))


def build_g(level):
    c = LEVELS[level]
    name = f'DFX{level}G'
    P(f'glam/{name}.sol').write_text(host_g(level))
    engine = bytes.fromhex(P(f'levels/generated/engine{level}.hex').read_text())
    pack = bytes.fromhex(P(f'levels/generated/pack{level}.hex').read_text())
    assert straight(pack)
    sk, sk_rels = shake()
    ir = ir_object(f'glam/{name}.sol', name)
    fid = immutable_id(ir, 'f1600Helper = address(this)')
    # Kernel mode (ADDRESS == SELF):
    #  - CALLER == ADDRESS (trampolined): a SHAKE256 input.
    #  - 0xface6501: engine (responses, hints, challenge word, inverse);
    #    0xface6503: trampoline.
    #  - three leading zero bytes: terminal (forward lanes below 2^40) or raw
    #    permutation (800).
    #  - anything else, every ABI selector included: Solidity.
    disp = ([H('333014'), ('push2', 's'), H('57'),
             H('5f3560e01c'),
             H('8063face650114'), ('push2', 'e'), H('57'),
             H('8063face650314'), ('push2', 'tramp'), H('57'),
             H('8061010011'), ('push2', 'zero'), H('57'),
             H('50'), ('push2', 'end'), H('56'),
             ('label', 'zero'), H('50')] + size_switch([(c['term'], 't'), (800, 's')], 'end')
            + trampoline())
    engine, erels = engine_with_word(level)
    bin2, rt2, where = link_safe(ir, fid, disp, [('s', sk, sk_rels), ('t', pack, []), ('e', engine, erels)],
                                 f'glam/{name}.yul', 'AMSTERDAM', 65536)
    P(f'artifacts/{name}.bin').write_text(bin2.hex())
    print(name, 'runtime', len(rt2), 'spare', 65536 - len(rt2), 'rows end, directory, contracts', sizes(level))


if __name__ == '__main__':
    for level in (44, 87):
        build_x(level)
        build_g(level)
