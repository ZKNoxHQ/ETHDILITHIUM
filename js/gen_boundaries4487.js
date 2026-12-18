// SPDX-License-Identifier: MIT
// Run with node js/gen_boundaries4487.js in a scratch copy after regenerating
// the ML-DSA-44 and ML-DSA-87 .rsp test vectors. Reuse each level's KAT0 key.
import { readFileSync, writeFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import { ml_dsa44, ml_dsa87 } from '@noble/post-quantum/ml-dsa.js';
import { parseRsp } from './kat_rsp.js';
import { bytesToHex } from './mldsa65.js';

const pattern = (n, tag) => Uint8Array.from({ length: n }, (_, i) => (tag + i * 17) & 255);
// The transcript for mu is tr (64) || 0 || len(ctx) || ctx || msg.
// Test both sides of 136 and 800 bytes, plus long messages and max context.
const lengths = [
  [0, 0], [0, 255], [31, 1], [32, 0], [33, 0], [69, 0], [70, 0], [71, 0],
  [206, 0], [733, 0], [734, 0], [735, 0], [479, 255], [733, 1], [4096, 255],
];

for (const [level, dsa, source] of [
  [44, ml_dsa44, 'pythonref/assets/PQCsignKAT_Dilithium2.rsp'],
  [87, ml_dsa87, 'test/KAT/PQCsignKAT_Dilithium5.rsp'],
]) {
  const { pk, sk } = parseRsp(readFileSync(source, 'utf8'))[0];
  const base = 'test/KAT/mldsa' + level;
  const kat = JSON.parse(readFileSync(base + '_kat0.json', 'utf8'));
  assert.equal(bytesToHex(pk), kat.pk);
  const file = base + '_vectors.json';
  const cases = JSON.parse(readFileSync(file, 'utf8'));
  cases.vectors = cases.vectors.filter((v) => !v.name.startsWith('boundary '));
  for (const [mlen, clen] of lengths) {
    const msg = pattern(mlen, 18);
    const ctx = pattern(clen, 37);
    const sig = dsa.sign(msg, sk, { context: ctx, extraEntropy: false });
    for (const valid of [true, false]) {
      if (!valid) {
        if (clen) ctx[clen - 1] ^= 128;
        else if (mlen) msg[mlen - 1] ^= 128;
        else sig[0] ^= 128;
      }
      assert.equal(dsa.verify(sig, msg, pk, { context: ctx }), valid);
      const name = `boundary M=${mlen} ctx=${clen} absorb=${66 + mlen + clen} ${valid ? 'valid' : 'modified'}`;
      cases.vectors.push({
        name, blob: kat.blob, msg: bytesToHex(msg), ctx: bytesToHex(ctx), sig: bytesToHex(sig), valid,
      });
    }
  }
  cases.count = cases.vectors.length;
  writeFileSync(file, JSON.stringify(cases));
  console.log(`ML-DSA-${level}: ${lengths.length} boundary pairs checked, ${cases.count} vectors total`);
}
