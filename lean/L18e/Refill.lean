/- SPDX-License-Identifier: MIT
   L18e: the challenge stage of DFQ87G3 with the refill of the challenge, composed with the tail (port of
   L14c/Refill87.lean to the bytes of DFQ87G3).

   FwdRaw87G: the raw-challenge path of the forward kernel (calldata of 2,080 bytes: the selector word and the
     polynomial in packed lanes), the one kernel path that `FwdSpec87G` does not list; `fwdRaw87G_of` gives it
     for `KC E := Disp87G E ∧ Kern87G3 E.toEnv` from L18a's `fwd87g3_raw` (and for G2 from `fwd87g2_raw`).
   stageTail_refill87G: when the first 128 candidates of the helper on MARK ‖ c̃ do not supply the 60 draws, the
     two filters to the refill (`stage_pre87`), the refill (`rf_run87`: the raw permutation calls answered by
     `PermEnv`, the marked call on c̃ by `HelperCallM`), the call of the kernel on the polynomial (FwdRaw87G,
     `stage_post87`) and the tail (`TailSpec87G3`) give `StageTail87G`. -/
import L18e.Rf
import L18e.Pre
import L18b.Full
import L18a.G3
import L18a.G2

set_option autoImplicit false

namespace L18e
open L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv (pk)
open MLDSA.Ball (lane noble)
open MLDSA.KS.Host (PermEnv PolyAt tapeN blocks absorb tapeN_lt blocks_lt sgn8_congr getD_append_l noble_append
  noble_some lane_quad rm_of_getD)
open MLDSA.KS.H87 (SELW sample_lt87)
open L16d.H (hOf)

/-- **The raw-challenge path of the forward kernel** (the self-call on the selector word and a polynomial in
    packed lanes: 2,080 bytes of calldata), for the frames with `KC`: the conclusion of L18a's `fwd87g3_raw`. -/
def FwdRaw87G (KC : Env3 → Prop) : Prop :=
  ∀ (E : Env3), KC E → Dec.selector E.toEnv.cd = 0xface6501 → E.cdsize ≠ 644 → E.cdsize ≠ 115 → E.cdsize ≠ 160 →
    ∀ (c : Nat → Nat), (∀ k, k < 256 → c k < 8380417) →
    (∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) →
    ∀ (mem : Nat → Nat) (rds : Nat), ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B

/-- `FwdRaw87G` for the forward kernel of DFQ87G3 (L18a). -/
theorem fwdRaw87G_of : FwdRaw87G (fun E => MLDSA.KS.L18a.Disp87G E ∧ MLDSA.KS.L18a.Kern87G3 E.toEnv) :=
  fun E h hsel h1 h2 h3 c hc hraw mem rds => MLDSA.KS.L18a.fwd87g3_raw E h.1 h.2 hsel h1 h2 h3 c hc hraw mem rds

/-- `FwdRaw87G` for the forward kernel of DFQ87G2 (L18a). -/
theorem fwdRaw87G2_of : FwdRaw87G (fun E => MLDSA.KS.L18a.Disp87G E ∧ MLDSA.KS.L18a.Kern87G2 E.toEnv) :=
  fun E h hsel h1 h2 h3 c hc hraw mem rds => MLDSA.KS.L18a.fwd87g2_raw E h.1 h.2 hsel h1 h2 h3 c hc hraw mem rds

set_option maxHeartbeats 1600000 in
/-- The challenge stage and the tail of DFQ87G3 when the first 128 candidates of the helper output on MARK ‖ c̃
    do not supply the 60 draws: the host refills the challenge from the tape of n more blocks. -/
theorem stageTail_refill87G (KC : Env3 → Prop) (FR : FwdRaw87G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (P : (Nat → Nat) → Nat → Nat) (Y : PermEnv E helper P) (sg : Nat)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 60 196 ((hOf Hm ct).drop 8)).length ≠ 60)
    (hc : sampleNoble .l87 (sgnOf (hOf Hm ct)) ((hOf Hm ct).drop 8 ++ blocks P n (absorb P ct)) = some c) :
    StageTail87G E key Hm fw helper sg dir ct c := by
  intro hsg z h y4 S mem rds buf hmem hct h64 hfa hfb hz hmask hS
  intro u w1 out m
  have hctl : ct.length = 64 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 17952 64) = some (hOf Hm ct) := by
    rw [hct]
    exact X.helper.call _ (by rw [hctl]; decide)
  -- before the refill
  obtain ⟨MA, mA, bufA, RA4, hbA, hfA⟩ := stage_pre87 E impl helper fw T X.host Y.cdz sg y4 S mem rds buf
    hmem h64 (hOf Hm ct) hcall (X.helper.len _) (X.helper.bytes _) hno m
  -- the refill
  have e64 : wordAt MA 17920 = 64 := by
    rw [← h64]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (17920 + 32) 64 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  obtain ⟨MB, rdsB, bufB, RB, hbB, hpoly, hfB⟩ := rf_run87 E impl helper fw T X.host P helper Y.perm Y.lanes
    Y.cdz 128 fw 17920 0x800 sg (wordAt mem 64) y4 S MA 136 bufA hbA (by decide) efp (by omega) hfb
    e64 (hOf Hm ct) (by rw [ect]; exact X.helper.call _ (by rw [hctl]; decide)) (X.helper.len _)
    (X.helper.bytes _) n c (by rw [ect]; exact hc)
  obtain ⟨mB, RB4⟩ := RB mA
  -- the calldata of the kernel: the selector word and the polynomial
  generalize hK : readMem (mstore MB 19936 SELW) 19936 2080 = K
  have hKl : K.length = 2080 := by rw [← hK, rm_length]
  have hKb : ∀ v ∈ K, v < 256 := by rw [← hK]; exact Rec.rm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB)
  have kb : ∀ x, x < 2080 → ((callee K).toEnv.cd x).toNat = mstore MB 19936 SELW (19936 + x) := by
    intro x hx
    rw [X.self.cd K, Rec.cdOfL_toNat _ hKb, ← hK, rm_getD _ _ _ _ hx]
  have hsel : Dec.selector (callee K).toEnv.cd = 0xface6501 := by
    have e : cdword (callee K).toEnv.cd 0 = SELW := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) 0 = SELW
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
    have e : cdword (callee K).toEnv.cd (32 * (n' + 1)) = wordN 32 MB (17920 + 2048 + 32 * n') := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) (32 * (n' + 1)) = _
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      show ((callee K).toEnv.cd (32 * (n' + 1) + i)).toNat = MB (17920 + 2048 + 32 * n' + i)
      rw [kb _ (by omega), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
        show 19936 + (32 * (n' + 1) + i) = 17920 + 2048 + 32 * n' + i by omega]
    have l : ∀ t, t < 4 → wordN 8 MB (17920 + 2048 + 32 * n' + 8 * t) = c (4 * n' + (3 - t)) := by
      intro t ht
      have := hpoly (4 * n' + t) (by omega)
      rw [show 17920 + 2048 + 8 * (4 * n' + t) = 17920 + 2048 + 32 * n' + 8 * t by omega] at this
      rw [this]
      show c (lane (4 * n' + t)) = _
      rw [lane_quad _ (by omega), show (4 * n' + t) / 4 = n' by omega, show (4 * n' + t) % 4 = t by omega]
    have l0 : wordN 8 MB (17920 + 2048 + 32 * n') = c (4 * n' + 3) := l 0 (by decide)
    have l1 : wordN 8 MB (17920 + 2048 + 32 * n' + 8 * 1) = c (4 * n' + 2) := l 1 (by decide)
    have l2 : wordN 8 MB (17920 + 2048 + 32 * n' + 8 * 2) = c (4 * n' + 1) := l 2 (by decide)
    have l3 : wordN 8 MB (17920 + 2048 + 32 * n' + 8 * 3) = c (4 * n') := l 3 (by decide)
    rw [e, show (32 : Nat) = 8 + (8 + (8 + 8)) from rfl, wordN_add, wordN_add, wordN_add, l0,
      show 17920 + 2048 + 32 * n' + 8 = 17920 + 2048 + 32 * n' + 8 * 1 from rfl, l1,
      show 17920 + 2048 + 32 * n' + 8 * 1 + 8 = 17920 + 2048 + 32 * n' + 8 * 2 from rfl, l2,
      show 17920 + 2048 + 32 * n' + 8 * 2 + 8 = 17920 + 2048 + 32 * n' + 8 * 3 from rfl, l3]
    unfold pk
    omega
  obtain ⟨Bk, mk, hBk, hok⟩ := FR (callee K) (X.self.code K) hsel
    (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide)
    c (fun k _ => sample_lt87 _ _ c hc k) hrawcd (fun _ => 0) 0
  obtain ⟨hcall2, hb2⟩ := X.self.ret K Bk mk hBk
  -- the call and the stores of the tail
  obtain ⟨mC, RC4⟩ := stage_post87 E impl helper fw T X.host sg y4 S MB rdsB bufB (by omega) Bk
    (by rw [hK]; exact hcall2) hok.1 mB
  generalize hMC : tmem E T helper sg (writeMem (mstore MB 19936 SELW) 17920 Bk) = MC at RC4
  have hbC : ∀ a, MC a < 256 := by
    rw [← hMC]
    exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _
      (Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB) hb2))))
  have e44 : wordAt MC 2144 = T := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (writeMem (mstore MB 19936 SELW) 17920 Bk) 2144 T) 2144 (fun j hj => by
      rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega)),
        Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ X.host.tLt
  have e76 : wordAt MC 2176 = helper := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (mstore (writeMem (mstore MB 19936 SELW) 17920 Bk) 2144 T) 2176 helper)
      2176 (fun j hj => by
      rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ X.host.helperLt
  have e08 : wordAt MC 2208 = cdword E.toEnv.cd sg := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (mstore (mstore (writeMem (mstore MB 19936 SELW) 17920 Bk) 2144 T) 2176
      helper) 2208 (cdword E.toEnv.cd sg)) 2208 (fun j hj => by rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
  have e40 : wordAt MC 2240 = cdword E.toEnv.cd (sg + 32) := by
    rw [← hMC, tmem]
    exact Rec.wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
  have hblk : ∀ j, j < 2048 → MC (17920 + j) = Bk.getD j 0 := by
    intro j hj
    rw [← hMC, tmem, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      Rec.mstore_out _ _ _ _ (Or.inr (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      Q.wm_in _ _ _ _ (by omega) (by have := hok.1; omega), show 17920 + j - 17920 = j by omega]
  have hfr : ∀ a, 2272 ≤ a → a < 17920 → MC a = mem a := by
    intro a a1 a2
    rw [← hMC, tmem, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Q.wm_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), hfB a (by omega) (Or.inl (by omega)) (Or.inl (by omega)),
      hfA a (Or.inl (by omega))]
  -- the tail
  have keep : ∀ a n, 2272 ≤ a → a + n ≤ 17920 → readMem MC a n = readMem mem a n := fun a n h1 h2 =>
    rm_ext MC mem a a n (fun j hj => hfr (a + j) (by omega) (by omega))
  have keepw : ∀ a, 2272 ≤ a → a + 32 ≤ 17920 → wordAt MC a = wordAt mem a := fun a h1 h2 =>
    Rec.wordAt_congr MC mem a (fun j hj => hfr (a + j) (by omega) (by omega))
  have cw : ∀ o w, wordAt MC o = cdword E.toEnv.cd w →
      readMem MC o 32 = readMem (fun x => (E.toEnv.cd x).toNat) w 32 := by
    intro o w e
    apply rm_ext
    intro j hj
    rw [← Rec.bt_wordAt MC o j hbC hj, e, Dec.cdword_bt _ _ _ hj]
  have eB : readMem MC 17920 2048 = Bk := rm_of_getD _ _ _ _ hok.1 hblk
  have hF : ∀ g, g < 2 → L5.ForwardOutN 4 (cdOfL (readMem MC (3584 + 8192 * g) 8192)) (u g) := by
    intro g hg2
    have := L5.forwardOutN_of_blocks 4 MC hbC (3584 + 8192 * g) (u g) (fun j hj => by
      show BlockOK (uOf87 z c g j) _
      unfold uOf87
      by_cases hlt : 4 * g + j < 7
      · rw [if_pos hlt, show 3584 + 8192 * g + 2048 * j = 3584 + 2048 * (4 * g + j) by omega,
          keep _ _ (by omega) (by omega)]
        exact hz _ hlt
      · rw [if_neg hlt, show 3584 + 8192 * g + 2048 * j = 17920 by omega, eB]
        exact hok)
    exact this
  have tl := X.tail u h MC hbC (y4 :: S) 2048 mC hF (by rw [e44]; exact X.term) dir
    (fun cc hcc I => by rw [keepw _ (by omega) (by omega)]; exact hS cc hcc I)
    (fun r hr k hk => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr k hk)
    (by rw [e76]; exact X.helper.call) X.helper.len X.helper.bytes
  rw [keep 2496 64 (by omega) (by omega), keep 2272 32 (by omega) (by omega), keep 2304 32 (by omega) (by omega),
    cw 2208 sg e08, cw 2240 (sg + 32) e40] at tl
  obtain ⟨mT, RT⟩ := tl
  obtain ⟨bufT, RT4⟩ := reach4_of_reach3 E _ _ Bk RT (by intro e; split at e <;> cases e)
  exact ⟨mT, bufT, reach4_trans RA4 (reach4_trans RB4 (reach4_trans RC4 RT4))⟩

end L18e
