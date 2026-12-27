# SPDX-License-Identifier: MIT
"""Replay both SHAKE and raw entries of the shared V20 SHAKE helper."""

import hashlib
from pathlib import Path
import random
from subprocess import check_output
import sys

from eth_utils import keccak
import pyrevm


ROOT = Path(__file__).resolve().parents[2]


def load(tag):
    fixture = (ROOT / 'test' / f'f1600_{tag}.hex').read_bytes()
    generated = check_output([sys.executable, '-B', ROOT / 'pythonref' / f'gen_f1600_{tag}.py'])
    assert fixture == generated
    code = bytes.fromhex(fixture.decode())
    assert len(code) <= 24576
    print(tag, len(code), 'runtime bytes, Keccak-256', keccak(code).hex())
    init = b'\x61' + len(code).to_bytes(2, 'big') + bytes.fromhex('8061000b5f395ff3') + code
    if tag in ('65_v19', '65'):
        fixture = (ROOT / f'test/f1600_{tag}_init.hex').read_bytes()
        assert fixture == check_output([sys.executable, '-B', ROOT / f'pythonref/gen_f1600_{tag}.py', '--init'])
        init = bytes.fromhex(fixture.decode())
        print(tag, 'compressed initcode bytes', len(init))
    machine = pyrevm.EVM(spec_id='CANCUN')
    created = machine.deploy('0x' + '11' * 20, init, gas=8000000)
    print(tag, 'helper creation gas', machine.result.gas_used)
    assert machine.get_code(created)[:len(code)] == code
    if tag == '65':
        # The final record may be padding. Reject truncation even if
        # CODECOPY would silently fill the missing bytes with zeros.
        for damaged in (init[:-1], init[:-1] + bytes([init[-1] ^ 1])):
            try:
                machine.deploy('0x' + '11' * 20, damaged, gas=8000000)
            except RuntimeError as err:
                assert 'revert' in str(err).lower(), str(err)
            else:
                raise AssertionError('helper image accepted after corruption')
        print('OK: truncated and altered helper initcode rejected')
    return code


def main():
    old, new = load('65_v19'), load('65')
    assert keccak(old).hex() == 'c69faed3ed8e270143efe806daf014dc27b24c5387db460c945a5af7511cb946'
    assert keccak(new).hex() == 'ae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11'
    vm = pyrevm.EVM(spec_id='CANCUN')
    addresses = ['0x' + x * 20 for x in ('11', '22', '33')]
    for target, code in zip(addresses, (old, new)):
        vm.insert_account_info(target, pyrevm.AccountInfo(code=code))

    def measure(target, data):
        result = vm.message_call(addresses[2], target, data, gas=7000000, is_static=True)
        return result, vm.result.gas_used - 21000 - 16 * len(data) + 12 * data.count(0)

    rng = random.Random(65)
    for i in range(256):
        data = b''.join((rng.getrandbits(64) if i else 0).to_bytes(32, 'big') for _ in range(25))
        previous, a = measure(addresses[0], data)
        current, b = measure(addresses[1], data)
        assert current == previous and len(current) == 800
    print('OK: 256 raw permutation states, previous and current frame gas', a, b)

    # 800 selects the raw permutation. Exercise the verifier's fallback
    # convention by absorbing an 800-byte SHAKE transcript one rate block
    # at a time through the raw entry, then checking the first 136 bytes.
    for _ in range(32):
        message = rng.randbytes(800)
        padded = message + b'\x1f' + bytes(14) + b'\x80'
        state = bytes(800)
        for offset in range(0, len(padded), 136):
            block = padded[offset:offset+136]
            words = b''.join(bytes(24) + block[i:i+8][::-1] for i in range(0, 136, 8))
            injected = bytes(x ^ y for x, y in zip(state, words.ljust(800, b'\0')))
            state, _ = measure(addresses[1], injected)
        output = b''.join(state[i+24:i+32][::-1] for i in range(0, 17*32, 32))
        assert output == hashlib.shake_256(message).digest(136)
    print('OK: 32 SHAKE256 transcripts of length 800 via the raw entry')

    sizes = [n for n in range(1025) if n != 800] + [2048, 4096, 8192]
    sizes.append(1088)
    sizes.extend(rng.randrange(1025, 16385) for _ in range(64))
    for blocks in (12, 31, 90):
        sizes.extend(136*blocks + n for n in (-1, 0, 1, 23, 24, 55, 56, 103, 104, 135))
    savings = {}
    for n in sizes:
        data = rng.randbytes(n)
        previous, a = measure(addresses[0], data)
        current, b = measure(addresses[1], data)
        assert previous == current == hashlib.shake_256(data).digest(136), n
        if n in (32, 48, 64, 98, 832, 1088):
            print('SHAKE256', n, 'bytes, previous and current frame gas', a, b)
            savings[n] = a - b
    print('OK:', len(sizes), 'SHAKE256 messages')
    # The unrolled absorb paths read overlapping 32-byte windows across
    # each 136-byte rate boundary. Isolate every input byte in turn,
    # then exercise all the lanes at once with dense and random data.
    for n in (832, 1088):
        samples = [bytes(n), b'\xff' * n]
        samples.extend(bytes(i) + b'\x81' + bytes(n-i-1) for i in range(n))
        samples.extend(rng.randbytes(n) for _ in range(1024))
        for i, data in enumerate(samples):
            previous, a = measure(addresses[0], data)
            current, b = measure(addresses[1], data)
            assert current == previous == hashlib.shake_256(data).digest(136), (n, i)
            assert a - b == savings[n], (n, i, a, b)
        print('OK:', len(samples), 'additional SHAKE256 messages of length', n)
    for level, challenge, final in [(44, 32, 832), (65, 48, 832), (87, 64, 1088)]:
        print(level, 'SHAKE frame gas saved', savings[challenge] + savings[98] + savings[final])


if __name__ == '__main__':
    if not __debug__:
        raise RuntimeError('Run without -O so assertions are enabled')
    main()
