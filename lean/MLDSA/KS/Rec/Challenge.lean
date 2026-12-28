/- SPDX-License-Identifier: MIT
   The challenge stage of the host of DFQ65X2 with the forward kernel as
   callee: `stage_run` (Rec/Stage.lean) composed with the replay of the
   record by the kernel (`dfq65x2_draw`, Dec/Draw.lean) and with the
   scalar sampler of the base model (`draw_sample`, Dec/Sample.lean).

   stage_challenge: when `sampleNoble` draws the challenge c from the
   output of the helper, the stage reaches the tail with, at the place of
   the challenge, a forward block of c (`BlockOK c`), the addresses and the
   two words of c̃ that the tail reads, and the rest of the memory unchanged.
   The call of the kernel is a call of the contract itself: `hself` states
   that the result of a call of `fw` is the result of a run of its code. -/
import MLDSA.KS.Rec.Stage
import MLDSA.KS.Dec.Sample

namespace MLDSA.KS.Rec
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (accepted DrawOK drawC draw_sample)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.KS.Term (ForwardOut)

/-- The scalar sampler accepts n bytes when it succeeds. -/
theorem noble_len : ∀ (xs : List Nat) (n i s : Nat) (p : Ball.Signed) (r : Ball.Result Ball.Signed),
    Ball.noble n i s p xs = some r → (accepted n i xs).length = n := by
  intro xs
  induction xs with
  | nil =>
    intro n i s p r h
    cases n with
    | zero => rfl
    | succ n => simp [Ball.noble] at h
  | cons x xs ih =>
    intro n i s p r h
    cases n with
    | zero => rfl
    | succ n =>
      simp only [Ball.noble] at h
      rw [accepted_cons]
      by_cases hx : x ≤ i
      · rw [if_pos hx] at h ⊢
        rw [List.length_cons, ih n (i + 1) _ _ r h]
      · rw [if_neg hx] at h ⊢
        exact ih (n + 1) i s p r h

theorem map_mod (l : List Nat) (h : ∀ v ∈ l, v < 256) : l.map (· % 256) = l := by
  induction l with
  | nil => rfl
  | cons x xs ih =>
    rw [List.map_cons, ih (fun v hv => h v (List.mem_cons_of_mem _ hv)), Nat.mod_eq_of_lt (h x (List.mem_cons_self ..))]

/-- The challenge stage, the kernel being the code of the contract itself. -/
theorem stage_challenge (E : Env3) (T : Nat) (hT : T < 2^256) (C : RecCode E T) (slot fw sigoff helper : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h1 : 2272 ≤ slot) (h2 : slot < 2^64) (h3 : sigoff < 2^64)
    (hh : helper < 2^256) (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem mem (slot + 32) 48) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (c : Nat → Nat) (hc : sampleNoble .l65 (sgnOf out) (out.drop 8) = some c)
    (callee : List Nat → Env3)
    (hcal : ∀ K, (callee K).toEnv.cd = cdOfL K ∧ (callee K).cdsize = K.length ∧ Dec.DispX (callee K) ∧
      Dec.DrawCode (callee K) 1037)
    (hself : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call fw K = some B ∧ ∀ v ∈ B, v < 256) :
    ∃ M m', Reach3 E (.run ⟨22241, slot :: fw :: sigoff :: helper :: R, mem, rds⟩, m)
        (.run ⟨13182, R, M, 2048⟩, m') ∧
      (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
      wordAt M 2208 = cdword E.toEnv.cd sigoff ∧ wordAt M 2240 = cdword E.toEnv.cd (sigoff + 16) ∧
      BlockOK c (readMem M slot 2048) ∧
      ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) → M a = mem a := by
  have hd : ∀ v ∈ out.drop 8, v < 256 := fun v hv => hbytes v (List.mem_of_mem_drop hv)
  have hm := map_mod (out.drop 8) hd
  have hno : (accepted 49 207 (out.drop 8)).length = 49 := by
    unfold sampleNoble Ball.runN at hc
    rw [hm] at hc
    cases hn : Ball.noble Level.l65.tau (256 - Level.l65.tau) (sgnOf out) Ball.zero (out.drop 8) with
    | none => rw [hn] at hc; simp at hc
    | some r => exact noble_len _ _ _ _ _ r hn
  obtain ⟨K, ⟨hKl, _, hsel, hrec⟩, hrest⟩ := stage_run E T hT C slot fw sigoff helper R mem rds m h1 h2 h3 hh hmem out
    hcall hlen hbytes hno
  obtain ⟨hcd, hsz, D, DC⟩ := hcal K
  obtain ⟨B, m', hB, hok⟩ := Dec.dfq65x2_draw (callee K) D DC (by rw [hcd]; exact hsel) (by rw [hsz]; exact hKl)
    (fun i => (accepted 49 207 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2)
    (fun i hi => by rw [hcd]; exact hrec i hi) (fun _ => 0) 0 (fun _ _ _ => rfl)
  obtain ⟨hcB, hbB⟩ := hself K B m' hB
  obtain ⟨M, m'', RR, hMb, w1, w2, w3, w4, hblock, hframe⟩ := hrest B hcB hok.1 hbB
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
  have eC : drawC (fun i => (accepted 49 207 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2) = c := by
    funext k
    have := draw_sample (sgnOf out) (out.drop 8) c hc k
    rw [hm] at this
    exact this
  refine ⟨M, m'', RR, hMb, w1, w2, w3, w4, ?_, hframe⟩
  rw [eB, ← eC]
  exact hok

/-- From the entry of the tail at 13182 to RETURN, for a memory M that holds what the challenge stage
    leaves: the forward block of the challenge c at 13600, the addresses of the terminal kernel and of
    the helper at 2144 and 2176, the two words of c̃ at 2208 and 2240, and the bytes from 2272 to 13600
    of the memory `mem` of the earlier stages. -/
theorem tail_from (key : Key) (z : Nat → Poly) (h : Rows) (H : List Nat → List Nat) (E : Env3) (T : Nat)
    (hg : CodeAt E.toEnv.code 13182 glueBX) (hi : CodeAt E.toEnv.code 13745 (invCode 3360))
    (hjd : ∀ t ∈ ([13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745] : List Nat), E.toEnv.jd t = true)
    (sigoff helper : Nat) (R : List Nat) (mem : Nat → Nat)
    (hH : ∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) (c : Nat → Nat)
    (hz : ∀ j, j < 5 → BlockOK (z j) (readMem mem (3360 + 2048 * j) 2048))
    (hmask : ∀ r, r < 6 → ∀ k, k < 256 → (wordAt mem (3168 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hTm : ∀ I, E.toEnv.call T I = runCode termImage I) (dir : Nat → List UInt8)
    (hS : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * cc)) I = runCode (slabCode key 1 cc ++ dir cc) I)
    (M : Nat → Nat) (m1 : Nat) (hMb : ∀ a, M a < 256) (e44 : wordAt M 2144 = T) (e76 : wordAt M 2176 = helper)
    (e08 : wordAt M 2208 = cdword E.toEnv.cd sigoff) (e40 : wordAt M 2240 = cdword E.toEnv.cd (sigoff + 16))
    (hblk : BlockOK c (readMem M 13600 2048)) (hfr : ∀ a, 2272 ≤ a → a < 13600 → M a = mem a) :
    let u : Nat → Poly := fun j => if j < 5 then z j else c
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem mem 2528 64 ++ w1)
    ∃ m', Reach3 E (.run ⟨13182, R, M, 2048⟩, m1)
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sigoff 32 = out.take 32 ∧
            readMem (fun a => (E.toEnv.cd a).toNat) (sigoff + 16) 32 = (out.drop 16).take 32
          then readMem mem 2272 32 else readMem mem 2304 32), m') := by
  intro u w1 out
  -- the memory outside the stage
  have keep : ∀ a n, 2272 ≤ a → a + n ≤ 13600 → readMem M a n = readMem mem a n := fun a n h1 h2 =>
    rm_ext M mem a a n (fun j hj => hfr (a + j) (by omega) (by omega))
  have keepw : ∀ a, 2272 ≤ a → a + 32 ≤ 13600 → wordAt M a = wordAt mem a := fun a h1 h2 =>
    wordAt_congr M mem a (fun j hj => hfr (a + j) (by omega) (by omega))
  have hF : ForwardOut (cdOfL (readMem M 3360 12288)) u := by
    apply forwardOut_of_blocks M hMb 3360 u
    intro j hj
    by_cases h5 : j < 5
    · rw [keep _ _ (by omega) (by omega)]
      show BlockOK (if j < 5 then z j else c) _
      rw [if_pos h5]
      exact hz j h5
    · have e : j = 5 := by omega
      subst e
      exact hblk
  have cw : ∀ off a, wordAt M a = cdword E.toEnv.cd off →
      readMem M a 32 = readMem (fun x => (E.toEnv.cd x).toNat) off 32 := by
    intro off a hw
    apply rm_ext
    intro j hj
    rw [← bt_wordAt M a j hMb hj, hw, Dec.cdword_bt _ _ _ hj]
  have tl := dfq65x2_tail key u h H E.toEnv hg hi hjd M hMb R 2048 hF (by rw [e44]; exact fun I _ => hTm I) dir
    (fun cc hcc I => by rw [keepw _ (by omega) (by omega)]; exact hS cc hcc I)
    (fun r hr k hk => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr k hk)
    (by rw [e76]; exact fun I hI => hH I (by rw [hI]; decide)) hHl hHb
  rw [keep 2528 64 (by omega) (by omega), keep 2272 32 (by omega) (by omega), keep 2304 32 (by omega) (by omega),
    cw sigoff 2208 e08, cw (sigoff + 16) 2240 e40] at tl
  exact reach3_of_reach E ⟨13182, R, M, 2048⟩ m1 _ tl (by intro e; split at e <;> cases e)

/-- From the challenge stage to RETURN: the stage, then the tail of DFQ65X2 (`dfq65x2_tail`).

    At 22241 the memory holds what the earlier stages of the host left: the forward blocks of the five
    polynomials of the response at 3360, the six mask words of the hints at 3168, µ at 2528, the
    addresses of the key contracts at 2336 and the two return words at 2272 and 2304. The verifier
    returns the first return word exactly when the 48 bytes of c̃ in the calldata are the first 48
    bytes of the helper output on µ followed by Noble's w1 encoding, computed for the response, the
    hint rows and the challenge that `sampleNoble` draws from the helper output on c̃. -/
theorem stage_tail (key : Key) (z : Nat → Poly) (h : Rows) (H : List Nat → List Nat) (E : Env3) (T : Nat)
    (hT : T < 2^256) (C : RecCode E T) (hg : CodeAt E.toEnv.code 13182 glueBX)
    (hi : CodeAt E.toEnv.code 13745 (invCode 3360))
    (hjd : ∀ t ∈ ([13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745] : List Nat), E.toEnv.jd t = true)
    (fw sigoff helper : Nat) (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h3 : sigoff < 2^64)
    (hh : helper < 2^256) (hmem : ∀ a, mem a < 256)
    (hH : ∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) (c : Nat → Nat)
    (hc : sampleNoble .l65 (sgnOf (H (readMem mem 13632 48))) ((H (readMem mem 13632 48)).drop 8) = some c)
    (callee : List Nat → Env3)
    (hcal : ∀ K, (callee K).toEnv.cd = cdOfL K ∧ (callee K).cdsize = K.length ∧ Dec.DispX (callee K) ∧
      Dec.DrawCode (callee K) 1037)
    (hself : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call fw K = some B ∧ ∀ v ∈ B, v < 256)
    (hz : ∀ j, j < 5 → BlockOK (z j) (readMem mem (3360 + 2048 * j) 2048))
    (hmask : ∀ r, r < 6 → ∀ k, k < 256 → (wordAt mem (3168 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hTm : ∀ I, E.toEnv.call T I = runCode termImage I) (dir : Nat → List UInt8)
    (hS : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * cc)) I = runCode (slabCode key 1 cc ++ dir cc) I) :
    let u : Nat → Poly := fun j => if j < 5 then z j else c
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem mem 2528 64 ++ w1)
    ∃ m', Reach3 E (.run ⟨22241, 13600 :: fw :: sigoff :: helper :: R, mem, rds⟩, m)
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sigoff 32 = out.take 32 ∧
            readMem (fun a => (E.toEnv.cd a).toNat) (sigoff + 16) 32 = (out.drop 16).take 32
          then readMem mem 2272 32 else readMem mem 2304 32), m') := by
  intro u w1 out
  obtain ⟨M, m1, RR, hMb, e44, e76, e08, e40, hblk, hfr⟩ := stage_challenge E T hT C 13600 fw sigoff helper R mem rds m
    (by omega) (by omega) h3 hh hmem (H (readMem mem 13632 48)) (hH _ (by rw [rm_length]; decide)) (hHl _) (hHb _)
    c hc callee hcal hself
  obtain ⟨m2, R2⟩ := tail_from key z h H E T hg hi hjd sigoff helper R mem hH hHl hHb c hz hmask hTm dir hS M m1 hMb
    e44 e76 e08 e40 hblk (fun a h1 h2 => hfr a (Or.inr h1) (Or.inl h2))
  exact ⟨m2, reach3_trans RR R2⟩

end MLDSA.KS.Rec
