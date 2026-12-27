/- SPDX-License-Identifier: MIT -/
import MLDSA.Nist.Keccak
import Standards.Fips202.Fast

/-!
# L7.1: SHAKE128 and SHAKE256 of the two transcriptions of FIPS 202

`MLDSA.FIPS202` (ZKNOX, `MLDSA/Fips202.lean`) and `Standards.Fips202` (Anthropic, vendored) are two
transcriptions of FIPS 202. They agree on SHAKE128 and SHAKE256 for every bit string and every output length.
The proof goes step mapping by step mapping: a ZKNOX state (string of 1600 bits) `Match`es an Anthropic state
array when they have the same bit A[x, y, z] for all x, y < 5 and z < 64.
-/

namespace L7.Shake

open MLDSA.FIPS202 (State bit state bit_state state_congr imod)
open Standards (Bits)

abbrev SA := Standards.Fips202.StateArray 1600

open Standards.Fips202 in
/-- The two state arrays have the same bits. -/
def Match (A : State) (B : SA) : Prop :=
  ∀ (x y : Fin 5) (z : Fin (Standards.Fips202.w 1600)), B[x, y, z] = bit A x.val y.val z.val

theorem theta_bit (A : State) (x y z : Nat) (hx : x < 5) (hy : y < 5) (hz : z < 64) :
    bit (MLDSA.FIPS202.theta A) x y z =
      xor (bit A x y z)
        (xor (xor (xor (xor (xor (bit A ((x + 4) % 5) 0 z) (bit A ((x + 4) % 5) 1 z)) (bit A ((x + 4) % 5) 2 z))
          (bit A ((x + 4) % 5) 3 z)) (bit A ((x + 4) % 5) 4 z))
        (xor (xor (xor (xor (bit A ((x + 1) % 5) 0 ((z + 63) % 64)) (bit A ((x + 1) % 5) 1 ((z + 63) % 64)))
          (bit A ((x + 1) % 5) 2 ((z + 63) % 64))) (bit A ((x + 1) % 5) 3 ((z + 63) % 64)))
          (bit A ((x + 1) % 5) 4 ((z + 63) % 64)))) := by
  have e1 : imod ((x : Int) - 1) 5 = (x + 4) % 5 := by unfold imod; omega
  have e2 : imod ((z : Int) - 1) MLDSA.FIPS202.w = (z + 63) % 64 := by unfold imod MLDSA.FIPS202.w; omega
  unfold MLDSA.FIPS202.theta
  dsimp only
  rw [bit_state _ _ _ _ hx hy hz, e1, e2]

open Standards.Fips202 in
theorem match_theta (A : State) (B : SA) (h : Match A B) : Match (MLDSA.FIPS202.theta A) (θ B) := by
  unfold Match at h
  intro x y z
  have hz : z.val < 64 := z.isLt
  rw [theta_bit _ _ _ _ x.isLt y.isLt hz]
  simp only [θ, get_array]
  repeat rw [h]
  have e1 : (Standards.mod ((x.val : Int) - 1) 5).val = (x.val + 4) % 5 := by simp [Standards.mod]; omega
  have e2 : (Standards.mod ((x.val : Int) + 1) 5).val = (x.val + 1) % 5 := by simp [Standards.mod]; omega
  have e3 : (Standards.mod ((z.val : Int) - 1) (w 1600)).val = (z.val + 63) % 64 := by simp [Standards.mod]; omega
  rw [e1, e2, e3]
  rfl

theorem offset_table : ∀ x y : Fin 5,
    Standards.Fips202.offset x y % 64 = (MLDSA.Shake.rho.getD (x.val + 5 * y.val) 0).toNat ∧
      (MLDSA.Shake.rho.getD (x.val + 5 * y.val) 0).toNat < 64 := by
  decide +kernel

open Standards.Fips202 in
theorem match_rho (A : State) (B : SA) (h : Match A B) : Match (MLDSA.FIPS202.rho A) (ρ B) := by
  unfold Match at h
  intro x y z
  have hz : z.val < 64 := z.isLt
  rw [MLDSA.FIPS202.rho_bit _ _ _ _ x.isLt y.isLt hz, get_ρ, h]
  have ⟨t1, t2⟩ := offset_table x y
  congr 1
  have : w 1600 = 64 := rfl
  simp only [Standards.mod, this]
  omega

open Standards.Fips202 in
theorem match_pi (A : State) (B : SA) (h : Match A B) : Match (MLDSA.FIPS202.pi A) (π B) := by
  unfold Match at h
  intro x y z
  rw [MLDSA.FIPS202.pi_bit _ _ _ _ x.isLt y.isLt z.isLt]
  simp only [π, get_array]
  rw [h]
  congr 1

open Standards.Fips202 in
theorem match_chi (A : State) (B : SA) (h : Match A B) : Match (MLDSA.FIPS202.chi A) (χ B) := by
  unfold Match at h
  intro x y z
  rw [MLDSA.FIPS202.chi_bit _ _ _ _ x.isLt y.isLt z.isLt]
  simp only [χ, get_array]
  repeat rw [h]
  have e1 : (Standards.mod ((x.val : Int) + 1) 5).val = (x.val + 1) % 5 := by simp [Standards.mod]; omega
  have e2 : (Standards.mod ((x.val : Int) + 2) 5).val = (x.val + 2) % 5 := by simp [Standards.mod]; omega
  rw [e1, e2]
  cases bit A ((x.val + 1) % 5) y z <;> rfl

theorem rc_table : ∀ ir : Fin 24, ∀ z : Fin 64,
    Standards.Fips202.RC 1600 (ir.val : Int) z.val = MLDSA.FIPS202.RC ir.val z.val := by
  have h1 : ∀ ir : Fin 24, ∀ z : Fin 64,
      (Standards.Fips202.Fast.constants.getD ir.val 0).toNat.testBit z.val =
        (MLDSA.Shake.rc.getD ir.val 0).toNat.testBit z.val := by
    decide +kernel
  intro ir z
  have a := Standards.Fips202.Fast.getLsbD_constant (ir.val : Int) z.isLt
  have b := MLDSA.FIPS202.rc_bit
  rw [List.all_eq_true] at b
  have b := b ir.val (List.mem_range.mpr ir.isLt)
  rw [List.all_eq_true] at b
  have b := beq_iff_eq.mp (b z.val (List.mem_range.mpr z.isLt))
  rw [← a, ← b, ← h1]
  unfold Standards.Fips202.Fast.constant
  rw [if_pos (by omega)]
  rfl

open Standards.Fips202 in
theorem match_iota (A : State) (B : SA) (h : Match A B) (ir : Nat) (hir : ir < 24) :
    Match (MLDSA.FIPS202.iota A ir) (ι B (ir : Int)) := by
  unfold Match at h
  intro x y z
  rw [MLDSA.FIPS202.iota_bit _ _ _ _ _ x.isLt y.isLt z.isLt, get_ι]
  have hrc := rc_table ⟨ir, hir⟩ ⟨z.val, z.isLt⟩
  by_cases h0 : x = 0 ∧ y = 0
  · obtain ⟨rfl, rfl⟩ := h0
    simp only [and_self, if_true, h]
    rw [hrc]
    rfl
  · have h0' : ¬(x.val = 0 ∧ y.val = 0) := fun ⟨a, b⟩ => h0 ⟨Fin.ext a, Fin.ext b⟩
    rw [if_neg h0, if_neg h0', h]

theorem match_Rnd (A : State) (B : SA) (h : Match A B) (ir : Nat) (hir : ir < 24) :
    Match (MLDSA.FIPS202.Rnd A ir) (Standards.Fips202.Rnd B (ir : Int)) :=
  match_iota _ _ (match_chi _ _ (match_pi _ _ (match_rho _ _ (match_theta _ _ h)))) ir hir

/-! ### KECCAK-p[1600, 24] -/

open Standards.Fips202 in
theorem toList_eq (A : State) (B : SA) (h : Match A B) (hs : A.size = 1600) :
    A.toList = (toBitString B).toList := by
  apply List.ext_getElem (by simp [hs])
  intro k h1 h2
  have hk : k < 1600 := by simpa [hs] using h1
  have e : k = w 1600 * (5 * (k / 64 / 5) + k / 64 % 5) + k % 64 := by
    show k = 64 * (5 * (k / 64 / 5) + k / 64 % 5) + k % 64
    omega
  rw [Vector.getElem_toList,
    getElem_toBitString B ⟨k / 64 % 5, by omega⟩ ⟨k / 64 / 5, by omega⟩ ⟨k % 64, by show k % 64 < 64; omega⟩ k e,
    h]
  unfold bit
  have e' : MLDSA.FIPS202.w * (5 * (k / 64 / 5) + k / 64 % 5) + k % 64 = k := by
    simp only [MLDSA.FIPS202.w]; omega
  simp only [e']
  rw [Array.getElem_toList, Array.getD_eq_getD_getElem?, Array.getElem?_eq_getElem (by omega)]
  rfl

theorem size_Rnd (A : State) (ir : Nat) : (MLDSA.FIPS202.Rnd A ir).size = 1600 := by
  unfold MLDSA.FIPS202.Rnd MLDSA.FIPS202.iota
  exact MLDSA.FIPS202.state_size _

theorem match_rounds : ∀ (L : List Nat) (A : State) (B : SA), (∀ i ∈ L, i < 24) → Match A B →
    A.size = 1600 →
    Match (L.foldl (fun A i => MLDSA.FIPS202.Rnd A i) A) ((L.map fun i : Nat => (i : Int)).foldl
      Standards.Fips202.Rnd B) ∧ (L.foldl (fun A i => MLDSA.FIPS202.Rnd A i) A).size = 1600
  | [], _, _, _, h, hs => ⟨h, hs⟩
  | i :: L, A, B, hL, h, _ => by
    rw [List.foldl_cons, List.map_cons, List.foldl_cons]
    exact match_rounds L _ _ (fun j hj => hL j (List.mem_cons_of_mem _ hj))
      (match_Rnd A B h i (hL i (List.mem_cons_self ..))) (size_Rnd _ _)

open Standards.Fips202 in
/-- **KECCAK-p[1600, 24] of the two transcriptions.** -/
theorem keccakP_eq (S : Vector Bool 1600) :
    MLDSA.FIPS202.KeccakP 24 S.toList = (Standards.Fips202.KECCAK_p 1600 24 S).toList := by
  rw [KECCAK_p_eq]
  have hft : Standards.fromTo (12 + 2 * (l 1600 : Int) - ((24 : Nat) : Int)) (12 + 2 * l 1600 - 1) =
      (List.range 24).map fun i : Nat => (i : Int) := by decide
  have hr : (fun (A : State) (i : Nat) => MLDSA.FIPS202.Rnd A (12 + 2 * MLDSA.FIPS202.l - 24 + i)) =
      fun A i => MLDSA.FIPS202.Rnd A i := by
    funext A i; congr 1; simp only [MLDSA.FIPS202.l]; omega
  have h0 : Match (state fun x y z => S.toList.getD (MLDSA.FIPS202.w * (5 * y + x) + z) false)
      (toStateArray S) := by
    intro x y z
    have hz : z.val < 64 := z.isLt
    rw [bit_state _ _ _ _ x.isLt y.isLt hz, toStateArray, get_array]
    rw [List.getD_eq_getElem?_getD, Vector.getElem?_toList]
    have : MLDSA.FIPS202.w * (5 * y.val + x.val) + z.val < 1600 := by
      simp only [MLDSA.FIPS202.w]; omega
    rw [Vector.getElem?_eq_getElem this]
    rfl
  unfold MLDSA.FIPS202.KeccakP
  dsimp only
  rw [hft, hr]
  have := match_rounds (List.range 24) _ _ (fun i hi => List.mem_range.mp hi) h0
    (MLDSA.FIPS202.state_size _)
  exact toList_eq _ _ this.1 this.2

/-! ### The sponge, KECCAK[c] and the XOFs -/

theorem squeeze_eq (f' : List Bool → List Bool) (f : Vector Bool 1600 → Vector Bool 1600)
    (hf : ∀ V, f' V.toList = (f V).toList) (r d : Nat) (hr : 0 < r ∧ r < 1600) :
    ∀ (fuel : Nat) (S : Vector Bool 1600) (Z : Bits), d ≤ Z.length + fuel * r →
      MLDSA.FIPS202.squeezeLoop f' r d fuel S.toList Z = (Standards.Fips202.squeeze f r d hr S Z).toList
  | 0, S, Z, h => by
    rw [MLDSA.FIPS202.squeezeLoop, Standards.Fips202.squeeze]
    have h' : d ≤ (Z ++ (Standards.Fips202.Trunc r S.toList).toList).length := by simp; omega
    rw [dif_pos h']
    simp only [Standards.toList_first, List.take_append_of_le_length (show d ≤ Z.length by omega)]
  | fuel + 1, S, Z, h => by
    rw [MLDSA.FIPS202.squeezeLoop, Standards.Fips202.squeeze]
    have e : (Standards.Fips202.Trunc r S.toList).toList = S.toList.take r := rfl
    rw [e]
    by_cases h' : d ≤ (Z ++ S.toList.take r).length
    · rw [if_pos h', dif_pos h']
      rfl
    · rw [if_neg h', dif_neg h', hf]
      apply squeeze_eq f' f hf r d hr fuel
      simp [Nat.min_eq_left (show r ≤ 1600 by omega)]
      rw [Nat.succ_mul] at h
      omega

theorem fold_aux {n : Nat} (g : Vector Bool 1600 → Fin n → Vector Bool 1600) (g' : List Bool → Nat → List Bool)
    (hg : ∀ V i, g' V.toList i.val = (g V i).toList) :
    ∀ (L : List (Fin n)) (S : Vector Bool 1600), (L.map Fin.val).foldl g' S.toList = (L.foldl g S).toList
  | [], _ => rfl
  | i :: L, S => by rw [List.map_cons, List.foldl_cons, List.foldl_cons, hg, fold_aux g g' hg L]

theorem finRange_val (n : Nat) : (List.finRange n).map Fin.val = List.range n :=
  List.ext_getElem (by simp) (by simp)

open Standards.Fips202 in
theorem absorb_eq (f' : List Bool → List Bool) (f : Vector Bool 1600 → Vector Bool 1600)
    (hf : ∀ V, f' V.toList = (f V).toList) (r : Nat) (hr : r < 1600) (P : Bits) :
    (List.range (P.length / r)).foldl (fun S i =>
        f' (List.zipWith xor S ((P.drop (i * r)).take r ++ List.replicate (1600 - r) false)))
      (List.replicate 1600 false) = (absorb f r hr P).toList := by
  unfold absorb
  rw [← finRange_val, show List.replicate 1600 false = (Standards.zeros 1600).toList from
    (Vector.toList_replicate).symm]
  apply fold_aux
  intro V i
  rw [← hf]
  congr 1
  show _ = (Vector.zipWith (· ^^ ·) _ _).toList
  rw [Vector.toList_zipWith]
  congr 1
  rw [Vector.toList_cast, Vector.toList_append, Standards.toList_block, Vector.toList_replicate,
    Nat.mul_comm]
  rfl

theorem pad_eq (x : Nat) [NeZero x] (m : Nat) : MLDSA.FIPS202.pad101 x m = Standards.Fips202.pad10s1 x m := by
  unfold MLDSA.FIPS202.pad101 Standards.Fips202.pad10s1
  dsimp only
  rw [Vector.toList_replicate]
  rfl

open Standards.Fips202 in
theorem sponge_eq (r : Nat) (hr : 0 < r ∧ r < 1600) (N : Bits) (d : Nat) :
    have : NeZero r := ⟨by omega⟩
    MLDSA.FIPS202.Sponge (MLDSA.FIPS202.KeccakP 24) MLDSA.FIPS202.pad101 r N d =
      (SPONGE (KECCAK_p 1600 24) pad10s1 r N d hr).toList := by
  intro _
  have hs : SPONGE (KECCAK_p 1600 24) pad10s1 r N d hr =
      squeeze (KECCAK_p 1600 24) r d hr (absorb (KECCAK_p 1600 24) r hr.2 (N ++ pad10s1 r N.length)) [] := by
    simp [SPONGE, absorb]
  rw [hs]
  unfold MLDSA.FIPS202.Sponge
  dsimp only
  rw [pad_eq, show MLDSA.FIPS202.b = 1600 from rfl,
    absorb_eq (MLDSA.FIPS202.KeccakP 24) (KECCAK_p 1600 24) keccakP_eq r hr.2]
  apply squeeze_eq _ _ keccakP_eq
  simp only [List.length_nil, Nat.zero_add, Nat.succ_mul]
  have := Nat.le_mul_of_pos_right d hr.1
  omega

/-- **SHAKE128 of the two transcriptions of FIPS 202.** -/
theorem shake128_eq (M : Bits) (d : Nat) :
    MLDSA.FIPS202.SHAKE128 M d = (Standards.Fips202.SHAKE128 M d).toList := by
  unfold MLDSA.FIPS202.SHAKE128 Standards.Fips202.SHAKE128 MLDSA.FIPS202.Keccak Standards.Fips202.KECCAK
  exact sponge_eq (1600 - 256) (by omega) _ d

/-- **SHAKE256 of the two transcriptions of FIPS 202.** -/
theorem shake256_eq (M : Bits) (d : Nat) :
    MLDSA.FIPS202.SHAKE256 M d = (Standards.Fips202.SHAKE256 M d).toList := by
  unfold MLDSA.FIPS202.SHAKE256 Standards.Fips202.SHAKE256 MLDSA.FIPS202.Keccak Standards.Fips202.KECCAK
  exact sponge_eq (1600 - 512) (by omega) _ d

end L7.Shake
