// SPDX-License-Identifier: MIT
// node tail/rawdiff.mjs OUTDIR  (from bench/key-specific)
// Differential test of the 44 and 87 challenge entry of the tail engines
// (tail/build.py engine(), as glam/levels.py). Honest signatures never need the raw
// 2048-byte challenge of a SampleInBall refill, so the suite cannot reach it.
// The committed engine, called directly without a word, and the engine
// linked into DFX{44,87}X2 (Osaka) and DFX{44,87}G2 (Bogota), called with the
// 0xface6501 word, must return the same bytes for the same inputs.
import fs from 'node:fs'
import * as e from 'ethers'
const [dir] = process.argv.slice(2)
const file = p => fs.readFileSync(p, 'utf8').trim()
const sender = new e.Wallet(e.id('local t8n public fixture only'))
const create = (from, nonce) => e.getCreateAddress({from, nonce})
const helper = {init: '0x' + file('fast/f1600_65_init.hex'), expect: create(sender.address, 0)}
const arg = e.zeroPadValue(create(sender.address, 0), 32).slice(2)
const word = e.zeroPadBytes('0xface6501', 32)
// Raw challenges: 256 coefficients in {-1, 0, 1} as the refill path writes
// them, then arbitrary 64-bit lanes. Draw records: arbitrary 128 bytes.
const lane = (i, s) => BigInt(e.keccak256(e.toBeHex(i * 7919 + s, 32))) & ((1n << 64n) - 1n)
const raw = s => e.concat(Array.from({length: 256}, (_, i) => e.toBeHex(s < 2 ? [0n, 1n, 8380416n][Number(lane(i, s) % 3n)] : lane(i, s), 8)))
const inputs = [0, 1, 2, 3].map(raw)
for (const level of [44, 87]) {
  for (const [fork, layout] of [['OSAKA', 'X'], ['AMSTERDAM', 'G']]) {
    // Committed layout: the constructor creates the engine at nonce 1.
    const impl = create(sender.address, 1)
    const base = [helper, {init: '0x' + file('out/levels/DFX' + level + '.bin') + arg, expect: impl}]
    const engine = create(impl, 1)
    fs.writeFileSync(`${dir}/raw${level}-${fork}-base.json`, JSON.stringify({sender: sender.address, spec: fork, deploy: base, accounts: [],
      calls: inputs.map((d, i) => ({to: engine, data: d, expect: 'print', label: 'raw' + i}))}))
    const g = layout === 'G'
    const deploy = g ? [] : [helper]
    const self = create(sender.address, deploy.length)
    deploy.push({init: '0x' + file(`artifacts/DFX${level}${layout}2.bin`) + (g ? '' : arg), expect: self})
    fs.writeFileSync(`${dir}/raw${level}-${fork}-${layout}.json`, JSON.stringify({sender: sender.address, spec: fork, deploy, accounts: [],
      calls: inputs.map((d, i) => ({to: self, data: e.concat([word, d]), expect: 'print', label: 'raw' + i}))}))
  }
}
