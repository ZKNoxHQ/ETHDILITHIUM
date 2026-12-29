/- SPDX-License-Identifier: MIT
   L21d: `_matvecRowDotMem(aRow, zs, t1, acc, td)` of the pinned runtime, from its entry 16678 to its return jump:
   the sixteen iterations of the generated body (L21d/PMv.lean) and the frame. The row's four key polynomials are
   contiguous (the layout of `readPubKeyPacked`): the copy branch at 19082 is not taken. -/
import L21d.PMv
import L21d.Loop
set_option autoImplicit false

namespace L21d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f

/-- The regions of the loop: the row's key words from `pa` (4 × 1056 bytes), the t1 array at `t1`, the lane
    split at `pz` (0x5000 bytes), the 64 output words from `pd`, the in-word constants from `tq` (16 × 96 bytes),
    all above the scratch words and below 2^32; the output disjoint from the inputs. -/
structure MvLay (pa t1 pz pd tq : Nat) : Prop where
  pa0 : 64 ≤ pa
  pa1 : pa + 4224 < 2 ^ 32
  t10 : 64 ≤ t1
  t11 : t1 + 1056 < 2 ^ 32
  pz0 : 64 ≤ pz
  pz1 : pz + 0x5000 < 2 ^ 32
  pd0 : 64 ≤ pd
  pd1 : pd + 2048 < 2 ^ 32
  tq0 : 64 ≤ tq
  tq1 : tq + 1536 < 2 ^ 32
  d1 : pd + 2048 ≤ pa ∨ pa + 4224 ≤ pd
  d2 : pd + 2048 ≤ pz ∨ pz + 0x5000 ≤ pd
  d3 : pd + 2048 ≤ t1 ∨ t1 + 1056 ≤ pd
  d4 : pd + 2048 ≤ tq ∨ tq + 1536 ≤ pd

/-- The memory after `k` iterations of the loop. -/
def mvMem (E : Env3) (pa t1 pz pd tq ret : Nat) (mem : Nat → Nat) : Nat → (Nat → Nat)
  | 0 => mem
  | k + 1 => mvBody_mem E (pa + 64 * k) (wsub t1 pa) (pz + 256 * k) (pd + 128 * k) (tq + 96 * k) (pd + 2048) ret
      (mvMem E pa t1 pz pd tq ret mem k)

/-- The machine state at the loop head after `k` iterations. -/
def mvSt (pa t1 pz pd tq ret : Nat) (S : List Nat) (m : Nat → Nat) (rds k : Nat) : St :=
  ⟨16756, (pa + 64 * k) :: (wsub t1 pa) :: (pz + 256 * k) :: (pd + 128 * k) :: (tq + 96 * k) :: (pd + 2048) :: ret :: S,
    m, rds⟩

theorem mv_step (E : Env3) (C : ECode E) (pa t1 pz pd tq ret : Nat) (L : MvLay pa t1 pz pd tq) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (k : Nat) (hk : k < 16) :
    Run E (mvSt pa t1 pz pd tq ret S mem rds k) buf
      (mvSt pa t1 pz pd tq ret S (mvBody_mem E (pa + 64 * k) (wsub t1 pa) (pz + 256 * k) (pd + 128 * k) (tq + 96 * k)
        (pd + 2048) ret mem) rds (k + 1)) buf := by
  obtain ⟨pa0, pa1, t10, t11, pz0, pz1, pd0, pd1, tq0, tq1, d1, d2, d3, d4⟩ := L
  have hw : wadd (pa + 64 * k) (wsub t1 pa) = t1 + 64 * k := wadd_wsub pa t1 (64 * k) (by omega) (by omega)
  have h1 := mvHead E C (pa + 64 * k) (wsub t1 pa) (pz + 256 * k) (pd + 128 * k) (tq + 96 * k) (pd + 2048) ret S mem
    rds buf (lt_if _ _ (by omega))
  have h2 := mvBody E C (pa + 64 * k) (wsub t1 pa) (pz + 256 * k) (pd + 128 * k) (tq + 96 * k) (pd + 2048) ret S mem
    rds buf (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by rw [hw]; omega) (by rw [hw]; omega)
    (by omega) (by omega) (by omega) (by omega) (by rw [hw]; omega) (by omega)
  rw [wadd_c 64 _ (by omega), wadd_c 256 _ (by omega), wadd_c 128 _ (by omega), wadd_c 96 _ (by omega)] at h2
  unfold mvSt
  rw [show pa + 64 * (k + 1) = 64 + (pa + 64 * k) by omega, show pz + 256 * (k + 1) = 256 + (pz + 256 * k) by omega,
    show pd + 128 * (k + 1) = 128 + (pd + 128 * k) by omega, show tq + 96 * (k + 1) = 96 + (tq + 96 * k) by omega]
  exact run_trans h1 h2

theorem mv_loop (E : Env3) (C : ECode E) (pa t1 pz pd tq ret : Nat) (L : MvLay pa t1 pz pd tq) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E (mvSt pa t1 pz pd tq ret S mem rds 0) buf
      (mvSt pa t1 pz pd tq ret S (mvMem E pa t1 pz pd tq ret mem 16) rds 16) buf :=
  run_iter E buf (fun k => mvSt pa t1 pz pd tq ret S (mvMem E pa t1 pz pd tq ret mem k) rds k) 16
    (fun k hk => mv_step E C pa t1 pz pd tq ret L S _ rds buf k hk)

/-- The memory after the loop agrees with the memory before it outside the 64 output words (and the scratch
    words, which the loop does not write either). -/
theorem mvMem_fr (E : Env3) (pa t1 pz pd tq ret : Nat) (L : MvLay pa t1 pz pd tq) (mem : Nat → Nat) (k : Nat)
    (hk : k ≤ 16) (x : Nat) (hx : x < pd ∨ pd + 2048 ≤ x) (hs : 64 ≤ x) :
    mvMem E pa t1 pz pd tq ret mem k x = mem x := by
  obtain ⟨pa0, pa1, t10, t11, pz0, pz1, pd0, pd1, tq0, tq1, d1, d2, d3, d4⟩ := L
  induction k with
  | zero => rfl
  | succ k ih =>
    have hw : wadd (pa + 64 * k) (wsub t1 pa) = t1 + 64 * k := wadd_wsub pa t1 (64 * k) (by omega) (by omega)
    show mvBody_mem E _ _ _ _ _ _ _ _ x = mem x
    rw [mvBody_mem_fr E (pa + 64 * k) (wsub t1 pa) (pz + 256 * k) (pd + 128 * k) (tq + 96 * k) (pd + 2048) ret _
      (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by rw [hw]; omega) (by rw [hw]; omega)
      (by omega) (by omega) (by omega) (by omega) (by rw [hw]; omega) (by omega) x
      (fun c hc => by simp at hc; omega) hs]
    exact ih (by omega)

/-- **`_matvecRowDotMem` from its entry to its return.** `aRow` holds four pointers to contiguous key
    polynomials (stride 1056, the key blob layout), `P` the first; the loop reads the words from P + 32. -/
theorem mv_run (E : Env3) (C : ECode E) (aRow zs t1 acc td ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (P : Nat) (hP : wordAt mem (wadd aRow 32) = P)
    (hc1 : wordAt mem (wadd aRow 64) = P + 1056) (hc2 : wordAt mem (wadd aRow 96) = P + 2112)
    (hc3 : wordAt mem (wadd aRow 128) = P + 3168)
    (L : MvLay (P + 32) t1 zs (acc + 32) td) (hjd : E.toEnv.jd ret = true) :
    Run E ⟨16678, aRow :: zs :: t1 :: acc :: td :: ret :: S, mem, rds⟩ buf
      ⟨ret, S, mvMem E (P + 32) t1 zs (acc + 32) td ret mem 16, rds⟩ buf := by
  have L' := L
  obtain ⟨pa0, pa1, t10, t11, pz0, pz1, pd0, pd1, tq0, tq1, d1, d2, d3, d4⟩ := L'
  have hb : mvEntry_v1 E aRow zs t1 acc td ret mem = 0 := by
    unfold mvEntry_v1
    rw [hc1, hc2, hc3, hP, wadd_c P 0x420 (by omega), wadd_c P 0x840 (by omega), wadd_c P 0xc60 (by omega)]
    simp only [if_pos trivial]
    rfl
  have h1 := mvEntry E C aRow zs t1 acc td ret S mem rds buf hb
  rw [hP, wadd_c P 32 (by omega), wadd_c 32 acc (by omega), wadd_c acc 0x820 (by omega)] at h1
  have h2 := mv_loop E C (P + 32) t1 zs (acc + 32) td ret L S mem rds buf
  unfold mvSt at h2
  simp only [Nat.mul_zero, Nat.add_zero] at h2
  rw [show acc + 0x820 = acc + 32 + 2048 by omega, show 32 + acc = acc + 32 by omega] at h1
  have h3 := mvExit E C (P + 32 + 64 * 16) (wsub t1 (P + 32)) (zs + 256 * 16) (acc + 32 + 128 * 16) (td + 96 * 16)
    (acc + 32 + 2048) ret S (mvMem E (P + 32) t1 zs (acc + 32) td ret mem 16) rds buf (nlt_if _ _ (by omega))
  have h4 := run_jump E 16770 ret S (mvMem E (P + 32) t1 zs (acc + 32) td ret mem 16) rds buf
    (C.byte 16770 86 (by decide +kernel)) hjd
  exact run_trans h1 (run_trans h2 (run_trans h3 h4))

end L21d
