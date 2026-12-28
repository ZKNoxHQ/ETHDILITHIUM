/- SPDX-License-Identifier: MIT
   Non-vacuity of the hypothesis structures introduced by L5k.

   - code87_nonvacuous: one environment whose code holds the host of DFQ87X2 (`HostCode87`, its nine
     immutables and eleven regions, including the challenge stage and the two filter loops), the glue
     and the inverse kernel of the tail at 15507 / 16187 with their jump destinations: the code fields
     of `HostEnv87` hold together.
   - kernelCode87_nonvacuous: `KernelCode87` holds for the runtime frame of L5g (`env3Rt87`).
   - b1_ok / b2_ok (Loop87) are instances of `BOKc87`; `xof87_fips` (Nist87) is an instance of `XofOf87`.
   - `Hint87Spec` (Decode87) is the statement of `L5i.dfq87x2_hints_noble` (lot L5i), see REPORT. -/
import L5k.Nist87
import L5f.Witness44
import L5g.Witness87

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.H44 (codeOf codeOf_at p32)

/-- The regions of DFQ87X2 that L5k and L5d read, with immutables impl = 0, helper = 1, hash = 2, fw = 3
    and the terminal T = 4. -/
def regs87 : List (Nat × List Nat) :=
  [(0, p32 0), (33, hA), (152, p32 1), (448, p32 2), (481, p32 1), (672, hB), (766, p32 2), (799, p32 1),
   (832, hC), (833, hD), (15507, L5d.glueB87), (16187, L5d.invCode87 L5d.ZS87), (21542, hE), (22021, p32 1),
   (22054, p32 3), (22087, hF), (22310, hS), (22420, p32 4), (22453, hT), (22504, hU), (22977, hO), (23108, hL)]

set_option maxRecDepth 100000 in
theorem regs87_disj : regs87.Pairwise H44.Disj := by decide +kernel

def env87C : Env3 where
  toEnv := { code := codeOf regs87, jd := fun _ => true, cd := fun _ => 0, gas := 0, call := fun _ _ => none }
  cdsize := 0
  self := 0

theorem at87 (k b : Nat) (L : List Nat) (h : regs87[k]? = some (b, L)) : CodeAt env87C.toEnv.code b L :=
  codeOf_at regs87 k b L h regs87_disj

/-- The code fields of `HostEnv87` hold together in one environment. -/
theorem code87_nonvacuous :
    HostCode87 env87C 0 1 2 3 4 ∧ CodeAt env87C.toEnv.code 15507 L5d.glueB87 ∧
      CodeAt env87C.toEnv.code 16187 (L5d.invCode87 L5d.ZS87) ∧
      (∀ t ∈ L5d.jd87, env87C.toEnv.jd t = true) ∧
      LoopAt87 env87C B1 23112 ∧ LoopAt87 env87C B2 23319 := by
  have C : HostCode87 env87C 0 1 2 3 4 :=
    ⟨by decide, by decide, by decide, by decide, by decide, at87 0 _ _ rfl, at87 2 _ _ rfl, at87 3 _ _ rfl,
      at87 4 _ _ rfl, at87 6 _ _ rfl, at87 7 _ _ rfl, at87 13 _ _ rfl, at87 14 _ _ rfl, at87 17 _ _ rfl,
      at87 1 _ _ rfl, at87 5 _ _ rfl, at87 8 _ _ rfl, at87 9 _ _ rfl, at87 12 _ _ rfl, at87 15 _ _ rfl,
      at87 16 _ _ rfl, at87 18 _ _ rfl, at87 19 _ _ rfl, at87 20 _ _ rfl, at87 21 _ _ rfl, fun _ _ => rfl, rfl⟩
  exact ⟨C, at87 10 _ _ rfl, at87 11 _ _ rfl, fun _ _ => rfl, loop1_87 _ C.l C.jd, loop2_87 _ C.l C.jd⟩

/-- `KernelCode87` holds for the runtime frame of L5g (`env3Rt87`), for any calldata. -/
theorem kernelCode87_nonvacuous (s : Nat) (hs : s < 2^256) (cd : Nat → UInt8) (n : Nat) :
    KernelCode87 (L5g.env3Rt87 s cd n) :=
  ⟨(L5g.disp87_kern87_nonvacuous s hs cd n).1, (L5g.disp87_kern87_nonvacuous s hs cd n).2, rfl, rfl,
    fun _ _ => rfl⟩

end MLDSA.KS.H87
