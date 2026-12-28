/- SPDX-License-Identifier: MIT
   L17e: the generic ML-DSA-44 verifier, closed. With `ChalStage44` proved (`chalStage44_proved`: first block,
   L17e/First.lean, and refill, L17e/Chal.lean with the refill routine of L17e/RRun.lean), `VerifierCallV` and the two
   wire frontends for ML-DSA-44 depend only on the world/deployment model (`VerifierModel44S`, `WireCode`,
   `VerifyCall`, keccak bound).

   Non-vacuity (`SubCalls44`, `VerifierModel44S`, as L12g/Witness.lean): a world whose verifier frames run the pinned
   generic ML-DSA-44 runtime with the immutables helper = 1 (at 142, 900, 1854), codehash = 0 (867), forward kernel
   = 2 (1898) and matrix kernel = 3 (2021) patched in, and whose sub-calls answer the end of a frame running the
   installed code (L17c's forward kernel, L17a's matrix kernel, the helper image). `verifierCallV44_closed`: in that
   world, `VerifierCallV` for ML-DSA-44 holds with no hypothesis at all. -/
import L17e.Chal
import L17c.Witness44
import L17a.Witness44
import L12g.Witness

set_option autoImplicit false

namespace L17e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L17a
open L12 (resOut start0)
open L12g (VerifierCallV ansOf ansOf_ret helpW)

/-- **`VerifierCallV` for ML-DSA-44**, from the bytecode/world model alone (no stage hypothesis). -/
theorem verifierCallV44 (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel44S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCallV E v .l44 x y err a b :=
  verifierCallV44_stage E v hp hh fw mx M (chalStage44_proved hp hh fw mx) x y err a b

/-- **Wire frontend, NIST form**, for ML-DSA-44: no hypothesis on the verifier beyond the world model. -/
theorem wire_frontend44_nist (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel44S X.E v44 hp hh fw mx L12f.img170)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l44 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (hdef : (verifyNoble .l44 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend44_nistV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallV44 X.E v44 hp hh fw mx M x y err a b) hk256 pk key hpk hk digest sig D hs hv hdef

/-- **Wire frontend, soundness form**, for ML-DSA-44: an accepting run means FIPS 204 accepts, or keccak collides. -/
theorem wire_frontend44_sound (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel44S X.E v44 hp hh fw mx L12f.img170)
    (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hs : sig.length < 2^32) (hv : v44 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l44 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire_frontend44_soundV X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b
    (verifierCallV44 X.E v44 hp hh fw mx M x y err a b) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk hdef
    hacc

/-! ### Non-vacuity of `SubCalls44` and `VerifierModel44S` -/

/-- A frame of the matrix kernel on input I. -/
def matW44 (I : List Nat) : Env3 :=
  { toEnv := ⟨fun p => (L17a.matrix44Code.getD p 0).toNat, fun _ => true, cdOfL I, 0, fun _ _ => none⟩,
    cdsize := I.length, self := 0 }

/-- The sub-calls of the witness: helper at 1, forward kernel at 2, matrix kernel at 3. -/
noncomputable def subW44 (hc : List UInt8) (a : Nat) (I : List Nat) : Option (List Nat) :=
  if a = 2 then ansOf (L17c.fwdW44 (cdOfL I) I.length)
  else if a = 3 then ansOf (matW44 I)
  else if a = 1 then ansOf (helpW hc I) else none

/-- Byte k of `PUSH32 v`. -/
def immB44 (v k : Nat) : Nat := ((assemble [Op.push 32 v]).map UInt8.toNat).getD k 0

/-- The runtime with helper 1 (at 142, 900, 1854), forward kernel 2 (at 1898) and matrix kernel 3 (at 2021); the
    codehash slot (867) stays 0. -/
def codeW44 (p : Nat) : Nat :=
  if 143 ≤ p ∧ p < 175 then immB44 1 (p - 142)
  else if 901 ≤ p ∧ p < 933 then immB44 1 (p - 900)
  else if 1855 ≤ p ∧ p < 1887 then immB44 1 (p - 1854)
  else if 1899 ≤ p ∧ p < 1931 then immB44 2 (p - 1898)
  else if 2022 ≤ p ∧ p < 2054 then immB44 3 (p - 2021)
  else v44Byte p

theorem immW44 (pc v : Nat) (hl : ((assemble [Op.push 32 v]).map UInt8.toNat).length = 33)
    (h : (List.range 33).all (fun i => codeW44 (pc + i) == ((assemble [Op.push 32 v]).map UInt8.toNat).getD i 0) = true) :
    CodeAt codeW44 pc ((assemble [Op.push 32 v]).map UInt8.toNat) := by
  intro i hi
  have := List.all_eq_true.mp h i (List.mem_range.mpr (by omega))
  simpa using this

/-- A verifier frame of the witness world on input I. -/
noncomputable def frameS44 (hc : List UInt8) (I : List Nat) : Env3 :=
  { toEnv := { code := codeW44, jd := (fun _ => true), cd := cdOfL I, gas := 0, call := subW44 hc },
    cdsize := I.length, self := 0 }

theorem codeW44_free (p : Nat) (h : v44Free p = true) : codeW44 p = v44Byte p := by
  simp only [v44Free, v44Imm, Bool.and_eq_true, decide_eq_true_eq, List.all_cons, List.all_nil, Bool.and_true]
    at h
  obtain ⟨-, h1, h2, h3, h4, h5, h6⟩ := h
  unfold codeW44
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

theorem vcodeS44 (hc : List UInt8) (I : List Nat) : VCode44 (frameS44 hc I) 1 0 2 3 where
  hpLt := by decide
  hhLt := by decide
  fwLt := by decide
  mxLt := by decide
  code := fun p h => codeW44_free p h
  i142 := immW44 142 1 (by decide) (by decide +kernel)
  i867 := immW44 867 0 (by decide) (by decide +kernel)
  i900 := immW44 900 1 (by decide) (by decide +kernel)
  i1854 := immW44 1854 1 (by decide) (by decide +kernel)
  i1898 := immW44 1898 2 (by decide) (by decide +kernel)
  i2021 := immW44 2021 3 (by decide) (by decide +kernel)
  jd := fun _ _ => rfl

theorem subW44_fw (hc : List UInt8) (J : List Nat) : subW44 hc 2 J = ansOf (L17c.fwdW44 (cdOfL J) J.length) := by
  unfold subW44; rw [if_pos rfl]

theorem subW44_mx (hc : List UInt8) (J : List Nat) : subW44 hc 3 J = ansOf (matW44 J) := by
  unfold subW44; rw [if_neg (by decide), if_pos rfl]

theorem subW44_hp (hc : List UInt8) (J : List Nat) : subW44 hc 1 J = ansOf (helpW hc J) := by
  unfold subW44; rw [if_neg (by decide), if_neg (by decide), if_pos rfl]

/-- **`SubCalls44` is satisfiable**, for every helper code. -/
theorem subCalls44_nonvacuous (hc : List UInt8) (I : List Nat) : SubCalls44 (frameS44 hc I) 1 2 3 hc where
  fwd J _ := ⟨L17c.fwdW44 (cdOfL J) J.length, L17c.fwdCode44_nonvacuous _ _, ⟨rfl, rfl⟩,
    fun B m bb h => (subW44_fw hc J).trans (ansOf_ret _ B m bb h)⟩
  mat J _ := ⟨matW44 J, fun _ => rfl, ⟨rfl, rfl⟩, fun B m bb h => (subW44_mx hc J).trans (ansOf_ret _ B m bb h)⟩
  helper J _ := ⟨helpW hc J, ⟨fun _ => rfl, fun _ _ => rfl⟩, ⟨rfl, rfl⟩,
    fun B m bb h => (subW44_hp hc J).trans (ansOf_ret _ B m bb h)⟩

open Classical in
/-- The answer of the witness world's verifier: the end of its frame, if it ends. -/
noncomputable def callS44 (hc : List UInt8) (I : List Nat) : Option (List Nat) :=
  if h : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameS44 hc I) start0 ((r, m), bb) then resOut (Classical.choose h)
  else none

/-- The world: calls to `v` run the verifier frames. -/
noncomputable def worldS44 (hc : List UInt8) (v : Nat) : Env3 :=
  { toEnv := { code := (fun _ => 0), jd := (fun _ => false), cd := (fun _ => 0), gas := 0, call := (fun a I => if a = v then callS44 hc I else none) },
    cdsize := 0, self := 0 }

/-- **`VerifierModel44S` is satisfiable**, for every helper code. -/
theorem verifierModel44S_nonvacuous (hc : List UInt8) (v : Nat) : VerifierModel44S (worldS44 hc v) v 1 0 2 3 hc := by
  refine ⟨fun I _ => ⟨frameS44 hc I, ⟨vcodeS44 hc I, rfl, rfl, rfl, rfl⟩, subCalls44_nonvacuous hc I,
    fun r m bb hr hreach => ?_⟩⟩
  show (if v = v then callS44 hc I else none) = resOut r
  rw [if_pos rfl]
  have hx : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameS44 hc I) start0 ((r, m), bb) := ⟨r, m, bb, hr, hreach⟩
  unfold callS44
  rw [dif_pos hx]
  obtain ⟨m', bb', hr', hreach'⟩ := Classical.choose_spec hx
  rw [reach4_end_unique _ _ _ _ _ _ _ _ hreach' hreach hr' hr]

/-- **Closed non-vacuity**: in the witness world, whose verifier frames run the generic ML-DSA-44 runtime with the
    pinned helper image `img170`, `VerifierCallV` for ML-DSA-44 holds with no hypothesis at all. -/
theorem verifierCallV44_closed (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCallV (worldS44 L12f.img170 v) v .l44 x y err a b :=
  verifierCallV44 _ v 1 0 2 3 (verifierModel44S_nonvacuous L12f.img170 v) x y err a b

end L17e
