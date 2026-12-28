/- SPDX-License-Identifier: MIT
   L20f: non-vacuity of the hypotheses of L20f/KeyRead.lean and L20f/SetKey.lean. Concrete Evm6 frames of the
   pinned runtime (L19f's `envOf`: code = the image, jump destinations = `ethJD`):
   * `verify(bytes,bytes,bytes,bytes)` with a 20-byte key handle, a 2420-byte signature and a 256-byte context,
     every account holding `0x00 ‖ keyBlob key0` (`keyFrame`): `EAbi4`, `KeyCode` hold and `verify4_ctx` fires;
   * `setKey(bytes)` with a 22400-byte argument, CREATE answering address 1: `KAbi` holds and `setKey_run`
     fires. -/
import L20f.World
import L19f.Witness
set_option autoImplicit false

namespace L20f.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L19f L19f.W

/-- A key whose `tr` has 64 bytes (the blob layout does not depend on the polynomials). -/
def key0 : Key := ⟨#[], #[], List.replicate 64 0⟩

def I4c : List Nat := cd4 (List.range 20) [1, 2, 3] (List.replicate 2420 0) (List.replicate 256 0)

def X4 : Env6 := keyFrame (L19f.W.frame I4c) key0

theorem ecode4 : ECode X4.E :=
  ⟨(ecode_envOf (cdOfL I4c) I4c.length 1).code, (ecode_envOf (cdOfL I4c) I4c.length 1).jd⟩

theorem abi4c : EAbi4 X4.E 128 192 256 2720 20 3 2420 256 := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem verify4_ctx_fires : ∃ d, RunEnd6 X4 ⟨0, [], fun _ => 0, 0⟩ [] (.rev d) :=
  verify4_ctx X4 [] (fun _ => 0) 0 [] 128 192 256 2720 20 3 2420 256 ecode4 abi4c rfl rfl (by decide) key0
    (keyCode_keyFrame _ key0 rfl _)

def Ik : List Nat := [0x21, 0x8e, 0xbf, 0xa3] ++ wbytes 32 ++ wbytes 22400 ++ List.replicate 22400 0

def Xk : Env6 := ⟨L19f.W.frame Ik, fun _ => 0, fun _ => 0, fun _ _ => some (1, [])⟩

theorem kabi : KAbi Xk.E := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem setKey_fires : RunEnd6 Xk ⟨0, [], fun _ => 0, 0⟩ [] (.ret (keyOut 1)) :=
  setKey_run Xk [] (fun _ => 0) 0 [] (ecode_envOf _ _ _) kabi 1 [] rfl (by decide) (by decide)

end L20f.W
