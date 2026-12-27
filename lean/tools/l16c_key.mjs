// SPDX-License-Identifier: MIT
// L16c: compile a public key with the key compiler of the S layout (sring/key-s.mjs of KSROOT) and print the
// root contract (slab code, then tr) as hex. Usage: node tools/l16c_key.mjs KSROOT PKHEX [compact]
const [ksroot, pkhex, form] = process.argv.slice(2)
if (form === 'compact') process.env.SRING_SLAB = 'compact'
const mod = await import(ksroot + '/sring/key-s.mjs')
const c = mod.compiler(44)
const code = c.bind(c.compile('0x' + pkhex), [])
process.stdout.write(code.slice(2) + '\n')
