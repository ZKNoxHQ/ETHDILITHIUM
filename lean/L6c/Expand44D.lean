/- SPDX-License-Identifier: MIT
   L6c: **expandKey on ML-DSA-44 wire keys with derived polynomials of Â** (mode 0: t1 in 23-bit fields,
   a mask with at least one clear bit, rho in the key). The bytes that the pinned bytecode returns are
   the ABI encoding of `Wire.expand (fips a c) wire`, the model of Wire.lean with SHAKE128 cut after
   a ≥ 255 blocks: the polynomials of Â whose bit is clear come from RejNTTPoly(rho, col, row) through the
   SHAKE helper. -/
import L6c.Run44

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem big_inj (x y : Bytes) (hl : x.length = y.length) (h : MLDSA.big x = MLDSA.big y) : x = y := by
  unfold MLDSA.big at h
  have := little_inj _ _ (by simp [hl]) h
  rw [← List.reverse_reverse x, this, List.reverse_reverse]

theorem header44 (cd : Nat → UInt8) (h0 : (cd 68).toNat = 0x40) :
    Wire.cdBytes cd 68 3 = Wire.headerBytes .l44 false (mask44 cd) := by
  have hb : Wire.cdBytes cd 68 3 = [cd 68] ++ [cd 69, cd 70] := by
    simp [Wire.cdBytes, List.range_succ]
  rw [hb]
  unfold Wire.headerBytes
  congr 1
  · have e0 : cd 68 = 64 := UInt8.toNat_inj.1 (by rw [h0]; rfl)
    rw [e0]; rfl
  · apply big_inj _ _ (by rw [Wire.emitBE_length]; exact (rfl : 2 = (Level.l44.k * Level.l44.l + 7) / 8))
    rw [Wire.big_emitBE _ _ (Nat.lt_of_lt_of_le (mask44_lt cd) (by decide))]
    unfold mask44 MLDSA.big
    simp only [List.reverse_cons, List.reverse_nil, List.nil_append, List.cons_append, MLDSA.little]
    omega

theorem flat2' {β : Type} (g : Nat → List β) (l : Nat) : ∀ k,
    ((List.range k).flatMap fun i => (List.range l).flatMap fun j => g (i * l + j)) =
      (List.range (k * l)).flatMap g := flat2 g l

/-- The A part of `serialize` for k·ℓ polynomials. -/
theorem partA_gen (p : Level) (polys : List (List Nat)) (t : Array (Array Nat)) (tr : Bytes) :
    ((⟨Wire.toMatrix (Wire.rows p polys), t, tr⟩ : Key).a.toList.flatMap fun row => row.toList.flatMap serializePoly) =
      (List.range (p.k * p.l)).flatMap fun f => serializePoly (polys.getD f []).toArray := by
  rw [← flat2' (fun f => serializePoly (polys.getD f []).toArray) p.l p.k]
  simp only [Wire.toMatrix, Wire.rows, List.toList_toArray, List.flatMap_map, List.map_map]
  apply MLDSA.FIPS204.flatMap_congr
  intro i _
  simp only [Function.comp_apply, List.toList_toArray, List.flatMap_map]

theorem readMem_polys (M : Nat → Nat) (hM : ∀ x, M x < 256) (W : Nat → List Nat) (hW : ∀ j, (W j).length = 33) :
    ∀ m d, (∀ j, j < m → WordsAt M (d + 1056 * j) (W j)) →
      readMem M d (1056 * m) = (List.range m).flatMap fun j => (W j).flatMap wbytes := by
  intro m
  induction m with
  | zero => intro d _; rfl
  | succ m ih =>
    intro d h
    rw [show 1056 * (m + 1) = 1056 * m + 1056 by omega, readMem_add, ih d (fun j hj => h j (by omega)),
      List.range_succ, List.flatMap_append, List.flatMap_cons, List.flatMap_nil, List.append_nil]
    congr 1
    have := readMem_wordsAt M hM (d + 1056 * m) (W m) (h m (by omega))
    rw [hW] at this
    exact this

/-- The polynomials of A of the ML-DSA-44 key at 68 in the calldata. -/
def polysA44 (cd : Nat → UInt8) : List (List Nat) :=
  polysA cd (Wire.cdBytes cd 71 32) 4 (mask44 cd) 3111 16

/-- The key that the ML-DSA-44 wire key at 68 decodes to. -/
def key44D (cd : Nat → UInt8) : Key :=
  ⟨Wire.toMatrix (Wire.rows .l44 (polysA44 cd)), ((wPolys cd 167 4).map List.toArray).toArray, Wire.cdBytes cd 103 64⟩

theorem decode44D (a c : Nat) (ha : 255 ≤ a) (cd : Nat → UInt8) (n : Nat)
    (h0 : (cd 68).toNat = 0x40) (hmask : mask44 cd ≠ 0xffff)
    (hcnt : ∀ j, j < 16 → mbit (mask44 cd) j = false → (cd (P44 cd j)).toNat ≠ 0)
    (hend : P44 cd 16 = 68 + n) :
    Wire.decode (fips a c) (Wire.cdBytes cd 68 n) = .ok (.l44, key44D cd) := by
  have hge := ptrAt_ge cd (T44 cd) 4 (mbit (mask44 cd)) 16 0 3111
  have hP : P44 cd 16 = 68 + n := hend
  unfold P44 at hP
  have hw : Wire.cdBytes cd 68 n = Wire.headerBytes .l44 false (mask44 cd) ++ (Wire.cdBytes cd 71 32 ++
      (Wire.cdBytes cd 103 64 ++ (((List.range 4).flatMap fun i => Wire.cdBytes cd (167 + 736 * i) 736) ++
      (Wire.cdBytes cd 3111 (ptrAt cd (T44 cd) 4 (mbit (mask44 cd)) 0 3111 16 - 3111) ++ [])))) := by
    rw [show n = 3 + (32 + (64 + (736 * 4 + (ptrAt cd (T44 cd) 4 (mbit (mask44 cd)) 0 3111 16 - 3111)))) by omega,
      cdBytes_add, cdBytes_add, cdBytes_add, cdBytes_add, cdBytes_flat, header44 cd h0, List.append_nil]
  unfold Wire.decode
  rw [hw, Wire.header_bytes _ _ _ _ (Nat.lt_of_lt_of_le (mask44_lt cd) (by decide))]
  dsimp only [Wire.andThen]
  unfold Wire.seed
  rw [if_neg (show ¬ (mask44 cd = 2 ^ (Level.l44.k * Level.l44.l) - 1) by intro h; apply hmask; rw [h]; decide)]
  rw [Wire.take_append _ _ 32 (Wire.cdBytes_length _ _ _)]
  simp only [Wire.andThen]
  rw [Wire.take_append _ _ 64 (Wire.cdBytes_length _ _ _),
    show Level.l44.k * Level.l44.l = 16 from rfl, show Level.l44.k = 4 from rfl]
  simp only [Wire.andThen]
  rw [many_poly23 cd 167 4 _ (fun f r _ => by simp)]
  simp only [Wire.andThen]
  have hm := many_polyA a c ha (Wire.cdBytes cd 71 32) (by simp [Wire.cdBytes]) cd .l44 (mask44 cd) 3111 16 []
    (fun f hf => by simp only [Level.l]; omega) (fun j hj hb => hcnt j hj hb)
  simp only [show Level.l44.l = 4 from rfl] at hm
  unfold T44 at hP ⊢
  rw [hm]
  simp only [Wire.andThen, List.length_nil, if_true]
  rfl

theorem ser44D (cd : Nat → UInt8) :
    (serialize (key44D cd)).map UInt8.toNat =
      ((List.range 16).flatMap fun j => (polyW cd (T44 cd) 4 (mbit (mask44 cd)) j (P44 cd j)).flatMap wbytes) ++
        (polysBytes cd 167 4 ++ (wbytes 64 ++ (List.range 64).map fun i => (cd (103 + i)).toNat)) := by
  unfold serialize key44D
  rw [partA_gen]
  have hT : (⟨Wire.toMatrix (Wire.rows .l44 (polysA44 cd)), ((wPolys cd 167 4).map List.toArray).toArray,
      Wire.cdBytes cd 103 64⟩ : Key).t.toList.flatMap serializePoly =
      (List.range 4).flatMap fun i => serializePoly (Wire.fields23 32 (Wire.cdBytes cd (167 + 736 * i) 736)).toArray := by
    simp only [wPolys, List.toList_toArray, List.map_map, List.flatMap_map]
    rfl
  rw [hT]
  simp only [List.map_append, List.map_flatMap, wordBE_bytes, List.append_assoc]
  congr 1
  · rw [show Level.l44.k * Level.l44.l = 16 from rfl]
    apply MLDSA.FIPS204.flatMap_congr
    intro j hj
    have hj' : j < 16 := List.mem_range.mp hj
    unfold polysA44 polysA
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hj']
    exact ser_polyM cd _ 4 (mask44 cd) j _

theorem ser44D_length (cd : Nat → UInt8) : (serialize (key44D cd)).length = 0x52e0 := by
  rw [← List.length_map (f := UInt8.toNat), ser44D]
  simp only [List.length_append, polysBytes_length, wbytes_length, List.length_map, List.length_range]
  rw [flatMap_lenU (fun j => (polyW cd (T44 cd) 4 (mbit (mask44 cd)) j (P44 cd j)).flatMap wbytes) 1056
    (fun j => by rw [flatMap_wbytes_length, polyW_length]) 16]

/-- **expandKey, ML-DSA-44 wire keys with derived polynomials of Â.** On the pinned bytecode of
    `ZKNOX_mldsa_wire`, a call `expandKey(wire)` (canonical ABI, `ExpandCall`) with a wire key of mode 0
    (level 44, t1 in 23-bit fields) whose mask has a clear bit, a nonzero count byte for each derived
    polynomial and the length that the polynomials take, returns the ABI encoding of `B`, where
    `Wire.expand (fips a c) wire = .ok (.l44, B)`, when the helper of the level answers the Keccak-f[1600]
    permutation of the state that it gets (`hperm`), memory holds bytes and the calldata is zero past
    its end. -/
theorem expandKey44_derived (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (a c : Nat) (ha : 255 ≤ a) (wire : Bytes)
    (D : ExpandCall E wire) (hsmall : wire.length < 2^32)
    (hmode : wire.take 1 = [0x40]) (hmask : mask44 E.toEnv.cd ≠ 0xffff)
    (hcnt : ∀ j, j < 16 → mbit (mask44 E.toEnv.cd) j = false → (E.toEnv.cd (P44 E.toEnv.cd j)).toNat ≠ 0)
    (hend : P44 E.toEnv.cd 16 = 68 + wire.length)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    ∃ B, Wire.expand (fips a c) wire = .ok (.l44, B) ∧
      RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes B.length ++ B.map UInt8.toNat))) := by
  have hge := ptrAt_ge E.toEnv.cd (T44 E.toEnv.cd) 4 (mbit (mask44 E.toEnv.cd)) 16 0 3111
  have hP : P44 E.toEnv.cd 16 = 68 + wire.length := hend
  unfold P44 at hP
  have h0 : (E.toEnv.cd 68).toNat = 0x40 := by
    have e : wire.getD 0 0 = (wire.take 1).getD 0 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, show 0 < 1 from Nat.one_pos, if_true]
    rw [show (68 : Nat) = 68 + 0 from rfl, D.body 0 (by omega), e, hmode]
    rfl
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  obtain ⟨memF, r, W, B, R⟩ := run44D E v44 v65 v87 h44 h65 h87 C S mem rds buf wire.length D.head D.size D.value
    (by omega) hsmall h0 hmask hv hmem hz hperm hcnt hend
  refine ⟨serialize (key44D E.toEnv.cd), ?_, ?_⟩
  · unfold Wire.expand
    rw [← hw, decode44D a c ha E.toEnv.cd wire.length h0 hmask hcnt hend]
  · rw [ser44D_length]
    have hout : readMem (wAExit_mem E memF 0x52e0 0x820)
        (wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x52e0) =
        wbytes 32 ++ (wbytes 0x52e0 ++ (serialize (key44D E.toEnv.cd)).map UInt8.toNat) := by
      unfold wAExit_mem
      rw [show wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0 = 0x7e0 by decide +kernel,
        show wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = 0x800 by decide +kernel,
        show wadd 64 0x52e0 = 32 + (32 + (1056 * 16 + 4320)) by decide +kernel, readMem_add, readMem_add, readMem_add,
        MLDSA.KS.Wire.mstore_wm, MLDSA.KS.Wire.mstore_wm]
      simp only [Nat.reduceAdd, Nat.reduceMul]
      rw [readMem_disj _ 0x800 (wbytes 0x52e0) 0x7e0 32 (by left; decide),
        readMem_exact2 _ _ _ _ (wbytes_length _), readMem_exact2 _ _ _ _ (wbytes_length _),
        readMem_disj _ 0x800 (wbytes 0x52e0) 0x820 16896 (by right; rw [wbytes_length]; decide),
        readMem_disj _ 0x7e0 (wbytes 32) 0x820 16896 (by right; rw [wbytes_length]; decide),
        readMem_disj _ 0x800 (wbytes 0x52e0) 0x4a20 4320 (by right; rw [wbytes_length]; decide),
        readMem_disj _ 0x7e0 (wbytes 32) 0x4a20 4320 (by right; rw [wbytes_length]; decide),
        show (16896 : Nat) = 1056 * 16 from rfl,
        readMem_polys memF B (fun j => polyW E.toEnv.cd (T44 E.toEnv.cd) 4 (mbit (mask44 E.toEnv.cd)) j (P44 E.toEnv.cd j))
          (fun j => polyW_length _ _ _ _ _ _) 16 0x820 W, R, ser44D]
    rw [hout] at r
    exact r

end L6c
