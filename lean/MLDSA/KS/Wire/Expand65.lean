/- SPDX-License-Identifier: MIT
   expandKey on the bytecode, explicit ML-DSA-65 wire keys (as Expand44.lean for ML-DSA-44):
   the run from pc 0 to RETURN (`run65`), the returned bytes (`out65`), the decoding of `Wire.lean`
   on the same bytes (`decode65`, `ser65`) and the statement `expandKey65_explicit`.
   Written by an L6 template from Expand44.lean; the level constants are those of Wire/Paths.lean. -/
import MLDSA.KS.Wire.Expand44

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem cdword_mask4_65 (cd : Nat → UInt8) (a : Nat) :
    wshr 224 (wshl 8 (cdword cd a)) = wordN 4 (fun x => (cd x).toNat) (a + 1) := by
  have hc := (cd a).toNat_lt
  have hM := wordN_lt 4 (fun x => (cd x).toNat) (a + 1) (fun i _ => (cd _).toNat_lt)
  have hR := wordN_lt 27 (fun x => (cd x).toNat) (a + (1 + 4)) (fun i _ => (cd _).toNat_lt)
  have h1 : wordN 1 (fun x => (cd x).toNat) a = (cd a).toNat := by simp [wordN]
  rw [cdword_eq, show (32 : Nat) = 1 + 4 + 27 from rfl, wordN_add, wordN_add, h1]
  unfold wshr wshl W
  rw [if_pos (by decide), if_pos (by decide)]
  simp only [Nat.reducePow] at *
  omega

/-- The calldata of `expandKey(bytes)` with an ML-DSA-65 explicit key of mode 0 and full mask. -/
structure CD65 (E : Env3) : Prop where
  head : ∀ i, i < 68 → (E.toEnv.cd i).toNat = (expandHead 0x67c5).getD i 0
  size : E.cdsize = 26660
  value : E.callvalue = 0
  hdr : ∀ i, i < 5 → (E.toEnv.cd (68 + i)).toNat = ([0x80, 0x3f, 0xff, 0xff, 0xff] : List Nat).getD i 0

/-- The memory that expandKey returns from, on the explicit path of ML-DSA-65. -/
def mem65 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 : Nat) : Nat → Nat :=
  wAExit_mem E (polysMem E.toEnv.cd (polysMem E.toEnv.cd (writeMem (mstore (mstore (mstore (mstore (mstore (mstore (mstore
    (mstore (mstore (mstore (mstore mem 64 128) 64 224) 128 (wand v44 0xffffffffffffffffffffffffffffffffffffffff)) 160 (wand v65 0xffffffffffffffffffffffffffffffffffffffff)) 192
    (wand v87 0xffffffffffffffffffffffffffffffffffffffff)) 64 320) 224 (wand h44 0xffffffffffffffffffffffffffffffffffffffff)) 256 (wand h65 0xffffffffffffffffffffffffffffffffffffffff)) 288
    (wand h87 0xffffffffffffffffffffffffffffffffffffffff)) 64 0x9d00) 0x9ca0 64) 0x9cc0 ((List.range 64).map fun i => (E.toEnv.cd (73 + i)).toNat))
    0x83e0 137 6) 0x820 (137 + 736 * 6) 30) 0x94e0 0x820

theorem run65 (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (D : CD65 E)
    (hv : wand v65 0xffffffffffffffffffffffffffffffffffffffff ≠ 0) :
    RunEnd E ⟨0, S, mem, rds⟩ buf
      (.ret (readMem (mem65 E mem v44 v65 v87 h44 h65 h87) (wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x94e0))) := by
  have c0 : cdword E.toEnv.cd 0 = 0xf7c01dce00000000000000000000000000000000000000000000000000000000 := by
    rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have c4 : cdword E.toEnv.cd 4 = 32 := by rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have c36 : cdword E.toEnv.cd 36 = 0x67c5 := by rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have w36 : wadd 4 32 = 36 := by decide +kernel
  have b0 : (E.toEnv.cd 68).toNat = 128 := D.hdr 0 (by decide)
  have hmk : wordN 4 (fun x => (E.toEnv.cd x).toNat) 69 = 0x3fffffff := by
    rw [wordN_congr 4 _ (fun x => ([0x80, 0x3f, 0xff, 0xff, 0xff] : List Nat).getD (x - 68) 0) 69 (fun i hi => by
      show (E.toEnv.cd (69 + i)).toNat = _
      rw [show 69 + i = 68 + (1 + i) by omega, D.hdr (1 + i) (by omega)]
      congr 1; omega)]
    decide +kernel
  have s0 := wExp65_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [D.size]; decide +kernel) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel)
    (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) D.value
    (by rw [D.size]; decide +kernel) (by rw [c4]; decide +kernel) (by rw [c4, D.size]; decide +kernel)
    (by rw [c4, w36, c36]; decide +kernel) (by rw [c4, w36, c36, D.size]; decide +kernel)
  rw [c4, w36, c36, c0, show wadd 36 32 = 68 by decide +kernel,
    show wshr 224 0xf7c01dce00000000000000000000000000000000000000000000000000000000 = 0xf7c01dce by
      decide +kernel] at s0
  have s1 := wExp65_1 E v44 v65 v87 h44 h65 h87 C 68 0xf7c01dce S (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [cdword_mask4_65, hmk])
    (by rw [show wand v65 0xffffffffffffffffffffffffffffffffffffffff % 2^256 = wand v65 0xffffffffffffffffffffffffffffffffffffffff from Nat.mod_eq_of_lt (by unfold wand; exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)), if_neg hv]; decide +kernel)
    (by decide +kernel)
  rw [show wadd (wadd 1 (wadd 68 4)) 64 = 137 by decide +kernel, show wadd 1 (wadd 68 4) = 73 by decide +kernel] at s1
  exact run_end s0 (run_end s1 (run_end
    (t1_loop E v44 v65 v87 h44 h65 h87 C 0x9ca0 5 320 6 _ 68 0x67c5 37 300 _ 0x94e0 0x820 0xf7c01dce S
      rds buf (by decide) 6 0x83e0 137 _ (by decide) (by decide))
    (run_end (wT1Exit E v44 v65 v87 h44 h65 h87 C 0x9ca0 0x9ca0 5 (137 + 736 * 6) 320 6
      ((wand h65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 0x67c5 37 300 ((wand v65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x94e0 0x820 0xf7c01dce S _ rds buf (by decide))
    (run_end (a_loop E v44 v65 v87 h44 h65 h87 C 37 5 320 6 ((wand h65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 0x67c5 300
      ((wand v65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x94e0 0x820 0xf7c01dce 30 S rds buf (by decide +kernel)
      (by
        intro f hf
        rw [show wsub 256 (wand 37 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 224 by decide +kernel, cdword_mask4_65, hmk]
        revert f; decide)
      30 0 0x820 (137 + 736 * 6) _ (by decide) (by decide) (by decide) (by decide))
    (wAExit E v44 v65 v87 h44 h65 h87 C 37 5 (0x820 + 1056 * 30) 320 6 ((wand h65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) (0 + 30)
      68 0x67c5 (137 + 736 * 6 + 736 * 30) ((wand v65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x94e0 0x820 0xf7c01dce S _ rds buf
      (by decide +kernel) (by decide +kernel))))))

theorem out65 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 : Nat) :
    readMem (mem65 E mem v44 v65 v87 h44 h65 h87) (wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x94e0) =
      wbytes 32 ++ (wbytes 0x94e0 ++ (polysBytes E.toEnv.cd (137 + 736 * 6) 30 ++ (polysBytes E.toEnv.cd 137 6 ++
        (wbytes 64 ++ (List.range 64).map fun i => (E.toEnv.cd (73 + i)).toNat)))) := by
  unfold mem65 wAExit_mem
  rw [show wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0 = 0x7e0 by decide +kernel, show wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = 0x800 by decide +kernel,
    show wadd 64 0x94e0 = 32 + (32 + (31680 + (6336 + (32 + 64)))) by decide +kernel]
  simp only [mstore_wm, polysMem_eq]
  rw [readMem_add, readMem_add, readMem_add, readMem_add, readMem_add]
  simp only [Nat.reduceAdd, Nat.reduceMul]
  simp (disch := simp only [wbytes_length, polysBytes_length, List.length_map, List.length_range,
      Nat.reduceMul, Nat.reduceAdd, Nat.reduceLeDiff, Nat.le_refl, or_true, true_or, Nat.reduceEqDiff])
    only [readMem_exact3, readMem_disj]

/-- The key that the explicit ML-DSA-65 wire key at 68 in the calldata decodes to. -/
def key65 (cd : Nat → UInt8) : Key :=
  ⟨Wire.toMatrix (Wire.rows .l65 (wPolys cd 4553 30)), ((wPolys cd 137 6).map List.toArray).toArray,
    cdBytes cd 73 64⟩

theorem decode65 (H : Xof) (cd : Nat → UInt8) (hh : cdBytes cd 68 5 = Wire.headerBytes .l65 false 0x3fffffff) :
    Wire.decode H (cdBytes cd 68 26565) = .ok (.l65, key65 cd) := by
  have hw : cdBytes cd 68 26565 = Wire.headerBytes .l65 false 0x3fffffff ++ ([] ++ (cdBytes cd 73 64 ++
      (((List.range 6).flatMap fun i => cdBytes cd (137 + 736 * i) 736) ++
      (((List.range 30).flatMap fun i => cdBytes cd (4553 + 736 * i) 736) ++ [])))) := by
    rw [show (26565 : Nat) = 5 + (64 + (736 * 6 + 736 * 30)) from rfl, cdBytes_add, cdBytes_add, cdBytes_add,
      cdBytes_flat, cdBytes_flat, hh, List.nil_append, List.append_nil]
  unfold Wire.decode
  rw [hw, Wire.header_bytes _ _ _ _ (by decide)]
  dsimp only [Wire.andThen]
  unfold Wire.seed
  rw [if_pos (by decide)]
  dsimp only
  rw [List.nil_append, Wire.take_append _ _ 64 (cdBytes_length _ _ _),
    show Level.l65.k * Level.l65.l = 30 from rfl, show Level.l65.k = 6 from rfl]
  dsimp only
  rw [many_poly23 cd 137 6 _ (fun f r _ => by simp)]
  dsimp only
  rw [many_poly23 cd 4553 30 _ (fun f r hf => by
    unfold Wire.polyA
    rw [if_pos (by have := Wire.full_bit 30 f hf; simpa using this)])]
  simp only [List.length_nil, if_true]
  rfl

theorem partA65 (cd : Nat → UInt8) :
    ((key65 cd).a.toList.flatMap fun row => row.toList.flatMap serializePoly) =
      (List.range 30).flatMap fun f => serializePoly (Wire.fields23 32 (cdBytes cd (4553 + 736 * f) 736)).toArray := by
  have := flat2 (fun f => serializePoly (Wire.fields23 32 (cdBytes cd (4553 + 736 * f) 736)).toArray) 5 6
  rw [← this]
  simp only [key65, Wire.toMatrix, Wire.rows, List.toList_toArray, List.flatMap_map, List.map_map]
  apply MLDSA.FIPS204.flatMap_congr
  intro i hi
  simp only [Function.comp_apply, List.toList_toArray, List.flatMap_map, show Level.l65.l = 5 from rfl]
  apply MLDSA.FIPS204.flatMap_congr
  intro j hj
  have hi' : i < 6 := List.mem_range.mp hi
  have hj' := List.mem_range.mp hj
  simp only [wPolys]
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
  rfl

theorem partT65 (cd : Nat → UInt8) :
    (key65 cd).t.toList.flatMap serializePoly =
      (List.range 6).flatMap fun i => serializePoly (Wire.fields23 32 (cdBytes cd (137 + 736 * i) 736)).toArray := by
  simp only [key65, wPolys, List.toList_toArray, List.map_map, List.flatMap_map]
  rfl

theorem ser65 (cd : Nat → UInt8) :
    (serialize (key65 cd)).map UInt8.toNat =
      polysBytes cd (137 + 736 * 6) 30 ++ (polysBytes cd 137 6 ++
        (wbytes 64 ++ (List.range 64).map fun i => (cd (73 + i)).toNat)) := by
  unfold serialize
  rw [partA65, partT65]
  simp only [List.map_append, List.map_flatMap, wordBE_bytes, List.append_assoc]
  rfl

theorem ser65_length (cd : Nat → UInt8) : (serialize (key65 cd)).length = 0x94e0 := by
  rw [← List.length_map (f := UInt8.toNat), ser65]
  simp only [List.length_append, polysBytes_length, wbytes_length, List.length_map, List.length_range]

/-- **expandKey, explicit ML-DSA-65 keys.** As `expandKey44_explicit`: a call `expandKey(wire)` with a
    wire key of mode 0 at level 65 whose mask names every polynomial of Â returns the ABI encoding of
    `B`, where `Wire.expand H wire = .ok (.l65, B)`. -/
theorem expandKey65_explicit (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (H : Xof) (wire : Bytes)
    (D : ExpandCall E wire) (hlen : wire.length = 26565)
    (hhead : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff)
    (hv : wand v65 0xffffffffffffffffffffffffffffffffffffffff ≠ 0) :
    ∃ B, Wire.expand H wire = .ok (.l65, B) ∧
      RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes B.length ++ B.map UInt8.toNat))) := by
  have hbn : ∀ i, i < 5 → ((Wire.headerBytes .l65 false 0x3fffffff).getD i 0).toNat = ([0x80, 0x3f, 0xff, 0xff, 0xff] : List Nat).getD i 0 := by
    decide
  have hb : ∀ i, i < 5 → (E.toEnv.cd (68 + i)).toNat = ([0x80, 0x3f, 0xff, 0xff, 0xff] : List Nat).getD i 0 := by
    intro i hi
    have e : wire.getD i 0 = (wire.take 5).getD i 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
    rw [D.body i (by omega), e, hhead, hbn i hi]
  have DL : CD65 E := ⟨by rw [← hlen]; exact D.head, by rw [D.size, hlen], D.value, hb⟩
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  rw [hlen] at hw
  have hh : cdBytes E.toEnv.cd 68 5 = Wire.headerBytes .l65 false 0x3fffffff := by
    rw [← hhead, ← hw, show (26565 : Nat) = 5 + 26560 from rfl, cdBytes_add,
      List.take_left' (cdBytes_length _ _ _)]
  refine ⟨serialize (key65 E.toEnv.cd), ?_, ?_⟩
  · unfold Wire.expand
    rw [← hw, decode65 H E.toEnv.cd hh]
  · have r := run65 E v44 v65 v87 h44 h65 h87 C S mem rds buf DL hv
    rw [out65, ← ser65] at r
    rw [ser65_length]
    exact r

end MLDSA.KS.Wire
