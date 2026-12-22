// SPDX-License-Identifier: MIT
// Key compiler for DFXG: the six DF row programs of pre-key.mjs, three per
// contract. A 14-byte prologue jumps to row k = calldata[0]; every row
// starts with a JUMPDEST and ends with its own RETURN. The root contract
// carries the directory after its rows: child address (32 bytes) and tr.
import assert from 'node:assert/strict'
import {getBytes, hexlify, zeroPadValue} from 'ethers'
import {compileKey as compileRows} from '../pre-key.mjs'

export const ROW = 18269
export const STRIDE = ROW + 1
export const BASE = 14
export const DIR = BASE + 3 * STRIDE // 54824, read by DFXG._rowsG
const h2 = n => n.toString(16).padStart(4, '0')
// PUSH0 CALLDATALOAD PUSH1 248 SHR PUSH2 STRIDE MUL PUSH2 BASE ADD JUMP
export const PROLOGUE = '5f3560f81c61' + h2(STRIDE) + '0261' + h2(BASE) + '0156'
assert.equal(PROLOGUE.length / 2, BASE)

export function compileKey(pk) {
  const k = compileRows(pk)
  const body = rows => '0x' + PROLOGUE + rows.map(r => {
    assert.equal((r.length - 2) / 2, ROW)
    return '5b' + r.slice(2)
  }).join('')
  const programs = [body(k.programs.slice(0, 3)), body(k.programs.slice(3))]
  assert.equal((programs[1].length - 2) / 2, DIR)
  return {raw: k.raw, key: k.key, tr: k.tr, programs}
}

export function bindRoot({programs, tr}, children) {
  assert.equal(children.length, 1)
  const code = programs[0] + zeroPadValue(children[0], 32).slice(2) + tr.slice(2)
  assert.equal(getBytes(code).length, DIR + 96)
  return hexlify(getBytes(code))
}
