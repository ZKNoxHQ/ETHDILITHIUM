// node glam/mkscen.mjs OUT.json [COUNT] -- scenario for glam/ksbench (revm),
// run from bench/key-specific.
// Env: LEVEL (65, 44 or 87), IMPL (creation hex file, default artifacts/DFX.bin
// or out/levels/DFX{44,87}.bin), HELPER (init hex file, default
// fast/f1600_65_init.hex; "none" deploys no helper and passes no constructor
// argument), KEYMOD (module exporting compileKey and bindRoot, or
// compiler(level), relative to bench/key-specific; default ./pre-key.mjs or
// ./levels/key.mjs), SPEC (OSAKA or AMSTERDAM), NEG=1 adds a modified digest
// per key, TESTS=1 adds the functional suite of test-x.mjs, DIRECT=revert
// requires direct calls to the implementation to revert at every kernel size,
// BOUNDARIES names the boundary sets of out/inputs/LEVEL (comma separated,
// default boundaries,boundaries_glam).
import fs from 'node:fs'
import * as e from 'ethers'
const LEVEL = Number(process.env.LEVEL || 65)
const KEYMOD = process.env.KEYMOD || (LEVEL === 65 ? './pre-key.mjs' : './levels/key.mjs')
const mod = await import(new URL(KEYMOD, 'file://' + process.cwd() + '/').href)
// levels/key.mjs exports compiler(level); the 65 modules export compileKey and bindRoot.
const {compileKey, bindRoot} = mod.compiler ? (({compile, bind}) => ({compileKey: compile, bindRoot: bind}))(mod.compiler(LEVEL)) : mod
const file = p => fs.readFileSync(p, 'utf8').trim()
const [out, countArg] = process.argv.slice(2)
const count = Number(countArg || 100)
const load = n => JSON.parse(file('out/inputs/' + LEVEL + '/' + n + '.json'))
const wallet = load('wallet' + LEVEL), vectors = load('mldsa' + LEVEL + '_vectors').vectors
const abi = new e.Interface(['function verify(bytes,bytes32,bytes) view returns(bytes4)'])
const fips = new e.Interface(['function verify(bytes,bytes,bytes,bytes) view returns(bool)'])
const reg = new e.Interface(['function setKey(bytes) returns(bytes)'])
const sender = new e.Wallet(e.id('local t8n public fixture only'))
const create = nonce => e.getCreateAddress({from: sender.address, nonce})
const slot = e.toBeHex(BigInt(e.id('eip1967.proxy.implementation')) - 1n, 32)
const proxyCode = '0x365f5f375f5f365f7f' + slot.slice(2) + '545af43d5f5f3e6036573d5ffd5b3d5ff3'
const noHelper = process.env.HELPER === 'none'
const deploy = []
if (!noHelper) deploy.push({init: '0x' + file(process.env.HELPER || 'fast/f1600_65_init.hex'), expect: create(0)})
const impl = create(deploy.length)
deploy.push({init: '0x' + file(process.env.IMPL || (LEVEL === 65 ? 'artifacts/DFX.bin' : 'out/levels/DFX' + LEVEL + '.bin')) + (noHelper ? '' : e.zeroPadValue(create(0), 32).slice(2)), expect: impl})
const accounts = [], calls = []
const A = n => e.getAddress('0x' + (0x1000000000000000000000000000000000000000n + BigInt(n)).toString(16))
const W = '00'.repeat(28)
const call = (to, data, expect, label) => calls.push({to, data, expect, label})
for (let i = 0; i < count; i++) {
  const {count: c, hash, sig} = wallet[i]
  const compiled = compileKey(vectors[c].pk)
  const rows = []
  for (let j = 1; j < compiled.programs.length; j++) {
    const a = A(1000 + 16 * i + j)
    accounts.push({addr: a, code: compiled.programs[j]})
    rows.push(a)
  }
  const root = A(1000 + 16 * i)
  accounts.push({addr: root, code: bindRoot(compiled, rows)})
  const proxy = A(16 * i + 1)
  accounts.push({addr: proxy, code: proxyCode, storage: [[slot, e.zeroPadValue(impl, 32)], [e.ZeroHash, e.zeroPadValue(root, 32)]]})
  const data = abi.encodeFunctionData('verify', ['0x', hash, sig])
  call(proxy, data, data.slice(0, 10) + W, 'valid')
  if (process.env.NEG || process.env.TESTS) call(proxy, abi.encodeFunctionData('verify', ['0x', e.toBeHex(BigInt(hash) ^ 1n, 32), sig]), '0xffffffff' + W, 'badmsg')
  if (!process.env.TESTS) continue
  const v = vectors[c]
  const one = e.zeroPadValue('0x01', 32), zero = e.ZeroHash
  call(proxy, fips.encodeFunctionData('verify', ['0x', v.msg, v.sig, v.ctx]), one, 'fips')
  call(proxy, fips.encodeFunctionData('verify', ['0x', v.msg, v.sig, '0x01']), zero, 'fips-ctx')
  const badSig = e.toBeHex(parseInt(sig.slice(2, 4), 16) ^ 1, 1) + sig.slice(4)
  call(proxy, abi.encodeFunctionData('verify', ['0x', hash, badSig]), '0xffffffff' + W, 'badsig')
  call(proxy, abi.encodeFunctionData('verify', ['0x', hash, sig.slice(0, -2)]), '0xffffffff' + W, 'shortsig')
  if (i) {
    const prior = wallet[i - 1]
    call(proxy, abi.encodeFunctionData('verify', ['0x', prior.hash, prior.sig]), '0xffffffff' + W, 'otherkey')
  }
  if (!i) {
    for (const name of (process.env.BOUNDARIES || 'boundaries,boundaries_glam').split(',')) {
      if (!fs.existsSync('out/inputs/' + LEVEL + '/' + name + '.json')) continue
      for (const b of load(name)) call(proxy, fips.encodeFunctionData('verify', ['0x', b.msg, b.sig, b.ctx]), b.valid ? one : zero, name)
    }
    call(proxy, abi.encodeFunctionData('verify', ['0x01', hash, sig]), 'revert', 'pk')
    call(proxy, reg.encodeFunctionData('setKey', ['0x']), 'revert', 'setKey')
    call(impl, abi.encodeFunctionData('verify', ['0x', hash, sig]), process.env.DIRECT || 'any', 'direct')
    // A direct call to the implementation must never reach a kernel through
    // an ABI selector, whatever the calldata size.
    if (process.env.DIRECT) {
      const base = abi.encodeFunctionData('verify', ['0x', hash, sig])
      const fbase = fips.encodeFunctionData('verify', ['0x', v.msg, v.sig, v.ctx])
      for (const n of [32, 48, 64, 93, 98, 115, 116, 128, 160, 582, 644, 800, 832, 1088, 2048, 2080, 2104, 8192, 10240, 12288]) {
        for (const d of [base, fbase]) {
          const b = e.getBytes(d)
          const data = e.hexlify(n <= b.length ? b.slice(0, n) : e.concat([b, new Uint8Array(n - b.length)]))
          call(impl, data, 'revert', 'direct-sized')
        }
      }
    }
  }
}
fs.writeFileSync(out, JSON.stringify({sender: sender.address, spec: process.env.SPEC || 'OSAKA', deploy, accounts, calls}))
console.log('scenario', out, 'calls', calls.length)
