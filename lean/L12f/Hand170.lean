/- SPDX-License-Identifier: MIT
   L12f: the runs of the sponge path of the generic helper that read the calldata size or copy the calldata at
   an offset held in memory, written out by hand (the symbolic executor needs both constant).

   * `to_sponge`: pc 0 to LOOP (22252) when the size is not 800: the dispatch jumps to SPONGE, which stores the
     offset 0 at 1024;
   * `loop_full` / `loop_last`: from LOOP, the block at the offset `off` (read at 1024) is copied to [864, 1000);
     if at least 136 bytes remain the run reaches ABSORB (22300) with that memory, otherwise it first writes the
     suffix 0x1f after the rest and XORs 0x80 into byte 999;
   * `cont_next` / `cont_squeeze`: from the end of the rounds (22234), for a size other than 800, the run reaches
     SPONGE_CONT and tests the same remainder: if at least 136 bytes remained it stores `off + 136` at 1024 and
     jumps back to LOOP, otherwise it reaches SQUEEZE (22868) with `off` on the stack. -/
import L12f.Raw170

set_option autoImplicit false

namespace L12f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Helper MLDSA.KS.Host MLDSA.KS.Q

def sp0 : List Op := [.push 0 0, .push 2 1024, .mstore]
def lh : List Op := [.push 2 1024, .mload, .push 1 136, .dup 2, .push 2 864, .other 55, .other 54, .sub, .dup 1,
  .push 1 136, .other 17, .other 21, .push 2 22298]
def lp1 : List Op := [.push 1 31, .swap 1, .push 2 864, .add]
def lp2 : List Op := [.push 2 968, .mload, .push 1 128, .xor, .push 2 968, .mstore, .push 2 22300]
def ct : List Op := [.push 2 1024, .mload, .dup 1, .other 54, .sub, .push 1 136, .other 17, .push 2 22868]
def cn : List Op := [.push 1 136, .add, .push 2 1024, .mstore, .push 2 22252]

theorem ksp0 : codeOK 22247 ((assemble sp0).map UInt8.toNat) = true ∧ seg3OK sp0 = true ∧ (assemble sp0).length = 5 := by
  decide +kernel
theorem klh : codeOK 22253 ((assemble lh).map UInt8.toNat) = true ∧ seg3OK lh = true ∧ (assemble lh).length = 21 := by
  decide +kernel
theorem klp1 : codeOK 22275 ((assemble lp1).map UInt8.toNat) = true ∧ seg3OK lp1 = true ∧ (assemble lp1).length = 7 := by
  decide +kernel
theorem klp2 : codeOK 22283 ((assemble lp2).map UInt8.toNat) = true ∧ seg3OK lp2 = true ∧ (assemble lp2).length = 14 := by
  decide +kernel
theorem kct : codeOK 22843 ((assemble ct).map UInt8.toNat) = true ∧ seg3OK ct = true ∧ (assemble ct).length = 13 := by
  decide +kernel
theorem kcn : codeOK 22857 ((assemble cn).map UInt8.toNat) = true ∧ seg3OK cn = true ∧ (assemble cn).length = 10 := by
  decide +kernel
theorem kpop : codeOK 22299 ((assemble [Op.pop]).map UInt8.toNat) = true ∧ seg3OK [Op.pop] = true ∧
    (assemble [Op.pop]).length = 1 := by decide +kernel
theorem kbytes : codeOK 22246 [0x5b] = true ∧ codeOK 22252 [0x5b] = true ∧ codeOK 22274 [0x57] = true ∧
    codeOK 22298 [0x5b] = true ∧ codeOK 22282 [0x53] = true ∧ codeOK 22297 [0x56] = true ∧
    codeOK 22842 [0x5b] = true ∧ codeOK 22856 [0x57] = true ∧ codeOK 22867 [0x56] = true ∧
    codeOK 23298 [0xf3] = true := by decide +kernel

attribute [local irreducible] wadd wsub wand wmod wordAt cdword writeMem mstore wxor

set_option maxRecDepth 100000 in
theorem rsp0 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E sp0 (.running ⟨st, mem⟩, m) = (.running ⟨st, mstore mem 1024 0⟩, m') := ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rlh (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E lh (.running ⟨st, mem⟩, m) =
      (.running ⟨22298 :: (if (if wsub E.cdsize (wordAt mem 1024) < 136 then 1 else 0) = 0 then 1 else 0) ::
        wsub E.cdsize (wordAt mem 1024) :: st, writeMem mem 864 (cdBytes E (wordAt mem 1024) 136)⟩, m') := ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rlp1 (E : Env3) (r : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E lp1 (.running ⟨r :: st, mem⟩, m) = (.running ⟨wadd 864 r :: 31 :: st, mem⟩, m') := ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rlp2 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E lp2 (.running ⟨st, mem⟩, m) = (.running ⟨22300 :: st, mstore mem 968 (wxor 128 (wordAt mem 968))⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rct (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E ct (.running ⟨st, mem⟩, m) =
      (.running ⟨22868 :: (if wsub E.cdsize (wordAt mem 1024) < 136 then 1 else 0) :: wordAt mem 1024 :: st, mem⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rcn (E : Env3) (off : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E cn (.running ⟨off :: st, mem⟩, m) = (.running ⟨22252 :: st, mstore mem 1024 (wadd 136 off)⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rpop (E : Env3) (x : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E [Op.pop] (.running ⟨x :: st, mem⟩, m) = (.running ⟨st, mem⟩, m') := ⟨_, rfl⟩

theorem wsub800 (n : Nat) (hn : n < 2 ^ 256) (h : n ≠ 800) : wsub 800 n ≠ 0 := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt hn]
  intro h0
  obtain ⟨q, hq⟩ := Nat.dvd_of_mod_eq_zero h0
  rcases q with _ | _ | q
  · omega
  · omega
  · have : 2 ^ 256 * (q + 2) ≥ 2 * 2 ^ 256 := Nat.mul_le_mul_left (2 ^ 256) (show 2 ≤ q + 2 by omega)
    omega

theorem jd170 (E : Env3) (hE : HCode E jds170) (d : Nat) (h : d ∈ jds170 := by decide) : E.toEnv.jd d = true :=
  hE.jd d h

/-- **The dispatch, size not 800**: pc 0 to LOOP with the offset 0 stored at 1024. -/
theorem to_sponge (E : Env3) (hE : HCode E jds170) (hn : E.cdsize < 2 ^ 256) (h800 : E.cdsize ≠ 800)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, [], mem, rds⟩ buf ⟨22252, [], mstore mem 1024 0, rds⟩ buf := by
  have s := run_seg170 E hE 0 d0 ⟨kd0.1, kd0.2.1⟩ [] mem rds buf _ _ 8 (by rw [kd0.2.2]) (rd0 E [] mem)
  replace s := run_trans s (run_jumpi_yes E 8 22246 _ _ _ rds buf (codeOK_byte E jds170 hE 8 _ kb.1)
    (wsub800 E.cdsize hn h800) (jd170 E hE 22246))
  replace s := run_trans s (run_jumpdest E 22246 22247 rfl _ _ rds buf (codeOK_byte E jds170 hE 22246 _ kbytes.1))
  exact run_trans s (run_seg170 E hE 22247 sp0 ⟨ksp0.1, ksp0.2.1⟩ [] mem rds buf _ _ 22252 (by rw [ksp0.2.2])
    (rsp0 E [] mem))

theorem loop_head (E : Env3) (hE : HCode E jds170) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨22252, [], mem, rds⟩ buf
      ⟨22274, 22298 :: (if (if wsub E.cdsize (wordAt mem 1024) < 136 then 1 else 0) = 0 then 1 else 0) ::
        [wsub E.cdsize (wordAt mem 1024)], writeMem mem 864 (cdBytes E (wordAt mem 1024) 136), rds⟩ buf := by
  have s := run_jumpdest E 22252 22253 rfl [] mem rds buf (codeOK_byte E jds170 hE 22252 _ kbytes.2.1)
  exact run_trans s (run_seg170 E hE 22253 lh ⟨klh.1, klh.2.1⟩ [] mem rds buf _ _ 22274 (by rw [klh.2.2])
    (rlh E [] mem))

/-- **LOOP, full block.** -/
theorem loop_full (E : Env3) (hE : HCode E jds170) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : ¬ wsub E.cdsize (wordAt mem 1024) < 136) :
    Run E ⟨22252, [], mem, rds⟩ buf ⟨22300, [], writeMem mem 864 (cdBytes E (wordAt mem 1024) 136), rds⟩ buf := by
  have s := loop_head E hE mem rds buf
  replace s := run_trans s (run_jumpi_yes E 22274 22298 _ _ _ rds buf (codeOK_byte E jds170 hE 22274 _ kbytes.2.2.1)
    (by rw [if_neg h]; decide) (jd170 E hE 22298))
  replace s := run_trans s (run_jumpdest E 22298 22299 rfl _ _ rds buf (codeOK_byte E jds170 hE 22298 _ kbytes.2.2.2.1))
  exact run_trans s (run_seg170 E hE 22299 [Op.pop] ⟨kpop.1, kpop.2.1⟩ _ _ rds buf _ _ 22300 (by rw [kpop.2.2])
    (rpop E _ [] _))

/-- The memory of the last block: the copy, the suffix 0x1f at 864 + r, 0x80 XORed into byte 999. -/
def padM (M : Nat → Nat) (r : Nat) : Nat → Nat :=
  mstore (writeMem M (864 + r) [31]) 968 (wxor 128 (wordAt (writeMem M (864 + r) [31]) 968))

/-- **LOOP, last block.** -/
theorem loop_last (E : Env3) (hE : HCode E jds170) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : wsub E.cdsize (wordAt mem 1024) < 136) :
    Run E ⟨22252, [], mem, rds⟩ buf
      ⟨22300, [], padM (writeMem mem 864 (cdBytes E (wordAt mem 1024) 136)) (wsub E.cdsize (wordAt mem 1024)), rds⟩
      buf := by
  have s := loop_head E hE mem rds buf
  replace s := run_trans s (run_jumpi_no E 22274 22275 rfl _ _ _ _ rds buf (codeOK_byte E jds170 hE 22274 _ kbytes.2.2.1)
    (by rw [if_pos h]; decide))
  generalize writeMem mem 864 (cdBytes E (wordAt mem 1024) 136) = M2 at s
  generalize wsub E.cdsize (wordAt mem 1024) = r at s h
  replace s := run_trans s (run_seg170 E hE 22275 lp1 ⟨klp1.1, klp1.2.1⟩ _ _ rds buf _ _ 22282 (by rw [klp1.2.2])
    (rlp1 E r [] M2))
  replace s := run_trans s (run_mstore8 E 22282 22283 rfl _ _ _ _ rds buf (codeOK_byte E jds170 hE 22282 _ kbytes.2.2.2.2.1))
  have ea : wadd 864 r = 864 + r := by unfold wadd W; rw [Nat.mod_eq_of_lt (by omega)]
  rw [ea] at s
  replace s := run_trans s (run_seg170 E hE 22283 lp2 ⟨klp2.1, klp2.2.1⟩ _ _ rds buf _ _ 22297 (by rw [klp2.2.2])
    (rlp2 E [] _))
  exact run_trans s (run_jump E 22297 22300 _ _ rds buf (codeOK_byte E jds170 hE 22297 _ kbytes.2.2.2.2.2.1)
    (jd170 E hE 22300))

theorem cont_pre (E : Env3) (hE : HCode E jds170) (h800 : E.cdsize ≠ 800) (hn : E.cdsize < 2 ^ 256) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) :
    Run E ⟨22234, [], mem, rds⟩ buf
      ⟨22856, 22868 :: (if wsub E.cdsize (wordAt mem 1024) < 136 then 1 else 0) :: [wordAt mem 1024], mem, rds⟩ buf := by
  have s := run_seg170 E hE 22234 x0 ⟨kx0.1, kx0.2.1⟩ [] mem rds buf _ _ 22242 (by rw [kx0.2.2]) (rx0 E [] mem)
  replace s := run_trans s (run_jumpi_yes E 22242 22842 _ _ _ rds buf (codeOK_byte E jds170 hE 22242 _ kb.2.1)
    (wsub800 E.cdsize hn h800) (jd170 E hE 22842))
  replace s := run_trans s (run_jumpdest E 22842 22843 rfl _ _ rds buf (codeOK_byte E jds170 hE 22842 _ kbytes.2.2.2.2.2.2.1))
  exact run_trans s (run_seg170 E hE 22843 ct ⟨kct.1, kct.2.1⟩ [] mem rds buf _ _ 22856 (by rw [kct.2.2]) (rct E [] mem))

/-- **SPONGE_CONT, more blocks.** -/
theorem cont_next (E : Env3) (hE : HCode E jds170) (h800 : E.cdsize ≠ 800) (hn : E.cdsize < 2 ^ 256)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (h : ¬ wsub E.cdsize (wordAt mem 1024) < 136) :
    Run E ⟨22234, [], mem, rds⟩ buf ⟨22252, [], mstore mem 1024 (wadd 136 (wordAt mem 1024)), rds⟩ buf := by
  have s := cont_pre E hE h800 hn mem rds buf
  replace s := run_trans s (run_jumpi_no E 22856 22857 rfl _ _ _ _ rds buf
    (codeOK_byte E jds170 hE 22856 _ kbytes.2.2.2.2.2.2.2.1) (by rw [if_neg h]))
  replace s := run_trans s (run_seg170 E hE 22857 cn ⟨kcn.1, kcn.2.1⟩ _ mem rds buf _ _ 22867 (by rw [kcn.2.2])
    (rcn E _ [] mem))
  exact run_trans s (run_jump E 22867 22252 _ _ rds buf (codeOK_byte E jds170 hE 22867 _ kbytes.2.2.2.2.2.2.2.2.1)
    (jd170 E hE 22252))

/-- **SPONGE_CONT, last block absorbed.** -/
theorem cont_squeeze (E : Env3) (hE : HCode E jds170) (h800 : E.cdsize ≠ 800) (hn : E.cdsize < 2 ^ 256)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (h : wsub E.cdsize (wordAt mem 1024) < 136) :
    Run E ⟨22234, [], mem, rds⟩ buf ⟨22868, [wordAt mem 1024], mem, rds⟩ buf := by
  have s := cont_pre E hE h800 hn mem rds buf
  exact run_trans s (run_jumpi_yes E 22856 22868 _ _ _ rds buf
    (codeOK_byte E jds170 hE 22856 _ kbytes.2.2.2.2.2.2.2.1) (by rw [if_pos h]; decide) (jd170 E hE 22868))

end L12f
