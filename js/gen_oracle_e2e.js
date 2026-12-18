// SPDX-License-Identifier: MIT
// End-to-end vectors of test/oracle_e2e.t.sol: noble post-quantum signatures for
// ML-DSA-44, 65 and 87, with mutated variants and noble's verdict for each.
// Run from the repository root: node js/gen_oracle_e2e.js
// Deterministic (seeded keys and signing randomness). The variants are cross-checked
// against the independent Python model by pythonref/oracle/check_e2e.py.
//
// Each variant is one uint256 (low bits first):
//   [0,16) signature index   [16,32) sig position 1   [32,40) its new byte
//   [40,56) sig position 2   [56,64) its new byte     [64,80) message position
//   [80,88) message xor      [88,96) 1 = context changed to (ctx || 00)[:255]
//   [96,104) expected verdict [104,112) 1 = also run the bytes32 entry
// Position 0xffff means no change.
import { ml_dsa44, ml_dsa65, ml_dsa87 } from '@noble/post-quantum/ml-dsa.js';
import { createHash } from 'node:crypto';
import { mkdirSync, writeFileSync } from 'node:fs';
import { publicKeyToBlob65 } from './mldsa65.js';
import { publicKeyToBlob87 } from './mldsa87.js';
import { ntt, polyShiftD } from './ntt_mldsa.js';
import { decodePublicKey, recoverAhat, compact_poly_256 } from './utils_mldsa.js';

const OUT = 'test/KAT/oracle';
const H = (tag, n) => createHash('shake256', { outputLength: n }).update(tag).digest();
const hex = (b) => '0x' + Buffer.from(b).toString('hex');
const word = (x) => BigInt(x).toString(16).padStart(64, '0');

function blob44(pk) {
  const { rho, t1, tr } = decodePublicKey(pk);
  const polys = [...recoverAhat(rho, 4, 4).flat(), ...t1.map((p) => ntt(polyShiftD(p)))];
  return '0x' + polys.map((p) => word(32) + compact_poly_256(p, 32).map(word).join('')).join('') + word(64) + Buffer.from(tr).toString('hex');
}

const LEVELS = {
  44: { alg: ml_dsa44, blob: blob44, ct: 32, z: 2304, omega: 80, k: 4 },
  65: { alg: ml_dsa65, blob: publicKeyToBlob65, ct: 48, z: 3200, omega: 55, k: 6 },
  87: { alg: ml_dsa87, blob: publicKeyToBlob87, ct: 64, z: 4480, omega: 75, k: 8 },
};

// [message length, context length]: hash-sized, empty, the SHAKE256 rate
// (transcript of 135/136/137 bytes), the 800-byte transcript that the helper
// would otherwise read as a raw state (with and without context), long inputs.
const SHAPES = [[32, 0], [0, 0], [1, 0], [33, 5], [69, 0], [70, 0], [71, 0], [69, 1],
  [734, 0], [733, 1], [600, 134], [733, 0], [735, 0], [1000, 255], [4096, 17]];

mkdirSync(OUT, { recursive: true });
for (const [lvl, P] of Object.entries(LEVELS)) {
  const { alg } = P;
  const { publicKey, secretKey } = alg.keygen(H(`ZKNOX oracle e2e key ${lvl}`, 32));
  const sigLen = P.ct + P.z + P.omega + P.k;
  const sigs = [], msgs = [], ctxs = [], variants = [];
  let accepted = 0;
  const push = (s, msg, ctx, sig, { p1 = 0xffff, b1 = 0, p2 = 0xffff, b2 = 0, mp = 0xffff, mx = 0, cx = 0 } = {}) => {
    const m = Uint8Array.from(msg);
    if (mp !== 0xffff) m[mp] ^= mx;
    const c = cx ? Uint8Array.from([...ctx, 0]).subarray(0, Math.min(255, ctx.length + 1)) : ctx;
    const t = Uint8Array.from(sig);
    if (p1 !== 0xffff) t[p1] = b1;
    if (p2 !== 0xffff) t[p2] = b2;
    const ok = alg.verify(t, m, publicKey, { context: c });
    const mode = msg.length === 32 && ctx.length === 0 && !cx ? 1 : 0;
    const v = BigInt(s) | BigInt(p1) << 16n | BigInt(b1) << 32n | BigInt(p2) << 40n | BigInt(b2) << 56n
      | BigInt(mp) << 64n | BigInt(mx) << 80n | BigInt(cx) << 88n | BigInt(ok ? 1 : 0) << 96n | BigInt(mode) << 104n;
    variants.push('0x' + v.toString(16).padStart(64, '0'));
    if (ok) accepted++;
  };
  SHAPES.forEach(([mlen, clen], s) => {
    const msg = H(`ZKNOX oracle e2e msg ${lvl} ${s}`, mlen + 1).subarray(0, mlen);
    const ctx = H(`ZKNOX oracle e2e ctx ${lvl} ${s}`, clen + 1).subarray(0, clen);
    // Deterministic and hedged signing, the hedge derived from a seed.
    const extraEntropy = s % 2 ? H(`ZKNOX oracle e2e rnd ${lvl} ${s}`, 32) : false;
    const sig = alg.sign(msg, secretKey, { context: ctx, extraEntropy });
    if (sig.length !== sigLen) throw new Error('signature length');
    sigs.push(Buffer.from(sig)); msgs.push(hex(msg)); ctxs.push(hex(ctx));
    const r = H(`ZKNOX oracle e2e mut ${lvl} ${s}`, 64);
    const flip = (lo, hi, j) => { const p = lo + (r.readUInt16LE(2 * j) % (hi - lo)); return { p1: p, b1: sig[p] ^ (1 << (r[40 + j] % 8)) }; };
    const h0 = P.ct + P.z;
    push(s, msg, ctx, sig);                                   // genuine
    push(s, msg, ctx, sig, flip(0, P.ct, 0));                 // one bit of c~
    push(s, msg, ctx, sig, flip(P.ct, h0, 1));                // one bit of z
    push(s, msg, ctx, sig, flip(h0, sigLen, 2));              // one bit of h
    const w = sig[sigLen - 1];                                // hint weight
    if (w >= 2 && (s % 2 || w === P.omega)) push(s, msg, ctx, sig, { p1: h0, b1: sig[h0 + 1], p2: h0 + 1, b2: sig[h0] });
    else if (w < P.omega) push(s, msg, ctx, sig, { p1: h0 + w, b1: 1 + (r[50] % 255) });
    if (mlen > 0) push(s, msg, ctx, sig, { mp: r.readUInt16LE(52) % mlen, mx: 1 << (r[54] % 8) });
    push(s, msg, ctx, sig, { cx: 1 });                        // context changed
  });
  const out = { level: Number(lvl), blob: P.blob(publicKey), pk: hex(publicKey), sigLen, sigs: hex(Buffer.concat(sigs)), msgs, ctxs, variants };
  writeFileSync(`${OUT}/e2e${lvl}.json`, JSON.stringify(out) + '\n');
  console.log(`e2e${lvl}: ${variants.length} variants, noble accepts ${accepted}`);
}
