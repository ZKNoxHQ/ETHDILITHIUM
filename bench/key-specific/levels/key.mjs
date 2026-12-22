// SPDX-License-Identifier: MIT
import fs from 'node:fs';
import { getBytes, hexlify, zeroPadValue, getAddress } from 'ethers';
import { blob44 } from '../bench/mldsa/blob44.mjs';
import { publicKeyToBlob87 } from '../js/mldsa87.js';
import assert from 'node:assert/strict';
const q = 8380417;
export function compiler(level) {
  assert([44, 87].includes(level));
  const k = level === 44 ? 4 : 8,
    l = k === 4 ? 4 : 7;
  const { code, scales, patches, width } = JSON.parse(
    fs.readFileSync('levels/generated/row' + level + '.json'),
  );
  const template = Buffer.from(code, 'hex');
  assert(template.length + 32 * (k + 1) <= 24576);
  const size = width === 5 ? 29 : 22;
  function compile(pk) {
    const bytes = getBytes(pk);
    assert.equal(bytes.length, k === 4 ? 1312 : 2592);
    const expanded = k === 4 ? blob44(bytes) : publicKeyToBlob87(bytes);
    const b = Buffer.from(getBytes(expanded));
    assert.equal(b.length, k * (l + 1) * 1056 + 96);
    const programs = Array.from({ length: k }, (_, row) => {
      const program = Buffer.from(template);
      for (const [at, i, g] of patches) {
        let packed = 0n;
        for (let j = width - 1; j >= 0; j--) {
          const col = g * width + j;
          const poly = col === l ? k * l + row : l * row + col;
          const x = b.readUInt32BE(1056 * poly + 32 + 4 * (i ^ 7));
          assert(x < q);
          // Both factors are below 2^23, so the integer product is exact.
          const scaled = ((col === l ? q - x : x) * scales[i]) % q;
          packed = (packed << 49n) | BigInt(scaled);
        }
        if (width === 5) packed <<= 11n;
        const word = packed.toString(16).padStart(2 * size, '0');
        assert.equal(word.length, 2 * size);
        assert.equal(program[at - 1], 95 + size);
        program.write(word, at, size, 'hex');
      }
      return hexlify(program);
    });
    return { programs, tr: hexlify(b.subarray(-64)), expanded };
  }
  function bind({ programs, tr }, children) {
    const addrs = children.map(getAddress);
    assert.equal(addrs.length, k - 1);
    assert(
      new Set(addrs).size === k - 1 && addrs.every((a) => BigInt(a) !== 0n),
    );
    return (
      programs[0] +
      addrs.map((a) => zeroPadValue(a, 32).slice(2)).join('') +
      tr.slice(2)
    );
  }
  return { compile, bind, k };
}
