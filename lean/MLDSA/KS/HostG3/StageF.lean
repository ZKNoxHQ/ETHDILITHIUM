/- SPDX-License-Identifier: MIT
   L4c: the challenge stage and the tail of DFQ65G3 for any free pointer in [17632, 2^32) (`StageTailG3F`),
   as the path of a transcript of 800 bytes leaves it (0x5610 + 800). Same proofs as `stageTail_recG3`,
   `stageTail_refillG3`, `stageTail_nG3`, which take the free pointer 0x5610. -/
import MLDSA.KS.HostG3.Refill

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (B1 B2 b1_ok b2_ok segR byteR record_ok RecOK SEL M3a M4a M3b
  M4b M8 C0 C1 C2 C3 wadd_small mstore_lt mstore_in wordAt_mstore wordAt_congr
  wordAt_bytes bt_wordAt rm_lt cdOfL_toNat getD_drop lst lst_congr lst_of_list st3_call st3_rdsize
  wm_lt lst_length accepted_zeros ZInv zinv_step zinv_init split24 flg_zero linv_len accepted_take pend accepted_zero sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.Ball (lane)

set_option maxHeartbeats 1600000 in

/-- `StageTailG3x` for any free pointer in [17632, 2^32). -/
def StageTailG3F (E : Env3) (key : Key) (H : List Nat → List Nat) (helper sigoff : Nat) (dir : Nat → List UInt8)
    (ct : List Nat) (c : Nat → Nat) : Prop :=
  ∀ (z : Nat → Poly) (h : Rows) (x5 : Nat) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (∀ a, mem a < 256) → readMem mem 13568 48 = ct → wordAt mem 13536 = 48 → 17632 ≤ wordAt mem 64 → wordAt mem 64 < 2^32 →
    (∀ j, j < 5 → BlockOK (z j) (readMem mem (3296 + 2048 * j) 2048)) →
    (∀ r, r < 6 → ∀ k, k < 256 → (wordAt mem (3104 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ k, k < 2 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * k)) I = runCode (slabCode key 2 k ++ dir k) I) →
    let u : Nat → Poly := fun j => if j < 5 then z j else c
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem mem 2464 64 ++ w1)
    RunEnd E ⟨61846, 13536 :: sigoff :: helper :: x5 :: R, mem, rds⟩ buf
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sigoff 32 = out.take 32 ∧
            readMem (fun a => (E.toEnv.cd a).toNat) (sigoff + 16) 32 = (out.drop 16).take 32
          then readMem mem 2272 32 else readMem mem 2304 32))

/-- The stage when the first 128 candidates of the helper output on c̃ supply the 49 draws, for any free
    pointer. -/
theorem stageTail_recG3F (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8) = some c) :
    StageTailG3F E key H helper sigoff dir ct c := by
  intro z h x5 R mem rds buf hmem hct _ _ _ hz hmask hS
  exact end_of_reach3 E _ buf _ (by intro e; split at e <;> cases e) (fun m =>
    stage_tailG3 key z h H E impl helper X.host X.jt X.glue X.inv X.gjd sigoff (x5 :: R) mem rds m h3 hmem X.shake
      X.shakeLen X.shakeBytes c (by rw [hct]; exact hc) callee
      (fun K => ⟨X.self.cd K, X.self.size K, (X.self.code K).disp, (X.self.code K).code⟩) X.self.ret hz hmask
      X.term dir hS)

set_option maxHeartbeats 1000000 in
/-- The challenge stage and the tail of DFQ65G3 when the first 128 candidates of the helper output on c̃
    do not supply the 49 draws: the host refills the challenge from the tape of n more blocks of the
    sponge of P (`Host.stageTail_refill` for DFQ65X2). -/
theorem stageTail_refillG3F (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 49 207 ((H ct).drop 8)).length ≠ 49)
    (hc : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8 ++ blocks P n (absorb P ct)) = some c) :
    StageTailG3F E key H helper sigoff dir ct c := by
  intro z h x5 R mem rds buf hmem hct h48 hfp hfp' hz hmask hS
  intro u w1 out m
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem (mstore mem 13536 markG) 13536 80) = some (H ct) := by
    rw [show (80 : Nat) = 32 + 48 from rfl, rm_mark3, hct]
    exact X.shake _
  -- before the refill
  obtain ⟨MA, mA, RA, hbA, hfA⟩ := stage_preG3 E impl helper X.host Y.cdz 13536 sigoff (x5 :: R) mem rds m
    (by decide) (by decide) hmem h48 (H ct) hcall (X.shakeLen _) (X.shakeBytes _) hno
  obtain ⟨bufA, RA4⟩ := reach4_of_reach3 E _ _ buf RA (by intro e; cases e)
  -- the refill
  have e48 : wordAt MA 13536 = 48 := by
    rw [← h48]
    exact wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (13536 + 32) 48 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  obtain ⟨MB, rdsB, bufB, RB, hbB, hpoly, hfB⟩ := rf_runG3 E impl helper X.host P helper Y.perm Y.lanes Y.cdz 128
    13536 0x800 sigoff x5 (wordAt mem 64) R MA 136 bufA hbA (by decide) efp (by omega) (by omega) e48 (H ct)
    (by rw [ect]; exact X.shake _) (X.shakeLen _) (X.shakeBytes _) n c (by rw [ect]; exact hc)
  obtain ⟨mB, RB4⟩ := RB mA
  -- the calldata of the kernel: the selector word and the polynomial
  generalize hK : readMem (mstore MB (13536 + 2016) SEL) (13536 + 2016) 2080 = K
  have hKl : K.length = 2080 := by rw [← hK, rm_length]
  have hKb : ∀ v ∈ K, v < 256 := by rw [← hK]; exact rm_lt _ _ _ (mstore_lt _ _ _ hbB)
  have kb : ∀ x, x < 2080 → ((callee K).toEnv.cd x).toNat = mstore MB (13536 + 2016) SEL (13536 + 2016 + x) := by
    intro x hx
    rw [X.self.cd K, cdOfL_toNat _ hKb, ← hK, rm_getD _ _ _ _ hx]
  have hsel : Dec.selector (callee K).toEnv.cd = 0xface6501 := by
    have e : cdword (callee K).toEnv.cd 0 = SEL := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) 0 = SEL
      apply wordAt_bytes _ _ _ (by decide)
      intro j hj
      show ((callee K).toEnv.cd (0 + j)).toNat = _
      rw [Nat.zero_add, kb j (by omega), mstore_in _ _ _ _ hj]
    show wshr 224 (cdword (callee K).toEnv.cd 0) = _
    rw [e]
    decide +kernel
  have hrawcd : ∀ n', n' < 64 → cdword (callee K).toEnv.cd (32 * (n' + 1)) =
      pk (c (4 * n')) (c (4 * n' + 1)) (c (4 * n' + 2)) (c (4 * n' + 3)) := by
    intro n' hn'
    have e : cdword (callee K).toEnv.cd (32 * (n' + 1)) = wordN 32 MB (13536 + 2048 + 32 * n') := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) (32 * (n' + 1)) = _
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      show ((callee K).toEnv.cd (32 * (n' + 1) + i)).toNat = MB (13536 + 2048 + 32 * n' + i)
      rw [kb _ (by omega), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
        show 13536 + 2016 + (32 * (n' + 1) + i) = 13536 + 2048 + 32 * n' + i by omega]
    have l : ∀ t, t < 4 → wordN 8 MB (13536 + 2048 + 32 * n' + 8 * t) = c (4 * n' + (3 - t)) := by
      intro t ht
      have := hpoly (4 * n' + t) (by omega)
      rw [show 13536 + 2048 + 8 * (4 * n' + t) = 13536 + 2048 + 32 * n' + 8 * t by omega] at this
      rw [this]
      show c (lane (4 * n' + t)) = _
      rw [lane_quad _ (by omega), show (4 * n' + t) / 4 = n' by omega, show (4 * n' + t) % 4 = t by omega]
    have l0 : wordN 8 MB (13536 + 2048 + 32 * n') = c (4 * n' + 3) := l 0 (by decide)
    have l1 : wordN 8 MB (13536 + 2048 + 32 * n' + 8 * 1) = c (4 * n' + 2) := l 1 (by decide)
    have l2 : wordN 8 MB (13536 + 2048 + 32 * n' + 8 * 2) = c (4 * n' + 1) := l 2 (by decide)
    have l3 : wordN 8 MB (13536 + 2048 + 32 * n' + 8 * 3) = c (4 * n') := l 3 (by decide)
    rw [e, show (32 : Nat) = 8 + (8 + (8 + 8)) from rfl, wordN_add, wordN_add, wordN_add, l0,
      show 13536 + 2048 + 32 * n' + 8 = 13536 + 2048 + 32 * n' + 8 * 1 from rfl, l1,
      show 13536 + 2048 + 32 * n' + 8 * 1 + 8 = 13536 + 2048 + 32 * n' + 8 * 2 from rfl, l2,
      show 13536 + 2048 + 32 * n' + 8 * 2 + 8 = 13536 + 2048 + 32 * n' + 8 * 3 from rfl, l3]
    unfold pk
    omega
  obtain ⟨Bk, mk, hBk, hok⟩ := Deep.dfq65g3_raw (callee K) (X.self.code K).disp (hraw K) hsel
    (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide)
    c (fun k _ => sample_lt _ _ c hc k) hrawcd (fun _ => 0) 0
  obtain ⟨hcall2, hb2⟩ := X.self.ret K Bk mk hBk
  -- the call and the stores of the tail
  obtain ⟨MC, mC, RC, hbC, e44, e76, e08, e40, hblkC, hfC⟩ := stage_postG3 E impl helper X.host X.jt 13536 sigoff
    (x5 :: R) MB rdsB mB (by decide) (by decide) h3 X.host.helperLt hbB Bk (by rw [hK]; exact hcall2) hok.1 hb2
  obtain ⟨bufC, RC4⟩ := reach4_of_reach3 E _ _ bufB RC (by intro e; cases e)
  -- the tail
  have eB : readMem MC 13536 2048 = Bk := rm_of_getD _ _ _ _ hok.1 hblkC
  obtain ⟨mT, RT⟩ := tail_fromG3 key z h H E X.glue X.inv X.gjd sigoff helper (x5 :: R) mem X.shake X.shakeLen
    X.shakeBytes c hz hmask X.term dir hS MC mC hbC e44 e76 e08 e40 (by rw [eB]; exact hok)
    (fun a a1 a2 => by
      rw [hfC a (Or.inr a1) (Or.inl a2), hfB a (by omega) (Or.inl (by omega)) (Or.inl (by omega)),
        hfA a (Or.inl (by omega))])
  obtain ⟨bufT, RT4⟩ := reach4_of_reach3 E _ _ bufC RT (by intro e; split at e <;> cases e)
  exact ⟨mT, bufT, reach4_trans RA4 (reach4_trans RB4 (reach4_trans RC4 RT4))⟩

/-- The challenge stage and the tail of DFQ65G3 for the tape of n more blocks: the record when the
    first block supplies the draws, the refill otherwise. -/
theorem stageTail_nG3F (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l65 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) = some c) :
    StageTailG3F E key H helper sigoff dir ct c := by
  have e1 : sgnOf (tapeN H P n ct) = sgnOf (H ct) :=
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) :=
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  rw [e1, e2] at hc
  by_cases hno : (accepted 49 207 ((H ct).drop 8)).length = 49
  · exact stageTail_recG3F key H E impl helper callee addr dir X sigoff h3 ct c
      (sample_first _ _ _ (fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)) c hno hc)
  · exact stageTail_refillG3F key H E impl helper callee addr dir X P Y hraw sigoff h3 ct n c hno hc

end MLDSA.KS.Host
