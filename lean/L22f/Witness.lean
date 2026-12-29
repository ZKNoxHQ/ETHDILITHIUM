/- SPDX-License-Identifier: MIT
   L22f: non-vacuity of the hypotheses of L22f/Reject.lean, L22f/Spec.lean and L22f/SetKey.lean. Concrete frames of
   the pinned legacy runtime (`envOf`: code = the image, jump destinations = `legJD`) with ABI calldata of both
   `verify` entries (L19f's `cd3`/`cd4` and inputs: a 20-byte key handle and a 100-byte signature, or a 2420-byte
   signature with a 21-byte handle) and of `setKey` (22400-byte argument, CREATE answering address 1). Every field
   of `EAbi3` / `EAbi4` / `KAbi` and the size bound `hsz` are decided in the kernel, and the theorems fire on them.
   `keyReg_nonvacuous`: the key registration `KeyReg` holds for the ACVP ML-DSA-44 key of L5j (`pkLit`, whose
   SHAKE expansion `keyLit` is evaluated in the kernel by L5j) in a frame whose accounts hold its key blob. -/
import L22f.World
import L19f.Witness
import L20f.Witness
import L5j.Key
import L19e.Witness
set_option autoImplicit false

namespace L22f.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L22f
open L19f.W (cd3 cd4 I3a I3b I4a I4b)
open L20f (Env6 RunEnd6 KAbi keyOut)

def frame (I : List Nat) : Env3 := envOf (cdOfL I) I.length 1

theorem abi3a : L19f.EAbi3 (frame I3a) 96 160 20 100 := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem abi3b : L19f.EAbi3 (frame I3b) 96 160 21 2420 := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem abi4a : L19f.EAbi4 (frame I4a) 128 192 256 416 20 3 100 0 := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem abi4b : L19f.EAbi4 (frame I4b) 128 192 256 2720 21 3 2420 1 := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem verify3_badsig_fires :
    RunEnd (frame I3a) ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wbytes (0xffffffff * 2^224))) :=
  verify3_badsig _ _ _ _ _ 96 160 20 100 (lcode_envOf _ _ _) abi3a (by decide)

theorem verify3_badpk_fires :
    RunEnd (frame I3b) ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wbytes (0xffffffff * 2^224))) :=
  verify3_badpk _ _ _ _ _ 96 160 21 2420 (lcode_envOf _ _ _) abi3b rfl (by decide)

theorem verify4_badsig_fires : ∃ d, RunEnd (frame I4a) ⟨0, [], fun _ => 0, 0⟩ [] (.rev d) :=
  verify4_badsig _ _ _ _ _ 128 192 256 416 20 3 100 0 (lcode_envOf _ _ _) abi4a (by decide +kernel) (by decide)

theorem verify4_badpk_fires : ∃ d, RunEnd (frame I4b) ⟨0, [], fun _ => 0, 0⟩ [] (.rev d) :=
  verify4_badpk _ _ _ _ _ 128 192 256 2720 21 3 2420 1 (lcode_envOf _ _ _) abi4b (by decide +kernel) rfl (by decide)

theorem verify3_badsig_spec_fires :
    RunEnd (frame I3a) ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wbytes (0xffffffff * 2^224))) ∧
      FIPS204.Verdict .l44 L5j.K.pkLit [] (List.replicate 100 0) [] false ∧
      ¬ legVerify L5j.K.pkLit [] (List.replicate 100 0) [] :=
  verify3_badsig_spec _ _ _ _ _ 96 160 20 100 (lcode_envOf _ _ _) abi3a (by decide) _ _ _ (by simp)

def Ik : List Nat := L20f.W.Ik

def Xk : Env6 := ⟨frame Ik, fun _ => 0, fun _ => 0, fun _ _ => some (1, [])⟩

theorem kabi : KAbi Xk.E := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem setKey_fires : RunEnd6 Xk ⟨0, [], fun _ => 0, 0⟩ [] (.ret (keyOut 1)) :=
  setKey_run Xk [] (fun _ => 0) 0 [] (lcode_envOf _ _ _) kabi 1 [] rfl (by decide) (by decide)

theorem legKey_pkLit (c : Nat) : legKey 5 c L5j.K.pkLit = some L5j.K.keyLit := by
  unfold legKey
  rw [← fips_standard]
  exact L5j.K.expand_pkLit44 c

/-- **`KeyReg` is satisfiable**: the ACVP key `pkLit` in a frame whose accounts hold the blob of its SHAKE
    expansion (what setKey stores for it). -/
theorem keyReg_nonvacuous (E : Env3) (ptr c : Nat) :
    KeyReg (L20f.keyFrame E L5j.K.keyLit) ptr L5j.K.pkLit 5 c :=
  ⟨L5j.K.keyLit, legKey_pkLit c,
    L20f.keyCode_keyFrame E L5j.K.keyLit (L19e.W.tr44_length L5j.K.pkLit L5j.K.keyLit ⟨5, c, L5j.K.expand_pkLit44 c⟩)
      ptr⟩

end L22f.W
