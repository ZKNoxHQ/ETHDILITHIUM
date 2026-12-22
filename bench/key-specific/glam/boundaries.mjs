// SPDX-License-Identifier: MIT
// node glam/boundaries.mjs  (from bench/key-specific, after wallet_all.mjs)
// FIPS 204 transcripts whose absorbed length (66 + |ctx| + |M|) equals a
// size that DFXG routes to a kernel or to the raw permutation, and their
// neighbours. KAT 0 key, deterministic signatures, valid and modified.
import assert from 'node:assert/strict'
import {readFileSync, writeFileSync} from 'node:fs'
import {createRequire} from 'node:module'
import {parseRsp} from '../js/kat_rsp.js'
import {bytesToHex} from '../js/mldsa65.js'

const require = createRequire(new URL('../js/package.json', import.meta.url))
const {ml_dsa65: dsa} = require('@noble/post-quantum/ml-dsa.js')
const {pk, sk} = parseRsp(readFileSync('test/KAT/PQCsignKAT_Dilithium3.rsp', 'utf8'))[0]
const vectors = JSON.parse(readFileSync('out/inputs/65/mldsa65_vectors.json', 'utf8')).vectors
assert.equal(vectors[0].pk, bytesToHex(pk))
const pattern = (n, tag) => Uint8Array.from({length: n}, (_, i) => (tag + i * 29) & 255)
const cases = []
for (const size of [93, 160, 644, 800, 2080, 2104, 12288]) {
  for (const [delta, clen] of [[0, 0], [0, 1], [0, 255], [-1, 0], [1, 0]]) {
    const total = size + delta - 66
    const mlen = total - clen
    const msg = pattern(mlen, 7), ctx = pattern(clen, 91)
    const sig = dsa.sign(msg, sk, {context: ctx, extraEntropy: false})
    for (const valid of [true, false]) {
      if (!valid) {
        if (clen) ctx[clen - 1] ^= 1
        else msg[mlen - 1] ^= 1
      }
      const name = `glam M=${mlen} ctx=${clen} absorb=${66 + mlen + clen} ${valid ? 'valid' : 'modified'}`
      assert.equal(dsa.verify(sig, msg, pk, {context: ctx}), valid, name)
      cases.push({name, msg: bytesToHex(msg), ctx: bytesToHex(ctx), sig: bytesToHex(sig), valid})
    }
  }
}
writeFileSync('out/inputs/65/boundaries_glam.json', JSON.stringify(cases))
console.log('glam boundaries', cases.length)
