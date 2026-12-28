/- SPDX-License-Identifier: MIT
   L17f: the accept path of the generic ML-DSA-87 verifier from pc 0 to the challenge seed (as L12g's Early, Chain,
   Reject and Challenge for 65).

   From pc 0 of a frame of the verifier on `verifyInput blob digest sig` (4627-byte signature, key of the right
   shape), L17b's pieces (ABI decoding, `_validate`) and L17f/Paths.lean (header check passed, transcript, `decode`)
   run to the hint call of the forward kernel (on `hintIn87`, the last 115 bytes of the signature), then to each of
   the seven forward calls on the response polynomials (`polyIn87 j`, 644 bytes from byte 60 + 640 j of the
   signature), then to the helper call on c~ (64 bytes):
   * `to_hint87`, `hint_to_z87`, `z_step87`: the calls;
   * `hint_bad87`, `z_bad87`: the failure word on a rejection of the kernel (the word 1);
   * `frame_early87`, `wallet_early87`, `verifier_early87`: on malformed hints or an out-of-range response,
     nist-lean's `walletCall` answers `walletCode false` and so does the verifier;
   * `frame_challenge87`: on well-formed hints and an in-range response, the run to pc 3458 with the hint masks at
     1090, NTT(z_j) at 1346 + 3080 j (`ZOk87`) and the first SHAKE256 block of c~ at 24754. -/
import L17f.Paths
import L17f.Sub
import L12g.Reject
import L5k.Model87
set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L17b
open L12 (resOut start0 vi_short vi_word wxor_eq_zero)
open L12g (rm_wm_out rm_wm_in rm_wm_same rm_mstore_out vi_sig wb1_len fail_ret failW sigAt_vi w64 FwdOut65)
open MLDSA.KS.Host (SigAt bytes_ext slice_getD ofNat_toNat getD_take' getD_drop' getD_range_map)
open MLDSA.KS.L17dH (idxOf87 cntOf87)
open MLDSA.KS.L5g (ZRange87)

/-! ### The calldata of the sub-calls -/

/-- The input of the hint call: bytes 4512 .. 4626 of the signature (the last 32 bytes of z, then h). -/
def hintIn87 (cd : Nat → UInt8) (sg : Nat) : List Nat := (List.range 115).map fun i => (cd (sg + 4512 + i)).toNat

/-- The input of the forward call on response polynomial j: bytes 60 + 640 j .. 703 + 640 j of the signature
    (four bytes of c~ or of z_{j-1}, then the 640 bytes of z_j). -/
def polyIn87 (cd : Nat → UInt8) (sg j : Nat) : List Nat :=
  (List.range 644).map fun i => (cd (sg + 60 + 640 * j + i)).toNat

/-- The challenge seed c~ (the first 64 bytes of the signature). -/
def ctIn87 (cd : Nat → UInt8) : List Nat := (List.range 64).map fun i => (cd (67844 + i)).toNat

theorem hintIn87_len (cd : Nat → UInt8) (sg : Nat) : (hintIn87 cd sg).length = 115 := by simp [hintIn87]
theorem polyIn87_len (cd : Nat → UInt8) (sg j : Nat) : (polyIn87 cd sg j).length = 644 := by simp [polyIn87]

theorem sigAt_vi87 (B : List UInt8) (dig : List Nat) (hd : dig.length = 32) (hB : B.length = 67680) (sig : Bytes) :
    SigAt (cdOfL (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat))) 67844 sig := by
  intro i hi
  have h := vi_sig (B.map UInt8.toNat) dig hd sig i hi
  rw [List.length_map, hB] at h
  exact UInt8.toNat_inj.mp h

theorem hint_idx87 (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd 67844 sig) :
    idxOf87 (cdOfL (hintIn87 cd 67844)) = indices .l87 sig := by
  rw [MLDSA.KS.H87.indices87]
  apply bytes_ext _ _ 75 (Hint.slice_length _ _ _) (by rw [List.length_take, List.length_drop, hl]; rfl)
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((hintIn87 cd 67844).getD (32 + i) 0) = _
  unfold hintIn87
  rw [getD_range_map 115 _ (32 + i) (by omega), ofNat_toNat, getD_take' _ _ _ _ hi, getD_drop',
    show 67844 + 4512 + (32 + i) = 67844 + (4544 + i) by omega, hs _ (by rw [hl]; omega)]

theorem hint_cnt87 (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd 67844 sig) :
    cntOf87 (cdOfL (hintIn87 cd 67844)) = counts .l87 sig := by
  rw [MLDSA.KS.H87.counts87]
  apply bytes_ext _ _ 8 (Hint.slice_length _ _ _) (by rw [List.length_drop, hl])
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((hintIn87 cd 67844).getD (107 + i) 0) = _
  unfold hintIn87
  rw [getD_range_map 115 _ (107 + i) (by omega), ofNat_toNat, getD_drop',
    show 67844 + 4512 + (107 + i) = 67844 + (4619 + i) by omega, hs _ (by rw [hl]; omega)]

theorem poly_of87 (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd 67844 sig)
    (j : Nat) (hj : j < 7) : MLDSA.KS.Dec.PolyOf (cdOfL (polyIn87 cd 67844 j)) ((sig.drop 64).take 4480) j := by
  intro i hi
  show UInt8.ofNat ((polyIn87 cd 67844 j).getD (4 + i) 0) = _
  unfold polyIn87
  rw [getD_range_map 644 _ (4 + i) (by omega), ofNat_toNat, getD_take' _ _ _ _ (by omega),
    getD_drop', show 67844 + 60 + 640 * j + (4 + i) = 67844 + (64 + (640 * j + i)) by omega, hs _ (by rw [hl]; omega)]

/-- The range checks of the seven forward calls are the norm check of the response. -/
theorem good_iff87' (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd 67844 sig) :
    goodN .l87 (fields .l87 sig) = true ↔ ∀ j, j < 7 → ZRange87 (cdOfL (polyIn87 cd 67844 j)) := by
  have zr := fun j (hj : j < 7) => MLDSA.KS.L5g.zrange87_noble _ _ j (poly_of87 cd sig hl hs j hj)
  rw [MLDSA.KS.H87.fields87]
  unfold goodN
  rw [List.all_eq_true]
  constructor
  · intro h j hj
    apply (zr j hj).mpr
    intro k hk
    exact h (256 * j + k) (List.mem_range.mpr (by show 256 * j + k < 7 * 256; omega))
  · intro h i hi
    have hi' : i < 7 * 256 := List.mem_range.mp hi
    have := (zr (i / 256) (by omega)).mp (h _ (by omega)) (i % 256) (Nat.mod_lt _ (by decide))
    rw [show 256 * (i / 256) + i % 256 = i from Nat.div_add_mod i 256] at this
    exact this

/-! ### Memory -/

/-- The memory after the transcript setup of `verify` and `decode`'s copy of the hint section to 1090. -/
def memT87 (cd : Nat → UInt8) : Nat → Nat :=
  writeMem (mstore (mstore (mstore (mstore (mstore (fun _ => 0) 64 128) 128 98) 224 0) 226 (cdword cd 36)) 64 258)
    1090 (hintIn87 cd 67844)

/-- The 4544 bytes c~ ‖ z ‖ h that `decode` copies to 22938. -/
def sigIn87 (cd : Nat → UInt8) : List Nat := (List.range 4544).map fun i => (cd (67844 + i)).toNat

/-- The memory after the hint call (answer B) and the copy of the signature. -/
def memZ87 (cd : Nat → UInt8) (B : List Nat) : Nat → Nat :=
  writeMem (writeMem (memT87 cd) 1090 (B.take 256)) 22938 (sigIn87 cd)

/-- The memory after the seven forward calls (answers Z 0 .. Z 6 at 1346 + 3080 j). -/
def memD87 (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) : Nat → Nat :=
  writeMem (writeMem (writeMem (writeMem (writeMem (writeMem (writeMem (memZ87 cd B) 1346 ((Z 0).take 3080))
    4426 ((Z 1).take 3080)) 7506 ((Z 2).take 3080)) 10586 ((Z 3).take 3080)) 13666 ((Z 4).take 3080))
    16746 ((Z 5).take 3080)) 19826 ((Z 6).take 3080)

/-- The seven response-polynomial inputs sit at 22998 + 640 j. -/
def ZRead87 (cd : Nat → UInt8) (M : Nat → Nat) : Prop :=
  ∀ j, j < 7 → readMem M (22998 + 640 * j) 644 = polyIn87 cd 67844 j

theorem chunk_read87 (cd : Nat → UInt8) (j : Nat) (hj : j < 7) (M : Nat → Nat) :
    readMem (writeMem M 22938 (sigIn87 cd)) (22998 + 640 * j) 644 = polyIn87 cd 67844 j := by
  rw [rm_wm_in _ _ _ _ _ (by omega) (by simp [sigIn87]; omega)]
  apply List.ext_getElem
  · simp [sigIn87, polyIn87]; omega
  · intro i h1 h2
    simp only [sigIn87, polyIn87, List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
    congr 2
    omega

theorem memZ_read87 (cd : Nat → UInt8) (B : List Nat) : ZRead87 cd (memZ87 cd B) :=
  fun j hj => chunk_read87 cd j hj _

theorem zread_keep87 (cd : Nat → UInt8) (M : Nat → Nat) (h : ZRead87 cd M) (a : Nat) (ha : a + 3080 ≤ 22938)
    (L : List Nat) : ZRead87 cd (writeMem M a (L.take 3080)) := by
  intro j hj
  rw [rm_wm_out _ _ _ _ _ (Or.inr (by have := List.length_take_le 3080 L; omega))]
  exact h j hj

/-! ### From pc 0 to the hint call -/

/-- The stack of `decode` after the hint call. -/
def stH87 (fw hp : Nat) : List Nat :=
  [1, 67844, fw, 1346, 0xd66, 0, fw, 1346, 1090, 132, hp, 258, 67844, 786, 128, 0xfdb52ce7, 0x24ad318]

set_option maxRecDepth 200000 in
/-- **From pc 0 to the answer of the hint call.** -/
theorem to_hint87 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (dig : List Nat) (sig : Bytes)
    (Fr : Frame87 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (hd : dig.length = 32) (hB : B.length = 67680) (hs : sig.length = 4627) (hsh : shape .l87 B = true)
    (out : List Nat) (hc : F.toEnv.call fw (hintIn87 F.toEnv.cd 67844) = some out) :
    Run F ⟨0, [], fun _ => 0, 0⟩ [] ⟨2804, stH87 fw hp, writeMem (memT87 F.toEnv.cd) 1090 (out.take 256), out.length⟩ out := by
  have hbl : (B.map UInt8.toNat).length = 67680 := by rw [List.length_map, hB]
  have hsl : (sig.map UInt8.toNat).length = 4627 := by rw [List.length_map, hs]
  have r := run_trans (abi87 F hp hh fw mx _ dig _ Fr hd (by omega) (by omega) [] (fun _ => 0) 0 [])
    (gGo F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by rw [hsl]; decide))
  rw [hbl] at r
  have r2 := run_trans r (gVal F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _
    (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl))
  rw [wsub87_eq 67680 rfl] at r2
  have hw : ∀ k, k + 32 ≤ 67680 → cdword F.toEnv.cd (132 + k) = blobWord B k := by
    intro k hk; rw [Fr.cd]; exact vi_word dig _ hd B k (by omega)
  have hshape := hsh
  unfold shape at hshape
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at hshape
  have hall : ∀ i, i < 64 → cdword F.toEnv.cd (132 + 1056 * i) = 32 := by
    intro i hi; rw [hw _ (by omega)]; exact hshape.1.2 i (by show i < 8 * (7 + 1); omega)
  have htr : cdword F.toEnv.cd (132 + 1056 * 64) = 64 := by rw [hw _ (by omega)]; exact hshape.2
  have r3 := run_trans r2 (gHdrOk F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ rfl (by decide) (by
    rw [(hall 0 (by decide) : cdword F.toEnv.cd 132 = 32),
      (hall 1 (by decide) : cdword F.toEnv.cd 0x4a4 = 32),
      (hall 2 (by decide) : cdword F.toEnv.cd 0x8c4 = 32),
      (hall 3 (by decide) : cdword F.toEnv.cd 0xce4 = 32),
      (hall 4 (by decide) : cdword F.toEnv.cd 0x1104 = 32),
      (hall 5 (by decide) : cdword F.toEnv.cd 0x1524 = 32),
      (hall 6 (by decide) : cdword F.toEnv.cd 0x1944 = 32),
      (hall 7 (by decide) : cdword F.toEnv.cd 0x1d64 = 32),
      (hall 8 (by decide) : cdword F.toEnv.cd 0x2184 = 32),
      (hall 9 (by decide) : cdword F.toEnv.cd 0x25a4 = 32),
      (hall 10 (by decide) : cdword F.toEnv.cd 0x29c4 = 32),
      (hall 11 (by decide) : cdword F.toEnv.cd 0x2de4 = 32),
      (hall 12 (by decide) : cdword F.toEnv.cd 0x3204 = 32),
      (hall 13 (by decide) : cdword F.toEnv.cd 0x3624 = 32),
      (hall 14 (by decide) : cdword F.toEnv.cd 0x3a44 = 32),
      (hall 15 (by decide) : cdword F.toEnv.cd 0x3e64 = 32),
      (hall 16 (by decide) : cdword F.toEnv.cd 0x4284 = 32),
      (hall 17 (by decide) : cdword F.toEnv.cd 0x46a4 = 32),
      (hall 18 (by decide) : cdword F.toEnv.cd 0x4ac4 = 32),
      (hall 19 (by decide) : cdword F.toEnv.cd 0x4ee4 = 32),
      (hall 20 (by decide) : cdword F.toEnv.cd 0x5304 = 32),
      (hall 21 (by decide) : cdword F.toEnv.cd 0x5724 = 32),
      (hall 22 (by decide) : cdword F.toEnv.cd 0x5b44 = 32),
      (hall 23 (by decide) : cdword F.toEnv.cd 0x5f64 = 32),
      (hall 24 (by decide) : cdword F.toEnv.cd 0x6384 = 32),
      (hall 25 (by decide) : cdword F.toEnv.cd 0x67a4 = 32),
      (hall 26 (by decide) : cdword F.toEnv.cd 0x6bc4 = 32),
      (hall 27 (by decide) : cdword F.toEnv.cd 0x6fe4 = 32),
      (hall 28 (by decide) : cdword F.toEnv.cd 0x7404 = 32),
      (hall 29 (by decide) : cdword F.toEnv.cd 0x7824 = 32),
      (hall 30 (by decide) : cdword F.toEnv.cd 0x7c44 = 32),
      (hall 31 (by decide) : cdword F.toEnv.cd 0x8064 = 32),
      (hall 32 (by decide) : cdword F.toEnv.cd 0x8484 = 32),
      (hall 33 (by decide) : cdword F.toEnv.cd 0x88a4 = 32),
      (hall 34 (by decide) : cdword F.toEnv.cd 0x8cc4 = 32),
      (hall 35 (by decide) : cdword F.toEnv.cd 0x90e4 = 32),
      (hall 36 (by decide) : cdword F.toEnv.cd 0x9504 = 32),
      (hall 37 (by decide) : cdword F.toEnv.cd 0x9924 = 32),
      (hall 38 (by decide) : cdword F.toEnv.cd 0x9d44 = 32),
      (hall 39 (by decide) : cdword F.toEnv.cd 0xa164 = 32),
      (hall 40 (by decide) : cdword F.toEnv.cd 0xa584 = 32),
      (hall 41 (by decide) : cdword F.toEnv.cd 0xa9a4 = 32),
      (hall 42 (by decide) : cdword F.toEnv.cd 0xadc4 = 32),
      (hall 43 (by decide) : cdword F.toEnv.cd 0xb1e4 = 32),
      (hall 44 (by decide) : cdword F.toEnv.cd 0xb604 = 32),
      (hall 45 (by decide) : cdword F.toEnv.cd 0xba24 = 32),
      (hall 46 (by decide) : cdword F.toEnv.cd 0xbe44 = 32),
      (hall 47 (by decide) : cdword F.toEnv.cd 0xc264 = 32),
      (hall 48 (by decide) : cdword F.toEnv.cd 0xc684 = 32),
      (hall 49 (by decide) : cdword F.toEnv.cd 0xcaa4 = 32),
      (hall 50 (by decide) : cdword F.toEnv.cd 0xcec4 = 32),
      (hall 51 (by decide) : cdword F.toEnv.cd 0xd2e4 = 32),
      (hall 52 (by decide) : cdword F.toEnv.cd 0xd704 = 32),
      (hall 53 (by decide) : cdword F.toEnv.cd 0xdb24 = 32),
      (hall 54 (by decide) : cdword F.toEnv.cd 0xdf44 = 32),
      (hall 55 (by decide) : cdword F.toEnv.cd 0xe364 = 32),
      (hall 56 (by decide) : cdword F.toEnv.cd 0xe784 = 32),
      (hall 57 (by decide) : cdword F.toEnv.cd 0xeba4 = 32),
      (hall 58 (by decide) : cdword F.toEnv.cd 0xefc4 = 32),
      (hall 59 (by decide) : cdword F.toEnv.cd 0xf3e4 = 32),
      (hall 60 (by decide) : cdword F.toEnv.cd 0xf804 = 32),
      (hall 61 (by decide) : cdword F.toEnv.cd 0xfc24 = 32),
      (hall 62 (by decide) : cdword F.toEnv.cd 0x10044 = 32),
      (hall 63 (by decide) : cdword F.toEnv.cd 0x10464 = 32),
      (htr : cdword F.toEnv.cd 0x10884 = 64)]
    decide))
  have r4 := run_trans r3 (gHint F hp hh fw mx Fr.code _ _ _ _ out [] _ 0 [] ?hc)
  case hc =>
    rw [w64, show wadd 128 130 = 258 by decide, show (258 : Nat) % 2^256 = 258 by decide,
      show wadd 258 832 = 1090 by decide, show wadd 67844 0x11a0 = 67844 + 4512 by decide,
      rm_wm_same _ _ _ _ (by simp)]
    exact hc
  rw [w64, show wadd 128 130 = 258 by decide, show (258 : Nat) % 2^256 = 258 by decide,
    show wadd 258 832 = 1090 by decide, show wadd 258 0x440 = 1346 by decide,
    show wadd 67844 0x11a0 = 67844 + 4512 by decide,
    show wadd 128 96 = 224 by decide, show wadd 128 98 = 226 by decide] at r4
  exact r4

/-- **Invalid hints: the frame returns the failure word.** -/
theorem hint_bad87 (F : Env3) (hp hh fw mx : Nat) (hc' : List UInt8) (B : List UInt8) (dig : List Nat) (sig : Bytes)
    (Fr : Frame87 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (SC : SubCalls87 F hp fw mx hc')
    (hd : dig.length = 32) (hB : B.length = 67680) (hs : sig.length = 4627) (hsh : shape .l87 B = true)
    (hn : hintsNoble .l87 (idxOf87 (cdOfL (hintIn87 F.toEnv.cd 67844))) (cntOf87 (cdOfL (hintIn87 F.toEnv.cd 67844))) = none) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.ret failW) := by
  have hc := fwd_hints_none87 SC _ (hintIn87_len _ _) hn
  have r := to_hint87 F hp hh fw mx B dig sig Fr hd hB hs hsh _ hc
  unfold failW
  rw [← fail_ret (writeMem (writeMem (memT87 F.toEnv.cd) 1090 ((wordBytes 1).take 256)) 0 (((wordBytes 1).drop 0).take 32))]
  exact run_end r (gHintBad F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide))

/-! ### The response polynomials -/

/-- The stack of `decode` between the forward calls. -/
def stZ87 (fw hp : Nat) : List Nat :=
  [1, fw, 0xd66, 0, fw, 1346, 1090, 132, hp, 258, 67844, 786, 128, 0xfdb52ce7, 0x24ad318]

/-- The stack after the seventh call. -/
def stZ7 (fw hp : Nat) : List Nat :=
  [1, 0xd66, 0, fw, 1346, 1090, 132, hp, 258, 67844, 786, 128, 0xfdb52ce7, 0x24ad318]

/-- **Valid hints (256 bytes): the forward call on z_0.** -/
theorem hint_to_z87 (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (B Z : List Nat) (hB : B.length = 256)
    (hc : F.toEnv.call fw (polyIn87 F.toEnv.cd 67844 0) = some Z) :
    Run F ⟨2804, stH87 fw hp, writeMem (memT87 F.toEnv.cd) 1090 (B.take 256), B.length⟩ B
      ⟨3117, stZ87 fw hp, writeMem (memZ87 F.toEnv.cd B) 1346 (Z.take 3080), Z.length⟩ Z := by
  refine gZ1 F hp hh fw mx C 67844 fw 1346 fw 1346 1090 132 hp 258 67844 128 0x24ad318 Z [] _ _ _
    (by rw [hB]; decide) (by decide) ?_
  have := chunk_read87 F.toEnv.cd 0 (by decide) (writeMem (memT87 F.toEnv.cd) 1090 (B.take 256))
  rw [show 22998 + 640 * 0 = 0x59d6 by decide] at this
  unfold sigIn87 at this
  rw [this]
  exact hc

theorem z_step87 (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (M : Nat → Nat) (hM : ZRead87 F.toEnv.cd M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (j : Nat) (hj : 1 ≤ j ∧ j < 7)
    (hc : F.toEnv.call fw (polyIn87 F.toEnv.cd 67844 j) = some Z') :
    Run F ⟨3117 + 27 * (j - 1), stZ87 fw hp, M, Z.length⟩ Z
      ⟨3117 + 27 * j, if j = 6 then stZ7 fw hp else stZ87 fw hp, writeMem M (1346 + 3080 * j) (Z'.take 3080), Z'.length⟩ Z' := by
  obtain ⟨h1, h2⟩ := hj
  have hr : (wxor (wmul Z.length 1) 0xc08) = 0 := by rw [hZ]; decide
  have hR := hM j (by omega)
  match j, h1, h2 with
  | 1, _, _ =>
    exact gZ2 F hp hh fw mx C fw fw 1346 1090 132 hp 258 67844 128 0x24ad318 Z' [] M _ _ hr (by rw [show (0x5c56 : Nat) = 22998 + 640 * 1 by decide, hR]; exact hc)
  | 2, _, _ =>
    exact gZ3 F hp hh fw mx C fw fw 1346 1090 132 hp 258 67844 128 0x24ad318 Z' [] M _ _ hr (by rw [show (0x5ed6 : Nat) = 22998 + 640 * 2 by decide, hR]; exact hc)
  | 3, _, _ =>
    exact gZ4 F hp hh fw mx C fw fw 1346 1090 132 hp 258 67844 128 0x24ad318 Z' [] M _ _ hr (by rw [show (0x6156 : Nat) = 22998 + 640 * 3 by decide, hR]; exact hc)
  | 4, _, _ =>
    exact gZ5 F hp hh fw mx C fw fw 1346 1090 132 hp 258 67844 128 0x24ad318 Z' [] M _ _ hr (by rw [show (0x63d6 : Nat) = 22998 + 640 * 4 by decide, hR]; exact hc)
  | 5, _, _ =>
    exact gZ6 F hp hh fw mx C fw fw 1346 1090 132 hp 258 67844 128 0x24ad318 Z' [] M _ _ hr (by rw [show (0x6656 : Nat) = 22998 + 640 * 5 by decide, hR]; exact hc)
  | 6, _, _ =>
    exact gZ7 F hp hh fw mx C fw fw 1346 1090 132 hp 258 67844 128 0x24ad318 Z' [] M _ _ hr (by rw [show (0x68d6 : Nat) = 22998 + 640 * 6 by decide, hR]; exact hc)

/-- The forward call j (0 ≤ j < 7) answered the word 1: the frame returns the failure word. -/
theorem z_bad87 (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (M : Nat → Nat) (j : Nat) (hj : j < 7) :
    RunEnd F ⟨3117 + 27 * j, if j = 6 then stZ7 fw hp else stZ87 fw hp, M, (wordBytes 1).length⟩ (wordBytes 1)
      (.ret failW) := by
  unfold failW
  rw [← fail_ret (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  have a1 : (wxor (wmul (wordBytes 1).length 1) 0xc08) ≠ 0 := by rw [wb1_len]; decide
  have a2 : (if 32 = (wmul (wordBytes 1).length 1) then 1 else 0) ≠ 0 := by rw [wb1_len]; decide
  have a4 : 0 + 32 ≤ (wordBytes 1).length := by rw [wb1_len]; decide
  match j, hj with
  | 0, _ => exact gZBad1 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 1, _ => exact gZBad2 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 2, _ => exact gZBad3 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 3, _ => exact gZBad4 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 4, _ => exact gZBad5 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 5, _ => exact gZBad6 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 6, _ => exact gZBad7 F hp hh fw mx C _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4

/-- The first 64 bytes of the copied signature: the commitment hash c~. -/
theorem memD_ct87 (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) :
    readMem (mstore (mstore (memD87 cd B Z) 64 0x8682) 0x597a 64) 0x599a 64 = ctIn87 cd := by
  have hl : ∀ L : List Nat, (L.take 3080).length ≤ 3080 := fun L => List.length_take_le 3080 L
  rw [rm_mstore_out _ _ _ _ _ (Or.inr (by omega)), rm_mstore_out _ _ _ _ _ (Or.inr (by omega))]
  unfold memD87 memZ87
  rw [rm_wm_out _ _ _ _ _ (Or.inr (by have := hl (Z 6); omega)), rm_wm_out _ _ _ _ _ (Or.inr (by have := hl (Z 5); omega)),
    rm_wm_out _ _ _ _ _ (Or.inr (by have := hl (Z 4); omega)), rm_wm_out _ _ _ _ _ (Or.inr (by have := hl (Z 3); omega)),
    rm_wm_out _ _ _ _ _ (Or.inr (by have := hl (Z 2); omega)), rm_wm_out _ _ _ _ _ (Or.inr (by have := hl (Z 1); omega)),
    rm_wm_out _ _ _ _ _ (Or.inr (by have := hl (Z 0); omega)), rm_wm_in _ _ _ _ _ (by omega) (by simp [sigIn87])]
  apply List.ext_getElem
  · simp [sigIn87, ctIn87]
  · intro i h1 h2
    simp [sigIn87, ctIn87]

/-- The stack at pc 3458. -/
def stC87 (fw hp : Nat) : List Nat :=
  [1, 24754, fw, 128, 22906, 0, 1346, 1090, 132, hp, 258, 67844, 786, 128, 0xfdb52ce7, 0x24ad318]

/-- The memory at pc 3458, after the helper's answer T on c~. -/
def memC87 (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) (T : List Nat) : Nat → Nat :=
  writeMem (mstore (mstore (memD87 cd B Z) 64 34434) 22906 64) 24754 (T.take 136)

/-- **The end of `decode`**: after the seventh 3080-byte answer, the helper call on c~ (pc 3457). -/
theorem z_dec87 (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (cd : Nat → UInt8) (B : List Nat)
    (Z : Nat → List Nat) (T : List Nat) (hZ : (Z 6).length = 3080) (hc : F.toEnv.call hp (ctIn87 cd) = some T) :
    Run F ⟨3279, stZ7 fw hp, memD87 cd B Z, (Z 6).length⟩ (Z 6) ⟨3458, stC87 fw hp, memC87 cd B Z T, T.length⟩ T := by
  have r := gDec F hp hh fw mx C fw 1346 1090 132 hp 258 67844 128 0x24ad318 T [] (memD87 cd B Z)
    (Z 6).length (Z 6) (by rw [hZ]; decide) (by rw [memD_ct87]; exact hc)
  exact r

end L17f
