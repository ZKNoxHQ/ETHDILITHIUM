/- SPDX-License-Identifier: MIT
   L6b: the reject paths of `_expand` on the bytecode at the level of ML-DSA-44, from the entry of `_expand`
   (pc 4625) with the wire key at `off` in the calldata (68 for expandKey, 132 for verify). Written by
   tools/wire_reject_gen.py; the level constants are those of Wire/VPaths.lean.

   * `rej_mode44_at`: a key of this level whose mode is above 1, or a zero verifier: `BadWireKey()`.
   * `rej_len44_at`, `rej_end44_at`: a key with the header of an explicit key of this level (mode 0,
     full mask) and another length than 14787 bytes: `BadWireKey()` (t1 ends past the key, or the key does not
     end with its last polynomial). -/
import MLDSA.KS.Wire.RejCommon

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem lev44_at (cd : Nat → UInt8) (off : Nat) (wire : Bytes) (K : KeyAt cd off wire) (b : UInt8) (rest : Bytes)
    (hw : wire = b :: rest) (hb : b.toNat / 64 = 1) :
    wmul (wshr 6 (if 0 < 32 then cdword cd off / 256 ^ (31 - 0) % 256 else 0))
      (if (if wire.length = 0 then 1 else 0) = 0 then 1 else 0) = 1 := by
  have hl : wire.length ≠ 0 := by rw [hw]; simp
  rw [byte0_at cd off wire K b rest hw, if_neg hl, if_pos rfl]
  unfold wshr wmul W
  rw [if_pos (by decide), show b.toNat / 2^6 = 1 from hb]
  all_goals decide

theorem hv44m (v : Nat) (hv : v < 2^160) : (wand v 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = v := by
  rw [wand160 _ hv]; exact Nat.mod_eq_of_lt (by omega)

/-- From the entry of `_expand`: a key of the level of ML-DSA-44 with a mode above 1, or a zero verifier
    `v44`, reverts with `BadWireKey()`. -/
theorem rej_mode44_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire) (b : UInt8) (rest : Bytes) (hw : wire = b :: rest)
    (hb : b.toNat / 64 = 1) (hm : b.toNat % 64 > 1 ∨ v44 = 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have h63 : wand (if 0 < 32 then cdword E.toEnv.cd off / 256 ^ (31 - 0) % 256 else 0) 63 = b.toNat % 64 := by
    rw [byte0_at _ off wire K b rest hw]
    unfold wand
    rw [show (63 : Nat) = 2^6 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]
  have r := wRejMode44 E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev44_at _ off wire K b rest hw hb)
    (by rw [hv44m _ C.v44Lt, h63]; (repeat' split) <;> first | decide | omega)
  rw [badKey_mem] at r
  exact r

theorem hdr44_at (cd : Nat → UInt8) (off : Nat) (wire : Bytes) (K : KeyAt cd off wire)
    (hh : wire.take 3 = Wire.headerBytes .l44 false 0xffff) :
    ∀ i, i < 3 → (cd (off + i)).toNat = ([0x40, 0xff, 0xff] : List Nat).getD i 0 := by
  have hbn : ∀ i, i < 3 → ((Wire.headerBytes .l44 false 0xffff).getD i 0).toNat = ([0x40, 0xff, 0xff] : List Nat).getD i 0 := by
    decide
  intro i hi
  have hl : i < wire.length := by
    have := congrArg List.length hh
    simp only [List.length_take] at this
    have h2 : (Wire.headerBytes .l44 false 0xffff).length = 3 := by decide
    omega
  have e : wire.getD i 0 = (wire.take 3).getD i 0 := by
    simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
  rw [K i hl, e, hh, hbn i hi]

theorem hdr44_cons (wire : Bytes) (hh : wire.take 3 = Wire.headerBytes .l44 false 0xffff) :
    ∃ b rest, wire = b :: rest ∧ b.toNat = 64 := by
  cases wire with
  | nil => exact absurd hh (by decide)
  | cons b rest =>
    refine ⟨b, rest, rfl, ?_⟩
    have e : ((b :: rest).take 3).getD 0 0 = b := rfl
    rw [hh] at e
    rw [← e]; decide

/-- From the entry of `_expand`: a key with the header of an explicit ML-DSA-44 key (mode 0, full mask) whose
    t1 ends past its end reverts with `BadWireKey()`. -/
theorem rej_len44_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire)
    (hh : wire.take 3 = Wire.headerBytes .l44 false 0xffff) (hn : wire.length < 3011)
    (hoff : off < 2^32) (hv : v44 ≠ 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have hb := hdr44_at _ off wire K hh
  obtain ⟨b, rest, hw, hb0⟩ := hdr44_cons wire hh
  have hb1 : (E.toEnv.cd (off + 1)).toNat = 0xff := hb 1 (by decide)
  have hb2 : (E.toEnv.cd (off + 2)).toNat = 0xff := hb 2 (by decide)
  have r := wRejLen44 E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev44_at _ off wire K b rest hw (by rw [hb0]))
    (by rw [byte0_at _ off wire K b rest hw, hb0]; decide)
    (by rw [cdword_mask2, hb1, hb2])
    (by rw [hv44m _ C.v44Lt, if_neg hv]; decide)
    (by rw [wadd_of_lt off 2 (by omega), wadd_of_lt 1 (off + 2) (by omega), wadd_of_lt 2944 (1 + (off + 2)) (by omega),
      wadd_of_lt (2944 + (1 + (off + 2))) 64 (by omega), wadd_of_lt off wire.length (by omega)]; (repeat' split) <;> first | decide | omega)
  rw [badKey_mem] at r
  exact r

/-- From the entry of `_expand`: a key with the header of an explicit ML-DSA-44 key (mode 0, full mask) that
    holds t1 and whose length is not 14787 reverts with `BadWireKey()` after the loops. -/
theorem rej_end44_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire)
    (hh : wire.take 3 = Wire.headerBytes .l44 false 0xffff) (hn : 3011 ≤ wire.length)
    (hne : wire.length ≠ 14787) (hoff : off + wire.length < 2^32) (hv : v44 ≠ 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have hb := hdr44_at _ off wire K hh
  obtain ⟨b, rest, hw, hb0⟩ := hdr44_cons wire hh
  have hb1 : (E.toEnv.cd (off + 1)).toNat = 0xff := hb 1 (by decide)
  have hb2 : (E.toEnv.cd (off + 2)).toNat = 0xff := hb 2 (by decide)
  have s := wExpS44 E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev44_at _ off wire K b rest hw (by rw [hb0]))
    (by rw [byte0_at _ off wire K b rest hw, hb0]; decide)
    (by rw [cdword_mask2, hb1, hb2])
    (by rw [hv44m _ C.v44Lt, if_neg hv]; decide)
    (by rw [wadd_of_lt off 2 (by omega), wadd_of_lt 1 (off + 2) (by omega), wadd_of_lt 2944 (1 + (off + 2)) (by omega),
      wadd_of_lt (2944 + (1 + (off + 2))) 64 (by omega), wadd_of_lt off wire.length (by omega)]; (repeat' split) <;> first | decide | omega)
  rw [show wadd (wadd 1 (wadd off 2)) 64 = off + 67 by
    rw [wadd_of_lt off 2 (by omega), wadd_of_lt 1 (off + 2) (by omega), wadd_of_lt (1 + (off + 2)) 64 (by omega)]; omega,
    hv44m _ C.v44Lt] at s
  have r := run_end s (run_end (t1_loop E v44 v65 v87 h44 h65 h87 C 0x5aa0 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) off wire.length 23 y4 v44
      0x52e0 0x820 y5 S rds buf (by decide) 4 0x4a20 (off + 67) _ (by decide) (by omega))
    (run_end (wT1Exit E v44 v65 v87 h44 h65 h87 C 0x5aa0 0x5aa0 4 (off + 67 + 736 * 4) 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) off wire.length
      23 y4 v44 0x52e0 0x820 y5 S _ rds buf (by decide))
    (run_end (a_loop E v44 v65 v87 h44 h65 h87 C 23 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) off wire.length y4 v44 0x52e0 0x820 y5 16 S rds buf
      (by decide +kernel)
      (by
        intro f hf
        rw [show wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 240 by decide +kernel]
        rw [cdword_mask2, hb1, hb2]
        revert f; decide)
      16 0 0x820 (off + 67 + 736 * 4) _ (by decide) (by decide) (by decide) (by omega))
    (wRejEnd E v44 v65 v87 h44 h65 h87 C 23 4 (0x820 + 1056 * 16) 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) (0 + 16) off wire.length
      (off + 67 + 736 * 4 + 736 * 16) y4 v44 0x52e0 0x820 y5 S _ rds buf (by decide +kernel)
      (by
        rw [wadd_of_lt off wire.length (by omega)]
        intro h0; unfold wxor at h0; have := xor_eq_zero' _ _ h0; omega)))))
  rw [badKey_mem] at r
  exact r

/-- The model refuses the keys of `rej_len44_at` and `rej_end44_at`. -/
theorem rej_explicit44_model (H : Xof) (wire : Bytes)
    (hh : wire.take 3 = Wire.headerBytes .l44 false 0xffff) (hne : wire.length ≠ 14787) :
    ∀ v, Wire.decode H wire ≠ .ok v := by
  intro v hd
  have := Wire.decode_explicit_length H .l44 wire (by exact hh) v hd
  exact hne (by rw [this]; rfl)

end MLDSA.KS.Wire
