// Copyright (C) 2026 - ZKNOX
// SPDX-License-Identifier: MIT
// ML-DSA-65 public keys for the Kronecker matrix kernel.
import { getBytes, hexlify } from 'ethers';
import { N, Q } from './ntt_mldsa.js';
import { KEY_BYTES65, KEY_POLYS65, PARAMS, POLY_BYTES65, publicKeyToBlob65 } from './mldsa65.js';

const { K, L } = PARAMS;
const TR_BYTES = 64;
const POLY_DATA = POLY_BYTES65 - 32;
const WIDE_SHIFTS = [0n, 49n, 98n, 147n, 196n];
// The compact word occupies bits 0..120. Multiplying it by 1 + 2^123
// copies columns 3 and 4 into their wide slots without overlapping bits.
const COMPACT_SHIFTS = [0n, 49n, 98n, 24n, 73n];

/**
 * Transpose the five columns of each V20 row for one EVM MUL per dot product.
 * Each row contains N big-endian A entries and the 1024 original t1Hat bytes.
 * Only the last row is followed by tr. All V20 length words are removed.
 * A coefficient j is field j % 8 from the low end of word floor(j / 8).
 *
 * The input is a trusted V20 expansion. Shape and coefficient checks alone
 * cannot authenticate the relationship of A, t1Hat and tr to a public key.
 * For new keys, use publicKeyToKron65 and bind the complete resulting bytes.
 * @param {Uint8Array|string} blob Expanded V20 key, as bytes or 0x-prefixed hex
 * @param {number} width Bytes per matrix entry (31, 28 or 16), as selected by the verifier
 * @returns {string} 0x-prefixed hex
 */
export function blobToKron65(blob, width = 31) {
  if (![31, 28, 16].includes(width)) throw new RangeError('entry width must be 31, 28 or 16');
  const shifts = width === 16 ? COMPACT_SHIFTS : WIDE_SHIFTS;
  const bytes = getBytes(blob);
  if (bytes.length !== KEY_BYTES65) throw new RangeError(`expected ${KEY_BYTES65} bytes in a V20 key`);
  const data = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  for (let p = 0; p <= KEY_POLYS65; ++p) {
    const header = p * POLY_BYTES65;
    const length = p === KEY_POLYS65 ? TR_BYTES : 32;
    if (bytes[header + 31] !== length || bytes.subarray(header, header + 31).some(b => b !== 0)) {
      throw new RangeError(`invalid V20 length word at byte ${header}`);
    }
    if (p === KEY_POLYS65) break;
    for (let i = header + 32; i < header + POLY_BYTES65; i += 4) {
      if (data.getUint32(i) >= Q) throw new RangeError(`noncanonical coefficient at byte ${i}`);
    }
  }

  const out = [];
  for (let row = 0; row < K; ++row) {
    for (let j = 0; j < N; ++j) {
      const field = 32 + 32 * (j >> 3) + 4 * (7 - (j & 7));
      let entry = 0n;
      for (let col = 0; col < L; ++col) {
        const pos = (row * L + col) * POLY_BYTES65 + field;
        entry |= BigInt(data.getUint32(pos)) << shifts[col];
      }
      out.push(entry.toString(16).padStart(2 * width, '0'));
    }
    const start = (K * L + row) * POLY_BYTES65 + 32;
    out.push(hexlify(bytes.subarray(start, start + POLY_DATA)).slice(2));
  }
  out.push(hexlify(bytes.subarray(-TR_BYTES)).slice(2));
  return '0x' + out.join('');
}

/** Expand a 1952-byte FIPS 204 public key (Uint8Array or 0x hex). */
export function publicKeyToKron65(pk, width = 31) {
  return blobToKron65(publicKeyToBlob65(getBytes(pk)), width);
}
