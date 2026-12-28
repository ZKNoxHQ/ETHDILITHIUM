/- SPDX-License-Identifier: MIT
   The challenge stage of the host of DFQ44X2 when the first 128 candidates do not supply the 39 draws,
   on its bytes: the part before the refill and the part after it. Port of MLDSA/KS/Rec/Refill.lean to
   the stage of DFQ44X2 (L5f/Stage44.lean: two filters of 24 and 15 draws from 217 and 241, `BOKc`).

   The two filters run as in `stage_run44`, on the 128 candidates followed by the 64 zero bytes that the
   host writes after them (the calldata reads as zero past its end): a zero passes every bound, so the
   filters end. The cursor of the second filter then lies beyond slot + 1969, the place that 39 draws
   within the candidates would leave at most, and the stage jumps to the refill at 22197. After the
   refill the stage calls the kernel on the polynomial, 2,080 bytes of calldata, and reaches the tail.

   pend_step44, zinv_step44: one removal of a filter with bounds `BOKc` keeps `Rec.ZInv`.
   split24_44: the first 24 draws and the stream of the 15 others.
   filter_runQ44: a filter with an invariant Q.
   stage_pre44: from the entry of the stage to the entry of the refill.
   stage_post44: from the call of the kernel on a raw challenge to the entry of the tail. -/
import L5f.Stage44
import MLDSA.KS.Rec.Refill

set_option autoImplicit false

namespace MLDSA.KS.R44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Rec (flg bt_lt bt_wordAt wordAt_lt LInv linv_len pend lst lst_congr lst_getD lst_of_list lst_length
  accepted_take accepted_zero flg_zero C0 C1 C2 M8 M4a sgn8 sgn_bit sign_word xor3_le idx_word m4a_bt
  st3_call st3_rdsize segR byteR ent_run imm_run SEL wadd_small getD_lt wm_lt getD_drop wordAt_mstore wordAt_congr
  wordAt_bytes sgnOf cdOfL_toNat rm_lt mstore_lt mstore_in plain_push nxt nxt_bytes dl accepted_del
  ZInv zinv_init accepted_zeros)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Hint (lb)

/-! The filters on a stream that ends with zeros. -/

/-- The byte that a removal deletes stands at a place k < c of the window, above the bound of its draw;
    the pending candidates after the removal are the former ones without it. -/
theorem pend_step44 (B i0 c : Nat) (hB : BOKc B i0 c) (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (r w : Nat)
    (mem : Nat → Nat) (I : LInv mem0 s0 N n i0 A r w mem) (hF : flg B w ≠ 0) :
    ∃ k, k < 24 ∧ i0 + k < bt k w ∧
      (∀ j, j < 32 → bt j (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) =
        if j < k then bt j w else if j < 31 then bt (j + 1) w else mem0 (s0 + r + 32)) ∧
      pend mem0 s0 (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) = dl (0 + k) (pend mem0 s0 r w) := by
  have hbytes := mstore_lt mem (s0 + r) w I.bytes
  obtain ⟨k, hk, hgt, hby⟩ := nxt_bytes B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) I.wlt hB.hi hF
  have hkc : k < c := by
    apply Classical.byContradiction
    intro hc
    have := hB.top k (by omega) hk
    have := bt_lt k w
    omega
  have hk24 : k < 24 := by have := hB.c24; omega
  have hlo := hB.lo k hkc
  have hv : ∀ j, j < 32 → bt j (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) =
      if j < 31 then bt (j + 1) w else mem0 (s0 + r + 32) := by
    intro j hj
    rw [bt_wordAt _ _ j hbytes hj]
    by_cases h : j < 31
    · rw [if_pos h, show s0 + r + 1 + j = s0 + r + (j + 1) by omega, mstore_in _ _ _ _ (by omega)]
    · rw [if_neg h, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), I.far _ (by omega)]
      congr 1; omega
  refine ⟨k, hk24, by omega, fun j hj => by rw [hby j hj, hv j hj], ?_⟩
  funext t
  show (if t < 32 then bt t (nxt B w _) else mem0 (s0 + (r + 1) + t)) =
    if t < 0 + k then (if t < 32 then bt t w else mem0 (s0 + r + t))
    else (if t + 1 < 32 then bt (t + 1) w else mem0 (s0 + r + (t + 1)))
  by_cases h32 : t < 32
  · rw [if_pos h32, hby t h32]
    by_cases hkt : t < k
    · rw [if_pos hkt, if_pos (by omega), if_pos h32]
    · rw [if_neg hkt, if_neg (by omega), hv t h32]
      by_cases h31 : t < 31
      · rw [if_pos h31, if_pos (by omega)]
      · rw [if_neg h31, if_neg (by omega)]
        congr 1; omega
  · rw [if_neg h32, if_neg (by omega), if_neg (by omega)]
    congr 1; omega

/-- One removal keeps `ZInv`: a byte above its bound is not one of the zeros. -/
theorem zinv_step44 (B i0 c : Nat) (hB : BOKc B i0 c) (mem0 : Nat → Nat) (s0 N N' n : Nat) (A A' : List Nat)
    (r w : Nat) (mem : Nat → Nat) (hg : ∀ t, N' ≤ t → t < N' + 32 → mem0 (s0 + t) = 0)
    (I : LInv mem0 s0 N n i0 A r w mem) (Z : ZInv mem0 s0 N' n i0 A' r w) (hF : flg B w ≠ 0) :
    ZInv mem0 s0 N' n i0 A' (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) := by
  obtain ⟨k, hk24, hgt, hby, hP⟩ := pend_step44 B i0 c hB mem0 s0 N n A r w mem I hF
  have hk : k < N' - r := by
    apply Classical.byContradiction
    intro c
    have := Z.zero k (by omega) (by omega)
    omega
  refine ⟨by omega, ?_, ?_⟩
  · intro t h1 h2
    rw [hby t h2, if_neg (by omega)]
    by_cases h31 : t < 31
    · rw [if_pos h31]
      exact Z.zero (t + 1) (by omega) (by omega)
    · rw [if_neg h31, show s0 + r + 32 = s0 + (r + 32) by omega]
      exact hg _ (by omega) (by omega)
  · rw [hP, show N' - (r + 1) = N' - r - 1 by omega,
      accepted_del (pend mem0 s0 r w) k (N' - r - 1) n i0 0
        (by show i0 + k < (if 0 + k < 32 then bt (0 + k) w else _)
            rw [if_pos (by omega), Nat.zero_add]; exact hgt) (by omega),
      show N' - r - 1 + 1 = N' - r by omega]
    exact Z.acc

/-- After the first filter, on the first N bytes of its stream: 24 accepted bytes in the window, then
    the bytes accepted by the 15 other draws from the memory that follows them. -/
theorem split24_44 (mem0 : Nat → Nat) (s0 r w : Nat) (mem : Nat → Nat) (N : Nat) (hN : r + 24 ≤ N)
    (hnear : ∀ k, 24 ≤ k → k < 32 → mem (s0 + r + k) = bt k w) (hfar : ∀ a, s0 + r + 32 ≤ a → mem a = mem0 a)
    (hb : ∀ k, k < 32 → bt k w ≤ bt k B1) :
    accepted 39 217 (lst (pend mem0 s0 r w) 0 (N - r)) =
      lst (pend mem0 s0 r w) 0 24 ++ accepted 15 241 (lst (fun t => mem (s0 + r + 24 + t)) 0 (N - r - 24)) := by
  have e := accepted_take (pend mem0 s0 r w) 24 15 217 0 (N - r - 24) (fun t ht => by
    show (if 0 + t < 32 then bt (0 + t) w else _) ≤ 217 + t
    rw [if_pos (by omega), Nat.zero_add, ← b1_ok.lo t ht]
    exact hb t (by omega))
  rw [show 24 + 15 = 39 from rfl, show 24 + (N - r - 24) = N - r by omega, show 217 + 24 = 241 from rfl,
    show 0 + 24 = 24 from rfl] at e
  have gen : ∀ (len a : Nat), lst (pend mem0 s0 r w) (24 + a) len = lst (fun t => mem (s0 + r + 24 + t)) a len := by
    intro len
    induction len with
    | zero => intro a; rfl
    | succ len ih =>
      intro a
      show pend mem0 s0 r w (24 + a) :: lst (pend mem0 s0 r w) (24 + a + 1) len =
        mem (s0 + r + 24 + a) :: lst (fun t => mem (s0 + r + 24 + t)) (a + 1) len
      rw [show 24 + a + 1 = 24 + (a + 1) by omega, ih (a + 1)]
      congr 1
      show (if 24 + a < 32 then bt (24 + a) w else mem0 (s0 + r + (24 + a))) = _
      by_cases h : 24 + a < 32
      · rw [if_pos h, ← hnear (24 + a) (by omega) h]
        congr 1; omega
      · rw [if_neg h, ← hfar (s0 + r + (24 + a)) (by omega)]
        congr 1; omega
  rw [e, gen (N - r - 24) 0]

/-- One filter with an invariant Q that a removal keeps, from its entry to its return. -/
theorem filter_runQ44 (E : Env3) (B head i0 c ent : Nat) (hh : head < 65536) (hB : BOKc B i0 c)
    (L : LoopAt44 E B head) (hent : ent + 1 + 3 = head) (hed : E.toEnv.code ent = 0x5b)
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
  obtain ⟨m4, h4⟩ := tst44_run E B (wordAt mem0 s0) ret s0 S mem0 m2
  have s4 := reach3_seg E (tst44 B) (tst44_plain B hB.lt) (head + 1) _ mem0 rds m2 _ _ m4 L.t1 h4
  rw [tst44_len, show head + 1 + 77 = head + 78 by omega] at s4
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
  obtain ⟨r, w, mem, m', I, hq, hz, R⟩ := loop_runQ44 E B head i0 c hh hB L mem0 s0 N n _ hn hA hs ret hret S rds Q
    hQ N 0 (wordAt mem0 s0) mem0 m4 (by omega) I0 hq0 (head + 78) (Or.inl rfl)
  rw [Nat.add_zero] at R
  exact ⟨r, w, mem, m', I, hq, hz, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 R)))⟩

/-! The stage before the refill. -/

set_option maxHeartbeats 1600000 in
/-- The challenge stage when the first 128 candidates do not supply the 39 draws: from the call of the
    helper on c̃ to the entry of the refill at 22197. The calldata reads as zero past its end, so 64
    zeros follow the candidates. -/
theorem stage_pre44 (E : Env3) (T : Nat) (C : RecCode44 E T) (hj : E.toEnv.jd 22197 = true)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (slot fw helper sigoff : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h1 : 2240 ≤ slot) (h2 : slot < 2^64)
    (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem mem (slot + 32) 32) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 39 217 (out.drop 8)).length ≠ 39) :
    ∃ M m', Reach3 E (.run ⟨22040, slot :: fw :: helper :: sigoff :: R, mem, rds⟩, m)
        (.run ⟨22197, 128 :: fw :: slot :: 0x800 :: helper :: sigoff :: R, M, 136⟩, m') ∧
      (∀ a, M a < 256) ∧ ∀ a, (a < slot + 1848 ∨ slot + 2176 ≤ a) → M a = mem a := by
  have a32 : wadd slot 32 = slot + 32 := wadd_small _ _ (by omega)
  have a738 : wadd slot 0x738 = slot + 1848 := wadd_small _ _ (by omega)
  have a740 : wadd slot 0x740 = slot + 1856 := wadd_small _ _ (by omega)
  have a7c0 : wadd slot 0x7c0 = slot + 1984 := wadd_small _ _ (by omega)
  have a800 : wadd slot 0x800 = slot + 2048 := wadd_small _ _ (by omega)
  have a820 : wadd slot 0x820 = slot + 2080 := wadd_small _ _ (by omega)
  have a840 : wadd slot 0x840 = slot + 2112 := wadd_small _ _ (by omega)
  have a860 : wadd slot 0x860 = slot + 2144 := wadd_small _ _ (by omega)
  have a7b1 : wadd slot 0x7b1 = slot + 1969 := wadd_small _ _ (by omega)
  have hout : out.take 136 = out := List.take_of_length_le (by omega)
  -- the helper call
  have s1 := reach3_step (st3_jumpdest E 22040 (slot :: fw :: helper :: sigoff :: R) mem rds m
    (byteR E 22040 recA C.a 0 91 (bA (0, 91) (by decide))))
  obtain ⟨m2, e2⟩ := r22041 E slot fw helper (sigoff :: R) mem m
  rw [a32, a738] at e2
  have s2 := segR E 22040 recA C.a 1 s22041 _ k22041 _ mem rds m _ _ m2 e2
  have s3 := reach3_step (st3_call E (22040 + 20) E.toEnv.gas helper (slot + 32) 32 (slot + 1848) 136
    ((slot + 1848) :: 128 :: fw :: slot :: 0 :: helper :: sigoff :: R) mem rds m2
    (byteR E 22040 recA C.a 20 250 (bA (20, 250) (by decide))) out hcall)
  rw [hout, hlen] at s3
  obtain ⟨mem1, em1⟩ : ∃ x, x = writeMem mem (slot + 1848) out := ⟨_, rfl⟩
  rw [← em1] at s3
  have hmem1 : ∀ a, mem1 a < 256 := by rw [em1]; exact wm_lt mem _ out hmem hbytes
  obtain ⟨m4, e4⟩ := r22061 E (1 :: (slot + 1848) :: 128 :: fw :: slot :: 0 :: helper :: sigoff :: R) mem1
    (grow (grow m2 (slot + 32) 32) (slot + 1848) 136)
  have s4 := segR E 22040 recA C.a 21 s22061 _ k22061 _ mem1 136 _ _ _ m4 e4
  have s5 := reach3_step (st3_rdsize E (22040 + 23)
    (136 :: 1 :: (slot + 1848) :: 128 :: fw :: slot :: 0 :: helper :: sigoff :: R) mem1 136 m4
    (byteR E 22040 recA C.a 23 61 (bA (23, 61) (by decide))))
  obtain ⟨m6, e6⟩ := r22064 E 136 136 1 (slot + 1848) (128 :: fw :: slot :: 0 :: helper :: sigoff :: R) mem1 m4
  rw [show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by decide] at e6
  have s6 := segR E 22040 recA C.a 24 s22064 _ k22064 _ mem1 136 m4 _ _ m6 e6
  have s7 := reach3_step (st3_jumpi_yes E (22040 + 31) 0x56cf 1
    ((slot + 1848) :: 1 :: 128 :: fw :: slot :: 0 :: helper :: sigoff :: R) mem1 136 m6
    (byteR E 22040 recA C.a 31 87 (bA (31, 87) (by decide))) (by decide) (C.jd 22223 (by decide)))
  -- the masks, the word of signs, the first filter
  have s8 := reach3_step (st3_jumpdest E 22223 ((slot + 1848) :: 1 :: 128 :: fw :: slot :: 0 :: helper :: sigoff :: R)
    mem1 136 m6 (byteR E 22223 recB C.b 0 91 (bB (0, 91) (by decide))))
  obtain ⟨m9, e9⟩ := guard44_run E (slot + 1848) 1 128 fw slot 0 (helper :: sigoff :: R) mem1 m6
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
  have s9 := segR E 22223 recB C.b 1 s22224 _ k22224 _ mem1 136 m6 _ _ m9 e9
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 (slot + 1848) := ⟨_, rfl⟩
  rw [← esw] at s9
  have s10 := reach3_step (st3_jump E (22223 + 164) 0x590f
    ((slot + 1856) :: 0x5774 :: M4a :: M3f :: 24 :: 0x5806 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: slot :: 1 ::
      helper :: sigoff :: R) mem2 136 m9 (byteR E 22223 recB C.b 164 86 (bB (164, 86) (by decide)))
      (C.jd 22799 (by decide)))
  -- the stream of candidates in memory, and the zeros after them
  have hstr : ∀ j, j < 136 → mem2 (slot + 1848 + j) = out.getD j 0 := by
    intro j hj
    rw [em2, wm_out _ _ _ _ (Or.inl (by omega)), em1, wm_in _ _ _ _ (by omega) (by omega),
      show slot + 1848 + j - (slot + 1848) = j by omega]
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
  have hA : (accepted 39 217 (lst (fun t => mem2 (slot + 1856 + t)) 0 192)).length = 39 :=
    accepted_zeros (fun t => mem2 (slot + 1856 + t)) 128 39 217 0 (by decide) (fun t h1 h2 => by
      show mem2 (slot + 1856 + (0 + t)) = 0
      rw [Nat.zero_add]; exact hgz t h1 h2)
  obtain ⟨r1, w1, mem3, m11, I1, Z1, hz1, R1⟩ := filter_runQ44 E B1 22803 217 24 22799 (by decide) b1_ok
    (loop1_44 E T C) rfl (byteR E 22799 recC C.c 0 91 (bC (0, 91) (by decide)))
    (codeAt_of_slice _ 22799 recC C.c 1 _ k22800.1)
    mem2 hmem2 (slot + 1856) 192 39 (by decide) (by omega) hA 0x5774 (C.jd 22388 (by decide))
    (M4a :: M3f :: 24 :: 0x5806 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: slot :: 1 :: helper :: sigoff :: R) 136 m9
    (fun r w => ZInv mem2 (slot + 1856) 128 39 217 (accepted 39 217 (lst (fun t => mem2 (slot + 1856 + t)) 0 128)) r w)
    (fun r w mm I Z hF => zinv_step44 B1 217 24 b1_ok mem2 (slot + 1856) 192 128 39 _ _ r w mm
      (fun t a b => hgz t a (by omega)) I Z hF)
    (zinv_init mem2 hmem2 (slot + 1856) 128 39 217 (fun t a b => hgz t a (by omega)))
  rw [eS] at Z1
  have hb1 := (flg_zero B1 w1 I1.wlt b1_ok.hi).mp hz1
  have hr1 : r1 + 39 ≤ 192 := linv_len mem2 (slot + 1856) 192 39 217 _ r1 w1 mem3 hA I1 |> fun h => by omega
  have hr1z : r1 ≤ 128 := Z1.le
  have sp1 := split24_44 mem2 (slot + 1856) r1 w1 mem3 192 (by omega) I1.near I1.far hb1
  rw [I1.acc] at sp1
  have hl2 : (accepted 15 241 (lst (fun t => mem3 (slot + 1856 + r1 + 24 + t)) 0 (168 - r1))).length = 15 := by
    have := congrArg List.length sp1
    rw [hA, List.length_append, lst_length, show 192 - r1 - 24 = 168 - r1 by omega] at this
    omega
  -- the first two words of the record, the second filter
  have s11 := reach3_step (st3_jumpdest E 22388 ((slot + 1856 + r1) :: w1 :: M4a :: M3f :: 24 :: 0x5806 :: M4c ::
    sw :: M8b :: M3f :: 128 :: fw :: slot :: 1 :: helper :: sigoff :: R) mem3 136 m11
    (byteR E 22223 recB C.b 165 91 (bB (165, 91) (by decide))))
  obtain ⟨m12, e12⟩ := rec12_44 E (slot + 1856 + r1) w1 sw fw slot (1 :: helper :: sigoff :: R) mem3 m11
  rw [a800, a820, wadd_small (slot + 1856 + r1) 24 (by omega)] at e12
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 (slot + 2048) (wadd (wxor M3f w1) M4a)) (slot + 2080)
    (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := ⟨_, rfl⟩
  have hmem4 : ∀ a, mem4 a < 256 := by rw [em4]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I1.bytes)
  rw [← em4] at e12
  have s12 := segR E 22223 recB C.b 166 s22389 _ k22389 _ mem3 136 m11 _ _ m12 e12
  have s13 := reach3_step (st3_jump E (22223 + 310) 0x59de
    ((slot + 1856 + r1 + 24) :: 0x5806 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: slot :: 1 :: helper :: sigoff :: R)
    mem4 136 m12 (byteR E 22223 recB C.b 310 86 (bB (310, 86) (by decide))) (C.jd 23006 (by decide)))
  have e43 : ∀ a, a < slot + 2048 → mem4 a = mem3 a := by
    intro a ha
    rw [em4, Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega))]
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
  obtain ⟨r2, w2, mem5, m14, I2, Z2, hz2, R2⟩ := filter_runQ44 E B2 23010 241 15 23006 (by decide) b2_ok
    (loop2_44 E T C) rfl (byteR E 22799 recC C.c 207 91 (bC (207, 91) (by decide)))
    (codeAt_of_slice _ 22799 recC C.c 208 _ k23007.1)
    mem4 hmem4 (slot + 1856 + r1 + 24) (168 - r1) 15 (by decide) (by omega) (by rw [eS2 _ (by omega)]; exact hl2) 0x5806
    (C.jd 22534 (by decide)) (M4c :: sw :: M8b :: M3f :: 128 :: fw :: slot :: 1 :: helper :: sigoff :: R) 136 m12
    (fun r w => ZInv mem4 (slot + 1856 + r1 + 24) (104 - r1) 15 241
      (accepted 15 241 (lst (fun t => mem4 (slot + 1856 + r1 + 24 + t)) 0 (104 - r1))) r w)
    (fun r w mm I Z hF => zinv_step44 B2 241 15 b2_ok mem4 (slot + 1856 + r1 + 24) (168 - r1) (104 - r1) 15 _ _ r w mm
      hg4 I Z hF)
    (zinv_init mem4 hmem4 (slot + 1856 + r1 + 24) (104 - r1) 15 241 hg4)
  have hb2 := (flg_zero B2 w2 I2.wlt b2_ok.hi).mp hz2
  have hr2 : 15 ≤ 168 - r1 - r2 := linv_len mem4 (slot + 1856 + r1 + 24) (168 - r1) 15 241 _ r2 w2 mem5
    (by rw [eS2 _ (by omega)]; exact hl2) I2
  -- the cursor lies beyond the place that 39 draws within the candidates would leave
  have hrr : 90 ≤ r1 + r2 := by
    apply Classical.byContradiction
    intro c
    apply hno
    -- the 15 draws of the second filter within the candidates
    have e2 := accepted_take (pend mem4 (slot + 1856 + r1 + 24) r2 w2) 15 0 241 0 (104 - r1 - r2 - 15) (fun t ht => by
      show (if 0 + t < 32 then bt (0 + t) w2 else _) ≤ 241 + t
      rw [if_pos (by omega), Nat.zero_add]
      have := hb2 t (by omega)
      rw [b2_ok.lo t ht] at this; exact this)
    rw [show 15 + 0 = 15 from rfl, show 15 + (104 - r1 - r2 - 15) = 104 - r1 - r2 by omega, Z2.acc, accepted_zero,
      List.append_nil, eS2 _ (by omega)] at e2
    -- the 39 draws within the candidates
    have sp := split24_44 mem2 (slot + 1856) r1 w1 mem3 128 (by omega) I1.near I1.far hb1
    rw [Z1.acc, show 128 - r1 - 24 = 104 - r1 by omega] at sp
    rw [sp, List.length_append, lst_length, e2, lst_length]
  -- the last two words of the record and the test of the cursor
  have s14 := reach3_step (st3_jumpdest E 22534 ((slot + 1856 + r1 + 24 + r2) :: w2 :: M4c :: sw :: M8b :: M3f ::
    128 :: fw :: slot :: 1 :: helper :: sigoff :: R) mem5 136 m14 (byteR E 22223 recB C.b 311 91 (bB (311, 91) (by decide))))
  obtain ⟨m15, e15⟩ := rec34_44 E (slot + 1856 + r1 + 24 + r2) w2 sw fw slot 1 (helper :: sigoff :: R) mem5 m14
  rw [a840, a860, a7b1, if_pos (show slot + 1969 < slot + 1856 + r1 + 24 + r2 by omega)] at e15
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 (slot + 2112) (wadd (wxor M3f w2) M4c)) (slot + 2144)
    (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b) := ⟨_, rfl⟩
  have hmem6 : ∀ a, mem6 a < 256 := by rw [em6]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I2.bytes)
  rw [← em6] at e15
  have s15 := segR E 22223 recB C.b 312 s22535 _ k22535 _ mem5 136 m14 _ _ m15 e15
  have s16 := reach3_step (st3_jump E (22223 + 408) 0x5638
    (0 :: 1 :: 128 :: fw :: slot :: 1 :: helper :: sigoff :: R) mem6 136 m15
    (byteR E 22223 recB C.b 408 86 (bB (408, 86) (by decide))) (C.jd 22072 (by decide)))
  -- the two tests
  have s17 := reach3_step (st3_jumpdest E 22072 (0 :: 1 :: 128 :: fw :: slot :: 1 :: helper :: sigoff :: R) mem6 136 m15
    (byteR E 22040 recA C.a 32 91 (bA (32, 91) (by decide))))
  obtain ⟨m18, e18⟩ := r22073 E 0 1 (128 :: fw :: slot :: 1 :: helper :: sigoff :: R) mem6 m15
  rw [show (if (1 : Nat) = 0 then 1 else 0) = 0 from rfl] at e18
  have s18 := segR E 22040 recA C.a 33 s22073 _ k22073 _ mem6 136 m15 _ _ m18 e18
  have s19 := reach3_step (st3_jumpi_no E (22040 + 38) 0x53c6 (128 :: fw :: slot :: 1 :: helper :: sigoff :: R) mem6 136
    m18 (byteR E 22040 recA C.a 38 87 (bA (38, 87) (by decide))))
  obtain ⟨m20, e20⟩ := r22079 E 128 fw slot 1 (helper :: sigoff :: R) mem6 m18
  have s20 := segR E 22040 recA C.a 39 s22079 _ k22079 _ mem6 136 m18 _ _ m20 e20
  have s21 := reach3_step (st3_jumpi_yes E (22040 + 46) 0x56b5 1 (128 :: fw :: slot :: 0x800 :: helper :: sigoff :: R)
    mem6 136 m20 (byteR E 22040 recA C.a 46 87 (bA (46, 87) (by decide))) (by decide) hj)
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
    rw [em6, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have h54 : mem5 a = mem4 a := by
    rcases ha with h | h
    · exact I2.low a (by omega)
    · exact I2.far a (by omega)
  have h43 : mem4 a = mem3 a := by
    rw [em4, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have h32 : mem3 a = mem2 a := by
    rcases ha with h | h
    · exact I1.low a (by omega)
    · exact I1.far a (by omega)
  rw [h65, h54, h43, h32, em2, wm_out _ _ _ _ (by simp only [List.length_map, List.length_range]; omega), em1,
    wm_out _ _ _ _ (by omega)]

/-! The stage after the refill. -/

set_option maxHeartbeats 800000 in
/-- From the call of the kernel on a raw challenge to the entry of the tail: the selector word is
    written before the 2,048 bytes of the polynomial, the kernel answers 2,048 bytes at `slot`, and the
    stage stores the addresses and the word of c̃ that the tail reads. -/
theorem stage_post44 (E : Env3) (T : Nat) (hT : T < 2^256) (C : RecCode44 E T) (slot fw helper sigoff : Nat)
    (R : List Nat) (M : Nat → Nat) (rds m : Nat) (h1 : 2240 ≤ slot) (h2 : slot < 2^64)
    (hh : helper < 2^256) (hM : ∀ a, M a < 256) (out2 : List Nat)
    (hc2 : E.toEnv.call fw (readMem (mstore M (slot + 2016) SEL) (slot + 2016) 2080) = some out2)
    (hl2 : out2.length = 2048) (hb2 : ∀ v ∈ out2, v < 256) :
    ∃ M' m', Reach3 E (.run ⟨22087, 0x800 :: fw :: slot :: 0x800 :: helper :: sigoff :: R, M, rds⟩, m)
        (.run ⟨13267, R, M', 2048⟩, m') ∧
      (∀ a, M' a < 256) ∧ wordAt M' 2144 = T ∧ wordAt M' 2176 = helper ∧
      wordAt M' 2208 = cdword E.toEnv.cd sigoff ∧
      (∀ j, j < 2048 → M' (slot + j) = out2.getD j 0) ∧
      ∀ a, (a < 2144 ∨ 2240 ≤ a) → (a < slot ∨ slot + 2048 ≤ a) → M' a = M a := by
  have a7e0 : wadd slot 0x7e0 = slot + 2016 := wadd_small _ _ (by omega)
  have s22 := reach3_step (st3_jumpdest E (22040 + 47) (0x800 :: fw :: slot :: 0x800 :: helper :: sigoff :: R) M rds m
    (byteR E 22040 recA C.a 47 91 (bA (47, 91) (by decide))))
  obtain ⟨m23, e23⟩ := sel44_run E 0x800 fw slot (0x800 :: helper :: sigoff :: R) M m
  rw [a7e0, show wadd 0x800 32 = 2080 by decide] at e23
  obtain ⟨mem7, em7⟩ : ∃ x, x = mstore M (slot + 2016) SEL := ⟨_, rfl⟩
  have hmem7 : ∀ a, mem7 a < 256 := by rw [em7]; exact mstore_lt _ _ _ hM
  rw [← em7] at e23 hc2
  have s23 := segR E 22040 recA C.a 48 s22088 _ k22088 _ M rds m _ _ m23 e23
  have hout2 : out2.take 0x800 = out2 := List.take_of_length_le (by omega)
  have t1 := reach3_step (st3_call E (22040 + 94) E.toEnv.gas fw (slot + 2016) 2080 slot 0x800
    (helper :: sigoff :: R) mem7 rds m23 (byteR E 22040 recA C.a 94 250 (bA (94, 250) (by decide))) out2 hc2)
  rw [hout2, hl2] at t1
  obtain ⟨mem8, em8⟩ : ∃ x, x = writeMem mem7 slot out2 := ⟨_, rfl⟩
  rw [← em8] at t1
  have hmem8 : ∀ a, mem8 a < 256 := by rw [em8]; exact wm_lt mem7 _ out2 hmem7 hb2
  obtain ⟨n2, f2⟩ := r22135 E (1 :: helper :: sigoff :: R) mem8 (grow (grow m23 (slot + 2016) 2080) slot 0x800)
  have t2 := segR E 22040 recA C.a 95 s22135 _ k22135 _ mem8 2048 _ _ _ n2 f2
  have t3 := reach3_step (st3_rdsize E (22040 + 98) (0x800 :: 1 :: helper :: sigoff :: R) mem8 2048 n2
    (byteR E 22040 recA C.a 98 61 (bA (98, 61) (by decide))))
  obtain ⟨n4, f4⟩ := r22139 E 2048 0x800 1 (helper :: sigoff :: R) mem8 n2
  rw [show (if wand (if (2048 : Nat) = 0x800 then 1 else 0) 1 = 0 then 1 else 0) = 0 by decide] at f4
  have t4 := segR E 22040 recA C.a 99 s22139 _ k22139 _ mem8 2048 n2 _ _ n4 f4
  have t5 := reach3_step (st3_jumpi_no E (22040 + 105) 0x53c6 (helper :: sigoff :: R) mem8 2048 n4
    (byteR E 22040 recA C.a 105 87 (bA (105, 87) (by decide))))
  obtain ⟨n7, f7⟩ := imm_run E T (helper :: sigoff :: R) mem8 n4
  have t7 := reach3_seg E [Op.push 32 T] (plain_push 32 T (by decide)
    (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact hT)) 22146 _ mem8 2048 n4 _ _ n7 C.imm f7
  rw [show (assemble [Op.push 32 T]).length = 33 by simp [assemble, enc, be_length]] at t7
  obtain ⟨n8, f8⟩ := r22179 E T helper sigoff R mem8 n7
  have t8 := segR E 22179 recT C.t 0 s22179 _ k22179 _ mem8 2048 n7 _ _ n8 f8
  have t9 := reach3_step (st3_jump E (22179 + 16) 0x33d3 R
    (mstore (mstore (mstore mem8 0x860 T) 0x880 helper) 0x8a0 (cdword E.toEnv.cd sigoff)) 2048 n8
    (byteR E 22179 recT C.t 16 86 (bT (16, 86) (by decide))) C.jt)
  have RB := reach3_trans s22 s23
  replace RB := reach3_trans RB t1
  replace RB := reach3_trans RB t2
  replace RB := reach3_trans RB t3
  replace RB := reach3_trans RB t4
  replace RB := reach3_trans RB t5
  replace RB := reach3_trans RB t7
  replace RB := reach3_trans RB t8
  replace RB := reach3_trans RB t9
  have c1lt := Hint.cdword_lt E.toEnv.cd sigoff
  refine ⟨_, n8, RB, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · exact mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ hmem8))
  · rw [wordAt_congr _ (mstore mem8 0x860 T) 2144 (fun j hj => by
      rw [mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact wordAt_mstore _ _ _ hT
  · rw [wordAt_congr _ (mstore (mstore mem8 0x860 T) 0x880 helper) 2176 (fun j hj => by
      rw [mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact wordAt_mstore _ _ _ hh
  · exact wordAt_mstore _ _ _ c1lt
  · intro j hj
    rw [mstore_out _ _ _ _ (Or.inr (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      Rec.mstore_out _ _ _ _ (Or.inr (by omega)), em8,
      wm_in _ _ _ _ (by omega) (by omega), show slot + j - slot = j by omega]
  · intro a ha hb
    rw [mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), em8,
      wm_out _ _ _ _ (by omega), em7, Rec.mstore_out _ _ _ _ (by omega)]

end MLDSA.KS.R44
