// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// ML-DSA-65 key slabs for DFQ65X2: four contracts of one slab (Osaka).
// keyg.mjs packs the same slabs two per contract for DFQ65G2.
// Mirrors fill() and transform() of slab/gen.py.
// compiler(level) also gives the Osaka key contracts of 44 and 87 (key4487.mjs).
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {getBytes, hexlify, zeroPadValue} from 'ethers'
import {publicKeyToKron65} from '../js/kronecker65.js'
import {make} from './key4487.mjs'

export const layout = JSON.parse(fs.readFileSync(new URL('./slab.json', import.meta.url), 'utf8'))
const Q = 8380417n
const ROW = 8960
const {rows: ROWS, quartets: QUARTETS, slabs: SLABS} = layout
const big = (buf, at, n) => BigInt('0x' + buf.toString('hex', at, at + n))
const put = (code, at, n, v) => {
  assert(v >= 0n && v < 1n << BigInt(8 * n))
  code.write(v.toString(16).padStart(2 * n, '0'), at, n, 'hex')
}

/** Scale every constant of a coefficient, and each matrix lane, and negate t1Hat, row by row. */
export function precompose(raw) {
  const key = Buffer.from(getBytes(raw))
  assert.equal(key.length, ROWS * ROW + 64)
  for (let row = 0; row < ROWS; row++) {
    const base = row * ROW
    for (let i = 0; i < 256; i++) {
      const scale = BigInt(layout.scales[i]), p = base + 31 * i
      const x = big(key, p, 31)
      let y = 0n
      for (let j = 0n; j < 5n; j++) {
        const a = (x >> (49n * j)) & 0x7fffffn
        assert(a < Q)
        y |= (a * scale * BigInt(layout.lanes[Number(j)]) % Q) << (49n * j)
      }
      assert.equal(x >> 245n, 0n)
      put(key, p, 31, y)
      const t = base + 7936 + 32 * (i >> 3) + 4 * (7 - (i & 7))
      const v = BigInt(key.readUInt32BE(t))
      assert(v < Q)
      key.writeUInt32BE(Number((Q - v) * scale % Q), t)
    }
  }
  return key
}

/** Contract c of a shape: `units` slabs, quartets 16*units*c onwards, all six rows. */
export function compileSlab(key, c, shape = layout) {
  const code = Buffer.from(shape.template, 'hex')
  const first = QUARTETS * (shape.units || 1) * c
  for (const [dst, size, kind, ...arg] of shape.patches) {
    if (kind === 'k') {
      const [m, which] = arg
      code.write(layout.ktable[first + m][{0: 0, 2: 1, 3: 2}[which]], dst, size, 'hex')
    } else if (kind === 'a') {
      const [r, m, i] = arg
      const p = ROW * r + 31 * (4 * (first + m) + i + 1) - 28
      put(code, dst, size, big(key, p, 28) << BigInt(i >= 2 ? layout.khigh : layout.kshift))
    } else {
      const [r, m, odd] = arg
      const n = first + m
      const p = ROW * r + 7936 + 32 * ((n >> 1) + 1) - 16 * (n & 1) - 4 * odd - 11
      put(code, dst, size, big(key, p + 8, 3) + (big(key, p, 3) << BigInt(layout.hi)))
    }
  }
  assert.equal(code.length, shape.size)
  return hexlify(code)
}

/** compileKey and bindRoot for a shape. The root carries the other addresses and tr after its code. */
export function slabCompiler(shape) {
  const count = SLABS / (shape.units || 1)
  return {
    compileKey(pk) {
      const raw = getBytes(publicKeyToKron65(pk, 31)), key = precompose(raw)
      return {raw, key, tr: hexlify(key.subarray(-64)), programs: Array.from({length: count}, (_, c) => compileSlab(key, c, shape))}
    },
    bindRoot({programs, tr}, children) {
      assert.equal(children.length, count - 1)
      return programs[0] + children.map(a => zeroPadValue(a, 32).slice(2)).join('') + tr.slice(2)
    }
  }
}

export const {compileKey, bindRoot} = slabCompiler(layout)

/** compiler(level) of glam/mkscen.mjs for a fork: 65 from this module, 44 and 87 from key4487.mjs. */
export const forFork = (fork, own) => level =>
  level === 65 ? {compile: own.compileKey, bind: own.bindRoot, k: SLABS / (fork === 'X' ? 1 : layout.wide.units)} : make(fork)(level)
export const compiler = forFork('X', {compileKey, bindRoot})
