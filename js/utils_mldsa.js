import { shake128, shake256 } from '@noble/hashes/sha3.js';
import { ntt, polyShiftD } from './ntt_mldsa.js';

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

  return r; // optionally wrap in NTT later
}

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

const N = 256;
const newPoly = () => new Int32Array(N);

/**
 * Poly decoder for t1: Dilithium DSA44 uses 10-bit coefficients
 */
function polyDecode10Bits(bytes) {
  const n = 256; // number of coefficients
  const poly = newPoly();
  let r = 0n;
  // convert bytes to BigInt little-endian
  for (let i = 0; i < bytes.length; i++) r |= BigInt(bytes[i]) << BigInt(8 * i);

  const mask = (1 << 10) - 1; // 10 bits
  for (let i = 0; i < n; i++) {
    poly[i] = Number((r >> BigInt(i * 10)) & BigInt(mask));
  }
  return poly;
}

/**
 * Decode ML-DSA-44 public key (FIPS 204 pkDecode) plus tr = SHAKE256(pk, 64).
 * t1 is returned as decoded: coefficient domain, 10-bit coefficients. The
 * on-chain verifier wants NTT(t1 * 2^13): use expandPublicKey for that.
 * @param {Uint8Array} publicKey 1312 bytes
 * @returns {rho, t1, tr}
 */
export function decodePublicKey(publicKey) {
  const RHO_BYTES = 32;
  const K = 4; // ML-DSA-44 parameter
  const T1_POLY_BYTES = 320; // 256*10 bits = 2560 bits = 320 bytes per polynomial

  if (publicKey.length !== RHO_BYTES + K * T1_POLY_BYTES)
    throw new Error('Invalid publicKey length');

  // Slice rho
  const rho = publicKey.slice(0, RHO_BYTES);

  // Decode t1 polynomials
  const t1 = [];
  for (let i = 0; i < K; i++) {
    const offset = RHO_BYTES + i * T1_POLY_BYTES;
    const polyBytes = publicKey.slice(offset, offset + T1_POLY_BYTES);
    t1.push(polyDecode10Bits(polyBytes));
  }

  // Generate TR (64 bytes) from publicKey
  const tr = shake256(new Uint8Array(publicKey), { dkLen: 64 }); // returns Uint8Array directly

  return { rho, t1, tr };
}

/**
 * Expansion of an ML-DSA-44 public key into the form ZKNOX_dilithium reads
 * from its SSTORE2 blob (the same convention as js/mldsa65.js and
 * pythonref pk_for_eth):
 *   aHat[i][j] = ExpandA(rho)[i][j]   (NTT domain, as produced by RejNTTPoly)
 *   t1Hat[i]   = NTT(t1_i * 2^13)     (FIPS 204 Alg. 3 step 5, d = 13)
 *   tr         = SHAKE256(pk, 64)
 * each polynomial compacted to 32 words of eight 32-bit fields. Storing the
 * raw t1 instead (no shift, no NTT) gives a key that rejects every signature
 * (issue #41).
 * @param {Uint8Array} publicKey 1312 bytes
 * @returns { aHat: bigint[4][4][32], t1Hat: bigint[4][32], tr: Uint8Array(64) }
 */
export function expandPublicKey(publicKey) {
  const K = 4;
  const L = 4;
  const { rho, t1, tr } = decodePublicKey(publicKey);
  const aHat = compact_module_256(recoverAhat(rho, K, L), 32);
  const t1Ntt = t1.map((p) => Array.from(ntt(polyShiftD(p))));
  const t1Hat = compact_module_256([t1Ntt], 32)[0];
  return { aHat, t1Hat, tr };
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
