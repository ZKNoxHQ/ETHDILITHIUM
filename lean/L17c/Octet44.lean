/- SPDX-License-Identifier: MIT
   L17c: one octet of the ML-DSA-44 phase tail, as a function of its eight incremented cells.

   `octet_bits`: for eight values v_k in [1, 88] packed as `fld v`, the word that one octet stores (XOR of the two
   packing products and the wrap correction) has, at bit 8(31 − b) + j (b < 6, j < 8), bit (8b + j) mod 6 of the
   corrected w1 value `cc (v ((8b + j) / 6))`. -/
import L17c.Check44
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- The word one octet stores, from its incremented cells V (as a word). -/
def octW (V : Nat) : Nat :=
  wxor (wxor (wmul MULT1 (wand MASK1 V)) (wmul WRAP (wand F128 (wadd F40 V)))) (wmul MULT0 (wand MASK0 V))

theorem lowsum (MX : List Nat) (f : Nat → Nat) (h : ∀ k, k < 8 → f k ≤ MX.getD k 0)
    (hs : S8 (fun k => MX.getD k 0) < 2^208) : S8 f < 2^208 := by
  have := h 0 (by decide); have := h 1 (by decide); have := h 2 (by decide); have := h 3 (by decide)
  have := h 4 (by decide); have := h 5 (by decide); have := h 6 (by decide); have := h 7 (by decide)
  simp only [S8] at *; omega

/-- Bit 208 + t of a product, read through the field mask of field k. -/
theorem prod_bit (K : Nat) (x : Nat → Nat) (hlow : S8 (fun k => tm K k (x k) % 2^208) < 2^208)
    (hsup : ∀ k, k < 8 → hw K k (x k) &&& FM k = hw K k (x k)) (k t : Nat) (hk : k < 8) (ht : t < 48)
    (hf : (FM k).testBit t = true) :
    (wmul K (fld x)).testBit (208 + t) = (hw K k (x k)).testBit t := by
  have e := topwin K x FM hlow hsup fm_disj k hk
  have := congrArg (fun n => n.testBit t) e
  simp only [Nat.testBit_and, hf, Bool.and_true, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow, ht,
    decide_true, Bool.true_and] at this
  rw [Nat.add_comm]; exact this

theorem xor3_bit (a b c n : Nat) : (wxor (wxor a b) c).testBit n = (a.testBit n ^^ b.testBit n ^^ c.testBit n) := by
  unfold wxor; rw [Nat.testBit_xor, Nat.testBit_xor]

/-- **One octet of the phase tail**: bit 8(31 − b) + j of the stored word is bit (8b + j) mod 6 of the corrected w1
    value of field (8b + j)/6. -/
theorem octet_bits (vv : Nat → Nat) (hv : ∀ k, k < 8 → 1 ≤ vv k ∧ vv k ≤ 88) (b j : Nat) (hb : b < 6) (hj : j < 8) :
    (octW (fld vv)).testBit (8 * (31 - b) + j) = (cc (vv ((8 * b + j) / 6))).testBit ((8 * b + j) % 6) := by
  have hbv : Byt vv := fun k hk => by have := hv k hk; omega
  have hk : (8 * b + j) / 6 < 8 := by omega
  have ht : 8 * (5 - b) + j < 48 := by omega
  have hn : 8 * (31 - b) + j = 208 + (8 * (5 - b) + j) := by omega
  have hf := fm_bit b hb j hj
  have r1 := prod_bit MULT1 (fun k => mu1 k &&& vv k)
    (lowsum MX1 _ (fun k hk => low1 k hk (vv k) (by have := hv k hk; omega) (hv k hk).1) mx_sum.2.1)
    (fun k hk => sup1 k hk (vv k) (by have := hv k hk; omega) (hv k hk).1) ((8 * b + j) / 6) (8 * (5 - b) + j) hk ht hf
  have r0 := prod_bit MULT0 (fun k => mu0 k &&& vv k)
    (lowsum MX0 _ (fun k hk => low0 k hk (vv k) (by have := hv k hk; omega) (hv k hk).1) mx_sum.1)
    (fun k hk => sup0 k hk (vv k) (by have := hv k hk; omega) (hv k hk).1) ((8 * b + j) / 6) (8 * (5 - b) + j) hk ht hf
  have rc := prod_bit WRAP (fun k => 128 &&& (40 + vv k))
    (lowsum MXC _ (fun k hk => lowc k hk (vv k) (by have := hv k hk; omega) (hv k hk).1) mx_sum.2.2)
    (fun k hk => supc k hk (vv k) (by have := hv k hk; omega) (hv k hk).1) ((8 * b + j) / 6) (8 * (5 - b) + j) hk ht hf
  have b40 : Byt (fun k => 40 + vv k) := fun k hk => by show 40 + vv k < 256; have := hv k hk; omega
  have e1 : wand MASK1 (fld vv) = fld (fun k => mu1 k &&& vv k) := by
    rw [mask1_fld]; exact wand_fld mu1 vv byt_mu1 hbv
  have e0 : wand MASK0 (fld vv) = fld (fun k => mu0 k &&& vv k) := by
    rw [mask0_fld]; exact wand_fld mu0 vv byt_mu0 hbv
  have ec : wand F128 (wadd F40 (fld vv)) = fld (fun k => 128 &&& (40 + vv k)) := by
    rw [f40_fld, wadd_fld (fun _ => 40) vv b40, f128_fld]
    exact wand_fld (fun _ => 128) (fun k => 40 + vv k) (fun _ _ => by show 128 < 256; decide) b40
  have eo : octW (fld vv) = wxor (wxor (wmul MULT1 (fld (fun k => mu1 k &&& vv k)))
      (wmul WRAP (fld (fun k => 128 &&& (40 + vv k))))) (wmul MULT0 (fld (fun k => mu0 k &&& vv k))) := by
    unfold octW; rw [e1, e0, ec]
  rw [eo, xor3_bit, hn, r1, rc, r0, ← Nat.testBit_xor, ← Nat.testBit_xor]
  exact table b hb j hj (vv _) (by have := hv _ hk; omega) (hv _ hk).1

end L17c
