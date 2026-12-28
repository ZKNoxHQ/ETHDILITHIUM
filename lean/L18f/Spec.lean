/- SPDX-License-Identifier: MIT
   L18f: **L18b's host environment of DFQ87G3 is unsatisfiable in the deployed contract; the corrected environment.**

   In DFQ87G3 the terminal kernel, the SHAKE256 helper and the forward kernel are routes of the contract itself:
   the four immutables `impl`, `helper`, `fw`, `T` of L18b's `HostCode87G` are all the address of deployment, and a
   self-call is dispatched on its selector (0xface6501: forward kernel; 0xface6504: helper; < 256: terminal or raw
   permutation). L18b's `HostEnv87G3` asks
   * `helper : HelperCallM E helper Hm`: the call of `helper` on `MARK ‖ J` answers the 136 bytes `Hm (MARK ‖ J)`;
   * `term`: the call of `T` on **every** 8,192-byte input answers `runCode QT87.termImage` (8,192 bytes).
   With `T = helper` the input `MARK ‖ 0^8160` gets both answers: `hostEnv87G3_vacuous` proves that no environment
   satisfies `HostEnv87G3 … impl helper fw helper …`. L18b's / L18d's / L18e's headlines are therefore not applicable
   to the deployed contract as stated (L18c had already observed that `term` is not derivable from the code).

   The correction (the form of L4b/L4d for DFQ65G3, `HostEnvG3.term`): the terminal is asked only on inputs whose
   selector is below 256, which is what the dispatch routes to it, and the tail statement takes that weaker premise.
   * `TailSpec87G3S E key Hm`: L18b's `TailSpec87G3` with the terminal premise restricted to
     `Dec.selector (cdOfL I) < 256` (the two terminal inputs, forward outputs, have such a selector; L18f/TailS.lean
     proves it for the deployed code).
   * `HostEnv87G3S`: L18b's `HostEnv87G3` with `tail : TailSpec87G3S` and the restricted `term`.
   L18f/B/* and L18f/E/* are L18b's and L18e's proofs with `HostEnv87G3S` in place of `HostEnv87G3` (the three
   places that use `term` feed it to the tail unchanged). -/
import L18b.Verify

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L18f
open L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt)
open L16i (HelperCallM)

/-- **The tail of DFQ87G3** (L18b's `TailSpec87G3`) with the terminal premise asked only on inputs whose selector is
    below 256 (the inputs that the dispatch of the contract routes to its terminal). -/
def TailSpec87G3S (E : Env3) (key : Key) (Hm : List Nat → List Nat) : Prop :=
  ∀ (u : Nat → Nat → Poly) (h : Rows) (M0 : Nat → Nat), (∀ a, M0 a < 256) → ∀ (S : List Nat) (rds m : Nat),
    (∀ g, g < 2 → L5.ForwardOutN 4 (cdOfL (readMem M0 (3584 + 8192 * g) 8192)) (u g)) →
    (∀ I, I.length = 8192 → MLDSA.KS.Dec.selector (cdOfL I) < 256 →
      E.toEnv.call (wordAt M0 2144) I = runCode QT87.termImage I) →
    ∀ (dir : Nat → List UInt8), (∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt M0 (2336 + 32 * cc)) I =
      runCode (slabG key cc dir) I) →
    (∀ r, r < 8 → ∀ k, k < 256 → (wordAt M0 (3328 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ J, J.length + 168 < 2 ^ 256 → E.toEnv.call (wordAt M0 2176) (wordBytes MARK ++ J) =
      some (Hm (wordBytes MARK ++ J))) →
    (∀ J, (Hm (wordBytes MARK ++ J)).length = 136) → (∀ J, ∀ v ∈ Hm (wordBytes MARK ++ J), v < 256) →
    ∃ m', Reach3 E (.run ⟨50815, S, M0, rds⟩, m)
      (.ret (if readMem M0 2208 32 = (Hm (wordBytes MARK ++ (readMem M0 2496 64 ++ (List.range 8).flatMap fun r =>
              (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat))).take 32 ∧
            readMem M0 2240 32 = ((Hm (wordBytes MARK ++ (readMem M0 2496 64 ++ (List.range 8).flatMap fun r =>
              (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat))).drop 32).take 32
        then readMem M0 2272 32 else readMem M0 2304 32), m')

/-- The restricted tail implies L18b's (its premise on the terminal is weaker). -/
theorem TailSpec87G3S.toTailSpec {E : Env3} {key : Key} {Hm : List Nat → List Nat} (T : TailSpec87G3S E key Hm) :
    TailSpec87G3 E key Hm :=
  fun u h M0 hM S rds m hF hT dir hS hmask hH hHl hHb =>
    T u h M0 hM S rds m hF (fun I hI _ => hT I hI) dir hS hmask hH hHl hHb

/-- **The environment of a call of `verify` of DFQ87G3** (L18b's `HostEnv87G3` with the tail `TailSpec87G3S` and
    the terminal asked only on inputs whose selector is below 256). -/
structure HostEnv87G3S (E : Env3) (xs : Nat → Nat) (key : Key) (Hm : List Nat → List Nat) (impl helper fw T : Nat)
    (KC : Env3 → Prop) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  host : HostCode87G E impl helper fw T
  helper : HelperCallM E helper Hm
  self : SelfCall87G E fw KC callee
  tail : TailSpec87G3S E key Hm
  term : ∀ I, I.length = 8192 → MLDSA.KS.Dec.selector (cdOfL I) < 256 → E.toEnv.call T I = runCode QT87.termImage I
  root : E.sload 0 = addr 0
  rootSize : xs (addr 0) = 47242
  addrLt : ∀ cc, addr cc < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 2 → ∀ i, i < 32 → E.extcode (addr 0) (47114 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (47114 + 64 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (addr cc) I = runCode (slabG key cc dir) I

/-- **L18b's `HostEnv87G3` is unsatisfiable when the terminal and the helper are at the same address**, as they are
    in the deployed DFQ87G3 (all four immutables are the address of deployment): the marked input `MARK ‖ 0^8160`
    has 8,192 bytes, the helper field answers 136 bytes on it and the terminal field 8,192 bytes. -/
theorem hostEnv87G3_vacuous (E : Env3) (xs : Nat → Nat) (key : Key) (Hm : List Nat → List Nat) (impl helper fw : Nat)
    (KC : Env3 → Prop) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87G3 E xs key Hm impl helper fw helper KC callee addr dir) : False := by
  let J : List Nat := List.replicate 8160 0
  have hl : (wordBytes MARK ++ J).length = 8192 := by
    simp [J, wordBytes, List.length_append]
  have h1 := X.helper.call J (by simp [J])
  have h2 := X.term _ hl
  rw [h1, QT87.term_out] at h2
  have h3 := congrArg (fun o => (Option.getD o []).length) h2
  simp only [Option.getD_some] at h3
  rw [X.helper.len J] at h3
  simp [QT87.termOut] at h3

end L18f
