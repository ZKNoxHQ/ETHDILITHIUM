/- SPDX-License-Identifier: MIT
   L16m: **the tail after the refill (2048-byte raw mode) for any transcript**: L16j's `tail_refill` with the host
   memory as the hypotheses `HMem` (L16m/TailG.lean), any context in µ, any reply words, any stack below. -/
import L16j.TailSpecR
import L16m.TailG

set_option autoImplicit false

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Host
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_cases44 fields44 cmp32)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (MARK hOf)
open L16g.T (rowW invMem finIn finMem tailReply finAddr word_congr)
open L16h
open L16j
open L16i (HelperCallM)

set_option maxHeartbeats 4000000 in
/-- **The tail after the refill for any transcript.** From 19049 with the memory that the refill leaves (the host
    memory `HMem` on [96, 0x33f8) outside the record words and the length word of c̃, the size 2048, the helper and the
    first word of c̃, the challenge c in the lanes at 0x34c0), for any XOF X whose hash is the helper's and whose
    challenge on c̃ is c, the run returns the word of the verdict of `coreNoble .l44 X … ctx`. -/
theorem tail_refillG (E : Env3) (xs : Nat → Nat) (helper : Nat) (Hm : List Nat → List Nat) (key : Key)
    (TC : L16g.T.TCode E) (C44 : L16b.Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (HM : HelperCallM E helper Hm) (KC : KeyCall E (E.sload 0) key)
    (sg : Nat) (hsg : sg < 2 ^ 64) (msg sig ctx : Bytes) (hs : SigAt E.toEnv.cd sg sig)
    (hl : sig.length = 2420) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some hr)
    (B : List Nat) (hBl : B.length = 128) (hBb : ∀ v ∈ B, v < 256)
    (hBw : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (okw failw : Nat) (hok : okw < 2 ^ 256) (hfw : failw < 2 ^ 256)
    (M0 : Nat → Nat) (HM0 : HMem E sg B okw failw (muOf Hm key ctx msg) M0)
    (X : Xof) (hXh : ∀ I n, X.hash I n = (xofOf (hOf Hm)).hash I n) (b : Bool)
    (hb : coreNoble .l44 X key msg sig ctx = some b) (c : Nat → Nat)
    (hc : sampleNoble .l44 (signs (X.ball (sig.take 32))) (draws (X.ball (sig.take 32))) = some c)
    (M : Nat → Nat) (hMb : ∀ a, M a < 256)
    (hMH : ∀ a, 96 ≤ a → a < 0x33f8 → (a < 0x860 ∨ 0x8c0 ≤ a) → (a < 0xcc0 ∨ 0xce0 ≤ a) → M a = M0 a)
    (hsz : wordAt M 0x860 = 2048) (hhlp : wordAt M 0x880 = helper)
    (hct0 : wordAt M 0x8a0 = cdword E.toEnv.cd sg)
    (hP : PolyAt M 0x34c0 (fun k => c (Ball.lane k))) (R : List Nat) (rds : Nat) (buf : List Nat) :
    RunEnd5 E xs ⟨19049, R, M, rds⟩ buf (.ret (vword okw failw b)) := by
  -- the helper on the input of the final call (marked)
  have HFl : ∀ W, (Hm (finIn W)).length = 136 := fun W => by rw [finIn_eq]; exact HM.len _
  have HFb : ∀ W, ∀ v ∈ Hm (finIn W), v < 256 := fun W => by rw [finIn_eq]; exact HM.bytes _
  have HFc : ∀ W, E.toEnv.call helper (finIn W) = some (Hm (finIn W)) := fun W => by
    have hl : (finIn W).length = 864 := rm_length _ _ _
    rw [finIn_eq, List.length_append, wordBytes_length] at hl
    rw [finIn_eq]
    exact HM.call _ (by omega)
  obtain ⟨w, D, M4, f3, hg, hD, hE, hfr, hb4, hres, Rf, Rk⟩ := tail_runR E TC C44 CI M
    R buf rds hMb
    (fun x h1 h2 => by
      rw [hMH x (by omega) (by omega) (Or.inl (by omega)) (Or.inl (by omega)),
        HM0.zero x (by omega) (by omega)])
    hsz
  -- M4 below the columns is M
  have hM4 : ∀ x, 213 ≤ x → x < 3264 → M4 x = M x := fun x h1 h2 => hfr x (Or.inr h1) (Or.inl h2)
  -- the responses
  have hDb : ∀ r, r < 4 → ∀ i, i < 576 → D r (10912 + i) = (((sig.drop 32).take 2304).getD (576 * r + i) 0).toNat := by
    intro r hr4 i hi
    rw [hD r hr4 i hi, show 10912 + 576 * r + i = 10912 + (576 * r + i) by omega,
      hMH _ (by omega) (by omega) (Or.inr (by omega)) (Or.inr (by omega)), HM0.z _ (by omega),
      getD_take' _ _ _ _ (by omega), getD_drop', show sg + 32 + (576 * r + i) = sg + (32 + (576 * r + i)) by omega,
      hs _ (by omega)]
  have hG := guard_good w D ((sig.drop 32).take 2304) hg hDb
  rw [← fields44 sig] at hG
  have hn' : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr := by
    rw [← kHint44_idx _ _ sig hl hs, ← kHint44_cnt _ _ sig hl hs]; exact hn
  rcases core_cases44 _ key msg sig ctx b hb with ⟨hl', -⟩ | ⟨-, hn0, -⟩ | ⟨-, -, hgf, rfl⟩ |
      ⟨-, hr', c', hn1, hgt, hc', rfl⟩
  · exact absurd hl hl'
  · rw [hn'] at hn0; cases hn0
  · -- the guard rejects
    have hne : L16b.guardVal (L16b.accAfter w 0) (L16b.accAfter w 1) (L16b.accAfter w 2) (L16b.accAfter w 3) ≠ 0 :=
      fun h => by rw [hG.mp h] at hgf; cases hgf
    have eF : wordAt M4 2304 = failw := by
      rw [word_congr M4 M0 2304 (fun x h1 h2 => by
        rw [hM4 x (by omega) (by omega), hMH x (by omega) (by omega) (Or.inr (by omega)) (Or.inl (by omega))])]
      exact word_of_rm _ _ _ hfw HM0.fail
    have e : L16b.failReply M4 = vword okw failw false := by
      unfold L16b.failReply
      rw [eF, reply_eq]
      rfl
    rw [← e]
    exact end5_of_end E xs (by intro e; cases e) (Rf hne)
  -- the guard accepts
  have ehr : hr' = hr := Option.some.inj (hn1.symm.trans hn')
  rw [ehr]
  have hguard := hG.mpr hgt
  -- the challenge
  have ecc : c' = c := Option.some.inj (hc'.symm.trans hc)
  rw [ecc, hXh, hXh]
  have hcq : ∀ k, c k < q := sample_lt _ _ c hc
  have hP4 : PolyAt M4 0x34c0 (fun k => c (Ball.lane k)) :=
    poly_frame M M4 0x34c0 _ hP (fun x h1 h2 => hfr x (Or.inr (by omega)) (Or.inr (by omega)))
  have h04 : ∀ i, i < 4 → M4 (252 + i) = 0 := fun i hi => by
    rw [hM4 _ (by omega) (by omega), hMH _ (by omega) (by omega) (Or.inl (by omega)) (Or.inl (by omega)),
      HM0.zero _ (by omega) (by omega)]
  have hf4 : ∀ v, v < 64 → L16g.T.ldW (rawMem M4) v = L16a.xword (L16f.fW (fields .l44 sig) c 4) v := by
    intro v hv
    rw [ldW_raw M4 hb4 c hP4 hcq h04 v hv]
    congr 1
    funext k
    unfold L16f.fW
    rw [if_neg (by decide), Nat.mod_eq_of_lt (hcq k)]
  have kMem_lo : ∀ x, 2080 ≤ x → x < 11456 → kMemR f3 M4 x = M4 x := fun x h1 h2 => by
    unfold kMemR
    rw [L16g.T.colSt_out _ _ _ _ (Or.inl (by omega)), rawMem_out M4 hb4 c hP4 hcq x (Or.inr (by omega))]
  -- the five inputs of the forward kernel
  have hfj : ∀ j, j < 4 → ∀ k, k < 256 → L16b.liftF (D j) k = L16f.fW (fields .l44 sig) c j k := by
    intro j hj k hk
    rw [liftF_field (D j) _ j (hDb j hj) k hk]
    unfold L16f.fW
    rw [if_pos hj]
    rfl
  have hcol : ∀ j n, j < 5 → n < 64 → wordAt (kMemR f3 M4) (3264 + 2048 * j + 32 * n) =
      L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n := by
    intro j n hj hn
    by_cases h4 : j < 4
    · rw [word_congr (kMemR f3 M4) M4 _ (fun x h1 h2 => kMem_lo x (by omega) (by omega)), hE j n h4 hn,
        fwdE_b, xword_b]
      exact fwdE_congr _ _ (fun v hv => xword_congr _ _ (hfj j h4) v hv) n
    · obtain rfl : j = 4 := by omega
      have hv : fCR f3 M4 (.v (L16b.fwdE.getD n 0)) = L16a.fwdE (L16g.T.ldW (rawMem M4)) n := by
        rw [← fwdE_b]; exact fwdVal_out _ _ n hn
      unfold kMemR
      rw [L16g.T.colSt_word _ 4 _ n hn (by rw [hv]; exact phaseU_lt _), hv]
      exact fwdE_congr _ _ hf4 n
  -- the call of the key contract
  have hkb : ∀ x, kMemR f3 M4 x < 256 := fun x => by
    unfold kMemR; exact L16g.T.colSt_lt _ (rawMem_lt M4 hb4 c hP4 hcq) 4 _ x
  have hroot : wordAt (kMemR f3 M4) 0x920 = E.sload 0 := by
    rw [word_congr _ M0 _ (fun x h1 h2 => by
      rw [kMem_lo x (by omega) (by omega), hM4 x (by omega) (by omega),
        hMH x (by omega) (by omega) (Or.inr (by omega)) (Or.inl (by omega))])]
    exact HM0.root
  obtain ⟨out1, hc1, hl1, hb1, hw1⟩ := KC.call (readMem (kMemR f3 M4) 0xcc0 0x2800)
    (Rec.rm_lt _ _ _ hkb) (rm_length _ _ _)
  -- the memory after the key contract
  have hW0 : ∀ x, 2080 ≤ x → x < 3264 → kOutR f3 M4 out1 x = M x := fun x h1 h2 => by
    unfold kOutR
    rw [wm_out _ _ _ _ (Or.inl (by omega)), kMem_lo x h1 (by omega), hM4 x (by omega) h2]
  have hW0b : ∀ x, kOutR f3 M4 out1 x < 256 := fun x =>
    L16g.T.writeMem_lt' _ hkb _ _ (take_lt _ _ hb1) x
  have hKin : ∀ j n, j < 5 → n < 64 →
      wordAt (fun x => (readMem (kMemR f3 M4) 0xcc0 0x2800).getD x 0) (2048 * j + 32 * n) =
        L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n := by
    intro j n hj hn
    rw [← hcol j n hj hn]
    apply word_shift_congr
    intro t ht
    show (readMem (kMemR f3 M4) 0xcc0 0x2800).getD (2048 * j + 32 * n + t) 0 = _
    rw [rm_getD _ _ _ _ (by omega)]
    congr 1
    omega
  -- the rows
  have hrow : ∀ i, i < 4 →
      (List.range 192).map (fun d => UInt8.ofNat (rowB (kOutR f3 M4 out1) i d)) =
        nobleRow .l44 key (responseN .l44 (fields .l44 sig)) (transformN false c) hr i := by
    intro i hi
    have hDi : ∀ idx, idx < 64 → L16c.Dw (rowW (kOutR f3 M4 out1) i) idx =
        L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n)
          (fun n i j => L16a.slabConst (L16a.fromNtt (L16f.keyHat key i j) n) n) i idx := by
      intro idx hidx
      show wordAt (rowW (kOutR f3 M4 out1) i) (3264 + 32 * idx) = _
      have e : wordAt (rowW (kOutR f3 M4 out1) i) (3264 + 32 * idx) = wordAt (fun x => out1.getD x 0) (2048 * i + 32 * idx) := by
        apply word_shift_congr
        intro t ht
        rw [show 3264 + 32 * idx + t = 3264 + (32 * idx + t) by omega, rowW_zs _ _ _ (by omega) (by omega)]
        unfold kOutR
        rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hl1]; omega), getD_take' _ _ _ _ (by omega)]
        congr 1
        omega
      rw [e, hw1 i idx hi hidx]
      exact slabOut_congr _ _ _ hKin i idx
    have hMw : maskW (kOutR f3 M4 out1) i = wordN 32 (fun x => B.getD x 0) (32 * i) := by
      show wordAt (rowW (kOutR f3 M4 out1) i) (3136 + 32 * i) = _
      rw [word_congr _ (kOutR f3 M4 out1) _ (fun x h1 h2 => rowW_mid _ _ _ (by omega) (Or.inr ⟨by omega, by omega⟩)),
        word_congr _ M0 _ (fun x h1 h2 => by
          rw [hW0 x (by omega) (by omega), hMH x (by omega) (by omega) (Or.inr (by omega)) (Or.inl (by omega))]),
        ← wordAt_eq]
      apply word_shift_congr
      intro t ht
      rw [show 3136 + 32 * i + t = 3136 + (32 * i + t) by omega, HM0.hB _ (by omega)]
    have R := L16f.row_nobleRow key (fields .l44 sig) c hr i (L16f.fW (fields .l44 sig) c) (L16f.fW_le _ c)
      (L16f.fW_z _ c) (L16f.fW_c _ c) (rowW (kOutR f3 M4 out1) i) hDi (maskW (kOutR f3 M4 out1) i)
      (Rec.wordAt_lt _ _ (rowW_lt _ hW0b i))
      (fun k hk => by rw [hMw]; exact hBw i hi k)
    rw [← R]
    rfl
  have hrows : (List.range 4).flatMap (fun i => (List.range 192).map (rowB (kOutR f3 M4 out1) i)) =
      (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat := by
    rw [L16f.wN_rows, List.map_flatMap, flat4, flat4]
    rw [map_rowB _ (rowB_lt _ hW0b 0), map_rowB _ (rowB_lt _ hW0b 1), map_rowB _ (rowB_lt _ hW0b 2),
      map_rowB _ (rowB_lt _ hW0b 3), hrow 0 (by decide), hrow 1 (by decide), hrow 2 (by decide), hrow 3 (by decide)]
  -- µ
  have hmu : readMem (kOutR f3 M4 out1) 0x980 64 =
      ((xofOf (hOf Hm)).hash (msgN key.tr ctx msg) 64).map UInt8.toNat := by
    show _ = muOf Hm key ctx msg
    rw [← HM0.mu]
    exact rm_ext _ _ _ _ _ (fun t ht => by
      rw [hW0 _ (by omega) (by omega), hMH _ (by omega) (by omega) (Or.inr (by omega)) (Or.inl (by omega))])
  have hfin : finIn (kOutR f3 M4 out1) = wordBytes MARK ++ (((xofOf (hOf Hm)).hash (msgN key.tr ctx msg) 64 ++
      wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat) := by
    rw [finIn_eq, hmu, hrows, List.map_append]
  -- the final call of the helper
  have hfa : finAddr (kOutR f3 M4 out1) = helper := by
    show wordAt (finG (kOutR f3 M4 out1)) 0x880 = helper
    rw [word_congr _ M _ (fun x h1 h2 => by
      rw [finG_lo _ x (by omega) (by omega) (Or.inl (by omega)), hW0 x (by omega) (by omega)]), hhlp]
  have R := Rk hguard out1 (Hm (finIn (kOutR f3 M4 out1))) (by rw [hroot]; exact hc1) hl1
    (by rw [hfa]; exact HFc _) (HFl _)
  -- the reply
  generalize hW : kOutR f3 M4 out1 = W0 at hW0 hfin R
  generalize hout2 : Hm (finIn W0) = out2 at R
  have hl2 : out2.length = 136 := by rw [← hout2]; exact HFl _
  have hb2 : ∀ v ∈ out2, v < 256 := by rw [← hout2]; exact HFb _
  have hFM : ∀ x, 2080 ≤ x → x < 2400 → finMem W0 out2 x = M x := fun x h1 h2 => by
    rw [finMem_lo out2 W0 x (by omega) (by omega) (Or.inl h2), hW0 x h1 (by omega)]
  have hok : wordAt (finMem W0 out2) 0x8e0 = okw := by
    rw [word_congr _ M0 _ (fun x h1 h2 => by
      rw [hFM x (by omega) (by omega), hMH x (by omega) (by omega) (Or.inr (by omega)) (Or.inl (by omega))])]
    exact word_of_rm _ _ _ hok HM0.ok
  have hfail : wordAt (finMem W0 out2) 0x900 = failw := by
    rw [word_congr _ M0 _ (fun x h1 h2 => by
      rw [hFM x (by omega) (by omega), hMH x (by omega) (by omega) (Or.inr (by omega)) (Or.inl (by omega))])]
    exact word_of_rm _ _ _ hfw HM0.fail
  have hct : wordAt (finMem W0 out2) 0x8a0 = wordAt (fun a => (E.toEnv.cd a).toNat) sg := by
    rw [word_congr _ M _ (fun x h1 h2 => hFM x (by omega) (by omega)), hct0]
    rfl
  have h0 : wordAt (finMem W0 out2) 0 = wordAt (fun x => out2.getD x 0) 0 := by
    apply Rec.wordAt_congr
    intro j hj
    show writeMem _ 0 (List.take 32 out2) (0 + j) = _
    rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hl2]; omega), getD_take' _ _ _ _ (by omega)]
    rfl
  have hcmp : wordAt (fun x => out2.getD x 0) 0 = wordAt (fun a => (E.toEnv.cd a).toNat) sg ↔
      sig.take 32 = (out2.take 32).map UInt8.ofNat := by
    rw [word_eq_bytes _ _ _ _ (Rec.getD_lt out2 hb2) (fun x => UInt8.toNat_lt _)]
    rw [← cmp32 sig (by omega) out2 (by omega) hb2 (fun a => (E.toEnv.cd a).toNat) sg
      (fun i hi => by show (E.toEnv.cd (sg + i)).toNat = _; rw [hs i (by omega)]),
      rm_eq_iff _ _ _ _ (by rw [List.length_take]; omega)]
    constructor
    · intro h j hj
      rw [getD_take' _ _ _ _ hj]
      exact (h j hj).symm.trans (by rw [Nat.zero_add])
    · intro h j hj
      rw [Nat.zero_add]
      exact ((h j hj).trans (getD_take' _ _ _ _ hj)).symm
  have hhash : (xofOf (hOf Hm)).hash ((xofOf (hOf Hm)).hash (msgN key.tr ctx msg) 64 ++
      wN .l44 key (fields .l44 sig) hr c) 32 = (out2.take 32).map UInt8.ofNat := by
    rw [← hout2, hfin]; rfl
  rw [hhash]
  have e : tailReply W0 out2 = vword okw failw (decide (sig.take 32 = (out2.take 32).map UInt8.ofNat)) := by
    show readMem (mstore (finMem W0 out2) 0 _) 0 32 = _
    rw [reply_eq, h0, hct]
    by_cases hq : sig.take 32 = (out2.take 32).map UInt8.ofNat
    · rw [if_pos (hcmp.mpr hq), hok, decide_eq_true hq]; rfl
    · rw [if_neg (fun h => hq (hcmp.mp h)), hfail, decide_eq_false hq]; rfl
  rw [← e]
  exact end5_of_end E xs (by intro e; cases e) R

end L16m
