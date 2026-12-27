/- SPDX-License-Identifier: MIT
   L17f: the accepting path of the generic ML-DSA-87 verifier assembled.

   pc 0 -> 3458 is `frame_challenge87`; 3493 -> RETURN is `tail87`. Between them, pc 3458 -> 3493 (SampleInBall's
   filter loops, the refills of the SHAKE256 tape and the forward call on c in the forward kernel's 128-byte draw
   mode or its 2048-byte raw mode) is `ChalStage87`, a closed statement about the bytecode and the installed kernels
   (proved in L17f.Chal). -/
import L17f.TailRun
import L12h.Accept

set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L17b
open L12 (vi_short)
open L12g (FwdOut65 VerifierCallV)
open L12b (KeyBound)

/-! ### nist-lean's answer on the accepting inputs -/

theorem wallet_core87 (x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hs : sig.length = 4627) (hsh : shape .l87 blob = true) (hR : Rows)
    (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hR) (hg : goodN .l87 (fields .l87 sig) = true) :
    walletCall .l87 (fips x y) blob digest sig err a b =
      ((sampleEvm .l87 (signs (shake256 (sig.take 64) (136 * y))) (draws (shake256 (sig.take 64) (136 * y)))).map
        fun c => walletCode (decide (sig.take 64 = shake256 (shake256 (msgE (decodeBlob .l87 blob).tr [] digest.val) 64 ++
          wE .l87 (decodeBlob .l87 blob) (fields .l87 sig) hR c err) 64))) := by
  unfold walletCall publicCore
  rw [show Level.l87.sigBytes = 4627 by decide, if_neg (by rw [hs]; decide), if_neg (by rw [hsh]; decide),
    if_pos hsh]
  unfold coreWith
  rw [← hints_eq] at hn
  have hct : Level.l87.ct = 64 := rfl
  have hsb : Level.l87.sigBytes = 4627 := rfl
  have hn' : goodPacked .l87 (fields .l87 sig) = true := by rw [packed_evm_eq, good_eq]; exact hg
  cases hc : sampleEvm .l87 (signs (shake256 (sig.take 64) (136 * y))) (draws (shake256 (sig.take 64) (136 * y))) with
  | none => simp [hs, hn, hn', fips, hct, hsb, hc]
  | some c => simp [hs, hn, hn', fips, hct, hsb, hc, exactCheck_eq]

/-! ### The memory at pc 3458 -/

theorem memK_z (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) (hZ : ∀ j, j < 7 → (Z j).length = 3080) :
    ∀ k, k ≤ 7 → ∀ j x, j < k → x < 3080 → memK cd B Z k (1346 + 3080 * j + x) = (Z j).getD x 0
  | 0, _, _, _, hj, _ => absurd hj (Nat.not_lt_zero _)
  | k + 1, hk, j, x, hj, hx => by
    show writeMem (memK cd B Z k) (1346 + 3080 * k) ((Z k).take 3080) _ = _
    have tl : ((Z k).take 3080).length = 3080 := by simp [hZ k (by omega)]
    by_cases h : j = k
    · subst h
      rw [writeMem_in _ _ _ _ (by rw [tl]; exact hx), MLDSA.KS.Host.getD_take' _ _ _ _ hx]
    · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), memK_z cd B Z hZ k (by omega) j x (by omega) hx]

theorem memK_lo (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) :
    ∀ k a, a < 1346 → memK cd B Z k a = memZ87 cd B a
  | 0, _, _ => rfl
  | k + 1, a, ha => by
    show writeMem (memK cd B Z k) (1346 + 3080 * k) ((Z k).take 3080) a = _
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), memK_lo cd B Z k a ha]

theorem memC87_D (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) (T : List Nat) (a : Nat) (h1 : 96 ≤ a)
    (h2 : a < 22906) : memC87 cd B Z T a = memD87 cd B Z a := by
  unfold memC87
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl h2),
    MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]

theorem memZ87_T (cd : Nat → UInt8) (B : List Nat) (a : Nat) (h : a < 1090) : memZ87 cd B a = memT87 cd a := by
  unfold memZ87
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl h)]

theorem memZ87_hint (cd : Nat → UInt8) (B : List Nat) (hl : B.length = 256) (x : Nat) (hx : x < 256) :
    memZ87 cd B (1090 + x) = B.getD x 0 := by
  unfold memZ87
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_in _ _ _ _ (by rw [List.length_take]; omega),
    MLDSA.KS.Host.getD_take' _ _ _ _ hx]

theorem memT87_lo (cd : Nat → UInt8) (a : Nat) (h1 : 96 ≤ a) (h2 : a < 1090) :
    memT87 cd a = mstore (mstore (mstore L12g.M0 128 98) 224 0) 226 (cdword cd 36) a := by
  unfold memT87
  rw [writeMem_out _ _ _ _ (Or.inl h2), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]

/-- The facts of pc 3493 from the memory at 3458 and the answer of the forward call on c. -/
theorem at3493_of (cd : Nat → UInt8) (Bh : List Nat) (Z : Nat → List Nat) (T Bc : List Nat) (M' : Nat → Nat)
    (hBl : Bh.length = 256) (hZl : ∀ j, j < 7 → (Z j).length = 3080)
    (hag : ∀ a, 96 ≤ a → a < 22906 → M' a = memC87 cd Bh Z T a)
    (hcs : ∀ x, x < 3080 → M' (22906 + x) = Bc.getD x 0) :
    At3493 cd Bh Z Bc M' := by
  have lo : ∀ a, 96 ≤ a → a < 1090 → M' a = mstore (mstore (mstore L12g.M0 128 98) 224 0) 226 (cdword cd 36) a :=
    fun a h1 h2 => by
      rw [hag a h1 (by omega), memC87_D _ _ _ _ a h1 (by omega), ← memK_7, memK_lo _ _ _ _ a (by omega),
        memZ87_T _ _ a h2, memT87_lo _ a h1 h2]
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, hcs⟩
  · rw [wordAt_eq]
    have e : wordN 32 M' 128 = wordN 32 (mstore L12g.M0 128 98) 128 := by
      apply L12h.wordN_congr'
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
    rw [wordAt_eq, L12h.wordN_byte_loc _ 36 i (fun _ _ => UInt8.toNat_lt _) hi]
  · intro x hx
    rw [hag _ (by omega) (by omega), memC87_D _ _ _ _ _ (by omega) (by omega), ← memK_7,
      memK_lo _ _ _ _ _ (by omega), memZ87_hint _ _ hBl x hx]
  · intro j x hj hx
    rw [hag _ (by omega) (by omega), memC87_D _ _ _ _ _ (by omega) (by omega), ← memK_7,
      memK_z _ _ _ hZl 7 (Nat.le_refl _) j x hj hx]

/-- The 64 bytes of c~ read by the helper are the first 64 bytes of the signature. -/
theorem ctIn87_sig (cd : Nat → UInt8) (sig : Bytes) (hl : 64 ≤ sig.length) (SA : MLDSA.KS.Host.SigAt cd 67844 sig) :
    (ctIn87 cd).map UInt8.ofNat = sig.take 64 := by
  apply List.ext_getElem
  · simp [ctIn87]; omega
  · intro i h1 h2
    simp only [ctIn87, List.getElem_map, List.getElem_range, List.getElem_take]
    rw [MLDSA.KS.Host.ofNat_toNat, SA i (by simp [ctIn87] at h1; omega), List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem (by simp [ctIn87] at h1; omega)]
    rfl

/-! ### The challenge stage -/

/-- **The challenge stage of the accept path**: a closed statement about the verifier's bytecode (`Frame87`) and
    its sub-calls running the installed helper and kernels (`SubCalls87` with the helper image `img170`). From pc
    3458 (after the helper call on c~), whenever nist-lean's SampleInBall on y blocks of SHAKE256(c~) gives c, the
    verifier reaches pc 3493 (after the forward call on c) with the forward kernel's answer Bc on c (contract
    `FwdOut65` on NTT(c)) at 22906 and returndata, and with the memory below 22906 unchanged from 96 on. -/
def ChalStage87 (hp hh fw mx : Nat) : Prop :=
  ∀ (F : Env3) (I : List Nat), Frame87 F hp hh fw mx I → SubCalls87 F hp fw mx L12f.img170 →
  ∀ (Bh : List Nat) (Z : Nat → List Nat) (y : Nat) (c : Poly),
    sampleEvm .l87 (signs (shake256 ((ctIn87 F.toEnv.cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn87 F.toEnv.cd).map UInt8.ofNat) (136 * y))) = some c →
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run F ⟨3458, stC87 fw hp, memC87 F.toEnv.cd Bh Z (MLDSA.KS.Host.shakeK (ctIn87 F.toEnv.cd)),
          (MLDSA.KS.Host.shakeK (ctIn87 F.toEnv.cd)).length⟩
        (MLDSA.KS.Host.shakeK (ctIn87 F.toEnv.cd))
        ⟨3493, [1, 0x542, 0x442, 132, hp, 258, 0x10904, 786, 128, 0xfdb52ce7, 0x24ad318], M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (22906 + x) = Bc.getD x 0) ∧
      ∀ a, 96 ≤ a → a < 22906 →
        M' a = memC87 F.toEnv.cd Bh Z (MLDSA.KS.Host.shakeK (ctIn87 F.toEnv.cd)) a

/-- **The accepting run of the frame**, from pc 0 to RETURN, given the challenge stage. -/
theorem frame_accept87 (F : Env3) (hp hh fw mx : Nat) (B : Bytes) (digest : Digest) (sig : Bytes)
    (Fr : Frame87 F hp hh fw mx (verifyInput (B.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)))
    (SC : SubCalls87 F hp fw mx L12f.img170) (CS : ChalStage87 hp hh fw mx)
    (hB : B.length = 67680) (hs : sig.length = 4627) (hsh : shape .l87 B = true) (hk : KeyBound .l87 B)
    (hR : Rows) (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hR)
    (hg : goodN .l87 (fields .l87 sig) = true) (y : Nat) (c : Poly)
    (hc : sampleEvm .l87 (signs (shake256 (sig.take 64) (136 * y))) (draws (shake256 (sig.take 64) (136 * y))) = some c)
    (err : PhaseError) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ []
      (.ret (wbytes ((if sig.take 64 = shake256 (shake256 (msgE (decodeBlob .l87 B).tr [] digest.val) 64 ++
          wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err) 64 then 0x024ad318 else 0xffffffff) * 2^224))) := by
  have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
  obtain ⟨Bh, Z, hBl, hBr, hZ, r⟩ := frame_challenge87 F hp hh fw mx B _ sig Fr SC hd hB hs hsh hR hn hg
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd 67844 sig := by rw [Fr.cd]; exact sigAt_vi87 B _ hd hB sig
  have hct := ctIn87_sig F.toEnv.cd sig (by omega) SA
  obtain ⟨M', Bc, rs, hC, hcs, hag⟩ := CS F _ Fr SC Bh Z y c (by rw [hct]; exact hc)
  have A := at3493_of F.toEnv.cd Bh Z _ Bc M' hBl (fun j hj => (hZ j hj).1) hag hcs
  have T := tail87 F hp hh fw mx Fr.code SC B digest.val sig digest.property hB hs Fr.cd hk Bh Z Bc c M' A hZ hC hR
    hBr err [] Bc
  exact run_end (run_trans r rs) T

/-- **`VerifierAccept87V` from the bytecode model and the challenge stage.** -/
theorem accept87_stage (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel87S E v hp hh fw mx L12f.img170)
    (CS : ChalStage87 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierAccept87V E v x y err a b := by
  refine ⟨fun blob digest sig hb hs hsh hk hw => ?_⟩
  by_cases hbad : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = none ∨ goodN .l87 (fields .l87 sig) = false
  · exact verifier_early87 E v hp hh fw mx _ M x y err a b blob digest sig hb hs hsh hbad
  obtain ⟨hR, hn⟩ : ∃ hR, hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hR := by
    cases h : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) with
    | none => exact absurd (Or.inl h) hbad
    | some hR => exact ⟨hR, rfl⟩
  have hg : goodN .l87 (fields .l87 sig) = true := by
    cases h : goodN .l87 (fields .l87 sig) with
    | false => exact absurd (Or.inr h) hbad
    | true => rfl
  rw [wallet_core87 x y err a b blob digest sig hs hsh hR hn hg] at hw ⊢
  cases hc : sampleEvm .l87 (signs (shake256 (sig.take 64) (136 * y))) (draws (shake256 (sig.take 64) (136 * y))) with
  | none => rw [hc] at hw; simp at hw
  | some c =>
    simp only [Option.map_some, Option.bind_some]
    rw [L12h.reply_eq]
    have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
    have hI := vi_short (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) hd
      (by rw [List.length_map]; omega) (by rw [List.length_map]; omega)
    exact call_of_endS87 M _ hI (.ret _) trivial
      (fun F Fr SC => frame_accept87 F hp hh fw mx blob digest sig Fr SC CS (shape_len87 blob hsh) hs hsh hk hR hn hg
        y c hc err)

/-- **`VerifierCallV` for ML-DSA-87** from the bytecode model `VerifierModel87S` (helper image `img170`) and the
    challenge stage `ChalStage87`. -/
theorem verifierCallV87_stage (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel87S E v hp hh fw mx L12f.img170)
    (CS : ChalStage87 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCallV E v .l87 x y err a b :=
  verifierCallV87_of E v hp hh fw mx M.toModel x y err a b (accept87_stage E v hp hh fw mx M CS x y err a b)

end L17f
