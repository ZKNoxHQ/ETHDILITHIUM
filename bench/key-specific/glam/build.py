# SPDX-License-Identifier: MIT
"""Link DFXG: host, forward, inverse, terminal and SHAKE256 in one runtime.

Run from bench/key-specific with the .venv of the replay. Writes
glam/DFXG.yul, artifacts/DFXG.bin (creation code, no constructor
argument) and prints the kernel offsets. The forward kernel and the
helper are relocated to their final runtime offsets. The inverse and
terminal kernels are straight-line code and are copied unchanged.
"""
from pathlib import Path as P
import os, re, sys
from eth_utils import keccak

HERE = P(__file__).resolve().parent
ROOT = HERE.parent
os.chdir(ROOT)
sys.path[:0] = [str(HERE), 'fusion']
from common import ops, shake, ir_object, immutable_id, straight, link_safe, size_switch, trampoline, H
import generate as fusion
# As in fast/build.py: the V25 hint parser of fast/ shadows pythonref/.
sys.path.insert(0, 'fast/pythonref/ntt_mont')
from gen_fused65 import build, link

MAX_CODE = 65536


def read(name):
    return bytes.fromhex(P('fast/' + name + '.hex').read_text())


def forward():
    # Same construction as fast/build.py: 32-byte private dispatch word for
    # the challenge, relocatable PUSH2 jump targets reported in `rels`.
    b = link(read('verity/generated/packed'), bytes.fromhex(build(3, lifted=True, defer_roots=True)))
    start = b.index(bytes.fromhex('3660801461'))
    assert b[start + 8:start + 14].hex() == '6108005f6020'
    b = bytearray(b); b[start + 2] = 160
    out = bytearray(); fix = []; positions = {}
    dest = {i for i, o, v in ops(b) if o == 91}
    for i, op, v in ops(b):
        positions[i] = len(out)
        if op == 97 and v in dest:
            fix.append((len(out) + 1, v))
        if i == start + 11:
            out.extend(bytes.fromhex('6020')); continue
        if start < i < start + 960 and op in (95, 96) and b[i + 1 + op - 95] == 53:
            out.extend((96, v + 32)); continue
        out.extend(b[i:i + 1 + (op - 95 if 95 <= op <= 127 else 0)])
    for p, v in fix:
        out[p:p + 2] = positions[v].to_bytes(2, 'big')
    return bytes(out), [p for p, v in fix]


def terminal():
    code, template, params = fusion._terminal(31)
    want = re.search(r'K_JOIN_HASH = (0x[0-9a-f]+)', P('src/DFConstants.sol').read_text())[1]
    assert '0x' + keccak(code).hex() == want
    assert straight(code)
    return code


fw, fw_rels = forward()
assert fw == read('forward'), 'forward differs from fast/forward.hex'
inv = read('inverse')
term = terminal()
sk, sk_rels = shake()
print('kernels', {'forward': len(fw), 'inverse': len(inv), 'terminal': len(term), 'shake': len(sk)})

ir = ir_object('glam/DFXG.sol', 'DFXG')
SELF = immutable_id(ir, 'f1600Helper = address(this)')


# Kernel mode is a direct call to the implementation (ADDRESS == SELF).
#  - CALLER == ADDRESS: a trampolined SHAKE256 input, unmarked.
#  - marker 0xface6502: inverse; 0xface6501: forward (responses, hints, challenge);
#    0xface6503: trampoline.
#  - three leading zero bytes: terminal (12,288 bytes; forward lanes stay below
#    2^40) or raw permutation (800 bytes; one 64-bit lane per word). No ABI
#    selector of this contract starts with a zero byte.
#  - anything else, including every ABI selector: the Solidity dispatcher.
DISP = ([H('333014'), ('push2', 'sk'), H('57'),  # raw SHAKE
         H('5f3560e01c'),
         H('8063face650214'), ('push2', 'inv'), H('57'),
         H('8063face650114'), ('push2', 'fw'), H('57'),
         H('8063face650314'), ('push2', 'tramp'), H('57'),
         H('8061010011'), ('push2', 'zero'), H('57'),  # w < 0x100: three zero bytes
         H('50'), ('push2', 'end'), H('56'),
         ('label', 'zero'), H('50')] + size_switch([(12288, 'term'), (800, 'sk')], 'end') + trampoline())
bin2, rt2, where = link_safe(ir, SELF, DISP, [('sk', sk, sk_rels), ('term', term, []), ('inv', inv, []), ('fw', fw, fw_rels)],
                             'glam/DFXG.yul', 'AMSTERDAM', MAX_CODE)
print('runtime', len(rt2), 'spare', MAX_CODE - len(rt2), where)
P('artifacts/DFXG.bin').write_text(bin2.hex())
