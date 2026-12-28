/- SPDX-License-Identifier: MIT
   L14b: the environment of DFQ87X2 (`HostEnv87`, L5k) derived from its deployment and the account model
   (port of L5j/World.lean).

   The account model is that of L3b/L10 (`Codes`, `Installed`, `RunsCode`, `FrameOf`, `ExtCodeOf`, L10's
   `CallModelD`) with L5j's `ExtSizeOf` (EXTCODESIZE reads the length of the code). The key registration of
   DFQ87X2 is `KeyReg87`: slot 0 holds the address of key contract 0; key contract cc < 6 at `addr cc` has the
   code `S87.slabCode key (firstC cc) (nqC cc) 384 ++ dir cc` (L5d's layout); the directory of contract 0 has
   224 bytes: the addresses of contracts 1 to 5 (32-byte big-endian words), then tr.

   * `slabImage87_length`: the code of key contract 0 has 23618 bytes whatever the key (shape argument).
   * `selfCall87_of_D`: `SelfCall87` (L5k) from `CallModelD.self` and the deployed runtime.
   * `term87_of_D`: the calls to the terminal kernel run QT87.termImage (L5).
   * **`deployed_env87`**: `HostEnv87 E xs key shakeH C.self helper (C.codehash helper) C.self T …`. -/
import L14b.RtCode87
import L14b.Nist87
import L5j.World

set_option autoImplicit false
set_option linter.deprecated false

namespace L14b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes Installed RunsCode FrameOf ExtCodeOf Ctx Returns JdOK HelperRest helperImg shp enc_shp
  assemble_len_shp getD_map_toNat map_ofNat_toNat)
open MLDSA.KS.H87 (HostEnv87 SelfCall87 KernelCode87)
open MLDSA.KS.Helper (shakeH)
open L10 (CallModelD selfOf selfOf_spec helperRest_of_D helperImg_length)
open L5j (ExtSizeOf helperImg_head)

/-! The key registration. -/

/-- The registration of an ML-DSA-87 key for DFQ87X2: slot 0, the code of the six key contracts and the
    224-byte directory of contract 0 (addresses of contracts 1 to 5, then tr). -/
structure KeyReg87 (E : Env3) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  root : E.sload 0 = addr 0
  addrLt : ∀ cc, addr cc < 2^256
  code : ∀ cc, cc < 6 →
    W (addr cc) = (S87.slabCode key (L5d.firstC cc) (L5d.nqC cc) 384 ++ dir cc).map UInt8.toNat
  dirLen : (dir 0).length = 224
  dirAddr : ∀ cc, cc < 5 → ∀ i, i < 32 → ((dir 0).getD (32 * cc + i) 0).toNat = Dec.bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → ((dir 0).getD (160 + i) 0).toNat = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64

/-! The length of the code of key contract 0 does not depend on the key. -/

theorem rowOps_shp87 (b : Nat) (A : Nat → Nat → Nat) :
    (S87.rowOps b A).map shp = (S87.rowOps b (fun _ _ => 0)).map shp := by
  simp [S87.rowOps, shp]

theorem hdrOps_shp87 (f : Bool) (m : Nat) (K : Nat × Nat × Nat) :
    (S87.hdrOps f m K).map shp = (S87.hdrOps f m (0, 0, 0)).map shp := by
  cases f <;> simp [S87.hdrOps, shp]

theorem rowsOps_shp87 (st m : Nat) (A : Nat → Nat → Nat → Nat) :
    (S87.rowsOps st m A).map shp = (S87.rowsOps st m (fun _ _ _ => 0)).map shp := by
  simp only [S87.rowsOps, List.map_append]
  rw [rowOps_shp87 _ (A 0), rowOps_shp87 _ (A 1), rowOps_shp87 _ (A 2), rowOps_shp87 _ (A 3), rowOps_shp87 _ (A 4),
    rowOps_shp87 _ (A 5), rowOps_shp87 _ (A 6), rowOps_shp87 _ (A 7), rowOps_shp87 _ (fun _ _ => 0)]

theorem quartetOps_shp87 (f : Bool) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat → Nat) :
    (S87.quartetOps f st m K A).map shp = (S87.quartetOps f st m (0, 0, 0) (fun _ _ _ => 0)).map shp := by
  simp only [S87.quartetOps, List.map_append]
  rw [hdrOps_shp87, rowsOps_shp87]

theorem quartetsOps_shp87 (st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) :
    ∀ (f : Bool) (L : List Nat), (S87.quartetsOps st KK AA f L).map shp =
      (S87.quartetsOps st (fun _ => (0, 0, 0)) (fun _ _ _ _ => 0) f L).map shp
  | _, [] => rfl
  | f, m :: L => by
    simp only [S87.quartetsOps, List.map_append]
    rw [quartetOps_shp87, quartetOps_shp87 _ _ _ ((fun _ => ((0 : Nat), (0 : Nat), (0 : Nat))) m),
      quartetsOps_shp87 st KK AA false L]

theorem slabImage87_length (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) :
    (S87.slabImage 11 384 KK AA).length = 23618 := by
  have e : (S87.slabProg 11 384 KK AA).map shp =
      (S87.slabProg 11 384 (fun _ => (0, 0, 0)) (fun _ _ _ _ => 0)).map shp := by
    simp only [S87.slabProg, List.map_append]
    rw [quartetsOps_shp87]
  have h0 : (S87.slabImage 11 384 (fun _ => (0, 0, 0)) (fun _ _ _ _ => 0)).length = 23618 := by decide +kernel
  unfold S87.slabImage at *
  rw [← assemble_len_shp, e, assemble_len_shp, h0]

theorem slabCode87_length (key : Key) : (S87.slabCode key 0 11 384).length = 23618 := slabImage87_length _ _

/-- The first byte of a key contract is PUSH27 (the modulus of the first quartet). -/
theorem slabCode87_head (key : Key) (first nq st : Nat) (hnq : 0 < nq) (rest : List UInt8) :
    ((S87.slabCode key first nq st ++ rest).getD 0 0).toNat = 0x7a := by
  obtain ⟨n, rfl⟩ : ∃ n, nq = n + 1 := ⟨nq - 1, by omega⟩
  simp [S87.slabCode, S87.slabImage, S87.slabProg, List.range_succ_eq_map, S87.quartetsOps, S87.quartetOps,
    S87.hdrOps, assemble, enc]

theorem slab_ne_helper87 (E : Env3) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg87 E W key addr dir) (helper : Nat) (hH : W helper = helperImg) (cc : Nat) (hcc : cc < 6) :
    addr cc ≠ helper := by
  intro e
  have h1 := congrArg (fun l => l.getD 0 0) ((K.code cc hcc).symm.trans (e ▸ hH))
  rw [getD_map_toNat, slabCode87_head key _ _ _ (by unfold L5d.nqC; split <;> decide), helperImg_head] at h1
  exact absurd h1 (by decide)

/-! The terminal kernel of ML-DSA-87. -/

theorem imgLit_template87 : imgLit = QT87.templateB := by decide +kernel

theorem imgLit_image87 : imgLit.map UInt8.ofNat = QT87.termImage := by
  rw [imgLit_template87, ← QT87.template_eq, List.map_map]
  conv => rhs; rw [← List.map_id QT87.termImage]
  apply List.map_congr_left
  intro x _
  simp

theorem term87_of_D (E : Env3) (W : Codes) (s helper : Nat) (CM : CallModelD E W s helper) (T : Nat)
    (hT : W T = imgLit) (hH : W helper = helperImg) :
    ∀ I, I.length = 8192 → E.toEnv.call T I = runCode QT87.termImage I := by
  have hne : T ≠ helper := by
    intro e; subst e
    have := congrArg List.length (hT.symm.trans hH)
    rw [imgLit_length, helperImg_length] at this
    exact absurd this (by decide)
  intro I _
  rw [runCode_of _ _ _ (QT87.term_exec (cdOfL I))]
  apply CM.straight T hne
  rw [hT, imgLit_image87]
  exact QT87.term_exec _

/-! The calls of the contract to itself. -/

theorem selfCall87_of_D (E : Env3) (W : Codes) (s helper : Nat) (CM : CallModelD E W s helper) (h hs T : Nat)
    (hW : W s = rtOut h s hs T) (hsl : s < 2 ^ 256) : SelfCall87 E s (selfOf CM) where
  cd K := (selfOf_spec CM K).1.cd
  size K := (selfOf_spec CM K).1.size
  code K := kernelCode87_of_rt _ h s hs T (fun p => by rw [(selfOf_spec CM K).1.code p, hW])
    (selfOf_spec CM K).1.jd (selfOf_spec CM K).1.self hsl
  ret K := (selfOf_spec CM K).2

/-! The environment. -/

/-- **The environment of DFQ87X2 from its deployment and the account model.** -/
theorem deployed_env87 (key : Key) (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat)
    (hret : Returns C out [(T, imgLit)]) (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87 E W key addr dir) :
    HostEnv87 E xs key shakeH C.self helper (C.codehash helper) C.self T (selfOf CM) addr dir := by
  obtain ⟨T', hT0, hT', hm', hout⟩ := deploy_returns C helper D out _ hret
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
  have hlen0 : (W (addr 0)).length = 23842 := by
    rw [hW0, List.length_map, List.length_append]
    show (S87.slabCode key 0 11 384).length + _ = _
    rw [slabCode87_length, K.dirLen]
  have hx0 : ∀ i, E.extcode (addr 0) i = ((S87.slabCode key 0 11 384 ++ dir 0).getD i 0).toNat := by
    intro i; rw [hX, hW0, getD_map_toNat]; rfl
  have hdir : ∀ j, E.extcode (addr 0) (23618 + j) = ((dir 0).getD j 0).toNat := by
    intro j
    rw [hx0, List.getD_eq_getElem?_getD, List.getElem?_append_right (by rw [slabCode87_length]; omega),
      slabCode87_length, show 23618 + j - 23618 = j by omega, ← List.getD_eq_getElem?_getD]
  exact
  { host := hostCode87_of_rt E helper C.self (C.codehash helper) T hc hE.jd hh hsl (D.codehash helper) (by omega)
    glue := deployed_glue87 E helper C.self (C.codehash helper) T hc
    inv := deployed_inv87 E helper C.self (C.codehash helper) T hc
    gjd := gjd_rt87 E helper C.self (C.codehash helper) T hc hE.jd
    self := selfCall87_of_D E W C.self helper CM helper (C.codehash helper) T hWs hsl
    helperHash := hhash
    shake := R.shake
    shakeLen := R.shakeLen
    shakeBytes := R.shakeBytes
    term := term87_of_D E W C.self helper CM T hWT hH
    root := K.root
    rootSize := by rw [hXS, hlen0]
    addrLt := K.addrLt
    codeBytes := fun i => by rw [hx0]; exact UInt8.toNat_lt _
    dirAddr := fun cc hcc i hi => by
      rw [show 23618 + 32 * cc + i = 23618 + (32 * cc + i) by omega, hdir]
      exact K.dirAddr cc hcc i hi
    dirTr := fun i hi => by
      rw [show 23618 + 160 + i = 23618 + (160 + i) by omega, hdir]
      exact K.dirTr i hi
    trLen := K.trLen
    slab := fun cc hcc I => by
      have h1 : L5d.nqC cc ≤ 64 := by unfold L5d.nqC; split <;> omega
      have h4 : 384 * 7 + 32 * L5d.nqC cc + 56 < 65536 := by unfold L5d.nqC; split <;> omega
      rw [runCode_of _ _ _ (S87.slabCode_exec key _ _ _ h1 h4 (cdOfL I) (dir cc))]
      apply CM.straight _ (slab_ne_helper87 E W key addr dir K helper hH cc hcc)
      rw [K.code cc hcc, map_ofNat_toNat]
      exact S87.slabCode_exec key _ _ _ h1 h4 _ _ }

end L14b
