/- SPDX-License-Identifier: MIT
   L16c: the key contract (inline form) executed as EVM code (Evm3 with EIP-8024): from pc 0 with an empty stack
   it returns the 8192 bytes of `slab_returns`, for any key constants that fit their PUSH28. -/
import L16c.Slab
import L16c.SlabAcvp
set_option autoImplicit false

namespace L16c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deep MLDSA.KS.Inv

/-- The template without its final RETURN. -/
def slabPfx : List TI := slabPre ++ slabC0 ++ slabC1 ++ slabC2 ++ slabC3 ++ slabC4 ++ slabC5 ++ slabC6 ++ slabC7 ++
  [.d (.op (.push 2 8192)), .d (.op (.push 0 0))]

theorem slabProg_eq : slabProg = slabPfx ++ [.d (.op .ret)] := by
  simp only [slabProg, slabPfx, slabEnd, List.append_assoc, List.cons_append, List.nil_append]

theorem run_pfx (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) :
    runP cd (slabPfx.map (TI.inst C)) (.running ⟨[], m⟩) = .running ⟨0 :: 8192 :: resVals, memAfter C cd m 8⟩ := by
  simp only [slabPfx, List.map_append, runP_append]
  rw [run_pre]
  rw [show slabC0 = slabCls 0 from rfl, run_cls cd C 0 (by decide)]
  rw [show slabC1 = slabCls 1 from rfl, run_cls cd C 1 (by decide)]
  rw [show slabC2 = slabCls 2 from rfl, run_cls cd C 2 (by decide)]
  rw [show slabC3 = slabCls 3 from rfl, run_cls cd C 3 (by decide)]
  rw [show slabC4 = slabCls 4 from rfl, run_cls cd C 4 (by decide)]
  rw [show slabC5 = slabCls 5 from rfl, run_cls cd C 5 (by decide)]
  rw [show slabC6 = slabCls 6 from rfl, run_cls cd C 6 (by decide)]
  rw [show slabC7 = slabCls 7 from rfl, run_cls cd C 7 (by decide)]
  rfl

theorem slab_words (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (i idx : Nat) (hi : i < 4)
    (hidx : idx < 64) :
    wordAt (fun a => ((List.range 8192).map fun j => memAfter C cd m 8 (0 + j)).getD a 0) (2048 * i + 32 * idx) =
      S16a.slabOut (Ecall cd) C i idx := by
  have e1 : wordAt (fun a => ((List.range 8192).map fun j => memAfter C cd m 8 (0 + j)).getD a 0) (2048 * i + 32 * idx) =
      wordAt (memAfter C cd m 8) (2048 * i + 32 * idx) := by
    rw [wordAt_eq, wordAt_eq]
    apply wordN_congr
    intro k hk
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
    simp
  rw [e1, read_after cd C m _ (by omega) (by omega) 8 (by omega) (by omega)]
  congr 1
  · omega
  · omega

/-- The items other than key constants are allowed in a segment. -/
def tiOK : TI → Bool
  | .d x => okD x
  | .key _ _ _ => true

theorem pfx_ok : slabPfx.all tiOK = true := by decide +kernel

theorem inst_ok (C : Nat → Nat → Nat → Nat) (hC : ∀ n i j, C n i j < 256 ^ 28) (P : List TI) (h : P.all tiOK = true) :
    (P.map (TI.inst C)).all okD = true := by
  rw [List.all_map]
  apply List.all_eq_true.mpr
  intro t ht
  have := List.all_eq_true.mp h t ht
  cases t with
  | d x => exact this
  | key n i j =>
    show (Inv.plainB (.push 28 (C n i j)) && evm1B (.push 28 (C n i j))) = true
    simp only [Inv.plainB, evm1B, Bool.and_true, Bool.and_eq_true, decide_eq_true_eq]
    exact ⟨by decide, hC n i j⟩

/-- **The key contract as EVM code.** If the code at 0 is the template with constants C (each below 2^224),
    the execution from pc 0 with an empty stack returns 8192 bytes whose word 64 i + idx is
    `slabOut E C i idx` (E the calldata words). -/
theorem slab_exec (E : Env3) (C : Nat → Nat → Nat → Nat) (hC : ∀ n i j, C n i j < 256 ^ 28)
    (hc : CodeAt E.toEnv.code 0 (asmD (slabProg.map (TI.inst C)))) (mem : Nat → Nat) (rds msz : Nat) :
    ∃ (out : List Nat) (msz' : Nat), Reach3 E (.run ⟨0, [], mem, rds⟩, msz) (.ret out, msz') ∧ out.length = 8192 ∧
      ∀ i idx, i < 4 → idx < 64 →
        wordAt (fun a => out.getD a 0) (2048 * i + 32 * idx) = S16a.slabOut (Ecall E.toEnv.cd) C i idx := by
  rw [slabProg_eq, List.map_append, asmD_append] at hc
  have hc1 : CodeAt E.toEnv.code 0 (asmD (slabPfx.map (TI.inst C))) := by
    intro k hk
    rw [hc k (by simp; omega), List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hk]
  have hc2 : E.toEnv.code (asmD (slabPfx.map (TI.inst C))).length = 0xf3 := by
    have hl1 : (asmD (([TI.d (DOp.op Op.ret)] : List TI).map (TI.inst C))).length = 1 := rfl
    have := hc (asmD (slabPfx.map (TI.inst C))).length (by rw [List.length_append, hl1]; omega)
    rw [Nat.zero_add] at this
    rw [this, List.getD_eq_getElem?_getD, List.getElem?_append_right (Nat.le_refl _), Nat.sub_self]
    rfl
  obtain ⟨m1, h1⟩ := reach3_segP E _ (inst_ok C hC slabPfx pfx_ok) 0 [] mem rds msz _ _ hc1
    (run_pfx E.toEnv.cd C mem)
  rw [Nat.zero_add] at h1
  refine ⟨_, _, reach3_trans h1 (reach3_step (st3_return E _ 0 8192 resVals _ rds m1 hc2)), by simp [readMem], ?_⟩
  intro i idx hi hidx
  exact slab_words E.toEnv.cd C mem i idx hi hidx

end L16c
