// SPDX-License-Identifier: MIT
import { compiler } from './key.mjs';
import fs from 'node:fs';

import { Interface, id, toBeHex, getBytes, zeroPadValue } from 'ethers';
const level = Number(process.env.LEVEL),
  { compile, bind, k } = compiler(level);
import assert from 'node:assert/strict';
const read = (p) => fs.readFileSync(p, 'utf8').trim(),
  load = (p) => JSON.parse(read('out/inputs/' + level + '/' + p + '.json'));
const wallet = load('wallet' + level),
  vectors = load('mldsa' + level + '_vectors').vectors;
async function rpc(method, ...params) {
  const r = await (
    await fetch('http://127.0.0.1:' + process.env.PORT, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, params }),
    })
  ).json();
  if (r.error) throw Error(JSON.stringify(r.error).slice(0, 320));
  return r.result;
}
const [from] = await rpc('eth_accounts');
async function tx(data, to) {
  const h = await rpc('eth_sendTransaction', {
    from,
    data,
    to,
    gas: '0xff0000',
  });
  let r;
  for (let i = 0; i < 500 && !r; i++) {
    r = await rpc('eth_getTransactionReceipt', h);
    if (!r) await new Promise((f) => setTimeout(f, 10));
  }
  assert.equal(r.status, '0x1');
  return [r.contractAddress, Number(r.gasUsed)];
}
const [helper] = await tx('0x' + read('fast/f1600_65_init.hex'));
const [v20] = await tx('0x' + read('test/f1600_65_init.hex'));
const deployWith = async (name, a) =>
  (
    await tx(
      '0x' + read('out/levels/' + name + '.bin') + zeroPadValue(a, 32).slice(2),
    )
  )[0];
const generic = await deployWith(
    level === 44 ? 'ZKNOX_dilithium' : 'ZKNOX_dilithium87',
    v20,
  ),
  reuse = await deployWith('DFX' + level, v20);
const proxy = '0x0000000000000000000000000000000000001234';
const slot = toBeHex(BigInt(id('eip1967.proxy.implementation')) - 1n, 32);
await rpc(
  'anvil_setCode',
  proxy,
  '0x365f5f375f5f365f7f' + slot.slice(2) + '545af43d5f5f3e6036573d5ffd5b3d5ff3',
);
const set = (s, v) => rpc('anvil_setStorageAt', proxy, s, zeroPadValue(v, 32));
const abi = new Interface([
  'function verify(bytes,bytes32,bytes) view returns(bytes4)',
]);

for (const w of ['DFX' + level]) {
  const [impl, sharedCost] = await tx(
    '0x' + read('out/levels/' + w + '.bin') + zeroPadValue(helper, 32).slice(2),
  );
  console.log({ sharedCost });
  await set(slot, impl);
  let samples = [];
  for (const { count, hash, sig } of wallet) {
    const compiled = compile(vectors[count].pk);
    assert.equal(compiled.expanded, vectors[count].blob);
    let install = 0;
    const addresses = [];
    for (const j of Array.from({ length: k }, (_, i) => (i + 1) % k)) {
      const code = (
        j === 0 ? bind(compiled, addresses) : compiled.programs[j]
      ).slice(2);
      assert(code.length <= 49152);
      const [addr, cost] = await tx(
        '0x61' + toBeHex(code.length / 2, 2).slice(2) + '80600a5f395ff3' + code,
      );
      install += cost;
      assert.equal(await rpc('eth_getCode', addr, 'latest'), '0x' + code);
      if (j) addresses.push(addr);
      else await set(toBeHex(0, 32), addr);
    }
    const data = abi.encodeFunctionData('verify', ['0x', hash, sig]);
    const call = (d) => rpc('eth_call', { to: proxy, data: d }, 'latest');
    assert.equal((await call(data)).slice(0, 10), data.slice(0, 10));
    assert.equal(
      (
        await call(
          abi.encodeFunctionData('verify', [
            '0x',
            toBeHex(BigInt(hash) ^ 1n, 32),
            sig,
          ]),
        )
      ).slice(0, 10),
      '0xffffffff',
    );
    const before = await rpc(
      'eth_getStorageAt',
      proxy,
      toBeHex(0, 32),
      'latest',
    );
    await set(slot, generic);
    const v23 = abi.encodeFunctionData('verify', [
      vectors[count].blob,
      hash,
      sig,
    ]);
    assert.equal((await call(v23)).slice(0, 10), v23.slice(0, 10));
    for (const version of [reuse, impl, reuse, impl]) {
      await set(slot, version);
      assert.equal((await call(data)).slice(0, 10), data.slice(0, 10));
      assert.equal(
        (
          await call(
            abi.encodeFunctionData('verify', [
              '0x',
              toBeHex(BigInt(hash) ^ 1n, 32),
              sig,
            ]),
          )
        ).slice(0, 10),
        '0xffffffff',
      );
      assert.equal(
        await rpc('eth_getStorageAt', proxy, toBeHex(0, 32), 'latest'),
        before,
      );
    }
    const badSig = toBeHex(parseInt(sig.slice(2, 4), 16) ^ 1, 1) + sig.slice(4);
    assert.equal(
      (
        await call(abi.encodeFunctionData('verify', ['0x', hash, badSig]))
      ).slice(0, 10),
      '0xffffffff',
    );
    assert.equal(
      (
        await call(
          abi.encodeFunctionData('verify', ['0x', hash, sig.slice(0, -2)]),
        )
      ).slice(0, 10),
      '0xffffffff',
    );
    const fips = new Interface([
      'function verify(bytes,bytes,bytes,bytes) view returns(bool)',
    ]);
    const checkFIPS = async ({ msg, sig, ctx, valid }) => {
      const result = await call(
        fips.encodeFunctionData('verify', ['0x', msg, sig, ctx]),
      );
      assert.equal(BigInt(result), valid ? 1n : 0n);
    };
    await checkFIPS(vectors[count]);
    await checkFIPS({ ...vectors[count], ctx: '0x01', valid: false });
    if (!count) {
      await assert.rejects(call(v23), /revert/);
      const register = new Interface(['function setKey(bytes) returns(bytes)']);
      await assert.rejects(
        call(register.encodeFunctionData('setKey', ['0x'])),
        /revert/,
      );
      for (const vector of load('boundaries')) await checkFIPS(vector);
      await assert.rejects(
        call(abi.encodeFunctionData('verify', ['0x01', hash, sig])),
        /revert/,
      );
      const root = await rpc(
        'eth_getStorageAt',
        proxy,
        toBeHex(0, 32),
        'latest',
      );
      await set(toBeHex(0, 32), toBeHex(0, 20));
      await assert.rejects(call(data), /revert/);
      await set(toBeHex(0, 32), root);
    }
    if (count) {
      const prior = wallet[count - 1];
      assert.equal(
        (
          await call(
            abi.encodeFunctionData('verify', ['0x', prior.hash, prior.sig]),
          )
        ).slice(0, 10),
        '0xffffffff',
      );
    }
    if (count % 10 === 0) console.log('verified', count);
    const [, receipt] = await tx(data, proxy);
    const intrinsic = getBytes(data).reduce((s, b) => s + (b ? 16 : 4), 21000);
    assert(receipt > 21000 + (intrinsic - 21000) * 2.5);
    samples.push({
      count,
      install,
      receipt,
      execution: receipt - intrinsic,
      bytes: getBytes(data).length,
    });
    if (!count) console.log(w, samples[0]);
  }
  console.log(
    'V23 -> DFX/V20 -> DFX -> DFX/V20 -> DFX, valid and invalid calls, root unchanged:',
    samples.length,
  );
  fs.writeFileSync(
    'levels/logs/anvil' + w + '.json',
    JSON.stringify(samples, null, 2),
  );
  for (const k of ['receipt', 'execution', 'install'])
    console.log(w, k, samples.reduce((s, x) => s + x[k], 0) / samples.length);
}
