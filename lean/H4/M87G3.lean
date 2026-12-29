/- SPDX-License-Identifier: MIT
   DFQ87G3H from the challenge stage to the return, for a signature that the decode stage accepts and a challenge that
   the sampler draws. -/
import L4e.ShakeM
import H4.K87G3
import H4.L87G3
import H4.T87G3
set_option autoImplicit false

namespace MLDSA.KS.H4.V87G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.H87G (AtTail87 Pre87 pretail87)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb keccakF PermEnv tapeN rm_of_getD)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt)

set_option maxRecDepth 100000
attribute [local irreducible] mstore writeMem readMem

def wQ0 : List Ev := [.wr 82 [.c 2144, .v 4], .wr 82 [.c 2176, .v 2], .pu 53 [.v 5], .wr 82 [.c 2208, .v 6], .pu 1 [.v 5, .c 32], .pu 53 [.v 7], .wr 82 [.c 2240, .v 8]]

theorem wQ0_ok : walk I0s 50815 2000 57772 [.v 2, .v 5, .c 32] 6 [] =
    some (wQ0, 50815, []) := by decide +kernel

def wQ1 : List Ev := [.wr 82 [.c 2144, .v 4], .wr 82 [.c 2176, .v 1], .wr 82 [.c 2432, .v 5], .pu 53 [.v 5], .wr 82 [.c 2208, .v 6], .pu 1 [.v 5, .c 32], .pu 53 [.v 7], .wr 82 [.c 2240, .v 8]]

theorem wQ1_ok : walk I1 50906 2000 58177 [.v 1, .v 5, .c 32] 6 [] =
    some (wQ1, 50906, []) := by decide +kernel

theorem k4_read (E : Env3) (sg : Nat) (mem : Nat → Nat) (out : List Nat) (hl : out.length = 960) (hb : ∀ v ∈ out, v < 256)
    (hm : ∀ a, k2 E mem a < 256) :
    (∀ a, k4 E sg mem out a < 256) ∧
    (∀ i, i < 136 → k4 E sg mem out (19768 + i) = out.getD i 0) ∧
    (∀ i, i < 800 → k4 E sg mem out (25792 + i) = out.getD (160 + i) 0) ∧
    (∀ a, a < 19432 ∨ 20128 ≤ a ∧ a < 25792 ∨ 26592 ≤ a → k4 E sg mem out a = k2 E mem a) := by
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

/-- The old code from 57626 to 57856: the hash of c̃ that it asks to itself gives the block that the memory already holds. -/
theorem old_first {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) (sg y : Nat) (h5 : F 5 = sg) (S : List Nat) (M : Nat → Nat) (rds g : Nat)
    (buf : List Nat) (hs : ∀ I, I.length = 64 → E.toEnv.call (F 2) (wordBytes MARK ++ I) = some (shakeM I))
    (h64 : wordAt M 17920 = 64) (hMb : ∀ a, M a < 256)
    (hM : ∀ i, i < 136 → M (19768 + i) = (shakeM (readMem M 17952 64)).getD i 0) :
    ∃ r' g' b', Reach4 (E0 F E) ((.run ⟨57626, 17920 :: F 3 :: sg :: F 2 :: y :: S, M, rds⟩, g), buf)
      ((.run ⟨57856, 19768 :: 1 :: 128 :: F 3 :: 17920 :: 0 :: sg :: F 2 :: y :: S, M, r'⟩, g'), b') := by
  have h := olds_ok F hF E
  let ρ0 : Nat → Nat := fun i => if i = 6 then y else F i
  have e0 : ∀ i, i < I0s.nf → ρ0 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega)]
  obtain ⟨ρ, MK, r1, b1, ⟨⟨gas, e1⟩, eK⟩, w1⟩ := walk_run (T := S)
    (Q := fun ρ m _ _ => (∃ gas, vals ρ [.v 7, .v 2, .c 17920, .c 96, .c 19768, .c 136, .c 19768, .c 128, .v 3, .c 17920, .c 0, .v 5, .v 2, .v 6] =
      [gas, F 2, 17920, 96, 19768, 136, 19768, 128, F 3, 17920, 0, sg, F 2, y]) ∧ m = mstore M 17920 MARK)
    h _ _ _ _ _ _ _ _ wM1_ok (by decide) (bdB_iff (by decide)) ρ0 M rds buf e0 (by
      play [wM1, ρ0, h5]
      exact ⟨_, rfl⟩)
  rw [e1] at w1
  have e2 : vals ρ0 [.c 17920, .v 3, .v 5, .v 2, .v 6] = [17920, F 3, sg, F 2, y] := by
    simp only [vals, List.map_cons, List.map_nil, Sl.val, ρ0, if_true, Nat.reduceEqDiff, if_false, h5]
  rw [e2] at w1
  have hl : (shakeM (readMem M 17952 64)).length = 136 := Host.M.shakeM_length _
  have hin : readMem MK 17920 96 = wordBytes MARK ++ readMem M 17952 64 := by
    rw [eK, show 96 = 32 + 64 from rfl, rm_split, Host.rm_mstore]
    exact congrArg _ (rm_ext _ _ _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega))
  have e : mstore (writeMem MK 19768 ((shakeM (readMem M 17952 64)).take 136)) 17920 64 = M := by
    funext a
    rw [List.take_of_length_le (by omega)]
    by_cases ha : 17920 ≤ a ∧ a < 17952
    · obtain ⟨i, rfl⟩ : ∃ i, a = 17920 + i := ⟨a - 17920, by omega⟩
      rw [Rec.mstore_in _ _ _ _ (by omega), ← h64]
      exact Rec.bt_wordAt M _ _ hMb (by omega)
    · rw [Rec.mstore_out _ _ _ _ (by omega)]
      by_cases ha : 19768 ≤ a ∧ a < 19768 + 136
      · obtain ⟨i, rfl⟩ : ∃ i, a = 19768 + i := ⟨a - 19768, by omega⟩
        rw [Evm2.writeMem_in _ _ _ _ (by omega), hM i (by omega)]
      · rw [Evm2.writeMem_out _ _ _ _ (by omega), eK]
        exact Rec.mstore_out _ _ _ _ (by omega)
  generalize eQ : writeMem MK 19768 ((shakeM (readMem M 17952 64)).take 136) = MQ at e
  have w2 : Run (E0 F E) ⟨57679, gas :: F 2 :: 17920 :: 96 :: 19768 :: 136 :: 19768 :: 128 :: F 3 :: 17920 :: 0 :: sg :: F 2 :: y :: S, MK, r1⟩ b1
      ⟨57680, 1 :: 19768 :: 128 :: F 3 :: 17920 :: 0 :: sg :: F 2 :: y :: S, MQ, 136⟩ (shakeM (readMem M 17952 64)) := by
    intro g
    obtain ⟨g2, st⟩ := step_call (E0 F E) 57679 (by rw [h.code _ (by decide)]; decide +kernel) gas (F 2) 17920 96 19768 136
      (19768 :: 128 :: F 3 :: 17920 :: 0 :: sg :: F 2 :: y :: S) MK r1 g b1
    rw [show (E0 F E).toEnv.call (F 2) (readMem MK 17920 96) = _ from (congrArg _ hin).trans (hs _ (rm_length _ _ _))] at st
    dsimp only at st
    rw [eQ, hl] at st
    exact ⟨g2, reach4_step st⟩
  let ρ2 : Nat → Nat := fun i => if i = 6 then 1 else if i = 7 then y else F i
  have e6 : ∀ i, i < I0s.nf → ρ2 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ2]; rw [if_neg (by omega), if_neg (by omega)]
  have x1 : wand 1 1 = 1 := by decide
  obtain ⟨ρ3, m3, r3, b3, ⟨e7, rfl⟩, w5⟩ := walk_run (T := S)
    (Q := fun ρ m _ _ => vals ρ [.c 19768, .v 10, .c 128, .v 3, .c 17920, .c 0, .v 5, .v 2, .v 7] = [19768, 1, 128, F 3, 17920, 0, sg, F 2, y] ∧ m = M)
    h _ _ _ _ _ _ _ _ wM2_ok (by decide) (bdB_iff (by decide)) ρ2 MQ 136 _ e6 (by play [wM2, ρ2, h5, x1, e])
  rw [e7] at w5
  have e8 : vals ρ2 [.v 6, .c 19768, .c 128, .v 3, .c 17920, .c 0, .v 5, .v 2, .v 7] = [1, 19768, 128, F 3, 17920, 0, sg, F 2, y] := by
    simp only [vals, List.map_cons, List.map_nil, Sl.val, ρ2, if_true, Nat.reduceEqDiff, if_false, h5]
  rw [e8] at w5
  obtain ⟨g', q⟩ := run_trans w1 (run_trans w2 w5) g
  exact ⟨_, g', _, q⟩

/-- The five words that DFQ87G3H writes before its tail. -/
abbrev lastH5 (F : Nat → Nat) (E : Env3) (sg : Nat) (m : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore m 2144 (F 4)) 2176 (F 1)) 2432 sg) 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 32))

/-- The four words that DFQ87G3 writes before its tail. -/
abbrev lastO4 (F : Nat → Nat) (E : Env3) (sg : Nat) (m : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore m 2144 (F 4)) 2176 (F 2)) 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 32))

/-- The last words that the challenge stage leaves for the tail: DFQ87G3H puts the address of its helper at 2176, and keeps
    the position of the signature at 2432. -/
theorem last_words {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (sg y : Nat) (h5 : F 5 = sg) (hsg : sg < 2^64)
    (R : List Nat) (m : Nat → Nat) (r : Nat) (hn : ∀ S, S.pc = 50815 → S.stack = [0] → NoBack (E0 F E) 50815 S) {k g g' : Nat} {b b' : List Nat}
    {MC : Nat → Nat} (h : runN4 (E0 F E) k ((.run ⟨57772, F 2 :: sg :: 32 :: 0 :: [], m, r⟩, g), b) = ((.run ⟨50815, 0 :: [], MC, 2048⟩, g'), b')) :
    r = 2048 ∧ ∃ M1, (∀ b, ∃ b', Run E ⟨58177, F 1 :: sg :: 32 :: y :: R, m, r⟩ b ⟨50906, y :: R, M1, 2048⟩ b') ∧
      (∀ a, a < 2176 ∨ 2208 ≤ a → a < 2432 ∨ 2464 ≤ a → M1 a = MC a) ∧ wordAt M1 2432 = sg ∧ wordAt M1 2176 = F 1 ∧
      ((∀ a, MC a < 256) → ∀ a, M1 a < 256) := by
  have ho := olds_ok F hF E
  obtain ⟨ρ, m0, r0, b0, ⟨e1, e2⟩, w⟩ := walk_run (T := [0]) (Q := fun _ m' r' _ => m' = lastO4 F E sg m ∧ r' = r)
    ho _ _ _ _ _ _ _ _ wQ0_ok (by decide) (bdB_iff (by decide)) F m r b (fun _ _ => rfl) (by play [wQ0, h5]; rfl)
  subst e1
  have w : Run (E0 F E) ⟨57772, F 2 :: sg :: 32 :: 0 :: [], m, r⟩ b ⟨50815, 0 :: [], lastO4 F E sg m, r0⟩ b0 := by
    have w : Run (E0 F E) ⟨57772, F 2 :: F 5 :: 32 :: 0 :: [], m, r⟩ b _ b0 := w
    rw [h5] at w; exact w
  obtain ⟨g2, n, w⟩ := w g
  have key : MC = lastO4 F E sg m ∧ 2048 = r0 := by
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
  have same : ∀ a, a < 2176 ∨ 2208 ≤ a → a < 2432 ∨ 2464 ≤ a → lastH5 F E sg m a = lastO4 F E sg m a := by
    intro a h1 h2
    simp only [mstore]
    rw [if_neg (show ¬(2432 ≤ a ∧ a < 2432 + 32) by omega), if_neg (show ¬(2176 ≤ a ∧ a < 2176 + 32) by omega),
      if_neg (show ¬(2176 ≤ a ∧ a < 2176 + 32) by omega)]
  have w1 : ∀ i, i < 32 → lastH5 F E sg m (2432 + i) = bt i sg := fun i hi => by
    unfold lastH5
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hi]
  have w2 : ∀ i, i < 32 → lastH5 F E sg m (2176 + i) = bt i (F 1) := fun i hi => by
    unfold lastH5
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hi]
  refine ⟨rfl, lastH5 F E sg m, ?_, same, Rec.wordAt_bytes _ _ _ (by omega) w1, Rec.wordAt_bytes _ _ _ (hF 1 (by decide)) w2, ?_⟩
  · intro b
    obtain ⟨ρ, m0, r0, b0, ⟨e1, e2⟩, w⟩ := walk_run (T := y :: R) (Q := fun _ m' r' _ => m' = lastH5 F E sg m ∧ r' = 2048)
      h1 _ _ _ _ _ _ _ _ wQ1_ok (by decide) (bdB_iff (by decide)) F m 2048 b (fun _ _ => rfl) (by play [wQ1, h5])
    subst e1 e2
    refine ⟨b0, ?_⟩
    have w : Run E ⟨58177, F 1 :: F 5 :: 32 :: y :: R, m, 2048⟩ b _ b0 := w
    rw [h5] at w
    exact w
  · intro hb a
    by_cases ha : 2432 ≤ a ∧ a < 2464
    · obtain ⟨i, rfl⟩ : ∃ i, a = 2432 + i := ⟨a - 2432, by omega⟩
      rw [w1 _ (by omega)]
      exact Dec.bt_lt _ _
    · by_cases ha2 : 2176 ≤ a ∧ a < 2208
      · obtain ⟨i, rfl⟩ : ∃ i, a = 2176 + i := ⟨a - 2176, by omega⟩
        rw [w2 _ (by omega)]
        exact Dec.bt_lt _ _
      · rw [same a (by omega) (by omega)]; exact hb a

end MLDSA.KS.H4.V87G3
