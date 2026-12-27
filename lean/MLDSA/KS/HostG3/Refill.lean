/- SPDX-License-Identifier: MIT
   The challenge stage of the host of DFQ65G3 with the refill of the challenge, composed with the tail
   (the port of Rec/Refill.lean `stage_pre`/`stage_post` and Host/Refill.lean for DFQ65X2).

   stage_preG3: when the first 128 candidates do not supply the 49 draws, from the marked call of the
   helper on c̃ to the entry of the refill at 62019.
   stage_postG3: from the call of the kernel on the raw polynomial (61930) to the entry of the tail.
   PermEnvG: the raw permutation of DFQ65G3 (800 input bytes; the contract routes them to its raw
   entry) and the calldata past its end.
   stageTail_refillG3, stageTail_nG3: the stage and the tail for the tape `tapeN H P n`. -/
import MLDSA.KS.HostG3.RfRun
import MLDSA.KS.HostG3.Verify
import MLDSA.KS.Host.Refill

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
/-- The challenge stage of DFQ65G3 when the first 128 candidates do not supply the 49 draws: from the
    marked call of the helper on c̃ to the entry of the refill at 62019. The calldata reads as zero past
    its end, so 64 zeros follow the candidates. The length word of c̃ (48) is restored after the call. -/
theorem stage_preG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (slot sigoff : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h1 : 2272 ≤ slot) (h2 : slot < 2^64)
    (hmem : ∀ a, mem a < 256) (h48 : wordAt mem slot = 48) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem (mstore mem slot markG) slot 80) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 49 207 (out.drop 8)).length ≠ 49) :
    ∃ M m', Reach3 E (.run ⟨61846, slot :: sigoff :: helper :: R, mem, rds⟩, m)
        (.run ⟨62019, 128 :: slot :: 0x800 :: sigoff :: helper :: R, M, 136⟩, m') ∧
      (∀ a, M a < 256) ∧ ∀ a, (a < slot + 1848 ∨ slot + 2176 ≤ a) → M a = mem a := by
  have a738 : wadd slot 0x738 = slot + 1848 := wadd_small _ _ (by omega)
  have a740 : wadd slot 0x740 = slot + 1856 := wadd_small _ _ (by omega)
  have a7c0 : wadd slot 0x7c0 = slot + 1984 := wadd_small _ _ (by omega)
  have a800 : wadd slot 0x800 = slot + 2048 := wadd_small _ _ (by omega)
  have a820 : wadd slot 0x820 = slot + 2080 := wadd_small _ _ (by omega)
  have a840 : wadd slot 0x840 = slot + 2112 := wadd_small _ _ (by omega)
  have a860 : wadd slot 0x860 = slot + 2144 := wadd_small _ _ (by omega)
  have a7a7 : wadd slot 0x7a7 = slot + 1959 := wadd_small _ _ (by omega)
  have hout : out.take 136 = out := List.take_of_length_le (by omega)
  -- the marker word and the helper call
  have s1 := reach3_step (st3_jumpdest E 61846 (slot :: sigoff :: helper :: R) mem rds m
    (byteR E 61639 tN C.n 207 91 (btN (207, 91) (by decide))))
  obtain ⟨m2, e2⟩ := rt61847 E slot sigoff helper R mem m
  rw [a738] at e2
  have s2 := segR E 61639 tN C.n 208 st61847 _ kt61847 _ mem rds m _ _ m2 e2
  have s3 := reach3_step (st3_call E (61639 + 260) E.toEnv.gas helper slot 80 (slot + 1848) 136
    ((slot + 1848) :: 128 :: slot :: 0 :: sigoff :: helper :: R) (mstore mem slot markG) rds m2
    (byteR E 61639 tN C.n 260 250 (btN (260, 250) (by decide))) out hcall)
  rw [hout, hlen] at s3
  obtain ⟨mem0, em0⟩ : ∃ x, x = writeMem (mstore mem slot markG) (slot + 1848) out := ⟨_, rfl⟩
  rw [← em0] at s3
  obtain ⟨m4, e4⟩ := rt61900 E 1 (slot + 1848) 128 slot (0 :: sigoff :: helper :: R) mem0
    (grow (grow m2 slot 80) (slot + 1848) 136)
  obtain ⟨mem1, em1⟩ : ∃ x, x = mstore mem0 slot 48 := ⟨_, rfl⟩
  rw [← em1] at e4
  have hmem1 : ∀ a, mem1 a < 256 := by
    rw [em1, em0]; exact mstore_lt _ _ _ (wm_lt _ _ out (mstore_lt _ _ _ hmem) hbytes)
  have h1m : ∀ a, (a < slot + 1848 ∨ slot + 1984 ≤ a) → mem1 a = mem a := by
    intro a ha
    by_cases hs : slot ≤ a ∧ a < slot + 32
    · rw [em1, show a = slot + (a - slot) by omega, mstore_in _ _ _ _ (by omega), ← h48, bt_wordAt _ _ _ hmem (by omega)]
    · rw [em1, mstore_out _ _ _ _ (by omega), em0, wm_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]
  have s4 := segR E 61639 tN C.n 261 st61900 _ kt61900 _ mem0 136 _ _ _ m4 e4
  have s5 := reach3_step (st3_rdsize E (61639 + 267)
    (136 :: 1 :: (slot + 1848) :: 128 :: slot :: 0 :: sigoff :: helper :: R) mem1 136 m4
    (byteR E 61639 tN C.n 267 61 (btN (267, 61) (by decide))))
  obtain ⟨m6, e6⟩ := rt61907 E 136 136 1 (slot + 1848) (128 :: slot :: 0 :: sigoff :: helper :: R) mem1 m4
  rw [show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by decide] at e6
  have s6 := segR E 61639 tN C.n 268 st61907 _ kt61907 _ mem1 136 m4 _ _ m6 e6
  have s7 := reach3_step (st3_jumpi_yes E (61639 + 275) 0xf25d 1
    ((slot + 1848) :: 1 :: 128 :: slot :: 0 :: sigoff :: helper :: R) mem1 136 m6
    (byteR E 61639 tN C.n 275 87 (btN (275, 87) (by decide))) (by decide) (C.jd 62045 (by decide)))
  -- the zero guard, the word of signs, the first filter
  have s8 := reach3_step (st3_jumpdest E 62045 ((slot + 1848) :: 1 :: 128 :: slot :: 0 :: sigoff :: helper :: R)
    mem1 136 m6 (byteR E 61639 tN C.n 406 91 (btN (406, 91) (by decide))))
  obtain ⟨m9, e9⟩ := rt62046 E (slot + 1848) 1 128 slot 0 (sigoff :: helper :: R) mem1 m6
  rw [a740, a7c0] at e9
  obtain ⟨mem2, em2⟩ : ∃ x, x = writeMem mem1 (slot + 1984)
    ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) := ⟨_, rfl⟩
  rw [← em2] at e9
  have hmem2 : ∀ a, mem2 a < 256 := by
    rw [em2]
    refine wm_lt mem1 _ _ hmem1 ?_
    intro v hv
    obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
    exact UInt8.toNat_lt _
  have s9 := segR E 61639 tN C.n 407 st62046 _ kt62046 _ mem1 136 m6 _ _ m9 e9
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 (slot + 1848) := ⟨_, rfl⟩
  rw [← esw] at s9
  have s10 := reach3_step (st3_jump E (61639 + 568) 0xf50f
    ((slot + 1856) :: 0xf300 :: M4a :: M3a :: 24 :: 0xf392 :: M4b :: sw :: M3b :: 128 :: slot :: 1 :: sigoff ::
      helper :: R) mem2 136 m9 (byteR E 61639 tN C.n 568 86 (btN (568, 86) (by decide))) (C.jd 62735 (by decide)))
  -- the stream of candidates in memory, and the zeros after them
  have hstr : ∀ j, j < 136 → mem2 (slot + 1848 + j) = out.getD j 0 := by
    intro j hj
    rw [em2, wm_out _ _ _ _ (Or.inl (by omega)), em1, mstore_out _ _ _ _ (Or.inr (by omega)), em0,
      wm_in _ _ _ _ (by omega) (by omega), show slot + 1848 + j - (slot + 1848) = j by omega]
  have hgz : ∀ t, 128 ≤ t → t < 192 → mem2 (slot + 1856 + t) = 0 := by
    intro t h1 h2
    rw [em2, wm_in _ _ _ _ (by omega) (by simp only [List.length_map, List.length_range]; omega)]
    have e : ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD (slot + 1856 + t - (slot + 1984)) 0 =
        (E.toEnv.cd (E.cdsize + (slot + 1856 + t - (slot + 1984)))).toNat := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
      rfl
    rw [e, cdz _ (by omega)]
    rfl
  have eS : lst (fun t => mem2 (slot + 1856 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (slot + 1856 + (0 + t)) = _
    rw [getD_drop, show slot + 1856 + (0 + t) = slot + 1848 + (8 + t) by omega, hstr _ (by omega)]
  have hA : (accepted 49 207 (lst (fun t => mem2 (slot + 1856 + t)) 0 192)).length = 49 :=
    accepted_zeros (fun t => mem2 (slot + 1856 + t)) 128 49 207 0 (by decide) (fun t h1 h2 => by
      show mem2 (slot + 1856 + (0 + t)) = 0
      rw [Nat.zero_add]; exact hgz t h1 h2)
  obtain ⟨r1, w1, mem3, m11, I1, Z1, hz1, R1⟩ := Rec.filter_runQE3 E B1 62739 62936 207 62735 (by decide) (by decide)
    b1_ok (loop1G3 E impl helper C) rfl (byteR E 61639 tN C.n 1096 91 (btN (1096, 91) (by decide)))
    (codeAt_of_slice _ 61639 tN C.n 1097 _ kt62736.1)
    mem2 hmem2 (slot + 1856) 192 49 (by decide) (by omega) hA 0xf300 (C.jd 62208 (by decide))
    (M4a :: M3a :: 24 :: 0xf392 :: M4b :: sw :: M3b :: 128 :: slot :: 1 :: sigoff :: helper :: R) 136 m9
    (fun r w => ZInv mem2 (slot + 1856) 128 49 207 (accepted 49 207 (lst (fun t => mem2 (slot + 1856 + t)) 0 128)) r w)
    (fun r w mm I Z hF => zinv_step B1 207 b1_ok mem2 (slot + 1856) 192 128 49 _ _ r w mm
      (fun t a b => hgz t a (by omega)) I Z hF)
    (zinv_init mem2 hmem2 (slot + 1856) 128 49 207 (fun t a b => hgz t a (by omega)))
  rw [eS] at Z1
  have hb1 := (flg_zero B1 w1 I1.wlt b1_ok.hi).mp hz1
  have hr1 : r1 + 49 ≤ 192 := linv_len mem2 (slot + 1856) 192 49 207 _ r1 w1 mem3 hA I1 |> fun h => by omega
  have hr1z : r1 ≤ 128 := Z1.le
  have sp1 := split24 mem2 (slot + 1856) r1 w1 mem3 192 (by omega) I1.near I1.far hb1
  rw [I1.acc] at sp1
  have hl2 : (accepted 25 231 (lst (fun t => mem3 (slot + 1856 + r1 + 24 + t)) 0 (168 - r1))).length = 25 := by
    have := congrArg List.length sp1
    rw [hA, List.length_append, lst_length, show 192 - r1 - 24 = 168 - r1 by omega] at this
    omega
  -- the first two words of the record, the second filter
  have s11 := reach3_step (st3_jumpdest E 62208 ((slot + 1856 + r1) :: w1 :: M4a :: M3a :: 24 :: 0xf392 :: M4b :: sw ::
    M3b :: 128 :: slot :: 1 :: sigoff :: helper :: R) mem3 136 m11
    (byteR E 61639 tN C.n 569 91 (btN (569, 91) (by decide))))
  obtain ⟨m12, e12⟩ := rec12G3_run E (slot + 1856 + r1) w1 sw slot (1 :: sigoff :: helper :: R) mem3 m11
  rw [a800, a820, wadd_small (slot + 1856 + r1) 24 (by omega)] at e12
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 (slot + 2048) (wadd (wxor M3a w1) M4a)) (slot + 2080)
    (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := ⟨_, rfl⟩
  have hmem4 : ∀ a, mem4 a < 256 := by rw [em4]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I1.bytes)
  rw [← em4] at e12
  have s12 := segR E 61639 tN C.n 570 st62209 _ kt62209 _ mem3 136 m11 _ _ m12 e12
  have s13 := reach3_step (st3_jump E (61639 + 714) 0xf5de
    ((slot + 1856 + r1 + 24) :: 0xf392 :: M4b :: sw :: M3b :: 128 :: slot :: 1 :: sigoff :: helper :: R) mem4 136 m12
    (byteR E 61639 tN C.n 714 86 (btN (714, 86) (by decide))) (C.jd 62942 (by decide)))
  have e43 : ∀ a, a < slot + 2048 → mem4 a = mem3 a := by
    intro a ha
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))]
  have eS2 : ∀ len, slot + 1856 + r1 + 24 + len ≤ slot + 2048 →
      lst (fun t => mem4 (slot + 1856 + r1 + 24 + t)) 0 len = lst (fun t => mem3 (slot + 1856 + r1 + 24 + t)) 0 len := by
    intro len hl
    apply lst_congr
    intro t _ ht
    exact e43 _ (by omega)
  -- the zeros after the candidates, as the second filter reads them
  have hg3 : ∀ a, slot + 1856 + r1 + 24 ≤ a → slot + 1984 ≤ a → a < slot + 2048 → mem3 a = 0 := by
    intro a a1 a2 a3
    by_cases hw : a < slot + 1856 + r1 + 32
    · have := I1.near (a - (slot + 1856 + r1)) (by omega) (by omega)
      rw [show slot + 1856 + r1 + (a - (slot + 1856 + r1)) = a by omega] at this
      rw [this]
      exact Z1.zero _ (by omega) (by omega)
    · rw [I1.far a (by omega)]
      have := hgz (a - (slot + 1856)) (by omega) (by omega)
      rw [show slot + 1856 + (a - (slot + 1856)) = a by omega] at this
      exact this
  have hg4 : ∀ t, 104 - r1 ≤ t → t < 104 - r1 + 32 → mem4 (slot + 1856 + r1 + 24 + t) = 0 := by
    intro t a1 a2
    rw [e43 _ (by omega)]
    exact hg3 _ (by omega) (by omega) (by omega)
  obtain ⟨r2, w2, mem5, m14, I2, Z2, hz2, R2⟩ := Rec.filter_runQE3 E B2 62946 62936 231 62942 (by decide) (by decide)
    b2_ok (loop2G3 E impl helper C) rfl (byteR E 61639 tN C.n 1303 91 (btN (1303, 91) (by decide)))
    (codeAt_of_slice _ 61639 tN C.n 1304 _ kt62943.1)
    mem4 hmem4 (slot + 1856 + r1 + 24) (168 - r1) 25 (by decide) (by omega) (by rw [eS2 _ (by omega)]; exact hl2) 0xf392
    (C.jd 62354 (by decide)) (M4b :: sw :: M3b :: 128 :: slot :: 1 :: sigoff :: helper :: R) 136 m12
    (fun r w => ZInv mem4 (slot + 1856 + r1 + 24) (104 - r1) 25 231
      (accepted 25 231 (lst (fun t => mem4 (slot + 1856 + r1 + 24 + t)) 0 (104 - r1))) r w)
    (fun r w mm I Z hF => zinv_step B2 231 b2_ok mem4 (slot + 1856 + r1 + 24) (168 - r1) (104 - r1) 25 _ _ r w mm hg4 I Z hF)
    (zinv_init mem4 hmem4 (slot + 1856 + r1 + 24) (104 - r1) 25 231 hg4)
  have hb2 := (flg_zero B2 w2 I2.wlt b2_ok.hi).mp hz2
  have hr2 : 25 ≤ 168 - r1 - r2 := linv_len mem4 (slot + 1856 + r1 + 24) (168 - r1) 25 231 _ r2 w2 mem5
    (by rw [eS2 _ (by omega)]; exact hl2) I2
  -- the cursor lies beyond the place that 49 draws within the candidates would leave
  have hrr : 80 ≤ r1 + r2 := by
    apply Classical.byContradiction
    intro c
    apply hno
    have e2 := accepted_take (pend mem4 (slot + 1856 + r1 + 24) r2 w2) 25 0 231 0 (104 - r1 - r2 - 25) (fun t ht => by
      show (if 0 + t < 32 then bt (0 + t) w2 else _) ≤ 231 + t
      rw [if_pos (by omega), Nat.zero_add]
      have := hb2 t (by omega)
      by_cases h : t < 24
      · rw [b2_ok.lo t h] at this; exact this
      · have := Rec.bt_lt t w2; omega)
    rw [show 25 + 0 = 25 from rfl, show 25 + (104 - r1 - r2 - 25) = 104 - r1 - r2 by omega, Z2.acc, accepted_zero,
      List.append_nil, eS2 _ (by omega)] at e2
    have sp := split24 mem2 (slot + 1856) r1 w1 mem3 128 (by omega) I1.near I1.far hb1
    rw [Z1.acc, show 128 - r1 - 24 = 104 - r1 by omega] at sp
    rw [sp, List.length_append, lst_length, e2, lst_length]
  -- the last two words of the record
  have s14 := reach3_step (st3_jumpdest E 62354 ((slot + 1856 + r1 + 24 + r2) :: w2 :: M4b :: sw :: M3b :: 128 ::
    slot :: 1 :: sigoff :: helper :: R) mem5 136 m14 (byteR E 61639 tN C.n 715 91 (btN (715, 91) (by decide))))
  obtain ⟨m15, e15⟩ := rec34G3_run E (slot + 1856 + r1 + 24 + r2) w2 sw slot 1 (sigoff :: helper :: R) mem5 m14
  rw [a840, a860, a7a7, if_pos (show slot + 1959 < slot + 1856 + r1 + 24 + r2 by omega)] at e15
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 (slot + 2112) (wadd (wxor M3b w2) M4b)) (slot + 2144)
    (wor (wand (wor (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) (wmul (bt 5 sw) C2)) M8) (wand (wshr 141 sw) C3)) :=
    ⟨_, rfl⟩
  have hmem6 : ∀ a, mem6 a < 256 := by rw [em6]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I2.bytes)
  rw [← em6] at e15
  have s15 := segR E 61639 tN C.n 716 st62355 _ kt62355 _ mem5 136 m14 _ _ m15 e15
  have s16 := reach3_step (st3_jump E (61639 + 885) 0xf1db
    (0 :: 1 :: 128 :: slot :: 1 :: sigoff :: helper :: R) mem6 136 m15
    (byteR E 61639 tN C.n 885 86 (btN (885, 86) (by decide))) (C.jd 61915 (by decide)))
  -- the two tests
  have s17 := reach3_step (st3_jumpdest E 61915 (0 :: 1 :: 128 :: slot :: 1 :: sigoff :: helper :: R) mem6 136 m15
    (byteR E 61639 tN C.n 276 91 (btN (276, 91) (by decide))))
  obtain ⟨m18, e18⟩ := rt61916 E 0 1 (128 :: slot :: 1 :: sigoff :: helper :: R) mem6 m15
  rw [show (if (1 : Nat) = 0 then 1 else 0) = 0 from rfl] at e18
  have s18 := segR E 61639 tN C.n 277 st61916 _ kt61916 _ mem6 136 m15 _ _ m18 e18
  have s19 := reach3_step (st3_jumpi_no E (61639 + 282) 0xef51 (128 :: slot :: 1 :: sigoff :: helper :: R) mem6 136 m18
    (byteR E 61639 tN C.n 282 87 (btN (282, 87) (by decide))))
  obtain ⟨m20, e20⟩ := rt61922 E 128 slot 1 (sigoff :: helper :: R) mem6 m18
  have s20 := segR E 61639 tN C.n 283 st61922 _ kt61922 _ mem6 136 m18 _ _ m20 e20
  have s21 := reach3_step (st3_jumpi_yes E (61639 + 290) 0xf243 1 (128 :: slot :: 0x800 :: sigoff :: helper :: R)
    mem6 136 m20 (byteR E 61639 tN C.n 290 87 (btN (290, 87) (by decide))) (by decide) (C.jd 62019 (by decide)))
  have RA := reach3_trans s1 s2
  replace RA := reach3_trans RA s3
  replace RA := reach3_trans RA s4
  replace RA := reach3_trans RA s5
  replace RA := reach3_trans RA s6
  replace RA := reach3_trans RA s7
  replace RA := reach3_trans RA s8
  replace RA := reach3_trans RA s9
  replace RA := reach3_trans RA s10
  replace RA := reach3_trans RA R1
  replace RA := reach3_trans RA s11
  replace RA := reach3_trans RA s12
  replace RA := reach3_trans RA s13
  replace RA := reach3_trans RA R2
  replace RA := reach3_trans RA s14
  replace RA := reach3_trans RA s15
  replace RA := reach3_trans RA s16
  replace RA := reach3_trans RA s17
  replace RA := reach3_trans RA s18
  replace RA := reach3_trans RA s19
  replace RA := reach3_trans RA s20
  replace RA := reach3_trans RA s21
  refine ⟨mem6, m20, RA, hmem6, ?_⟩
  intro a ha
  have h65 : mem6 a = mem5 a := by
    rw [em6, mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]
  have h54 : mem5 a = mem4 a := by
    rcases ha with h | h
    · exact I2.low a (by omega)
    · exact I2.far a (by omega)
  have h43 : mem4 a = mem3 a := by
    rw [em4, mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]
  have h32 : mem3 a = mem2 a := by
    rcases ha with h | h
    · exact I1.low a (by omega)
    · exact I1.far a (by omega)
  rw [h65, h54, h43, h32, em2, wm_out _ _ _ _ (by simp only [List.length_map, List.length_range]; omega)]
  exact h1m a (by omega)

/-- From the call of the kernel on a raw challenge to the entry of the tail (`Rec.stage_post` for
    DFQ65G3): the selector word is written before the 2,48 bytes of the polynomial, the kernel (the
    contract itself) answers 2,48 bytes at `slot`, and the stage stores the addresses and the two words
    of c̃ that the tail reads. -/
theorem stage_postG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (hjt : E.toEnv.jd 52846 = true)
    (slot sigoff : Nat) (R : List Nat) (M : Nat → Nat) (rds m : Nat) (h1 : 2272 ≤ slot) (h2 : slot < 2^64)
    (h3 : sigoff < 2^64) (hh : helper < 2^256) (hM : ∀ a, M a < 256) (out2 : List Nat)
    (hc2 : E.toEnv.call helper (readMem (mstore M (slot + 2016) SEL) (slot + 2016) 2080) = some out2)
    (hl2 : out2.length = 2048) (hb2 : ∀ v ∈ out2, v < 256) :
    ∃ M' m', Reach3 E (.run ⟨61930, 0x800 :: slot :: 0x800 :: sigoff :: helper :: R, M, rds⟩, m)
        (.run ⟨52846, R, M', 2048⟩, m') ∧
      (∀ a, M' a < 256) ∧ wordAt M' 2144 = helper ∧ wordAt M' 2176 = helper ∧
      wordAt M' 2208 = cdword E.toEnv.cd sigoff ∧ wordAt M' 2240 = cdword E.toEnv.cd (sigoff + 16) ∧
      (∀ j, j < 2048 → M' (slot + j) = out2.getD j 0) ∧
      ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < slot ∨ slot + 2048 ≤ a) → M' a = M a := by
  have a7e0 : wadd slot 0x7e0 = slot + 2016 := wadd_small _ _ (by omega)
  have s22 := reach3_step (st3_jumpdest E (61639 + 291) (0x800 :: slot :: 0x800 :: sigoff :: helper :: R) M rds m
    (byteR E 61639 tN C.n 291 91 (btN (291, 91) (by decide))))
  obtain ⟨m23, e23⟩ := rt61931 E 0x800 slot 0x800 sigoff helper R M m
  rw [a7e0, show wadd 0x800 32 = 2080 by decide,
    show (0xface650100000000000000000000000000000000000000000000000000000000 : Nat) = SEL from rfl] at e23
  obtain ⟨mem7, em7⟩ : ∃ x, x = mstore M (slot + 2016) SEL := ⟨_, rfl⟩
  have hmem7 : ∀ a, mem7 a < 256 := by rw [em7]; exact mstore_lt _ _ _ hM
  rw [← em7] at e23 hc2
  have s23 := segR E 61639 tN C.n 292 st61931 _ kt61931 _ M rds m _ _ m23 e23
  have hout2 : out2.take 0x800 = out2 := List.take_of_length_le (by omega)
  have t1 := reach3_step (st3_call E (61639 + 339) E.toEnv.gas helper (slot + 2016) 2080 slot 0x800
    (sigoff :: helper :: R) mem7 rds m23 (byteR E 61639 tN C.n 339 250 (btN (339, 250) (by decide))) out2 hc2)
  rw [hout2, hl2] at t1
  obtain ⟨mem8, em8⟩ : ∃ x, x = writeMem mem7 slot out2 := ⟨_, rfl⟩
  rw [← em8] at t1
  have hmem8 : ∀ a, mem8 a < 256 := by rw [em8]; exact wm_lt mem7 _ out2 hmem7 hb2
  obtain ⟨n2, f2⟩ := rt61979 E (1 :: sigoff :: helper :: R) mem8 (grow (grow m23 (slot + 2016) 2080) slot 0x800)
  have t2 := segR E 61639 tN C.n 340 st61979 _ kt61979 _ mem8 2048 _ _ _ n2 f2
  have t3 := reach3_step (st3_rdsize E (61639 + 343) (0x800 :: 1 :: sigoff :: helper :: R) mem8 2048 n2
    (byteR E 61639 tN C.n 343 61 (btN (343, 61) (by decide))))
  obtain ⟨n4, f4⟩ := rt61983 E 2048 0x800 1 (sigoff :: helper :: R) mem8 n2
  rw [show (if wand (if (2048 : Nat) = 0x800 then 1 else 0) 1 = 0 then 1 else 0) = 0 by decide] at f4
  have t4 := segR E 61639 tN C.n 344 st61983 _ kt61983 _ mem8 2048 n2 _ _ n4 f4
  have t5 := reach3_step (st3_jumpi_no E (61639 + 350) 0xef51 (sigoff :: helper :: R) mem8 2048 n4
    (byteR E 61639 tN C.n 350 87 (btN (350, 87) (by decide))))
  obtain ⟨n6, f6⟩ := rt61990 E sigoff helper R mem8 n4
  rw [wadd_small sigoff 16 (by omega)] at f6
  have t6 := segR E 61639 tN C.n 351 st61990 _ kt61990 _ mem8 2048 n4 _ _ n6 f6
  have t9 := reach3_step (st3_jump E (61639 + 378) 0xce6e R
    (mstore (mstore (mstore (mstore mem8 0x860 helper) 0x880 helper) 0x8a0 (cdword E.toEnv.cd sigoff)) 0x8c0
      (cdword E.toEnv.cd (sigoff + 16))) 2048 n6 (byteR E 61639 tN C.n 378 86 (btN (378, 86) (by decide))) hjt)
  have RB := reach3_trans s22 s23
  replace RB := reach3_trans RB t1
  replace RB := reach3_trans RB t2
  replace RB := reach3_trans RB t3
  replace RB := reach3_trans RB t4
  replace RB := reach3_trans RB t5
  replace RB := reach3_trans RB t6
  replace RB := reach3_trans RB t9
  have c1lt := Hint.cdword_lt E.toEnv.cd sigoff
  have c2lt := Hint.cdword_lt E.toEnv.cd (sigoff + 16)
  refine ⟨_, n6, RB, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · exact mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ hmem8)))
  · rw [wordAt_congr _ (mstore mem8 0x860 helper) 2144 (fun j hj => by
      rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
        mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact wordAt_mstore _ _ _ hh
  · rw [wordAt_congr _ (mstore (mstore mem8 0x860 helper) 0x880 helper) 2176 (fun j hj => by
      rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact wordAt_mstore _ _ _ hh
  · rw [wordAt_congr _ (mstore (mstore (mstore mem8 0x860 helper) 0x880 helper) 0x8a0 (cdword E.toEnv.cd sigoff))
      2208 (fun j hj => by rw [mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact wordAt_mstore _ _ _ c1lt
  · exact wordAt_mstore _ _ _ c2lt
  · intro j hj
    rw [mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)),
      mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)), em8,
      wm_in _ _ _ _ (by omega) (by omega), show slot + j - slot = j by omega]
  · intro a ha hb
    rw [mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega),
      mstore_out _ _ _ _ (by omega), em8, wm_out _ _ _ _ (by omega), em7, mstore_out _ _ _ _ (by omega)]

/-- `StageTailG3` for the stacks that hold at least one word below the helper address. The refill of
    DFQ65G3 is stated on the pieces of the generator, which name the six top words of the stack at its
    entry; at the stage the stack is `13536 :: sigoff :: helper :: R`, so the word below the helper is the
    head of R. In `verify` this word is the selector word 0xfdb52ce7 (R has three words). -/
def StageTailG3x (E : Env3) (key : Key) (H : List Nat → List Nat) (helper sigoff : Nat) (dir : Nat → List UInt8)
    (ct : List Nat) (c : Nat → Nat) : Prop :=
  ∀ (z : Nat → Poly) (h : Rows) (x5 : Nat) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (∀ a, mem a < 256) → readMem mem 13568 48 = ct → wordAt mem 13536 = 48 → wordAt mem 64 = 0x5610 →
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

theorem StageTailG3.g1 {E : Env3} {key : Key} {H : List Nat → List Nat} {helper sigoff : Nat}
    {dir : Nat → List UInt8} {ct : List Nat} {c : Nat → Nat} (h : StageTailG3 E key H helper sigoff dir ct c) :
    StageTailG3x E key H helper sigoff dir ct c :=
  fun z hh x5 R mem rds buf a1 a2 a3 a4 a5 a6 a7 => h z hh (x5 :: R) mem rds buf a1 a2 a3 a4 a5 a6 a7

set_option maxHeartbeats 1000000 in
/-- The challenge stage and the tail of DFQ65G3 when the first 128 candidates of the helper output on c̃
    do not supply the 49 draws: the host refills the challenge from the tape of n more blocks of the
    sponge of P (`Host.stageTail_refill` for DFQ65X2). -/
theorem stageTail_refillG3 (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 49 207 ((H ct).drop 8)).length ≠ 49)
    (hc : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8 ++ blocks P n (absorb P ct)) = some c) :
    StageTailG3x E key H helper sigoff dir ct c := by
  intro z h x5 R mem rds buf hmem hct h48 hfp hz hmask hS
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
theorem stageTail_nG3 (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l65 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) = some c) :
    StageTailG3x E key H helper sigoff dir ct c := by
  have e1 : sgnOf (tapeN H P n ct) = sgnOf (H ct) :=
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) :=
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  rw [e1, e2] at hc
  by_cases hno : (accepted 49 207 ((H ct).drop 8)).length = 49
  · exact (stageTail_recG3 key H E impl helper callee addr dir X sigoff h3 ct c
      (sample_first _ _ _ (fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)) c hno hc)).g1
  · exact stageTail_refillG3 key H E impl helper callee addr dir X P Y hraw sigoff h3 ct n c hno hc

end MLDSA.KS.Host
