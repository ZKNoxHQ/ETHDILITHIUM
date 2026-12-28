// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// node hinted/random.mjs OUT.json [KEYS] [CASES]   (from bench/key-specific)
// The scenario of slab/random.mjs with hints: fresh ML-DSA keys of LEVEL (65,
// 44 or 87); each case signs a message of 0 to 300 bytes under a context of 0
// to 255 bytes, then flips one bit of the signature: anywhere, in c_tilde or in
// its hint section. The expected results come from @noble/post-quantum. Every
// call carries the Keccak hint of its own signature, right or wrong, zeros if
// the signature does not decode.
// Env: LEVEL, SPEC, IMPL, HELPER and KEYMOD as scen.mjs. SEED is a hex string
// (default: the level, then d0); SEED=os draws 32 bytes from the operating
// system and prints them.
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {randomBytes} from 'node:crypto'
import {createRequire} from 'node:module'
import * as e from 'ethers'
import {computeMu, computeW1, HINT_BYTES, sponge} from './hint.mjs'
const require = createRequire(new URL('../js/package.json', import.meta.url))
const LEVEL = Number(process.env.LEVEL || 65)
const dsa = require('@noble/post-quantum/ml-dsa.js')['ml_dsa' + LEVEL]
// Bytes of c_tilde and of the hint section (omega + K) at the end of a signature.
const [CT, HINT] = {44: [32, 84], 65: [48, 61], 87: [64, 83]}[LEVEL]
const {shake256} = require('@noble/hashes/sha3.js')
const [out, keysArg, casesArg] = process.argv.slice(2)
const KEYS = Number(keysArg || 8), CASES = Number(casesArg || 24)
const seed = process.env.SEED === 'os' ? randomBytes(32).toString('hex') : (process.env.SEED || LEVEL + 'd0')
let counter = 0
const bytes = n => shake256(e.getBytes(e.concat(['0x' + seed, e.toBeHex(counter++, 8)])), {dkLen: n})
const below = n => Number(BigInt(e.hexlify(bytes(8))) % BigInt(n))
const KEYMOD = process.env.KEYMOD || './slab/key.mjs'
const mod = await import(new URL(KEYMOD, 'file://' + process.cwd() + '/').href)
const {compileKey, bindRoot} = mod.compiler ? (({compile, bind}) => ({compileKey: compile, bindRoot: bind}))(mod.compiler(LEVEL)) : mod
const file = p => fs.readFileSync(p, 'utf8').trim()
const fips = new e.Interface(['function verify(bytes,bytes,bytes,bytes) view returns(bool)'])
const sender = new e.Wallet(e.id('local t8n public fixture only'))
const create = nonce => e.getCreateAddress({from: sender.address, nonce})
const slot = e.toBeHex(BigInt(e.id('eip1967.proxy.implementation')) - 1n, 32)
const proxyCode = '0x365f5f375f5f365f7f' + slot.slice(2) + '545af43d5f5f3e6036573d5ffd5b3d5ff3'
const noHelper = process.env.HELPER === 'none'
const deploy = []
if (!noHelper) deploy.push({init: '0x' + file(process.env.HELPER || 'fast/f1600_65_init.hex'), expect: create(0)})
const impl = create(deploy.length)
deploy.push({init: '0x' + file(process.env.IMPL || `artifacts/DFQ${LEVEL}X2.bin`) + (noHelper ? '' : e.zeroPadValue(create(0), 32).slice(2)), expect: impl})
const A = n => e.getAddress('0x' + (0x3000000000000000000000000000000000000000n + BigInt(n)).toString(16))
const one = e.zeroPadValue('0x01', 32), zero = e.ZeroHash
const accounts = [], calls = []
let flipped = 0
for (let i = 0; i < KEYS; i++) {
  const {publicKey, secretKey} = dsa.keygen(bytes(32))
  const compiled = compileKey(e.hexlify(publicKey))
  const kids = compiled.programs.slice(1).map((code, j) => {
    accounts.push({addr: A(64 * i + j + 2), code})
    return A(64 * i + j + 2)
  })
  accounts.push({addr: A(64 * i + 1), code: bindRoot(compiled, kids)})
  const proxy = A(64 * i)
  accounts.push({addr: proxy, code: proxyCode, storage: [[slot, e.zeroPadValue(impl, 32)], [e.ZeroHash, e.zeroPadValue(A(64 * i + 1), 32)]]})
  for (let k = 0; k < CASES; k++) {
    const msg = bytes(below(301)), ctx = bytes(k % 4 ? below(256) : 0)
    const withHint = sig => {
      const w1 = computeW1(LEVEL, publicKey, sig)
      return e.concat([sig, w1 ? sponge(LEVEL, computeMu(publicKey, msg, ctx), w1).hint : new Uint8Array(HINT_BYTES)])
    }
    const sig = dsa.sign(msg, secretKey, {context: ctx, extraEntropy: false})
    assert(dsa.verify(sig, msg, publicKey, {context: ctx}))
    calls.push({to: proxy, data: fips.encodeFunctionData('verify', ['0x', msg, withHint(sig), ctx]), expect: one, label: 'random-valid'})
    const bad = Uint8Array.from(sig)
    const at = [below(sig.length), below(CT), sig.length - HINT + below(HINT)][k % 3]
    bad[at] ^= 1 << below(8)
    const ok = dsa.verify(bad, msg, publicKey, {context: ctx})
    flipped += !ok
    calls.push({to: proxy, data: fips.encodeFunctionData('verify', ['0x', msg, withHint(bad), ctx]), expect: ok ? one : zero, label: ok ? 'random-flip-valid' : 'random-flip'})
  }
}
fs.writeFileSync(out, JSON.stringify({sender: sender.address, spec: process.env.SPEC || 'OSAKA', deploy, accounts, calls}))
console.log('random scenario', out, 'seed', seed, 'keys', KEYS, 'calls', calls.length, 'rejected flips', flipped)
