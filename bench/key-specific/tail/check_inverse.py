# SPDX-License-Identifier: MIT
"""Differential test of the inline inverse against the committed inverse.

python3 tail/check_inverse.py [COUNT]   (from bench/key-specific)
Random canonical row outputs and hint masks, plus the all-zero and all-(q-1)
rows. The inline kernel runs behind a wrapper that copies the 2104 input
bytes to memory, calls it as the host does and returns the w1 bytes.
"""
import sys
from pathlib import Path as P
from random import Random
import pyrevm

sys.path.insert(0, str(P(__file__).resolve().parent))
from kernels import committed_inverse, inverse_inline, return_in_memory, RETURN_SLOT, W1

Q = 8380417


def runner(code):
    vm = pyrevm.EVM(spec_id='CANCUN')
    target, sender = '0x' + '11' * 20, '0x' + '22' * 20
    vm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    return lambda data: bytes(vm.message_call(sender, target, data, gas=5_000_000, is_static=True))


def wrapper(level):
    inv = inverse_inline(level)
    # CALLDATACOPY(0, 0, 2104); [store] return address; kernel; JUMPDEST; RETURN(0, w1)
    head = bytes.fromhex('6108385f5f37')
    w1 = W1[level]
    tail = bytes([0x5B, 0x60, w1, 0x5F, 0xF3])
    if return_in_memory(level):
        pre = len(head) + 3 + 3 + 1
        ret = pre + len(inv)
        link = b'\x61' + ret.to_bytes(2, 'big') + b'\x61' + RETURN_SLOT.to_bytes(2, 'big') + b'\x52'
    else:
        pre = len(head) + 3
        ret = pre + len(inv)
        link = b'\x61' + ret.to_bytes(2, 'big')
    code = head + link + inv + tail
    assert code[ret] == 0x5B
    return code


def row(rng, kind):
    lanes = [0] * 256 if kind == 0 else [Q - 1] * 256 if kind == 1 else [rng.randrange(Q) for _ in range(256)]
    out = bytearray(2072)
    for w in range(64):
        word = sum(lanes[4 * w + i] << (64 * i) for i in range(4))
        out[24 + 32 * w:56 + 32 * w] = word.to_bytes(32, 'big')
    return bytes(out)


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 256
    rng = Random(0x7A11)
    for level in (65, 44, 87):
        ref, new = runner(committed_inverse(level)), runner(wrapper(level))
        for case in range(count):
            mask = 0 if case % 5 == 0 else rng.getrandbits(256) if case % 5 < 3 else rng.getrandbits(256) & rng.getrandbits(256) & rng.getrandbits(256)
            data = row(rng, case if case < 2 else 2) + mask.to_bytes(32, 'big')
            a, b = ref(data), new(data)
            assert len(a) == W1[level] and a == b, (level, case)
        print(f'ML-DSA-{level}: {count} rows, inline inverse identical to the committed inverse')


if __name__ == '__main__':
    main()
