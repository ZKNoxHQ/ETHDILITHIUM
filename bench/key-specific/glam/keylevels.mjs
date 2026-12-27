// SPDX-License-Identifier: MIT
// Key compiler for DFX44G and DFX87G. The row programs of levels/key.mjs,
// unchanged, packed per contract after a 16-byte prologue that jumps to row
// calldata[ROW_IN] (the byte after the row input). The first contract
// carries the directory: the other contract addresses, then tr.
import assert from 'node:assert/strict'
import {getAddress, getBytes, hexlify, zeroPadValue} from 'ethers'
import {compiler as rows} from '../levels/key.mjs'

const P = {44: {row_in: 8192, row: 16311, per: 4}, 87: {row_in: 16384, row: 21943, per: 2}}
const h2 = n => n.toString(16).padStart(4, '0')

export function compiler(level) {
  const {compile: compileRows, k} = rows(level)
  const {row_in, row, per} = P[level]
  const stride = row + 1, base = 16
  const prologue = '61' + h2(row_in) + '3560f81c61' + h2(stride) + '0261' + h2(base) + '0156'
  assert.equal(prologue.length / 2, base)
  const contracts = k / per
  function compile(pk) {
    const {programs, tr} = compileRows(pk)
    assert.equal(programs.length, k)
    const out = []
    for (let c = 0; c < contracts; c++) {
      out.push('0x' + prologue + programs.slice(per * c, per * c + per).map(p => {
        assert.equal((p.length - 2) / 2, row)
        return '5b' + p.slice(2)
      }).join(''))
    }
    return {programs: out, tr}
  }
  function bind({programs, tr}, children) {
    const addrs = children.map(getAddress)
    assert.equal(addrs.length, contracts - 1)
    const code = programs[0] + addrs.map(a => zeroPadValue(a, 32).slice(2)).join('') + tr.slice(2)
    assert(getBytes(code).length <= 65536)
    return hexlify(getBytes(code))
  }
  return {compile, bind, k: contracts}
}
