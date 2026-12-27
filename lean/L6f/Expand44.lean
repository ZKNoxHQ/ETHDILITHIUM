/- SPDX-License-Identifier: MIT
   L6f: **expandKey on ML-DSA-44 wire keys of mode 1** (t1 in the 10-bit form of FIPS 204, transformed on
   chain) whose mask has a clear bit. The bytes that the pinned bytecode returns are the ABI encoding of
   `Wire.expand (fips a c) wire`: t1 is `polyT1` (the forward NTT of 2^13·t1 of nist-lean, `transformE false`),
   the polynomials of Â whose bit is clear come from RejNTTPoly(rho, col, row) through the SHAKE helper. -/
import L6f.Run44

set_option autoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 200000
set_option linter.unusedSimpArgs false

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

theorem header44M1 (cd : Nat → UInt8) (h0 : (cd 68).toNat = 0x41) :
    Wire.cdBytes cd 68 3 = Wire.headerBytes .l44 true (mask44 cd) := by
  have hb : Wire.cdBytes cd 68 3 = [cd 68] ++ [cd 69, cd 70] := by
    simp [Wire.cdBytes, List.range_succ]
  rw [hb]
  unfold Wire.headerBytes
  congr 1
  · have e0 : cd 68 = 65 := UInt8.toNat_inj.1 (by rw [h0]; rfl)
    rw [e0]; rfl
  · apply L6c.big_inj _ _ (by rw [Wire.emitBE_length]; exact (rfl : 2 = (Level.l44.k * Level.l44.l + 7) / 8))
    rw [Wire.big_emitBE _ _ (Nat.lt_of_lt_of_le (mask44_lt cd) (by decide))]
    unfold mask44 MLDSA.big
    simp only [List.reverse_cons, List.reverse_nil, List.nil_append, List.cons_append, MLDSA.little]
    omega

/-- The polynomials of A of the mode-1 ML-DSA-44 key at 68 in the calldata. -/
def polysA44M1 (cd : Nat → UInt8) : List (List Nat) :=
  polysA cd (Wire.cdBytes cd 71 32) 4 (mask44 cd) 1447 16

/-- The key that the mode-1 ML-DSA-44 wire key at 68 decodes to (a mask with a clear bit). -/
def key44M1D (cd : Nat → UInt8) : Key :=
  ⟨Wire.toMatrix (Wire.rows .l44 (polysA44M1 cd)), ((t1Polys cd 167 4).map List.toArray).toArray, Wire.cdBytes cd 103 64⟩

theorem split44M1 (cd : Nat → UInt8) (n : Nat) (h0 : (cd 68).toNat = 0x41) (hn : 1447 ≤ 68 + n) :
    Wire.cdBytes cd 68 n = Wire.headerBytes .l44 true (mask44 cd) ++ (Wire.cdBytes cd 71 32 ++
      (Wire.cdBytes cd 103 64 ++ (((List.range 4).flatMap fun i => Wire.cdBytes cd (167 + 320 * i) 320) ++
      (Wire.cdBytes cd 1447 (68 + n - 1447) ++ [])))) := by
  rw [show n = 3 + (32 + (64 + (320 * 4 + (68 + n - 1447)))) by omega,
    cdBytes_add, cdBytes_add, cdBytes_add, cdBytes_add, cdBytes_flat320, header44M1 cd h0, List.append_nil]
  simp only [show 68 + (3 + (32 + (64 + (320 * 4 + (68 + n - 1447))))) - 1447 = 68 + n - 1447 by omega]

theorem decode44M1D (a c : Nat) (ha : 255 ≤ a) (cd : Nat → UInt8) (n : Nat)
    (h0 : (cd 68).toNat = 0x41) (hmask : mask44 cd ≠ 0xffff)
    (hcnt : ∀ j, j < 16 → mbit (mask44 cd) j = false → (cd (P44M1 cd j)).toNat ≠ 0)
    (hend : P44M1 cd 16 = 68 + n) :
    Wire.decode (fips a c) (Wire.cdBytes cd 68 n) = .ok (.l44, key44M1D cd) := by
  have hge := ptrAt_ge cd (T44 cd) 4 (mbit (mask44 cd)) 16 0 1447
  have hP : P44M1 cd 16 = 68 + n := hend
  unfold P44M1 at hP
  have hw := split44M1 cd n h0 (by omega)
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
  rw [many_polyT1 cd 167 4 _ (fun f r _ => by simp)]
  simp only [Wire.andThen]
  have hm := many_polyA a c ha (Wire.cdBytes cd 71 32) (by simp [Wire.cdBytes]) cd .l44 (mask44 cd) 1447 16 []
    (fun f hf => by simp only [Level.l]; omega) (fun j hj hb => hcnt j hj hb)
  simp only [show Level.l44.l = 4 from rfl] at hm
  rw [show 68 + n - 1447 = ptrAt cd (tplLanes (Wire.cdBytes cd 71 32)) 4 (mbit (mask44 cd)) 0 1447 16 - 1447 by
    unfold T44 at hP; omega, hm]
  simp only [Wire.andThen, List.length_nil, if_true]
  rfl

theorem ser44M1D (cd : Nat → UInt8) :
    (serialize (key44M1D cd)).map UInt8.toNat =
      ((List.range 16).flatMap fun j => (polyW cd (T44 cd) 4 (mbit (mask44 cd)) j (P44M1 cd j)).flatMap wbytes) ++
        (((List.range 4).flatMap fun t => (t1Words cd (167 + 320 * t)).flatMap wbytes) ++
          (wbytes 64 ++ (List.range 64).map fun i => (cd (103 + i)).toNat)) := by
  unfold serialize key44M1D
  rw [partA_gen]
  have hT : (⟨Wire.toMatrix (Wire.rows .l44 (polysA44M1 cd)), ((t1Polys cd 167 4).map List.toArray).toArray,
      Wire.cdBytes cd 103 64⟩ : Key).t.toList.flatMap serializePoly =
      (List.range 4).flatMap fun i => serializePoly (t1Poly cd (167 + 320 * i)).toArray := by
    simp only [t1Polys, List.toList_toArray, List.map_map, List.flatMap_map]
    rfl
  rw [hT]
  simp only [List.map_append, List.map_flatMap, wordBE_bytes, List.append_assoc]
  refine app_eq ?_ (app_eq ?_ (app_eq rfl ?_))
  · rw [show Level.l44.k * Level.l44.l = 16 from rfl]
    apply MLDSA.FIPS204.flatMap_congr
    intro j hj
    have hj' : j < 16 := List.mem_range.mp hj
    unfold polysA44M1 polysA
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hj']
    exact ser_polyM cd _ 4 (mask44 cd) j _
  · apply MLDSA.FIPS204.flatMap_congr
    intro t _
    exact ser_t1 cd _
  · simp [Wire.cdBytes]

theorem ser44M1D_length (cd : Nat → UInt8) : (serialize (key44M1D cd)).length = 0x52e0 := by
  rw [← List.length_map (f := UInt8.toNat), ser44M1D]
  simp only [List.length_append, wbytes_length, List.length_map, List.length_range]
  rw [flatMap_lenU (fun j => (polyW cd (T44 cd) 4 (mbit (mask44 cd)) j (P44M1 cd j)).flatMap wbytes) 1056
    (fun j => by rw [L6c.flatMap_wbytes_length, polyW_length]) 16,
    flatMap_lenU (fun t => (t1Words cd (167 + 320 * t)).flatMap wbytes) 1056
    (fun t => by rw [L6c.flatMap_wbytes_length, t1Words_length]) 4]

/-- **expandKey, ML-DSA-44 wire keys of mode 1 with a clear bit in the mask.** On the pinned bytecode, a call
    `expandKey(wire)` with a wire key of mode 1 (level 44, t1 in the 10-bit form of FIPS 204) whose mask has a
    clear bit, a nonzero count byte for each derived polynomial and the length that the polynomials take,
    returns the ABI encoding of `B`, where `Wire.expand (fips a c) wire = .ok (.l44, B)`. -/
theorem expandKey44_mode1_derived (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (a c : Nat) (ha : 255 ≤ a) (wire : Bytes)
    (D : ExpandCall E wire) (hsmall : wire.length < 2^32)
    (hmode : wire.take 1 = [0x41]) (hmask : mask44 E.toEnv.cd ≠ 0xffff)
    (hcnt : ∀ j, j < 16 → mbit (mask44 E.toEnv.cd) j = false → (E.toEnv.cd (P44M1 E.toEnv.cd j)).toNat ≠ 0)
    (hend : P44M1 E.toEnv.cd 16 = 68 + wire.length)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    ∃ B, Wire.expand (fips a c) wire = .ok (.l44, B) ∧
      RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes B.length ++ B.map UInt8.toNat))) := by
  have hge := ptrAt_ge E.toEnv.cd (T44 E.toEnv.cd) 4 (mbit (mask44 E.toEnv.cd)) 16 0 1447
  have hP : P44M1 E.toEnv.cd 16 = 68 + wire.length := hend
  unfold P44M1 at hP
  have h0 : (E.toEnv.cd 68).toNat = 0x41 := by
    have e : wire.getD 0 0 = (wire.take 1).getD 0 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, show 0 < 1 from Nat.one_pos, if_true]
    rw [show (68 : Nat) = 68 + 0 from rfl, D.body 0 (by omega), e, hmode]
    rfl
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  obtain ⟨memF, r, W, T, B, R⟩ := run44M1D E v44 v65 v87 h44 h65 h87 C S mem rds buf wire.length D.head D.size D.value
    (by omega) hsmall h0 hmask hv hmem hz hperm hcnt hend
  refine ⟨serialize (key44M1D E.toEnv.cd), ?_, ?_⟩
  · unfold Wire.expand
    rw [← hw, decode44M1D a c ha E.toEnv.cd wire.length h0 hmask hcnt hend]
  · rw [ser44M1D_length]
    have hout : readMem (wAExit_mem E memF 0x52e0 0x1240)
        (wadd 0x1240 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x52e0) =
        wbytes 32 ++ (wbytes 0x52e0 ++ (serialize (key44M1D E.toEnv.cd)).map UInt8.toNat) := by
      unfold wAExit_mem
      rw [show wadd 0x1240 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0 = 0x1200 by decide +kernel,
        show wadd 0x1240 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = 0x1220 by decide +kernel,
        show wadd 64 0x52e0 = 32 + (32 + (1056 * 16 + (1056 * 4 + 96))) by decide +kernel, readMem_add, readMem_add,
        readMem_add, readMem_add, MLDSA.KS.Wire.mstore_wm, MLDSA.KS.Wire.mstore_wm]
      simp only [Nat.reduceAdd, Nat.reduceMul]
      rw [readMem_disj _ 0x1220 (wbytes 0x52e0) 0x1200 32 (by left; decide),
        readMem_exact2 _ _ _ _ (wbytes_length _), readMem_exact2 _ _ _ _ (wbytes_length _),
        readMem_disj _ 0x1220 (wbytes 0x52e0) 0x1240 16896 (by right; rw [wbytes_length]; decide),
        readMem_disj _ 0x1200 (wbytes 32) 0x1240 16896 (by right; rw [wbytes_length]; decide),
        readMem_disj _ 0x1220 (wbytes 0x52e0) 0x5440 4224 (by right; rw [wbytes_length]; decide),
        readMem_disj _ 0x1200 (wbytes 32) 0x5440 4224 (by right; rw [wbytes_length]; decide),
        readMem_disj _ 0x1220 (wbytes 0x52e0) 0x64c0 96 (by right; rw [wbytes_length]; decide),
        readMem_disj _ 0x1200 (wbytes 32) 0x64c0 96 (by right; rw [wbytes_length]; decide),
        show (16896 : Nat) = 1056 * 16 from rfl, show (4224 : Nat) = 1056 * 4 from rfl,
        readMem_polys memF B (fun j => polyW E.toEnv.cd (T44 E.toEnv.cd) 4 (mbit (mask44 E.toEnv.cd)) j (P44M1 E.toEnv.cd j))
          (fun j => polyW_length _ _ _ _ _ _) 16 0x1240 W,
        readMem_polys memF B (fun t => t1Words E.toEnv.cd (167 + 320 * t)) (fun t => t1Words_length _ _) 4 0x5440 T,
        R, ser44M1D]
    rw [hout] at r
    exact r

theorem decode44M1_inv (a c : Nat) (ha : 255 ≤ a) (cd : Nat → UInt8) (n : Nat)
    (h0 : (cd 68).toNat = 0x41) (hmask : mask44 cd ≠ 0xffff) (hn : 1379 ≤ n) (p : Level) (key : Key)
    (h : Wire.decode (fips a c) (Wire.cdBytes cd 68 n) = .ok (p, key)) :
    (∀ j, j < 16 → mbit (mask44 cd) j = false → (cd (P44M1 cd j)).toNat ≠ 0) ∧ P44M1 cd 16 = 68 + n := by
  have hw := split44M1 cd n h0 (by omega)
  simp only [List.append_nil] at hw
  unfold Wire.decode at h
  rw [hw, Wire.header_bytes _ _ _ _ (Nat.lt_of_lt_of_le (mask44_lt cd) (by decide))] at h
  dsimp only [Wire.andThen] at h
  unfold Wire.seed at h
  rw [if_neg (show ¬ (mask44 cd = 2 ^ (Level.l44.k * Level.l44.l) - 1) by intro h'; apply hmask; rw [h']; decide)] at h
  rw [Wire.take_append _ _ 32 (Wire.cdBytes_length _ _ _)] at h
  simp only [Wire.andThen] at h
  rw [Wire.take_append _ _ 64 (Wire.cdBytes_length _ _ _),
    show Level.l44.k * Level.l44.l = 16 from rfl, show Level.l44.k = 4 from rfl] at h
  simp only [Wire.andThen] at h
  rw [← List.append_nil (Wire.cdBytes cd 1447 (68 + n - 1447)), many_polyT1 cd 167 4 _ (fun f r _ => by simp)] at h
  simp only [Wire.andThen, List.append_nil] at h
  cases hq : Wire.many (Wire.polyA (fips a c) (Wire.cdBytes cd 71 32) .l44 (mask44 cd)) 0 16
      (Wire.cdBytes cd 1447 (68 + n - 1447)) with
  | error e => rw [hq] at h; cases h
  | ok v =>
    obtain ⟨xs, rest⟩ := v
    rw [hq] at h
    simp only [Wire.andThen] at h
    have hr0 : rest.length = 0 := by
      by_cases hne : rest.length = 0
      · exact hne
      · rw [if_neg hne] at h; cases h
    obtain ⟨hc, hle, hr⟩ := many_polyA_inv a c ha (Wire.cdBytes cd 71 32) (by simp [Wire.cdBytes]) cd .l44
      (mask44 cd) 16 0 1447 (68 + n - 1447) xs rest (fun j hj => by simp only [Level.l]; omega) hq
    simp only [show Level.l44.l = 4 from rfl, Nat.zero_add] at hc hle hr
    refine ⟨fun j hj hb => hc j hj hb, ?_⟩
    rw [hr, Wire.cdBytes_length] at hr0
    unfold P44M1 T44
    omega

/-- **expandKey on ML-DSA-44 wire keys of mode 1 that the model accepts** (a mask with a clear bit). -/
theorem expandKey44_mode1_model (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (a c : Nat) (ha : 255 ≤ a) (wire : Bytes)
    (D : ExpandCall E wire) (hsmall : wire.length < 2^32) (hlen : 1379 ≤ wire.length)
    (hmode : wire.take 1 = [0x41]) (hmask : mask44 E.toEnv.cd ≠ 0xffff)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (p : Level) (B : Bytes) (hB : Wire.expand (fips a c) wire = .ok (p, B)) :
    p = .l44 ∧ RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes B.length ++ B.map UInt8.toNat))) := by
  have h0 : (E.toEnv.cd 68).toNat = 0x41 := by
    have e : wire.getD 0 0 = (wire.take 1).getD 0 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, show 0 < 1 from Nat.one_pos, if_true]
    rw [show (68 : Nat) = 68 + 0 from rfl, D.body 0 (by omega), e, hmode]
    rfl
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  have hB' := hB
  unfold Wire.expand at hB'
  cases hd : Wire.decode (fips a c) wire with
  | error e => rw [hd] at hB'; cases hB'
  | ok v =>
    obtain ⟨p', key⟩ := v
    rw [← hw] at hd
    obtain ⟨hcnt, hend⟩ := decode44M1_inv a c ha E.toEnv.cd wire.length h0 hmask hlen p' key hd
    obtain ⟨B', hB2, r⟩ := expandKey44_mode1_derived E v44 v65 v87 h44 h65 h87 C S mem rds buf a c ha wire D hsmall
      hmode hmask hcnt hend hv hmem hz hperm
    rw [hB] at hB2
    injection hB2 with hB2
    injection hB2 with hp hBB
    rw [hBB]
    exact ⟨hp, r⟩

end L6f
