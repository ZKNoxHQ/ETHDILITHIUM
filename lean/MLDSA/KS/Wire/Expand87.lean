/- SPDX-License-Identifier: MIT
   expandKey on the bytecode, explicit ML-DSA-87 wire keys (as Expand44.lean for ML-DSA-44):
   the run from pc 0 to RETURN (`run87`), the returned bytes (`out87`), the decoding of `Wire.lean`
   on the same bytes (`decode87`, `ser87`) and the statement `expandKey87_explicit`.
   Written by an L6 template from Expand44.lean; the level constants are those of Wire/Paths.lean. -/
import MLDSA.KS.Wire.Expand44

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem cdword_mask7_87 (cd : Nat → UInt8) (a : Nat) :
    wshr 200 (wshl 8 (cdword cd a)) = wordN 7 (fun x => (cd x).toNat) (a + 1) := by
  have hc := (cd a).toNat_lt
  have hM := wordN_lt 7 (fun x => (cd x).toNat) (a + 1) (fun i _ => (cd _).toNat_lt)
  have hR := wordN_lt 24 (fun x => (cd x).toNat) (a + (1 + 7)) (fun i _ => (cd _).toNat_lt)
  have h1 : wordN 1 (fun x => (cd x).toNat) a = (cd a).toNat := by simp [wordN]
  rw [cdword_eq, show (32 : Nat) = 1 + 7 + 24 from rfl, wordN_add, wordN_add, h1]
  unfold wshr wshl W
  rw [if_pos (by decide), if_pos (by decide)]
  simp only [Nat.reducePow] at *
  omega

/-- The calldata of `expandKey(bytes)` with an ML-DSA-87 explicit key of mode 0 and full mask. -/
structure CD87 (E : Env3) : Prop where
  head : ∀ i, i < 68 → (E.toEnv.cd i).toNat = (expandHead 0xb848).getD i 0
  size : E.cdsize = 47268
  value : E.callvalue = 0
  hdr : ∀ i, i < 8 → (E.toEnv.cd (68 + i)).toNat = ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD i 0

/-- The memory that expandKey returns from, on the explicit path of ML-DSA-87. -/
def mem87 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 : Nat) : Nat → Nat :=
  wAExit_mem E (polysMem E.toEnv.cd (polysMem E.toEnv.cd (writeMem (mstore (mstore (mstore (mstore (mstore (mstore (mstore
    (mstore (mstore (mstore (mstore mem 64 128) 64 224) 128 (wand v44 0xffffffffffffffffffffffffffffffffffffffff)) 160 (wand v65 0xffffffffffffffffffffffffffffffffffffffff)) 192
    (wand v87 0xffffffffffffffffffffffffffffffffffffffff)) 64 320) 224 (wand h44 0xffffffffffffffffffffffffffffffffffffffff)) 256 (wand h65 0xffffffffffffffffffffffffffffffffffffffff)) 288
    (wand h87 0xffffffffffffffffffffffffffffffffffffffff)) 64 0x11080) 0x11020 64) 0x11040 ((List.range 64).map fun i => (E.toEnv.cd (76 + i)).toNat))
    0xef20 140 8) 0x820 (140 + 736 * 8) 56) 0x10860 0x820

theorem run87 (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (D : CD87 E)
    (hv : wand v87 0xffffffffffffffffffffffffffffffffffffffff ≠ 0) :
    RunEnd E ⟨0, S, mem, rds⟩ buf
      (.ret (readMem (mem87 E mem v44 v65 v87 h44 h65 h87) (wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x10860))) := by
  have c0 : cdword E.toEnv.cd 0 = 0xf7c01dce00000000000000000000000000000000000000000000000000000000 := by
    rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have c4 : cdword E.toEnv.cd 4 = 32 := by rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have c36 : cdword E.toEnv.cd 36 = 0xb848 := by rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have w36 : wadd 4 32 = 36 := by decide +kernel
  have b0 : (E.toEnv.cd 68).toNat = 192 := D.hdr 0 (by decide)
  have hmk : wordN 7 (fun x => (E.toEnv.cd x).toNat) 69 = 0xffffffffffffff := by
    rw [wordN_congr 7 _ (fun x => ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD (x - 68) 0) 69 (fun i hi => by
      show (E.toEnv.cd (69 + i)).toNat = _
      rw [show 69 + i = 68 + (1 + i) by omega, D.hdr (1 + i) (by omega)]
      congr 1; omega)]
    decide +kernel
  have s0 := wExp87_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [D.size]; decide +kernel) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel)
    (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) D.value
    (by rw [D.size]; decide +kernel) (by rw [c4]; decide +kernel) (by rw [c4, D.size]; decide +kernel)
    (by rw [c4, w36, c36]; decide +kernel) (by rw [c4, w36, c36, D.size]; decide +kernel)
  rw [c4, w36, c36, c0, show wadd 36 32 = 68 by decide +kernel,
    show wshr 224 0xf7c01dce00000000000000000000000000000000000000000000000000000000 = 0xf7c01dce by
      decide +kernel] at s0
  have s1 := wExp87_1 E v44 v65 v87 h44 h65 h87 C 68 0xf7c01dce S (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [cdword_mask7_87, hmk])
    (by rw [show wand v87 0xffffffffffffffffffffffffffffffffffffffff % 2^256 = wand v87 0xffffffffffffffffffffffffffffffffffffffff from Nat.mod_eq_of_lt (by unfold wand; exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)), if_neg hv]; decide +kernel)
    (by decide +kernel)
  rw [show wadd (wadd 1 (wadd 68 7)) 64 = 140 by decide +kernel, show wadd 1 (wadd 68 7) = 76 by decide +kernel] at s1
  exact run_end s0 (run_end s1 (run_end
    (t1_loop E v44 v65 v87 h44 h65 h87 C 0x11020 7 320 8 _ 68 0xb848 63 300 _ 0x10860 0x820 0xf7c01dce S
      rds buf (by decide) 8 0xef20 140 _ (by decide) (by decide))
    (run_end (wT1Exit E v44 v65 v87 h44 h65 h87 C 0x11020 0x11020 7 (140 + 736 * 8) 320 8
      ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 0xb848 63 300 ((wand v87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x10860 0x820 0xf7c01dce S _ rds buf (by decide))
    (run_end (a_loop E v44 v65 v87 h44 h65 h87 C 63 7 320 8 ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 0xb848 300
      ((wand v87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x10860 0x820 0xf7c01dce 56 S rds buf (by decide +kernel)
      (by
        intro f hf
        rw [show wsub 256 (wand 63 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 200 by decide +kernel, cdword_mask7_87, hmk]
        revert f; decide)
      56 0 0x820 (140 + 736 * 8) _ (by decide) (by decide) (by decide) (by decide))
    (wAExit E v44 v65 v87 h44 h65 h87 C 63 7 (0x820 + 1056 * 56) 320 8 ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) (0 + 56)
      68 0xb848 (140 + 736 * 8 + 736 * 56) ((wand v87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x10860 0x820 0xf7c01dce S _ rds buf
      (by decide +kernel) (by decide +kernel))))))

theorem out87 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 : Nat) :
    readMem (mem87 E mem v44 v65 v87 h44 h65 h87) (wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x10860) =
      wbytes 32 ++ (wbytes 0x10860 ++ (polysBytes E.toEnv.cd (140 + 736 * 8) 56 ++ (polysBytes E.toEnv.cd 140 8 ++
        (wbytes 64 ++ (List.range 64).map fun i => (E.toEnv.cd (76 + i)).toNat)))) := by
  unfold mem87 wAExit_mem
  rw [show wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0 = 0x7e0 by decide +kernel, show wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = 0x800 by decide +kernel,
    show wadd 64 0x10860 = 32 + (32 + (59136 + (8448 + (32 + 64)))) by decide +kernel]
  simp only [mstore_wm, polysMem_eq]
  rw [readMem_add, readMem_add, readMem_add, readMem_add, readMem_add]
  simp only [Nat.reduceAdd, Nat.reduceMul]
  simp (disch := simp only [wbytes_length, polysBytes_length, List.length_map, List.length_range,
      Nat.reduceMul, Nat.reduceAdd, Nat.reduceLeDiff, Nat.le_refl, or_true, true_or, Nat.reduceEqDiff])
    only [readMem_exact3, readMem_disj]

/-- The key that the explicit ML-DSA-87 wire key at 68 in the calldata decodes to. -/
def key87 (cd : Nat → UInt8) : Key :=
  ⟨Wire.toMatrix (Wire.rows .l87 (wPolys cd 6028 56)), ((wPolys cd 140 8).map List.toArray).toArray,
    cdBytes cd 76 64⟩

theorem decode87 (H : Xof) (cd : Nat → UInt8) (hh : cdBytes cd 68 8 = Wire.headerBytes .l87 false 0xffffffffffffff) :
    Wire.decode H (cdBytes cd 68 47176) = .ok (.l87, key87 cd) := by
  have hw : cdBytes cd 68 47176 = Wire.headerBytes .l87 false 0xffffffffffffff ++ ([] ++ (cdBytes cd 76 64 ++
      (((List.range 8).flatMap fun i => cdBytes cd (140 + 736 * i) 736) ++
      (((List.range 56).flatMap fun i => cdBytes cd (6028 + 736 * i) 736) ++ [])))) := by
    rw [show (47176 : Nat) = 8 + (64 + (736 * 8 + 736 * 56)) from rfl, cdBytes_add, cdBytes_add, cdBytes_add,
      cdBytes_flat, cdBytes_flat, hh, List.nil_append, List.append_nil]
  unfold Wire.decode
  rw [hw, Wire.header_bytes _ _ _ _ (by decide)]
  dsimp only [Wire.andThen]
  unfold Wire.seed
  rw [if_pos (by decide)]
  dsimp only
  rw [List.nil_append, Wire.take_append _ _ 64 (cdBytes_length _ _ _),
    show Level.l87.k * Level.l87.l = 56 from rfl, show Level.l87.k = 8 from rfl]
  dsimp only
  rw [many_poly23 cd 140 8 _ (fun f r _ => by simp)]
  dsimp only
  rw [many_poly23 cd 6028 56 _ (fun f r hf => by
    unfold Wire.polyA
    rw [if_pos (by have := Wire.full_bit 56 f hf; simpa using this)])]
  simp only [List.length_nil, if_true]
  rfl

theorem partA87 (cd : Nat → UInt8) :
    ((key87 cd).a.toList.flatMap fun row => row.toList.flatMap serializePoly) =
      (List.range 56).flatMap fun f => serializePoly (Wire.fields23 32 (cdBytes cd (6028 + 736 * f) 736)).toArray := by
  have := flat2 (fun f => serializePoly (Wire.fields23 32 (cdBytes cd (6028 + 736 * f) 736)).toArray) 7 8
  rw [← this]
  simp only [key87, Wire.toMatrix, Wire.rows, List.toList_toArray, List.flatMap_map, List.map_map]
  apply MLDSA.FIPS204.flatMap_congr
  intro i hi
  simp only [Function.comp_apply, List.toList_toArray, List.flatMap_map, show Level.l87.l = 7 from rfl]
  apply MLDSA.FIPS204.flatMap_congr
  intro j hj
  have hi' : i < 8 := List.mem_range.mp hi
  have hj' := List.mem_range.mp hj
  simp only [wPolys]
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
  rfl

theorem partT87 (cd : Nat → UInt8) :
    (key87 cd).t.toList.flatMap serializePoly =
      (List.range 8).flatMap fun i => serializePoly (Wire.fields23 32 (cdBytes cd (140 + 736 * i) 736)).toArray := by
  simp only [key87, wPolys, List.toList_toArray, List.map_map, List.flatMap_map]
  rfl

theorem ser87 (cd : Nat → UInt8) :
    (serialize (key87 cd)).map UInt8.toNat =
      polysBytes cd (140 + 736 * 8) 56 ++ (polysBytes cd 140 8 ++
        (wbytes 64 ++ (List.range 64).map fun i => (cd (76 + i)).toNat)) := by
  unfold serialize
  rw [partA87, partT87]
  simp only [List.map_append, List.map_flatMap, wordBE_bytes, List.append_assoc]
  rfl

theorem ser87_length (cd : Nat → UInt8) : (serialize (key87 cd)).length = 0x10860 := by
  rw [← List.length_map (f := UInt8.toNat), ser87]
  simp only [List.length_append, polysBytes_length, wbytes_length, List.length_map, List.length_range]

/-- **expandKey, explicit ML-DSA-87 keys.** As `expandKey44_explicit`: a call `expandKey(wire)` with a
    wire key of mode 0 at level 87 whose mask names every polynomial of Â returns the ABI encoding of
    `B`, where `Wire.expand H wire = .ok (.l87, B)`. -/
theorem expandKey87_explicit (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (H : Xof) (wire : Bytes)
    (D : ExpandCall E wire) (hlen : wire.length = 47176)
    (hhead : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff)
    (hv : wand v87 0xffffffffffffffffffffffffffffffffffffffff ≠ 0) :
    ∃ B, Wire.expand H wire = .ok (.l87, B) ∧
      RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes B.length ++ B.map UInt8.toNat))) := by
  have hbn : ∀ i, i < 8 → ((Wire.headerBytes .l87 false 0xffffffffffffff).getD i 0).toNat = ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD i 0 := by
    decide
  have hb : ∀ i, i < 8 → (E.toEnv.cd (68 + i)).toNat = ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD i 0 := by
    intro i hi
    have e : wire.getD i 0 = (wire.take 8).getD i 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
    rw [D.body i (by omega), e, hhead, hbn i hi]
  have DL : CD87 E := ⟨by rw [← hlen]; exact D.head, by rw [D.size, hlen], D.value, hb⟩
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  rw [hlen] at hw
  have hh : cdBytes E.toEnv.cd 68 8 = Wire.headerBytes .l87 false 0xffffffffffffff := by
    rw [← hhead, ← hw, show (47176 : Nat) = 8 + 47168 from rfl, cdBytes_add,
      List.take_left' (cdBytes_length _ _ _)]
  refine ⟨serialize (key87 E.toEnv.cd), ?_, ?_⟩
  · unfold Wire.expand
    rw [← hw, decode87 H E.toEnv.cd hh]
  · have r := run87 E v44 v65 v87 h44 h65 h87 C S mem rds buf DL hv
    rw [out87, ← ser87] at r
    rw [ser87_length]
    exact r

end MLDSA.KS.Wire
