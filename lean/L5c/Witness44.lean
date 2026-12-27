/- SPDX-License-Identifier: MIT
   Non-vacuity of the hypotheses introduced by L5c.

   - RowState44 holds at row 0 (row_first44) for any memory of bytes.
   - The world hypotheses of dfq44x2_tail (code of the glue and of the
     inverse subroutine, jump destinations, the terminal, the three key
     contracts, the hint masks and the helper) hold together in one
     environment: `tail44_world_nonvacuous`. The forward blocks (hF, or hz
     and hc in dfq44x2_tail_blocks) are produced by the forward kernel
     (Fwd.fwd_body_ret, Fwd.fwd_lift_ret, L5.forwardOutN_of_blocks). -/
import L5c.Tail44
import L5c.Raw44

set_option autoImplicit false

namespace MLDSA.KS.L5c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.L5b

theorem rowState44_nonvacuous :
    RowState44 (fun _ => 0) (fun _ => 0) (fun _ => []) 0 (mstore (fun _ => 0) 2072 (wordAt (fun _ => 0) 3200)) :=
  row_first44 _ _ _ (fun _ => by decide) (fun _ _ _ => rfl)

def code44W : Nat → Nat := fun x =>
  if x < 13636 then glueB44.getD (x - 13267) 0 else (invCode44 3328).getD (x - 13636) 0

def mem44W : Nat → Nat := fun x =>
  if x = 2175 then 1 else if x = 2367 then 2 else if x = 2399 then 3 else if x = 2431 then 4
  else if x = 2207 then 5 else 0

def env44W (key : Key) (dir : Nat → List UInt8) : Env where
  code := code44W
  jd := fun _ => true
  cd := fun _ => 0
  gas := 0
  call := fun a I =>
    if a = 1 then runCode QT44.termImage I
    else if a = 2 then runCode (S44.slabCode key (first44 0) (nq44 0) (st44 0) ++ dir 0) I
    else if a = 3 then runCode (S44.slabCode key (first44 1) (nq44 1) (st44 1) ++ dir 1) I
    else if a = 4 then runCode (S44.slabCode key (first44 2) (nq44 2) (st44 2) ++ dir 2) I
    else if a = 5 then some (List.replicate 136 0) else none

theorem mem44W_words : wordAt mem44W 2144 = 1 ∧ wordAt mem44W 2336 = 2 ∧ wordAt mem44W 2368 = 3 ∧
    wordAt mem44W 2400 = 4 ∧ wordAt mem44W 2176 = 5 ∧ ∀ r, r < 4 → wordAt mem44W (3200 + 32 * r) = 0 := by
  refine ⟨by decide +kernel, by decide +kernel, by decide +kernel, by decide +kernel, by decide +kernel, ?_⟩
  intro r hr
  rcases (show r = 0 ∨ r = 1 ∨ r = 2 ∨ r = 3 by omega) with rfl | rfl | rfl | rfl <;> decide +kernel

theorem tail44_world_nonvacuous (key : Key) (dir : Nat → List UInt8) :
    ∃ (E : Env) (M0 : Nat → Nat) (h : Rows) (H : List Nat → List Nat),
      CodeAt E.code 13267 glueB44 ∧ CodeAt E.code 13636 (invCode44 3328) ∧
      (∀ t ∈ ([13399, 13452, 13505, 13558, 13612, 13636] : List Nat), E.jd t = true) ∧
      (∀ a, M0 a < 256) ∧
      (∀ I, I.length = 10240 → E.call (wordAt M0 2144) I = runCode QT44.termImage I) ∧
      (∀ c, c < 3 → ∀ I, E.call (wordAt M0 (2336 + 32 * c)) I =
        runCode (S44.slabCode key (first44 c) (nq44 c) (st44 c) ++ dir c) I) ∧
      (∀ r, r < 4 → ∀ k, k < 256 → (wordAt M0 (3200 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
      (∀ I, I.length = 832 → E.call (wordAt M0 2176) I = some (H I)) ∧ (∀ I, (H I).length = 136) ∧
      (∀ I, ∀ v ∈ H I, v < 256) := by
  obtain ⟨w1, w2, w3, w4, w5, w6⟩ := mem44W_words
  have hlen : glueB44.length = 369 := glue44_ok.1
  refine ⟨env44W key dir, mem44W, [], fun _ => List.replicate 136 0, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro i hi
    rw [hlen] at hi
    show code44W (13267 + i) = _
    unfold code44W; rw [if_pos (by omega)]; congr 1; omega
  · intro i hi
    show code44W (13636 + i) = _
    unfold code44W; rw [if_neg (by omega)]; congr 1; omega
  · intro t _; rfl
  · intro a; unfold mem44W; repeat (first | decide | split)
  · intro I _; rw [w1]; simp only [env44W, ↓reduceIte]
  · intro c hc I
    rcases cases3 c hc with rfl | rfl | rfl
    · rw [w2]; simp only [env44W]; rw [if_neg (by decide), if_pos trivial]
    · rw [w3]; simp only [env44W]; rw [if_neg (by decide), if_neg (by decide), if_pos trivial]
    · rw [w4]; simp only [env44W]; rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_pos trivial]
  · intro r hr k _
    rw [w6 r hr]; simp
  · intro I _; rw [w5]; simp only [env44W]
    rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide), if_pos trivial]
  · intro I; simp
  · intro I v hv; simp at hv; omega

end MLDSA.KS.L5c

namespace MLDSA.KS.L5c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd

/-- The runtime pieces of DFQ44X2 that the forward-kernel lemmas read, placed at their pcs. -/
def codeRt44 (s : Nat) : Nat → Nat := fun x =>
  if x < 38 then ((assemble (dispX44 s)).map UInt8.toNat).getD x 0
  else if x = 38 then 0x57
  else if x < 1009 then sel44.getD (x - 989) 0
  else if x < 5227 then kern44A.getD (x - 1009) 0
  else if x < 11398 then bodyB.getD (x - 5227) 0
  else kern44B.getD (x - 11398) 0

def env3Rt44 (s : Nat) : Env3 where
  toEnv := { code := codeRt44 s, jd := fun _ => true, cd := fun _ => 0, gas := 0, call := fun _ _ => none }
  cdsize := 0
  self := s

/-- Disp44 and Kern44 hold together: the runtime of DFQ44X2 at any address below 2^256. -/
theorem disp44_kern44_nonvacuous (s : Nat) (hs : s < 2^256) : Disp44 (env3Rt44 s) ∧ Kern44 (env3Rt44 s).toEnv := by
  have hl : ((assemble (dispX44 s)).map UInt8.toNat).length = 38 := by rw [List.length_map, dispX44_len]
  have lA : kern44A.length = 4218 := kern44A_ok.1
  have lB : kern44B.length = 1869 := kern44B_ok.1
  have lb : bodyB.length = 6171 := body_code.2.2
  have l9 : sel44.length = 20 := by rw [sel44_ok]; simp [selX44, assemble, enc, be_length]
  refine ⟨⟨hs, ?_, rfl, ?_, rfl, rfl⟩, ⟨?_, ?_, ?_, rfl, rfl, rfl⟩⟩
  · intro i hi
    change i < ((assemble (dispX44 s)).map UInt8.toNat).length at hi
    rw [hl] at hi
    show codeRt44 s (0 + i) = _
    unfold codeRt44; rw [if_pos (by omega), Nat.zero_add]; rfl
  · intro i hi
    rw [l9] at hi
    show codeRt44 s (989 + i) = _
    unfold codeRt44; rw [if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega
  · intro i hi
    rw [lA] at hi
    show codeRt44 s (1009 + i) = _
    unfold codeRt44
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega
  · intro i hi
    rw [lb] at hi
    show codeRt44 s (5227 + i) = _
    unfold codeRt44
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega
  · intro i hi
    show codeRt44 s (11398 + i) = _
    unfold codeRt44
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]; congr 1; omega

end MLDSA.KS.L5c
