/- SPDX-License-Identifier: MIT
   L19e: the deployment of DFQ44G3 and DFQ44G2, from the constructor in their init code.

   `CtorCtxG C init` (L3c): the creation frame runs the init code of the artifact, at an address below 2^160.
   Nothing else is assumed of the world: the constructor reads only ADDRESS and CALLVALUE.

   `deploy3_returns`: if the constructor returns, then CALLVALUE was 0, it created no account, and its output is
   the runtime image with its immutables (three, written at four places) set to the address of deployment
   (`rtO TOP N ps C.self`). `deploy3_exists`: with CALLVALUE 0 it does return. The same for DFQ44G2. -/
import L19e.CtorRun3
import L19e.CtorRun2
import L19e.Img3
import L19e.Img2
import L3c.Deploy

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19e
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy L3c

namespace G3

theorem deploy_returns_of (N : Nat) (hj : isJD (initS N) 66 = true) (C : Ctx) (D : CtorCtxG C (initS N))
    (out : List Nat) (made : List (Nat × List Nat)) (hret : Returns C out made) :
    C.value = 0 ∧ made = [] ∧ out = rtO TOP N ps C.self := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  obtain ⟨hc, -⟩ := D
  simp only at hc
  subst hc
  by_cases hv : value = 0
  · subst hv
    have h := returns_of_reach _ out made _ (run_ret N size self ch kec cr) trivial hret
    rw [rd_eq] at h
    injection h with h1 h2
    refine ⟨rfl, h2.symm, ?_⟩
    rw [← h1]
    exact out_eq N self
  · have h := returns_of_reach _ out made _ (run_rev N size self value hv ch kec cr hj) trivial hret
    cases h

theorem deploy_exists_of (N : Nat) (C : Ctx) (D : CtorCtxG C (initS N)) (hv : C.value = 0) :
    Returns C (rtO TOP N ps C.self) [] := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  obtain ⟨hc, -⟩ := D
  simp only at hc hv
  subst hc hv
  obtain ⟨n, hn⟩ := run_ret N size self ch kec cr
  refine ⟨n, ?_⟩
  rw [hn, rd_eq]
  show Res.ret (readMem (m9 N self) 0xe0 TOP) [] = _
  rw [out_eq N self]

theorem isJD_init : isJD initCode 66 = true := by decide +kernel

end G3

namespace G2

theorem deploy_returns_of (N : Nat) (hj : isJD (initS N) 66 = true) (C : Ctx) (D : CtorCtxG C (initS N))
    (out : List Nat) (made : List (Nat × List Nat)) (hret : Returns C out made) :
    C.value = 0 ∧ made = [] ∧ out = rtO TOP N ps C.self := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  obtain ⟨hc, -⟩ := D
  simp only at hc
  subst hc
  by_cases hv : value = 0
  · subst hv
    have h := returns_of_reach _ out made _ (run_ret N size self ch kec cr) trivial hret
    rw [rd_eq] at h
    injection h with h1 h2
    refine ⟨rfl, h2.symm, ?_⟩
    rw [← h1]
    exact out_eq N self
  · have h := returns_of_reach _ out made _ (run_rev N size self value hv ch kec cr hj) trivial hret
    cases h

theorem deploy_exists_of (N : Nat) (C : Ctx) (D : CtorCtxG C (initS N)) (hv : C.value = 0) :
    Returns C (rtO TOP N ps C.self) [] := by
  obtain ⟨code, size, self, value, ch, kec, cr⟩ := C
  obtain ⟨hc, -⟩ := D
  simp only at hc hv
  subst hc hv
  obtain ⟨n, hn⟩ := run_ret N size self ch kec cr
  refine ⟨n, ?_⟩
  rw [hn, rd_eq]
  show Res.ret (readMem (m9 N self) 0xe0 TOP) [] = _
  rw [out_eq N self]

theorem isJD_init : isJD initCode 66 = true := by decide +kernel

end G2

/-- **The deployment of DFQ44G3.** If the constructor returns, CALLVALUE was 0, nothing was created and the output
    is the runtime with its immutables set to the address of deployment. -/
theorem deploy3_returns (C : Ctx) (D : CtorCtxG C G3.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) : C.value = 0 ∧ made = [] ∧ out = rtO G3.TOP G3.N G3.ps C.self :=
  G3.deploy_returns_of G3.N G3.isJD_init C D out made hret

/-- With CALLVALUE 0 the constructor of DFQ44G3 returns. -/
theorem deploy3_exists (C : Ctx) (D : CtorCtxG C G3.initCode) (hv : C.value = 0) :
    Returns C (rtO G3.TOP G3.N G3.ps C.self) [] :=
  G3.deploy_exists_of G3.N C D hv

/-- **The deployment of DFQ44G2.** -/
theorem deploy2_returns (C : Ctx) (D : CtorCtxG C G2.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) : C.value = 0 ∧ made = [] ∧ out = rtO G2.TOP G2.N G2.ps C.self :=
  G2.deploy_returns_of G2.N G2.isJD_init C D out made hret

/-- With CALLVALUE 0 the constructor of DFQ44G2 returns. -/
theorem deploy2_exists (C : Ctx) (D : CtorCtxG C G2.initCode) (hv : C.value = 0) :
    Returns C (rtO G2.TOP G2.N G2.ps C.self) [] :=
  G2.deploy_exists_of G2.N C D hv

end L19e
