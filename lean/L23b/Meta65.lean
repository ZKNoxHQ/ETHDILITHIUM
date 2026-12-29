/- SPDX-License-Identifier: MIT
   L23b: **the generic ML-DSA-65 verifier, metadata-independent** (ZKNOX_dilithium65 as compiled for HegotaDevnet).

   `VCode65M`: L12's `VCode65` with the code constrained only below `ws65` = 5234 (the CBOR metadata that solc
   appends after the final INVALID at 5233 may be anything) and the jump destinations below `ws65` (true of the
   EVM's JUMPDEST analysis when no metadata byte is 0x5b: `jdIn_of_isJD`). `Frame65M`: `Frame65` with `VCode65M`.

   `frame65_meta`: from a frame F of `Frame65M`, the frame `patch65 F` (F with the pinned bytes from 5234 on) is a
   frame of `Frame65`, with the same calls, and runs exactly as F (`Sealed`: `seal65`, a walk of the pinned image).
   `verifierModel65S_of_meta`: L12g's world model `VerifierModel65S` (on which L12j/L17e/L17g/L19a's ML-DSA-65
   results are stated) follows from the same model over `Frame65M` frames, for any helper code hc.
   `verifierCallV65_meta`: L12j's `verifierCallV65` for such frames.

   `devCode65`: the devnet runtime (pinned image below 5234, the devnet's metadata `dev65Meta` after it, checked
   by tools/l23b_gen.py against the solc output); `dev65_no5b`: no 0x5b from 5234 on; `vcode65M_dev`: a frame
   running it (immutables 0, jump destinations `v65JD`) satisfies `VCode65M` (non-vacuity). -/
import L23b.Meta
import L23b.Dev
import L12j.Final
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L23b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Deploy (opLen isJD)
open L15 (Start Reachable)
open L12 (v65Byte v65Free v65JD v65Len VCode65 Frame65)

/-- The start of the metadata of ZKNOX_dilithium65 (the byte before it is INVALID). -/
def ws65 : Nat := 5234

/-- `VCode65` below the metadata. -/
structure VCode65M (E : Env3) (hp hh fw mx : Nat) : Prop where
  hpLt : hp < 2^160
  hhLt : hh < 2^256
  fwLt : fw < 2^160
  mxLt : mx < 2^160
  code : ∀ p, p < ws65 → v65Free p = true → E.toEnv.code p = v65Byte p
  i142 : CodeAt E.toEnv.code 142 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i867 : CodeAt E.toEnv.code 867 ((assemble [Op.push 32 hh]).map UInt8.toNat)
  i900 : CodeAt E.toEnv.code 900 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i2301 : CodeAt E.toEnv.code 2301 ((assemble [Op.push 32 hp]).map UInt8.toNat)
  i2345 : CodeAt E.toEnv.code 2345 ((assemble [Op.push 32 fw]).map UInt8.toNat)
  i2469 : CodeAt E.toEnv.code 2469 ((assemble [Op.push 32 mx]).map UInt8.toNat)
  jd : ∀ p, p ∈ v65JD → E.toEnv.jd p = true
  jdIn : ∀ d, E.toEnv.jd d = true → Start E.toEnv.code d ∧ d < ws65

/-- `Frame65` with `VCode65M`. -/
structure Frame65M (F : Env3) (hp hh fw mx : Nat) (I : List Nat) : Prop where
  code : VCode65M F hp hh fw mx
  cd : F.toEnv.cd = cdOfL I
  size : F.cdsize = I.length
  value : F.callvalue = 0
  hash : F.codehash hp = hh

/-- F with the pinned bytes from `ws65` on. -/
def patch65 (F : Env3) : Env3 := withCode F (fun p => if p < ws65 then F.toEnv.code p else v65Byte p)

/-- The walk of the pinned image: every start below 5234, outside the immutables, reads below 5234 or is
    INVALID. -/
theorem check65 : L15.wcheck v65Byte ws65
    (fun p => v65Free p && (decide (p + rdLen (v65Byte p) < ws65) || v65Byte p == 0xfe)) ws65 0 = true := by
  decide +kernel

theorem seal65 (F : Env3) (hp hh fw mx : Nat) (C : VCode65M F hp hh fw mx) :
    Sealed F.toEnv.code F.toEnv.jd ws65 :=
  sealed_of_check _ _ _ _ _ check65 (fun p hp' hf => C.code p hp' hf) C.jdIn

theorem codeAt_low (c c' : Nat → Nat) (pc : Nat) (bs : List Nat) (h : CodeAt c pc bs)
    (hag : ∀ i, i < bs.length → c' (pc + i) = c (pc + i)) : CodeAt c' pc bs := fun i hi => by rw [hag i hi, h i hi]

theorem push32_len (v : Nat) : ((assemble [Op.push 32 v]).map UInt8.toNat).length = 33 := by
  simp [assemble, enc, Evm.be_length]

theorem vcode65_patch (F : Env3) (hp hh fw mx : Nat) (C : VCode65M F hp hh fw mx) :
    VCode65 (patch65 F) hp hh fw mx := by
  have low : ∀ (pc : Nat) (v : Nat), pc + 33 ≤ ws65 → CodeAt F.toEnv.code pc ((assemble [Op.push 32 v]).map UInt8.toNat) →
      CodeAt (patch65 F).toEnv.code pc ((assemble [Op.push 32 v]).map UInt8.toNat) := fun pc v hb h =>
    codeAt_low _ _ pc _ h (fun i hi => by
      rw [push32_len] at hi
      show (if pc + i < ws65 then F.toEnv.code (pc + i) else v65Byte (pc + i)) = _
      rw [if_pos (by omega)])
  exact {
    hpLt := C.hpLt, hhLt := C.hhLt, fwLt := C.fwLt, mxLt := C.mxLt
    code := fun p hf => by
      show (if p < ws65 then F.toEnv.code p else v65Byte p) = _
      by_cases h : p < ws65
      · rw [if_pos h]; exact C.code p h hf
      · rw [if_neg h]
    i142 := low 142 hp (by decide) C.i142
    i867 := low 867 hh (by decide) C.i867
    i900 := low 900 hp (by decide) C.i900
    i2301 := low 2301 hp (by decide) C.i2301
    i2345 := low 2345 fw (by decide) C.i2345
    i2469 := low 2469 mx (by decide) C.i2469
    jd := C.jd }

/-- **Metadata independence of the generic ML-DSA-65 verifier**: the patched frame is a frame of `Frame65`,
    with the same calls, and its runs from the start are those of F. -/
theorem frame65_meta (F : Env3) (hp hh fw mx : Nat) (I : List Nat) (Fr : Frame65M F hp hh fw mx I) :
    Frame65 (patch65 F) hp hh fw mx I ∧ (patch65 F).toEnv.call = F.toEnv.call ∧
      ∀ y, Reach4 (patch65 F) L12.start0 y ↔ Reach4 F L12.start0 y :=
  ⟨⟨vcode65_patch F hp hh fw mx Fr.code, Fr.cd, Fr.size, Fr.value, Fr.hash⟩, rfl,
    fun y => reach4_withCode F _ ws65 (fun q hq => by rw [if_pos hq]) (seal65 F hp hh fw mx Fr.code) _ y
      ⟨.refl, by decide⟩⟩

/-- **L12g's model from frames of `Frame65M`** (any metadata), for any helper code. -/
theorem verifierModel65S_of_meta (E : Env3) (v hp hh fw mx : Nat) (hc : List UInt8)
    (h : ∀ I : List Nat, I.length < 2^64 → ∃ F : Env3, Frame65M F hp hh fw mx I ∧ L12g.SubCalls65 F hp fw mx hc ∧
      ∀ r m' bb, Halted r → Reach4 F L12.start0 ((r, m'), bb) → E.toEnv.call v I = L12.resOut r) :
    L12g.VerifierModel65S E v hp hh fw mx hc :=
  ⟨fun I hI => by
    obtain ⟨F, Fr, S, hr⟩ := h I hI
    obtain ⟨F', -, H⟩ := frame65_meta F hp hh fw mx I Fr
    exact ⟨patch65 F, F', ⟨S.fwd, S.mat, S.helper⟩, fun r m' bb hh' h' => hr r m' bb hh' ((H _).1 h')⟩⟩

/-- **L12j's `VerifierCallV` for ML-DSA-65, metadata-independent.** -/
theorem verifierCallV65_meta (E : Env3) (v hp hh fw mx : Nat)
    (h : ∀ I : List Nat, I.length < 2^64 → ∃ F : Env3, Frame65M F hp hh fw mx I ∧
      L12g.SubCalls65 F hp fw mx L12f.img170 ∧
      ∀ r m' bb, Halted r → Reach4 F L12.start0 ((r, m'), bb) → E.toEnv.call v I = L12.resOut r)
    (x y : Nat) (err : PhaseError) (a b : Nat) : L12g.VerifierCallV E v .l65 x y err a b :=
  L12j.verifierCallV65 E v hp hh fw mx (verifierModel65S_of_meta E v hp hh fw mx _ h) x y err a b

/-! The devnet runtime. -/

/-- **ZKNOX_dilithium65 as deployed on HegotaDevnet** (immutables 0): the pinned image below 5234, the devnet's
    metadata after it, 0 past its 5,287 bytes. -/
def devCode65 (p : Nat) : Nat := if p < ws65 then v65Byte p else dev65Meta.getD (p - ws65) 0

theorem dev65Meta_length : dev65Meta.length = 53 := rfl

theorem dev65_no5b : ∀ p, ws65 ≤ p → devCode65 p ≠ 0x5b := by
  intro p hp
  unfold devCode65
  rw [if_neg (by omega)]
  by_cases h : p - ws65 < 53
  · have : ∀ i, i < 53 → dev65Meta.getD i 0 ≠ 0x5b := by decide
    exact this _ h
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [dev65Meta_length]; omega)]; decide

/-- The JUMPDESTs of the pinned image are instruction starts (one decoding pass). -/
theorem scan65 : scanR devCode65 ws65 0 v65JD = true := by decide +kernel

theorem codeAt_dev (pc : Nat) (bs : List Nat)
    (h : ((List.range bs.length).all fun i => devCode65 (pc + i) == bs.getD i 0) = true) : CodeAt devCode65 pc bs :=
  fun i hi => by
    have := List.all_eq_true.1 h i (List.mem_range.2 hi)
    simpa using this

/-- **Non-vacuity of `VCode65M`**: a frame running the devnet runtime (immutables 0, jump destinations `v65JD`). -/
theorem vcode65M_dev (E : Env3) (hc : E.toEnv.code = devCode65) (hj : E.toEnv.jd = fun d => decide (d ∈ v65JD)) :
    VCode65M E 0 0 0 0 where
  hpLt := by decide
  hhLt := by decide
  fwLt := by decide
  mxLt := by decide
  code p hp _ := by rw [hc]; unfold devCode65; rw [if_pos hp]
  i142 := by rw [hc]; exact codeAt_dev _ _ (by decide +kernel)
  i867 := by rw [hc]; exact codeAt_dev _ _ (by decide +kernel)
  i900 := by rw [hc]; exact codeAt_dev _ _ (by decide +kernel)
  i2301 := by rw [hc]; exact codeAt_dev _ _ (by decide +kernel)
  i2345 := by rw [hc]; exact codeAt_dev _ _ (by decide +kernel)
  i2469 := by rw [hc]; exact codeAt_dev _ _ (by decide +kernel)
  jd p hp := by rw [hj]; exact decide_eq_true hp
  jdIn d hd := by
    rw [hj] at hd
    have hm : d ∈ v65JD := of_decide_eq_true hd
    rw [hc]
    refine ⟨scanR_sound _ _ _ _ scan65 d hm, ?_⟩
    have : ∀ x ∈ v65JD, x < ws65 := by decide
    exact this d hm

/-- A frame running the devnet runtime. -/
def devF65 : Env3 where
  toEnv := { code := devCode65, jd := fun d => decide (d ∈ v65JD), cd := cdOfL [], gas := 0, call := fun _ _ => none }
  cdsize := 0
  self := 0
  callvalue := 0
  sload := fun _ => 0
  codehash := fun _ => 0
  extcode := fun _ _ => 0

/-- **Non-vacuity of `Frame65M`.** -/
theorem frame65M_nonvacuous : ∃ F : Env3, Frame65M F 0 0 0 0 [] :=
  ⟨devF65, vcode65M_dev _ rfl rfl, rfl, rfl, rfl, rfl⟩

end L23b
