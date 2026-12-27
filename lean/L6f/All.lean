/- SPDX-License-Identifier: MIT
   L6f: **every valid transport**, mode 0 (L6d) or mode 1 (L6f): setKey returns the wire key, and verify on the
   wire key of a FIPS 204 public key accepts exactly when ML-DSA.Verify accepts, at the three levels. -/
import L6f.VFront44
import L6f.VFront65
import L6f.VFront87
import L6d.VFront65
import L6d.VFront87
import L6d.SetRun65
import L6d.SetRun87

set_option autoImplicit false

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-- **setKey, ML-DSA-44, every valid transport** (t1 in 23-bit fields or in the 10-bit form of FIPS 204). -/
theorem setKey44_fips_all (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (hx : 255 ≤ x)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l44 (fips x y) (pk.take 32))
    (D : L6d.SetCall E (Wire.encode .l44 (fips x y) pk key plan))
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd E ⟨0, S, mem, rds⟩ buf
      (.ret (L6d.abiBytes ((Wire.encode .l44 (fips x y) pk key plan).map UInt8.toNat))) := by
  cases hT : plan.fipsT1
  · exact L6d.setKey44_fips E v44 v65 v87 h44 h65 h87 C S mem rds buf x y hx pk key hpk hk plan hT hpv D hv hmem hz hperm
  · exact setKey44_mode1_fips E v44 v65 v87 h44 h65 h87 C S mem rds buf x y hx pk key hpk hk plan hT hpv D hv hmem hz
      hperm

/-- **wire_frontend_nist, ML-DSA-44, every valid transport** (mode 0 or mode 1). -/
theorem wire_frontend44_nist_all (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (V : VerifierCallB X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l44 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l44 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  cases hT : plan.fipsT1
  · exact L6d.wire_frontend44_nistP X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V hk256 pk key hpk hk plan
      hT hpv digest sig D hs hv hmem hz hperm
  · exact wire_frontend44_mode1_nist X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V hk256 pk key hpk hk
      plan hT hpv digest sig D hs hv hmem hz hperm

/-- **setKey, ML-DSA-65, every valid transport** (t1 in 23-bit fields or in the 10-bit form of FIPS 204). -/
theorem setKey65_fips_all (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (hx : 255 ≤ x)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l65 (fips x y) (pk.take 32))
    (D : L6d.SetCall E (Wire.encode .l65 (fips x y) pk key plan))
    (hv : wand v65 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd E ⟨0, S, mem, rds⟩ buf
      (.ret (L6d.abiBytes ((Wire.encode .l65 (fips x y) pk key plan).map UInt8.toNat))) := by
  cases hT : plan.fipsT1
  · exact L6d.setKey65_fips E v44 v65 v87 h44 h65 h87 C S mem rds buf x y hx pk key hpk hk plan hT hpv D hv hmem hz hperm
  · exact setKey65_mode1_fips E v44 v65 v87 h44 h65 h87 C S mem rds buf x y hx pk key hpk hk plan hT hpv D hv hmem hz
      hperm

/-- **wire_frontend_nist, ML-DSA-65, every valid transport** (mode 0 or mode 1). -/
theorem wire_frontend65_nist_all (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (V : VerifierCallB X.E v65 .l65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l65 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  cases hT : plan.fipsT1
  · exact L6d.wire_frontend65_nistP X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V hk256 pk key hpk hk plan
      hT hpv digest sig D hs hv hmem hz hperm
  · exact wire_frontend65_mode1_nist X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V hk256 pk key hpk hk
      plan hT hpv digest sig D hs hv hmem hz hperm

/-- **setKey, ML-DSA-87, every valid transport** (t1 in 23-bit fields or in the 10-bit form of FIPS 204). -/
theorem setKey87_fips_all (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (hx : 255 ≤ x)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l87 (fips x y) (pk.take 32))
    (D : L6d.SetCall E (Wire.encode .l87 (fips x y) pk key plan))
    (hv : wand v87 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd E ⟨0, S, mem, rds⟩ buf
      (.ret (L6d.abiBytes ((Wire.encode .l87 (fips x y) pk key plan).map UInt8.toNat))) := by
  cases hT : plan.fipsT1
  · exact L6d.setKey87_fips E v44 v65 v87 h44 h65 h87 C S mem rds buf x y hx pk key hpk hk plan hT hpv D hv hmem hz hperm
  · exact setKey87_mode1_fips E v44 v65 v87 h44 h65 h87 C S mem rds buf x y hx pk key hpk hk plan hT hpv D hv hmem hz
      hperm

/-- **wire_frontend_nist, ML-DSA-87, every valid transport** (mode 0 or mode 1). -/
theorem wire_frontend87_nist_all (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hx : 255 ≤ x) (V : VerifierCallB X.E v87 .l87 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 (fips x y) pk = some key)
    (plan : Wire.Plan) (hpv : plan.Valid .l87 (fips x y) (pk.take 32))
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l87 (fips x y) pk key plan) digest sig)
    (hs : sig.length < 2^32) (hv : v87 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → X.E.toEnv.cd (X.E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → X.E.toEnv.call ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l87 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  cases hT : plan.fipsT1
  · exact L6d.wire_frontend87_nistP X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V hk256 pk key hpk hk plan
      hT hpv digest sig D hs hv hmem hz hperm
  · exact wire_frontend87_mode1_nist X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hx V hk256 pk key hpk hk
      plan hT hpv digest sig D hs hv hmem hz hperm

end L6f
