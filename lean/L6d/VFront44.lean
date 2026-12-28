/- SPDX-License-Identifier: MIT
   L6d: **verify of the wire front end on ML-DSA-44 wire keys with derived polynomials of Â** (mode 0, a
   mask with a clear bit), against the model `Wire.verify` and against FIPS 204.
   * `verify44D_run`: the whole call in Evm5 (KECCAK256, STATICCALL of the verifier, return conventions);
   * `verify44_modelD`: the bytecode realizes `Wire.verify` (`FrontRealizes`) on every such key that the
     model decodes, with the verifier as L9's `VerifierCallB`;
   * `wire_frontend44_nistD`: on `Wire.encode .l44 (fips x y) pk key plan` for every valid transport of
     mode 0 with a derived polynomial, accept ⇔ ML-DSA.Verify accepts;
   * `wire_frontend44_nistP`: the same for every valid transport of mode 0 (explicit plans by L9's
     `wire_frontend44_nistB`);
   * `wire_frontend44_soundD`: accept ⇒ FIPS 204 accept or a keccak256 collision, for every such key. -/
import L6d.VRun44
import L9.WireB

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L6d
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-! ### generic facts -/

theorem headerBytes_inj (p : Level) (m1 m2 : Nat) (h1 : m1 < 256 ^ ((p.k * p.l + 7) / 8))
    (h2 : m2 < 256 ^ ((p.k * p.l + 7) / 8)) (h : Wire.headerBytes p false m1 = Wire.headerBytes p false m2) :
    m1 = m2 := by
  unfold Wire.headerBytes at h
  have h' := List.append_cancel_left h
  rw [← Wire.big_emitBE _ _ h1, ← Wire.big_emitBE _ _ h2, h']

theorem nextP_le (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) (f ptr : Nat) :
    nextP cd T l bit f ptr ≤ ptr + 737 := by
  unfold nextP; split <;> omega

theorem ptrAt_le (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) :
    ∀ (j f p : Nat), ptrAt cd T l bit f p j ≤ p + 737 * j := by
  intro j
  induction j with
  | zero => intro f p; exact Nat.le_refl _
  | succ j ih =>
    intro f p
    show ptrAt cd T l bit (f + 1) (nextP cd T l bit f p) j ≤ p + 737 * (j + 1)
    have := ih (f + 1) (nextP cd T l bit f p)
    have := nextP_le cd T l bit f p
    rw [Nat.mul_succ]; omega

theorem take_getD (wire : Bytes) (m i : Nat) (hi : i < m) : (wire.take m).getD i 0 = wire.getD i 0 := by
  simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]

/-- The wire key as `verify` sees it: the bytes of `shift64 cd` from 68. -/
theorem shift_bytes (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (m : Nat) (hm : m ≤ wire.length) : cdBytes (shift64 E.toEnv.cd) 68 m = wire.take m := by
  have hw := cdBytes_wire132 E.toEnv.cd wire D.body
  have e : cdBytes (shift64 E.toEnv.cd) 68 m = (cdBytes (shift64 E.toEnv.cd) 68 wire.length).take m := by
    rw [show wire.length = m + (wire.length - m) by omega, cdBytes_add, List.take_left' (Wire.cdBytes_length _ _ _)]
  rw [e, hw]

theorem encode_take (p : Level) (H : Xof) (pk : Bytes) (key : Key) (plan : Wire.Plan) (m : Nat)
    (hm : (p.k * p.l + 7) / 8 + 1 = m) :
    (Wire.encode p H pk key plan).take m = Wire.headerBytes p plan.fipsT1 (Wire.maskOf (p.k * p.l) plan.blocks) := by
  unfold Wire.encode
  rw [List.take_left' (by unfold Wire.headerBytes; rw [List.length_append, Wire.emitBE_length]; simp; omega)]

/-- The length of the wire key of a transport of mode 0 with a derived polynomial: at least the header, rho,
    tr and t1. -/
theorem encode_length_ge (p : Level) (H : Xof) (pk : Bytes) (key : Key) (plan : Wire.Plan)
    (hT : plan.fipsT1 = false) (hfull : Wire.maskOf (p.k * p.l) plan.blocks ≠ 2 ^ (p.k * p.l) - 1)
    (hpk : 32 ≤ pk.length) (htr : key.tr.length = 64) :
    (p.k * p.l + 7) / 8 + 1 + 32 + 64 + 736 * p.k ≤ (Wire.encode p H pk key plan).length := by
  unfold Wire.encode
  rw [if_neg hfull, hT]
  simp only [List.length_append, Wire.headerBytes, Wire.emitBE_length, List.length_take, htr, List.length_cons,
    List.length_nil]
  rw [flatMap_len _ 736 (fun i => by unfold Wire.encodeT; rw [if_neg (by decide), Wire.pack23_length])]
  omega

/-- A transport whose mask is full is the explicit transport, for the bytes of the wire key. -/
theorem encode_full (p : Level) (H : Xof) (pk : Bytes) (key : Key) (plan : Wire.Plan)
    (hT : plan.fipsT1 = false) (hfull : Wire.maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1) :
    Wire.encode p H pk key plan = Wire.encode p H pk key explicitPlan := by
  have hfull' : Wire.maskOf (p.k * p.l) explicitPlan.blocks = 2 ^ (p.k * p.l) - 1 := by
    have := (Wire.maskOf_bit (p.k * p.l) explicitPlan.blocks)
    apply Nat.eq_of_testBit_eq
    intro i
    by_cases hi : i < p.k * p.l
    · rw [Nat.testBit_eq_decide_div_mod_eq, Nat.testBit_eq_decide_div_mod_eq, (this i hi).2 rfl, Wire.full_bit _ _ hi]
    · have h1 : Wire.maskOf (p.k * p.l) explicitPlan.blocks < 2 ^ i :=
        Nat.lt_of_lt_of_le (Wire.maskOf_lt _ _) (Nat.pow_le_pow_right (by decide) (by omega))
      have h2 : 2 ^ (p.k * p.l) - 1 < 2 ^ i := by
        have : 2 ^ (p.k * p.l) ≤ 2 ^ i := Nat.pow_le_pow_right (by decide) (by omega)
        omega
      rw [Nat.testBit_lt_two_pow h1, Nat.testBit_lt_two_pow h2]
  unfold Wire.encode
  rw [hfull, hfull', hT]
  congr 4
  apply MLDSA.FIPS204.flatMap_congr
  intro f hf
  have hf' := List.mem_range.mp hf
  have hb : plan.blocks f = none := (Wire.maskOf_bit _ _ f hf').1 (by rw [hfull]; exact Wire.full_bit _ _ hf')
  unfold Wire.encodeA
  rw [hb]
  rfl

/-! ### ML-DSA-44 -/

/-- **verify on the bytecode, ML-DSA-44 wire keys of mode 0 with derived polynomials.** -/
theorem verify44D_run (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hn1 : 3043 ≤ wire.length) (hn2 : wire.length < 2^32)
    (hs : sig.length < 2^32)
    (hmode : (X.E.toEnv.cd 132).toNat = 0x40) (hmask : mask44 (shift64 X.E.toEnv.cd) ≠ 0xffff) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (hcnt : ∀ j, j < 16 → mbit (mask44 (shift64 X.E.toEnv.cd)) j = false →
      ((shift64 X.E.toEnv.cd) (P44 (shift64 X.E.toEnv.cd) j)).toNat ≠ 0)
    (hend : P44 (shift64 X.E.toEnv.cd) 16 = 68 + wire.length) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf
      (frontOut (X.E.toEnv.call v44 (verifyInput ((serialize (key44D (shift64 X.E.toEnv.cd))).map UInt8.toNat)
          (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)))
        (X.keccak ((serialize (key44D (shift64 X.E.toEnv.cd))).map UInt8.toNat))) := by
  obtain ⟨M, rds', buf', hM, r⟩ := vrun44D X.E v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hn1 hn2 hs
    hmode hmask hv hmem hz hperm hcnt hend
  have f := vend X v44 v65 v87 h44 h65 h87 C S (frameMem M 0x820 0x52e0 sig.length (cdword X.E.toEnv.cd 36)
    ((List.range sig.length).map fun i => (X.E.toEnv.cd (164 + ceil32 wire.length + i)).toNat)) rds' buf' v44 0x820 0x52e0
    sig.length (by decide) (by decide) (by decide) (by omega)
  have hBl : ((serialize (key44D (shift64 X.E.toEnv.cd))).map UInt8.toNat).length = 0x52e0 := by
    rw [List.length_map, ser44D_length]
  have hin : readMem (frameMem M 0x820 0x52e0 sig.length (cdword X.E.toEnv.cd 36)
      ((List.range sig.length).map fun i => (X.E.toEnv.cd (164 + ceil32 wire.length + i)).toNat)) (0x820 - 132)
      (0x52e0 + ceil32 sig.length + 164) =
      verifyInput ((serialize (key44D (shift64 X.E.toEnv.cd))).map UInt8.toNat) (digest.val.map UInt8.toNat)
        (sig.map UInt8.toNat) := by
    rw [frame_input _ _ _ _ _ _ (by decide) (by simp), hM, digest_bytes _ digest D.dig,
      cdBytes_sig _ (164 + ceil32 wire.length) sig D.sbody, verifyInput, hBl, List.length_map]
  rw [frame_key _ _ _ _ _ _ (by decide), hM, hin] at f
  exact run5_end (run5_of_run r) f

/-- The shape of a wire key of mode 0 and level 44 whose mask is not full, as `verify` sees it. -/
theorem vshape44 (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (mask : Nat) (hn1 : 3043 ≤ wire.length) (hhead : wire.take 3 = Wire.headerBytes .l44 false mask)
    (hm : mask < 2^16) (hfull : mask ≠ 2^16 - 1) :
    (E.toEnv.cd 132).toNat = 0x40 ∧ mask44 (shift64 E.toEnv.cd) = mask := by
  have h3 := shift_bytes E wire digest sig D 3 (by omega)
  rw [hhead] at h3
  have h0 : (E.toEnv.cd 132).toNat = 0x40 := by
    have hb : Wire.cdBytes (shift64 E.toEnv.cd) 68 3 = E.toEnv.cd 132 :: Wire.cdBytes (shift64 E.toEnv.cd) 69 2 :=
      L6c.cdBytes_cons _ 68 2
    rw [hb] at h3
    unfold Wire.headerBytes at h3
    simp only [List.singleton_append] at h3
    rw [(List.cons.inj h3).1]
    rfl
  refine ⟨h0, ?_⟩
  have hh := header44 (shift64 E.toEnv.cd) h0
  rw [h3] at hh
  exact headerBytes_inj .l44 _ _ (Nat.lt_of_lt_of_le (mask44_lt _) (by decide)) (Nat.lt_of_lt_of_le hm (by decide)) hh.symm

/-- **The bytecode realizes the model on ML-DSA-44 wire keys of mode 0 with a clear bit in the mask** that
    the model decodes, with the verifier as `VerifierCallB`, the SHAKE helper as Keccak-f[1600] (`hperm`). -/
theorem verify44_modelD (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (V : VerifierCallB X.E v44 .l44 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (mask : Nat) (hn1 : 3043 ≤ wire.length)
    (hhead : wire.take 3 = Wire.headerBytes .l44 false mask) (hm : mask < 2^16) (hfull : mask ≠ 2^16 - 1)
    (hdec : ∃ p key, Wire.decode (fips x y) wire = .ok (p, key))
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  obtain ⟨h0, hmk⟩ := vshape44 X.E wire digest sig D mask hn1 hhead hm hfull
  have hmask : mask44 (shift64 X.E.toEnv.cd) ≠ 0xffff := by rw [hmk]; omega
  have hw := cdBytes_wire132 X.E.toEnv.cd wire D.body
  obtain ⟨p, key, hd⟩ := hdec
  rw [← hw] at hd
  obtain ⟨hcnt, hend⟩ := decode44_inv x y hx (shift64 X.E.toEnv.cd) wire.length h0 hmask hn1 p key hd
  have hn2 : wire.length < 2^32 := by
    have := ptrAt_le (shift64 X.E.toEnv.cd) (T44 (shift64 X.E.toEnv.cd)) 4 (mbit (mask44 (shift64 X.E.toEnv.cd))) 16 0 3111
    unfold P44 at hend; omega
  have r := verify44D_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hn1 hn2 hs h0 hmask hv hmem hz
    hperm hcnt hend
  rw [V.spec (serialize (key44D (shift64 X.E.toEnv.cd))) digest sig (by rw [ser44D_length]; decide) hs] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [← hw, decode44D x y hx (shift64 X.E.toEnv.cd) wire.length h0 hmask hcnt hend]

/-- **wire_frontend_nist, ML-DSA-44, transports with a derived polynomial.** For every FIPS 204 public key
    `pk` with expanded key `key` and every valid transport of mode 0 (t1 in 23-bit fields) that derives a
    polynomial of Â, the call `verify(Wire.encode .l44 (fips x y) pk key plan, digest, sig)` on the pinned
    bytecode returns the magic value and the keccak256 of `serialize key` exactly when ML-DSA.Verify
    accepts. -/
theorem wire_frontend44_nistD (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (V : VerifierCallB X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (plan : Wire.Plan) (hT : plan.fipsT1 = false) (hpv : plan.Valid .l44 (fips x y) (pk.take 32))
    (hfull : Wire.maskOf 16 plan.blocks ≠ 2^16 - 1)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l44 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  have htr := (expanded_layout .l44 (fips x y) pk key (fips_length x y 64 pk) hk).digest
  have hn1 := encode_length_ge .l44 (fips x y) pk key plan hT hfull (by rw [hpk]; decide) htr
  have hhead := encode_take .l44 (fips x y) pk key plan 3 rfl
  rw [hT] at hhead
  have hdec := Wire.decode_encode .l44 (fips x y) pk key plan hpk hk (fips_length x y 64 pk) hpv
  exact front_nist X _ buf .l44 x y pk key plan digest sig err a b hpk hk hpv hk256
    (verify44_modelD X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V _ digest sig D _ hn1 hhead
      (Wire.maskOf_lt _ _) hfull ⟨_, _, hdec⟩ hs hv hmem hz hperm)

/-- **wire_frontend_nist, ML-DSA-44, every valid transport of mode 0** (explicit or derived polynomials). -/
theorem wire_frontend44_nistP (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (V : VerifierCallB X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (plan : Wire.Plan) (hT : plan.fipsT1 = false) (hpv : plan.Valid .l44 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l44 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  by_cases hfull : Wire.maskOf 16 plan.blocks = 2^16 - 1
  · rw [encode_full .l44 (fips x y) pk key plan hT hfull] at D
    exact wire_frontend44_nistB X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V hk256 pk key hpk hk digest sig D hs hv
  · exact wire_frontend44_nistD X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V hk256 pk key hpk hk plan hT hpv
      hfull digest sig D hs hv hmem hz hperm

/-- **wire_frontend_sound, ML-DSA-44 wire keys of mode 0 with a clear bit in the mask.** Whatever such a
    wire key (that the model decodes), if the front end returns the magic value with the keccak256 of the
    expanded key of a public key `pk`, then ML-DSA.Verify accepts under `pk`, or the front end found a
    keccak256 collision. -/
theorem wire_frontend44_soundD (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (V : VerifierCallB X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall X.E wire digest sig) (mask : Nat)
    (hn1 : 3043 ≤ wire.length) (hhead : wire.take 3 = Wire.headerBytes .l44 false mask) (hm : mask < 2^16)
    (hfull : mask ≠ 2^16 - 1) (hdec : ∃ p key, Wire.decode (fips x y) wire = .ok (p, key))
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
    (verify44_modelD X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V wire digest sig D mask hn1 hhead hm hfull
      hdec hs hv hmem hz hperm) hacc

end L6d
