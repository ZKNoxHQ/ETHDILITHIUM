// SPDX-License-Identifier: MIT
// Run from the repository root with node js/gen_test_vectors44.js [count].
// Uses the same Dilithium2 .rsp as test/dilithiumKATS.t.sol, with FIPS 204
// signatures checked independently by noble. Only public test data is written.
import { readFileSync, writeFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import { ml_dsa44 } from '@noble/post-quantum/ml-dsa.js';
import { keccak_256 } from '@noble/hashes/sha3.js';
import { parseRsp } from './kat_rsp.js';
import { ntt, polyShiftD } from './ntt_mldsa.js';
import { decodePublicKey, recoverAhat, compact_poly_256 } from './utils_mldsa.js';
import { bytesToHex } from './mldsa65.js';

const source = 'pythonref/assets/PQCsignKAT_Dilithium2.rsp';
const rsp = parseRsp(readFileSync(source, 'utf8'));
const count = Number(process.argv[2] ?? 100);
assert(Number.isInteger(count) && count > 0 && count <= rsp.length);
const word = (x) => BigInt(x).toString(16).padStart(64, '0');

function expand44(pk) {
  const { rho, t1, tr } = decodePublicKey(pk);
  const aHat = recoverAhat(rho, 4, 4);
  const t1Hat = t1.map((p) => ntt(polyShiftD(p)));
  const polys = [...aHat.flat(), ...t1Hat];
  const body = polys.map((p) => word(32) + compact_poly_256(p, 32).map(word).join('')).join('');
  const blob = '0x' + body + word(64) + bytesToHex(tr).slice(2);
  assert.equal(blob.length, 2 + 21216 * 2);
  return { blob, tr: bytesToHex(tr) };
}

const vectors = rsp.slice(0, count).map((v, tcId) => {
  assert.equal(v.count, tcId);
  assert.equal(v.msg.length, v.mlen);
  assert.equal(v.sm.length, 2420 + v.mlen);
  assert.deepEqual(v.sm.slice(2420), v.msg);
  const sig = v.sm.slice(0, 2420);
  assert(ml_dsa44.verify(sig, v.msg, v.pk), 'KAT ' + tcId);
  return {
    name: 'PQCsignKAT_Dilithium2.rsp count ' + tcId,
    source, tcId, pk: bytesToHex(v.pk), ...expand44(v.pk),
    msg: bytesToHex(v.msg), ctx: '0x', sig: bytesToHex(sig), valid: true,
  };
});

const hash = keccak_256(new TextEncoder().encode('ZKNOX ML-DSA-44 hash32 test vector'));
const sig = ml_dsa44.sign(hash, rsp[0].sk, { extraEntropy: false });
assert(ml_dsa44.verify(sig, hash, rsp[0].pk));
const hash32 = { key: vectors[0].name, hash: bytesToHex(hash), sig: bytesToHex(sig) };
const v = vectors[0];
const kat0 = { source: v.name, pk: v.pk, blob: v.blob, tr: v.tr, msg: v.msg, sig: v.sig };
writeFileSync('test/KAT/mldsa44_vectors.json', JSON.stringify({ count, hash32, vectors }, null, 1));
writeFileSync('test/KAT/mldsa44_kat0.json', JSON.stringify(kat0, null, 1));
console.log('ML-DSA-44 signatures verified by noble:', count, 'KATs and one bytes32 fixture');
