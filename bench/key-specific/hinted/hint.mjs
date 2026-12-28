// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// The hint of the hinted verifiers, for signers and relayers.
//
//   import {appendHint} from './hint.mjs'
//   const onchain = appendHint(65, publicKey, signature, message, context)
//
//   node hinted/hint.mjs LEVEL PUBLIC_KEY SIGNATURE MESSAGE [CONTEXT]   (hex)
//
// It takes only public data: no secret key is involved, and a relayer can add
// the hint to a signature made by any FIPS 204 signer. The 600 bytes hold three
// states of the sponge that hashes mu || w1, as they enter permutations 2, 4
// and 6 (ML-DSA-44, 65) or 3, 6 and 9 (ML-DSA-87). The layout is described in
// hint.py. The contract recomputes the three states and compares them in full:
// a wrong hint makes it reject, never accept.
import {pathToFileURL} from 'node:url'
import {keccakP, shake256} from '@noble/hashes/sha3.js'
import {ntt, nttInv, polyShiftD, Q, N} from '../js/ntt_mldsa.js'
import {recoverAhat} from '../js/utils_mldsa.js'

export const HINT_BYTES = 600
export const LEVELS = {
  44: {k: 4, l: 4, tau: 39, bits: 18, gamma2: (Q - 1) / 88, omega: 80, ct: 32, sig: 2420, w1bits: 6, states: [2, 4, 6]},
  65: {k: 6, l: 5, tau: 49, bits: 20, gamma2: (Q - 1) / 32, omega: 55, ct: 48, sig: 3309, w1bits: 4, states: [2, 4, 6]},
  87: {k: 8, l: 7, tau: 60, bits: 20, gamma2: (Q - 1) / 32, omega: 75, ct: 64, sig: 4627, w1bits: 4, states: [3, 6, 9]},
}
const RATE = 136

const params = level => {
  if (!LEVELS[level]) throw new Error('level must be 44, 65 or 87')
  return LEVELS[level]
}

function concat(...parts) {
  const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0))
  let at = 0
  for (const p of parts) { out.set(p, at); at += p.length }
  return out
}

/** Little-endian fields of `bits` (at most 24) bits. */
function unpack(bytes, bits) {
  const out = new Int32Array((8 * bytes.length) / bits)
  let acc = 0, have = 0, at = 0
  for (let i = 0; i < out.length; i++) {
    while (have < bits) { acc += bytes[at++] * 2 ** have; have += 8 }
    out[i] = acc % 2 ** bits
    acc = Math.floor(acc / 2 ** bits)
    have -= bits
  }
  return out
}

function sampleInBall(stream, tau) {
  const c = new Int32Array(N)
  let pos = 8
  for (let i = N - tau, s = 0; i < N; i++, s++) {
    while (stream[pos] > i) pos++
    const j = stream[pos++]
    c[i] = c[j]
    c[j] = (stream[s >> 3] >> (s & 7)) & 1 ? Q - 1 : 1
  }
  return c
}

/** HintBitUnpack of FIPS 204 (Algorithm 21); null if malformed. */
function decodeHints(bytes, k, omega) {
  const h = Array.from({length: k}, () => new Uint8Array(N))
  let at = 0
  for (let i = 0; i < k; i++) {
    const end = bytes[omega + i]
    if (end < at || end > omega) return null
    for (let j = at; j < end; j++) {
      if (j > at && bytes[j - 1] >= bytes[j]) return null
      h[i][bytes[j]] = 1
    }
    at = end
  }
  for (; at < omega; at++) if (bytes[at]) return null
  return h
}

function useHint(h, r, gamma2) {
  const m = (Q - 1) / (2 * gamma2)
  let r0 = r % (2 * gamma2)
  if (r0 > gamma2) r0 -= 2 * gamma2
  let r1
  if (r - r0 === Q - 1) { r1 = 0; r0 -= 1 } else r1 = (r - r0) / (2 * gamma2)
  return h ? (r1 + (r0 > 0 ? 1 : m - 1)) % m : r1
}

/**
 * w1Encode(w1') of ML-DSA.Verify (FIPS 204, Algorithm 8), null if the hints of the signature are malformed.
 * `stream` replaces SHAKE256(c_tilde) in refill.mjs only.
 */
export function computeW1(level, publicKey, signature, stream) {
  const {k, l, tau, bits, gamma2, omega, ct, sig, w1bits} = params(level)
  if (publicKey.length !== 32 + 320 * k) throw new Error('bad public key length')
  if (signature.length !== sig) throw new Error('bad signature length')
  const gamma1 = 2 ** (bits - 1), size = 32 * bits
  const h = decodeHints(signature.subarray(ct + l * size), k, omega)
  if (!h) return null
  const A = recoverAhat(publicKey.slice(0, 32), k, l)
  const c = ntt(sampleInBall(stream ?? shake256(signature.subarray(0, ct), {dkLen: 8 * RATE}), tau))
  const z = Array.from({length: l}, (_, i) =>
    ntt(unpack(signature.subarray(ct + size * i, ct + size * (i + 1)), bits).map(v => gamma1 - v)))
  const out = new Uint8Array(k * 32 * w1bits)
  for (let i = 0; i < k; i++) {
    const t = ntt(polyShiftD(unpack(publicKey.subarray(32 + 320 * i, 352 + 320 * i), 10)))
    const w = new Int32Array(N)
    for (let n = 0; n < N; n++) {
      let s = Q - (c[n] * t[n]) % Q                // products below 2^46
      for (let j = 0; j < l; j++) s += (Number(A[i][j][n]) * z[j][n]) % Q
      w[n] = s % Q
    }
    nttInv(w).forEach((r, n) => {
      const v = useHint(h[i][n], r, gamma2), bit = w1bits * n, at = i * 32 * w1bits + (bit >> 3)
      const x = v << (bit & 7)
      out[at] |= x & 255
      if (x >> 8) out[at + 1] |= x >> 8
    })
  }
  return out
}

/** mu of FIPS 204 for ML-DSA.Verify (pure, with a context of 255 bytes at most). */
export function computeMu(publicKey, message, context = new Uint8Array(0)) {
  if (context.length > 255) throw new Error('context too long')
  const tr = shake256(publicKey, {dkLen: 64})
  return shake256(concat(tr, Uint8Array.of(0, context.length), context, message), {dkLen: 64})
}

/** Write state j = 1, 2, 3 (200 bytes) into the hint: see hint.py. */
function place(hint, state, j) {
  const set = (word, bit) => { hint[32 * word + 31 - (bit >> 3)] |= 1 << (bit & 7) }
  for (let i = 0; i < 25; i++) {
    const row = 3 * (i >> 2)
    for (let z = 0; z < 64; z++) {
      if (!((state[8 * i + (z >> 3)] >> (z & 7)) & 1)) continue
      if (i === 24 && z < 16) set(18, 4 * (16 * j + z))
      else if ((i & 3) === 3) set(row + j - 1, 4 * z)
      else set(row + (i & 3), 4 * z + j)
    }
  }
}

/** The hint for mu || w1, and the digest it leads to. */
export function sponge(level, mu, w1) {
  const {ct, states} = params(level)
  const input = concat(mu, w1)
  const padded = new Uint8Array((Math.floor(input.length / RATE) + 1) * RATE)
  padded.set(input)
  padded[input.length] = 0x1f
  padded[padded.length - 1] |= 0x80
  const state = new Uint8Array(200), hint = new Uint8Array(HINT_BYTES)
  const view = new DataView(state.buffer), words = new Uint32Array(50)
  for (let block = 1; block * RATE <= padded.length; block++) {
    for (let i = 0; i < RATE; i++) state[i] ^= padded[(block - 1) * RATE + i]
    const column = states.indexOf(block)
    if (column >= 0) place(hint, state, column + 1)
    for (let i = 0; i < 50; i++) words[i] = view.getUint32(4 * i, true)
    keccakP(words)
    for (let i = 0; i < 50; i++) view.setUint32(4 * i, words[i], true)
  }
  return {hint, digest: state.slice(0, ct)}
}

/** The 600-byte hint of a valid signature; throws if the signature is not valid. */
export function computeHint(level, publicKey, signature, message, context) {
  const w1 = computeW1(level, publicKey, signature)
  if (w1) {
    const {hint, digest} = sponge(level, computeMu(publicKey, message, context), w1)
    if (digest.every((b, i) => b === signature[i])) return hint
  }
  throw new Error('invalid signature')
}

/** signature || hint, the signature argument of the hinted verifiers. */
export function appendHint(level, publicKey, signature, message, context) {
  return concat(signature, computeHint(level, publicKey, signature, message, context))
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [level, ...hex] = process.argv.slice(2)
  const bytes = x => Uint8Array.from(Buffer.from((x ?? '').replace(/^0x/, ''), 'hex'))
  console.log('0x' + Buffer.from(appendHint(Number(level), ...hex.map(bytes))).toString('hex'))
}
