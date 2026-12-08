// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// FILE: js/utils_mldsa.js
// Description: ExpandA (FIPS 204 Alg. 32, RejNTTPoly) and the packing of
// polynomials into 32-bit fields, shared by js/mldsa{44,65,87}.js.
import { shake128 } from '@noble/hashes/sha3.js';

function RejectionSamplePoly(rho, i, j, N = 256, q = 8380417) {
  const seed = new Uint8Array(rho.length + 2);
  seed.set(rho, 0);
  seed[rho.length] = j;
  seed[rho.length + 1] = i;

  const xof = shake128.create();
  xof.update(seed);

  const r = new Int32Array(N);
  let j_idx = 0;

  while (j_idx < N) {
    const buf = new Uint8Array(3 * 64); // read many candidates at once
    xof.xofInto(buf);

    for (let k = 0; j_idx < N && k <= buf.length - 3; k += 3) {
      let t = buf[k] | (buf[k + 1] << 8) | (buf[k + 2] << 16);
      t &= 0x7fffff;
      if (t < q) r[j_idx++] = t;
    }
  }

  return r;
}

/** A_hat[i][j] = RejNTTPoly(rho || j || i), K x L polynomials in the NTT domain. */
export function recoverAhat(rho, K, L) {
  const A_hat = [];
  for (let i = 0; i < K; i++) {
    const row = [];
    for (let j = 0; j < L; j++) {
      row.push(RejectionSamplePoly(rho, i, j));
    }
    A_hat.push(row);
  }
  return A_hat;
}

export function compact_module_256(data, m) {
  const res = [];
  for (const row of data) {
    const res0 = [];
    for (const p of row) {
      res0.push(compact_poly_256(p, m));
    }
    res.push(res0);
  }
  return res;
}

/** 256 coefficients of m bits each into 256-bit words (coefficient i in bits [m*(i mod 256/m), +m) of word i*m/256). */
export function compact_poly_256(coeffs, m) {
  if (m >= 256) throw new Error('m must be less than 256');
  if ((coeffs.length * m) % 256 !== 0)
    throw new Error('Total bits must be divisible by 256');

  // Ensure everything is BigInt
  const a = Array.from(coeffs, (x) => {
    if (typeof x === 'bigint') return x;
    if (typeof x === 'number') return BigInt(Math.floor(x));
    throw new Error(`Element ${x} cannot be converted to BigInt`);
  });

  for (const elt of a) {
    if (elt >= (1n << BigInt(m))) throw new Error(`Element ${elt} too large for ${m} bits`);
  }

  const n = (a.length * m) / 256;
  const b = new Array(n).fill(0n);

  for (let i = 0; i < a.length; i++) {
    const idx = Math.floor((i * m) / 256);
    const shift = BigInt((i % (256 / m)) * m);
    b[idx] |= a[i] << shift;
  }

  return b;
}
