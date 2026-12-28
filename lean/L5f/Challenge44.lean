/- SPDX-License-Identifier: MIT
   The challenge stage of DFQ44X2 with the forward kernel as callee, and the stage followed by the tail.
   Port of MLDSA/KS/Rec/Challenge.lean and MLDSA/KS/Dec/Sample.lean to ML-DSA-44 (tau = 39, first
   index 217).

   noble_fold44 / draw44_sample: the record that carries the accepted bytes and the sign bits of a tape
   gives the challenge `sampleNoble .l44` of the base model.
   stage_challenge44: when `sampleNoble .l44` draws c from the output of the helper on c̃, the stage
   reaches the tail with a forward block of c at 11520.
   stage_tail44: from 22040 to RETURN, with `L5c.dfq44x2_tail_blocks`. -/
import L5f.Stage44
import L5f.H44Decode
import L5c.Tail44
import MLDSA.KS.Rec.Challenge

set_option autoImplicit false

namespace MLDSA.KS.R44
open MLDSA MLDSA.Ball
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.L5e (foldN44 drawC44 draw44_noble)

theorem foldN44_congr (js js' ss ss' : Nat → Nat) (n : Nat) : ∀ (a : Nat) (p : Signed),
    (∀ i, a ≤ i → i < a + n → js i = js' i ∧ ss i = ss' i) → foldN44 js ss a n p = foldN44 js' ss' a n p := by
  induction n with
  | zero => intro a p _; rfl
  | succ n ih =>
    intro a p h
    obtain ⟨h1, h2⟩ := h a (Nat.le_refl _) (by omega)
    show foldN44 js ss (a + 1) n (insertN (217 + a) (js a) (ss a) p) =
      foldN44 js' ss' (a + 1) n (insertN (217 + a) (js' a) (ss' a) p)
    rw [h1, h2]
    exact ih (a + 1) _ (fun i hi1 hi2 => h i (by omega) (by omega))

theorem noble_fold44 : ∀ (xs : List Nat) (n a s : Nat) (p : Signed) (r : Result Signed),
    noble n (217 + a) s p xs = some r →
    r.2.1 = foldN44 (fun i => (accepted n (217 + a) xs).getD (i - a) 0) (fun i => s / 2 ^ (i - a) % 2) a n p := by
  intro xs
  induction xs with
  | nil =>
    intro n a s p r h
    cases n with
    | zero => simp only [noble, Option.some.injEq] at h; subst h; rfl
    | succ n => simp [noble] at h
  | cons x xs ih =>
    intro n a s p r h
    cases n with
    | zero => simp only [noble, Option.some.injEq] at h; subst h; rfl
    | succ n =>
      simp only [noble] at h
      by_cases hx : x ≤ 217 + a
      · rw [if_pos hx] at h
        have e := ih n (a + 1) (s / 2) (insertN (217 + a) x s p) r h
        rw [e]
        show _ = foldN44 _ _ (a + 1) n (insertN (217 + a)
          ((accepted (n + 1) (217 + a) (x :: xs)).getD (a - a) 0) (s / 2 ^ (a - a) % 2) p)
        have a0 : (accepted (n + 1) (217 + a) (x :: xs)).getD (a - a) 0 = x := by
          simp only [accepted, if_pos hx, Nat.sub_self]; rfl
        rw [a0, Nat.sub_self, Nat.pow_zero, Nat.div_one, Dec.insertN_mod]
        apply foldN44_congr
        intro i hi1 hi2
        constructor
        · simp only [accepted, if_pos hx]
          rw [show i - a = i - (a + 1) + 1 by omega]
          rfl
        · rw [show i - a = i - (a + 1) + 1 by omega, Nat.pow_succ, Nat.mul_comm, Nat.div_div_eq_div_mul]
      · rw [if_neg hx] at h
        have e := ih (n + 1) a s p r h
        rw [e]
        simp only [accepted, if_neg hx]

/-- The record that carries the accepted bytes and the sign bits of a tape gives the challenge of
    the scalar reference of ML-DSA-44. -/
theorem draw44_sample (signs : Nat) (tape : List Nat) (c : Nat → Nat)
    (h : sampleNoble .l44 signs tape = some c) (k : Nat) :
    drawC44 (fun i => (accepted 39 217 (tape.map (· % 256))).getD i 0) (fun i => signs / 2 ^ i % 2) k = c k := by
  unfold sampleNoble runN at h
  cases hn : noble Level.l44.tau (256 - Level.l44.tau) signs zero (tape.map (· % 256)) with
  | none => rw [hn] at h; simp at h
  | some r =>
    rw [hn] at h
    simp only [Option.map_some, Option.some.injEq] at h
    subst h
    have e := noble_fold44 (tape.map (· % 256)) 39 0 signs zero r hn
    rw [draw44_noble, e]
    rfl

end MLDSA.KS.R44

namespace MLDSA.KS.R44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.Rec (sgnOf noble_len map_mod rm_lt wordAt_congr bt_wordAt)
open MLDSA.KS.H44 (SelfCall44)
open MLDSA.KS.L5e (drawC44)

/-- The challenge stage of DFQ44X2, the kernel being the code of the contract itself. -/
theorem stage_challenge44 (E : Env3) (T : Nat) (hT : T < 2^256) (C : RecCode44 E T) (slot fw helper sigoff : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h1 : 2240 ≤ slot) (h2 : slot < 2^64)
    (hh : helper < 2^256) (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem mem (slot + 32) 32) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (c : Nat → Nat) (hc : sampleNoble .l44 (sgnOf out) (out.drop 8) = some c)
    (callee : List Nat → Env3) (SC : SelfCall44 E fw callee) :
    ∃ M m', Reach3 E (.run ⟨22040, slot :: fw :: helper :: sigoff :: R, mem, rds⟩, m)
        (.run ⟨13267, R, M, 2048⟩, m') ∧
      (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
      wordAt M 2208 = cdword E.toEnv.cd sigoff ∧
      BlockOK c (readMem M slot 2048) ∧
      ∀ a, (a < 2144 ∨ 2240 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) → M a = mem a := by
  have hd : ∀ v ∈ out.drop 8, v < 256 := fun v hv => hbytes v (List.mem_of_mem_drop hv)
  have hm := map_mod (out.drop 8) hd
  have hno : (accepted 39 217 (out.drop 8)).length = 39 := by
    unfold sampleNoble Ball.runN at hc
    rw [hm] at hc
    cases hn : Ball.noble Level.l44.tau (256 - Level.l44.tau) (sgnOf out) Ball.zero (out.drop 8) with
    | none => rw [hn] at hc; simp at hc
    | some r => exact noble_len _ _ _ _ _ r hn
  obtain ⟨K, ⟨hKl, _, hsel, hrec⟩, hrest⟩ := stage_run44 E T hT C slot fw helper sigoff R mem rds m h1 h2 hh hmem out
    hcall hlen hbytes hno
  have KC := SC.code K
  obtain ⟨B, m', hB, hok⟩ := L5e.dfq44x2_draw (callee K) KC.disp KC.kern KC.dj (by rw [SC.cd]; exact hsel)
    (by rw [SC.size]; exact hKl)
    (fun i => (accepted 39 217 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2)
    (fun i hi => by rw [SC.cd]; exact hrec i hi) (fun _ => 0) 0 (fun _ _ _ => rfl)
  obtain ⟨hcB, hbB⟩ := SC.ret K B m' hB
  obtain ⟨M, m'', RR, hMb, w1, w2, w3, hblock, hframe⟩ := hrest B hcB hok.1 hbB
  have eB : readMem M slot 2048 = B := by
    apply List.ext_getElem?
    intro j
    by_cases hj : j < 2048
    · have a := rm_getD M slot 2048 j hj
      rw [hblock j hj, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD] at a
      have l1 : j < (readMem M slot 2048).length := by rw [rm_length]; exact hj
      have l2 : j < B.length := by rw [hok.1]; exact hj
      rw [List.getElem?_eq_getElem l1, List.getElem?_eq_getElem l2] at a ⊢
      exact congrArg some a
    · rw [List.getElem?_eq_none (by rw [rm_length]; omega), List.getElem?_eq_none (by rw [hok.1]; omega)]
  have eC : drawC44 (fun i => (accepted 39 217 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2) = c := by
    funext k
    have := draw44_sample (sgnOf out) (out.drop 8) c hc k
    rw [hm] at this
    exact this
  refine ⟨M, m'', RR, hMb, w1, w2, w3, ?_, hframe⟩
  rw [eB, ← eC]
  exact hok

/-- From the challenge stage to RETURN: the stage, then the tail of DFQ44X2 (`L5c.dfq44x2_tail_blocks`).

    At 22040 the memory holds what the earlier stages of the host left: c̃ at 11552 with its length word
    at 11520, the forward blocks of the four polynomials of the response at 3328, the four mask words of
    the hints at 3200, µ at 2496, the addresses of the three key contracts at 2336 and the two return words
    at 2272 and 2304. The verifier returns the first return word exactly when the 32 bytes of c̃ in the
    calldata are the first 32 bytes of the helper output on µ followed by Noble's w1 encoding, computed
    for the response, the hint rows and the challenge that `sampleNoble .l44` draws from the helper output
    on c̃. -/
theorem stage_tail44 (key : Key) (z : Nat → Poly) (h : Rows) (H : List Nat → List Nat) (E : Env3) (T : Nat)
    (hT : T < 2^256) (C : RecCode44 E T) (hg : CodeAt E.toEnv.code 13267 L5b.glueB44)
    (hi : CodeAt E.toEnv.code 13636 (L5b.invCode44 3328))
    (hjd : ∀ t ∈ ([13399, 13452, 13505, 13558, 13612, 13636] : List Nat), E.toEnv.jd t = true)
    (fw helper sigoff : Nat) (R : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (hh : helper < 2^256) (hmem : ∀ a, mem a < 256)
    (hH : ∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) (c : Nat → Nat)
    (hc : sampleNoble .l44 (sgnOf (H (readMem mem 11552 32))) ((H (readMem mem 11552 32)).drop 8) = some c)
    (callee : List Nat → Env3) (SC : SelfCall44 E fw callee)
    (hz : ∀ j, j < 4 → BlockOK (z j) (readMem mem (3328 + 2048 * j) 2048))
    (hmask : ∀ r, r < 4 → ∀ k, k < 256 → (wordAt mem (3200 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hTm : ∀ I, I.length = 10240 → E.toEnv.call T I = runCode QT44.termImage I) (dir : Nat → List UInt8)
    (hS : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * cc)) I =
      runCode (S44.slabCode key (L5c.first44 cc) (L5c.nq44 cc) (L5c.st44 cc) ++ dir cc) I) :
    let u : Nat → Poly := fun j => if j < 4 then z j else c
    let w1 := (List.range 4).flatMap fun r => (nobleRow .l44 key (L5b.zOf44 u) (L5b.cOf44 u) h r).map UInt8.toNat
    let out := H (readMem mem 2496 64 ++ w1)
    ∃ m', Reach3 E (.run ⟨22040, 11520 :: fw :: helper :: sigoff :: R, mem, rds⟩, m)
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sigoff 32 = out.take 32
          then readMem mem 2272 32 else readMem mem 2304 32), m') := by
  intro u w1 out
  obtain ⟨M, m1, RR, hMb, e44, e76, e08, hblk, hfr⟩ := stage_challenge44 E T hT C 11520 fw helper sigoff R mem rds m
    (by omega) (by omega) hh hmem (H (readMem mem 11552 32)) (hH _ (by rw [rm_length]; decide)) (hHl _) (hHb _)
    c hc callee SC
  have keep : ∀ a n, 2240 ≤ a → a + n ≤ 11520 → readMem M a n = readMem mem a n := fun a n h1 h2 =>
    rm_ext M mem a a n (fun j hj => hfr (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have keepw : ∀ a, 2240 ≤ a → a + 32 ≤ 11520 → wordAt M a = wordAt mem a := fun a h1 h2 =>
    wordAt_congr M mem a (fun j hj => hfr (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have cw : readMem M 2208 32 = readMem (fun x => (E.toEnv.cd x).toNat) sigoff 32 := by
    apply rm_ext
    intro j hj
    rw [← bt_wordAt M 2208 j hMb hj, e08, Dec.cdword_bt _ _ _ hj]
  have tl := L5c.dfq44x2_tail_blocks key z c h H E.toEnv hg hi hjd M hMb R 2048
    (fun j hj => by rw [keep _ _ (by omega) (by omega)]; exact hz j hj) hblk
    (by rw [e44]; exact hTm) dir
    (fun cc hcc I => by rw [keepw _ (by omega) (by omega)]; exact hS cc hcc I)
    (fun r hr k hk => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr k hk)
    (by rw [e76]; exact fun I hI => hH I (by rw [hI]; decide)) hHl hHb
  rw [keep 2496 64 (by omega) (by omega), keep 2272 32 (by omega) (by omega), keep 2304 32 (by omega) (by omega),
    cw] at tl
  obtain ⟨m2, R2⟩ := reach3_of_reach E ⟨13267, R, M, 2048⟩ m1 _ tl (by intro e; split at e <;> cases e)
  exact ⟨m2, reach3_trans RR R2⟩

end MLDSA.KS.R44
