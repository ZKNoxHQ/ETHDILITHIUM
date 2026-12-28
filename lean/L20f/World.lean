/- SPDX-License-Identifier: MIT
   L20f: ZKNOX_ethdilithium in L15's world.

   L15's world frames run in Evm5 (Evm4 with EXTCODESIZE); this contract also executes KECCAK256 and (setKey)
   CREATE, on which Evm5 fails, so its frames are taken in Evm6 (L20f/Evm6.lean) with the world's answers:
   `frame6 X w Q a I v k` is L15's `frame X w Q a I v` (code, calldata, EXTCODECOPY and EXTCODEHASH of w), the
   code sizes `xsW w`, KECCAK256 = `X.kec` (L15's abstract Keccak), and CREATE = L15's `createW X w k a` (the init
   code runs as a creation frame of w at `newAddr a I`; k frames left). Every run of the contract in L15's Evm5
   frame that does not fail is a run of `frame6` (`runN6_of_runN5`), so nothing proved in L15's model is lost;
   the contract never executes STATICCALL, so the call answers Q play no role.

   * `ecode_world`: an account whose code is the pinned runtime runs it (`ECode`, with L15's JUMPDEST analysis
     `isJD`, L20f/Jd.lean); `deployed_code`: the creation transaction of L15 (`Deployed`) with the creation code of
     tests/eth installs the runtime, and `CodeKept` keeps it.
   * `keyCode_world`: an account whose code is `0x00 ‖ keyBlob key` gives the key read its words (`KeyCode`).
   * `verify4_ctx_world`: the ctx > 255 rejection of L20f/KeyRead.lean for the deployed contract and a key
     registered in the world.
   * `setKey_world`: the setKey transaction creates the pointer account with code `0x00 ‖ data` and returns its
     address; `withCode` (the world after it) then satisfies the key registration of `verify`
     (`setKey_then_keyCode`). -/
import L20f.SetKey
import L20f.Jd
import L15.World
import L15.Calls
set_option autoImplicit false
set_option linter.deprecated false

namespace L20f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA
open MLDSA.KS.Deploy (isJD walk Ctx Returns codeOf CreateOK)
open L15 (Ext World codesOf codeFn frame xsW createW mkCtx Deployed CodeKept install)

/-- The Evm6 frame of a call of account a of world w with input I and value v (k frames left for CREATE). -/
noncomputable def frame6 (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v k : Nat) : Env6 :=
  ⟨frame X w Q a I v, xsW w, X.kec, createW X w k a⟩

/-! ### The runtime in the world -/

theorem getB_eth (p : Nat) : MLDSA.KS.Deploy.getB ethLen ethN p = ethByte p := by
  unfold MLDSA.KS.Deploy.getB ethByte
  rw [Nat.pow_mul]

theorem ethRt_getD (p : Nat) : ethRt.getD p 0 = L3c.imgB ethLen ethN p := by
  unfold ethRt L3c.imgB
  by_cases hp : p < ethLen
  · rw [if_pos hp, getB_eth, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]
    rfl
  · rw [if_neg hp, List.getD_eq_getElem?_getD, List.getElem?_eq_none (by simp; omega)]
    rfl

/-- **An account whose code is the runtime runs it** (`ECode`, with the EVM's JUMPDEST analysis). -/
theorem ecode_world (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (s : Nat) (I : List Nat)
    (v k : Nat) (hc : codesOf w s = ethRt) : ECode (frame6 X w Q s I v k).E := by
  have R := L15.frame_runsCode X w Q s I v
  rw [hc] at R
  refine ⟨fun p _ => ?_, fun d hd => R.jd d ?_⟩
  · show (frame X w Q s I v).toEnv.code p = _
    rw [R.code, ethRt_getD, L3c.imgB, if_pos (by assumption), getB_eth]
  · exact L3c.chainG_sound ethLen ethN [] _ (fun p _ => by rw [R.code, ethRt_getD]) ethJD 0 rfl chain_all d hd

theorem ethRt_bytes : ∀ x ∈ ethRt, x < 256 := by
  intro x hx
  unfold ethRt at hx
  simp only [List.mem_map, List.mem_range] at hx
  obtain ⟨p, _, rfl⟩ := hx
  unfold ethByte
  exact Nat.mod_lt _ (by decide)

theorem codes_install (out : List Nat) (hb : ∀ x ∈ out, x < 256) : (out.map UInt8.ofNat).map UInt8.toNat = out := by
  rw [List.map_map]
  conv => rhs; rw [← List.map_id out]
  apply List.map_congr_left
  intro x hx
  show (UInt8.ofNat x).toNat = x
  rw [UInt8.toNat_ofNat', Nat.mod_eq_of_lt (by have := hb x hx; omega)]

theorem ethRt_ne : ethRt ≠ [] := by
  intro h
  have : ethRt.length = 0 := by rw [h]; rfl
  unfold ethRt at this
  rw [List.length_map, List.length_range] at this
  exact absurd this (by decide)

/-- **Deployment**: the creation transaction of L15 with the creation code of tests/eth installs the runtime. -/
theorem deployed_code (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (v s : Nat) (w1 : World)
    (hinit : codeOf init = ethInit) (hd : Deployed X w0 creator init v s w1) : codesOf w1 s = ethRt := by
  obtain ⟨out, made, hret, hw⟩ := hd.ran
  obtain ⟨_, _, hout⟩ := deploy_returns _ hinit out made hret
  rw [hw]
  unfold codesOf install
  rw [if_pos rfl]
  dsimp only
  rw [hout]
  exact codes_install ethRt ethRt_bytes

theorem kept_code (w1 w2 : World) (s : Nat) (c : List Nat) (hc : codesOf w1 s = c) (hne : c ≠ [])
    (hk : CodeKept w1 w2) : codesOf w2 s = c := by
  have h1 : (w1 s).code ≠ [] := by
    intro h
    apply hne
    rw [← hc]
    show (w1 s).code.map UInt8.toNat = []
    rw [h]
    rfl
  show (w2 s).code.map UInt8.toNat = c
  rw [hk s h1]
  exact hc

/-! ### The key in the world -/

/-- **A registered key**: the account `ptr` holds `0x00 ‖ keyBlob key`. -/
theorem keyCode_world (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (s : Nat) (I : List Nat)
    (v k : Nat) (ptr : Nat) (key : Key) (htr : key.tr.length = 64) (hc : codesOf w ptr = 0 :: keyBlob key) :
    KeyCode (frame6 X w Q s I v k) ptr key := by
  refine ⟨htr, ?_, fun j => ?_⟩
  · show (w ptr).code.length = 22401
    have : (codesOf w ptr).length = 22401 := by rw [hc, List.length_cons, keyBlob_length key htr]
    rwa [codesOf, List.length_map] at this
  · show ((w ptr).code.getD j 0).toNat = _
    rw [← MLDSA.KS.Host.getD_map_toNat]
    exact congrArg (fun l => l.getD j 0) hc

/-- **verify(bytes,bytes,bytes,bytes) of the deployed contract, context longer than 255 bytes**: with a
    2420-byte signature and the key handle of a registered key, the transaction's frame reverts. -/
theorem verify4_ctx_world (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (v0 s : Nat) (w1 w2 : World)
    (hinit : codeOf init = ethInit) (hd : Deployed X w0 creator init v0 s w1) (hk : CodeKept w1 w2)
    (Q : Nat → List Nat → Option (List Nat)) (I : List Nat) (v k : Nat)
    (po mo so co pl ml sl cl : Nat) (A : EAbi4 (frame6 X w2 Q s I v k).E po mo so co pl ml sl cl)
    (hs : sl = 2420) (hp : pl = 20) (hcl : 255 < cl) (key : Key) (htr : key.tr.length = 64)
    (hkey : codesOf w2 (keyPtr (frame6 X w2 Q s I v k).E po) = 0 :: keyBlob key) :
    ∃ d, RunEnd6 (frame6 X w2 Q s I v k) ⟨0, [], fun _ => 0, 0⟩ [] (.rev d) := by
  have hc := kept_code w1 w2 s ethRt (deployed_code X w0 creator init v0 s w1 hinit hd) ethRt_ne hk
  exact verify4_ctx _ [] (fun _ => 0) 0 [] po mo so co pl ml sl cl (ecode_world X w2 Q s I v k hc) A hs hp hcl key
    (keyCode_world X w2 Q s I v k _ key htr hkey)

/-! ### setKey in the world -/

/-- The account a of w with the code c (the world after a transaction whose one CREATE made a with code c). -/
def withCode (w : World) (a : Nat) (c : List Nat) : World := fun b =>
  if b = a then { code := c.map UInt8.ofNat, stor := (w b).stor } else w b

theorem withCode_codes (w : World) (a : Nat) (c : List Nat) (hb : ∀ x ∈ c, x < 256) : codesOf (withCode w a c) a = c := by
  show ((withCode w a c) a).code.map UInt8.toNat = c
  unfold withCode
  rw [if_pos rfl]
  exact codes_install c hb

/-- A creation of `sstore2Init data` in world w makes an account whose code is `0x00 ‖ data`. -/
theorem createW_sstore2 (X : Ext) (w : World) (k s : Nat) (data : List Nat) (h : data.length + 1 < 2 ^ 32)
    (a : Nat) (c : List Nat) (hcr : createW X w k s 0 (sstore2Init data) = some (a, c)) :
    c = 0 :: data ∧ 0 < a ∧ a < 2 ^ 160 := by
  have hC := L15.createOK_mk X w k s [] 0
  obtain ⟨h0, h1, _⟩ := hC 0 _ a c hcr
  exact ⟨sstore2_code (mkCtx X w (createW X w k) s [] 0) hC 0 data h a c hcr, h0, h1⟩

theorem keyData_bytes (E : Env3) : ∀ x ∈ keyData E, x < 256 := by
  intro x hx
  unfold keyData at hx
  simp only [List.mem_map, List.mem_range] at hx
  obtain ⟨i, _, rfl⟩ := hx
  exact UInt8.toNat_lt _

/-- **setKey of the deployed contract**: if the CREATE of `sstore2Init data` succeeds at a (with code c), the
    transaction's frame returns `abi.encodePacked(a)`, c is `0x00 ‖ data`, and in the world where a holds c,
    the account a holds the data after its STOP prefix. -/
theorem setKey_world (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (v0 s : Nat) (w1 w2 : World)
    (hinit : codeOf init = ethInit) (hd : Deployed X w0 creator init v0 s w1) (hk : CodeKept w1 w2)
    (Q : Nat → List Nat → Option (List Nat)) (I : List Nat) (k : Nat)
    (A : KAbi (frame6 X w2 Q s I 0 k).E) (a : Nat) (c : List Nat)
    (hcr : createW X w2 k s 0 (sstore2Init (keyData (frame6 X w2 Q s I 0 k).E)) = some (a, c)) :
    RunEnd6 (frame6 X w2 Q s I 0 k) ⟨0, [], fun _ => 0, 0⟩ [] (.ret (keyOut a)) ∧
      codesOf (withCode w2 a c) a = 0 :: keyData (frame6 X w2 Q s I 0 k).E := by
  have hc := kept_code w1 w2 s ethRt (deployed_code X w0 creator init v0 s w1 hinit hd) ethRt_ne hk
  obtain ⟨hc0, ha0, ha⟩ := createW_sstore2 X w2 k s _ (by rw [keyData_length]; decide) a c hcr
  refine ⟨setKey_run _ [] (fun _ => 0) 0 [] (ecode_world X w2 Q s I 0 k hc) A a c hcr (by omega) ha, ?_⟩
  have hb : ∀ x ∈ c, x < 256 := by
    rw [hc0]
    intro x hx
    rcases List.mem_cons.mp hx with rfl | hx
    · decide
    · exact keyData_bytes _ x hx
  rw [withCode_codes w2 a c hb, hc0]

/-- **setKey then verify**: a key blob registered by setKey satisfies the key registration of `verify` in every
    later world (code is kept). -/
theorem setKey_then_keyCode (X : Ext) (w w' : World) (a : Nat) (c : List Nat) (key : Key) (htr : key.tr.length = 64)
    (hc : codesOf w a = 0 :: keyBlob key) (hk : CodeKept w w') (Q : Nat → List Nat → Option (List Nat)) (s : Nat)
    (I : List Nat) (v k : Nat) : KeyCode (frame6 X w' Q s I v k) a key :=
  keyCode_world X w' Q s I v k a key htr (kept_code w w' a _ hc (by simp) hk)

end L20f
