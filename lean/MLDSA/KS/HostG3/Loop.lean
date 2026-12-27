/- SPDX-License-Identifier: MIT
   The two filters of the draw record (`filterDraws`) at any place of the code: `Rec/Loop.lean` with the
   address of the return block of the filters as a parameter `ex` (23283 in DFQ65X2, 62936 in DFQ65G3).
   The proofs are those of `Rec/Loop.lean` and `Rec/Stage.lean` (`filter_runQ`, `filter_run`). -/
import MLDSA.KS.Rec.Stage
import MLDSA.KS.HostG3.Code

namespace MLDSA.KS.Rec
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Hint (lb)
open MLDSA.KS.Host (st62937 kt62937 rt62937)

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

def tstE3 (B ex : Nat) : List Op :=
  [.dup 1, .push 32 B, .sub, .dup 2, .and, .push 32 H80, .and, .swap 3, .dup 4, .other 21, .push 2 ex]


theorem tstE_run3 (E : Env3) (B ex w ret c : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E (tstE3 B ex) (.running ⟨w :: ret :: c :: S, mem⟩, m) =
      (.running ⟨ex :: (if flg B w = 0 then 1 else 0) :: c :: w :: ret :: flg B w :: S, mem⟩, m') := ⟨_, rfl⟩

end

theorem tstE_plain3 (B ex : Nat) (hB : B < 2^256) (hex : ex < 65536) : ∀ op ∈ tstE3 B ex, Plain3 op := by
  have e : tstE3 B ex = [.dup 1] ++ ([.push 32 B] ++
      ([.sub, .dup 2, .and, .push 32 H80, .and, .swap 3, .dup 4, .other 21] ++ [.push 2 ex])) := rfl
  rw [e]
  exact plain_app _ _ (seg3OK_sound _ (by decide))
    (plain_app _ _ (plain_push 32 B (by decide) (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact hB))
      (plain_app _ _ (seg3OK_sound _ (by decide)) (back_plain ex hex)))

theorem tstE_len3 (B ex : Nat) : (assemble (tstE3 B ex)).length = 77 := by
  simp [assemble, tstE3, enc, be_length]

structure LoopAtE3 (E : Env3) (B head ex : Nat) : Prop where
  hd : E.toEnv.code head = 0x5b
  jh : E.toEnv.jd head = true
  t1 : CodeAt E.toEnv.code (head + 1) ((assemble (tstE3 B ex)).map UInt8.toNat)
  j1 : E.toEnv.code (head + 78) = 0x57
  u1 : CodeAt E.toEnv.code (head + 78 + 1) ((assemble (upd ++ tstE3 B ex)).map UInt8.toNat)
  j2 : E.toEnv.code (head + 174) = 0x57
  u2 : CodeAt E.toEnv.code (head + 174 + 1) ((assemble (upd ++ [.push 2 head])).map UInt8.toNat)
  j3 : E.toEnv.code (head + 196) = 0x56
  xd : E.toEnv.code ex = 0x5b
  jx : E.toEnv.jd ex = true
  xs : CodeAt E.toEnv.code (ex + 1) ((assemble st62937).map UInt8.toNat)
  xj : E.toEnv.code (ex + 1 + 4) = 0x56

/-- The return of a filter. -/
theorem exit_runE3 (E : Env3) (B head ex : Nat) (L : LoopAtE3 E B head ex) (σ : Nat) (hσ : E.toEnv.code σ = 0x57)
    (c w ret F : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    ∃ m', Reach3 E (.run ⟨σ, ex :: 1 :: c :: w :: ret :: F :: S, mem, rds⟩, m)
      (.run ⟨ret, c :: w :: S, mem, rds⟩, m') := by
  have s1 := reach3_step (st3_jumpi_yes E σ ex 1 (c :: w :: ret :: F :: S) mem rds m hσ (by decide) L.jx)
  have s2 := reach3_step (st3_jumpdest E ex (c :: w :: ret :: F :: S) mem rds m L.xd)
  obtain ⟨m3, h3⟩ := rt62937 E c w ret F S mem m
  have s3 := reach3_seg E st62937 (seg3OK_sound _ kt62937.2.1) (ex + 1) _ mem rds m _ _ m3 L.xs h3
  rw [kt62937.2.2] at s3
  have s4 := reach3_step (st3_jump E (ex + 1 + 4) ret (c :: w :: S) mem rds m3 L.xj hret)
  exact ⟨m3, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))⟩

/-- From either test of the loop to the return of the filter. `Q` is any property of the number of
    removals and of the window that a removal keeps. -/
theorem loop_runQE3 (E : Env3) (B head ex i0 : Nat) (hex : ex < 65536) (hh : head < 65536) (hB : BOK B i0) (L : LoopAtE3 E B head ex)
    (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (hn : 24 ≤ n) (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv mem0 s0 N n i0 A r w mem → Q r w → flg B w ≠ 0 →
      Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))) :
    ∀ (d r w : Nat) (mem : Nat → Nat) (m : Nat), N - r ≤ n + d → LInv mem0 s0 N n i0 A r w mem → Q r w →
      ∀ σ, (σ = head + 78 ∨ σ = head + 174) →
        ∃ r' w' mem' m', LInv mem0 s0 N n i0 A r' w' mem' ∧ Q r' w' ∧ flg B w' = 0 ∧
          Reach3 E (.run ⟨σ, ex :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S,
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
      obtain ⟨m', R⟩ := exit_runE3 E B head ex L σ (hσc σ hσ) (s0 + r) w ret (flg B w) hret S mem rds m
      exact ⟨r, w, mem, m', I, hq, hF, R⟩
    · have := (linv_step B i0 hB mem0 s0 N n A r w mem hn hA I hF).2
      omega
  | succ d ih =>
    intro r w mem m hd I hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      obtain ⟨m', R⟩ := exit_runE3 E B head ex L σ (hσc σ hσ) (s0 + r) w ret (flg B w) hret S mem rds m
      exact ⟨r, w, mem, m', I, hq, hF, R⟩
    · obtain ⟨I', hlen⟩ := linv_step B i0 hB mem0 s0 N n A r w mem hn hA I hF
      have hc : wadd 1 (s0 + r) = s0 + r + 1 := by
        show (1 + (s0 + r)) % W = _
        rw [Nat.mod_eq_of_lt (by show 1 + (s0 + r) < 2^256; omega)]
        omega
      rw [if_neg hF]
      obtain ⟨m1, h1⟩ := upd_run E B (s0 + r) w ret S mem m
      rw [hc] at h1
      rcases hσ with rfl | rfl
      · have s1 := reach3_step (st3_jumpi_no E (head + 78) ex ((s0 + r) :: w :: ret :: flg B w :: S) mem rds m L.j1)
        obtain ⟨m2, h2⟩ := tstE_run3 E B ex (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S
          (mstore mem (s0 + r) w) m1
        have s2 := reach3_seg E (upd ++ tstE3 B ex) (plain_app _ _ upd_plain (tstE_plain3 B ex hB.lt hex)) (head + 78 + 1) _ mem
          rds m _ _ m2 L.u1 (by rw [run1_append, h1, h2])
        rw [show (assemble (upd ++ tstE3 B ex)).length = 95 by
          rw [show assemble (upd ++ tstE3 B ex) = assemble upd ++ assemble (tstE3 B ex) from List.flatMap_append,
            List.length_append, upd_len, tstE_len3], show head + 78 + 1 + 95 = head + 174 by omega] at s2
        obtain ⟨r', w', mem', m', I2, hq2, hz, R⟩ := ih (r + 1) _ _ m2 (by omega) I' (hQ r w mem I hq hF) (head + 174)
          (Or.inr rfl)
        exact ⟨r', w', mem', m', I2, hq2, hz, reach3_trans s1 (reach3_trans s2 R)⟩
      · have s1 := reach3_step (st3_jumpi_no E (head + 174) ex ((s0 + r) :: w :: ret :: flg B w :: S) mem rds m L.j2)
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
        obtain ⟨m5, h5⟩ := tstE_run3 E B ex (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S
          (mstore mem (s0 + r) w) m2
        have s5 := reach3_seg E (tstE3 B ex) (tstE_plain3 B ex hB.lt hex) (head + 1) _ (mstore mem (s0 + r) w) rds m2 _ _ m5 L.t1 h5
        rw [tstE_len3, show head + 1 + 77 = head + 78 by omega] at s5
        obtain ⟨r', w', mem', m', I2, hq2, hz, R⟩ := ih (r + 1) _ _ m5 (by omega) I' (hQ r w mem I hq hF) (head + 78)
          (Or.inl rfl)
        exact ⟨r', w', mem', m', I2, hq2, hz,
          reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5 R))))⟩

/-- From either test of the loop to the return of the filter. -/
theorem loop_runE3 (E : Env3) (B head ex i0 : Nat) (hex : ex < 65536) (hh : head < 65536) (hB : BOK B i0) (L : LoopAtE3 E B head ex)
    (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (hn : 24 ≤ n) (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) :
    ∀ (d r w : Nat) (mem : Nat → Nat) (m : Nat), N - r ≤ n + d → LInv mem0 s0 N n i0 A r w mem →
      ∀ σ, (σ = head + 78 ∨ σ = head + 174) →
        ∃ r' w' mem' m', LInv mem0 s0 N n i0 A r' w' mem' ∧ flg B w' = 0 ∧
          Reach3 E (.run ⟨σ, ex :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S,
              mem, rds⟩, m)
            (.run ⟨ret, (s0 + r') :: w' :: S, mem', rds⟩, m') := by
  intro d r w mem m hd I σ hσ
  obtain ⟨r', w', mem', m', I', _, hz, R⟩ := loop_runQE3 E B head ex i0 hex hh hB L mem0 s0 N n A hn hA hs ret hret S rds
    (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) d r w mem m hd I trivial σ hσ
  exact ⟨r', w', mem', m', I', hz, R⟩

theorem filter_runQE3 (E : Env3) (B head ex i0 ent : Nat) (hex : ex < 65536) (hh : head < 65536) (hB : BOK B i0) (L : LoopAtE3 E B head ex)
    (hent : ent + 1 + 3 = head) (hed : E.toEnv.code ent = 0x5b)
    (hes : CodeAt E.toEnv.code (ent + 1) ((assemble [Op.swap 1, .dup 2, .mload]).map UInt8.toNat))
    (mem0 : Nat → Nat) (hm0 : ∀ a, mem0 a < 256) (s0 N n : Nat) (hn : 24 ≤ n) (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds m : Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem → Q r w →
      flg B w ≠ 0 → Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))))
    (hq0 : Q 0 (wordAt mem0 s0)) :
    ∃ r w mem m', LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem ∧ Q r w ∧
      flg B w = 0 ∧
      Reach3 E (.run ⟨ent, s0 :: ret :: S, mem0, rds⟩, m) (.run ⟨ret, (s0 + r) :: w :: S, mem, rds⟩, m') := by
  have s1 := reach3_step (st3_jumpdest E ent (s0 :: ret :: S) mem0 rds m hed)
  obtain ⟨m2, h2⟩ := Rec.ent_run E s0 ret S mem0 m
  have s2 := reach3_seg E [Op.swap 1, .dup 2, .mload] (seg3OK_sound _ (by decide)) (ent + 1) _ mem0 rds m _ _ m2 hes h2
  rw [show (assemble [Op.swap 1, .dup 2, .mload]).length = 3 from rfl, hent] at s2
  have s3 := reach3_step (st3_jumpdest E head (wordAt mem0 s0 :: ret :: s0 :: S) mem0 rds m2 L.hd)
  obtain ⟨m4, h4⟩ := tstE_run3 E B ex (wordAt mem0 s0) ret s0 S mem0 m2
  have s4 := reach3_seg E (tstE3 B ex) (tstE_plain3 B ex hB.lt hex) (head + 1) _ mem0 rds m2 _ _ m4 L.t1 h4
  rw [tstE_len3, show head + 1 + 77 = head + 78 by omega] at s4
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
  obtain ⟨r, w, mem, m', I, hq, hz, R⟩ := loop_runQE3 E B head ex i0 hex hh hB L mem0 s0 N n _ hn hA hs ret hret S rds Q hQ
    N 0 (wordAt mem0 s0) mem0 m4 (by omega) I0 hq0 (head + 78) (Or.inl rfl)
  exact ⟨r, w, mem, m', I, hq, hz, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 R)))⟩

/-- One filter, from its entry to its return: the stream of N bytes at s0 supplies the n draws. -/
theorem filter_runE3 (E : Env3) (B head ex i0 ent : Nat) (hex : ex < 65536) (hh : head < 65536) (hB : BOK B i0) (L : LoopAtE3 E B head ex)
    (hent : ent + 1 + 3 = head) (hed : E.toEnv.code ent = 0x5b)
    (hes : CodeAt E.toEnv.code (ent + 1) ((assemble [Op.swap 1, .dup 2, .mload]).map UInt8.toNat))
    (mem0 : Nat → Nat) (hm0 : ∀ a, mem0 a < 256) (s0 N n : Nat) (hn : 24 ≤ n) (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds m : Nat) :
    ∃ r w mem m', LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem ∧ flg B w = 0 ∧
      Reach3 E (.run ⟨ent, s0 :: ret :: S, mem0, rds⟩, m) (.run ⟨ret, (s0 + r) :: w :: S, mem, rds⟩, m') := by
  obtain ⟨r, w, mem, m', I, _, hz, R⟩ := filter_runQE3 E B head ex i0 ent hex hh hB L hent hed hes mem0 hm0 s0 N n hn hs hA ret
    hret S rds m (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) trivial
  exact ⟨r, w, mem, m', I, hz, R⟩

end MLDSA.KS.Rec
