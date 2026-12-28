/- SPDX-License-Identifier: MIT
   L20b: the challenge stage of the host of DFQ44G3 when the first 128 candidates do not supply the 39 draws, on
   its bytes: the part before the refill and the part after it (port of L18e/Pre.lean to DFQ44G3 with the
   ML-DSA-44 filters of L5h/Pre44.lean: 24 draws from 217 then 15 from 241, the second filter starting inside the
   window of the first, `split24_44`).

   The two filters run as in `stage_run44G`, on the 128 candidates followed by the 64 zero bytes that the host
   writes after them (the calldata reads as zero past its end): a zero passes every bound, so the filters end. The
   cursor of the second filter then lies beyond 13425 (slot + 1969), the place that 39 draws within the candidates
   would leave at most, and the stage jumps to the refill at 59042 (pStR). After the refill the stage calls the
   kernel on the polynomial, 2,080 bytes of calldata, and reaches the tail (pStPost).

   filter_runQ44G: a filter with an invariant Q (L5h's filter_runQ44 on the G loops).
   stage_pre44G: from the entry of the stage (58848) to the entry of the refill.
   stage_post44G: from the call of the kernel on a raw challenge (58932) to the entry of the tail. -/
import L20b.StageRun
import L5h.Pre44

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Rec (flg nxt bt_lt nxt_bytes bt_wordAt wordAt_lt LInv linv_len pend lst lst_congr lst_getD lst_of_list
  lst_length accepted_take accepted_zero flg_zero ent_run wadd_small wm_lt getD_drop mstore_lt mstore_in ZInv
  zinv_init accepted_zeros wordAt_congr wordAt_mstore rm_lt cdOfL_toNat M4a M8 C0 C1 C2)
open MLDSA.KS.R44 (M3f M4c M8b B1 B2 b1_ok b2_ok BOKc zinv_step44 split24_44)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (SELW)

/-- One filter with an invariant Q that a removal keeps, from its entry to its return (L5h's `filter_runQ44`). -/
theorem filter_runQ44G (E : Env3) (B head i0 c ent : Nat) (hh : head < 65536) (hB : BOKc B i0 c)
    (L : LoopAt44G E B head) (hent : ent + 1 + 3 = head) (hed : E.toEnv.code ent = 0x5b)
    (hes : CodeAt E.toEnv.code (ent + 1) ((assemble [Op.swap 1, .dup 2, .mload]).map UInt8.toNat))
    (mem0 : Nat → Nat) (hm0 : ∀ a, mem0 a < 256) (s0 N n : Nat) (hn : c ≤ n) (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds m : Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem → Q r w →
      flg B w ≠ 0 → Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))))
    (hq0 : Q 0 (wordAt mem0 s0)) :
    ∃ r w mem m', LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem ∧ Q r w ∧
      flg B w = 0 ∧
      Reach3 E (.run ⟨ent, s0 :: ret :: S, mem0, rds⟩, m) (.run ⟨ret, (s0 + r) :: w :: S, mem, rds⟩, m') := by
  have s1 := reach3_step (st3_jumpdest E ent (s0 :: ret :: S) mem0 rds m hed)
  obtain ⟨m2, h2⟩ := ent_run E s0 ret S mem0 m
  have s2 := reach3_seg E [Op.swap 1, .dup 2, .mload] (seg3OK_sound _ (by decide)) (ent + 1) _ mem0 rds m _ _ m2 hes h2
  rw [show (assemble [Op.swap 1, .dup 2, .mload]).length = 3 from rfl, hent] at s2
  have s3 := reach3_step (st3_jumpdest E head (wordAt mem0 s0 :: ret :: s0 :: S) mem0 rds m2 L.hd)
  obtain ⟨m4, h4⟩ := tst44G_run E B (wordAt mem0 s0) ret s0 S mem0 m2
  have s4 := reach3_seg E (tst44G B) (tst44G_plain B hB.lt) (head + 1) _ mem0 rds m2 _ _ m4 L.t1 h4
  rw [tst44G_len, show head + 1 + 77 = head + 78 by omega] at s4
  have I0 : LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) 0 (wordAt mem0 s0) mem0 :=
    { wlt := wordAt_lt _ _ hm0
      bytes := hm0
      far := fun _ _ => rfl
      near := fun k _ h2 => by rw [bt_wordAt _ _ k hm0 h2]; rfl
      low := fun _ _ => rfl
      acc := by
        rw [Nat.sub_zero]
        congr 1
        apply lst_congr
        intro t _ _
        show (if t < 32 then bt t (wordAt mem0 s0) else mem0 (s0 + 0 + t)) = mem0 (s0 + t)
        by_cases h : t < 32
        · rw [if_pos h, bt_wordAt _ _ t hm0 h]
        · rw [if_neg h, Nat.add_zero] }
  obtain ⟨r, w, mem, m', I, hq, hz, R⟩ := loop_runQ44G E B head i0 c hh hB L mem0 s0 N n _ hn hA hs ret hret S rds Q
    hQ N 0 (wordAt mem0 s0) mem0 m4 (by omega) I0 hq0 (head + 78) (Or.inl rfl)
  rw [Nat.add_zero] at R
  exact ⟨r, w, mem, m', I, hq, hz, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 R)))⟩

/-! The stage before the refill. -/

/-- The memory at the entry of the refill: the last two words of the record. -/
def rmem44G (mem : Nat → Nat) (w sw : Nat) : Nat → Nat :=
  mstore (mstore mem 13568 (wadd (wxor M3f w) M4c)) 13600 (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b)

theorem stR44G (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (c w sw sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hc : 13425 < c) :
    Run E ⟨59379, c :: w :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: 0x2cc0 :: 1 :: helper :: sg :: y :: S, mem, rds⟩ buf
      ⟨59042, 128 :: fw :: 0x2cc0 :: 0x800 :: helper :: sg :: y :: S, rmem44G mem w sw, rds⟩ buf := by
  have h := pStR E impl helper fw T C c w sw fw 1 helper sg y S mem rds buf (by decide)
    (by rw [show wadd 0x2cc0 0x7b1 = 13425 from rfl, if_pos hc]; decide)
  rw [show wadd 0x2cc0 0x840 = 13568 from rfl, show wadd 0x2cc0 0x860 = 13600 from rfl] at h
  exact h

/-- From the call of the kernel on the selector word and the polynomial to the jump into the tail. -/
theorem stage_post44G (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg y : Nat)
    (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (out2 : List Nat)
    (hc2 : E.toEnv.call fw (readMem (mstore M 13472 SELW) 13472 2080) = some out2) (hl2 : out2.length = 2048) :
    Run E ⟨58932, 0x800 :: fw :: 0x2cc0 :: 0x800 :: helper :: sg :: y :: S, M, rds⟩ buf
      ⟨50156, y :: S, tmem E T helper sg (writeMem (mstore M 13472 SELW) 11456 out2), 2048⟩ out2 := by
  have hout : out2.take 0x800 = out2 := List.take_of_length_le (by omega)
  have h := pStPost E impl helper fw T C fw helper sg y S M rds buf out2
    (by rw [show wadd 0x2cc0 0x7e0 = 13472 from rfl, show wadd 0x800 32 = 2080 from rfl]; exact hc2)
    (by rw [hl2]; decide)
  rw [show wadd 0x2cc0 0x7e0 = 13472 from rfl, hout, hl2] at h
  exact h

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

set_option maxHeartbeats 1600000 in
/-- The challenge stage when the first 128 candidates do not supply the 39 draws: from the call of the
    helper on c̃ to the entry of the refill at 59042. The calldata reads as zero past its end, so 64
    zeros follow the candidates. -/
theorem stage_pre44G (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (sg y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ a, mem a < 256) (h32 : wordAt mem 11456 = 32) (out : List Nat)
    (hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 11488 32) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 39 217 (out.drop 8)).length ≠ 39) (m : Nat) :
    ∃ M m' bb, Reach4 E ((.run ⟨58848, 0x2cc0 :: fw :: helper :: sg :: y :: S, mem, rds⟩, m), buf)
        ((.run ⟨59042, 128 :: fw :: 0x2cc0 :: 0x800 :: helper :: sg :: y :: S, M, 136⟩, m'), bb) ∧
      (∀ a, M a < 256) ∧ ∀ a, (a < 13304 ∨ 13632 ≤ a) → M a = mem a := by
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
  have hfr2 : ∀ a, (a < 13304 ∨ 13504 ≤ a) → mem2 a = mem a := by
    intro a ha
    by_cases hin : 11456 ≤ a ∧ a < 11488
    · obtain ⟨j, rfl, hj⟩ : ∃ j, a = 11456 + j ∧ j < 32 := ⟨a - 11456, by omega, by omega⟩
      rw [em2, gmem, wm_out _ _ _ _ (by rw [hGl]; omega), Rec.mstore_in _ _ _ _ hj, ← h32,
        Rec.bt_wordAt _ _ _ hmem hj]
    · rw [em2, gmem, wm_out _ _ _ _ (by rw [hGl]; omega), Rec.mstore_out _ _ _ _ (by omega),
        wm_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have hgz : ∀ t, 128 ≤ t → t < 192 → mem2 (13312 + t) = 0 := by
    intro t h1 h2
    rw [em2, gmem, wm_in _ _ _ _ (by omega) (by rw [hGl]; omega)]
    have e : ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD (13312 + t - 13440) 0 =
        (E.toEnv.cd (E.cdsize + (13312 + t - 13440))).toNat := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
      rfl
    rw [e, cdz _ (by omega)]
    rfl
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 13304 := ⟨_, rfl⟩
  rw [← esw] at RA
  -- the first filter, on the candidates and the zeros
  have eS : lst (fun t => mem2 (13312 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (13312 + (0 + t)) = _
    rw [getD_drop, show 13312 + (0 + t) = 13304 + (8 + t) by omega, hstr _ (by omega)]
  have hA : (accepted 39 217 (lst (fun t => mem2 (13312 + t)) 0 192)).length = 39 :=
    accepted_zeros (fun t => mem2 (13312 + t)) 128 39 217 0 (by decide) (fun t h1 h2 => by
      show mem2 (13312 + (0 + t)) = 0
      rw [Nat.zero_add]; exact hgz t h1 h2)
  obtain ⟨r1, w1, mem3, m2, I1, Z1, hz1, R1⟩ := filter_runQ44G E B1 59694 217 24 59690 (by decide) b1_ok
    (loop1_44G E C.l C.jd) rfl (Rec.byteR E 59690 hL C.l 0 91 (bL (0, 91) (by decide)))
    (codeAt_of_slice _ 59690 hL C.l 1 _ k59691.1) mem2 hmem2 13312 192 39 (by decide) (by decide) hA 59233
    (C.jd 59233 (by decide))
    (M4a :: M3f :: 24 :: 0xe7f3 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: 0x2cc0 :: 1 :: helper :: sg ::
      y :: S) 136 m1
    (fun r w => ZInv mem2 13312 128 39 217 (accepted 39 217 (lst (fun t => mem2 (13312 + t)) 0 128)) r w)
    (fun r w mm I Z hF => zinv_step44 B1 217 24 b1_ok mem2 13312 192 128 39 _ _ r w mm
      (fun t a b => hgz t a (by omega)) I Z hF)
    (zinv_init mem2 hmem2 13312 128 39 217 (fun t a b => hgz t a (by omega)))
  rw [eS] at Z1
  have hb1 := (flg_zero B1 w1 I1.wlt b1_ok.hi).mp hz1
  have hr1 : r1 + 39 ≤ 192 := linv_len mem2 13312 192 39 217 _ r1 w1 mem3 hA I1 |> fun h => by omega
  have hr1z : r1 ≤ 128 := Z1.le
  have sp1 := split24_44 mem2 13312 r1 w1 mem3 192 (by omega) I1.near I1.far hb1
  rw [I1.acc] at sp1
  have hl2 : (accepted 15 241 (lst (fun t => mem3 (13312 + r1 + 24 + t)) 0 (168 - r1))).length = 15 := by
    have := congrArg List.length sp1
    rw [hA, List.length_append, lst_length, show 192 - r1 - 24 = 168 - r1 by omega] at this
    omega
  obtain ⟨buf2, R1'⟩ := reach4_of_reach3 E _ _ out R1 (by intro h; cases h)
  -- the first two words of the record
  obtain ⟨m3, RB⟩ := stB44 E impl helper fw T C (13312 + r1) w1 sw 1 sg y S mem3 136 buf2 (by omega) m2
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 13504 (wadd (wxor M3f w1) M4a)) 13536
    (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := ⟨_, rfl⟩
  rw [← em4] at RB
  have hmem4 : ∀ a, mem4 a < 256 := by rw [em4]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I1.bytes)
  have e43 : ∀ a, a < 13504 → mem4 a = mem3 a := by
    intro a ha
    rw [em4, Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega))]
  have eS2 : ∀ len, 13312 + r1 + 24 + len ≤ 13504 →
      lst (fun t => mem4 (13312 + r1 + 24 + t)) 0 len = lst (fun t => mem3 (13312 + r1 + 24 + t)) 0 len := by
    intro len hl
    apply lst_congr
    intro t _ ht
    exact e43 _ (by omega)
  -- the zeros after the candidates, as the second filter reads them
  have hg3 : ∀ a, 13312 + r1 + 24 ≤ a → 13440 ≤ a → a < 13504 → mem3 a = 0 := by
    intro a a1 a2 a3
    by_cases hw : a < 13312 + r1 + 32
    · have := I1.near (a - (13312 + r1)) (by omega) (by omega)
      rw [show 13312 + r1 + (a - (13312 + r1)) = a by omega] at this
      rw [this]
      exact Z1.zero _ (by omega) (by omega)
    · rw [I1.far a (by omega)]
      have := hgz (a - 13312) (by omega) (by omega)
      rw [show 13312 + (a - 13312) = a by omega] at this
      exact this
  have hg4 : ∀ t, 104 - r1 ≤ t → t < 104 - r1 + 32 → mem4 (13312 + r1 + 24 + t) = 0 := by
    intro t a1 a2
    rw [e43 _ (by omega)]
    exact hg3 _ (by omega) (by omega) (by omega)
  -- the second filter
  obtain ⟨r2, w2, mem5, m4, I2, Z2, hz2, R2⟩ := filter_runQ44G E B2 59901 241 15 59897 (by decide) b2_ok
    (loop2_44G E C.l C.jd) rfl (Rec.byteR E 59690 hL C.l 207 91 (bL (207, 91) (by decide)))
    (codeAt_of_slice _ 59690 hL C.l 208 _ k59898.1) mem4 hmem4 (13312 + r1 + 24) (168 - r1) 15 (by decide)
    (by omega) (by rw [eS2 _ (by omega)]; exact hl2) 0xe7f3 (C.jd 59379 (by decide))
    (M4c :: sw :: M8b :: M3f :: 128 :: fw :: 0x2cc0 :: 1 :: helper :: sg :: y :: S) 136 m3
    (fun r w => ZInv mem4 (13312 + r1 + 24) (104 - r1) 15 241
      (accepted 15 241 (lst (fun t => mem4 (13312 + r1 + 24 + t)) 0 (104 - r1))) r w)
    (fun r w mm I Z hF => zinv_step44 B2 241 15 b2_ok mem4 (13312 + r1 + 24) (168 - r1) (104 - r1) 15 _ _ r w mm
      hg4 I Z hF)
    (zinv_init mem4 hmem4 (13312 + r1 + 24) (104 - r1) 15 241 hg4)
  have hb2 := (flg_zero B2 w2 I2.wlt b2_ok.hi).mp hz2
  have hr2 : 15 ≤ 168 - r1 - r2 := linv_len mem4 (13312 + r1 + 24) (168 - r1) 15 241 _ r2 w2 mem5
    (by rw [eS2 _ (by omega)]; exact hl2) I2
  obtain ⟨buf3, R2'⟩ := reach4_of_reach3 E _ _ buf2 R2 (by intro h; cases h)
  -- the cursor lies beyond the place that 39 draws within the candidates would leave
  have hrr : 90 ≤ r1 + r2 := by
    apply Classical.byContradiction
    intro c
    apply hno
    -- the 15 draws of the second filter within the candidates
    have e2 := accepted_take (pend mem4 (13312 + r1 + 24) r2 w2) 15 0 241 0 (104 - r1 - r2 - 15) (fun t ht => by
      show (if 0 + t < 32 then bt (0 + t) w2 else _) ≤ 241 + t
      rw [if_pos (by omega), Nat.zero_add]
      have := hb2 t (by omega)
      rw [b2_ok.lo t ht] at this; exact this)
    rw [show 15 + 0 = 15 from rfl, show 15 + (104 - r1 - r2 - 15) = 104 - r1 - r2 by omega, Z2.acc, accepted_zero,
      List.append_nil, eS2 _ (by omega)] at e2
    -- the 39 draws within the candidates
    have sp := split24_44 mem2 13312 r1 w1 mem3 128 (by omega) I1.near I1.far hb1
    rw [Z1.acc, show 128 - r1 - 24 = 104 - r1 by omega] at sp
    rw [sp, List.length_append, lst_length, e2, lst_length]
  -- the last two words of the record and the test of the cursor
  obtain ⟨m5, RC⟩ := stR44G E impl helper fw T C (13312 + r1 + 24 + r2) w2 sw sg y S mem5 136 buf3 (by omega) m4
  refine ⟨_, m5, buf3, reach4_trans RA (reach4_trans R1' (reach4_trans RB (reach4_trans R2' RC))), ?_, ?_⟩
  · unfold rmem44G
    exact mstore_lt _ _ _ (mstore_lt _ _ _ I2.bytes)
  · intro a ha
    unfold rmem44G
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
    have e5 : mem5 a = mem4 a := by
      rcases ha with h | h
      · exact I2.low a (by omega)
      · exact I2.far a (by omega)
    rw [e5, em4, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
    have e3 : mem3 a = mem2 a := by
      rcases ha with h | h
      · exact I1.low a (by omega)
      · exact I1.far a (by omega)
    rw [e3, hfr2 a (by omega)]

end

end L20b
