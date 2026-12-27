/- SPDX-License-Identifier: MIT
   L6b: the reject paths of `_expand` on the bytecode at the level of ML-DSA-65, from the entry of `_expand`
   (pc 4625) with the wire key at `off` in the calldata (68 for expandKey, 132 for verify). Written by
   tools/wire_reject_gen.py; the level constants are those of Wire/VPaths.lean.

   * `rej_mode65_at`: a key of this level whose mode is above 1, or a zero verifier: `BadWireKey()`.
   * `rej_len65_at`, `rej_end65_at`: a key with the header of an explicit key of this level (mode 0,
     full mask) and another length than 26565 bytes: `BadWireKey()` (t1 ends past the key, or the key does not
     end with its last polynomial). -/
import MLDSA.KS.Wire.RejCommon

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem lev65_at (cd : Nat → UInt8) (off : Nat) (wire : Bytes) (K : KeyAt cd off wire) (b : UInt8) (rest : Bytes)
    (hw : wire = b :: rest) (hb : b.toNat / 64 = 2) :
    wmul (wshr 6 (if 0 < 32 then cdword cd off / 256 ^ (31 - 0) % 256 else 0))
      (if (if wire.length = 0 then 1 else 0) = 0 then 1 else 0) = 2 := by
  have hl : wire.length ≠ 0 := by rw [hw]; simp
  rw [byte0_at cd off wire K b rest hw, if_neg hl, if_pos rfl]
  unfold wshr wmul W
  rw [if_pos (by decide), show b.toNat / 2^6 = 2 from hb]
  all_goals decide

theorem hv65m (v : Nat) (hv : v < 2^160) : (wand v 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = v := by
  rw [wand160 _ hv]; exact Nat.mod_eq_of_lt (by omega)

/-- From the entry of `_expand`: a key of the level of ML-DSA-65 with a mode above 1, or a zero verifier
    `v65`, reverts with `BadWireKey()`. -/
theorem rej_mode65_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire) (b : UInt8) (rest : Bytes) (hw : wire = b :: rest)
    (hb : b.toNat / 64 = 2) (hm : b.toNat % 64 > 1 ∨ v65 = 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have h63 : wand (if 0 < 32 then cdword E.toEnv.cd off / 256 ^ (31 - 0) % 256 else 0) 63 = b.toNat % 64 := by
    rw [byte0_at _ off wire K b rest hw]
    unfold wand
    rw [show (63 : Nat) = 2^6 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]
  have r := wRejMode65 E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev65_at _ off wire K b rest hw hb)
    (by rw [hv65m _ C.v65Lt, h63]; (repeat' split) <;> first | decide | omega)
  rw [badKey_mem] at r
  exact r

theorem hdr65_at (cd : Nat → UInt8) (off : Nat) (wire : Bytes) (K : KeyAt cd off wire)
    (hh : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff) :
    ∀ i, i < 5 → (cd (off + i)).toNat = ([0x80, 0x3f, 0xff, 0xff, 0xff] : List Nat).getD i 0 := by
  have hbn : ∀ i, i < 5 → ((Wire.headerBytes .l65 false 0x3fffffff).getD i 0).toNat = ([0x80, 0x3f, 0xff, 0xff, 0xff] : List Nat).getD i 0 := by
    decide
  intro i hi
  have hl : i < wire.length := by
    have := congrArg List.length hh
    simp only [List.length_take] at this
    have h2 : (Wire.headerBytes .l65 false 0x3fffffff).length = 5 := by decide
    omega
  have e : wire.getD i 0 = (wire.take 5).getD i 0 := by
    simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
  rw [K i hl, e, hh, hbn i hi]

theorem hdr65_cons (wire : Bytes) (hh : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff) :
    ∃ b rest, wire = b :: rest ∧ b.toNat = 128 := by
  cases wire with
  | nil => exact absurd hh (by decide)
  | cons b rest =>
    refine ⟨b, rest, rfl, ?_⟩
    have e : ((b :: rest).take 5).getD 0 0 = b := rfl
    rw [hh] at e
    rw [← e]; decide

/-- From the entry of `_expand`: a key with the header of an explicit ML-DSA-65 key (mode 0, full mask) whose
    t1 ends past its end reverts with `BadWireKey()`. -/
theorem rej_len65_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire)
    (hh : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff) (hn : wire.length < 4485)
    (hoff : off < 2^32) (hv : v65 ≠ 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have hb := hdr65_at _ off wire K hh
  obtain ⟨b, rest, hw, hb0⟩ := hdr65_cons wire hh
  have hmk : wordN 4 (fun x => (E.toEnv.cd x).toNat) (off + 1) = 0x3fffffff := by
    rw [wordN_shift, wordN_congr 4 _ (fun x => ([0x80, 0x3f, 0xff, 0xff, 0xff] : List Nat).getD x 0) 1 (fun i hi => hb (1 + i) (by omega))]
    decide +kernel
  have r := wRejLen65 E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev65_at _ off wire K b rest hw (by rw [hb0]))
    (by rw [byte0_at _ off wire K b rest hw, hb0]; decide)
    (by rw [cdword_mask4_65, hmk])
    (by rw [hv65m _ C.v65Lt, if_neg hv]; decide)
    (by rw [wadd_of_lt off 4 (by omega), wadd_of_lt 1 (off + 4) (by omega), wadd_of_lt 4416 (1 + (off + 4)) (by omega),
      wadd_of_lt (4416 + (1 + (off + 4))) 64 (by omega), wadd_of_lt off wire.length (by omega)]; (repeat' split) <;> first | decide | omega)
  rw [badKey_mem] at r
  exact r

/-- From the entry of `_expand`: a key with the header of an explicit ML-DSA-65 key (mode 0, full mask) that
    holds t1 and whose length is not 26565 reverts with `BadWireKey()` after the loops. -/
theorem rej_end65_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire)
    (hh : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff) (hn : 4485 ≤ wire.length)
    (hne : wire.length ≠ 26565) (hoff : off + wire.length < 2^32) (hv : v65 ≠ 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have hb := hdr65_at _ off wire K hh
  obtain ⟨b, rest, hw, hb0⟩ := hdr65_cons wire hh
  have hmk : wordN 4 (fun x => (E.toEnv.cd x).toNat) (off + 1) = 0x3fffffff := by
    rw [wordN_shift, wordN_congr 4 _ (fun x => ([0x80, 0x3f, 0xff, 0xff, 0xff] : List Nat).getD x 0) 1 (fun i hi => hb (1 + i) (by omega))]
    decide +kernel
  have s := wExpS65 E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev65_at _ off wire K b rest hw (by rw [hb0]))
    (by rw [byte0_at _ off wire K b rest hw, hb0]; decide)
    (by rw [cdword_mask4_65, hmk])
    (by rw [hv65m _ C.v65Lt, if_neg hv]; decide)
    (by rw [wadd_of_lt off 4 (by omega), wadd_of_lt 1 (off + 4) (by omega), wadd_of_lt 4416 (1 + (off + 4)) (by omega),
      wadd_of_lt (4416 + (1 + (off + 4))) 64 (by omega), wadd_of_lt off wire.length (by omega)]; (repeat' split) <;> first | decide | omega)
  rw [show wadd (wadd 1 (wadd off 4)) 64 = off + 69 by
    rw [wadd_of_lt off 4 (by omega), wadd_of_lt 1 (off + 4) (by omega), wadd_of_lt (1 + (off + 4)) 64 (by omega)]; omega,
    hv65m _ C.v65Lt] at s
  have r := run_end s (run_end (t1_loop E v44 v65 v87 h44 h65 h87 C 0x9ca0 5 320 6 ((wand h65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) off wire.length 37 y4 v65
      0x94e0 0x820 y5 S rds buf (by decide) 6 0x83e0 (off + 69) _ (by decide) (by omega))
    (run_end (wT1Exit E v44 v65 v87 h44 h65 h87 C 0x9ca0 0x9ca0 5 (off + 69 + 736 * 6) 320 6 ((wand h65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) off wire.length
      37 y4 v65 0x94e0 0x820 y5 S _ rds buf (by decide))
    (run_end (a_loop E v44 v65 v87 h44 h65 h87 C 37 5 320 6 ((wand h65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) off wire.length y4 v65 0x94e0 0x820 y5 30 S rds buf
      (by decide +kernel)
      (by
        intro f hf
        rw [show wsub 256 (wand 37 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 224 by decide +kernel]
        rw [cdword_mask4_65, hmk]
        revert f; decide)
      30 0 0x820 (off + 69 + 736 * 6) _ (by decide) (by decide) (by decide) (by omega))
    (wRejEnd E v44 v65 v87 h44 h65 h87 C 37 5 (0x820 + 1056 * 30) 320 6 ((wand h65 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) (0 + 30) off wire.length
      (off + 69 + 736 * 6 + 736 * 30) y4 v65 0x94e0 0x820 y5 S _ rds buf (by decide +kernel)
      (by
        rw [wadd_of_lt off wire.length (by omega)]
        intro h0; unfold wxor at h0; have := xor_eq_zero' _ _ h0; omega)))))
  rw [badKey_mem] at r
  exact r

/-- The model refuses the keys of `rej_len65_at` and `rej_end65_at`. -/
theorem rej_explicit65_model (H : Xof) (wire : Bytes)
    (hh : wire.take 5 = Wire.headerBytes .l65 false 0x3fffffff) (hne : wire.length ≠ 26565) :
    ∀ v, Wire.decode H wire ≠ .ok v := by
  intro v hd
  have := Wire.decode_explicit_length H .l65 wire (by exact hh) v hd
  exact hne (by rw [this]; rfl)

end MLDSA.KS.Wire
