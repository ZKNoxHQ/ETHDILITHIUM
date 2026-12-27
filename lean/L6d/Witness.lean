/- SPDX-License-Identifier: MIT
   L6d: non-vacuity of the new hypothesis structure `SetCall` (the canonical calldata of `setKey(bytes)`): the
   frame whose calldata is the ABI encoding of `setKey(wire)` satisfies it, for every wire key. -/
import L6d.SetRun44

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L6d
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L6c

/-- The calldata of `setKey(wire)`, without its padding (calldata reads 0 past its end). -/
def setBytes (wire : Bytes) : List Nat :=
  [0x21, 0x8e, 0xbf, 0xa3] ++ (wbytes 32 ++ (wbytes wire.length ++ wire.map UInt8.toNat))

/-- A frame whose calldata is that of `setKey(wire)`. -/
def setEnv (wire : Bytes) : Env3 :=
  { toEnv := ⟨fun _ => 0, fun _ => false, fun i => UInt8.ofNat ((setBytes wire).getD i 0), 0, fun _ _ => none⟩
    cdsize := 68 + ceil32 wire.length
    self := 0 }

theorem getD_app_left (l l' : List Nat) (i : Nat) (h : i < l.length) : (l ++ l').getD i 0 = l.getD i 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]

theorem getD_app_right (l l' : List Nat) (i : Nat) (h : l.length ≤ i) : (l ++ l').getD i 0 = l'.getD (i - l.length) 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right h]

theorem wbytes_getD_lt (w i : Nat) : (wbytes w).getD i 0 < 256 := by
  by_cases hi : i < 32
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by rw [wbytes_length]; exact hi)]
    simp only [wbytes, List.getElem_map, List.getElem_range, Option.getD_some]
    exact Nat.mod_lt _ (by decide)
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [wbytes_length]; omega)]
    decide

theorem ofNat_lt (v : Nat) (h : v < 256) : (UInt8.ofNat v).toNat = v := by
  rw [UInt8.toNat_ofNat']; exact Nat.mod_eq_of_lt h

/-- **`SetCall` is satisfiable**, for every wire key. -/
theorem setCall_nonvacuous (wire : Bytes) : SetCall (setEnv wire) wire := by
  have l4 : ([0x21, 0x8e, 0xbf, 0xa3] : List Nat).length = 4 := rfl
  refine ⟨fun i hi => ?_, fun i hi => ?_, fun i hi => ?_, fun i hi => ?_, rfl, rfl⟩
  · show (UInt8.ofNat ((setBytes wire).getD i 0)).toNat = _
    unfold setBytes
    rw [getD_app_left _ _ _ (by rw [l4]; exact hi)]
    match i, hi with
    | 0, _ => rfl
    | 1, _ => rfl
    | 2, _ => rfl
    | 3, _ => rfl
  · show (UInt8.ofNat ((setBytes wire).getD (4 + i) 0)).toNat = _
    unfold setBytes
    rw [getD_app_right _ _ _ (by rw [l4]; omega), l4, Nat.add_sub_cancel_left,
      getD_app_left _ _ _ (by rw [wbytes_length]; exact hi)]
    exact ofNat_lt _ (wbytes_getD_lt _ _)
  · show (UInt8.ofNat ((setBytes wire).getD (36 + i) 0)).toNat = _
    unfold setBytes
    rw [getD_app_right _ _ _ (by rw [l4]; omega), l4,
      getD_app_right _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
      show 36 + i - 4 - 32 = i by omega, getD_app_left _ _ _ (by rw [wbytes_length]; exact hi)]
    exact ofNat_lt _ (wbytes_getD_lt _ _)
  · show UInt8.ofNat ((setBytes wire).getD (68 + i) 0) = _
    unfold setBytes
    rw [getD_app_right _ _ _ (by rw [l4]; omega), l4,
      getD_app_right _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
      getD_app_right _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
      show 68 + i - 4 - 32 - 32 = i by omega, List.getD_eq_getElem?_getD, List.getElem?_map,
      List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi]
    simp

end L6d
