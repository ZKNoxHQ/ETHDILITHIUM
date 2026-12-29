/- SPDX-License-Identifier: MIT
   L23c: the row helper of `_parseHintCalldata44` (0x58c3, pc 22723) from the bytecode.

   `rowRun`: called on (j, n, err) with a return address r of the parser, the helper returns
   (m, err') with m = `orRange cd (j + 32 - n) n` (the OR of the one-hot words of the n calldata bytes that
   end at j + 32) and err' = 0 exactly when err = 0 and these bytes increase strictly (`RowInc`). Four
   paths: rows of 1..17, 18..24 and 25..32 bytes (one word, `errW_zero`, `fast_mask`), and rows of 0 or more
   than 32 bytes (the slow loop: `loop_run`, `pk_iff`). -/
import L23c.Paths
import L23c.Mask
set_option autoImplicit false

namespace L23c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L20f L22a
open MLDSA.KS.Hint
open MLDSA.KS.Dec (bt bt_lt cdword_bt)

/-! The slow loop. -/

/-- Each byte of the range is one-hot above the OR of the previous ones (m before the first). -/
def Pk (cd : Nat → UInt8) : Nat → Nat → Nat → Prop
  | _, _, 0 => True
  | m, a, k + 1 => m < 2 ^ (cd a).toNat ∧ Pk cd (m ||| 2 ^ (cd a).toNat) (a + 1) k

theorem iz_iz (a b : Nat) : (if (if a < b then 1 else 0) = 0 then 1 else 0) = (if a < b then 0 else 1) := by
  by_cases h : a < b <;> simp [h]

theorem loop_run (E : Env3) (C : ECode E) (r : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∀ (k a err m : Nat), a + k < 2 ^ 256 →
      ∃ err', Run E ⟨22683, (a + k) :: a :: err :: m :: 0x5aa7 :: r :: S, mem, rds⟩ buf
        ⟨23210, r :: (m ||| orRange E.toEnv.cd a k) :: err' :: S, mem, rds⟩ buf ∧
        (err' = 0 ↔ err = 0 ∧ Pk E.toEnv.cd m a k) := by
  intro k
  induction k with
  | zero =>
    intro a err m _
    refine ⟨err, ?_, ⟨fun h => ⟨h, trivial⟩, fun h => h.1⟩⟩
    have := lX E C a a err m r S mem rds buf (by simp)
    simpa [orRange] using this
  | succ k ih =>
    intro a err m hb
    have h1 := lB E C (a + (k + 1)) a err m (0x5aa7 :: r :: S) mem rds buf (by rw [if_pos (by omega)]; decide)
    have hwa : wadd a 1 = a + 1 := Nat.mod_eq_of_lt (by unfold W; omega)
    have hbt : wshl (bt 0 (cdword E.toEnv.cd a)) 1 = 2 ^ (E.toEnv.cd a).toNat := by
      rw [cdword_bt _ _ _ (by decide), Nat.add_zero, wshl_one _ (UInt8.toNat_lt _)]
    rw [hwa, hbt, iz_iz, show a + (k + 1) = a + 1 + k by omega] at h1
    obtain ⟨e2, r2, he2⟩ := ih (a + 1) _ _ (by omega)
    rw [show a + (k + 1) = a + 1 + k by omega]
    refine ⟨e2, run_trans h1 ?_, ?_⟩
    · simp only [wor] at r2 ⊢
      rw [show orRange E.toEnv.cd a (k + 1) = 2 ^ (E.toEnv.cd a).toNat ||| orRange E.toEnv.cd (a + 1) k from rfl,
        ← Nat.or_assoc]
      exact r2
    · rw [he2]
      simp only [Pk, wor]
      have ez : ∀ x y : Nat, x ||| y = 0 ↔ x = 0 ∧ y = 0 := or_zero
      rw [ez]
      by_cases hm : m < 2 ^ (E.toEnv.cd a).toNat
      · simp [hm]
      · simp [hm]

theorem orRange_snoc (cd : Nat → UInt8) : ∀ n a, orRange cd a (n + 1) = orRange cd a n ||| 2 ^ (cd (a + n)).toNat := by
  intro n
  induction n with
  | zero => intro a; simp [orRange]
  | succ n ih =>
    intro a
    rw [orRange, ih (a + 1), orRange, Nat.or_assoc, show a + 1 + n = a + (n + 1) by omega]

theorem orRange_lt_pow (cd : Nat → UInt8) (v : Nat) : ∀ n a,
    orRange cd a n < 2 ^ v ↔ ∀ t, a ≤ t → t < a + n → (cd t).toNat < v := by
  intro n
  induction n with
  | zero => intro a; exact ⟨fun _ t h1 h2 => absurd h2 (by omega), fun _ => Nat.two_pow_pos v⟩
  | succ n ih =>
    intro a
    rw [orRange]
    constructor
    · intro h t h1 h2
      have hle : 2 ^ (cd a).toNat ≤ 2 ^ (cd a).toNat ||| orRange cd (a + 1) n := Nat.left_le_or
      have hle2 : orRange cd (a + 1) n ≤ 2 ^ (cd a).toNat ||| orRange cd (a + 1) n := Nat.right_le_or
      by_cases e : t = a
      · subst e
        exact (Nat.pow_lt_pow_iff_right (by decide)).mp (Nat.lt_of_le_of_lt hle h)
      · exact (ih (a + 1)).mp (Nat.lt_of_le_of_lt hle2 h) t (by omega) (by omega)
    · intro h
      exact Nat.or_lt_two_pow (Nat.pow_lt_pow_right (by decide) (h a (Nat.le_refl _) (by omega)))
        ((ih (a + 1)).mpr (fun t h1 h2 => h t (by omega) (by omega)))

theorem rowInc_lt (cd : Nat → UInt8) (a b : Nat) (h : RowInc cd a b) :
    ∀ s t, a ≤ s → s < t → t < b → (cd s).toNat < (cd t).toNat := by
  intro s t hs hst htb
  obtain ⟨d, rfl⟩ : ∃ d, t = s + d + 1 := ⟨t - s - 1, by omega⟩
  induction d with
  | zero => exact h s hs (by omega)
  | succ d ih =>
    have := ih (by omega) (by omega)
    have := h (s + d + 1) (by omega) (by omega)
    rw [show s + (d + 1) + 1 = s + d + 1 + 1 by omega]
    omega

theorem pk_iff (cd : Nat → UInt8) (a0 : Nat) : ∀ k i, RowInc cd a0 (a0 + i) →
    (Pk cd (orRange cd a0 i) (a0 + i) k ↔ RowInc cd a0 (a0 + i + k)) := by
  intro k
  induction k with
  | zero => intro i h; exact ⟨fun _ => h, fun _ => trivial⟩
  | succ k ih =>
    intro i h
    simp only [Pk]
    by_cases hr : RowInc cd a0 (a0 + i + 1)
    · have hlt : orRange cd a0 i < 2 ^ (cd (a0 + i)).toNat := by
        rw [orRange_lt_pow]
        intro t h1 h2
        exact rowInc_lt cd a0 (a0 + i + 1) hr t (a0 + i) h1 (by omega) (by omega)
      rw [← orRange_snoc, show a0 + i + 1 = a0 + (i + 1) by omega, ih (i + 1) (by rw [← Nat.add_assoc]; exact hr),
        show a0 + (i + 1) + k = a0 + i + (k + 1) by omega]
      exact ⟨fun h => h.2, fun h => ⟨hlt, h⟩⟩
    · have nr : ¬ RowInc cd a0 (a0 + i + (k + 1)) := fun h' => hr (fun t h1 h2 => h' t h1 (by omega))
      refine ⟨fun ⟨h1, _⟩ => absurd ?_ nr, fun h' => absurd h' nr⟩
      -- the last pair fails: cd (a0 + i - 1) ≥ cd (a0 + i), so the OR is not below 2^cd(a0+i)
      exfalso
      have hi : 1 ≤ i := by
        rcases Nat.eq_zero_or_pos i with e | e
        · exfalso; subst e; exact hr (fun t h1 h2 => absurd h2 (by omega))
        · exact e
      have hge : (cd (a0 + i)).toNat ≤ (cd (a0 + i - 1)).toNat := by
        apply Nat.le_of_not_lt
        intro c
        apply hr
        intro t h1 h2
        by_cases e : t + 1 = a0 + i
        · rw [show t = a0 + i - 1 by omega, show a0 + i - 1 + 1 = a0 + i by omega]; exact c
        · exact h t h1 (by omega)
      have := (orRange_lt_pow cd _ i a0).mp h1 (a0 + i - 1) (by omega) (by omega)
      omega

/-! The helper. -/

theorem errW_def (x n : Nat) : wand (wand (2^256 - 1 - (wxor x (wxor (wadd (wsub x (wshr 8 x))
      0xfefefefefefefefefefefefefefefefefefefefefefefefefefefefefefefeff) (wshr 8 x))))
    (2^256 - 1 - (wshl (wshl 3 n) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff)))
    0x101010101010101010101010101010101010101010101010101010101010100 = errW x n := rfl

theorem fast_err (cd : Nat → UInt8) (j n err : Nat) (h1 : 1 ≤ n) (hn : n ≤ 32) :
    wor (errW (cdword cd j) n) err = 0 ↔ err = 0 ∧ RowInc cd (j + 32 - n) (j + 32) := by
  rw [show wor (errW (cdword cd j) n) err = errW (cdword cd j) n ||| err from rfl, or_zero,
    errW_zero _ _ (cdword_lt cd j) h1 hn, dec_iff cd j n hn]
  exact ⟨fun ⟨a, b⟩ => ⟨b, a⟩, fun ⟨a, b⟩ => ⟨b, a⟩⟩

theorem ret_jd (E : Env3) (C : ECode E) (r : Nat) (hr : r = 4652 ∨ r = 4671 ∨ r = 4695 ∨ r = 4710) :
    E.toEnv.jd r = true := by
  rcases hr with rfl | rfl | rfl | rfl <;> exact C.jd _ (by decide)

theorem ite_ne (P : Prop) [Decidable P] (h : P) : (if P then 1 else 0) ≠ 0 := by rw [if_pos h]; decide
theorem ite_eq (P : Prop) [Decidable P] (h : ¬ P) : (if P then 1 else 0) = 0 := by rw [if_neg h]

/-- **The row helper.** -/
theorem rowRun (E : Env3) (C : ECode E) (j n err r : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hnj : n ≤ j) (hj : j + 32 < 2 ^ 256) (hr : r = 4652 ∨ r = 4671 ∨ r = 4695 ∨ r = 4710) :
    ∃ err', Run E ⟨22723, j :: n :: err :: r :: S, mem, rds⟩ buf
        ⟨r, orRange E.toEnv.cd (j + 32 - n) n :: err' :: S, mem, rds⟩ buf ∧
      (err' = 0 ↔ err = 0 ∧ RowInc E.toEnv.cd (j + 32 - n) (j + 32)) := by
  have hjd := ret_jd E C r hr
  by_cases hs : n = 0 ∨ 32 < n
  · -- slow path
    have h0 := rS E C j n err r S mem rds buf (by
      rcases hs with h | h
      · rw [if_pos h]; intro e; have := (or_zero 1 _).mp e; omega
      · rw [if_pos h]; intro e; have := (or_zero _ 1).mp e; omega)
    have hw1 : wadd j 32 = j + 32 := Nat.mod_eq_of_lt (by unfold W; omega)
    have hw2 : wadd (wsub j n) 32 = j + 32 - n := by
      unfold wadd wsub W; omega
    rw [hw1, hw2] at h0
    obtain ⟨e2, r2, he2⟩ := loop_run E C r S mem rds buf n (j + 32 - n) err 0 (by omega)
    rw [show j + 32 - n + n = j + 32 by omega] at r2
    refine ⟨e2, run_trans (run_trans h0 r2) ?_, ?_⟩
    · rw [Nat.zero_or]
      exact run_jump E 23210 r _ mem rds buf (C.byte 23210 86 (by decide +kernel)) hjd
    · rw [he2]
      have := pk_iff E.toEnv.cd (j + 32 - n) n 0 (fun t h1 h2 => absurd h2 (by omega))
      simp only [Nat.add_zero] at this
      rw [show orRange E.toEnv.cd (j + 32 - n) 0 = 0 from rfl, show j + 32 - n + n = j + 32 by omega] at this
      rw [this]
  · have h1 : 1 ≤ n := by omega
    have h32 : n ≤ 32 := by omega
    have hb0 : wor (if n = 0 then 1 else 0) (if 32 < n then 1 else 0) = 0 := by
      rw [if_neg (by omega), if_neg (by omega)]; rfl
    have hfe := fast_err E.toEnv.cd j n err h1 h32
    by_cases c17 : 17 < n
    · by_cases c24 : 24 < n
      · have h0 := rF3 E C j n err r S mem rds buf hb0 (ite_ne _ c17) (ite_ne _ c24)
        rw [tree_rF3, fast_mask _ _ _ _ h1 h32 (by omega), errW_def] at h0
        exact ⟨_, run_trans h0 (run_jump E 23193 r _ mem rds buf (C.byte 23193 86 (by decide +kernel)) hjd), hfe⟩
      · have h0 := rF2 E C j n err r S mem rds buf hb0 (ite_ne _ c17) (ite_eq _ c24)
        rw [tree_rF2, fast_mask _ _ _ _ h1 h32 (by omega), errW_def] at h0
        exact ⟨_, run_trans h0 (run_jump E 23127 r _ mem rds buf (C.byte 23127 86 (by decide +kernel)) hjd), hfe⟩
    · have h0 := rF1 E C j n err r S mem rds buf hb0 (ite_eq _ c17)
      rw [tree_rF1, fast_mask _ _ _ _ h1 h32 (by omega), errW_def] at h0
      exact ⟨_, run_trans h0 (run_jump E 23055 r _ mem rds buf (C.byte 23055 86 (by decide +kernel)) hjd), hfe⟩

end L23c
