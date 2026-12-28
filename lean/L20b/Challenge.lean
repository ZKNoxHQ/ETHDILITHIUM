/- SPDX-License-Identifier: MIT
   The challenge stage of DFQ44G3 with the forward kernel as callee, and the stage followed by the tail
   (port of L18b/Challenge.lean with L5f/Challenge44.lean's ML-DSA-44 values: tau = 39, first index 217,
   c̃ of 32 bytes).

   stage_challenge44G: when `sampleNoble .l44` draws c from the output of the helper on c̃, the stage
   reaches the tail with a forward block of c at 11456.
   stage_tail44G: from 58848 to RETURN, with `TailSpec44G3S` (the five blocks z0..z3, c at 3264). -/
import L20b.StageRun
import L20b.Tail
import L5f.Challenge44

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.Rec (sgnOf noble_len map_mod rm_lt wordAt_congr bt_wordAt)
open MLDSA.KS.L5e (drawC44)
open MLDSA.KS.R44 (draw44_sample)

/-- The challenge stage of DFQ44G3, the kernel being the code of the contract itself. -/
theorem stage_challenge44G (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 11488 32) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (c : Nat → Nat) (hc : sampleNoble .l44 (sgnOf out) (out.drop 8) = some c)
    (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (callee : List Nat → Env3) (SC : SelfCall44G E fw KC callee)
    (m : Nat) :
    ∃ M m' bb, Reach4 E ((.run ⟨58848, 0x2cc0 :: fw :: helper :: sg :: y :: S, mem, rds⟩, m), buf)
        ((.run ⟨50156, y :: S, M, 2048⟩, m'), bb) ∧
      (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
      wordAt M 2208 = cdword E.toEnv.cd sg ∧
      BlockOK c (readMem M 11456 2048) ∧
      ∀ a, (a < 2144 ∨ 2240 ≤ a) → (a < 11456 ∨ 13632 ≤ a) → M a = mem a := by
  have hd : ∀ v ∈ out.drop 8, v < 256 := fun v hv => hbytes v (List.mem_of_mem_drop hv)
  have hm := map_mod (out.drop 8) hd
  have hno : (accepted 39 217 (out.drop 8)).length = 39 := by
    unfold sampleNoble Ball.runN at hc
    rw [hm] at hc
    cases hn : Ball.noble Level.l44.tau (256 - Level.l44.tau) (sgnOf out) Ball.zero (out.drop 8) with
    | none => rw [hn] at hc; simp at hc
    | some r => exact noble_len _ _ _ _ _ r hn
  obtain ⟨K, ⟨hKl, _, hsel, hrec⟩, hrest⟩ := stage_run44G E impl helper fw T C sg y S mem rds buf hmem out
    hcall hlen hbytes hno m
  obtain ⟨B, m', hB, hok⟩ := FS.draw (callee K) (SC.code K) (by rw [SC.cd]; exact hsel)
    (by rw [SC.size]; exact hKl)
    (fun i => (accepted 39 217 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2)
    (fun i hi => by rw [SC.cd]; exact hrec i hi) (fun _ => 0) 0 (fun _ _ _ => rfl)
  obtain ⟨hcB, hbB⟩ := SC.ret K B m' hB
  obtain ⟨M, m'', RR, hMb, w1, w2, w3, hblock, hframe⟩ := hrest B hcB hok.1 hbB
  have eB : readMem M 11456 2048 = B := by
    apply List.ext_getElem?
    intro j
    by_cases hj : j < 2048
    · have a := rm_getD M 11456 2048 j hj
      rw [hblock j hj, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD] at a
      have l1 : j < (readMem M 11456 2048).length := by rw [rm_length]; exact hj
      have l2 : j < B.length := by rw [hok.1]; exact hj
      rw [List.getElem?_eq_getElem l1, List.getElem?_eq_getElem l2] at a ⊢
      exact congrArg some a
    · rw [List.getElem?_eq_none (by rw [rm_length]; omega), List.getElem?_eq_none (by rw [hok.1]; omega)]
  have eC : drawC44 (fun i => (accepted 39 217 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2) = c := by
    funext k
    have := draw44_sample (sgnOf out) (out.drop 8) c hc k
    rw [hm] at this
    exact this
  refine ⟨M, m'', B, RR, hMb, w1, w2, w3, ?_, hframe⟩
  rw [eB, ← eC]
  exact hok

/-- The polynomials of the five forward blocks: z0..z3, then the challenge. -/
def uOf44G (z : Nat → Poly) (c : Poly) : Nat → Poly := fun j => if j < 4 then z j else c

/-- From the challenge stage to RETURN: the stage, then the tail of DFQ44G3 (`TailSpec44G3S`).

    At 58848 the memory holds what the earlier stages of the host left: c̃ at 11488 with its length word at
    11456, the forward blocks of the four polynomials of the response at 3264, the four mask words of the hints at
    3136, µ at 2432, the address of the key contract at 2336 and the two return words at 2272 and 2304. The
    verifier returns the first return word exactly when the 32 bytes of c̃ in the calldata are the first 32 bytes
    of the helper output on µ followed by Noble's w1 encoding, computed for the response, the hint rows and the
    challenge that `sampleNoble .l44` draws from the helper output on c̃. -/
theorem stage_tail44G (key : Key) (z : Nat → Poly) (h : Rows) (Hm : List Nat → List Nat)
    (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (TS : TailSpec44G3S E key Hm)
    (sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ a, mem a < 256)
    (hH : ∀ J, J.length + 168 < 2 ^ 256 → E.toEnv.call helper (wordBytes MARK ++ J) = some (Hm (wordBytes MARK ++ J)))
    (hHl : ∀ J, (Hm (wordBytes MARK ++ J)).length = 136)
    (hHb : ∀ J, ∀ v ∈ Hm (wordBytes MARK ++ J), v < 256) (c : Nat → Nat)
    (hc : sampleNoble .l44 (sgnOf (Hm (wordBytes MARK ++ readMem mem 11488 32)))
      ((Hm (wordBytes MARK ++ readMem mem 11488 32)).drop 8) = some c)
    (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (callee : List Nat → Env3) (SC : SelfCall44G E fw KC callee)
    (hz : ∀ j, j < 4 → BlockOK (z j) (readMem mem (3264 + 2048 * j) 2048))
    (hmask : ∀ r, r < 4 → ∀ k, k < 256 → (wordAt mem (3136 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hTm : ∀ I, I.length = 10240 → Dec.selector (cdOfL I) < 256 → E.toEnv.call T I = runCode QT44.termImage I)
    (dir : Nat → List UInt8)
    (hS : ∀ I, E.toEnv.call (wordAt mem 2336) I = runCode (L19e.slabG key ++ dir 0) I) :
    let u := uOf44G z c
    let w1 := (List.range 4).flatMap fun r => (nobleRow .l44 key (L5b.zOf44 u) (L5b.cOf44 u) h r).map UInt8.toNat
    let out := Hm (wordBytes MARK ++ (readMem mem 2432 64 ++ w1))
    RunEnd E ⟨58848, 0x2cc0 :: fw :: helper :: sg :: y :: S, mem, rds⟩ buf
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sg 32 = out.take 32
        then readMem mem 2272 32 else readMem mem 2304 32)) := by
  intro u w1 out m
  obtain ⟨M, m1, bb, RR, hMb, e44, e76, e08, hblk, hfr⟩ := stage_challenge44G E impl helper fw T C sg y S
    mem rds buf hmem (Hm (wordBytes MARK ++ readMem mem 11488 32)) (hH _ (by rw [rm_length]; decide))
    (hHl _) (hHb _) c hc KC FS callee SC m
  have keep : ∀ a n, 2240 ≤ a → a + n ≤ 11456 → readMem M a n = readMem mem a n := fun a n h1 h2 =>
    rm_ext M mem a a n (fun j hj => hfr (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have keepw : ∀ a, 2240 ≤ a → a + 32 ≤ 11456 → wordAt M a = wordAt mem a := fun a h1 h2 =>
    wordAt_congr M mem a (fun j hj => hfr (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have cw : ∀ o w, wordAt M o = cdword E.toEnv.cd w →
      readMem M o 32 = readMem (fun x => (E.toEnv.cd x).toNat) w 32 := by
    intro o w e
    apply rm_ext
    intro j hj
    rw [← bt_wordAt M o j hMb hj, e, Dec.cdword_bt _ _ _ hj]
  have hF : L5.ForwardOutN 5 (cdOfL (readMem M 3264 10240)) u := by
    have := L5.forwardOutN_of_blocks 5 M hMb 3264 u (fun j hj => by
      show BlockOK (uOf44G z c j) _
      unfold uOf44G
      by_cases hlt : j < 4
      · rw [if_pos hlt, keep _ _ (by omega) (by omega)]
        exact hz _ hlt
      · rw [if_neg hlt, show 3264 + 2048 * j = 11456 by omega]
        exact hblk)
    exact this
  have tl := TS u h M hMb (y :: S) 2048 m1 hF
    (by rw [e44]; exact hTm) dir
    (fun I => by rw [keepw _ (by omega) (by omega)]; exact hS I)
    (fun r hr k hk => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr k hk)
    (by rw [e76]; exact hH) hHl hHb
  rw [keep 2432 64 (by omega) (by omega), keep 2272 32 (by omega) (by omega), keep 2304 32 (by omega) (by omega),
    cw 2208 sg e08] at tl
  obtain ⟨m2, R2⟩ := tl
  obtain ⟨bb2, R2'⟩ := reach4_of_reach3 E _ _ bb R2 (by intro e; split at e <;> cases e)
  exact ⟨m2, bb2, reach4_trans RR R2'⟩

end L20b
