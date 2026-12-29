/- SPDX-License-Identifier: MIT
   DFS44G3H from the challenge stage to the return, for a signature that the decode stage accepts and a challenge
   that the sampler draws. The contract returns the success word exactly when the coefficients of z are in range, the
   600 bytes after the signature are the hint, and c̃ is the hash of FIPS 204. -/
import L4e.ShakeM
import H4.D44G3
import H4.H65
import H4.S44G3
import H4.V44G3St
import H4.V44G3NbS
import L16m.Stage4
import L16m.StageSpec
import MLDSA.KS.Host.ShakeLink
set_option autoImplicit false

namespace MLDSA.KS.H4.V44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb blocks keccakF PermEnv PolyAt poly_frame tapeN rm_of_getD SigAt)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt accepted)
open L16d.H (AtTail sm1 MARK)
open L16h (KeyCall)
open L16j (doneMem sample_lt)
open MLDSA.KS.H4.V65G3 (cdB cdB_len cdB_lt cdB_w rm_lst rm_wb wb_inj exits)

set_option maxRecDepth 100000

/-- The frame E with the code of DFS44G3 before its tail, and its own calls. -/
abbrev E0 (F : Nat → Nat) (E : Env3) : Env3 := withCode E (mkCode I0s F) E.toEnv.call

theorem olds_ok (F : Nat → Nat) (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) : I0s.Ok F (E0 F E) :=
  mkCode_ok I0s F (by decide +kernel) (fun e he => by
    have : ∀ e ∈ I0s.im, e.2 < 5 := by decide
    exact hF _ (this e he)) _ rfl fun _ _ => rfl

theorem envD {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (G : Gl) (h0 : G.I0 = I0s) (h2 : G.I1 = I1)
    (hn : 5 ≤ G.nf) : Env2 G F (E0 F E) E :=
  { same := same_withCode E _ _
    i0 := h0 ▸ olds_ok F hF E
    i1 := h2 ▸ h1
    n0 := by rw [h0]; exact hn
    n1 := by rw [h2]; exact hn
    call := fun _ _ _ => rfl }

theorem envN {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) (G : Gl) (h0 : G.I0 = I0s) (h2 : G.I1 = I0s)
    (hn : 5 ≤ G.nf) : Env2 G F (E0 F E) (E0 F E) :=
  { same := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
    i0 := h0 ▸ olds_ok F hF E
    i1 := h2 ▸ olds_ok F hF E
    n0 := by rw [h0]; exact hn
    n1 := by rw [h2]; exact hn
    call := fun _ _ _ => rfl }

def wQ0 : List Ev := [.wr 82 [.c 2144, .c 128], .wr 82 [.c 2176, .v 2], .pu 53 [.v 5], .wr 82 [.c 2208, .v 6]]

theorem wQ0_ok : walk I0s 19049 2000 48996 [.c 11456, .c 128, .v 2, .v 5] 6 [] =
    some (wQ0, 19049, []) := by decide +kernel

def wQ0r : List Ev := [.wr 82 [.c 2144, .c 2048], .wr 82 [.c 2176, .v 2], .pu 53 [.v 5], .wr 82 [.c 2208, .v 6]]

theorem wQ0r_ok : walk I0s 19049 2000 48996 [.c 0, .c 2048, .v 2, .v 5] 6 [] =
    some (wQ0r, 19049, []) := by decide +kernel

def wQ1 : List Ev := [.wr 82 [.c 2144, .c 128], .wr 82 [.c 2176, .v 1], .wr 82 [.c 2368, .v 5], .pu 53 [.v 5], .wr 82 [.c 2208, .v 6]]

theorem wQ1_ok : walk I1 19140 2000 48912 [.v 2, .c 11456, .c 128, .v 5] 6 [] =
    some (wQ1, 19140, []) := by decide +kernel

def wQ1r : List Ev := [.wr 82 [.c 2144, .c 2048], .wr 82 [.c 2176, .v 1], .wr 82 [.c 2368, .v 5], .pu 53 [.v 5], .wr 82 [.c 2208, .v 6]]

theorem wQ1r_ok : walk I1 19140 2000 48912 [.c 0, .c 0, .c 2048, .v 5] 6 [] =
    some (wQ1r, 19140, []) := by decide +kernel

/-- The frame of a call of `verify` of DFS44G3H and what it finds around it. `F 0`: the contract itself, `F 1`: the helper
    of the hinted hash, `F 2`: the sponge of SampleInBall, `F 3`: the hint parser and the forward kernel (both are the
    contract itself). `F 4` is not used.

    A call of `F 2` on MARK and 32 bytes answers 136 bytes of SHAKE256, and its raw mode is the Keccak permutation; the
    helper answers w1 ‖ hint ‖ transcript as `Out65` says. The key contract is that of DFS44G3. -/
structure HEnv44 (E : Env3) (xs : Nat → Nat) (key : Key) (F : Nat → Nat) (cal : List Nat → Env3) : Prop where
  code : I1.Ok F E
  codeEnd : ∀ p, 50949 ≤ p → E.toEnv.code p ≠ 0x3b
  lt : ∀ i, i < 5 → F i < 2^256
  self : SelfH F E cal
  shake : ∀ I, I.length = 32 → E.toEnv.call (F 2) (wordBytes MARK ++ I) = some (shakeM I)
  perm : PermEnv E (F 2) keccakF
  hint : ∀ w H T : List Nat, w.length = 768 → H.length = 600 → 66 ≤ T.length → T.length < 128 → (∀ v ∈ w, v < 256) → (∀ v ∈ H, v < 256) →
    (∀ v ∈ T, v < 256) → ∃ out, E.toEnv.call (F 1) (w ++ H ++ T) = some out ∧ Out65 (shakeP keccakF T 64 ++ w) H out
  keyCall : KeyCall E (E.sload 0) key
  rootSize : xs (E.sload 0) = 53110
  codeBytes : ∀ i, E.extcode (E.sload 0) i < 256
  dirTr : ∀ i, i < 64 → E.extcode (E.sload 0) (53046 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64

/-- The word of c̃ in the answer of the helper. -/
theorem word_ct (E : Env3) (sg : Nat) (out : List Nat) (hl : out.length = 96) (hb : ∀ v ∈ out, v < 256) :
    wordAt (fun x => out.getD x 0) 0 = cdword E.toEnv.cd sg ↔ cdB E sg 32 = out.take 32 := by
  have b1 : ∀ x, (fun x => out.getD x 0) x < 256 := fun x => by
    show out.getD x 0 < 256
    rw [List.getD_eq_getElem?_getD]
    cases h : out[x]? with
    | none => decide
    | some v => exact hb v (List.mem_of_getElem? h)
  have b2 : ∀ a, (fun a => (E.toEnv.cd a).toNat) a < 256 := fun a => (E.toEnv.cd a).toNat_lt
  have e1 : wordBytes (wordAt (fun x => out.getD x 0) 0) = out.take 32 := by
    rw [← rm_wb _ b1]; exact rm_lst _ _ (by omega)
  have k0 := cdB_w E sg 32 0 (by decide)
  rw [Nat.add_zero, List.drop_zero, List.take_of_length_le (by rw [cdB_len]; omega)] at k0
  constructor
  · intro h; rw [← k0, ← h, e1]
  · intro h; exact wb_inj _ _ (Rec.wordAt_lt _ _ b1) (Rec.wordAt_lt _ _ b2) (by rw [e1, k0]; exact h.symm)

/-- The words that DFS44G3H writes before its tail. -/
abbrev lastN (z : Nat) (F : Nat → Nat) (E : Env3) (sg : Nat) (m : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore m 2144 z) 2176 (F 1)) 2368 sg) 2208 (cdword E.toEnv.cd sg)

/-- The words that DFS44G3 writes before its tail. -/
abbrev lastO (z : Nat) (F : Nat → Nat) (E : Env3) (sg : Nat) (m : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore m 2144 z) 2176 (F 2)) 2208 (cdword E.toEnv.cd sg)

theorem lastN_eq (z : Nat) (F : Nat → Nat) (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) (sg : Nat) (hsg : sg < 2^64) (m : Nat → Nat) :
    (∀ a, a < 2176 ∨ 2208 ≤ a → a < 2368 ∨ 2400 ≤ a → lastN z F E sg m a = lastO z F E sg m a) ∧
      wordAt (lastN z F E sg m) 2368 = sg ∧ wordAt (lastN z F E sg m) 2176 = F 1 ∧
      ((∀ a, lastO z F E sg m a < 256) → ∀ a, lastN z F E sg m a < 256) := by
  have same : ∀ a, a < 2176 ∨ 2208 ≤ a → a < 2368 ∨ 2400 ≤ a → lastN z F E sg m a = lastO z F E sg m a := by
    intro a h1 h2
    simp only [mstore]
    rw [if_neg (show ¬(2368 ≤ a ∧ a < 2368 + 32) by omega), if_neg (show ¬(2176 ≤ a ∧ a < 2176 + 32) by omega),
      if_neg (show ¬(2176 ≤ a ∧ a < 2176 + 32) by omega)]
  have w1 : ∀ i, i < 32 → lastN z F E sg m (2368 + i) = bt i sg := fun i hi => by
    unfold lastN
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hi]
  have w2 : ∀ i, i < 32 → lastN z F E sg m (2176 + i) = bt i (F 1) := fun i hi => by
    unfold lastN
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hi]
  refine ⟨same, Rec.wordAt_bytes _ _ _ (by omega) w1, Rec.wordAt_bytes _ _ _ (hF 1 (by decide)) w2, fun hb a => ?_⟩
  by_cases ha : 2368 ≤ a ∧ a < 2400
  · obtain ⟨i, rfl⟩ : ∃ i, a = 2368 + i := ⟨a - 2368, by omega⟩
    rw [w1 _ (by omega)]
    exact Dec.bt_lt _ _
  · by_cases ha2 : 2176 ≤ a ∧ a < 2208
    · obtain ⟨i, rfl⟩ : ∃ i, a = 2176 + i := ⟨a - 2176, by omega⟩
      rw [w2 _ (by omega)]
      exact Dec.bt_lt _ _
    · rw [same a (by omega) (by omega)]; exact hb a

/-- The last words of the challenge stage, in one of its two modes: `z` is the size of the first operand of the tail. -/
theorem last_words {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (sg : Nat) (R : List Nat)
    (m : Nat → Nat) (r z : Nat) {s0 s1 : List Sl} {v0 v1 : List Ev}
    (w0 : walk I0s 19049 2000 48996 s0 6 [] = some (v0, 19049, [])) (w1 : walk I1 19140 2000 48912 s1 6 [] = some (v1, 19140, []))
    (d0 : ∀ a ∈ s0, a.bd 6) (d1 : ∀ a ∈ s1, a.bd 6)
    (p0 : ∀ b, Play (E0 F E) (fun _ m' r' _ => m' = lastO z F E sg m ∧ r' = r) v0 6 F m r b)
    (p1 : ∀ b, Play E (fun _ m' r' _ => m' = lastN z F E sg m ∧ r' = r) v1 6 F m r b)
    {k g g' r' : Nat} {b b' : List Nat} {MC : Nat → Nat}
    (h : runN4 (E0 F E) k ((.run ⟨48996, vals F s0 ++ [], m, r⟩, g), b) = ((.run ⟨19049, [], MC, r'⟩, g'), b')) :
    r = r' ∧ MC = lastO z F E sg m ∧ ∀ b, ∃ b', Run E ⟨48912, vals F s1 ++ R, m, r⟩ b ⟨19140, R, lastN z F E sg m, r'⟩ b' := by
  have hn : ∀ S, S.pc = 19049 → S.stack = [] → NoBack (E0 F E) 19049 S := by
    rintro ⟨pp, ss, mm, rr⟩ p0 a0
    dsimp only at p0 a0
    subst p0 a0
    exact noBack (envN hF E NbS.G rfl rfl (by decide)) NbS.ok NbS.okst rfl
        (fun _ => ⟨F, fun _ _ => rfl, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩)
        (show stopT NbS.G.stops 19049 ≠ none by decide) (by rfl)
  obtain ⟨ρ, m0, r0, b0, ⟨e1, e2⟩, w⟩ := walk_run (T := []) (olds_ok F hF E) _ _ _ _ _ _ _ _ w0 (by decide) d0 F m r b (fun _ _ => rfl) (p0 b)
  subst e1 e2
  have w : Run (E0 F E) ⟨48996, vals F s0 ++ [], m, r0⟩ b ⟨19049, [], lastO z F E sg m, r0⟩ b0 := w
  obtain ⟨g2, n, w⟩ := w g
  have key : MC = lastO z F E sg m ∧ r' = r0 := by
    rcases Nat.lt_trichotomy n k with q | rfl | q
    · obtain ⟨j, rfl⟩ : ∃ j, k = n + j := ⟨k - n, by omega⟩
      rw [runN4_add, w] at h
      exact absurd rfl (hn _ rfl rfl j (by omega) _ _ _ _ _ h)
    · rw [w] at h; cases h; exact ⟨rfl, rfl⟩
    · obtain ⟨j, rfl⟩ : ∃ j, n = k + j := ⟨n - k, by omega⟩
      rw [runN4_add, h] at w
      exact absurd rfl (hn _ rfl rfl j (by omega) _ _ _ _ _ w)
  obtain ⟨rfl, rfl⟩ := key
  refine ⟨rfl, rfl, fun b => ?_⟩
  obtain ⟨ρ, m0, r0, b0, ⟨e1, e2⟩, w⟩ := walk_run (T := R) h1 _ _ _ _ _ _ _ _ w1 (by decide) d1 F m _ b (fun _ _ => rfl) (p1 b)
  subst e1 e2
  exact ⟨b0, w⟩

/-- The challenge stage of DFS44G3, its tail cut off, and what its tail then does on a memory that differs from the one
    of the challenge stage only in the word of the helper (2176) and at 2368. -/
theorem old_run {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} (X : HEnv44 E xs key F cal)
    (sg : Nat) (sig : Bytes) (hs : SigAt E.toEnv.cd sg sig) (hl : sig.length = 2420) (hr : Rows)
    (B : List Nat) (hBw : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (M0 : Nat → Nat) (HM0 : L16m.HMemG E sg B M0) (hct : readMem M0 0xce0 32 = cdB E sg 32)
    (hf1 : 0x3cc0 ≤ wordAt M0 64) (hf2 : wordAt M0 64 < 2^32) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l44 (sgnOf (tapeN shakeM keccakF n (cdB E sg 32))) ((tapeN shakeM keccakF n (cdB E sg 32)).drop 8) = some c)
    (r1 : Nat) (b1 : List Nat) :
    ∃ MC rC bC, Run (E0 F E) ⟨48910, [0x2cc0, F 2, sg], M0, r1⟩ b1 ⟨19049, [], MC, rC⟩ bC ∧ (∀ a, MC a < 256) ∧
      (∀ a, 2240 ≤ a → a < 0xcc0 ∨ (0x3cc0 ≤ a ∧ a < wordAt M0 64) → MC a = M0 a) ∧ wordAt MC 2208 = cdword E.toEnv.cd sg ∧
      ∀ M1, (∀ a, M1 a < 256) → (∀ a, a < 2176 ∨ 2208 ≤ a → a < 2368 ∨ 2400 ≤ a → M1 a = MC a) → wordAt M1 2176 = F 1 →
        ∀ R buf, ∃ a0 a1 a2 a3 st M4, L16m.Mid44 (Eo F E) key sig hr c R M1 rC buf a0 a1 a2 a3 st M4 := by
  have hF := X.lt
  have h0 := olds_ok F hF E
  have hh := eo_ok F hF E
  have C := hostCode h0 (mkCode_lt I0s F) (hF 0 (by decide)) (hF 2 (by decide)) (hF 3 (by decide))
  have PE : PermEnv (E0 F E) (F 2) keccakF := ⟨X.perm.perm, X.perm.lanes, X.perm.cdz⟩
  have KC : KeyCall (Eo F E) ((Eo F E).sload 0) key := ⟨X.keyCall.lt, X.keyCall.call⟩
  have hol := shakeM_length (cdB E sg 32)
  have hob := shakeM_lt (cdB E sg 32)
  have hc0 : (E0 F E).toEnv.call (F 2) (readMem (sm1 M0) 0xcc0 64) = some (shakeM (cdB E sg 32)) := by
    rw [show (64 : Nat) = 32 + 32 from rfl, L16i.rm_mark]
    have e : readMem (sm1 M0) (0xcc0 + 32) 32 = cdB E sg 32 := by
      rw [← hct]
      exact rm_ext _ _ _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega)
    first
      | rw [e]; exact X.shake _ (cdB_len _ _ _)
      | rw [show readMem M0 (0xcc0 + 32) 32 = cdB E sg 32 from hct]; exact X.shake _ (cdB_len _ _ _)
  have e2 : (tapeN shakeM keccakF n (cdB E sg 32)).drop 8 = (shakeM (cdB E sg 32)).drop 8 ++ blocks keccakF n (absorb keccakF (cdB E sg 32)) :=
    List.drop_append_of_le_length (by rw [hol]; decide)
  have e1 : sgnOf (tapeN shakeM keccakF n (cdB E sg 32)) = sgnOf (shakeM (cdB E sg 32)) :=
    Host.sgn8_congr _ _ (fun a ha => Host.getD_append_l _ _ _ _ (by rw [hol]; omega))
  rw [e1, e2] at hc
  -- the memory at the challenge stage, for the tail of DFS44G3H
  have HM1 : ∀ M1 : Nat → Nat, (∀ a, M1 a < 256) → L16m.HMemG (Eo F E) sg B (fun a => if 2368 ≤ a ∧ a < 2400 then M1 a else M0 a) := by
    intro M1 hM1
    refine ⟨fun a => ?_, fun a h1 h2 => ?_, fun i hi => ?_, fun t ht => ?_, ?_⟩
    · split
      · exact hM1 a
      · exact HM0.bytes a
    · rw [if_neg (by omega)]; exact HM0.zero a h1 h2
    · rw [if_neg (by omega)]; exact HM0.z i hi
    · rw [if_neg (by omega)]; exact HM0.hB t ht
    · rw [Rec.wordAt_congr _ M0 0x920 (fun j hj => if_neg (by omega))]; exact HM0.root
  by_cases hR : (accepted 39 217 ((shakeM (cdB E sg 32)).drop 8)).length = 39
  · obtain ⟨M, hAt, RS⟩ := L16d.H.stage_runG (E0 F E) (F 0) (F 2) (F 3) _ _ C sg [] M0 HM0.bytes r1 b1 _ hc0 hol hob hR
    refine ⟨M, 136, _, RS, hAt.bytes, fun a h1 h2 => hAt.frame a (by omega) (by omega) (by omega), hAt.ct0, ?_⟩
    intro M1 hb1 hM1 hh1 R buf
    have hc' : sampleNoble .l44 (sgnOf (shakeM (cdB E sg 32))) ((shakeM (cdB E sg 32)).drop 8) = some c := by
      obtain ⟨c', q1, q2⟩ := L16i.sample_tape_first shakeM (cdB E sg 32) hob hol n hR
      have hT := L16j.tape_parts shakeM (cdB E sg 32) hob hol n
      have hT0 := L16j.tape_parts shakeM (cdB E sg 32) hob hol 0
      have t0 : tapeN shakeM keccakF 0 (cdB E sg 32) = shakeM (cdB E sg 32) := List.append_nil _
      rw [t0, show blocks keccakF 0 (absorb keccakF (cdB E sg 32)) = [] from rfl, List.append_nil] at hT0
      rw [hT.1, hT.2, hc] at q1
      rw [hT0.1, hT0.2] at q2
      rw [q2, q1]
    have hw : ∀ a, a + 32 ≤ 2176 ∨ 2208 ≤ a → a + 32 ≤ 2368 → wordAt M1 a = wordAt M a := fun a h1 h2 =>
      Rec.wordAt_congr _ _ a fun j hj => hM1 _ (by omega) (by omega)
    have hw2 : ∀ a, 2400 ≤ a → wordAt M1 a = wordAt M a := fun a h1 =>
      Rec.wordAt_congr _ _ a fun j hj => hM1 _ (by omega) (by omega)
    refine L16m.tailMid (Eo F E) key (F 1) (tcode hh) (code44 hh) (inv hh) KC sg sig hs hl hr B hBw _ (HM1 M1 hb1) _ hol hob c hc' M1
      ⟨hb1, ?_, (hw _ (by omega) (by omega)).trans hAt.size, hh1, (hw _ (by omega) (by omega)).trans hAt.ct0, ?_⟩ R buf
    · intro a h1 h2 h3
      by_cases h : 2368 ≤ a ∧ a < 2400
      · rw [if_pos h]
      · rw [if_neg h, hM1 a (by omega) (by omega)]; exact hAt.frame a h1 h2 h3
    · obtain ⟨w1, w2, q1, q2, q3, q4, q5, q6, q7, q8, q9, q10⟩ := hAt.draws
      exact ⟨w1, w2, q1, q2, q3, q4, q5, q6, (hw2 _ (by omega)).trans q7, (hw2 _ (by omega)).trans q8, (hw2 _ (by omega)).trans q9, (hw2 _ (by omega)).trans q10⟩
  · obtain ⟨M, RS, hMb, hMf, hM32⟩ := L16j.stage_refillG (E0 F E) (F 0) (F 2) (F 3) _ _ C PE.cdz sg [] M0 HM0.bytes r1 b1
      _ hc0 hol hob hR
    have hfpM : wordAt M 64 = wordAt M0 64 := Rec.wordAt_congr M M0 64 (fun j hj => hMf _ (Or.inl (by omega)) (Or.inl (by omega)))
    have hct32 : readMem M 0xce0 32 = cdB E sg 32 := by
      rw [← hct]
      exact rm_ext _ _ _ _ _ (fun j hj => hMf _ (Or.inr (by omega)) (Or.inl (by omega)))
    have hout : (E0 F E).toEnv.call (F 2) (wordBytes MARK ++ readMem M 0xce0 32) = some (shakeM (cdB E sg 32)) := by
      rw [hct32]; exact X.shake _ (cdB_len _ _ _)
    obtain ⟨M', rds', buf', RR, hb', hP, hfr'⟩ := L16m.rf_runG (E0 F E) (F 0) (F 2) (F 3) _ _ C keccakF (F 2) PE.perm
      PE.lanes PE.cdz sg (wordAt M0 64) [] M 136 _ hMb hfpM hf1 hf2 hM32 _ hout hol hob n c (by rw [hct32]; exact hc)
    have dfr : ∀ a, (a < 0x860 ∨ 0x8c0 ≤ a) → doneMem (E0 F E) M' 0x800 (F 2) sg a = M' a := by
      intro a h
      unfold doneMem
      rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
    have hDb : ∀ a, doneMem (E0 F E) M' 0x800 (F 2) sg a < 256 := by
      unfold doneMem
      exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hb'))
    refine ⟨_, _, _, run_trans RS RR, hDb, ?_, ?_, ?_⟩
    · intro a h1 h2
      rw [dfr a (by omega), hfr' a (by omega) (by omega) (by omega), hMf a (by omega) (by omega)]
    · unfold doneMem
      exact Rec.wordAt_mstore _ _ _ (Rec.wordAt_lt _ _ (fun x => UInt8.toNat_lt _))
    · intro M1 hb1 hM1 hh1 R buf
      refine L16m.tailMidR (Eo F E) key (tcode hh) (code44 hh) (inv hh) KC sg sig hs hl hr B hBw _ (HM1 M1 hb1) c (sample_lt _ _ c hc) M1 hb1
        ?_ ?_ ?_ R rds' buf
      · intro a h1 h2 h3 h4
        by_cases h : 2368 ≤ a ∧ a < 2400
        · rw [if_pos h]
        · rw [if_neg h, hM1 a (by omega) (by omega), dfr a h3, hfr' a h1 (Or.inl h2) (Or.inl (by omega)), hMf a h4 (Or.inl h2)]
      · rw [Rec.wordAt_congr M1 _ 0x860 (fun j hj => hM1 _ (by omega) (by omega))]
        unfold doneMem
        rw [L16d.H.wa_out _ _ _ _ (Or.inl (by decide)), L16d.H.wa_out _ _ _ _ (Or.inl (by decide)), Rec.wordAt_mstore _ _ _ (by decide)]
      · exact poly_frame M' _ 0x34c0 _ hP (fun x h1 h2 => (hM1 x (by omega) (by omega)).trans (dfr x (Or.inr (by omega))))

/-- The two memories of the last hash: the rows of w1 are the same. -/
theorem rows_eq (m : Nat → Nat) : readMem (mrow m) 2496 768 = readMem (L16g.T.mcopyM m 0xc00 0 192) 0x9c0 768 := by
  apply rm_ext
  intro j hj
  by_cases h : j < 576
  · rw [L16g.T.mcopyM_out _ _ _ _ _ (Or.inl (by omega))]
    exact MLDSA.KS.Evm2.writeMem_out _ _ _ _ (Or.inl (by omega))
  · obtain ⟨i, rfl⟩ : ∃ i, j = 576 + i := ⟨j - 576, by omega⟩
    rw [show 0x9c0 + (576 + i) = 0xc00 + i by omega, L16g.T.mcopyM_in _ _ _ _ _ (by omega)]
    show writeMem m 3072 (readMem m 0 192) (3072 + i) = _
    memr

/-- What DFS44G3H does from the challenge stage, for a challenge c that the sampler draws. -/
theorem stage44 {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} (X : HEnv44 E xs key F cal)
    (sg : Nat) (h5 : F 5 = sg) (hsg : sg < 2^64) (sig : Bytes) (hs : SigAt E.toEnv.cd sg sig) (hl : sig.length = 2420) (hr : Rows)
    (B : List Nat) (hBw : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (M2 : Nat → Nat) (HM : L16m.HMemG E sg B M2) (hct : readMem M2 0xce0 32 = cdB E sg 32)
    (T : List Nat) (hT1 : 66 ≤ T.length) (hT2 : T.length < 128) (hTb : ∀ v ∈ T, v < 256) (hT : readMem M2 15616 T.length = T)
    (hfp : 15616 + T.length ≤ wordAt M2 64) (hf2 : wordAt M2 64 < 2^32) (htl : wordAt M2 15584 = T.length)
    {ow bw : Nat} (hok : wordAt M2 2272 = ow) (hbad : wordAt M2 2304 = bw) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l44 (sgnOf (tapeN shakeM keccakF n (cdB E sg 32))) ((tapeN shakeM keccakF n (cdB E sg 32)).drop 8) = some c)
    (w1 : List Nat) (hw1 : w1 = (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat)
    (R : List Nat) (y r1 : Nat) (b1 : List Nat) :
    RunEnd E ⟨48827, 0x2cc0 :: F 2 :: sg :: y :: R, M2, r1⟩ b1
      (.ret (if goodN .l44 (fields .l44 sig) = true ∧ cdB E (sg + 2420) 600 = hint65 (shakeP keccakF T 64 ++ w1) ∧
          cdB E sg 32 = shakeP keccakF (shakeP keccakF T 64 ++ w1) 32
        then wordBytes ow else wordBytes bw)) := by
  have hF := X.lt
  have h1 := X.code
  intro g
  obtain ⟨MC, rC, bC, old, cb, cfr, cct, tail⟩ := old_run X sg sig hs hl hr B hBw M2 HM hct (by omega) hf2 n c hc r1 b1
  obtain ⟨gz, old⟩ := old 0
  have rel : RelC St.G.D St.G.W St.G.nf F [] (y :: R) St.st ⟨48910, [0x2cc0, F 2, sg], M2, r1⟩ b1
      ⟨48827, 0x2cc0 :: F 2 :: sg :: y :: R, M2, r1⟩ b1 := by
    refine ⟨F, fun _ _ => rfl, rfl, rfl, ?_, ?_, fun _ => ⟨rfl, rfl⟩, rfl, nofun⟩
    · subst h5; rfl
    · subst h5; rfl
  obtain ⟨N, hN⟩ := old
  have N0 : 0 < N := pos_of hN (by show 48910 ≠ 19049; decide)
  -- both codes come to the same point just before the words that they leave for the tail
  have cut : ∃ z m, MC = lastO z F E sg m ∧ ∃ g2 b3, Reach4 E ((.run ⟨48827, 0x2cc0 :: F 2 :: sg :: y :: R, M2, r1⟩, g), b1)
        ((.run ⟨19140, y :: R, lastN z F E sg m, rC⟩, g2), b3) := by
    rcases sim_run (envD hF h1 St.G rfl rfl (by decide)) St.ok _ (Or.inr ⟨⟨19049, [], MC, rC⟩, rfl, show stopT St.G.stops 19049 ≠ none by decide⟩)
        N N0 St.st _ _ 0 g b1 b1 St.okst rfl rel (fun _ _ => rfl) hN with
      ⟨⟨⟨o, h | h⟩, -⟩, -⟩ | ⟨c', hc', S0', S1', g0', g1', b0', b1', k, q0, q1, -, q2, q3, -⟩
    · cases h
    · cases h
    · have hex : c'.ex = true := by
        rcases q1 with h | rfl
        · exact h
        · have h : (St.G.Cs.all fun c => !Nat.beq c.p0 19049) = true := by decide +kernel
          have h := List.all_eq_true.mp h c' hc'
          obtain ⟨-, -, p0, -⟩ := q3
          cases q0
          have p0 : 19049 = c'.p0 := p0
          rw [← p0] at h
          exact absurd h (by decide)
      obtain ⟨σ, hF6, p0, p1, a0, a1, a2, a3, -⟩ := q3
      obtain ⟨pp, ss, mm, rr⟩ := S0'
      obtain ⟨pp', ss', mm', rr'⟩ := S1'
      dsimp only at p0 p1 a0 a1 a2 a3
      have s2 := hF6 2 (by decide)
      have s5 := hF6 5 (by decide)
      have mem2 : c' ∈ St.ex := exits St.ex_ok hc' hex
      rcases List.mem_cons.mp mem2 with rfl | mem2
      · obtain ⟨rfl, rfl⟩ := a2 rfl
        have a3 : mm' = mm := a3
        have a0 : ss = [11456, 128, σ 2, σ 5] ++ [] := a0
        have a1 : ss' = [σ 2, 11456, 128, σ 5] ++ (y :: R) := a1
        rw [s2, s5] at a0 a1
        subst p0 p1 a0 a1 a3
        obtain ⟨e1, e2, w⟩ := last_words hF h1 sg (y :: R) mm' rr' 128 wQ0_ok wQ1_ok (bdB_iff (by decide)) (bdB_iff (by decide))
          (fun b => by play [wQ0, h5]; rfl) (fun b => by play [wQ1, h5]) q0
        obtain ⟨b4, w⟩ := w b1'
        obtain ⟨g4, w⟩ := w g1'
        exact ⟨128, mm', e2, g4, b4, reach4_trans q2 (e1 ▸ w)⟩
      · obtain rfl := List.mem_singleton.mp mem2
        obtain ⟨rfl, rfl⟩ := a2 rfl
        have a3 : mm' = mm := a3
        have a0 : ss = [0, 2048, σ 2, σ 5] ++ [] := a0
        have a1 : ss' = [0, 0, 2048, σ 5] ++ (y :: R) := a1
        rw [s5] at a1
        rw [s2, s5] at a0
        subst p0 p1 a0 a1 a3
        obtain ⟨e1, e2, w⟩ := last_words hF h1 sg (y :: R) mm' rr' 2048 wQ0r_ok wQ1r_ok (bdB_iff (by decide)) (bdB_iff (by decide))
          (fun b => by play [wQ0r, h5]; rfl) (fun b => by play [wQ1r, h5]) q0
        obtain ⟨b4, w⟩ := w b1'
        obtain ⟨g4, w⟩ := w g1'
        exact ⟨2048, mm', e2, g4, b4, reach4_trans q2 (e1 ▸ w)⟩
  obtain ⟨z, m, eC, g2, b3, q1⟩ := cut
  obtain ⟨same, a5, aH, a6⟩ := lastN_eq z F hF E sg hsg m
  rw [← eC] at same a6
  have M1lt := a6 cb
  generalize lastN z F E sg m = M1 at *
  have aw : ∀ a, a + 32 ≤ 2176 ∨ 2208 ≤ a → a + 32 ≤ 2368 ∨ 2400 ≤ a → wordAt M1 a = wordAt MC a := fun a h h' =>
    Rec.wordAt_congr _ _ a fun j hj => same _ (by omega) (by omega)
  have frw : ∀ a, 2240 ≤ a → a + 32 ≤ 0xcc0 ∨ (0x3cc0 ≤ a ∧ a + 32 ≤ wordAt M2 64) → wordAt MC a = wordAt M2 a := fun a h h' =>
    Rec.wordAt_congr _ _ a fun j hj => cfr _ (by omega) (by omega)
  obtain ⟨a0, a1, a2, a3, st, M4, W⟩ := tail M1 M1lt same aH [] b3
  have rA := W.run
  rw [show a3 :: a2 :: a1 :: a0 :: (st ++ []) = (a3 :: a2 :: a1 :: a0 :: st) ++ [] from rfl] at rA
  obtain ⟨shp, sA⟩ := simA hF h1 (R1 := y :: R) rA
  obtain ⟨g4, sA⟩ := sA g2
  have q2 := reach4_trans q1 sA
  have m4 : ∀ a, 213 ≤ a → a + 32 ≤ 3264 → wordAt M4 a = wordAt M1 a := fun a h h' =>
    Rec.wordAt_congr _ _ a fun j hj => W.frame _ (by omega) (by omega)
  by_cases hg : goodN .l44 (fields .l44 sig) = true
  case neg =>
    rw [if_neg (fun h => hg h.1)]
    obtain ⟨g5, b5, e⟩ := guardR h1 a0 a1 a2 a3 (st ++ y :: R) M4 rC b3 (fun h => hg (W.good.mp h)) g4
    rw [m4 _ (by omega) (by omega), aw _ (by omega) (by omega), frw _ (by omega) (by omega), hbad] at e
    exact ⟨g5, b5, reach4_trans q2 e⟩
  obtain ⟨st', MF, rds', buf', hl', rB, fb, ff, fT, rows⟩ := W.next hg
  rw [show a3 :: a2 :: a1 :: a0 :: (st ++ []) = (a3 :: a2 :: a1 :: a0 :: st) ++ [] from rfl] at rB
  obtain ⟨g5, r5, b5, sB⟩ := simB hF h1 (R1 := y :: R) hl' shp rB g4
  replace q2 := reach4_trans q2 sB
  have fw : ∀ a, 2080 ≤ a → a + 32 ≤ 2496 → wordAt MF a = wordAt M1 a := fun a h h' =>
    Rec.wordAt_congr _ _ a fun j hj => ff _ (by omega) (by omega)
  have f1 : ∀ a, 0x3cc0 ≤ a → a < wordAt M2 64 → MF a = M2 a := fun a h h' =>
    (fT a (by omega)).trans ((same a (by omega) (by omega)).trans (cfr a (by omega) (Or.inr ⟨h, h'⟩)))
  have rT : readMem MF 15616 T.length = T :=
    (rm_ext _ _ _ _ _ fun j hj => f1 _ (by omega) (by omega)).trans hT
  have rl : w1.length = 768 := by
    rw [hw1, ← rows]; simp [readMem]
  have hwb : ∀ v ∈ w1, v < 256 := by
    intro v hv
    rw [hw1] at hv
    obtain ⟨u, -, rfl⟩ := List.mem_map.mp hv
    exact u.toNat_lt
  obtain ⟨out, call, OUT⟩ := X.hint w1 (cdB E (sg + 2420) 600) T rl (cdB_len _ _ _) hT1 hT2 hwb (cdB_lt _ _ _) hTb
  obtain ⟨g6, b6, q4⟩ := lastH h1 (st' ++ y :: R) MF r5 b5 sg T.length ((fw _ (by omega) (by omega)).trans a5) (by omega)
    ((Rec.wordAt_congr MF M2 15584 (fun j hj => f1 _ (by omega) (by omega))).trans htl) (by omega)
    out OUT.len (by
      rw [fw _ (by omega) (by omega), aH, rows_eq, rows, ← hw1, rT]; exact call) g5
  refine ⟨g6, b6, reach4_trans q2 ?_⟩
  rw [fw 2208 (by omega) (by omega), aw 2208 (by omega) (by omega), cct, fw 2272 (by omega) (by omega), aw 2272 (by omega) (by omega),
    frw 2272 (by omega) (by omega), hok, fw 2304 (by omega) (by omega), aw 2304 (by omega) (by omega), frw 2304 (by omega) (by omega), hbad] at q4
  have tk : cdB E (sg + 2420) 600 = hint65 (shakeP keccakF T 64 ++ w1) →
      out.take 32 = shakeP keccakF (shakeP keccakF T 64 ++ w1) 32 := by
    intro hh
    have l : (shakeP keccakF (shakeP keccakF T 64 ++ w1) 32).length = 32 := Host.squeeze_length _ _
    apply List.ext_getElem?
    intro i
    by_cases hi : i < 32
    · have := OUT.digest hh i (by omega)
      have e48 : (shakeP keccakF (shakeP keccakF T 64 ++ w1) 48).getD i 0 = (shakeP keccakF (shakeP keccakF T 64 ++ w1) 32).getD i 0 := by
        rw [show shakeP keccakF (shakeP keccakF T 64 ++ w1) 32 = _ from (Host.squeeze_take _ 32 48 (by decide)).symm, Host.getD_take' _ _ _ _ hi]
        rfl
      rw [e48] at this
      rw [List.getElem?_take_of_lt hi]
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by rw [OUT.len]; omega),
        List.getElem?_eq_getElem (by omega)] at this
      rw [List.getElem?_eq_getElem (by rw [OUT.len]; omega), List.getElem?_eq_getElem (by omega)]
      exact congrArg some this
    · rw [List.getElem?_eq_none (by rw [List.length_take]; omega), List.getElem?_eq_none (by omega)]
  have e : (wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = cdword E.toEnv.cd sg) ↔
      (goodN .l44 (fields .l44 sig) = true ∧ cdB E (sg + 2420) 600 = hint65 (shakeP keccakF T 64 ++ w1) ∧
          cdB E sg 32 = shakeP keccakF (shakeP keccakF T 64 ++ w1) 32) := by
    rw [OUT.differ]
    constructor
    · rintro ⟨a, b⟩
      exact ⟨hg, a, ((word_ct E sg out OUT.len OUT.lt).mp b).trans (tk a)⟩
    · rintro ⟨-, a, b⟩
      exact ⟨a, (word_ct E sg out OUT.len OUT.lt).mpr (b.trans (tk a).symm)⟩
  simp only [e] at q4
  exact q4

end MLDSA.KS.H4.V44G3
