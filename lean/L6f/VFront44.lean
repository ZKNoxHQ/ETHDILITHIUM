/- SPDX-License-Identifier: MIT
   L6f: **verify of the wire front end on ML-DSA-44 wire keys of mode 1** (t1 in the 10-bit form of FIPS 204),
   against the model `Wire.verify` and against FIPS 204.
   * `verify44_mode1_model`: the bytecode realizes `Wire.verify` (`FrontRealizes`) on every mode-1 key that
     the model decodes (any mask), with the verifier as L9's `VerifierCallB`;
   * `wire_frontend44_mode1_nist`: on `Wire.encode .l44 (fips x y) pk key plan` for every valid transport of
     mode 1, accept ⇔ ML-DSA.Verify accepts;
   * `wire_frontend44_mode1_sound`: accept ⇒ FIPS 204 accept or a keccak256 collision. -/
import L6f.VRun44
import L6d.VFront44

set_option autoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 200000

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-- From the run to KECCAK256 with the expanded key `key` at 0x1240 to the end of the call. -/
theorem vend44M1 (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hs : sig.length < 2^32) (key : Key) (hkl : (serialize key).length = 0x52e0)
    (R : ∃ M rds' buf', readMem M 0x1240 0x52e0 = (serialize key).map UInt8.toNat ∧
      Run X.E ⟨0, S, mem, rds⟩ buf ⟨1340, 0x1240 :: 0x52e0 :: ceil32 sig.length :: 164 ::
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: v44 :: 0x1240 :: 0 :: 32 :: 0x52e0 ::
        0x24ad318 :: S, frameMem M 0x1240 0x52e0 sig.length (cdword X.E.toEnv.cd 36)
        ((List.range sig.length).map fun i => (X.E.toEnv.cd (164 + ceil32 wire.length + i)).toNat), rds'⟩ buf') :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf
      (frontOut (X.E.toEnv.call v44 (verifyInput ((serialize key).map UInt8.toNat)
          (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)))
        (X.keccak ((serialize key).map UInt8.toNat))) := by
  obtain ⟨M, rds', buf', hM, r⟩ := R
  have f := vend X v44 v65 v87 h44 h65 h87 C S (frameMem M 0x1240 0x52e0 sig.length (cdword X.E.toEnv.cd 36)
    ((List.range sig.length).map fun i => (X.E.toEnv.cd (164 + ceil32 wire.length + i)).toNat)) rds' buf' v44 0x1240
    0x52e0 sig.length (by decide) (by decide) (by decide) (by omega)
  have hBl : ((serialize key).map UInt8.toNat).length = 0x52e0 := by rw [List.length_map, hkl]
  have hin : readMem (frameMem M 0x1240 0x52e0 sig.length (cdword X.E.toEnv.cd 36)
      ((List.range sig.length).map fun i => (X.E.toEnv.cd (164 + ceil32 wire.length + i)).toNat)) (0x1240 - 132)
      (0x52e0 + ceil32 sig.length + 164) =
      verifyInput ((serialize key).map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) := by
    rw [frame_input _ _ _ _ _ _ (by decide) (by simp), hM, digest_bytes _ digest D.dig,
      cdBytes_sig _ (164 + ceil32 wire.length) sig D.sbody, verifyInput, hBl, List.length_map]
  rw [frame_key _ _ _ _ _ _ (by decide), hM, hin] at f
  exact run5_end (run5_of_run r) f

/-- The shape of a mode-1 ML-DSA-44 wire key, as `verify` sees it. -/
theorem vshape44M1 (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (mask : Nat) (hn : 3 ≤ wire.length) (hhead : wire.take 3 = Wire.headerBytes .l44 true mask) (hm : mask < 2^16) :
    (E.toEnv.cd 132).toNat = 0x41 ∧ mask44 (shift64 E.toEnv.cd) = mask := by
  have h3 := L6d.shift_bytes E wire digest sig D 3 hn
  rw [hhead] at h3
  have h1 : wire.take 1 = [0x41] := by
    rw [show wire.take 1 = (wire.take 3).take 1 by rw [List.take_take]; rfl, hhead]
    rfl
  have h0 : (E.toEnv.cd 132).toNat = 0x41 := by
    have e : wire.getD 0 0 = (wire.take 1).getD 0 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, show 0 < 1 from Nat.one_pos, if_true]
    rw [show (132 : Nat) = 132 + 0 from rfl, D.body 0 (by omega), e, h1]
    rfl
  refine ⟨h0, ?_⟩
  have hh := header44M1 (shift64 E.toEnv.cd) h0
  rw [h3] at hh
  exact headerBytes_injT .l44 _ _ (Nat.lt_of_lt_of_le (mask44_lt _) (by decide)) (Nat.lt_of_lt_of_le hm (by decide)) hh.symm

/-- **The bytecode realizes the model on every ML-DSA-44 wire key of mode 1 that the model decodes**, with the
    verifier as `VerifierCallB`; when the mask has a clear bit, the SHAKE helper is Keccak-f[1600] (`hperm`). -/
theorem verify44_mode1_model (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (V : VerifierCallB X.E v44 .l44 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (mask : Nat)
    (hhead : wire.take 3 = Wire.headerBytes .l44 true mask) (hm : mask < 2^16)
    (hdec : ∃ p key, Wire.decode (fips x y) wire = .ok (p, key))
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have hn3 : 3 ≤ wire.length := by
    have := congrArg List.length hhead
    rw [List.length_take, show (Wire.headerBytes .l44 true mask).length = 3 by
      unfold Wire.headerBytes; rw [List.length_append, Wire.emitBE_length]; rfl] at this
    omega
  obtain ⟨h0, hmk⟩ := vshape44M1 X.E wire digest sig D mask hn3 hhead hm
  have hw := cdBytes_wire132 X.E.toEnv.cd wire D.body
  obtain ⟨p, key, hd⟩ := hdec
  by_cases hfull : mask = 2^16 - 1
  · have hl := decode_m1full_length (fips x y) .l44 wire
      (by show List.take 3 _ = Wire.headerBytes .l44 true (2^16-1); rw [← hfull]; exact hhead) _ hd
    replace hl : wire.length = 13123 := hl
    have hmask : mask44 (shift64 X.E.toEnv.cd) = 0xffff := by rw [hmk, hfull]
    have r := vend44M1 X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hs _ (ser44M1F_length _)
      (vrun44M1F X.E v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hl hs h0 hmask hv hmem)
    rw [V.spec (serialize (key44M1F (shift64 X.E.toEnv.cd))) digest sig (by rw [ser44M1F_length]; decide) hs] at r
    refine ⟨_, _, ?_, r⟩
    unfold Wire.verify
    rw [← hw, hl, decode44M1F (fips x y) (shift64 X.E.toEnv.cd) h0 hmask]
  · have hmask : mask44 (shift64 X.E.toEnv.cd) ≠ 0xffff := by rw [hmk]; exact hfull
    have hn1 := decode_m1_length_ge (fips x y) .l44 mask hm hfull wire hhead _ hd
    rw [← hw] at hd
    obtain ⟨hcnt, hend⟩ := decode44M1_inv x y hx (shift64 X.E.toEnv.cd) wire.length h0 hmask
      (by simp only [Level.k, Level.l] at hn1; omega) p key hd
    have hn2 : wire.length < 2^32 := by
      have := L6d.ptrAt_le (shift64 X.E.toEnv.cd) (T44 (shift64 X.E.toEnv.cd)) 4
        (mbit (mask44 (shift64 X.E.toEnv.cd))) 16 0 1447
      unfold P44M1 at hend; omega
    have r := vend44M1 X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hs _ (ser44M1D_length _)
      (vrun44M1D X.E v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D
        (by simp only [Level.k, Level.l] at hn1; omega) hn2 hs h0 hmask hv hmem hz hperm hcnt hend)
    rw [V.spec (serialize (key44M1D (shift64 X.E.toEnv.cd))) digest sig (by rw [ser44M1D_length]; decide) hs] at r
    refine ⟨_, _, ?_, r⟩
    unfold Wire.verify
    rw [← hw, decode44M1D x y hx (shift64 X.E.toEnv.cd) wire.length h0 hmask hcnt hend]

/-- **wire_frontend_nist, ML-DSA-44, every valid transport of mode 1.** For every FIPS 204 public key `pk`
    with expanded key `key` and every valid transport whose t1 is in the 10-bit form of FIPS 204, the call
    `verify(Wire.encode .l44 (fips x y) pk key plan, digest, sig)` on the pinned bytecode returns the magic
    value and the keccak256 of `serialize key` exactly when ML-DSA.Verify accepts. -/
theorem wire_frontend44_mode1_nist (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (V : VerifierCallB X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (plan : Wire.Plan) (hT : plan.fipsT1 = true) (hpv : plan.Valid .l44 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l44 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  have hhead := L6d.encode_take .l44 (fips x y) pk key plan 3 rfl
  rw [hT] at hhead
  have hdec := Wire.decode_encode .l44 (fips x y) pk key plan hpk hk (fips_length x y 64 pk) hpv
  exact front_nist X _ buf .l44 x y pk key plan digest sig err a b hpk hk hpv hk256
    (verify44_mode1_model X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V _ digest sig D _ hhead
      (Wire.maskOf_lt _ _) ⟨_, _, hdec⟩ hs hv hmem hz hperm)

/-- **wire_frontend_sound, ML-DSA-44 wire keys of mode 1.** Whatever such a wire key (that the model decodes),
    if the front end returns the magic value with the keccak256 of the expanded key of a public key `pk`, then
    ML-DSA.Verify accepts under `pk`, or the front end found a keccak256 collision. -/
theorem wire_frontend44_mode1_sound (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (V : VerifierCallB X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall X.E wire digest sig) (mask : Nat)
    (hhead : wire.take 3 = Wire.headerBytes .l44 true mask) (hm : mask < 2^16)
    (hdec : ∃ p key, Wire.decode (fips x y) wire = .ok (p, key))
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
    (verify44_mode1_model X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V wire digest sig D mask hhead hm
      hdec hs hv hmem hz hperm) hacc

end L6f
