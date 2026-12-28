/- SPDX-License-Identifier: MIT
   L12g: `decode` of the generic ML-DSA-65 verifier, the five forward calls on the response polynomials.

   * `ZRead cd M`: the five call inputs (bytes 44 + 640 j .. of the signature) are in memory at 16566 + 640 j
     (`memZ_read`), and stay there while the answers are written at 1090 + 3080 j (`zread_keep`).
   * `z_step2` .. `z_step5`: the forward calls 2..5 (pcs 2099 → 2128 → 2159 → 2190 → 2223), each after a
     3080-byte answer of the previous one.
   * `z_bad1` .. `z_bad5`: when call j answers `wordBytes 1` (the kernel's rejection word, L12d `fwd65_dec`) the
     verifier returns the failure word `wbytes (0xffffffff · 2^224)`.
   * `z_dec`: after the fifth 3080-byte answer, `decode` ends and the challenge seed c~ (the first 48 bytes of the
     signature) goes to the helper (pc 2416); the frame reaches pc 2417 with the helper's answer in returndata. -/
import L12g.Early

set_option autoImplicit false

namespace L12g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12d

/-- The five response-polynomial inputs sit at 16566 + 640 j. -/
def ZRead (cd : Nat → UInt8) (M : Nat → Nat) : Prop :=
  ∀ j, j < 5 → readMem M (16566 + 640 * j) 644 = polyIn cd 38276 j

theorem memZ_read (cd : Nat → UInt8) (B : List Nat) : ZRead cd (memZ cd B) :=
  fun j hj => chunk_read cd j hj _

theorem zread_keep (cd : Nat → UInt8) (M : Nat → Nat) (h : ZRead cd M) (a : Nat) (ha : a + 3080 ≤ 16522)
    (L : List Nat) : ZRead cd (writeMem M a (L.take 3080)) := by
  intro j hj
  rw [rm_wm_out _ _ _ _ _ (Or.inr (by have := List.length_take_le 3080 L; omega))]
  exact h j hj

/-- The stack at pc 2223, after the fifth call. -/
def stZ5 (fw hp : Nat) : List Nat :=
  [1, 1090, 0x955, 0, fw, 1090, 898, 132, hp, 258, 38276, 783, 128, 0xfdb52ce7, 0x24ad318]

theorem z_step2 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (M : Nat → Nat) (hM : ZRead F.toEnv.cd M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn F.toEnv.cd 38276 1) = some Z') :
    Run F ⟨2099, stZ fw hp, M, Z.length⟩ Z ⟨2128, stZ fw hp, writeMem M 4170 (Z'.take 3080), Z'.length⟩ Z' := by
  have r := gZ2 F hp hh fw mx C fw 1090 fw 1090 898 132 hp 258 38276 128 0x24ad318 Z' [] M Z.length Z
    (by rw [hZ]; decide) (by rw [show wadd 1090 0x3ef4 = 16566 + 640 * 1 by decide, hM 1 (by decide)]; exact hc)
  rw [show wadd 1090 0xc08 = 4170 by decide] at r
  exact r

theorem z_step3 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (M : Nat → Nat) (hM : ZRead F.toEnv.cd M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn F.toEnv.cd 38276 2) = some Z') :
    Run F ⟨2128, stZ fw hp, M, Z.length⟩ Z ⟨2159, stZ fw hp, writeMem M 7250 (Z'.take 3080), Z'.length⟩ Z' := by
  have r := gZ3 F hp hh fw mx C fw 1090 fw 1090 898 132 hp 258 38276 128 0x24ad318 Z' [] M Z.length Z
    (by rw [hZ]; decide) (by rw [show wadd 1090 0x4174 = 16566 + 640 * 2 by decide, hM 2 (by decide)]; exact hc)
  rw [show wadd 1090 0x1810 = 7250 by decide] at r
  exact r

theorem z_step4 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (M : Nat → Nat) (hM : ZRead F.toEnv.cd M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn F.toEnv.cd 38276 3) = some Z') :
    Run F ⟨2159, stZ fw hp, M, Z.length⟩ Z ⟨2190, stZ fw hp, writeMem M 10330 (Z'.take 3080), Z'.length⟩ Z' := by
  have r := gZ4 F hp hh fw mx C fw 1090 fw 1090 898 132 hp 258 38276 128 0x24ad318 Z' [] M Z.length Z
    (by rw [hZ]; decide) (by rw [show wadd 1090 0x43f4 = 16566 + 640 * 3 by decide, hM 3 (by decide)]; exact hc)
  rw [show wadd 1090 0x2418 = 10330 by decide] at r
  exact r

theorem z_step5 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (M : Nat → Nat) (hM : ZRead F.toEnv.cd M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn F.toEnv.cd 38276 4) = some Z') :
    Run F ⟨2190, stZ fw hp, M, Z.length⟩ Z ⟨2223, stZ5 fw hp, writeMem M 13410 (Z'.take 3080), Z'.length⟩ Z' := by
  have r := gZ5 F hp hh fw mx C fw 1090 fw 1090 898 132 hp 258 38276 128 0x24ad318 Z' [] M Z.length Z
    (by rw [hZ]; decide) (by rw [show wadd 1090 0x4674 = 16566 + 640 * 4 by decide, hM 4 (by decide)]; exact hc)
  rw [show wadd 1090 0x3020 = 13410 by decide] at r
  exact r

/-- The failure word of `verify`. -/
abbrev failW : List Nat := wbytes (0xffffffff * 2^224)

theorem z_bad1 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (M : Nat → Nat) :
    RunEnd F ⟨2099, stZ fw hp, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret failW) := by
  unfold failW
  rw [← fail_ret (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  exact gZBad1 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide)

theorem z_bad2 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (M : Nat → Nat) :
    RunEnd F ⟨2128, stZ fw hp, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret failW) := by
  unfold failW
  rw [← fail_ret (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  exact gZBad2 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide)

theorem z_bad3 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (M : Nat → Nat) :
    RunEnd F ⟨2159, stZ fw hp, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret failW) := by
  unfold failW
  rw [← fail_ret (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  exact gZBad3 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide)

theorem z_bad4 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (M : Nat → Nat) :
    RunEnd F ⟨2190, stZ fw hp, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret failW) := by
  unfold failW
  rw [← fail_ret (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  exact gZBad4 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide)

theorem z_bad5 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (M : Nat → Nat) :
    RunEnd F ⟨2223, stZ5 fw hp, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret failW) := by
  unfold failW
  rw [← fail_ret (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  exact gZBad5 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide)

/-- The memory at the end of `decode`'s fifth call. -/
def memD (cd : Nat → UInt8) (B Z0 Z1 Z2 Z3 Z4 : List Nat) : Nat → Nat :=
  writeMem (writeMem (writeMem (writeMem (writeMem (memZ cd B) 1090 (Z0.take 3080)) 4170 (Z1.take 3080))
    7250 (Z2.take 3080)) 10330 (Z3.take 3080)) 13410 (Z4.take 3080)

/-- The first 48 bytes of c~ ‖ z: the commitment hash c~. -/
theorem memD_ct (cd : Nat → UInt8) (B Z0 Z1 Z2 Z3 Z4 : List Nat) :
    readMem (mstore (mstore (memD cd B Z0 Z1 Z2 Z3 Z4) 64 (wadd 1090 0x6100)) 16490 48) 16522 48 =
      (List.range 48).map fun i => (cd (38276 + i)).toNat := by
  have hl : ∀ L : List Nat, (L.take 3080).length ≤ 3080 := fun L => List.length_take_le 3080 L
  rw [rm_mstore_out _ _ _ _ _ (Or.inr (by omega)), rm_mstore_out _ _ _ _ _ (Or.inr (by omega))]
  unfold memD memZ
  rw [rm_wm_out _ _ _ _ _ (Or.inr (by have := hl Z4; omega)), rm_wm_out _ _ _ _ _ (Or.inr (by have := hl Z3; omega)),
    rm_wm_out _ _ _ _ _ (Or.inr (by have := hl Z2; omega)), rm_wm_out _ _ _ _ _ (Or.inr (by have := hl Z1; omega)),
    rm_wm_out _ _ _ _ _ (Or.inr (by have := hl Z0; omega)), rm_wm_in _ _ _ _ _ (by omega) (by simp [sigIn])]
  apply List.ext_getElem
  · simp [sigIn]
  · intro i h1 h2
    simp [sigIn]

/-- **The end of `decode`**: after the fifth 3080-byte answer, the helper call on c~ (pc 2416). -/
theorem z_dec (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (cd : Nat → UInt8) (B Z0 Z1 Z2 Z3 Z4 T : List Nat)
    (hZ : Z4.length = 3080)
    (hc : F.toEnv.call hp ((List.range 48).map fun i => (cd (38276 + i)).toNat) = some T) :
    Run F ⟨2223, stZ5 fw hp, memD cd B Z0 Z1 Z2 Z3 Z4, Z4.length⟩ Z4
      ⟨2417, [1, 18338, fw, 128, 16490, 0, 1090, 898, 132, hp, 258, 38276, 783, 128, 0xfdb52ce7, 0x24ad318],
        writeMem (mstore (mstore (memD cd B Z0 Z1 Z2 Z3 Z4) 64 25922) 16490 48) 18338 (T.take 136), T.length⟩ T := by
  have r := gDec F hp hh fw mx C 1090 fw 1090 898 132 hp 258 38276 128 0x24ad318 T [] (memD cd B Z0 Z1 Z2 Z3 Z4)
    Z4.length Z4 (by rw [hZ]; decide) (by decide)
    (by rw [show wadd 1090 0x3c28 = 16490 by decide, show wadd 16490 32 = 16522 by decide, memD_ct]; exact hc)
  rw [show wadd 1090 0x3c28 = 16490 by decide, show wadd 16490 0x738 = 18338 by decide,
    show wadd 1090 0x6100 = 25922 by decide] at r
  exact r

end L12g
