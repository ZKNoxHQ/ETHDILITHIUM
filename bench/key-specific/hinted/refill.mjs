// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// node hinted/refill.mjs OUTDIR   (from bench/key-specific)
//
// SampleInBall beyond the first block of its SHAKE256 stream. No honest
// signature gets there (probability far below 2^-60), so the stream is replaced:
// a mock answers the SHAKE256 of c_tilde and the permutations of its sponge
// with constants, and passes every other call to the real helper.
//
// The challenge then does not depend on c_tilde: any short z and any hint
// vector make a signature with c_tilde = SHAKE256(mu || w1'), w1' being
// computed by hint.mjs with the same stream. Accepting it needs the right
// challenge polynomial, the transcript and the hint untouched by the
// polynomial written on a refill, and the right states given to the mock.
//
// Env: LEVEL, SPEC, KEYMOD, HELPER, IMPL as scen.mjs; on Bogota IMPL comes
// from hinted/build.py --refill. Writes one scenario of ksbench per stream:
//   none      no refill, 128 candidates in random order (control)
//   edge      the last candidate of block 1 is the last draw
//   late      all draws but two in block 1, then block 2
//   second    no draw in block 1
//   third     no draw in blocks 1 and 2
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {execFileSync} from 'node:child_process'
import {shake256} from '@noble/hashes/sha3.js'
import * as e from 'ethers'
import {computeMu, computeW1, LEVELS, sponge} from './hint.mjs'

const [dir] = process.argv.slice(2)
const LEVEL = Number(process.env.LEVEL), {k, l, tau, bits, omega, ct} = LEVELS[LEVEL]
const BETA = tau * {44: 2, 65: 4, 87: 2}[LEVEL]
const RATE = 136, BLOCKS = 4
let counter = 0
const bytes = n => shake256(e.getBytes(e.toBeHex(BigInt(LEVEL) << 64n | BigInt(counter++), 16)), {dkLen: n})
const small = n => bytes(n).map(b => b % (256 - tau + 1))          // always a draw

function stream(name) {
  const s = new Uint8Array(BLOCKS * RATE).fill(0xff)               // 0xff is a draw for index 255 only
  s.set(bytes(8))
  const put = (at, v) => s.set(v, at)
  if (name === 'none') put(8, bytes(128))
  if (name === 'edge') put(RATE - tau, small(tau))
  if (name === 'late') put(20, small(tau - 2))
  if (name === 'late' || name === 'second') put(RATE, bytes(RATE))
  if (name === 'third') put(2 * RATE, bytes(RATE))
  return s
}
// A state (25 lanes, one word each) whose first 136 bytes are a block of the stream.
const state = block => {
  const b = e.concat([block, bytes(64)])
  return e.concat(Array.from({length: 25}, (_, i) => e.zeroPadValue(e.hexlify(e.getBytes(e.dataSlice(b, 8 * i, 8 * i + 8)).reverse()), 32)))
}
/** The state of SHAKE256(c_tilde) before its first permutation. */
const absorbed = c => {
  const b = new Uint8Array(200)
  b.set(c); b[c.length] ^= 0x1f; b[RATE - 1] ^= 0x80
  return e.concat(Array.from({length: 25}, (_, i) => e.zeroPadValue(e.hexlify(b.slice(8 * i, 8 * i + 8).reverse()), 32)))
}

/** Runtime of the mock. table: [keccak256 of the 800 bytes of a state, answer]. */
function mock(real, block, answers, table) {
  const hex = (v, n) => v.toString(16).padStart(2 * n, '0')
  const code = [], label = {}, fix = []
  let size = 0
  const add = h => { code.push(h); size += h.length / 2 }
  const ref = n => { fix.push([code.length, n]); add('61ffff') }
  const at = n => { label[n] = size; add('5b') }
  const reply = (name, n) => { add('61' + hex(n, 2)); ref(name); add('5f39' + '61' + hex(n, 2) + '5ff3') }   // CODECOPY RETURN
  for (const n of [ct, ct + 32]) { add('3660' + hex(n, 1) + '14'); ref('first'); add('57') }
  add('3661032014'); ref('raw'); add('57')
  add('365f5f375f5f365f73' + real.slice(2) + '5afa3d5f5f3e'); ref('ok'); add('573d5ffd')
  at('ok')
  if (LEVEL === 87) { add('5f355f1a600114'); ref('pass'); add('57') }
  add('3d5ff3')
  at('pass'); add('6088'); ref('block'); add('5f393d5ff3')
  at('first'); reply('block', RATE)
  at('raw'); add('365f5f37365f20')
  for (const [i, [hash]] of table.entries()) { add('807f' + hash.slice(2) + '14'); ref('hit' + i); add('57') }
  add('5f5ffd')
  for (const [i, [, answer]] of table.entries()) { at('hit' + i); reply('state' + answer, 800) }
  label.block = size; add(e.hexlify(block).slice(2))
  for (const [i, a] of answers.entries()) { label['state' + i] = size; add(a.slice(2)) }
  for (const [i, n] of fix) code[i] = '61' + hex(label[n], 2)
  return '0x' + code.join('')
}

function signature(pk, message, context, s) {
  const gamma1 = 2 ** (bits - 1), size = 32 * bits, bound = gamma1 - BETA - 1
  const sig = new Uint8Array(ct + l * size + omega + k)
  let acc = 0n
  for (let i = 0; i < l; i++) {
    const r = bytes(4 * 256), v = new DataView(r.buffer, r.byteOffset)
    acc = 0n
    for (let n = 255; n >= 0; n--) acc = acc << BigInt(bits) | BigInt(gamma1 - (v.getUint32(4 * n) % (2 * bound + 1) - bound))
    sig.set(e.getBytes(e.toBeHex(acc, size)).reverse(), ct + i * size)
  }
  // omega hints: sorted positions, the same number per row
  const base = ct + l * size, per = Math.floor(omega / k)
  for (let i = 0; i < k; i++) {
    const n = i === k - 1 ? omega - per * (k - 1) : per, set = new Set()
    for (const b of bytes(256)) if (set.size < n) set.add(b)
    sig.set([...set].sort((a, b) => a - b), base + per * i)
    sig[base + omega + i] = per * i + n
  }
  const w1 = computeW1(LEVEL, pk, sig, s), mu = computeMu(pk, message, context)
  const {hint, digest} = sponge(LEVEL, mu, w1)
  sig.set(digest)
  return {sig, hint}
}

const scenario = `${dir}/refill-base${LEVEL}-${process.env.SPEC}.json`
execFileSync('node', ['slab/scen.mjs', scenario, '2'], {stdio: ['ignore', 'ignore', 'inherit'], env: {...process.env, TESTS: ''}})
const sc = JSON.parse(fs.readFileSync(scenario, 'utf8'))
const KSBENCH = process.env.KSBENCH || 'glam/ksbench/target/release/ksbench'
const runtimes = Object.fromEntries(execFileSync(KSBENCH, ['code', scenario], {encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'], maxBuffer: 1 << 26})
  .trim().split('\n').map(x => x.split(' ')))
fs.unlinkSync(scenario)
const load = n => JSON.parse(fs.readFileSync(`out/inputs/${LEVEL}/${n}.json`, 'utf8'))
const pk = e.getBytes(load(`mldsa${LEVEL}_vectors`).vectors[load('wallet' + LEVEL)[0].count].pk)
const to = sc.calls[0].to
const fips = new e.Interface(['function verify(bytes,bytes,bytes,bytes) view returns(bool)'])
const one = e.zeroPadValue('0x01', 32), zero = e.ZeroHash
const REAL = '0x0000000000000000000000000000000000f00d1e', MOCK = '0x00000000000000000000000000000000000f111e'
const [at, verifier] = sc.deploy.map(d => d.expect), helper = '0x' + runtimes[at]

for (const name of ['none', 'edge', 'late', 'second', 'third']) {
  const s = stream(name), calls = [], seeds = []
  const answers = Array.from({length: BLOCKS}, (_, i) => state(s.slice(RATE * i, RATE * (i + 1))))
  const call = (label, sig, hint, message, context, expect) => {
    seeds.push(sig.slice(0, ct))
    calls.push({to, label, expect, data: fips.encodeFunctionData('verify', ['0x', message, e.concat([sig, hint]), context])})
  }
  for (const [size, extra] of [[0, 0], [32, 0], [32, 28], [61, 0], [62, 0], [70, 0], [200, 255], [600, 17]]) {
    const message = bytes(size), context = bytes(extra)
    const {sig, hint} = signature(pk, message, context, s)
    call('accepted', sig, hint, message, context, one)
    // One bit of z: the challenge is the same, w1' is not. The hint is the one of the new w1'.
    const z = sig.slice()
    z[ct + 32 * bits - 1] ^= 1
    call('wrong-z', z, sponge(LEVEL, computeMu(pk, message, context), computeW1(LEVEL, pk, z, s)).hint, message, context, zero)
    const bad = hint.slice()
    bad[599] ^= 1
    call('wrong-hint', sig, bad, message, context, zero)
    // The stream cut to its first block, then repeated: another polynomial.
    const cut = new Uint8Array(BLOCKS * RATE)
    for (let i = 0; i < BLOCKS; i++) cut.set(small(RATE), RATE * i)
    cut.set(s.slice(0, 8))
    const other = signature(pk, message, context, cut)
    call('other-ball', other.sig, sponge(LEVEL, computeMu(pk, message, context), computeW1(LEVEL, pk, other.sig, s)).hint, message, context, zero)
  }
  const table = [...seeds.map(c => [e.keccak256(absorbed(c)), 0]), ...answers.slice(1).map((_, i) => [e.keccak256(answers[i]), i + 1])]
  const code = mock(REAL, s.slice(0, RATE), answers, table)
  const accounts = [...sc.accounts, {addr: REAL, code: helper}, {addr: MOCK, code}, {addr: at, code}]
  if (process.env.SPEC === 'OSAKA') {
    // The verifier checks the code hash of its helper on every call: give it the one of the mock.
    const pinned = e.keccak256(helper).slice(2), parts = runtimes[verifier].split(pinned)
    assert(parts.length > 1)
    accounts.push({addr: verifier, code: '0x' + parts.join(e.keccak256(code).slice(2))})
  }
  fs.writeFileSync(`${dir}/refill${LEVEL}-${process.env.SPEC}-${name}.json`, JSON.stringify({...sc, accounts, calls}))
}
