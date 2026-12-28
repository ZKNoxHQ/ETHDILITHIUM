/- SPDX-License-Identifier: MIT
   L16d: the deployment of DFS44G3 and DFS44G3C, from the constructor in their init code.

   `CtorCtxG C init` (L3c): the creation frame runs the init code of the artifact, at an address below 2^160.
   Nothing else is assumed of the world: the constructor reads only ADDRESS and CALLVALUE.

   `deployS_returns`: if the constructor returns, then CALLVALUE was 0, it created no account, and its output is
   the runtime image with its three immutables set to the address of deployment (`rtO TOP N ps C.self`).
   `deployS_exists`: with CALLVALUE 0 it does return. The same for the compact form (C). -/
import L16d.CtorRun
import L16d.ImgS
import L16d.ImgC
import L3c.Deploy

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L16d
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy L3c

theorem deploy_returns_of (N : Nat) (hj : isJD (initS N) 63 = true) (C : Ctx) (D : CtorCtxG C (initS N))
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
  show Res.ret (readMem (m8 N self) 0xe0 TOP) [] = _
  rw [out_eq N self]

theorem isJD_S : isJD S.initCode 63 = true := by decide +kernel

theorem isJD_C : isJD L16d.C.initCode 63 = true := by decide +kernel

/-- **The deployment of DFS44G3.** -/
theorem deployS_returns (C : Ctx) (D : CtorCtxG C S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) : C.value = 0 ∧ made = [] ∧ out = rtO TOP S.N ps C.self :=
  deploy_returns_of S.N isJD_S C D out made hret

theorem deployS_exists (C : Ctx) (D : CtorCtxG C S.initCode) (hv : C.value = 0) :
    Returns C (rtO TOP S.N ps C.self) [] :=
  deploy_exists_of S.N C D hv

/-- **The deployment of DFS44G3C** (compact key contract). -/
theorem deployC_returns (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) : C.value = 0 ∧ made = [] ∧ out = rtO TOP L16d.C.N ps C.self :=
  deploy_returns_of L16d.C.N isJD_C C D out made hret

theorem deployC_exists (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (hv : C.value = 0) :
    Returns C (rtO TOP L16d.C.N ps C.self) [] :=
  deploy_exists_of L16d.C.N C D hv

end L16d
