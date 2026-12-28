/- SPDX-License-Identifier: MIT
   The two filters of the draw record of DFQ44G3 (`filterDraws`, bytes [59690, 60098) of the runtime):
   L5f/Loop44.lean (DFQ44X2) with the return block at 59891 (0xe9f3) instead of 23000, and the loops at 59694
   and 59901 (24 draws from 217, then 15 from 241; the invariant is `Rec.LInv`, the bounds `R44.BOKc`, and
   one removal is L5f's `R44.linv_step44`).

   loop_run44G: from either test of the loop to the return; filter_run44G: one filter from its entry to its
   return; loop1_44G / loop2_44G: the two filters in the code of the host (`HostCode44G`, region hL). -/
import L5f.Stage44
import L20b.HCode

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Rec (flg nxt bt_lt nxt_bytes nxt_lt bt_wordAt wordAt_lt LInv linv_len pend
  dl accepted_del lst upd upd_run back_run plain_app plain_push upd_plain back_plain upd_len H80 lst_congr
  accepted_length_le lst_length ent_run)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Hint (lb)
open MLDSA.KS.R44 (BOKc linv_step44 B1 B2 b1_ok b2_ok)

/-- The test of a filter: flags of the window, and the address of the return block (59891). -/
def tst44G (B : Nat) : List Op :=
  [.dup 1, .push 32 B, .sub, .dup 2, .and, .push 32 H80, .and, .swap 3, .dup 4, .other 21, .push 2 0xe9f3]

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

theorem tst44G_run (E : Env3) (B w ret c : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E (tst44G B) (.running ⟨w :: ret :: c :: S, mem⟩, m) =
      (.running ⟨0xe9f3 :: (if flg B w = 0 then 1 else 0) :: c :: w :: ret :: flg B w :: S, mem⟩, m') := ⟨_, rfl⟩

end

theorem tst44G_plain (B : Nat) (hB : B < 2^256) : ∀ op ∈ tst44G B, Plain3 op := by
  have e : tst44G B = [.dup 1] ++ ([.push 32 B] ++
      [.sub, .dup 2, .and, .push 32 H80, .and, .swap 3, .dup 4, .other 21, .push 2 0xe9f3]) := rfl
  rw [e]
  exact plain_app _ _ (seg3OK_sound _ (by decide))
    (plain_app _ _ (plain_push 32 B (by decide) (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact hB))
      (seg3OK_sound _ (by decide)))

theorem tst44G_len (B : Nat) : (assemble (tst44G B)).length = 77 := by
  simp [assemble, tst44G, enc, be_length]

/-- The code of a filter whose loop starts at `head`, and of the return block shared by both. -/
structure LoopAt44G (E : Env3) (B head : Nat) : Prop where
  hd : E.toEnv.code head = 0x5b
  jh : E.toEnv.jd head = true
  t1 : CodeAt E.toEnv.code (head + 1) ((assemble (tst44G B)).map UInt8.toNat)
  j1 : E.toEnv.code (head + 78) = 0x57
  u1 : CodeAt E.toEnv.code (head + 78 + 1) ((assemble (upd ++ tst44G B)).map UInt8.toNat)
  j2 : E.toEnv.code (head + 174) = 0x57
  u2 : CodeAt E.toEnv.code (head + 174 + 1) ((assemble (upd ++ [.push 2 head])).map UInt8.toNat)
  j3 : E.toEnv.code (head + 196) = 0x56
  xd : E.toEnv.code 59891 = 0x5b
  jx : E.toEnv.jd 59891 = true
  xs : CodeAt E.toEnv.code (59891 + 1) ((assemble s59892).map UInt8.toNat)
  xj : E.toEnv.code (59891 + 1 + 4) = 0x56

/-- The return of a filter: cursor and window on the stack. -/
theorem exit_run44G (E : Env3) (B head : Nat) (L : LoopAt44G E B head) (σ : Nat) (hσ : E.toEnv.code σ = 0x57)
    (c w ret F : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    ∃ m', Reach3 E (.run ⟨σ, 0xe9f3 :: 1 :: c :: w :: ret :: F :: S, mem, rds⟩, m)
      (.run ⟨ret, c :: w :: S, mem, rds⟩, m') := by
  have s1 := reach3_step (st3_jumpi_yes E σ 0xe9f3 1 (c :: w :: ret :: F :: S) mem rds m hσ (by decide) L.jx)
  have s2 := reach3_step (st3_jumpdest E 59891 (c :: w :: ret :: F :: S) mem rds m L.xd)
  obtain ⟨m3, h3⟩ := r59892 E c w ret F S mem m
  have s3 := reach3_seg E s59892 (seg3OK_sound _ k59892.2.1) (59891 + 1) _ mem rds m _ _ m3 L.xs h3
  rw [k59892.2.2] at s3
  have s4 := reach3_step (st3_jump E (59891 + 1 + 4) ret (c :: w :: S) mem rds m3 L.xj hret)
  exact ⟨m3, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))⟩

/-- From either test of the loop to the return of the filter. `Q` is any property of the number of
    removals and of the window that a removal keeps. -/
theorem loop_runQ44G (E : Env3) (B head i0 c : Nat) (hh : head < 65536) (hB : BOKc B i0 c) (L : LoopAt44G E B head)
    (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (hn : c ≤ n) (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv mem0 s0 N n i0 A r w mem → Q r w → flg B w ≠ 0 →
      Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))) :
    ∀ (d r w : Nat) (mem : Nat → Nat) (m : Nat), N - r ≤ n + d → LInv mem0 s0 N n i0 A r w mem → Q r w →
      ∀ σ, (σ = head + 78 ∨ σ = head + 174) →
        ∃ r' w' mem' m', LInv mem0 s0 N n i0 A r' w' mem' ∧ Q r' w' ∧ flg B w' = 0 ∧
          Reach3 E (.run ⟨σ, 0xe9f3 :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S,
              mem, rds⟩, m)
            (.run ⟨ret, (s0 + r') :: w' :: S, mem', rds⟩, m') := by
  have hσc : ∀ σ, (σ = head + 78 ∨ σ = head + 174) → E.toEnv.code σ = 0x57 := by
    rintro σ (rfl | rfl)
    · exact L.j1
    · exact L.j2
  intro d
  induction d with
  | zero =>
    intro r w mem m hd I hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      obtain ⟨m', R⟩ := exit_run44G E B head L σ (hσc σ hσ) (s0 + r) w ret (flg B w) hret S mem rds m
      exact ⟨r, w, mem, m', I, hq, hF, R⟩
    · have := (linv_step44 B i0 c hB mem0 s0 N n A r w mem hn hA I hF).2
      omega
  | succ d ih =>
    intro r w mem m hd I hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      obtain ⟨m', R⟩ := exit_run44G E B head L σ (hσc σ hσ) (s0 + r) w ret (flg B w) hret S mem rds m
      exact ⟨r, w, mem, m', I, hq, hF, R⟩
    · obtain ⟨I', hlen⟩ := linv_step44 B i0 c hB mem0 s0 N n A r w mem hn hA I hF
      have hc : wadd 1 (s0 + r) = s0 + r + 1 := by
        show (1 + (s0 + r)) % W = _
        rw [Nat.mod_eq_of_lt (by show 1 + (s0 + r) < 2^256; omega)]
        omega
      rw [if_neg hF]
      obtain ⟨m1, h1⟩ := upd_run E B (s0 + r) w ret S mem m
      rw [hc] at h1
      rcases hσ with rfl | rfl
      · have s1 := reach3_step (st3_jumpi_no E (head + 78) 0xe9f3 ((s0 + r) :: w :: ret :: flg B w :: S) mem rds m L.j1)
        obtain ⟨m2, h2⟩ := tst44G_run E B (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S
          (mstore mem (s0 + r) w) m1
        have s2 := reach3_seg E (upd ++ tst44G B) (plain_app _ _ upd_plain (tst44G_plain B hB.lt)) (head + 78 + 1) _ mem
          rds m _ _ m2 L.u1 (by rw [run1_append, h1, h2])
        rw [show (assemble (upd ++ tst44G B)).length = 95 by
          rw [show assemble (upd ++ tst44G B) = assemble upd ++ assemble (tst44G B) from List.flatMap_append,
            List.length_append, upd_len, tst44G_len], show head + 78 + 1 + 95 = head + 174 by omega] at s2
        obtain ⟨r', w', mem', m', I2, hq2, hz, R⟩ := ih (r + 1) _ _ m2 (by omega) I' (hQ r w mem I hq hF) (head + 174)
          (Or.inr rfl)
        exact ⟨r', w', mem', m', I2, hq2, hz, reach3_trans s1 (reach3_trans s2 R)⟩
      · have s1 := reach3_step (st3_jumpi_no E (head + 174) 0xe9f3 ((s0 + r) :: w :: ret :: flg B w :: S) mem rds m L.j2)
        obtain ⟨m2, h2⟩ := back_run E head (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) :: ret ::
          (s0 + r + 1) :: S) (mstore mem (s0 + r) w) m1
        have s2 := reach3_seg E (upd ++ [.push 2 head]) (plain_app _ _ upd_plain (back_plain head hh)) (head + 174 + 1)
          _ mem rds m _ _ m2 L.u2 (by rw [run1_append, h1, h2])
        rw [show (assemble (upd ++ [Op.push 2 head])).length = 21 by
          rw [show assemble (upd ++ [Op.push 2 head]) = assemble upd ++ assemble [Op.push 2 head] from
            List.flatMap_append, List.length_append, upd_len]
          simp [assemble, enc, be_length], show head + 174 + 1 + 21 = head + 196 by omega] at s2
        have s3 := reach3_step (st3_jump E (head + 196) head (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) ::
          ret :: (s0 + r + 1) :: S) (mstore mem (s0 + r) w) rds m2 L.j3 L.jh)
        have s4 := reach3_step (st3_jumpdest E head (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) ::
          ret :: (s0 + r + 1) :: S) (mstore mem (s0 + r) w) rds m2 L.hd)
        obtain ⟨m5, h5⟩ := tst44G_run E B (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S
          (mstore mem (s0 + r) w) m2
        have s5 := reach3_seg E (tst44G B) (tst44G_plain B hB.lt) (head + 1) _ (mstore mem (s0 + r) w) rds m2 _ _ m5 L.t1 h5
        rw [tst44G_len, show head + 1 + 77 = head + 78 by omega] at s5
        obtain ⟨r', w', mem', m', I2, hq2, hz, R⟩ := ih (r + 1) _ _ m5 (by omega) I' (hQ r w mem I hq hF) (head + 78)
          (Or.inl rfl)
        exact ⟨r', w', mem', m', I2, hq2, hz,
          reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5 R))))⟩

/-- From either test of the loop to the return of the filter. -/
theorem loop_run44G (E : Env3) (B head i0 c : Nat) (hh : head < 65536) (hB : BOKc B i0 c) (L : LoopAt44G E B head)
    (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (hn : c ≤ n) (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) :
    ∀ (d r w : Nat) (mem : Nat → Nat) (m : Nat), N - r ≤ n + d → LInv mem0 s0 N n i0 A r w mem →
      ∀ σ, (σ = head + 78 ∨ σ = head + 174) →
        ∃ r' w' mem' m', LInv mem0 s0 N n i0 A r' w' mem' ∧ flg B w' = 0 ∧
          Reach3 E (.run ⟨σ, 0xe9f3 :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S,
              mem, rds⟩, m)
            (.run ⟨ret, (s0 + r') :: w' :: S, mem', rds⟩, m') := by
  intro d r w mem m hd I σ hσ
  obtain ⟨r', w', mem', m', I', _, hz, R⟩ := loop_runQ44G E B head i0 c hh hB L mem0 s0 N n A hn hA hs ret hret S rds
    (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) d r w mem m hd I trivial σ hσ
  exact ⟨r', w', mem', m', I', hz, R⟩

/-- One filter, from its entry to its return: the stream of N bytes at s0 supplies the n draws. -/
theorem filter_run44G (E : Env3) (B head i0 c ent : Nat) (hh : head < 65536) (hB : BOKc B i0 c)
    (L : LoopAt44G E B head) (hent : ent + 1 + 3 = head) (hed : E.toEnv.code ent = 0x5b)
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
  obtain ⟨r, w, mem, m', I, hz, R⟩ := loop_run44G E B head i0 c hh hB L mem0 s0 N n _ hn hA hs ret hret S rds
    N 0 (wordAt mem0 s0) mem0 m4 (by omega) I0 (head + 78) (Or.inl rfl)
  rw [Nat.add_zero] at R
  exact ⟨r, w, mem, m', I, hz, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 R)))⟩


/-! The two filters in the code of the host. -/

theorem loop1_44G (E : Env3) (L0 : CodeAt E.toEnv.code 59690 hL) (jd : ∀ p, p ∈ hostJD → E.toEnv.jd p = true) :
    LoopAt44G E B1 59694 where
  hd := Rec.byteR E 59690 hL L0 4 91 (bL (4, 91) (by decide))
  jh := jd 59694 (by decide)
  t1 := codeAt_of_slice _ 59690 hL L0 5 _ k59695.1
  j1 := Rec.byteR E 59690 hL L0 82 87 (bL (82, 87) (by decide))
  u1 := codeAt_of_slice _ 59690 hL L0 83 _ k59773.1
  j2 := Rec.byteR E 59690 hL L0 178 87 (bL (178, 87) (by decide))
  u2 := codeAt_of_slice _ 59690 hL L0 179 _ k59869.1
  j3 := Rec.byteR E 59690 hL L0 200 86 (bL (200, 86) (by decide))
  xd := Rec.byteR E 59690 hL L0 201 91 (bL (201, 91) (by decide))
  jx := jd 59891 (by decide)
  xs := codeAt_of_slice _ 59690 hL L0 202 _ k59892.1
  xj := Rec.byteR E 59690 hL L0 206 86 (bL (206, 86) (by decide))

theorem loop2_44G (E : Env3) (L0 : CodeAt E.toEnv.code 59690 hL) (jd : ∀ p, p ∈ hostJD → E.toEnv.jd p = true) :
    LoopAt44G E B2 59901 where
  hd := Rec.byteR E 59690 hL L0 211 91 (bL (211, 91) (by decide))
  jh := jd 59901 (by decide)
  t1 := codeAt_of_slice _ 59690 hL L0 212 _ k59902.1
  j1 := Rec.byteR E 59690 hL L0 289 87 (bL (289, 87) (by decide))
  u1 := codeAt_of_slice _ 59690 hL L0 290 _ k59980.1
  j2 := Rec.byteR E 59690 hL L0 385 87 (bL (385, 87) (by decide))
  u2 := codeAt_of_slice _ 59690 hL L0 386 _ k60076.1
  j3 := Rec.byteR E 59690 hL L0 407 86 (bL (407, 86) (by decide))
  xd := Rec.byteR E 59690 hL L0 201 91 (bL (201, 91) (by decide))
  jx := jd 59891 (by decide)
  xs := codeAt_of_slice _ 59690 hL L0 202 _ k59892.1
  xj := Rec.byteR E 59690 hL L0 206 86 (bL (206, 86) (by decide))

end L20b
