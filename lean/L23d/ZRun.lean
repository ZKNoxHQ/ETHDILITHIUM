/- SPDX-License-Identifier: MIT
   L23d: **`ZRun`** (L22a's obligation for `_unpackZRotCalldata`, pc 3508 → pc 2753) from the bytecode: the four
   calls of `unpack` (L23d/Unpack.lean) between the entry block and the three return blocks. -/
import L23d.Link
set_option autoImplicit false

namespace L23d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L21c L21d L22a

theorem packed_congr (M M' : Nat → Nat) (p : Nat) (f g : Nat → Nat) (h : Packed M p f)
    (hM : ∀ x, p ≤ x → x < p + 2080 → M' x = M x) (hfg : ∀ k, k < 256 → f k = g k) : Packed M' p g := by
  refine ⟨?_, fun k hk => ?_⟩
  · rw [wordAt_ext M' M p (fun x h1 h2 => hM x h1 (by omega))]; exact h.1
  · rw [wordAt_ext M' M _ (fun x h1 h2 => hM x (by omega) (by omega)), ← hfg k hk]; exact h.2 k hk

theorem goodN_iff (E : Env3) (so : Nat) :
    goodN .l44 (fields .l44 (sigAt E so)) = true ↔
      ∀ j, j < 4 → ∀ k, k < 256 → good (fieldAt E.toEnv.cd (so + 31 + 576 * j) k) := by
  unfold goodN
  rw [List.all_eq_true]
  constructor
  · intro h j hj k hk
    have := h (256 * j + k) (List.mem_range.2 (by show _ < 4 * 256; omega))
    rw [good_iff _ (fieldAt_lt _ _ _), fieldAt_fields E so j k hj hk]
    exact this
  · intro h i hi
    have hi' : i < 1024 := List.mem_range.1 hi
    have := h (i / 256) (by omega) (i % 256) (by omega)
    rw [good_iff _ (fieldAt_lt _ _ _), fieldAt_fields E so _ _ (by omega) (by omega),
      show 256 * (i / 256) + i % 256 = i by omega] at this
    exact this

theorem flags4 (f0 f1 f2 f3 : Nat) :
    wand (wor f3 (wor f2 (wor f1 f0))) MASK = 0 ↔
      wand f0 MASK = 0 ∧ wand f1 MASK = 0 ∧ wand f2 MASK = 0 ∧ wand f3 MASK = 0 := by
  rw [and_or_zero, and_or_zero, and_or_zero]
  constructor
  · intro ⟨a, b, c, d⟩; exact ⟨d, c, b, a⟩
  · intro ⟨a, b, c, d⟩; exact ⟨d, c, b, a⟩

theorem zq_eq : zq = q + 131072 := rfl

/-- **`ZRun`, proved from the bytecode.** -/
theorem zRun (E : Env3) : ZRun E := by
  intro C so hm Z T mem rds buf hso hsz hZ h96 hZ2
  -- the entry block: Z := 4 words, word 0 := 2^256 − 1, free pointer, row pointer 0, call `unpack` row 0
  have r0 := zEnt E C so hm T mem rds buf
  rw [hZ, wadd_c so 31 (by omega), wadd_c Z 0x880 (by omega)] at r0
  have eM1 : zEnt_mem E so hm mem = mstore (mstore (mstore (mstore mem Z 4) 0
      0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff) 64 (Z + 0x6540)) (Z + 32) (Z + 0x880) := by
    unfold zEnt_mem zEnt_m1; rw [hZ, wadd_c Z 0x6540 (by omega), wadd_c Z 32 (by omega), wadd_c Z 0x880 (by omega)]
  rw [eM1] at r0
  generalize hM1 : mstore (mstore (mstore (mstore mem Z 4) 0
      0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff) 64 (Z + 0x6540)) (Z + 32) (Z + 0x880) = M1
    at r0
  have e0 : wordAt M1 0 = 2 ^ 256 - 1 := by
    rw [← hM1, rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_same]
  have e64 : wordAt M1 64 = Z + 0x6540 := by
    rw [← hM1, rd_ne _ _ _ _ (by omega), rd_same, Nat.mod_eq_of_lt (by omega)]
  have eZ : wordAt M1 Z = 4 := by
    rw [← hM1, rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_same]
  have eZ32 : wordAt M1 (Z + 32) = Z + 2176 := by
    rw [← hM1, rd_same, Nat.mod_eq_of_lt (by omega)]
  have fr1 : ∀ x, 96 ≤ x → x < Z → M1 x = mem x := fun x h1 h2 => by
    rw [← hM1, L21d.mstore_out _ _ _ _ (by omega), L21d.mstore_out _ _ _ _ (by omega), L21d.mstore_out _ _ _ _ (by omega),
      L21d.mstore_out _ _ _ _ (by omega)]
  -- row 0
  obtain ⟨M2, f0, ru0, fu0, fl0, pk0⟩ := unpack_run E C (so + 31) (Z + 2176) 0xe28
    (0xe70 :: so :: 0x40001000040000004000100004000000400010000400000040001000040000 :: 0xac1 :: Z :: hm :: T)
    M1 rds buf (by omega) (by omega) (by omega) e0 (C.jd _ (by decide))
  have r1 := zR1 E C f0 so Z hm T M2 rds buf
  rw [wadd_c so 607 (by omega), wadd_c Z 0x1880 (by omega)] at r1
  have eR1 : zR1_mem E f0 so Z hm M2 = mstore M2 (Z + 64) (Z + 0x1880) := by
    unfold zR1_mem zR1_m1; rw [wadd_c Z 64 (by omega), wadd_c Z 0x1880 (by omega)]
  rw [eR1] at r1
  have e0' : wordAt (mstore M2 (Z + 64) (Z + 0x1880)) 0 = 2 ^ 256 - 1 := by
    rw [rd_ne _ _ _ _ (by omega), wordAt_ext M2 M1 0 (fun x _ h2 => fu0 x (by omega)), e0]
  -- row 1
  obtain ⟨M3, f1, ru1, fu1, fl1, pk1⟩ := unpack_run E C (so + 607) (Z + 0x1880) 0xe40
    (f0 :: 0xe70 :: so :: 0x40001000040000004000100004000000400010000400000040001000040000 :: 0xac1 :: Z :: hm :: T)
    (mstore M2 (Z + 64) (Z + 0x1880)) rds buf (by omega) (by omega) (by omega) e0' (C.jd _ (by decide))
  have r2 := zR2 E C f1 f0 so Z hm T M3 rds buf
  rw [wadd_c so 0x49f (by omega), wadd_c Z 0x2880 (by omega)] at r2
  have eR2 : zR2_mem E f1 f0 so Z hm M3 = mstore M3 (Z + 96) (Z + 0x2880) := by
    unfold zR2_mem zR2_m1; rw [wadd_c Z 96 (by omega), wadd_c Z 0x2880 (by omega)]
  rw [eR2] at r2
  have e0'' : wordAt (mstore M3 (Z + 96) (Z + 0x2880)) 0 = 2 ^ 256 - 1 := by
    rw [rd_ne _ _ _ _ (by omega), wordAt_ext M3 _ 0 (fun x _ h2 => fu1 x (by omega)), e0']
  -- row 2
  obtain ⟨M4, f2, ru2, fu2, fl2, pk2⟩ := unpack_run E C (so + 0x49f) (Z + 0x2880) 0xe59
    (wor f1 f0 :: 0xe70 :: so :: 0x40001000040000004000100004000000400010000400000040001000040000 :: 0xac1 :: Z ::
      hm :: T)
    (mstore M3 (Z + 96) (Z + 0x2880)) rds buf (by omega) (by omega) (by omega) e0'' (C.jd _ (by decide))
  have r3 := zR3 E C f2 (wor f1 f0) so Z hm T M4 rds buf
  rw [wadd_c so 0x6df (by omega), wadd_c Z 0x3880 (by omega)] at r3
  have eR3 : zR3_mem E f2 (wor f1 f0) so Z hm M4 = mstore M4 (Z + 128) (Z + 0x3880) := by
    unfold zR3_mem zR3_m1; rw [wadd_c Z 128 (by omega), wadd_c Z 0x3880 (by omega)]
  rw [eR3] at r3
  have e0''' : wordAt (mstore M4 (Z + 128) (Z + 0x3880)) 0 = 2 ^ 256 - 1 := by
    rw [rd_ne _ _ _ _ (by omega), wordAt_ext M4 _ 0 (fun x _ h2 => fu2 x (by omega)), e0'']
  -- row 3
  obtain ⟨M5, f3, ru3, fu3, fl3, pk3⟩ := unpack_run E C (so + 0x6df) (Z + 0x3880) 0xe70
    (wor f2 (wor f1 f0) :: 0x40001000040000004000100004000000400010000400000040001000040000 :: 0xac1 :: Z :: hm :: T)
    (mstore M4 (Z + 128) (Z + 0x3880)) rds buf (by omega) (by omega) (by omega) e0''' (C.jd _ (by decide))
  have r4 := zR4 E C f3 (wor f2 (wor f1 f0)) Z hm T M5 rds buf
  refine ⟨M5, _, _, run_trans (run_trans (run_trans (run_trans (run_trans (run_trans (run_trans (run_trans r0 ru0)
    r1) ru1) r2) ru2) r3) ru3) r4, ?_⟩
  -- the frames
  have F3 : ∀ x, (x < Z + 0x3880 ∨ Z + 0x3880 + 2080 ≤ x) → (x < Z + 128 ∨ Z + 160 ≤ x) → M5 x = M4 x :=
    fun x h1 h2 => by rw [fu3 x h1]; exact L21d.mstore_out _ _ _ _ h2
  have F2 : ∀ x, (x < Z + 0x2880 ∨ Z + 0x2880 + 2080 ≤ x) → (x < Z + 96 ∨ Z + 128 ≤ x) → M4 x = M3 x :=
    fun x h1 h2 => by rw [fu2 x h1]; exact L21d.mstore_out _ _ _ _ h2
  have F1 : ∀ x, (x < Z + 0x1880 ∨ Z + 0x1880 + 2080 ≤ x) → (x < Z + 64 ∨ Z + 96 ≤ x) → M3 x = M2 x :=
    fun x h1 h2 => by rw [fu1 x h1]; exact L21d.mstore_out _ _ _ _ h2
  have low : ∀ x, x < Z + 64 → M5 x = M1 x := fun x h => by
    rw [F3 x (by omega) (by omega), F2 x (by omega) (by omega), F1 x (by omega) (by omega), fu0 x (by omega)]
  have wlow : ∀ a, a + 32 ≤ Z + 64 → wordAt M5 a = wordAt M1 a := fun a h =>
    wordAt_ext M5 M1 a (fun x _ h2 => low x (by omega))
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [wlow 64 (by omega), e64]
  · intro y h1 h2; rw [low y (by omega), fr1 y h1 h2]
  · -- the answer
    have key : wand (wor f3 (wor f2 (wor f1 f0))) 0x40001000040000004000100004000000400010000400000040001000040000 = 0
        ↔ goodN .l44 (fields .l44 (sigAt E so)) = true := by
      rw [show (0x40001000040000004000100004000000400010000400000040001000040000 : Nat) = MASK from rfl, flags4, fl0,
        fl1, fl2, fl3, goodN_iff E so]
      constructor
      · intro ⟨a0, a1, a2, a3⟩ j hj k hk
        rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 by omega) with rfl | rfl | rfl | rfl
        · exact a0 k hk
        · exact a1 k hk
        · exact a2 k hk
        · exact a3 k hk
      · intro h
        exact ⟨fun n hn => h 0 (by omega) n hn, fun n hn => h 1 (by omega) n hn,
          fun n hn => h 2 (by omega) n hn, fun n hn => h 3 (by omega) n hn⟩
    by_cases hc : wand (wor f3 (wor f2 (wor f1 f0))) 0x40001000040000004000100004000000400010000400000040001000040000 = 0
    · rw [if_pos hc, key.1 hc]; decide
    · rw [if_neg hc]
      have : goodN .l44 (fields .l44 (sigAt E so)) = false := by
        cases h : goodN .l44 (fields .l44 (sigAt E so))
        · rfl
        · exact absurd (key.2 h) hc
      rw [this]; decide
  · intro _
    refine ⟨by rw [wlow Z (by omega), eZ], fun j hj => ⟨?_, ?_⟩⟩
    · rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 by omega) with rfl | rfl | rfl | rfl
      · rw [wlow _ (by omega), eZ32]
      · rw [wordAt_ext M5 (mstore M2 (Z + 64) (Z + 0x1880)) _ (fun x h1 h2 => by
          rw [F3 x (by omega) (by omega), F2 x (by omega) (by omega), fu1 x (by omega)]),
          show Z + 32 + 32 * 1 = Z + 64 by omega, rd_same, Nat.mod_eq_of_lt (by omega)]
      · rw [wordAt_ext M5 (mstore M3 (Z + 96) (Z + 0x2880)) _ (fun x h1 h2 => by
          rw [F3 x (by omega) (by omega), fu2 x (by omega)]),
          show Z + 32 + 32 * 2 = Z + 96 by omega, rd_same, Nat.mod_eq_of_lt (by omega)]
      · rw [wordAt_ext M5 (mstore M4 (Z + 128) (Z + 0x3880)) _ (fun x h1 h2 => by rw [fu3 x (by omega)]),
          show Z + 32 + 32 * 3 = Z + 128 by omega, rd_same, Nat.mod_eq_of_lt (by omega)]
    · have hfg : ∀ (s : Nat), s = so + 31 + 576 * j → ∀ k, k < 256 →
          zq - fieldAt E.toEnv.cd s k = q + 131072 - fieldN 18 (fields .l44 (sigAt E so)) (256 * j + k) :=
        fun s hs k hk => by rw [hs, fieldAt_fields E so j k hj hk, zq_eq]
      rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 by omega) with rfl | rfl | rfl | rfl
      · exact packed_congr M2 M5 _ _ _ pk0 (fun x h1 h2 => by
          rw [F3 x (by omega) (by omega), F2 x (by omega) (by omega), F1 x (by omega) (by omega)])
          (hfg _ (by omega))
      · refine packed_congr M3 M5 _ _ _ (show Packed M3 (Z + 2176 + 4096 * 1) _ from pk1) (fun x h1 h2 => by
          rw [F3 x (by omega) (by omega), F2 x (by omega) (by omega)]) (hfg _ (by omega))
      · refine packed_congr M4 M5 _ _ _ (show Packed M4 (Z + 2176 + 4096 * 2) _ from pk2) (fun x h1 h2 => by
          rw [F3 x (by omega) (by omega)]) (hfg _ (by omega))
      · exact packed_congr M5 M5 _ _ _ (show Packed M5 (Z + 2176 + 4096 * 3) _ from pk3) (fun x _ _ => rfl)
          (hfg _ (by omega))

end L23d
