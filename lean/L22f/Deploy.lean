/- SPDX-License-Identifier: MIT
   L22f: the deployment of the legacy ZKNOX_dilithium_sstore2 in the creation-frame model of L3 (`MLDSA.KS.Deploy`):
   the 26-byte constructor of tests/legacy/ZKNOX_dilithium_sstore2.bin (no constructor, no immutables; byte for byte
   the constructor of ZKNOX_ethdilithium with the runtime length 0x5a21 in place of 0x5ae1) returns the pinned runtime
   `legRt` when CALLVALUE is 0 and creates nothing (`deploy_returns`, `deploy_exists`); with a value it reverts.
   The proof is L19f/Deploy.lean's with the length changed. SSTORE2 (`sstore2Init`, `sstore2_code`) is
   L19f's, unchanged: setKey is the same Solidity function in both contracts. -/
import L22f.Image
import L3c.Ctor
set_option autoImplicit false
set_option linter.deprecated false

namespace L22f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy
open L3c (step_jumpi)

/-! ## The deployment of the contract -/

/-- The runtime as a byte list. -/
def legRt : List Nat := (List.range legLen).map legByte

/-- The creation code (tests/legacy/ZKNOX_dilithium_sstore2.bin): the 26-byte constructor, then the runtime; 0 past it. -/
def legInit (p : Nat) : Nat := if p < 26 then legCtor.getD p 0 else if p < 26 + legLen then legByte (p - 26) else 0

def ldm1 : Nat → Nat := writeMem (fun _ => 0) 0x40 (be32 0x80)
def ldm2 : Nat → Nat := writeMem ldm1 0x80 (codeBytes legInit 0x1a 0x5a21)

theorem legLen_eq : legLen = 0x5a21 := rfl

theorem run_ret (size self : Nat) (ch : Nat → Nat) (kec : List Nat → Nat)
    (cr : Nat → List Nat → Option (Nat × List Nat)) :
    Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ Deploy.start (.ret (readMem ldm2 0x80 0x5a21) []) := by
  have s0 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨0, [], fun _ => 0, []⟩) (.run ⟨2, [0x80], fun _ => 0, []⟩) := reach_step rfl
  have s1 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨2, [0x80], fun _ => 0, []⟩) (.run ⟨3, [0x80, 0x80], fun _ => 0, []⟩) := reach_step rfl
  have s2 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨3, [0x80, 0x80], fun _ => 0, []⟩) (.run ⟨5, [0x40, 0x80, 0x80], fun _ => 0, []⟩) := reach_step rfl
  have s3 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨5, [0x40, 0x80, 0x80], fun _ => 0, []⟩) (.run ⟨6, [0x80], ldm1, []⟩) := reach_step rfl
  have s4 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨6, [0x80], ldm1, []⟩) (.run ⟨7, [0, 0x80], ldm1, []⟩) := reach_step rfl
  have s5 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨7, [0, 0x80], ldm1, []⟩) (.run ⟨9, [0x15, 0, 0x80], ldm1, []⟩) := reach_step rfl
  have s6 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨9, [0x15, 0, 0x80], ldm1, []⟩) (.run ⟨10, [0x80], ldm1, []⟩) := reach_step rfl
  have s7 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨10, [0x80], ldm1, []⟩) (.run ⟨13, [0x5a21, 0x80], ldm1, []⟩) := reach_step rfl
  have s8 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨13, [0x5a21, 0x80], ldm1, []⟩) (.run ⟨14, [0x80, 0x5a21], ldm1, []⟩) := reach_step rfl
  have s9 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨14, [0x80, 0x5a21], ldm1, []⟩) (.run ⟨15, [0x5a21, 0x80, 0x5a21], ldm1, []⟩) := reach_step rfl
  have s10 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨15, [0x5a21, 0x80, 0x5a21], ldm1, []⟩) (.run ⟨18, [0x1a, 0x5a21, 0x80, 0x5a21], ldm1, []⟩) := reach_step rfl
  have s11 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨18, [0x1a, 0x5a21, 0x80, 0x5a21], ldm1, []⟩) (.run ⟨19, [0x80, 0x1a, 0x5a21, 0x80, 0x5a21], ldm1, []⟩) := reach_step rfl
  have s12 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨19, [0x80, 0x1a, 0x5a21, 0x80, 0x5a21], ldm1, []⟩) (.run ⟨20, [0x80, 0x5a21], ldm2, []⟩) := reach_step rfl
  have s13 : Reach FI ⟨legInit, size, self, 0, ch, kec, cr⟩ (.run ⟨20, [0x80, 0x5a21], ldm2, []⟩) (.ret (readMem ldm2 0x80 0x5a21) []) := reach_step rfl
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5
    (reach_trans s6 (reach_trans s7 (reach_trans s8 (reach_trans s9 (reach_trans s10 (reach_trans s11
    (reach_trans s12 s13))))))))))))

theorem run_rev (size self v : Nat) (hv : v ≠ 0) (ch : Nat → Nat) (kec : List Nat → Nat)
    (cr : Nat → List Nat → Option (Nat × List Nat)) :
    Reach FI ⟨legInit, size, self, v, ch, kec, cr⟩ Deploy.start (.rev []) := by
  obtain ⟨w, rfl⟩ := Nat.exists_eq_succ_of_ne_zero hv
  have hj : isJD legInit 0x15 = true := by decide +kernel
  have s0 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨0, [], fun _ => 0, []⟩) (.run ⟨2, [0x80], fun _ => 0, []⟩) := reach_step rfl
  have s1 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨2, [0x80], fun _ => 0, []⟩) (.run ⟨3, [0x80, 0x80], fun _ => 0, []⟩) := reach_step rfl
  have s2 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨3, [0x80, 0x80], fun _ => 0, []⟩) (.run ⟨5, [0x40, 0x80, 0x80], fun _ => 0, []⟩) := reach_step rfl
  have s3 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨5, [0x40, 0x80, 0x80], fun _ => 0, []⟩) (.run ⟨6, [0x80], ldm1, []⟩) := reach_step rfl
  have s4 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨6, [0x80], ldm1, []⟩) (.run ⟨7, [w + 1, 0x80], ldm1, []⟩) := reach_step rfl
  have s5 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨7, [w + 1, 0x80], ldm1, []⟩) (.run ⟨9, [0x15, w + 1, 0x80], ldm1, []⟩) := reach_step rfl
  have e6 := step_jumpi ⟨legInit, size, self, w + 1, ch, kec, cr⟩ 9 0x15 (w + 1) [0x80] ldm1 [] (show legInit 9 = 0x57 by decide)
  have s6 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨9, [0x15, w + 1, 0x80], ldm1, []⟩) (.run ⟨0x15, [0x80], ldm1, []⟩) := reach_step (by dsimp only at e6; rw [e6, if_neg (Nat.succ_ne_zero w), if_pos hj])
  have s7 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨0x15, [0x80], ldm1, []⟩) (.run ⟨0x16, [0x80], ldm1, []⟩) := reach_step rfl
  have s8 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨0x16, [0x80], ldm1, []⟩) (.run ⟨0x17, [0, 0x80], ldm1, []⟩) := reach_step rfl
  have s9 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨0x17, [0, 0x80], ldm1, []⟩) (.run ⟨0x18, [0, 0, 0x80], ldm1, []⟩) := reach_step rfl
  have s10 : Reach FI ⟨legInit, size, self, w + 1, ch, kec, cr⟩ (.run ⟨0x18, [0, 0, 0x80], ldm1, []⟩) (.rev []) := reach_step rfl
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5
    (reach_trans s6 (reach_trans s7 (reach_trans s8 (reach_trans s9 s10)))))))))

theorem out_eq : readMem ldm2 0x80 0x5a21 = legRt := by
  unfold readMem legRt ldm2
  rw [← legLen_eq]
  apply List.map_congr_left
  intro i hi
  rw [List.mem_range] at hi
  unfold writeMem codeBytes
  rw [if_pos (by simp; omega), show 0x80 + i - 0x80 = i by omega, List.getD_eq_getElem?_getD, List.getElem?_map,
    List.getElem?_range hi]
  simp only [Option.map_some, Option.getD_some]
  unfold legInit
  rw [if_neg (by omega), if_pos (by omega), show 0x1a + i - 26 = i by omega]

/-- **The deployment of ZKNOX_dilithium_sstore2**: a creation frame running the creation code returns only with
    CALLVALUE 0, creates nothing and returns the pinned runtime. -/
theorem deploy_returns (C : Ctx) (hc : C.code = legInit) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) : C.value = 0 ∧ made = [] ∧ out = legRt := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  simp only at hc
  subst hc
  by_cases hv : value = 0
  · subst hv
    have h := L3c.returns_of_reach _ out made _ (run_ret size self ch kec cr) trivial hret
    injection h with h1 h2
    exact ⟨rfl, h2.symm, h1 ▸ out_eq⟩
  · have h := L3c.returns_of_reach _ out made _ (run_rev size self value hv ch kec cr) trivial hret
    cases h

theorem deploy_exists (C : Ctx) (hc : C.code = legInit) (hv : C.value = 0) : Returns C legRt [] := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  simp only at hc hv
  subst hc hv
  obtain ⟨n, hn⟩ := run_ret size self ch kec cr
  exact ⟨n, by rw [hn, ← out_eq]⟩

end L22f
