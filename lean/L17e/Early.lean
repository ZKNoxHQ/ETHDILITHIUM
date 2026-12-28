/- SPDX-License-Identifier: MIT
   L17e: the accept path of the generic ML-DSA-44 verifier up to the challenge seed (the ML-DSA-44 instance of
   L12g/Early.lean and L12g/Chain.lean).

   From pc 0 of a frame of the verifier on `verifyInput blob digest sig` (2420-byte signature, 21216-byte key of the
   right shape), L17a's pieces (ABI decoding, `_validate`) and L17e/PathsG.lean (header check passed, transcript,
   `decode`) run to the hint call of the forward kernel and then to each of the four forward calls on the response
   polynomials. The inputs of these calls are bytes of the signature (`hintIn44`, `polyIn44`):
   * `to_hint`: pc 0 → after the hint call (116 bytes, answer at 962);
   * `hint_to_z1`, `z_step2` .. `z_step4`: the next forward call (582 bytes) after an answer of 128 / 3080 bytes;
   * `hint_bad`, `z_bad1` .. `z_bad4`: an answer `wordBytes 1` (the kernel's rejection word) makes the frame
     return the failure word;
   * `z_dec`: after the fourth 3080-byte answer, the helper call on c~ (32 bytes), up to pc 1969. -/
import L17e.PathsG
import L17e.Sub
import L17a.Reject44
import L12g.Chain
set_option autoImplicit false

namespace L17e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q
open L12 (wxor_eq_zero vi_word)
open L12g (rm_wm_out rm_wm_in rm_wm_same rm_mstore_out vi_sig M0 w64 wb1_len fail_ret failW)
open L17a (Frame44 VCode44 abi44 gGo gVal wsub_eq44)

/-- The input of the hint call: bytes 2304 .. 2419 of the signature (the last 32 bytes of z, then h). -/
def hintIn44 (cd : Nat → UInt8) (sg : Nat) : List Nat := (List.range 116).map fun i => (cd (sg + 2304 + i)).toNat

/-- The input of the forward call on response polynomial j: bytes 26 + 576 j .. 607 + 576 j of the signature
    (six bytes, then the 576 bytes of z_j). -/
def polyIn44 (cd : Nat → UInt8) (sg j : Nat) : List Nat :=
  (List.range 582).map fun i => (cd (sg + 26 + 576 * j + i)).toNat

theorem hintIn44_len (cd : Nat → UInt8) (sg : Nat) : (hintIn44 cd sg).length = 116 := by simp [hintIn44]
theorem polyIn44_len (cd : Nat → UInt8) (sg j : Nat) : (polyIn44 cd sg j).length = 582 := by simp [polyIn44]

/-- The memory after the transcript setup of `verify` and `decode`'s copy of the hint section. -/
def memT (cd : Nat → UInt8) : Nat → Nat :=
  writeMem (mstore (mstore (mstore (mstore M0 128 98) 224 0) 226 (cdword cd 36)) 64 258) 962 (hintIn44 cd 21380)

/-- The stack after the hint call. -/
def stH (fw hp : Nat) : List Nat :=
  [1, 21380, fw, 1090, 0x796, 0, fw, 1090, 962, 132, hp, 258, 21380, 783, 128, 0xfdb52ce7, 0x24ad318]

/-- **From pc 0 to the answer of the hint call.** -/
theorem to_hint (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (dig : List Nat) (sig : Bytes)
    (Fr : Frame44 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (hd : dig.length = 32) (hB : B.length = 21216) (hs : sig.length = 2420) (hsh : shape .l44 B = true)
    (out : List Nat) (hc : F.toEnv.call fw (hintIn44 F.toEnv.cd 21380) = some out) :
    Run F ⟨0, [], fun _ => 0, 0⟩ [] ⟨1647, stH fw hp, writeMem (memT F.toEnv.cd) 962 (out.take 128), out.length⟩ out := by
  have hbl : (B.map UInt8.toNat).length = 21216 := by rw [List.length_map, hB]
  have hsl : (sig.map UInt8.toNat).length = 2420 := by rw [List.length_map, hs]
  have r := run_trans (abi44 F hp hh fw mx _ dig _ Fr hd (by omega) (by omega) [] (fun _ => 0) 0 [])
    (gGo F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by rw [hsl]; decide))
  rw [hbl] at r
  have r2 := run_trans r (gVal F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _
    (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl) (wsub_eq44 _ rfl))
  have hw : ∀ k, k + 32 ≤ 21216 → cdword F.toEnv.cd (132 + k) = blobWord B k := by
    intro k hk; rw [Fr.cd]; exact vi_word dig _ hd B k (by omega)
  have hshape := hsh
  unfold shape at hshape
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at hshape
  have hall : ∀ i, i < 20 → cdword F.toEnv.cd (132 + 1056 * i) = 32 := by
    intro i hi; rw [hw _ (by omega)]; exact hshape.1.2 i hi
  have htr : cdword F.toEnv.cd (132 + 1056 * 20) = 64 := by rw [hw _ (by omega)]; exact hshape.2
  have r3 := run_trans r2 (gHdrOk F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by decide) (by
    rw [(hall 0 (by decide) : cdword F.toEnv.cd 132 = 32), (hall 1 (by decide) : cdword F.toEnv.cd 0x4a4 = 32),
      (hall 2 (by decide) : cdword F.toEnv.cd 0x8c4 = 32), (hall 3 (by decide) : cdword F.toEnv.cd 0xce4 = 32),
      (hall 4 (by decide) : cdword F.toEnv.cd 0x1104 = 32), (hall 5 (by decide) : cdword F.toEnv.cd 0x1524 = 32),
      (hall 6 (by decide) : cdword F.toEnv.cd 0x1944 = 32), (hall 7 (by decide) : cdword F.toEnv.cd 0x1d64 = 32),
      (hall 8 (by decide) : cdword F.toEnv.cd 0x2184 = 32), (hall 9 (by decide) : cdword F.toEnv.cd 0x25a4 = 32),
      (hall 10 (by decide) : cdword F.toEnv.cd 0x29c4 = 32), (hall 11 (by decide) : cdword F.toEnv.cd 0x2de4 = 32),
      (hall 12 (by decide) : cdword F.toEnv.cd 0x3204 = 32), (hall 13 (by decide) : cdword F.toEnv.cd 0x3624 = 32),
      (hall 14 (by decide) : cdword F.toEnv.cd 0x3a44 = 32), (hall 15 (by decide) : cdword F.toEnv.cd 0x3e64 = 32),
      (hall 16 (by decide) : cdword F.toEnv.cd 0x4284 = 32), (hall 17 (by decide) : cdword F.toEnv.cd 0x46a4 = 32),
      (hall 18 (by decide) : cdword F.toEnv.cd 0x4ac4 = 32), (hall 19 (by decide) : cdword F.toEnv.cd 0x4ee4 = 32),
      (htr : cdword F.toEnv.cd 0x5304 = 64)]
    decide))
  have r4 := run_trans r3 (gHint F hp hh fw mx Fr.code _ _ _ _ out [] _ 0 [] ?hc)
  case hc =>
    rw [w64, show wadd 128 130 = 258 by decide, show (258 : Nat) % 2^256 = 258 by decide,
      show wadd 258 704 = 962 by decide, show wadd 21380 0x900 = 23684 by decide,
      rm_wm_same _ _ _ _ (by simp)]
    exact hc
  rw [w64, show wadd 128 130 = 258 by decide, show (258 : Nat) % 2^256 = 258 by decide,
    show wadd 258 704 = 962 by decide, show wadd 258 832 = 1090 by decide, show wadd 21380 0x900 = 23684 by decide,
    show wadd 128 96 = 224 by decide, show wadd 128 98 = 226 by decide] at r4
  exact r4

/-- **Invalid hints: the frame returns the failure word.** -/
theorem hint_bad (F : Env3) (hp hh fw mx : Nat) (hc' : List UInt8) (B : List UInt8) (dig : List Nat) (sig : Bytes)
    (Fr : Frame44 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (SC : SubCalls44 F hp fw mx hc')
    (hd : dig.length = 32) (hB : B.length = 21216) (hs : sig.length = 2420) (hsh : shape .l44 B = true)
    (hn : hintsNoble .l44 (MLDSA.KS.L5e.idxOf44 (cdOfL (hintIn44 F.toEnv.cd 21380)))
      (MLDSA.KS.L5e.cntOf44 (cdOfL (hintIn44 F.toEnv.cd 21380))) = none) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.ret failW) := by
  have hc := fwd_hints_none SC _ (hintIn44_len _ _) hn
  have r := to_hint F hp hh fw mx B dig sig Fr hd hB hs hsh _ hc
  unfold failW
  rw [← fail_ret (writeMem (writeMem (memT F.toEnv.cd) 962 ((wordBytes 1).take 128)) 0 (((wordBytes 1).drop 0).take 32))]
  exact run_end r (gHintBad F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide))

/-! ### The response polynomials -/

/-- The 2336 bytes c~ ‖ z that `decode` copies. -/
def sigIn (cd : Nat → UInt8) : List Nat := (List.range 2336).map fun i => (cd (21380 + i)).toNat

/-- The memory after the hint call (answer B) and the copy of c~ ‖ z. -/
def memZ (cd : Nat → UInt8) (B : List Nat) : Nat → Nat :=
  writeMem (writeMem (memT cd) 962 (B.take 128)) 13442 (sigIn cd)

theorem chunk_read (cd : Nat → UInt8) (j : Nat) (hj : j < 4) (M : Nat → Nat) :
    readMem (writeMem M 13442 (sigIn cd)) (13468 + 576 * j) 582 = polyIn44 cd 21380 j := by
  rw [rm_wm_in _ _ _ _ _ (by omega) (by simp [sigIn]; omega)]
  apply List.ext_getElem
  · simp [sigIn, polyIn44]; omega
  · intro i h1 h2
    simp only [sigIn, polyIn44, List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
    congr 2
    omega

/-- The stack of `decode` between the forward calls. -/
def stZ (fw hp : Nat) : List Nat :=
  [1, fw, 1090, 0x796, 0, fw, 1090, 962, 132, hp, 258, 21380, 783, 128, 0xfdb52ce7, 0x24ad318]

/-- The stack at pc 1776, after the fourth call. -/
def stZ4 (fw hp : Nat) : List Nat :=
  [1, 1090, 0x796, 0, fw, 1090, 962, 132, hp, 258, 21380, 783, 128, 0xfdb52ce7, 0x24ad318]

/-- **Valid hints (128 bytes): the forward call on z_0.** -/
theorem hint_to_z1 (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (B Z : List Nat) (hB : B.length = 128)
    (hc : F.toEnv.call fw (polyIn44 F.toEnv.cd 21380 0) = some Z) :
    Run F ⟨1647, stH fw hp, writeMem (memT F.toEnv.cd) 962 (B.take 128), B.length⟩ B
      ⟨1683, stZ fw hp, writeMem (memZ F.toEnv.cd B) 1090 (Z.take 3080), Z.length⟩ Z := by
  refine gZ1 F hp hh fw mx C 21380 fw 1090 fw 1090 962 132 hp 258 21380 128 0x24ad318 Z [] _ _ _ (by rw [hB]; decide) ?_
  rw [show wadd 1090 0x3040 = 13442 by decide, show wadd 1090 0x305a = 13468 + 576 * 0 by decide]
  exact (chunk_read F.toEnv.cd 0 (by decide) _).symm ▸ hc

/-- The four response-polynomial inputs sit at 13468 + 576 j. -/
def ZRead (cd : Nat → UInt8) (M : Nat → Nat) : Prop :=
  ∀ j, j < 4 → readMem M (13468 + 576 * j) 582 = polyIn44 cd 21380 j

theorem memZ_read (cd : Nat → UInt8) (B : List Nat) : ZRead cd (memZ cd B) :=
  fun j hj => chunk_read cd j hj _

theorem zread_keep (cd : Nat → UInt8) (M : Nat → Nat) (h : ZRead cd M) (a : Nat) (ha : a + 3080 ≤ 13442)
    (L : List Nat) : ZRead cd (writeMem M a (L.take 3080)) := by
  intro j hj
  rw [rm_wm_out _ _ _ _ _ (Or.inr (by have := List.length_take_le 3080 L; omega))]
  exact h j hj

theorem z_step2 (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (M : Nat → Nat) (hM : ZRead F.toEnv.cd M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn44 F.toEnv.cd 21380 1) = some Z') :
    Run F ⟨1683, stZ fw hp, M, Z.length⟩ Z ⟨1712, stZ fw hp, writeMem M 4170 (Z'.take 3080), Z'.length⟩ Z' := by
  have r := gZ2 F hp hh fw mx C fw 1090 fw 1090 962 132 hp 258 21380 128 0x24ad318 Z' [] M Z.length Z
    (by rw [hZ]; decide) (by rw [show wadd 1090 0x329a = 13468 + 576 * 1 by decide, hM 1 (by decide)]; exact hc)
  rw [show wadd 1090 0xc08 = 4170 by decide] at r
  exact r

theorem z_step3 (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (M : Nat → Nat) (hM : ZRead F.toEnv.cd M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn44 F.toEnv.cd 21380 2) = some Z') :
    Run F ⟨1712, stZ fw hp, M, Z.length⟩ Z ⟨1743, stZ fw hp, writeMem M 7250 (Z'.take 3080), Z'.length⟩ Z' := by
  have r := gZ3 F hp hh fw mx C fw 1090 fw 1090 962 132 hp 258 21380 128 0x24ad318 Z' [] M Z.length Z
    (by rw [hZ]; decide) (by rw [show wadd 1090 0x34da = 13468 + 576 * 2 by decide, hM 2 (by decide)]; exact hc)
  rw [show wadd 1090 0x1810 = 7250 by decide] at r
  exact r

theorem z_step4 (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (M : Nat → Nat) (hM : ZRead F.toEnv.cd M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn44 F.toEnv.cd 21380 3) = some Z') :
    Run F ⟨1743, stZ fw hp, M, Z.length⟩ Z ⟨1776, stZ4 fw hp, writeMem M 10330 (Z'.take 3080), Z'.length⟩ Z' := by
  have r := gZ4 F hp hh fw mx C fw 1090 fw 1090 962 132 hp 258 21380 128 0x24ad318 Z' [] M Z.length Z
    (by rw [hZ]; decide) (by rw [show wadd 1090 0x371a = 13468 + 576 * 3 by decide, hM 3 (by decide)]; exact hc)
  rw [show wadd 1090 0x2418 = 10330 by decide] at r
  exact r

theorem z_bad1 (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (M : Nat → Nat) :
    RunEnd F ⟨1683, stZ fw hp, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret failW) := by
  unfold failW
  rw [← fail_ret (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  exact gZBad1 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide)

theorem z_bad2 (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (M : Nat → Nat) :
    RunEnd F ⟨1712, stZ fw hp, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret failW) := by
  unfold failW
  rw [← fail_ret (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  exact gZBad2 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide)

theorem z_bad3 (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (M : Nat → Nat) :
    RunEnd F ⟨1743, stZ fw hp, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret failW) := by
  unfold failW
  rw [← fail_ret (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  exact gZBad3 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide)

theorem z_bad4 (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (M : Nat → Nat) :
    RunEnd F ⟨1776, stZ4 fw hp, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret failW) := by
  unfold failW
  rw [← fail_ret (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  exact gZBad4 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide)

/-- The memory at the end of `decode`'s fourth call. -/
def memD (cd : Nat → UInt8) (B Z0 Z1 Z2 Z3 : List Nat) : Nat → Nat :=
  writeMem (writeMem (writeMem (writeMem (memZ cd B) 1090 (Z0.take 3080)) 4170 (Z1.take 3080))
    7250 (Z2.take 3080)) 10330 (Z3.take 3080)

/-- The challenge seed c~ as the helper receives it (the first 32 bytes of the signature). -/
def ctIn (cd : Nat → UInt8) : List Nat := (List.range 32).map fun i => (cd (21380 + i)).toNat

/-- The first 32 bytes of c~ ‖ z: the commitment hash c~. -/
theorem memD_ct (cd : Nat → UInt8) (B Z0 Z1 Z2 Z3 : List Nat) :
    readMem (mstore (mstore (memD cd B Z0 Z1 Z2 Z3) 64 21794) 13410 32) 13442 32 = ctIn cd := by
  have hl : ∀ L : List Nat, (L.take 3080).length ≤ 3080 := fun L => List.length_take_le 3080 L
  rw [rm_mstore_out _ _ _ _ _ (Or.inr (by omega)), rm_mstore_out _ _ _ _ _ (Or.inr (by omega))]
  unfold memD memZ
  rw [rm_wm_out _ _ _ _ _ (Or.inr (by have := hl Z3; omega)), rm_wm_out _ _ _ _ _ (Or.inr (by have := hl Z2; omega)),
    rm_wm_out _ _ _ _ _ (Or.inr (by have := hl Z1; omega)), rm_wm_out _ _ _ _ _ (Or.inr (by have := hl Z0; omega)),
    rm_wm_in _ _ _ _ _ (by omega) (by simp [sigIn])]
  apply List.ext_getElem
  · simp [sigIn, ctIn]
  · intro i h1 h2
    simp [sigIn, ctIn]

/-- The stack at pc 1969. -/
def stC (fw hp : Nat) : List Nat :=
  [1, 15258, fw, 128, 13410, 0, 1090, 962, 132, hp, 258, 21380, 783, 128, 0xfdb52ce7, 0x24ad318]

/-- **The end of `decode`**: after the fourth 3080-byte answer, the helper call on c~ (pc 1968). -/
theorem z_dec (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (cd : Nat → UInt8) (B Z0 Z1 Z2 Z3 T : List Nat)
    (hZ : Z3.length = 3080) (hc : F.toEnv.call hp (ctIn cd) = some T) :
    Run F ⟨1776, stZ4 fw hp, memD cd B Z0 Z1 Z2 Z3, Z3.length⟩ Z3
      ⟨1969, stC fw hp, writeMem (mstore (mstore (memD cd B Z0 Z1 Z2 Z3) 64 21794) 13410 32) 15258 (T.take 136),
        T.length⟩ T := by
  have r := gDec F hp hh fw mx C 1090 fw 1090 962 132 hp 258 21380 128 0x24ad318 T [] (memD cd B Z0 Z1 Z2 Z3)
    Z3.length Z3 (by rw [hZ]; decide) (by decide)
    (by rw [show wadd 1090 0x3020 = 13410 by decide, show wadd 13410 32 = 13442 by decide,
      show wadd 1090 0x50e0 = 21794 by decide, memD_ct]; exact hc)
  rw [show wadd 1090 0x3020 = 13410 by decide, show wadd 13410 0x738 = 15258 by decide,
    show wadd 1090 0x50e0 = 21794 by decide] at r
  exact r

end L17e
