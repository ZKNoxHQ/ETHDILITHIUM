// SPDX-License-Identifier: MIT
// Generate public test data independent of the original 100 signed digests.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { createRequire } from 'node:module';
import { bytesToHex, expandPublicKey65, encodePublicKey65 } from '../../js/mldsa65.js';

const require = createRequire(new URL('../../js/package.json', import.meta.url));
const { ml_dsa65 } = require('@noble/post-quantum/ml-dsa.js');
const seed = label => createHash('sha256').update('ETHDILITHIUM/ML-DSA-65/bench/' + label).digest();

for (let key = 0; key < 32; key++) {
  const { publicKey, secretKey } = ml_dsa65.keygen(seed('key/' + key));
  const blob = encodePublicKey65(expandPublicKey65(publicKey));
  const samples = [];
  for (let i = 0; i < 32; i++) {
    const digest = seed('digest/' + key + '/' + i);
    const sig = ml_dsa65.sign(digest, secretKey, { extraEntropy: false });
    assert(ml_dsa65.verify(sig, digest, publicKey));
    samples.push([bytesToHex(digest), bytesToHex(sig)]);
  }
  console.log(JSON.stringify({ key, blob, samples }));
}
