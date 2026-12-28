/- SPDX-License-Identifier: MIT
   L16h: **L16d's `TailSpec` from L16g's `tail_run`.**

   With the code of the tail (L16g `TCode`, L16b `Code44`, s_inv at 39897), the helper (`HelperCall`), the key
   contract (`KeyCall`) and tr in the directory of the root key contract, the run from 19049 with the memory that
   the host leaves returns the verdict of the base model `coreNoble .l44`:
   * the guard of the decoder rejects exactly when `goodN .l44` does (`guard_good`), with the failure word;
   * otherwise the slot copies replay SampleInBall on the helper's output on c̃ (`chal_words`), the forward kernel
     runs on minus the challenge, the key contract on the five columns, s_inv gives the rows `nobleRow .l44`
     (L16f `row_nobleRow`), the helper hashes marker ‖ µ ‖ w1 and the first word is compared with c̃. -/
import L16h.Chal
import L16h.Resp
import L16h.KeyCall
import L16h.HostMem
import L16h.Rows
import L16d.Verify

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Host
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_cases44)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (TailSpec AtTail hostMem ctIn muIn MARK HelperCall hOf dd e6)
open L16g.T (kMem kOut fC rowW invMem finIn finMem tailReply finAddr mcopyM mcopyM_in mcopyM_out colSt)

/-- What the tail needs from the frame besides its code: the helper, the key contract at the root address, tr
    in the root's code at kof. -/
structure TailEnv (E : Env3) (helper kof : Nat) (Hm : List Nat → List Nat) (key : Key) : Prop where
  helperCall : HelperCall E helper Hm
  keyCall : KeyCall E (E.sload 0) key
  trLen : key.tr.length = 64
  dirTr : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat

/-! ### Memory of the accepted path -/

section
variable (f3 : L16b.Arg → Nat) (M4 : Nat → Nat) (out1 out2 : List Nat)

theorem kMem_lo (x : Nat) (h1 : 2048 ≤ x) (h2 : x < 11456) : kMem f3 M4 x = M4 x := by
  unfold kMem
  rw [L16g.T.colSt_out _ _ _ _ (Or.inl (by omega)), chMem_hi _ _ h1]

theorem kOut_lo (x : Nat) (h1 : 2048 ≤ x) (h2 : x < 3264) : kOut f3 M4 out1 x = M4 x := by
  unfold kOut
  rw [wm_out _ _ _ _ (Or.inl (by omega)), kMem_lo _ _ _ h1 (by omega)]

/-- The memory G of the final helper call. -/
abbrev finG (W0 : Nat → Nat) : Nat → Nat :=
  mstore (mcopyM (invMem (rowW W0 3) (wordAt (rowW W0 3) 3232)) 0xc00 0 192) 0x960
    0xface650400000000000000000000000000000000000000000000000000000000

theorem finG_lo (W0 : Nat → Nat) (x : Nat) (h1 : 218 ≤ x) (h2 : x < 2496) (h3 : x < 2400 ∨ 2432 ≤ x) :
    finG W0 x = W0 x := by
  unfold finG
  rw [Rec.mstore_out _ _ _ _ (by omega), mcopyM_out _ _ _ _ _ (Or.inl (by omega)), invMem_hi _ _ _ h1,
    rowW_mid _ _ _ (by decide) (Or.inl ⟨h1, h2⟩)]

theorem finMem_lo (W0 : Nat → Nat) (x : Nat) (h1 : 218 ≤ x) (h2 : x < 2496) (h3 : x < 2400 ∨ 2432 ≤ x) :
    finMem W0 out2 x = W0 x := by
  unfold finMem
  rw [wm_out _ _ _ _ (Or.inr (by rw [List.length_take]; omega))]
  exact finG_lo W0 x h1 h2 h3

end

theorem getD_flat4 (g : Nat → Nat → Nat) (t : Nat) (ht : t < 768) :
    ((List.range 4).flatMap (fun i => (List.range 192).map (g i))).getD t 0 = g (t / 192) (t % 192) := by
  have e : (List.range 4).flatMap (fun i => (List.range 192).map (g i)) =
      (List.range 192).map (g 0) ++ ((List.range 192).map (g 1) ++ ((List.range 192).map (g 2) ++
        ((List.range 192).map (g 3)))) := by
    simp [List.range_succ, List.flatMap]
  rw [e]
  by_cases h0 : t < 192
  · rw [getD_append_l _ _ _ _ (by simp; omega), getD_range_map _ _ _ h0, show t / 192 = 0 by omega, Nat.mod_eq_of_lt h0]
  rw [getD_append_r _ _ _ _ (by simp; omega)]
  simp only [List.length_map, List.length_range]
  by_cases h1 : t < 384
  · rw [getD_append_l _ _ _ _ (by simp; omega), getD_range_map _ _ _ (by omega), show t / 192 = 1 by omega,
      show t % 192 = t - 192 by omega]
  rw [getD_append_r _ _ _ _ (by simp; omega)]
  simp only [List.length_map, List.length_range]
  by_cases h2 : t < 576
  · rw [getD_append_l _ _ _ _ (by simp; omega), getD_range_map _ _ _ (by omega), show t / 192 = 2 by omega,
      show t % 192 = t - 192 - 192 by omega]
  rw [getD_append_r _ _ _ _ (by simp; omega)]
  simp only [List.length_map, List.length_range]
  rw [getD_range_map _ _ _ (by omega), show t / 192 = 3 by omega, show t % 192 = t - 192 - 192 - 192 by omega]

/-- The input of the final helper call: marker, the 64 bytes at 0x980 and the four rows. -/
theorem finIn_eq (W0 : Nat → Nat) :
    finIn W0 = wordBytes MARK ++ (readMem W0 0x980 64 ++
      (List.range 4).flatMap (fun i => (List.range 192).map (rowB W0 i))) := by
  apply rm_of_getD _ _ _ _ (by simp only [List.length_append, wordBytes_length, rm_length, List.length_flatMap, List.length_map, List.length_range]; rfl)
  intro t ht
  by_cases h : t < 32
  · rw [getD_append_l _ _ _ _ (by rw [wordBytes_length]; exact h), wordBytes_getD _ _ h,
      mstore_at _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left]
  rw [getD_append_r _ _ _ _ (by rw [wordBytes_length]; omega), wordBytes_length,
    Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
  by_cases h2 : t < 96
  · rw [getD_append_l _ _ _ _ (by rw [rm_length]; omega), rm_getD _ _ _ _ (by omega),
      mcopyM_out _ _ _ _ _ (Or.inl (by omega)), invMem_hi _ _ _ (by omega),
      rowW_mid _ _ _ (by decide) (Or.inl ⟨by omega, by omega⟩), show 0x960 + t = 0x980 + (t - 32) by omega]
  rw [getD_append_r _ _ _ _ (by rw [rm_length]; omega), rm_length, getD_flat4 _ _ (by omega)]
  by_cases h3 : t < 672
  · rw [mcopyM_out _ _ _ _ _ (Or.inl (by omega)), invMem_hi _ _ _ (by omega),
      show 0x960 + t = 2496 + 192 * ((t - 32 - 64) / 192) + (t - 32 - 64) % 192 by omega,
      rowW_rows _ _ (by decide) _ _ (by omega) (Nat.mod_lt _ (by decide))]
  · rw [show 0x960 + t = 0xc00 + (t - 672) by omega, mcopyM_in _ _ _ _ _ (by omega), Nat.zero_add,
      show (t - 32 - 64) / 192 = 3 by omega, show (t - 32 - 64) % 192 = t - 672 by omega]

end L16h
