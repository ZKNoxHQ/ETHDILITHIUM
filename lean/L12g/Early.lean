/- SPDX-License-Identifier: MIT
   L12g: the accept path of the generic ML-DSA-65 verifier up to the response decoder, on `verifyInput`.

   From pc 0 of a frame of the verifier on `verifyInput blob digest sig` (3309-byte signature, key of the right
   shape), the pieces of L12 (ABI decoding, `_validate`) and L12g/Paths.lean (header check passed, transcript,
   `decode`) run to the hint call of the forward kernel and then to each of the five forward calls on the
   response polynomials. The inputs of these calls are the bytes of the signature (`hintIn`, `polyIn`):
   * `to_hint`: pc 0 → after the hint call (on `hintIn`);
   * `hint_to_z1`, `z_to_z2` … `z_to_z5`: the next forward call (on `polyIn j`) after an answer of 192 / 3080 bytes. -/
import L12g.Paths
import L12g.Sub
import MLDSA.KS.Host.Decode
set_option autoImplicit false

namespace L12g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12d

/-! ### Memory -/

theorem rm_wm_out (M : Nat → Nat) (a : Nat) (L : List Nat) (b n : Nat) (h : b + n ≤ a ∨ a + L.length ≤ b) :
    readMem (writeMem M a L) b n = readMem M b n := by
  unfold readMem
  apply List.map_congr_left
  intro i hi
  have := List.mem_range.mp hi
  unfold writeMem
  rw [if_neg (by omega)]

theorem rm_wm_in (M : Nat → Nat) (a : Nat) (L : List Nat) (b n : Nat) (h1 : a ≤ b) (h2 : b + n ≤ a + L.length) :
    readMem (writeMem M a L) b n = (L.drop (b - a)).take n := by
  apply List.ext_getElem
  · simp only [readMem, List.length_map, List.length_range, List.length_take, List.length_drop]; omega
  · intro i hi1 hi2
    simp only [readMem, List.getElem_map, List.getElem_range, List.getElem_take, List.getElem_drop, writeMem]
    rw [if_pos (by simp [readMem] at hi1; omega), List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem (by simp [readMem] at hi1; omega), Option.getD_some]
    congr 1
    simp [readMem] at hi1
    omega

theorem rm_wm_same (M : Nat → Nat) (a : Nat) (L : List Nat) (n : Nat) (h : L.length = n) :
    readMem (writeMem M a L) a n = L := by
  subst h; exact readMem_write_same M a L

theorem rm_mstore_out (M : Nat → Nat) (a v b n : Nat) (h : b + n ≤ a ∨ a + 32 ≤ b) :
    readMem (mstore M a v) b n = readMem M b n := by
  unfold readMem
  apply List.map_congr_left
  intro i hi
  have := List.mem_range.mp hi
  unfold mstore
  rw [if_neg (by omega)]

/-! ### The calldata -/

/-- The signature in the calldata of `verifyInput` (key of `blob.length` bytes). -/
theorem vi_sig (blob dig : List Nat) (hd : dig.length = 32) (sig : Bytes) (i : Nat) (hi : i < sig.length) :
    (cdOfL (verifyInput blob dig (sig.map UInt8.toNat)) (164 + blob.length + i)).toNat = (sig.getD i 0).toNat := by
  rw [vi_eq]
  have e : (pre4 ++ (wbytes 96 ++ (dig ++ (wbytes (128 + blob.length) ++ (wbytes blob.length ++
      (blob ++ wbytes (sig.map UInt8.toNat).length)))))).length = 164 + blob.length := by
    simp only [List.length_append, pre4, wbytes_length, hd, List.length_cons, List.length_nil]; omega
  have := cd_mid (pre4 ++ (wbytes 96 ++ (dig ++ (wbytes (128 + blob.length) ++ (wbytes blob.length ++
    (blob ++ wbytes (sig.map UInt8.toNat).length)))))) (List.replicate (ceil32 (sig.map UInt8.toNat).length -
      (sig.map UInt8.toNat).length) 0) sig i hi
  rw [e] at this
  simpa only [List.append_assoc] using this

/-- The input of the hint call: bytes 3216 .. 3308 of the signature (the last 32 bytes of z, then h). -/
def hintIn (cd : Nat → UInt8) (sg : Nat) : List Nat := (List.range 93).map fun i => (cd (sg + 3216 + i)).toNat

/-- The input of the forward call on response polynomial j: bytes 44 + 640 j .. 687 + 640 j of the signature
    (four bytes, then the 640 bytes of z_j). -/
def polyIn (cd : Nat → UInt8) (sg j : Nat) : List Nat := (List.range 644).map fun i => (cd (sg + 44 + 640 * j + i)).toNat

theorem hintIn_len (cd : Nat → UInt8) (sg : Nat) : (hintIn cd sg).length = 93 := by simp [hintIn]
theorem polyIn_len (cd : Nat → UInt8) (sg j : Nat) : (polyIn cd sg j).length = 644 := by simp [polyIn]

/-- The memory of the frame after the ABI decoding. -/
abbrev M0 : Nat → Nat := mstore (fun _ => 0) 64 128

/-- The memory after the transcript setup of `verify` and `decode`'s copy of the hint section. -/
def memT (cd : Nat → UInt8) : Nat → Nat :=
  writeMem (mstore (mstore (mstore (mstore M0 128 98) 224 0) 226 (cdword cd 36)) 64 258) 898 (hintIn cd 38276)

theorem w64 : wordAt (mstore (fun _ => 0) 64 128) 64 = 128 := by rw [rd_same]

/-- **From pc 0 to the answer of the hint call.** -/
theorem to_hint (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (dig : List Nat) (sig : Bytes)
    (Fr : Frame65 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (hd : dig.length = 32) (hB : B.length = 38112) (hs : sig.length = 3309) (hsh : shape .l65 B = true)
    (out : List Nat) (hc : F.toEnv.call fw (hintIn F.toEnv.cd 38276) = some out) :
    Run F ⟨0, [], fun _ => 0, 0⟩ []
      ⟨2063, 1 :: 38276 :: fw :: 1090 :: 0x955 :: 0 :: fw :: 1090 :: 898 :: 132 :: hp :: 258 :: 38276 :: 783 ::
        128 :: 0xfdb52ce7 :: 0x24ad318 :: [], writeMem (memT F.toEnv.cd) 898 (out.take 192), out.length⟩ out := by
  have hbl : (B.map UInt8.toNat).length = 38112 := by rw [List.length_map, hB]
  have hsl : (sig.map UInt8.toNat).length = 3309 := by rw [List.length_map, hs]
  have r := run_trans (abi65 F hp hh fw mx _ dig _ Fr hd (by omega) (by omega) [] (fun _ => 0) 0 [])
    (gGo F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ (by rw [hsl]; decide))
  rw [hbl] at r
  have r2 := run_trans r (gVal F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _
    (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl) (wsub_eq _ rfl))
  have hw : ∀ k, k + 32 ≤ 38112 → cdword F.toEnv.cd (132 + k) = blobWord B k := by
    intro k hk; rw [Fr.cd]; exact vi_word dig _ hd B k (by omega)
  have hshape := hsh
  unfold shape at hshape
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at hshape
  have hall : ∀ i, i < 36 → cdword F.toEnv.cd (132 + 1056 * i) = 32 := by
    intro i hi; rw [hw _ (by omega)]; exact hshape.1.2 i (by show i < 6 * (5 + 1); omega)
  have htr : cdword F.toEnv.cd (132 + 1056 * 36) = 64 := by rw [hw _ (by omega)]; exact hshape.2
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
      (hall 20 (by decide) : cdword F.toEnv.cd 0x5304 = 32), (hall 21 (by decide) : cdword F.toEnv.cd 0x5724 = 32),
      (hall 22 (by decide) : cdword F.toEnv.cd 0x5b44 = 32), (hall 23 (by decide) : cdword F.toEnv.cd 0x5f64 = 32),
      (hall 24 (by decide) : cdword F.toEnv.cd 0x6384 = 32), (hall 25 (by decide) : cdword F.toEnv.cd 0x67a4 = 32),
      (hall 26 (by decide) : cdword F.toEnv.cd 0x6bc4 = 32), (hall 27 (by decide) : cdword F.toEnv.cd 0x6fe4 = 32),
      (hall 28 (by decide) : cdword F.toEnv.cd 0x7404 = 32), (hall 29 (by decide) : cdword F.toEnv.cd 0x7824 = 32),
      (hall 30 (by decide) : cdword F.toEnv.cd 0x7c44 = 32), (hall 31 (by decide) : cdword F.toEnv.cd 0x8064 = 32),
      (hall 32 (by decide) : cdword F.toEnv.cd 0x8484 = 32), (hall 33 (by decide) : cdword F.toEnv.cd 0x88a4 = 32),
      (hall 34 (by decide) : cdword F.toEnv.cd 0x8cc4 = 32), (hall 35 (by decide) : cdword F.toEnv.cd 0x90e4 = 32),
      (htr : cdword F.toEnv.cd 0x9504 = 64)]
    decide))
  have r4 := run_trans r3 (gHint F hp hh fw mx Fr.code _ _ _ _ out [] _ 0 [] ?hc)
  case hc =>
    rw [w64, show wadd 128 130 = 258 by decide, show (258 : Nat) % 2^256 = 258 by decide,
      show wadd 258 640 = 898 by decide, show wadd 38276 0xc90 = 41492 by decide,
      rm_wm_same _ _ _ _ (by simp)]
    exact hc
  rw [w64, show wadd 128 130 = 258 by decide, show (258 : Nat) % 2^256 = 258 by decide,
    show wadd 258 640 = 898 by decide, show wadd 258 832 = 1090 by decide, show wadd 38276 0xc90 = 41492 by decide,
    show wadd 128 96 = 224 by decide, show wadd 128 98 = 226 by decide] at r4
  exact r4

/-! ### The hint section rejected -/

theorem wb1_len : (wordBytes 1).length = 32 := by simp [wordBytes]

/-- The failure word that `verify` returns. -/
theorem fail_ret (M : Nat → Nat) :
    readMem (mstore M 0 0xffffffff00000000000000000000000000000000000000000000000000000000) 0 32 =
      wbytes (0xffffffff * 2^224) := by
  rw [MLDSA.KS.Host.rm_mstore]; rfl

/-- **Invalid hints: the frame returns the failure word.** -/
theorem hint_bad (F : Env3) (hp hh fw mx : Nat) (hc' : List UInt8) (B : List UInt8) (dig : List Nat) (sig : Bytes)
    (Fr : Frame65 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (SC : SubCalls65 F hp fw mx hc')
    (hd : dig.length = 32) (hB : B.length = 38112) (hs : sig.length = 3309) (hsh : shape .l65 B = true)
    (hn : hintsNoble .l65 (MLDSA.KS.Hint.idxOf (cdOfL (hintIn F.toEnv.cd 38276)))
      (MLDSA.KS.Hint.cntOf (cdOfL (hintIn F.toEnv.cd 38276))) = none) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wbytes (0xffffffff * 2^224))) := by
  have hc := fwd_hints_none SC _ (hintIn_len _ _) hn
  have r := to_hint F hp hh fw mx B dig sig Fr hd hB hs hsh _ hc
  rw [← fail_ret (writeMem (writeMem (memT F.toEnv.cd) 898 ((wordBytes 1).take 192)) 0 (((wordBytes 1).drop 0).take 32))]
  exact run_end r (gHintBad F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _
    (by rw [wb1_len]; decide) (by rw [wb1_len]; decide) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide))

/-! ### The response polynomials -/

/-- The 3248 bytes c~ ‖ z that `decode` copies. -/
def sigIn (cd : Nat → UInt8) : List Nat := (List.range 3248).map fun i => (cd (38276 + i)).toNat

/-- The memory after the hint call (answer B) and the copy of c~ ‖ z. -/
def memZ (cd : Nat → UInt8) (B : List Nat) : Nat → Nat :=
  writeMem (writeMem (memT cd) 898 (B.take 192)) 16522 (sigIn cd)

theorem chunk_read (cd : Nat → UInt8) (j : Nat) (hj : j < 5) (M : Nat → Nat) :
    readMem (writeMem M 16522 (sigIn cd)) (16566 + 640 * j) 644 = polyIn cd 38276 j := by
  rw [rm_wm_in _ _ _ _ _ (by omega) (by simp [sigIn]; omega)]
  apply List.ext_getElem
  · simp [sigIn, polyIn]; omega
  · intro i h1 h2
    simp only [sigIn, polyIn, List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
    congr 2
    omega

/-- The stack of `decode` between the forward calls. -/
def stZ (fw hp : Nat) : List Nat :=
  [1, fw, 1090, 0x955, 0, fw, 1090, 898, 132, hp, 258, 38276, 783, 128, 0xfdb52ce7, 0x24ad318]

/-- **Valid hints (192 bytes): the forward call on z_0.** -/
theorem hint_to_z1 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (B Z : List Nat) (hB : B.length = 192)
    (hc : F.toEnv.call fw (polyIn F.toEnv.cd 38276 0) = some Z) :
    Run F ⟨2063, 1 :: 38276 :: fw :: 1090 :: 0x955 :: 0 :: fw :: 1090 :: 898 :: 132 :: hp :: 258 :: 38276 :: 783 ::
        128 :: 0xfdb52ce7 :: 0x24ad318 :: [], writeMem (memT F.toEnv.cd) 898 (B.take 192), B.length⟩ B
      ⟨2099, stZ fw hp, writeMem (memZ F.toEnv.cd B) 1090 (Z.take 3080), Z.length⟩ Z := by
  refine gZ1 F hp hh fw mx C 38276 fw 1090 fw 1090 898 132 hp 258 38276 128 0x24ad318 Z [] _ _ _ (by rw [hB]; decide) ?_
  rw [show wadd 1090 0x3c48 = 16522 by decide, show wadd 1090 0x3c74 = 16566 + 640 * 0 by decide]
  exact (chunk_read F.toEnv.cd 0 (by decide) _).symm ▸ hc

theorem zs_out (M : Nat → Nat) (L : List Nat) (a j : Nat) (ha : a + 3080 ≤ 16522) (N : Nat → Nat)
    (h : readMem M (16566 + 640 * j) 644 = readMem N (16566 + 640 * j) 644) :
    readMem (writeMem M a (L.take 3080)) (16566 + 640 * j) 644 = readMem N (16566 + 640 * j) 644 := by
  rw [rm_wm_out _ _ _ _ _ (Or.inr (by have := List.length_take_le 3080 L; omega))]
  exact h

end L12g
