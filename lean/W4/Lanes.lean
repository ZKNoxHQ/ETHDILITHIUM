/- SPDX-License-Identifier: MIT
   W4: one step of the 4-way path after the permutation, the loop over the lanes (13291): every record whose count
   allows the step takes its lane, and `more` says that a lane still has fields to find and blocks to take. -/
import W4.LaneRun
import L6c.DTurn
import X4.Call

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem wshl8 (q : Nat) (h : q < 4) : wshl 8 q = 256 * q := by unfold wshl W; rw [if_pos (by decide)]; omega
theorem wshl6 (q : Nat) (h : q < 4) : wshl 6 q = 64 * q := by unfold wshl W; rw [if_pos (by decide)]; omega

/-- The record of lane i. -/
abbrev recA (B i : Nat) : Nat := B + 1504 + 256 * i

/-- The polynomials of a 4-way group: g of them, their counts of blocks and their addresses, above the records. -/
structure Grp4 (B g : Nat) (b dd : Nat → Nat) : Prop where
  hg : g ≤ 4
  hB : 352 ≤ B
  lo : ∀ i, i < g → B + 2528 ≤ dd i
  hi : ∀ i, i < g → dd i + 2048 < 2^256
  sep : ∀ i j, i < g → j < g → i ≠ j → dd i + 1024 ≤ dd j ∨ dd j + 1024 ≤ dd i

/-- The memory of a step t: the slots, and for each lane its record, its words and its count. -/
structure LInv (B g t : Nat) (b dd : Nat → Nat) (A : Nat → List Nat) (mem : Nat → Nat) : Prop where
  bytes : ∀ x, mem x < 256
  sg : wordAt mem 128 = g
  st : wordAt mem 160 = t
  sB : wordAt mem 320 = B
  recs : ∀ i, i < g → RecAt mem (recA B i) (dd i) (A i)
  words : ∀ i, i < g → Words mem (dd i) (A i)
  cnt : ∀ i, i < g → wordAt mem (recA B i + 160) = b i
  len : ∀ i, i < g → (A i).length ≤ 256

/-- Nothing else than the first g polynomials and the first 128 bytes of the records. -/
def Frame4 (B g : Nat) (dd : Nat → Nat) (mem mem' : Nat → Nat) : Prop :=
  ∀ x, (∀ i, i < g → x < dd i ∨ dd i + 1024 ≤ x) → (∀ i, i < g → x < recA B i ∨ recA B i + 128 ≤ x) → mem' x = mem x

theorem frame4_refl (B g : Nat) (dd mem : Nat → Nat) : Frame4 B g dd mem mem := fun _ _ _ => rfl

theorem frame4_trans (B g : Nat) (dd m0 m1 m2 : Nat → Nat) (h1 : Frame4 B g dd m0 m1) (h2 : Frame4 B g dd m1 m2) :
    Frame4 B g dd m0 m2 := fun x hx hx' => by rw [h2 x hx hx', h1 x hx hx']

theorem recAt_frame (mem mem' : Nat → Nat) (r d : Nat) (A : List Nat) (h : RecAt mem r d A)
    (hf : ∀ x, r ≤ x → x < r + 128 → mem' x = mem x) : RecAt mem' r d A := by
  have w : ∀ o, o + 32 ≤ 128 → wordAt mem' (r + o) = wordAt mem (r + o) := fun o ho =>
    Rec.wordAt_congr _ _ _ (fun j hj => hf _ (by omega) (by omega))
  have w0 := w 0 (by decide)
  rw [Nat.add_zero] at w0
  exact ⟨by rw [w0]; exact h.dst, by rw [w 32 (by decide)]; exact h.fin,
    fun hl => by rw [w 64 (by decide)]; exact h.acc hl, fun hl => by rw [w 96 (by decide)]; exact h.bits hl⟩

/-- The fields after a step t with the lane S. -/
def stepA (t b : Nat) (A : List Nat) (S : Nat → Nat) : List Nat :=
  if t ≤ b then (A ++ (groupsF S 0 7).filter (· < q)).take 256 else A

theorem stepA_len (t b : Nat) (A : List Nat) (S : Nat → Nat) (h : A.length ≤ 256) : (stepA t b A S).length ≤ 256 := by
  unfold stepA; split
  · rw [List.length_take]; omega
  · exact h

/-- The lanes i ≥ q still to take, the first ones being done. -/
def mixA (q : Nat) (A A' : Nat → List Nat) : Nat → List Nat := fun i => if i < q then A' i else A i

theorem laneLoop (E : Env3) (K : Imms) (C : W4Code E K) (B g t : Nat) (b dd : Nat → Nat) (H : Grp4 B g b dd)
    (S : Nat → Nat → Nat) (A : Nat → List Nat) (R : List Nat) (rds : Nat) (buf : List Nat) (n : Nat) :
    ∀ (q more : Nat) (mem : Nat → Nat), q + n = g → more ≤ 1 →
      LInv B g t b dd (mixA q A fun i => stepA t (b i) (A i) (S i)) mem →
      (∀ i, i < g → LaneAt mem (B + 800) i (S i)) →
      ∃ mem' more', Run E ⟨13291, q :: more :: R, mem, rds⟩ buf ⟨13291, g :: more' :: R, mem', rds⟩ buf ∧
        LInv B g t b dd (fun i => stepA t (b i) (A i) (S i)) mem' ∧ Frame4 B g dd mem mem' ∧ more' ≤ 1 ∧
        (more' = 0 ↔ more = 0 ∧ ∀ i, q ≤ i → i < g → ¬(t < b i ∧ (stepA t (b i) (A i) (S i)).length < 256)) := by
  induction n with
  | zero =>
    intro q more mem hq hm I _
    have hqg : q = g := by omega
    subst hqg
    refine ⟨mem, more, fun m => ⟨m, reach4_refl E _⟩, ?_, frame4_refl _ _ _ _, hm, ⟨fun h => ⟨h, fun i h1 h2 => by omega⟩, fun h => h.1⟩⟩
    have e : ∀ i, i < q → mixA q A (fun i => stepA t (b i) (A i) (S i)) i = stepA t (b i) (A i) (S i) := fun i hi => if_pos hi
    exact ⟨I.bytes, I.sg, I.st, I.sB, fun i hi => e i hi ▸ I.recs i hi, fun i hi => e i hi ▸ I.words i hi, I.cnt,
      fun i hi => e i hi ▸ I.len i hi⟩
  | succ n ih =>
    intro q more mem hq hm I hL
    have hg := H.hg
    have hB := H.hB
    have hlo := H.lo q (by omega)
    have hhi := H.hi q (by omega)
    have eA : mixA q A (fun i => stepA t (b i) (A i) (S i)) q = A q := if_neg (Nat.lt_irrefl _)
    have hqg : (if q < g then 1 else 0) ≠ 0 := by rw [if_pos (by omega)]; decide
    have er : wadd B (wshl 8 q) = B + 256 * q := by rw [wshl8 q (by omega), wadd_small _ _ (by omega)]
    have er0 : wadd (wadd B (wshl 8 q)) 0x5e0 = recA B q := by rw [er, wadd_small _ _ (by omega)]; unfold recA; omega
    have er1 : wadd (wadd B (wshl 8 q)) 0x600 = recA B q + 32 := by rw [er, wadd_small _ _ (by omega)]; unfold recA; omega
    have erb : wadd (wadd B (wshl 8 q)) 0x680 = recA B q + 160 := by rw [er, wadd_small _ _ (by omega)]; unfold recA; omega
    have e1 : wadd 1 q = q + 1 := by rw [wadd_small _ _ (by omega)]; omega
    have hcnt := I.cnt q (by omega)
    by_cases ht : t ≤ b q
    · -- the lane is taken
      have s1 := wL E K C q g B t (more :: R) mem rds buf I.sg I.sB I.st hqg
        (by rw [erb, hcnt, if_neg (show ¬ b q < t by omega)]; decide)
      rw [wadd_small B 800 (by omega), wshl6 q (by omega), er0, erb] at s1
      have rq := I.recs q (by omega)
      have wq := I.words q (by omega)
      have lq := I.len q (by omega)
      rw [eA] at rq wq lq
      obtain ⟨m1, r1, P1⟩ := laneRun E K C (B + 800) q (recA B q) (dd q)
        (wadd B (wshl 8 q) :: 0x600 :: recA B q :: (recA B q + 160) :: q :: more :: R) rds buf (S q) (by omega)
        (by omega) hhi (by unfold recA; omega) (A q) mem lq wq I.bytes (hL q (by omega)) rq
      have hst : (A q ++ (groupsF (S q) 0 7).filter (· < MLDSA.q)).take 256 = stepA t (b q) (A q) (S q) :=
        (if_pos ht).symm
      rw [hst] at P1
      -- the words out of the lane
      have fw : ∀ a, a + 32 ≤ B + 1504 ∨ (recA B q + 128 ≤ a ∧ a + 32 ≤ B + 2528) ∨ (B + 1504 ≤ a ∧ a + 32 ≤ recA B q) →
          wordAt m1 a = wordAt mem a := fun a ha => Rec.wordAt_congr _ _ _ (fun j hj =>
        P1.frame _ (by unfold recA at ha; omega) (by unfold recA at ha ⊢; omega))
      have I1 : LInv B g t b dd (mixA (q + 1) A fun i => stepA t (b i) (A i) (S i)) m1 := by
        have other : ∀ i, i ≠ q → mixA (q + 1) A (fun i => stepA t (b i) (A i) (S i)) i =
            mixA q A (fun i => stepA t (b i) (A i) (S i)) i := fun i hi => by
          unfold mixA; by_cases h : i < q
          · rw [if_pos (by omega), if_pos h]
          · rw [if_neg (by omega), if_neg h]
        have self : mixA (q + 1) A (fun i => stepA t (b i) (A i) (S i)) q = stepA t (b q) (A q) (S q) := if_pos (by omega)
        refine ⟨P1.bytes, by rw [fw _ (by omega)]; exact I.sg, by rw [fw _ (by omega)]; exact I.st,
          by rw [fw _ (by omega)]; exact I.sB, fun i hi => ?_, fun i hi => ?_, fun i hi => ?_, fun i hi => ?_⟩
        · by_cases h : i = q
          · subst h; rw [self]; exact P1.record
          · rw [other i h]
            exact recAt_frame mem m1 _ _ _ (I.recs i hi) (fun x h1 h2 => P1.frame x (by unfold recA at h1 h2; omega)
              (by unfold recA at h1 h2 ⊢; omega))
        · by_cases h : i = q
          · subst h; rw [self]; exact P1.words
          · rw [other i h]
            have hs := H.sep i q hi (by omega) h
            have hl := H.lo i hi
            have hln := I.len i hi
            exact words_frame2 mem m1 _ _ (I.words i hi) (fun x h1 h2 => P1.frame x (by omega) (by unfold recA; omega))
        · rw [fw _ (by unfold recA; omega)]; exact I.cnt i hi
        · by_cases h : i = q
          · subst h; rw [self]; exact stepA_len _ _ _ _ (by have := I.len i hi; rwa [eA] at this)
          · rw [other i h]; exact I.len i hi
      have hL1 : ∀ i, i < g → LaneAt m1 (B + 800) i (S i) := fun i hi =>
        laneAt_frame _ _ _ _ _ (hL i hi) (fun x h1 h2 => P1.frame x (by omega) (by unfold recA; omega))
      have F1 : Frame4 B g dd mem m1 := fun x h1 h2 => P1.frame x (h1 q (by omega)) (h2 q (by omega))
      have hc1 : wordAt m1 (recA B q + 160) = b q := I1.cnt q (by omega)
      have hdst : wordAt m1 (recA B q) = _ := P1.record.dst
      have hfin : wordAt m1 (wadd (wadd B (wshl 8 q)) 0x600) = dd q + 1024 := by rw [er1]; exact P1.record.fin
      have hsl := stepA_len t (b q) (A q) (S q) lq
      by_cases hmore : t < b q ∧ (stepA t (b q) (A q) (S q)).length < 256
      · have s2 := wLMore E K C (wadd B (wshl 8 q)) 0x600 (recA B q) (recA B q + 160) q more t R m1 rds buf I1.st
          (by rw [hc1, hdst, hfin, if_pos hmore.1, if_neg (show ¬ (dd q + 32 * ((stepA t (b q) (A q) (S q)).length / 8) = dd q + 1024) by omega)]; decide)
        rw [e1] at s2
        obtain ⟨m2, more', r2, I2, F2, hm2, hiff⟩ := ih (q + 1) 1 m1 (by omega) (Nat.le_refl _) I1 hL1
        refine ⟨m2, more', run_trans s1 (run_trans r1 (run_trans s2 r2)), I2, frame4_trans _ _ _ _ _ _ F1 F2, hm2, ?_⟩
        constructor
        · intro h; exact absurd (hiff.1 h).1 (by decide)
        · intro h; exact absurd hmore (h.2 q (Nat.le_refl _) (by omega))
      · have s2 := wLNo E K C (wadd B (wshl 8 q)) 0x600 (recA B q) (recA B q + 160) q t (more :: R) m1 rds buf I1.st
          (by
            rw [hc1, hdst, hfin]
            by_cases h1 : t < b q
            · have : ¬ (stepA t (b q) (A q) (S q)).length < 256 := fun h => hmore ⟨h1, h⟩
              rw [if_pos h1, if_pos (show dd q + 32 * ((stepA t (b q) (A q) (S q)).length / 8) = dd q + 1024 by omega)]; rfl
            · rw [if_neg h1]; split <;> rfl)
        rw [e1] at s2
        obtain ⟨m2, more', r2, I2, F2, hm2, hiff⟩ := ih (q + 1) more m1 (by omega) hm I1 hL1
        refine ⟨m2, more', run_trans s1 (run_trans r1 (run_trans s2 r2)), I2, frame4_trans _ _ _ _ _ _ F1 F2, hm2, ?_⟩
        rw [hiff]
        constructor
        · intro h
          refine ⟨h.1, fun i h1 h2 => ?_⟩
          by_cases hi : i = q
          · subst hi; exact hmore
          · exact h.2 i (by omega) h2
        · intro h; exact ⟨h.1, fun i h1 h2 => h.2 i (by omega) h2⟩
    · -- the lane is skipped
      have s1 := wLSkip E K C q g B t (more :: R) mem rds buf I.sg I.sB I.st hqg
        (by rw [erb, hcnt, if_pos (show b q < t by omega)]; decide)
      rw [e1] at s1
      have hs : stepA t (b q) (A q) (S q) = A q := if_neg ht
      have eM : mixA (q + 1) A (fun i => stepA t (b i) (A i) (S i)) = mixA q A (fun i => stepA t (b i) (A i) (S i)) := by
        funext i
        unfold mixA
        by_cases h : i = q
        · subst h; rw [if_pos (by omega), if_neg (Nat.lt_irrefl _)]; exact hs
        · by_cases h' : i < q
          · rw [if_pos (by omega), if_pos h']
          · rw [if_neg (by omega), if_neg h']
      obtain ⟨m2, more', r2, I2, F2, hm2, hiff⟩ := ih (q + 1) more mem (by omega) hm (eM ▸ I) hL
      refine ⟨m2, more', run_trans s1 r2, I2, F2, hm2, ?_⟩
      rw [hiff]
      constructor
      · intro h
        refine ⟨h.1, fun i h1 h2 => ?_⟩
        by_cases hi : i = q
        · subst hi; exact fun h => ht (Nat.le_of_lt h.1)
        · exact h.2 i (by omega) h2
      · intro h; exact ⟨h.1, fun i h1 h2 => h.2 i (by omega) h2⟩

end W4
