/- SPDX-License-Identifier: MIT
   L13: the helper's code on calldata of 2^256 + 800 bytes returns 2^256 + 800 bytes.

   In a frame whose code is L2's image (`HCode E rawJds`) and whose calldata size is `Nh = 2^256 + 800`:
   - the dispatch at 254..346 falls through to pc 347 (`dispatch_huge`): the size is not 98, 48, 64, 32,
     not below 104, `0x340 - Nh` masked is 2^256 - 32 ≠ 0, and `0x320 - Nh = 0` mod 2^256, so the
     800-byte branch is taken exactly as for 800;
   - the entry (`entryN_ok`), the 24 rounds (L2's `rounds_run`, which does not read the size) and the
     exit (`exitN_ok`) run as on 800 bytes;
   - at 12739, `CALLDATASIZE; PUSH0; RETURN` returns `readMem mem 0 Nh`, of length `Nh`.
   `helper_huge`: under L2's unbounded `HelperCall`, the call of the helper on `Kh` (Nh zero bytes)
   answers a list of length `Nh`. Any hypothesis that makes this answer 136 bytes long contradicts it
   (`huge_conflict`). -/
import L13.Checks

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L13
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q MLDSA.KS.Helper

/-- The calldata size of the counterexample. -/
def Nh : Nat := 2 ^ 256 + 800

/-- The counterexample: `Nh` zero bytes. -/
def Kh : List Nat := List.replicate Nh 0

theorem Kh_length : Kh.length = Nh := List.length_replicate

theorem Nh_ne_800 : Nh ≠ 800 := by unfold Nh; decide
theorem Nh_ne_136 : Nh ≠ 136 := by unfold Nh; decide

/-- **The dispatch on the size** for `Nh` bytes: it falls through to the 800-byte path (pc 347). -/
theorem dispatch_huge (E : Env3) (jds : List Nat) (hE : HCode E jds) (hn : E.cdsize = Nh)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨254, st, mem, rds⟩ buf ⟨347, st, mem, rds⟩ buf := by
  have j57 := fun p hp => codeOK_byte E jds hE p 0x57 (b57 p hp)
  have s := run_segH E jds hE 254 _ ⟨k254.1, k254.2.1⟩ st mem rds buf _ _ 261 rfl (rEq E 98 16898 st mem)
  replace s := run_trans s (run_jumpi_no E 261 262 rfl _ _ _ _ _ _ (j57 261 (by decide))
    (by rw [hn]; unfold Nh; decide))
  replace s := run_trans s (run_segH E jds hE 262 _ ⟨k262.1, k262.2.1⟩ st mem rds buf _ _ 305 rfl (r262 E st mem))
  replace s := run_trans s (run_jumpi_no E 305 306 rfl _ _ _ _ _ _ (j57 305 (by decide))
    (by rw [hn]; unfold Nh; decide))
  replace s := run_trans s (run_segH E jds hE 306 _ k306 st mem rds buf _ _ 313 rfl (rEq E 48 16678 st mem))
  replace s := run_trans s (run_jumpi_no E 313 314 rfl _ _ _ _ _ _ (j57 313 (by decide))
    (by rw [hn]; unfold Nh; decide))
  replace s := run_trans s (run_segH E jds hE 314 _ k314 st mem rds buf _ _ 321 rfl (rEq E 64 16519 st mem))
  replace s := run_trans s (run_jumpi_no E 321 322 rfl _ _ _ _ _ _ (j57 321 (by decide))
    (by rw [hn]; unfold Nh; decide))
  replace s := run_trans s (run_segH E jds hE 322 _ k322 st mem rds buf _ _ 329 rfl (rEq E 32 15784 st mem))
  replace s := run_trans s (run_jumpi_no E 329 330 rfl _ _ _ _ _ _ (j57 329 (by decide))
    (by rw [hn]; unfold Nh; decide))
  replace s := run_trans s (run_segH E jds hE 330 _ k330 st mem rds buf _ _ 337 rfl (rLt E 104 13193 st mem))
  replace s := run_trans s (run_jumpi_no E 337 338 rfl _ _ _ _ _ _ (j57 337 (by decide))
    (by rw [hn]; unfold Nh; decide))
  replace s := run_trans s (run_segH E jds hE 338 _ k338 st mem rds buf _ _ 346 rfl (r338 E st mem))
  exact run_trans s (run_jumpi_no E 346 347 rfl _ _ _ _ _ _ (j57 346 (by decide)) (by rw [hn]; unfold Nh; decide))

set_option maxRecDepth 100000 in
theorem r12739 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c12739 (.running ⟨st, mem⟩, m) = (.running ⟨0 :: E.cdsize :: st, mem⟩, m') := ⟨_, rfl⟩

/-- `Craw`'s calldata words, without its size: any calldata that agrees with the encoding of a state. -/
theorem crawN_ok (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64) (E : Env3)
    (hcd : E.toEnv.cd = cdOfL (encState S)) : CtxOK (ρA S) E CrawN := by
  refine ⟨fun n h => by simp [CrawN] at h, fun a w h => ?_⟩
  have := craw_ok S hS { E with cdsize := 800 } hcd rfl
  exact this.2 a w h

theorem c1N_ok (ρ : Nat → Bool) (E : Env3) : CtxOK ρ E C1N :=
  ⟨fun n h => by simp [C1N] at h, fun _ _ h => by simp [C1N] at h⟩

/-- **The 800-byte path on `Nh` bytes.** With calldata the encoding of a state and size `Nh`, the run
    from pc 0 returns the first `Nh` bytes of memory. -/
theorem helper_huge_run (E : Env3) (hE : HCode E rawJds) (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64)
    (hcd : E.toEnv.cd = cdOfL (encState S)) (hsz : E.cdsize = Nh) (rds : Nat) (buf : List Nat) :
    ∃ mem', RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (readMem mem' 0 Nh)) := by
  have hl : ∀ l, l < 25 → lanesOf (a0Of S) l = S l := lanes_a0 S hS
  have hcd' : E.toEnv.cd = cdOfL (encState (lanesOf (a0Of S))) := by
    rw [hcd, encState_congr _ _ (fun l h => (hl l h).symm)]
  have hC := crawN_ok (lanesOf (a0Of S)) (fun i _ => UInt64.toNat_lt _) E hcd'
  -- pc 0 to 254
  have hE1 := entryN_ok
  unfold entryNOK at hE1
  split at hE1
  · next pc sA hA =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hE1
    obtain ⟨hpc, hchk⟩ := hE1
    subst hpc
    obtain ⟨st0, mem0', h0, r0⟩ := pRun_ok _ E CrawN rawJds hE hC entryA 0 254 ⟨[], mem0⟩ sA [] (fun _ => 0)
      rds buf ⟨trivial, mem0_ok _⟩ hA
    -- the dispatch
    have rD := dispatch_huge E rawJds hE hsz st0 mem0' rds buf
    -- pc 347 to 1026
    obtain ⟨st1, mem1, h1, r1⟩ := stepCheck_ok _ E CrawN rawJds hE hC entryC 347 1026 sA
      (inState 0).stack memRaw hchk st0 mem0' rds buf h0
    -- the rounds
    obtain ⟨st2, mem2, h2, r2⟩ := rounds_run (a0Of S) E hE rds buf st1 mem1 h1
    -- pc 12397 to 12739
    have hX := exitN_ok
    unfold exitNOK at hX
    split at hX
    · next pc' sX hXr =>
      simp only [beq_iff_eq] at hX
      subst hX
      obtain ⟨st3, mem3, _, r3⟩ := pRun_ok _ E C1N rawJds hE (c1N_ok _ E) exitN 12397 12739 finState sX st2 mem2
        rds buf (fin_ok _ _ _ h2) hXr
      have r4 := run_segH E rawJds hE 12739 c12739 ⟨k12739.1, k12739.2.1⟩ st3 mem3 rds buf _ _ 12741
        (by rw [k12739.2.2.1]) (r12739 E st3 mem3)
      have r5 : RunEnd E ⟨12741, 0 :: E.cdsize :: st3, mem3, rds⟩ buf (.ret (readMem mem3 0 Nh)) := by
        have := end_return E 12741 0 E.cdsize st3 mem3 rds buf (codeOK_byte E rawJds hE 12741 0xf3 k12739.2.2.2)
        rw [hsz] at this ⊢
        exact this
      exact ⟨mem3, run_end (run_trans (run_trans (run_trans (run_trans (run_trans r0 rD) r1) r2) r3) r4) r5⟩
    · cases hX
  · cases hE1

theorem getD_rep0 (n x : Nat) : (List.replicate n 0).getD x 0 = 0 := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_replicate]; split <;> rfl

theorem getD_enc0 (x : Nat) : (encState fun _ => 0).getD x 0 = 0 := by
  by_cases hx : x < 800
  · rw [encState_getD _ x hx]
    unfold Dec.bt
    split <;> simp
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [encState_length]; omega)]
    rfl

theorem cdOfL_Kh : cdOfL Kh = cdOfL (encState fun _ => 0) := by
  funext x
  unfold cdOfL Kh
  rw [getD_rep0, getD_enc0]

/-- **The helper on `Kh`.** Under L2's `HelperCall` (whose `ret` has no bound on the length), the call of
    the helper on `Nh` zero bytes answers `Nh` bytes. -/
theorem helper_huge (E : Env3) (helper : Nat) (callee : List Nat → Env3) (X : HelperCall E helper callee) :
    ∃ B, E.toEnv.call helper Kh = some B ∧ B.length = Nh := by
  have hE : HCode (callee Kh) rawJds := ⟨X.code Kh, X.jd Kh⟩
  have hcd : (callee Kh).toEnv.cd = cdOfL (encState fun _ => 0) := by rw [X.cd, cdOfL_Kh]
  obtain ⟨mem', h⟩ := helper_huge_run (callee Kh) hE (fun _ => 0) (fun _ _ => by decide) hcd
    (by rw [X.size, Kh_length]) 0 []
  obtain ⟨m', bb, hr⟩ := h 0
  exact ⟨_, X.ret Kh _ m' bb hr, by simp [readMem]⟩

/-- **The conflict.** `HelperCall` and any statement that the helper answers `H Kh` with
    `(H Kh).length ≠ Nh` (e.g. 136 bytes of SHAKE) cannot hold together. -/
theorem huge_conflict (E : Env3) (helper : Nat) (callee : List Nat → Env3) (X : HelperCall E helper callee)
    (H : List Nat → List Nat) (hs : E.toEnv.call helper Kh = some (H Kh)) (hl : (H Kh).length ≠ Nh) : False := by
  obtain ⟨B, hB, hn⟩ := helper_huge E helper callee X
  rw [hs] at hB
  cases hB
  exact hl hn

/-- The same with a 136-byte answer. -/
theorem huge_conflict136 (E : Env3) (helper : Nat) (callee : List Nat → Env3) (X : HelperCall E helper callee)
    (H : List Nat → List Nat) (hs : E.toEnv.call helper Kh = some (H Kh)) (hl : (H Kh).length = 136) : False :=
  huge_conflict E helper callee X H hs (by rw [hl]; exact Nh_ne_136.symm)

end L13
