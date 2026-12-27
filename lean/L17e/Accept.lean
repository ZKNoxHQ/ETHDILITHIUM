/- SPDX-License-Identifier: MIT
   L17e: the accepting path of the generic ML-DSA-44 verifier assembled (the ML-DSA-44 instance of L12h/Accept.lean).

   pc 0 → 1969 is `frame_challenge` (helper image `img170`); 2004 → RETURN is `tail44`. Between them, pc 1969 → 2004
   (SampleInBall's filter loops, the refills of the SHAKE256 tape and the forward call on c) is `ChalStage44`, a
   closed statement about the bytecode and the installed kernels, proved in L17e/Stage.lean. -/
import L17e.Tail
set_option autoImplicit false

namespace L17e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire
open MLDSA.KS.Q (cdOfL)
open L12 (vi_short)
open L12b (KeyBound)
open L12g (FwdOut65 M0 VerifierCallV)
open L12h (wordN_congr' wordN_byte_loc reply_eq)
open L17a (Frame44 VCode44 VerifierAccept44V)

/-! ### nist-lean's answer on the accepting inputs -/

theorem wallet_core (x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hs : sig.length = 2420) (hsh : shape .l44 blob = true) (hR : Rows)
    (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hR) (hg : goodN .l44 (fields .l44 sig) = true) :
    walletCall .l44 (fips x y) blob digest sig err a b =
      ((sampleEvm .l44 (signs (shake256 (sig.take 32) (136 * y))) (draws (shake256 (sig.take 32) (136 * y)))).map
        fun c => walletCode (decide (sig.take 32 = shake256 (shake256 (msgE (decodeBlob .l44 blob).tr [] digest.val) 64 ++
          wE .l44 (decodeBlob .l44 blob) (fields .l44 sig) hR c err) 32))) := by
  unfold walletCall publicCore
  rw [show Level.l44.sigBytes = 2420 by decide, if_neg (by rw [hs]; decide), if_neg (by rw [hsh]; decide),
    if_pos hsh]
  unfold coreWith
  rw [← hints_eq] at hn
  have hct : Level.l44.ct = 32 := rfl
  have hsb : Level.l44.sigBytes = 2420 := rfl
  have hn' : goodPacked .l44 (fields .l44 sig) = true := by rw [packed_evm_eq, good_eq]; exact hg
  cases hc : sampleEvm .l44 (signs (shake256 (sig.take 32) (136 * y))) (draws (shake256 (sig.take 32) (136 * y))) with
  | none => simp [hs, hn, hn', fips, hct, hsb, hc]
  | some c => simp [hs, hn, hn', fips, hct, hsb, hc, exactCheck_eq]

/-! ### The memory at pc 1969 -/

/-- The memory at pc 1969 (`frame_challenge`). -/
def memC (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 : List Nat) : Nat → Nat :=
  writeMem (mstore (mstore (memD cd Bh Z0 Z1 Z2 Z3) 64 21794) 13410 32) 15258
    ((MLDSA.KS.Host.shakeK (ctIn cd)).take 136)

/-- The four answers of the forward kernel on z. -/
def zf (Z0 Z1 Z2 Z3 : List Nat) (j : Nat) : List Nat := [Z0, Z1, Z2, Z3].getD j []

theorem memC_D (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 : List Nat) (a : Nat) (h1 : 96 ≤ a) (h2 : a < 13410) :
    memC cd Bh Z0 Z1 Z2 Z3 a = memD cd Bh Z0 Z1 Z2 Z3 a := by
  unfold memC
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl h2),
    MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]

theorem memD_lo (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 : List Nat) (a : Nat) (h : a < 1090) :
    memD cd Bh Z0 Z1 Z2 Z3 a = memZ cd Bh a := by
  unfold memD
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega))]

theorem memD_z (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 : List Nat) (h0 : Z0.length = 3080) (h1 : Z1.length = 3080)
    (h2 : Z2.length = 3080) (h3 : Z3.length = 3080) (j x : Nat) (hj : j < 4) (hx : x < 3080) :
    memD cd Bh Z0 Z1 Z2 Z3 (1090 + 3080 * j + x) = (zf Z0 Z1 Z2 Z3 j).getD x 0 := by
  have t : ∀ L : List Nat, L.length = 3080 → (L.take 3080).length = 3080 := fun L h => by rw [List.length_take]; omega
  unfold memD
  match j, hj with
  | 0, _ =>
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
      writeMem_out _ _ _ _ (Or.inl (by omega)),
      show 1090 + 3080 * 0 + x = 1090 + x by omega, writeMem_in _ _ _ _ (by rw [t _ h0]; exact hx),
      MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 1, _ =>
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
      show 1090 + 3080 * 1 + x = 4170 + x by omega, writeMem_in _ _ _ _ (by rw [t _ h1]; exact hx),
      MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 2, _ =>
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)),
      show 1090 + 3080 * 2 + x = 7250 + x by omega, writeMem_in _ _ _ _ (by rw [t _ h2]; exact hx),
      MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  | 3, _ =>
    rw [show 1090 + 3080 * 3 + x = 10330 + x by omega, writeMem_in _ _ _ _ (by rw [t _ h3]; exact hx),
      MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl

theorem memZ_T (cd : Nat → UInt8) (Bh : List Nat) (a : Nat) (h : a < 962) : memZ cd Bh a = memT cd a := by
  unfold memZ
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl h)]

theorem memZ_hint (cd : Nat → UInt8) (Bh : List Nat) (hl : Bh.length = 128) (x : Nat) (hx : x < 128) :
    memZ cd Bh (962 + x) = Bh.getD x 0 := by
  unfold memZ
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_in _ _ _ _ (by rw [List.length_take]; omega),
    MLDSA.KS.Host.getD_take' _ _ _ _ hx]

theorem memT_lo (cd : Nat → UInt8) (a : Nat) (h1 : 96 ≤ a) (h2 : a < 962) :
    memT cd a = mstore (mstore (mstore M0 128 98) 224 0) 226 (cdword cd 36) a := by
  unfold memT
  rw [writeMem_out _ _ _ _ (Or.inl h2), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]

/-- The facts of pc 2004 from the memory at 1969 and the answer of the forward call on c. -/
theorem at2004_of (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 Bc : List Nat) (M' : Nat → Nat) (hBl : Bh.length = 128)
    (h0 : Z0.length = 3080) (h1 : Z1.length = 3080) (h2 : Z2.length = 3080) (h3 : Z3.length = 3080)
    (hag : ∀ a, 96 ≤ a → a < 13410 → M' a = memC cd Bh Z0 Z1 Z2 Z3 a)
    (hcs : ∀ x, x < 3080 → M' (13410 + x) = Bc.getD x 0) :
    At2004 cd Bh (zf Z0 Z1 Z2 Z3) Bc M' := by
  have lo : ∀ a, 96 ≤ a → a < 962 → M' a = mstore (mstore (mstore M0 128 98) 224 0) 226 (cdword cd 36) a :=
    fun a h1 h2 => by
      rw [hag a h1 (by omega), memC_D _ _ _ _ _ _ a h1 (by omega), memD_lo _ _ _ _ _ _ a (by omega),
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
    rw [hag _ (by omega) (by omega), memC_D _ _ _ _ _ _ _ (by omega) (by omega),
      memD_lo _ _ _ _ _ _ _ (by omega), memZ_hint _ _ hBl x hx]
  · intro j x hj hx
    rw [hag _ (by omega) (by omega), memC_D _ _ _ _ _ _ _ (by omega) (by omega),
      memD_z _ _ _ _ _ _ h0 h1 h2 h3 j x hj hx]

/-- The 32 bytes of c~ read by the helper are the first 32 bytes of the signature. -/
theorem ctIn_sig (cd : Nat → UInt8) (sig : Bytes) (hl : 32 ≤ sig.length) (SA : MLDSA.KS.Host.SigAt cd 21380 sig) :
    (ctIn cd).map UInt8.ofNat = sig.take 32 := by
  apply List.ext_getElem
  · simp [ctIn]; omega
  · intro i h1 h2
    simp only [ctIn, List.getElem_map, List.getElem_range, List.getElem_take]
    rw [MLDSA.KS.Host.ofNat_toNat, SA i (by simp [ctIn] at h1; omega), List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem (by simp [ctIn] at h1; omega)]
    rfl

/-! ### The challenge stage -/

/-- **The challenge stage of the accept path**: from pc 1969 (after the helper call on c~, `frame_challenge`),
    whenever nist-lean's SampleInBall on y blocks of SHAKE256(c~) gives c, the verifier reaches pc 2004 (after the
    forward call on c) with the forward kernel's answer Bc on c (contract `FwdOut65` on NTT(c)) at 13410 and in
    returndata, and with the memory below 13410 unchanged from 96 on. Proved in L17e/Stage.lean. -/
def ChalStage44 (hp hh fw mx : Nat) : Prop :=
  ∀ (F : Env3) (I : List Nat), Frame44 F hp hh fw mx I → SubCalls44 F hp fw mx L12f.img170 →
  ∀ (Bh Z0 Z1 Z2 Z3 : List Nat) (y : Nat) (c : Poly),
    sampleEvm .l44 (signs (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y))) = some c →
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run F ⟨1969, stC fw hp, memC F.toEnv.cd Bh Z0 Z1 Z2 Z3, (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).length⟩
        (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd))
        ⟨2004, [1, 0x442, 962, 132, hp, 258, 0x5384, 783, 128, 0xfdb52ce7, 0x24ad318], M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (13410 + x) = Bc.getD x 0) ∧
      ∀ a, 96 ≤ a → a < 13410 → M' a = memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 a

/-- **The accepting run of the frame**, from pc 0 to RETURN, given the challenge stage. -/
theorem frame_accept (F : Env3) (hp hh fw mx : Nat) (B : Bytes) (digest : Digest) (sig : Bytes)
    (Fr : Frame44 F hp hh fw mx (verifyInput (B.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)))
    (SC : SubCalls44 F hp fw mx L12f.img170) (CS : ChalStage44 hp hh fw mx)
    (hB : B.length = 21216) (hs : sig.length = 2420) (hsh : shape .l44 B = true) (hk : KeyBound .l44 B)
    (hR : Rows) (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hR)
    (hg : goodN .l44 (fields .l44 sig) = true) (y : Nat) (c : Poly)
    (hc : sampleEvm .l44 (signs (shake256 (sig.take 32) (136 * y))) (draws (shake256 (sig.take 32) (136 * y))) = some c)
    (err : PhaseError) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ []
      (.ret (wbytes ((if sig.take 32 = shake256 (shake256 (msgE (decodeBlob .l44 B).tr [] digest.val) 64 ++
          wE .l44 (decodeBlob .l44 B) (fields .l44 sig) hR c err) 32 then 0x024ad318 else 0xffffffff) * 2^224))) := by
  have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
  obtain ⟨Bh, Z0, Z1, Z2, Z3, hBl, hBr, hO0, hO1, hO2, hO3, r⟩ :=
    frame_challenge F hp hh fw mx L12f.img170 B _ sig Fr SC (helper170Ans_img SC) hd hB hs hsh hR hn hg
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd 21380 sig := by rw [Fr.cd]; exact sigAt_vi B _ hd hB sig
  have hct := ctIn_sig F.toEnv.cd sig (by omega) SA
  obtain ⟨M', Bc, rs, hC, hcs, hag⟩ := CS F _ Fr SC Bh Z0 Z1 Z2 Z3 y c (by rw [hct]; exact hc)
  have A := at2004_of F.toEnv.cd Bh Z0 Z1 Z2 Z3 Bc M' hBl hO0.1 hO1.1 hO2.1 hO3.1 hag hcs
  have hZ : ∀ j, j < 4 → ZOk F.toEnv.cd j (zf Z0 Z1 Z2 Z3 j) := by
    intro j hj
    match j, hj with
    | 0, _ => exact hO0
    | 1, _ => exact hO1
    | 2, _ => exact hO2
    | 3, _ => exact hO3
  have T := tail44 F hp hh fw mx Fr.code SC B digest.val sig digest.property hB hs Fr.cd hk Bh (zf Z0 Z1 Z2 Z3)
    Bc c M' A hZ hC hR hBr err [] Bc
  exact run_end (run_trans r rs) T

/-- **`VerifierAccept44V` from the bytecode model and the challenge stage.** -/
theorem verifierAccept44V_stage (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel44S E v hp hh fw mx L12f.img170)
    (CS : ChalStage44 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierAccept44V E v x y err a b := by
  refine ⟨fun blob digest sig hb hs hsh hk hw => ?_⟩
  cases hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) with
  | none => exact verifier_early E v hp hh fw mx _ M x y err a b blob digest sig hb hs hsh (.inl hn)
  | some hR =>
    cases hg : goodN .l44 (fields .l44 sig) with
    | false => exact verifier_early E v hp hh fw mx _ M x y err a b blob digest sig hb hs hsh (.inr hg)
    | true =>
      rw [wallet_core x y err a b blob digest sig hs hsh hR hn hg] at hw ⊢
      cases hc : sampleEvm .l44 (signs (shake256 (sig.take 32) (136 * y))) (draws (shake256 (sig.take 32) (136 * y))) with
      | none => rw [hc] at hw; simp at hw
      | some c =>
        simp only [Option.map_some, Option.bind_some]
        rw [reply_eq]
        have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
        have hI := vi_short (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) hd
          (by rw [List.length_map]; omega) (by rw [List.length_map]; omega)
        exact call_of_endS M _ hI (.ret _) trivial
          (fun F Fr SC => frame_accept F hp hh fw mx blob digest sig Fr SC CS (shape_len blob hsh) hs hsh hk hR hn hg
            y c hc err)

/-- **`VerifierCallV` for ML-DSA-44** from the bytecode model `VerifierModel44S` (helper image `img170`) and the
    challenge stage. -/
theorem verifierCallV44_stage (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel44S E v hp hh fw mx L12f.img170)
    (CS : ChalStage44 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCallV E v .l44 x y err a b :=
  L17a.verifierCallV44_of E v hp hh fw mx M.toModel x y err a b (verifierAccept44V_stage E v hp hh fw mx M CS x y err a b)

end L17e
