#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Differential checks of the key-specific ML-DSA-65 row proofs.

Run from bench/key-specific after `npm ci` and `lake build kscheck`:
    python3 formal/tools/ks_check.py [--keys 100] [--exec 64] [--spec 32]

1. The Lean generator (rowImage of the precomposed key) and the JavaScript
   compiler used for deployment (pre-key.mjs) emit identical row runtimes.
2. The Lean EVM model returns the same bytes as revm (pyrevm, Cancun) on the
   deployed rows and on templates patched with random immediates.
3. revm on the deployed rows returns the bytes predicted by
   row_exec_layout for canonical responses and challenges laid out as by
   the terminal kernel, with random bytes everywhere else in the calldata.
4. The template is the committed one and the tables match pre.json.
5. The forward kernel (fast/forward.hex) meets ForwardOut on responses,
   challenge draws and raw challenges: every lane is within the bound of
   its quartet and sigma times the lane equals Noble's forward NTT after
   six layers, modulo q.
6. The Lean EVM model and revm return the same bytes for the terminal
   kernel (TermData.lean), on random calldata and on forward outputs.
7. Full chain in revm: forward kernel, terminal kernel, host copy, row.
   The row output equals row_after_terminal for the decoded responses
   and the transformed challenge.
8. The Lean EVM model and revm return the same 128 bytes for the shared
   inverse kernel (fast/inverse.hex, invImage in Lean), on canonical row
   windows with a random hint word and on random calldata.
9. The entries of the forward kernel proven in Lean (Fwd/Kernel.lean,
   Fwd/Lift.lean). The kernel cut at the NTT body returns the 64 words the
   response decoder leaves there: lanes k*q + 2^19 - field with k = 8, 2049,
   2049, 1, 1, 1, 1, 1 by row of eight words, inside the intervals assumed
   by fwd_body_ret, plus DELTA on words 32 and 33. Cut at the challenge
   lift, it returns the canonical coefficients assumed by fwd_lift_ret, for
   draw records and raw challenges. A response with one field outside
   [197, 2^20 - 197] is rejected (the 32-byte word 1).
10. The slab key compiler: the Lean generator (slabCode, one and two slabs
   per contract) and the compilers used for deployment (slab/key.mjs,
   slab/keyg.mjs) emit identical key contracts.
11. The Lean EVM model and revm return the same bytes for the slab terminal
   (slab/generated/terminal.hex) and for the key contracts, on random
   calldata and on the records of the chain below.
12. Slab chain in revm: forward kernel, slab terminal, key contracts of
   both shapes. Every row word equals the one predicted by slab_word and
   slab_quartet (slabspec) for the decoded responses and the transformed
   challenge.
13. The runtimes of DFQ65X2 and DFQ65G2 placed at the address their first
   instruction pushes, called with the selector 0xface6501 (Dec/Call.lean):
   on responses in range, responses out of range, raw challenges and draw
   records, they return the bytes of the forward kernel. Placed at another
   address they do not.
14. The frame model of Lean (Evm3: program counter, jumps, memory size,
   MCOPY, BYTE, CALLDATACOPY, ADDRESS) against revm, on the forward kernel
   alone and through the runtimes of DFQ65X2 and DFQ65G2: responses in and
   out of range, raw challenges, draw records, hint sections and other
   calldata sizes. Both return the same bytes, or both fail.
15. The hint decoder of the forward kernel (Hint/Kernel.lean, Hint/Spec.lean)
   against a transcription of hintsNoble, in revm, on the kernel alone and
   through the runtimes of DFQ65X2 and DFQ65G2: rows of every size from 0 to
   55 at every place, and sections with two positions swapped or repeated,
   a non-zero byte after the last position, counts that decrease, exceed 55
   or have a high bit, and random bytes. The kernel returns the six rows as
   256-bit masks when hintsNoble accepts, and the 32-byte word 1 otherwise.
16. The challenge stage of the host of DFQ65X2 (Rec/Stage.lean) in revm: the
   runtime with a prologue at 0 that sets the stack of the stage and jumps
   to 22241, and a RETURN of the memory in place of the tail at 13182. The
   helper is fast/f1600_65.hex, the kernel a second copy of the runtime.
   For random c~: the record left in memory carries, for the 49 draws, the
   index and sign bytes of `DrawOK` for the bytes accepted from SHAKE256(c~)
   by Python hashlib; the block at the place of the challenge is the one the
   kernel returns on the selector and this record; the address words and the
   two words of c~ are at 2144, 2176, 2208 and 2240.
17. verify(bytes,bytes32,bytes) of DFQ65X2 (Host/Verify.lean) in revm, from
   a deployment by the constructor of artifacts/DFQ65X2.bin. The deployed
   runtime is the artifact with nine PUSH32 operands written: the address of
   deployment at 0 and 21996, the helper at 152, 448, 793 and 21963, the hash
   of its code at 482 and 827, the terminal kernel at 22351; 33 zero bytes
   follow the code. The terminal kernel that the constructor creates is
   slab/generated/terminal.hex followed by zero bytes. The helper returns
   the first 136 bytes of SHAKE256. For a fresh key, its four key contracts
   (slab/key.mjs, the root with the three addresses and tr at 22074) and
   signed 32-byte messages: the valid signature, one byte less, one bit
   flipped in c~, in the response or in the hint section, a response field
   out of range, a last count above 55, one bit flipped in the message. Each
   is sent through a proxy that DELEGATECALLs the verifier (root address in
   slot 0 of the proxy) and to the verifier itself (same slot): the 32 bytes
   returned are the selector or 0xffffffff, left aligned, as
   @noble/post-quantum decides. Then verify(bytes,bytes,bytes,bytes)
   (Host/Ctx.lean) on messages of 0 to 300 bytes signed under contexts of 0
   to 255 bytes, with the same kinds of changes and a changed context: the
   word returned is 1 or 0 as @noble/post-quantum decides. One message is
   sized for a transcript of exactly 800 bytes, which the host hashes through
   its own sponge (Host/Ctx800.lean).
18. The calls that the host of DFQ65X2 refuses (Host/Revert.lean), in revm,
   through the proxy and directly. Without data: less than four bytes, an
   unknown selector, a value, and for setKey and both verify functions a
   head that is too short and, for each byte string, an offset of 2^64, an
   offset whose length word is outside the calldata, a length of 2^64 and a
   length that ends outside the calldata. With the four bytes of an error:
   setKey (BadKeyLength), a key argument that is not empty (BadPubKeyBlob),
   a helper whose code was changed after deployment (BadHelper) and, with a
   context, another signature length (InvalidSignatureLength) and a context
   of 256 bytes (ContextTooLong). The order of the tests is the one of the
   statements: verify(bytes,bytes32,bytes) returns the failure word for
   another signature length whatever the key argument and the helper are.
   f1600Helper() returns the helper address. The helper itself returns the
   first 136 bytes of SHAKE256 on inputs of every length from 0 to 299 and
   of random lengths below 3,000 other than 800, and Keccak-f[1600] on 800
   bytes that hold 25 lanes, one per 32-byte word.
19. The sponge specification of the host (Host/Sponge.lean) and the
   permutation that the tests put in place of its parameter
   (Host/Keccak.lean), through `kscheck`. `shakeP keccakF`, evaluated on
   lists (`shakeP_list`), returns the first 1, 64 and 136 bytes of SHAKE256
   of Python hashlib on inputs around the block boundaries, of 800 bytes and
   of random lengths. The helper in revm returns `shakeK` (the 136 bytes of
   `shakeP keccakF`, Host/ShakeLink.lean) on the same inputs other than 800
   bytes, and `keccakF` on states of 800 bytes: these are the hypotheses
   `shake` of `HostEnv` and `perm` of `PermEnv` of the statements against
   the base model (`dfq65x2_verify_fips`), on the inputs tried. That
   `shakeK` is SHAKE256 of the base model is a theorem (`shakeK_shake256`).
20. The refill of the challenge (Host/RfRun.lean, Host/Refill.lean,
   Host/Full.lean). No signature of the tests needs it with SHAKE256, so the
   deployed runtime is placed at a second address with another helper in its
   operands (address and code hash; the constructor refuses a helper outside
   its list, which the test checks): a contract that answers from a table
   indexed by the hash of its calldata and calls the real helper otherwise.
   For each signature the table gives, on c̃, the
   eight sign bytes of SHAKE256(c̃) followed by 128 bytes 0xff, which no draw
   before the last accepts, and, on the states that follow the absorption
   of c̃, blocks of 136 bytes: zero to two blocks of 0xff, then the
   candidates of SHAKE256(c̃). The verifier refills, draws the challenge of
   SHAKE256(c̃) from the tape of the statement (`tapeN` for this helper and
   this permutation) and returns the word of @noble/post-quantum, for both
   `verify` functions, through a proxy and directly. With one block of the
   table replaced, a valid signature is rejected: the answer depends on the
   blocks that the refill reads. `tapeN` of Lean with the permutation
   `keccakF`, through `kscheck`, is SHAKE256 of Python hashlib on 136 (n + 1)
   bytes.
"""
import argparse, hashlib, json, re, subprocess, sys
from pathlib import Path
from random import Random
import pyrevm

KS = Path.cwd()
FORMAL = Path(__file__).resolve().parents[1]
Q = 8380417
pre = json.loads((KS / "pre.json").read_text())


def lean():
    exe = FORMAL / ".lake/build/bin/kscheck"
    p = subprocess.Popen([str(exe)], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    def ask(line):
        p.stdin.write(line + "\n"); p.stdin.flush()
        return p.stdout.readline().strip()
    return ask


def evm():
    vm = pyrevm.EVM(spec_id="CANCUN")
    caller = "0x" + "22" * 20
    def call(code, data, target=None):
        target = target or "0x" + hashlib.sha256(code).hexdigest()[:40]
        vm.insert_account_info(target, pyrevm.AccountInfo(code=code))
        return bytes(vm.message_call(caller, target, data, gas=5_000_000, is_static=True))
    def place(addr, code):
        vm.insert_account_info("0x" + addr.hex(), pyrevm.AccountInfo(code=code))
    return call, place


def js_programs(pks):
    src = r"""
import fs from 'node:fs'
const {compileKey} = await import(process.cwd() + '/pre-key.mjs')
for (const l of fs.readFileSync(0, 'utf8').trim().split('\n'))
  console.log(compileKey(Buffer.from(l, 'hex')).programs.map(p => p.slice(2)).join(' '))
"""
    out = subprocess.run(["node", "--input-type=module", "-e", src], input="\n".join(pks),
                         capture_output=True, text=True, check=True, cwd=KS).stdout
    return [l.split() for l in out.strip().split("\n")]


def js_slabs(pks, module):
    src = r"""
import fs from 'node:fs'
const {compileKey} = await import(process.cwd() + '/slab/' + process.argv[1])
for (const l of fs.readFileSync(0, 'utf8').trim().split('\n'))
  console.log(compileKey(Buffer.from(l, 'hex')).programs.map(p => p.slice(2)).join(' '))
"""
    out = subprocess.run(["node", "--input-type=module", "-e", src, module], input="\n".join(pks),
                         capture_output=True, text=True, check=True, cwd=KS).stdout
    return [l.split() for l in out.strip().split("\n")]


def js_host_cases(seed, n):
    """A fresh ML-DSA-65 key, its key contracts and n signed 32-byte messages with tampered variants.
    The verdicts come from @noble/post-quantum."""
    src = r"""
import {createRequire} from 'node:module'
const require = createRequire(process.cwd() + '/js/package.json')
const dsa = require('@noble/post-quantum/ml-dsa.js').ml_dsa65
const {shake256} = require('@noble/hashes/sha3.js')
const {compileKey} = await import(process.cwd() + '/slab/key.mjs')
const hex = b => Buffer.from(b).toString('hex')
const [seed, count] = process.argv.slice(1)
let counter = 0
const bytes = n => shake256(Buffer.from(seed + (counter++).toString(16).padStart(8, '0'), 'hex'), {dkLen: n})
const below = n => Number(BigInt('0x' + hex(bytes(6))) % BigInt(n))
const {publicKey, secretKey} = dsa.keygen(bytes(32))
const compiled = compileKey('0x' + hex(publicKey))
const check = (sig, msg) => { try { return dsa.verify(sig, msg, publicKey) } catch { return false } }
const cases = []
const push = (kind, sig, msg) => cases.push({kind, sig: hex(sig), msg: hex(msg), ok: check(sig, msg)})
for (let i = 0; i < Number(count); i++) {
  const msg = bytes(32)
  const sig = dsa.sign(msg, secretKey, {extraEntropy: false})
  push('valid', sig, msg)
  push('length', sig.slice(0, 3308), msg)
  let t = Uint8Array.from(sig); t[below(48)] ^= 1 << below(8); push('challenge', t, msg)
  t = Uint8Array.from(sig); t[48 + below(3200)] ^= 1 << below(8); push('response bit', t, msg)
  t = Uint8Array.from(sig)
  { const k = below(1280), bit = 20 * k, at = 48 + (bit >> 3), sh = bit & 7
    let v = t[at] | t[at + 1] << 8 | t[at + 2] << 16
    v &= ~(0xfffff << sh); v |= ([0, 196, 1048576 - 196, 1048575][i % 4]) << sh
    t[at] = v & 255; t[at + 1] = v >> 8 & 255; t[at + 2] = v >> 16 & 255 }
  push('response range', t, msg)
  t = Uint8Array.from(sig); t[3248 + below(61)] ^= 1 << below(8); push('hint bit', t, msg)
  t = Uint8Array.from(sig); t[3308] = 56 + below(200); push('hint count', t, msg)
  const m2 = Uint8Array.from(msg); m2[below(32)] ^= 1 << below(8); push('message', sig, m2)
}
// verify(bytes,bytes,bytes,bytes): messages of 0 to 300 bytes, contexts of 0 to 255 bytes
const cc = []
const checkC = (sig, msg, ctx) => { try { return dsa.verify(sig, msg, publicKey, {context: ctx}) } catch { return false } }
const pushC = (kind, sig, msg, ctx) => cc.push({kind, sig: hex(sig), msg: hex(msg), ctx: hex(ctx), ok: checkC(sig, msg, ctx)})
for (let i = 0; i < Number(count); i++) {
  let ctx = bytes(i % 4 ? below(256) : 0), msg = bytes(below(301))
  if (i === 1) { ctx = bytes(below(256)); msg = bytes(734 - ctx.length) }
  const sig = dsa.sign(msg, secretKey, {context: ctx, extraEntropy: false})
  pushC('valid', sig, msg, ctx)
  let t = Uint8Array.from(sig); t[below(48)] ^= 1 << below(8); pushC('challenge', t, msg, ctx)
  t = Uint8Array.from(sig); t[48 + below(3200)] ^= 1 << below(8); pushC('response bit', t, msg, ctx)
  t = Uint8Array.from(sig); t[3308] = 56 + below(200); pushC('hint count', t, msg, ctx)
  const m2 = Uint8Array.from([...msg, 1]); pushC('message', sig, m2, ctx)
  const c2 = ctx.length < 255 ? Uint8Array.from([...ctx, 7]) : ctx.slice(1); pushC('context', sig, msg, c2)
}
console.log(JSON.stringify({pk: hex(publicKey), programs: compiled.programs, tr: compiled.tr, cases, ctxCases: cc}))
"""
    out = subprocess.run(["node", "--input-type=module", "-e", src, seed, str(n)],
                         capture_output=True, text=True, check=True, cwd=KS).stdout
    return json.loads(out)


def split(poly):
    """Challenge layout of the terminal kernel: 3,080 bytes, zero gaps."""
    buf = bytearray(3080)
    for k, x in enumerate(poly):
        n, i = divmod(k, 4)
        o = 48 * n + 24 * (i % 2) + 24 - 8 * (i // 2)
        buf[o:o + 8] = x.to_bytes(8, "big")
    return bytes(buf)


def calldata(z, c, rng):
    data = bytearray(rng.randbytes(18480))
    for j in range(256):
        w = sum(z[col][j] << (11 + 49 * (4 - col)) for col in range(5))
        data[7208 + 32 * j:7240 + 32 * j] = w.to_bytes(32, "big")
    data[15400:18480] = split(c)
    return bytes(data)


G1, BETA = 1 << 19, 196
LO, HI = BETA + 1, 2 * G1 - BETA - 1


def rev8(k):
    return int(format(k, "08b")[::-1], 2)


def zeta(k):
    return pow(1753, rev8(k), Q)


def ntt(v, stages=8):
    x = list(v)
    for stage in range(stages):
        groups = 2 ** stage
        half = 128 // groups
        for g in range(groups):
            w = zeta(groups + g)
            for off in range(half):
                i = 2 * half * g + off
                j = i + half
                a, b = x[i], x[j]
                x[i], x[j] = a + b * w, a - b * w
    return x


def term_tables():
    td = (FORMAL / "MLDSA/KS/TermData.lean").read_text()
    sig = json.loads(re.search(r"def sigmaTab : List Nat := (\[.*\])", td)[1])
    bnd = json.loads(re.search(r"def boundTab : List Nat := (\[.*\])", td)[1])
    blocks = [json.loads(m) for m in re.findall(r"^  (\[[0-9, ]+\])", td, re.M)[64:]]
    foot = json.loads(re.search(r"def footerB : List Nat := (\[.*\])", td)[1])
    image = bytes(sum((blocks[n] for n in reversed(range(64))), []) + foot)
    return sig, bnd, image


def forward_out(out, u, sig, bnd):
    """ForwardOut for one 2,048-byte output of the forward kernel."""
    assert len(out) == 2048
    st = ntt(u, 6)
    for n in range(64):
        w = int.from_bytes(out[32 * n:32 * n + 32], "big")
        for l in range(4):
            lane = (w >> (64 * l)) & (2**64 - 1)
            assert lane <= bnd[n], ("bound", n, l)
            assert (sig[n] * lane - st[4 * n + l]) % Q == 0, ("scaled", n, l)


def ball(rng):
    """A challenge with 49 nonzero coefficients and its 128-byte draw record."""
    record = bytearray(rng.randbytes(128))
    c = [0] * 256
    for i in range(49):
        tail = 207 + i
        j = rng.randrange(tail + 1)
        sign = rng.getrandbits(1)
        c[tail] = c[j]
        c[j] = Q - 1 if sign else 1
        offset = i if i < 24 else i + 40
        record[offset] = (j ^ 3) + (4 if i < 45 else 0)
        record[offset + 32] = 8 * sign
    return c, bytes(record)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--keys", type=int, default=100)
    ap.add_argument("--exec", type=int, default=64)
    ap.add_argument("--spec", type=int, default=32)
    ap.add_argument("--forward", type=int, default=64)
    ap.add_argument("--terminal", type=int, default=8)
    ap.add_argument("--chain", type=int, default=16)
    ap.add_argument("--inverse", type=int, default=16)
    ap.add_argument("--slab-keys", type=int, default=8)
    ap.add_argument("--slab-chain", type=int, default=6)
    ap.add_argument("--host", type=int, default=6)
    args = ap.parse_args()
    rng = Random(0x6565)
    ask, (call, place) = lean(), evm()

    # 4. Template and tables.
    tpl = (FORMAL / "MLDSA/KS/Template.lean").read_text()
    blocks = [json.loads(m) for m in re.findall(r"^  (\[[0-9, ]+\])", tpl, re.M)]
    header = json.loads(re.search(r"def headerB : List Nat := (\[.*\])", tpl)[1])
    footer = json.loads(re.search(r"def footerB : List Nat := (\[.*\])", tpl)[1])
    assert len(blocks) == 64
    image = bytes(header + sum((blocks[n] for n in reversed(range(64))), []) + footer)
    assert image.hex() == pre["prefix"], "template"
    tables = (FORMAL / "MLDSA/KS/Tables.lean").read_text()
    sc = [tuple(map(int, t)) for t in re.findall(r"^  \((\d+), (\d+)\),?$", tables, re.M)]
    assert [s for n in range(64) for s in (sc[n][0], sc[n][0], sc[n][1], sc[n][1])] == pre["scales"]
    print(f"template: {len(image)} bytes match pre.json, {len(sc)} scale pairs match")

    # 1. Key compiler.
    rsp = (KS / "test/KAT/PQCsignKAT_Dilithium3.rsp").read_text()
    pks = [p.lower() for p in re.findall(r"^pk = ([0-9A-F]+)", rsp, re.M)][:args.keys]
    progs = js_programs(pks)
    for pk, want in zip(pks, progs, strict=True):
        got = ask("image:" + pk).split()
        assert got == want, ("image", pk[:16])
    print(f"image: {6 * len(pks)} rows from {len(pks)} keys identical to pre-key.mjs")

    # 2. EVM model against revm.
    cases = 0
    for t in range(args.exec):
        if t % 2 == 0:
            code = bytes.fromhex(progs[t // 2 % len(progs)][t % 6])
        else:
            code = bytearray.fromhex(pre["prefix"])
            for dst, src, size in pre["patches"]:
                code[dst:dst + size] = rng.randbytes(size)
            code = bytes(code)
        data = rng.randbytes(18480) if t % 4 < 2 else bytes(18480)
        got = ask(f"exec:{code.hex()}:{data.hex()}")
        assert got == call(code, data).hex(), ("exec", t)
        cases += 1
    print(f"exec: {cases} executions identical between the Lean EVM model and revm")

    # 3. Specification on deployed rows.
    for t in range(args.spec):
        k = t % len(pks)
        i = t % 6
        edge = t % 4
        def coef():
            return [0, Q - 1, rng.randrange(Q), rng.randrange(Q)][edge] if edge < 2 else rng.randrange(Q)
        z = [[coef() for _ in range(256)] for _ in range(5)]
        c = [coef() for _ in range(256)]
        data = calldata(z, c, rng)
        zs = b"".join(x.to_bytes(4, "big") for col in z for x in col).hex()
        cs = b"".join(x.to_bytes(4, "big") for x in c).hex()
        want = ask(f"spec:{pks[k]}:{i}:{zs}:{cs}")
        got = call(bytes.fromhex(progs[k][i]), data).hex()
        assert got == want, ("spec", t)
    print(f"spec: {args.spec} deployed row executions match row_exec_layout")

    # 5. Forward kernel interface.
    sig, bnd, term = term_tables()
    forward = bytes.fromhex((KS / "fast/forward.hex").read_text())
    tag = bytes.fromhex("face6501")
    def fwd_response(fields):
        bits = sum(x << (20 * k) for k, x in enumerate(fields))
        out = call(forward, tag + bits.to_bytes(640, "little"))
        forward_out(out, [Q + G1 - x for x in fields], sig, bnd)
        return out
    def fwd_challenge(c, record, raw):
        data = tag + bytes(28) + (b"".join(c[i ^ 3].to_bytes(8, "big") for i in range(256)) if raw else record)
        out = call(forward, data)
        forward_out(out, c, sig, bnd)
        return out
    for t in range(args.forward):
        f = [LO] * 256 if t == 0 else [HI] * 256 if t == 1 else [rng.randint(LO, HI) for _ in range(256)]
        fwd_response(f)
        c, rec = ball(rng)
        fwd_challenge(c, rec, False)
        fwd_challenge(c, rec, True)
    print(f"forward: {args.forward} responses and {2 * args.forward} challenges meet ForwardOut")

    # 9. The words at the proven entries of the forward kernel.
    stop = bytes.fromhex("5b6108006020f3")
    at_body, at_lift = forward[:3820] + stop, forward[:10965] + stop
    assert forward[3820] == 0x5B and forward[10965] == 0x5B
    delta = 0xc70639716326060cf3b00b13df378eca4cda4e10220992abf1094a6e00000000
    lift = [8, 2049, 2049, 1, 1, 1, 1, 1]
    lo_row = [7 * Q, 2048 * Q, 2048 * Q, 0, 0, 0, 0, 0]
    for t in range(args.forward):
        f = [LO] * 256 if t == 0 else [HI] * 256 if t == 1 else [rng.randint(LO, HI) for _ in range(256)]
        out = call(at_body, tag + sum(x << (20 * k) for k, x in enumerate(f)).to_bytes(640, "little"))
        assert len(out) == 2048
        for m in range(64):
            lanes = [lift[m // 8] * Q + G1 - f[4 * m + l] for l in range(4)]
            assert all(lo_row[m // 8] <= x <= lo_row[m // 8] + Q + G1 for x in lanes), ("interval", m)
            w = sum(x << (64 * l) for l, x in enumerate(lanes))
            if m in (32, 33):
                w = (w + delta) % 2**256
            assert int.from_bytes(out[32 * m:32 * m + 32], "big") == w, ("decoder", t, m)
        c, rec = ball(rng)
        words = b"".join(c[i ^ 3].to_bytes(8, "big") for i in range(256))
        assert call(at_lift, tag + bytes(28) + rec) == words, ("draw", t)
        assert call(at_lift, tag + bytes(28) + words) == words, ("raw", t)
        bad = list(f)
        bad[rng.randrange(256)] = rng.choice([LO - 1, HI + 1, 0, 2 * G1 - 1, rng.randrange(LO), rng.randint(HI + 1, 2 * G1 - 1)])
        out = call(forward, tag + sum(x << (20 * k) for k, x in enumerate(bad)).to_bytes(640, "little"))
        assert out == (1).to_bytes(32, "big"), ("reject", t)
    print(f"entries: {args.forward} decoded responses, {2 * args.forward} challenges and {args.forward} rejections "
          "match the entry conditions of fwd_body_ret and fwd_lift_ret")

    # 13. The forward kernel called through the runtimes (Dec/Call.lean).
    for name, rt in (("DFQ65X2", 6548), ("DFQ65G2", 45)):
        run = bytearray(bytes.fromhex((KS / f"artifacts/{name}.bin").read_text().strip())[rt:])
        assert run[0] == 0x7F and not any(run[1:33])
        for t in range(args.forward // 4):
            home = bytes([0x33 + t % 2]) * 20
            run[1:33] = home.rjust(32, b"\0")
            def through(data, at=home):
                return call(bytes(run), data, "0x" + at.hex())
            f = [LO] * 256 if t == 0 else [HI] * 256 if t == 1 else [rng.randint(LO, HI) for _ in range(256)]
            bad = list(f)
            bad[rng.randrange(256)] = rng.choice([LO - 1, HI + 1, 0, 2 * G1 - 1])
            c, rec = ball(rng)
            words = b"".join(c[i ^ 3].to_bytes(8, "big") for i in range(256))
            for data in (tag + sum(x << (20 * k) for k, x in enumerate(f)).to_bytes(640, "little"),
                         tag + sum(x << (20 * k) for k, x in enumerate(bad)).to_bytes(640, "little"),
                         tag + bytes(28) + words, tag + bytes(28) + words + rng.randbytes(t % 40),
                         tag + bytes(28) + rec):
                assert through(data) == call(forward, data), ("dispatch", name, t, len(data))
            # at another address, the same calldata does not reach the kernel
            other = bytes([0x44]) * 20
            try:
                out = through(tag + bytes(28) + words, other)
            except Exception:
                out = None
            assert out != call(forward, tag + bytes(28) + words), ("foreign address", name, t)
    print(f"dispatch: {2 * (args.forward // 4)} runtimes of DFQ65X2 and DFQ65G2 at their own address return the bytes "
          "of the forward kernel on responses, rejections and challenges")

    # 14. The frame model of Lean against revm.
    def both(code, data, at):
        got = ask(f"exec3:{code.hex()}:{data.hex()}:{at.hex()}")
        try:
            want = "RET " + call(code, data, "0x" + at.hex()).hex()
        except Exception:
            want = None
        assert (not got.startswith("RET")) if want is None else got == want, ("frame", len(code), len(data), got[:80])
        return want is not None
    def hint_section(valid):
        """The 61 bytes of a hint: 55 positions, 6 running counts."""
        if not valid:
            return rng.randbytes(61)
        pos, cnt = [], []
        for _ in range(6):
            n = rng.randint(0, min(12, 55 - len(pos)))
            pos += sorted(rng.sample(range(256), n))
            cnt.append(len(pos))
        return bytes(pos + [0] * (55 - len(pos)) + cnt)
    frames = returned = 0
    home = bytes([0x55]) * 20
    codes = [(forward, 0)]
    for name, rt in (("DFQ65X2", 6548), ("DFQ65G2", 45)):
        run = bytearray(bytes.fromhex((KS / f"artifacts/{name}.bin").read_text().strip())[rt:])
        run[1:33] = home.rjust(32, b"\0")
        codes.append((bytes(run), 1))
    for code, through in codes:
        for t in range(max(2, args.forward // (8 if through else 4))):
            f = [LO] * 256 if t == 0 else [HI] * 256 if t == 1 else [rng.randint(LO, HI) for _ in range(256)]
            bad = list(f)
            bad[rng.randrange(256)] = rng.choice([LO - 1, HI + 1, 0, 2 * G1 - 1])
            c, rec = ball(rng)
            words = b"".join(c[i ^ 3].to_bytes(8, "big") for i in range(256))
            datas = [tag + sum(x << (20 * k) for k, x in enumerate(f)).to_bytes(640, "little"),
                     tag + sum(x << (20 * k) for k, x in enumerate(bad)).to_bytes(640, "little"),
                     tag + bytes(28) + words, tag + bytes(28) + rec, tag + bytes(28) + rng.randbytes(128),
                     tag + bytes(28) + hint_section(True), tag + bytes(28) + hint_section(t % 2 == 0)]
            if not through:
                datas += [tag + rng.randbytes(rng.choice([0, 1, 60, 96, 300, 643, 645, 2076])), rng.randbytes(644)]
            for data in datas:
                returned += both(code, data, home)
                frames += 1
    print(f"frame: {frames} executions of the forward kernel, alone and through DFQ65X2 and DFQ65G2, "
          f"identical between the Lean frame model and revm ({returned} returns)")

    # 15. The hint decoder against hintsNoble.
    def noble_hints(sec):
        """hintsNoble of the base model for ML-DSA-65 on the 61 bytes of a hint section."""
        idx, cnt, start = sec[:55], sec[55:], 0
        for b in cnt:
            if not start <= b <= 55:
                return None
            start = b
        if any(idx[cnt[5]:]):
            return None
        masks, start = [], 0
        for b in cnt:
            lower = mask = 0
            for i in idx[start:b]:
                if i < lower:
                    return None
                lower, mask = i + 1, mask | 1 << i
            masks.append(mask)
            start = b
        return masks
    def section(sizes):
        pos, cnt = [], []
        for n in sizes:
            pos += sorted(rng.sample(range(256), n))
            cnt.append(len(pos))
        return bytearray(pos + [0] * (55 - len(pos)) + cnt)
    def spread(total, parts):
        cuts = sorted(rng.randint(0, total) for _ in range(parts - 1))
        return [b - a for a, b in zip([0] + cuts, cuts + [total])]
    secs = []
    for row in range(6):
        for d in range(56):
            rest = spread(rng.randint(0, 55 - d), 5)
            secs.append((section(rest[:row] + [d] + rest[row:]), True))
    for _ in range(8 * args.forward):
        sizes = spread(rng.randint(0, 55), 6)
        good = section(sizes)
        secs.append((good, True))
        rows = [(sum(sizes[:r]), n) for r, n in enumerate(sizes) if n >= 2]
        if rows:
            a, n = rng.choice(rows)
            j = a + rng.randrange(n - 1)
            bad = bytearray(good); bad[j], bad[j + 1] = bad[j + 1], bad[j]
            secs.append((bad, False))
            bad = bytearray(good); bad[j + 1] = bad[j]
            secs.append((bad, False))
        if good[60] < 55:
            bad = bytearray(good); bad[rng.randrange(good[60], 55)] = rng.randint(1, 255)
            secs.append((bad, False))
        bad = bytearray(good); bad[55 + rng.randrange(6)] = rng.randint(0, 255)
        secs.append((bad, None))
        bad = bytearray(good); bad[60] = rng.randint(56, 255)
        secs.append((bad, False))
        secs.append((bytearray(rng.randbytes(61)), None))
    hint_codes = [(forward, None)] + [(code, home) for code, through in codes if through]
    taken = dropped = 0
    for n, (sec, known) in enumerate(secs):
        masks = noble_hints(sec)
        assert known is None or (masks is not None) == known, ("hint reference", n)
        want = (1).to_bytes(32, "big") if masks is None else b"".join(m.to_bytes(32, "big") for m in masks)
        for code, at in hint_codes:
            head = rng.randbytes(32) if at is None else tag + rng.randbytes(28)
            got = call(code, head + bytes(sec), None if at is None else "0x" + at.hex())
            assert got == want, ("hints", n, at is None)
        taken += masks is not None
        dropped += masks is None
    print(f"hints: {taken} sections decoded and {dropped} rejected as by hintsNoble, by the forward kernel alone "
          "and through DFQ65X2 and DFQ65G2")

    # 16. The challenge stage of the host of DFQ65X2.
    x2 = bytes.fromhex((KS / "artifacts/DFQ65X2.bin").read_text().strip())[6548:]
    a_k, a_h, a_s, slot = bytes([0x66]) * 20, bytes([0x77]) * 20, bytes([0x88]) * 20, 13600
    kern = bytearray(x2)
    kern[1:33] = a_k.rjust(32, b"\0")
    stage = bytearray(x2)
    pro = (bytes.fromhex("60305f61") + (slot + 32).to_bytes(2, "big") + b"\x37" +       # c~ to slot + 32
           b"\x73" + a_h + b"\x5f" + b"\x73" + a_k + b"\x61" + slot.to_bytes(2, "big") +   # helper, 0, kernel, slot
           bytes.fromhex("6156e156"))                                                      # jump to 22241
    stage[:len(pro)] = pro
    term_word = rng.randbytes(20).rjust(32, b"\0")
    assert stage[22351] == 0x7F
    stage[22352:22384] = term_word
    epi = bytes.fromhex("5b61") + (slot + 2176 - 2144).to_bytes(2, "big") + bytes.fromhex("610860f3")
    assert stage[13182] == 0x5B
    stage[13182:13182 + len(epi)] = epi
    helper_code = bytes.fromhex((KS / "fast/f1600_65.hex").read_text().strip())
    place(a_k, bytes(kern)); place(a_h, helper_code)
    done = refills = 0
    for t in range(2 * args.forward):
        ct = rng.randbytes(48)
        tape = hashlib.shake_256(ct).digest(136)
        signs, acc = int.from_bytes(tape[:8], "little"), []
        for x in tape[8:]:
            if len(acc) < 49 and x <= 207 + len(acc):
                acc.append(x)
        if len(acc) < 49:
            refills += 1
            continue
        dump = call(bytes(stage), ct, "0x" + a_s.hex())
        at = lambda a, n: dump[a - 2144:a - 2144 + n]
        assert at(2144, 32) == term_word and at(2176, 32) == a_h.rjust(32, b"\0"), ("stage addresses", t)
        assert at(2208, 32) == ct[:32] and at(2240, 32) == ct[16:], ("stage challenge words", t)
        # the block of the kernel overwrites the selector word of its own calldata
        K = tag + bytes(28) + at(slot + 2048, 128)
        for i in range(49):
            idx = K[32 + i] if i < 24 else K[72 + i]
            sgn = K[64 + i] if i < 24 else K[104 + i]
            assert idx == (acc[i] ^ 3) + (4 if i < 45 else 0), ("stage index", t, i)
            assert sgn == 8 * (signs >> i & 1), ("stage sign", t, i)
        assert at(slot, 2048) == call(forward, K), ("stage block", t)
        done += 1
    assert done > 0
    print(f"stage: {done} challenge stages of the host of DFQ65X2 form the record of SHAKE256(c~) and place the "
          f"block of the kernel ({refills} skipped: refill)")

    # 17. verify(bytes,bytes32,bytes) of DFQ65X2 from deployment to RETURN (Host/Verify.lean).
    from eth_utils import keccak
    hv = pyrevm.EVM(spec_id="CANCUN")
    who = "0x" + "11" * 20
    a_help = "0x" + "77" * 20
    hv.set_balance(who, 10**20)
    hv.insert_account_info(a_help, pyrevm.AccountInfo(code=helper_code))
    initcode = bytes.fromhex((KS / "artifacts/DFQ65X2.bin").read_text().strip())
    a_impl = hv.deploy(who, initcode + bytes(12) + bytes.fromhex(a_help[2:]), gas=30_000_000)
    deployed = bytes(hv.get_code(a_impl))
    word32 = lambda ha: bytes.fromhex(ha[2:]).rjust(32, b"\0")
    code_end = 24438
    assert deployed[code_end - 2:code_end] == b"\x00\x33" and not any(deployed[code_end:]), "host: end of the runtime"
    a_term = "0x" + deployed[22364:22384].hex()
    # the operands that the constructor writes, at the places that HostCode, RecCode and DispX assume
    himm = {0: word32(a_impl), 152: word32(a_help), 448: word32(a_help), 482: keccak(helper_code), 793: word32(a_help),
           827: keccak(helper_code), 21963: word32(a_help), 21996: word32(a_impl), 22351: word32(a_term)}
    hexpect = bytearray(x2[:code_end])
    for hat, hval in himm.items():
        assert hexpect[hat] == 0x7F and not any(hexpect[hat + 1:hat + 33]), ("host: immutable place", hat)
        hexpect[hat + 1:hat + 33] = hval
    assert deployed[:code_end] == bytes(hexpect), "host: deployed runtime"
    term_code = bytes(hv.get_code(a_term))
    slab_term = bytes.fromhex((KS / "slab/generated/terminal.hex").read_text().strip())
    assert term_code[:len(slab_term)] == slab_term and not any(term_code[len(slab_term):]), "host: terminal kernel"
    for hn in (48, 98, 832):
        hx = rng.randbytes(hn)
        assert bytes(hv.message_call(who, a_help, hx, gas=5_000_000, is_static=True)) == hashlib.shake_256(hx).digest(136), \
            ("host: helper", hn)
    hc = js_host_cases("65d1", args.host)
    hprogs = [bytes.fromhex(p[2:]) for p in hc["programs"]]
    assert len(hprogs) == 4 and len(hprogs[0]) == 22074, "host: key contracts"
    a_keys = ["0x" + bytes([0x30 + i]).hex() * 20 for i in range(4)]
    htr = bytes.fromhex(hc["tr"][2:])
    assert htr == hashlib.shake_256(bytes.fromhex(hc["pk"])).digest(64), "host: tr"
    hv.insert_account_info(a_keys[0], pyrevm.AccountInfo(code=hprogs[0] + b"".join(word32(ha) for ha in a_keys[1:]) + htr))
    for ha, hprog in zip(a_keys[1:], hprogs[1:]):
        hv.insert_account_info(ha, pyrevm.AccountInfo(code=hprog))
    # a proxy that DELEGATECALLs the verifier (slab/random.mjs), with the root key contract in its slot 0,
    # and the verifier itself with the same slot for a direct call
    pslot = int.from_bytes(keccak(b"eip1967.proxy.implementation"), "big") - 1
    a_proxy = "0x" + "99" * 20
    hv.insert_account_info(a_proxy, pyrevm.AccountInfo(code=bytes.fromhex(
        "365f5f375f5f365f7f" + pslot.to_bytes(32, "big").hex() + "545af43d5f5f3e6036573d5ffd5b3d5ff3")))
    hv.insert_account_storage(a_proxy, pslot, int(a_impl, 16))
    hv.insert_account_storage(a_proxy, 0, int(a_keys[0], 16))
    hv.insert_account_storage(a_impl, 0, int(a_keys[0], 16))
    okw, failw = bytes.fromhex("024ad318") + bytes(28), bytes.fromhex("ffffffff") + bytes(28)
    hkinds, hrefill = {}, 0
    for hcase in hc["cases"]:
        hsig, hmsg = bytes.fromhex(hcase["sig"]), bytes.fromhex(hcase["msg"])
        hdata = (bytes.fromhex("024ad318") + (0x60).to_bytes(32, "big") + hmsg + (0x80).to_bytes(32, "big") +
                bytes(32) + len(hsig).to_bytes(32, "big") + hsig + bytes(-len(hsig) % 32))
        hwant = okw if hcase["ok"] else failw
        for hto in (a_proxy, a_impl):
            hgot = bytes(hv.message_call(who, hto, hdata, gas=30_000_000, is_static=True))
            assert hgot == hwant, ("host", hcase["kind"], hto == a_proxy)
        htape, hacc = hashlib.shake_256(hsig[:48]).digest(136), 0
        for hx in htape[8:]:
            hacc += hacc < 49 and hx <= 207 + hacc
        hrefill += hacc < 49
        hkinds[hcase["kind"]] = hkinds.get(hcase["kind"], 0) + (not hcase["ok"])
    assert hkinds["valid"] == 0 and all(hkinds[k] > 0 for k in ("length", "challenge", "response range", "hint count",
                                                             "message")), hkinds
    # verify(bytes,bytes,bytes,bytes): the entry with a context returns the word 1 or 0
    def enc4(parts):
        head, tail = b"", b""
        for part in parts:
            head += (32 * len(parts) + len(tail)).to_bytes(32, "big")
            tail += len(part).to_bytes(32, "big") + part + bytes(-len(part) % 32)
        return bytes.fromhex("067874cf") + head + tail
    ckinds, c800 = {}, 0
    for hcase in hc["ctxCases"]:
        hsig, hmsg, hctx = (bytes.fromhex(hcase[k]) for k in ("sig", "msg", "ctx"))
        hdata = enc4([b"", hmsg, hsig, hctx])
        hwant = (1 if hcase["ok"] else 0).to_bytes(32, "big")
        for hto in (a_proxy, a_impl):
            hgot = bytes(hv.message_call(who, hto, hdata, gas=30_000_000, is_static=True))
            assert hgot == hwant, ("host, context", hcase["kind"], hto == a_proxy)
        c800 += 66 + len(hctx) + len(hmsg) == 800
        ckinds[hcase["kind"]] = ckinds.get(hcase["kind"], 0) + (not hcase["ok"])
    assert ckinds["valid"] == 0 and all(ckinds[k] > 0 for k in ("challenge", "hint count", "message", "context")), ckinds
    assert c800 > 0
    print(f"host: the constructor writes the 9 immutables at the assumed places and creates the slab terminal; on "
          f"{len(hc['cases'])} signatures, verify(bytes,bytes32,bytes) called through a proxy and directly returns the "
          f"word of @noble/post-quantum ({sum(hkinds.values())} rejections, {hrefill} with a refill of the challenge); "
          f"on {len(hc['ctxCases'])} signatures with a context, verify(bytes,bytes,bytes,bytes) returns 1 or 0 as "
          f"@noble/post-quantum decides ({sum(ckinds.values())} rejections, {c800} with a transcript of 800 bytes)")

    # 18. The calls that the host refuses (Host/Revert.lean) and the helper on other input lengths.
    def outcome(to, data, value=0):
        try:
            return ("ret", bytes(hv.message_call(who, to, data, value=value, gas=30_000_000, is_static=value == 0)))
        except RuntimeError as e:
            m = re.fullmatch(r"Revert \{ gas_used: \d+, output: 0x([0-9a-f]*) \}", str(e))
            assert m, str(e)
            return ("rev", bytes.fromhex(m[1]))
    w32 = lambda v: v.to_bytes(32, "big")
    def enc(sel, items):
        """ABI calldata and, for each byte string, the index of its head word and its offset after the selector."""
        head, tail, where = [], b"", []
        for j, (kind, val) in enumerate(items):
            if kind == "w":
                head.append(val)
            else:
                where.append((j, 32 * len(items) + len(tail)))
                head.append(w32(32 * len(items) + len(tail)))
                tail += w32(len(val)) + val + bytes(-len(val) % 32)
        return bytes.fromhex(sel) + b"".join(head) + tail, where
    def broken(sel, items):
        """The calldata that the ABI decoder refuses: one per test, for every byte string."""
        data, where = enc(sel, items)
        out = [data[:4 + 32 * len(items) - 1]]
        put = lambda at, word: data[:at] + word + data[at + 32:]
        for j, off in where:
            out += [put(4 + 32 * j, w32(1 << 64)), put(4 + 32 * j, w32(len(data) - 35)), put(4 + off, w32(1 << 64)),
                    put(4 + off, w32(len(data) - (4 + off + 32) + 1))]
        return data, out
    err = lambda name: ("rev", keccak(name.encode())[:4])
    nothing, refused = ("rev", b""), 0
    hgood = next(c for c in hc["cases"] if c["kind"] == "valid")
    gsig, gmsg = bytes.fromhex(hgood["sig"]), bytes.fromhex(hgood["msg"])
    cgood = next(c for c in hc["ctxCases"] if c["kind"] == "valid")
    csig, cmsg, cctx = (bytes.fromhex(cgood[k]) for k in ("sig", "msg", "ctx"))
    v3 = lambda pk, sig: [("b", pk), ("w", gmsg), ("b", sig)]
    v4 = lambda pk, sig, ctx: [("b", pk), ("b", cmsg), ("b", sig), ("b", ctx)]
    for hto in (a_proxy, a_impl):
        for data in (b"", bytes.fromhex("024ad3"), bytes.fromhex("deadbeef") + bytes(100)):
            assert outcome(hto, data) == nothing, ("refusal: dispatcher", data.hex()[:8])
            refused += 1
        assert outcome(hto, bytes.fromhex("ac7e2e2d")) == ("ret", word32(a_help)), "refusal: getter"
        assert outcome(hto, bytes.fromhex("ac7e2e2d"), value=1) == nothing, "refusal: getter with a value"
        for sel, items, fine in (("218ebfa3", [("b", b"abc")], err("BadKeyLength()")),
                                 ("024ad318", v3(b"", gsig), ("ret", okw)),
                                 ("067874cf", v4(b"", csig, cctx), ("ret", w32(1)))):
            data, bad = broken(sel, items)
            assert outcome(hto, data) == fine, ("refusal: well formed", sel)
            assert outcome(hto, data, value=1) == nothing, ("refusal: value", sel)
            for k, b in enumerate(bad):
                assert outcome(hto, b) == nothing, ("refusal: decoder", sel, k)
            refused += 2 + len(bad)
        # after the decoder, in the order of the code
        assert outcome(hto, enc("024ad318", v3(b"k", gsig[:-1]))[0]) == ("ret", failw), "refusal: length, 3 arguments"
        assert outcome(hto, enc("024ad318", v3(b"k", gsig))[0]) == err("BadPubKeyBlob()"), "refusal: key, 3 arguments"
        assert outcome(hto, enc("067874cf", v4(b"k", csig[:-1], bytes(256)))[0]) == err("InvalidSignatureLength()")
        assert outcome(hto, enc("067874cf", v4(b"k", csig, bytes(256)))[0]) == err("BadPubKeyBlob()")
        assert outcome(hto, enc("067874cf", v4(b"", csig, bytes(256)))[0]) == err("ContextTooLong()")
        refused += 4
    # a helper with another code hash
    hv.insert_account_info(a_help, pyrevm.AccountInfo(code=helper_code + b"\x00"))
    for hto in (a_proxy, a_impl):
        assert outcome(hto, enc("024ad318", v3(b"k", gsig[:-1]))[0]) == ("ret", failw), "refusal: length before helper"
        assert outcome(hto, enc("024ad318", v3(b"k", gsig))[0]) == err("BadHelper()"), "refusal: helper, 3 arguments"
        assert outcome(hto, enc("067874cf", v4(b"k", csig[:-1], bytes(256)))[0]) == err("InvalidSignatureLength()")
        assert outcome(hto, enc("067874cf", v4(b"k", csig, bytes(256)))[0]) == err("BadHelper()"), "refusal: helper"
        refused += 3
    hv.insert_account_info(a_help, pyrevm.AccountInfo(code=helper_code))
    assert outcome(a_proxy, enc("024ad318", v3(b"", gsig))[0]) == ("ret", okw), "refusal: helper restored"
    # the helper: SHAKE256 on every length but 800, the permutation on 800 bytes
    hlens = [n for n in list(range(300)) + [799, 801, 1088] + [rng.randrange(3000) for _ in range(24)] if n != 800]
    for hn in hlens:
        hx = rng.randbytes(hn)
        assert outcome(a_help, hx) == ("ret", hashlib.shake_256(hx).digest(136)), ("helper: length", hn)
    rc = [0x0000000000000001, 0x0000000000008082, 0x800000000000808A, 0x8000000080008000, 0x000000000000808B,
          0x0000000080000001, 0x8000000080008081, 0x8000000000008009, 0x000000000000008A, 0x0000000000000088,
          0x0000000080008009, 0x000000008000000A, 0x000000008000808B, 0x800000000000008B, 0x8000000000008089,
          0x8000000000008003, 0x8000000000008002, 0x8000000000000080, 0x000000000000800A, 0x800000008000000A,
          0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]
    rho = [0, 1, 62, 28, 27, 36, 44, 6, 55, 20, 3, 10, 43, 25, 39, 41, 45, 15, 21, 8, 18, 2, 61, 56, 14]
    m64 = (1 << 64) - 1
    rol = lambda x, n: (x << n | x >> (64 - n)) & m64 if n else x
    def f1600(a):
        for c0 in rc:
            c = [a[x] ^ a[x + 5] ^ a[x + 10] ^ a[x + 15] ^ a[x + 20] for x in range(5)]
            b = [0] * 25
            for x in range(5):
                d = c[(x + 4) % 5] ^ rol(c[(x + 1) % 5], 1)
                for y in range(5):
                    b[y + 5 * ((2 * x + 3 * y) % 5)] = rol(a[x + 5 * y] ^ d, rho[x + 5 * y])
            a = [b[x + 5 * y] ^ (~b[(x + 1) % 5 + 5 * y] & m64 & b[(x + 2) % 5 + 5 * y]) for y in range(5) for x in range(5)]
            a[0] ^= c0
        return a
    for t in range(16):
        lanes = [rng.getrandbits(64) for _ in range(25)] if t else [0] * 25
        assert outcome(a_help, b"".join(map(w32, lanes))) == ("ret", b"".join(map(w32, f1600(lanes)))), ("helper: 800", t)
    print(f"refusals: {refused} calls refused by the host of DFQ65X2 through the proxy and directly end as "
          f"Host/Revert.lean states (revert without data, the four bytes of the error, or the failure word); the "
          f"helper returns SHAKE256[:136] on {len(hlens)} input lengths other than 800 and Keccak-f[1600] on 16 "
          f"states of 800 bytes")

    # 19. The sponge specification of the host and the permutation of the tests (Host/Sponge.lean, Host/Keccak.lean).
    sp_lens = [0, 1, 7, 8, 9, 135, 136, 137, 271, 272, 273, 680, 799, 800, 801, 1088] + \
        [rng.randrange(1400) for _ in range(8)]
    helper_k = 0
    for hn in sp_lens:
        hx = rng.randbytes(hn)
        for ho in (1, 64, 136):
            assert ask(f"shakep:{hx.hex()}:{ho}") == hashlib.shake_256(hx).digest(ho).hex(), ("shakeP", hn, ho)
        if hn != 800:       # `shake` of HostEnv for the helper shakeK of Host/ShakeLink.lean
            assert outcome(a_help, hx) == ("ret", bytes.fromhex(ask(f"shakep:{hx.hex()}:136"))), ("shakeK", hn)
            helper_k += 1
    for t in range(16):
        lanes = [rng.getrandbits(64) for _ in range(25)] if t else [0] * 25
        st800 = b"".join(map(w32, lanes))
        assert outcome(a_help, st800) == ("ret", bytes.fromhex(ask(f"keccak:{st800.hex()}"))), ("keccakF", t)
    print(f"sponge: shakeP keccakF of Lean returns SHAKE256 of hashlib on {3 * len(sp_lens)} cases ({len(sp_lens)} input "
          f"lengths, 1, 64 and 136 bytes of output); the helper in revm returns shakeK of Lean on {helper_k} inputs and "
          f"keccakF of Lean on 16 states of 800 bytes")

    # 20. The refill of the challenge (Host/RfRun.lean, Host/Refill.lean, Host/Full.lean) and its tape.
    tape_cases = 0
    for hn in (48, 0, 1, 135, 136, 137, 300):
        hx = rng.randbytes(hn)
        for nb in (0, 1, 3):
            assert ask(f"tape:{hx.hex()}:{nb}") == hashlib.shake_256(hx).digest(136 * (nb + 1)).hex(), ("tapeN", hn, nb)
            tape_cases += 1
    # a helper with a table: the answer stored under the hash of the calldata, the real helper otherwise
    def asm(items):
        pos, labels = 0, {}
        for it in items:
            if isinstance(it, tuple):
                if it[0] == "label":
                    labels[it[1]] = pos
                else:
                    pos += 3
            else:
                pos += len(bytes.fromhex(it))
        out = b""
        for it in items:
            if isinstance(it, tuple):
                if it[0] == "push":
                    out += b"\x61" + labels[it[1]].to_bytes(2, "big")
            else:
                out += bytes.fromhex(it)
        return out
    tab_code = asm(["365f5f37", "365f20", "8054", "80", ("push", "found"), "57", "5050",
                    "5f5f365f73" + a_help[2:] + "5afa", "15", ("push", "fail"), "57", "3d5f5f3e", "3d5ff3",
                    ("label", "fail"), "5b5f5ffd",
                    ("label", "found"), "5b5f",
                    ("label", "loop"), "5b", "8181", "10", "15", ("push", "done"), "57",
                    "80", "6005", "1c", "83", "01", "6001", "01", "54", "81", "52", "6020", "01", ("push", "loop"), "56",
                    ("label", "done"), "5b", "50", "5f", "f3"])
    a_tab, a_impl2, a_proxy2 = "0x" + "78" * 20, "0x" + "79" * 20, "0x" + "9a" * 20
    hv.insert_account_info(a_tab, pyrevm.AccountInfo(code=tab_code))
    # the constructor takes the helpers of its list only (BadHelper), so the deployed runtime is placed at a second
    # address with the operands of the helper and of its own address replaced
    try:
        hv.deploy(who, initcode + bytes(12) + bytes.fromhex(a_tab[2:]), gas=30_000_000)
        raise AssertionError("refill: the constructor took the table helper")
    except RuntimeError as e:
        assert "output: 0x49b2b89a" in str(e), str(e)
    patched = bytearray(deployed)
    for hats, hold, hnew in (((152, 448, 793, 21963), word32(a_help), word32(a_tab)),
                             ((482, 827), keccak(helper_code), keccak(tab_code)),
                             ((0, 21996), word32(a_impl), word32(a_impl2))):
        for hat in hats:
            assert patched[hat] == 0x7F and patched[hat + 1:hat + 33] == hold, ("refill: operand", hat)
            patched[hat + 1:hat + 33] = hnew
    hv.insert_account_info(a_impl2, pyrevm.AccountInfo(code=bytes(patched)))
    hv.insert_account_info(a_proxy2, pyrevm.AccountInfo(code=bytes.fromhex(
        "365f5f375f5f365f7f" + pslot.to_bytes(32, "big").hex() + "545af43d5f5f3e6036573d5ffd5b3d5ff3")))
    hv.insert_account_storage(a_proxy2, pslot, int(a_impl2, 16))
    hv.insert_account_storage(a_proxy2, 0, int(a_keys[0], 16))
    hv.insert_account_storage(a_impl2, 0, int(a_keys[0], 16))
    for hn in (48, 98, 832):        # without a table entry the helper is the real one
        hx = rng.randbytes(hn)
        assert outcome(a_tab, hx) == ("ret", hashlib.shake_256(hx).digest(136)), ("refill: table helper", hn)
    def table(key, val):
        hk = int.from_bytes(keccak(key), "big")
        hv.insert_account_storage(a_tab, hk, len(val))
        for k in range(0, len(val), 32):
            hv.insert_account_storage(a_tab, (hk + 1 + k // 32) % (1 << 256), int.from_bytes(val[k:k + 32].ljust(32, b"\0"), "big"))
    def force_refill(ct, fillers, spoil=False):
        """The table for c̃: the first block without a candidate that a draw accepts, then the blocks that
        the host reads after each permutation of its state."""
        ts = hashlib.shake_256(ct).digest(8 + 136 * 4)
        table(ct, ts[:8] + b"\xff" * 128)
        blk = bytearray(136)
        blk[:len(ct)] = ct
        blk[len(ct)] ^= 0x1F
        blk[135] ^= 0x80
        st = f1600([int.from_bytes(blk[8 * i:8 * i + 8], "little") for i in range(17)] + [0] * 8)
        blocks = [b"\xff" * 136] * fillers + [ts[8 + 136 * t:8 + 136 * (t + 1)] for t in range(4)]
        if spoil:
            blocks[fillers] = bytes(reversed(blocks[fillers]))
        prev = b"".join(map(w32, st))
        for j, b_ in enumerate(blocks):
            nxt = b"".join(map(w32, [int.from_bytes(b_[8 * i:8 * i + 8], "little") for i in range(17)] + [0] * 7 + [j + 1]))
            table(prev, nxt)
            prev = nxt
    rf3 = rf4 = rf800 = rfrej = 0
    for hi, hcase in enumerate(hc["cases"]):
        hsig, hmsg = bytes.fromhex(hcase["sig"]), bytes.fromhex(hcase["msg"])
        force_refill(hsig[:48], hi % 3)
        hdata = (bytes.fromhex("024ad318") + (0x60).to_bytes(32, "big") + hmsg + (0x80).to_bytes(32, "big") +
                 bytes(32) + len(hsig).to_bytes(32, "big") + hsig + bytes(-len(hsig) % 32))
        for hto in (a_proxy2, a_impl2):
            assert outcome(hto, hdata) == ("ret", okw if hcase["ok"] else failw), ("refill", hcase["kind"], hto == a_proxy2)
        rf3 += 1
        rfrej += not hcase["ok"]
    for hi, hcase in enumerate(hc["ctxCases"]):
        hsig, hmsg, hctx = (bytes.fromhex(hcase[k]) for k in ("sig", "msg", "ctx"))
        force_refill(hsig[:48], hi % 3)
        for hto in (a_proxy2, a_impl2):
            assert outcome(hto, enc4([b"", hmsg, hsig, hctx])) == ("ret", (1 if hcase["ok"] else 0).to_bytes(32, "big")), \
                ("refill, context", hcase["kind"], hto == a_proxy2)
        rf4 += 1
        rf800 += 66 + len(hctx) + len(hmsg) == 800
        rfrej += not hcase["ok"]
    # the answer depends on the blocks that the refill reads
    hcase = next(x for x in hc["cases"] if x["kind"] == "valid")
    hsig, hmsg = bytes.fromhex(hcase["sig"]), bytes.fromhex(hcase["msg"])
    hdata = (bytes.fromhex("024ad318") + (0x60).to_bytes(32, "big") + hmsg + (0x80).to_bytes(32, "big") +
             bytes(32) + len(hsig).to_bytes(32, "big") + hsig + bytes(-len(hsig) % 32))
    force_refill(hsig[:48], 1, spoil=True)
    assert outcome(a_impl2, hdata) == ("ret", failw), "refill: a block of the table replaced"
    force_refill(hsig[:48], 1)
    assert outcome(a_impl2, hdata) == ("ret", okw), "refill: the block restored"
    assert rf800 > 0
    print(f"refill: with a helper whose answer on c~ holds no candidate that the draw of index 207 accepts, {rf3} signatures sent to "
          f"verify(bytes,bytes32,bytes) and {rf4} to verify(bytes,bytes,bytes,bytes), through a proxy and directly, "
          f"take the refill of the challenge over one to three more blocks and get the word of @noble/post-quantum "
          f"({rfrej} rejections, {rf800} with a transcript of 800 bytes); tapeN of Lean is SHAKE256 of hashlib on "
          f"{tape_cases} cases")

    # 6. Terminal kernel, Lean model against revm.
    for t in range(args.terminal):
        data = rng.randbytes(12288) if t % 2 else b"".join(
            fwd_response([rng.randint(LO, HI) for _ in range(256)]) for _ in range(5)) + fwd_challenge(*ball(rng), False)
        assert ask(f"exec:{term.hex()}:{data.hex()}") == call(term, data).hex(), ("terminal", t)
    print(f"terminal: {args.terminal} executions identical between the Lean EVM model and revm")

    # 7. Full chain.
    for t in range(args.chain):
        k, i = t % len(pks), t % 6
        fields = [[rng.randint(LO, HI) for _ in range(256)] for _ in range(5)]
        c, rec = ball(rng)
        tdata = b"".join(fwd_response(f) for f in fields) + fwd_challenge(c, rec, t % 2 == 1)
        out = call(term, tdata)
        assert len(out) == 11272
        row = bytearray(rng.randbytes(18480))
        row[7208:15400] = out[3080:11272]
        row[15400:18480] = out[:3080]
        z = [[x % Q for x in ntt([Q + G1 - f for f in col])] for col in fields]
        chat = [x % Q for x in ntt(c)]
        zs = b"".join(x.to_bytes(4, "big") for col in z for x in col).hex()
        cs = b"".join(x.to_bytes(4, "big") for x in chat).hex()
        want = ask(f"spec:{pks[k]}:{i}:{zs}:{cs}")
        assert call(bytes.fromhex(progs[k][i]), bytes(row)).hex() == want, ("chain", t)
    print(f"chain: {args.chain} forward, terminal and row executions match row_after_terminal")

    # 8. Inverse kernel, Lean model against revm.
    inv = bytes.fromhex((KS / "fast/inverse.hex").read_text().strip())
    for t in range(args.inverse):
        if t % 4 == 3:
            data = rng.randbytes(2104)
        else:
            data = bytearray(rng.randbytes(2104))
            for n in range(64):
                lanes = [rng.randrange(Q) if t % 4 == 0 else (0 if t % 4 == 1 else Q - 1) for _ in range(4)]
                data[24 + 32 * n:56 + 32 * n] = sum(v << (64 * l) for l, v in enumerate(lanes)).to_bytes(32, "big")
            data = bytes(data)
        out = call(inv, data)
        assert len(out) == 128 and ask(f"exec:{inv.hex()}:{data.hex()}") == out.hex(), ("inverse", t)
    print(f"inverse: {args.inverse} executions identical between the Lean EVM model and revm")

    # 10. Slab key compiler.
    spks = pks[:args.slab_keys]
    shapes = {1: js_slabs(spks, "key.mjs"), 2: js_slabs(spks, "keyg.mjs")}
    for units, progs_u in shapes.items():
        for pk, want in zip(spks, progs_u, strict=True):
            assert len(want) == 4 // units
            assert ask(f"slabimage:{pk}:{units}").split() == want, ("slabimage", units, pk[:16])
    print(f"slabimage: {4 * len(spks)} and {2 * len(spks)} key contracts from {len(spks)} keys identical to "
          "slab/key.mjs and slab/keyg.mjs")

    # 11 and 12. Slab terminal and key contracts: Lean model against revm, and the chain against slabspec.
    sterm = bytes.fromhex((KS / "slab/generated/terminal.hex").read_text().strip())
    execs = 0
    for t in range(args.slab_chain):
        k = t % len(spks)
        fields = [[rng.randint(LO, HI) for _ in range(256)] for _ in range(5)]
        if t == 0:
            fields = [[LO] * 256 for _ in range(5)]
        elif t == 1:
            fields = [[HI] * 256 for _ in range(5)]
        c, rec = ball(rng)
        tdata = b"".join(fwd_response(f) for f in fields) + fwd_challenge(c, rec, t % 2 == 1)
        records = call(sterm, tdata)
        assert len(records) == 13248
        assert ask(f"exec:{sterm.hex()}:{tdata.hex()}") == records.hex(), ("slab terminal", t)
        rnd = rng.randbytes(12288)
        assert ask(f"exec:{sterm.hex()}:{rnd.hex()}") == call(sterm, rnd).hex(), ("slab terminal, random", t)
        execs += 2
        z = [[x % Q for x in ntt([Q + G1 - f for f in col])] for col in fields]
        chat = [x % Q for x in ntt(c)]
        zs = b"".join(x.to_bytes(4, "big") for col in z for x in col).hex()
        cs = b"".join(x.to_bytes(4, "big") for x in chat).hex()
        want = bytes.fromhex(ask(f"slabspec:{spks[k]}:{zs}:{cs}"))
        assert len(want) == 6 * 64 * 32
        for units, progs_u in shapes.items():
            size = 3312 * units
            for cc, prog in enumerate(progs_u[k]):
                code = bytes.fromhex(prog)
                data = records[size * cc:size * (cc + 1)]
                out = call(code, data)
                assert len(out) == size - 80
                if (t + cc) % 3 == 0:
                    assert ask(f"exec:{code.hex()}:{data.hex()}") == out.hex(), ("slab", t, units, cc)
                    rnd = rng.randbytes(size)
                    assert ask(f"exec:{code.hex()}:{rnd.hex()}") == call(code, rnd).hex(), ("slab, random", t, units, cc)
                    execs += 2
                for u in range(units):
                    for r in range(6):
                        for m in range(16):
                            n = 16 * (units * cc + u) + m
                            at = 3312 * u + 544 * r + 32 * m
                            assert out[at:at + 32] == want[32 * (64 * r + n):32 * (64 * r + n) + 32], \
                                ("slab chain", t, units, cc, u, r, m)
    print(f"slab exec: {execs} executions of the slab terminal and of key contracts identical between "
          "the Lean EVM model and revm")
    print(f"slab chain: {args.slab_chain} forward, slab terminal and key contract executions of both shapes "
          "match slab_word and slab_quartet")


if __name__ == "__main__":
    main()
