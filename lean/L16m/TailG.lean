/- SPDX-License-Identifier: MIT
   L16m: **the tail of DFS44G3 / DFS44G3C for any transcript** (first-block branch).

   L16k's `tailSpec_ofM` proves L16d's `TailSpec`, which is stated over L16d's `hostMem`: the memory that
   `verify(bytes,bytes32,bytes)` leaves (98-byte transcript, reply words of the wallet interface). The tail reads
   only some places of that memory. `HMem` lists them: the zero area [96, 2048), z at 10912, the hint words at
   3136, µ (64 bytes at 0x980), c̃ at 0xce0, the two reply words at 2272 / 2304, the root address at 0x920.
   `tail_gen` is L16k's proof with these places as hypotheses, any context `ctx` in µ = H(tr ‖ 0 ‖ |ctx| ‖ ctx ‖ msg),
   any reply words and any stack below the tail's own: the verdict b of `coreNoble .l44 … ctx` is returned as the
   word `vword okw failw b` (`verdict b` for verify3, `verdictC b` for verify4). -/
import L16k.TailM

set_option autoImplicit false

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Host
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_cases44 fields44 cmp32)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (AtTail MARK hOf)
open L16g.T (kMem kOut fC rowW invMem finIn finMem tailReply finAddr word_congr)
open L16h

/-- The reply word of a verdict, for the two reply words of an entry. -/
def vword (okw failw : Nat) (b : Bool) : List Nat := wordBytes (if b = true then okw else failw)

theorem vword_verdict (b : Bool) : vword OKW FAILW b = verdict b := rfl
theorem vword_verdictC (b : Bool) : vword 1 0 b = verdictC b := rfl

/-- The answer of the helper on the marker word and c̃. -/
abbrev ctOut (Hm : List Nat → List Nat) (sig : Bytes) : List Nat := Hm (wordBytes MARK ++ (sig.take 32).map UInt8.toNat)

/-- **What the tail reads in the memory of the host** at the challenge stage: bytes, the zero area, z, the hint
    words B, µ, c̃, the two reply words and the root address. -/
structure HMem (E : Env3) (sg : Nat) (B : List Nat) (okw failw : Nat) (mu : List Nat) (M0 : Nat → Nat) : Prop where
  bytes : ∀ a, M0 a < 256
  zero : ∀ a, 96 ≤ a → a < 2048 → M0 a = 0
  z : ∀ i, i < 2304 → M0 (10912 + i) = (E.toEnv.cd (sg + 32 + i)).toNat
  hB : ∀ t, t < 128 → M0 (3136 + t) = B.getD t 0
  mu : readMem M0 0x980 64 = mu
  ct : ∀ t, t < 32 → M0 (0xce0 + t) = (E.toEnv.cd (sg + t)).toNat
  ok : readMem M0 2272 32 = wordBytes okw
  fail : readMem M0 2304 32 = wordBytes failw
  root : wordAt M0 0x920 = E.sload 0

/-- µ as the base model computes it from the helper: the first 64 bytes of H(tr ‖ 0 ‖ |ctx| ‖ ctx ‖ msg). -/
abbrev muOf (Hm : List Nat → List Nat) (key : Key) (ctx msg : Bytes) : List Nat :=
  ((xofOf (hOf Hm)).hash (msgN key.tr ctx msg) 64).map UInt8.toNat

set_option maxHeartbeats 4000000 in
/-- **The tail for any transcript** (first-block branch): from 19049 with a memory `AtTail` over a host memory
    `HMem`, the frame returns the word of the verdict of `coreNoble .l44` with context `ctx`. -/
theorem tail_gen (E : Env3) (xs : Nat → Nat) (helper : Nat) (Hm : List Nat → List Nat) (key : Key)
    (TC : L16g.T.TCode E) (C44 : L16b.Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (HM : L16i.HelperCallM E helper Hm) (KC : KeyCall E (E.sload 0) key)
    (sg : Nat) (hsg : sg < 2 ^ 64) (msg sig ctx : Bytes) (hs : SigAt E.toEnv.cd sg sig) (hl : sig.length = 2420)
    (hr : Rows) (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg)))
      = some hr)
    (B : List Nat) (hBl : B.length = 128) (hBb : ∀ v ∈ B, v < 256)
    (hBw : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (okw failw : Nat) (hok : okw < 2 ^ 256) (hfw : failw < 2 ^ 256)
    (M0 : Nat → Nat) (HM0 : HMem E sg B okw failw (muOf Hm key ctx msg) M0)
    (b : Bool) (hb : coreNoble .l44 (xofOf (hOf Hm)) key msg sig ctx = some b)
    (M : Nat → Nat) (hT : AtTail E helper sg M0 (ctOut Hm sig) M) (R : List Nat) :
    RunEnd5 E xs ⟨19049, R, M, 136⟩ (ctOut Hm sig) (.ret (vword okw failw b)) := by
  have hMH : ∀ a, (a < 0x860 ∨ 0x8c0 ≤ a) → (a < 0xcc0 ∨ 0xce0 ≤ a) → (a < 0x33f8 ∨ 0x3540 ≤ a) →
      M a = M0 a := hT.frame
  obtain ⟨w, D, M4, f3, hg, hD, hE, hfr, hb4, hres, Rf, Rk⟩ := L16g.T.tail_run E TC C44 CI M
    R (ctOut Hm sig) hT.bytes
    (fun x h1 h2 => by
      rw [hMH x (Or.inl (by omega)) (Or.inl (by omega)) (Or.inl (by omega)),
        HM0.zero x (by omega) (by omega)])
    hT.size
  -- M4 below the columns is M
  have hM4 : ∀ x, 213 ≤ x → x < 3264 → M4 x = M x := fun x h1 h2 => hfr x (Or.inr h1) (Or.inl h2)
  -- the responses
  have hDb : ∀ r, r < 4 → ∀ i, i < 576 → D r (10912 + i) = (((sig.drop 32).take 2304).getD (576 * r + i) 0).toNat := by
    intro r hr4 i hi
    rw [hD r hr4 i hi, show 10912 + 576 * r + i = 10912 + (576 * r + i) by omega,
      hMH _ (Or.inr (by omega)) (Or.inr (by omega)) (Or.inl (by omega)), HM0.z _ (by omega),
      getD_take' _ _ _ _ (by omega), getD_drop', show sg + 32 + (576 * r + i) = sg + (32 + (576 * r + i)) by omega,
      hs _ (by omega)]
  have hG := guard_good w D ((sig.drop 32).take 2304) hg hDb
  rw [← fields44 sig] at hG
  have hn' : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr := by
    rw [← kHint44_idx _ _ sig hl hs, ← kHint44_cnt _ _ sig hl hs]; exact hn
  rcases core_cases44 _ key msg sig ctx b hb with ⟨hl', -⟩ | ⟨-, hn0, -⟩ | ⟨-, -, hgf, rfl⟩ |
      ⟨-, hr', c, hn1, hgt, hc, rfl⟩
  · exact absurd hl hl'
  · rw [hn'] at hn0; cases hn0
  · -- the guard rejects
    have hne : L16b.guardVal (L16b.accAfter w 0) (L16b.accAfter w 1) (L16b.accAfter w 2) (L16b.accAfter w 3) ≠ 0 :=
      fun h => by rw [hG.mp h] at hgf; cases hgf
    have eF : wordAt M4 2304 = failw := by
      rw [word_congr M4 M0 2304 (fun x h1 h2 => by
        rw [hM4 x (by omega) (by omega), hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))])]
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
  obtain ⟨w1, w2, -, -, -, -, hd1, hd2, e1, e2, e3, e4⟩ := hT.draws
  have hball : (xofOf (hOf Hm)).ball (sig.take 32) = (ctOut Hm sig).map UInt8.ofNat := by
    rfl
  rw [hball, signs_of _ (HM.bytes _) (by rw [HM.len]; decide), draws_of _ (HM.bytes _)] at hc
  have hw : ∀ a, 0x34c0 ≤ a → a < 0x3540 → wordAt M4 a = wordAt M a := fun a h1 h2 =>
    word_congr M4 M a (fun x h3 h4 => hfr x (Or.inr (by omega)) (Or.inr (by omega)))
  obtain ⟨hcq, hld⟩ := chal_words M4 (ctOut Hm sig) w1 w2
    (fun a h1 h2 => by
      rw [hM4 a (by omega) (by omega), hMH a (Or.inl (by omega)) (Or.inl (by omega)) (Or.inl (by omega)),
        HM0.zero a (by omega) h2])
    (HM.len _) (HM.bytes _) hd1 hd2
    (by rw [hw _ (by decide) (by decide)]; exact e1) (by rw [hw _ (by decide) (by decide)]; exact e2)
    (by rw [hw _ (by decide) (by decide)]; exact e3) (by rw [hw _ (by decide) (by decide)]; exact e4) c hc
  -- the five inputs of the forward kernel
  have hf4 : ∀ v, v < 64 → L16g.T.ldW (L16g.T.chMem M4) v = L16a.xword (L16f.fW (fields .l44 sig) c 4) v := by
    intro v hv
    rw [hld v hv]
    congr 1
    funext k
    unfold L16f.fW
    rw [if_neg (by decide), Nat.mod_eq_of_lt (hcq k)]
  have hfj : ∀ j, j < 4 → ∀ k, k < 256 → L16b.liftF (D j) k = L16f.fW (fields .l44 sig) c j k := by
    intro j hj k hk
    rw [liftF_field (D j) _ j (hDb j hj) k hk]
    unfold L16f.fW
    rw [if_pos hj]
    rfl
  have hcol : ∀ j n, j < 5 → n < 64 → wordAt (kMem f3 M4) (3264 + 2048 * j + 32 * n) =
      L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n := by
    intro j n hj hn
    by_cases h4 : j < 4
    · rw [word_congr (kMem f3 M4) M4 _ (fun x h1 h2 => kMem_lo f3 M4 x (by omega) (by omega)), hE j n h4 hn,
        fwdE_b, xword_b]
      exact fwdE_congr _ _ (fun v hv => xword_congr _ _ (hfj j h4) v hv) n
    · obtain rfl : j = 4 := by omega
      have hv : fC f3 M4 (.v (L16b.fwdE.getD n 0)) = L16a.fwdE (L16g.T.ldW (L16g.T.chMem M4)) n := by
        rw [← fwdE_b]; exact fwdVal_out _ _ n hn
      unfold L16g.T.kMem
      rw [L16g.T.colSt_word _ 4 _ n hn (by rw [hv]; exact phaseU_lt _), hv]
      exact fwdE_congr _ _ hf4 n
  -- the call of the key contract
  have hkb : ∀ x, kMem f3 M4 x < 256 := fun x => by
    unfold L16g.T.kMem; exact L16g.T.colSt_lt _ (chMem_lt M4 hb4) 4 _ x
  have hroot : wordAt (kMem f3 M4) 0x920 = E.sload 0 := by
    rw [word_congr _ M0 _ (fun x h1 h2 => by
      rw [kMem_lo f3 M4 x (by omega) (by omega), hM4 x (by omega) (by omega),
        hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))])]
    exact HM0.root
  obtain ⟨out1, hc1, hl1, hb1, hw1⟩ := KC.call (readMem (kMem f3 M4) 0xcc0 0x2800)
    (Rec.rm_lt _ _ _ hkb) (rm_length _ _ _)
  -- the memory after the key contract
  have hW0 : ∀ x, 2048 ≤ x → x < 3264 → kOut f3 M4 out1 x = M x := fun x h1 h2 => by
    rw [kOut_lo f3 M4 out1 x h1 h2, hM4 x (by omega) h2]
  have hW0b : ∀ x, kOut f3 M4 out1 x < 256 := fun x =>
    L16g.T.writeMem_lt' _ hkb _ _ (take_lt _ _ hb1) x
  have hKin : ∀ j n, j < 5 → n < 64 →
      wordAt (fun x => (readMem (kMem f3 M4) 0xcc0 0x2800).getD x 0) (2048 * j + 32 * n) =
        L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n := by
    intro j n hj hn
    rw [← hcol j n hj hn]
    apply word_shift_congr
    intro t ht
    show (readMem (kMem f3 M4) 0xcc0 0x2800).getD (2048 * j + 32 * n + t) 0 = _
    rw [rm_getD _ _ _ _ (by omega)]
    congr 1
    omega
  -- the rows
  have hrow : ∀ i, i < 4 →
      (List.range 192).map (fun d => UInt8.ofNat (rowB (kOut f3 M4 out1) i d)) =
        nobleRow .l44 key (responseN .l44 (fields .l44 sig)) (transformN false c) hr i := by
    intro i hi
    have hDi : ∀ idx, idx < 64 → L16c.Dw (rowW (kOut f3 M4 out1) i) idx =
        L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (L16f.fW (fields .l44 sig) c j)) n)
          (fun n i j => L16a.slabConst (L16a.fromNtt (L16f.keyHat key i j) n) n) i idx := by
      intro idx hidx
      show wordAt (rowW (kOut f3 M4 out1) i) (3264 + 32 * idx) = _
      have e : wordAt (rowW (kOut f3 M4 out1) i) (3264 + 32 * idx) = wordAt (fun x => out1.getD x 0) (2048 * i + 32 * idx) := by
        apply word_shift_congr
        intro t ht
        rw [show 3264 + 32 * idx + t = 3264 + (32 * idx + t) by omega, rowW_zs _ _ _ (by omega) (by omega)]
        unfold L16g.T.kOut
        rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hl1]; omega), getD_take' _ _ _ _ (by omega)]
        congr 1
        omega
      rw [e, hw1 i idx hi hidx]
      exact slabOut_congr _ _ _ hKin i idx
    have hMw : maskW (kOut f3 M4 out1) i = wordN 32 (fun x => B.getD x 0) (32 * i) := by
      show wordAt (rowW (kOut f3 M4 out1) i) (3136 + 32 * i) = _
      rw [word_congr _ (kOut f3 M4 out1) _ (fun x h1 h2 => rowW_mid _ _ _ (by omega) (Or.inr ⟨by omega, by omega⟩)),
        word_congr _ M0 _ (fun x h1 h2 => by
          rw [hW0 x (by omega) (by omega), hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))]),
        ← wordAt_eq]
      apply word_shift_congr
      intro t ht
      rw [show 3136 + 32 * i + t = 3136 + (32 * i + t) by omega, HM0.hB _ (by omega)]
    have R := L16f.row_nobleRow key (fields .l44 sig) c hr i (L16f.fW (fields .l44 sig) c) (L16f.fW_le _ c)
      (L16f.fW_z _ c) (L16f.fW_c _ c) (rowW (kOut f3 M4 out1) i) hDi (maskW (kOut f3 M4 out1) i)
      (Rec.wordAt_lt _ _ (rowW_lt _ hW0b i))
      (fun k hk => by rw [hMw]; exact hBw i hi k)
    rw [← R]
    rfl
  have hrows : (List.range 4).flatMap (fun i => (List.range 192).map (rowB (kOut f3 M4 out1) i)) =
      (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat := by
    rw [L16f.wN_rows, List.map_flatMap, flat4, flat4]
    rw [map_rowB _ (rowB_lt _ hW0b 0), map_rowB _ (rowB_lt _ hW0b 1), map_rowB _ (rowB_lt _ hW0b 2),
      map_rowB _ (rowB_lt _ hW0b 3), hrow 0 (by decide), hrow 1 (by decide), hrow 2 (by decide), hrow 3 (by decide)]
  -- µ
  have hmu : readMem (kOut f3 M4 out1) 0x980 64 =
      ((xofOf (hOf Hm)).hash (msgN key.tr ctx msg) 64).map UInt8.toNat := by
    show _ = muOf Hm key ctx msg
    rw [← HM0.mu]
    exact rm_ext _ _ _ _ _ (fun t ht => by
      rw [hW0 _ (by omega) (by omega), hMH _ (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))])
  have hfin : finIn (kOut f3 M4 out1) = wordBytes MARK ++ (((xofOf (hOf Hm)).hash (msgN key.tr ctx msg) 64 ++
      wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat) := by
    rw [finIn_eq, hmu, hrows, List.map_append]
  have hfinJ : ((((xofOf (hOf Hm)).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c).map
      UInt8.toNat)).length = 832 := by
    have e := congrArg List.length hfin
    rw [rm_length, List.length_append, wordBytes_length] at e
    omega
  -- the final call of the helper
  have hfa : finAddr (kOut f3 M4 out1) = helper := by
    show wordAt (finG (kOut f3 M4 out1)) 0x880 = helper
    rw [word_congr _ M _ (fun x h1 h2 => by
      rw [finG_lo _ x (by omega) (by omega) (Or.inl (by omega)), hW0 x (by omega) (by omega)]), hT.hlp]
  have R := Rk hguard out1 (Hm (finIn (kOut f3 M4 out1))) (by rw [hroot]; exact hc1) hl1
    (by rw [hfa, hfin]; exact HM.call _ (by rw [hfinJ]; decide)) (by rw [finIn_eq]; exact HM.len _)
  -- the reply
  generalize hW : kOut f3 M4 out1 = W0 at hW0 hfin R
  generalize hout2 : Hm (finIn W0) = out2 at R
  have hl2 : out2.length = 136 := by rw [← hout2, finIn_eq]; exact HM.len _
  have hb2 : ∀ v ∈ out2, v < 256 := by rw [← hout2, finIn_eq]; exact HM.bytes _
  have hFM : ∀ x, 2048 ≤ x → x < 2400 → finMem W0 out2 x = M x := fun x h1 h2 => by
    rw [finMem_lo out2 W0 x (by omega) (by omega) (Or.inl h2), hW0 x h1 (by omega)]
  have hok : wordAt (finMem W0 out2) 0x8e0 = okw := by
    rw [word_congr _ M0 _ (fun x h1 h2 => by
      rw [hFM x (by omega) (by omega), hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))])]
    exact word_of_rm _ _ _ hok HM0.ok
  have hfail : wordAt (finMem W0 out2) 0x900 = failw := by
    rw [word_congr _ M0 _ (fun x h1 h2 => by
      rw [hFM x (by omega) (by omega), hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))])]
    exact word_of_rm _ _ _ hfw HM0.fail
  have hct : wordAt (finMem W0 out2) 0x8a0 = wordAt (fun a => (E.toEnv.cd a).toNat) sg := by
    rw [word_congr _ M _ (fun x h1 h2 => hFM x (by omega) (by omega)), hT.ct0]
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
