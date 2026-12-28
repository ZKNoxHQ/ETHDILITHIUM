/- SPDX-License-Identifier: MIT
   The challenge stage of DFQ87G3 as one run: the three generated pieces (H87Stage.lean) and the two
   filters (Loop87.lean), from 57626 to the jump into the tail at 50815.

   stA87, stB87, stC87: the pieces with the concrete addresses of the stage (slot 17920).
   stage_run87: when the 128 candidate bytes of the helper output supply the 60 draws, the calldata of
   the kernel call is a well-formed record (`RecOK87`), and once the kernel returns its 2048 bytes the
   stage writes them at 17920, stores the terminal, the helper and the two words of c̃ at 2144, 2176,
   2208, 2240, and jumps to 50815; the memory outside [17920, 20096) and [2144, 2272) is unchanged. -/
import L18b.Stage
import L18b.HRf

set_option autoImplicit false

namespace L18b
open MLDSA.KS.H87 (M3f M4f M4c M8f C3w m3f_bt m4f_bt m4c_bt sp0 sp1 sp2 sp3 SW87 sign_word87)
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Rec (flg bt_lt bt_wordAt wordAt_lt pend lst lst_congr lst_getD lst_of_list lst_length
  wadd_small getD_lt wm_lt getD_drop wordAt_mstore wordAt_congr wordAt_bytes sgnOf cdOfL_toNat rm_lt mstore_lt
  mstore_in)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.L5g (DrawOK87)
open MLDSA.KS.H87 (SELW)

/-- The memory after the helper call: the marker stored over the length word of c̃ at 17920 for the call, its
    136 bytes at 19768, the length word 64 stored back, then the 64 zero bytes read from beyond the calldata at
    19904. -/
def gmem (E : Env3) (mem : Nat → Nat) (out : List Nat) : Nat → Nat :=
  writeMem (mstore (writeMem (mstore mem 0x4600 MARK) 19768 out) 0x4600 64) 19904
    ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)

/-- The memory of the kernel call: the last two words of the record and the selector word. -/
def kmem (mem : Nat → Nat) (w sw : Nat) : Nat → Nat :=
  mstore (mstore (mstore mem 20032 (wadd (wxor M3f w) M4c)) 20064 (SW87 (bt 4 sw) (bt 5 sw) (bt 6 sw) (bt 7 sw)))
    19936 SELW

/-- The memory at the tail: the stores of the terminal, the helper and the two words of c̃. -/
def tmem (E : Env3) (T helper sg : Nat) (mem : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore mem 2144 T) 2176 helper) 2208 (cdword E.toEnv.cd sg)) 2240
    (cdword E.toEnv.cd (sg + 32))

theorem stA87 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)
    (sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (out : List Nat)
    (hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 17952 64) = some out) (hlen : out.length = 136) :
    Run E ⟨57626, 0x4600 :: fw :: sg :: helper :: y :: S, mem, rds⟩ buf
      ⟨58506, 19776 :: 58021 :: M4f :: M3f :: 32 :: 0xe329 :: M4c :: wordAt (gmem E mem out) 19768 :: M8f :: M3f ::
        128 :: fw :: 0x4600 :: 1 :: sg :: helper :: y :: S, gmem E mem out, 136⟩ out := by
  have hout : out.take 136 = out := List.take_of_length_le (by omega)
  have h := pStAG E impl helper fw T C fw sg helper y S mem rds buf out
    (by rw [show (96 : Nat) = 32 + 64 from rfl, rm_mark]; exact hcall) (by rw [hlen]; decide)
  rw [show wadd 0x4600 0x738 = 19768 from rfl, show wadd 0x4600 0x7c0 = 19904 from rfl,
    show wadd 0x4600 0x740 = 19776 from rfl, hout, hlen,
    show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by decide] at h
  exact h

theorem stB87 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)
    (c w sw ok sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hc : c + 32 < 2^256) :
    Run E ⟨58021, c :: w :: M4f :: M3f :: 32 :: 0xe329 :: M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4600 :: ok ::
        sg :: helper :: y :: S, mem, rds⟩ buf
      ⟨58713, (c + 32) :: 0xe329 :: M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4600 :: ok :: sg :: helper ::
        y :: S,
        mstore (mstore mem 19968 (wadd (wxor M3f w) M4f)) 20000 (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)),
        rds⟩ buf := by
  have h := pStBG E impl helper fw T C c w sw fw ok sg helper y S mem rds buf
  rw [wadd_small c 32 hc, show wadd 0x4600 0x800 = 19968 from rfl, show wadd 0x4600 0x820 = 20000 from rfl] at h
  exact h

theorem stC87 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)
    (c w sw sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hsg : sg + 32 < 2^256)
    (hc : c ≤ 19876) (out2 : List Nat) (hcall : E.toEnv.call fw (readMem (kmem mem w sw) 19936 160) = some out2)
    (hl : out2.length = 2048) :
    Run E ⟨58153, c :: w :: M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4600 :: 1 :: sg :: helper ::
        y :: S, mem, rds⟩ buf
      ⟨50815, y :: S, tmem E T helper sg (writeMem (kmem mem w sw) 17920 out2), 2048⟩ out2 := by
  have hout : out2.take 0x800 = out2 := List.take_of_length_le (by omega)
  have h := pStCG E impl helper fw T C c w sw fw 1 sg helper y S mem rds buf out2 (by decide)
    (by rw [show wadd 0x4600 0x7a4 = 19876 from rfl, if_neg (by omega)])
    (by
      rw [show wadd 0x4600 0x840 = 20032 from rfl, show wadd 0x4600 0x860 = 20064 from rfl,
        show wadd 0x4600 0x7e0 = 19936 from rfl, show wadd 128 32 = 160 from rfl]
      exact hcall)
    (by rw [hl]; decide)
  rw [show wadd 0x4600 0x840 = 20032 from rfl, show wadd 0x4600 0x860 = 20064 from rfl,
    show wadd 0x4600 0x7e0 = 19936 from rfl, wadd_small sg 32 hsg, hout, hl] at h
  exact h

/-- The selector of a calldata whose first word is `SELW`. -/
theorem sel_of_bytes (K : List Nat) (h : ∀ j, j < 32 → (cdOfL K j).toNat = bt j SELW) :
    Dec.selector (cdOfL K) = 0xface6501 := by
  have e : cdword (cdOfL K) 0 = SELW := by
    show wordAt (fun a => (cdOfL K a).toNat) 0 = SELW
    apply wordAt_bytes _ _ _ (by decide)
    intro j hj
    show (cdOfL K (0 + j)).toNat = _
    rw [Nat.zero_add, h j hj]
  show wshr 224 (cdword (cdOfL K) 0) = 0xface6501
  rw [e]
  decide

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

set_option maxHeartbeats 1600000 in
/-- The challenge stage, from the call of the helper on c̃ to the jump into the tail, when the first
    128 candidate bytes supply the 60 draws. -/
theorem stage_run87 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)
    (sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hsg : sg + 32 < 2^256)
    (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 17952 64) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 60 196 (out.drop 8)).length = 60) (m : Nat) :
    ∃ K, RecOK87 K out ∧ ∀ out2, E.toEnv.call fw K = some out2 → out2.length = 2048 → (∀ v ∈ out2, v < 256) →
      ∃ M m', Reach4 E ((.run ⟨57626, 0x4600 :: fw :: sg :: helper :: y :: S, mem, rds⟩, m), buf)
          ((.run ⟨50815, y :: S, M, 2048⟩, m'), out2) ∧
        (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
        wordAt M 2208 = cdword E.toEnv.cd sg ∧ wordAt M 2240 = cdword E.toEnv.cd (sg + 32) ∧
        (∀ j, j < 2048 → M (17920 + j) = out2.getD j 0) ∧
        ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < 17920 ∨ 20096 ≤ a) → M a = mem a := by
  -- the helper call, the masks
  obtain ⟨m1, RA⟩ := stA87 E impl helper fw T C sg y S mem rds buf out hcall hlen m
  obtain ⟨mem2, em2⟩ : ∃ x, x = gmem E mem out := ⟨_, rfl⟩
  rw [← em2] at RA
  have hG : ∀ v ∈ (List.range 64).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat), v < 256 := by
    intro v hv
    obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
    exact UInt8.toNat_lt _
  have hmem2 : ∀ a, mem2 a < 256 := by
    rw [em2]; exact wm_lt _ _ _ (mstore_lt _ _ _ (wm_lt _ _ out (mstore_lt _ _ _ hmem) hbytes)) hG
  have hGl : ((List.range 64).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat)).length = 64 := by simp
  have hstr : ∀ j, j < 136 → mem2 (19768 + j) = out.getD j 0 := by
    intro j hj
    rw [em2, gmem, wm_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      wm_in _ _ _ _ (by omega) (by omega), show 19768 + j - 19768 = j by omega]
  have hfr2 : ∀ a, (a < 17920 ∨ 19968 ≤ a) → mem2 a = mem a := by
    intro a ha
    rw [em2, gmem, wm_out _ _ _ _ (by rw [hGl]; omega), Rec.mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega)]
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 19768 := ⟨_, rfl⟩
  rw [← esw] at RA
  have hsw : ∀ a, a < 8 → bt a sw = out.getD a 0 := by
    intro a ha
    rw [esw, bt_wordAt _ _ a hmem2 (by omega), hstr a (by omega)]
  -- the first filter
  have eS : lst (fun t => mem2 (19776 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (19776 + (0 + t)) = _
    rw [getD_drop, show 19776 + (0 + t) = 19768 + (8 + t) by omega, hstr _ (by omega)]
  obtain ⟨r1, w1, mem3, m2, I1, hz1, R1⟩ := filter_run87 E B1 58510 196 32 58506 (by decide) b1_ok
    (loop1_87 E C.l C.jd) rfl (Rec.byteR E 58506 hL C.l 0 91 (bL (0, 91) (by decide)))
    (codeAt_of_slice _ 58506 hL C.l 1 _ k58507.1) mem2 hmem2 19776 128 60 (by decide) (by decide)
    (by rw [eS]; exact hno) 58021 (C.jd 58021 (by decide))
    (M4f :: M3f :: 32 :: 0xe329 :: M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4600 :: 1 :: sg :: helper ::
      y :: S) 136 m1
  rw [eS] at I1
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1_87 mem2 19776 r1 w1 mem3 _ hno I1 hz1
  obtain ⟨buf2, R1'⟩ := reach4_of_reach3 E _ _ out R1 (by intro h; cases h)
  -- the first two words of the record
  obtain ⟨m3, RB⟩ := stB87 E impl helper fw T C (19776 + r1) w1 sw 1 sg y S mem3 136 buf2 (by omega) m2
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 19968 (wadd (wxor M3f w1) M4f)) 20000
    (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)) := ⟨_, rfl⟩
  rw [← em4] at RB
  have hmem4 : ∀ a, mem4 a < 256 := by rw [em4]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I1.bytes)
  -- the second filter
  have eS2 : lst (fun t => mem4 (19776 + r1 + 32 + t)) 0 (96 - r1) =
      lst (fun t => mem2 (19776 + r1 + 32 + t)) 0 (96 - r1) := by
    apply lst_congr
    intro t _ ht
    show mem4 (19776 + r1 + 32 + t) = mem2 (19776 + r1 + 32 + t)
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      I1.far _ (by omega)]
  obtain ⟨r2, w2, mem5, m4, I2, hz2, R2⟩ := filter_run87 E B2 58717 228 28 58713 (by decide) b2_ok
    (loop2_87 E C.l C.jd) rfl (Rec.byteR E 58506 hL C.l 207 91 (bL (207, 91) (by decide)))
    (codeAt_of_slice _ 58506 hL C.l 208 _ k58714.1) mem4 hmem4 (19776 + r1 + 32) (96 - r1) 28 (by decide)
    (by omega) (by rw [eS2]; exact hl2) 0xe329 (C.jd 58153 (by decide))
    (M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4600 :: 1 :: sg :: helper :: y :: S) 136 m3
  rw [eS2] at I2
  obtain ⟨hr2, hb2, hA2'⟩ := batch2_87 mem4 (19776 + r1 + 32) (96 - r1) r2 w2 mem5 _ hl2 I2 hz2
  obtain ⟨buf3, R2'⟩ := reach4_of_reach3 E _ _ buf2 R2 (by intro h; cases h)
  -- the record in memory
  obtain ⟨mem7, em7⟩ : ∃ x, x = kmem mem5 w2 sw := ⟨_, rfl⟩
  have hmem7 : ∀ a, mem7 a < 256 := by
    rw [em7, kmem]; exact mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ I2.bytes))
  have hfar5 : ∀ a, 19968 ≤ a → mem5 a = mem4 a := fun a ha => I2.far a (by omega)
  have rec0 : ∀ j, j < 32 → mem7 (19968 + j) = bt j (wadd (wxor M3f w1) M4f) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega), em4, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_in _ _ _ _ hj]
  have rec1 : ∀ j, j < 32 → mem7 (20000 + j) = bt j (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega), em4, mstore_in _ _ _ _ hj]
  have rec2 : ∀ j, j < 32 → mem7 (20032 + j) = bt j (wadd (wxor M3f w2) M4c) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_in _ _ _ _ hj]
  have rec3 : ∀ j, j < 32 → mem7 (20064 + j) = bt j (SW87 (bt 4 sw) (bt 5 sw) (bt 6 sw) (bt 7 sw)) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_in _ _ _ _ hj]
  have rsel : ∀ j, j < 32 → mem7 (19936 + j) = bt j SELW := by
    intro j hj
    rw [em7, kmem, mstore_in _ _ _ _ hj]
  have hK : ∀ v ∈ readMem mem7 19936 160, v < 256 := rm_lt mem7 _ _ hmem7
  have kb : ∀ x, x < 160 → (cdOfL (readMem mem7 19936 160) x).toNat = mem7 (19936 + x) := by
    intro x hx
    rw [cdOfL_toNat _ hK, rm_getD _ _ _ _ hx]
  refine ⟨readMem mem7 19936 160, ⟨rm_length _ _ _, hK, ?_, ?_⟩, ?_⟩
  · -- the selector
    exact sel_of_bytes _ (fun j hj => by rw [kb j (by omega), rsel j hj])
  · -- the record
    refine record_ok87 _ out w1 w2 sw hbytes I1.wlt I2.wlt hsw _ hA1 (fun i hi => by rw [hA2 i hi, hA2' i hi])
      hb1 hb2 ?_ ?_ ?_ ?_
    · intro i hi
      rw [kb _ (by omega), show 19936 + (32 + i) = 19968 + i by omega, rec0 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show 19936 + (64 + i) = 20000 + i by omega, rec1 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show 19936 + (96 + i) = 20032 + i by omega, rec2 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show 19936 + (128 + i) = 20064 + i by omega, rec3 i (by omega)]
  · -- the kernel call and the stores of the tail
    intro out2 hc2 hl2' hb2'
    rw [em7] at hc2
    obtain ⟨m5, RC⟩ := stC87 E impl helper fw T C (19776 + r1 + 32 + r2) w2 sw sg y S mem5 136 buf3 hsg
      (by omega) out2 hc2 hl2' m4
    rw [← em7] at RC
    refine ⟨_, m5, reach4_trans RA (reach4_trans R1' (reach4_trans RB (reach4_trans R2' RC))), ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · exact mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ (wm_lt _ _ _ hmem7 hb2'))))
    · rw [tmem, wordAt_congr _ (mstore (writeMem mem7 17920 out2) 2144 T) 2144 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
          mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ C.tLt
    · rw [tmem, wordAt_congr _ (mstore (mstore (writeMem mem7 17920 out2) 2144 T) 2176 helper) 2176 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ C.helperLt
    · rw [tmem, wordAt_congr _ (mstore (mstore (mstore (writeMem mem7 17920 out2) 2144 T) 2176 helper) 2208
        (cdword E.toEnv.cd sg)) 2208 (fun j hj => by rw [mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
    · rw [tmem]
      exact wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
    · intro j hj
      rw [tmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)),
        mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)),
        wm_in _ _ _ _ (by omega) (by omega), show 17920 + j - 17920 = j by omega]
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

end L18b
