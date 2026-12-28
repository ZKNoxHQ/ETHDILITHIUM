/- SPDX-License-Identifier: MIT
   The challenge stage of the host of DFQ65X2 with the refill of the challenge, composed with the tail.

   PermEnv: what the refill assumes on the helper and on the calldata. The helper answers the 800 bytes
   of a state with the state permuted by P, P returns 64-bit lanes, and the calldata reads as zero past
   its end.
   stageTail_refill: when the first 128 candidates do not supply the 49 draws, the stage runs the two
   filters to the refill (`Rec.stage_pre`), the refill (`rf_run`), the call of the kernel on the
   polynomial (`Dec.dfq65x2_raw`, `Rec.stage_post`) and the tail (`Rec.tail_from`).
   stageTail_n: the stage for the tape `tapeN H P n`, whichever way the challenge is drawn. -/
import MLDSA.KS.Host.RfRun
import MLDSA.KS.Host.Ctx800
import MLDSA.KS.Rec.Refill

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (RecCode sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.Ball (lane)

/-- What the refill of the challenge assumes on the helper and on the calldata, for a function P on
    states of 25 lanes. -/
structure PermEnv (E : Env3) (helper : Nat) (P : (Nat → Nat) → Nat → Nat) : Prop where
  perm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call helper (encState S) = some (encState (P S))
  lanes : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0

theorem Perm800.permEnv {E : Env3} {H : List Nat → List Nat} {helper : Nat} {P : (Nat → Nat) → Nat → Nat}
    (Y : Perm800 E H helper P) : PermEnv E helper P := ⟨Y.perm, Y.lanes, Y.cdz⟩

theorem sgn8_congr (t t' : Nat → Nat) (h : ∀ a, a < 8 → t a = t' a) : Rec.sgn8 t = Rec.sgn8 t' := by
  unfold Rec.sgn8
  rw [h 0 (by decide), h 1 (by decide), h 2 (by decide), h 3 (by decide), h 4 (by decide), h 5 (by decide),
    h 6 (by decide), h 7 (by decide)]

set_option maxHeartbeats 1000000 in
/-- The challenge stage and the tail when the first 128 candidates of the helper output on c̃ do not
    supply the 49 draws: the host refills the challenge from the tape of n more blocks. -/
theorem stageTail_refill (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 49 207 ((H ct).drop 8)).length ≠ 49)
    (hc : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8 ++ blocks P n (absorb P ct)) = some c) :
    StageTail E key H fw helper sigoff dir ct c := by
  intro z h R mem rds buf hmem hct h48 hfa hfb hz hmask hS
  intro u w1 out m
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem mem (13600 + 32) 48) = some (H ct) := by
    rw [show 13600 + 32 = 13632 from rfl, hct]
    exact X.shake _ (by rw [hctl]; decide)
  -- before the refill
  obtain ⟨MA, mA, RA, hbA, hfA⟩ := Rec.stage_pre E T X.stage (X.host.jd 22409 (by decide)) Y.cdz 13600 fw sigoff helper
    R mem rds m (by decide) (by decide) hmem (H ct) hcall (X.shakeLen _) (X.shakeBytes _) hno
  obtain ⟨bufA, RA4⟩ := reach4_of_reach3 E _ _ buf RA (by intro e; cases e)
  -- the refill
  have e48 : wordAt MA 13600 = 48 := by
    rw [← h48]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (13600 + 32) 48 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  obtain ⟨MB, rdsB, bufB, RB, hbB, hpoly, hfB⟩ := rf_run E impl helper hash fw X.host P helper Y.perm Y.lanes Y.cdz 128
    fw 13600 0x800 sigoff (wordAt mem 64) R MA 136 bufA hbA (by decide) efp (by omega) hfb e48 (H ct)
    (by rw [ect]; exact X.shake _ (by rw [hctl]; decide)) (X.shakeLen _) (X.shakeBytes _) n c (by rw [ect]; exact hc)
  obtain ⟨mB, RB4⟩ := RB mA
  -- the calldata of the kernel: the selector word and the polynomial
  generalize hK : readMem (mstore MB (13600 + 2016) Rec.SEL) (13600 + 2016) 2080 = K
  have hKl : K.length = 2080 := by rw [← hK, rm_length]
  have hKb : ∀ v ∈ K, v < 256 := by rw [← hK]; exact Rec.rm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB)
  have kb : ∀ x, x < 2080 → ((callee K).toEnv.cd x).toNat = mstore MB (13600 + 2016) Rec.SEL (13600 + 2016 + x) := by
    intro x hx
    rw [X.self.cd K, Rec.cdOfL_toNat _ hKb, ← hK, rm_getD _ _ _ _ hx]
  have hsel : Dec.selector (callee K).toEnv.cd = 0xface6501 := by
    have e : cdword (callee K).toEnv.cd 0 = Rec.SEL := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) 0 = Rec.SEL
      apply Rec.wordAt_bytes _ _ _ (by decide)
      intro j hj
      show ((callee K).toEnv.cd (0 + j)).toNat = _
      rw [Nat.zero_add, kb j (by omega), Rec.mstore_in _ _ _ _ hj]
    show wshr 224 (cdword (callee K).toEnv.cd 0) = _
    rw [e]
    decide +kernel
  have hrawcd : ∀ n', n' < 64 → cdword (callee K).toEnv.cd (32 * (n' + 1)) =
      pk (c (4 * n')) (c (4 * n' + 1)) (c (4 * n' + 2)) (c (4 * n' + 3)) := by
    intro n' hn'
    have e : cdword (callee K).toEnv.cd (32 * (n' + 1)) = wordN 32 MB (13600 + 2048 + 32 * n') := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) (32 * (n' + 1)) = _
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      show ((callee K).toEnv.cd (32 * (n' + 1) + i)).toNat = MB (13600 + 2048 + 32 * n' + i)
      rw [kb _ (by omega), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
        show 13600 + 2016 + (32 * (n' + 1) + i) = 13600 + 2048 + 32 * n' + i by omega]
    have l : ∀ t, t < 4 → wordN 8 MB (13600 + 2048 + 32 * n' + 8 * t) = c (4 * n' + (3 - t)) := by
      intro t ht
      have := hpoly (4 * n' + t) (by omega)
      rw [show 13600 + 2048 + 8 * (4 * n' + t) = 13600 + 2048 + 32 * n' + 8 * t by omega] at this
      rw [this]
      show c (lane (4 * n' + t)) = _
      rw [lane_quad _ (by omega), show (4 * n' + t) / 4 = n' by omega, show (4 * n' + t) % 4 = t by omega]
    have l0 : wordN 8 MB (13600 + 2048 + 32 * n') = c (4 * n' + 3) := l 0 (by decide)
    have l1 : wordN 8 MB (13600 + 2048 + 32 * n' + 8 * 1) = c (4 * n' + 2) := l 1 (by decide)
    have l2 : wordN 8 MB (13600 + 2048 + 32 * n' + 8 * 2) = c (4 * n' + 1) := l 2 (by decide)
    have l3 : wordN 8 MB (13600 + 2048 + 32 * n' + 8 * 3) = c (4 * n') := l 3 (by decide)
    rw [e, show (32 : Nat) = 8 + (8 + (8 + 8)) from rfl, wordN_add, wordN_add, wordN_add, l0,
      show 13600 + 2048 + 32 * n' + 8 = 13600 + 2048 + 32 * n' + 8 * 1 from rfl, l1,
      show 13600 + 2048 + 32 * n' + 8 * 1 + 8 = 13600 + 2048 + 32 * n' + 8 * 2 from rfl, l2,
      show 13600 + 2048 + 32 * n' + 8 * 2 + 8 = 13600 + 2048 + 32 * n' + 8 * 3 from rfl, l3]
    unfold pk
    omega
  obtain ⟨Bk, mk, hBk, hok⟩ := Dec.dfq65x2_raw (callee K) (X.self.code K).disp (hraw K) hsel
    (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide)
    c (fun k _ => sample_lt _ _ c hc k) hrawcd (fun _ => 0) 0
  obtain ⟨hcall2, hb2⟩ := X.self.ret K Bk mk hBk
  -- the call and the stores of the tail
  obtain ⟨MC, mC, RC, hbC, e44, e76, e08, e40, hblkC, hfC⟩ := Rec.stage_post E T X.tLt X.stage 13600 fw sigoff helper R
    MB rdsB mB (by decide) (by decide) h3 X.host.helperLt hbB Bk (by rw [hK]; exact hcall2) hok.1 hb2
  obtain ⟨bufC, RC4⟩ := reach4_of_reach3 E _ _ bufB RC (by intro e; cases e)
  -- the tail
  have eB : readMem MC 13600 2048 = Bk := rm_of_getD _ _ _ _ hok.1 hblkC
  obtain ⟨pad, hterm⟩ := X.term
  obtain ⟨mT, RT⟩ := Rec.tail_from key z h H E T X.glue X.inv X.gjd sigoff helper R mem X.shake X.shakeLen X.shakeBytes
    c hz hmask (fun I => by rw [hterm I, runCode_term]) dir hS MC mC hbC e44 e76 e08 e40 (by rw [eB]; exact hok)
    (fun a a1 a2 => by
      rw [hfC a (Or.inr a1) (Or.inl a2), hfB a (by omega) (Or.inl (by omega)) (Or.inl (by omega)),
        hfA a (Or.inl (by omega))])
  obtain ⟨bufT, RT4⟩ := reach4_of_reach3 E _ _ bufC RT (by intro e; split at e <;> cases e)
  exact ⟨mT, bufT, reach4_trans RA4 (reach4_trans RB4 (reach4_trans RC4 RT4))⟩

/-- The challenge stage and the tail for the tape of n more blocks: the record when the first block
    supplies the draws, the refill otherwise. -/
theorem stageTail_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l65 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) = some c) :
    StageTail E key H fw helper sigoff dir ct c := by
  have e1 : sgnOf (tapeN H P n ct) = sgnOf (H ct) :=
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) :=
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  rw [e1, e2] at hc
  by_cases hno : (accepted 49 207 ((H ct).drop 8)).length = 49
  · exact stageTail_rec key H E impl helper hash fw T callee addr dir X sigoff h3 ct c
      (sample_first _ _ _ (fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)) c hno hc)
  · exact stageTail_refill key H E impl helper hash fw T callee addr dir X P Y hraw sigoff h3 ct n c hno hc

end MLDSA.KS.Host
