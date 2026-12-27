/- SPDX-License-Identifier: MIT
   L16f: non-vacuity of `row_nobleRow`. For every key, response x, challenge c, hint rows and row i, the
   hypotheses hold together: the lifted inputs of the forward kernel (`fW`, the decoder's lift for the four
   responses and the SIGNS slot for c), a memory with the key contract's words at ZS (L16e `row_hyp_nonvacuous`),
   and the hint word `bitsVal` of the row's bits; then the conclusion holds (`row_nobleRow_fires`). -/
import L16f.Row
import L16e.Witness
import MLDSA.KS.Dec.Route
set_option autoImplicit false

namespace L16f
open MLDSA

/-- The five inputs: q − γ1 + field for the responses (L16b `liftF`), −c mod q for the challenge. -/
def fW (x : Nat) (c : Poly) (s k : Nat) : Nat :=
  if s < 4 then 8249345 + fieldN 18 x (256 * s + k) else (q - c k % q) % q

theorem fW_le (x : Nat) (c : Poly) : ∀ j y, y < 256 → fW x c j y ≤ L16a.A_IN := by
  intro j y _
  unfold fW L16a.A_IN L16a.q L16a.GAMMA1
  split
  · have : fieldN 18 x (256 * j + y) < 2 ^ 18 := by unfold fieldN; exact Nat.mod_lt _ (by decide)
    omega
  · have : (q - c y % q) % q < q := Nat.mod_lt _ (by decide)
    unfold q at this ⊢
    omega

theorem fW_z (x : Nat) (c : Poly) : ∀ s, s < 4 → ∀ k, k < 256 → L16a.negPoly (fW x c s) k = zPoly x s k :=
  fun s hs => negPoly_lift (fW x c s) x s (fun k _ => by unfold fW; rw [if_pos hs])

theorem fW_c (x : Nat) (c : Poly) : ∀ k, k < 256 → L16a.negPoly (fW x c 4) k = c k % q :=
  negPoly_chal (fW x c 4) c (fun k _ => by
    unfold fW
    rw [if_neg (by decide)]
    generalize c k = b
    unfold q
    omega)

/-- **All hypotheses of `row_nobleRow` hold together**, and it fires: for every key, response, challenge, hint
    rows and row. -/
theorem row_nobleRow_fires (key : Key) (x : Nat) (c : Poly) (hr : Rows) (i : Nat) :
    ∃ (m : Nat → Nat) (M : Nat), M < 2 ^ 256 ∧
      (∀ idx, idx < 64 → L16c.Dw m idx = L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (fW x c j)) n)
        (fun n i j => L16a.slabConst (L16a.fromNtt (keyHat key i j) n) n) i idx) ∧
      (∀ k, k < 256 → M.testBit k = (hr[i]?.getD fun _ => false) k) ∧
      (List.range 192).map (fun d => UInt8.ofNat (MLDSA.KS.Evm.mstoreAll m
        (L16c.lastSto (fun v => L16c.extWord (L16c.S16a.invN (L16c.Dw m) v) (L16c.slotOf v)) M) d)) =
      nobleRow .l44 key (responseN .l44 x) (transformN false c) hr i := by
  obtain ⟨m, hD⟩ := L16e.row_hyp_nonvacuous (fW x c) (fW_le x c) (keyHat key) i
  have hM := MLDSA.KS.Dec.bitsVal_lt (hr[i]?.getD fun _ => false) 256
  have hb : ∀ k, k < 256 → (MLDSA.KS.Dec.bitsVal (hr[i]?.getD fun _ => false) 256).testBit k =
      (hr[i]?.getD fun _ => false) k := by
    intro k hk
    rw [MLDSA.KS.Dec.bitsVal_testBit]
    simp [hk]
  exact ⟨m, _, hM, hD, hb, row_nobleRow key x c hr i (fW x c) (fW_le x c) (fW_z x c) (fW_c x c) m hD _ hM hb⟩

end L16f
