/- SPDX-License-Identifier: MIT
   L12f: the generic helper on 800 bytes (the raw permutation): in a frame running the image whose calldata is the
   encoding of 25 lanes (`encState S`, each lane below 2^64), the run from pc 0 returns `encState (keccakF S)`.

   pc 0: CALLDATASIZE, PUSH2 800, SUB, PUSH2 SPONGE, JUMPI (not taken); pc 9: CALLDATACOPY of the 800 bytes to
   memory 0, MSTORE of 0 at 1024; BODY (18) to 22234 (`core170`); pc 22234: the same test (not taken), then
   CALLDATASIZE, PUSH0, RETURN of memory [0, 800). -/
import L12f.Mem170

set_option autoImplicit false

namespace L12f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Helper MLDSA.KS.Host MLDSA.KS.Q

def d0 : List Op := [.other 54, .push 2 800, .sub, .push 2 22246]
def c9 : List Op := [.other 54, .push 0 0, .push 0 0, .other 55, .push 0 0, .push 2 1024, .mstore]
def x0 : List Op := [.other 54, .push 2 800, .sub, .push 2 22842]
def x1 : List Op := [.other 54, .push 0 0]

theorem kd0 : codeOK 0 ((assemble d0).map UInt8.toNat) = true ∧ seg3OK d0 = true ∧ (assemble d0).length = 8 := by
  decide +kernel
theorem kc9 : codeOK 9 ((assemble c9).map UInt8.toNat) = true ∧ seg3OK c9 = true ∧ (assemble c9).length = 9 := by
  decide +kernel
theorem kx0 : codeOK 22234 ((assemble x0).map UInt8.toNat) = true ∧ seg3OK x0 = true ∧ (assemble x0).length = 8 := by
  decide +kernel
theorem kx1 : codeOK 22243 ((assemble x1).map UInt8.toNat) = true ∧ seg3OK x1 = true ∧ (assemble x1).length = 2 := by
  decide +kernel
theorem kb : codeOK 8 [0x57] = true ∧ codeOK 22242 [0x57] = true ∧ codeOK 22245 [0xf3] = true := by decide +kernel

section
attribute [local irreducible] wadd wsub wand wmod wordAt cdword writeMem mstore

set_option maxRecDepth 100000 in
theorem rd0 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E d0 (.running ⟨st, mem⟩, m) = (.running ⟨22246 :: wsub 800 E.cdsize :: st, mem⟩, m') := ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rc9 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E c9 (.running ⟨st, mem⟩, m) = (.running ⟨st, mstore (writeMem mem 0 (cdBytes E 0 E.cdsize)) 1024 0⟩, m') :=
  ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rx0 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E x0 (.running ⟨st, mem⟩, m) = (.running ⟨22842 :: wsub 800 E.cdsize :: st, mem⟩, m') := ⟨_, rfl⟩

set_option maxRecDepth 100000 in
theorem rx1 (E : Env3) (st : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E x1 (.running ⟨st, mem⟩, m) = (.running ⟨0 :: E.cdsize :: st, mem⟩, m') := ⟨_, rfl⟩
end

theorem wsub_self (n : Nat) (hn : n < 2 ^ 256) : wsub n n = 0 := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt hn, show n + (2 ^ 256 - n) = 2 ^ 256 by omega, Nat.mod_self]

/-- The calldata of the 800-byte call is its input. -/
theorem cdBytes_enc (E : Env3) (S : Nat → Nat) (hcd : E.toEnv.cd = cdOfL (encState S)) :
    cdBytes E 0 800 = encState S := by
  unfold cdBytes
  apply List.ext_getElem (by simp [encState_length])
  intro i h1 h2
  simp only [List.getElem_map, List.getElem_range, Nat.zero_add, hcd, cdOfL]
  rw [UInt8.toNat_ofNat', List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2, Option.getD_some]
  exact Nat.mod_eq_of_lt (encState_lt S _ (List.getElem_mem _))

/-- The run of the raw path to the end of the rounds, for any memory at the start. -/
theorem raw_body (E : Env3) (hE : HCode E jds170) (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64)
    (hcd : E.toEnv.cd = cdOfL (encState S)) (hsz : E.cdsize = 800) (mem : Nat → Nat) (hm : ∀ a, mem a < 256)
    (rds : Nat) (buf : List Nat) :
    ∃ mem', (∀ l, l < 25 → wordAt mem' (32 * l) = keccakF S l) ∧ (∀ a, mem' a < 256) ∧
      Run E ⟨0, [], mem, rds⟩ buf ⟨22234, [], mem', rds⟩ buf := by
  have hz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0 := by
    intro i hi
    rw [hcd]
    unfold cdOfL
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [encState_length]; omega)]
    rfl
  -- pc 0 to 18
  have s := run_seg170 E hE 0 d0 ⟨kd0.1, kd0.2.1⟩ [] mem rds buf _ _ 8 (by rw [kd0.2.2]) (rd0 E [] mem)
  replace s := run_trans s (run_jumpi_no E 8 9 rfl _ _ _ _ rds buf (codeOK_byte E jds170 hE 8 _ kb.1)
    (by rw [hsz]; exact wsub_self 800 (by decide)))
  replace s := run_trans s (run_seg170 E hE 9 c9 ⟨kc9.1, kc9.2.1⟩ [] mem rds buf _ _ 18 (by rw [kc9.2.2])
    (rc9 E [] mem))
  rw [hsz, cdBytes_enc E S hcd] at s
  generalize hM1 : mstore (writeMem mem 0 (encState S)) 1024 0 = M1 at s
  have hM1b : ∀ a, M1 a < 256 := by
    intro a; rw [← hM1]
    exact mstore_lt _ _ _ _ (writeMem_lt mem hm 0 _ (encState_lt S) a)
  have hS' : ∀ i, (fun i => if i < 25 then S i else 0) i < 2 ^ 256 := by
    intro i
    show (if i < 25 then S i else 0) < 2 ^ 256
    split
    · exact Nat.lt_trans (hS i (by assumption)) (by decide)
    · decide
  have he : encState S = encState (fun i => if i < 25 then S i else 0) :=
    encState_congr _ _ (fun l hl => by simp [hl])
  have hl1 : ∀ l, l < 25 → wordAt M1 (32 * l) = S l := by
    intro l hl
    have := stAt_write mem 0 _ hS' l hl
    rw [← he, Nat.zero_add, if_pos hl] at this
    rw [← hM1, ← this]
    apply word_congr
    intro j hj
    rw [mstore_out _ _ _ _ (by omega)]
  -- the core
  let G : Nat → Nat := fun L => chunkAt M1 (1024 + 8 * (L - 60))
  have ho : ∀ a : Array UInt64, OffOf (extL a G) M1 := by
    intro a j hj
    rw [extL_hi _ _ _ (by omega)]
    show chunkAt M1 (1024 + 8 * (60 + j - 60)) = _
    rw [show 60 + j - 60 = j by omega]
  have hm1 : MemOK (ρA (extL (a0Of S) G)) M1 memClean := by
    refine memClean_of _ M1 hM1b (fun l hl => ⟨?_, ?_⟩) (ho _)
    · rw [hl1 l hl, extL_lo _ _ _ hl]
      exact (lanes_a0 S hS l hl).symm
    · rw [extL_lo _ _ _ hl]; exact UInt64.toNat_lt _
  obtain ⟨M2, hm2, r2⟩ := core170 (a0Of S) G E hE hz rds buf M1 hm1
  obtain ⟨hl2, -⟩ := memClean_out _ M2 M1 hM1b (fun l hl => by rw [extL_lo _ _ _ hl]; exact UInt64.toNat_lt _)
    (ho _) hm2
  refine ⟨M2, fun l hl => ?_, hm2.1, run_trans s r2⟩
  rw [hl2 l hl, extL_lo _ _ _ hl]
  exact lanes_fin S l

/-- **The generic helper on 800 bytes.** -/
theorem helper170_raw (E : Env3) (hE : HCode E jds170) (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64)
    (hcd : E.toEnv.cd = cdOfL (encState S)) (hsz : E.cdsize = 800) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (encState (keccakF S))) := by
  obtain ⟨M2, hl, hb, r⟩ := raw_body E hE S hS hcd hsz (fun _ => 0) (fun _ => by decide) rds buf
  have s := run_trans r (run_seg170 E hE 22234 x0 ⟨kx0.1, kx0.2.1⟩ [] M2 rds buf _ _ 22242 (by rw [kx0.2.2])
    (rx0 E [] M2))
  replace s := run_trans s (run_jumpi_no E 22242 22243 rfl _ _ _ _ rds buf (codeOK_byte E jds170 hE 22242 _ kb.2.1)
    (by rw [hsz]; exact wsub_self 800 (by decide)))
  replace s := run_trans s (run_seg170 E hE 22243 x1 ⟨kx1.1, kx1.2.1⟩ [] M2 rds buf _ _ 22245 (by rw [kx1.2.2])
    (rx1 E [] M2))
  have e : readMem M2 0 800 = encState (keccakF S) :=
    stAt_read M2 hb 0 (keccakF S) (fun i hi => by rw [Nat.zero_add]; exact hl i hi)
  rw [← e, ← hsz]
  exact run_end s (end_return E 22245 0 E.cdsize [] M2 rds buf (codeOK_byte E jds170 hE 22245 _ kb.2.2))

end L12f
