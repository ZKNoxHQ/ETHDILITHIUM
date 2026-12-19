// SPDX-License-Identifier: MIT
// Generate public test data independent of the original 100 signed digests.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { createRequire } from 'node:module';
import { bytesToHex, expandPublicKey65, encodePublicKey65 } from '../../js/mldsa65.js';

import { expandPublicKey87, encodePublicKey87 } from '../../js/mldsa87.js';
import { blob44 } from './blob44.mjs';
const require = createRequire(new URL('../../js/package.json', import.meta.url));
const level = Number(process.argv[2] ?? 65);
assert([44,65,87].includes(level));
const dsa = require('@noble/post-quantum/ml-dsa.js')['ml_dsa' + level];
const expand = {44: blob44, 65: pk => encodePublicKey65(expandPublicKey65(pk)),
                87: pk => encodePublicKey87(expandPublicKey87(pk))}[level];
const seed = label => createHash('sha256').update('ETHDILITHIUM/ML-DSA-' + level + '/bench/' + label).digest();

for (let key = 0; key < 32; key++) {
  const { publicKey, secretKey } = dsa.keygen(seed('key/' + key));
  const blob = expand(publicKey);
  const samples = [];
  for (let i = 0; i < 32; i++) {
    const digest = seed('digest/' + key + '/' + i);
    const sig = dsa.sign(digest, secretKey, { extraEntropy: false });
    assert(dsa.verify(sig, digest, publicKey));
    samples.push([bytesToHex(digest), bytesToHex(sig)]);
  }
  console.log(JSON.stringify({ key, blob, samples }));
}
