/- SPDX-License-Identifier: MIT
   The challenge stage of the host of DFQ87G3 (`_prepareChallenge87`), on its bytes: from the call of
   the SHAKE helper on c̃ (64 bytes at 17952) to the jump into the tail at 50815.

   The helper returns 136 bytes: eight bytes of signs and 128 candidate bytes. Two filters keep the
   candidates accepted by the 60 draws of SampleInBall (32 from 196, then 28 from 228); four words form
   the record of 128 bytes that the forward kernel replays (L5g/Draw87.lean, `DrawOK87`).

   batch1_87, batch2_87: the accepted bytes in the windows of the two filters.
   record_ok87: the four words are a well-formed record.
   stage_run87: the whole stage, when the 128 candidates supply the 60 draws (then the cursor never
   passes the refill bound 19876 and the refill path is not taken). -/
import L18b.Loop
import L5k.Words87
import L18b.HStage
import L18b.Decode
import L5g.Draw87

set_option autoImplicit false

namespace L18b
open MLDSA.KS.H87 (M3f M4f M4c M8f C3w m3f_bt m4f_bt m4c_bt sp0 sp1 sp2 sp3 SW87 sign_word87)
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Rec (flg bt_lt bt_wordAt wordAt_lt pend lst lst_congr lst_getD lst_of_list lst_length
  accepted_take accepted_zero flg_zero C0 C1 C2 sgn8 sgn_bit xor3_le idx_word
  wadd_small getD_lt wm_lt getD_drop wordAt_mstore wordAt_congr wordAt_bytes sgnOf cdOfL_toNat rm_lt mstore_lt
  mstore_in mstore_out)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.L5g (DrawOK87)

/-! The accepted bytes in the two windows. -/

/-- After the first filter: 32 accepted bytes in its window, and the 28 others are the bytes accepted
    from the stream that starts 32 bytes after the cursor (memory that the filter has not written). -/
theorem batch1_87 (mem0 : Nat → Nat) (s0 r w : Nat) (mem : Nat → Nat) (A : List Nat) (hA : A.length = 60)
    (I : LInv87 mem0 s0 128 60 196 A r w mem) (hz : flg B1 w = 0) :
    r ≤ 68 ∧ (∀ k, k < 32 → bt k w ≤ bt k B1) ∧ (∀ i, i < 32 → A.getD i 0 = bt i w) ∧
      (accepted 28 228 (lst (fun t => mem0 (s0 + r + 32 + t)) 0 (96 - r))).length = 28 ∧
      ∀ i, i < 28 → A.getD (32 + i) 0 =
        (accepted 28 228 (lst (fun t => mem0 (s0 + r + 32 + t)) 0 (96 - r))).getD i 0 := by
  have hlen := linv87_len mem0 s0 128 60 196 A r w mem hA I
  have hb := (flg_zero B1 w I.wlt b1_ok.hi).mp hz
  have hr : r ≤ 68 := by omega
  have e := accepted_take (pend mem0 s0 r w) 32 28 196 0 (96 - r) (fun t ht => by
    show (if 0 + t < 32 then bt (0 + t) w else _) ≤ 196 + t
    rw [if_pos (by omega), Nat.zero_add, ← b1_ok.lo t ht]
    exact hb t (by omega))
  rw [show 32 + 28 = 60 from rfl, show 32 + (96 - r) = 128 - r by omega, I.acc, show 196 + 32 = 228 from rfl,
    show 0 + 32 = 32 from rfl] at e
  have es : lst (pend mem0 s0 r w) 32 (96 - r) = lst (fun t => mem0 (s0 + r + 32 + t)) 0 (96 - r) := by
    have gen : ∀ (len a : Nat), lst (pend mem0 s0 r w) (32 + a) len = lst (fun t => mem0 (s0 + r + 32 + t)) a len := by
      intro len
      induction len with
      | zero => intro a; rfl
      | succ len ih =>
        intro a
        show pend mem0 s0 r w (32 + a) :: lst (pend mem0 s0 r w) (32 + a + 1) len =
          mem0 (s0 + r + 32 + a) :: lst (fun t => mem0 (s0 + r + 32 + t)) (a + 1) len
        rw [show 32 + a + 1 = 32 + (a + 1) by omega, ih (a + 1)]
        congr 1
        show (if 32 + a < 32 then bt (32 + a) w else mem0 (s0 + r + (32 + a))) = _
        rw [if_neg (by omega)]
        congr 1; omega
    exact gen (96 - r) 0
  rw [es] at e
  have hl : (lst (pend mem0 s0 r w) 0 32).length = 32 := lst_length _ _ _
  refine ⟨hr, hb, ?_, ?_, ?_⟩
  · intro i hi
    rw [e, List.getD_eq_getElem?_getD, List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD,
      lst_getD _ 32 0 i hi, Nat.zero_add]
    show (if i < 32 then bt i w else _) = _
    rw [if_pos hi]
  · have := congrArg List.length e
    rw [hA, List.length_append, hl] at this
    omega
  · intro i _
    rw [e, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), hl, Nat.add_sub_cancel_left,
      ← List.getD_eq_getElem?_getD]

/-- After the second filter: 28 accepted bytes in its window. -/
theorem batch2_87 (mem0 : Nat → Nat) (s0 N r w : Nat) (mem : Nat → Nat) (A : List Nat) (hA : A.length = 28)
    (I : LInv87 mem0 s0 N 28 228 A r w mem) (hz : flg B2 w = 0) :
    r + 28 ≤ N ∧ (∀ k, k < 32 → bt k w ≤ bt k B2) ∧ ∀ i, i < 28 → A.getD i 0 = bt i w := by
  have hlen := linv87_len mem0 s0 N 28 228 A r w mem hA I
  have hb := (flg_zero B2 w I.wlt b2_ok.hi).mp hz
  have e := accepted_take (pend mem0 s0 r w) 28 0 228 0 (N - r - 28) (fun t ht => by
    show (if 0 + t < 32 then bt (0 + t) w else _) ≤ 228 + t
    rw [if_pos (by omega), Nat.zero_add, ← b2_ok.lo t ht]
    exact hb t (by omega))
  rw [show 28 + 0 = 28 from rfl, show 28 + (N - r - 28) = N - r by omega, I.acc, accepted_zero, List.append_nil] at e
  refine ⟨by omega, hb, ?_⟩
  intro i hi
  rw [e, lst_getD _ 28 0 i hi, Nat.zero_add]
  show (if i < 32 then bt i w else _) = _
  rw [if_pos (by omega)]

/-! The record. -/

/-- The four words of the record are a well-formed record for the accepted bytes and the sign bits. -/
theorem record_ok87 (cd : Nat → UInt8) (out : List Nat) (w1 w2 sw : Nat) (hbytes : ∀ v ∈ out, v < 256)
    (hw1 : w1 < 2^256) (hw2 : w2 < 2^256) (hsw : ∀ a, a < 8 → bt a sw = out.getD a 0)
    (A : List Nat) (hA1 : ∀ i, i < 32 → A.getD i 0 = bt i w1) (hA2 : ∀ i, i < 28 → A.getD (32 + i) 0 = bt i w2)
    (hb1 : ∀ k, k < 32 → bt k w1 ≤ bt k B1) (hb2 : ∀ k, k < 32 → bt k w2 ≤ bt k B2)
    (c0 : ∀ i, i < 32 → (cd (32 + i)).toNat = bt i (wadd (wxor M3f w1) M4f))
    (c1 : ∀ i, i < 32 → (cd (64 + i)).toNat = bt i (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)))
    (c2 : ∀ i, i < 28 → (cd (96 + i)).toNat = bt i (wadd (wxor M3f w2) M4c))
    (c3 : ∀ i, i < 28 → (cd (128 + i)).toNat = bt i (SW87 (bt 4 sw) (bt 5 sw) (bt 6 sw) (bt 7 sw))) :
    ∀ i, i < 60 → DrawOK87 cd i (A.getD i 0) (sgn8 (fun a => out.getD a 0) / 2^i % 2) := by
  have ht : ∀ a, a < 8 → (fun a => out.getD a 0) a < 256 := fun a _ => getD_lt out hbytes a
  have x1 : ∀ k, k < 32 → (bt k M3f ^^^ bt k w1) + bt k M4f < 256 := by
    intro k hk
    rw [m3f_bt k hk, m4f_bt k hk]
    have := hb1 k hk
    rw [b1_ok.lo k hk] at this
    have := xor3_le (bt k w1) (by omega)
    omega
  have x2 : ∀ k, k < 32 → (bt k M3f ^^^ bt k w2) + bt k M4c < 256 := by
    intro k hk
    rw [m3f_bt k hk, m4c_bt k hk]
    by_cases h : k < 24
    · have := hb2 k hk
      rw [b2_ok.lo k (by omega)] at this
      have := xor3_le (bt k w2) (by omega)
      rw [if_pos h]; omega
    · rw [if_neg h, Nat.add_zero]
      exact Nat.xor_lt_two_pow (n := 8) (by decide) (bt_lt k w2)
  have i1 := idx_word M3f M4f w1 hw1 (by decide) (by decide) x1
  have i2 := idx_word M3f M4c w2 hw2 (by decide) (by decide) x2
  have b0 := bt_lt 0 sw; have b1 := bt_lt 1 sw; have b2 := bt_lt 2 sw; have b3 := bt_lt 3 sw
  have b4 := bt_lt 4 sw; have b5 := bt_lt 5 sw; have b6 := bt_lt 6 sw; have b7 := bt_lt 7 sw
  intro i hi
  have sb := sgn_bit (fun a => out.getD a 0) ht (i / 8) (i % 8) (by omega) (Nat.mod_lt _ (by decide))
  rw [show 8 * (i / 8) + i % 8 = i by omega] at sb
  have hbit : sgn8 (fun a => out.getD a 0) / 2^i % 2 ≤ 1 := by
    have := Nat.mod_lt (sgn8 (fun a => out.getD a 0) / 2^i) (by decide : 0 < 2); omega
  by_cases h32 : i < 32
  · have hj := hA1 i h32
    have hle := hb1 i h32
    rw [b1_ok.lo i h32] at hle
    refine ⟨?_, by rw [hj]; omega, ?_, hbit⟩
    · rw [if_pos h32, if_pos (by omega), c0 i h32, i1 i h32, m3f_bt i h32, m4f_bt i h32, hj]
      show _ = (bt i w1 ^^^ 3) + 4
      rw [Nat.xor_comm]
    · rw [if_pos h32, c1 i h32, sign_word87 _ _ _ _ b0 b1 b2 b3 i h32]
      congr 1
      rw [sb]
      show _ = out.getD (i / 8) 0 / 2^(i % 8) % 2
      by_cases a : i < 8
      · rw [if_pos a, hsw 0 (by decide), show i / 8 = 0 by omega]
      · by_cases b : i < 16
        · rw [if_neg a, if_pos b, hsw 1 (by decide), show i / 8 = 1 by omega]
        · by_cases c : i < 24
          · rw [if_neg a, if_neg b, if_pos c, hsw 2 (by decide), show i / 8 = 2 by omega]
          · rw [if_neg a, if_neg b, if_neg c, hsw 3 (by decide), show i / 8 = 3 by omega]
  · have hi' : i - 32 < 28 := by omega
    have hj := hA2 (i - 32) hi'
    rw [show 32 + (i - 32) = i by omega] at hj
    have hle := hb2 (i - 32) (by omega)
    rw [b2_ok.lo (i - 32) hi'] at hle
    refine ⟨?_, by rw [hj]; omega, ?_, hbit⟩
    · rw [if_neg h32, show 64 + i = 96 + (i - 32) by omega, c2 (i - 32) hi', i2 (i - 32) (by omega),
        m3f_bt (i - 32) (by omega), m4c_bt (i - 32) (by omega), hj]
      by_cases h56 : i < 56
      · rw [if_pos h56, if_pos (by omega)]
        show _ = (bt (i - 32) w2 ^^^ 3) + 4
        rw [Nat.xor_comm]
      · rw [if_neg h56, if_neg (by omega), Nat.add_zero]
        show _ = bt (i - 32) w2 ^^^ 3
        rw [Nat.xor_comm]
    · rw [if_neg h32, show 96 + i = 128 + (i - 32) by omega, c3 (i - 32) hi',
        sign_word87 _ _ _ _ b4 b5 b6 b7 (i - 32) (by omega)]
      congr 1
      rw [sb, show (i - 32) % 8 = i % 8 by omega]
      show _ = out.getD (i / 8) 0 / 2^(i % 8) % 2
      by_cases a : i - 32 < 8
      · rw [if_pos a, hsw 4 (by decide), show i / 8 = 4 by omega]
      · by_cases b : i - 32 < 16
        · rw [if_neg a, if_pos b, hsw 5 (by decide), show i / 8 = 5 by omega]
        · by_cases c : i - 32 < 24
          · rw [if_neg a, if_neg b, if_pos c, hsw 6 (by decide), show i / 8 = 6 by omega]
          · rw [if_neg a, if_neg b, if_neg c, hsw 7 (by decide), show i / 8 = 7 by omega]

/-- The calldata of the kernel call: the selector and a well-formed record for the bytes accepted
    from the candidates `out.drop 8` and the bits of the sign number. -/
def RecOK87 (K out : List Nat) : Prop :=
  K.length = 160 ∧ (∀ v ∈ K, v < 256) ∧ Dec.selector (cdOfL K) = 0xface6501 ∧
    ∀ i, i < 60 → DrawOK87 (cdOfL K) i ((accepted 60 196 (out.drop 8)).getD i 0) (sgnOf out / 2^i % 2)

end L18b
