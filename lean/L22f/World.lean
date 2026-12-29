/- SPDX-License-Identifier: MIT
   L22f: the legacy ZKNOX_dilithium_sstore2 in L15's world, through L20f's Evm6 world frames (`L20f.frame6`: L15's
   frame, code sizes of the world, `X.kec`, CREATE = L15's `createW`).

   * `lcode_world`: an account whose code is the pinned runtime runs it (`LCode`, with L15's JUMPDEST analysis
     `isJD` through L22f/Jd.lean); `deployed_code`: the creation transaction of L15 (`Deployed`) with the creation
     code of tests/legacy installs the runtime; `CodeKept` keeps it (L20f `kept_code`).
   * `setKey_world`: the setKey transaction of the deployed contract creates the pointer account with code
     `0x00 ‖ data` and returns its address; with data = `keyBlob key` the pointer is a `KeyCode` in every later
     world (L20f `setKey_then_keyCode`, generic in the contract), hence `KeyReg` (L22f/Spec.lean) for the SHAKE
     expansion of pk (`setKey_then_keyReg`).
   * `verify3_badsig_world`, `verify4_badsig_world`: the reject paths for the deployed contract. -/
import L22f.SetKey
import L22f.Deploy
import L22f.Jd
import L22f.Spec
import L20f.World
set_option autoImplicit false
set_option linter.deprecated false

namespace L22f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f
open MLDSA.KS.Deploy (isJD walk Ctx Returns codeOf CreateOK)
open L15 (Ext World codesOf codeFn frame xsW createW mkCtx Deployed CodeKept install)
open L20f (Env6 RunEnd6 KAbi keyData keyOut frame6 kept_code withCode withCode_codes createW_sstore2 keyData_bytes
  codes_install KeyCode keyCode_world keyData_length)

theorem getB_leg (p : Nat) : MLDSA.KS.Deploy.getB legLen legN p = legByte p := by
  unfold MLDSA.KS.Deploy.getB legByte
  rw [Nat.pow_mul]

theorem legRt_getD (p : Nat) : legRt.getD p 0 = L3c.imgB legLen legN p := by
  unfold legRt L3c.imgB
  by_cases hp : p < legLen
  · rw [if_pos hp, getB_leg, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]
    rfl
  · rw [if_neg hp, List.getD_eq_getElem?_getD, List.getElem?_eq_none (by simp; omega)]
    rfl

/-- **An account whose code is the runtime runs it** (`LCode`, with the EVM's JUMPDEST analysis). -/
theorem lcode_world (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (s : Nat) (I : List Nat)
    (v k : Nat) (hc : codesOf w s = legRt) : LCode (frame6 X w Q s I v k).E := by
  have R := L15.frame_runsCode X w Q s I v
  rw [hc] at R
  refine ⟨fun p _ => ?_, fun d hd => R.jd d ?_⟩
  · show (frame X w Q s I v).toEnv.code p = _
    rw [R.code, legRt_getD, L3c.imgB, if_pos (by assumption), getB_leg]
  · exact L3c.chainG_sound legLen legN [] _ (fun p _ => by rw [R.code, legRt_getD]) legJD 0 rfl chain_all d hd

theorem legRt_bytes : ∀ x ∈ legRt, x < 256 := by
  intro x hx
  unfold legRt at hx
  simp only [List.mem_map, List.mem_range] at hx
  obtain ⟨p, _, rfl⟩ := hx
  unfold legByte
  exact Nat.mod_lt _ (by decide)

theorem legRt_ne : legRt ≠ [] := by
  intro h
  have : legRt.length = 0 := by rw [h]; rfl
  unfold legRt at this
  rw [List.length_map, List.length_range] at this
  exact absurd this (by decide)

/-- **Deployment**: the creation transaction of L15 with the creation code of tests/legacy installs the runtime. -/
theorem deployed_code (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (v s : Nat) (w1 : World)
    (hinit : codeOf init = legInit) (hd : Deployed X w0 creator init v s w1) : codesOf w1 s = legRt := by
  obtain ⟨out, made, hret, hw⟩ := hd.ran
  obtain ⟨_, _, hout⟩ := deploy_returns _ hinit out made hret
  rw [hw]
  unfold codesOf install
  rw [if_pos rfl]
  dsimp only
  rw [hout]
  exact codes_install legRt legRt_bytes

/-- The deployed contract, kept in a later world, runs the runtime in every frame of that world. -/
theorem lcode_deployed (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (v0 s : Nat) (w1 w2 : World)
    (hinit : codeOf init = legInit) (hd : Deployed X w0 creator init v0 s w1) (hk : CodeKept w1 w2)
    (Q : Nat → List Nat → Option (List Nat)) (I : List Nat) (v k : Nat) : LCode (frame6 X w2 Q s I v k).E :=
  lcode_world X w2 Q s I v k (kept_code w1 w2 s legRt (deployed_code X w0 creator init v0 s w1 hinit hd) legRt_ne hk)

/-- **setKey of the deployed contract**: if the CREATE of `sstore2Init data` succeeds at a (with code c), the
    transaction's frame returns `abi.encodePacked(a)`, and in the world where a holds c, a holds `0x00 ‖ data`. -/
theorem setKey_world (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (v0 s : Nat) (w1 w2 : World)
    (hinit : codeOf init = legInit) (hd : Deployed X w0 creator init v0 s w1) (hk : CodeKept w1 w2)
    (Q : Nat → List Nat → Option (List Nat)) (I : List Nat) (k : Nat)
    (A : KAbi (frame6 X w2 Q s I 0 k).E) (a : Nat) (c : List Nat)
    (hcr : createW X w2 k s 0 (sstore2Init (keyData (frame6 X w2 Q s I 0 k).E)) = some (a, c)) :
    RunEnd6 (frame6 X w2 Q s I 0 k) ⟨0, [], fun _ => 0, 0⟩ [] (.ret (keyOut a)) ∧
      codesOf (withCode w2 a c) a = 0 :: keyData (frame6 X w2 Q s I 0 k).E := by
  obtain ⟨hc0, ha0, ha⟩ := createW_sstore2 X w2 k s _ (by rw [keyData_length]; decide) a c hcr
  refine ⟨setKey_run _ [] (fun _ => 0) 0 [] (lcode_deployed X w0 creator init v0 s w1 w2 hinit hd hk Q I 0 k) A a c
    hcr (by omega) ha, ?_⟩
  have hb : ∀ x ∈ c, x < 256 := by
    rw [hc0]
    intro x hx
    rcases List.mem_cons.mp hx with rfl | hx
    · decide
    · exact keyData_bytes _ x hx
  rw [withCode_codes w2 a c hb, hc0]

/-- **setKey then verify**: if setKey received the key blob of the SHAKE expansion of pk, the pointer satisfies the
    key registration `KeyReg` in every frame of every later world. -/
theorem setKey_then_keyReg (X : Ext) (w w' : World) (a : Nat) (pk : Bytes) (nG nH : Nat) (key : Key)
    (hkey : legKey nG nH pk = some key) (htr : key.tr.length = 64)
    (hc : codesOf w a = 0 :: L19f.EthMLDSA.keyBlob key) (hk : CodeKept w w')
    (Q : Nat → List Nat → Option (List Nat)) (s : Nat) (I : List Nat) (v k : Nat) :
    KeyReg (frame6 X w' Q s I v k) a pk nG nH :=
  ⟨key, hkey, L20f.setKey_then_keyCode X w w' a [] key htr hc hk Q s I v k⟩

/-- verify(bytes,bytes32,bytes) of the deployed contract on a signature of the wrong length: the failure word, and
    FIPS 204 rejects. -/
theorem verify3_badsig_world (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (v0 s : Nat) (w1 w2 : World)
    (hinit : codeOf init = legInit) (hd : Deployed X w0 creator init v0 s w1) (hk : CodeKept w1 w2)
    (Q : Nat → List Nat → Option (List Nat)) (I : List Nat) (v k : Nat)
    (po so pl sl : Nat) (A : EAbi3 (frame6 X w2 Q s I v k).E po so pl sl) (hs : sl ≠ 2420)
    (pk M sig : Bytes) (hsig : sig.length = sl) :
    RunEnd6 (frame6 X w2 Q s I v k) ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wbytes (0xffffffff * 2^224))) ∧
      FIPS204.Verdict .l44 pk M sig [] false ∧ ¬ legVerify pk M sig [] := by
  obtain ⟨r, h1, h2⟩ := verify3_badsig_spec _ [] (fun _ => 0) 0 [] po so pl sl
    (lcode_deployed X w0 creator init v0 s w1 w2 hinit hd hk Q I v k) A hs pk M sig hsig
  exact ⟨L20f.end6_of_end _ (by simp) r, h1, h2⟩

/-- verify(bytes,bytes,bytes,bytes) of the deployed contract on a signature of the wrong length: revert, and
    FIPS 204 rejects. -/
theorem verify4_badsig_world (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (v0 s : Nat) (w1 w2 : World)
    (hinit : codeOf init = legInit) (hd : Deployed X w0 creator init v0 s w1) (hk : CodeKept w1 w2)
    (Q : Nat → List Nat → Option (List Nat)) (I : List Nat) (v k : Nat)
    (po mo so co pl ml sl cl : Nat) (A : EAbi4 (frame6 X w2 Q s I v k).E po mo so co pl ml sl cl)
    (hsz : (frame6 X w2 Q s I v k).E.cdsize < 2^32) (hs : sl ≠ 2420) (pk M sig ctx : Bytes)
    (hsig : sig.length = sl) (hctx : ctx.length ≤ 255) :
    (∃ d, RunEnd6 (frame6 X w2 Q s I v k) ⟨0, [], fun _ => 0, 0⟩ [] (.rev d)) ∧
      FIPS204.Verdict .l44 pk M sig ctx false := by
  obtain ⟨⟨d, r⟩, h1⟩ := verify4_badsig_spec _ [] (fun _ => 0) 0 [] po mo so co pl ml sl cl
    (lcode_deployed X w0 creator init v0 s w1 w2 hinit hd hk Q I v k) A hsz hs pk M sig ctx hsig hctx
  exact ⟨⟨d, L20f.end6_of_end _ (by simp) r⟩, h1⟩

end L22f
