/- SPDX-License-Identifier: MIT
   L12h: the accepting path of the generic ML-DSA-65 verifier assembled.

   pc 0 -> 2417 is L12g's `frame_challenge` (with L12e/L12f discharged: `frame_challenge_img`); 2452 -> RETURN is
   `tail65`. Between them, pc 2417 -> 2452 (SampleInBall's filter loops, the refills of the SHAKE256 tape and the
   forward call on c in the forward kernel's 128-byte draw mode or its 2048-byte raw mode) is the hypothesis
   `ChalStage65`, a closed statement about the bytecode and the installed kernels. -/
import L12h.Tail

set_option autoImplicit false

namespace L12h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g

/-! ### nist-lean's answer on the accepting inputs -/

theorem wallet_core (x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hs : sig.length = 3309) (hsh : shape .l65 blob = true) (hR : Rows)
    (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hR) (hg : goodN .l65 (fields .l65 sig) = true) :
    walletCall .l65 (fips x y) blob digest sig err a b =
      ((sampleEvm .l65 (signs (shake256 (sig.take 48) (136 * y))) (draws (shake256 (sig.take 48) (136 * y)))).map
        fun c => walletCode (decide (sig.take 48 = shake256 (shake256 (msgE (decodeBlob .l65 blob).tr [] digest.val) 64 ++
          wE .l65 (decodeBlob .l65 blob) (fields .l65 sig) hR c err) 48))) := by
  unfold walletCall publicCore
  rw [show Level.l65.sigBytes = 3309 by decide, if_neg (by rw [hs]; decide), if_neg (by rw [hsh]; decide),
    if_pos hsh]
  unfold coreWith
  rw [← hints_eq] at hn
  have hct : Level.l65.ct = 48 := rfl
  have hsb : Level.l65.sigBytes = 3309 := rfl
  have hn' : goodPacked .l65 (fields .l65 sig) = true := by rw [packed_evm_eq, good_eq]; exact hg
  cases hc : sampleEvm .l65 (signs (shake256 (sig.take 48) (136 * y))) (draws (shake256 (sig.take 48) (136 * y))) with
  | none => simp [hs, hn, hn', fips, hct, hsb, hc]
  | some c => simp [hs, hn, hn', fips, hct, hsb, hc, exactCheck_eq]

/-! ### The memory at pc 2417 -/

/-- The memory at pc 2417 (`frame_challenge`). -/
def memC (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) : Nat → Nat :=
  writeMem (mstore (mstore (memD cd Bh Z0 Z1 Z2 Z3 Z4) 64 25922) 16490 48) 18338
    ((MLDSA.KS.Host.shakeK (ctIn cd)).take 136)

/-- The five answers of the forward kernel on z. -/
def zf (Z0 Z1 Z2 Z3 Z4 : List Nat) (j : Nat) : List Nat := [Z0, Z1, Z2, Z3, Z4].getD j []

theorem memC_D (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) (a : Nat) (h1 : 96 ≤ a) (h2 : a < 16490) :
    memC cd Bh Z0 Z1 Z2 Z3 Z4 a = memD cd Bh Z0 Z1 Z2 Z3 Z4 a := by
  unfold memC
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl h2),
    MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]

theorem memD_lo (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) (a : Nat) (h : a < 1090) :
    memD cd Bh Z0 Z1 Z2 Z3 Z4 a = memZ cd Bh a := by
  unfold memD
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega))]

theorem memD_z (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) (h0 : Z0.length = 3080) (h1 : Z1.length = 3080)
    (h2 : Z2.length = 3080) (h3 : Z3.length = 3080) (h4 : Z4.length = 3080) (j x : Nat) (hj : j < 5) (hx : x < 3080) :
    memD cd Bh Z0 Z1 Z2 Z3 Z4 (1090 + 3080 * j + x) = (zf Z0 Z1 Z2 Z3 Z4 j).getD x 0 := by
  have t : ∀ L : List Nat, L.length = 3080 → (L.take 3080).length = 3080 := fun L h => by rw [List.length_take]; omega
  unfold memD
  match j, hj with
  | 0, _ =>
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
      writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
      show 1090 + 3080 * 0 + x = 1090 + x by omega, writeMem_in _ _ _ _ (by rw [t _ h0]; exact hx),
      MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 1, _ =>
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
      writeMem_out _ _ _ _ (Or.inl (by omega)),
      show 1090 + 3080 * 1 + x = 4170 + x by omega, writeMem_in _ _ _ _ (by rw [t _ h1]; exact hx),
      MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 2, _ =>
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
      show 1090 + 3080 * 2 + x = 7250 + x by omega, writeMem_in _ _ _ _ (by rw [t _ h2]; exact hx),
      MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 3, _ =>
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)),
      show 1090 + 3080 * 3 + x = 10330 + x by omega, writeMem_in _ _ _ _ (by rw [t _ h3]; exact hx),
      MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 4, _ =>
    rw [show 1090 + 3080 * 4 + x = 13410 + x by omega, writeMem_in _ _ _ _ (by rw [t _ h4]; exact hx),
      MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl

theorem memZ_T (cd : Nat → UInt8) (Bh : List Nat) (a : Nat) (h : a < 898) : memZ cd Bh a = memT cd a := by
  unfold memZ
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl h)]

theorem memZ_hint (cd : Nat → UInt8) (Bh : List Nat) (hl : Bh.length = 192) (x : Nat) (hx : x < 192) :
    memZ cd Bh (898 + x) = Bh.getD x 0 := by
  unfold memZ
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_in _ _ _ _ (by rw [List.length_take]; omega),
    MLDSA.KS.Host.getD_take' _ _ _ _ hx]

theorem memT_lo (cd : Nat → UInt8) (a : Nat) (h1 : 96 ≤ a) (h2 : a < 898) :
    memT cd a = mstore (mstore (mstore M0 128 98) 224 0) 226 (cdword cd 36) a := by
  unfold memT
  rw [writeMem_out _ _ _ _ (Or.inl h2), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]

/-- The facts of pc 2452 from the memory at 2417 and the answer of the forward call on c. -/
theorem at2452_of (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 Z4 Bc : List Nat) (M' : Nat → Nat) (hBl : Bh.length = 192)
    (h0 : Z0.length = 3080) (h1 : Z1.length = 3080) (h2 : Z2.length = 3080) (h3 : Z3.length = 3080)
    (h4 : Z4.length = 3080)
    (hag : ∀ a, 96 ≤ a → a < 16490 → M' a = memC cd Bh Z0 Z1 Z2 Z3 Z4 a)
    (hcs : ∀ x, x < 3080 → M' (16490 + x) = Bc.getD x 0) :
    At2452 cd Bh (zf Z0 Z1 Z2 Z3 Z4) Bc M' := by
  have lo : ∀ a, 96 ≤ a → a < 898 → M' a = mstore (mstore (mstore M0 128 98) 224 0) 226 (cdword cd 36) a :=
    fun a h1 h2 => by
      rw [hag a h1 (by omega), memC_D _ _ _ _ _ _ _ a h1 (by omega), memD_lo _ _ _ _ _ _ _ a (by omega),
        memZ_T _ _ a h2, memT_lo _ a h1 h2]
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, hcs⟩
  · rw [wordAt_eq]
    have e : wordN 32 M' 128 = wordN 32 (mstore M0 128 98) 128 := by
      apply wordN_congr'
      intro t ht
      rw [lo _ (by omega) (by omega), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl (by omega)),
        MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl (by omega))]
    rw [e, ← wordAt_eq, rd_same]
  · rw [lo _ (by omega) (by omega), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl (by omega))]
    unfold mstore; simp
  · rw [lo _ (by omega) (by omega), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl (by omega))]
    unfold mstore; simp
  · intro i hi
    rw [lo _ (by omega) (by omega)]
    unfold mstore
    rw [if_pos (by omega), show 226 + 31 - (226 + i) = 31 - i by omega]
    unfold cdword
    rw [wordAt_eq, wordN_byte_loc _ 36 i (fun _ _ => UInt8.toNat_lt _) hi]
  · intro x hx
    rw [hag _ (by omega) (by omega), memC_D _ _ _ _ _ _ _ _ (by omega) (by omega),
      memD_lo _ _ _ _ _ _ _ _ (by omega), memZ_hint _ _ hBl x hx]
  · intro j x hj hx
    rw [hag _ (by omega) (by omega), memC_D _ _ _ _ _ _ _ _ (by omega) (by omega),
      memD_z _ _ _ _ _ _ _ h0 h1 h2 h3 h4 j x hj hx]


/-- The 48 bytes of c~ read by the helper are the first 48 bytes of the signature. -/
theorem ctIn_sig (cd : Nat → UInt8) (sig : Bytes) (hl : 48 ≤ sig.length) (SA : MLDSA.KS.Host.SigAt cd 38276 sig) :
    (ctIn cd).map UInt8.ofNat = sig.take 48 := by
  apply List.ext_getElem
  · simp [ctIn]; omega
  · intro i h1 h2
    simp only [ctIn, List.getElem_map, List.getElem_range, List.getElem_take]
    rw [MLDSA.KS.Host.ofNat_toNat, SA i (by simp [ctIn] at h1; omega), List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem (by simp [ctIn] at h1; omega)]
    rfl

/-! ### The challenge stage -/

/-- **The challenge stage of the accept path (hypothesis)**: a closed statement about the verifier's bytecode
    (`Frame65`) and its sub-calls running the installed helper and kernels (`SubCalls65` with the helper image
    `img170`). From pc 2417 (after the helper call on c~, `frame_challenge`), whenever nist-lean's SampleInBall on
    y blocks of SHAKE256(c~) gives c, the verifier reaches pc 2452 (after the forward call on c) with the forward
    kernel's answer Bc on c (contract `FwdOut65` on NTT(c)) at 16490 and returndata, and with the memory below
    16490 unchanged from 96 on. The deployed runtime does this through SampleInBall's filter loops (pc 3044..3800),
    the refills of the tape (pc 4151..4627, helper calls at 4906) and the forward call at pc 2451 in the forward
    kernel's 128-byte draw mode (first block) or its 2048-byte raw mode (after a refill). -/
def ChalStage65 (hp hh fw mx : Nat) : Prop :=
  ∀ (F : Env3) (I : List Nat), Frame65 F hp hh fw mx I → SubCalls65 F hp fw mx L12f.img170 →
  ∀ (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) (y : Nat) (c : Poly),
    sampleEvm .l65 (signs (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y))) = some c →
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run F ⟨2417, stC fw hp, memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4, (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).length⟩
        (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd))
        ⟨2452, [1, 0x442, 898, 132, hp, 258, 0x9584, 783, 128, 0xfdb52ce7, 0x24ad318], M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (16490 + x) = Bc.getD x 0) ∧
      ∀ a, 96 ≤ a → a < 16490 → M' a = memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4 a

/-- **The accepting run of the frame**, from pc 0 to RETURN, given the challenge stage. -/
theorem frame_accept (F : Env3) (hp hh fw mx : Nat) (B : Bytes) (digest : Digest) (sig : Bytes)
    (Fr : Frame65 F hp hh fw mx (verifyInput (B.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)))
    (SC : SubCalls65 F hp fw mx L12f.img170) (CS : ChalStage65 hp hh fw mx)
    (hB : B.length = 38112) (hs : sig.length = 3309) (hsh : shape .l65 B = true) (hk : KeyBound .l65 B)
    (hR : Rows) (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hR)
    (hg : goodN .l65 (fields .l65 sig) = true) (y : Nat) (c : Poly)
    (hc : sampleEvm .l65 (signs (shake256 (sig.take 48) (136 * y))) (draws (shake256 (sig.take 48) (136 * y))) = some c)
    (err : PhaseError) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ []
      (.ret (wbytes ((if sig.take 48 = shake256 (shake256 (msgE (decodeBlob .l65 B).tr [] digest.val) 64 ++
          wE .l65 (decodeBlob .l65 B) (fields .l65 sig) hR c err) 48 then 0x024ad318 else 0xffffffff) * 2^224))) := by
  have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
  obtain ⟨Bh, Z0, Z1, Z2, Z3, Z4, hBl, hBr, hO0, hO1, hO2, hO3, hO4, r⟩ :=
    frame_challenge_img F hp hh fw mx B _ sig Fr SC hd hB hs hsh hR hn hg
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd 38276 sig := by rw [Fr.cd]; exact sigAt_vi B _ hd hB sig
  have hct := ctIn_sig F.toEnv.cd sig (by omega) SA
  obtain ⟨M', Bc, rs, hC, hcs, hag⟩ := CS F _ Fr SC Bh Z0 Z1 Z2 Z3 Z4 y c (by rw [hct]; exact hc)
  have A := at2452_of F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4 Bc M' hBl hO0.1 hO1.1 hO2.1 hO3.1 hO4.1 hag hcs
  have hZ : ∀ j, j < 5 → ZOk F.toEnv.cd j (zf Z0 Z1 Z2 Z3 Z4 j) := by
    intro j hj
    match j, hj with
    | 0, _ => exact hO0
    | 1, _ => exact hO1
    | 2, _ => exact hO2
    | 3, _ => exact hO3
    | 4, _ => exact hO4
  have T := tail65 F hp hh fw mx Fr.code SC B digest.val sig digest.property hB hs Fr.cd hk Bh (zf Z0 Z1 Z2 Z3 Z4)
    Bc c M' A hZ hC hR hBr err [] Bc
  exact run_end (run_trans r rs) T

theorem reply_eq (P : Prop) [Decidable P] :
    replyOut (walletCode (decide P)) = some (wbytes ((if P then 0x024ad318 else 0xffffffff) * 2^224)) := by
  by_cases h : P
  · rw [if_pos h, decide_eq_true h]; rfl
  · rw [if_neg h, decide_eq_false h]; rfl

/-- **`AcceptRest65` from the bytecode model and the challenge stage.** -/
theorem acceptRest65_stage (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65S E v hp hh fw mx L12f.img170)
    (CS : ChalStage65 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) : AcceptRest65 E v x y err a b := by
  refine ⟨fun blob digest sig hb hs hsh hk hw hhs hg => ?_⟩
  obtain ⟨hR, hn⟩ := Option.isSome_iff_exists.mp hhs
  rw [wallet_core x y err a b blob digest sig hs hsh hR hn hg] at hw ⊢
  cases hc : sampleEvm .l65 (signs (shake256 (sig.take 48) (136 * y))) (draws (shake256 (sig.take 48) (136 * y))) with
  | none => rw [hc] at hw; simp at hw
  | some c =>
    simp only [Option.map_some, Option.bind_some]
    rw [reply_eq]
    have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
    have hI := vi_short (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) hd
      (by rw [List.length_map]; omega) (by rw [List.length_map]; omega)
    exact call_of_endS M _ hI (.ret _) trivial
      (fun F Fr SC => frame_accept F hp hh fw mx blob digest sig Fr SC CS (shape_len blob hsh) hs hsh hk hR hn hg y c
        hc err)

/-- **`VerifierCallV` for ML-DSA-65** from the bytecode model `VerifierModel65S` (helper image `img170`) and the
    challenge stage `ChalStage65`; no accept hypothesis. -/
theorem verifierCallV_stage (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65S E v hp hh fw mx L12f.img170)
    (CS : ChalStage65 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCallV E v .l65 x y err a b :=
  verifierCallV_img E v hp hh fw mx M x y err a b (acceptRest65_stage E v hp hh fw mx M CS x y err a b)

theorem wire_frontend65_nistC (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (CS : ChalStage65 hp hh fw mx) (hk256 : ∀ l, X.keccak l < 2^256)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 (fips x y) pk = some key)
    (digest : Digest) (sig : Bytes) (D : VerifyCall X.E (Wire.encode .l65 (fips x y) pk key explicitPlan) digest sig)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (hdef : (verifyNoble .l65 (fips x y) pk digest.val sig []).isSome = true) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat)))) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk digest.val sig [] = some true :=
  wire_frontend65_nistI X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (acceptRest65_stage X.E v65 hp hh fw mx M CS x y err a b) hk256 pk key hpk hk digest sig D hs hv hdef

theorem wire_frontend65_soundC (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (err : PhaseError) (a b : Nat)
    (hp hh fw mx : Nat) (M : VerifierModel65S X.E v65 hp hh fw mx L12f.img170)
    (CS : ChalStage65 hp hh fw mx) (hk256 : ∀ l, X.keccak l < 2^256)
    (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hs : sig.length < 2^32) (hv : v65 ≠ 0)
    (p : Level) (pk : Bytes) (key : Key) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hdef : (walletCall .l65 (fips x y) (serialize key) digest sig err a b).isSome = true)
    (hacc : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret (acceptOut (X.keccak ((serialize key).map UInt8.toNat))))) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true ∨
      ∃ B : List Nat, B ≠ (serialize key).map UInt8.toNat ∧ X.keccak B = X.keccak ((serialize key).map UInt8.toNat) :=
  wire_frontend65_soundI X v44 v65 v87 h44 h65 h87 C S mem rds buf x y err a b hp hh fw mx M
    (acceptRest65_stage X.E v65 hp hh fw mx M CS x y err a b) hk256 wire digest sig D hlen hhead hs hv p pk key hpk hk
    hdef hacc

end L12h
