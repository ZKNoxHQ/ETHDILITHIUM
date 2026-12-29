/- SPDX-License-Identifier: MIT
   L19f: non-vacuity of the hypotheses of L19f/Reject.lean. Concrete frames of the pinned runtime (`envOf`, code =
   the image, jump destinations = `ethJD`) with ABI calldata of both `verify` entries: a 20-byte key handle, a
   100-byte signature (wrong length) or a 2420-byte signature with a 21-byte handle. Every field of `EAbi3` /
   `EAbi4` is decided in the kernel, and the reject theorems fire on them. -/
import L19f.Reject
set_option autoImplicit false

namespace L19f.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q

def pad32 (l : List Nat) : List Nat := l ++ List.replicate ((32 - l.length % 32) % 32) 0

/-- `verify(bytes pk, bytes32 m, bytes sig)` with the canonical head. -/
def cd3 (pk dig sig : List Nat) : List Nat :=
  [0x02, 0x4a, 0xd3, 0x18] ++ wbytes 96 ++ dig ++ wbytes (128 + (pad32 pk).length) ++ wbytes pk.length ++ pad32 pk
    ++ wbytes sig.length ++ pad32 sig

/-- `verify(bytes pk, bytes m, bytes sig, bytes ctx)` with the canonical head. -/
def cd4 (pk m sig ctx : List Nat) : List Nat :=
  let o1 := 128
  let o2 := o1 + 32 + (pad32 pk).length
  let o3 := o2 + 32 + (pad32 m).length
  let o4 := o3 + 32 + (pad32 sig).length
  [0x06, 0x78, 0x74, 0xcf] ++ wbytes o1 ++ wbytes o2 ++ wbytes o3 ++ wbytes o4
    ++ wbytes pk.length ++ pad32 pk ++ wbytes m.length ++ pad32 m ++ wbytes sig.length ++ pad32 sig
    ++ wbytes ctx.length ++ pad32 ctx

def frame (I : List Nat) : Env3 := envOf (cdOfL I) I.length 1

def I3a : List Nat := cd3 (List.range 20) (List.replicate 32 7) (List.replicate 100 0)
def I3b : List Nat := cd3 (List.range 21) (List.replicate 32 7) (List.replicate 2420 0)
def I4a : List Nat := cd4 (List.range 20) [1, 2, 3] (List.replicate 100 0) []
def I4b : List Nat := cd4 (List.range 21) [1, 2, 3] (List.replicate 2420 0) [9]

theorem abi3a : EAbi3 (frame I3a) 96 160 20 100 := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem abi3b : EAbi3 (frame I3b) 96 160 21 2420 := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem abi4a : EAbi4 (frame I4a) 128 192 256 416 20 3 100 0 := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem abi4b : EAbi4 (frame I4b) 128 192 256 2720 21 3 2420 1 := by
  refine ⟨?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

theorem verify3_badsig_fires :
    RunEnd (frame I3a) ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wbytes (0xffffffff * 2^224))) :=
  verify3_badsig _ _ _ _ _ 96 160 20 100 (ecode_envOf _ _ _) abi3a (by decide)

theorem verify3_badpk_fires : ∃ d, RunEnd (frame I3b) ⟨0, [], fun _ => 0, 0⟩ [] (.rev d) :=
  verify3_badpk _ _ _ _ _ 96 160 21 2420 (ecode_envOf _ _ _) abi3b rfl (by decide)

theorem verify4_badsig_fires : ∃ d, RunEnd (frame I4a) ⟨0, [], fun _ => 0, 0⟩ [] (.rev d) :=
  verify4_badsig _ _ _ _ _ 128 192 256 416 20 3 100 0 (ecode_envOf _ _ _) abi4a (by decide)

theorem verify4_badpk_fires : ∃ d, RunEnd (frame I4b) ⟨0, [], fun _ => 0, 0⟩ [] (.rev d) :=
  verify4_badpk _ _ _ _ _ 128 192 256 2720 21 3 2420 1 (ecode_envOf _ _ _) abi4b rfl (by decide)

end L19f.W
