// SPDX-License-Identifier: MIT
// The same compact inputs as the Lean replay, passed to the unmodified JS API.
import { createRequire } from 'node:module';
import { readFileSync } from 'node:fs';
import { createInterface } from 'node:readline';
import assert from 'node:assert/strict';
import { ntt, polyShiftD } from '../../js/ntt_mldsa.js';
import { decodePublicKey, recoverAhat, compact_poly_256 } from '../../js/utils_mldsa.js';
import { encodePublicKey65, expandPublicKey65 } from '../../js/mldsa65.js';
import { encodePublicKey87, expandPublicKey87 } from '../../js/mldsa87.js';

const require = createRequire(new URL('../../js/package.json', import.meta.url));
const lib = require('@noble/post-quantum/ml-dsa.js');
const pkg = new URL('../../js/node_modules/@noble/post-quantum/package.json', import.meta.url);
assert.equal(JSON.parse(readFileSync(pkg)).version, '0.5.4');

function expand44(pk) {
  const { rho, t1, tr } = decodePublicKey(pk);
  const polys = [...recoverAhat(rho, 4, 4).flat(), ...t1.map(p => ntt(polyShiftD(p)))];
  const word = v => BigInt(v).toString(16).padStart(64, '0');
  return '0x' + polys.map(p => word(32) + compact_poly_256(p, 32).map(word).join('')).join('') +
         word(64) + Buffer.from(tr).toString('hex');
}
const expand = {
  44: expand44,
  65: pk => encodePublicKey65(expandPublicKey65(pk)),
  87: pk => encodePublicKey87(expandPublicKey87(pk))
};
const cache = new Map();
for await (const line of createInterface({ input: process.stdin, crlfDelay: Infinity })) {
  const [level, expected, ...data] = line.split(':');
  assert.equal(data.length, 4);
  const [pk, msg, sig, context] = data.map(s => Uint8Array.from(Buffer.from(s, 'hex')));
  const accepted = lib['ml_dsa' + level].verify(sig, msg, pk, { context });
  assert.equal(accepted, expected === '1');
  const id = level + data[0];
  if (!cache.has(id)) cache.set(id, expand[level](pk).slice(2));
  process.stdout.write(cache.get(id) + '\n');
}
