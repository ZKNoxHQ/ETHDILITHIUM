// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// ML-DSA-44 and ML-DSA-87 key slabs (DFQ44*, DFQ87*). Mirrors fill() and
// constant() of slab/gen4487.py. make('X') compiles the contracts of the
// Osaka layouts, make('G') those of the 65,536-byte limit. The root contract
// ends with the directory: the other contract addresses in order, then tr.
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {getBytes, getAddress, hexlify, zeroPadValue} from 'ethers'
import {blob44} from '../bench/mldsa/blob44.mjs'
import {publicKeyToBlob87} from '../js/mldsa87.js'

const Q = 8380417n
const layouts = {}
export const slabLayout = level =>
  layouts[level] ??= JSON.parse(fs.readFileSync(new URL(`./slab${level}.json`, import.meta.url), 'utf8'))

export function make(fork) {
  return function compiler(level) {
    const s = slabLayout(level)
    const {rows: K, columns: L, width: W} = s
    const contracts = s.contracts[fork]
    const scales = s.scales.map(BigInt), lanes = s.lanes.map(BigInt)
    function compile(pk) {
      const bytes = getBytes(pk)
      assert.equal(bytes.length, K === 4 ? 1312 : 2592)
      const b = Buffer.from(getBytes(K === 4 ? blob44(bytes) : publicKeyToBlob87(bytes)))
      assert.equal(b.length, K * (L + 1) * 1056 + 96)
      const residue = (poly, i) => {
        const x = BigInt(b.readUInt32BE(1056 * poly + 32 + 4 * (i ^ 7)))
        assert(x < Q)
        return x
      }
      // Lane j of the constant of (row, coefficient i, group g) is column
      // g*W + j of the matrix; column L is -t1.
      const constant = (row, i, g) => {
        let out = 0n
        for (let j = 0; j < W; j++) {
          const col = g * W + j
          const x = col === L ? Q - residue(K * L + row, i) : residue(L * row + col, i)
          out |= (x * scales[i] * lanes[j] % Q) << BigInt(49 * j)
        }
        return out
      }
      const programs = []
      let first = 0
      for (const [nq, , name] of contracts) {
        const shape = s.shapes[name]
        const code = Buffer.from(shape.template, 'hex')
        for (const [dst, size, kind, ...arg] of shape.patches) {
          if (kind === 'k') {
            const [m, which] = arg
            code.write(s.ktable[first + m][{0: 0, 2: 1, 3: 2}[which]], dst, size, 'hex')
          } else {
            const [r, m, i, g] = arg
            const v = constant(r, 4 * (first + m) + i, g) << BigInt(i >= 2 ? s.khigh : s.kshift)
            assert(v < 1n << BigInt(8 * size))
            code.write(v.toString(16).padStart(2 * size, '0'), dst, size, 'hex')
          }
        }
        assert.equal(code.length, shape.size)
        programs.push(hexlify(code))
        first += nq
      }
      assert.equal(first, 64)
      return {programs, tr: hexlify(b.subarray(-64))}
    }
    function bind({programs, tr}, children) {
      const addrs = children.map(getAddress)
      assert.equal(addrs.length, contracts.length - 1)
      assert(new Set(addrs).size === addrs.length && addrs.every(a => BigInt(a) !== 0n))
      return programs[0] + addrs.map(a => zeroPadValue(a, 32).slice(2)).join('') + tr.slice(2)
    }
    return {compile, bind, k: contracts.length}
  }
}
