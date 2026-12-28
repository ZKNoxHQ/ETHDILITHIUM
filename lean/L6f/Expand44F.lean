/- SPDX-License-Identifier: MIT
   L6f: **expandKey on ML-DSA-44 wire keys of mode 1 with a full mask** (t1 in the 10-bit form of FIPS 204,
   every polynomial of Â explicit in 23-bit fields). -/
import L6f.Expand44
import L6f.Run44F
import L6f.Full

set_option autoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 200000
set_option linter.unusedSimpArgs false

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-- The key that the mode-1 ML-DSA-44 wire key at 68 decodes to (a full mask). -/
def key44M1F (cd : Nat → UInt8) : Key :=
  ⟨Wire.toMatrix (Wire.rows .l44 (wPolys cd 1415 16)), ((t1Polys cd 135 4).map List.toArray).toArray, Wire.cdBytes cd 71 64⟩

theorem decode44M1F (H : Xof) (cd : Nat → UInt8)
    (h0 : (cd 68).toNat = 0x41) (hmask : mask44 cd = 0xffff) :
    Wire.decode H (Wire.cdBytes cd 68 13123) = .ok (.l44, key44M1F cd) := by
  have hw : Wire.cdBytes cd 68 13123 = Wire.headerBytes .l44 true 0xffff ++ ([] ++ (Wire.cdBytes cd 71 64 ++
      (((List.range 4).flatMap fun i => Wire.cdBytes cd (135 + 320 * i) 320) ++
      (((List.range 16).flatMap fun i => Wire.cdBytes cd (1415 + 736 * i) 736) ++ [])))) := by
    rw [show (13123 : Nat) = 3 + (64 + (320 * 4 + 736 * 16)) from rfl, cdBytes_add, cdBytes_add, cdBytes_add,
      cdBytes_flat320, cdBytes_flat, header44M1 cd h0, hmask, List.nil_append, List.append_nil]
  unfold Wire.decode
  rw [hw, Wire.header_bytes _ _ _ _ (by decide)]
  dsimp only [Wire.andThen]
  unfold Wire.seed
  rw [if_pos (by decide)]
  simp only [Wire.andThen]
  rw [List.nil_append, Wire.take_append _ _ 64 (Wire.cdBytes_length _ _ _),
    show Level.l44.k * Level.l44.l = 16 from rfl, show Level.l44.k = 4 from rfl]
  simp only [Wire.andThen]
  rw [many_polyT1 cd 135 4 _ (fun f r _ => by simp)]
  simp only [Wire.andThen]
  rw [many_poly23 cd 1415 16 _ (fun f r hf => by
    unfold Wire.polyA
    rw [if_pos (by have := Wire.full_bit 16 f hf; simpa using this)])]
  simp only [Wire.andThen, List.length_nil, if_true]
  rfl

theorem ser44M1F (cd : Nat → UInt8) :
    (serialize (key44M1F cd)).map UInt8.toNat =
      ((List.range 16).flatMap fun j => (polyWords cd (1415 + 736 * j)).flatMap wbytes) ++
        (((List.range 4).flatMap fun t => (t1Words cd (135 + 320 * t)).flatMap wbytes) ++
          (wbytes 64 ++ (List.range 64).map fun i => (cd (71 + i)).toNat)) := by
  unfold serialize key44M1F
  rw [partA_gen]
  have hT : (⟨Wire.toMatrix (Wire.rows .l44 (wPolys cd 1415 16)), ((t1Polys cd 135 4).map List.toArray).toArray,
      Wire.cdBytes cd 71 64⟩ : Key).t.toList.flatMap serializePoly =
      (List.range 4).flatMap fun i => serializePoly (t1Poly cd (135 + 320 * i)).toArray := by
    simp only [t1Polys, List.toList_toArray, List.map_map, List.flatMap_map]
    rfl
  rw [hT]
  simp only [List.map_append, List.map_flatMap, wordBE_bytes, List.append_assoc]
  refine app_eq ?_ (app_eq ?_ (app_eq rfl ?_))
  · rw [show Level.l44.k * Level.l44.l = 16 from rfl]
    apply MLDSA.FIPS204.flatMap_congr
    intro j hj
    have hj' : j < 16 := List.mem_range.mp hj
    unfold wPolys
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hj']
    exact ser_explicit cd _
  · apply MLDSA.FIPS204.flatMap_congr
    intro t _
    exact ser_t1 cd _
  · simp [Wire.cdBytes]

theorem ser44M1F_length (cd : Nat → UInt8) : (serialize (key44M1F cd)).length = 0x52e0 := by
  rw [← List.length_map (f := UInt8.toNat), ser44M1F]
  simp only [List.length_append, wbytes_length, List.length_map, List.length_range]
  rw [flatMap_lenU (fun j => (polyWords cd (1415 + 736 * j)).flatMap wbytes) 1056
    (fun j => by rw [L6c.flatMap_wbytes_length, polyWords_length]) 16,
    flatMap_lenU (fun t => (t1Words cd (135 + 320 * t)).flatMap wbytes) 1056
    (fun t => by rw [L6c.flatMap_wbytes_length, t1Words_length]) 4]

/-- **expandKey, ML-DSA-44 wire keys of mode 1 with a full mask.** On the pinned bytecode, a call
    `expandKey(wire)` with a wire key of mode 1 (level 44) whose mask names every polynomial of Â, of the
    length that this form has (13123 bytes), returns the ABI encoding of `B`, where
    `Wire.expand H wire = .ok (.l44, B)`, whatever the XOF. -/
theorem expandKey44_mode1_full (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (H : Xof) (wire : Bytes)
    (D : ExpandCall E wire) (hlen : wire.length = 13123)
    (hmode : wire.take 1 = [0x41]) (hmask : mask44 E.toEnv.cd = 0xffff)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) :
    ∃ B, Wire.expand H wire = .ok (.l44, B) ∧
      RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes B.length ++ B.map UInt8.toNat))) := by
  have h0 : (E.toEnv.cd 68).toNat = 0x41 := by
    have e : wire.getD 0 0 = (wire.take 1).getD 0 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, show 0 < 1 from Nat.one_pos, if_true]
    rw [show (68 : Nat) = 68 + 0 from rfl, D.body 0 (by omega), e, hmode]
    rfl
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  rw [hlen] at hw
  obtain ⟨memF, r, W, T, B, R⟩ := run44M1F E v44 v65 v87 h44 h65 h87 C S mem rds buf wire.length D.head D.size D.value
    hlen h0 hmask hv hmem
  refine ⟨serialize (key44M1F E.toEnv.cd), ?_, ?_⟩
  · unfold Wire.expand
    rw [← hw, decode44M1F H E.toEnv.cd h0 hmask]
  · rw [ser44M1F_length]
    have hout : readMem (wAExit_mem E memF 0x52e0 0x1240)
        (wadd 0x1240 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x52e0) =
        wbytes 32 ++ (wbytes 0x52e0 ++ (serialize (key44M1F E.toEnv.cd)).map UInt8.toNat) := by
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
        readMem_polys memF B (fun j => polyWords E.toEnv.cd (1415 + 736 * j))
          (fun j => polyWords_length _ _) 16 0x1240 W,
        readMem_polys memF B (fun t => t1Words E.toEnv.cd (135 + 320 * t)) (fun t => t1Words_length _ _) 4 0x5440 T,
        R, ser44M1F]
    rw [hout] at r
    exact r

end L6f
