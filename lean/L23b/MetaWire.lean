/- SPDX-License-Identifier: MIT
   L23b: **the wire front end, metadata-independent** (ZKNOX_mldsa_wire as compiled for HegotaDevnet).

   `WireCodeM`: `WireCode` with the code constrained only below `wsW` = 14781 (the CBOR metadata after the final
   INVALID at 14780 may be anything) and the jump destinations below `wsW`. `wireCode_meta`: the patched frame
   `patchW X` (pinned bytes from 14781 on) satisfies `WireCode`, and its runs from every pc-0 state are those of X.
   `wire_frontend65_nist_meta`, `wire_frontend65_sound_meta`: L12j's two wire theorems for such frames.
   `wireCodeM_dev`: a frame running the devnet runtime `devCodeW` (immutables 0, jump destinations `wireJD`)
   satisfies `WireCodeM` (non-vacuity); `devW_no5b`: no 0x5b in the devnet metadata. -/
import L23b.CheckW
import L23b.Meta65
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L23b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire
open MLDSA.KS.Deploy (opLen isJD)
open L15 (Start Reachable)

/-- `WireCode` below the metadata. -/
structure WireCodeM (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) : Prop where
  v44Lt : v44 < 2^160
  v65Lt : v65 < 2^160
  v87Lt : v87 < 2^160
  h44Lt : h44 < 2^160
  h65Lt : h65 < 2^160
  h87Lt : h87 < 2^160
  code : ∀ p, p < wsW → wireFree p = true → E.toEnv.code p = wireByte p
  i566 : CodeAt E.toEnv.code 566 ((assemble [Op.push 32 v44]).map UInt8.toNat)
  i4659 : CodeAt E.toEnv.code 4659 ((assemble [Op.push 32 v44]).map UInt8.toNat)
  i456 : CodeAt E.toEnv.code 456 ((assemble [Op.push 32 v65]).map UInt8.toNat)
  i4716 : CodeAt E.toEnv.code 4716 ((assemble [Op.push 32 v65]).map UInt8.toNat)
  i164 : CodeAt E.toEnv.code 164 ((assemble [Op.push 32 v87]).map UInt8.toNat)
  i4776 : CodeAt E.toEnv.code 4776 ((assemble [Op.push 32 v87]).map UInt8.toNat)
  i4845 : CodeAt E.toEnv.code 4845 ((assemble [Op.push 32 h44]).map UInt8.toNat)
  i4902 : CodeAt E.toEnv.code 4902 ((assemble [Op.push 32 h65]).map UInt8.toNat)
  i4962 : CodeAt E.toEnv.code 4962 ((assemble [Op.push 32 h87]).map UInt8.toNat)
  jd : ∀ p, p ∈ wireJD → E.toEnv.jd p = true
  jdIn : ∀ d, E.toEnv.jd d = true → Start E.toEnv.code d ∧ d < wsW

/-- X with the pinned wire bytes from `wsW` on. -/
def patchW (X : Env5) : Env5 := withCode5 X (fun p => if p < wsW then X.E.toEnv.code p else wireByte p)

theorem sealW (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCodeM E v44 v65 v87 h44 h65 h87) :
    Sealed E.toEnv.code E.toEnv.jd wsW :=
  sealed_of_check _ _ _ _ _ checkW (fun p hp' hf => C.code p hp' hf) C.jdIn

theorem wireCode_patch (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCodeM X.E v44 v65 v87 h44 h65 h87) :
    WireCode (patchW X).E v44 v65 v87 h44 h65 h87 := by
  have low : ∀ (pc : Nat) (v : Nat), pc + 33 ≤ wsW → CodeAt X.E.toEnv.code pc ((assemble [Op.push 32 v]).map UInt8.toNat) →
      CodeAt (patchW X).E.toEnv.code pc ((assemble [Op.push 32 v]).map UInt8.toNat) := fun pc v hb h =>
    codeAt_low _ _ pc _ h (fun i hi => by
      rw [push32_len] at hi
      show (if pc + i < wsW then X.E.toEnv.code (pc + i) else wireByte (pc + i)) = _
      rw [if_pos (by omega)])
  exact {
    v44Lt := C.v44Lt, v65Lt := C.v65Lt, v87Lt := C.v87Lt, h44Lt := C.h44Lt, h65Lt := C.h65Lt, h87Lt := C.h87Lt
    code := fun p hf => by
      show (if p < wsW then X.E.toEnv.code p else wireByte p) = _
      by_cases h : p < wsW
      · rw [if_pos h]; exact C.code p h hf
      · rw [if_neg h]
    i566 := low 566 v44 (by decide) C.i566
    i4659 := low 4659 v44 (by decide) C.i4659
    i456 := low 456 v65 (by decide) C.i456
    i4716 := low 4716 v65 (by decide) C.i4716
    i164 := low 164 v87 (by decide) C.i164
    i4776 := low 4776 v87 (by decide) C.i4776
    i4845 := low 4845 h44 (by decide) C.i4845
    i4902 := low 4902 h65 (by decide) C.i4902
    i4962 := low 4962 h87 (by decide) C.i4962
    jd := C.jd }

/-- **Metadata independence of the wire front end**: `patchW X` satisfies `WireCode`, and from every state at
    pc 0 its runs end as those of X. -/
theorem wireCode_meta (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCodeM X.E v44 v65 v87 h44 h65 h87) :
    WireCode (patchW X).E v44 v65 v87 h44 h65 h87 ∧
      ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (r : Res),
        RunEnd5 (patchW X) ⟨0, S, mem, rds⟩ buf r ↔ RunEnd5 X ⟨0, S, mem, rds⟩ buf r := by
  refine ⟨wireCode_patch X v44 v65 v87 h44 h65 h87 C, fun S mem rds buf r => ?_⟩
  have R := fun m y => reach5w_withCode X (fun p => if p < wsW then X.E.toEnv.code p else wireByte p) wsW
    (fun q hq => by rw [if_pos hq]) (sealW X.E v44 v65 v87 h44 h65 h87 C) ((.run ⟨0, S, mem, rds⟩, m), buf) y
    ⟨.refl, (by decide : 0 < wsW)⟩
  constructor
  · intro h m; obtain ⟨m', bb, hr⟩ := h m; exact ⟨m', bb, (R m _).1 hr⟩
  · intro h m; obtain ⟨m', bb, hr⟩ := h m; exact ⟨m', bb, (R m _).2 hr⟩

theorem verifyCall_patch (X : Env5) (c : Nat → Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) : VerifyCall (withCode5 X c).E wire digest sig :=
  ⟨D.sel, D.off, D.dig, D.soff, D.len, D.body, D.slen, D.sbody, D.size, D.value⟩

/-- **L12j's wire front end, NIST form, metadata-independent.** -/
theorem wire_frontend65_nist_meta (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat)
    (C : WireCodeM X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : L12g.VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (hdef : (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨C', R⟩ := wireCode_meta X v44 v65 v87 h44 h65 h87 C
  rw [← R]
  exact L12j.wire_frontend65_nist (patchW X) v44 v65 v87 h44 h65 h87 C' S mem rds buf x y err a b hp hh fw mx
    ⟨fun I hI => M.frame I hI⟩ hk256 pk key hpk hk digest sig (verifyCall_patch X _ _ _ _ D) hs hv hdef

/-- **L12j's wire front end, soundness form, metadata-independent.** -/
theorem wire_frontend65_sound_meta (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat)
    (C : WireCodeM X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : L12g.VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) := by
  obtain ⟨C', R⟩ := wireCode_meta X v44 v65 v87 h44 h65 h87 C
  exact L12j.wire_frontend65_sound (patchW X) v44 v65 v87 h44 h65 h87 C' S mem rds buf x y err a b hp hh fw mx
    ⟨fun I hI => M.frame I hI⟩ hk256 wire digest sig (verifyCall_patch X _ _ _ _ D) hlen hhead hs hv p pk key hpk hk
    hdef ((R _ _ _ _ _).2 hacc)

/-! The devnet runtime. -/

theorem devWireMeta_length : devWireMeta.length = 53 := rfl

theorem devW_no5b : ∀ p, wsW ≤ p → devCodeW p ≠ 0x5b := by
  intro p hp
  unfold devCodeW
  rw [if_neg (by omega)]
  by_cases h : p - wsW < 53
  · have : ∀ i, i < 53 → devWireMeta.getD i 0 ≠ 0x5b := by decide
    exact this _ h
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [devWireMeta_length]; omega)]; decide

theorem codeAt_devW (pc : Nat) (bs : List Nat)
    (h : ((List.range bs.length).all fun i => devCodeW (pc + i) == bs.getD i 0) = true) : CodeAt devCodeW pc bs :=
  fun i hi => by
    have := List.all_eq_true.1 h i (List.mem_range.2 hi)
    simpa using this

/-- **Non-vacuity of `WireCodeM`**: a frame running the devnet runtime (immutables 0, jump destinations
    `wireJD`). -/
theorem wireCodeM_dev (E : Env3) (hc : E.toEnv.code = devCodeW) (hj : E.toEnv.jd = fun d => decide (d ∈ wireJD)) :
    WireCodeM E 0 0 0 0 0 0 where
  v44Lt := by decide
  v65Lt := by decide
  v87Lt := by decide
  h44Lt := by decide
  h65Lt := by decide
  h87Lt := by decide
  code p hp _ := by rw [hc]; unfold devCodeW; rw [if_pos hp]
  i566 := by rw [hc]; exact codeAt_devW _ _ (by decide +kernel)
  i4659 := by rw [hc]; exact codeAt_devW _ _ (by decide +kernel)
  i456 := by rw [hc]; exact codeAt_devW _ _ (by decide +kernel)
  i4716 := by rw [hc]; exact codeAt_devW _ _ (by decide +kernel)
  i164 := by rw [hc]; exact codeAt_devW _ _ (by decide +kernel)
  i4776 := by rw [hc]; exact codeAt_devW _ _ (by decide +kernel)
  i4845 := by rw [hc]; exact codeAt_devW _ _ (by decide +kernel)
  i4902 := by rw [hc]; exact codeAt_devW _ _ (by decide +kernel)
  i4962 := by rw [hc]; exact codeAt_devW _ _ (by decide +kernel)
  jd p hp := by rw [hj]; exact decide_eq_true hp
  jdIn d hd := by
    rw [hj] at hd
    have hm : d ∈ wireJD := of_decide_eq_true hd
    rw [hc]
    refine ⟨scanR_sound _ _ _ _ scanW d hm, ?_⟩
    have : ∀ x ∈ wireJD, x < wsW := by decide
    exact this d hm

end L23b
