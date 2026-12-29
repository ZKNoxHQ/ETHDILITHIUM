/- SPDX-License-Identifier: MIT
   L22e: the residue of word (c, j), lane l of `nttInvPhaseTailTb` (MLDSA.Phase's exact inverse weights on the
   operands of the octet values of column c) is Noble's scaled inverse coefficient 32j + 4c + l of the row whose word
   n holds positions 4n .. 4n+3 (natural layout). Mirrors `MLDSA.KS.Inv.resid_eq` (KS layout with ρ). -/
import L22e.IvChk0
import L22e.IvChk1
import L22e.IvChk2
import L22e.IvChk3
import L22e.IvChk4
import L22e.IvChk5
import L22e.IvChk6
import L22e.IvChk7
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv

theorem ivChkK_all (k : Nat) (hk : k < 256) : ivChkK k = true := by
  have get (a : Nat) (h : ivChkRange a 32 = true) (i : Nat) (hi : i < 32) : ivChkK (a + i) = true :=
    List.all_eq_true.mp h i (List.mem_range.mpr hi)
  have e (a : Nat) (h : ivChkRange a 32 = true) (ha : a ≤ k) (hk : k < a + 32) : ivChkK k = true := by
    have := get a h (k - a) (by omega); rwa [show a + (k - a) = k by omega] at this
  rcases (show k < 32 ∨ (32 ≤ k ∧ k < 64) ∨ (64 ≤ k ∧ k < 96) ∨ (96 ≤ k ∧ k < 128) ∨ (128 ≤ k ∧ k < 160) ∨
      (160 ≤ k ∧ k < 192) ∨ (192 ≤ k ∧ k < 224) ∨ 224 ≤ k by omega) with h | h | h | h | h | h | h | h
  · exact e 0 ivChk0 (by omega) (by omega)
  · exact e 32 ivChk1 h.1 (by omega)
  · exact e 64 ivChk2 h.1 (by omega)
  · exact e 96 ivChk3 h.1 (by omega)
  · exact e 128 ivChk4 h.1 (by omega)
  · exact e 160 ivChk5 h.1 (by omega)
  · exact e 192 ivChk6 h.1 (by omega)
  · exact e 224 ivChk7 h (by omega)

/-- Row positions from the lanes of the 64 row words (natural layout). -/
def zoOf (y : Nat → Nat → Nat) (m : Nat) : Nat := y (m / 4) (m % 4)

/-- The model's inverse output for that row (before scaling by 256⁻¹). -/
def zvOf (y : Nat → Nat → Nat) : Array Nat := toCoeffs (nttRead (restList.foldl lazyStep (start (zoOf y))))

/-- Octet of column c, lane l after the first loop: block j ↦ value. -/
def zcolV (y : Nat → Nat → Nat) (c l : Nat) : Phase.Octet := fun j => (zblkE j c).eval (fun n => (y n l : Int))

theorem zsE_eval (y : Nat → Nat → Nat) (c j l : Nat) :
    (zsE c j).eval (fun n => (y n l : Int)) =
      Phase.dot (Phase.inverse (outOf j)) (Phase.operands (outOf j) (zcolV y c l) 0) := by
  have e : (zsE c j).eval (fun n => (y n l : Int)) =
      Phase.dot (Phase.inverse (outOf j))
        (evalF (fun n => (y n l : Int)) (operandsE (outOf j) (fun jj => zblkE jj c))) := rfl
  rw [e, operandsE_eval]
  rfl

theorem zmodel_form (y : Nat → Nat → Nat) (k : Nat) :
    (restList.foldl lazyStep (start (zoOf y))).getD k 0 =
      evV (compL F0 k) (ctx (fun m => (zoOf y m : Int)) k) := by
  have hsz : (start (zoOf y)).size = 256 := by simp [start]
  rw [rest_closed _ hsz]
  apply compL_sound
  intro m
  unfold F0 start
  rw [ofFn_get]
  split
  · rename_i hm
    rw [evV_unit 64 _ _ (by omega)]
    simp only [ctx]
    rw [show 4 * (m / 4) + m % 4 = m by omega]
  · rfl

/-- **The residues of the inverse routine are Noble's scaled inverse NTT.** -/
theorem ivResid_eq (y : Nat → Nat → Nat) (c j l : Nat) (hc : c < 8) (hj : j < 8) (hl : l < 4) :
    Phase.residue (Phase.dot (Phase.inverse (outOf j)) (Phase.operands (outOf j) (zcolV y c l) 0)) =
      invScaled (zvOf y) (32 * j + 4 * c + l) := by
  generalize hk : 32 * j + 4 * c + l = k
  have hk256 : k < 256 := by omega
  have hc' : k % 32 / 4 = c := by omega
  have hj' : k / 32 = j := by omega
  have hr' : k % 4 = l := by omega
  have hchk := ivChkK_all k hk256
  unfold ivChkK at hchk
  rw [hc', hj'] at hchk
  simp only [Bool.and_eq_true, decide_eq_true_eq] at hchk
  obtain ⟨⟨hok, hcst⟩, hall⟩ := hchk
  have hx : ctx (fun m => (zoOf y m : Int)) k = fun n => (y n l : Int) := by
    funext n
    simp only [ctx, zoOf, hr']
    rw [show (4 * n + l) / 4 = n by omega, show (4 * n + l) % 4 = l by omega]
  have hs := LE.sound (zsE c j) (fun n => (y n l : Int)) hok
  rw [zsE_eval] at hs
  have hm := evV_mod _ (fun n => (y n l : Int)) hall
  rw [evV_vadd, evV_vscale] at hm
  have hmod := zmodel_form y k
  rw [hx] at hmod
  have hv : (zvOf y).getD k 0 = nttRead (restList.foldl lazyStep (start (zoOf y))) k :=
    toCoeffs_getD _ k hk256
  unfold invScaled Phase.residue
  rw [hv]
  generalize restList.foldl lazyStep (start (zoOf y)) = arrF at hmod ⊢
  unfold nttRead
  rw [hmod]
  generalize Phase.dot _ _ = S at hs ⊢
  generalize evV (compL F0 k) (fun n => (y n l : Int)) = M at hm ⊢
  generalize evV (zsE c j).lin (fun n => (y n l : Int)) = L at hs hm
  generalize (zsE c j).cst = C at hs hcst
  have q0 : (0 : Int) ≤ M % 8380417 := Int.emod_nonneg _ (by decide)
  have e1 : ((M % 8380417).toNat : Int) = M % 8380417 := Int.toNat_of_nonneg q0
  have key : S % 8380417 = (((M % 8380417).toNat * 8347681 % 8380417 : Nat) : Int) := by
    rw [Int.natCast_emod, Int.natCast_mul, e1]
    omega
  show (S % 8380417).toNat = (M % 8380417).toNat * 8347681 % 8380417
  rw [key, Int.toNat_natCast]

end L22e
