/- SPDX-License-Identifier: MIT
   The challenge stage of the host of DFQ44X2, on its bytes: from the call of the SHAKE helper on c̃
   (32 bytes) to the jump into the tail at 13267. Port of MLDSA/KS/Rec/Stage.lean.

   The helper returns 136 bytes: eight bytes of signs and 128 candidate bytes. Two filters keep the
   candidates accepted by the 39 draws of SampleInBall (24 from 217, then 15 from 241); four words form
   the record of 128 bytes that the forward kernel replays (L5e/Draw44.lean, `DrawOK44`).

   filter_run44: one filter, from its entry to its return.
   stage_run44: the whole stage when the 128 candidates supply the 39 draws (then the cursor never
   passes the refill bound slot + 1969 and the refill path is not taken). The calldata of the kernel
   call starts with the selector 0xface6501 and is a well-formed record for the accepted bytes
   `accepted 39 217` and the bits of the sign number; the stage then stores the terminal address, the
   helper address and the word of c̃ that the tail reads, and jumps to the tail. -/
import L5f.Loop44
import L5f.Words44
import MLDSA.KS.Rec.Stage
import L5e.Draw44

set_option autoImplicit false

namespace MLDSA.KS.R44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Rec (flg bt_lt bt_wordAt wordAt_lt LInv linv_len pend lst lst_congr lst_getD lst_of_list lst_length
  accepted_take accepted_zero flg_zero C0 C1 C2 M8 M4a sgn8 sgn_bit sign_word xor3_le idx_word m4a_bt
  st3_call st3_rdsize segR byteR ent_run imm_run SEL wadd_small getD_lt wm_lt getD_drop wordAt_mstore wordAt_congr
  wordAt_bytes sgnOf cdOfL_toNat rm_lt mstore_lt mstore_in plain_push)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Hint (lb)
open MLDSA.KS.L5e (DrawOK44)

/-- Bounds of the first 24 draws: 217, ..., 240. -/
def B1 : Nat := 0xd9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeeff0ffffffffffffffff

/-- Bounds of the last 15 draws: 241, ..., 255 (the byte 255 of the draw 38 passes every candidate). -/
def B2 : Nat := 0xf1f2f3f4f5f6f7f8f9fafbfcfdfeffffffffffffffffffffffffffffffffffff

theorem b1_ok : BOKc B1 217 24 :=
  ⟨by decide, by decide, by decide, fun k h1 h2 => (by decide : ∀ k, k < 32 → 24 ≤ k → bt k B1 = 255) k h2 h1,
    by decide⟩

theorem b2_ok : BOKc B2 241 15 :=
  ⟨by decide, by decide, by decide, fun k h1 h2 => (by decide : ∀ k, k < 32 → 15 ≤ k → bt k B2 = 255) k h2 h1,
    by decide⟩

/-- The code of the stage, with the address T of the terminal kernel as PUSH32 operand, and its jump
    destinations. -/
structure RecCode44 (E : Env3) (T : Nat) : Prop where
  a : CodeAt E.toEnv.code 22040 recA
  imm : CodeAt E.toEnv.code 22146 ((assemble [Op.push 32 T]).map UInt8.toNat)
  t : CodeAt E.toEnv.code 22179 recT
  b : CodeAt E.toEnv.code 22223 recB
  c : CodeAt E.toEnv.code 22799 recC
  jd : ∀ p, p ∈ recJD → E.toEnv.jd p = true
  jt : E.toEnv.jd 13267 = true

theorem loop1_44 (E : Env3) (T : Nat) (C : RecCode44 E T) : LoopAt44 E B1 22803 where
  hd := byteR E 22799 recC C.c 4 91 (bC (4, 91) (by decide))
  jh := C.jd 22803 (by decide)
  t1 := codeAt_of_slice _ 22799 recC C.c 5 _ k22804.1
  j1 := byteR E 22799 recC C.c 82 87 (bC (82, 87) (by decide))
  u1 := codeAt_of_slice _ 22799 recC C.c 83 _ k22882.1
  j2 := byteR E 22799 recC C.c 178 87 (bC (178, 87) (by decide))
  u2 := codeAt_of_slice _ 22799 recC C.c 179 _ k22978.1
  j3 := byteR E 22799 recC C.c 200 86 (bC (200, 86) (by decide))
  xd := byteR E 22799 recC C.c 201 91 (bC (201, 91) (by decide))
  jx := C.jd 23000 (by decide)
  xs := codeAt_of_slice _ 22799 recC C.c 202 _ k23001.1
  xj := byteR E 22799 recC C.c 206 86 (bC (206, 86) (by decide))

theorem loop2_44 (E : Env3) (T : Nat) (C : RecCode44 E T) : LoopAt44 E B2 23010 where
  hd := byteR E 22799 recC C.c 211 91 (bC (211, 91) (by decide))
  jh := C.jd 23010 (by decide)
  t1 := codeAt_of_slice _ 22799 recC C.c 212 _ k23011.1
  j1 := byteR E 22799 recC C.c 289 87 (bC (289, 87) (by decide))
  u1 := codeAt_of_slice _ 22799 recC C.c 290 _ k23089.1
  j2 := byteR E 22799 recC C.c 385 87 (bC (385, 87) (by decide))
  u2 := codeAt_of_slice _ 22799 recC C.c 386 _ k23185.1
  j3 := byteR E 22799 recC C.c 407 86 (bC (407, 86) (by decide))
  xd := byteR E 22799 recC C.c 201 91 (bC (201, 91) (by decide))
  jx := C.jd 23000 (by decide)
  xs := codeAt_of_slice _ 22799 recC C.c 202 _ k23001.1
  xj := byteR E 22799 recC C.c 206 86 (bC (206, 86) (by decide))

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

/-- The masks and the word of signs, the first filter's operands. -/
theorem guard44_run (E : Env3) (x0 x1 x2 x3 x4 x5 : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E s22224 (.running ⟨x0 :: x1 :: x2 :: x3 :: x4 :: x5 :: S, mem⟩, m) =
      (.running ⟨0x590f :: (wadd x4 0x740) :: 0x5774 :: M4a :: M3f :: 24 :: 0x5806 :: M4c ::
        (wordAt (writeMem mem (wadd x4 0x7c0) ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) x0) ::
        M8b :: M3f :: x2 :: x3 :: x4 :: x1 :: S,
        (writeMem mem (wadd x4 0x7c0) ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat))⟩, m') :=
  ⟨_, rfl⟩

/-- The first two words of the record. -/
theorem rec12_44 (E : Env3) (c1 w1 sw fw slot : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E s22389 (.running ⟨c1 :: w1 :: M4a :: M3f :: 24 :: 0x5806 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: slot :: S,
        mem⟩, m) =
      (.running ⟨0x59de :: wadd c1 24 :: 0x5806 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: slot :: S,
        mstore (mstore mem (wadd slot 0x800) (wadd (wxor M3f w1) M4a)) (wadd slot 0x820)
          (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8)⟩, m') := ⟨_, rfl⟩

/-- The last two words of the record and the test of the cursor. -/
theorem rec34_44 (E : Env3) (c2 w2 sw fw slot ok : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E s22535 (.running ⟨c2 :: w2 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: slot :: ok :: S, mem⟩, m) =
      (.running ⟨0x5638 :: 0 :: ok :: 128 :: fw :: slot :: (if wadd slot 0x7b1 < c2 then 1 else 0) :: S,
        mstore (mstore mem (wadd slot 0x840) (wadd (wxor M3f w2) M4c)) (wadd slot 0x860)
          (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b)⟩, m') := ⟨_, rfl⟩

/-- The selector word and the operands of the kernel call. -/
theorem sel44_run (E : Env3) (x0 fw slot : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E s22088 (.running ⟨x0 :: fw :: slot :: S, mem⟩, m) =
      (.running ⟨E.toEnv.gas :: fw :: wadd slot 0x7e0 :: wadd x0 32 :: slot :: S,
        mstore mem (wadd slot 0x7e0) SEL⟩, m') := ⟨_, rfl⟩

end

/-- One filter, from its entry to its return: the stream of N bytes at s0 supplies the n draws. -/
theorem filter_run44 (E : Env3) (B head i0 c ent : Nat) (hh : head < 65536) (hB : BOKc B i0 c)
    (L : LoopAt44 E B head) (hent : ent + 1 + 3 = head) (hed : E.toEnv.code ent = 0x5b)
    (hes : CodeAt E.toEnv.code (ent + 1) ((assemble [Op.swap 1, .dup 2, .mload]).map UInt8.toNat))
    (mem0 : Nat → Nat) (hm0 : ∀ a, mem0 a < 256) (s0 N n : Nat) (hn : c ≤ n) (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds m : Nat) :
    ∃ r w mem m', LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem ∧ flg B w = 0 ∧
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
  obtain ⟨r, w, mem, m', I, hz, R⟩ := loop_run44 E B head i0 c hh hB L mem0 s0 N n _ hn hA hs ret hret S rds
    N 0 (wordAt mem0 s0) mem0 m4 (by omega) I0 (head + 78) (Or.inl rfl)
  rw [Nat.add_zero] at R
  exact ⟨r, w, mem, m', I, hz, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 R)))⟩

/-! The accepted bytes in the two windows. -/

/-- After the first filter: 24 accepted bytes in its window, and the 15 others are the bytes accepted
    from the memory that follows them. -/
theorem batch1_44 (mem0 : Nat → Nat) (s0 r w : Nat) (mem : Nat → Nat) (A : List Nat) (hA : A.length = 39)
    (I : LInv mem0 s0 128 39 217 A r w mem) (hz : flg B1 w = 0) :
    r ≤ 89 ∧ (∀ k, k < 32 → bt k w ≤ bt k B1) ∧ (∀ i, i < 24 → A.getD i 0 = bt i w) ∧
      (accepted 15 241 (lst (fun t => mem (s0 + r + 24 + t)) 0 (104 - r))).length = 15 ∧
      ∀ i, i < 15 → A.getD (24 + i) 0 =
        (accepted 15 241 (lst (fun t => mem (s0 + r + 24 + t)) 0 (104 - r))).getD i 0 := by
  have hlen := linv_len mem0 s0 128 39 217 A r w mem hA I
  have hb := (flg_zero B1 w I.wlt b1_ok.hi).mp hz
  have hr : r ≤ 89 := by omega
  have e := accepted_take (pend mem0 s0 r w) 24 15 217 0 (104 - r) (fun t ht => by
    show (if 0 + t < 32 then bt (0 + t) w else _) ≤ 217 + t
    rw [if_pos (by omega), Nat.zero_add, ← b1_ok.lo t ht]
    exact hb t (by omega))
  rw [show 24 + 15 = 39 from rfl, show 24 + (104 - r) = 128 - r by omega, I.acc, show 217 + 24 = 241 from rfl,
    show 0 + 24 = 24 from rfl] at e
  have es : lst (pend mem0 s0 r w) 24 (104 - r) = lst (fun t => mem (s0 + r + 24 + t)) 0 (104 - r) := by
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
        · rw [if_pos h, ← I.near (24 + a) (by omega) h]
          congr 1; omega
        · rw [if_neg h, ← I.far (s0 + r + (24 + a)) (by omega)]
          congr 1; omega
    exact gen (104 - r) 0
  rw [es] at e
  have hl : (lst (pend mem0 s0 r w) 0 24).length = 24 := lst_length _ _ _
  refine ⟨hr, hb, ?_, ?_, ?_⟩
  · intro i hi
    rw [e, List.getD_eq_getElem?_getD, List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD,
      lst_getD _ 24 0 i hi, Nat.zero_add]
    show (if i < 32 then bt i w else _) = _
    rw [if_pos (by omega)]
  · have := congrArg List.length e
    rw [hA, List.length_append, hl] at this
    omega
  · intro i _
    rw [e, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), hl, Nat.add_sub_cancel_left,
      ← List.getD_eq_getElem?_getD]

/-- After the second filter: 15 accepted bytes in its window. -/
theorem batch2_44 (mem0 : Nat → Nat) (s0 N r w : Nat) (mem : Nat → Nat) (A : List Nat) (hA : A.length = 15)
    (I : LInv mem0 s0 N 15 241 A r w mem) (hz : flg B2 w = 0) :
    r + 15 ≤ N ∧ (∀ k, k < 32 → bt k w ≤ bt k B2) ∧ ∀ i, i < 15 → A.getD i 0 = bt i w := by
  have hlen := linv_len mem0 s0 N 15 241 A r w mem hA I
  have hb := (flg_zero B2 w I.wlt b2_ok.hi).mp hz
  have e := accepted_take (pend mem0 s0 r w) 15 0 241 0 (N - r - 15) (fun t ht => by
    show (if 0 + t < 32 then bt (0 + t) w else _) ≤ 241 + t
    rw [if_pos (by omega), Nat.zero_add, ← b2_ok.lo t ht]
    exact hb t (by omega))
  rw [show 15 + 0 = 15 from rfl, show 15 + (N - r - 15) = N - r by omega, I.acc, accepted_zero, List.append_nil] at e
  refine ⟨by omega, hb, ?_⟩
  intro i hi
  rw [e, lst_getD _ 15 0 i hi, Nat.zero_add]
  show (if i < 32 then bt i w else _) = _
  rw [if_pos (by omega)]

/-! The record. -/

/-- The four words of the record are a well-formed record for the accepted bytes and the sign bits. -/
theorem record_ok44 (cd : Nat → UInt8) (out : List Nat) (w1 w2 sw : Nat) (hbytes : ∀ v ∈ out, v < 256)
    (hw1 : w1 < 2^256) (hw2 : w2 < 2^256) (hsw : ∀ a, a < 8 → bt a sw = out.getD a 0)
    (A : List Nat) (hA1 : ∀ i, i < 24 → A.getD i 0 = bt i w1) (hA2 : ∀ i, i < 15 → A.getD (24 + i) 0 = bt i w2)
    (hb1 : ∀ k, k < 32 → bt k w1 ≤ bt k B1) (hb2 : ∀ k, k < 32 → bt k w2 ≤ bt k B2)
    (c0 : ∀ i, i < 24 → (cd (32 + i)).toNat = bt i (wadd (wxor M3f w1) M4a))
    (c1 : ∀ i, i < 24 → (cd (64 + i)).toNat =
      bt i (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8))
    (c2 : ∀ i, i < 15 → (cd (96 + i)).toNat = bt i (wadd (wxor M3f w2) M4c))
    (c3 : ∀ i, i < 15 → (cd (128 + i)).toNat = bt i (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b)) :
    ∀ i, i < 39 → DrawOK44 cd i (A.getD i 0) (sgn8 (fun a => out.getD a 0) / 2^i % 2) := by
  have ht : ∀ a, a < 8 → (fun a => out.getD a 0) a < 256 := fun a _ => getD_lt out hbytes a
  have x1 : ∀ k, k < 32 → (bt k M3f ^^^ bt k w1) + bt k M4a < 256 := by
    intro k hk
    rw [m3f_bt k hk, m4a_bt k hk]
    by_cases h : k < 24
    · have := hb1 k hk
      rw [b1_ok.lo k h] at this
      have := xor3_le (bt k w1) (by omega)
      rw [if_pos h]; omega
    · rw [if_neg h, Nat.add_zero]
      exact Nat.xor_lt_two_pow (n := 8) (by decide) (bt_lt k w1)
  have x2 : ∀ k, k < 32 → (bt k M3f ^^^ bt k w2) + bt k M4c < 256 := by
    intro k hk
    rw [m3f_bt k hk, m4c_bt k hk]
    by_cases h : k < 11
    · have := hb2 k hk
      rw [b2_ok.lo k (by omega)] at this
      have := xor3_le (bt k w2) (by omega)
      rw [if_pos h]; omega
    · rw [if_neg h, Nat.add_zero]
      exact Nat.xor_lt_two_pow (n := 8) (by decide) (bt_lt k w2)
  have i1 := idx_word M3f M4a w1 hw1 (by decide) (by decide) x1
  have i2 := idx_word M3f M4c w2 hw2 (by decide) (by decide) x2
  have b0 := bt_lt 0 sw; have b1 := bt_lt 1 sw; have b2 := bt_lt 2 sw
  have b3 := bt_lt 3 sw; have b4 := bt_lt 4 sw
  intro i hi
  by_cases h24 : i < 24
  · have hj := hA1 i h24
    have hle := hb1 i (by omega)
    rw [b1_ok.lo i h24] at hle
    refine ⟨?_, by rw [hj]; omega, ?_, by have := Nat.mod_lt (sgn8 (fun a => out.getD a 0) / 2^i) (by decide : 0 < 2); omega⟩
    · rw [if_pos h24, if_pos (by omega), c0 i h24, i1 i (by omega), m3f_bt i (by omega), m4a_bt i (by omega),
        if_pos h24, hj]
      show _ = (bt i w1 ^^^ 3) + 4
      rw [Nat.xor_comm]
    · rw [if_pos h24, c1 i h24, sign_word _ _ _ b0 b1 b2 i h24]
      congr 1
      have sb := sgn_bit (fun a => out.getD a 0) ht (i / 8) (i % 8) (by omega) (Nat.mod_lt _ (by decide))
      rw [show 8 * (i / 8) + i % 8 = i by omega] at sb
      rw [sb]
      show _ = out.getD (i / 8) 0 / 2^(i % 8) % 2
      by_cases a : i < 8
      · rw [if_pos a, hsw 0 (by decide), show i / 8 = 0 by omega]
      · by_cases b : i < 16
        · rw [if_neg a, if_pos b, hsw 1 (by decide), show i / 8 = 1 by omega]
        · rw [if_neg a, if_neg b, hsw 2 (by decide), show i / 8 = 2 by omega]
  · have hi' : i - 24 < 15 := by omega
    have hj := hA2 (i - 24) hi'
    rw [show 24 + (i - 24) = i by omega] at hj
    have hle := hb2 (i - 24) (by omega)
    rw [b2_ok.lo (i - 24) hi'] at hle
    refine ⟨?_, by rw [hj]; omega, ?_, by have := Nat.mod_lt (sgn8 (fun a => out.getD a 0) / 2^i) (by decide : 0 < 2); omega⟩
    · rw [if_neg h24, show 72 + i = 96 + (i - 24) by omega, c2 (i - 24) hi', i2 (i - 24) (by omega),
        m3f_bt (i - 24) (by omega), m4c_bt (i - 24) (by omega), hj]
      by_cases h35 : i < 35
      · rw [if_pos h35, if_pos (by omega)]
        show _ = (bt (i - 24) w2 ^^^ 3) + 4
        rw [Nat.xor_comm]
      · rw [if_neg h35, if_neg (by omega), Nat.add_zero]
        show _ = bt (i - 24) w2 ^^^ 3
        rw [Nat.xor_comm]
    · rw [if_neg h24, show 104 + i = 128 + (i - 24) by omega, c3 (i - 24) hi',
        sign_word44 _ _ b3 b4 (i - 24) (by omega)]
      congr 1
      have sb := sgn_bit (fun a => out.getD a 0) ht (i / 8) (i % 8) (by omega) (Nat.mod_lt _ (by decide))
      rw [show 8 * (i / 8) + i % 8 = i by omega] at sb
      rw [sb, show (i - 24) % 8 = i % 8 by omega]
      show _ = out.getD (i / 8) 0 / 2^(i % 8) % 2
      by_cases a : i - 24 < 8
      · rw [if_pos a, hsw 3 (by decide), show i / 8 = 3 by omega]
      · rw [if_neg a, hsw 4 (by decide), show i / 8 = 4 by omega]

/-- The memory outside the area of the stage and outside the three words of the tail is unchanged. -/
theorem frame_chain44 (mem mem1 mem2 mem3 mem4 mem5 mem6 mem7 mem8 : Nat → Nat) (slot r1 r2 : Nat)
    (out out2 zs : List Nat) (W0 W1 W2 W3 S T h c : Nat)
    (em1 : mem1 = writeMem mem (slot + 1848) out) (em2 : mem2 = writeMem mem1 (slot + 1984) zs)
    (h3 : ∀ a, (a < slot + 1856 ∨ slot + 1856 + r1 + 32 ≤ a) → mem3 a = mem2 a)
    (em4 : mem4 = mstore (mstore mem3 (slot + 2048) W0) (slot + 2080) W1)
    (h5 : ∀ a, (a < slot + 1856 + r1 + 24 ∨ slot + 1856 + r1 + 24 + r2 + 32 ≤ a) → mem5 a = mem4 a)
    (em6 : mem6 = mstore (mstore mem5 (slot + 2112) W2) (slot + 2144) W3)
    (em7 : mem7 = mstore mem6 (slot + 2016) S) (em8 : mem8 = writeMem mem7 slot out2)
    (hl : out.length = 136) (hz : zs.length = 64) (hl2 : out2.length = 2048) (hr : r1 + r2 ≤ 89) (h1 : 2240 ≤ slot) :
    ∀ a, (a < 2144 ∨ 2240 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) →
      mstore (mstore (mstore mem8 0x860 T) 0x880 h) 0x8a0 c a = mem a := by
  intro a ha1 ha2
  rw [mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega),
    em8, wm_out _ _ _ _ (by omega), em7, mstore_out _ _ _ _ (by omega), em6,
    mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), h5 a (by omega), em4,
    mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), h3 a (by omega), em2,
    wm_out _ _ _ _ (by omega), em1, wm_out _ _ _ _ (by omega)]

/-! The stage. -/

/-- The calldata of the kernel call: the selector and a well-formed record for the bytes accepted
    from the candidates `out.drop 8` and the bits of the sign number. -/
def RecOK44 (K out : List Nat) : Prop :=
  K.length = 160 ∧ (∀ v ∈ K, v < 256) ∧ Dec.selector (cdOfL K) = 0xface6501 ∧
    ∀ i, i < 39 → DrawOK44 (cdOfL K) i ((accepted 39 217 (out.drop 8)).getD i 0) (sgnOf out / 2^i % 2)

set_option maxHeartbeats 1600000 in
/-- The challenge stage: from the call of the helper on c̃ to the jump into the tail, when the first
    128 candidate bytes supply the 39 draws. -/
theorem stage_run44 (E : Env3) (T : Nat) (hT : T < 2^256) (C : RecCode44 E T) (slot fw helper sigoff : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h1 : 2240 ≤ slot) (h2 : slot < 2^64)
    (hh : helper < 2^256) (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem mem (slot + 32) 32) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 39 217 (out.drop 8)).length = 39) :
    ∃ K, RecOK44 K out ∧ ∀ out2, E.toEnv.call fw K = some out2 → out2.length = 2048 → (∀ v ∈ out2, v < 256) →
      ∃ M m', Reach3 E (.run ⟨22040, slot :: fw :: helper :: sigoff :: R, mem, rds⟩, m)
          (.run ⟨13267, R, M, 2048⟩, m') ∧
        (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
        wordAt M 2208 = cdword E.toEnv.cd sigoff ∧
        (∀ j, j < 2048 → M (slot + j) = out2.getD j 0) ∧
        ∀ a, (a < 2144 ∨ 2240 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) → M a = mem a := by
  have a32 : wadd slot 32 = slot + 32 := wadd_small _ _ (by omega)
  have a738 : wadd slot 0x738 = slot + 1848 := wadd_small _ _ (by omega)
  have a740 : wadd slot 0x740 = slot + 1856 := wadd_small _ _ (by omega)
  have a7c0 : wadd slot 0x7c0 = slot + 1984 := wadd_small _ _ (by omega)
  have a7e0 : wadd slot 0x7e0 = slot + 2016 := wadd_small _ _ (by omega)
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
  -- the stream of candidates in memory
  have hstr : ∀ j, j < 136 → mem2 (slot + 1848 + j) = out.getD j 0 := by
    intro j hj
    rw [em2, wm_out _ _ _ _ (Or.inl (by omega)), em1, wm_in _ _ _ _ (by omega) (by omega),
      show slot + 1848 + j - (slot + 1848) = j by omega]
  have eS : lst (fun t => mem2 (slot + 1856 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (slot + 1856 + (0 + t)) = _
    rw [getD_drop, show slot + 1856 + (0 + t) = slot + 1848 + (8 + t) by omega, hstr _ (by omega)]
  obtain ⟨r1, w1, mem3, m11, I1, hz1, R1⟩ := filter_run44 E B1 22803 217 24 22799 (by decide) b1_ok (loop1_44 E T C)
    rfl (byteR E 22799 recC C.c 0 91 (bC (0, 91) (by decide))) (codeAt_of_slice _ 22799 recC C.c 1 _ k22800.1)
    mem2 hmem2 (slot + 1856) 128 39 (by decide) (by omega) (by rw [eS]; exact hno) 0x5774 (C.jd 22388 (by decide))
    (M4a :: M3f :: 24 :: 0x5806 :: M4c :: sw :: M8b :: M3f :: 128 :: fw :: slot :: 1 :: helper :: sigoff :: R) 136 m9
  rw [eS] at I1
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1_44 mem2 (slot + 1856) r1 w1 mem3 _ hno I1 hz1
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
  have eS2 : lst (fun t => mem4 (slot + 1856 + r1 + 24 + t)) 0 (104 - r1) =
      lst (fun t => mem3 (slot + 1856 + r1 + 24 + t)) 0 (104 - r1) := by
    apply lst_congr
    intro t _ ht
    show mem4 (slot + 1856 + r1 + 24 + t) = mem3 (slot + 1856 + r1 + 24 + t)
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))]
  obtain ⟨r2, w2, mem5, m14, I2, hz2, R2⟩ := filter_run44 E B2 23010 241 15 23006 (by decide) b2_ok (loop2_44 E T C)
    rfl (byteR E 22799 recC C.c 207 91 (bC (207, 91) (by decide))) (codeAt_of_slice _ 22799 recC C.c 208 _ k23007.1)
    mem4 hmem4 (slot + 1856 + r1 + 24) (104 - r1) 15 (by decide) (by omega) (by rw [eS2]; exact hl2) 0x5806
    (C.jd 22534 (by decide)) (M4c :: sw :: M8b :: M3f :: 128 :: fw :: slot :: 1 :: helper :: sigoff :: R) 136 m12
  rw [eS2] at I2
  obtain ⟨hr2, hb2, hA2'⟩ := batch2_44 mem4 (slot + 1856 + r1 + 24) (104 - r1) r2 w2 mem5 _ hl2 I2 hz2
  -- the last two words of the record
  have s14 := reach3_step (st3_jumpdest E 22534 ((slot + 1856 + r1 + 24 + r2) :: w2 :: M4c :: sw :: M8b :: M3f ::
    128 :: fw :: slot :: 1 :: helper :: sigoff :: R) mem5 136 m14 (byteR E 22223 recB C.b 311 91 (bB (311, 91) (by decide))))
  obtain ⟨m15, e15⟩ := rec34_44 E (slot + 1856 + r1 + 24 + r2) w2 sw fw slot 1 (helper :: sigoff :: R) mem5 m14
  rw [a840, a860, a7b1, if_neg (show ¬ slot + 1969 < slot + 1856 + r1 + 24 + r2 by omega)] at e15
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 (slot + 2112) (wadd (wxor M3f w2) M4c)) (slot + 2144)
    (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b) := ⟨_, rfl⟩
  have hmem6 : ∀ a, mem6 a < 256 := by rw [em6]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I2.bytes)
  rw [← em6] at e15
  have s15 := segR E 22223 recB C.b 312 s22535 _ k22535 _ mem5 136 m14 _ _ m15 e15
  have s16 := reach3_step (st3_jump E (22223 + 408) 0x5638
    (0 :: 1 :: 128 :: fw :: slot :: 0 :: helper :: sigoff :: R) mem6 136 m15
    (byteR E 22223 recB C.b 408 86 (bB (408, 86) (by decide))) (C.jd 22072 (by decide)))
  -- the two tests, the selector word
  have s17 := reach3_step (st3_jumpdest E 22072 (0 :: 1 :: 128 :: fw :: slot :: 0 :: helper :: sigoff :: R) mem6 136 m15
    (byteR E 22040 recA C.a 32 91 (bA (32, 91) (by decide))))
  obtain ⟨m18, e18⟩ := r22073 E 0 1 (128 :: fw :: slot :: 0 :: helper :: sigoff :: R) mem6 m15
  rw [show (if (1 : Nat) = 0 then 1 else 0) = 0 from rfl] at e18
  have s18 := segR E 22040 recA C.a 33 s22073 _ k22073 _ mem6 136 m15 _ _ m18 e18
  have s19 := reach3_step (st3_jumpi_no E (22040 + 38) 0x53c6 (128 :: fw :: slot :: 0 :: helper :: sigoff :: R) mem6 136
    m18 (byteR E 22040 recA C.a 38 87 (bA (38, 87) (by decide))))
  obtain ⟨m20, e20⟩ := r22079 E 128 fw slot 0 (helper :: sigoff :: R) mem6 m18
  have s20 := segR E 22040 recA C.a 39 s22079 _ k22079 _ mem6 136 m18 _ _ m20 e20
  have s21 := reach3_step (st3_jumpi_no E (22040 + 46) 0x56b5 (128 :: fw :: slot :: 0x800 :: helper :: sigoff :: R)
    mem6 136 m20 (byteR E 22040 recA C.a 46 87 (bA (46, 87) (by decide))))
  have s22 := reach3_step (st3_jumpdest E (22040 + 47) (128 :: fw :: slot :: 0x800 :: helper :: sigoff :: R) mem6 136 m20
    (byteR E 22040 recA C.a 47 91 (bA (47, 91) (by decide))))
  obtain ⟨m23, e23⟩ := sel44_run E 128 fw slot (0x800 :: helper :: sigoff :: R) mem6 m20
  rw [a7e0, show wadd 128 32 = 160 by decide] at e23
  obtain ⟨mem7, em7⟩ : ∃ x, x = mstore mem6 (slot + 2016) SEL := ⟨_, rfl⟩
  have hmem7 : ∀ a, mem7 a < 256 := by rw [em7]; exact mstore_lt _ _ _ hmem6
  rw [← em7] at e23
  have s23 := segR E 22040 recA C.a 48 s22088 _ k22088 _ mem6 136 m20 _ _ m23 e23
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
  replace RA := reach3_trans RA s22
  replace RA := reach3_trans RA s23
  clear s1 s2 s3 s4 s5 s6 s7 s8 s9 s10 R1 s11 s12 s13 R2 s14 s15 s16 s17 s18 s19 s20 s21 s22 s23
  -- the record in memory
  have hfar5 : ∀ a, slot + 2048 ≤ a → mem5 a = mem4 a := fun a ha => I2.far a (by omega)
  have rec0 : ∀ j, j < 32 → mem7 (slot + 2048 + j) = bt j (wadd (wxor M3f w1) M4a) := by
    intro j hj
    rw [em7, mstore_out _ _ _ _ (Or.inr (by omega)), em6, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega), em4, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_in _ _ _ _ hj]
  have rec1 : ∀ j, j < 32 → mem7 (slot + 2080 + j) =
      bt j (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := by
    intro j hj
    rw [em7, mstore_out _ _ _ _ (Or.inr (by omega)), em6, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega), em4, mstore_in _ _ _ _ hj]
  have rec2 : ∀ j, j < 32 → mem7 (slot + 2112 + j) = bt j (wadd (wxor M3f w2) M4c) := by
    intro j hj
    rw [em7, mstore_out _ _ _ _ (Or.inr (by omega)), em6, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_in _ _ _ _ hj]
  have rec3 : ∀ j, j < 32 → mem7 (slot + 2144 + j) =
      bt j (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b) := by
    intro j hj
    rw [em7, mstore_out _ _ _ _ (Or.inr (by omega)), em6, mstore_in _ _ _ _ hj]
  have rsel : ∀ j, j < 32 → mem7 (slot + 2016 + j) = bt j SEL := by
    intro j hj
    rw [em7, mstore_in _ _ _ _ hj]
  have hsw : ∀ a, a < 8 → bt a sw = out.getD a 0 := by
    intro a ha
    rw [esw, bt_wordAt _ _ a hmem2 (by omega), hstr a (by omega)]
  have hK : ∀ v ∈ readMem mem7 (slot + 2016) 160, v < 256 := rm_lt mem7 _ _ hmem7
  have kb : ∀ x, x < 160 → (cdOfL (readMem mem7 (slot + 2016) 160) x).toNat = mem7 (slot + 2016 + x) := by
    intro x hx
    rw [cdOfL_toNat _ hK, rm_getD _ _ _ _ hx]
  refine ⟨readMem mem7 (slot + 2016) 160, ⟨rm_length _ _ _, hK, ?_, ?_⟩, ?_⟩
  · -- the selector
    have e : cdword (cdOfL (readMem mem7 (slot + 2016) 160)) 0 = SEL := by
      show wordAt (fun a => (cdOfL (readMem mem7 (slot + 2016) 160) a).toNat) 0 = SEL
      apply wordAt_bytes _ _ _ (by decide)
      intro j hj
      show (cdOfL (readMem mem7 (slot + 2016) 160) (0 + j)).toNat = _
      rw [Nat.zero_add, kb j (by omega), rsel j hj]
    show wshr 224 (cdword (cdOfL (readMem mem7 (slot + 2016) 160)) 0) = 0xface6501
    rw [e]
    decide
  · -- the record
    refine record_ok44 _ out w1 w2 sw hbytes I1.wlt I2.wlt hsw _ hA1 (fun i hi => by rw [hA2 i hi, hA2' i hi])
      hb1 hb2 ?_ ?_ ?_ ?_
    · intro i hi
      rw [kb _ (by omega), show slot + 2016 + (32 + i) = slot + 2048 + i by omega, rec0 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show slot + 2016 + (64 + i) = slot + 2080 + i by omega, rec1 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show slot + 2016 + (96 + i) = slot + 2112 + i by omega, rec2 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show slot + 2016 + (128 + i) = slot + 2144 + i by omega, rec3 i (by omega)]
  · -- the kernel call and the stores of the tail
    intro out2 hc2 hl2' hb2'
    have hout2 : out2.take 0x800 = out2 := List.take_of_length_le (by omega)
    have t1 := reach3_step (st3_call E (22040 + 94) E.toEnv.gas fw (slot + 2016) 160 slot 0x800
      (helper :: sigoff :: R) mem7 136 m23 (byteR E 22040 recA C.a 94 250 (bA (94, 250) (by decide))) out2 hc2)
    rw [hout2, hl2'] at t1
    obtain ⟨mem8, em8⟩ : ∃ x, x = writeMem mem7 slot out2 := ⟨_, rfl⟩
    rw [← em8] at t1
    have hmem8 : ∀ a, mem8 a < 256 := by rw [em8]; exact wm_lt mem7 _ out2 hmem7 hb2'
    obtain ⟨n2, f2⟩ := r22135 E (1 :: helper :: sigoff :: R) mem8 (grow (grow m23 (slot + 2016) 160) slot 0x800)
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
    have RB := reach3_trans RA t1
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
        rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ hT
    · rw [wordAt_congr _ (mstore (mstore mem8 0x860 T) 0x880 helper) 2176 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ hh
    · exact wordAt_mstore _ _ _ c1lt
    · intro j hj
      rw [mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)),
        mstore_out _ _ _ _ (Or.inr (by omega)), em8,
        wm_in _ _ _ _ (by omega) (by omega), show slot + j - slot = j by omega]
    · exact frame_chain44 mem mem1 mem2 mem3 mem4 mem5 mem6 mem7 mem8 slot r1 r2 out out2 _ _ _ _ _ SEL T helper _
        em1 em2 (fun a ha => by
          rcases ha with h | h
          · exact I1.low a h
          · exact I1.far a h) em4 (fun a ha => by
          rcases ha with h | h
          · exact I2.low a h
          · exact I2.far a h) em6 em7 em8 hlen (by simp only [List.length_map, List.length_range]) hl2' (by omega) h1

end MLDSA.KS.R44
