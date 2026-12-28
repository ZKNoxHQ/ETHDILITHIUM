/- SPDX-License-Identifier: MIT
   L12g: the sub-calls of a frame of the generic ML-DSA-65 verifier.

   L12's `VerifierModel65` says that a call to the verifier runs a frame of its pinned runtime (`Frame65`), but it
   leaves the frame's own STATICCALLs unconstrained. The runtime calls three accounts (immutables `fw`, `mx`,
   `hp`): the forward kernel, the matrix kernel and the SHAKE helper. As in L2's `HelperCall`, L10's `CallModelD`
   and L15's world (the callee runs its installed code):

   * `KFrame G I`: G is a frame with calldata I (0 past its end) and size |I|;
   * `SubCalls65 F hp fw mx hc`: every call of F to `fw` (input below 2^32 bytes) has a frame running the forward
     kernel (`L12d.FwdCode65`: the pinned kernel from byte 0, its JUMPDESTs are jump destinations), to `mx` a frame
     running the matrix kernel (`L12.matrix65Code`), to `hp` a frame running the helper's code `hc` with the EVM's
     JUMPDEST analysis; a RETURN of that frame (Evm4, from its start) is the answer of the call;
   * `VerifierModel65S E v hp hh fw mx hc`: `VerifierModel65` whose frames also satisfy `SubCalls65`
     (`VerifierModel65S.toModel` forgets the sub-calls).

   Answers of the kernels (from L12d): `fwd_hints_none`/`fwd_hints_some` (hint mode, 93 bytes), `fwd_dec_bad`
   (response mode, 644 bytes, coefficient out of range), `mx_row` (a matrix row, L12d `matrix65_row`, through L15's
   `exec_reach3`). -/
import L12d.Witness
import L12b.Canon
import L15.Sem
import MLDSA.KS.Deploy.Model
set_option autoImplicit false

namespace L12g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q L12 L12d
open MLDSA.KS.Hint (idxOf cntOf)

/-- A frame on input I: calldata I (0 past its end) and size |I|. -/
structure KFrame (G : Env3) (I : List Nat) : Prop where
  cd : G.toEnv.cd = cdOfL I
  size : G.cdsize = I.length

/-- A frame that runs the code c (bytes; 0 past its end) with the EVM's jump destinations. -/
structure RunsC (G : Env3) (c : List UInt8) : Prop where
  code : ∀ p, G.toEnv.code p = (c.getD p 0).toNat
  jd : ∀ d, MLDSA.KS.Deploy.isJD G.toEnv.code d = true → G.toEnv.jd d = true

/-- The return of a frame from its start (Evm4) answers the call of F to a on I. -/
def RetAns (F : Env3) (a : Nat) (I : List Nat) (G : Env3) : Prop :=
  ∀ B m bb, Reach4 G start0 ((.ret B, m), bb) → F.toEnv.call a I = some B

/-- **The sub-calls of a verifier frame F**: the forward kernel at `fw`, the matrix kernel at `mx` and the helper
    of code `hc` at `hp` run their code; a RETURN of the callee's frame is the answer. -/
structure SubCalls65 (F : Env3) (hp fw mx : Nat) (hc : List UInt8) : Prop where
  fwd : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3, FwdCode65 G ∧ KFrame G I ∧ RetAns F fw I G
  mat : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3,
    (∀ p, G.toEnv.code p = (matrix65Code.getD p 0).toNat) ∧ KFrame G I ∧ RetAns F mx I G
  helper : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3, RunsC G hc ∧ KFrame G I ∧ RetAns F hp I G

/-- **Calls of E to v run the generic ML-DSA-65 verifier, whose own calls run the kernels and the helper.** -/
structure VerifierModel65S (E : Env3) (v hp hh fw mx : Nat) (hc : List UInt8) : Prop where
  frame : ∀ I : List Nat, I.length < 2^64 → ∃ F : Env3, Frame65 F hp hh fw mx I ∧ SubCalls65 F hp fw mx hc ∧
    ∀ r m' bb, Halted r → Reach4 F start0 ((r, m'), bb) → E.toEnv.call v I = resOut r

theorem VerifierModel65S.toModel {E : Env3} {v hp hh fw mx : Nat} {hc : List UInt8}
    (M : VerifierModel65S E v hp hh fw mx hc) : VerifierModel65 E v hp hh fw mx :=
  ⟨fun I hI => by
    obtain ⟨F, Fr, -, h⟩ := M.frame I hI
    exact ⟨F, Fr, h⟩⟩

/-! ### Answers of the kernels -/

theorem ans_of_reach3 {F : Env3} {a : Nat} {I : List Nat} {G : Env3} (h : RetAns F a I G) (B : List Nat) (m : Nat)
    (hr : Reach3 G (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m)) : F.toEnv.call a I = some B := by
  obtain ⟨bb, h4⟩ := reach4_of_reach3 G _ _ [] hr (by simp)
  exact h B m bb h4

/-- The forward kernel in hint mode (93 bytes), invalid hints: the word 1. -/
theorem fwd_hints_none {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls65 F hp fw mx hc) (I : List Nat)
    (hI : I.length = 93) (h : hintsNoble .l65 (idxOf (cdOfL I)) (cntOf (cdOfL I)) = none) :
    F.toEnv.call fw I = some (wordBytes 1) := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  have := (fwd65_hints_noble G FC (by rw [K.size, hI]) [] (fun _ => 0) 0).2 (by rw [K.cd]; exact h)
  obtain ⟨m', hr⟩ := this
  exact ans_of_reach3 R _ m' hr

/-- The forward kernel in hint mode (93 bytes), valid hints: 192 bytes whose word r holds the hint bits of row r. -/
theorem fwd_hints_some {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls65 F hp fw mx hc) (I : List Nat)
    (hI : I.length = 93) (hR : Rows) (h : hintsNoble .l65 (idxOf (cdOfL I)) (cntOf (cdOfL I)) = some hR) :
    ∃ B, F.toEnv.call fw I = some B ∧ B.length = 192 ∧
      ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  have := (fwd65_hints_noble G FC (by rw [K.size, hI]) [] (fun _ => 0) 0).1 hR (by rw [K.cd]; exact h)
  obtain ⟨B, ⟨m', hr⟩, hl, hb⟩ := this
  exact ⟨B, ans_of_reach3 R _ m' hr, hl, hb⟩

theorem cdOfL_past (I : List Nat) (i : Nat) (h : I.length ≤ i) : cdOfL I i = 0 := by
  show UInt8.ofNat (I.getD i 0) = 0
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none h]
  rfl

/-- The forward kernel in response mode (644 bytes), a coefficient out of range: the word 1. -/
theorem fwd_dec_bad {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls65 F hp fw mx hc) (I : List Nat)
    (hI : I.length = 644) (h : ¬ MLDSA.KS.Dec.ZRange (cdOfL I)) : F.toEnv.call fw I = some (wordBytes 1) := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  have := (fwd65_dec G FC (by rw [K.size, hI]) (fun i hi => by rw [K.cd]; exact cdOfL_past I i (by omega))
    [] (fun _ => 0) 0).2 (by rw [K.cd]; exact h)
  obtain ⟨m', hr⟩ := this
  exact ans_of_reach3 R _ m' hr

/-- **A matrix row**: on an input with L12b's `MatrixIn65` layout for row i of the key, z and c, whose hint word
    (at 0x4830) carries the hint bits of row i, the matrix kernel answers nist-lean's `evmRow` (= `nobleRow`). -/
theorem mx_row {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls65 F hp fw mx hc) (I : List Nat)
    (hI : I.length < 2^32) (key : Key) (z : Vec) (c : Array Nat) (hR : Rows) (err : PhaseError) (i : Nat)
    (h : L12b.MatrixIn65 (cdOfL I) (L12b.Krow key i) (L12b.Zrow z c))
    (hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k = (cdword (cdOfL I) 0x4830).testBit k) :
    ∃ B : List Nat, F.toEnv.call mx I = some B ∧
      B.map UInt8.ofNat = evmRow .l65 key z c hR err i ∧ B.map UInt8.ofNat = nobleRow .l65 key z c hR i := by
  obtain ⟨G, hcode, K, R⟩ := S.mat I hI
  obtain ⟨B, hB, h1, h2⟩ := matrix65_row (cdOfL I) key z c hR err i h hbits
  obtain ⟨m', hr⟩ := L15.exec_reach3 G matrix65Code hcode B (by rw [K.cd]; exact hB)
  exact ⟨B, ans_of_reach3 R _ m' hr, h1, h2⟩

end L12g
