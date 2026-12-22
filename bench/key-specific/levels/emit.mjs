// SPDX-License-Identifier: MIT
// node levels/emit.mjs 44|87 public.hex OUTPUT_DIR [child addresses in row order]
import fs from 'node:fs';
import { getBytes, getAddress, keccak256, toBeHex } from 'ethers';
import { compiler } from './key.mjs';
const [level, input, directory, ...children] = process.argv.slice(2);
const { compile, bind, k } = compiler(Number(level));
if (!input || !directory || ![0, k - 1].includes(children.length))
  throw Error(
    'Usage: node levels/emit.mjs 44|87 public.hex OUTPUT_DIR [child addresses in row order]',
  );
const pk = getBytes(
  '0x' + fs.readFileSync(input, 'utf8').trim().replace(/^0x/, ''),
);
const compiled = compile(pk);
const addresses = children.map(getAddress);
if (
  addresses.length &&
  (new Set(addresses).size !== k - 1 || addresses.some((x) => !BigInt(x)))
)
  throw Error('Provide distinct nonzero addresses');
fs.mkdirSync(directory, { recursive: true });
const manifest = { level, pkHash: keccak256(pk), addresses, runtimeHashes: {} };
for (const j of Array.from({ length: k }, (_, i) => (i + 1) % k)) {
  if (!j && !addresses.length) continue;
  const runtime = j ? compiled.programs[j] : bind(compiled, addresses);
  const size = (runtime.length - 2) / 2;
  if (size > 24576) throw Error('Runtime too large');
  const creation =
    '0x61' + toBeHex(size, 2).slice(2) + '80600a5f395ff3' + runtime.slice(2);
  manifest.runtimeHashes[j] = keccak256(runtime);
  for (const [kind, bytes] of Object.entries({ runtime, creation }))
    fs.writeFileSync(
      directory + '/row' + j + '.' + kind + '.hex',
      bytes + '\n',
    );
}
fs.writeFileSync(
  directory + '/manifest.json',
  JSON.stringify(manifest, null, 2),
);
