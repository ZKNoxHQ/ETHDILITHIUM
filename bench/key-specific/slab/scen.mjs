// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// node slab/scen.mjs OUT.json [COUNT]   (from bench/key-specific)
// The scenario of glam/mkscen.mjs (same environment variables) plus three
// cases on the first key that only a slab layout has:
//   swapped    contracts 0 and 1 exchanged: every call succeeds, w1 is wrong
//   dangling   the first child address has no code: revert
//   otherroot  the proxy of key 0 points to the root of key 1
// Everything is derived from the scenario itself: the root of a key is the
// address in slot zero of its proxy and ends with the directory.
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {execFileSync} from 'node:child_process'
const [out, count = '100'] = process.argv.slice(2)
execFileSync('node', ['glam/mkscen.mjs', out, count], {stdio: ['ignore', 'ignore', 'inherit']})
const sc = JSON.parse(fs.readFileSync(out, 'utf8'))
const lower = a => a.toLowerCase()
const account = a => sc.accounts.find(x => lower(x.addr) === lower(a))
const valid = sc.calls.filter(c => c.label === 'valid')
const proxy = account(valid[0].to), other = account(valid[1].to)
const rootOf = p => '0x' + p.storage[1][1].slice(-40)
const root = account(rootOf(proxy))
// Key 0 comes first: mkscen.mjs pushes its children, then its root.
const at = sc.accounts.indexOf(root)
const kids = sc.accounts.slice(0, at)
const dir = 64 * kids.length + 128               // hex digits: addresses, then tr
const body = root.code.slice(0, -dir), tail = root.code.slice(-dir)
assert(kids.length >= 1 && body.length === kids[0].code.length)
kids.forEach((k, i) => assert.equal(lower('0x' + tail.slice(64 * i + 24, 64 * i + 64)), lower(k.addr)))
const fresh = n => '0x2' + n.toString(16).padStart(39, '0')
const word = a => a.slice(2).toLowerCase().padStart(64, '0')
const fail = '0xffffffff' + '00'.repeat(28)
const add = (label, rootCode, extra, expect) => {
  const n = sc.accounts.length
  for (const [i, code] of extra.entries()) sc.accounts.push({addr: fresh(n + i + 1), code})
  sc.accounts.push({addr: fresh(n), code: rootCode})
  const p = fresh(n + extra.length + 1)
  sc.accounts.push({addr: p, code: proxy.code, storage: [proxy.storage[0], [proxy.storage[1][0], '0x' + word(fresh(n))]]})
  sc.calls.push({to: p, data: valid[0].data, expect, label})
}
{
  // The former root body becomes the first child, the former first child the root.
  const n = sc.accounts.length
  add('swapped', kids[0].code + word(fresh(n + 1)) + tail.slice(64), [body], fail)
  add('dangling', body + word(fresh(0xdead0000)) + tail.slice(64), [], 'revert')
  const p = fresh(sc.accounts.length)
  sc.accounts.push({addr: p, code: proxy.code, storage: [proxy.storage[0], other.storage[1]]})
  sc.calls.push({to: p, data: valid[0].data, expect: fail, label: 'otherroot'})
}
fs.writeFileSync(out, JSON.stringify(sc))
console.log('scenario', out, 'calls', sc.calls.length, 'contracts per key', kids.length + 1)
