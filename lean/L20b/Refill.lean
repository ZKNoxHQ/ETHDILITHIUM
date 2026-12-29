/- SPDX-License-Identifier: MIT
   L20b: the challenge stage of DFQ44G3 with the refill of the challenge, composed with the tail (port of
   L18e/Refill.lean to the bytes of DFQ44G3).

   FwdRaw44G: the raw-challenge path of the forward kernel (calldata of 2,080 bytes: the selector word and the
     polynomial in packed lanes), the one kernel path that `L19e.FwdSpec44G` does not list; `fwdRaw44G3_of` gives it
     for L19e's `KC44` from L19e's `fwd44g3_raw`.
   stageTail_refill44G: when the first 128 candidates of the helper on MARK ‖ c̃ do not supply the 39 draws, the
     two filters to the refill (`stage_pre44G`), the refill (`rf_run44G`: the raw permutation calls answered by
     `PermEnv`, the marked call on c̃ by `HelperCallM`), the call of the kernel on the polynomial (FwdRaw44G,
     `stage_post44G`) and the tail (`TailSpec44G3S`) give `StageTail44G`. -/
import L20b.Rf
import L20b.Pre
import L20b.Full
import L5h.Refill44

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv (pk)
open MLDSA.Ball (lane noble)
open MLDSA.KS.Host (PermEnv PolyAt tapeN blocks absorb tapeN_lt blocks_lt sgn8_congr getD_append_l noble_append
  noble_some lane_quad rm_of_getD)
open MLDSA.KS.H44 (SELW sample_lt44)
open L16d.H (hOf)

/-- **The raw-challenge path of the forward kernel** (the self-call on the selector word and a polynomial in
    packed lanes: 2,080 bytes of calldata), for the frames with `KC`: the conclusion of L19e's `fwd44g3_raw`. -/
def FwdRaw44G (KC : Env3 → Prop) : Prop :=
  ∀ (E : Env3), KC E → Dec.selector E.toEnv.cd = 0xface6501 → E.cdsize ≠ 582 → E.cdsize ≠ 116 → E.cdsize ≠ 160 →
    ∀ (c : Nat → Nat), (∀ k, k < 256 → c k < 8380417) →
    (∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) →
    ∀ (mem : Nat → Nat) (rds : Nat), ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B

/-- `FwdRaw44G` for the forward kernel of DFQ44G3 (L19e's `fwd44g3_raw`). -/
theorem fwdRaw44G3_of : FwdRaw44G L19e.KC44 :=
  fun E h hsel h1 h2 h3 c hc hraw mem rds => L19e.fwd44g3_raw E h.1 h.2 hsel h1 h2 h3 c hc hraw mem rds

set_option maxHeartbeats 1600000 in
/-- The challenge stage and the tail of DFQ44G3 when the first 128 candidates of the helper output on MARK ‖ c̃
    do not supply the 39 draws: the host refills the challenge from the tape of n more blocks. -/
theorem stageTail_refill44G (KC : Env3 → Prop) (FR : FwdRaw44G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (P : (Nat → Nat) → Nat → Nat) (Y : PermEnv E helper P) (sg : Nat)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 39 217 ((hOf Hm ct).drop 8)).length ≠ 39)
    (hc : sampleNoble .l44 (sgnOf (hOf Hm ct)) ((hOf Hm ct).drop 8 ++ blocks P n (absorb P ct)) = some c) :
    StageTail44G E key Hm fw helper sg dir ct c := by
  intro z h y4 S mem rds buf hmem hct h64 hfa hfb hz hmask hS
  intro u w1 out m
  have hctl : ct.length = 32 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 11488 32) = some (hOf Hm ct) := by
    rw [hct]
    exact X.helper.call _ (by rw [hctl]; decide)
  -- before the refill
  obtain ⟨MA, mA, bufA, RA4, hbA, hfA⟩ := stage_pre44G E impl helper fw T X.host Y.cdz sg y4 S mem rds buf
    hmem h64 (hOf Hm ct) hcall (X.helper.len _) (X.helper.bytes _) hno m
  -- the refill
  have e64 : wordAt MA 11456 = 32 := by
    rw [← h64]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (11456 + 32) 32 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  obtain ⟨MB, rdsB, bufB, RB, hbB, hpoly, hfB⟩ := rf_run44G E impl helper fw T X.host P helper Y.perm Y.lanes
    Y.cdz 128 fw 11456 0x800 sg (wordAt mem 64) y4 S MA 136 bufA hbA (by decide) efp (by omega) hfb
    e64 (hOf Hm ct) (by rw [ect]; exact X.helper.call _ (by rw [hctl]; decide)) (X.helper.len _)
    (X.helper.bytes _) n c (by rw [ect]; exact hc)
  obtain ⟨mB, RB4⟩ := RB mA
  -- the calldata of the kernel: the selector word and the polynomial
  generalize hK : readMem (mstore MB 13472 SELW) 13472 2080 = K
  have hKl : K.length = 2080 := by rw [← hK, rm_length]
  have hKb : ∀ v ∈ K, v < 256 := by rw [← hK]; exact Rec.rm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB)
  have kb : ∀ x, x < 2080 → ((callee K).toEnv.cd x).toNat = mstore MB 13472 SELW (13472 + x) := by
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
    have e : cdword (callee K).toEnv.cd (32 * (n' + 1)) = wordN 32 MB (11456 + 2048 + 32 * n') := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) (32 * (n' + 1)) = _
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      show ((callee K).toEnv.cd (32 * (n' + 1) + i)).toNat = MB (11456 + 2048 + 32 * n' + i)
      rw [kb _ (by omega), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
        show 13472 + (32 * (n' + 1) + i) = 11456 + 2048 + 32 * n' + i by omega]
    have l : ∀ t, t < 4 → wordN 8 MB (11456 + 2048 + 32 * n' + 8 * t) = c (4 * n' + (3 - t)) := by
      intro t ht
      have := hpoly (4 * n' + t) (by omega)
      rw [show 11456 + 2048 + 8 * (4 * n' + t) = 11456 + 2048 + 32 * n' + 8 * t by omega] at this
      rw [this]
      show c (lane (4 * n' + t)) = _
      rw [lane_quad _ (by omega), show (4 * n' + t) / 4 = n' by omega, show (4 * n' + t) % 4 = t by omega]
    have l0 : wordN 8 MB (11456 + 2048 + 32 * n') = c (4 * n' + 3) := l 0 (by decide)
    have l1 : wordN 8 MB (11456 + 2048 + 32 * n' + 8 * 1) = c (4 * n' + 2) := l 1 (by decide)
    have l2 : wordN 8 MB (11456 + 2048 + 32 * n' + 8 * 2) = c (4 * n' + 1) := l 2 (by decide)
    have l3 : wordN 8 MB (11456 + 2048 + 32 * n' + 8 * 3) = c (4 * n') := l 3 (by decide)
    rw [e, show (32 : Nat) = 8 + (8 + (8 + 8)) from rfl, wordN_add, wordN_add, wordN_add, l0,
      show 11456 + 2048 + 32 * n' + 8 = 11456 + 2048 + 32 * n' + 8 * 1 from rfl, l1,
      show 11456 + 2048 + 32 * n' + 8 * 1 + 8 = 11456 + 2048 + 32 * n' + 8 * 2 from rfl, l2,
      show 11456 + 2048 + 32 * n' + 8 * 2 + 8 = 11456 + 2048 + 32 * n' + 8 * 3 from rfl, l3]
    unfold pk
    omega
  obtain ⟨Bk, mk, hBk, hok⟩ := FR (callee K) (X.self.code K) hsel
    (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide)
    c (fun k _ => sample_lt44 _ _ c hc k) hrawcd (fun _ => 0) 0
  obtain ⟨hcall2, hb2⟩ := X.self.ret K Bk mk hBk
  -- the call and the stores of the tail
  obtain ⟨mC, RC4⟩ := stage_post44G E impl helper fw T X.host sg y4 S MB rdsB bufB Bk
    (by rw [hK]; exact hcall2) hok.1 mB
  generalize hMC : tmem E T helper sg (writeMem (mstore MB 13472 SELW) 11456 Bk) = MC at RC4
  have hbC : ∀ a, MC a < 256 := by
    rw [← hMC]
    exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _
      (Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB) hb2)))
  have e44 : wordAt MC 2144 = T := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (writeMem (mstore MB 13472 SELW) 11456 Bk) 2144 T) 2144 (fun j hj => by
      rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ X.host.tLt
  have e76 : wordAt MC 2176 = helper := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (mstore (writeMem (mstore MB 13472 SELW) 11456 Bk) 2144 T) 2176 helper)
      2176 (fun j hj => by rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ X.host.helperLt
  have e08 : wordAt MC 2208 = cdword E.toEnv.cd sg := by
    rw [← hMC, tmem]
    exact Rec.wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
  have hblk : ∀ j, j < 2048 → MC (11456 + j) = Bk.getD j 0 := by
    intro j hj
    rw [← hMC, tmem, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      Q.wm_in _ _ _ _ (by omega) (by have := hok.1; omega), show 11456 + j - 11456 = j by omega]
  have hfr : ∀ a, 2240 ≤ a → a < 11456 → MC a = mem a := by
    intro a a1 a2
    rw [← hMC, tmem, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), Q.wm_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), hfB a (by omega) (Or.inl (by omega)) (Or.inl (by omega)),
      hfA a (Or.inl (by omega))]
  -- the tail
  have keep : ∀ a n, 2240 ≤ a → a + n ≤ 11456 → readMem MC a n = readMem mem a n := fun a n h1 h2 =>
    rm_ext MC mem a a n (fun j hj => hfr (a + j) (by omega) (by omega))
  have keepw : ∀ a, 2240 ≤ a → a + 32 ≤ 11456 → wordAt MC a = wordAt mem a := fun a h1 h2 =>
    Rec.wordAt_congr MC mem a (fun j hj => hfr (a + j) (by omega) (by omega))
  have cw : ∀ o w, wordAt MC o = cdword E.toEnv.cd w →
      readMem MC o 32 = readMem (fun x => (E.toEnv.cd x).toNat) w 32 := by
    intro o w e
    apply rm_ext
    intro j hj
    rw [← Rec.bt_wordAt MC o j hbC hj, e, Dec.cdword_bt _ _ _ hj]
  have eB : readMem MC 11456 2048 = Bk := rm_of_getD _ _ _ _ hok.1 hblk
  have hF : L5.ForwardOutN 5 (cdOfL (readMem MC 3264 10240)) u := by
    have := L5.forwardOutN_of_blocks 5 MC hbC 3264 u (fun j hj => by
      show BlockOK (uOf44G z c j) _
      unfold uOf44G
      by_cases hlt : j < 4
      · rw [if_pos hlt, keep _ _ (by omega) (by omega)]
        exact hz _ hlt
      · rw [if_neg hlt, show 3264 + 2048 * j = 11456 by omega, eB]
        exact hok)
    exact this
  have tl := X.tail u h MC hbC (y4 :: S) 2048 mC hF (by rw [e44]; exact X.term) dir
    (fun I => by rw [keepw _ (by omega) (by omega)]; exact hS I)
    (fun r hr k hk => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr k hk)
    (by rw [e76]; exact X.helper.call) X.helper.len X.helper.bytes
  rw [keep 2432 64 (by omega) (by omega), keep 2272 32 (by omega) (by omega), keep 2304 32 (by omega) (by omega),
    cw 2208 sg e08] at tl
  obtain ⟨mT, RT⟩ := tl
  obtain ⟨bufT, RT4⟩ := reach4_of_reach3 E _ _ Bk RT (by intro e; split at e <;> cases e)
  exact ⟨mT, bufT, reach4_trans RA4 (reach4_trans RB4 (reach4_trans RC4 RT4))⟩

end L20b
