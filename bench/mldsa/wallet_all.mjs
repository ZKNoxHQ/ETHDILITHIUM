// Copyright (C) 2026 - ZKNOX
// SPDX-License-Identifier: MIT
// From the repository root, run node bench/mldsa/wallet_all.mjs.
// Pair each original .rsp signature with a fresh deterministic signature of
// the Keccak-256 digest of the same message, using the same public test key.
// Check 15 valid and 15 modified transcript boundary cases per level.
// The resulting JSON files contain only public data.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { basename } from 'node:path';
import { parseRsp } from '../../js/kat_rsp.js';
import { bytesToHex, expandPublicKey65, encodePublicKey65 } from '../../js/mldsa65.js';
import { expandPublicKey87, encodePublicKey87 } from '../../js/mldsa87.js';
import { ntt, polyShiftD } from '../../js/ntt_mldsa.js';
import { decodePublicKey, recoverAhat, compact_poly_256 } from '../../js/utils_mldsa.js';

const require = createRequire(new URL('../../js/package.json', import.meta.url));
const { keccak_256 } = require('@noble/hashes/sha3.js');
const { ml_dsa44, ml_dsa65, ml_dsa87 } = require('@noble/post-quantum/ml-dsa.js');

// Match the on-chain encoding used in js/gen_test_vectors44.js.
function blob44(pk) {
  const { rho, t1, tr } = decodePublicKey(pk);
  const polys = [...recoverAhat(rho, 4, 4).flat(), ...t1.map((p) => ntt(polyShiftD(p)))];
  const word = (x) => BigInt(x).toString(16).padStart(64, '0');
  const body = polys.map((p) => word(32) + compact_poly_256(p, 32).map(word).join('')).join('');
  return '0x' + body + word(64) + bytesToHex(tr).slice(2);
}

// Reuse KAT 0 for each level, as in js/gen_boundaries4487.js. The 66-byte
// prefix before ctx and msg brings these inputs to the SHAKE256 rate (136)
// and the helper's special 800-byte entry point and their neighbours.
function boundaries(dsa, { pk, sk }, blob) {
  const lengths = [
    [0, 0], [0, 255], [31, 1], [32, 0], [33, 0], [69, 0], [70, 0], [71, 0],
    [206, 0], [733, 0], [734, 0], [735, 0], [479, 255], [733, 1], [4096, 255],
  ];
  const pattern = (n, tag) => Uint8Array.from({ length: n }, (_, i) => (tag + i * 17) & 255);
  const cases = [];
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
      const name = `boundary M=${mlen} ctx=${clen} absorb=${66 + mlen + clen} ${valid ? 'valid' : 'modified'}`;
      assert.equal(dsa.verify(sig, msg, pk, { context: ctx }), valid, name);
      cases.push({ name, blob, msg: bytesToHex(msg), ctx: bytesToHex(ctx), sig: bytesToHex(sig), valid });
    }
  }
  assert.equal(new Set(cases.map((v) => v.name)).size, 30);
  return cases;
}

const params = [
  [44, 'pythonref/assets/PQCsignKAT_Dilithium2.rsp', ml_dsa44, 2420, 21216, blob44],
  [65, 'test/KAT/PQCsignKAT_Dilithium3.rsp', ml_dsa65, 3309, 38112, (pk) => encodePublicKey65(expandPublicKey65(pk))],
  [87, 'test/KAT/PQCsignKAT_Dilithium5.rsp', ml_dsa87, 4627, 67680, (pk) => encodePublicKey87(expandPublicKey87(pk))],
];

for (const [level, source, dsa, sigLength, keyLength, expand] of params) {
  const records = parseRsp(readFileSync(source, 'utf8'));
  assert.equal(records.length, 100);
  const wallet = [];
  const vectors = records.map(({ count, msg, mlen, pk, sk, sm, smlen }, tcId) => {
    const name = `${basename(source)} count ${tcId}`;
    assert.equal(count, tcId);
    assert.equal(mlen, 33 * (count + 1));
    assert.equal(msg.length, mlen);
    assert.equal(smlen, sigLength + mlen);
    assert.equal(sm.length, smlen);
    assert.deepEqual(sm.slice(sigLength), msg);
    const sig = sm.slice(0, sigLength);
    assert(dsa.verify(sig, msg, pk), name);
    const blob = expand(pk);
    assert.equal(blob.length, 2 * keyLength + 2);

    const hash = keccak_256(msg);
    const digestSig = dsa.sign(hash, sk, { extraEntropy: false });
    assert.equal(digestSig.length, sigLength);
    assert(dsa.verify(digestSig, hash, pk), 'Digest of ' + name);
    wallet.push({ count, hash: bytesToHex(hash), sig: bytesToHex(digestSig) });
    return {
      name, source, tcId, pk: bytesToHex(pk), blob,
      msg: bytesToHex(msg), ctx: '0x', sig: bytesToHex(sig), valid: true,
    };
  });

  const folder = `out/inputs/${level}`;
  mkdirSync(folder, { recursive: true });
  const calls = JSON.stringify(wallet);
  const sha256 = createHash('sha256').update(calls).digest('hex');
  // Byte-for-byte match to the pass 16 bench/mldsa/wallet65.mjs output.
  if (level === 65) assert.equal(sha256, '3c1c6a6c2175f23909943533019f90ea7058bf4e9b3def591a4b7d130029e134');
  writeFileSync(`${folder}/mldsa${level}_vectors.json`, JSON.stringify({ count: vectors.length, vectors }));
  writeFileSync(`${folder}/wallet${level}.json`, calls);
  console.log(`ML-DSA-${level} checked 100 original KATs and 100 signed digests. Wallet SHA-256 ${sha256}`);
  const pairs = boundaries(dsa, records[0], vectors[0].blob);
  writeFileSync(`${folder}/boundaries.json`, JSON.stringify(pairs));
  console.log(`ML-DSA-${level} checked ${pairs.length / 2} boundary pairs.`);
}
