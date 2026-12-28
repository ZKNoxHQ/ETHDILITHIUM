/- SPDX-License-Identifier: MIT
   W4: `expandKey(bytes)` of the front end with the 4-way helper on its bytecode: on every wire key that the model
   decodes, the call returns the ABI encoding of the expanded key of `Wire4x.expand`. -/
import W4.Whole
import W4.P.wExp
import W4.P.wEndX
import MLDSA.KS.Wire.RejCommon

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (X4Perm)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem expandKey4 (E : Env3) (K : Imms) (C : W4Code E K) (hx : K.k4 ≠ 0 → X4Perm E K.k4)
    (hcz : ∀ i, E.toEnv.cd (E.cdsize + i) = 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ x, mem x < 256) (wire : Bytes) (D : ExpandCall E wire) (p : Level) (hv : K.v p ≠ 0) (x y : Nat)
    (hx0 : 255 ≤ x) (B : Bytes) (hd : Wire4x.expand (fips x y) wire = .ok (p, B))
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call (K.h p) (encState T) = some (encState (keccakF T))) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes B.length ++ B.map UInt8.toNat))) := by
  obtain ⟨K0, hdec, hB⟩ : ∃ K0, Wire4x.decode (fips x y) wire = .ok (p, K0) ∧ B = serialize K0 := by
    unfold Wire4x.expand at hd
    split at hd
    · cases hd
    · rename_i p' key h
      injection hd with hd
      obtain ⟨h1, h2⟩ := Prod.mk.inj hd
      subst h1
      exact ⟨key, h, h2.symm⟩
  subst hB
  rw [← cdBytes_wire E.toEnv.cd wire D.body] at hdec
  obtain ⟨hn, M, rds', buf', pk, hp1, hp2, s2, hN, hpk, hkey⟩ := wholeRun E K C hx hcz 68 wire.length 0xf7c01dce
    wire.length 312 (0xf7c01dce :: S) (wExp_mem E mem) rds buf
    (by unfold wExp_mem; exact Rec.wordAt_mstore _ _ _ (by decide))
    (by unfold wExp_mem; exact Rec.mstore_lt _ _ _ hmem) (by decide) (by decide) p hv x y hx0 K0 hdec hperm
  have c0 := cd_sel_expand _ _ D.head
  have c4 : cdword E.toEnv.cd 4 = 32 :=
    cdword_of _ _ _ (by decide) (fun i hi => by rw [D.head (4 + i) (by omega), expandHead_off _ i hi])
  have c36 : cdword E.toEnv.cd 36 = wire.length :=
    cdword_of _ _ _ (by omega) (fun i hi => by rw [D.head (36 + i) (by omega), expandHead_len _ i hi])
  have hcs := ceil32_le wire.length
  have csz := D.size
  have hc32 : 32 * ((wire.length + 31) / 32) = ceil32 wire.length := by unfold ceil32; omega
  rw [hc32] at csz
  have w36 : wadd 4 32 = 36 := by decide +kernel
  have s0 := wExp E K C S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide) (by rw [c0]; decide) (by rw [c0]; decide)
    (by rw [c0]; decide) (by rw [c0]; decide) (by rw [c0]; decide) D.value
    (by rw [csz, wadd_neg (68 + ceil32 wire.length) 4 _ (by decide) (by omega) (by omega),
      wslt_small' (68 + ceil32 wire.length - 4) 32 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w36, show wadd 36 31 = 67 by decide +kernel, csz,
      wslt_small' 67 (68 + ceil32 wire.length) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w36, c36]; (repeat' split) <;> omega)
    (by rw [c4, w36, c36, csz, wadd_of_lt 36 wire.length (by omega),
      wadd_of_lt (36 + wire.length) 32 (by omega)]; (repeat' split) <;> omega)
  rw [c4, w36, c36, c0, show wadd 36 32 = 68 by decide +kernel] at s0
  have hl : (serialize K0).length = lenK p := by
    rw [← List.length_map (f := UInt8.toNat), ← hkey]; simp [readMem]
  have hNb : lenK p < 2^32 := by unfold lenK; cases p <;> decide
  have s3 := wEndX E K C p.l (p.k * p.l + 7) (pk + 1056 * (p.k * p.l)) p.k (p.k * p.l) 68 wire.length (68 + wire.length)
    (K.v p) (lenK p) pk (0xf7c01dce :: S) M rds' buf' hN hpk
    (by rw [show wmul p.k p.l = p.k * p.l by cases p <;> decide +kernel, if_neg (Nat.lt_irrefl _)])
    (by rw [wadd_of_lt 68 _ (by omega)]; exact Nat.xor_self _)
  have hout : readMem (wEndX_mem E M (lenK p) pk)
      (wadd pk 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 (lenK p)) =
      wbytes 32 ++ (wbytes (lenK p) ++ (serialize K0).map UInt8.toNat) := by
    unfold wEndX_mem
    rw [wadd_neg pk 64 _ (by decide) (by omega) (by omega), wadd_neg pk 32 _ (by decide) (by omega) (by omega),
      wadd_of_lt 64 _ (by omega), show 64 + lenK p = 32 + (32 + lenK p) by omega, readMem_add, readMem_add,
      show pk - 64 + 32 = pk - 32 by omega, show pk - 32 + 32 = pk by omega, MLDSA.KS.Wire.mstore_wm,
      MLDSA.KS.Wire.mstore_wm, readMem_disj _ (pk - 32) (wbytes (lenK p)) (pk - 64) 32 (by left; omega),
      readMem_exact2 _ _ _ _ (wbytes_length _), readMem_exact2 _ _ _ _ (wbytes_length _),
      readMem_disj _ (pk - 32) (wbytes (lenK p)) pk _ (by right; rw [wbytes_length]; omega),
      readMem_disj _ (pk - 64) (wbytes 32) pk _ (by right; rw [wbytes_length]; omega), hkey]
  rw [hout] at s3
  rw [hl]
  exact run_end (run_trans s0 s2) s3

end W4
