// SPDX-License-Identifier: MIT
// Key compiler of the tail layouts. A key becomes K row programs
// (tail/generated/row*.json), packed per contract as tail/generated/packing.json
// says:
//   G  three or four rows per contract behind a prologue that selects the row
//      by calldata size;
//   X  one row per contract, except the last row, which is cut in fragments:
//      a child contract that carries one is prologue, row, JUMPDEST, fragment.
// The root contract ends with the directory: the other contract addresses in
// order, then tr.
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {getBytes, getAddress, hexlify, zeroPadValue} from 'ethers'
import {publicKeyToKron65} from '../js/kronecker65.js'
import {blob44} from '../bench/mldsa/blob44.mjs'
import {publicKeyToBlob87} from '../js/mldsa87.js'

const Q = 8380417
const here = new URL('./generated/', import.meta.url)
const json = n => JSON.parse(fs.readFileSync(new URL(n, here), 'utf8'))
const packing = json('packing.json')

// 65: the Kronecker key of js/kronecker65.js, each coefficient scaled for its
// lane (tail/rows.py: factors). A matrix word keeps its five 49-bit lanes; the
// -t1 residues of coefficients i and i + 2 share one 9-byte constant, lanes at
// bit 0 and bit t1. fill(tpl, r) compiles row r into a row or fragment template.
function key65(pk) {
  const q = BigInt(Q)
  const raw = Buffer.from(getBytes(publicKeyToKron65(getBytes(pk), 31)))
  assert.equal(raw.length, 53824)
  function fill(tpl, r) {
    const row = raw.subarray(8960 * r, 8960 * (r + 1)), code = Buffer.from(tpl.prefix, 'hex'), t1 = BigInt(tpl.t1)
    for (const [dst, src, size] of tpl.patches) {
      assert.equal(size, 28)
      const i = (src - 3) / 31, scale = BigInt(tpl.scales[i])
      const x = BigInt('0x' + row.toString('hex', 31 * i, 31 * i + 31))
      let y = 0n
      for (let j = 0n; j < 5n; j++) {
        const a = (x >> (49n * j)) & 0x7fffffn
        assert(a < q)
        y |= (a * scale % q) << (49n * j)
      }
      assert.equal(code[dst - 1], 0x7b)
      code.write(y.toString(16).padStart(56, '0'), dst, 28, 'hex')
    }
    const t = i => {
      const v = BigInt(row.readUInt32BE(7936 + 32 * (i >> 3) + 4 * (7 - (i & 7))))
      assert(v < q)
      return (q - v) * BigInt(tpl.scales[i]) % q
    }
    for (const [dst, i] of tpl.pairs) {
      assert.equal(code[dst - 1], 0x68)
      code.write(((t(i + 2) << t1) | t(i)).toString(16).padStart(18, '0'), dst, 9, 'hex')
    }
    return code
  }
  return {fill, tr: raw.subarray(-64)}
}

// 44 and 87: the constants of levels/key.mjs, scaled for the lanes of the tail rows.
function key4487(level, pk) {
  const k = level === 44 ? 4 : 8, l = level === 44 ? 4 : 7
  const bytes = getBytes(pk)
  assert.equal(bytes.length, k === 4 ? 1312 : 2592)
  const b = Buffer.from(getBytes(k === 4 ? blob44(bytes) : publicKeyToBlob87(bytes)))
  assert.equal(b.length, k * (l + 1) * 1056 + 96)
  function fill(tpl, row) {
    const {scales, patches, width} = tpl, size = width === 5 ? 29 : 22
    const program = Buffer.from(tpl.code, 'hex')
    for (const [at, i, g] of patches) {
      let packed = 0n
      for (let j = width - 1; j >= 0; j--) {
        const col = g * width + j
        const poly = col === l ? k * l + row : l * row + col
        const x = b.readUInt32BE(1056 * poly + 32 + 4 * (i ^ 7))
        assert(x < Q)
        const scaled = ((col === l ? Q - x : x) * scales[i]) % Q
        packed = (packed << 49n) | BigInt(scaled)
      }
      if (width === 5) packed <<= 11n
      assert.equal(program[at - 1], 95 + size)
      program.write(packed.toString(16).padStart(2 * size, '0'), at, size, 'hex')
    }
    return program
  }
  return {fill, tr: b.subarray(-64)}
}

export function make(fork) {
  return function compiler(level) {
    const p = packing[fork + level], main = json(p.template)
    const pieces = p.fragments.map(f => ({...f, tpl: json(f.template)}))
    const prologue = Buffer.from(p.prologue, 'hex')
    function compile(pk) {
      const {fill, tr} = level === 65 ? key65(pk) : key4487(level, pk)
      const programs = []
      for (let c = 0; c < p.contracts; c++) {
        let code
        if (p.per > 1) {
          const mine = []
          for (let r = p.per * c; r < Math.min(p.rows, p.per * (c + 1)); r++) mine.push(Buffer.from([0x5b]), fill(main, r))
          code = Buffer.concat([prologue, ...mine])
        } else {
          code = fill(main, c)
          const piece = pieces.find(f => f.contract === c)
          if (piece) {
            // The last row, p.rows - 1, has no contract: this is one of its fragments.
            const fragment = fill(piece.tpl, p.rows - 1)
            assert.equal(fragment.length, piece.size)
            code = Buffer.concat([prologue, code, Buffer.from([0x5b]), fragment])
            assert.equal(prologue.readUInt16BE(6), 9 + code.length - fragment.length - 10)
          }
        }
        programs.push(hexlify(code))
      }
      assert.equal(getBytes(programs[0]).length, p.rows_end)
      return {programs, tr: hexlify(tr)}
    }
    function bind({programs, tr}, children) {
      const addrs = children.map(getAddress)
      assert.equal(addrs.length, p.contracts - 1)
      assert(new Set(addrs).size === addrs.length && addrs.every(a => BigInt(a) !== 0n))
      const code = programs[0] + addrs.map(a => zeroPadValue(a, 32).slice(2)).join('') + tr.slice(2)
      assert.equal(getBytes(code).length, p.root_size)
      return code
    }
    return {compile, bind, k: p.contracts}
  }
}
