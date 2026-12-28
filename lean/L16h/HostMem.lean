/- SPDX-License-Identifier: MIT
   L16h: the host memory of DFS44G3 / DFS44G3C at the challenge stage (L16d `hostMem`): what the tail reads from it
   (the slot area zero, the response z, the hint words B, µ, the two reply words, c̃) and the inputs of the two
   helper calls of the host (`muIn` = marker ‖ tr ‖ 0 ‖ 0 ‖ msg, `ctIn` = marker ‖ c̃). -/
import L16d.Host
import MLDSA.KS.Host.Mem
import MLDSA.KS.Host.Model

set_option autoImplicit false

namespace L16d.H
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q

theorem h98_dd (E : Env3) (sg : Nat) (B : List Nat) : wordAt (dd E sg (e6 E fun _ => 0) B) 0x3540 = 98 := by
  obtain ⟨-, e98, -, -, -⟩ := L16d.H.e6_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _)
  rw [← e98]
  exact Rec.wordAt_congr _ _ _ (fun j hj => by simp only [dd, dh, cdc]; memr)

end L16d.H

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host
open MLDSA.KS.Dec (bt)
open L16d.H (hostMem ctIn mmu mv0 muIn dd dh sm1 MARK HelperCall)
open MLDSA.KS.Q (wordBytes)

theorem wadd32 (sg : Nat) (hsg : sg < 2 ^ 64) : wadd sg 32 = sg + 32 := by
  unfold wadd W; exact Nat.mod_eq_of_lt (by omega)

section
variable (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (sg : Nat) (B : List Nat)

theorem hm_zero (a : Nat) (h1 : 96 ≤ a) (h2 : a < 2048) : hostMem E kof Hm sg B a = 0 := by
  simp only [hostMem, mmu, mv0, dd, dh, L16d.H.cdc, L16d.H.e6]
  memr

theorem hm_z (hsg : sg < 2 ^ 64) (i : Nat) (hi : i < 2304) :
    hostMem E kof Hm sg B (10912 + i) = (E.toEnv.cd (sg + 32 + i)).toNat := by
  simp only [hostMem, mmu, mv0, dd, dh, L16d.H.cdc, L16d.H.e6, wadd32 sg hsg]
  memr

theorem hm_B (hB : B.length = 128) (t : Nat) (ht : t < 128) : hostMem E kof Hm sg B (3136 + t) = B.getD t 0 := by
  simp only [hostMem, mmu, mv0, dd, dh, L16d.H.cdc, L16d.H.e6]
  memr

theorem hm_mu (helper : Nat) (HC : HelperCall E helper Hm) (t : Nat) (ht : t < 64) :
    hostMem E kof Hm sg B (0x980 + t) = (Hm (muIn E kof (dd E sg (L16d.H.e6 E fun _ => 0) B))).getD t 0 := by
  have hl := HC.len (muIn E kof (dd E sg (L16d.H.e6 E fun _ => 0) B))
  simp only [hostMem, mmu]
  memr

theorem hm_ct (t : Nat) (ht : t < 32) : hostMem E kof Hm sg B (0xce0 + t) = (E.toEnv.cd (sg + t)).toNat := by
  simp only [hostMem, mmu, mv0, dd, dh, L16d.H.cdc, L16d.H.e6]
  memr

theorem hm_ok : readMem (hostMem E kof Hm sg B) 2272 32 = wordBytes OKW := by
  apply rm_of_getD _ _ _ _ (wordBytes_length _)
  intro j hj
  rw [wordBytes_getD _ _ hj]
  simp only [hostMem, mmu, mv0, dd, dh, L16d.H.cdc, L16d.H.e6]
  memr

theorem hm_fail : readMem (hostMem E kof Hm sg B) 2304 32 = wordBytes FAILW := by
  apply rm_of_getD _ _ _ _ (wordBytes_length _)
  intro j hj
  rw [wordBytes_getD _ _ hj]
  simp only [hostMem, mmu, mv0, dd, dh, L16d.H.cdc, L16d.H.e6]
  memr

theorem hm_root (hr : E.sload 0 < 2 ^ 256) : wordAt (hostMem E kof Hm sg B) 0x920 = E.sload 0 := by
  apply Rec.wordAt_bytes _ _ _ hr
  intro j hj
  simp only [hostMem, mmu, mv0]
  memr

/-- The input of the helper call on c̃: the marker word, then the 32 bytes of c̃. -/
theorem ctIn_eq (sig : Bytes) (hl : sig.length = 2420) (hs : SigAt E.toEnv.cd sg sig) :
    ctIn E kof Hm sg B = wordBytes MARK ++ (sig.take 32).map UInt8.toNat := by
  apply rm_of_getD _ _ _ _ (by simp [wordBytes_length, hl])
  intro i hi
  by_cases h : i < 32
  · rw [getD_append_l _ _ _ _ (by rw [wordBytes_length]; exact h), wordBytes_getD _ _ h]
    simp only [sm1]
    rw [mstore_at _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left]
  · rw [getD_append_r _ _ _ _ (by rw [wordBytes_length]; omega), wordBytes_length, getD_map_toNat,
      getD_take' _ _ _ _ (by omega)]
    simp only [sm1]
    rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega)), show 0xcc0 + i = 0xce0 + (i - 32) by omega,
      hm_ct E kof Hm sg B (i - 32) (by omega), hs _ (by omega)]

/-- The input of the helper call for µ: the marker word, then tr ‖ 0 ‖ 0 ‖ msg. -/
theorem muIn_eq (key : Key) (msg : Bytes) (hml : msg.length = 32) (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat)
    (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) :
    muIn E kof (dd E sg (L16d.H.e6 E fun _ => 0) B) = wordBytes MARK ++ (msgN key.tr [] msg).map UInt8.toNat := by
  obtain ⟨-, -, emsg, -, -⟩ := L16d.H.e6_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _)
  have h98 := L16d.H.h98_dd E sg B
  have hlen : wadd (wordAt (mv0 E kof (dd E sg (L16d.H.e6 E fun _ => 0) B)) 0x3540) 32 = 130 := by
    rw [L16d.H.mv0_len, h98]; decide
  unfold muIn
  rw [hlen]
  apply rm_of_getD _ _ _ _ (by simp [wordBytes_length, msgN, htr, hml])
  intro i hi
  by_cases h : i < 32
  · rw [getD_append_l _ _ _ _ (by rw [wordBytes_length]; exact h), wordBytes_getD _ _ h,
      mstore_at _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left]
  · rw [getD_append_r _ _ _ _ (by rw [wordBytes_length]; omega), wordBytes_length, getD_map_toNat,
      Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
    unfold msgN
    by_cases h2 : i < 96
    · rw [getD_append_l _ _ _ _ (by rw [htr]; omega)]
      simp only [mv0]
      rw [wm_in_rm _ _ _ _ _ _ (by omega) (by omega), show 0x940 + (0x3540 + i - 0x3560) = 0x940 + (i - 32) by omega,
        wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, hx _ (by omega)]
    · rw [getD_append_r _ _ _ _ (by rw [htr]; omega), htr]
      have e : mv0 E kof (dd E sg (L16d.H.e6 E fun _ => 0) B) (0x3540 + i) = L16d.H.e6 E (fun _ => 0) (0x35a0 + (i - 96)) := by
        simp only [mv0, dd, dh, L16d.H.cdc]
        rw [show 0x3540 + i = 0x35a0 + (i - 96) by omega]
        memr
      rw [e, emsg _ (by omega)]
      by_cases h3 : i - 96 < 2
      · rw [if_pos h3]
        have : i - 32 - 64 = 0 ∨ i - 32 - 64 = 1 := by omega
        rcases this with e1 | e1 <;> rw [e1] <;> rfl
      · rw [if_neg h3]
        obtain ⟨k, hk⟩ : ∃ k, i - 32 - 64 = k + 2 := ⟨i - 98, by omega⟩
        rw [hk, show 34 + (i - 96) = 36 + k by omega, hm k (by omega)]
        rfl

end

end L16h
