/- SPDX-License-Identifier: MIT
   L17b: the key-field bound 2^23 + 1 of the ML-DSA-87 matrix kernel is exact.

   `MatrixW87 cd K Z` is `MatrixIn87` without the bounds: the calldata words carry the lanes K, Z. With the bounds
   (K < 2^23 + 2, Z < q) every stored word of the 64 groups is the exact one (`out8_87`, `groups87_dot`). This file
   gives a calldata `cdT` with fields at most 2^23 + 2 (all values q − 1; odd coefficients: the seven matrix
   fields 2^23 + 2 and t1 field 0; even coefficients: matrix fields 0 and t1 field 2^23 + 2) on which group 0 of the
   deployed kernel stores at 8 a word different from Noble's inverse layers of the exact dot product: the odd lane
   exceeds the even lane by 8·(q − 1)(2^23 + 2) > q·2^26 and the biased difference borrows across lanes.
   The pyrevm run of the whole deployed kernel on the same lanes (tools/l17b_keybound.py) differs from the
   reference in 114 of its 128 output bytes, and agrees for fields 2^23 + 1. -/
import L17b.Group87
set_option autoImplicit false

namespace L17b
open MLDSA MLDSA.KS MLDSA.KS.Evm L12b

/-- The lane layout of `MatrixIn87`, without bounds on the lanes. -/
structure MatrixW87 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) : Prop where
  kw : ∀ n, n < 64 → ∀ j, j < 8 → ∀ o, o < 2 →
    wand DME (cdword cd (kaddr87 n j o)) = K j (4*n+o) + K j (4*n+2+o) * 2^64
  zw : ∀ n, n < 64 → ∀ j, j < 8 → ∀ o, o < 2 →
    cdword cd (zaddr87 n j o) % 2^192 = Z j (4*n+o) + Z j (4*n+2+o) * 2^64

theorem matrixIn87_of (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixW87 cd K Z)
    (hk : ∀ j m, j < 8 → m < 256 → K j m < KB87) (hz : ∀ j m, j < 8 → m < 256 → Z j m < 8380417) :
    MatrixIn87 cd K Z :=
  ⟨fun n j o hn hj ho => h.kw n hn j hj o ho, fun n j o hn hj ho => h.zw n hn j hj o ho, hk, hz⟩

/-- The values of the counterexample: all q − 1. -/
def Zt (_ _ : Nat) : Nat := 8380416

/-- The key fields of the counterexample (at most 2^23 + 2). -/
def Kt (j m : Nat) : Nat :=
  if m % 2 = 1 then (if j < 7 then 2^23 + 2 else 0) else (if j = 7 then 2^23 + 2 else 0)

/-- A byte of the response records (eight records of 3080 bytes, coefficient k at 48⌊k/4⌋ + [24,48,16,40][k%4],
    big-endian on 8 bytes, as the forward kernel writes them). -/
def zbyteT (a : Nat) : Nat :=
  let r := a % 3080
  let g := r / 48
  let off := r % 48
  let pos := if 24 ≤ off ∧ off < 32 then off - 24 else if 16 ≤ off ∧ off < 24 then off - 16
    else if 40 ≤ off then off - 40 else if off < 8 ∧ 1 ≤ g then off else 8
  if pos < 8 then 8380416 / 256 ^ (7 - pos) % 256 else 0

/-- A byte of the key row (eight polynomials of 32-bit fields from 24672, 1056 bytes apart, field k%8 of word
    k/8 at bits 32·(k%8)). -/
def kbyteT (a : Nat) : Nat :=
  let u := (a - 24672) % 1056
  let j := (a - 24672) / 1056
  if u < 1024 then Kt j (8 * (u / 32) + (31 - u % 32) / 4) / 256 ^ (3 - u % 32 % 4) % 256 else 0

/-- The calldata of the counterexample. -/
def cdT (a : Nat) : UInt8 :=
  UInt8.ofNat (if a < 24640 then zbyteT a else if 24672 ≤ a ∧ a < 24672 + 8 * 1056 then kbyteT a else 0)

set_option maxRecDepth 200000 in
theorem matrixW87_cdT : MatrixW87 cdT Kt Zt := ⟨by decide +kernel, by decide +kernel⟩

theorem cdT_bounds : ∀ j m, Kt j m ≤ 2^23 + 2 ∧ Zt j m < 8380417 := by
  intro j m
  refine ⟨?_, by unfold Zt; decide⟩
  unfold Kt; split <;> split <;> omega

set_option maxRecDepth 200000 in
/-- **Group 0 of the deployed kernel is wrong on `cdT`**: the word it stores at 8 (`grp87_run`) is not the
    inverse-layer value of the exact dot product. -/
theorem grp87_wrong_cdT :
    wmod (wshr 128 (wmul (twTab87.getD 0 (0, 0, 0)).2.1 (wsub (wadd 0x1ff800400000000000000000000000001ff8004000000
      (acc87 cdT DME DOFFE L12.dln02 0 0)) (acc87 cdT DME DOFFE L12.dln02 0 1)))) 8380417 ≠
      inv2 (fun m => if m < 256 then dotQ87 Kt Zt m else rawX87 Kt Zt m) 1 := by
  decide +kernel

/-- **The bound is exact.** For fields below 2^23 + 2 (values < q) the word of group n at 32n + 8 is the exact one;
    there are lanes with fields at most 2^23 + 2 on which it is not. -/
theorem key87_bound_exact :
    (∀ cd K Z, MatrixW87 cd K Z → (∀ j m, j < 8 → m < 256 → K j m < 2^23 + 2) →
      (∀ j m, j < 8 → m < 256 → Z j m < 8380417) → ∀ n, n < 64 →
      wmod (wshr 128 (wmul (twTab87.getD n (0, 0, 0)).2.1 (wsub (wadd 0x1ff800400000000000000000000000001ff8004000000
        (acc87 cd DME DOFFE L12.dln02 n 0)) (acc87 cd DME DOFFE L12.dln02 n 1)))) 8380417 =
        inv2 (fun m => if m < 256 then dotQ87 K Z m else rawX87 K Z m) (4*n+1)) ∧
    (∃ cd K Z, MatrixW87 cd K Z ∧ (∀ j m, K j m ≤ 2^23 + 2 ∧ Z j m < 8380417) ∧
      wmod (wshr 128 (wmul (twTab87.getD 0 (0, 0, 0)).2.1 (wsub (wadd 0x1ff800400000000000000000000000001ff8004000000
        (acc87 cd DME DOFFE L12.dln02 0 0)) (acc87 cd DME DOFFE L12.dln02 0 1)))) 8380417 ≠
        inv2 (fun m => if m < 256 then dotQ87 K Z m else rawX87 K Z m) 1) := by
  refine ⟨fun cd K Z h hk hz n hn => ?_, ⟨cdT, Kt, Zt, matrixW87_cdT, cdT_bounds, ?_⟩⟩
  · have hi := matrixIn87_of cd K Z h hk hz
    have := out8_87 cd K Z hi n hn
    unfold DBIAS at this
    rw [this]
    apply inv2_congr
    intro m
    by_cases hm : m < 256
    · rw [if_pos hm]
      exact rawX87_mod K Z m (prod87_le _ _ (hz 7 m (by decide) hm) (hk 7 m (by decide) hm))
    · rw [if_neg hm]
  · exact grp87_wrong_cdT

end L17b
