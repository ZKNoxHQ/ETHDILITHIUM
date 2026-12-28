/- SPDX-License-Identifier: MIT
   W4: **the front end with the 4-way helper on the deployed generic verifiers and their deployed helper**, as
   L21e/Deploy44.lean for the first front end: the verifier s of the level is created by its pinned init code with the
   helper hp (L19c), hp holds f1600_170.hex in the world before, no code changes afterwards (`CodeKept`), and the calls
   of the front end are L15's ideal calls in the later world w2, whose account k4 holds one of the two 4-way helpers
   (or k4 = 0). The constructor of the front end is not run in the model: its immutables are a hypothesis (`W4Code`). -/
import W4.World
import L21e.Deploy44
import L21e.Deploy65
import L21e.Deploy87

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (codeOsaka codeBogota)
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host
open L15 (Ext World callI CodeKept)

/-! ### ML-DSA-44 -/

/-- **ML-DSA-44, deployed: accept ⇔ ML-DSA.Verify accepts**, for every valid transport. -/
theorem wire4_44_nist_deployed (X : Env5) (Xw : Ext) (w0 : World) (creator s hp : Nat) (w1 w2 : World)
    (hhp : hp < 2 ^ 160) (hcode : (w0 hp).code = L12f.img170) (KC : L19c.V44.Kec Xw)
    (KF : L19c.KFresh Xw w0 s L19c.V44.Imx L19c.V44.Ifw)
    (hd : L19c.DeployedX Xw w0 creator (L19c.V44.initOf hp) 0 s w1) (hkept : CodeKept w1 w2) (k : Nat)
    (hE : X.E.toEnv.call = callI Xw w2 (k + 2)) (K : Imms) (C : W4Code X.E K) (ev : K.v44 = s) (eh : K.h44 = hp)
    (h4 : K.k4 = 0 ∨ (w2 K.k4).code = codeOsaka ∨ (w2 K.k4).code = codeBogota)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l44 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire4x.encode .l44 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hdef : (verifyNoble .l44 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  subst ev eh
  exact wire4_nist_CV .l44 X K C S mem rds buf x y err a b hx
    (L17e.verifierCallV44 X.E K.v44 _ L19c.V44.H170 _ _ (L19c.V44.verifierModel44_of_deploy Xw w0 creator K.v44 K.h44 w1 w2 hhp
      hcode KC KF hd hkept X.E k hE) x y err a b) hk256 pk key hpk hk plan hpv digest sig D hs
    (L21e.s_ne_zero44 Xw w0 creator K.v44 K.h44 w1 hd) hmem hz
    (L21e.hperm_of_world X.E Xw w2 K.h44 (k + 1) hhp
      (L21e.helper_kept44 Xw w0 creator K.v44 K.h44 w1 w2 hhp hcode KC KF hd hkept) hE)
    (x4Perm_of_helper X.E K.k4 (x4Helper_world X.E Xw w2 K.k4 (k + 1) h4 hE)) hdef

/-- **ML-DSA-44, deployed: an accepting run gives ML-DSA.Verify accept or a keccak256 collision.** -/
theorem wire4_44_sound_deployed (X : Env5) (Xw : Ext) (w0 : World) (creator s hp : Nat) (w1 w2 : World)
    (hhp : hp < 2 ^ 160) (hcode : (w0 hp).code = L12f.img170) (KC : L19c.V44.Kec Xw)
    (KF : L19c.KFresh Xw w0 s L19c.V44.Imx L19c.V44.Ifw)
    (hd : L19c.DeployedX Xw w0 creator (L19c.V44.initOf hp) 0 s w1) (hkept : CodeKept w1 w2) (k : Nat)
    (hE : X.E.toEnv.call = callI Xw w2 (k + 2)) (K : Imms) (C : W4Code X.E K) (ev : K.v44 = s) (eh : K.h44 = hp)
    (h4 : K.k4 = 0 ∨ (w2 K.k4).code = codeOsaka ∨ (w2 K.k4).code = codeBogota)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall X.E wire digest sig)
    (hdec : ∃ K0, Wire4x.decode (fips x y) wire = .ok (.l44, K0)) (hs : sig.length < 2^32)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l44 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) := by
  subst ev eh
  exact wire4_sound_CV .l44 X K C S mem rds buf x y err a b hx
    (L17e.verifierCallV44 X.E K.v44 _ L19c.V44.H170 _ _ (L19c.V44.verifierModel44_of_deploy Xw w0 creator K.v44 K.h44 w1 w2 hhp
      hcode KC KF hd hkept X.E k hE) x y err a b) hk256 wire digest sig D hdec hs
    (L21e.s_ne_zero44 Xw w0 creator K.v44 K.h44 w1 hd) hmem hz
    (L21e.hperm_of_world X.E Xw w2 K.h44 (k + 1) hhp
      (L21e.helper_kept44 Xw w0 creator K.v44 K.h44 w1 w2 hhp hcode KC KF hd hkept) hE)
    (x4Perm_of_helper X.E K.k4 (x4Helper_world X.E Xw w2 K.k4 (k + 1) h4 hE)) p pk key hpk hk hdef hacc

/-! ### ML-DSA-65 -/

/-- **ML-DSA-65, deployed: accept ⇔ ML-DSA.Verify accepts**, for every valid transport. -/
theorem wire4_65_nist_deployed (X : Env5) (Xw : Ext) (w0 : World) (creator s hp : Nat) (w1 w2 : World)
    (hhp : hp < 2 ^ 160) (hcode : (w0 hp).code = L12f.img170) (KC : L19c.V65.Kec Xw)
    (KF : L19c.KFresh Xw w0 s L19c.V65.Imx L19c.V65.Ifw)
    (hd : L19c.DeployedX Xw w0 creator (L19c.V65.initOf hp) 0 s w1) (hkept : CodeKept w1 w2) (k : Nat)
    (hE : X.E.toEnv.call = callI Xw w2 (k + 2)) (K : Imms) (C : W4Code X.E K) (ev : K.v65 = s) (eh : K.h65 = hp)
    (h4 : K.k4 = 0 ∨ (w2 K.k4).code = codeOsaka ∨ (w2 K.k4).code = codeBogota)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l65 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire4x.encode .l65 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hdef : (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  subst ev eh
  exact wire4_nist_CV .l65 X K C S mem rds buf x y err a b hx
    (L12j.verifierCallV65 X.E K.v65 _ L19c.V65.H170 _ _ (L19c.V65.verifierModel65_of_deploy Xw w0 creator K.v65 K.h65 w1 w2 hhp
      hcode KC KF hd hkept X.E k hE) x y err a b) hk256 pk key hpk hk plan hpv digest sig D hs
    (L21e.s_ne_zero65 Xw w0 creator K.v65 K.h65 w1 hd) hmem hz
    (L21e.hperm_of_world X.E Xw w2 K.h65 (k + 1) hhp
      (L21e.helper_kept65 Xw w0 creator K.v65 K.h65 w1 w2 hhp hcode KC KF hd hkept) hE)
    (x4Perm_of_helper X.E K.k4 (x4Helper_world X.E Xw w2 K.k4 (k + 1) h4 hE)) hdef

/-- **ML-DSA-65, deployed: an accepting run gives ML-DSA.Verify accept or a keccak256 collision.** -/
theorem wire4_65_sound_deployed (X : Env5) (Xw : Ext) (w0 : World) (creator s hp : Nat) (w1 w2 : World)
    (hhp : hp < 2 ^ 160) (hcode : (w0 hp).code = L12f.img170) (KC : L19c.V65.Kec Xw)
    (KF : L19c.KFresh Xw w0 s L19c.V65.Imx L19c.V65.Ifw)
    (hd : L19c.DeployedX Xw w0 creator (L19c.V65.initOf hp) 0 s w1) (hkept : CodeKept w1 w2) (k : Nat)
    (hE : X.E.toEnv.call = callI Xw w2 (k + 2)) (K : Imms) (C : W4Code X.E K) (ev : K.v65 = s) (eh : K.h65 = hp)
    (h4 : K.k4 = 0 ∨ (w2 K.k4).code = codeOsaka ∨ (w2 K.k4).code = codeBogota)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall X.E wire digest sig)
    (hdec : ∃ K0, Wire4x.decode (fips x y) wire = .ok (.l65, K0)) (hs : sig.length < 2^32)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) := by
  subst ev eh
  exact wire4_sound_CV .l65 X K C S mem rds buf x y err a b hx
    (L12j.verifierCallV65 X.E K.v65 _ L19c.V65.H170 _ _ (L19c.V65.verifierModel65_of_deploy Xw w0 creator K.v65 K.h65 w1 w2 hhp
      hcode KC KF hd hkept X.E k hE) x y err a b) hk256 wire digest sig D hdec hs
    (L21e.s_ne_zero65 Xw w0 creator K.v65 K.h65 w1 hd) hmem hz
    (L21e.hperm_of_world X.E Xw w2 K.h65 (k + 1) hhp
      (L21e.helper_kept65 Xw w0 creator K.v65 K.h65 w1 w2 hhp hcode KC KF hd hkept) hE)
    (x4Perm_of_helper X.E K.k4 (x4Helper_world X.E Xw w2 K.k4 (k + 1) h4 hE)) p pk key hpk hk hdef hacc

/-! ### ML-DSA-87 -/

/-- **ML-DSA-87, deployed: accept ⇔ ML-DSA.Verify accepts**, for every valid transport. -/
theorem wire4_87_nist_deployed (X : Env5) (Xw : Ext) (w0 : World) (creator s hp : Nat) (w1 w2 : World)
    (hhp : hp < 2 ^ 160) (hcode : (w0 hp).code = L12f.img170) (KC : L19c.V87.Kec Xw)
    (KF : L19c.KFresh Xw w0 s L19c.V87.Imx L19c.V87.Ifw)
    (hd : L19c.DeployedX Xw w0 creator (L19c.V87.initOf hp) 0 s w1) (hkept : CodeKept w1 w2) (k : Nat)
    (hE : X.E.toEnv.call = callI Xw w2 (k + 2)) (K : Imms) (C : W4Code X.E K) (ev : K.v87 = s) (eh : K.h87 = hp)
    (h4 : K.k4 = 0 ∨ (w2 K.k4).code = codeOsaka ∨ (w2 K.k4).code = codeBogota)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l87 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire4x.encode .l87 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hdef : (verifyNoble .l87 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l87 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  subst ev eh
  exact wire4_nist_CV .l87 X K C S mem rds buf x y err a b hx
    (L17g.verifierCallV87 X.E K.v87 _ L19c.V87.H170 _ _ (L19c.V87.verifierModel87_of_deploy Xw w0 creator K.v87 K.h87 w1 w2 hhp
      hcode KC KF hd hkept X.E k hE) x y err a b) hk256 pk key hpk hk plan hpv digest sig D hs
    (L21e.s_ne_zero87 Xw w0 creator K.v87 K.h87 w1 hd) hmem hz
    (L21e.hperm_of_world X.E Xw w2 K.h87 (k + 1) hhp
      (L21e.helper_kept87 Xw w0 creator K.v87 K.h87 w1 w2 hhp hcode KC KF hd hkept) hE)
    (x4Perm_of_helper X.E K.k4 (x4Helper_world X.E Xw w2 K.k4 (k + 1) h4 hE)) hdef

/-- **ML-DSA-87, deployed: an accepting run gives ML-DSA.Verify accept or a keccak256 collision.** -/
theorem wire4_87_sound_deployed (X : Env5) (Xw : Ext) (w0 : World) (creator s hp : Nat) (w1 w2 : World)
    (hhp : hp < 2 ^ 160) (hcode : (w0 hp).code = L12f.img170) (KC : L19c.V87.Kec Xw)
    (KF : L19c.KFresh Xw w0 s L19c.V87.Imx L19c.V87.Ifw)
    (hd : L19c.DeployedX Xw w0 creator (L19c.V87.initOf hp) 0 s w1) (hkept : CodeKept w1 w2) (k : Nat)
    (hE : X.E.toEnv.call = callI Xw w2 (k + 2)) (K : Imms) (C : W4Code X.E K) (ev : K.v87 = s) (eh : K.h87 = hp)
    (h4 : K.k4 = 0 ∨ (w2 K.k4).code = codeOsaka ∨ (w2 K.k4).code = codeBogota)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall X.E wire digest sig)
    (hdec : ∃ K0, Wire4x.decode (fips x y) wire = .ok (.l87, K0)) (hs : sig.length < 2^32)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l87 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) := by
  subst ev eh
  exact wire4_sound_CV .l87 X K C S mem rds buf x y err a b hx
    (L17g.verifierCallV87 X.E K.v87 _ L19c.V87.H170 _ _ (L19c.V87.verifierModel87_of_deploy Xw w0 creator K.v87 K.h87 w1 w2 hhp
      hcode KC KF hd hkept X.E k hE) x y err a b) hk256 wire digest sig D hdec hs
    (L21e.s_ne_zero87 Xw w0 creator K.v87 K.h87 w1 hd) hmem hz
    (L21e.hperm_of_world X.E Xw w2 K.h87 (k + 1) hhp
      (L21e.helper_kept87 Xw w0 creator K.v87 K.h87 w1 w2 hhp hcode KC KF hd hkept) hE)
    (x4Perm_of_helper X.E K.k4 (x4Helper_world X.E Xw w2 K.k4 (k + 1) h4 hE)) p pk key hpk hk hdef hacc

end W4
