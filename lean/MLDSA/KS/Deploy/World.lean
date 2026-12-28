/- SPDX-License-Identifier: MIT
   L3b: a minimal model of accounts and calls, to tie the frames of the runtime to the deployment.

   * `Codes`: the code of each account when the verifier runs (an address to its bytes).
   * `Installed W C out made`: the creation transaction (the frame `C` of the constructor, which returns
     `out` and creates the accounts `made`) leaves the address of deployment with the code `out` and each
     created account with its code (CREATE writes the code that the init code returns; no code changes
     afterwards).
   * `RunsCode E c`: the frame E runs the bytes c: its code is c (0 past the end) and its jump
     destinations include the JUMPDEST instructions of c (`isJD`, the EVM's analysis).
   * `CallModel E W`: a call of frame E to an account runs the code of that account. Two models of a
     callee frame are used by the proofs, and the clause of each says that a result of the model is the
     result of the call: the straight-line model `exec` (Evm.lean, the terminal kernel and the key
     contracts) and the pc-based model `Reach3` (Evm3.lean, the forward kernel called by the contract
     itself). For `Reach3` the callee frame `F` is the frame of the call (`FrameOf`: its code, calldata,
     size and address are those of the call); the fields that the model leaves free (gas, the callee's
     own calls, storage) are those of that frame, hence the existential.
   * `HelperHash`: EXTCODEHASH is KECCAK256 (`C.kec`, abstract) of the code at deployment and at run time,
     and the code of the helper is the same at both times. No collision resistance is used here: equal
     codes have equal hashes. -/
import MLDSA.KS.Deploy.RtCode
import MLDSA.KS.Deploy.Nist

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q

/-- The code of each account when the verifier runs. -/
abbrev Codes := Nat → List Nat

/-- The creation transaction installs the code returned by the constructor at the address of deployment
    and the code of each account that the constructor created. -/
structure Installed (W : Codes) (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) : Prop where
  self : W C.self = out
  made : ∀ p ∈ made, W p.1 = p.2

/-- A frame runs the bytes c. -/
structure RunsCode (F : Env3) (c : List Nat) : Prop where
  code : ∀ p, F.toEnv.code p = c.getD p 0
  jd : JdOK F

/-- The frame of a call to account a with input I, whose code is c. -/
structure FrameOf (F : Env3) (c : List Nat) (a : Nat) (I : List Nat) : Prop extends RunsCode F c where
  cd : F.toEnv.cd = cdOfL I
  size : F.cdsize = I.length
  self : F.self = a

/-- The calls of frame E run the code of the callee. -/
structure CallModel (E : Env3) (W : Codes) : Prop where
  straight : ∀ a I o, exec ((W a).map UInt8.ofNat) (cdOfL I) = .returned o → E.toEnv.call a I = some o
  frame : ∀ a I, ∃ F : Env3, FrameOf F (W a) a I ∧
    ∀ B m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') → E.toEnv.call a I = some B ∧ ∀ v ∈ B, v < 256

/-- EXTCODEHASH of the helper at run time and at deployment is the keccak of its (unchanged) code. -/
structure HelperHash (C : Ctx) (E : Env3) (W : Codes) (helper : Nat) : Prop where
  run : E.codehash helper = C.kec (W helper)
  dep : C.codehash helper = C.kec (W helper)

theorem HelperHash.eq {C : Ctx} {E : Env3} {W : Codes} {helper : Nat} (X : HelperHash C E W helper) :
    E.codehash helper = C.codehash helper := X.run.trans X.dep.symm

/-- Collision resistance of KECCAK256 on account codes, stated as an assumption (`C.kec` is abstract). It is
    not used by `dfq65x2_verify_nist_deployed2`; it is what identifies the helper's code from the hash
    that the constructor accepts (`helper_code_of_hash`), the step needed to derive the helper's answers
    from proofs about helper images (L2/L2b). -/
def KecCR (kec : List Nat → Nat) : Prop := ∀ c c', kec c = kec c' → c = c'

/-- Under collision resistance, a helper accepted by the constructor (`CtorCtx.allowed`) whose code is
    unchanged (`HelperHash.dep`) has one of the 15 codes whose keccak256 the constructor lists, given those
    codes and their hashes (`himg`, a fact about keccak256 that the abstract `C.kec` cannot check). -/
theorem helper_code_of_hash (C : Ctx) (W : Codes) (helper : Nat) (CR : KecCR C.kec)
    (hdep : C.codehash helper = C.kec (W helper)) (hall : C.codehash helper ∈ allowedHashes)
    (imgs : Nat → List Nat) (himg : ∀ k, k < allowedHashes.length → C.kec (imgs k) = allowedHashes.getD k 0) :
    ∃ k, k < allowedHashes.length ∧ W helper = imgs k := by
  obtain ⟨k, hk, he⟩ := List.mem_iff_getElem.mp hall
  refine ⟨k, hk, CR _ _ ?_⟩
  rw [← hdep, himg k hk, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hk, Option.getD_some, he]

/-! The terminal kernel. -/

theorem imgLit_template : imgLit = QTerm.templateB := by decide +kernel

theorem imgLit_image : imgLit.map UInt8.ofNat = QTerm.termImage := by
  rw [imgLit_template, ← QTerm.template_eq, List.map_map]
  conv => rhs; rw [← List.map_id QTerm.termImage]
  apply List.map_congr_left
  intro x _
  simp

/-- **The calls to the terminal kernel**, from the account that the constructor created. -/
theorem term_of_world (E : Env3) (W : Codes) (CM : CallModel E W) (T : Nat) (hT : W T = imgLit) :
    ∃ pad : List UInt8, ∀ I, E.toEnv.call T I = runCode (QTerm.termImage ++ pad) I := by
  refine ⟨[], fun I => ?_⟩
  rw [List.append_nil, runCode_of _ _ _ (QTerm.term_exec (cdOfL I))]
  apply CM.straight
  rw [hT, imgLit_image]
  exact QTerm.term_exec _

/-! The calls of the contract by itself. -/

/-- The callee frame of a call to a with input K (the frame of `CallModel.frame`). -/
noncomputable def calleeOf {E : Env3} {W : Codes} (CM : CallModel E W) (a : Nat) (K : List Nat) : Env3 :=
  Classical.choose (CM.frame a K)

theorem calleeOf_spec {E : Env3} {W : Codes} (CM : CallModel E W) (a : Nat) (K : List Nat) :
    FrameOf (calleeOf CM a K) (W a) a K ∧
    ∀ B m', Reach3 (calleeOf CM a K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call a K = some B ∧ ∀ v ∈ B, v < 256 :=
  Classical.choose_spec (CM.frame a K)

/-- **SelfCall from the code of the deployed contract**: the contract at `s` runs the runtime returned by
    the constructor; its calls to itself run the forward kernel at 1037. -/
theorem selfCall_of_world (E : Env3) (W : Codes) (CM : CallModel E W) (h s hs T : Nat)
    (hW : W s = rtOut h s hs T) (hsl : s < 2 ^ 256) :
    Host.SelfCall E s (calleeOf CM s) where
  cd K := (calleeOf_spec CM s K).1.cd
  size K := (calleeOf_spec CM s K).1.size
  code K := kernelCode_of_rt _ h s hs T (fun p => by rw [(calleeOf_spec CM s K).1.code p, hW])
    (calleeOf_spec CM s K).1.jd (calleeOf_spec CM s K).1.self hsl
  ret K := (calleeOf_spec CM s K).2

theorem rawCode_of_world (E : Env3) (W : Codes) (CM : CallModel E W) (h s hs T : Nat)
    (hW : W s = rtOut h s hs T) (K : List Nat) : Dec.RawCode (calleeOf CM s K) 1037 :=
  rawCode_of_rt _ h s hs T (fun p => by rw [(calleeOf_spec CM s K).1.code p, hW]) (calleeOf_spec CM s K).1.jd

end MLDSA.KS.Deploy
