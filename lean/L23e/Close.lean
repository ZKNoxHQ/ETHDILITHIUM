/- SPDX-License-Identifier: MIT
   L23e: ZKNOX_ethdilithium closed: L23d's final theorems with L23c's `hintRun` (the hint parser
   `_parseHintCalldata44`, proved for every frame) in place of their last hypothesis `HintRun`. -/
import L23d.World
import L23c.Hint
set_option autoImplicit false

namespace L23e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f L21c
open MLDSA.KS.Deploy (codeOf)
open L15 (Ext World codesOf Deployed CodeKept)
open L22a

/-- **ETH ML-DSA-44 on the ZKNOX_ethdilithium bytecode** (frame form): `L23d.ethVerify_correct_of_hint` with
    `L23c.hintRun`. -/
theorem ethVerify_correct (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (cdz : ∀ i, X.E.cdsize ≤ i → X.E.toEnv.cd i = 0)
    (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl = 20) (hsz : X.E.cdsize < 2 ^ 30) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (hkl : KeyLt key)
    (pk : Bytes) (nG nH : Nat)
    (hpk : pk.length = 1312) (hkey : expandNoble .l44 (xof X.keccak nG nH) pk = some key)
    (enough : FIPS204.Enough .l44 (xof X.keccak nG nH) pk (argB X.E so 2420))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∀ b, EthMLDSA.Verify .l44 X.keccak nG nH pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) = some b →
      RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes (if b then 1 else 0)))) ∧
    (255 < cl → (∃ d, RunEnd6 X ⟨0, S, mem, rds⟩ buf (.rev d)) ∧
      ∀ b, ¬ EthMLDSA.Verdict .l44 X.keccak pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) b ∧
        ¬ FIPS204.Verdict .l44 pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) b) :=
  L23d.ethVerify_correct_of_hint X C hk cdz (L23c.hintRun X.E) po mo so co pl ml sl cl A hs hp hsz key K hkl pk
    nG nH hpk hkey enough S mem rds buf

/-- **ETH ML-DSA-44 for the deployed ZKNOX_ethdilithium contract** (L15 world form, no `cdz`, no `HintRun`). -/
theorem ethVerify_world (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (v0 s : Nat)
    (w1 w2 : World) (hinit : codeOf init = ethInit) (hd : Deployed X w0 creator init v0 s w1) (hkept : CodeKept w1 w2)
    (Q : Nat → List Nat → Option (List Nat)) (I : List Nat) (v k : Nat)
    (po mo so co pl ml sl cl : Nat) (A : EAbi4 (frame6 X w2 Q s I v k).E po mo so co pl ml sl cl)
    (hs : sl = 2420) (hp : pl = 20) (hsz : I.length < 2 ^ 30) (key : Key) (htr : key.tr.length = 64)
    (hkey : codesOf w2 (keyPtr (frame6 X w2 Q s I v k).E po) = 0 :: keyBlob key) (hkl : KeyLt key)
    (pk : Bytes) (nG nH : Nat) (hpk : pk.length = 1312) (hexp : expandNoble .l44 (xof X.kec nG nH) pk = some key)
    (enough : FIPS204.Enough .l44 (xof X.kec nG nH) pk (argB (frame6 X w2 Q s I v k).E so 2420)) :
    (∀ b, EthMLDSA.Verify .l44 X.kec nG nH pk (argB (frame6 X w2 Q s I v k).E mo ml)
        (argB (frame6 X w2 Q s I v k).E so 2420) (argB (frame6 X w2 Q s I v k).E co cl) = some b →
      RunEnd6 (frame6 X w2 Q s I v k) ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wbytes (if b then 1 else 0)))) ∧
    (255 < cl → (∃ d, RunEnd6 (frame6 X w2 Q s I v k) ⟨0, [], fun _ => 0, 0⟩ [] (.rev d)) ∧
      ∀ b, ¬ EthMLDSA.Verdict .l44 X.kec pk (argB (frame6 X w2 Q s I v k).E mo ml)
          (argB (frame6 X w2 Q s I v k).E so 2420) (argB (frame6 X w2 Q s I v k).E co cl) b ∧
        ¬ FIPS204.Verdict .l44 pk (argB (frame6 X w2 Q s I v k).E mo ml) (argB (frame6 X w2 Q s I v k).E so 2420)
          (argB (frame6 X w2 Q s I v k).E co cl) b) :=
  L23d.ethVerify_world_of_hint X w0 creator init v0 s w1 w2 hinit hd hkept Q I v k
    (L23c.hintRun _) po mo so co pl ml sl cl A hs hp hsz key htr hkey hkl pk nG nH hpk hexp enough

end L23e
