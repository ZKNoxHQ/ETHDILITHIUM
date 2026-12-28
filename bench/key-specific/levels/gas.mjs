// SPDX-License-Identifier: MIT
import {
  readFileSync as read,
  writeFileSync as write,
  mkdtempSync,
  rmSync,
  readdirSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { execFileSync } from 'node:child_process';
import assert from 'node:assert/strict';
import * as e from 'ethers';
import { compiler } from './key.mjs';
const file = (p) => read(p, 'utf8').trim();
const level = Number(process.argv[3]),
  { compile, bind, k } = compiler(level);
const load = (n) => JSON.parse(file('out/inputs/' + level + '/' + n + '.json'));
const wallet = load('wallet' + level),
  vectors = load('mldsa' + level + '_vectors').vectors;
const abi = new e.Interface([
  'function verify(bytes,bytes32,bytes) view returns(bytes4)',
]);
const addr = (n) => e.toBeHex(n, 20),
  sender = new e.Wallet(e.id('local t8n public fixture only'));
const env = {
  currentCoinbase: addr(888),
  currentNumber: '0x10',
  currentTimestamp: '0x123456',
  currentGasLimit: '0x3b9aca00',
  currentBaseFee: '0x1',
  currentRandom: e.ZeroHash,
  withdrawals: [],
  currentExcessBlobGas: '0x0',
  parentBeaconBlockRoot: e.ZeroHash,
  parentTimestamp: '0x12344a',
  parentGasLimit: '0x3b9aca00',
  parentGasUsed: '0x100000',
};
const evm = process.env.EVM || 'evm';
console.log(execFileSync(evm, ['--version'], { encoding: 'utf8' }).trim());
// Empty system queues for t8n block finalization. No calls from the verifier.
let state = { [sender.address]: { balance: '0x1000000000000000000000000' } };
for (const a of [
  '0x00001d225e8c1148b8f9C412a514727f9808ee20',
  '0x0000A087e18201ADFAb5f03b33Cb571F7E158344',
  '0x000064D678505ad48F8cCb093BC65613800E8282',
  '0x0000bFF46984e3725691FA540a8C7589300D8282',
  '0x00000961Ef480Eb55e80D19ad83579A64c007002',
  '0x0000BBdDc7CE488642fb579F8B00f3a590007251',
])
  state[a] = { code: '0x00', balance: '0x0' };
const dir = mkdtempSync(tmpdir() + '/ntt65-');
process.on('exit', () => rmSync(dir, { recursive: true, force: true }));
const save = (name, x) => write(dir + '/' + name + '.json', JSON.stringify(x));
save('env', env);
const genesis = state;
const slot = e.toBeHex(BigInt(e.id('eip1967.proxy.implementation')) - 1n, 32);
const proxyCode =
  '0x365f5f375f5f365f7f' + slot.slice(2) + '545af43d5f5f3e6036573d5ffd5b3d5ff3';
const create = (nonce) => e.getCreateAddress({ from: sender.address, nonce });
const limit = Number(process.env.COUNT || 100);
const fork = process.argv[2] || 'Bogota';
function batch(initial, items, nonce = 0) {
  save('alloc', initial);
  save(
    'txs',
    items.map(([to, input], i) => ({
      to,
      input,
      gas: fork === 'Bogota' && !to ? e.toQuantity(120000000) : '0xfffffd',
      gasPrice: '0x2',
      nonce: e.toQuantity(nonce + i),
      value: '0x0',
      secretKey: sender.privateKey,
      v: '0x0',
      r: '0x0',
      s: '0x0',
    })),
  );
  try {
    execFileSync(
      evm,
      [
        't8n',
        '--state.fork',
        fork,
        '--state.reward',
        '-1',
        '--output.alloc',
        'post.json',
        '--trace',
        '--trace.tracer',
        '{fault:function(){},enter:function(){},exit:function(){},result:function(ctx){return {output:toHex(ctx.output),error:ctx.error,gas:ctx.gas,used:ctx.gasUsed}}}',
      ],
      { cwd: dir, stdio: 'pipe', maxBuffer: 32000000 },
    );
  } catch (err) {
    throw Error(String(err.stderr).slice(0, 600));
  }
  const result = JSON.parse(file(dir + '/result.json'));
  if (result.rejected?.length)
    throw Error(JSON.stringify(result.rejected.slice(0, 2)));
  assert.equal(result.receipts.length, items.length);
  const files = readdirSync(dir);
  const receipts = result.receipts.map((r, i) => {
    const path =
      dir + '/' + files.find((x) => x.startsWith('trace-' + i + '-'));
    const t = JSON.parse(file(path) || '{}');
    rmSync(path);
    if (process.env.DEBUG)
      console.log(
        i,
        Number(r.status),
        Number(r.gasUsed),
        t.error,
        t.gas,
        t.used,
      );
    if (!Number(r.status))
      throw Error(
        'failed tx ' + i + ' ' + t.error + ' ' + t.output?.slice(0, 66),
      );
    return { gas: Number(r.gasUsed), out: t.output, raw: r };
  });
  return { receipts, post: JSON.parse(file(dir + '/post.json')) };
}
const root = 'levels/logs/' + fork + level;
const base = 'ZKNOX_dilithium' + (level === 44 ? '' : '87');
const candidate = 'DFX' + level;
const init = (name, id) =>
  '0x' +
  file('out/levels/' + name + '.bin') +
  e.zeroPadValue(create(id), 32).slice(2);
const shared = batch(genesis, [
  [null, '0x' + file('test/f1600_65_init.hex')],
  [null, '0x' + file('fast/f1600_65_init.hex')],
  [null, init(base, 0)],
  [null, init(candidate, 1)],
]);
const deployed = shared.receipts.map((x) => x.gas);
console.log(fork, level, 'deployment V20, SHAKE, V23, DFX', deployed);
const samples = [];
for (let start = 0; start < limit; start += 2) {
  const inputs = [],
    roots = [],
    images = [];
  for (let i = start; i < Math.min(start + 2, limit); i++) {
    const key = compile(vectors[i].pk);
    assert.equal(key.expanded, vectors[i].blob);
    function add(hex) {
      const address = create(4 + inputs.length);
      const size = e.getBytes(hex).length;
      assert(size <= 24576);
      inputs.push([
        null,
        '0x61' + e.toBeHex(size, 2).slice(2) + '80600a5f395ff3' + hex.slice(2),
      ]);
      images.push([address, hex]);
      return address;
    }
    roots.push(add(bind(key, key.programs.slice(1).map(add))));
  }
  const installed = batch(shared.post, inputs, 4);
  for (const [a, code] of images)
    assert.equal(installed.post[a.toLowerCase()].code, code);
  const calls = [],
    neg = [],
    meters = [];
  roots.forEach((key, j) => {
    const { count, hash, sig } = wallet[start + j];
    for (const path of [0, 1]) {
      const to = addr(12340 + calls.length);
      const args = (msg) =>
        abi.encodeFunctionData('verify', [
          path ? '0x' : vectors[count].blob,
          msg,
          sig,
        ]);
      const storage = { [slot]: e.zeroPadValue(create(path + 2), 32) };
      if (path) storage[e.ZeroHash] = e.zeroPadValue(key, 32);
      const account = {
        balance: '0x0',
        nonce: '0x1',
        code: proxyCode,
        storage,
      };
      installed.post[to] = account;
      const data = args(hash);
      calls.push([to, data]);
      neg.push([to, args(e.toBeHex(BigInt(hash) ^ 1n, 32))]);
      // Both copies execute GAS (2 gas) and return its value. The second runs
      // every proxy instruction up to RETURN, which costs zero here.
      const before = addr(15000 + meters.length),
        after = addr(15001 + meters.length);
      const meter = '5a5f5260205ff3';
      installed.post[before] = { ...account, code: '0x' + meter };
      installed.post[after] = {
        ...account,
        code: proxyCode.slice(0, -2) + meter,
      };
      meters.push([before, data], [after, data]);
    }
  });
  const run = (xs) => batch(installed.post, xs, 4 + inputs.length).receipts;
  const got = run(calls);
  const bad = run(neg);
  const gas = run(meters);
  assert(bad.every((t) => t.out === '0xffffffff' + '00'.repeat(28)));
  roots.forEach((key, j) => {
    const rows = installed.receipts.slice(j * k, (j + 1) * k).map((t) => t.gas);
    const r = { count: start + j, install: rows.reduce((a, b) => a + b), rows };
    for (const [path, name] of ['generic', 'dfx'].entries()) {
      const i = j * 2 + path;
      assert.equal(got[i].out, calls[i][1].slice(0, 10) + '00'.repeat(28));
      const exec = Number(gas[2 * i].out) - Number(gas[2 * i + 1].out);
      const intrinsic = 0xfffffd - Number(gas[2 * i].out) - 2;
      r[name] = {
        exec,
        intrinsic,
        receipt: got[i].gas,
        bytes: e.getBytes(calls[i][1]).length,
      };
      assert(got[i].gas >= exec + intrinsic);
      if (path) assert.equal(got[i].gas, exec + intrinsic);
    }
    samples.push(r);
    if (!r.count) console.log(r);
  });
  if (samples.length % 20 === 0) console.log('verified', samples.length);
}
write(
  root + '.json',
  JSON.stringify({ fork, level, deployed, samples }, null, 2) + '\n',
);
