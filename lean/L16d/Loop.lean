/- SPDX-License-Identifier: MIT
   L16d: the two filters of the draw record of DFS44G3 (`filterDraws` of Draw44S.sol) as runs of Evm4: L12i's
   `LoopR` / `loop_runQR` / `filter_runQR` with the bounds of ML-DSA-44 (L5f `BOKc`: 24 draws from 217, then 15
   from 241, L5f's `linv_step44`), and `loopR_of` which gives `LoopR` from the bytes of a filter as KS
   `HostG3/Loop.lean` states them (`LoopAtE3`, return block as a parameter). -/
import MLDSA.KS.HostG3.Loop
import L5f.Loop44
import MLDSA.KS.Evm4

set_option autoImplicit false

namespace L16d.Loop
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Rec (flg nxt LInv linv_len lst lst_congr bt_wordAt wordAt_lt H80 LoopAtE3 tstE3 tstE_run3 tstE_plain3
  tstE_len3 upd upd_run upd_plain upd_len back_run back_plain plain_app)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.R44 (BOKc linv_step44)

/-- The runs of a filter loop with bounds B, head `head`, exit `ex` and its two tests at σ1 and σ2. -/
structure LoopR (E : Env3) (B head ex σ1 σ2 : Nat) : Prop where
  t0 : ∀ (w ret c : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    Run E ⟨head, w :: ret :: c :: S, mem, rds⟩ buf
      ⟨σ1, ex :: (if flg B w = 0 then 1 else 0) :: c :: w :: ret :: flg B w :: S, mem, rds⟩ buf
  u1 : ∀ (c w ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    Run E ⟨σ1, ex :: 0 :: c :: w :: ret :: flg B w :: S, mem, rds⟩ buf
      ⟨σ2, ex :: (if flg B (nxt B w (wordAt (mstore mem c w) (wadd 1 c))) = 0 then 1 else 0) :: wadd 1 c ::
        nxt B w (wordAt (mstore mem c w) (wadd 1 c)) :: ret :: flg B (nxt B w (wordAt (mstore mem c w) (wadd 1 c))) ::
        S, mstore mem c w, rds⟩ buf
  u2 : ∀ (c w ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    Run E ⟨σ2, ex :: 0 :: c :: w :: ret :: flg B w :: S, mem, rds⟩ buf
      ⟨head, nxt B w (wordAt (mstore mem c w) (wadd 1 c)) :: ret :: wadd 1 c :: S, mstore mem c w, rds⟩ buf
  ex1 : ∀ σ, (σ = σ1 ∨ σ = σ2) → ∀ (c w ret F : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    E.toEnv.jd ret = true → Run E ⟨σ, ex :: 1 :: c :: w :: ret :: F :: S, mem, rds⟩ buf ⟨ret, c :: w :: S, mem, rds⟩ buf

/-- The memory with every byte below `lo` cleared: the filters only read and write from `lo` on, so their
    invariant (KS `LInv`, which asks for bytes everywhere) is stated on this memory. -/
def clampM (lo : Nat) (M : Nat → Nat) : Nat → Nat := fun a => if a < lo then 0 else M a

theorem clampM_hi (lo : Nat) (M : Nat → Nat) (a : Nat) (h : lo ≤ a) : clampM lo M a = M a := by
  unfold clampM; rw [if_neg (by omega)]

theorem clampM_lt (lo : Nat) (M : Nat → Nat) (hM : ∀ a, lo ≤ a → M a < 256) (a : Nat) : clampM lo M a < 256 := by
  unfold clampM; split
  · decide
  · exact hM a (by omega)

theorem clampM_mstore (lo : Nat) (M : Nat → Nat) (c w : Nat) (h : lo ≤ c) :
    clampM lo (mstore M c w) = mstore (clampM lo M) c w := by
  funext a
  unfold clampM mstore
  by_cases h1 : a < lo
  · rw [if_pos h1, if_neg (by omega)]; show 0 = if a < lo then 0 else M a; rw [if_pos h1]
  · rw [if_neg h1]
    split
    · rfl
    · show _ = if a < lo then 0 else M a
      rw [if_neg h1]

theorem clampM_word (lo : Nat) (M : Nat → Nat) (a : Nat) (h : lo ≤ a) : wordAt (clampM lo M) a = wordAt M a :=
  MLDSA.KS.Rec.wordAt_congr _ _ a (fun j _ => clampM_hi lo M _ (by omega))

/-- From either test of the loop to the return of the filter (KS `loop_runQE`), with the invariant on the
    clamped memory and the memory below the stream unchanged. -/
theorem loop_runQR (E : Env3) (B head ex σ1 σ2 i0 : Nat) (c : Nat) (hB : BOKc B i0 c) (L : LoopR E B head ex σ1 σ2)
    (lo : Nat) (memA : Nat → Nat) (mem0 : Nat → Nat) (s0 N n : Nat) (hlo : lo ≤ s0) (A : List Nat) (hn : c ≤ n)
    (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv mem0 s0 N n i0 A r w mem → Q r w → flg B w ≠ 0 →
      Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))) :
    ∀ (d r w : Nat) (mem : Nat → Nat), N - r ≤ n + d → LInv mem0 s0 N n i0 A r w (clampM lo mem) →
      (∀ a, a < s0 → mem a = memA a) → Q r w →
      ∀ σ, (σ = σ1 ∨ σ = σ2) →
        ∃ r' w' mem', LInv mem0 s0 N n i0 A r' w' (clampM lo mem') ∧ (∀ a, a < s0 → mem' a = memA a) ∧ Q r' w' ∧
          flg B w' = 0 ∧
          Run E ⟨σ, ex :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S, mem, rds⟩ buf
            ⟨ret, (s0 + r') :: w' :: S, mem', rds⟩ buf := by
  intro d
  induction d with
  | zero =>
    intro r w mem hd I hlow hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      exact ⟨r, w, mem, I, hlow, hq, hF, L.ex1 σ hσ (s0 + r) w ret (flg B w) S mem rds buf hret⟩
    · have := (linv_step44 B i0 c hB mem0 s0 N n A r w _ hn hA I hF).2
      omega
  | succ d ih =>
    intro r w mem hd I hlow hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      exact ⟨r, w, mem, I, hlow, hq, hF, L.ex1 σ hσ (s0 + r) w ret (flg B w) S mem rds buf hret⟩
    · obtain ⟨I', hlen⟩ := linv_step44 B i0 c hB mem0 s0 N n A r w _ hn hA I hF
      rw [← clampM_mstore lo mem _ w (by omega), clampM_word lo _ _ (by omega)] at I'
      have hq' := hQ r w _ I hq hF
      rw [← clampM_mstore lo mem _ w (by omega), clampM_word lo _ _ (by omega)] at hq'
      have hlow' : ∀ a, a < s0 → mstore mem (s0 + r) w a = memA a := fun a ha => by
        rw [MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl (by omega))]; exact hlow a ha
      have hc : wadd 1 (s0 + r) = s0 + r + 1 := by
        show (1 + (s0 + r)) % W = _
        rw [Nat.mod_eq_of_lt (by show 1 + (s0 + r) < 2^256; omega)]
        omega
      rw [if_neg hF]
      rcases hσ with rfl | rfl
      · have s1 := L.u1 (s0 + r) w ret S mem rds buf
        rw [hc] at s1
        obtain ⟨r', w', mem', I2, hl2, hq2, hz, R⟩ := ih (r + 1) _ _ (by omega) I' hlow' hq' σ2 (Or.inr rfl)
        rw [show s0 + (r + 1) = s0 + r + 1 by omega] at R
        exact ⟨r', w', mem', I2, hl2, hq2, hz, run_trans s1 R⟩
      · have s1 := L.u2 (s0 + r) w ret S mem rds buf
        rw [hc] at s1
        have s2 := L.t0 (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S (mstore mem (s0 + r) w)
          rds buf
        obtain ⟨r', w', mem', I2, hl2, hq2, hz, R⟩ := ih (r + 1) _ _ (by omega) I' hlow' hq' σ1 (Or.inl rfl)
        rw [show s0 + (r + 1) = s0 + r + 1 by omega] at R
        exact ⟨r', w', mem', I2, hl2, hq2, hz, run_trans s1 (run_trans s2 R)⟩

/-- One filter, from its entry (`JUMPDEST SWAP1 DUP2 MLOAD` before the head) to its return (KS `filter_runQE`),
    for a memory whose bytes from `lo ≤ s0` on are bytes. -/
theorem filter_runQR (E : Env3) (B head ex σ1 σ2 i0 ent : Nat) (c : Nat) (hB : BOKc B i0 c) (L : LoopR E B head ex σ1 σ2)
    (he : ∀ (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
      Run E ⟨ent, s0 :: ret :: S, mem, rds⟩ buf ⟨head, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf)
    (lo : Nat) (mem0 : Nat → Nat) (hm0 : ∀ a, lo ≤ a → mem0 a < 256) (s0 N n : Nat) (hlo : lo ≤ s0) (hn : c ≤ n)
    (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem →
      Q r w → flg B w ≠ 0 → Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))))
    (hq0 : Q 0 (wordAt mem0 s0)) :
    ∃ r w mem, LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w
        (clampM lo mem) ∧ (∀ a, a < s0 → mem a = mem0 a) ∧ Q r w ∧ flg B w = 0 ∧
      Run E ⟨ent, s0 :: ret :: S, mem0, rds⟩ buf ⟨ret, (s0 + r) :: w :: S, mem, rds⟩ buf := by
  have s1 := he s0 ret S mem0 rds buf
  have s2 := L.t0 (wordAt mem0 s0) ret s0 S mem0 rds buf
  have hm0' : ∀ a, clampM lo mem0 a < 256 := clampM_lt lo mem0 hm0
  have ew : wordAt (clampM lo mem0) s0 = wordAt mem0 s0 := clampM_word lo mem0 s0 hlo
  have I0 : LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) 0 (wordAt mem0 s0)
      (clampM lo mem0) :=
    { wlt := by rw [← ew]; exact wordAt_lt _ _ hm0'
      bytes := hm0'
      far := fun _ _ => rfl
      near := fun k _ h2 => by rw [← ew, bt_wordAt _ _ k hm0' h2]; rfl
      low := fun _ _ => rfl
      acc := by
        rw [Nat.sub_zero]
        congr 1
        apply lst_congr
        intro t _ _
        show (if t < 32 then bt t (wordAt mem0 s0) else clampM lo mem0 (s0 + 0 + t)) = mem0 (s0 + t)
        by_cases h : t < 32
        · rw [if_pos h, ← ew, bt_wordAt _ _ t hm0' h, clampM_hi lo mem0 _ (by omega)]
        · rw [if_neg h, Nat.add_zero, clampM_hi lo mem0 _ (by omega)] }
  obtain ⟨r, w, mem, I, hlow, hq, hz, R⟩ := loop_runQR E B head ex σ1 σ2 i0 c hB L lo mem0 (clampM lo mem0) s0 N n hlo _
    hn hA hs ret hret S rds buf Q hQ N 0 (wordAt mem0 s0) mem0 (by omega) I0 (fun _ _ => rfl) hq0 σ1 (Or.inl rfl)
  rw [Nat.add_zero] at R
  exact ⟨r, w, mem, I, hlow, hq, hz, run_trans s1 (run_trans s2 R)⟩

/-- One filter, from its head to its return (KS `filter_runQE`),
    for a memory whose bytes from `lo ≤ s0` on are bytes. -/
theorem filter_headR (E : Env3) (B head ex σ1 σ2 i0 : Nat) (c : Nat) (hB : BOKc B i0 c) (L : LoopR E B head ex σ1 σ2)
    (lo : Nat) (mem0 : Nat → Nat) (hm0 : ∀ a, lo ≤ a → mem0 a < 256) (s0 N n : Nat) (hlo : lo ≤ s0) (hn : c ≤ n)
    (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem →
      Q r w → flg B w ≠ 0 → Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))))
    (hq0 : Q 0 (wordAt mem0 s0)) :
    ∃ r w mem, LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w
        (clampM lo mem) ∧ (∀ a, a < s0 → mem a = mem0 a) ∧ Q r w ∧ flg B w = 0 ∧
      Run E ⟨head, wordAt mem0 s0 :: ret :: s0 :: S, mem0, rds⟩ buf ⟨ret, (s0 + r) :: w :: S, mem, rds⟩ buf := by
  have s2 := L.t0 (wordAt mem0 s0) ret s0 S mem0 rds buf
  have hm0' : ∀ a, clampM lo mem0 a < 256 := clampM_lt lo mem0 hm0
  have ew : wordAt (clampM lo mem0) s0 = wordAt mem0 s0 := clampM_word lo mem0 s0 hlo
  have I0 : LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) 0 (wordAt mem0 s0)
      (clampM lo mem0) :=
    { wlt := by rw [← ew]; exact wordAt_lt _ _ hm0'
      bytes := hm0'
      far := fun _ _ => rfl
      near := fun k _ h2 => by rw [← ew, bt_wordAt _ _ k hm0' h2]; rfl
      low := fun _ _ => rfl
      acc := by
        rw [Nat.sub_zero]
        congr 1
        apply lst_congr
        intro t _ _
        show (if t < 32 then bt t (wordAt mem0 s0) else clampM lo mem0 (s0 + 0 + t)) = mem0 (s0 + t)
        by_cases h : t < 32
        · rw [if_pos h, ← ew, bt_wordAt _ _ t hm0' h, clampM_hi lo mem0 _ (by omega)]
        · rw [if_neg h, Nat.add_zero, clampM_hi lo mem0 _ (by omega)] }
  obtain ⟨r, w, mem, I, hlow, hq, hz, R⟩ := loop_runQR E B head ex σ1 σ2 i0 c hB L lo mem0 (clampM lo mem0) s0 N n hlo _
    hn hA hs ret hret S rds buf Q hQ N 0 (wordAt mem0 s0) mem0 (by omega) I0 (fun _ _ => rfl) hq0 σ1 (Or.inl rfl)
  rw [Nat.add_zero] at R
  exact ⟨r, w, mem, I, hlow, hq, hz, run_trans s2 R⟩

theorem filter_runR (E : Env3) (B head ex σ1 σ2 i0 ent : Nat) (c : Nat) (hB : BOKc B i0 c) (L : LoopR E B head ex σ1 σ2)
    (he : ∀ (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
      Run E ⟨ent, s0 :: ret :: S, mem, rds⟩ buf ⟨head, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf)
    (lo : Nat) (mem0 : Nat → Nat) (hm0 : ∀ a, lo ≤ a → mem0 a < 256) (s0 N n : Nat) (hlo : lo ≤ s0) (hn : c ≤ n)
    (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) :
    ∃ r w mem, LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w
        (clampM lo mem) ∧ (∀ a, a < s0 → mem a = mem0 a) ∧ flg B w = 0 ∧
      Run E ⟨ent, s0 :: ret :: S, mem0, rds⟩ buf ⟨ret, (s0 + r) :: w :: S, mem, rds⟩ buf := by
  obtain ⟨r, w, mem, I, hlow, _, hz, R⟩ := filter_runQR E B head ex σ1 σ2 i0 ent c hB L he lo mem0 hm0 s0 N n hlo hn hs
    hA ret hret S rds buf (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) trivial
  exact ⟨r, w, mem, I, hlow, hz, R⟩


/-- A run of a straight-line segment given by its bytes. -/
theorem run_code (E : Env3) (pc : Nat) (P : List Op) (hP : ∀ op ∈ P, Plain3 op)
    (hc : CodeAt E.toEnv.code pc ((assemble P).map UInt8.toNat)) (st : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (st' : List Nat) (mem' : Nat → Nat)
    (h : ∀ m, ∃ m', run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Run E ⟨pc, st, mem, rds⟩ buf ⟨pc + (assemble P).length, st', mem', rds⟩ buf := by
  intro m
  obtain ⟨m', hr⟩ := h m
  have := seg4_run E P hP pc st mem rds m st' mem' m' buf hc hr
  exact ⟨m', P.length, this⟩

theorem updB_len (head : Nat) : (assemble (upd ++ [Op.push 2 head])).length = 21 := by
  rw [show assemble (upd ++ [Op.push 2 head]) = assemble upd ++ assemble [Op.push 2 head] from
    List.flatMap_append, List.length_append, upd_len]
  simp [assemble, enc, be_length]

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow flg nxt

/-- `LoopR` from the bytes of a filter. -/
theorem loopR_of (E : Env3) (B head ex : Nat) (hB : B < 2^256) (hex : ex < 65536) (hh : head < 65536)
    (L : LoopAtE3 E B head ex) : LoopR E B head ex (head + 78) (head + 174) where
  t0 w ret c S mem rds buf := by
    have s := run_jumpdest E head (head + 1) rfl (w :: ret :: c :: S) mem rds buf L.hd
    have s2 := run_code E (head + 1) (tstE3 B ex) (tstE_plain3 B ex hB hex) L.t1 _ mem rds buf _ mem
      (fun m => tstE_run3 E B ex w ret c S mem m)
    rw [tstE_len3, show head + 1 + 77 = head + 78 by omega] at s2
    exact run_trans s s2
  u1 c w ret S mem rds buf := by
    have s := run_jumpi_no E (head + 78) (head + 78 + 1) rfl ex 0 (c :: w :: ret :: flg B w :: S) mem rds buf L.j1 rfl
    have s2 := run_code E (head + 78 + 1) (upd ++ tstE3 B ex) (plain_app _ _ upd_plain (tstE_plain3 B ex hB hex)) L.u1
      (c :: w :: ret :: flg B w :: S) mem rds buf _ _ (fun m => by
        obtain ⟨m1, h1⟩ := upd_run E B c w ret S mem m
        obtain ⟨m2, h2⟩ := tstE_run3 E B ex (nxt B w (wordAt (mstore mem c w) (wadd 1 c))) ret (wadd 1 c) S
          (mstore mem c w) m1
        exact ⟨m2, by rw [run1_append, h1, h2]⟩)
    rw [show (assemble (upd ++ tstE3 B ex)).length = 95 by
      rw [show assemble (upd ++ tstE3 B ex) = assemble upd ++ assemble (tstE3 B ex) from List.flatMap_append,
        List.length_append, upd_len, tstE_len3], show head + 78 + 1 + 95 = head + 174 by omega] at s2
    exact run_trans s s2
  u2 c w ret S mem rds buf := by
    have s := run_jumpi_no E (head + 174) (head + 174 + 1) rfl ex 0 (c :: w :: ret :: flg B w :: S) mem rds buf L.j2 rfl
    have hr : ∀ m, ∃ m', run1 E (upd ++ [.push 2 head]) (.running ⟨c :: w :: ret :: flg B w :: S, mem⟩, m) =
        (.running ⟨head :: nxt B w (wordAt (mstore mem c w) (wadd 1 c)) :: ret :: wadd 1 c :: S, mstore mem c w⟩, m') := by
      intro m
      obtain ⟨m1, h1⟩ := upd_run E B c w ret S mem m
      obtain ⟨m2, h2⟩ := back_run E head (nxt B w (wordAt (mstore mem c w) (wadd 1 c)) :: ret :: wadd 1 c :: S)
          (mstore mem c w) m1
      exact ⟨m2, by rw [run1_append, h1, h2]⟩
    have hp : ∀ op ∈ upd ++ [Op.push 2 head], Plain3 op := plain_app upd [Op.push 2 head] upd_plain (back_plain head hh)
    have s2 := run_code E (head + 174 + 1) (upd ++ [Op.push 2 head]) hp L.u2
      _ mem rds buf _ _ hr
    have e : head + 174 + 1 + (assemble (upd ++ [Op.push 2 head])).length = head + 196 := by rw [updB_len]
    rw [e] at s2
    exact run_trans s (run_trans s2 (run_jump E (head + 196) head _ _ rds buf L.j3 L.jh))
  ex1 σ hσ c w ret F S mem rds buf hret := by
    have hσc : E.toEnv.code σ = 0x57 := by
      rcases hσ with rfl | rfl
      · exact L.j1
      · exact L.j2
    have s := run_jumpi_yes E σ ex 1 (c :: w :: ret :: F :: S) mem rds buf hσc (by decide) L.jx
    replace s := run_trans s (run_jumpdest E ex (ex + 1) rfl (c :: w :: ret :: F :: S) mem rds buf L.xd)
    have s2 := run_code E (ex + 1) MLDSA.KS.Host.st62937 (seg3OK_sound _ MLDSA.KS.Host.kt62937.2.1) L.xs
      (c :: w :: ret :: F :: S) mem rds buf _ mem (fun m => MLDSA.KS.Host.rt62937 E c w ret F S mem m)
    rw [MLDSA.KS.Host.kt62937.2.2] at s2
    exact run_trans s (run_trans s2 (run_jump E (ex + 1 + 4) ret _ mem rds buf L.xj hret))

end

end L16d.Loop
