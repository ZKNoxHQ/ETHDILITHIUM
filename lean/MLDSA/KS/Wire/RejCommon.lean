/- SPDX-License-Identifier: MIT
   L6b: the reject paths of `_expand` on the bytecode, the part common to the levels.

   * `expand_entry`, `verify_entry`: `expandKey(bytes)` and `verify(bytes,bytes32,bytes)` from pc 0 to the
     entry of `_expand` (pc 4625) for a wire key of any length; the key is at 68 (expandKey) or 132 (verify).
   * `rej_level_at`: from the entry of `_expand`, an empty key or a key whose level bits are 0 reverts with
     `BadWireKey()` (`badKeyOut`, the selector 0xf2208b09). -/
import MLDSA.KS.Wire.Front
import MLDSA.KS.Wire.RejModel

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The return data of a revert with `BadWireKey()`. -/
def badKeyOut : List Nat := [0xf2, 0x20, 0x8b, 0x09]

theorem badKey_mem (M : Nat → Nat) : readMem (mstore M 0 0xf2208b09) 28 4 = badKeyOut := by
  rw [mstore_wm, readMem_sub _ _ _ _ _ (by omega) (by rw [wbytes_length]; omega)]
  decide

/-- The wire key is in the calldata from `off` on. -/
def KeyAt (cd : Nat → UInt8) (off : Nat) (wire : Bytes) : Prop := ∀ i, i < wire.length → cd (off + i) = wire.getD i 0

theorem expandHead_sel (n i : Nat) (hi : i < 4) :
    (expandHead n).getD i 0 = ([0xf7, 0xc0, 0x1d, 0xce] : List Nat).getD i 0 := by
  unfold expandHead
  rw [List.append_assoc, List.getD_eq_getElem?_getD, List.getElem?_append_left (by simp; omega)]
  rfl

theorem expandHead_off (n i : Nat) (hi : i < 32) : (expandHead n).getD (4 + i) 0 = (wbytes 32).getD i 0 := by
  unfold expandHead
  rw [List.append_assoc, List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp),
    List.getElem?_append_left (by simp [wbytes_length]; omega)]
  simp [List.getD_eq_getElem?_getD]

theorem expandHead_len (n i : Nat) (hi : i < 32) : (expandHead n).getD (36 + i) 0 = (wbytes n).getD i 0 := by
  unfold expandHead
  rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp [wbytes_length])]
  simp [List.getD_eq_getElem?_getD, wbytes_length]

theorem cd_sel_expand (cd : Nat → UInt8) (n : Nat) (h : ∀ i, i < 68 → (cd i).toNat = (expandHead n).getD i 0) :
    wshr 224 (cdword cd 0) = 0xf7c01dce := by
  have hl := wordN_lt 28 (fun x => (cd x).toNat) 4 (fun i _ => (cd _).toNat_lt)
  have e4 : wordN 4 (fun x => (cd x).toNat) 0 = 0xf7c01dce := by
    rw [wordN_succ, wordN_succ, wordN_succ, wordN_succ]
    simp only [wordN, List.range_zero, List.foldl_nil, Nat.zero_add]
    rw [h 0 (by decide), h 1 (by decide), h 2 (by decide), h 3 (by decide), expandHead_sel _ 0 (by decide),
      expandHead_sel _ 1 (by decide), expandHead_sel _ 2 (by decide), expandHead_sel _ 3 (by decide)]
    decide
  unfold wshr
  rw [if_pos (by decide), cdword_eq, show (32:Nat) = 4 + 28 from rfl, wordN_add, e4]
  simp only [Nat.zero_add, Nat.reducePow] at *
  omega

/-- `expandKey(bytes)` from pc 0 to the entry of `_expand`, for a wire key of any length below 2^32. -/
theorem expand_entry (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (D : ExpandCall E wire)
    (hn : wire.length < 2^32) :
    Run E ⟨0, S, mem, rds⟩ buf ⟨4625, 68 :: wire.length :: 0xf7c01dce :: wire.length :: 300 :: 0xf7c01dce :: S,
      mstore mem 64 128, rds⟩ buf := by
  have c0 := cd_sel_expand _ _ D.head
  have c4 : cdword E.toEnv.cd 4 = 32 :=
    cdword_of _ _ _ (by decide) (fun i hi => by rw [D.head (4 + i) (by omega), expandHead_off _ i hi])
  have c36 : cdword E.toEnv.cd 36 = wire.length :=
    cdword_of _ _ _ (by omega) (fun i hi => by rw [D.head (36 + i) (by omega), expandHead_len _ i hi])
  have hcs := ceil32_le wire.length
  have csz := D.size
  have hc32 : 32 * ((wire.length + 31) / 32) = ceil32 wire.length := by unfold ceil32; omega
  rw [hc32] at csz
  have w36 : wadd 4 32 = 36 := by decide +kernel
  have s0 := wExp44_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide) (by rw [c0]; decide) (by rw [c0]; decide)
    (by rw [c0]; decide) (by rw [c0]; decide) D.value
    (by rw [csz, wadd_neg (68 + ceil32 wire.length) 4 _ (by decide) (by omega) (by omega),
      wslt_small' (68 + ceil32 wire.length - 4) 32 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w36, show wadd 36 31 = 67 by decide +kernel, csz,
      wslt_small' 67 (68 + ceil32 wire.length) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w36, c36]; (repeat' split) <;> omega)
    (by rw [c4, w36, c36, csz, wadd_of_lt 36 wire.length (by omega),
      wadd_of_lt (36 + wire.length) 32 (by omega)]; (repeat' split) <;> omega)
  rw [c4, w36, c36, c0, show wadd 36 32 = 68 by decide +kernel] at s0
  exact s0

/-- The calldata facts of `verify` for a wire key of any length. -/
theorem vcd_gen (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (hn : wire.length < 2^32) (hs : sig.length < 2^32) :
    wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 ∧ cdword E.toEnv.cd 4 = 96 ∧
      cdword E.toEnv.cd 68 = 128 + ceil32 wire.length ∧
      cdword E.toEnv.cd 100 = wire.length ∧ cdword E.toEnv.cd (132 + ceil32 wire.length) = sig.length ∧
      E.cdsize = 164 + ceil32 wire.length + ceil32 sig.length := by
  have hcs := ceil32_le wire.length
  exact ⟨cd_sel _ D.sel, cdword_of _ _ _ (by decide) D.off, cdword_of _ _ _ (by omega) D.soff,
    cdword_of _ _ _ (by omega) D.len, cdword_of _ _ _ (by omega) D.slen, D.size⟩

/-- `verify(bytes,bytes32,bytes)` from pc 0 to the entry of `_expand`, for a wire key of any length. -/
theorem verify_entry (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall E wire digest sig) (hn : wire.length < 2^32) (hs : sig.length < 2^32) :
    Run E ⟨0, S, mem, rds⟩ buf ⟨4625, 132 :: wire.length :: 0x24ad318 :: sig.length :: 0x43c ::
      0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: 164 :: (164 + ceil32 wire.length) ::
      0 :: 32 :: sig.length :: 0x24ad318 :: S, mstore mem 64 128, rds⟩ buf := by
  obtain ⟨c0, c4, c68, c100, cSL, csz⟩ := vcd_gen E wire digest sig D hn hs
  have hcs := ceil32_le wire.length
  have hcs' := ceil32_le sig.length
  have w100 : wadd 4 96 = 100 := by decide +kernel
  have wSL : wadd 4 (128 + ceil32 wire.length) = 132 + ceil32 wire.length := by
    rw [wadd_of_lt _ _ (by omega)]; omega
  have s0 := wVer44_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide)
    D.value
    (by rw [csz, wadd_neg (164 + ceil32 wire.length + ceil32 sig.length) 4 _ (by decide) (by omega) (by omega),
      wslt_small' (164 + ceil32 wire.length + ceil32 sig.length - 4) 96 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w100, show wadd 100 31 = 131 by decide +kernel, csz,
      wslt_small' 131 (164 + ceil32 wire.length + ceil32 sig.length) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100, csz, wadd_of_lt 100 wire.length (by omega),
      wadd_of_lt (100 + wire.length) 32 (by omega)]; (repeat' split) <;> omega)
    (by rw [c68]; (repeat' split) <;> omega)
    (by rw [c68, wSL, wadd_of_lt _ 31 (by omega), csz,
      wslt_small' (132 + ceil32 wire.length + 31) (164 + ceil32 wire.length + ceil32 sig.length) (by omega) (by omega)]; (repeat' split) <;> omega)
    (by rw [c68, wSL, cSL]; (repeat' split) <;> omega)
    (by rw [c68, wSL, cSL, csz, wadd_of_lt (132 + ceil32 wire.length) sig.length (by omega),
      wadd_of_lt (132 + ceil32 wire.length + sig.length) 32 (by omega)]; (repeat' split) <;> omega)
  rw [c4, w100, c100, c68, wSL, cSL, c0, show wadd 100 32 = 132 by decide +kernel,
    wadd_of_lt (132 + ceil32 wire.length) 32 (by omega), show 132 + ceil32 wire.length + 32 = 164 + ceil32 wire.length by omega] at s0
  exact s0

theorem byte0_at (cd : Nat → UInt8) (off : Nat) (wire : Bytes) (K : KeyAt cd off wire) (b : UInt8) (rest : Bytes)
    (hw : wire = b :: rest) : (if 0 < 32 then cdword cd off / 256 ^ (31 - 0) % 256 else 0) = b.toNat := by
  rw [if_pos (by decide), cdword_byte0]
  have := K 0 (by rw [hw]; simp)
  rw [Nat.add_zero] at this
  rw [this, hw]
  rfl

/-- From the entry of `_expand`: an empty key, or a key whose level bits are 0, reverts with `BadWireKey()`. -/
theorem rej_level_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire)
    (hl : ∀ b, wire.head? = some b → b.toNat / 64 = 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have hlev : wmul (wshr 6 (if 0 < 32 then cdword E.toEnv.cd off / 256 ^ (31 - 0) % 256 else 0))
      (if (if wire.length = 0 then 1 else 0) = 0 then 1 else 0) = 0 := by
    cases hw : wire with
    | nil => simp [wmul]
    | cons b rest =>
      rw [byte0_at _ off wire K b rest hw]
      have := hl b (by rw [hw]; rfl)
      unfold wshr wmul
      rw [if_pos (by decide), show b.toNat / 2^6 = 0 from this]
      simp
  have r := wRejLevel E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (by rw [hlev]; decide) (by rw [hlev]; decide) (by rw [hlev]; decide)
  rw [badKey_mem] at r
  exact r

theorem wordN_shift (k : Nat) (f : Nat → Nat) (a c : Nat) :
    wordN k f (a + c) = wordN k (fun x => f (a + x)) c := by
  unfold wordN; simp only [Nat.add_assoc]

end MLDSA.KS.Wire
