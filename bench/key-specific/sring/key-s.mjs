// SPDX-License-Identifier: MIT
// Key compiler of the S layout (DFS44G3). A key becomes one slab of 64 words
// (sring/generated/slab44.json, written by sring/slab.py). For point n, row i
// and column j (the four matrix columns, then -t1 2^13) the four NTT values
// of the key polynomial at the indices point[n] (sring/smath.py: POINT) are
// the values of an element of S = Z_q[Z]/(Z^4 + 1) at the four roots of
// Z^4 + 1; its four coefficients become one constant of four 56-bit lanes of
// Plantard multipliers b q^-1 mod 2^56 with b = -w 2^56 mod q, times 2^-56
// modulo 2^224 + 1 (the forward outputs carry their residues one lane up).
// The element is negated for the points n >= 40 (n1 = 5, 6, 7): the slab
// adds where the transform subtracts (sring/slab.py).
// The root contract is the slab, then tr.
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {getBytes, hexlify} from 'ethers'
import {blob44} from '../bench/mldsa/blob44.mjs'

const Q = 8380417
// SRING_SLAB=compact selects the compact form of the contract (the same constants, sring/slab.py).
const FILE = process.env.SRING_SLAB === 'compact' ? './generated/slab44c.json' : './generated/slab44.json'
const tpl = JSON.parse(fs.readFileSync(new URL(FILE, import.meta.url), 'utf8'))
assert.equal(tpl.q, Q)
assert.equal(tpl.lane, 56)
const B = 1n << 56n, NP = (1n << 224n) + 1n, QB = BigInt(Q)
const QINV = BigInt(tpl.qinv), BINV = BigInt(tpl.binv)
assert.equal(tpl.point.length, 64)
assert.equal((QB * QINV) % B, 1n)
assert.equal((B * BINV) % NP, 1n)

// Element of S taking the values v at the four roots (tpl.vinv: the elements with one value 1).
function element(v) {
  return [0, 1, 2, 3].map(u => Number(v.reduce((acc, x, k) => (acc + BigInt(x) * BigInt(tpl.vinv[k][u])) % QB, 0n)))
}

// Four coefficients to one constant, lane u at bit 56 u.
function constant(el) {
  let w = 0n
  for (let u = 3; u >= 0; u--) {
    const b = (QB - ((BigInt(el[u]) << 56n) % QB)) % QB
    w = (w << 56n) | ((b * QINV) % B)
  }
  return ((w * BINV) % NP).toString(16).padStart(56, '0')
}

export function compiler(level) {
  assert.equal(level, 44)
  const k = 4, l = 4
  function compile(pk) {
    const bytes = getBytes(pk)
    assert.equal(bytes.length, 1312)
    const b = Buffer.from(getBytes(blob44(bytes)))
    assert.equal(b.length, k * (l + 1) * 1056 + 96)
    const value = (poly, i) => {
      const x = b.readUInt32BE(1056 * poly + 32 + 4 * (i ^ 7))
      assert(x < Q)
      return x
    }
    const code = Buffer.from(tpl.code, 'hex')
    for (const [at, n, row, col] of tpl.patches) {
      const poly = col === l ? k * l + row : l * row + col
      const minus = (col === l) !== tpl.neg.includes(n >> 3)
      const v = tpl.point[n].map(i => value(poly, i)).map(x => (minus ? (Q - x) % Q : x))
      assert.equal(code[at - 1], 0x7b)
      code.write(constant(element(v)), at, 28, 'hex')
    }
    assert.equal(code.length, tpl.size)
    return {programs: [hexlify(code)], tr: hexlify(b.subarray(-64))}
  }
  function bind({programs, tr}, children) {
    assert.equal(children.length, 0)
    const code = programs[0] + tr.slice(2)
    assert.equal(getBytes(code).length, tpl.size + 64)
    return code
  }
  return {compile, bind, k: 1}
}
