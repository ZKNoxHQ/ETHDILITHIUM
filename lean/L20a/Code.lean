/- SPDX-License-Identifier: MIT
   L20a: the code facts of the tail from the deployed runtimes of DFQ44G3 / DFQ44G2 (L19e's images), and
   `TailSpec44G3S` / `TailSpec44G2S` from the deployment (`tailSpec44G3S_env`, from L19e's `Env44G`).

   * `seg3_glue` / `seg3_inv`: the runtime image of DFQ44G3 holds `glue44G3` at 50156 and the inverse subroutine
     `invCode44G` (L5b's kernel on the G row table) at 50444, on no immutable (one kernel check each, `L3c.segOK`);
     `jd3_sub`: the six jump destinations of the tail are JUMPDESTs of the runtime (`G3.jds`, L19e's chain).
   * The same for DFQ44G2 at 49603 / 49891 (the tail moved by −553). -/
import L20a.Tail
import L19e.Env

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

set_option maxRecDepth 200000 in
theorem seg3_glue : L3c.segOK L19e.G3.TOP L19e.G3.N L19e.G3.ps 50156 glue44G3 = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem seg3_inv : L3c.segOK L19e.G3.TOP L19e.G3.N L19e.G3.ps 50444 invCode44G = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem jd3_sub : (jd44 50156).all (fun t => L19e.G3.jds.contains t) = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem seg2_glue : L3c.segOK L19e.G2.TOP L19e.G2.N L19e.G2.ps 49603 glue44G2 = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem seg2_inv : L3c.segOK L19e.G2.TOP L19e.G2.N L19e.G2.ps 49891 invCode44G = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem jd2_sub : (jd44 49603).all (fun t => L19e.G2.jds.contains t) = true := by decide +kernel

theorem jd_of_sub (ds js : List Nat) (h : ds.all (fun t => js.contains t) = true) (jd : Nat → Bool)
    (hj : ∀ d ∈ js, jd d = true) : ∀ t ∈ ds, jd t = true := by
  intro t ht
  have := List.all_eq_true.mp h t ht
  exact hj t (by simpa using this)

/-- **`TailSpec44G3S` from the runtime of DFQ44G3**: any frame running the runtime image (immutables = s) with its
    JUMPDESTs as jump destinations. -/
theorem tailSpec44G3S_rt (E : Env3) (s : Nat)
    (hc : ∀ p, E.toEnv.code p = (L3c.rtO L19e.G3.TOP L19e.G3.N L19e.G3.ps s).getD p 0)
    (hjd : ∀ d ∈ L19e.G3.jds, E.toEnv.jd d = true) (key : Key) (Hm : List Nat → List Nat) :
    TailSpec44G3S E key Hm :=
  tailSpec44G3S_of E (L3c.codeAt_seg _ _ _ s _ hc _ _ seg3_glue) (L3c.codeAt_seg _ _ _ s _ hc _ _ seg3_inv)
    (jd_of_sub _ _ jd3_sub _ hjd) key Hm

/-- **`TailSpec44G2S` from the runtime of DFQ44G2.** -/
theorem tailSpec44G2S_rt (E : Env3) (s : Nat)
    (hc : ∀ p, E.toEnv.code p = (L3c.rtO L19e.G2.TOP L19e.G2.N L19e.G2.ps s).getD p 0)
    (hjd : ∀ d ∈ L19e.G2.jds, E.toEnv.jd d = true) (key : Key) (Hm : List Nat → List Nat) :
    TailSpec44G2S E key Hm :=
  tailSpec44G2S_of E (L3c.codeAt_seg _ _ _ s _ hc _ _ seg2_glue) (L3c.codeAt_seg _ _ _ s _ hc _ _ seg2_inv)
    (jd_of_sub _ _ jd2_sub _ hjd) key Hm

/-- **`TailSpec44G3S` for the deployed DFQ44G3** (L19e's environment of a call of the deployed contract), for every
    key and helper function. -/
theorem tailSpec44G3S_env {E : Env3} {xs : Nat → Nat} {W : Deploy.Codes} {s : Nat} {key' : Key} {addr : Nat → Nat}
    {dir : Nat → List UInt8} (V : L19e.Env44G L19e.G3.TOP L19e.G3.N L19e.G3.ps E xs W s key' addr dir)
    (key : Key) (Hm : List Nat → List Nat) : TailSpec44G3S E key Hm :=
  tailSpec44G3S_rt E s V.code (L19e.env3_jd V) key Hm

/-- **`TailSpec44G2S` for the deployed DFQ44G2.** -/
theorem tailSpec44G2S_env {E : Env3} {xs : Nat → Nat} {W : Deploy.Codes} {s : Nat} {key' : Key} {addr : Nat → Nat}
    {dir : Nat → List UInt8} (V : L19e.Env44G L19e.G2.TOP L19e.G2.N L19e.G2.ps E xs W s key' addr dir)
    (key : Key) (Hm : List Nat → List Nat) : TailSpec44G2S E key Hm :=
  tailSpec44G2S_rt E s V.code (L19e.env2_jd V) key Hm

end L20a
