/- SPDX-License-Identifier: MIT
   What the response decoder leaves for the NTT body.

   store_in: the word stored at 32(n + 1) is the input word of the body
   (`inWordOf`) whose lane l is k·q + 2^19 minus field 4n + l of the packed
   response, with k = 8, 2049 or 1 by row of eight words. vOf_bounds,
   vOf_cong: these lanes lie in the intervals assumed by fwd_body_ret and
   are congruent modulo q to the coefficients 2^19 - field (`zcoef`).
   flag_zero: the masked flags are zero exactly when every field lies in
   [197, 2^20 - 197], which is the bound of ML-DSA-65 on the response
   (`ZRange`). -/
import MLDSA.KS.Dec.Route
import MLDSA.KS.Fwd.Kernel

namespace MLDSA.KS.Dec
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Inv (pk ipk pk_ipk wsub_pk)
open MLDSA.KS.Fwd (inWordOf loRow hiRow DELTA)

/-- The four fields of word n, one per lane. -/
def flds (cd : Nat → UInt8) (n : Nat) : Nat :=
  pk (zfld cd (4 * n)) (zfld cd (4 * n + 1)) (zfld cd (4 * n + 2)) (zfld cd (4 * n + 3))

theorem sval_eq (cd : Nat → UInt8) (hz : ∀ i, 644 ≤ i → cd i = 0) (n : Nat) (hn : n < 64) :
    sval cd n = wsub (Kw n) (flds cd n) := by
  unfold sval
  by_cases h63 : n = 63
  · subst h63
    rw [if_pos rfl, last_word cd hz]
    rfl
  · rw [if_neg h63]
    obtain ⟨_, h2, h3, h4⟩ := block_words cd (n / 3)
    by_cases h0 : n % 3 = 0
    · rw [if_pos h0]
      show wsub (Kw n) (wand C14 (wshr 20 (Yw cd (n / 3)))) = _
      rw [h2]
      unfold flds
      rw [show 12 * (n / 3) + 0 = 4 * n by omega, show 12 * (n / 3) + 1 = 4 * n + 1 by omega,
        show 12 * (n / 3) + 2 = 4 * n + 2 by omega, show 12 * (n / 3) + 3 = 4 * n + 3 by omega]
    · rw [if_neg h0]
      by_cases h1 : n % 3 = 1
      · rw [if_pos h1]
        show wsub (Kw n) (wand C14 (Yw cd (n / 3))) = _
        rw [h3]
        unfold flds
        rw [show 12 * (n / 3) + 4 = 4 * n by omega, show 12 * (n / 3) + 5 = 4 * n + 1 by omega,
          show 12 * (n / 3) + 6 = 4 * n + 2 by omega, show 12 * (n / 3) + 7 = 4 * n + 3 by omega]
      · rw [if_neg h1]
        show wsub (Kw n) (wand C14 (wshr 44 (Yw cd (n / 3)))) = _
        rw [h4]
        unfold flds
        rw [show 12 * (n / 3) + 8 = 4 * n by omega, show 12 * (n / 3) + 9 = 4 * n + 1 by omega,
          show 12 * (n / 3) + 10 = 4 * n + 2 by omega, show 12 * (n / 3) + 11 = 4 * n + 3 by omega]

/-- The lane constant of word n: k·q + 2^19. -/
def kq (n : Nat) : Nat :=
  if n < 8 then 8 * 8380417 + 524288 else if n < 24 then 2049 * 8380417 + 524288 else 8380417 + 524288

/-- Lane l of word n as left by the decoder. -/
def vOf (cd : Nat → UInt8) (n l : Nat) : Int := (kq n : Int) - (zfld cd (4 * n + l) : Int)

theorem kq_ge (n : Nat) : 1048576 ≤ kq n ∧ kq n < 2^64 := by
  unfold kq; split
  · omega
  · split <;> omega

theorem Kw_pk (n : Nat) (h : ¬ (n = 32 ∨ n = 33)) : Kw n = pk (kq n) (kq n) (kq n) (kq n) := by
  unfold Kw kq
  by_cases h8 : n < 8
  · rw [if_pos h8, if_pos h8]; decide
  · rw [if_neg h8, if_neg h8]
    by_cases h24 : n < 24
    · rw [if_pos h24, if_pos h24]; decide
    · rw [if_neg h24, if_neg h24, if_neg h]; decide

theorem kd_sub (P : Nat) : wsub KD P = wadd (wsub KB P) DELTA := by
  unfold wsub wadd W KD KB DELTA
  omega

theorem sub_lanes (k f0 f1 f2 f3 : Nat) (hk : 1048576 ≤ k ∧ k < 2^64) (h0 : f0 < 2^20) (h1 : f1 < 2^20)
    (h2 : f2 < 2^20) (h3 : f3 < 2^20) :
    wsub (pk k k k k) (pk f0 f1 f2 f3) =
      ipk ((k : Int) - (f0 : Int)) ((k : Int) - (f1 : Int)) ((k : Int) - (f2 : Int)) ((k : Int) - (f3 : Int)) := by
  rw [wsub_pk _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega),
    pk_ipk _ _ _ _ (by omega) (by omega) (by omega) (by omega),
    Int.ofNat_sub (show f0 ≤ k by omega), Int.ofNat_sub (show f1 ≤ k by omega),
    Int.ofNat_sub (show f2 ≤ k by omega), Int.ofNat_sub (show f3 ≤ k by omega)]

/-- The stored words are the input words of the NTT body. -/
theorem store_in (cd : Nat → UInt8) (hz : ∀ i, 644 ≤ i → cd i = 0) (n : Nat) (hn : n < 64) :
    sval cd n = inWordOf (vOf cd) n := by
  rw [sval_eq cd hz n hn]
  have f0 := zfld_lt cd (4 * n)
  have f1 := zfld_lt cd (4 * n + 1)
  have f2 := zfld_lt cd (4 * n + 2)
  have f3 := zfld_lt cd (4 * n + 3)
  unfold inWordOf flds vOf
  by_cases h : n = 32 ∨ n = 33
  · rw [if_pos h]
    have hK : Kw n = KD := by
      unfold Kw
      rw [if_neg (by omega), if_neg (by omega), if_pos h]
    have hk : kq n = 8380417 + 524288 := by
      unfold kq; rw [if_neg (by omega), if_neg (by omega)]
    have hB : KB = pk (kq n) (kq n) (kq n) (kq n) := by rw [hk]; decide
    rw [hK, kd_sub, hB, sub_lanes _ _ _ _ _ (kq_ge n) f0 f1 f2 f3]
    rfl
  · rw [if_neg h, Kw_pk n h, sub_lanes _ _ _ _ _ (kq_ge n) f0 f1 f2 f3]
    rfl

theorem vOf_bounds (cd : Nat → UInt8) (n : Nat) (hn : n < 64) (l : Nat) :
    loRow.getD (n / 8) 0 ≤ vOf cd n l ∧ vOf cd n l ≤ hiRow.getD (n / 8) 0 := by
  have hf := zfld_lt cd (4 * n + l)
  unfold vOf kq
  rcases (show n / 8 = 0 ∨ n / 8 = 1 ∨ n / 8 = 2 ∨ n / 8 = 3 ∨ n / 8 = 4 ∨ n / 8 = 5 ∨ n / 8 = 6 ∨ n / 8 = 7 by omega)
    with h | h | h | h | h | h | h | h <;> rw [h]
  · rw [if_pos (by omega)]
    show (58662919 : Int) ≤ _ ∧ _ ≤ (67567624 : Int)
    omega
  · rw [if_neg (by omega), if_pos (by omega)]
    show (17163094016 : Int) ≤ _ ∧ _ ≤ (17171998721 : Int)
    omega
  · rw [if_neg (by omega), if_pos (by omega)]
    show (17163094016 : Int) ≤ _ ∧ _ ≤ (17171998721 : Int)
    omega
  all_goals
    rw [if_neg (by omega), if_neg (by omega)]
    show (0 : Int) ≤ _ ∧ _ ≤ (8904705 : Int)
    omega

/-- Coefficient k of the response modulo q: 2^19 minus its field. -/
def zcoef (cd : Nat → UInt8) (k : Nat) : Nat := (8380417 + 524288 - zfld cd k) % 8380417

theorem vOf_cong (cd : Nat → UInt8) (n l : Nat) :
    vOf cd n l % 8380417 = (zcoef cd (4 * n + l) : Int) % 8380417 := by
  have hf := zfld_lt cd (4 * n + l)
  unfold vOf zcoef kq
  rw [Int.natCast_emod, Int.ofNat_sub (show zfld cd (4 * n + l) ≤ 8380417 + 524288 by omega)]
  split
  · omega
  · split <;> omega

/-! The range check. -/

def ZRange (cd : Nat → UInt8) : Prop := ∀ k, k < 256 → 197 ≤ zfld cd k ∧ zfld cd k ≤ 2^20 - 197

def M64 : Nat := 2^19 + 2^39 + 2^63

def winsL (cd : Nat → UInt8) : List Win :=
  [(64, zfld cd 252, M64), (64, zfld cd 253, M64), (64, zfld cd 254, M64), (64, zfld cd 255, M64)]

theorem chk_flags (A B M y : Nat) (L : List Win) (hy : y = cat dF L) (hA : cat dA L + 1 = A)
    (hB : cat dB L = B) (hM : cat dM L = M) (ht : tot L = 256) :
    wand M (wand (wsub B (wadd A y)) (wadd A y)) = flags L := by
  have h1 : wadd A y = Y1 L := by
    unfold wadd W Y1
    rw [ht, hy, ← hA, show cat dA L + 1 + cat dF L = cat dF L + cat dA L + 1 by omega]
  have hlt : Y1 L < 2^256 := by have := Y1_lt L; rw [ht] at this; exact this
  have h2 : wsub B (Y1 L) = Y2 L := by
    unfold wsub W Y2
    rw [ht, hB, Nat.mod_eq_of_lt hlt, show B + (2^256 - Y1 L) = B + 2^256 - Y1 L by omega]
  rw [h1, h2]
  unfold flags wand
  rw [hM, Nat.and_comm, Nat.and_comm (Y2 L)]

/-! The constants of the check depend on the widths and the masks of the windows only. -/

def catS (g : Nat × Nat → Nat) : List (Nat × Nat) → Nat
  | [] => 0
  | s :: r => g s + 2^s.1 * catS g r

def shOf (L : List Win) : List (Nat × Nat) := L.map fun p => (p.1, p.2.2)

theorem cat_shape (g : Win → Nat) (g' : Nat × Nat → Nat) (hg : ∀ p, g p = g' (p.1, p.2.2)) (L : List Win) :
    cat g L = catS g' (shOf L) := by
  induction L with
  | nil => rfl
  | cons p r ih =>
    show g p + 2^p.1 * cat g r = g' (p.1, p.2.2) + 2^p.1 * catS g' (shOf r)
    rw [hg p, ih]

def shStd : List (Nat × Nat) := [(20, 2^19), (24, 2^19), (20, 2^19), (20, 2^19), (24, 2^19), (20, 2^19),
  (20, 2^19), (24, 2^19), (20, 2^19), (20, 2^19), (24, 2^19), (20, 2^19)]

def shL : List (Nat × Nat) := [(64, M64), (64, M64), (64, M64), (64, M64)]

theorem consts_std : catS (fun s => 2^s.1 - 198) shStd + 1 = C2 ∧ catS (fun _ => 2^20 - 394) shStd = C3 ∧
    catS (fun s => s.2) shStd = MASKF := by decide +kernel

theorem consts_last : catS (fun s => 2^s.1 - 198) shL + 1 = AL ∧ catS (fun _ => 2^20 - 394) shL = BL ∧
    catS (fun s => s.2) shL = MASKF := by decide +kernel

theorem blk_flags (cd : Nat → UInt8) (b : Nat) : wand MASKF (chk C2 C3 (Yw cd b)) = flags (winsOf cd b) := by
  have hs : shOf (winsOf cd b) = shStd := rfl
  exact chk_flags C2 C3 MASKF _ _ (block_words cd b).1
    (by rw [cat_shape dA (fun s => 2^s.1 - 198) (fun _ => rfl), hs]; exact consts_std.1)
    (by rw [cat_shape dB (fun _ => 2^20 - 394) (fun _ => rfl), hs]; exact consts_std.2.1)
    (by rw [cat_shape dM (fun s => s.2) (fun _ => rfl), hs]; exact consts_std.2.2) rfl

theorem last_flags (cd : Nat → UInt8) (hz : ∀ i, 644 ≤ i → cd i = 0) :
    wand MASKF (chkL (yL cd)) = flags (winsL cd) := by
  have hs : shOf (winsL cd) = shL := rfl
  refine chk_flags AL BL MASKF _ _ ?_
    (by rw [cat_shape dA (fun s => 2^s.1 - 198) (fun _ => rfl), hs]; exact consts_last.1)
    (by rw [cat_shape dB (fun _ => 2^20 - 394) (fun _ => rfl), hs]; exact consts_last.2.1)
    (by rw [cat_shape dM (fun s => s.2) (fun _ => rfl), hs]; exact consts_last.2.2) rfl
  rw [last_word cd hz]
  simp only [winsL, cat, dF]
  unfold pk; omega

theorem or_zero (a b : Nat) : a ||| b = 0 ↔ a = 0 ∧ b = 0 := by
  constructor
  · intro h
    constructor
    · apply Nat.eq_of_testBit_eq; intro i
      have := congrArg (fun x => x.testBit i) h
      simp only [Nat.testBit_or, Nat.zero_testBit, Bool.or_eq_false_iff] at this
      rw [this.1, Nat.zero_testBit]
    · apply Nat.eq_of_testBit_eq; intro i
      have := congrArg (fun x => x.testBit i) h
      simp only [Nat.testBit_or, Nat.zero_testBit, Bool.or_eq_false_iff] at this
      rw [this.2, Nat.zero_testBit]
  · rintro ⟨rfl, rfl⟩; rfl

theorem wand_wor (M a b : Nat) : wand M (wor a b) = 0 ↔ wand M a = 0 ∧ wand M b = 0 := by
  unfold wand wor
  rw [Nat.and_or_distrib_left, or_zero]

theorem accF_zero (cd : Nat → UInt8) (b : Nat) :
    wand MASKF (accF cd b) = 0 ↔ ∀ j, j ≤ b → flags (winsOf cd j) = 0 := by
  induction b with
  | zero =>
    show wand MASKF (chk C2 C3 (Yw cd 0)) = 0 ↔ _
    rw [blk_flags]
    constructor
    · intro h j hj
      rw [show j = 0 by omega]; exact h
    · intro h; exact h 0 (Nat.le_refl _)
  | succ b ih =>
    show wand MASKF (wor (chk C2 C3 (Yw cd (b + 1))) (accF cd b)) = 0 ↔ _
    rw [wand_wor, blk_flags, ih]
    constructor
    · rintro ⟨h1, h2⟩ j hj
      by_cases e : j = b + 1
      · rw [e]; exact h1
      · exact h2 j (by omega)
    · intro h
      exact ⟨h (b + 1) (Nat.le_refl _), fun j hj => h j (by omega)⟩

theorem winOK_std (w f : Nat) (hw : w = 20 ∨ w = 24) (hf : f < 2^20) : WinOK (w, f, 2^19) := by
  rcases hw with rfl | rfl
  · show 20 ≤ 20 ∧ f < 2^20 ∧ 2^19 < 2^20 ∧ 2^19 % 2^20 = 2^19
    exact ⟨by decide, hf, by decide, by decide⟩
  · show 20 ≤ 24 ∧ f < 2^20 ∧ 2^19 < 2^24 ∧ 2^19 % 2^20 = 2^19
    exact ⟨by decide, hf, by decide, by decide⟩

theorem wins_ok (cd : Nat → UInt8) (b : Nat) : ∀ p ∈ winsOf cd b, WinOK p := by
  intro p hp
  simp only [winsOf, List.mem_cons, List.mem_nil_iff, or_false] at hp
  rcases hp with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    exact winOK_std _ _ (by decide) (zfld_lt _ _)

theorem winsL_ok (cd : Nat → UInt8) : ∀ p ∈ winsL cd, WinOK p := by
  intro p hp
  simp only [winsL, List.mem_cons, List.mem_nil_iff, or_false] at hp
  have m (f : Nat) (hf : f < 2^20) : WinOK (64, f, M64) := by
    show 20 ≤ 64 ∧ f < 2^20 ∧ M64 < 2^64 ∧ M64 % 2^20 = 2^19
    exact ⟨by decide, hf, by decide, by decide⟩
  rcases hp with rfl | rfl | rfl | rfl <;> exact m _ (zfld_lt _ _)

theorem wins_range (cd : Nat → UInt8) (b : Nat) :
    (∀ p ∈ winsOf cd b, InRange p) ↔ ∀ k, k < 12 → 197 ≤ zfld cd (12 * b + k) ∧ zfld cd (12 * b + k) ≤ 2^20 - 197 := by
  constructor
  · intro h k hk
    have m (f : Nat) (w : Nat) (hm : (w, f, 2^19) ∈ winsOf cd b) : 197 ≤ f ∧ f ≤ 2^20 - 197 := h _ hm
    rcases (show k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 ∨ k = 6 ∨ k = 7 ∨ k = 8 ∨ k = 9 ∨ k = 10 ∨ k = 11
      by omega) with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · exact m _ 24 (by simp [winsOf])
    · exact m _ 24 (by simp [winsOf])
    · exact m _ 24 (by simp [winsOf])
    · exact m _ 24 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
  · intro h p hp
    simp only [winsOf, List.mem_cons, List.mem_nil_iff, or_false] at hp
    rcases hp with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
      exact h _ (by decide)

theorem winsL_range (cd : Nat → UInt8) :
    (∀ p ∈ winsL cd, InRange p) ↔ ∀ k, k < 4 → 197 ≤ zfld cd (252 + k) ∧ zfld cd (252 + k) ≤ 2^20 - 197 := by
  constructor
  · intro h k hk
    have m (f : Nat) (hm : (64, f, M64) ∈ winsL cd) : 197 ≤ f ∧ f ≤ 2^20 - 197 := h _ hm
    rcases (show k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 by omega) with rfl | rfl | rfl | rfl
    · exact m _ (by simp [winsL])
    · exact m _ (by simp [winsL])
    · exact m _ (by simp [winsL])
    · exact m _ (by simp [winsL])
  · intro h p hp
    simp only [winsL, List.mem_cons, List.mem_nil_iff, or_false] at hp
    rcases hp with rfl | rfl | rfl | rfl
    · exact h 0 (by decide)
    · exact h 1 (by decide)
    · exact h 2 (by decide)
    · exact h 3 (by decide)

/-- The decoder rejects exactly the responses with a field outside [197, 2^20 - 197]. -/
theorem flag_zero (cd : Nat → UInt8) (hz : ∀ i, 644 ≤ i → cd i = 0) : wand MASKF (accE cd) = 0 ↔ ZRange cd := by
  unfold accE
  rw [wand_wor, last_flags cd hz, accF_zero, window_flags _ (winsL_ok cd), winsL_range]
  constructor
  · rintro ⟨hl, hb⟩ k hk
    by_cases h252 : k < 252
    · have := (wins_range cd (k / 12)).mp ((window_flags _ (wins_ok cd (k / 12))).mp (hb (k / 12) (by omega)))
        (k % 12) (Nat.mod_lt _ (by decide))
      rwa [show 12 * (k / 12) + k % 12 = k by omega] at this
    · have := hl (k - 252) (by omega)
      rwa [show 252 + (k - 252) = k by omega] at this
  · intro h
    refine ⟨fun k hk => h _ (by omega), fun j hj => ?_⟩
    exact (window_flags _ (wins_ok cd j)).mpr ((wins_range cd j).mpr (fun k hk => h _ (by omega)))

end MLDSA.KS.Dec
