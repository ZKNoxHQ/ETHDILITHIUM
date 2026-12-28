/- SPDX-License-Identifier: MIT
   The two filters of the draw record of DFQ44X2 (`filterDraws` of `_prepareChallenge44`), on their
   bytes: MLDSA/KS/Rec/Loop.lean with two changes.

   - The bounds `BOKc B i0 c`: c draws from the index i0 (c ≤ 24), then bytes that pass every
     candidate. The first filter of ML-DSA-44 has 24 draws from 217, the second 15 draws from 241
     (`BOK` of DFQ65X2 is the case c = 24).
   - The return block of both filters is at 23000 (0x59d8), not 23283.

   linv_step44: one removal keeps `Rec.LInv`; loop_run44 / loop_runQ44: from either test of the loop
   to the return of the filter. -/
import MLDSA.KS.Rec.Loop
import L5f.Rec44Code

set_option autoImplicit false

namespace MLDSA.KS.R44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Rec (flg nxt bt_lt nxt_bytes nxt_lt bt_wordAt wordAt_lt LInv linv_len pend
  dl accepted_del lst upd upd_run back_run plain_app plain_push upd_plain back_plain upd_len H80 lst_congr)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Hint (lb)

/-- Bounds of a filter: c draws from the index i0, then bytes that pass every candidate. -/
structure BOKc (B i0 c : Nat) : Prop where
  lt : B < 2^256
  hi : ∀ n, n < 32 → 128 ≤ lb B n
  lo : ∀ k, k < c → bt k B = i0 + k
  top : ∀ k, c ≤ k → k < 32 → bt k B = 255
  c24 : c ≤ 24

/-- One removal keeps the invariant. -/
theorem linv_step44 (B i0 c : Nat) (hB : BOKc B i0 c) (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (r w : Nat)
    (mem : Nat → Nat) (hn : c ≤ n) (hA : A.length = n) (I : LInv mem0 s0 N n i0 A r w mem) (hF : flg B w ≠ 0) :
    LInv mem0 s0 N n i0 A (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) (mstore mem (s0 + r) w) ∧
      n + 1 ≤ N - r := by
  have hbytes := Rec.mstore_lt mem (s0 + r) w I.bytes
  obtain ⟨k, hk, hgt, hby⟩ := nxt_bytes B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) I.wlt hB.hi hF
  have hkc : k < c := by
    apply Classical.byContradiction
    intro hc
    have := hB.top k (by omega) hk
    have := bt_lt k w
    omega
  have hk24 : k < 24 := by have := hB.c24; omega
  have hlo := hB.lo k hkc
  have hlen := linv_len mem0 s0 N n i0 A r w mem hA I
  -- the bytes of the word read after the store
  have hv : ∀ j, j < 32 → bt j (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) =
      if j < 31 then bt (j + 1) w else mem0 (s0 + r + 32) := by
    intro j hj
    rw [bt_wordAt _ _ j hbytes hj]
    by_cases h : j < 31
    · rw [if_pos h, show s0 + r + 1 + j = s0 + r + (j + 1) by omega, Rec.mstore_in _ _ _ _ (by omega)]
    · rw [if_neg h, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), I.far _ (by omega)]
      congr 1; omega
  have hP : pend mem0 s0 (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) =
      dl (0 + k) (pend mem0 s0 r w) := by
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
  have hacc : accepted n i0 (lst (pend mem0 s0 (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))) 0
      (N - (r + 1))) = A := by
    rw [hP, show N - (r + 1) = N - r - 1 by omega,
      accepted_del (pend mem0 s0 r w) k (N - r - 1) n i0 0
        (by show i0 + k < (if 0 + k < 32 then bt (0 + k) w else _)
            rw [if_pos (by omega), Nat.zero_add]; omega) (by omega),
      show N - r - 1 + 1 = N - r by omega]
    exact I.acc
  have I' : LInv mem0 s0 N n i0 A (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))
      (mstore mem (s0 + r) w) :=
    { wlt := nxt_lt B w _ I.wlt (wordAt_lt _ _ hbytes)
      bytes := hbytes
      far := fun a ha => by rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega))]; exact I.far a (by omega)
      near := fun j h1 h2 => by
        rw [hby j h2, if_neg (by omega), bt_wordAt _ _ j hbytes h2]
        rfl
      low := fun a ha => by rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega))]; exact I.low a ha
      acc := hacc }
  refine ⟨I', ?_⟩
  have := linv_len mem0 s0 N n i0 A (r + 1) _ _ hA I'
  omega

/-- The test of a filter: flags of the window, and the address of the return block (23000). -/
def tst44 (B : Nat) : List Op :=
  [.dup 1, .push 32 B, .sub, .dup 2, .and, .push 32 H80, .and, .swap 3, .dup 4, .other 21, .push 2 0x59d8]

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

theorem tst44_run (E : Env3) (B w ret c : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E (tst44 B) (.running ⟨w :: ret :: c :: S, mem⟩, m) =
      (.running ⟨0x59d8 :: (if flg B w = 0 then 1 else 0) :: c :: w :: ret :: flg B w :: S, mem⟩, m') := ⟨_, rfl⟩

end

theorem tst44_plain (B : Nat) (hB : B < 2^256) : ∀ op ∈ tst44 B, Plain3 op := by
  have e : tst44 B = [.dup 1] ++ ([.push 32 B] ++
      [.sub, .dup 2, .and, .push 32 H80, .and, .swap 3, .dup 4, .other 21, .push 2 0x59d8]) := rfl
  rw [e]
  exact plain_app _ _ (seg3OK_sound _ (by decide))
    (plain_app _ _ (plain_push 32 B (by decide) (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact hB))
      (seg3OK_sound _ (by decide)))

theorem tst44_len (B : Nat) : (assemble (tst44 B)).length = 77 := by
  simp [assemble, tst44, enc, be_length]

/-- The code of a filter whose loop starts at `head`, and of the return block shared by both. -/
structure LoopAt44 (E : Env3) (B head : Nat) : Prop where
  hd : E.toEnv.code head = 0x5b
  jh : E.toEnv.jd head = true
  t1 : CodeAt E.toEnv.code (head + 1) ((assemble (tst44 B)).map UInt8.toNat)
  j1 : E.toEnv.code (head + 78) = 0x57
  u1 : CodeAt E.toEnv.code (head + 78 + 1) ((assemble (upd ++ tst44 B)).map UInt8.toNat)
  j2 : E.toEnv.code (head + 174) = 0x57
  u2 : CodeAt E.toEnv.code (head + 174 + 1) ((assemble (upd ++ [.push 2 head])).map UInt8.toNat)
  j3 : E.toEnv.code (head + 196) = 0x56
  xd : E.toEnv.code 23000 = 0x5b
  jx : E.toEnv.jd 23000 = true
  xs : CodeAt E.toEnv.code (23000 + 1) ((assemble s23001).map UInt8.toNat)
  xj : E.toEnv.code (23000 + 1 + 4) = 0x56

/-- The return of a filter: cursor and window on the stack. -/
theorem exit_run44 (E : Env3) (B head : Nat) (L : LoopAt44 E B head) (σ : Nat) (hσ : E.toEnv.code σ = 0x57)
    (c w ret F : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    ∃ m', Reach3 E (.run ⟨σ, 0x59d8 :: 1 :: c :: w :: ret :: F :: S, mem, rds⟩, m)
      (.run ⟨ret, c :: w :: S, mem, rds⟩, m') := by
  have s1 := reach3_step (st3_jumpi_yes E σ 0x59d8 1 (c :: w :: ret :: F :: S) mem rds m hσ (by decide) L.jx)
  have s2 := reach3_step (st3_jumpdest E 23000 (c :: w :: ret :: F :: S) mem rds m L.xd)
  obtain ⟨m3, h3⟩ := r23001 E c w ret F S mem m
  have s3 := reach3_seg E s23001 (seg3OK_sound _ k23001.2.1) (23000 + 1) _ mem rds m _ _ m3 L.xs h3
  rw [k23001.2.2] at s3
  have s4 := reach3_step (st3_jump E (23000 + 1 + 4) ret (c :: w :: S) mem rds m3 L.xj hret)
  exact ⟨m3, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))⟩

/-- From either test of the loop to the return of the filter. `Q` is any property of the number of
    removals and of the window that a removal keeps. -/
theorem loop_runQ44 (E : Env3) (B head i0 c : Nat) (hh : head < 65536) (hB : BOKc B i0 c) (L : LoopAt44 E B head)
    (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (hn : c ≤ n) (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv mem0 s0 N n i0 A r w mem → Q r w → flg B w ≠ 0 →
      Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))) :
    ∀ (d r w : Nat) (mem : Nat → Nat) (m : Nat), N - r ≤ n + d → LInv mem0 s0 N n i0 A r w mem → Q r w →
      ∀ σ, (σ = head + 78 ∨ σ = head + 174) →
        ∃ r' w' mem' m', LInv mem0 s0 N n i0 A r' w' mem' ∧ Q r' w' ∧ flg B w' = 0 ∧
          Reach3 E (.run ⟨σ, 0x59d8 :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S,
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
      obtain ⟨m', R⟩ := exit_run44 E B head L σ (hσc σ hσ) (s0 + r) w ret (flg B w) hret S mem rds m
      exact ⟨r, w, mem, m', I, hq, hF, R⟩
    · have := (linv_step44 B i0 c hB mem0 s0 N n A r w mem hn hA I hF).2
      omega
  | succ d ih =>
    intro r w mem m hd I hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      obtain ⟨m', R⟩ := exit_run44 E B head L σ (hσc σ hσ) (s0 + r) w ret (flg B w) hret S mem rds m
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
      · have s1 := reach3_step (st3_jumpi_no E (head + 78) 0x59d8 ((s0 + r) :: w :: ret :: flg B w :: S) mem rds m L.j1)
        obtain ⟨m2, h2⟩ := tst44_run E B (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S
          (mstore mem (s0 + r) w) m1
        have s2 := reach3_seg E (upd ++ tst44 B) (plain_app _ _ upd_plain (tst44_plain B hB.lt)) (head + 78 + 1) _ mem
          rds m _ _ m2 L.u1 (by rw [run1_append, h1, h2])
        rw [show (assemble (upd ++ tst44 B)).length = 95 by
          rw [show assemble (upd ++ tst44 B) = assemble upd ++ assemble (tst44 B) from List.flatMap_append,
            List.length_append, upd_len, tst44_len], show head + 78 + 1 + 95 = head + 174 by omega] at s2
        obtain ⟨r', w', mem', m', I2, hq2, hz, R⟩ := ih (r + 1) _ _ m2 (by omega) I' (hQ r w mem I hq hF) (head + 174)
          (Or.inr rfl)
        exact ⟨r', w', mem', m', I2, hq2, hz, reach3_trans s1 (reach3_trans s2 R)⟩
      · have s1 := reach3_step (st3_jumpi_no E (head + 174) 0x59d8 ((s0 + r) :: w :: ret :: flg B w :: S) mem rds m L.j2)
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
        obtain ⟨m5, h5⟩ := tst44_run E B (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S
          (mstore mem (s0 + r) w) m2
        have s5 := reach3_seg E (tst44 B) (tst44_plain B hB.lt) (head + 1) _ (mstore mem (s0 + r) w) rds m2 _ _ m5 L.t1 h5
        rw [tst44_len, show head + 1 + 77 = head + 78 by omega] at s5
        obtain ⟨r', w', mem', m', I2, hq2, hz, R⟩ := ih (r + 1) _ _ m5 (by omega) I' (hQ r w mem I hq hF) (head + 78)
          (Or.inl rfl)
        exact ⟨r', w', mem', m', I2, hq2, hz,
          reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5 R))))⟩

/-- From either test of the loop to the return of the filter. -/
theorem loop_run44 (E : Env3) (B head i0 c : Nat) (hh : head < 65536) (hB : BOKc B i0 c) (L : LoopAt44 E B head)
    (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (hn : c ≤ n) (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) :
    ∀ (d r w : Nat) (mem : Nat → Nat) (m : Nat), N - r ≤ n + d → LInv mem0 s0 N n i0 A r w mem →
      ∀ σ, (σ = head + 78 ∨ σ = head + 174) →
        ∃ r' w' mem' m', LInv mem0 s0 N n i0 A r' w' mem' ∧ flg B w' = 0 ∧
          Reach3 E (.run ⟨σ, 0x59d8 :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S,
              mem, rds⟩, m)
            (.run ⟨ret, (s0 + r') :: w' :: S, mem', rds⟩, m') := by
  intro d r w mem m hd I σ hσ
  obtain ⟨r', w', mem', m', I', _, hz, R⟩ := loop_runQ44 E B head i0 c hh hB L mem0 s0 N n A hn hA hs ret hret S rds
    (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) d r w mem m hd I trivial σ hσ
  exact ⟨r', w', mem', m', I', hz, R⟩

end MLDSA.KS.R44
