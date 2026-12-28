/- SPDX-License-Identifier: MIT
   L21d: `nttFwMontPackedDotTb(A, tb, d)` of the pinned runtime, from its entry 12759 to its return jump: the
   first packed pass in place on A (eight columns, generated body `fw1Next`, last column `fw1Last`), the second
   pass with the in-word dot products into the lane split at d (eight octets, `fw2Body`), and the frame. -/
import L21d.PFw
import L21d.Loop
set_option autoImplicit false

namespace L21d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f

/-- The regions: the array A (length word and 64 words), the forward table from tb (2560 bytes: 512 of the
    second pass, 2048 of the in-word pass), the lane split at d (4096 bytes); d disjoint from A and the table. -/
structure FwLay (A tb d : Nat) : Prop where
  a0 : 64 ≤ A
  a1 : A + 2080 < 2 ^ 32
  t0 : 64 ≤ tb
  t1 : tb + 2560 < 2 ^ 32
  d0 : 64 ≤ d
  d1 : d + 4096 < 2 ^ 32
  da : d + 4096 ≤ A ∨ A + 2080 ≤ d
  dt : d + 4096 ≤ tb ∨ tb + 2560 ≤ d

/-- The memory after the entry and `k` columns of the first pass. -/
def fw1M (E : Env3) (A tb d ret : Nat) (mem : Nat → Nat) : Nat → (Nat → Nat)
  | 0 => fwEntry_mem E A tb d ret mem
  | k + 1 => fw1Next_mem E (A + 32 + 32 * k) (A + 288) (A + 32) d tb ret (fw1M E A tb d ret mem k)

/-- The memory after the first pass. -/
def fw1Out (E : Env3) (A tb d ret : Nat) (mem : Nat → Nat) : Nat → Nat :=
  fw1Last_mem E (A + 32 + 32 * 7) (A + 288) (A + 32) d tb ret (fw1M E A tb d ret mem 7)

/-- The memory after the first pass and `k` octets of the second. -/
def fw2M (E : Env3) (A tb d ret : Nat) (mem : Nat → Nat) : Nat → (Nat → Nat)
  | 0 => fw1Out E A tb d ret mem
  | k + 1 => fw2Body_mem E (A + 32 + 256 * k) (tb + 64 * k) (d + 512 * k) (tb + 512 + 256 * k) (tb + 0xa00) ret
      (fw2M E A tb d ret mem k)

/-- **The memory after `nttFwMontPackedDotTb(A, tb, d)`.** -/
def fwOut (E : Env3) (A tb d ret : Nat) (mem : Nat → Nat) : Nat → Nat := fw2M E A tb d ret mem 8

def fw1St (A tb d ret : Nat) (S : List Nat) (m : Nat → Nat) (rds k : Nat) : St :=
  ⟨12838, (A + 32 + 32 * k) :: (A + 288) :: (A + 32) :: d :: tb :: ret :: S, m, rds⟩

def fw2St (A tb d ret : Nat) (S : List Nat) (m : Nat → Nat) (rds k : Nat) : St :=
  ⟨14091, (A + 32 + 256 * k) :: (tb + 64 * k) :: (d + 512 * k) :: (tb + 512 + 256 * k) :: (tb + 0xa00) :: ret :: S,
    m, rds⟩

theorem fw1_step (E : Env3) (C : ECode E) (A tb d ret : Nat) (L : FwLay A tb d) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (k : Nat) (hk : k < 7) :
    Run E (fw1St A tb d ret S mem rds k) buf
      (fw1St A tb d ret S (fw1Next_mem E (A + 32 + 32 * k) (A + 288) (A + 32) d tb ret mem) rds (k + 1)) buf := by
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L
  have h := fw1Next E C (A + 32 + 32 * k) (A + 288) (A + 32) d tb ret S mem rds buf
    (by rw [wadd_c 32 _ (by omega)]; exact wsub_ne _ _ (by omega) (by omega) (by omega))
  rw [wadd_c 32 _ (by omega)] at h
  unfold fw1St
  rw [show A + 32 + 32 * (k + 1) = 32 + (A + 32 + 32 * k) by omega]
  exact h

theorem fw2_step (E : Env3) (C : ECode E) (A tb d ret : Nat) (L : FwLay A tb d) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (k : Nat) (hk : k < 8) :
    Run E (fw2St A tb d ret S mem rds k) buf
      (fw2St A tb d ret S (fw2Body_mem E (A + 32 + 256 * k) (tb + 64 * k) (d + 512 * k) (tb + 512 + 256 * k)
        (tb + 0xa00) ret mem) rds (k + 1)) buf := by
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L
  have h1 := fw2Head E C (A + 32 + 256 * k) (tb + 64 * k) (d + 512 * k) (tb + 512 + 256 * k) (tb + 0xa00) ret S mem
    rds buf (lt_if _ _ (by omega))
  have h2 := fw2Body E C (A + 32 + 256 * k) (tb + 64 * k) (d + 512 * k) (tb + 512 + 256 * k) (tb + 0xa00) ret S mem
    rds buf (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega)
    (by omega) (by omega)
  rw [wadd_c 256 (A + 32 + 256 * k) (by omega), wadd_c 64 _ (by omega), wadd_c 512 _ (by omega),
    wadd_c 256 (tb + 512 + 256 * k) (by omega)] at h2
  unfold fw2St
  rw [show A + 32 + 256 * (k + 1) = 256 + (A + 32 + 256 * k) by omega, show tb + 64 * (k + 1) = 64 + (tb + 64 * k) by omega,
    show d + 512 * (k + 1) = 512 + (d + 512 * k) by omega,
    show tb + 512 + 256 * (k + 1) = 256 + (tb + 512 + 256 * k) by omega]
  exact run_trans h1 h2

/-- **`nttFwMontPackedDotTb(A, tb, d)` from its entry to its return.** -/
theorem fw_run (E : Env3) (C : ECode E) (A tb d ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (L : FwLay A tb d) (hjd : E.toEnv.jd ret = true) :
    Run E ⟨12759, A :: tb :: d :: ret :: S, mem, rds⟩ buf ⟨ret, S, fwOut E A tb d ret mem, rds⟩ buf := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  have h0 := fwEntry E C A tb d ret S mem rds buf
  rw [wadd_c A 32 (by omega), wadd_c A 288 (by omega)] at h0
  have h1 := run_iter E buf (fun k => fw1St A tb d ret S (fw1M E A tb d ret mem k) rds k) 7
    (fun k hk => fw1_step E C A tb d ret L S _ rds buf k hk)
  unfold fw1St at h1
  simp only [Nat.mul_zero, Nat.add_zero] at h1
  have h2 := fw1Last E C (A + 32 + 32 * 7) (A + 288) (A + 32) d tb ret S (fw1M E A tb d ret mem 7) rds buf
    (by rw [wadd_c 32 _ (by omega), wsub_c _ _ (by omega) (by omega)]; omega)
  rw [wadd_c tb 512 (by omega), wadd_c tb 0xa00 (by omega)] at h2
  have h3 := run_iter E buf (fun k => fw2St A tb d ret S (fw2M E A tb d ret mem k) rds k) 8
    (fun k hk => fw2_step E C A tb d ret L S _ rds buf k hk)
  unfold fw2St at h3
  simp only [Nat.mul_zero, Nat.add_zero] at h3
  have h4 := fw2Exit E C (A + 32 + 256 * 8) (tb + 64 * 8) (d + 512 * 8) (tb + 512 + 256 * 8) (tb + 0xa00) ret S
    (fwOut E A tb d ret mem) rds buf (nlt_if _ _ (by omega))
  have h5 := run_jump E 14104 ret S (fwOut E A tb d ret mem) rds buf (C.byte 14104 86 (by decide +kernel)) hjd
  exact run_trans h0 (run_trans h1 (run_trans h2 (run_trans h3 (run_trans h4 h5))))

/-- The first pass writes only the 64 words of A (and the scratch words). -/
theorem fw1M_fr (E : Env3) (A tb d ret : Nat) (L : FwLay A tb d) (mem : Nat → Nat) (k : Nat) (hk : k ≤ 7)
    (x : Nat) (hx : x < A + 32 ∨ A + 2080 ≤ x) (hs : 64 ≤ x) : fw1M E A tb d ret mem k x = mem x := by
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L
  induction k with
  | zero => exact fwEntry_mem_fr E A tb d ret mem (by omega) (by omega) x (fun c hc => by simp at hc) hs
  | succ k ih =>
    show fw1Next_mem E _ _ _ _ _ _ _ x = mem x
    rw [fw1Next_mem_fr E (A + 32 + 32 * k) (A + 288) (A + 32) d tb ret _ (by omega) (by omega) x
      (fun c hc => by simp at hc; omega) hs]
    exact ih (by omega)

theorem fw2M_fr (E : Env3) (A tb d ret : Nat) (L : FwLay A tb d) (mem : Nat → Nat) (k : Nat) (hk : k ≤ 8)
    (x : Nat) (hx : x < A + 32 ∨ A + 2080 ≤ x) (hd : x < d ∨ d + 4096 ≤ x) (hs : 64 ≤ x) :
    fw2M E A tb d ret mem k x = mem x := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  induction k with
  | zero =>
    show fw1Last_mem E _ _ _ _ _ _ _ x = mem x
    rw [fw1Last_mem_fr E (A + 32 + 32 * 7) (A + 288) (A + 32) d tb ret _ (by omega) (by omega) x
      (fun c hc => by simp at hc; omega) hs]
    exact fw1M_fr E A tb d ret L mem 7 (by omega) x hx hs
  | succ k ih =>
    show fw2Body_mem E _ _ _ _ _ _ _ x = mem x
    rw [fw2Body_mem_fr E (A + 32 + 256 * k) (tb + 64 * k) (d + 512 * k) (tb + 512 + 256 * k) (tb + 0xa00) ret _
      (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega)
      (by omega) x (fun c hc => by simp at hc; omega) hs]
    exact ih (by omega)

/-- **Frame of `nttFwMontPackedDotTb`**: above the scratch words, only A's words and the lane split change. -/
theorem fwOut_fr (E : Env3) (A tb d ret : Nat) (L : FwLay A tb d) (mem : Nat → Nat) (x : Nat)
    (hx : x < A + 32 ∨ A + 2080 ≤ x) (hd : x < d ∨ d + 4096 ≤ x) (hs : 64 ≤ x) : fwOut E A tb d ret mem x = mem x :=
  fw2M_fr E A tb d ret L mem 8 (by omega) x hx hd hs

end L21d
