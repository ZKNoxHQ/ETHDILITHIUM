// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
import { bytesToHex } from '../../js/mldsa65.js';
import { ntt, polyShiftD } from '../../js/ntt_mldsa.js';
import { decodePublicKey, recoverAhat, compact_poly_256 } from '../../js/utils_mldsa.js';

// Match the on-chain encoding used in js/gen_test_vectors44.js.
export function blob44(pk) {
  const { rho, t1, tr } = decodePublicKey(pk);
  const polys = [...recoverAhat(rho, 4, 4).flat(), ...t1.map((p) => ntt(polyShiftD(p)))];
  const word = (x) => BigInt(x).toString(16).padStart(64, '0');
  const body = polys.map((p) => word(32) + compact_poly_256(p, 32).map(word).join('')).join('');
  return '0x' + body + word(64) + bytesToHex(tr).slice(2);
}
