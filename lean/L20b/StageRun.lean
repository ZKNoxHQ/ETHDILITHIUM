/- SPDX-License-Identifier: MIT
   The challenge stage of DFQ44G3 as one run (port of L18b/StageRun.lean with the ML-DSA-44 stage of
   L5f/Stage44.lean): the generated pieces `pStAG`, `pStBG`, `pStCG` (L20b/HRf.lean) and the two filters
   (L20b/Loop.lean), from 58848 to the jump into the tail at 50156.

   The slot of the stage is 11456 (0x2cc0): c̃ (32 bytes) at 11488, the helper output (136 bytes) at 13304,
   the candidates at 13312, the guard at 13440, the selector word of the kernel call at 13472 and the four
   record words at 13504, 13536, 13568, 13600.

   stage_run44G: when the 128 candidate bytes of the helper output supply the 39 draws, the calldata of the
   kernel call is a well-formed record (`R44.RecOK44`), and once the kernel returns its 2048 bytes the stage
   writes them at 11456, stores the terminal, the helper and c̃ at 2144, 2176, 2208, and jumps to 50156; the
   memory outside [11456, 13632) and [2144, 2240) is unchanged. -/
import L20b.Loop
import L20b.HRf
import L20b.Decode

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Rec (flg bt_lt bt_wordAt wordAt_lt pend lst lst_congr lst_getD lst_of_list lst_length
  wadd_small getD_lt wm_lt getD_drop wordAt_mstore wordAt_congr wordAt_bytes sgnOf cdOfL_toNat rm_lt mstore_lt
  mstore_in M4a M8 C0 C1 C2)
open MLDSA.KS.R44 (M3f M4c M8b B1 B2 b1_ok b2_ok batch1_44 batch2_44 record_ok44 RecOK44)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (SELW)

/-- The memory after the helper call: the marker stored over the length word of c̃ at 11456 for the call, its
    136 bytes at 13304, the length word 32 stored back, then the 64 zero bytes read from beyond the calldata at
    13440. -/
def gmem (E : Env3) (mem : Nat → Nat) (out : List Nat) : Nat → Nat :=
  writeMem (mstore (writeMem (mstore mem 0x2cc0 MARK) 13304 out) 0x2cc0 32) 13440
    ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)

/-- The memory of the kernel call: the last two words of the record and the selector word. -/
def kmem (mem : Nat → Nat) (w sw : Nat) : Nat → Nat :=
  mstore (mstore (mstore mem 13568 (wadd (wxor M3f w) M4c)) 13600 (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b))
    13472 SELW

/-- The memory at the tail: the stores of the terminal, the helper and c̃. -/
def tmem (E : Env3) (T helper sg : Nat) (mem : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore mem 2144 T) 2176 helper) 2208 (cdword E.toEnv.cd sg)

theorem stA44 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (out : List Nat)
    (hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 11488 32) = some out) (hlen : out.length = 136) :
    Run E ⟨58848, 0x2cc0 :: fw :: helper :: sg :: y :: S, mem, rds⟩ buf
      ⟨59690, 13312 :: 59233 :: M4a :: M3f :: 24 :: 0xe7f3 :: M4c :: wordAt (gmem E mem out) 13304 :: M8b :: M3f ::
        128 :: fw :: 0x2cc0 :: 1 :: helper :: sg :: y :: S, gmem E mem out, 136⟩ out := by
  have hout : out.take 136 = out := List.take_of_length_le (by omega)
  have h := pStAG E impl helper fw T C fw helper sg y S mem rds buf out
    (by rw [show (64 : Nat) = 32 + 32 from rfl, rm_mark]; exact hcall) (by rw [hlen]; decide)
  rw [show wadd 0x2cc0 0x738 = 13304 from rfl, show wadd 0x2cc0 0x7c0 = 13440 from rfl,
    show wadd 0x2cc0 0x740 = 13312 from rfl, hout, hlen,
    show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by decide] at h
  exact h

theorem stB44 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (c w sw ok sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hc : c + 24 < 2^256) :
    Run E ⟨59233, c :: w :: M4a :: M3f :: 24 :: 0xe7f3 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: 0x2cc0 :: ok ::
        helper :: sg :: y :: S, mem, rds⟩ buf
      ⟨59897, (c + 24) :: 0xe7f3 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: 0x2cc0 :: ok :: helper :: sg ::
        y :: S,
        mstore (mstore mem 13504 (wadd (wxor M3f w) M4a)) 13536
          (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8),
        rds⟩ buf := by
  have h := pStBG E impl helper fw T C c w sw fw ok helper sg y S mem rds buf
  rw [wadd_small c 24 hc, show wadd 0x2cc0 0x800 = 13504 from rfl, show wadd 0x2cc0 0x820 = 13536 from rfl] at h
  exact h

theorem stC44 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (c w sw sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hc : c ≤ 13425) (out2 : List Nat) (hcall : E.toEnv.call fw (readMem (kmem mem w sw) 13472 160) = some out2)
    (hl : out2.length = 2048) :
    Run E ⟨59379, c :: w :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: 0x2cc0 :: 1 :: helper :: sg ::
        y :: S, mem, rds⟩ buf
      ⟨50156, y :: S, tmem E T helper sg (writeMem (kmem mem w sw) 11456 out2), 2048⟩ out2 := by
  have hout : out2.take 0x800 = out2 := List.take_of_length_le (by omega)
  have h := pStCG E impl helper fw T C c w sw fw 1 helper sg y S mem rds buf out2 (by decide)
    (by rw [show wadd 0x2cc0 0x7b1 = 13425 from rfl, if_neg (by omega)])
    (by
      rw [show wadd 0x2cc0 0x840 = 13568 from rfl, show wadd 0x2cc0 0x860 = 13600 from rfl,
        show wadd 0x2cc0 0x7e0 = 13472 from rfl, show wadd 128 32 = 160 from rfl]
      exact hcall)
    (by rw [hl]; decide)
  rw [show wadd 0x2cc0 0x840 = 13568 from rfl, show wadd 0x2cc0 0x860 = 13600 from rfl,
    show wadd 0x2cc0 0x7e0 = 13472 from rfl, hout, hl] at h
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
    128 candidate bytes supply the 39 draws. -/
theorem stage_run44G (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 11488 32) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 39 217 (out.drop 8)).length = 39) (m : Nat) :
    ∃ K, RecOK44 K out ∧ ∀ out2, E.toEnv.call fw K = some out2 → out2.length = 2048 → (∀ v ∈ out2, v < 256) →
      ∃ M m', Reach4 E ((.run ⟨58848, 0x2cc0 :: fw :: helper :: sg :: y :: S, mem, rds⟩, m), buf)
          ((.run ⟨50156, y :: S, M, 2048⟩, m'), out2) ∧
        (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
        wordAt M 2208 = cdword E.toEnv.cd sg ∧
        (∀ j, j < 2048 → M (11456 + j) = out2.getD j 0) ∧
        ∀ a, (a < 2144 ∨ 2240 ≤ a) → (a < 11456 ∨ 13632 ≤ a) → M a = mem a := by
  -- the helper call, the masks
  obtain ⟨m1, RA⟩ := stA44 E impl helper fw T C sg y S mem rds buf out hcall hlen m
  obtain ⟨mem2, em2⟩ : ∃ x, x = gmem E mem out := ⟨_, rfl⟩
  rw [← em2] at RA
  have hG : ∀ v ∈ (List.range 64).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat), v < 256 := by
    intro v hv
    obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
    exact UInt8.toNat_lt _
  have hmem2 : ∀ a, mem2 a < 256 := by
    rw [em2]; exact wm_lt _ _ _ (mstore_lt _ _ _ (wm_lt _ _ out (mstore_lt _ _ _ hmem) hbytes)) hG
  have hGl : ((List.range 64).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat)).length = 64 := by simp
  have hstr : ∀ j, j < 136 → mem2 (13304 + j) = out.getD j 0 := by
    intro j hj
    rw [em2, gmem, wm_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      wm_in _ _ _ _ (by omega) (by omega), show 13304 + j - 13304 = j by omega]
  have hfr2 : ∀ a, (a < 11456 ∨ 13504 ≤ a) → mem2 a = mem a := by
    intro a ha
    rw [em2, gmem, wm_out _ _ _ _ (by rw [hGl]; omega), Rec.mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega)]
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 13304 := ⟨_, rfl⟩
  rw [← esw] at RA
  have hsw : ∀ a, a < 8 → bt a sw = out.getD a 0 := by
    intro a ha
    rw [esw, bt_wordAt _ _ a hmem2 (by omega), hstr a (by omega)]
  -- the first filter
  have eS : lst (fun t => mem2 (13312 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (13312 + (0 + t)) = _
    rw [getD_drop, show 13312 + (0 + t) = 13304 + (8 + t) by omega, hstr _ (by omega)]
  obtain ⟨r1, w1, mem3, m2, I1, hz1, R1⟩ := filter_run44G E B1 59694 217 24 59690 (by decide) b1_ok
    (loop1_44G E C.l C.jd) rfl (Rec.byteR E 59690 hL C.l 0 91 (bL (0, 91) (by decide)))
    (codeAt_of_slice _ 59690 hL C.l 1 _ k59691.1) mem2 hmem2 13312 128 39 (by decide) (by decide)
    (by rw [eS]; exact hno) 59233 (C.jd 59233 (by decide))
    (M4a :: M3f :: 24 :: 0xe7f3 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: 0x2cc0 :: 1 :: helper :: sg ::
      y :: S) 136 m1
  rw [eS] at I1
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1_44 mem2 13312 r1 w1 mem3 _ hno I1 hz1
  obtain ⟨buf2, R1'⟩ := reach4_of_reach3 E _ _ out R1 (by intro h; cases h)
  -- the first two words of the record
  obtain ⟨m3, RB⟩ := stB44 E impl helper fw T C (13312 + r1) w1 sw 1 sg y S mem3 136 buf2 (by omega) m2
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 13504 (wadd (wxor M3f w1) M4a)) 13536
    (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := ⟨_, rfl⟩
  rw [← em4] at RB
  have hmem4 : ∀ a, mem4 a < 256 := by rw [em4]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I1.bytes)
  -- the second filter
  have eS2 : lst (fun t => mem4 (13312 + r1 + 24 + t)) 0 (104 - r1) =
      lst (fun t => mem3 (13312 + r1 + 24 + t)) 0 (104 - r1) := by
    apply lst_congr
    intro t _ ht
    show mem4 (13312 + r1 + 24 + t) = mem3 (13312 + r1 + 24 + t)
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))]
  obtain ⟨r2, w2, mem5, m4, I2, hz2, R2⟩ := filter_run44G E B2 59901 241 15 59897 (by decide) b2_ok
    (loop2_44G E C.l C.jd) rfl (Rec.byteR E 59690 hL C.l 207 91 (bL (207, 91) (by decide)))
    (codeAt_of_slice _ 59690 hL C.l 208 _ k59898.1) mem4 hmem4 (13312 + r1 + 24) (104 - r1) 15 (by decide)
    (by omega) (by rw [eS2]; exact hl2) 0xe7f3 (C.jd 59379 (by decide))
    (M4c :: sw :: M8b :: M3f :: 128 :: fw :: 0x2cc0 :: 1 :: helper :: sg :: y :: S) 136 m3
  rw [eS2] at I2
  obtain ⟨hr2, hb2, hA2'⟩ := batch2_44 mem4 (13312 + r1 + 24) (104 - r1) r2 w2 mem5 _ hl2 I2 hz2
  obtain ⟨buf3, R2'⟩ := reach4_of_reach3 E _ _ buf2 R2 (by intro h; cases h)
  -- the record in memory
  obtain ⟨mem7, em7⟩ : ∃ x, x = kmem mem5 w2 sw := ⟨_, rfl⟩
  have hmem7 : ∀ a, mem7 a < 256 := by
    rw [em7, kmem]; exact mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ I2.bytes))
  have hfar5 : ∀ a, 13504 ≤ a → mem5 a = mem4 a := fun a ha => I2.far a (by omega)
  have rec0 : ∀ j, j < 32 → mem7 (13504 + j) = bt j (wadd (wxor M3f w1) M4a) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega), em4, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_in _ _ _ _ hj]
  have rec1 : ∀ j, j < 32 → mem7 (13536 + j) =
      bt j (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega), em4, mstore_in _ _ _ _ hj]
  have rec2 : ∀ j, j < 32 → mem7 (13568 + j) = bt j (wadd (wxor M3f w2) M4c) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_in _ _ _ _ hj]
  have rec3 : ∀ j, j < 32 → mem7 (13600 + j) = bt j (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b) := by
    intro j hj
    rw [em7, kmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_in _ _ _ _ hj]
  have rsel : ∀ j, j < 32 → mem7 (13472 + j) = bt j SELW := by
    intro j hj
    rw [em7, kmem, mstore_in _ _ _ _ hj]
  have hK : ∀ v ∈ readMem mem7 13472 160, v < 256 := rm_lt mem7 _ _ hmem7
  have kb : ∀ x, x < 160 → (cdOfL (readMem mem7 13472 160) x).toNat = mem7 (13472 + x) := by
    intro x hx
    rw [cdOfL_toNat _ hK, rm_getD _ _ _ _ hx]
  refine ⟨readMem mem7 13472 160, ⟨rm_length _ _ _, hK, ?_, ?_⟩, ?_⟩
  · -- the selector
    exact sel_of_bytes _ (fun j hj => by rw [kb j (by omega), rsel j hj])
  · -- the record
    refine record_ok44 _ out w1 w2 sw hbytes I1.wlt I2.wlt hsw _ hA1 (fun i hi => by rw [hA2 i hi, hA2' i hi])
      hb1 hb2 ?_ ?_ ?_ ?_
    · intro i hi
      rw [kb _ (by omega), show 13472 + (32 + i) = 13504 + i by omega, rec0 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show 13472 + (64 + i) = 13536 + i by omega, rec1 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show 13472 + (96 + i) = 13568 + i by omega, rec2 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show 13472 + (128 + i) = 13600 + i by omega, rec3 i (by omega)]
  · -- the kernel call and the stores of the tail
    intro out2 hc2 hl2' hb2'
    rw [em7] at hc2
    obtain ⟨m5, RC⟩ := stC44 E impl helper fw T C (13312 + r1 + 24 + r2) w2 sw sg y S mem5 136 buf3
      (by omega) out2 hc2 hl2' m4
    rw [← em7] at RC
    refine ⟨_, m5, reach4_trans RA (reach4_trans R1' (reach4_trans RB (reach4_trans R2' RC))), ?_, ?_, ?_, ?_, ?_, ?_⟩
    · exact mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ (wm_lt _ _ _ hmem7 hb2')))
    · rw [tmem, wordAt_congr _ (mstore (writeMem mem7 11456 out2) 2144 T) 2144 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ C.tLt
    · rw [tmem, wordAt_congr _ (mstore (mstore (writeMem mem7 11456 out2) 2144 T) 2176 helper) 2176 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ C.helperLt
    · rw [tmem]
      exact wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
    · intro j hj
      rw [tmem, mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)),
        mstore_out _ _ _ _ (Or.inr (by omega)),
        wm_in _ _ _ _ (by omega) (by omega), show 11456 + j - 11456 = j by omega]
    · intro a ha1 ha2
      rw [tmem, mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega),
        wm_out _ _ _ _ (by omega), em7, kmem, mstore_out _ _ _ _ (by omega),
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

end L20b
