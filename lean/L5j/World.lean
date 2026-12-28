/- SPDX-License-Identifier: MIT
   L5j: the environment of DFQ44X2 (`HostEnv44`, L5f) derived from its deployment and the account model.

   The account model is that of L3b/L10 (`Codes`, `Installed`, `RunsCode`, `FrameOf`, `ExtCodeOf`, L10's
   `CallModelD`), with one addition for the semantics Evm5 of L5f: `ExtSizeOf xs W`, EXTCODESIZE reads the
   length of the code of the account. The key registration of DFQ44X2 is `KeyReg44`: slot 0 holds the
   address of key contract 0; key contract cc < 3 at `addr cc` has the code
   `S44.slabCode key (first44 cc) (nq44 cc) (st44 cc) ++ dir cc` (L5c's layout); the directory of contract 0
   has 128 bytes: the addresses of contracts 1 and 2 (32-byte big-endian words), then tr.

   * `slabImage44_length`: the code of key contract 0 has 17898 bytes whatever the key (shape argument).
   * `selfCall44_of_D`: `SelfCall44` (L5f) from `CallModelD.self` and the deployed runtime.
   * `term44_of_D`: the calls to the terminal kernel run QT44.termImage (L5).
   * **`deployed_env44`**: `HostEnv44 E xs key shakeH C.self helper (C.codehash helper) C.self T …`. -/
import L5j.RtCode
import L5j.Nist
import Headline.World

set_option autoImplicit false
set_option linter.deprecated false

namespace L5j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes Installed RunsCode FrameOf ExtCodeOf Ctx Returns JdOK HelperRest helperImg shp enc_shp
  assemble_len_shp getD_map_toNat map_ofNat_toNat)
open MLDSA.KS.H44 (HostEnv44 SelfCall44 KernelCode44)
open MLDSA.KS.Helper (shakeH)
open L10 (CallModelD selfOf selfOf_spec helperRest_of_D helperImg_length)

/-! The account model: EXTCODESIZE, the key registration. -/

/-- EXTCODESIZE of the frame (`xs`, Evm5) is the length of the code of the account. -/
def ExtSizeOf (xs : Nat → Nat) (W : Codes) : Prop := ∀ a, xs a = (W a).length

/-- The registration of an ML-DSA-44 key for DFQ44X2: slot 0, the code of the three key contracts and the
    128-byte directory of contract 0 (addresses of contracts 1 and 2, then tr). -/
structure KeyReg44 (E : Env3) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  root : E.sload 0 = addr 0
  addrLt : ∀ cc, addr cc < 2^256
  code : ∀ cc, cc < 3 →
    W (addr cc) = (S44.slabCode key (L5c.first44 cc) (L5c.nq44 cc) (L5c.st44 cc) ++ dir cc).map UInt8.toNat
  dirLen : (dir 0).length = 128
  dirAddr : ∀ cc, cc < 2 → ∀ i, i < 32 → ((dir 0).getD (32 * cc + i) 0).toNat = Dec.bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → ((dir 0).getD (64 + i) 0).toNat = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64

/-! The length of the code of key contract 0 does not depend on the key. -/

theorem rowOps_shp44 (b : Nat) (A : Nat → Nat) :
    (S44.rowOps b A).map shp = (S44.rowOps b (fun _ => 0)).map shp := by
  simp [S44.rowOps, shp]

theorem hdrOps_shp44 (f : Bool) (m : Nat) (K : Nat × Nat × Nat) :
    (S44.hdrOps f m K).map shp = (S44.hdrOps f m (0, 0, 0)).map shp := by
  cases f <;> simp [S44.hdrOps, shp]

theorem rowsOps_shp44 (st m : Nat) (A : Nat → Nat → Nat) :
    (S44.rowsOps st m A).map shp = (S44.rowsOps st m (fun _ _ => 0)).map shp := by
  simp only [S44.rowsOps, List.map_append]
  rw [rowOps_shp44 _ (A 0), rowOps_shp44 _ (A 1), rowOps_shp44 _ (A 2), rowOps_shp44 _ (A 3),
    rowOps_shp44 _ (fun _ => 0)]

theorem quartetOps_shp44 (f : Bool) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat) :
    (S44.quartetOps f st m K A).map shp = (S44.quartetOps f st m (0, 0, 0) (fun _ _ => 0)).map shp := by
  simp only [S44.quartetOps, List.map_append]
  rw [hdrOps_shp44, rowsOps_shp44]

theorem quartetsOps_shp44 (st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) :
    ∀ (f : Bool) (L : List Nat), (S44.quartetsOps st KK AA f L).map shp =
      (S44.quartetsOps st (fun _ => (0, 0, 0)) (fun _ _ _ => 0) f L).map shp
  | _, [] => rfl
  | f, m :: L => by
    simp only [S44.quartetsOps, List.map_append]
    rw [quartetOps_shp44, quartetOps_shp44 _ _ _ ((fun _ => ((0 : Nat), (0 : Nat), (0 : Nat))) m),
      quartetsOps_shp44 st KK AA false L]

theorem slabImage44_length (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) :
    (S44.slabImage 22 736 KK AA).length = 17898 := by
  have e : (S44.slabProg 22 736 KK AA).map shp = (S44.slabProg 22 736 (fun _ => (0, 0, 0)) (fun _ _ _ => 0)).map shp := by
    simp only [S44.slabProg, List.map_append]
    rw [quartetsOps_shp44]
  have h0 : (S44.slabImage 22 736 (fun _ => (0, 0, 0)) (fun _ _ _ => 0)).length = 17898 := by decide +kernel
  unfold S44.slabImage at *
  rw [← assemble_len_shp, e, assemble_len_shp, h0]

theorem slabCode44_length (key : Key) : (S44.slabCode key 0 22 736).length = 17898 := slabImage44_length _ _

/-- The first byte of a key contract is PUSH27 (the modulus of the first quartet). -/
theorem slabCode44_head (key : Key) (first nq st : Nat) (hnq : 0 < nq) (rest : List UInt8) :
    ((S44.slabCode key first nq st ++ rest).getD 0 0).toNat = 0x7a := by
  obtain ⟨n, rfl⟩ : ∃ n, nq = n + 1 := ⟨nq - 1, by omega⟩
  simp [S44.slabCode, S44.slabImage, S44.slabProg, List.range_succ_eq_map, S44.quartetsOps, S44.quartetOps,
    S44.hdrOps, assemble, enc]

theorem helperImg_head : helperImg.getD 0 0 = 0x68 := by decide +kernel

theorem slab_ne_helper (E : Env3) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg44 E W key addr dir) (helper : Nat) (hH : W helper = helperImg) (cc : Nat) (hcc : cc < 3) :
    addr cc ≠ helper := by
  intro e
  have h1 := congrArg (fun l => l.getD 0 0) ((K.code cc hcc).symm.trans (e ▸ hH))
  rw [getD_map_toNat, slabCode44_head key _ _ _ (by rcases (show cc = 0 ∨ cc = 1 ∨ cc = 2 by omega) with rfl | rfl | rfl
    <;> decide), helperImg_head] at h1
  exact absurd h1 (by decide)

/-! The terminal kernel of ML-DSA-44. -/

theorem imgLit_template : imgLit = QT44.templateB := by decide +kernel

theorem imgLit_image : imgLit.map UInt8.ofNat = QT44.termImage := by
  rw [imgLit_template, ← QT44.template_eq, List.map_map]
  conv => rhs; rw [← List.map_id QT44.termImage]
  apply List.map_congr_left
  intro x _
  simp

theorem term44_of_D (E : Env3) (W : Codes) (s helper : Nat) (CM : CallModelD E W s helper) (T : Nat)
    (hT : W T = imgLit) (hH : W helper = helperImg) :
    ∀ I, I.length = 10240 → E.toEnv.call T I = runCode QT44.termImage I := by
  have hne : T ≠ helper := by
    intro e; subst e
    have := congrArg List.length (hT.symm.trans hH)
    rw [imgLit_length, helperImg_length] at this
    exact absurd this (by decide)
  intro I _
  rw [runCode_of _ _ _ (QT44.term_exec (cdOfL I))]
  apply CM.straight T hne
  rw [hT, imgLit_image]
  exact QT44.term_exec _

/-! The calls of the contract to itself. -/

theorem selfCall44_of_D (E : Env3) (W : Codes) (s helper : Nat) (CM : CallModelD E W s helper) (h hs T : Nat)
    (hW : W s = rtOut h s hs T) (hsl : s < 2 ^ 256) : SelfCall44 E s (selfOf CM) where
  cd K := (selfOf_spec CM K).1.cd
  size K := (selfOf_spec CM K).1.size
  code K := kernelCode44_of_rt _ h s hs T (fun p => by rw [(selfOf_spec CM K).1.code p, hW])
    (selfOf_spec CM K).1.jd (selfOf_spec CM K).1.self hsl
  ret K := (selfOf_spec CM K).2

/-! The environment. -/

/-- **The environment of DFQ44X2 from its deployment and the account model.** -/
theorem deployed_env44 (key : Key) (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat)
    (hret : Returns C out [(T, imgLit)]) (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44 E W key addr dir) :
    HostEnv44 E xs key shakeH C.self helper (C.codehash helper) C.self T (selfOf CM) addr dir := by
  obtain ⟨T', _, hT', hm', hout⟩ := deploy_returns C helper D out _ hret
  have hTT : T = T' := congrArg (fun l => (l.headD (0, [])).1) hm'
  subst hTT
  have hWs : W C.self = rtOut helper C.self (C.codehash helper) T := by rw [hW.self, hout]
  have hWT : W T = imgLit := hW.made (T, imgLit) (List.mem_singleton.mpr rfl)
  have R : HelperRest E shakeH helper := helperRest_of_D E W C.self helper CM hH hhuge
  have hc : ∀ p, E.toEnv.code p = (rtOut helper C.self (C.codehash helper) T).getD p 0 := by
    intro p; rw [hE.code p, hWs]
  have hh : helper < 2 ^ 256 := by have := D.helperLt; omega
  have hsl : C.self < 2 ^ 256 := D.self
  have hW0 := K.code 0 (by decide)
  have hlen0 : (W (addr 0)).length = 18026 := by
    rw [hW0, List.length_map, List.length_append]
    show (S44.slabCode key 0 22 736).length + _ = _
    rw [slabCode44_length, K.dirLen]
  have hx0 : ∀ i, E.extcode (addr 0) i = ((S44.slabCode key 0 22 736 ++ dir 0).getD i 0).toNat := by
    intro i; rw [hX, hW0, getD_map_toNat]; rfl
  have hdir : ∀ j, E.extcode (addr 0) (17898 + j) = ((dir 0).getD j 0).toNat := by
    intro j
    rw [hx0, List.getD_eq_getElem?_getD, List.getElem?_append_right (by rw [slabCode44_length]; omega),
      slabCode44_length, show 17898 + j - 17898 = j by omega, ← List.getD_eq_getElem?_getD]
  exact
  { host := hostCode_of_rt E helper C.self (C.codehash helper) T hc hE.jd hh hsl (D.codehash helper)
    stage := recCode_of_rt E helper C.self (C.codehash helper) T hc hE.jd (by omega)
    glue := deployed_glue E helper C.self (C.codehash helper) T hc
    inv := deployed_inv E helper C.self (C.codehash helper) T hc
    gjd := gjd_rt E helper C.self (C.codehash helper) T hc hE.jd
    tLt := by omega
    self := selfCall44_of_D E W C.self helper CM helper (C.codehash helper) T hWs hsl
    helperHash := hhash
    shake := R.shake
    shakeLen := R.shakeLen
    shakeBytes := R.shakeBytes
    term := term44_of_D E W C.self helper CM T hWT hH
    root := K.root
    rootSize := by rw [hXS, hlen0]
    addrLt := K.addrLt
    codeBytes := fun i => by rw [hx0]; exact UInt8.toNat_lt _
    dirAddr := fun cc hcc i hi => by
      rw [show 17898 + 32 * cc + i = 17898 + (32 * cc + i) by omega, hdir]
      exact K.dirAddr cc hcc i hi
    dirTr := fun i hi => by
      rw [show 17898 + 64 + i = 17898 + (64 + i) by omega, hdir]
      exact K.dirTr i hi
    trLen := K.trLen
    slab := fun cc hcc I => by
      obtain ⟨h1, -, -, h4, -⟩ := L5c.shape44 cc hcc
      rw [runCode_of _ _ _ (S44.slabCode_exec key _ _ _ h1 h4 (cdOfL I) (dir cc))]
      apply CM.straight _ (slab_ne_helper E W key addr dir K helper hH cc hcc)
      rw [K.code cc hcc, map_ofNat_toNat]
      exact S44.slabCode_exec key _ _ _ h1 h4 _ _ }

end L5j
