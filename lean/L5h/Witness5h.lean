/- SPDX-License-Identifier: MIT
   L5h: non-vacuity of the new hypothesis structures and Props of L5h.

   `XofN44` (the XOF of the base model that the helper and the sponge compute) holds for SHAKE of FIPS 202
   at every budget and every n (`xofN44_nonvacuous`), for both `shakeK` and `shakeH`.
   `StageTail44` and `MuRun44` are not assumed by the final theorems: they are derived from `HostEnv44`
   with `Host.PermEnv` (resp. `Host.Perm800`) by `stageTail_n44` and `muRun44_any` below.
   `Host.Perm800` follows from `Host.PermEnv` for `shakeK` and `shakeH` (`perm800_shakeK44`,
   `perm800_shakeH44`). -/
import L5h.CtxFull44

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm3
open MLDSA.KS.Host (Abi4 PermEnv Perm800 tapeN shakeK keccakF)
open MLDSA.KS.Helper (shakeH)

/-- `XofN44` is satisfiable, at every n: by the SHAKE of FIPS 202 with the helper `shakeK` or `shakeH`. -/
theorem xofN44_nonvacuous (n : Nat) :
    (∃ X0, XofN44 X0 shakeK keccakF n) ∧ (∃ X0, XofN44 X0 shakeH keccakF n) :=
  ⟨⟨_, xofN44_fips 0 n⟩, ⟨_, xofN44_shakeH 0 n⟩⟩

/-- The stage that computes µ, for a transcript of any length, from the environment. -/
theorem muRun44_any (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P) (so : Nat) (msg ctx : Bytes) (hlt : 66 + ctx.length + msg.length < 2^256) :
    MuRun44 E xs H key helper fw so msg ctx := by
  by_cases h800 : 66 + ctx.length + msg.length = 800
  · exact mu_800_44 key H E xs impl helper hash fw T callee addr dir X P Y so msg ctx h800
  · exact mu_ne800_44 key H E xs impl helper hash fw T callee addr dir X so msg ctx hlt h800

/-- The stage tail of every challenge that the sampler draws from some tape `tapeN H P n`, from the
    environment. -/
theorem stageTail44_of_env (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (ct : List Nat) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l44 (Rec.sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) = some c) :
    StageTail44 E key H fw helper sigoff dir ct c :=
  stageTail_n44 key H E xs impl helper hash fw T callee addr dir X P Y sigoff ct n c hc

end MLDSA.KS.H44
