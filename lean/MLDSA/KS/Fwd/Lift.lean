/- SPDX-License-Identifier: MIT
   The challenge lift of the forward kernel (fast/forward.hex, offset
   10965): it adds 7q to the lanes of words 0..7, 2048q to those of words
   8..23 and the phase correction DELTA to words 32 and 33, then jumps to
   the NTT body. fwd_lift_ret: entered there with the 64 words of a
   polynomial with canonical coefficients, the kernel returns a block that
   satisfies BlockOK. -/
import MLDSA.KS.Fwd.Kernel

namespace MLDSA.KS.Fwd
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Term MLDSA.KS.Q

def C7 : Nat := 0x37f200700000000037f200700000000037f200700000000037f2007
def C2048 : Nat := 0x3ff00080000000003ff00080000000003ff00080000000003ff000800

def updOps (w a : Nat) : List Op := [.push w a, .mload, .dup 2, .add, .push w a, .mstore]
def lastOps (w a : Nat) : List Op := [.push w a, .mload, .add, .push w a, .mstore]

def A1 : List Nat := [0x20, 0x40, 0x60, 0x80, 0xa0, 0xc0, 0xe0]
def A2 : List Nat := [0x120, 0x140, 0x160, 0x180, 0x1a0, 0x1c0, 0x1e0, 0x200, 0x220, 0x240, 0x260, 0x280,
  0x2a0, 0x2c0, 0x2e0]

def liftOps : List Op :=
  [.push 28 C7] ++ (A1.flatMap (updOps 1) ++ (lastOps 2 0x100 ++
  ([.push 29 C2048] ++ (A2.flatMap (updOps 2) ++ (lastOps 2 0x300 ++
  ([.push 32 DELTA] ++ (updOps 2 0x420 ++ lastOps 2 0x440)))))))

set_option maxRecDepth 100000 in
theorem lift_code : eqNL ((assemble liftOps).map UInt8.toNat) liftB = true ∧ segOK liftOps = true ∧
    liftB.length = 335 := by decide +kernel

/-- Add K to the word at a. -/
def addAt (m : Nat → Nat) (K a : Nat) : Nat → Nat := mstore m a (wadd K (wordAt m a))

def addMany (K : Nat) : (Nat → Nat) → List Nat → (Nat → Nat)
  | m, [] => m
  | m, a :: as => addMany K (addAt m K a) as

theorem wadd_comm' (a b : Nat) : wadd a b = wadd b a := by unfold wadd; rw [Nat.add_comm]

theorem upd_run (cd : Nat → UInt8) (w a K : Nat) (S : List Nat) (m : Nat → Nat) :
    run cd (updOps w a) (.running ⟨K :: S, m⟩) = .running ⟨K :: S, addAt m K a⟩ := rfl

theorem last_run (cd : Nat → UInt8) (w a K : Nat) (S : List Nat) (m : Nat → Nat) :
    run cd (lastOps w a) (.running ⟨K :: S, m⟩) = .running ⟨S, addAt m K a⟩ := by
  have e : run cd (lastOps w a) (.running ⟨K :: S, m⟩) = .running ⟨S, mstore m a (wadd (wordAt m a) K)⟩ := rfl
  rw [e, wadd_comm']; rfl

theorem upds_run (cd : Nat → UInt8) (w K : Nat) : ∀ (L : List Nat) (S : List Nat) (m : Nat → Nat),
    run cd (L.flatMap (updOps w)) (.running ⟨K :: S, m⟩) = .running ⟨K :: S, addMany K m L⟩
  | [], _, _ => rfl
  | a :: L, S, m => by
    rw [List.flatMap_cons, run_append, upd_run, upds_run cd w K L S]; rfl

/-- Memory after the lift. -/
def liftMem (m : Nat → Nat) : Nat → Nat :=
  addAt (addAt (addAt (addMany C2048 (addAt (addMany C7 m A1) C7 0x100) A2) C2048 0x300) DELTA 0x420) DELTA 0x440

theorem lift_run (cd : Nat → UInt8) (S : List Nat) (m : Nat → Nat) :
    run cd liftOps (.running ⟨S, m⟩) = .running ⟨S, liftMem m⟩ := by
  unfold liftOps
  rw [run_append, show run cd [.push 28 C7] (.running ⟨S, m⟩) = .running ⟨C7 :: S, m⟩ from rfl,
    run_append, upds_run, run_append, last_run,
    run_append, show ∀ M, run cd [.push 29 C2048] (.running ⟨S, M⟩) = .running ⟨C2048 :: S, M⟩ from fun _ => rfl,
    run_append, upds_run, run_append, last_run,
    run_append, show ∀ M, run cd [.push 32 DELTA] (.running ⟨S, M⟩) = .running ⟨DELTA :: S, M⟩ from fun _ => rfl,
    run_append, upd_run, last_run]
  rfl

theorem addAt_word (m : Nat → Nat) (K a x : Nat) (hx : a % 32 = x % 32) :
    wordAt (addAt m K a) x = if a = x then wadd K (wordAt m a) else wordAt m x := by
  unfold addAt
  rw [wordAt_mstore_aligned _ _ _ _ hx]
  split
  · exact Nat.mod_eq_of_lt (Nat.mod_lt _ (by decide))
  · rfl

theorem addMany_word (K : Nat) : ∀ (as : List Nat) (m : Nat → Nat) (x : Nat), (∀ a ∈ as, a % 32 = 0) →
    x % 32 = 0 → as.Nodup →
    wordAt (addMany K m as) x = if x ∈ as then wadd K (wordAt m x) else wordAt m x
  | [], m, x, _, _, _ => by simp [addMany]
  | a :: as, m, x, hal, hx, hnd => by
    have hnd' := List.nodup_cons.mp hnd
    have ha := hal a List.mem_cons_self
    rw [addMany, addMany_word K as (addAt m K a) x (fun b hb => hal b (List.mem_cons_of_mem _ hb)) hx hnd'.2]
    rw [addAt_word m K a x (by rw [ha, hx])]
    by_cases hax : a = x
    · subst hax
      rw [if_neg hnd'.1, if_pos rfl, if_pos List.mem_cons_self]
    · rw [if_neg hax]
      by_cases hm : x ∈ as
      · rw [if_pos hm, if_pos (List.mem_cons_of_mem _ hm)]
      · rw [if_neg hm, if_neg (by
          intro h; rcases List.mem_cons.mp h with h | h
          · exact hax h.symm
          · exact hm h)]

theorem addMany_snoc (K : Nat) : ∀ (as : List Nat) (m : Nat → Nat) (a : Nat),
    addMany K m (as ++ [a]) = addAt (addMany K m as) K a
  | [], _, _ => rfl
  | b :: as, m, a => by
    show addMany K (addAt m K b) (as ++ [a]) = _
    rw [addMany_snoc K as (addAt m K b) a]; rfl

theorem liftMem_eq (m : Nat → Nat) : liftMem m =
    addMany DELTA (addMany C2048 (addMany C7 m (A1 ++ [0x100])) (A2 ++ [0x300])) [0x420, 0x440] := by
  rw [addMany_snoc, addMany_snoc]; rfl

theorem C7_ipk : C7 = ipk 58662919 58662919 58662919 58662919 :=
  (show C7 = pk 58662919 58662919 58662919 58662919 by decide).trans
    (pk_ipk _ _ _ _ (by decide) (by decide) (by decide) (by decide))

theorem C2048_ipk : C2048 = ipk 17163094016 17163094016 17163094016 17163094016 :=
  (show C2048 = pk 17163094016 17163094016 17163094016 17163094016 by decide).trans
    (pk_ipk _ _ _ _ (by decide) (by decide) (by decide) (by decide))

/-- The rows of the lift: words 0..7, 8..23 and the rest. -/
theorem rows (n : Nat) (hn : n < 64) :
    (loRow.getD (n / 8) 0 = 58662919 ∧ hiRow.getD (n / 8) 0 = 67567624 ∧ n < 8) ∨
    (loRow.getD (n / 8) 0 = 17163094016 ∧ hiRow.getD (n / 8) 0 = 17171998721 ∧ 8 ≤ n ∧ n < 24) ∨
    (loRow.getD (n / 8) 0 = 0 ∧ hiRow.getD (n / 8) 0 = 8904705 ∧ 24 ≤ n) := by
  have h8 : n / 8 < 8 := by omega
  have hq : 8 * (n / 8) ≤ n ∧ n < 8 * (n / 8) + 8 := by omega
  generalize n / 8 = r at h8 hq
  rcases (show r = 0 ∨ r = 1 ∨ r = 2 ∨ r = 3 ∨ r = 4 ∨ r = 5 ∨ r = 6 ∨ r = 7 by omega) with
    rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨rfl, rfl, by omega⟩
  · exact Or.inr (Or.inl ⟨rfl, rfl, by omega, by omega⟩)
  · exact Or.inr (Or.inl ⟨rfl, rfl, by omega, by omega⟩)
  · exact Or.inr (Or.inr ⟨rfl, rfl, by omega⟩)
  · exact Or.inr (Or.inr ⟨rfl, rfl, by omega⟩)
  · exact Or.inr (Or.inr ⟨rfl, rfl, by omega⟩)
  · exact Or.inr (Or.inr ⟨rfl, rfl, by omega⟩)
  · exact Or.inr (Or.inr ⟨rfl, rfl, by omega⟩)

/-- The lifted lanes of a polynomial with canonical coefficients. -/
def liftV (c : Nat → Nat) (n i : Nat) : Int := loRow.getD (n / 8) 0 + (c (4 * n + i) : Int)

theorem liftMem_word (m : Nat → Nat) (c : Nat → Nat) (hc : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → wordAt m (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (n : Nat) (hn : n < 64) : wordAt (liftMem m) (32 * (n + 1)) = inWordOf (liftV c) n := by
  have c0 := hc (4 * n) (by omega)
  have c1 := hc (4 * n + 1) (by omega)
  have c2 := hc (4 * n + 2) (by omega)
  have c3 := hc (4 * n + 3) (by omega)
  have hr : wordAt m (32 * (n + 1)) =
      ipk (c (4 * n + 0)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)) := by
    rw [hraw n hn]; exact pk_ipk _ _ _ _ (by omega) (by omega) (by omega) (by omega)
  have hx : 32 * (n + 1) % 32 = 0 := by omega
  rw [liftMem_eq, addMany_word DELTA _ _ _ (by decide) hx (by decide),
    addMany_word C2048 _ _ _ (by decide) hx (by decide),
    addMany_word C7 _ _ _ (by decide) hx (by decide), hr]
  have m1 : 32 * (n + 1) ∈ A1 ++ [0x100] ↔ n < 8 := by
    simp only [A1, List.cons_append, List.nil_append, List.mem_cons, List.mem_nil_iff, or_false]; omega
  have m2 : 32 * (n + 1) ∈ A2 ++ [0x300] ↔ 8 ≤ n ∧ n < 24 := by
    simp only [A2, List.cons_append, List.nil_append, List.mem_cons, List.mem_nil_iff, or_false]; omega
  have m3 : 32 * (n + 1) ∈ [0x420, 0x440] ↔ n = 32 ∨ n = 33 := by
    simp only [List.mem_cons, List.mem_nil_iff, or_false]; omega
  unfold inWordOf liftV
  rcases rows n hn with ⟨hl, _, h⟩ | ⟨hl, _, h⟩ | ⟨hl, _, h⟩
  · rw [if_neg (by rw [m3]; omega), if_neg (by rw [m2]; omega), if_pos (m1.mpr h), if_neg (by omega), hl,
      C7_ipk, ipk_wadd]
  · rw [if_neg (by rw [m3]; omega), if_pos (m2.mpr h), if_neg (by rw [m1]; omega), if_neg (by omega), hl,
      C2048_ipk, ipk_wadd]
  · rw [if_neg (show ¬ 32 * (n + 1) ∈ A2 ++ [0x300] by rw [m2]; omega),
      if_neg (show ¬ 32 * (n + 1) ∈ A1 ++ [0x100] by rw [m1]; omega), hl]
    simp only [Int.zero_add]
    by_cases h3 : n = 32 ∨ n = 33
    · rw [if_pos (m3.mpr h3), if_pos h3, wadd_comm']
    · rw [if_neg (by rw [m3]; exact h3), if_neg h3]

theorem st_push2 (E : Env) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (h : E.code pc = 0x61) :
    step2 E (.run ⟨pc, st, mem, rds⟩) =
      .run ⟨pc + 3, (E.code (pc + 1) * 256 + E.code (pc + 2)) :: st, mem, rds⟩ := by
  simp only [step2, h]
  rw [if_pos (by decide)]
  have e : wordN (0x61 - 0x5f) E.code (pc + 1) = E.code (pc + 1) * 256 + E.code (pc + 2) := by
    show wordN (1 + 1) E.code (pc + 1) = _
    rw [wordN_succ, show (1 : Nat) = 0 + 1 from rfl, wordN_succ]
    show (0 * 256 + E.code (pc + 1 + 0)) * 256 + E.code (pc + 1 + (0 + 1)) = _
    rw [Nat.zero_mul, Nat.zero_add]
  rw [e]

/-- The kernel entered at the challenge lift. -/
theorem fwd_lift_ret (E : Env) (kb : Nat)
    (hj0 : E.code (kb + 10965) = 0x5b) (hl : CodeAt E.code (kb + 10966) liftB)
    (hjp : CodeAt E.code (kb + 11301) [0x61, (kb + 3820) / 256, (kb + 3820) % 256, 0x56])
    (hjd : E.jd (kb + 3820) = true)
    (hj : E.code (kb + 3820) = 0x5b) (hc : CodeAt E.code (kb + 3821) bodyB) (hr : E.code (kb + 9992) = 0xf3)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    ∃ B, Reach E (.run ⟨kb + 10965, S, mem, rds⟩) (.ret B) ∧ BlockOK c B := by
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have s0 := reach_step (st_jumpdest E (kb + 10965) S mem rds hj0)
  have s1 := reach_seg E liftOps (segOK_sound _ hseg) (kb + 10965 + 1) S mem rds S (liftMem mem)
    (by rw [hbytes]; exact hl) (lift_run E.cd S mem)
  rw [hlen', show kb + 10965 + 1 + 335 = kb + 11301 by omega] at s1
  have b0 : E.code (kb + 11301) = 0x61 := hjp 0 (by show (0 : Nat) < 4; omega)
  have b1 : E.code (kb + 11301 + 1) = (kb + 3820) / 256 := hjp 1 (by show (1 : Nat) < 4; omega)
  have b2 : E.code (kb + 11301 + 2) = (kb + 3820) % 256 := hjp 2 (by show (2 : Nat) < 4; omega)
  have b3 : E.code (kb + 11301 + 3) = 0x56 := hjp 3 (by show (3 : Nat) < 4; omega)
  have s2 := reach_step (st_push2 E (kb + 11301) S (liftMem mem) rds b0)
  rw [b1, b2, show (kb + 3820) / 256 * 256 + (kb + 3820) % 256 = kb + 3820 by omega] at s2
  have s3 := reach_step (st_jump E (kb + 11301 + 3) (kb + 3820) S (liftMem mem) rds b3 hjd)
  obtain ⟨B, s4, hB⟩ := fwd_body_ret E (kb + 3820) hj hc (by
      rw [show kb + 3820 + 6172 = kb + 9992 by omega]; exact hr) S (liftMem mem) rds c (liftV c)
    (liftMem_word mem c hcq hraw)
    (by
      intro n hn i hi
      have hci := hcq (4 * n + i) (by omega)
      unfold liftV
      rcases rows n hn with ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ <;> rw [h1, h2] <;> omega)
    (by
      intro n hn i hi
      unfold liftV
      rcases rows n hn with ⟨h1, _, _⟩ | ⟨h1, _, _⟩ | ⟨h1, _, _⟩ <;> rw [h1] <;> omega)
  exact ⟨B, reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 s4))), hB⟩

end MLDSA.KS.Fwd
