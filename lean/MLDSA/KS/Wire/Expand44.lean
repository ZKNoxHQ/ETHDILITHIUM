/- SPDX-License-Identifier: MIT
   expandKey on the bytecode, explicit ML-DSA-44 wire keys: the run from pc 0 to RETURN (`run44`),
   the returned bytes (`out44`), the decoding of `Wire.lean` on the same bytes (`decode44`, `ser44`),
   and the statement `expandKey44_explicit`. -/
import MLDSA.KS.Wire.Region
namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The head of the calldata of `expandKey(bytes)` for a key of n bytes: selector, offset, length. -/
def expandHead (n : Nat) : List Nat :=
  [0xf7, 0xc0, 0x1d, 0xce] ++ wbytes 32 ++ wbytes n

theorem cdword_head (cd : Nat → UInt8) (n a : Nat) (ha : a + 32 ≤ 68)
    (h : ∀ i, i < 68 → (cd i).toNat = (expandHead n).getD i 0) :
    cdword cd a = wordN 32 (fun i => (expandHead n).getD i 0) a := by
  rw [cdword_eq]
  apply wordN_congr
  intro i hi
  exact h _ (by omega)

theorem cdword_top3 (cd : Nat → UInt8) (a : Nat) : ∃ R, R < 2^232 ∧
    cdword cd a = (cd a).toNat * 2^248 + (cd (a+1)).toNat * 2^240 + (cd (a+2)).toNat * 2^232 + R := by
  refine ⟨wordN 29 (fun x => (cd x).toNat) (a + 3), ?_, ?_⟩
  · have := wordN_lt 29 (fun x => (cd x).toNat) (a + 3) (fun i _ => (cd _).toNat_lt)
    rw [show (256:Nat)^29 = 2^232 by decide] at this
    exact this
  · rw [cdword_eq, show (32:Nat) = 3 + 29 from rfl, wordN_add, wordN_succ, wordN_succ, wordN_succ]
    simp only [wordN, List.range_zero, List.foldl_nil, Nat.zero_mul, Nat.zero_add, Nat.add_zero]
    rw [show (256:Nat)^29 = 2^232 by decide]
    have := (cd a).toNat_lt; have := (cd (a+1)).toNat_lt
    simp only [Nat.reducePow] at *
    omega

theorem cdword_byte0 (cd : Nat → UInt8) (a : Nat) : cdword cd a / 256 ^ (31 - 0) % 256 = (cd a).toNat := by
  obtain ⟨R, hR, h⟩ := cdword_top3 cd a
  have := (cd a).toNat_lt; have := (cd (a+1)).toNat_lt; have := (cd (a+2)).toNat_lt
  rw [h]
  simp only [Nat.reducePow, Nat.reduceSub] at *
  omega

theorem cdword_mask2 (cd : Nat → UInt8) (a : Nat) :
    wshr 240 (wshl 8 (cdword cd a)) = (cd (a+1)).toNat * 256 + (cd (a+2)).toNat := by
  obtain ⟨R, hR, h⟩ := cdword_top3 cd a
  have := (cd a).toNat_lt; have := (cd (a+1)).toNat_lt; have := (cd (a+2)).toNat_lt
  unfold wshr wshl W
  rw [if_pos (by decide), if_pos (by decide), h]
  simp only [Nat.reducePow] at *
  omega

/-- The calldata of `expandKey(bytes)` with an ML-DSA-44 explicit key of mode 0 and full mask. -/
structure CD44 (E : Env3) : Prop where
  head : ∀ i, i < 68 → (E.toEnv.cd i).toNat = (expandHead 0x39c3).getD i 0
  size : E.cdsize = 14884
  value : E.callvalue = 0
  mode : (E.toEnv.cd 68).toNat = 0x40
  mask1 : (E.toEnv.cd 69).toNat = 0xff
  mask2 : (E.toEnv.cd 70).toNat = 0xff

/-- The memory that expandKey returns from, on the explicit path of ML-DSA-44. -/
def mem44 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 : Nat) : Nat → Nat :=
  wAExit_mem E (polysMem E.toEnv.cd (polysMem E.toEnv.cd (writeMem (mstore (mstore (mstore (mstore (mstore (mstore (mstore
    (mstore (mstore (mstore (mstore mem 64 128) 64 224) 128 (wand v44 0xffffffffffffffffffffffffffffffffffffffff)) 160 (wand v65 0xffffffffffffffffffffffffffffffffffffffff)) 192
    (wand v87 0xffffffffffffffffffffffffffffffffffffffff)) 64 320) 224 (wand h44 0xffffffffffffffffffffffffffffffffffffffff)) 256 (wand h65 0xffffffffffffffffffffffffffffffffffffffff)) 288
    (wand h87 0xffffffffffffffffffffffffffffffffffffffff)) 64 0x5b00) 0x5aa0 64) 0x5ac0 ((List.range 64).map fun i => (E.toEnv.cd (71 + i)).toNat))
    0x4a20 135 4) 0x820 (135 + 736 * 4) 16) 0x52e0 0x820

theorem run44 (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (D : CD44 E)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0) :
    RunEnd E ⟨0, S, mem, rds⟩ buf
      (.ret (readMem (mem44 E mem v44 v65 v87 h44 h65 h87) (wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x52e0))) := by
  have c0 : cdword E.toEnv.cd 0 = 0xf7c01dce00000000000000000000000000000000000000000000000000000000 := by
    rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have c4 : cdword E.toEnv.cd 4 = 32 := by rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have c36 : cdword E.toEnv.cd 36 = 0x39c3 := by rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have w36 : wadd 4 32 = 36 := by decide +kernel
  have s0 := wExp44_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [D.size]; decide +kernel) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel)
    (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) D.value
    (by rw [D.size]; decide +kernel) (by rw [c4]; decide +kernel) (by rw [c4, D.size]; decide +kernel)
    (by rw [c4, w36, c36]; decide +kernel) (by rw [c4, w36, c36, D.size]; decide +kernel)
  rw [c4, w36, c36, c0, show wadd 36 32 = 68 by decide +kernel,
    show wshr 224 0xf7c01dce00000000000000000000000000000000000000000000000000000000 = 0xf7c01dce by
      decide +kernel] at s0
  have s1 := wExp44_1 E v44 v65 v87 h44 h65 h87 C 68 0xf7c01dce S (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (by decide), cdword_byte0, D.mode]; decide +kernel)
    (by rw [if_pos (by decide), cdword_byte0, D.mode]; decide +kernel)
    (by rw [cdword_mask2, D.mask1, D.mask2])
    (by rw [show wand v44 0xffffffffffffffffffffffffffffffffffffffff % 2^256 = wand v44 0xffffffffffffffffffffffffffffffffffffffff from Nat.mod_eq_of_lt (by unfold wand; exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)), if_neg hv]; decide +kernel)
    (by decide +kernel)
  rw [show wadd (wadd 1 (wadd 68 2)) 64 = 135 by decide +kernel, show wadd 1 (wadd 68 2) = 71 by decide +kernel] at s1
  exact run_end s0 (run_end s1 (run_end
    (t1_loop E v44 v65 v87 h44 h65 h87 C 0x5aa0 4 320 4 _ 68 0x39c3 23 300 _ 0x52e0 0x820 0xf7c01dce S
    rds buf (by decide) 4 0x4a20 135 _ (by decide) (by decide))
    (run_end (wT1Exit E v44 v65 v87 h44 h65 h87 C 0x5aa0 0x5aa0 4 (135 + 736 * 4) 320 4
    ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 0x39c3 23 300 ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 0xf7c01dce S _ rds buf
    (by decide))
    (run_end (a_loop E v44 v65 v87 h44 h65 h87 C 23 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 0x39c3 300
    ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 0xf7c01dce 16 S rds buf (by decide +kernel)
    (by
      intro f hf
      rw [show wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 240 by
        decide +kernel, cdword_mask2, D.mask1, D.mask2]
      revert f; decide)
    16 0 0x820 (135 + 736 * 4) _ (by decide) (by decide) (by decide) (by decide))
    (wAExit E v44 v65 v87 h44 h65 h87 C 23 4 (0x820 + 1056 * 16) 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) (0 + 16)
    68 0x39c3 (135 + 736 * 4 + 736 * 16) ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 0xf7c01dce S _ rds buf
    (by decide +kernel) (by decide +kernel))))))

theorem readMem_exact3 (m : Nat → Nat) (d : Nat) (L : List Nat) (n : Nat) (h : L.length = n) :
    readMem (writeMem m d L) d n = L := readMem_exact2 m d L n h

/-- The bytes that expandKey returns on the explicit path of ML-DSA-44: the ABI head (offset and
    length) and the polynomials of A, of t1, the length word of tr and tr, as the bytecode leaves them. -/
theorem out44 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 : Nat) :
    readMem (mem44 E mem v44 v65 v87 h44 h65 h87) (wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x52e0) =
      wbytes 32 ++ (wbytes 0x52e0 ++ (polysBytes E.toEnv.cd (135 + 736 * 4) 16 ++ (polysBytes E.toEnv.cd 135 4 ++
        (wbytes 64 ++ (List.range 64).map fun i => (E.toEnv.cd (71 + i)).toNat)))) := by
  unfold mem44 wAExit_mem
  rw [show wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0 = 0x7e0 by decide +kernel, show wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = 0x800 by decide +kernel,
    show wadd 64 0x52e0 = 32 + (32 + (16896 + (4224 + (32 + 64)))) by decide +kernel]
  simp only [mstore_wm, polysMem_eq]
  rw [readMem_add, readMem_add, readMem_add, readMem_add, readMem_add]
  simp only [Nat.reduceAdd, Nat.reduceMul]
  simp (disch := simp only [wbytes_length, polysBytes_length, List.length_map, List.length_range,
      Nat.reduceMul, Nat.reduceAdd, Nat.reduceLeDiff, Nat.le_refl, or_true, true_or, Nat.reduceEqDiff])
    only [readMem_exact3, readMem_disj]

theorem cdBytes_add (cd : Nat → UInt8) (a n m : Nat) :
    cdBytes cd a (n + m) = cdBytes cd a n ++ cdBytes cd (a + n) m := by
  unfold cdBytes
  rw [List.range_add, List.map_append, List.map_map]
  congr 1
  apply List.map_congr_left
  intro i _
  simp only [Function.comp_def, Nat.add_assoc]

theorem cdBytes_length (cd : Nat → UInt8) (a n : Nat) : (cdBytes cd a n).length = n := by
  simp [cdBytes]

theorem cdBytes_flat (cd : Nat → UInt8) (a : Nat) : ∀ n,
    cdBytes cd a (736 * n) = (List.range n).flatMap fun i => cdBytes cd (a + 736 * i) 736 := by
  intro n
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [Nat.mul_succ, cdBytes_add, ih, List.range_succ, List.flatMap_append]
    simp

/-- The polynomials of a wire key: k groups of 736 bytes from p, in 23-bit fields. -/
def wPolys (cd : Nat → UInt8) (p k : Nat) : List (List Nat) :=
  (List.range k).map fun i => Wire.fields23 32 (cdBytes cd (p + 736 * i) 736)

theorem poly23_chunk (cd : Nat → UInt8) (a : Nat) (r : Bytes) :
    Wire.poly23 (cdBytes cd a 736 ++ r) = .ok (Wire.fields23 32 (cdBytes cd a 736), r) := by
  unfold Wire.poly23
  rw [Wire.take_append _ _ 736 (cdBytes_length _ _ _)]
  rfl

theorem many_poly23 {parse : Nat → Wire.Parser (List Nat)} (cd : Nat → UInt8) (p n : Nat) (rest : Bytes)
    (hp : ∀ f r, f < n → parse f r = Wire.poly23 r) :
    Wire.many parse 0 n (((List.range n).flatMap fun i => cdBytes cd (p + 736 * i) 736) ++ rest) =
      .ok (wPolys cd p n, rest) := by
  have := Wire.many_encode parse (fun i => cdBytes cd (p + 736 * i) 736)
    (fun i => Wire.fields23 32 (cdBytes cd (p + 736 * i) 736)) n 0 rest
    (fun f r _ h2 => by rw [hp f _ (by omega), poly23_chunk])
  simp only [Nat.zero_add] at this
  exact this

/-- The key that the explicit ML-DSA-44 wire key at 68 in the calldata decodes to. -/
def key44 (cd : Nat → UInt8) : Key :=
  ⟨Wire.toMatrix (Wire.rows .l44 (wPolys cd 3079 16)), ((wPolys cd 135 4).map List.toArray).toArray,
    cdBytes cd 71 64⟩

theorem decode44 (H : Xof) (cd : Nat → UInt8) (h0 : (cd 68).toNat = 0x40) (h1 : (cd 69).toNat = 0xff)
    (h2 : (cd 70).toNat = 0xff) :
    Wire.decode H (cdBytes cd 68 14787) = .ok (.l44, key44 cd) := by
  have hh : cdBytes cd 68 3 = Wire.headerBytes .l44 false 0xffff := by
    have e0 : cd 68 = 64 := UInt8.toNat_inj.1 (by rw [h0]; rfl)
    have e1 : cd 69 = 255 := UInt8.toNat_inj.1 (by rw [h1]; rfl)
    have e2 : cd 70 = 255 := UInt8.toNat_inj.1 (by rw [h2]; rfl)
    simp only [cdBytes, List.range_succ, List.range_zero, List.nil_append, List.map_cons, List.map_nil,
      List.map_append, Nat.add_zero, Nat.reduceAdd, e0, e1, e2]
    decide
  have hw : cdBytes cd 68 14787 = Wire.headerBytes .l44 false 0xffff ++ ([] ++ (cdBytes cd 71 64 ++
      (((List.range 4).flatMap fun i => cdBytes cd (135 + 736 * i) 736) ++
      (((List.range 16).flatMap fun i => cdBytes cd (3079 + 736 * i) 736) ++ [])))) := by
    rw [show (14787 : Nat) = 3 + (64 + (736 * 4 + 736 * 16)) from rfl, cdBytes_add, cdBytes_add, cdBytes_add,
      cdBytes_flat, cdBytes_flat, hh, List.nil_append, List.append_nil]
  unfold Wire.decode
  rw [hw, Wire.header_bytes _ _ _ _ (by decide)]
  dsimp only [Wire.andThen]
  unfold Wire.seed
  rw [if_pos (by decide)]
  simp only [Wire.andThen]
  rw [List.nil_append, Wire.take_append _ _ 64 (cdBytes_length _ _ _),
    show Level.l44.k * Level.l44.l = 16 from rfl, show Level.l44.k = 4 from rfl]
  simp only [Wire.andThen]
  rw [many_poly23 cd 135 4 _ (fun f r _ => by simp)]
  simp only [Wire.andThen]
  rw [many_poly23 cd 3079 16 _ (fun f r hf => by
    unfold Wire.polyA
    rw [if_pos (by have := Wire.full_bit 16 f hf; simpa using this)])]
  simp only [Wire.andThen, List.length_nil, if_true]
  rfl

theorem flat2 {β : Type} (g : Nat → List β) (l : Nat) : ∀ k,
    ((List.range k).flatMap fun i => (List.range l).flatMap fun j => g (i * l + j)) =
      (List.range (k * l)).flatMap g := by
  intro k
  induction k with
  | zero => simp
  | succ k ih =>
    rw [List.range_succ, List.flatMap_append, ih, Nat.succ_mul, List.range_add, List.flatMap_append,
      List.flatMap_map]
    simp

theorem partA (cd : Nat → UInt8) :
    ((key44 cd).a.toList.flatMap fun row => row.toList.flatMap serializePoly) =
      (List.range 16).flatMap fun f => serializePoly (Wire.fields23 32 (cdBytes cd (3079 + 736 * f) 736)).toArray := by
  have := flat2 (fun f => serializePoly (Wire.fields23 32 (cdBytes cd (3079 + 736 * f) 736)).toArray) 4 4
  rw [← this]
  simp only [key44, Wire.toMatrix, Wire.rows, List.toList_toArray, List.flatMap_map, List.map_map]
  apply MLDSA.FIPS204.flatMap_congr
  intro i hi
  simp only [Function.comp_apply, List.toList_toArray, List.flatMap_map, show Level.l44.l = 4 from rfl]
  apply MLDSA.FIPS204.flatMap_congr
  intro j hj
  have hi' : i < 4 := List.mem_range.mp hi
  have hj' := List.mem_range.mp hj
  simp only [Function.comp_def, wPolys, Level.l]
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
  rfl

theorem partT (cd : Nat → UInt8) :
    (key44 cd).t.toList.flatMap serializePoly =
      (List.range 4).flatMap fun i => serializePoly (Wire.fields23 32 (cdBytes cd (135 + 736 * i) 736)).toArray := by
  simp only [key44, wPolys, List.toList_toArray, List.map_map, List.flatMap_map]
  rfl

theorem ser44 (cd : Nat → UInt8) :
    (serialize (key44 cd)).map UInt8.toNat =
      polysBytes cd (135 + 736 * 4) 16 ++ (polysBytes cd 135 4 ++
        (wbytes 64 ++ (List.range 64).map fun i => (cd (71 + i)).toNat)) := by
  unfold serialize
  rw [partA, partT]
  simp only [List.map_append, List.map_flatMap, wordBE_bytes, List.append_assoc]
  rfl



/-! ### expandKey on an explicit ML-DSA-44 wire key -/

/-- The call `expandKey(wire)` in canonical ABI encoding: selector, offset 32, length, the key and
    zero padding to a multiple of 32 bytes; no value. -/
structure ExpandCall (E : Env3) (wire : Bytes) : Prop where
  head : ∀ i, i < 68 → (E.toEnv.cd i).toNat = (expandHead wire.length).getD i 0
  body : ∀ i, i < wire.length → E.toEnv.cd (68 + i) = wire.getD i 0
  size : E.cdsize = 68 + 32 * ((wire.length + 31) / 32)
  value : E.callvalue = 0

theorem cdBytes_wire (cd : Nat → UInt8) (wire : Bytes) (h : ∀ i, i < wire.length → cd (68 + i) = wire.getD i 0) :
    cdBytes cd 68 wire.length = wire := by
  apply List.ext_getElem
  · exact cdBytes_length _ _ _
  · intro i h1 h2
    simp only [cdBytes, List.getElem_map, List.getElem_range]
    rw [h i h2, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
    rfl

theorem ser44_length (cd : Nat → UInt8) : (serialize (key44 cd)).length = 0x52e0 := by
  rw [← List.length_map (f := UInt8.toNat), ser44]
  simp only [List.length_append, polysBytes_length, wbytes_length, List.length_map, List.length_range]

/-- **expandKey, explicit ML-DSA-44 keys.** On the pinned bytecode of `ZKNOX_mldsa_wire` (deployed
    with a nonzero ML-DSA-44 verifier), a call `expandKey(wire)` with a wire key of mode 0 (level 44,
    t1 in 23-bit fields) whose mask names every polynomial of Â, of the length that this form has,
    returns the ABI encoding of `B`, where `Wire.expand H wire = .ok (.l44, B)`: the bytes that the
    model of `Wire.lean` gives, whatever the XOF. -/
theorem expandKey44_explicit (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (H : Xof) (wire : Bytes)
    (D : ExpandCall E wire) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0) :
    ∃ B, Wire.expand H wire = .ok (.l44, B) ∧
      RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes B.length ++ B.map UInt8.toNat))) := by
  have hb : ∀ i, i < 3 → (E.toEnv.cd (68 + i)).toNat = ([0x40, 0xff, 0xff] : List Nat).getD i 0 := by
    intro i hi
    have e : wire.getD i 0 = (wire.take 3).getD i 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
    rw [D.body i (by omega), e, hhead]
    match i, hi with
    | 0, _ => rfl
    | 1, _ => rfl
    | 2, _ => rfl
  have D44 : CD44 E := ⟨by rw [← hlen]; exact D.head, by rw [D.size, hlen], D.value, hb 0 (by decide),
    hb 1 (by decide), hb 2 (by decide)⟩
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  rw [hlen] at hw
  refine ⟨serialize (key44 E.toEnv.cd), ?_, ?_⟩
  · unfold Wire.expand
    rw [← hw, decode44 H E.toEnv.cd D44.mode D44.mask1 D44.mask2]
  · have r := run44 E v44 v65 v87 h44 h65 h87 C S mem rds buf D44 hv
    rw [out44, ← ser44] at r
    rw [ser44_length]
    exact r

end MLDSA.KS.Wire
