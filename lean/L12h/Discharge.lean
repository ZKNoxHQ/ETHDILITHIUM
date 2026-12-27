/- SPDX-License-Identifier: MIT
   L12h: the two hypotheses of L12g that the parallel lots L12e and L12f now discharge.

   * `fwdSpec65`: L12g's `FwdSpec65` (the forward kernel on an in-range 644-byte response polynomial returns the
     KS output contract `FwdOut65` of NTT(z)) is a theorem, from L12e's `fwd65_resp` (the kernel's run from byte 0
     to RETURN of `fwdOut (NTT z)`), `fwdOut_length`, `coef_lt` and `ntt_words` (the matrix lane layout).
   * `helperSpec170_img`: L12g's code-level `HelperSpec170` holds for the pinned helper image `L12f.img170`, from
     L12f's `helper170_shake` and `helper170_raw` (the frame's code is the image, `img170_getD`; the image's
     JUMPDESTs are jump destinations by the EVM analysis, `img170_isJD`).
   * `helper170Ans_bridge` / `helper170Ans_of_spec`: L12g's copy `Helper170Ans` and L12f's `Helper170Spec` have the
     same fields; L12f's `helper170_world` therefore gives `Helper170Ans` for the calls of an L15 world whose helper
     account holds `img170` (`helper170Ans_world`).
   * `helper170Ans_img`: for every frame satisfying `SubCalls65 … img170`, the helper's oracle answers SHAKE256 /
     Keccak-f (no hypothesis left).
   * `verifierCallV_img`, `wire_frontend65_nistI`, `wire_frontend65_soundI`: L12g's composition with `FwdSpec65`
     discharged and the helper's code fixed to `img170`; only `VerifierModel65S` (world/deployment) and
     `AcceptRest65` remain. -/
import L12g.Front
import L12g.Challenge
import L12e.Words
import L12f.World170

set_option autoImplicit false

namespace L12h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12b L12d L12g

/-! ### The forward kernel (L12e) -/

theorem fwdOut_bytes (y : Nat → Nat) : ∀ x ∈ L12e.fwdOut y, x < 256 := by
  intro x hx
  unfold L12e.fwdOut at hx
  obtain ⟨i, -, rfl⟩ := List.mem_map.mp hx
  split
  · exact Nat.mod_lt _ (by decide)
  · decide

theorem fwdOut65_ntt (u : Nat → Nat) :
    FwdOut65 (L12e.fwdOut fun k => (transformE false u).getD k 0) (fun k => (transformE false u).getD k 0) :=
  ⟨L12e.fwdOut_length _, fwdOut_bytes _, fun m hm => L12e.coef_lt u m hm,
    fun n o hn ho => L12e.ntt_words u n o hn ho⟩

/-- **L12g's `FwdSpec65` is a theorem** (lot L12e). -/
theorem fwdSpec65 : FwdSpec65 :=
  ⟨fun G FC hsz hz hr => by
    obtain ⟨m', h⟩ := (L12e.fwd65_resp G FC hsz hz [] (fun _ => 0) 0).1 hr
    exact ⟨_, m', h, fwdOut65_ntt _⟩⟩

/-! ### The helper (L12f) -/

theorem hcode_of_runsC (G : Env3) (h : RunsC G L12f.img170) : L12f.HCode G L12f.jds170 where
  code p hp := by rw [h.code p, L12f.img170_getD p hp]
  jd d hd := h.jd d (L12f.img170_isJD _ (fun p hp => by rw [h.code p, L12f.img170_getD p hp]) d hd)

theorem cdOfL_mod (I : List Nat) : cdOfL (I.map (· % 256)) = cdOfL I := by
  funext i
  show UInt8.ofNat ((I.map (· % 256)).getD i 0) = UInt8.ofNat (I.getD i 0)
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_map]
  cases I[i]? with
  | none => rfl
  | some v =>
    show UInt8.ofNat (v % 256) = UInt8.ofNat v
    apply UInt8.toNat_inj.mp
    simp [UInt8.toNat_ofNat']

/-- **L12g's `HelperSpec170` holds for the pinned helper image** (lot L12f). -/
theorem helperSpec170_img : HelperSpec170 L12f.img170 where
  shake G I RC K hI h8 := by
    have hE := hcode_of_runsC G RC
    have hl : (I.map (· % 256)).length = I.length := List.length_map _
    have r := L12f.helper170_shake G hE (I.map (· % 256))
      (fun v hv => by obtain ⟨a, -, rfl⟩ := List.mem_map.mp hv; exact Nat.mod_lt _ (by decide))
      (by rw [cdOfL_mod]; exact K.cd) (by rw [hl]; exact K.size) (by rw [hl]; exact hI) (by rw [hl]; exact h8) 0 []
    exact r 0
  perm G S RC K hS := by
    have hE := hcode_of_runsC G RC
    have r := L12f.helper170_raw G hE S (fun i _ => hS i) K.cd
      (by rw [K.size, MLDSA.KS.Host.encState_length]) 0 []
    exact r 0

/-- L12g's `Helper170Ans` is L12f's `Helper170Spec` (same fields). -/
theorem helper170Ans_bridge (Q : Nat → List Nat → Option (List Nat)) (hp : Nat) :
    Helper170Ans Q hp ↔ L12f.Helper170Spec Q hp :=
  ⟨fun A => ⟨A.shake, A.perm⟩, fun S => ⟨S.shake, S.perm⟩⟩

theorem helper170Ans_of_spec (Q : Nat → List Nat → Option (List Nat)) (hp : Nat) (S : L12f.Helper170Spec Q hp) :
    Helper170Ans Q hp := (helper170Ans_bridge Q hp).mpr S

/-- `Helper170Ans` for the calls of an L15 world whose helper account holds the image (L12f `helper170_world`). -/
theorem helper170Ans_world (X : L15.Ext) (w : L15.World) (hp k : Nat) (hH : (w hp).code = L12f.img170) :
    Helper170Ans (L15.callI X w (k + 1)) hp :=
  helper170Ans_of_spec _ hp (L12f.helper170_world X w hp k hH)

/-- **The helper's answers in every verifier frame whose helper runs the pinned image.** -/
theorem helper170Ans_img {F : Env3} {hp fw mx : Nat} (S : SubCalls65 F hp fw mx L12f.img170) :
    Helper170Ans F.toEnv.call hp :=
  helper170Ans_of S helperSpec170_img

/-! ### The frame to the challenge, and the composition, without `FwdSpec65` -/

/-- L12g's `frame_challenge` with `FwdSpec65` and the helper discharged. -/
theorem frame_challenge_img (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (dig : List Nat)
    (sig : Bytes) (Fr : Frame65 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (SC : SubCalls65 F hp fw mx L12f.img170)
    (hd : dig.length = 32) (hB : B.length = 38112) (hs : sig.length = 3309) (hsh : shape .l65 B = true)
    (hR : Rows) (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hR)
    (hg : goodN .l65 (fields .l65 sig) = true) :
    ∃ Bh Z0 Z1 Z2 Z3 Z4 : List Nat, Bh.length = 192 ∧
      (∀ r, r < 6 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k) ∧
      ZOk F.toEnv.cd 0 Z0 ∧ ZOk F.toEnv.cd 1 Z1 ∧ ZOk F.toEnv.cd 2 Z2 ∧ ZOk F.toEnv.cd 3 Z3 ∧ ZOk F.toEnv.cd 4 Z4 ∧
      Run F ⟨0, [], fun _ => 0, 0⟩ []
        ⟨2417, stC fw hp, writeMem (mstore (mstore (memD F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4) 64 25922) 16490 48) 18338
          ((MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).take 136),
          (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).length⟩
        (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)) :=
  frame_challenge F hp hh fw mx L12f.img170 B dig sig Fr SC fwdSpec65 (helper170Ans_img SC) hd hB hs hsh hR hn hg

/-- **`VerifierCallV` for ML-DSA-65** from `VerifierModel65S` with the helper image `img170` and `AcceptRest65`
    (`FwdSpec65` discharged by L12e). -/
theorem verifierCallV_img (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) (R : AcceptRest65 E v x y err a b) : VerifierCallV E v .l65 x y err a b :=
  verifierCallV_of_rest E v hp hh fw mx L12f.img170 M fwdSpec65 x y err a b R

theorem wire_frontend65_nistI (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (R : AcceptRest65 X.E v65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (hdef : (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend65_nistS X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx L12f.img170 M fwdSpec65 R
    hk256 pk key hpk hk digest sig D hs hv hdef

theorem wire_frontend65_soundI (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (R : AcceptRest65 X.E v65 x y err a b) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire_frontend65_soundS X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx L12f.img170 M fwdSpec65 R
    hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk hdef hacc

end L12h
