/- SPDX-License-Identifier: MIT
   DFQ87X2H from the challenge stage to the return, for a signature that the decode stage accepts and a challenge that
   the sampler draws. -/
import L4e.ShakeM
import H4.K87X2
import H4.L87X2
import H4.T87X2
set_option autoImplicit false

namespace MLDSA.KS.H4.V87X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.H87 (AtTail87 Pre87 pretail87)
open MLDSA.KS.L5d (firstC nqC)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb keccakF PermEnv tapeN rm_of_getD)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt)

set_option maxRecDepth 100000
attribute [local irreducible] mstore writeMem readMem

def wQ0 : List Ev := [.pu 53 [.v 5], .wr 82 [.c 2208, .v 6], .pu 1 [.v 5, .c 32], .pu 53 [.v 7], .wr 82 [.c 2240, .v 8]]

theorem wQ0_ok : walk I0s 15507 2000 22461 [.v 5, .c 32] 6 [] =
    some (wQ0, 15507, []) := by decide +kernel

def wQ1 : List Ev := [.wr 82 [.c 2528, .v 5], .pu 53 [.v 5], .wr 82 [.c 2208, .v 6], .pu 1 [.v 5, .c 32], .pu 53 [.v 7], .wr 82 [.c 2240, .v 8]]

theorem wQ1_ok : walk I1 15507 2000 22849 [.v 5, .c 32] 6 [] =
    some (wQ1, 15507, []) := by decide +kernel

theorem k4_read (E : Env3) (sg : Nat) (mem : Nat → Nat) (out : List Nat) (hl : out.length = 960) (hb : ∀ v ∈ out, v < 256)
    (hm : ∀ a, k2 E mem a < 256) :
    (∀ a, k4 E sg mem out a < 256) ∧
    (∀ i, i < 136 → k4 E sg mem out (19864 + i) = out.getD i 0) ∧
    (∀ i, i < 800 → k4 E sg mem out (23968 + i) = out.getD (160 + i) 0) ∧
    (∀ a, a < 19528 ∨ 20224 ≤ a ∧ a < 23968 ∨ 24768 ≤ a → k4 E sg mem out a = k2 E mem a) := by
  have l1 : ((out.drop 0).take 136).length = 136 := by rw [List.length_take, List.length_drop, hl]; rfl
  have l2 : ((out.drop 160).take 800).length = 800 := by rw [List.length_take, List.length_drop, hl]; rfl
  refine ⟨?_, ?_, ?_, ?_⟩
  · exact Rec.wm_lt _ _ _ (Rec.wm_lt _ _ _ (k3_lt E sg mem hm) (fun v hv => hb v (List.mem_of_mem_drop (List.mem_of_mem_take hv))))
      (fun v hv => hb v (List.mem_of_mem_drop (List.mem_of_mem_take hv)))
  · intro i hi
    unfold k4
    rw [Evm2.writeMem_out _ _ _ _ (by omega), Evm2.writeMem_in _ _ _ _ (by omega), Host.getD_take' _ _ _ _ hi]
    rfl
  · intro i hi
    unfold k4
    rw [Evm2.writeMem_in _ _ _ _ (by omega), Host.getD_take' _ _ _ _ hi, List.getD_eq_getElem?_getD, List.getElem?_drop, ← List.getD_eq_getElem?_getD]
  · intro a h
    unfold k4
    rw [Evm2.writeMem_out _ _ _ _ (by omega), Evm2.writeMem_out _ _ _ _ (by omega), k3_out _ _ _ _ (by omega)]

/-- Two runs from the same point: the one that meets a point from which there is no return to the other one is later. -/
theorem reach_cut {E : Env3} {a : (Res × Nat) × List Nat} {S1 S2 : St} {g1 g2 : Nat} {b1 b2 : List Nat}
    (h1 : Reach4 E a ((.run S1, g1), b1)) (h2 : Reach4 E a ((.run S2, g2), b2)) (hn : NoBack E S1.pc S2) :
    Reach4 E ((.run S1, g1), b1) ((.run S2, g2), b2) := by
  obtain ⟨n1, e1⟩ := h1
  obtain ⟨n2, e2⟩ := h2
  rcases Nat.lt_or_ge n2 n1 with h | h
  · obtain ⟨k, rfl⟩ : ∃ k, n1 = n2 + k := ⟨n1 - n2, by omega⟩
    rw [runN4_add, e2] at e1
    exact absurd rfl (hn k (by omega) _ _ _ _ _ e1)
  · obtain ⟨k, rfl⟩ : ∃ k, n2 = n1 + k := ⟨n2 - n1, by omega⟩
    rw [runN4_add, e1] at e2
    exact ⟨k, e2⟩

/-- The old code from 22310 to 22504: its call of the helper on c̃ gives the block that the memory already holds. -/
theorem old_first {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) (sg y : Nat) (h5 : F 5 = sg) (S : List Nat) (M : Nat → Nat) (rds g : Nat)
    (buf : List Nat) (hs : ∀ I, I.length = 64 → E.toEnv.call (F 1) I = some (shakeM I))
    (hM : ∀ i, i < 136 → M (19864 + i) = (shakeM (readMem M 18048 64)).getD i 0) :
    ∃ r' g' b', Reach4 (E0 F E) ((.run ⟨22310, 18016 :: F 3 :: sg :: F 1 :: y :: S, M, rds⟩, g), buf)
      ((.run ⟨22504, 19864 :: 1 :: 128 :: F 3 :: 18016 :: 0 :: sg :: F 1 :: y :: S, M, r'⟩, g'), b') := by
  have h := olds_ok F hF E
  let ρ0 : Nat → Nat := fun i => if i = 6 then y else F i
  have e0 : ∀ i, i < I0s.nf → ρ0 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega)]
  obtain ⟨ρ, m', r1, b1, ⟨⟨gas, e1⟩, rfl⟩, w1⟩ := walk_run (T := S)
    (Q := fun ρ m _ _ => (∃ gas, vals ρ [.v 7, .v 1, .c 18048, .c 64, .c 19864, .c 136, .c 19864, .c 128, .v 3, .c 18016, .c 0, .v 5, .v 1, .v 6] =
      [gas, F 1, 18048, 64, 19864, 136, 19864, 128, F 3, 18016, 0, sg, F 1, y]) ∧ m = M)
    h _ _ _ _ _ _ _ _ wM1_ok (by decide) (bdB_iff (by decide)) ρ0 M rds buf e0 (by
      play [wM1, ρ0, h5]
      exact ⟨_, rfl⟩)
  rw [e1] at w1
  have e2 : vals ρ0 [.c 18016, .v 3, .v 5, .v 1, .v 6] = [18016, F 3, sg, F 1, y] := by
    simp only [vals, List.map_cons, List.map_nil, Sl.val, ρ0, if_true, Nat.reduceEqDiff, if_false, h5]
  rw [e2] at w1
  have hl : (shakeM (readMem m' 18048 64)).length = 136 := Host.M.shakeM_length _
  have e : writeMem m' 19864 ((shakeM (readMem m' 18048 64)).take 136) = m' := by
    funext a
    rw [List.take_of_length_le (by omega)]
    by_cases ha : 19864 ≤ a ∧ a < 19864 + 136
    · obtain ⟨i, rfl⟩ : ∃ i, a = 19864 + i := ⟨a - 19864, by omega⟩
      rw [Evm2.writeMem_in _ _ _ _ (by omega), hM i (by omega)]
    · exact Evm2.writeMem_out _ _ _ _ (by omega)
  have w2 : Run (E0 F E) ⟨22331, gas :: F 1 :: 18048 :: 64 :: 19864 :: 136 :: 19864 :: 128 :: F 3 :: 18016 :: 0 :: sg :: F 1 :: y :: S, m', r1⟩ b1
      ⟨22332, 1 :: 19864 :: 128 :: F 3 :: 18016 :: 0 :: sg :: F 1 :: y :: S, m', 136⟩ (shakeM (readMem m' 18048 64)) := by
    intro g
    obtain ⟨g2, st⟩ := step_call (E0 F E) 22331 (by rw [h.code _ (by decide)]; decide +kernel) gas (F 1) 18048 64 19864 136
      (19864 :: 128 :: F 3 :: 18016 :: 0 :: sg :: F 1 :: y :: S) m' r1 g b1
    rw [show (E0 F E).toEnv.call (F 1) (readMem m' 18048 64) = _ from hs _ (rm_length _ _ _)] at st
    dsimp only at st
    rw [e, hl] at st
    exact ⟨g2, reach4_step st⟩
  let ρ2 : Nat → Nat := fun i => if i = 6 then 1 else if i = 7 then y else F i
  have e6 : ∀ i, i < I0s.nf → ρ2 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ2]; rw [if_neg (by omega), if_neg (by omega)]
  have x1 : wand 1 1 = 1 := by decide
  obtain ⟨ρ3, m3, r3, b3, ⟨e7, rfl⟩, w5⟩ := walk_run (T := S)
    (Q := fun ρ m _ _ => vals ρ [.c 19864, .v 10, .c 128, .v 3, .c 18016, .c 0, .v 5, .v 1, .v 7] = [19864, 1, 128, F 3, 18016, 0, sg, F 1, y] ∧ m = m')
    h _ _ _ _ _ _ _ _ wM2_ok (by decide) (bdB_iff (by decide)) ρ2 m' 136 _ e6 (by play [wM2, ρ2, h5, x1])
  rw [e7] at w5
  have e8 : vals ρ2 [.v 6, .c 19864, .c 128, .v 3, .c 18016, .c 0, .v 5, .v 1, .v 7] = [1, 19864, 128, F 3, 18016, 0, sg, F 1, y] := by
    simp only [vals, List.map_cons, List.map_nil, Sl.val, ρ2, if_true, Nat.reduceEqDiff, if_false, h5]
  rw [e8] at w5
  obtain ⟨g', q⟩ := run_trans w1 (run_trans w2 w5) g
  exact ⟨_, g', _, q⟩

/-- The last words that the challenge stage leaves for the tail: DFQ87X2H also keeps the position of the signature at 2528. -/
theorem last_words {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (sg y : Nat) (h5 : F 5 = sg) (hsg : sg < 2^64)
    (R : List Nat) (m : Nat → Nat) (r : Nat) (hn : ∀ S, S.pc = 15507 → S.stack = [0] → NoBack (E0 F E) 15507 S) {k g g' : Nat} {b b' : List Nat}
    {MC : Nat → Nat} (h : runN4 (E0 F E) k ((.run ⟨22461, sg :: 32 :: 0 :: [], m, r⟩, g), b) = ((.run ⟨15507, 0 :: [], MC, 2048⟩, g'), b')) :
    r = 2048 ∧ ∃ M1, (∀ b, ∃ b', Run E ⟨22849, sg :: 32 :: y :: R, m, r⟩ b ⟨15507, y :: R, M1, 2048⟩ b') ∧
      (∀ a, a < 2528 ∨ 2560 ≤ a → M1 a = MC a) ∧ wordAt M1 2528 = sg ∧ ((∀ a, MC a < 256) → ∀ a, M1 a < 256) := by
  have ho := olds_ok F hF E
  obtain ⟨ρ, m0, r0, b0, ⟨e1, e2⟩, w⟩ := walk_run (T := [0])
    (Q := fun _ m' r' _ => m' = mstore (mstore m 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 32)) ∧ r' = r)
    ho _ _ _ _ _ _ _ _ wQ0_ok (by decide) (bdB_iff (by decide)) F m r b (fun _ _ => rfl) (by play [wQ0, h5]; rfl)
  subst e1
  have w : Run (E0 F E) ⟨22461, sg :: 32 :: 0 :: [], m, r⟩ b ⟨15507, 0 :: [],
      mstore (mstore m 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 32)), r0⟩ b0 := by
    have w : Run (E0 F E) ⟨22461, F 5 :: 32 :: 0 :: [], m, r⟩ b _ b0 := w
    rw [h5] at w; exact w
  obtain ⟨g2, n, w⟩ := w g
  have key : MC = mstore (mstore m 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 32)) ∧ 2048 = r0 := by
    rcases Nat.lt_trichotomy n k with q | rfl | q
    · obtain ⟨j, rfl⟩ : ∃ j, k = n + j := ⟨k - n, by omega⟩
      rw [runN4_add, w] at h
      exact absurd rfl (hn _ rfl rfl j (by omega) _ _ _ _ _ h)
    · rw [w] at h; cases h; exact ⟨rfl, rfl⟩
    · obtain ⟨j, rfl⟩ : ∃ j, n = k + j := ⟨n - k, by omega⟩
      rw [runN4_add, h] at w
      exact absurd rfl (hn _ rfl rfl j (by omega) _ _ _ _ _ w)
  obtain ⟨rfl, q⟩ := key
  have hr : r = 2048 := e2.symm.trans q.symm
  subst hr
  refine ⟨rfl, mstore (mstore (mstore m 2528 sg) 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 32)), ?_, ?_, ?_, ?_⟩
  · intro b
    obtain ⟨ρ, m0, r0, b0, ⟨e1, e2⟩, w⟩ := walk_run (T := y :: R)
      (Q := fun _ m' r' _ => m' = mstore (mstore (mstore m 2528 sg) 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 32)) ∧ r' = 2048)
      h1 _ _ _ _ _ _ _ _ wQ1_ok (by decide) (bdB_iff (by decide)) F m 2048 b (fun _ _ => rfl) (by play [wQ1, h5])
    subst e1 e2
    rw [← h5]
    rw [h5]
    refine ⟨b0, ?_⟩
    have w : Run E ⟨22849, F 5 :: 32 :: y :: R, m, 2048⟩ b _ b0 := w
    rw [h5] at w
    exact w
  · intro a ha
    simp only [mstore]
    split
    · rfl
    · split
      · rfl
      · rw [if_neg (by omega)]
  · rw [Rec.wordAt_congr _ (mstore m 2528 sg) 2528 (fun j hj => by
      rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)])]
    exact Rec.wordAt_mstore _ _ _ (by omega)
  · intro hb a
    by_cases ha : 2528 ≤ a ∧ a < 2560
    · obtain ⟨i, rfl⟩ : ∃ i, a = 2528 + i := ⟨a - 2528, by omega⟩
      rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ (by omega)]
      exact Dec.bt_lt _ _
    · have : mstore (mstore (mstore m 2528 sg) 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 32)) a =
          mstore (mstore m 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 32)) a := by
        simp only [mstore]
        rw [if_neg (show ¬(2528 ≤ a ∧ a < 2528 + 32) by omega)]
      rw [this]; exact hb a

end MLDSA.KS.H4.V87X2
