# SPDX-License-Identifier: MIT
"""Test of the marked SHAKE256 helper (shake/gen_f1600_65.py, base 32).

python3 tail/check_shake.py   (from bench/key-specific)
Behind the dispatcher of the G2 runtimes: a marked input of every length
from 0 to 1,199 bytes, the block boundaries up to 31 blocks and the ML-DSA
sizes, against hashlib; and the raw permutation entry against the committed
helper fast/f1600_65.hex.
"""
import sys
from hashlib import shake_256
from pathlib import Path as P
from random import Random
import pyrevm

HERE = P(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from asm import Asm, H
from kernels import shake_marker, SHAKE


def image():
    code, rels, prefix, raw = shake_marker()
    a = Asm()
    a.raw(H('5f3560e01c')).raw(H('8063') + SHAKE.to_bytes(4, 'big') + H('14')).to('sk').op(0x57)
    a.op(0x50).raw(prefix).to('raw').op(0x56)
    a.label('sk')
    base = a.size()
    out = bytearray(code)
    for p in rels:
        out[p:p + 2] = (int.from_bytes(code[p:p + 2], 'big') + base).to_bytes(2, 'big')
    a.raw(out)
    return a.bytes(0, {'raw': base + raw})


def main():
    vm = pyrevm.EVM(spec_id='CANCUN')
    new, old, sender = '0x' + '11' * 20, '0x' + '22' * 20, '0x' + '33' * 20
    vm.insert_account_info(new, pyrevm.AccountInfo(code=image()))
    vm.insert_account_info(old, pyrevm.AccountInfo(code=bytes.fromhex((ROOT / 'fast/f1600_65.hex').read_text())))
    call = lambda to, data: bytes(vm.message_call(sender, to, data, gas=20_000_000, is_static=True))
    marker = SHAKE.to_bytes(4, 'big')
    rng = Random(0x7A14)
    sizes = list(range(1200)) + [136 * k + t for k in range(9, 32) for t in (-1, 0, 1)] + [48, 98, 832, 1088, 800, 768, 64, 32] * 64
    for i, n in enumerate(sizes):
        data = rng.randbytes(n)
        # The 28 bytes after the marker are not part of the input.
        got = call(new, marker + rng.randbytes(28) + data)
        assert got == shake_256(data).digest(136), (i, n)
    for i in range(256):
        state = b''.join(rng.getrandbits(64).to_bytes(32, 'big') for _ in range(25))
        assert call(new, state) == call(old, state) and len(call(new, state)) == 800, i
    print(len(sizes), 'marked SHAKE256 inputs equal hashlib; 256 raw permutations equal fast/f1600_65.hex')


if __name__ == '__main__':
    main()
