// SPDX-License-Identifier: MIT
// node tail/boundaries.mjs  (from bench/key-specific, after the wallet scripts)
// FIPS 204 transcripts whose absorbed length (66 + |ctx| + |M|) is a size the
// marked SHAKE256 helper of the G2 runtimes treats on its own path, and their
// neighbours: 104 and 136 (single-block limits), 768 and 800 (the raw
// permutation size with and without the marker word), 832 and 1088 (the
// fixed-size final hashes), 864 and 1120 (those sizes plus the marker word).
// KAT 0 key of each level, deterministic signatures, valid and modified.
import assert from 'node:assert/strict'
import {readFileSync, writeFileSync} from 'node:fs'
import {createRequire} from 'node:module'
import {parseRsp} from '../js/kat_rsp.js'
import {bytesToHex} from '../js/mldsa65.js'

const require = createRequire(new URL('../js/package.json', import.meta.url))
const {ml_dsa44, ml_dsa65, ml_dsa87} = require('@noble/post-quantum/ml-dsa.js')
const levels = [[65, 'test/KAT/PQCsignKAT_Dilithium3.rsp', ml_dsa65], [44, 'pythonref/assets/PQCsignKAT_Dilithium2.rsp', ml_dsa44],
  [87, 'test/KAT/PQCsignKAT_Dilithium5.rsp', ml_dsa87]]
const pattern = (n, tag) => Uint8Array.from({length: n}, (_, i) => (tag + i * 31) & 255)
for (const [level, source, dsa] of levels) {
  const {pk, sk} = parseRsp(readFileSync(source, 'utf8'))[0]
  const vectors = JSON.parse(readFileSync(`out/inputs/${level}/mldsa${level}_vectors.json`, 'utf8')).vectors
  assert.equal(vectors[0].pk, bytesToHex(pk))
  const cases = []
  for (const size of [104, 136, 768, 800, 832, 864, 1088, 1120]) {
    // With a context: as long as it can be while a message byte remains.
    for (const [delta, clen] of [[0, 0], [0, Math.min(255, size - 67)], [-1, 0], [1, 0]]) {
      const mlen = size + delta - 66 - clen
      assert(mlen >= 1)
      const msg = pattern(mlen, 5), ctx = pattern(clen, 77)
      const sig = dsa.sign(msg, sk, {context: ctx, extraEntropy: false})
      for (const valid of [true, false]) {
        if (!valid) msg[mlen - 1] ^= 1
        const name = `tail M=${mlen} ctx=${clen} absorb=${66 + mlen + clen} ${valid ? 'valid' : 'modified'}`
        assert.equal(dsa.verify(sig, msg, pk, {context: ctx}), valid, name)
        cases.push({name, msg: bytesToHex(msg), ctx: bytesToHex(ctx), sig: bytesToHex(sig), valid})
      }
    }
  }
  writeFileSync(`out/inputs/${level}/boundaries_tail.json`, JSON.stringify(cases))
  console.log(`ML-DSA-${level}: ${cases.length} tail boundary cases`)
}
