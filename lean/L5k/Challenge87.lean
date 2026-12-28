/- SPDX-License-Identifier: MIT
   The challenge stage of DFQ87X2 with the forward kernel as callee, and the stage followed by the tail.
   Port of L5f/Challenge44.lean to ML-DSA-87 (tau = 60, first index 196, c̃ of 64 bytes).

   noble_fold87 / draw87_sample: the record that carries the accepted bytes and the sign bits of a tape
   gives the challenge `sampleNoble .l87` of the base model.
   stage_challenge87: when `sampleNoble .l87` draws c from the output of the helper on c̃, the stage
   reaches the tail with a forward block of c at 18016.
   stage_tail87: from 22310 to RETURN, with `L5d.dfq87x2_tail` (the eight blocks in two groups of four:
   z0..z3 at 3680, z4..z6 and c at 11872). -/
import L5k.StageRun87
import L5d.Tail87
import L5.TSpec
import MLDSA.KS.Rec.Challenge

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.Ball
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.L5g (foldN87 drawC87 draw87_noble)

theorem foldN87_congr (js js' ss ss' : Nat → Nat) (n : Nat) : ∀ (a : Nat) (p : Signed),
    (∀ i, a ≤ i → i < a + n → js i = js' i ∧ ss i = ss' i) → foldN87 js ss a n p = foldN87 js' ss' a n p := by
  induction n with
  | zero => intro a p _; rfl
  | succ n ih =>
    intro a p h
    obtain ⟨h1, h2⟩ := h a (Nat.le_refl _) (by omega)
    show foldN87 js ss (a + 1) n (insertN (196 + a) (js a) (ss a) p) =
      foldN87 js' ss' (a + 1) n (insertN (196 + a) (js' a) (ss' a) p)
    rw [h1, h2]
    exact ih (a + 1) _ (fun i hi1 hi2 => h i (by omega) (by omega))

theorem noble_fold87 : ∀ (xs : List Nat) (n a s : Nat) (p : Signed) (r : Result Signed),
    noble n (196 + a) s p xs = some r →
    r.2.1 = foldN87 (fun i => (accepted n (196 + a) xs).getD (i - a) 0) (fun i => s / 2 ^ (i - a) % 2) a n p := by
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
      by_cases hx : x ≤ 196 + a
      · rw [if_pos hx] at h
        have e := ih n (a + 1) (s / 2) (insertN (196 + a) x s p) r h
        rw [e]
        show _ = foldN87 _ _ (a + 1) n (insertN (196 + a)
          ((accepted (n + 1) (196 + a) (x :: xs)).getD (a - a) 0) (s / 2 ^ (a - a) % 2) p)
        have a0 : (accepted (n + 1) (196 + a) (x :: xs)).getD (a - a) 0 = x := by
          simp only [accepted, if_pos hx, Nat.sub_self]; rfl
        rw [a0, Nat.sub_self, Nat.pow_zero, Nat.div_one, Dec.insertN_mod]
        apply foldN87_congr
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
    the scalar reference of ML-DSA-87. -/
theorem draw87_sample (signs : Nat) (tape : List Nat) (c : Nat → Nat)
    (h : sampleNoble .l87 signs tape = some c) (k : Nat) :
    drawC87 (fun i => (accepted 60 196 (tape.map (· % 256))).getD i 0) (fun i => signs / 2 ^ i % 2) k = c k := by
  unfold sampleNoble runN at h
  cases hn : noble Level.l87.tau (256 - Level.l87.tau) signs zero (tape.map (· % 256)) with
  | none => rw [hn] at h; simp at h
  | some r =>
    rw [hn] at h
    simp only [Option.map_some, Option.some.injEq] at h
    subst h
    have e := noble_fold87 (tape.map (· % 256)) 60 0 signs zero r hn
    rw [draw87_noble, e]
    rfl

end MLDSA.KS.H87

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.Rec (sgnOf noble_len map_mod rm_lt wordAt_congr bt_wordAt)
open MLDSA.KS.L5g (drawC87)

/-- The challenge stage of DFQ87X2, the kernel being the code of the contract itself. -/
theorem stage_challenge87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hsg : sg + 32 < 2^256)
    (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem mem 18048 64) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (c : Nat → Nat) (hc : sampleNoble .l87 (sgnOf out) (out.drop 8) = some c)
    (callee : List Nat → Env3) (SC : SelfCall87 E fw callee) (m : Nat) :
    ∃ M m' bb, Reach4 E ((.run ⟨22310, 0x4660 :: fw :: sg :: helper :: 0xfdb52ce7 :: y :: S, mem, rds⟩, m), buf)
        ((.run ⟨15507, 0xfdb52ce7 :: y :: S, M, 2048⟩, m'), bb) ∧
      (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
      wordAt M 2208 = cdword E.toEnv.cd sg ∧ wordAt M 2240 = cdword E.toEnv.cd (sg + 32) ∧
      BlockOK c (readMem M 18016 2048) ∧
      ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < 18016 ∨ 20192 ≤ a) → M a = mem a := by
  have hd : ∀ v ∈ out.drop 8, v < 256 := fun v hv => hbytes v (List.mem_of_mem_drop hv)
  have hm := map_mod (out.drop 8) hd
  have hno : (accepted 60 196 (out.drop 8)).length = 60 := by
    unfold sampleNoble Ball.runN at hc
    rw [hm] at hc
    cases hn : Ball.noble Level.l87.tau (256 - Level.l87.tau) (sgnOf out) Ball.zero (out.drop 8) with
    | none => rw [hn] at hc; simp at hc
    | some r => exact noble_len _ _ _ _ _ r hn
  obtain ⟨K, ⟨hKl, _, hsel, hrec⟩, hrest⟩ := stage_run87 E impl helper hash fw T C sg y S mem rds buf hsg hmem out
    hcall hlen hbytes hno m
  have KC := SC.code K
  obtain ⟨B, m', hB, hok⟩ := L5g.dfq87x2_draw (callee K) KC.disp KC.kern KC.dj (by rw [SC.cd]; exact hsel)
    (by rw [SC.size]; exact hKl)
    (fun i => (accepted 60 196 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2)
    (fun i hi => by rw [SC.cd]; exact hrec i hi) (fun _ => 0) 0 (fun _ _ _ => rfl)
  obtain ⟨hcB, hbB⟩ := SC.ret K B m' hB
  obtain ⟨M, m'', RR, hMb, w1, w2, w3, w4, hblock, hframe⟩ := hrest B hcB hok.1 hbB
  have eB : readMem M 18016 2048 = B := by
    apply List.ext_getElem?
    intro j
    by_cases hj : j < 2048
    · have a := rm_getD M 18016 2048 j hj
      rw [hblock j hj, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD] at a
      have l1 : j < (readMem M 18016 2048).length := by rw [rm_length]; exact hj
      have l2 : j < B.length := by rw [hok.1]; exact hj
      rw [List.getElem?_eq_getElem l1, List.getElem?_eq_getElem l2] at a ⊢
      exact congrArg some a
    · rw [List.getElem?_eq_none (by rw [rm_length]; omega), List.getElem?_eq_none (by rw [hok.1]; omega)]
  have eC : drawC87 (fun i => (accepted 60 196 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2) = c := by
    funext k
    have := draw87_sample (sgnOf out) (out.drop 8) c hc k
    rw [hm] at this
    exact this
  refine ⟨M, m'', B, RR, hMb, w1, w2, w3, w4, ?_, hframe⟩
  rw [eB, ← eC]
  exact hok

/-- The polynomials of the two groups of forward blocks: z0..z3, then z4, z5, z6 and the challenge. -/
def uOf87 (z : Nat → Poly) (c : Poly) : Nat → Nat → Poly := fun g j => if 4 * g + j < 7 then z (4 * g + j) else c

/-- From the challenge stage to RETURN: the stage, then the tail of DFQ87X2 (`L5d.dfq87x2_tail`).

    At 22310 the memory holds what the earlier stages of the host left: c̃ at 18048, the forward blocks
    of the seven polynomials of the response at 3680, the eight mask words of the hints at 3424, µ at
    2592, the addresses of the six key contracts at 2336 and the two return words at 2272 and 2304.
    The verifier returns the first return word exactly when the 64 bytes of c̃ in the calldata are the
    first 64 bytes of the helper output on µ followed by Noble's w1 encoding, computed for the response,
    the hint rows and the challenge that `sampleNoble .l87` draws from the helper output on c̃. -/
theorem stage_tail87 (key : Key) (z : Nat → Poly) (h : Rows) (H : List Nat → List Nat)
    (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (hg : CodeAt E.toEnv.code 15507 L5d.glueB87) (hi : CodeAt E.toEnv.code 16187 (L5d.invCode87 L5d.ZS87))
    (hjd : ∀ t ∈ L5d.jd87, E.toEnv.jd t = true)
    (sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hsg : sg + 64 < 2^256)
    (hmem : ∀ a, mem a < 256)
    (hH : ∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) (c : Nat → Nat)
    (hc : sampleNoble .l87 (sgnOf (H (readMem mem 18048 64))) ((H (readMem mem 18048 64)).drop 8) = some c)
    (callee : List Nat → Env3) (SC : SelfCall87 E fw callee)
    (hz : ∀ j, j < 7 → BlockOK (z j) (readMem mem (3680 + 2048 * j) 2048))
    (hmask : ∀ r, r < 8 → ∀ k, k < 256 → (wordAt mem (3424 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hTm : ∀ I, I.length = 8192 → E.toEnv.call T I = runCode QT87.termImage I) (dir : Nat → List UInt8)
    (hS : ∀ cc, cc < 6 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * cc)) I =
      runCode (S87.slabCode key (L5d.firstC cc) (L5d.nqC cc) 384 ++ dir cc) I) :
    let u := uOf87 z c
    let w1 := (List.range 8).flatMap fun r => (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat
    let out := H (readMem mem 2592 64 ++ w1)
    RunEnd E ⟨22310, 0x4660 :: fw :: sg :: helper :: 0xfdb52ce7 :: y :: S, mem, rds⟩ buf
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sg 32 = out.take 32 ∧
          readMem (fun a => (E.toEnv.cd a).toNat) (sg + 32) 32 = (out.drop 32).take 32
        then readMem mem 2272 32 else readMem mem 2304 32)) := by
  intro u w1 out m
  obtain ⟨M, m1, bb, RR, hMb, e44, e76, e08, e40, hblk, hfr⟩ := stage_challenge87 E impl helper hash fw T C sg y S
    mem rds buf (by omega) hmem (H (readMem mem 18048 64)) (hH _ (by rw [rm_length]; decide)) (hHl _) (hHb _)
    c hc callee SC m
  have keep : ∀ a n, 2272 ≤ a → a + n ≤ 18016 → readMem M a n = readMem mem a n := fun a n h1 h2 =>
    rm_ext M mem a a n (fun j hj => hfr (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have keepw : ∀ a, 2272 ≤ a → a + 32 ≤ 18016 → wordAt M a = wordAt mem a := fun a h1 h2 =>
    wordAt_congr M mem a (fun j hj => hfr (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have cw : ∀ o w, wordAt M o = cdword E.toEnv.cd w → o + 32 ≤ 2272 → 
      readMem M o 32 = readMem (fun x => (E.toEnv.cd x).toNat) w 32 := by
    intro o w e _
    apply rm_ext
    intro j hj
    rw [← bt_wordAt M o j hMb hj, e, Dec.cdword_bt _ _ _ hj]
  have hF : ∀ g, g < 2 → L5.ForwardOutN 4 (cdOfL (readMem M (3680 + 8192 * g) 8192)) (u g) := by
    intro g hg2
    have := L5.forwardOutN_of_blocks 4 M hMb (3680 + 8192 * g) (u g) (fun j hj => by
      show BlockOK (uOf87 z c g j) _
      unfold uOf87
      by_cases hlt : 4 * g + j < 7
      · rw [if_pos hlt, show 3680 + 8192 * g + 2048 * j = 3680 + 2048 * (4 * g + j) by omega,
          keep _ _ (by omega) (by omega)]
        exact hz _ hlt
      · rw [if_neg hlt, show 3680 + 8192 * g + 2048 * j = 18016 by omega]
        exact hblk)
    exact this
  have tl := L5d.dfq87x2_tail key u h H E hg hi hjd M hMb (0xfdb52ce7 :: y :: S) 2048 m1 hF
    (by rw [e44]; exact hTm) dir
    (fun cc hcc I => by rw [keepw _ (by omega) (by omega)]; exact hS cc hcc I)
    (fun r hr k hk => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr k hk)
    (by rw [e76]; exact fun I hI => hH I (by rw [hI]; decide)) hHl hHb
  rw [keep 2592 64 (by omega) (by omega), keep 2272 32 (by omega) (by omega), keep 2304 32 (by omega) (by omega),
    cw 2208 sg e08 (by omega), cw 2240 (sg + 32) e40 (by omega)] at tl
  obtain ⟨m2, R2⟩ := tl
  obtain ⟨bb2, R2'⟩ := reach4_of_reach3 E _ _ bb R2 (by intro e; split at e <;> cases e)
  exact ⟨m2, bb2, reach4_trans RR R2'⟩

end MLDSA.KS.H87
