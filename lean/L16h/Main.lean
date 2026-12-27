/- SPDX-License-Identifier: MIT
   L16h: **L16d's `TailSpec` from L16g's `tail_run`** (`tailSpec_of`).

   With the code of the tail (L16g `TCode`, L16b `Code44`, s_inv at 39897) and `TailEnv` (the helper, the key
   contract at the root address, tr in the root's code at kof), the run from 19049 with the memory that the host
   leaves (`AtTail` over `hostMem`) returns the verdict of `coreNoble .l44`:
   * the guard rejects exactly when `goodN .l44` does (`guard_good`): the failure word;
   * otherwise the slot copies replay SampleInBall on the helper's output on c̃ (`chal_words`), the forward
     kernel runs on minus the challenge, the key contract on the five columns (`KeyCall`), s_inv gives the rows
     `nobleRow .l44` (L16f `row_nobleRow`), the helper hashes marker ‖ µ ‖ w1 and its first word is compared with
     c̃ (L5f `cmp32`). -/
import L16h.TailOf
import L16f.RowWitness

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Host
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_cases44 fields44 cmp32)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (TailSpec AtTail hostMem ctIn muIn MARK HelperCall hOf)
open L16g.T (kMem kOut fC rowW invMem finIn finMem tailReply finAddr word_congr)

/-! ### Small generic facts -/

/-- Two words whose 32 bytes agree, at different addresses. -/
theorem word_shift_congr (f g : Nat → Nat) (a b : Nat) (h : ∀ j, j < 32 → f (a + j) = g (b + j)) :
    wordAt f a = wordAt g b := by
  have ea := wordAt_shift f a 0
  have eb := wordAt_shift g b 0
  rw [Nat.add_zero] at ea eb
  rw [ea, eb]
  exact Rec.wordAt_congr _ _ 0 (fun j hj => by simp only [Nat.zero_add]; exact h j hj)

/-- Two words of byte memories are equal iff their bytes are. -/
theorem word_eq_bytes (f g : Nat → Nat) (a b : Nat) (hf : ∀ x, f x < 256) (hg : ∀ x, g x < 256) :
    wordAt f a = wordAt g b ↔ ∀ j, j < 32 → f (a + j) = g (b + j) := by
  constructor
  · intro h j hj
    rw [← Rec.bt_wordAt f a j hf hj, ← Rec.bt_wordAt g b j hg hj, h]
  · intro h
    exact Rec.wordAt_bytes f a (wordAt g b) (Rec.wordAt_lt g b hg)
      (fun j hj => by rw [Rec.bt_wordAt g b j hg hj]; exact h j hj)

theorem xword_congr (f g : Nat → Nat) (h : ∀ k, k < 256 → f k = g k) (v : Nat) (hv : v < 64) :
    L16a.xword f v = L16a.xword g v := by
  show f v * 2 ^ L16a.SHIFT (v % 8) + f (v + 64) * 2 ^ (56 + L16a.SHIFT (v % 8)) +
      f (v + 128) * 2 ^ (112 + L16a.SHIFT (v % 8)) + f (v + 192) * 2 ^ (168 + L16a.SHIFT (v % 8)) =
    g v * 2 ^ L16a.SHIFT (v % 8) + g (v + 64) * 2 ^ (56 + L16a.SHIFT (v % 8)) +
      g (v + 128) * 2 ^ (112 + L16a.SHIFT (v % 8)) + g (v + 192) * 2 ^ (168 + L16a.SHIFT (v % 8))
  rw [h v (by omega), h (v + 64) (by omega), h (v + 128) (by omega), h (v + 192) (by omega)]

theorem flat4 {α : Type} (F : Nat → List α) :
    (List.range 4).flatMap F = F 0 ++ (F 1 ++ (F 2 ++ F 3)) := by
  simp [List.range_succ, List.flatMap]

/-- The bytes of a row as the map of their `UInt8` images. -/
theorem map_rowB (g : Nat → Nat) (hg : ∀ d, g d < 256) :
    (List.range 192).map g = ((List.range 192).map (fun d => UInt8.ofNat (g d))).map UInt8.toNat := by
  rw [List.map_map]
  apply List.map_congr_left
  intro d _
  exact (toNat_ofNat _ (hg d)).symm

/-! ### The theorem -/

/-- **L16d's `TailSpec`**, from the tail's code and `TailEnv`. -/
theorem tailSpec_of (E : Env3) (xs : Nat → Nat) (impl helper fw kof : Nat) (Hm : List Nat → List Nat) (key : Key)
    (TC : L16g.T.TCode E) (C44 : L16b.Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (T : TailEnv E helper kof Hm key) : TailSpec E xs impl helper fw kof Hm key := by
  intro po so msg sig A hml hm hs hl hr hn B hBl hBb hBw b hb M hT
  have hsg : 4 + so + 32 < 2 ^ 64 := by have := A.sob; have := A.size; omega
  generalize hsgd : 4 + so + 32 = sg at hs hn hT hsg ⊢
  have HC := T.helperCall
  have hMH : ∀ a, (a < 0x860 ∨ 0x8c0 ≤ a) → (a < 0xcc0 ∨ 0xce0 ≤ a) → (a < 0x33f8 ∨ 0x3540 ≤ a) →
      M a = hostMem E kof Hm sg B a := hT.frame
  obtain ⟨w, D, M4, f3, hg, hD, hE, hfr, hb4, hres, Rf, Rk⟩ := L16g.T.tail_run E TC C44 CI M
    [0xfdb52ce7, 0x24ad318, impl] (Hm (ctIn E kof Hm sg B)) hT.bytes
    (fun x h1 h2 => by
      rw [hMH x (Or.inl (by omega)) (Or.inl (by omega)) (Or.inl (by omega)),
        hm_zero E kof Hm sg B x (by omega) (by omega)])
    hT.size
  -- M4 below the columns is M
  have hM4 : ∀ x, 213 ≤ x → x < 3264 → M4 x = M x := fun x h1 h2 => hfr x (Or.inr h1) (Or.inl h2)
  -- the responses
  have hDb : ∀ r, r < 4 → ∀ i, i < 576 → D r (10912 + i) = (((sig.drop 32).take 2304).getD (576 * r + i) 0).toNat := by
    intro r hr4 i hi
    rw [hD r hr4 i hi, show 10912 + 576 * r + i = 10912 + (576 * r + i) by omega,
      hMH _ (Or.inr (by omega)) (Or.inr (by omega)) (Or.inl (by omega)), hm_z E kof Hm sg B hsg _ (by omega),
      getD_take' _ _ _ _ (by omega), getD_drop', show sg + 32 + (576 * r + i) = sg + (32 + (576 * r + i)) by omega,
      hs _ (by omega)]
  have hG := guard_good w D ((sig.drop 32).take 2304) hg hDb
  rw [← fields44 sig] at hG
  have hn' : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr := by
    rw [← kHint44_idx _ _ sig hl hs, ← kHint44_cnt _ _ sig hl hs]; exact hn
  rcases core_cases44 _ key msg sig [] b hb with ⟨hl', -⟩ | ⟨-, hn0, -⟩ | ⟨-, -, hgf, rfl⟩ |
      ⟨-, hr', c, hn1, hgt, hc, rfl⟩
  · exact absurd hl hl'
  · rw [hn'] at hn0; cases hn0
  · -- the guard rejects
    have hne : L16b.guardVal (L16b.accAfter w 0) (L16b.accAfter w 1) (L16b.accAfter w 2) (L16b.accAfter w 3) ≠ 0 :=
      fun h => by rw [hG.mp h] at hgf; cases hgf
    have eF : wordAt M4 2304 = FAILW := by
      rw [word_congr M4 (hostMem E kof Hm sg B) 2304 (fun x h1 h2 => by
        rw [hM4 x (by omega) (by omega), hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))])]
      exact word_of_rm _ _ _ (by decide) (hm_fail E kof Hm sg B)
    have e : L16b.failReply M4 = verdict false := by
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
  have hball : (xofOf (hOf Hm)).ball (sig.take 32) = (Hm (ctIn E kof Hm sg B)).map UInt8.ofNat := by
    rw [ctIn_eq E kof Hm sg B sig hl hs]; rfl
  rw [hball, signs_of _ (HC.bytes _) (by rw [HC.len]; decide), draws_of _ (HC.bytes _)] at hc
  have hw : ∀ a, 0x34c0 ≤ a → a < 0x3540 → wordAt M4 a = wordAt M a := fun a h1 h2 =>
    word_congr M4 M a (fun x h3 h4 => hfr x (Or.inr (by omega)) (Or.inr (by omega)))
  obtain ⟨hcq, hld⟩ := chal_words M4 (Hm (ctIn E kof Hm sg B)) w1 w2
    (fun a h1 h2 => by
      rw [hM4 a (by omega) (by omega), hMH a (Or.inl (by omega)) (Or.inl (by omega)) (Or.inl (by omega)),
        hm_zero E kof Hm sg B a (by omega) h2])
    (HC.len _) (HC.bytes _) hd1 hd2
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
    rw [word_congr _ (hostMem E kof Hm sg B) _ (fun x h1 h2 => by
      rw [kMem_lo f3 M4 x (by omega) (by omega), hM4 x (by omega) (by omega),
        hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))])]
    exact hm_root E kof Hm sg B T.keyCall.lt
  obtain ⟨out1, hc1, hl1, hb1, hw1⟩ := T.keyCall.call (readMem (kMem f3 M4) 0xcc0 0x2800)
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
        word_congr _ (hostMem E kof Hm sg B) _ (fun x h1 h2 => by
          rw [hW0 x (by omega) (by omega), hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))]),
        ← wordAt_eq]
      apply word_shift_congr
      intro t ht
      rw [show 3136 + 32 * i + t = 3136 + (32 * i + t) by omega, hm_B E kof Hm sg B hBl _ (by omega)]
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
      ((xofOf (hOf Hm)).hash (msgN key.tr [] msg) 64).map UInt8.toNat := by
    show _ = (((Hm (wordBytes MARK ++ (msgN key.tr [] msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat
    rw [map_toNat_ofNat _ (take_lt _ _ (HC.bytes _)), ← muIn_eq E kof sg B key msg hml T.trLen T.dirTr hm]
    apply rm_of_getD _ _ _ _ (by rw [List.length_take, HC.len]; rfl)
    intro t ht
    rw [hW0 _ (by omega) (by omega), hMH _ (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega)),
      hm_mu E kof Hm sg B helper HC t ht, getD_take' _ _ _ _ ht]
  have hfin : finIn (kOut f3 M4 out1) = wordBytes MARK ++ (((xofOf (hOf Hm)).hash (msgN key.tr [] msg) 64 ++
      wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat) := by
    rw [finIn_eq, hmu, hrows, List.map_append]
  -- the final call of the helper
  have hfa : finAddr (kOut f3 M4 out1) = helper := by
    show wordAt (finG (kOut f3 M4 out1)) 0x880 = helper
    rw [word_congr _ M _ (fun x h1 h2 => by
      rw [finG_lo _ x (by omega) (by omega) (Or.inl (by omega)), hW0 x (by omega) (by omega)]), hT.hlp]
  have R := Rk hguard out1 (Hm (finIn (kOut f3 M4 out1))) (by rw [hroot]; exact hc1) hl1
    (by rw [hfa]; exact HC.call _) (HC.len _)
  -- the reply
  generalize hW : kOut f3 M4 out1 = W0 at hW0 hfin R
  generalize hout2 : Hm (finIn W0) = out2 at R
  have hl2 : out2.length = 136 := by rw [← hout2]; exact HC.len _
  have hb2 : ∀ v ∈ out2, v < 256 := by rw [← hout2]; exact HC.bytes _
  have hFM : ∀ x, 2048 ≤ x → x < 2400 → finMem W0 out2 x = M x := fun x h1 h2 => by
    rw [finMem_lo out2 W0 x (by omega) (by omega) (Or.inl h2), hW0 x h1 (by omega)]
  have hok : wordAt (finMem W0 out2) 0x8e0 = OKW := by
    rw [word_congr _ (hostMem E kof Hm sg B) _ (fun x h1 h2 => by
      rw [hFM x (by omega) (by omega), hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))])]
    exact word_of_rm _ _ _ (by decide) (hm_ok E kof Hm sg B)
  have hfail : wordAt (finMem W0 out2) 0x900 = FAILW := by
    rw [word_congr _ (hostMem E kof Hm sg B) _ (fun x h1 h2 => by
      rw [hFM x (by omega) (by omega), hMH x (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))])]
    exact word_of_rm _ _ _ (by decide) (hm_fail E kof Hm sg B)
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
  have hhash : (xofOf (hOf Hm)).hash ((xofOf (hOf Hm)).hash (msgN key.tr [] msg) 64 ++
      wN .l44 key (fields .l44 sig) hr c) 32 = (out2.take 32).map UInt8.ofNat := by
    rw [← hout2, hfin]; rfl
  rw [hhash]
  have e : tailReply W0 out2 = verdict (decide (sig.take 32 = (out2.take 32).map UInt8.ofNat)) := by
    show readMem (mstore (finMem W0 out2) 0 _) 0 32 = _
    rw [reply_eq, h0, hct]
    by_cases hq : sig.take 32 = (out2.take 32).map UInt8.ofNat
    · rw [if_pos (hcmp.mpr hq), hok, decide_eq_true hq]; rfl
    · rw [if_neg (fun h => hq (hcmp.mp h)), hfail, decide_eq_false hq]; rfl
  rw [← e]
  exact end5_of_end E xs (by intro e; cases e) R

end L16h
