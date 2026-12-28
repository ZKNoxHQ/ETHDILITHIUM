/- SPDX-License-Identifier: MIT
   W4: **`verify` of the wire front end with the 4-way helper, `ZKNOX_mldsa_wire4x`, against FIPS 204**, for ML-DSA-44,
   65 and 87, the two forms of t1 and every mask.

   * `wire4_nist_CV`, `wire4_sound_CV`: for a level p, on the verifier as `VerifierCallV` (L12g);
   * `wire4_44_nist`, `wire4_65_nist`, `wire4_87_nist`: **accept ⇔ ML-DSA.Verify accepts**, on the wire key
     `Wire4x.encode p H pk key plan` of every valid transport, the verifier being the world model of the proved generic
     verifier (L17e, L12g, L17f), the Keccak helper the bytes of f1600_170.hex (`FrontHelper`) and the 4-way helper
     the bytes of test/f1600x4.hex or of test/f1600x4_8024.hex (`X4Helper`; no 4-way helper when the immutable is 0);
   * `wire4_44_sound`, `wire4_65_sound`, `wire4_87_sound`: on every wire key that the model decodes, an accepting run
     gives FIPS 204 accept or a keccak256 collision.

   Hypotheses that remain: the code of the frame (`W4Code`), the ABI encoding of the call (`VerifyCall`), the zero
   padding of the calldata (`hz`), and `hdef`: nist-lean's verifier answers at the SHAKE budgets (x, y). -/
import W4.Verify
import L17e.Final
import L12j.Final
import L17g.Final
import L21e.Helper
import X4.Call

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (X4Perm Runs4 codeOsaka codeBogota)
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host
open L12g (VerifierCallV)
open L21e (FrontHelper hperm_of_frontHelper)

/-- The 4-way helper of the front end: absent (immutable 0), or the bytes of one of the two helpers at k4. -/
def X4Helper (E : Env3) (k4 : Nat) : Prop := k4 = 0 ∨ Runs4 E k4 codeOsaka ∨ Runs4 E k4 codeBogota

theorem x4Perm_of_helper (E : Env3) (k4 : Nat) (H : X4Helper E k4) : k4 ≠ 0 → X4Perm E k4 := by
  intro h
  rcases H with H | H | H
  · exact absurd H h
  · exact X4.x4Perm_osaka E k4 H
  · exact X4.x4Perm_bogota E k4 H

/-- The call of the Keccak helper, without the masks of `HPerm`. -/
theorem perm_of_hperm (E : Env3) (h : Nat) (hh : h < 2^160) (H : L21e.HPerm E h) :
    ∀ T, (∀ i, T i < 2^64) → E.toEnv.call h (encState T) = some (encState (keccakF T)) := by
  intro T hT
  have := H T hT
  rwa [wand160 h hh, Nat.mod_eq_of_lt (by omega)] at this

/-! ### On `VerifierCallV`, for every level -/

/-- **Accept ⇔ ML-DSA.Verify accepts**, on the wire key of every valid transport. -/
theorem wire4_nist_CV (p : Level) (X : Env5) (K : Imms) (C : W4Code X.E K) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat) (hx : 255 ≤ x)
    (V : VerifierCallV X.E (K.v p) p x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid p (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire4x.encode p (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hv : K.v p ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : L21e.HPerm X.E (K.h p)) (h4 : K.k4 ≠ 0 → X4Perm X.E K.k4)
    (hdef : (verifyNoble p (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true := by
  have hdec := Wire4x.decode_encode p (fips x y) pk key plan hpk hk (fips_length x y 64 pk) hpv
  exact nist4_of_runs X _ buf (K.v p) p x y err a b V hk256 pk key hpk hk plan hpv digest sig
    (runs4 X K C h4 hz S mem rds buf hmem _ digest sig D hs p hv x y hx ⟨_, hdec⟩ (perm_of_hperm _ _ (h_lt C p) hperm))
    hs hdef

/-- **Accept ⇒ ML-DSA.Verify accepts, or a keccak256 collision**, on every wire key that the model decodes. -/
theorem wire4_sound_CV (pv : Level) (X : Env5) (K : Imms) (C : W4Code X.E K) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat) (hx : 255 ≤ x)
    (V : VerifierCallV X.E (K.v pv) pv x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall X.E wire digest sig)
    (hdec : ∃ K0, Wire4x.decode (fips x y) wire = .ok (pv, K0)) (hs : sig.length < 2^32) (hv : K.v pv ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : L21e.HPerm X.E (K.h pv)) (h4 : K.k4 ≠ 0 → X4Perm X.E K.k4)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall pv (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  sound4_of_runs X _ buf (K.v pv) pv x y err a b V hk256 wire digest sig
    (runs4 X K C h4 hz S mem rds buf hmem wire digest sig D hs pv hv x y hx hdec (perm_of_hperm _ _ (h_lt C pv) hperm))
    hs p pk key hpk hk hdef hacc

/-! ### ML-DSA-44, on the bytes of the callees -/

/-- **ML-DSA-44: `verify` of the front end accepts exactly when ML-DSA.Verify accepts**, for every valid transport. -/
theorem wire4_44_nist (X : Env5) (K : Imms) (C : W4Code X.E K) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat) (hx : 255 ≤ x) (hp hh fw mx : Nat)
    (M : L17e.VerifierModel44S X.E K.v44 hp hh fw mx L12f.img170) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l44 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire4x.encode .l44 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hv : K.v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (HF : FrontHelper X.E K.h44 L12f.img170) (H4 : X4Helper X.E K.k4)
    (hdef : (verifyNoble .l44 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire4_nist_CV .l44 X K C S mem rds buf x y err a b hx (L17e.verifierCallV44 X.E K.v44 hp hh fw mx M x y err a b) hk256 pk key
    hpk hk plan hpv digest sig D hs hv hmem hz (hperm_of_frontHelper X.E K.h44 (h_lt C .l44) HF)
    (x4Perm_of_helper X.E K.k4 H4) hdef

/-- **ML-DSA-44: an accepting run gives ML-DSA.Verify accept or a keccak256 collision**, on every wire key that the
    model decodes. -/
theorem wire4_44_sound (X : Env5) (K : Imms) (C : W4Code X.E K) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat) (hx : 255 ≤ x) (hp hh fw mx : Nat)
    (M : L17e.VerifierModel44S X.E K.v44 hp hh fw mx L12f.img170) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall X.E wire digest sig)
    (hdec : ∃ K0, Wire4x.decode (fips x y) wire = .ok (.l44, K0)) (hs : sig.length < 2^32) (hv : K.v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (HF : FrontHelper X.E K.h44 L12f.img170) (H4 : X4Helper X.E K.k4)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l44 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire4_sound_CV .l44 X K C S mem rds buf x y err a b hx (L17e.verifierCallV44 X.E K.v44 hp hh fw mx M x y err a b) hk256 wire
    digest sig D hdec hs hv hmem hz (hperm_of_frontHelper X.E K.h44 (h_lt C .l44) HF)
    (x4Perm_of_helper X.E K.k4 H4) p pk key hpk hk hdef hacc

/-! ### ML-DSA-65, on the bytes of the callees -/

/-- **ML-DSA-65: `verify` of the front end accepts exactly when ML-DSA.Verify accepts**, for every valid transport. -/
theorem wire4_65_nist (X : Env5) (K : Imms) (C : W4Code X.E K) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat) (hx : 255 ≤ x) (hp hh fw mx : Nat)
    (M : L12g.VerifierModel65S X.E K.v65 hp hh fw mx L12f.img170) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l65 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire4x.encode .l65 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hv : K.v65 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (HF : FrontHelper X.E K.h65 L12f.img170) (H4 : X4Helper X.E K.k4)
    (hdef : (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire4_nist_CV .l65 X K C S mem rds buf x y err a b hx (L12j.verifierCallV65 X.E K.v65 hp hh fw mx M x y err a b) hk256 pk key
    hpk hk plan hpv digest sig D hs hv hmem hz (hperm_of_frontHelper X.E K.h65 (h_lt C .l65) HF)
    (x4Perm_of_helper X.E K.k4 H4) hdef

/-- **ML-DSA-65: an accepting run gives ML-DSA.Verify accept or a keccak256 collision**, on every wire key that the
    model decodes. -/
theorem wire4_65_sound (X : Env5) (K : Imms) (C : W4Code X.E K) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat) (hx : 255 ≤ x) (hp hh fw mx : Nat)
    (M : L12g.VerifierModel65S X.E K.v65 hp hh fw mx L12f.img170) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall X.E wire digest sig)
    (hdec : ∃ K0, Wire4x.decode (fips x y) wire = .ok (.l65, K0)) (hs : sig.length < 2^32) (hv : K.v65 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (HF : FrontHelper X.E K.h65 L12f.img170) (H4 : X4Helper X.E K.k4)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire4_sound_CV .l65 X K C S mem rds buf x y err a b hx (L12j.verifierCallV65 X.E K.v65 hp hh fw mx M x y err a b) hk256 wire
    digest sig D hdec hs hv hmem hz (hperm_of_frontHelper X.E K.h65 (h_lt C .l65) HF)
    (x4Perm_of_helper X.E K.k4 H4) p pk key hpk hk hdef hacc

/-! ### ML-DSA-87, on the bytes of the callees -/

/-- **ML-DSA-87: `verify` of the front end accepts exactly when ML-DSA.Verify accepts**, for every valid transport. -/
theorem wire4_87_nist (X : Env5) (K : Imms) (C : W4Code X.E K) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat) (hx : 255 ≤ x) (hp hh fw mx : Nat)
    (M : L17f.VerifierModel87S X.E K.v87 hp hh fw mx L12f.img170) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l87 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire4x.encode .l87 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hv : K.v87 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (HF : FrontHelper X.E K.h87 L12f.img170) (H4 : X4Helper X.E K.k4)
    (hdef : (verifyNoble .l87 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l87 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire4_nist_CV .l87 X K C S mem rds buf x y err a b hx (L17g.verifierCallV87 X.E K.v87 hp hh fw mx M x y err a b) hk256 pk key
    hpk hk plan hpv digest sig D hs hv hmem hz (hperm_of_frontHelper X.E K.h87 (h_lt C .l87) HF)
    (x4Perm_of_helper X.E K.k4 H4) hdef

/-- **ML-DSA-87: an accepting run gives ML-DSA.Verify accept or a keccak256 collision**, on every wire key that the
    model decodes. -/
theorem wire4_87_sound (X : Env5) (K : Imms) (C : W4Code X.E K) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat) (hx : 255 ≤ x) (hp hh fw mx : Nat)
    (M : L17f.VerifierModel87S X.E K.v87 hp hh fw mx L12f.img170) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall X.E wire digest sig)
    (hdec : ∃ K0, Wire4x.decode (fips x y) wire = .ok (.l87, K0)) (hs : sig.length < 2^32) (hv : K.v87 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (HF : FrontHelper X.E K.h87 L12f.img170) (H4 : X4Helper X.E K.k4)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l87 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire4_sound_CV .l87 X K C S mem rds buf x y err a b hx (L17g.verifierCallV87 X.E K.v87 hp hh fw mx M x y err a b) hk256 wire
    digest sig D hdec hs hv hmem hz (hperm_of_frontHelper X.E K.h87 (h_lt C .l87) HF)
    (x4Perm_of_helper X.E K.k4 H4) p pk key hpk hk hdef hacc

end W4
