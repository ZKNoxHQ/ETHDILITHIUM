// SPDX-License-Identifier: MIT
// Test-only deterministic public vectors. Never use these seeds for real keys.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { bytesToHex, expandPublicKey65, encodePublicKey65 } from '../../../js/mldsa65.js';
import { expandPublicKey87, encodePublicKey87 } from '../../../js/mldsa87.js';
import { ntt, polyShiftD } from '../../../js/ntt_mldsa.js';
import { decodePublicKey, recoverAhat, compact_poly_256 } from '../../../js/utils_mldsa.js';

const require = createRequire(new URL('../../../js/package.json', import.meta.url));
const pkg = JSON.parse(readFileSync(new URL('../../../js/node_modules/@noble/post-quantum/package.json', import.meta.url)));
assert.equal(pkg.version, '0.5.4');
const { ml_dsa44, ml_dsa65, ml_dsa87 } = require('@noble/post-quantum/ml-dsa.js');

function expand44(pk) {
  const { rho, t1, tr } = decodePublicKey(pk);
  const a = recoverAhat(rho, 4, 4).flat();
  const t = t1.map(p => ntt(polyShiftD(p)));
  const word = n => BigInt(n).toString(16).padStart(64, '0');
  return '0x' + [...a, ...t].map(p => word(32) + compact_poly_256(p, 32).map(word).join('')).join('') +
    word(64) + bytesToHex(tr).slice(2);
}

const level = Number(process.argv[2]);
const params = {
  44: [ml_dsa44, expand44, 32, 4, 4, 80, 18, 78],
  65: [ml_dsa65, pk => encodePublicKey65(expandPublicKey65(pk)), 48, 6, 5, 55, 20, 196],
  87: [ml_dsa87, pk => encodePublicKey87(expandPublicKey87(pk)), 64, 8, 7, 75, 20, 120],
};
const [dsa, expand, cLen, k, l, omega, width, beta] = params[level];
const gamma = 2 ** (width - 1);
const bound = gamma - beta;
const hOffset = cLen + 32 * l * width;
const hex = b => Buffer.from(b).toString('hex');
const bytes = (tag, n) => new Uint8Array(createHash('shake256', { outputLength: n })
  .update('ETHDILITHIUM/test-only/negative/v1/' + level + '/' + tag).digest());
const empty = new Uint8Array();
const emit = row => process.stdout.write(JSON.stringify(row) + '\n');
const keys = Array.from({length: 5}, (_, i) => dsa.keygen(bytes('key/' + i, 32)));
const blobs = keys.map(({publicKey}) => expand(publicKey).slice(2));
assert.equal(new Set(blobs).size, keys.length);
emit({ level, version: pkg.version, blobs });
function flip(data, i, bit = 0) {
  const copy = data.slice();
  copy[i] ^= 1 << bit;
  return copy;
}

// A base record transmits the signature only once. Subsequent deltas carry
// one changed segment and are checked by Noble on the complete wire bytes.
let current;
function base(tag, key, msg, ctx = empty) {
  const {secretKey, publicKey} = keys[key];
  const sig = dsa.sign(msg, secretKey, {context: ctx, extraEntropy: false});
  assert.equal(dsa.verify(sig, msg, publicKey, {context: ctx}), true, tag);
  current = {key, msg, ctx, sig};
  emit({tag, key, msg: hex(msg), ctx: hex(ctx), sig: hex(sig), verdict: true});
}
function changed(tag, overrides) {
  const {key, msg, ctx, sig} = {...current, ...overrides};
  const verdict = dsa.verify(sig, msg, keys[key].publicKey, {context: ctx});
  assert.equal(verdict, false, tag);
  const delta = {};
  if (key !== current.key) delta.key = key;
  if (msg !== current.msg) delta.msg = hex(msg);
  if (ctx !== current.ctx) delta.ctx = hex(ctx);
  if (sig !== current.sig) {
    if (sig.length !== current.sig.length) {
      delta.sig = hex(sig);
    } else {
      let start = 0, end = sig.length;
      while (start < end && sig[start] === current.sig[start]) start++;
      while (end > start && sig[end - 1] === current.sig[end - 1]) end--;
      assert(start < end, tag);
      delta.patch = [start, hex(sig.slice(start, end))];
    }
  }
  emit({tag, delta, verdict});
}

// Every legal context length. Check the framing byte separately by moving
// a byte between context and message without changing their concatenation.
for (let n = 0; n <= 255; n++) {
  const ctx = bytes('context/' + n, n);
  const msg = bytes('message/' + n, 32);
  base('context/' + n, n % keys.length, msg, ctx);
  changed('message/' + n, { msg: flip(msg, n % 32, n % 8) });
  if (n) {
    changed('context-bit/' + n, { ctx: flip(ctx, n - 1, n % 8) });
    changed('framing/' + n, { ctx: ctx.slice(0, -1), msg: new Uint8Array([ctx[n - 1], ...msg]) });
  }
}

// Include all SHAKE256 rate residues and the raw helper's 800-byte selector.
const pairs = new Set();
function add(m, c) {
  if (m >= 0) pairs.add(m + '/' + c);
}
for (let m = 0; m < 136; m++) add(m, 0);
for (const c of [0, 1, 127, 128, 254, 255]) {
  for (const n of [136, 272, 408, 544, 680, 800, 816, 1088, 2176]) {
    for (const delta of [-1, 0, 1]) add(n + delta - 66 - c, c);
  }
  add(0, c);
  add(8193, c);
}
for (const pair of pairs) {
  const [m, c] = pair.split('/').map(Number);
  base('transcript/' + pair, (c + m) % keys.length, bytes('rate/' + pair, m), bytes('ctx/' + pair, c));
  changed('other-key/' + pair, {key: (current.key + 1) % keys.length});
}

// Exercise every byte position of a single valid signature. Both verifier
// overloads see these cases. No endianness assumptions enter this sweep.
base('wallet/anchor', 0, bytes('wallet', 32));
const {sig} = current;
assert.equal(sig.length, hOffset + omega + k);
for (let i = 0; i < sig.length; i++) {
  const region = i < cLen ? 'commitment' : i < hOffset ? 'response' : 'hint';
  changed('byte-' + region + '/' + i, {sig: flip(sig, i, i % 8)});
}
for (const n of [0, 1, cLen - 1, cLen, hOffset - 1, hOffset, sig.length - 1, sig.length + 1, sig.length + 32]) {
  const other = new Uint8Array(n);
  other.set(sig.slice(0, n));
  assert.equal(dsa.verify(other, current.msg, keys[0].publicKey), false);
  emit({ tag: 'signature-length/' + n, delta: {sig: hex(other)}, verdict: false });
}
for (const n of [256, 257, 512]) {
  const longCtx = bytes('too-long/' + n, n);
  assert.throws(() => dsa.verify(sig, current.msg, keys[0].publicKey, {context: longCtx}), /context/i);
  emit({tag: 'context-length/' + n, delta: {ctx: hex(longCtx)}, verdict: 'context-error'});
}

// Independently construct z fields at the strict norm threshold. The Python
// harness also checks the intermediate result for fields just inside the bound.
for (let j = 0; j < l; j++) {
  for (const i of [0, 1, 10, 11, 12, 13, 127, 128, 251, 252, 253, 254, 255]) {
    const index = 256 * j + i;
    for (const z of [-bound - 1, -bound, -bound + 1, bound - 1, bound, bound + 1]) {
      const other = sig.slice();
      for (let b = 0; b < width; b++) {
        const pos = (index * width + b);
        const dst = cLen + (pos >> 3);
        const bit = 1 << (pos % 8);
        other[dst] = (other[dst] & ~bit) | (((gamma - z) >> b) & 1 ? bit : 0);
      }
      if (!Buffer.from(other).equals(Buffer.from(sig))) {
        changed('norm/' + index + '/' + z, { sig: other });
      }
    }
  }
}

// Include canonical changes to the hint weight, and non-canonical encodings
// that must fail before the challenge comparison.
function hint(tag, indices, ends) {
  const other = sig.slice();
  other.fill(0, hOffset);
  other.set(indices, hOffset);
  other.set(ends, hOffset + omega);
  changed('hint-wire/' + tag, {sig: other});
}
const ends = n => Array(k).fill(n);
hint('empty', [], ends(0));
hint('full', Array.from({length: omega}, (_, i) => i), ends(omega));
hint('descending', [1, 0], ends(2));
hint('duplicate', [5, 5], ends(2));
hint('repeated-across-rows', [5, 5], [1, ...ends(2).slice(1)]);
for (let i = 0; i < omega; i++) {
  const dirty = new Uint8Array(omega);
  dirty[i] = 128;
  hint('padding/' + i, dirty, ends(0));
}
for (let i = 0; i < k; i++) {
  const high = ends(0);
  high[i] = omega + 1;
  hint('overflow/' + i, [], high);
  if (i) {
    const desc = ends(1);
    desc[i] = 0;
    hint('decreasing/' + i, [255], desc);
  }
}

// Extra independent 32-byte inputs. Both on-chain overloads must agree
// with Noble on the signature and two different rejection conditions.
for (let i = 0; i < 100; i++) {
  const key = i % keys.length;
  const msg = bytes('wallet/' + i, 32);
  base('wallet-digest/' + i, key, msg);
  changed('wallet-other-key/' + i, {key: (key + 1) % keys.length});
  changed('wallet-other-digest/' + i, {msg: flip(msg, i % 32, (i >> 5) & 7)});
}
