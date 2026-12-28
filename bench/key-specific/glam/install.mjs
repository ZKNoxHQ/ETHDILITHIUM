// SPDX-License-Identifier: MIT
// node glam/install.mjs OUT.json LEVEL KEYMOD [COUNT] -- per-key row installation
// scenario for ksbench (deploy mode): children first, then the root with the
// directory, each as its own creation transaction as in fast/ and levels/.
import fs from 'node:fs'
import * as e from 'ethers'
const [out, levelArg, keymod, countArg] = process.argv.slice(2)
const LEVEL = Number(levelArg), count = Number(countArg || 10)
const mod = await import(new URL(keymod, 'file://' + process.cwd() + '/').href)
const {compileKey, bindRoot} = mod.compiler ? (({compile, bind}) => ({compileKey: compile, bindRoot: bind}))(mod.compiler(LEVEL)) : mod
const vectors = JSON.parse(fs.readFileSync('out/inputs/' + LEVEL + '/mldsa' + LEVEL + '_vectors.json', 'utf8')).vectors
// The keys of the verification benchmark (mkscen.mjs): vectors[wallet[i].count].
const wallet = JSON.parse(fs.readFileSync('out/inputs/' + LEVEL + '/wallet' + LEVEL + '.json', 'utf8'))
const sender = new e.Wallet(e.id('local t8n public fixture only'))
const create = nonce => e.getCreateAddress({from: sender.address, nonce})
const init = code => {
  const n = e.getBytes(code).length
  return '0x61' + e.toBeHex(n, 2).slice(2) + '80600a5f395ff3' + code.slice(2)
}
const deploy = []
for (let i = 0; i < count; i++) {
  const compiled = compileKey(vectors[wallet[i].count].pk)
  const children = []
  for (let j = 1; j < compiled.programs.length; j++) {
    children.push(create(deploy.length))
    deploy.push({init: init(compiled.programs[j]), expect: create(deploy.length)})
  }
  deploy.push({init: init(bindRoot(compiled, children)), expect: create(deploy.length)})
}
fs.writeFileSync(out, JSON.stringify({sender: sender.address, spec: process.env.SPEC || 'OSAKA', deploy, accounts: [], calls: [], group: count}))
console.log('install scenario', out, 'creations', deploy.length)
