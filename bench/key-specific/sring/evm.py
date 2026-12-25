# SPDX-License-Identifier: MIT
"""Minimal EVM interpreter for straight-line kernels (no calls, no storage), with the EIP-8024 stack instructions."""
M256 = (1 << 256) - 1


def run(code, calldata=b'', memory=None, stack=None, pc=0, stop_at=None, trace=None, maxsteps=10**7):
    mem = bytearray(memory or b''); st = list(stack or []); gas = 0
    def grow(n):
        if len(mem) < n: mem.extend(bytes((n + 31) // 32 * 32 - len(mem)))
    def mload(a): grow(a + 32); return int.from_bytes(mem[a:a + 32], 'big')
    steps = 0
    while pc < len(code):
        if stop_at is not None and pc == stop_at: break
        op = code[pc]; steps += 1
        if steps > maxsteps: raise RuntimeError('steps')
        if trace: trace(pc, op, st)
        if 0x5f <= op <= 0x7f:
            n = op - 0x5f; st.append(int.from_bytes(code[pc + 1:pc + 1 + n], 'big')); pc += 1 + n; gas += 2 if n == 0 else 3; continue
        pc += 1
        if 0x80 <= op <= 0x8f: st.append(st[-(op - 0x7f)]); gas += 3
        elif 0x90 <= op <= 0x9f: n = op - 0x8f; st[-1], st[-1 - n] = st[-1 - n], st[-1]; gas += 3
        elif op == 0xe6:  # DUPN
            x = code[pc]; pc += 1; n = (x + 145) % 256; st.append(st[-n]); gas += 3
        elif op == 0xe7:  # SWAPN
            x = code[pc]; pc += 1; n = (x + 145) % 256; st[-1], st[-1 - n] = st[-1 - n], st[-1]; gas += 3
        elif op == 0xe8:  # EXCHANGE
            x = code[pc] ^ 143; pc += 1; q, r = divmod(x, 16)
            n, m = (q + 1, r + 1) if q < r else (r + 1, 29 - q)
            st[-1 - n], st[-1 - m] = st[-1 - m], st[-1 - n]; gas += 3
        elif op == 0x01: a, b = st.pop(), st.pop(); st.append((a + b) & M256); gas += 3
        elif op == 0x02: a, b = st.pop(), st.pop(); st.append((a * b) & M256); gas += 5
        elif op == 0x03: a, b = st.pop(), st.pop(); st.append((a - b) & M256); gas += 3
        elif op == 0x04: a, b = st.pop(), st.pop(); st.append(a // b if b else 0); gas += 5
        elif op == 0x06: a, b = st.pop(), st.pop(); st.append(a % b if b else 0); gas += 5
        elif op == 0x08: a, b, n = st.pop(), st.pop(), st.pop(); st.append((a + b) % n if n else 0); gas += 8
        elif op == 0x09: a, b, n = st.pop(), st.pop(), st.pop(); st.append((a * b) % n if n else 0); gas += 8
        elif op == 0x10: a, b = st.pop(), st.pop(); st.append(int(a < b)); gas += 3
        elif op == 0x11: a, b = st.pop(), st.pop(); st.append(int(a > b)); gas += 3
        elif op == 0x14: a, b = st.pop(), st.pop(); st.append(int(a == b)); gas += 3
        elif op == 0x15: st.append(int(st.pop() == 0)); gas += 3
        elif op == 0x16: a, b = st.pop(), st.pop(); st.append(a & b); gas += 3
        elif op == 0x17: a, b = st.pop(), st.pop(); st.append(a | b); gas += 3
        elif op == 0x18: a, b = st.pop(), st.pop(); st.append(a ^ b); gas += 3
        elif op == 0x19: st.append(st.pop() ^ M256); gas += 3
        elif op == 0x1a: i, x = st.pop(), st.pop(); st.append((x >> (8 * (31 - i))) & 0xff if i < 32 else 0); gas += 3
        elif op == 0x1b: s, x = st.pop(), st.pop(); st.append((x << s) & M256 if s < 256 else 0); gas += 3
        elif op == 0x1c: s, x = st.pop(), st.pop(); st.append(x >> s if s < 256 else 0); gas += 3
        elif op == 0x35: a = st.pop(); st.append(int.from_bytes((calldata[a:a + 32] + bytes(32))[:32], 'big')); gas += 3
        elif op == 0x37:
            d, a, n = st.pop(), st.pop(), st.pop(); grow(d + n if n else 0)
            mem[d:d + n] = (calldata[a:a + n] + bytes(n))[:n]; gas += 3 + 3 * ((n + 31) // 32)
        elif op == 0x53: a, v = st.pop(), st.pop(); grow(a + 1); mem[a] = v & 0xff; gas += 3
        elif op == 0x59: st.append(len(mem)); gas += 2
        elif op == 0x1d:
            sh, x = st.pop(), st.pop(); x = x - (1 << 256) if x >> 255 else x
            st.append((x >> min(sh, 256)) & M256); gas += 3
        elif op == 0x0a: a, b = st.pop(), st.pop(); st.append(pow(a, b, 1 << 256)); gas += 10 + 50 * ((b.bit_length() + 7) // 8)
        elif op == 0x36: st.append(len(calldata)); gas += 2
        elif op == 0x50: st.pop(); gas += 2
        elif op == 0x51: st.append(mload(st.pop())); gas += 3
        elif op == 0x52: a, v = st.pop(), st.pop(); grow(a + 32); mem[a:a + 32] = v.to_bytes(32, 'big'); gas += 3
        elif op == 0x5e: d, s, n = st.pop(), st.pop(), st.pop(); grow(max(d, s) + n); mem[d:d + n] = mem[s:s + n]; gas += 3 + 3 * ((n + 31) // 32)
        elif op == 0x56: pc = st.pop(); gas += 8
        elif op == 0x57:
            d, c = st.pop(), st.pop(); gas += 10
            if c: pc = d
        elif op == 0x5b: gas += 1
        elif op == 0xf3:
            a, n = st.pop(), st.pop(); grow(a + n); return bytes(mem[a:a + n]), mem, st, gas
        elif op == 0x00: break
        else: raise RuntimeError(f'opcode {op:#x} at {pc - 1}')
    return None, mem, st, gas
