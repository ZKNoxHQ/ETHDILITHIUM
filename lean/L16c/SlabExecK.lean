/- SPDX-License-Identifier: MIT
   L16c: the ACVP key contract bytes (`acvpCode`, equal to the key compiler output), as EVM code,
   return L16a's `slabOut` with the constants `slabConst (fromNtt keyNtt)` of L5j's key. -/
import L16c.SlabExec
import L16c.SlabKey
set_option autoImplicit false

namespace L16c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deep MLDSA.KS.Inv

theorem acvpTab_lt : acvpTab.all (· < 256 ^ 28) = true := by decide +kernel

theorem acvpC_lt (n i j : Nat) : acvpC n i j < 256 ^ 28 := by
  unfold acvpC
  rw [List.getD_eq_getElem?_getD]
  rcases h : acvpTab[20 * n + 5 * i + j]? with _ | v
  · simp
  · have hm := List.mem_of_getElem? h
    have := List.all_eq_true.mp acvpTab_lt v hm
    simpa using this

/-- **The ACVP key contract on the EVM.** Code `acvpCode` at 0 (the key compiler output for the ACVP
    ML-DSA-44 key, `--check`ed byte for byte), run from pc 0 with an empty stack, returns 8192 bytes whose
    word 64 i + idx is L16a's `slabOut` for the key's constants. -/
theorem acvp_exec (E : Env3) (hc : CodeAt E.toEnv.code 0 acvpCode) (mem : Nat → Nat) (rds msz : Nat) :
    ∃ (out : List Nat) (msz' : Nat), Reach3 E (.run ⟨0, [], mem, rds⟩, msz) (.ret out, msz') ∧ out.length = 8192 ∧
      ∀ i idx, i < 4 → idx < 64 →
        wordAt (fun a => out.getD a 0) (2048 * i + 32 * idx) =
          S16a.slabOut (Ecall E.toEnv.cd) (fun n i j => S16a.slabConst (S16a.fromNtt (keyNtt i j) n) n) i idx := by
  rw [← acvp_code] at hc
  obtain ⟨out, msz', h1, h2, h3⟩ := slab_exec E acvpC acvpC_lt hc mem rds msz
  refine ⟨out, msz', h1, h2, fun i idx hi hidx => ?_⟩
  rw [h3 i idx hi hidx]
  exact slabOut_congr _ _ _ (fun n i j hn hi hj => acvp_const n i j hn hi hj) i idx hi hidx

end L16c
