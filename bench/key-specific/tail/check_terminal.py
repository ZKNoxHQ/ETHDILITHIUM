# SPDX-License-Identifier: MIT
"""Differential test of the relocated terminals against the committed terminal.

python3 tail/check_terminal.py [COUNT]   (from bench/key-specific)

Random forward outputs, lanes below 2^40 (all zero and all 2^40 - 1 first).

  G65, G44   the in-place kernel behind a wrapper that copies the forward
             outputs to ZS on a background of random bytes, runs it and
             returns the row input;
  X65        the called kernel that the constructor of DFX65X2 builds.

Every Z word must be where the row programs read it (layout.z_offset). For
65, every pair word (layout.challenge_offset) must hold residue 4n + odd in
its low 23 bits and residue 4n + odd + 2 at bit 136, and nothing else below
bit 232: the row keeps bits 0 to 45 and 183 to 228 of its product with the
t1 pair constant, whose lanes are at 0 and 47.
"""
import sys, importlib.util
from pathlib import Path as P
from random import Random
import pyrevm

HERE = P(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from kernels import terminal_inline, join65x
from layout import layout, z_offset, challenge_offset, PAIR


def committed(level):
    if level == 65:
        spec = importlib.util.spec_from_file_location('fusion_generate', ROOT / 'fusion/generate.py')
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        return mod._terminal(31)[0]
    return bytes.fromhex((ROOT / f'levels/generated/pack{level}.hex').read_text())


def runner(code):
    vm = pyrevm.EVM(spec_id='CANCUN')
    target, sender = '0x' + '11' * 20, '0x' + '22' * 20
    vm.insert_account_info(target, pyrevm.AccountInfo(code=code))
    return lambda data: bytes(vm.message_call(sender, target, data, gas=20_000_000, is_static=True))


def residues65(a):
    """The 256 challenge residues of a committed terminal output."""
    out = []
    for k in range(256):
        n, i = divmod(k, 4)
        o = 48 * n + 24 * (i % 2) + 24 - 8 * (i // 2)
        out.append(int.from_bytes(a[o:o + 8], 'big'))
    return out


def compare(level, fork, a, b, case):
    old_z = 3080 if level == 65 else 0
    for w in range(256):
        at = z_offset(level, fork, w)
        assert a[old_z + 32 * w:old_z + 32 * w + 32] == b[at:at + 32], (level, fork, case, 'Z', w)
    if level == 65:
        c = residues65(a)
        for n in range(64):
            for odd in (0, 1):
                at = challenge_offset(fork, n, odd)
                word = int.from_bytes(b[at:at + 32], 'big')
                assert word % (1 << 232) == c[4 * n + odd] + (c[4 * n + odd + 2] << PAIR), (fork, case, n, odd)


def inputs(rng, case, size):
    if case < 2:
        lane = (1 << 40) - 1 if case else 0
        return b''.join(sum(lane << (64 * i) for i in range(4)).to_bytes(32, 'big') for _ in range(size // 32))
    return b''.join(sum(rng.randrange(1 << 40) << (64 * i) for i in range(4)).to_bytes(32, 'big') for _ in range(size // 32))


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 32
    rng = Random(0x7A13)
    for level in (65, 44):
        l = layout(level, 'G')
        zs, size = l['ZS'], l['term'][0][1]
        code = committed(level)
        inline = terminal_inline(code, level, zs)
        span = l['row_in']
        top = zs + max(span, size)
        # Random memory up to the end of the row input, the forward outputs
        # at ZS, the kernel, RETURN(zs, span).
        wrap = (b'\x61' + top.to_bytes(2, 'big') + b'\x61' + size.to_bytes(2, 'big') + b'\x5f\x37'
                + b'\x61' + size.to_bytes(2, 'big') + b'\x5f\x61' + zs.to_bytes(2, 'big') + b'\x37' + inline
                + b'\x61' + span.to_bytes(2, 'big') + b'\x61' + zs.to_bytes(2, 'big') + b'\xf3')
        ref, new = runner(code), runner(wrap)
        for case in range(count):
            data = inputs(rng, case, size)
            a, b = ref(data), new(data + rng.randbytes(top))
            assert len(b) == span
            compare(level, 'G', a, b, case)
        print(f'ML-DSA-{level} G: {count} inputs, in-place terminal identical to the committed terminal')
    l = layout(65, 'X')
    code = committed(65)
    called, packed, params = join65x()
    ref, new = runner(code), runner(called)
    for case in range(count):
        data = inputs(rng, case, l['term'][0][1])
        a, b = ref(data), new(data)
        assert len(b) == l['row_in'] == l['term'][0][3]
        compare(65, 'X', a, b, case)
    print(f'ML-DSA-65 X: {count} inputs, relocated terminal identical to the committed terminal '
          f'({len(called)} bytes, constructor template {len(packed)} bytes)')


if __name__ == '__main__':
    main()
