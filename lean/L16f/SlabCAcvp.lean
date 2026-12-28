/- SPDX-License-Identifier: MIT
   L16f: the compact key contract of the ACVP ML-DSA-44 key of L5j (sring/key-s.mjs with SRING_SLAB=compact,
   `tools/l16f_gen.py --check`): its bytes `acvpCodeC` are the compact template with L16c's constants `acvpC`
   (`acvpC_code`), and as EVM code it returns L16a's `slabOut` for the key's constants `slabConst (fromNtt keyNtt)`
   (`acvpC_exec`, in a frame with the EVM's JUMPDEST analysis; `acvpC_exec_hj` with the 33 destinations as a
   hypothesis). -/
import L16f.SlabCJd
import L16f.SlabCAcvpA
import L16f.SlabCAcvpB
import L16f.Row
import L16c.SlabExecK
set_option autoImplicit false

namespace L16f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deep MLDSA.KS.Deploy L16c

theorem flat_split (A : List (List TI)) (a b : Nat) :
    (A.drop a).flatten = ((A.drop a).take b).flatten ++ (A.drop (a + b)).flatten := by
  rw [← List.flatten_append, ← List.drop_drop, List.take_append_drop]

theorem atoms_len : slabCAtoms.length = 110 := rfl

theorem flat_end : (slabCAtoms.drop 110).flatten = [] := by
  rw [List.drop_eq_nil_of_le (Nat.le_of_eq atoms_len)]; rfl

/-- **The bytes of the compiled compact key contract** (key-s.mjs on the ACVP key, without tr) are the compact
    template with the constants `acvpC`. -/
theorem acvpC_code : asmD (slabCProg.map (TI.inst acvpC)) = acvpCodeC := by
  have e : slabCProg = (slabCAtoms.drop 0).flatten := rfl
  rw [e, flat_split _ 0 14, flat_split _ 14 13, flat_split _ 27 13, flat_split _ 40 13, flat_split _ 53 13,
    flat_split _ 66 13, flat_split _ 79 13, flat_split _ 92 18, flat_end]
  simp only [List.map_append, asmD_append, acvp_ch0, acvp_ch1, acvp_ch2, acvp_ch3, acvp_ch4, acvp_ch5, acvp_ch6,
    acvp_ch7, List.append_nil]
  simp only [acvpCodeC, List.append_assoc]

theorem acvpC_len : acvpCodeC.length = 47659 := by decide +kernel

/-- The root contract of DFS44G3C for the ACVP key: the code, then tr (the same tr as L16c's inline contract);
    47,723 bytes, tr at 47,659 (L16d's ksz / kof of DFS44G3C). -/
theorem acvpC_root : (acvpCodeC ++ acvpTrC).length = 47723 ∧ acvpTrC = L16c.acvpTr := by
  constructor
  · rw [List.length_append, acvpC_len]; rfl
  · decide

/-- **The ACVP compact key contract on the EVM**, with the 33 destinations valid in the frame. -/
theorem acvpC_exec_hj (E : Env3) (hc : CodeAt E.toEnv.code 0 acvpCodeC) (hj : ∀ t ∈ slabCJD, E.toEnv.jd t = true)
    (mem : Nat → Nat) (rds msz : Nat) :
    ∃ (out : List Nat) (msz' : Nat), Reach3 E (.run ⟨0, [], mem, rds⟩, msz) (.ret out, msz') ∧ out.length = 8192 ∧
      ∀ i idx, i < 4 → idx < 64 →
        wordAt (fun a => out.getD a 0) (2048 * i + 32 * idx) =
          S16a.slabOut (Ecall E.toEnv.cd) (fun n i j => S16a.slabConst (S16a.fromNtt (keyNtt i j) n) n) i idx := by
  rw [← acvpC_code] at hc
  obtain ⟨out, msz', h1, h2, h3⟩ := slabC_exec E acvpC acvpC_lt hc hj mem rds msz
  refine ⟨out, msz', h1, h2, fun i idx hi hidx => ?_⟩
  rw [h3 i idx hi hidx]
  exact slabOut_congr _ _ _ (fun n i j hn hi hj => acvp_const n i j hn hi hj) i idx hi hidx

/-- **The ACVP compact key contract on the EVM**, in a frame whose `jd` is the JUMPDEST analysis of its code
    (the code at 0 is `acvpCodeC`; what follows, tr in the deployed contract, does not matter). -/
theorem acvpC_exec (E : Env3) (hc : CodeAt E.toEnv.code 0 acvpCodeC) (hJ : JdOK E) (mem : Nat → Nat) (rds msz : Nat) :
    ∃ (out : List Nat) (msz' : Nat), Reach3 E (.run ⟨0, [], mem, rds⟩, msz) (.ret out, msz') ∧ out.length = 8192 ∧
      ∀ i idx, i < 4 → idx < 64 →
        wordAt (fun a => out.getD a 0) (2048 * i + 32 * idx) =
          S16a.slabOut (Ecall E.toEnv.cd) (fun n i j => S16a.slabConst (S16a.fromNtt (keyHat L5j.K.keyLit i j) n) n)
            i idx := by
  have hc' := hc
  rw [← acvpC_code] at hc'
  exact acvpC_exec_hj E hc (slabC_jd E acvpC hc' hJ) mem rds msz

end L16f
