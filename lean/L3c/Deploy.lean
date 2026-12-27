/- SPDX-License-Identifier: MIT
   L3c: the deployment of DFQ65G2 and DFQ65G3, from the constructor in their init code.

   `CtorCtxG C init`: the creation frame runs the init code of the artifact, at an address below 2^160.
   Nothing else is assumed of the world: the constructor reads only ADDRESS and CALLVALUE (no CREATE,
   EXTCODEHASH, KECCAK256 or argument), so `Ctx.codehash`, `Ctx.kec`, `Ctx.create` and the size are free.

   `deployG2_returns`: if the constructor returns, then CALLVALUE was 0, it created no account, and its
   output is the runtime image with both immutables set to the address of deployment (`rtO TOP N ps C.self`).
   `deployG2_exists`: with CALLVALUE 0 it does return. The same for G3. -/
import L3c.CtorG2
import L3c.CtorG3

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy

/-- The creation frame of a contract whose init code is `init`. -/
structure CtorCtxG (C : Ctx) (init : Nat → Nat) : Prop where
  code : C.code = init
  self : C.self < 2 ^ 160

theorem rd_eq : (FI.rd : (Nat → Nat) → Nat → Nat → List Nat) = readMem := rfl

/-- **The deployment of DFQ65G2.** -/
theorem deployG2_returns (C : Ctx) (D : CtorCtxG C G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) : C.value = 0 ∧ made = [] ∧ out = rtO G2.TOP G2.N G2.ps C.self := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  obtain ⟨hc, -⟩ := D
  simp only at hc
  subst hc
  by_cases hv : value = 0
  · subst hv
    have h := returns_of_reach _ out made _ (G2.run_ret size self ch kec cr) trivial hret
    rw [rd_eq] at h
    injection h with h1 h2
    refine ⟨rfl, h2.symm, ?_⟩
    rw [← h1]
    exact out_eq G2.TOP G2.off G2.N self (by decide)
  · have h := returns_of_reach _ out made _ (G2.run_rev size self value hv ch kec cr) trivial hret
    cases h

theorem deployG2_exists (C : Ctx) (D : CtorCtxG C G2.initCode) (hv : C.value = 0) :
    Returns C (rtO G2.TOP G2.N G2.ps C.self) [] := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  obtain ⟨hc, -⟩ := D
  simp only at hc hv
  subst hc hv
  obtain ⟨n, hn⟩ := G2.run_ret size self ch kec cr
  refine ⟨n, ?_⟩
  rw [hn, rd_eq]
  show Res.ret (readMem (mm5 G2.TOP G2.off G2.N self) 0xa0 G2.TOP) [] = _
  rw [out_eq G2.TOP G2.off G2.N self (by decide)]
  rfl

/-- **The deployment of DFQ65G3.** -/
theorem deployG3_returns (C : Ctx) (D : CtorCtxG C G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) : C.value = 0 ∧ made = [] ∧ out = rtO G3.TOP G3.N G3.ps C.self := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  obtain ⟨hc, -⟩ := D
  simp only at hc
  subst hc
  by_cases hv : value = 0
  · subst hv
    have h := returns_of_reach _ out made _ (G3.run_ret size self ch kec cr) trivial hret
    rw [rd_eq] at h
    injection h with h1 h2
    refine ⟨rfl, h2.symm, ?_⟩
    rw [← h1]
    exact out_eq G3.TOP G3.off G3.N self (by decide)
  · have h := returns_of_reach _ out made _ (G3.run_rev size self value hv ch kec cr) trivial hret
    cases h

theorem deployG3_exists (C : Ctx) (D : CtorCtxG C G3.initCode) (hv : C.value = 0) :
    Returns C (rtO G3.TOP G3.N G3.ps C.self) [] := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  obtain ⟨hc, -⟩ := D
  simp only at hc hv
  subst hc hv
  obtain ⟨n, hn⟩ := G3.run_ret size self ch kec cr
  refine ⟨n, ?_⟩
  rw [hn, rd_eq]
  show Res.ret (readMem (mm5 G3.TOP G3.off G3.N self) 0xa0 G3.TOP) [] = _
  rw [out_eq G3.TOP G3.off G3.N self (by decide)]
  rfl

end L3c
