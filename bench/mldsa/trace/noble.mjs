// SPDX-License-Identifier: MIT
// Observe the locally installed Noble verifier in memory. All source edits
// are restricted to the test process and checked against pinned digests.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { pathToFileURL } from 'node:url';
import { parseRsp } from '../../../js/kat_rsp.js';
import { compact_poly_256, decodePublicKey, recoverAhat } from '../../../js/utils_mldsa.js';
import { ntt, polyShiftD } from '../../../js/ntt_mldsa.js';
import { encodePublicKey65, expandPublicKey65 } from '../../../js/mldsa65.js';
import { encodePublicKey87, expandPublicKey87 } from '../../../js/mldsa87.js';

const require = createRequire(new URL('../../../js/package.json', import.meta.url));
const file = require.resolve('@noble/post-quantum/ml-dsa.js');
const original = await import(pathToFileURL(file));
const relative = createRequire(file);
const read = (f) => readFileSync(relative.resolve(f), 'utf8');
assert.equal(JSON.parse(read('./package.json')).version, '0.5.4');
const expected = {
  './ml-dsa.js': '951422838945ceba48d3ba5903ee4a818135162b4614ddfd95fc7f0b54b5e7d1',
  './_crystals.js': 'e5dc99fdcc081f084ff19f9e7439becdd335c10fea2231f416ccece88556275d',
  './utils.js': 'bfbf1c81b7e98814de2d512f48e3d49fc7a55603419c6da85a47148573f70a5e',
};
for (const [f, digest] of Object.entries(expected)) {
  assert.equal(createHash('sha256').update(read(f)).digest('hex'), digest, f);
}

// Transform static import specifiers so data: URLs use the same local files.
let source = read('./ml-dsa.js').replace(/from (['"])([^'"]+)\1;/g, (_, q, f) =>
  'from ' + JSON.stringify(pathToFileURL(relative.resolve(f)).href) + ';');
const hook = (before, after) => {
  assert.equal(source.split(before).length, 2, 'expected exactly one ' + before);
  source = source.replace(before, after);
};
hook('const c = NTT.encode(SampleInBall(cTilde));',
     'const c = NTT.encode(observe("sample", SampleInBall(cTilde)));');
hook('const wTick1 = [];', 'observe("zNtt", zNtt); observe("cNtt", c); const wTick1 = [];');
hook('const ct12d = MultiplyNTTs(NTT.encode(polyShiftl(t1[i])), c);',
     'const ct12d = MultiplyNTTs(observe("tHat", NTT.encode(polyShiftl(t1[i]))), c);');
hook('polyAdd(Az, MultiplyNTTs(aij, zNtt[j]));',
     'polyAdd(Az, MultiplyNTTs(observe("aHat", aij), zNtt[j]));');
hook('const wApprox = NTT.decode(polySub(Az, ct12d));',
     'const wApprox = observe("inverse", NTT.decode(observe("residual", polySub(Az, ct12d))));');
hook('.update(W1Vec.encode(wTick1))', '.update(observe("packed", W1Vec.encode(wTick1)))');
hook('return equalBytes(cTilde, c2);',
     'capture({ tr, msg, mu, z, h, cTilde, c2, wTick1 }); return equalBytes(cTilde, c2);');
source += `
let snapshot;
export function begin() { snapshot = { tHat: [], aHat: [], residual: [], inverse: [] }; }
function capture(o) { Object.assign(snapshot, o); }
function observe(k,v) {
  if (k in snapshot) snapshot[k].push(v.slice());
  else snapshot[k] = Array.isArray(v) ? v.map(t => t.slice()) : v.slice();
  return v;
}
export function finish() { return snapshot; }
`;
const traced = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

// The 44 front end in js/gen_test_vectors44.js exposes these component
// functions, while 65 and 87 each have a ready-made encoder.
function expand44(pk) {
  const { rho, t1, tr } = decodePublicKey(pk);
  const polys = [...recoverAhat(rho, 4, 4).flat(), ...t1.map(p => ntt(polyShiftD(p)))];
  const word = v => BigInt(v).toString(16).padStart(64, '0');
  return '0x' + polys.map(p => word(32) + compact_poly_256(p, 32).map(word).join('')).join('') +
         word(64) + Buffer.from(tr).toString('hex');
}
const cases = [
  [44, 'pythonref/assets/PQCsignKAT_Dilithium2.rsp', 2420, expand44],
  [65, 'test/KAT/PQCsignKAT_Dilithium3.rsp', 3309, pk => encodePublicKey65(expandPublicKey65(pk))],
  [87, 'test/KAT/PQCsignKAT_Dilithium5.rsp', 4627, pk => encodePublicKey87(expandPublicKey87(pk))],
];
const hex = data => Buffer.from(data).toString('hex');
const fields = (_, v) => v instanceof Int32Array ? Array.from(v) : v instanceof Uint8Array ? hex(v) : v;
const flip = (v, i = 0, bit = 0) => { const out = v.slice(); out[i] ^= 1 << bit; return out; };
const pattern = (n, tag) => Uint8Array.from({ length:n }, (_, i) => (17*i + tag) & 255);
const empty = new Uint8Array();
const examples = process.argv[2] === '--examples';
const selected = [];
const limit = examples ? 1 : Number(process.argv[2] ?? 100);
assert(Number.isInteger(limit) && limit >= 1 && limit <= 100);
for (const [level, path, sigLen, expand] of cases) {
  const kat = parseRsp(readFileSync(path, 'utf8'));
  assert.equal(kat.length, 100);
  const alg = 'ml_dsa' + level;
  const check = (label, pk, blob, message, context, sig, valid) => {
    const opts = { context };
    assert.equal(original[alg].verify(sig, message, pk, opts), valid, label);
    traced.begin();
    assert.equal(traced[alg].verify(sig, message, pk, opts), valid, label);
    const trace = traced.finish();
    assert.equal(trace.c2.length, trace.cTilde.length);
    assert.deepEqual(trace.msg, Uint8Array.from([0, context.length, ...context, ...message]));
    if (examples) {
      selected.push({ level, rho: pk.slice(0, 32), pk, msg: message, ctx: context, sig,
                      c: trace.sample, mu: trace.mu, w1: trace.packed, c2: trace.c2 });
      return;
    }
    console.log(JSON.stringify({ level, label, valid, blob: blob.slice(2), message, context, sig, trace }, fields));
  };
  for (const { count, pk, msg, sm } of kat.slice(0, limit)) {
    const blob = expand(pk);
    const sig = sm.slice(0, sigLen);
    assert.deepEqual(sm.slice(sigLen), msg);
    check('KAT-' + count, pk, blob, msg, empty, sig, true);
    if (examples) continue;
    check('message-' + count, pk, blob, flip(msg), empty, sig, false);
    // Exercise every challenge byte across the complete 100-case set.
    const size = { 44: 32, 65: 48, 87: 64 }[level];
    check('challenge-' + count, pk, blob, msg, empty, flip(sig, count % size, count % 8), false);
  }
  if (examples) continue;
  const { pk, sk } = kat[0];
  const blob = expand(pk);
  for (const [n, k] of [[0,0],[0,255],[32,0],[69,0],[70,0],[71,0],[733,0],[734,0],[735,0],[479,255],[4096,255]]) {
    const msg = pattern(n, 12), ctx = pattern(k, 33);
    const sig = original[alg].sign(msg, sk, { context: ctx, extraEntropy: false });
    check('edge-' + n + '-' + k, pk, blob, msg, ctx, sig, true);
    if (n === 32 && !k) check('wallet-negative', pk, blob, flip(msg, 31, 7), ctx, sig, false);
    if (k) check('context-' + n + '-' + k, pk, blob, msg, flip(ctx), sig, false);
  }
}
if (examples) console.log(JSON.stringify(selected, fields));
