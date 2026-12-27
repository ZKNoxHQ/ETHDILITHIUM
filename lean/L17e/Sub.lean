/- SPDX-License-Identifier: MIT
   L17e: the sub-calls of a frame of the generic ML-DSA-44 verifier (the ML-DSA-44 instance of L12g/Sub.lean and
   L12g/Spec.lean, with the parallel lots' results proved: L17c's kernels, L12f's helper).

   L17a's `VerifierModel44` says that a call to the verifier runs a frame of its pinned runtime (`Frame44`), but it
   leaves the frame's own STATICCALLs unconstrained. The runtime calls three accounts (immutables `fw`, `mx`,
   `hp`): the forward kernel, the matrix kernel and the SHAKE helper. As in L12g (L15's world, the callee runs its
   installed code):

   * `SubCalls44 F hp fw mx hc`: every call of F to `fw` (input below 2^32 bytes) has a frame running the forward
     kernel (`L17c.FwdCode44`: the pinned kernel from byte 0, its JUMPDESTs are jump destinations), to `mx` a frame
     running the matrix kernel (`L17a.matrix44Code`), to `hp` a frame running the helper's code `hc` with the EVM's
     JUMPDEST analysis; a RETURN of that frame (Evm4, from its start) is the answer of the call (L12g `RetAns`);
   * `VerifierModel44S E v hp hh fw mx hc`: `VerifierModel44` whose frames also satisfy `SubCalls44`
     (`VerifierModel44S.toModel` forgets the sub-calls).

   Answers of the kernels: `fwd_hints_none` / `fwd_hints_some` (hint mode, 116 bytes, L17c `fwd44_hints_noble`),
   `fwd_dec_bad` / `fwd_dec_good` (response mode, 582 bytes, L17c `fwd44_resp`), `mx_row` (a matrix row, L17c
   `matrix44_row_reach3`), `helper_shake` / `helper170Ans_img` (the helper image `L12f.img170`, L12h). -/
import L17c.FwdSpec44
import L17c.FwdHint44
import L17c.MatrixRow44
import L17a.Call44
import L12h.Discharge
set_option autoImplicit false

namespace L17e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open L12 (resOut start0)
open L12g (KFrame RunsC RetAns ans_of_reach3 cdOfL_past FwdOut65 HelperSpec170 Helper170Ans)
open L17a (Frame44 VCode44)
open MLDSA.KS.L5e (idxOf44 cntOf44 ZRange44 zcoef44)

/-- **The sub-calls of a verifier frame F**: the forward kernel at `fw`, the matrix kernel at `mx` and the helper
    of code `hc` at `hp` run their code; a RETURN of the callee's frame is the answer. -/
structure SubCalls44 (F : Env3) (hp fw mx : Nat) (hc : List UInt8) : Prop where
  fwd : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3, L17c.FwdCode44 G ∧ KFrame G I ∧ RetAns F fw I G
  mat : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3,
    (∀ p, G.toEnv.code p = (L17a.matrix44Code.getD p 0).toNat) ∧ KFrame G I ∧ RetAns F mx I G
  helper : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3, RunsC G hc ∧ KFrame G I ∧ RetAns F hp I G

/-- **Calls of E to v run the generic ML-DSA-44 verifier, whose own calls run the kernels and the helper.** -/
structure VerifierModel44S (E : Env3) (v hp hh fw mx : Nat) (hc : List UInt8) : Prop where
  frame : ∀ I : List Nat, I.length < 2^64 → ∃ F : Env3, Frame44 F hp hh fw mx I ∧ SubCalls44 F hp fw mx hc ∧
    ∀ r m' bb, Halted r → Reach4 F start0 ((r, m'), bb) → E.toEnv.call v I = resOut r

theorem VerifierModel44S.toModel {E : Env3} {v hp hh fw mx : Nat} {hc : List UInt8}
    (M : VerifierModel44S E v hp hh fw mx hc) : L17a.VerifierModel44 E v hp hh fw mx :=
  ⟨fun I hI => by
    obtain ⟨F, Fr, -, h⟩ := M.frame I hI
    exact ⟨F, Fr, h⟩⟩

/-! ### Answers of the kernels -/

/-- The forward kernel in hint mode (116 bytes), invalid hints: the word 1. -/
theorem fwd_hints_none {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls44 F hp fw mx hc) (I : List Nat)
    (hI : I.length = 116) (h : hintsNoble .l44 (idxOf44 (cdOfL I)) (cntOf44 (cdOfL I)) = none) :
    F.toEnv.call fw I = some (wordBytes 1) := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  have := (L17c.fwd44_hints_noble G FC (by rw [K.size, hI]) (fun _ => 0) 0).2 (by rw [K.cd]; exact h)
  obtain ⟨m', hr⟩ := this
  exact ans_of_reach3 R _ m' hr

/-- The forward kernel in hint mode (116 bytes), valid hints: 128 bytes whose word r holds the hint bits of row r. -/
theorem fwd_hints_some {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls44 F hp fw mx hc) (I : List Nat)
    (hI : I.length = 116) (hR : Rows) (h : hintsNoble .l44 (idxOf44 (cdOfL I)) (cntOf44 (cdOfL I)) = some hR) :
    ∃ B, F.toEnv.call fw I = some B ∧ B.length = 128 ∧
      ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  have := (L17c.fwd44_hints_noble G FC (by rw [K.size, hI]) (fun _ => 0) 0).1 hR (by rw [K.cd]; exact h)
  obtain ⟨B, ⟨m', hr⟩, hl, hb⟩ := this
  exact ⟨B, ans_of_reach3 R _ m' hr, hl, hb⟩

/-- The forward kernel in response mode (582 bytes), a coefficient out of range: the word 1. -/
theorem fwd_dec_bad {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls44 F hp fw mx hc) (I : List Nat)
    (hI : I.length = 582) (h : ¬ ZRange44 (cdOfL I)) : F.toEnv.call fw I = some (wordBytes 1) := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  have := (L17c.fwd44_resp G FC (by rw [K.size, hI]) (fun i hi => by rw [K.cd]; exact cdOfL_past I i (by omega))
    [] (fun _ => 0) 0).2 (by rw [K.cd]; exact h)
  obtain ⟨m', hr⟩ := this
  exact ans_of_reach3 R _ m' hr

/-- The forward call on an in-range response polynomial answers the output contract (L17c `fwdSpec44`). -/
theorem fwd_dec_good {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls44 F hp fw mx hc)
    (I : List Nat) (hI : I.length = 582) (h : ZRange44 (cdOfL I)) :
    ∃ B, F.toEnv.call fw I = some B ∧ FwdOut65 B (fun k => (transformE false (zcoef44 (cdOfL I))).getD k 0) := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  obtain ⟨B, m, hr, hB⟩ := L17c.fwdSpec44.dec G FC (by rw [K.size, hI])
    (fun i hi => by rw [K.cd]; exact cdOfL_past I i (by omega)) (by rw [K.cd]; exact h)
  rw [K.cd] at hB
  exact ⟨B, ans_of_reach3 R B m hr, hB⟩

/-- **A matrix row**: on an input with L17a's `MatrixIn44` layout for row i of the key, z and c, whose hint mask
    (at 0x3c28) carries the hint bits of row i, the matrix kernel answers nist-lean's `evmRow` (= `nobleRow`). -/
theorem mx_row {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls44 F hp fw mx hc) (I : List Nat)
    (hI : I.length < 2^32) (key : Key) (z : Vec) (c : Array Nat) (hR : Rows) (err : PhaseError) (i : Nat)
    (h : L17a.MatrixIn44 (cdOfL I) (L17a.Krow44 key i) (L17a.Zrow44 z c))
    (hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k = (cdword (cdOfL I) 0x3c28).testBit k) :
    ∃ B : List Nat, F.toEnv.call mx I = some B ∧
      B.map UInt8.ofNat = evmRow .l44 key z c hR err i ∧ B.map UInt8.ofNat = nobleRow .l44 key z c hR i := by
  obtain ⟨G, hcode, K, R⟩ := S.mat I hI
  obtain ⟨B, m', hr, h1, h2⟩ := L17c.matrix44_row_reach3 G hcode key z c hR err i (by rw [K.cd]; exact h)
    (by rw [K.cd]; exact hbits)
  exact ⟨B, ans_of_reach3 R _ m' hr, h1, h2⟩

/-! ### The helper -/

/-- The helper call on n < 2^32 bytes, n ≠ 800: the first SHAKE256 block of the input. -/
theorem helper_shake {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls44 F hp fw mx hc)
    (HS : HelperSpec170 hc) (I : List Nat) (hI : I.length < 2^32) (h8 : I.length ≠ 800) :
    F.toEnv.call hp I = some (MLDSA.KS.Host.shakeK (I.map (· % 256))) := by
  obtain ⟨G, RC, K, R⟩ := S.helper I hI
  obtain ⟨m, bb, hr⟩ := HS.shake G I RC K hI h8
  exact R _ m bb hr

/-- `HelperSpec170` for the helper's code gives L12f's oracle statement for the calls of a verifier frame. -/
theorem helper170Ans_of {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls44 F hp fw mx hc)
    (HS : HelperSpec170 hc) : Helper170Ans F.toEnv.call hp where
  shake I hI hl h8 := by
    have e : I.map (· % 256) = I.map id := List.map_congr_left (fun v hv => Nat.mod_eq_of_lt (hI v hv))
    rw [helper_shake S HS I hl h8, e, List.map_id]
  perm S' hS := by
    have hl : (MLDSA.KS.Host.encState S').length = 800 := MLDSA.KS.Host.encState_length S'
    obtain ⟨G, RC, K, R⟩ := S.helper _ (by rw [hl]; decide)
    obtain ⟨m, bb, hr⟩ := HS.perm G S' RC K hS
    exact R _ m bb hr

/-- **The helper's answers in every verifier frame whose helper runs the pinned image** (L12f, through L12h). -/
theorem helper170Ans_img {F : Env3} {hp fw mx : Nat} (S : SubCalls44 F hp fw mx L12f.img170) :
    Helper170Ans F.toEnv.call hp :=
  helper170Ans_of S L12h.helperSpec170_img

end L17e
