/- SPDX-License-Identifier: MIT
   The challenge stage and the tail of DFQ65G3, composed (`Rec/Challenge.lean` for DFQ65X2).

   In DFQ65G3 the terminal, the SHAKE helper and the forward kernel are the contract itself, which tells
   them apart by the calldata: the selector 0xface6501 reaches the forward kernel, the marker word
   0xface6504 (`markG`) the SHAKE trampoline, and a selector below 256 (three leading zero bytes) the
   terminal (12,288 bytes) or the raw permutation (800 bytes). The hypotheses on the calls of the contract
   are stated on these classes of inputs only, so that they cannot contradict each other:
   `hHm` (marked inputs: H of the unmarked bytes), `hTm` (12,288 bytes with a selector below 256).

   dfq65g3_tailM: `dfq65g3_tail` of formal 2.12.1 with these hypotheses in place of the hypotheses on all
   inputs of 12,288 and 864 bytes. Same proof (`glueG3_run`).
   term_sel3: the input of the terminal has a selector below 256 (the first lane of a forward block is
   below its bound, which is below 2^40).
   stage_challengeG3, tail_fromG3, stage_tailG3: the stage of DFQ65G3 (`stage_runG3`), the call of the
   forward kernel on the draw record (`Deep.dfq65g3_draw`), the tail. -/
import MLDSA.KS.HostG3.Stage
import MLDSA.KS.Q.TailG3
import MLDSA.KS.Deep.Kernel
import MLDSA.KS.Rec.Challenge
import MLDSA.KS.Host.Model

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.KS.Fwd (BlockOK forwardOut_of_blocks)
open MLDSA.KS.Term (ForwardOut)
open MLDSA.KS.Dec (bt accepted DrawOK)
open MLDSA.KS.Rec (RecOK sgnOf)

/-- The tail of DFQ65G3 (`dfq65g3_tail`) with the hypotheses on the calls of the contract restricted to
    the input of the terminal and to marked inputs of the helper. -/
theorem dfq65g3_tailM (key : Key) (u : Nat → Poly) (h : Rows) (H : List Nat → List Nat)
    (E : Env) (hg : CodeAt E.code 52846 glueBG3) (hi : CodeAt E.code 53388 (invCode 3296))
    (hjd : ∀ t ∈ ([52949, 53012, 53075, 53138, 53201, 53264, 53364, 53388] : List Nat), E.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (hF : ForwardOut (cdOfL (readMem M0 3296 12288)) u)
    (hT : E.call (wordAt M0 2144) (readMem M0 3296 12288) = runCode termImage (readMem M0 3296 12288))
    (dir : Nat → List UInt8) (hS : ∀ k, k < 2 → ∀ I, E.call (wordAt M0 (2336 + 32 * k)) I = runCode (slabCode key 2 k ++ dir k) I)
    (hmask : ∀ r, r < 6 → ∀ k, k < 256 → (wordAt M0 (3104 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hH : ∀ J, J.length = 832 → E.call (wordAt M0 2176) (wordBytes markG ++ J) = some (H J))
    (hHl : ∀ I, (H I).length = 136) (hHb : ∀ I, ∀ v ∈ H I, v < 256) :
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem M0 2464 64 ++ w1)
    Reach E (.run ⟨52846, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = out.take 32 ∧ readMem M0 2240 32 = (out.drop 16).take 32
        then readMem M0 2272 32 else readMem M0 2304 32)) := by
  intro w1 out
  let cdT := cdOfL (readMem M0 3296 12288)
  let outT := termOut cdT
  let outP : Nat → List Nat := fun k =>
    slabOut (cdOfL ((outT.drop (6624 * k)).take 6624)) 2 (keyK 2 k) (keyAA key 2 k) (keyTT key 2 k)
  let y : Nat → Nat → Nat → Nat := fun r => dfxY key (zOf u) (cOf u) r
  have hTo : E.call (wordAt M0 2144) (readMem M0 3296 12288) = some outT :=
    hT.trans (runCode_of _ _ _ (term_exec _))
  have hPo (k : Nat) (hk : k < 2) : E.call (wordAt M0 (2336 + 32 * k)) ((outT.drop (6624 * k)).take 6624) = some (outP k) := by
    exact (hS k hk _).trans (runCode_of _ _ _ (slabCode_exec key 2 k (by decide) (by decide) _ _))
  have hw1 : (List.range 6).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3104 + 32 * r))) = w1 :=
    flatMap_congr' _ _ _ (fun r hr =>
      w1_dfx key (zOf u) (cOf u) h r (zOf_canon u) (cOf_canon u) _ (hmask r (List.mem_range.mp hr)))
  have run := glueG3_run E hg hi hjd M0 hM0 S rds outT hTo (by simp [outT, termOut]) (termOut_bytes cdT) outP hPo
    (fun k _ => by simp [outP, slabOut, outSize]) (fun k _ => slabOut_bytes _ _ _ _ _) y
    (fun r => dfxY_lt key (zOf u) (cOf u) r (zOf_canon u) (cOf_canon u))
    (by
      intro k hk uu hu r hr m hm
      have e : wordN 32 (fun j => (outP k).getD j 0) (3312 * uu + 544 * r + 32 * m) =
          wordN 32 (slabMem (cdOfL ((outT.drop (6624 * k)).take 6624)) 2 (keyK 2 k) (keyAA key 2 k) (keyTT key 2 k))
            (outAt uu r m) := by
        apply wordN_shift
        intro j hj
        rw [slabOut_getD _ _ _ _ _ _ (by unfold outSize; omega)]
        exact congrArg (slabMem _ _ _ _ _) (by unfold outAt; omega)
      rw [e, slab_rows key u cdT _ hF 2 k afterOK2 uu r m hu hr hm (by omega),
        show 16 * 2 * k + (16 * uu + m) = 16 * (2 * k + uu) + m by omega]
      · intro off hoff
        rw [slab_cd_word cdT (6624 * k) _ (by omega) (by omega)]
        exact congrArg (wordN 32 (termMem cdT)) (by unfold recA; omega))
    (H (readMem M0 2464 64 ++ w1))
    (by
      rw [hw1, List.append_assoc]
      refine hH _ ?_
      rw [List.length_append, rm_length, ← hw1, flat6_length _ (fun r => w1Bytes_length _ _)])
    (hHl _) (hHb _)
  exact run

/-- The input of the terminal starts with three zero bytes: its selector is below 256. -/
theorem term_sel3 (cd : Nat → UInt8) (u : Nat → Poly) (hF : ForwardOut cd u) : Dec.selector cd < 256 := by
  have hb := hF.bounded 0 0 3 (by decide) (by decide) (by decide)
  have hW := Dec.cdword_lt cd 0
  have e : Term.inWord cd 0 0 = cdword cd 0 := rfl
  rw [e] at hb
  have b0 : Term.bound 0 = 107470467608 := by decide
  rw [b0] at hb
  show wshr 224 (cdword cd 0) < 256
  unfold wshr
  rw [if_pos (by decide)]
  generalize cdword cd 0 = W at hb hW
  have l3 : Term.lane W 3 = W / 2^192 % 2^64 := rfl
  rw [l3] at hb
  omega

/-- The stage of DFQ65G3 and the call of the forward kernel on the draw record (`Rec.stage_challenge`). -/
theorem stage_challengeG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (hjt : E.toEnv.jd 52846 = true)
    (slot sigoff : Nat) (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h1 : 2272 ≤ slot) (h2 : slot < 2^64)
    (h3 : sigoff < 2^64) (hh : helper < 2^256) (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem (mstore mem slot markG) slot 80) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (c : Nat → Nat) (hc : sampleNoble .l65 (sgnOf out) (out.drop 8) = some c)
    (callee : List Nat → Env3)
    (hcal : ∀ K, (callee K).toEnv.cd = cdOfL K ∧ (callee K).cdsize = K.length ∧ Dec.DispG (callee K) ∧
      Deep.G3Code (callee K) 40162)
    (hself : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call helper K = some B ∧ ∀ v ∈ B, v < 256) :
    ∃ M m', Reach3 E (.run ⟨61846, slot :: sigoff :: helper :: R, mem, rds⟩, m)
        (.run ⟨52846, R, M, 2048⟩, m') ∧
      (∀ a, M a < 256) ∧ wordAt M 2144 = helper ∧ wordAt M 2176 = helper ∧
      wordAt M 2208 = cdword E.toEnv.cd sigoff ∧ wordAt M 2240 = cdword E.toEnv.cd (sigoff + 16) ∧
      BlockOK c (readMem M slot 2048) ∧
      ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) → M a = mem a := by
  have hd : ∀ v ∈ out.drop 8, v < 256 := fun v hv => hbytes v (List.mem_of_mem_drop hv)
  have hm := Rec.map_mod (out.drop 8) hd
  have hno : (accepted 49 207 (out.drop 8)).length = 49 := by
    unfold sampleNoble Ball.runN at hc
    rw [hm] at hc
    cases hn : Ball.noble Level.l65.tau (256 - Level.l65.tau) (sgnOf out) Ball.zero (out.drop 8) with
    | none => rw [hn] at hc; simp at hc
    | some r => exact Rec.noble_len _ _ _ _ _ r hn
  obtain ⟨K, ⟨hKl, _, hsel, hrec⟩, hrest⟩ := stage_runG3 E impl helper C hjt slot sigoff R mem rds m h1 h2 h3 hh hmem
    out hcall hlen hbytes hno
  obtain ⟨hcd, hsz, D, DC⟩ := hcal K
  obtain ⟨B, m', hB, hok⟩ := Deep.dfq65g3_draw (callee K) D DC (by rw [hcd]; exact hsel) (by rw [hsz]; exact hKl)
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
  have eC : Dec.drawC (fun i => (accepted 49 207 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2) = c := by
    funext k
    have := Dec.draw_sample (sgnOf out) (out.drop 8) c hc k
    rw [hm] at this
    exact this
  refine ⟨M, m'', RR, hMb, w1, w2, w3, w4, ?_, hframe⟩
  rw [eB, ← eC]
  exact hok

/-- From the entry of the tail at 52846 to RETURN (`Rec.tail_from` for DFQ65G3). -/
theorem tail_fromG3 (key : Key) (z : Nat → Poly) (h : Rows) (H : List Nat → List Nat) (E : Env3)
    (hg : CodeAt E.toEnv.code 52846 glueBG3) (hi : CodeAt E.toEnv.code 53388 (invCode 3296))
    (hjd : ∀ t ∈ ([52949, 53012, 53075, 53138, 53201, 53264, 53364, 53388] : List Nat), E.toEnv.jd t = true)
    (sigoff helper : Nat) (R : List Nat) (mem : Nat → Nat)
    (hHm : ∀ J, E.toEnv.call helper (wordBytes markG ++ J) = some (H J)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) (c : Nat → Nat)
    (hz : ∀ j, j < 5 → BlockOK (z j) (readMem mem (3296 + 2048 * j) 2048))
    (hmask : ∀ r, r < 6 → ∀ k, k < 256 → (wordAt mem (3104 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hTm : ∀ I, I.length = 12288 → Dec.selector (cdOfL I) < 256 → E.toEnv.call helper I = runCode termImage I)
    (dir : Nat → List UInt8)
    (hS : ∀ k, k < 2 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * k)) I = runCode (slabCode key 2 k ++ dir k) I)
    (M : Nat → Nat) (m1 : Nat) (hMb : ∀ a, M a < 256) (e44 : wordAt M 2144 = helper) (e76 : wordAt M 2176 = helper)
    (e08 : wordAt M 2208 = cdword E.toEnv.cd sigoff) (e40 : wordAt M 2240 = cdword E.toEnv.cd (sigoff + 16))
    (hblk : BlockOK c (readMem M 13536 2048)) (hfr : ∀ a, 2272 ≤ a → a < 13536 → M a = mem a) :
    let u : Nat → Poly := fun j => if j < 5 then z j else c
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem mem 2464 64 ++ w1)
    ∃ m', Reach3 E (.run ⟨52846, R, M, 2048⟩, m1)
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sigoff 32 = out.take 32 ∧
            readMem (fun a => (E.toEnv.cd a).toNat) (sigoff + 16) 32 = (out.drop 16).take 32
          then readMem mem 2272 32 else readMem mem 2304 32), m') := by
  intro u w1 out
  have keep : ∀ a n, 2272 ≤ a → a + n ≤ 13536 → readMem M a n = readMem mem a n := fun a n h1 h2 =>
    rm_ext M mem a a n (fun j hj => hfr (a + j) (by omega) (by omega))
  have keepw : ∀ a, 2272 ≤ a → a + 32 ≤ 13536 → wordAt M a = wordAt mem a := fun a h1 h2 =>
    Rec.wordAt_congr M mem a (fun j hj => hfr (a + j) (by omega) (by omega))
  have hF : ForwardOut (cdOfL (readMem M 3296 12288)) u := by
    apply forwardOut_of_blocks M hMb 3296 u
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
    rw [← Rec.bt_wordAt M a j hMb hj, hw, Dec.cdword_bt _ _ _ hj]
  have tl := dfq65g3_tailM key u h H E.toEnv hg hi hjd M hMb R 2048 hF
    (by rw [e44]; exact hTm _ (rm_length _ _ _) (term_sel3 _ u hF)) dir
    (fun k hk I => by rw [keepw _ (by omega) (by omega)]; exact hS k hk I)
    (fun r hr k hk => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr k hk)
    (by rw [e76]; exact fun J _ => hHm J) hHl hHb
  rw [keep 2464 64 (by omega) (by omega), keep 2272 32 (by omega) (by omega), keep 2304 32 (by omega) (by omega),
    cw sigoff 2208 e08, cw (sigoff + 16) 2240 e40] at tl
  exact reach3_of_reach E ⟨52846, R, M, 2048⟩ m1 _ tl (by intro e; split at e <;> cases e)

/-- From the challenge stage of DFQ65G3 to RETURN (`Rec.stage_tail`). At 61846 the memory holds the
    forward blocks of the response at 3296, the mask words of the hints at 3104, µ at 2464, the addresses of
    the two key contracts at 2336, the return words at 2272 and 2304, and c̃ at 13568 with its length word
    at 13536. -/
theorem stage_tailG3 (key : Key) (z : Nat → Poly) (h : Rows) (H : List Nat → List Nat) (E : Env3)
    (impl helper : Nat) (C : HostCodeT E impl helper) (hjt : E.toEnv.jd 52846 = true)
    (hg : CodeAt E.toEnv.code 52846 glueBG3) (hi : CodeAt E.toEnv.code 53388 (invCode 3296))
    (hjd : ∀ t ∈ ([52949, 53012, 53075, 53138, 53201, 53264, 53364, 53388] : List Nat), E.toEnv.jd t = true)
    (sigoff : Nat) (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h3 : sigoff < 2^64) (hmem : ∀ a, mem a < 256)
    (hHm : ∀ J, E.toEnv.call helper (wordBytes markG ++ J) = some (H J)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) (c : Nat → Nat)
    (hc : sampleNoble .l65 (sgnOf (H (readMem mem 13568 48))) ((H (readMem mem 13568 48)).drop 8) = some c)
    (callee : List Nat → Env3)
    (hcal : ∀ K, (callee K).toEnv.cd = cdOfL K ∧ (callee K).cdsize = K.length ∧ Dec.DispG (callee K) ∧
      Deep.G3Code (callee K) 40162)
    (hself : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call helper K = some B ∧ ∀ v ∈ B, v < 256)
    (hz : ∀ j, j < 5 → BlockOK (z j) (readMem mem (3296 + 2048 * j) 2048))
    (hmask : ∀ r, r < 6 → ∀ k, k < 256 → (wordAt mem (3104 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hTm : ∀ I, I.length = 12288 → Dec.selector (cdOfL I) < 256 → E.toEnv.call helper I = runCode termImage I)
    (dir : Nat → List UInt8)
    (hS : ∀ k, k < 2 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * k)) I = runCode (slabCode key 2 k ++ dir k) I) :
    let u : Nat → Poly := fun j => if j < 5 then z j else c
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem mem 2464 64 ++ w1)
    ∃ m', Reach3 E (.run ⟨61846, 13536 :: sigoff :: helper :: R, mem, rds⟩, m)
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sigoff 32 = out.take 32 ∧
            readMem (fun a => (E.toEnv.cd a).toNat) (sigoff + 16) 32 = (out.drop 16).take 32
          then readMem mem 2272 32 else readMem mem 2304 32), m') := by
  intro u w1 out
  have hin : readMem (mstore mem 13536 markG) 13536 80 = wordBytes markG ++ readMem mem 13568 48 := by
    apply rm_of_getD _ _ _ _ (by rw [List.length_append, wordBytes_length, rm_length])
    intro i hi
    by_cases h32 : i < 32
    · rw [getD_append_l _ _ _ _ (by rw [wordBytes_length]; exact h32), wordBytes_getD _ i h32,
        Rec.mstore_in _ _ _ _ h32]
    · rw [getD_append_r _ _ _ _ (by rw [wordBytes_length]; omega), wordBytes_length, rm_getD _ _ _ _ (by omega),
        mstore_out _ _ _ _ (Or.inr (by omega)), show 13568 + (i - 32) = 13536 + i by omega]
  obtain ⟨M, m1, RR, hMb, e44, e76, e08, e40, hblk, hfr⟩ := stage_challengeG3 E impl helper C hjt 13536 sigoff R mem
    rds m (by omega) (by omega) h3 C.helperLt hmem (H (readMem mem 13568 48)) (by rw [hin]; exact hHm _) (hHl _)
    (hHb _) c hc callee hcal hself
  obtain ⟨m2, R2⟩ := tail_fromG3 key z h H E hg hi hjd sigoff helper R mem hHm hHl hHb c hz hmask hTm dir hS M m1 hMb
    e44 e76 e08 e40 hblk (fun a h1 h2 => hfr a (Or.inr h1) (Or.inl h2))
  exact ⟨m2, reach3_trans RR R2⟩

end MLDSA.KS.Host
