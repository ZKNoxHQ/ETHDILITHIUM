/- SPDX-License-Identifier: MIT
   L6b: the reject paths of `_expand` on the bytecode at the level of ML-DSA-87, from the entry of `_expand`
   (pc 4625) with the wire key at `off` in the calldata (68 for expandKey, 132 for verify). Written by
   tools/wire_reject_gen.py; the level constants are those of Wire/VPaths.lean.

   * `rej_mode87_at`: a key of this level whose mode is above 1, or a zero verifier: `BadWireKey()`.
   * `rej_len87_at`, `rej_end87_at`: a key with the header of an explicit key of this level (mode 0,
     full mask) and another length than 47176 bytes: `BadWireKey()` (t1 ends past the key, or the key does not
     end with its last polynomial). -/
import MLDSA.KS.Wire.RejCommon

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem lev87_at (cd : Nat → UInt8) (off : Nat) (wire : Bytes) (K : KeyAt cd off wire) (b : UInt8) (rest : Bytes)
    (hw : wire = b :: rest) (hb : b.toNat / 64 = 3) :
    wmul (wshr 6 (if 0 < 32 then cdword cd off / 256 ^ (31 - 0) % 256 else 0))
      (if (if wire.length = 0 then 1 else 0) = 0 then 1 else 0) = 3 := by
  have hl : wire.length ≠ 0 := by rw [hw]; simp
  rw [byte0_at cd off wire K b rest hw, if_neg hl, if_pos rfl]
  unfold wshr wmul W
  rw [if_pos (by decide), show b.toNat / 2^6 = 3 from hb]
  all_goals decide

theorem hv87m (v : Nat) (hv : v < 2^160) : (wand v 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = v := by
  rw [wand160 _ hv]; exact Nat.mod_eq_of_lt (by omega)

/-- From the entry of `_expand`: a key of the level of ML-DSA-87 with a mode above 1, or a zero verifier
    `v87`, reverts with `BadWireKey()`. -/
theorem rej_mode87_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire) (b : UInt8) (rest : Bytes) (hw : wire = b :: rest)
    (hb : b.toNat / 64 = 3) (hm : b.toNat % 64 > 1 ∨ v87 = 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have h63 : wand (if 0 < 32 then cdword E.toEnv.cd off / 256 ^ (31 - 0) % 256 else 0) 63 = b.toNat % 64 := by
    rw [byte0_at _ off wire K b rest hw]
    unfold wand
    rw [show (63 : Nat) = 2^6 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]
  have r := wRejMode87 E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev87_at _ off wire K b rest hw hb)
    (by rw [hv87m _ C.v87Lt, h63]; (repeat' split) <;> first | decide | omega)
  rw [badKey_mem] at r
  exact r

theorem hdr87_at (cd : Nat → UInt8) (off : Nat) (wire : Bytes) (K : KeyAt cd off wire)
    (hh : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff) :
    ∀ i, i < 8 → (cd (off + i)).toNat = ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD i 0 := by
  have hbn : ∀ i, i < 8 → ((Wire.headerBytes .l87 false 0xffffffffffffff).getD i 0).toNat = ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD i 0 := by
    decide
  intro i hi
  have hl : i < wire.length := by
    have := congrArg List.length hh
    simp only [List.length_take] at this
    have h2 : (Wire.headerBytes .l87 false 0xffffffffffffff).length = 8 := by decide
    omega
  have e : wire.getD i 0 = (wire.take 8).getD i 0 := by
    simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
  rw [K i hl, e, hh, hbn i hi]

theorem hdr87_cons (wire : Bytes) (hh : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff) :
    ∃ b rest, wire = b :: rest ∧ b.toNat = 192 := by
  cases wire with
  | nil => exact absurd hh (by decide)
  | cons b rest =>
    refine ⟨b, rest, rfl, ?_⟩
    have e : ((b :: rest).take 8).getD 0 0 = b := rfl
    rw [hh] at e
    rw [← e]; decide

/-- From the entry of `_expand`: a key with the header of an explicit ML-DSA-87 key (mode 0, full mask) whose
    t1 ends past its end reverts with `BadWireKey()`. -/
theorem rej_len87_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire)
    (hh : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff) (hn : wire.length < 5960)
    (hoff : off < 2^32) (hv : v87 ≠ 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have hb := hdr87_at _ off wire K hh
  obtain ⟨b, rest, hw, hb0⟩ := hdr87_cons wire hh
  have hmk : wordN 7 (fun x => (E.toEnv.cd x).toNat) (off + 1) = 0xffffffffffffff := by
    rw [wordN_shift, wordN_congr 7 _ (fun x => ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD x 0) 1 (fun i hi => hb (1 + i) (by omega))]
    decide +kernel
  have r := wRejLen87 E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev87_at _ off wire K b rest hw (by rw [hb0]))
    (by rw [byte0_at _ off wire K b rest hw, hb0]; decide)
    (by rw [cdword_mask7_87, hmk])
    (by rw [hv87m _ C.v87Lt, if_neg hv]; decide)
    (by rw [wadd_of_lt off 7 (by omega), wadd_of_lt 1 (off + 7) (by omega), wadd_of_lt 5888 (1 + (off + 7)) (by omega),
      wadd_of_lt (5888 + (1 + (off + 7))) 64 (by omega), wadd_of_lt off wire.length (by omega)]; (repeat' split) <;> first | decide | omega)
  rw [badKey_mem] at r
  exact r

/-- From the entry of `_expand`: a key with the header of an explicit ML-DSA-87 key (mode 0, full mask) that
    holds t1 and whose length is not 47176 reverts with `BadWireKey()` after the loops. -/
theorem rej_end87_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire)
    (hh : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff) (hn : 5960 ≤ wire.length)
    (hne : wire.length ≠ 47176) (hoff : off + wire.length < 2^32) (hv : v87 ≠ 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have hb := hdr87_at _ off wire K hh
  obtain ⟨b, rest, hw, hb0⟩ := hdr87_cons wire hh
  have hmk : wordN 7 (fun x => (E.toEnv.cd x).toNat) (off + 1) = 0xffffffffffffff := by
    rw [wordN_shift, wordN_congr 7 _ (fun x => ([0xc0, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff] : List Nat).getD x 0) 1 (fun i hi => hb (1 + i) (by omega))]
    decide +kernel
  have s := wExpS87 E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev87_at _ off wire K b rest hw (by rw [hb0]))
    (by rw [byte0_at _ off wire K b rest hw, hb0]; decide)
    (by rw [cdword_mask7_87, hmk])
    (by rw [hv87m _ C.v87Lt, if_neg hv]; decide)
    (by rw [wadd_of_lt off 7 (by omega), wadd_of_lt 1 (off + 7) (by omega), wadd_of_lt 5888 (1 + (off + 7)) (by omega),
      wadd_of_lt (5888 + (1 + (off + 7))) 64 (by omega), wadd_of_lt off wire.length (by omega)]; (repeat' split) <;> first | decide | omega)
  rw [show wadd (wadd 1 (wadd off 7)) 64 = off + 72 by
    rw [wadd_of_lt off 7 (by omega), wadd_of_lt 1 (off + 7) (by omega), wadd_of_lt (1 + (off + 7)) 64 (by omega)]; omega,
    hv87m _ C.v87Lt] at s
  have r := run_end s (run_end (t1_loop E v44 v65 v87 h44 h65 h87 C 0x11020 7 320 8 ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) off wire.length 63 y4 v87
      0x10860 0x820 y5 S rds buf (by decide) 8 0xef20 (off + 72) _ (by decide) (by omega))
    (run_end (wT1Exit E v44 v65 v87 h44 h65 h87 C 0x11020 0x11020 7 (off + 72 + 736 * 8) 320 8 ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) off wire.length
      63 y4 v87 0x10860 0x820 y5 S _ rds buf (by decide))
    (run_end (a_loop E v44 v65 v87 h44 h65 h87 C 63 7 320 8 ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) off wire.length y4 v87 0x10860 0x820 y5 56 S rds buf
      (by decide +kernel)
      (by
        intro f hf
        rw [show wsub 256 (wand 63 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 200 by decide +kernel]
        rw [cdword_mask7_87, hmk]
        revert f; decide)
      56 0 0x820 (off + 72 + 736 * 8) _ (by decide) (by decide) (by decide) (by omega))
    (wRejEnd E v44 v65 v87 h44 h65 h87 C 63 7 (0x820 + 1056 * 56) 320 8 ((wand h87 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) (0 + 56) off wire.length
      (off + 72 + 736 * 8 + 736 * 56) y4 v87 0x10860 0x820 y5 S _ rds buf (by decide +kernel)
      (by
        rw [wadd_of_lt off wire.length (by omega)]
        intro h0; unfold wxor at h0; have := xor_eq_zero' _ _ h0; omega)))))
  rw [badKey_mem] at r
  exact r

/-- The model refuses the keys of `rej_len87_at` and `rej_end87_at`. -/
theorem rej_explicit87_model (H : Xof) (wire : Bytes)
    (hh : wire.take 8 = Wire.headerBytes .l87 false 0xffffffffffffff) (hne : wire.length ≠ 47176) :
    ∀ v, Wire.decode H wire ≠ .ok v := by
  intro v hd
  have := Wire.decode_explicit_length H .l87 wire (by exact hh) v hd
  exact hne (by rw [this]; rfl)

end MLDSA.KS.Wire
