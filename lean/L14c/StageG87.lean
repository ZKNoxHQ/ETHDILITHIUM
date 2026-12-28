/- SPDX-License-Identifier: MIT
   L14c: L5k's challenge stage of DFQ87X2 (L5k/StageRun87.lean, L5k/Challenge87.lean) with the stack below
   the helper address generic (`y4 :: S` for L5k's `0xfdb52ce7 :: y :: S`), on the generic pieces
   `pStAG`, `pStBG`, `pStCG` of L14c/H87XRf.lean, so that the stage also serves the path of
   `verify(bytes,bytes,bytes,bytes)`, whose stack holds the selector 0x067874cf there.

   stAG87, stBG87, stCG87, stage_runG87, stage_challengeG87, stage_tailG87: L5k's stA87, stB87, stC87,
   stage_run87, stage_challenge87, stage_tail87 with `y4 :: S`. -/
import L5k.Challenge87
import L14c.H87XRf

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Rec (flg bt_lt bt_wordAt wordAt_lt pend lst lst_congr lst_getD lst_of_list lst_length
  wadd_small getD_lt wm_lt getD_drop wordAt_mstore wordAt_congr wordAt_bytes sgnOf cdOfL_toNat rm_lt mstore_lt
  mstore_in noble_len map_mod)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.L5g (DrawOK87 drawC87)

theorem stAG87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E)
    (sg y4 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem mem 18048 64) = some out) (hlen : out.length = 136) :
    Run E ⟨22310, 0x4660 :: fw :: sg :: helper :: y4 :: S, mem, rds⟩ buf
      ⟨23108, 19872 :: 22669 :: M4f :: M3f :: 32 :: 0x5911 :: M4c :: wordAt (gmem E mem out) 19864 :: M8f :: M3f ::
        128 :: fw :: 0x4660 :: 1 :: sg :: helper :: y4 :: S, gmem E mem out, 136⟩ out := by
  have hout : out.take 136 = out := List.take_of_length_le (by omega)
  have h := pStAG E impl helper hash fw T C X fw sg helper y4 S mem rds buf out
    (by rw [show wadd 0x4660 32 = 18048 from rfl]; exact hcall) (by rw [hlen]; decide)
  rw [show wadd 0x4660 0x738 = 19864 from rfl, show wadd 0x4660 0x7c0 = 20000 from rfl,
    show wadd 0x4660 0x740 = 19872 from rfl, hout, hlen,
    show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by decide] at h
  exact h

theorem stBG87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E)
    (c w sw ok sg y4 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hc : c + 32 < 2^256) :
    Run E ⟨22669, c :: w :: M4f :: M3f :: 32 :: 0x5911 :: M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4660 :: ok ::
        sg :: helper :: y4 :: S, mem, rds⟩ buf
      ⟨23315, (c + 32) :: 0x5911 :: M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4660 :: ok :: sg :: helper ::
        y4 :: S,
        mstore (mstore mem 20064 (wadd (wxor M3f w) M4f)) 20096 (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)),
        rds⟩ buf := by
  have h := pStBG E impl helper hash fw T C X c w sw fw ok sg helper y4 S mem rds buf
  rw [wadd_small c 32 hc, show wadd 0x4660 0x800 = 20064 from rfl, show wadd 0x4660 0x820 = 20096 from rfl] at h
  exact h

theorem stCG87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E)
    (c w sw sg y4 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hsg : sg + 32 < 2^256)
    (hc : c ≤ 19972) (out2 : List Nat) (hcall : E.toEnv.call fw (readMem (kmem mem w sw) 20032 160) = some out2)
    (hl : out2.length = 2048) :
    Run E ⟨22801, c :: w :: M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4660 :: 1 :: sg :: helper :: y4 :: S, mem, rds⟩ buf
      ⟨15507, y4 :: S, tmem E T helper sg (writeMem (kmem mem w sw) 18016 out2), 2048⟩ out2 := by
  have hout : out2.take 0x800 = out2 := List.take_of_length_le (by omega)
  have h := pStCG E impl helper hash fw T C X c w sw fw 1 sg helper y4 S mem rds buf out2 (by decide)
    (by rw [show wadd 0x4660 0x7a4 = 19972 from rfl, if_neg (by omega)])
    (by
      rw [show wadd 0x4660 0x840 = 20128 from rfl, show wadd 0x4660 0x860 = 20160 from rfl,
        show wadd 0x4660 0x7e0 = 20032 from rfl, show wadd 128 32 = 160 from rfl]
      exact hcall)
    (by rw [hl]; decide)
  rw [show wadd 0x4660 0x840 = 20128 from rfl, show wadd 0x4660 0x860 = 20160 from rfl,
    show wadd 0x4660 0x7e0 = 20032 from rfl, wadd_small sg 32 hsg, hout, hl] at h
  exact h

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

set_option maxHeartbeats 1600000 in
/-- The challenge stage, from the call of the helper on c̃ to the jump into the tail, when the first
    128 candidate bytes supply the 60 draws. -/
theorem stage_runG87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E)
    (sg y4 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hsg : sg + 32 < 2^256)
    (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem mem 18048 64) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 60 196 (out.drop 8)).length = 60) (m : Nat) :
    ∃ K, RecOK87 K out ∧ ∀ out2, E.toEnv.call fw K = some out2 → out2.length = 2048 → (∀ v ∈ out2, v < 256) →
      ∃ M m', Reach4 E ((.run ⟨22310, 0x4660 :: fw :: sg :: helper :: y4 :: S, mem, rds⟩, m), buf)
          ((.run ⟨15507, y4 :: S, M, 2048⟩, m'), out2) ∧
        (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
        wordAt M 2208 = cdword E.toEnv.cd sg ∧ wordAt M 2240 = cdword E.toEnv.cd (sg + 32) ∧
        (∀ j, j < 2048 → M (18016 + j) = out2.getD j 0) ∧
        ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < 18016 ∨ 20192 ≤ a) → M a = mem a := by
  -- the helper call, the masks
  obtain ⟨m1, RA⟩ := stAG87 E impl helper hash fw T C X sg y4 S mem rds buf out hcall hlen m
  obtain ⟨mem2, em2⟩ : ∃ x, x = gmem E mem out := ⟨_, rfl⟩
  rw [← em2] at RA
  have hG : ∀ v ∈ (List.range 64).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat), v < 256 := by
    intro v hv
    obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
    exact UInt8.toNat_lt _
  have hmem2 : ∀ a, mem2 a < 256 := by
    rw [em2]; exact wm_lt _ _ _ (wm_lt mem _ out hmem hbytes) hG
  have hGl : ((List.range 64).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat)).length = 64 := by simp
  have hstr : ∀ j, j < 136 → mem2 (19864 + j) = out.getD j 0 := by
    intro j hj
    rw [em2, gmem, wm_out _ _ _ _ (Or.inl (by omega)), wm_in _ _ _ _ (by omega) (by omega),
      show 19864 + j - 19864 = j by omega]
  have hfr2 : ∀ a, (a < 19864 ∨ 20064 ≤ a) → mem2 a = mem a := by
    intro a ha
    rw [em2, gmem, wm_out _ _ _ _ (by rw [hGl]; omega), wm_out _ _ _ _ (by omega)]
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 19864 := ⟨_, rfl⟩
  rw [← esw] at RA
  have hsw : ∀ a, a < 8 → bt a sw = out.getD a 0 := by
    intro a ha
    rw [esw, bt_wordAt _ _ a hmem2 (by omega), hstr a (by omega)]
  -- the first filter
  have eS : lst (fun t => mem2 (19872 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (19872 + (0 + t)) = _
    rw [getD_drop, show 19872 + (0 + t) = 19864 + (8 + t) by omega, hstr _ (by omega)]
  obtain ⟨r1, w1, mem3, m2, I1, hz1, R1⟩ := filter_run87 E B1 23112 196 32 23108 (by decide) b1_ok
    (loop1_87 E C.l C.jd) rfl (Rec.byteR E 23108 hL C.l 0 91 (bL (0, 91) (by decide)))
    (codeAt_of_slice _ 23108 hL C.l 1 _ k23109.1) mem2 hmem2 19872 128 60 (by decide) (by decide)
    (by rw [eS]; exact hno) 22669 (C.jd 22669 (by decide))
    (M4f :: M3f :: 32 :: 0x5911 :: M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4660 :: 1 :: sg :: helper ::
      y4 :: S) 136 m1
  rw [eS] at I1
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1_87 mem2 19872 r1 w1 mem3 _ hno I1 hz1
  obtain ⟨buf2, R1'⟩ := reach4_of_reach3 E _ _ out R1 (by intro h; cases h)
  -- the first two words of the record
  obtain ⟨m3, RB⟩ := stBG87 E impl helper hash fw T C X (19872 + r1) w1 sw 1 sg y4 S mem3 136 buf2 (by omega) m2
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 20064 (wadd (wxor M3f w1) M4f)) 20096
    (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)) := ⟨_, rfl⟩
  rw [← em4] at RB
  have hmem4 : ∀ a, mem4 a < 256 := by rw [em4]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I1.bytes)
  -- the second filter
  have eS2 : lst (fun t => mem4 (19872 + r1 + 32 + t)) 0 (96 - r1) =
      lst (fun t => mem2 (19872 + r1 + 32 + t)) 0 (96 - r1) := by
    apply lst_congr
    intro t _ ht
    show mem4 (19872 + r1 + 32 + t) = mem2 (19872 + r1 + 32 + t)
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      I1.far _ (by omega)]
  obtain ⟨r2, w2, mem5, m4, I2, hz2, R2⟩ := filter_run87 E B2 23319 228 28 23315 (by decide) b2_ok
    (loop2_87 E C.l C.jd) rfl (Rec.byteR E 23108 hL C.l 207 91 (bL (207, 91) (by decide)))
    (codeAt_of_slice _ 23108 hL C.l 208 _ k23316.1) mem4 hmem4 (19872 + r1 + 32) (96 - r1) 28 (by decide)
    (by omega) (by rw [eS2]; exact hl2) 0x5911 (C.jd 22801 (by decide))
    (M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4660 :: 1 :: sg :: helper :: y4 :: S) 136 m3
  rw [eS2] at I2
  obtain ⟨hr2, hb2, hA2'⟩ := batch2_87 mem4 (19872 + r1 + 32) (96 - r1) r2 w2 mem5 _ hl2 I2 hz2
  obtain ⟨buf3, R2'⟩ := reach4_of_reach3 E _ _ buf2 R2 (by intro h; cases h)
  -- the record in memory
  obtain ⟨mem7, em7⟩ : ∃ x, x = kmem mem5 w2 sw := ⟨_, rfl⟩
  have hmem7 : ∀ a, mem7 a < 256 := by
    rw [em7, kmem]; exact mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ I2.bytes))
  have hfar5 : ∀ a, 20064 ≤ a → mem5 a = mem4 a := fun a ha => I2.far a (by omega)
  have rec0 : ∀ j, j < 32 → mem7 (20064 + j) = bt j (wadd (wxor M3f w1) M4f) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega), em4, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_in _ _ _ _ hj]
  have rec1 : ∀ j, j < 32 → mem7 (20096 + j) = bt j (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega), em4, mstore_in _ _ _ _ hj]
  have rec2 : ∀ j, j < 32 → mem7 (20128 + j) = bt j (wadd (wxor M3f w2) M4c) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_in _ _ _ _ hj]
  have rec3 : ∀ j, j < 32 → mem7 (20160 + j) = bt j (SW87 (bt 4 sw) (bt 5 sw) (bt 6 sw) (bt 7 sw)) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_in _ _ _ _ hj]
  have rsel : ∀ j, j < 32 → mem7 (20032 + j) = bt j SELW := by
    intro j hj
    rw [em7, kmem, mstore_in _ _ _ _ hj]
  have hK : ∀ v ∈ readMem mem7 20032 160, v < 256 := rm_lt mem7 _ _ hmem7
  have kb : ∀ x, x < 160 → (cdOfL (readMem mem7 20032 160) x).toNat = mem7 (20032 + x) := by
    intro x hx
    rw [cdOfL_toNat _ hK, rm_getD _ _ _ _ hx]
  refine ⟨readMem mem7 20032 160, ⟨rm_length _ _ _, hK, ?_, ?_⟩, ?_⟩
  · -- the selector
    exact sel_of_bytes _ (fun j hj => by rw [kb j (by omega), rsel j hj])
  · -- the record
    refine record_ok87 _ out w1 w2 sw hbytes I1.wlt I2.wlt hsw _ hA1 (fun i hi => by rw [hA2 i hi, hA2' i hi])
      hb1 hb2 ?_ ?_ ?_ ?_
    · intro i hi
      rw [kb _ (by omega), show 20032 + (32 + i) = 20064 + i by omega, rec0 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show 20032 + (64 + i) = 20096 + i by omega, rec1 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show 20032 + (96 + i) = 20128 + i by omega, rec2 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show 20032 + (128 + i) = 20160 + i by omega, rec3 i (by omega)]
  · -- the kernel call and the stores of the tail
    intro out2 hc2 hl2' hb2'
    rw [em7] at hc2
    obtain ⟨m5, RC⟩ := stCG87 E impl helper hash fw T C X (19872 + r1 + 32 + r2) w2 sw sg y4 S mem5 136 buf3 hsg
      (by omega) out2 hc2 hl2' m4
    rw [← em7] at RC
    refine ⟨_, m5, reach4_trans RA (reach4_trans R1' (reach4_trans RB (reach4_trans R2' RC))), ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · exact mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ (wm_lt _ _ _ hmem7 hb2'))))
    · rw [tmem, wordAt_congr _ (mstore (writeMem mem7 18016 out2) 2144 T) 2144 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
          mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ C.tLt
    · rw [tmem, wordAt_congr _ (mstore (mstore (writeMem mem7 18016 out2) 2144 T) 2176 helper) 2176 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ C.helperLt
    · rw [tmem, wordAt_congr _ (mstore (mstore (mstore (writeMem mem7 18016 out2) 2144 T) 2176 helper) 2208
        (cdword E.toEnv.cd sg)) 2208 (fun j hj => by rw [mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
    · rw [tmem]
      exact wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
    · intro j hj
      rw [tmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)),
        mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)),
        wm_in _ _ _ _ (by omega) (by omega), show 18016 + j - 18016 = j by omega]
    · intro a ha1 ha2
      rw [tmem, mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega),
        mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), em7, kmem, mstore_out _ _ _ _ (by omega),
        mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]
      have e5 : mem5 a = mem4 a := by
        rcases ha2 with h | h
        · exact I2.low a (by omega)
        · exact I2.far a (by omega)
      rw [e5, em4, mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]
      have e3 : mem3 a = mem2 a := by
        rcases ha2 with h | h
        · exact I1.low a (by omega)
        · exact I1.far a (by omega)
      rw [e3, hfr2 a (by omega)]

end

/-- The challenge stage of DFQ87X2, the kernel being the code of the contract itself. -/
theorem stage_challengeG87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E)
    (sg y4 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hsg : sg + 32 < 2^256)
    (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem mem 18048 64) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (c : Nat → Nat) (hc : sampleNoble .l87 (sgnOf out) (out.drop 8) = some c)
    (callee : List Nat → Env3) (SC : SelfCall87 E fw callee) (m : Nat) :
    ∃ M m' bb, Reach4 E ((.run ⟨22310, 0x4660 :: fw :: sg :: helper :: y4 :: S, mem, rds⟩, m), buf)
        ((.run ⟨15507, y4 :: S, M, 2048⟩, m'), bb) ∧
      (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
      wordAt M 2208 = cdword E.toEnv.cd sg ∧ wordAt M 2240 = cdword E.toEnv.cd (sg + 32) ∧
      BlockOK c (readMem M 18016 2048) ∧
      ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < 18016 ∨ 20192 ≤ a) → M a = mem a := by
  have hd : ∀ v ∈ out.drop 8, v < 256 := fun v hv => hbytes v (List.mem_of_mem_drop hv)
  have hm := map_mod (out.drop 8) hd
  have hno : (accepted 60 196 (out.drop 8)).length = 60 := by
    unfold sampleNoble Ball.runN at hc
    rw [hm] at hc
    cases hn : Ball.noble Level.l87.tau (256 - Level.l87.tau) (sgnOf out) Ball.zero (out.drop 8) with
    | none => rw [hn] at hc; simp at hc
    | some r => exact noble_len _ _ _ _ _ r hn
  obtain ⟨K, ⟨hKl, _, hsel, hrec⟩, hrest⟩ := stage_runG87 E impl helper hash fw T C X sg y4 S mem rds buf hsg hmem out
    hcall hlen hbytes hno m
  have KC := SC.code K
  obtain ⟨B, m', hB, hok⟩ := L5g.dfq87x2_draw (callee K) KC.disp KC.kern KC.dj (by rw [SC.cd]; exact hsel)
    (by rw [SC.size]; exact hKl)
    (fun i => (accepted 60 196 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2)
    (fun i hi => by rw [SC.cd]; exact hrec i hi) (fun _ => 0) 0 (fun _ _ _ => rfl)
  obtain ⟨hcB, hbB⟩ := SC.ret K B m' hB
  obtain ⟨M, m'', RR, hMb, w1, w2, w3, w4, hblock, hframe⟩ := hrest B hcB hok.1 hbB
  have eB : readMem M 18016 2048 = B := by
    apply List.ext_getElem?
    intro j
    by_cases hj : j < 2048
    · have a := rm_getD M 18016 2048 j hj
      rw [hblock j hj, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD] at a
      have l1 : j < (readMem M 18016 2048).length := by rw [rm_length]; exact hj
      have l2 : j < B.length := by rw [hok.1]; exact hj
      rw [List.getElem?_eq_getElem l1, List.getElem?_eq_getElem l2] at a ⊢
      exact congrArg some a
    · rw [List.getElem?_eq_none (by rw [rm_length]; omega), List.getElem?_eq_none (by rw [hok.1]; omega)]
  have eC : drawC87 (fun i => (accepted 60 196 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2) = c := by
    funext k
    have := draw87_sample (sgnOf out) (out.drop 8) c hc k
    rw [hm] at this
    exact this
  refine ⟨M, m'', B, RR, hMb, w1, w2, w3, w4, ?_, hframe⟩
  rw [eB, ← eC]
  exact hok

/-- From the challenge stage to RETURN: the stage, then the tail of DFQ87X2 (`L5d.dfq87x2_tail`).

    At 22310 the memory holds what the earlier stages of the host left: c̃ at 18048, the forward blocks
    of the seven polynomials of the response at 3680, the eight mask words of the hints at 3424, µ at
    2592, the addresses of the six key contracts at 2336 and the two return words at 2272 and 2304.
    The verifier returns the first return word exactly when the 64 bytes of c̃ in the calldata are the
    first 64 bytes of the helper output on µ followed by Noble's w1 encoding, computed for the response,
    the hint rows and the challenge that `sampleNoble .l87` draws from the helper output on c̃. -/
theorem stage_tailG87 (key : Key) (z : Nat → Poly) (h : Rows) (H : List Nat → List Nat)
    (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E)
    (hg : CodeAt E.toEnv.code 15507 L5d.glueB87) (hi : CodeAt E.toEnv.code 16187 (L5d.invCode87 L5d.ZS87))
    (hjd : ∀ t ∈ L5d.jd87, E.toEnv.jd t = true)
    (sg y4 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hsg : sg + 64 < 2^256)
    (hmem : ∀ a, mem a < 256)
    (hH : ∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) (c : Nat → Nat)
    (hc : sampleNoble .l87 (sgnOf (H (readMem mem 18048 64))) ((H (readMem mem 18048 64)).drop 8) = some c)
    (callee : List Nat → Env3) (SC : SelfCall87 E fw callee)
    (hz : ∀ j, j < 7 → BlockOK (z j) (readMem mem (3680 + 2048 * j) 2048))
    (hmask : ∀ r, r < 8 → ∀ k, k < 256 → (wordAt mem (3424 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hTm : ∀ I, I.length = 8192 → E.toEnv.call T I = runCode QT87.termImage I) (dir : Nat → List UInt8)
    (hS : ∀ cc, cc < 6 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * cc)) I =
      runCode (S87.slabCode key (L5d.firstC cc) (L5d.nqC cc) 384 ++ dir cc) I) :
    let u := uOf87 z c
    let w1 := (List.range 8).flatMap fun r => (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat
    let out := H (readMem mem 2592 64 ++ w1)
    RunEnd E ⟨22310, 0x4660 :: fw :: sg :: helper :: y4 :: S, mem, rds⟩ buf
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sg 32 = out.take 32 ∧
          readMem (fun a => (E.toEnv.cd a).toNat) (sg + 32) 32 = (out.drop 32).take 32
        then readMem mem 2272 32 else readMem mem 2304 32)) := by
  intro u w1 out m
  obtain ⟨M, m1, bb, RR, hMb, e44, e76, e08, e40, hblk, hfr⟩ := stage_challengeG87 E impl helper hash fw T C X sg y4 S
    mem rds buf (by omega) hmem (H (readMem mem 18048 64)) (hH _ (by rw [rm_length]; decide)) (hHl _) (hHb _)
    c hc callee SC m
  have keep : ∀ a n, 2272 ≤ a → a + n ≤ 18016 → readMem M a n = readMem mem a n := fun a n h1 h2 =>
    rm_ext M mem a a n (fun j hj => hfr (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have keepw : ∀ a, 2272 ≤ a → a + 32 ≤ 18016 → wordAt M a = wordAt mem a := fun a h1 h2 =>
    wordAt_congr M mem a (fun j hj => hfr (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have cw : ∀ o w, wordAt M o = cdword E.toEnv.cd w → o + 32 ≤ 2272 → 
      readMem M o 32 = readMem (fun x => (E.toEnv.cd x).toNat) w 32 := by
    intro o w e _
    apply rm_ext
    intro j hj
    rw [← bt_wordAt M o j hMb hj, e, Dec.cdword_bt _ _ _ hj]
  have hF : ∀ g, g < 2 → L5.ForwardOutN 4 (cdOfL (readMem M (3680 + 8192 * g) 8192)) (u g) := by
    intro g hg2
    have := L5.forwardOutN_of_blocks 4 M hMb (3680 + 8192 * g) (u g) (fun j hj => by
      show BlockOK (uOf87 z c g j) _
      unfold uOf87
      by_cases hlt : 4 * g + j < 7
      · rw [if_pos hlt, show 3680 + 8192 * g + 2048 * j = 3680 + 2048 * (4 * g + j) by omega,
          keep _ _ (by omega) (by omega)]
        exact hz _ hlt
      · rw [if_neg hlt, show 3680 + 8192 * g + 2048 * j = 18016 by omega]
        exact hblk)
    exact this
  have tl := L5d.dfq87x2_tail key u h H E hg hi hjd M hMb (y4 :: S) 2048 m1 hF
    (by rw [e44]; exact hTm) dir
    (fun cc hcc I => by rw [keepw _ (by omega) (by omega)]; exact hS cc hcc I)
    (fun r hr k hk => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr k hk)
    (by rw [e76]; exact fun I hI => hH I (by rw [hI]; decide)) hHl hHb
  rw [keep 2592 64 (by omega) (by omega), keep 2272 32 (by omega) (by omega), keep 2304 32 (by omega) (by omega),
    cw 2208 sg e08 (by omega), cw 2240 (sg + 32) e40 (by omega)] at tl
  obtain ⟨m2, R2⟩ := tl
  obtain ⟨bb2, R2'⟩ := reach4_of_reach3 E _ _ bb R2 (by intro e; split at e <;> cases e)
  exact ⟨m2, bb2, reach4_trans RR R2'⟩

end MLDSA.KS.H87
