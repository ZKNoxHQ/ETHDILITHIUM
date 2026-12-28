/- SPDX-License-Identifier: MIT
   L23d: the world form of `ethVerify_correct_of_hint` (L15's worlds, L20f's deployment): the frame of a call of the
   deployed contract reads its calldata from a finite byte list, so it reads 0 past CALLDATASIZE (`cdz`), and the
   Keccak of `Ext` is below 2^256; the deployed runtime gives `ECode`, a registered key gives `KeyCode`. -/
import L23d.Final
import L20f.World
set_option autoImplicit false

namespace L23d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f L21c
open MLDSA.KS.Deploy (codeOf)
open L15 (Ext World codesOf Deployed CodeKept)
open L22a

/-- **`cdz` holds for every frame of L15's world**: its calldata is the input list, read with default 0. -/
theorem cdz_frame6 (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v k : Nat) : ∀ i, (frame6 X w Q a I v k).E.cdsize ≤ i → (frame6 X w Q a I v k).E.toEnv.cd i = 0 := by
  intro i hi
  show MLDSA.KS.Q.cdOfL I i = 0
  unfold MLDSA.KS.Q.cdOfL
  have hi' : I.length ≤ i := hi
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none hi']
  rfl

/-- **ETH ML-DSA-44 for the deployed ZKNOX_ethdilithium contract, from `HintRun`**: a transaction calling
    `verify(bytes,bytes,bytes,bytes)` of the account s created by the deployment transaction (code kept since),
    with input I (< 2^30 bytes) whose ABI arguments are a 2420-byte signature and the 20-byte handle of an account
    holding `0x00 ‖ keyBlob key` for the reduced key expanded from pk, returns the ABI word of every verdict of
    `EthMLDSA.Verify` (ctx ≤ 255) and reverts for ctx > 255. -/
theorem ethVerify_world_of_hint (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (v0 s : Nat)
    (w1 w2 : World) (hinit : codeOf init = ethInit) (hd : Deployed X w0 creator init v0 s w1) (hkept : CodeKept w1 w2)
    (Q : Nat → List Nat → Option (List Nat)) (I : List Nat) (v k : Nat)
    (H : HintRun (frame6 X w2 Q s I v k).E)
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
          (argB (frame6 X w2 Q s I v k).E co cl) b) := by
  have hc := kept_code w1 w2 s ethRt (deployed_code X w0 creator init v0 s w1 hinit hd) ethRt_ne hkept
  exact ethVerify_correct_of_hint (frame6 X w2 Q s I v k) (ecode_world X w2 Q s I v k hc) X.kecLt
    (cdz_frame6 X w2 Q s I v k) H po mo so co pl ml sl cl A hs hp hsz key
    (keyCode_world X w2 Q s I v k _ key htr hkey) hkl pk nG nH hpk hexp enough [] (fun _ => 0) 0 []

end L23d
