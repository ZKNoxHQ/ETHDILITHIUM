/- SPDX-License-Identifier: MIT
   L18d: the code facts of the tail from the deployed runtimes of DFQ87G3 / DFQ87G2 (L18c's images), and
   `TailSpec87G3` from the deployment (`tailSpec87G3_env`, from L18c's `Env87G`).

   * `seg3_glue` / `seg3_inv`: the runtime image of DFQ87G3 holds `glueG3` at 50815 and the inverse subroutine
     `invCodeG` (L5d's kernel on the G row table) at 51503, on no immutable (one kernel check each, `L3c.segOK`);
     `jd3_sub`: the ten jump destinations of the tail are JUMPDESTs of the runtime (`G3.jds`, L18c's chain).
   * The same for DFQ87G2 at 50276 / 50964. -/
import L18d.Tail
import L18c.Env

set_option autoImplicit false
set_option linter.deprecated false

namespace L18d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

set_option maxRecDepth 200000 in
theorem seg3_glue : L3c.segOK L18c.G3.TOP L18c.G3.N L18c.G3.ps 50815 glueG3 = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem seg3_inv : L3c.segOK L18c.G3.TOP L18c.G3.N L18c.G3.ps 51503 invCodeG = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem jd3_sub : (jdG 50815).all (fun t => L18c.G3.jds.contains t) = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem seg2_glue : L3c.segOK L18c.G2.TOP L18c.G2.N L18c.G2.ps 50276 glueG2 = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem seg2_inv : L3c.segOK L18c.G2.TOP L18c.G2.N L18c.G2.ps 50964 invCodeG = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem jd2_sub : (jdG 50276).all (fun t => L18c.G2.jds.contains t) = true := by decide +kernel

theorem jd_of_sub (ds js : List Nat) (h : ds.all (fun t => js.contains t) = true) (jd : Nat → Bool)
    (hj : ∀ d ∈ js, jd d = true) : ∀ t ∈ ds, jd t = true := by
  intro t ht
  have := List.all_eq_true.mp h t ht
  exact hj t (by simpa using this)

/-- **`TailSpec87G3` from the runtime of DFQ87G3**: any frame running the runtime image (immutables = s) with its
    JUMPDESTs as jump destinations. -/
theorem tailSpec87G3_rt (E : Env3) (s : Nat) (hc : ∀ p, E.toEnv.code p = (L3c.rtO L18c.G3.TOP L18c.G3.N L18c.G3.ps s).getD p 0)
    (hjd : ∀ d ∈ L18c.G3.jds, E.toEnv.jd d = true) (key : Key) (Hm : List Nat → List Nat) :
    L18b.TailSpec87G3 E key Hm :=
  tailSpec87G3_of E (L3c.codeAt_seg _ _ _ s _ hc _ _ seg3_glue) (L3c.codeAt_seg _ _ _ s _ hc _ _ seg3_inv)
    (jd_of_sub _ _ jd3_sub _ hjd) key Hm

/-- **The tail of DFQ87G2 from its runtime.** -/
theorem tailSpec87G2_rt (E : Env3) (s : Nat) (hc : ∀ p, E.toEnv.code p = (L3c.rtO L18c.G2.TOP L18c.G2.N L18c.G2.ps s).getD p 0)
    (hjd : ∀ d ∈ L18c.G2.jds, E.toEnv.jd d = true) (key : Key) (Hm : List Nat → List Nat) :
    TailSpecAt E 50276 key Hm :=
  tailSpec87G2_of E (L3c.codeAt_seg _ _ _ s _ hc _ _ seg2_glue) (L3c.codeAt_seg _ _ _ s _ hc _ _ seg2_inv)
    (jd_of_sub _ _ jd2_sub _ hjd) key Hm

/-- **`TailSpec87G3` for the deployed DFQ87G3** (L18c's environment of a call of the deployed contract). -/
theorem tailSpec87G3_env {E : Env3} {xs : Nat → Nat} {W : Deploy.Codes} {s : Nat} {key' : Key} {addr : Nat → Nat}
    {dir : Nat → List UInt8} (V : L18c.Env87G L18c.G3.TOP L18c.G3.N L18c.G3.ps E xs W s key' addr dir)
    (key : Key) (Hm : List Nat → List Nat) : L18b.TailSpec87G3 E key Hm :=
  tailSpec87G3_rt E s V.code (L18c.env3_jd V) key Hm

/-- **The tail of the deployed DFQ87G2.** -/
theorem tailSpec87G2_env {E : Env3} {xs : Nat → Nat} {W : Deploy.Codes} {s : Nat} {key' : Key} {addr : Nat → Nat}
    {dir : Nat → List UInt8} (V : L18c.Env87G L18c.G2.TOP L18c.G2.N L18c.G2.ps E xs W s key' addr dir)
    (key : Key) (Hm : List Nat → List Nat) : TailSpecAt E 50276 key Hm :=
  tailSpec87G2_rt E s V.code (L18c.env2_jd V) key Hm

end L18d
