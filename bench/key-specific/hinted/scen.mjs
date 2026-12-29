// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// node hinted/scen.mjs OUT.json [COUNT]   (from bench/key-specific)
//
// The scenario of slab/scen.mjs (same environment variables; IMPL and HELPER
// are artifacts of hinted/build.py) with a hint behind every signature:
//
//   * always the hint of the key, message and signature of the call, also when
//     they do not match. The states are then coherent and only the comparison
//     with c_tilde can reject;
//   * 600 zero bytes if the signature does not decode or has a wrong length.
//
// With TESTS=1, cases on the hint itself, for the first key:
//   hint-bit      each of the 4,800 bits of the hint flipped
//   hint-zero     600 zero bytes
//   hint-other    the hint of the second signature
//   hint-message  modified message, hint of the signed one
//   hint-none     signature without a hint
//   hint-short, hint-long   one byte less or more
import fs from 'node:fs'
import {execFileSync} from 'node:child_process'
import * as e from 'ethers'
import {computeMu, computeW1, HINT_BYTES, sponge} from './hint.mjs'
const [out, count = '100'] = process.argv.slice(2)
const LEVEL = Number(process.env.LEVEL)
execFileSync('node', ['slab/scen.mjs', out, count], {stdio: ['ignore', 'ignore', 'inherit']})
const sc = JSON.parse(fs.readFileSync(out, 'utf8'))
const load = n => JSON.parse(fs.readFileSync(`out/inputs/${LEVEL}/${n}.json`, 'utf8'))
const wallet = load('wallet' + LEVEL), vectors = load(`mldsa${LEVEL}_vectors`).vectors
const abi = new e.Interface(['function verify(bytes,bytes32,bytes) view returns(bytes4)'])
const fips = new e.Interface(['function verify(bytes,bytes,bytes,bytes) view returns(bool)'])
const short = abi.getFunction('verify').selector, long = fips.getFunction('verify').selector

// The proxy of key i is at 0x10..00 + 16 i + 1 (glam/mkscen.mjs); any other callee has key 0.
const keyOf = new Map()
for (let i = 0; i < Number(count); i++) keyOf.set(BigInt('0x1000000000000000000000000000000000000000') + BigInt(16 * i + 1), e.getBytes(vectors[wallet[i].count].pk))
const key = to => keyOf.get(BigInt(to)) ?? e.getBytes(vectors[wallet[0].count].pk)

function hintOf(pk, sig, message, context) {
  let w1 = null
  try { w1 = computeW1(LEVEL, pk, sig) } catch {}          // wrong length
  return w1 ? sponge(LEVEL, computeMu(pk, message, context), w1).hint : new Uint8Array(HINT_BYTES)
}
/** The call with its hint. */
function rewrite(call) {
  const id = call.data.slice(0, 10)
  if (id !== short && id !== long) return call
  if (call.label === 'direct-sized') {
    // A direct call cut or filled to a size: the same with the hinted call.
    const full = e.getBytes(rewrite(sc.calls.find(c => c.to === first.to && c.data.startsWith(id))).data), n = e.dataLength(call.data)
    const data = new Uint8Array(n)
    data.set(full.subarray(0, n))
    return {...call, data: e.hexlify(data)}
  }
  const face = id === short ? abi : fips
  const args = [...face.decodeFunctionData('verify', call.data)]
  const hint = hintOf(key(call.to), e.getBytes(args[2]), e.getBytes(args[1]), id === short ? undefined : e.getBytes(args[3]))
  args[2] = e.concat([args[2], hint])
  return {...call, data: face.encodeFunctionData('verify', args)}
}
const first = sc.calls.find(c => c.label === 'valid'), second = sc.calls.filter(c => c.label === 'valid')[1]
const calls = sc.calls.map(rewrite)
if (process.env.TESTS) {
  const reject = '0xffffffff' + '00'.repeat(28)
  const [, hash, sig] = abi.decodeFunctionData('verify', calls[sc.calls.indexOf(first)].data)
  const signed = e.getBytes(sig), base = signed.length - HINT_BYTES
  const add = (label, sig, message = hash) => calls.push({to: first.to, data: abi.encodeFunctionData('verify', ['0x', message, sig]), expect: reject, label})
  for (let bit = 0; bit < 8 * HINT_BYTES; bit++) {
    const s = signed.slice()
    s[base + (bit >> 3)] ^= 1 << (bit & 7)
    add('hint-bit', s)
  }
  add('hint-zero', e.concat([signed.slice(0, base), new Uint8Array(HINT_BYTES)]))
  if (second) {
    const other = e.getBytes(abi.decodeFunctionData('verify', calls[sc.calls.indexOf(second)].data)[2])
    add('hint-other', e.concat([signed.slice(0, base), other.slice(base)]))
  }
  add('hint-message', signed, e.toBeHex(BigInt(hash) ^ 1n, 32))
  add('hint-none', signed.slice(0, base))
  add('hint-short', signed.slice(0, -1))
  add('hint-long', e.concat([signed, '0x00']))
}
fs.writeFileSync(out, JSON.stringify({...sc, calls}))
console.log('scenario', out, 'calls', calls.length)
