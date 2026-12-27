/- SPDX-License-Identifier: MIT
   L17c: the generic ML-DSA-44 forward kernel on one polynomial of the response (tests/generic/forward44.hex).

   Byte comparison (kernel-checked below, `resp_bytes`, `body_bytes`):
   * [0, 8): the size test CALLDATASIZE 582 XOR, PUSH2 19521 (the next size test), JUMPI at 8;
   * [9, 4212): L5e's decoder `dec44B` of DFQ44X2 (runtime [1019, 5222)): 256 fields of 18 bits, KS's body
     words, the range accumulator;
   * PUSH2 19512 (the rejection here), JUMPI at 4215, JUMPDEST 4216;
   * [4217, 19511): L12e's NTT body of the generic ML-DSA-65 forward kernel (`bodyOps65 ++ retPre65`,
     forward65 [3821, 19115), moved by +396), RETURN(8, 3080) at 19511; the rejection MSTORE(0,1) RETURN(0,32)
     at [19512, 19521).

   * `fwd44_resp`: on 582 bytes of calldata (zero beyond), the kernel returns `fwdOut` (L12e) of nist-lean's forward
     NTT of the decoded coefficients `zcoef44` (2^17 − field mod q) when every field is in range (`ZRange44`,
     the ML-DSA-44 response bound of L5e), the word 1 otherwise.
   * `FwdSpec44` (the shape of L12g's `FwdSpec65`, 582-byte calls, output contract `FwdOut65`) and `fwdSpec44`:
     it holds. -/
import L17c.FwdCode44
import L5e.Kernel44
import L12e.Kernel
import L12h.Discharge
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.L5e
open MLDSA.KS.Inv (eqNL eqNL_eq)
open MLDSA.KS.Dec (rejectOps reject_run reject_bytes wsub_lt push_plain push_run asm_length)

/-- The size test of the response mode: CALLDATASIZE, 582, XOR, PUSH2 19521. -/
def entF44 : List Op := [.other 0x36, .push 2 582, .xor, .push 2 19521]

theorem entF44_run (E : Env3) (S : List Nat) (mem : Nat → Nat) :
    run1 E entF44 (.running ⟨S, mem⟩, 0) = (.running ⟨19521 :: wxor 582 E.cdsize :: S, mem⟩, 0) := rfl

set_option maxRecDepth 1000000 in
theorem resp_bytes : fwdSlice44 0 ((assemble entF44).map UInt8.toNat) = true ∧ fwdSlice44 8 [0x57] = true ∧
    fwdSlice44 9 dec44B = true ∧ fwdSlice44 4212 ((assemble [Op.push 2 19512]).map UInt8.toNat) = true ∧
    fwdSlice44 4215 [0x57] = true ∧ fwdSlice44 4216 [0x5b] = true ∧ 4216 ∈ fwd44JD ∧
    fwdSlice44 19512 [0x5b] = true ∧ 19512 ∈ fwd44JD ∧
    fwdSlice44 19513 ((assemble rejectOps).map UInt8.toNat) = true ∧ fwdSlice44 19520 [0xf3] = true := by
  decide +kernel

/-! ### The NTT body: forward65's, moved by +396 -/

theorem fwdSlice_append : ∀ (A B : List Nat) (pc : Nat),
    L12d.fwdSlice pc (A ++ B) = (L12d.fwdSlice pc A && L12d.fwdSlice (pc + A.length) B)
  | [], B, pc => by simp [L12d.fwdSlice]
  | a :: A, B, pc => by
    simp only [List.cons_append, L12d.fwdSlice, fwdSlice_append A B (pc + 1), List.length_cons, Bool.and_assoc]
    rw [show pc + 1 + A.length = pc + (A.length + 1) by omega]

theorem opsAt_slice : ∀ (P : List Op) (pc e : Nat), L12e.opsAt pc P = some e →
    L12d.fwdSlice pc ((assemble P).map UInt8.toNat) = true ∧ pc + (assemble P).length = e
  | [], pc, e, h => by
    simp only [L12e.opsAt, Option.some.injEq] at h
    subst h
    exact ⟨by simp [assemble, L12d.fwdSlice], by simp [assemble]⟩
  | op :: P, pc, e, h => by
    simp only [L12e.opsAt] at h
    split at h
    · rename_i hs
      obtain ⟨h1, h2⟩ := opsAt_slice P _ e h
      have ha : assemble (op :: P) = enc op ++ assemble P := by simp [assemble, List.flatMap_cons]
      rw [ha, List.map_append, fwdSlice_append, hs, List.length_map, h1, List.length_append]
      exact ⟨rfl, by omega⟩
    · cases h

/-- Byte a + i of a big-endian image N of length L, from the slice [a, a + n). -/
theorem byte_slice (N L a n i : Nat) (hi : i < n) (hn : a + n ≤ L) :
    N / 256 ^ (L - 1 - (a + i)) % 256 = N / 256 ^ (L - (a + n)) % 256 ^ n / 256 ^ (n - 1 - i) % 256 := by
  have e1 : L - 1 - (a + i) = (L - (a + n)) + (n - 1 - i) := by omega
  have e2 : (256:Nat) ^ n = 256 ^ (n - 1 - i) * 256 ^ (i + 1) := by rw [← Nat.pow_add]; congr 1; omega
  rw [e1, Nat.pow_add, ← Nat.div_div_eq_div_mul, e2, Nat.mod_mul_right_div_self,
    Nat.mod_mod_of_dvd _ (Nat.pow_dvd_pow 256 (by omega : 1 ≤ i + 1) |> fun h => by simpa using h)]

theorem slice_eq : fwd44N / 256 ^ (fwd44Len - (4217 + 15294)) % 256 ^ 15294 =
    L12d.fwd65N / 256 ^ (L12d.fwd65Len - (3821 + 15294)) % 256 ^ 15294 := by decide +kernel

theorem body_byte (i : Nat) (hi : i < 15294) : fwd44Byte (4217 + i) = L12d.fwd65Byte (3821 + i) := by
  unfold fwd44Byte L12d.fwd65Byte
  rw [if_pos (by unfold fwd44Len; omega), if_pos (by unfold L12d.fwd65Len; omega),
    byte_slice _ _ 4217 15294 i hi (by unfold fwd44Len; omega),
    byte_slice _ _ 3821 15294 i hi (by unfold L12d.fwd65Len; omega), slice_eq]

theorem body_codeAt {E : Env3} (F : FwdCode44 E) :
    CodeAt E.toEnv.code 4217 ((assemble (L12e.bodyOps65 ++ L12e.retPre65)).map UInt8.toNat) ∧
      4217 + (assemble (L12e.bodyOps65 ++ L12e.retPre65)).length = 19511 := by
  obtain ⟨hops, -, -, -⟩ := L12e.body_code65
  obtain ⟨hs, hl⟩ := opsAt_slice _ 3821 19115 hops
  refine ⟨fun i hi => ?_, by omega⟩
  rw [List.length_map] at hi
  obtain ⟨-, hb⟩ := L12d.fwdSlice_get _ 3821 hs i (by rw [List.length_map]; exact hi)
  have := F.code (4217 + i) (by unfold fwd44Code; simp; unfold fwd44Len; omega)
  rw [Nat.zero_add] at this
  rw [this, fwd44Code_getD _ (by unfold fwd44Len; omega), body_byte i (by omega), hb]

theorem ret_byte : fwdSlice44 19511 [0xf3] = true := by decide +kernel

/-- **The NTT body of the generic ML-DSA-44 forward kernel** (L12e's body at 4216), on KS's body hypotheses. -/
theorem fwd44_body (E : Env3) (F : FwdCode44 E) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (u : Nat → Nat)
    (v : Nat → Nat → Int) (hw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) = inWordOf v n)
    (hb : ∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ v n i ∧ v n i ≤ hiRow.getD (n / 8) 0)
    (hu : ∀ n, n < 64 → ∀ i, i < 4 → v n i % 8380417 = (u (4 * n + i) : Int) % 8380417) :
    Reach E.toEnv (.run ⟨4216, S, mem, rds⟩) (.ret (L12e.fwdOut fun k => (transformE false u).getD k 0)) := by
  obtain ⟨c', hrun, hout⟩ := L12e.body65 E.toEnv.cd ⟨[], mem⟩ u v rfl hw hb hu
  obtain ⟨st', mem'⟩ := c'
  have hrun' := Inv.run_ext E.toEnv.cd L12e.bodyOps65 [] S mem st' mem' hrun
  have hfull : run E.toEnv.cd (L12e.bodyOps65 ++ L12e.retPre65) (.running ⟨S, mem⟩) =
      .running ⟨8 :: 3080 :: (st' ++ S), mem'⟩ := by
    rw [run_append, show run E.toEnv.cd L12e.bodyOps65 (.running ⟨S, mem⟩) = .running ⟨st' ++ S, mem'⟩ from hrun']
    exact L12e.run_retPre _ _ _
  obtain ⟨-, hseg, -, -⟩ := L12e.body_code65
  obtain ⟨hc, hlen⟩ := body_codeAt F
  obtain ⟨-, -, -, -, -, hj, -⟩ := resp_bytes
  have s0 := reach_step (st_jumpdest E.toEnv 4216 S mem rds (F.byte _ _ hj))
  have s1 := reach_seg E.toEnv (L12e.bodyOps65 ++ L12e.retPre65) (segOK_sound _ hseg) (4216 + 1) S mem rds _ _ hc hfull
  rw [show 4216 + 1 + (assemble (L12e.bodyOps65 ++ L12e.retPre65)).length = 19511 by omega] at s1
  have s2 := reach_step (st_return E.toEnv 19511 8 3080 (st' ++ S) mem' rds (F.byte _ _ ret_byte))
  have e : readMem mem' 8 3080 = L12e.fwdOut fun k => (transformE false u).getD k 0 := hout
  rw [e] at s2
  exact reach_trans s0 (reach_trans s1 s2)

end L17c
