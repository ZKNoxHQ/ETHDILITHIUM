/- SPDX-License-Identifier: MIT
   One octet of the ML-DSA-44 stage on concrete values: gather (Gather44),
   UseHint increment (hint bit xor quotient, plus one, byte-wise), then the
   fold and pack segment (post_sound): bytes [24t, 24t + 24) receive the
   folded values, the rest of memory outside [24t, 24t + 50) is unchanged. -/
import L5b.Gather44
import L5b.Stage44S
import L5b.Post44C1

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- The row word held by byte j of a lane: word k of the octet sits at byte slotT k / 8. -/
def kOf (j : Nat) : Nat := [1, 3, 5, 0, 2, 4, 7, 6].getD j 0

/-- Quotient byte b of octet t. -/
def vB (M : Nat → Nat) (t b : Nat) : Nat := qL (octW M t (kOf (b % 8))) (b / 8)

/-- Hint byte b of octet t (bit 8b + PHASE t of the permuted mask). -/
def hB (H t b : Nat) : Nat := if H.testBit (8 * b + phaseT t) then 1 else 0

/-- The byte the fold receives. -/
def xB (M : Nat → Nat) (H t b : Nat) : Nat := (hB H t b ^^^ vB M t b) + 1

def hntT (t : Nat) : List Op :=
  match t with
  | 0 => hnt0 | 1 => hnt1 | 2 => hnt2 | 3 => hnt3 | 4 => hnt4 | 5 => hnt5 | 6 => hnt6 | _ => hnt7

def postT (t : Nat) : List Op :=
  match t with
  | 0 => post0 | 1 => post1 | 2 => post2 | 3 => post3 | 4 => post4 | 5 => post5 | 6 => post6 | _ => post7

theorem octOps_eq (t : Nat) (ht : t < 8) : octOps t = gathT t ++ hntT t ++ postT t := by
  match t, ht with
  | 0, _ => rfl | 1, _ => rfl | 2, _ => rfl | 3, _ => rfl | 4, _ => rfl | 5, _ => rfl | 6, _ => rfl | 7, _ => rfl

theorem postOK_all (t : Nat) (ht : t < 8) : postOK t (postT t) = true := by
  match t, ht with
  | 0, _ => exact postOK_0 | 1, _ => exact postOK_1 | 2, _ => exact postOK_2 | 3, _ => exact postOK_3
  | 4, _ => exact postOK_4 | 5, _ => exact postOK_5 | 6, _ => exact postOK_6 | 7, _ => exact postOK_7

theorem stOK_all (t : Nat) (ht : t < 8) : stOK (24 * t) (24 * t + 50) (postT t) = true := by
  match t, ht with
  | 0, _ => decide | 1, _ => decide | 2, _ => decide | 3, _ => decide
  | 4, _ => decide | 5, _ => decide | 6, _ => decide | 7, _ => decide

def hExpr (t V H : Nat) : Nat := wadd ONES (wxor (wand ONES (wshr (phaseT t) H)) V)

theorem regsV_eq6 : regsV = m32 :: pS 0 :: pS 8 :: pS 16 :: pS 24 :: ONES :: regsV.drop 6 := by
  rw [ones_eq]; decide

theorem hnt_run (t : Nat) (ht : t < 8) (cd : Nat → UInt8) (V H : Nat) (M : Nat → Nat) (S : List Nat) :
    run cd (hntT t) (.running ⟨V :: regsV ++ H :: S, M⟩) = .running ⟨hExpr t V H :: regsV ++ H :: S, M⟩ := by
  rw [regsV_eq6]
  match t, ht with
  | 0, _ => show Result.running _ = _; simp [hExpr, phaseT, wshr]
  | 1, _ => rfl | 2, _ => rfl | 3, _ => rfl | 4, _ => rfl | 5, _ => rfl | 6, _ => rfl | 7, _ => rfl

theorem gV (M : Nat → Nat) (t : Nat) :
    pk (vLane M t 0) (vLane M t 1) (vLane M t 2) (vLane M t 3) = bsum (vB M t) 32 := by
  simp only [bsum, vB, kOf, pk, vLane]
  simp only [Nat.reduceMod, Nat.reduceDiv, List.getD_cons_zero, List.getD_cons_succ]
  omega

theorem vB_lt (M : Nat → Nat) (t b : Nat) : vB M t b < 88 := qL_lt _ _

theorem hB_le (H t b : Nat) : hB H t b ≤ 1 := by unfold hB; split <;> omega

theorem xor_small : ∀ v, v < 88 → v ^^^ 0 < 88 ∧ v ^^^ 1 < 88 := by decide

theorem xB_lt (M : Nat → Nat) (H t b : Nat) : xB M H t b < 89 := by
  unfold xB
  have hv := xor_small _ (vB_lt M t b)
  have : hB H t b ^^^ vB M t b < 88 := by
    rw [Nat.xor_comm]; unfold hB; split
    · exact hv.2
    · exact hv.1
  omega

theorem hExpr_eq (M : Nat → Nat) (t : Nat) (ht : t < 8) (H : Nat) :
    hExpr t (bsum (vB M t) 32) H = bsum (xB M H t) 32 := by
  have hP : phaseT t < 8 := by
    match t, ht with
    | 0, _ => decide | 1, _ => decide | 2, _ => decide | 3, _ => decide
    | 4, _ => decide | 5, _ => decide | 6, _ => decide | 7, _ => decide
  unfold hExpr wxor
  rw [and_ones_shr H _ hP]
  rw [bsum_xor _ _ 32 (fun b _ => by split <;> decide) (fun b _ => by have := vB_lt M t b; omega)]
  unfold wadd ONES
  rw [bsum_add]
  have hx : ∀ b, b < 32 → (1 + ((if H.testBit (8 * b + phaseT t) then 1 else 0) ^^^ vB M t b)) < 256 := by
    intro b _; have := xB_lt M H t b; unfold xB hB at this; omega
  rw [Nat.mod_eq_of_lt (by have := bsum_lt _ 32 hx; unfold W; simpa using this)]
  apply bsum_congr
  intro b _
  unfold xB hB; omega

theorem oct_run (t : Nat) (ht : t < 8) (cd : Nat → UInt8) (H : Nat) (hH : H < 2^256) (M : Nat → Nat)
    (hM : ∀ a, M a < 256) (S : List Nat) :
    ∃ M', run cd (octOps t) (.running ⟨regsV ++ H :: S, M⟩) = .running ⟨regsV ++ H :: S, M'⟩ ∧
      (∀ a, M' a < 256) ∧ (∀ x, (x < 24 * t ∨ 24 * t + 50 ≤ x) → M' x = M x) ∧
      ∀ d, d < 24 → ∀ j, j < 8 →
        (M' (24 * t + d)).testBit j = (fold44 (xB M H t (byteOf (32 * t + (8 * d + j) / 6)))).testBit ((8 * d + j) % 6) := by
  have h1 := gath_run t ht cd M (H :: S)
  rw [gExpr_eq M hM t, gV] at h1
  have h2 := hnt_run t ht cd (bsum (vB M t) 32) H M S
  rw [hExpr_eq M t ht H] at h2
  obtain ⟨M', h3, h4⟩ := post_sound t (postT t) (postOK_all t ht) cd (xB M H t)
    (fun b _ => by have := xB_lt M H t b; omega) H hH M hM S
  have hrun : run cd (octOps t) (.running ⟨regsV ++ H :: S, M⟩) = .running ⟨regsV ++ H :: S, M'⟩ := by
    rw [octOps_eq t ht, run_append, run_append, h1, h2, h3]
  refine ⟨M', hrun, ?_, ?_, h4⟩
  · exact run_bytes cd _ _ M hM _ hrun
  · intro x hx
    have e : run cd (postT t) (.running ⟨xB M H t |> (bsum · 32) |> (· :: regsV ++ H :: S), M⟩) =
        .running ⟨regsV ++ H :: S, M'⟩ := h3
    exact stOK_run cd _ _ _ (postT t) (Nat.le_refl _) (stOK_all t ht) _ M _ e x hx

end MLDSA.KS.L5b
