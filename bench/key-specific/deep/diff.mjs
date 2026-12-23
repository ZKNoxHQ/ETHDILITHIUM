// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// node deep/diff.mjs OUTDIR   (from bench/key-specific)
// Differential test of the forward kernels of deep/ in revm. The kernel of a
// G3 implementation and the kernel of its G2 counterpart are called directly,
// behind the 0xface6501 word, with the same inputs, and must return the same
// bytes:
//   resp    random responses (about one in ten leaves the range for 65),
//   edge    responses with one coefficient at a bound of the range check:
//           each of the 256 positions takes the last value refused and the
//           first one accepted on both sides, and 0 and the largest field at
//           the ends of a word; then the same value everywhere.
//           OUTDIR/diff-LEVEL.json says which ones FIPS 204 accepts,
//   draw    SampleInBall records of 128 arbitrary bytes (the 65 host filters
//           its record first, so these leave few coefficients there),
//   raw     the 2048-byte challenge of a SampleInBall refill: coefficients
//           in {-1, 0, 1}, then arbitrary 64-bit lanes, which make the 64
//           words that enter the transform all different,
//   size    other input sizes, which the engines route elsewhere or refuse.
// deep/diff.py compares the two outputs and checks the accepted set.
import fs from 'node:fs'
import * as e from 'ethers'
const [dir] = process.argv.slice(2)
const file = p => fs.readFileSync(p, 'utf8').trim()
const sender = new e.Wallet(e.id('local t8n public fixture only'))
const self = e.getCreateAddress({from: sender.address, nonce: 0})
const word = e.zeroPadBytes('0xface6501', 32)
let counter = 0
const rand = n => {
  let out = '0x'
  while (out.length < 2 + 2 * n) out += e.keccak256(e.toBeHex(0xdee9000000 + counter++, 32)).slice(2)
  return out.slice(0, 2 + 2 * n)
}
const below = n => Number(BigInt(rand(8)) % BigInt(n))
const LEVELS = {
  44: {width: 18, beta: 78, pad: 6, base: 'DFX44G2', deep: 'DFX44G3'},
  65: {width: 20, beta: 196, pad: 4, base: 'DFQ65G2', deep: 'DFQ65G3'},
  87: {width: 20, beta: 120, pad: 4, base: 'DFX87G2', deep: 'DFX87G3'},
}
/** BitPack of FIPS 204: field i is gamma1 - z[i], `width` bits, little-endian bit string. */
const pack = (fields, width) => {
  let acc = 0n
  fields.forEach((f, i) => { acc |= BigInt(f) << BigInt(width * i) })
  const hex = acc.toString(16).padStart(64 * width, '0')
  return '0x' + hex.match(/../g).reverse().join('')
}
for (const [level, p] of Object.entries(LEVELS)) {
  const top = 1 << p.width, calls = [], accept = {}
  const valid = f => f > p.beta && f < top - p.beta
  const add = (label, data, fields) => {
    calls.push({data, label})
    if (fields) accept[label] = fields.every(valid)
  }
  // The call input: the word's four bytes, the bytes the decoder skips, the packed response.
  const response = fields => e.concat(['0xface6501', rand(p.pad - 4).padEnd(2, '0'), pack(fields, p.width)].filter(x => x !== '0x'))
  for (let i = 0; i < 48; i++) add('resp' + i, e.concat(['0xface6501', rand(p.pad - 4 + 32 * p.width)]))
  const inside = () => p.beta + 1 + below(top - 2 * p.beta - 1)
  const bounds = [0, p.beta, p.beta + 1, top / 2, top - p.beta - 1, top - p.beta, top - 1]
  let k = 0
  for (let at = 0; at < 256; at++) {
    for (const f of at % 64 < 4 || at % 64 > 59 ? bounds : bounds.slice(1, 3).concat(bounds.slice(4, 6))) {
      const fields = Array.from({length: 256}, inside)
      fields[at] = f
      add('edge' + k++, response(fields), fields)
    }
  }
  for (const f of bounds) add('edge' + k++, response(Array(256).fill(f)), Array(256).fill(f))
  for (let i = 0; i < 16; i++) add('draw' + i, e.concat([word, rand(128)]))
  const lanes = s => e.concat(Array.from({length: 256}, () => s < 2 ? e.toBeHex([0n, 1n, 8380416n][below(3)], 8) : rand(8)))
  for (let s = 0; s < 4; s++) add('raw' + s, e.concat([word, lanes(s)]))
  for (const n of [0, 1, 28, 61, 89, 124, 127, 129, 577, 578, 579, 639, 640, 641, 2047, 2049]) add('size' + n, e.concat([word, rand(n)]).replace(/^0x$/, word))
  for (const [tag, name] of [['base', p.base], ['deep', p.deep]]) {
    fs.writeFileSync(`${dir}/diff${level}-${tag}.json`, JSON.stringify({sender: sender.address, spec: 'AMSTERDAM', accounts: [],
      deploy: [{init: '0x' + file(`artifacts/${name}.bin`), expect: self}],
      calls: calls.map(c => ({to: self, data: c.data, expect: 'print', label: c.label}))}))
  }
  fs.writeFileSync(`${dir}/diff-${level}.json`, JSON.stringify({accept, calls: calls.length}))
  console.log(level, calls.length, 'calls,', Object.values(accept).filter(Boolean).length, 'of', Object.keys(accept).length, 'edge responses in range')
}
