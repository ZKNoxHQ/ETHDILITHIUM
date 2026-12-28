/- SPDX-License-Identifier: MIT
   L6b: the front end against nist-lean and FIPS 204, from the bytecode.

   `FrontRealizes`: a run of `verify(wire, digest, sig)` on the bytecode (Evm5) realizes the model
   `Wire.verify` of nist-lean (MLDSA/Wire.lean): the model decodes the key to an expanded key B and the
   answer r of the verifier on it, and the frame ends as `frontOut` says on the reply of the verifier
   for r (`replyOut`) and on the keccak256 of B. The per-level theorems (`verify44_model`, ...) prove it
   on the pinned bytecode for explicit wire keys, with the verifier as a hypothesis (`VerifierCall`).

   From it, at the level of the bytes that the front end returns:
   * `front_nist`: on the wire key of a FIPS 204 public key, the front end returns the magic value and
     the hash of the expanded key exactly when ML-DSA.Verify accepts (nist-lean `nist_wallet_call`).
   * `front_sound`: if the front end returns the magic value with the hash of the expanded key of `pk`,
     then ML-DSA.Verify accepts under `pk`, or the key that it hashed is another list of bytes with the
     same keccak256: a collision, stated explicitly (nist-lean `nist_wire_sound`). -/
import MLDSA.KS.Wire.Verify44
import MLDSA.WireKey
import MLDSA.KS.Wire.Fips

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The two words that the front end returns when the verifier accepts: the selector of
    `verify(bytes,bytes32,bytes)` as `bytes4` and the hash `h` of the expanded key. -/
def acceptOut (h : Nat) : List Nat := wbytes (0x024ad318 * 2^224) ++ wbytes h

/-- The bytecode realizes the model `Wire.verify` on this call. -/
def FrontRealizes (X : Env5) (st : St) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (wire : Bytes) (digest : Digest) (sig : Bytes) : Prop :=
  ∃ r B, Wire.verify (fips x y) wire digest sig err a b = .ok (r, B) ∧
    RunEnd5 X st buf (frontOut (r.bind replyOut) (X.keccak (B.map UInt8.toNat)))

theorem frontOut_halted (r : Option (List Nat)) (h : Nat) : Halted (frontOut r h) := by
  unfold frontOut
  cases r with
  | none => trivial
  | some out => by_cases hl : out.length = 32 <;> simp [hl, Halted]

theorem uint32_lt (c : UInt32) : c.toNat < 2^32 := c.toNat_lt

/-- The front end returns the magic value only on the answer `.code 0x024ad318` of the verifier. -/
theorem frontOut_accept (r : Option Reply) (h h' : Nat) (hh : h < 2^256) (hh' : h' < 2^256)
    (e : frontOut (r.bind replyOut) h = .ret (acceptOut h')) :
    r = some (walletCode true) ∧ h = h' := by
  cases r with
  | none => simp [frontOut] at e
  | some rr =>
    cases rr with
    | code c =>
      simp only [Option.bind_some, replyOut, frontOut, wbytes_length, if_true, Res.ret.injEq, acceptOut] at e
      have e1 := List.append_inj e (by simp [wbytes_length])
      have hc := wbytes_inj _ _ (by have := uint32_lt c; omega) (by decide) e1.1
      have hc' : c.toNat = 0x024ad318 := by omega
      refine ⟨?_, wbytes_inj _ _ hh hh' e1.2⟩
      simp only [walletCode, if_true, Option.some.injEq, Reply.code.injEq]
      exact UInt32.toNat_inj.mp (by rw [hc']; rfl)
    | _ => simp [frontOut, replyOut] at e

theorem frontOut_true (h : Nat) :
    frontOut ((some (walletCode true)).bind replyOut) h = .ret (acceptOut h) := by
  simp only [walletCode, if_true, Option.bind_some, replyOut, frontOut, wbytes_length, acceptOut]
  rfl

/-- **The front end against FIPS 204, on the wire key of a FIPS 204 public key.** If the bytecode realizes
    the model on `verify(Wire.encode p (fips x y) pk key plan, digest, sig)`, the front end returns the
    magic value with the keccak256 of `serialize key` exactly when ML-DSA.Verify accepts the 32-byte
    message under `pk` with an empty context. -/
theorem front_nist (X : Env5) (st : St) (buf : List Nat) (p : Level) (x y : Nat) (pk : Bytes) (key : Key)
    (plan : Wire.Plan) (digest : Digest) (sig : Bytes) (err : PhaseError) (a b : Nat)
    (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hv : plan.Valid p (fips x y) (pk.take 32)) (hk256 : ∀ l, X.keccak l < 2^256)
    (R : FrontRealizes X st buf x y err a b (Wire.encode p (fips x y) pk key plan) digest sig) :
    RunEnd5 X st buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨r, B, hm, hrun⟩ := R
  rw [wire_verify_eq p _ pk key plan digest sig err a b hpk hk (fips_length x y 64 pk) hv] at hm
  injection hm with hm
  obtain ⟨hr, hB⟩ := Prod.mk.inj hm
  subst hr hB
  rw [← nist_wallet_call p x y pk digest sig key err a b hpk hk]
  constructor
  · intro hacc
    have e := end5_unique hrun hacc (frontOut_halted _ _) trivial
    exact (frontOut_accept _ _ _ (hk256 _) (hk256 _) e).1
  · intro hw
    rw [hw, frontOut_true] at hrun
    exact hrun

theorem map_toNat_inj : ∀ (l1 l2 : Bytes), l1.map UInt8.toNat = l2.map UInt8.toNat → l1 = l2
  | [], [], _ => rfl
  | a :: l1, b :: l2, h => by
    simp only [List.map_cons, List.cons.injEq] at h
    rw [UInt8.toNat_inj.mp h.1, map_toNat_inj l1 l2 h.2]
  | [], _ :: _, h => by simp at h
  | _ :: _, [], h => by simp at h

/-- **No wire key makes the front end accept what FIPS 204 rejects, up to a collision of keccak256.** If
    the bytecode realizes the model on `verify(wire, digest, sig)` for some wire key, and the front end
    returns the magic value with the keccak256 of the expanded key of `pk` (the commitment of the
    account), then ML-DSA.Verify accepts under `pk`, or the front end hashed another list of bytes with
    the same keccak256. -/
theorem front_sound (X : Env5) (st : St) (buf : List Nat) (p : Level) (x y : Nat) (pk : Bytes) (key : Key)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (err : PhaseError) (a b : Nat)
    (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (R : FrontRealizes X st buf x y err a b wire digest sig)
    (hacc : RunEnd5 X st buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) := by
  obtain ⟨r, B, hm, hrun⟩ := R
  have e := end5_unique hrun hacc (frontOut_halted _ _) trivial
  obtain ⟨hr, hh⟩ := frontOut_accept _ _ _ (hk256 _) (hk256 _) e
  by_cases hB : B.map UInt8.toNat = (serialize key).map UInt8.toNat
  · left
    have hB' := map_toNat_inj _ _ hB
    rw [hr, hB'] at hm
    exact nist_wire_sound p x y pk key wire digest sig err a b hpk hk hm
  · right
    exact ⟨_, hB, hh⟩

/-- The same under collision resistance of the hash of the frame, stated as a hypothesis on the expanded
    key of `pk`: no other list of bytes has its keccak256. -/
theorem front_sound_cr (X : Env5) (st : St) (buf : List Nat) (p : Level) (x y : Nat) (pk : Bytes) (key : Key)
    (wire : Bytes) (digest : Digest) (sig : Bytes) (err : PhaseError) (a b : Nat)
    (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (hcr : ∀ B, X.keccak B = X.keccak ((serialize key).map UInt8.toNat) → B = (serialize key).map UInt8.toNat)
    (R : FrontRealizes X st buf x y err a b wire digest sig)
    (hacc : RunEnd5 X st buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true := by
  rcases front_sound X st buf p x y pk key wire digest sig err a b hpk hk hk256 R hacc with h | ⟨B, hne, he⟩
  · exact h
  · exact absurd (hcr B he) hne

/-! ### ML-DSA-44 -/

/-- **The bytecode realizes the model, explicit ML-DSA-44 wire keys.** -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem verify44_model (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCall X.E v44 .l44 x y err a b) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hs : sig.length < 2^32) (hv : v44 ≠ 0) :
    FrontRealizes X ⟨0, S, mem, rds⟩ buf x y err a b wire digest sig := by
  have r := verify44_run X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  rw [V.spec] at r
  refine ⟨_, _, ?_, r⟩
  unfold Wire.verify
  rw [vdecode44 (fips x y) X.E wire digest sig D hlen hhead]

/-- The explicit wire key of a FIPS 204 public key of ML-DSA-44: its length and its first bytes. -/
theorem encode44_shape (H : Xof) (pk : Bytes) (key : Key) (hk : expandFront .l44 H pk = some key)
    (hh : (H.hash pk 64).length = 64) :
    (Wire.encode .l44 H pk key explicitPlan).length = 14787 ∧
      (Wire.encode .l44 H pk key explicitPlan).take 3 = [0x40, 0xff, 0xff] := by
  have htr := (expanded_layout .l44 H pk key hh hk).digest
  have he := encode_explicit .l44 H pk key (by decide)
  constructor
  · rw [he, List.length_append, encode_rest_length _ _ _ _ htr]
    rfl
  · rw [he, List.take_left' (by rfl)]
    decide

/-- **wire_frontend_nist, ML-DSA-44.** On the pinned bytecode, with the ML-DSA-44 verifier as the hypothesis
    `VerifierCall`, the call `verify(Wire.encode .l44 (fips x y) pk key explicitPlan, digest, sig)` returns
    the magic value and the keccak256 of `serialize key` exactly when ML-DSA.Verify accepts. -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem wire_frontend44_nist (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCall X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l44 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v44 ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true := by
  obtain ⟨hlen, hhead⟩ := encode44_shape (fips x y) pk key hk (fips_length x y 64 pk)
  exact front_nist X _ buf .l44 x y pk key explicitPlan digest sig err a b hpk hk (explicitPlan_valid _ _ _) hk256
    (verify44_model X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V _ digest sig D hlen hhead hs hv)

/-- **wire_frontend_sound, explicit ML-DSA-44 wire keys.** Whatever the bytes of an explicit ML-DSA-44 wire
    key, if the front end returns the magic value with the keccak256 of the expanded key of a public key
    `pk` of level p, then ML-DSA.Verify accepts under `pk`, or the front end found a keccak256 collision. -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem wire_frontend44_sound (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCall X.E v44 .l44 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  front_sound X _ buf p x y pk key wire digest sig err a b hpk hk hk256
    (verify44_model X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b V wire digest sig D hlen hhead hs hv) hacc

end MLDSA.KS.Wire
