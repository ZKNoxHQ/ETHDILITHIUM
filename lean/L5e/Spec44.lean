/- SPDX-License-Identifier: MIT
   What the 44 response decoder leaves for the NTT body.

   store_in44: the word stored at 32(n + 1) is the input word of the body
   (`inWordOf`) whose lane l is k·q + 2^17 minus field 4n + l of the packed
   response, with k = 8, 2049 or 1 by row of eight words (DELTA on words 32
   and 33). vOf44_bounds, vOf44_cong: these lanes lie in the intervals
   assumed by `fwd_body_ret` (the NTT body is the one of DFQ65X2) and are
   congruent modulo q to the coefficients 2^17 - field (`zcoef44`).
   flag44_zero: the masked flags are zero exactly when every field lies in
   [79, 2^18 - 79], which is the bound of ML-DSA-44 on the response
   (`ZRange44`). -/
import L5e.Window44
import MLDSA.KS.Fwd.Kernel
import MLDSA.KS.Dec.Spec

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Inv (pk ipk pk_ipk wsub_pk)
open MLDSA.KS.Fwd (inWordOf loRow hiRow DELTA)

/-- The four fields of word n, one per lane. -/
def flds44 (cd : Nat → UInt8) (n : Nat) : Nat :=
  pk (zfld44 cd (4 * n)) (zfld44 cd (4 * n + 1)) (zfld44 cd (4 * n + 2)) (zfld44 cd (4 * n + 3))

theorem sval44_eq (cd : Nat → UInt8) (hz : ∀ i, 582 ≤ i → cd i = 0) (n : Nat) (hn : n < 64) :
    sval44 cd n = wsub (Kw44 n) (flds44 cd n) := by
  unfold sval44
  by_cases h63 : n = 63
  · subst h63
    rw [if_pos rfl, last44_word cd hz]
    rfl
  · rw [if_neg h63]
    obtain ⟨_, h2, h3, h4⟩ := block44_words cd (n / 3)
    by_cases h0 : n % 3 = 0
    · rw [if_pos h0]
      show wsub (Kw44 n) (wand E13 (wshr 26 (Yw44 cd (n / 3)))) = _
      rw [h2]
      unfold flds44
      rw [show 12 * (n / 3) + 0 = 4 * n by omega, show 12 * (n / 3) + 1 = 4 * n + 1 by omega,
        show 12 * (n / 3) + 2 = 4 * n + 2 by omega, show 12 * (n / 3) + 3 = 4 * n + 3 by omega]
    · rw [if_neg h0]
      by_cases h1 : n % 3 = 1
      · rw [if_pos h1]
        show wsub (Kw44 n) (wand E13 (Yw44 cd (n / 3))) = _
        rw [h3]
        unfold flds44
        rw [show 12 * (n / 3) + 4 = 4 * n by omega, show 12 * (n / 3) + 5 = 4 * n + 1 by omega,
          show 12 * (n / 3) + 6 = 4 * n + 2 by omega, show 12 * (n / 3) + 7 = 4 * n + 3 by omega]
      · rw [if_neg h1]
        show wsub (Kw44 n) (wand E13 (wshr 44 (Yw44 cd (n / 3)))) = _
        rw [h4]
        unfold flds44
        rw [show 12 * (n / 3) + 8 = 4 * n by omega, show 12 * (n / 3) + 9 = 4 * n + 1 by omega,
          show 12 * (n / 3) + 10 = 4 * n + 2 by omega, show 12 * (n / 3) + 11 = 4 * n + 3 by omega]

/-- The lane constant of word n: k·q + 2^17. -/
def kq44 (n : Nat) : Nat :=
  if n < 8 then 8 * 8380417 + 131072 else if n < 24 then 2049 * 8380417 + 131072 else 8380417 + 131072

/-- Lane l of word n as left by the decoder. -/
def vOf44 (cd : Nat → UInt8) (n l : Nat) : Int := (kq44 n : Int) - (zfld44 cd (4 * n + l) : Int)

theorem kq44_ge (n : Nat) : 262144 ≤ kq44 n ∧ kq44 n < 2^64 := by
  unfold kq44; split
  · omega
  · split <;> omega

theorem Kw44_pk (n : Nat) (h : ¬ (n = 32 ∨ n = 33)) : Kw44 n = pk (kq44 n) (kq44 n) (kq44 n) (kq44 n) := by
  unfold Kw44 kq44
  by_cases h8 : n < 8
  · rw [if_pos h8, if_pos h8]; decide
  · rw [if_neg h8, if_neg h8]
    by_cases h24 : n < 24
    · rw [if_pos h24, if_pos h24]; decide
    · rw [if_neg h24, if_neg h24, if_neg h]; decide

theorem kd44_sub (P : Nat) : wsub KD44 P = wadd (wsub KB44 P) DELTA := by
  unfold wsub wadd W KD44 KB44 DELTA
  omega

theorem sub_lanes (k f0 f1 f2 f3 : Nat) (hk : 262144 ≤ k ∧ k < 2^64) (h0 : f0 < 2^18) (h1 : f1 < 2^18)
    (h2 : f2 < 2^18) (h3 : f3 < 2^18) :
    wsub (pk k k k k) (pk f0 f1 f2 f3) =
      ipk ((k : Int) - (f0 : Int)) ((k : Int) - (f1 : Int)) ((k : Int) - (f2 : Int)) ((k : Int) - (f3 : Int)) := by
  rw [wsub_pk _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega),
    pk_ipk _ _ _ _ (by omega) (by omega) (by omega) (by omega),
    Int.ofNat_sub (show f0 ≤ k by omega), Int.ofNat_sub (show f1 ≤ k by omega),
    Int.ofNat_sub (show f2 ≤ k by omega), Int.ofNat_sub (show f3 ≤ k by omega)]

/-- The stored words are the input words of the NTT body. -/
theorem store_in44 (cd : Nat → UInt8) (hz : ∀ i, 582 ≤ i → cd i = 0) (n : Nat) (hn : n < 64) :
    sval44 cd n = inWordOf (vOf44 cd) n := by
  rw [sval44_eq cd hz n hn]
  have f0 := zfld44_lt cd (4 * n)
  have f1 := zfld44_lt cd (4 * n + 1)
  have f2 := zfld44_lt cd (4 * n + 2)
  have f3 := zfld44_lt cd (4 * n + 3)
  unfold inWordOf flds44 vOf44
  by_cases h : n = 32 ∨ n = 33
  · rw [if_pos h]
    have hK : Kw44 n = KD44 := by
      unfold Kw44
      rw [if_neg (by omega), if_neg (by omega), if_pos h]
    have hk : kq44 n = 8380417 + 131072 := by
      unfold kq44; rw [if_neg (by omega), if_neg (by omega)]
    have hB : KB44 = pk (kq44 n) (kq44 n) (kq44 n) (kq44 n) := by rw [hk]; decide
    rw [hK, kd44_sub, hB, sub_lanes _ _ _ _ _ (kq44_ge n) f0 f1 f2 f3]
    rfl
  · rw [if_neg h, Kw44_pk n h, sub_lanes _ _ _ _ _ (kq44_ge n) f0 f1 f2 f3]
    rfl

theorem vOf44_bounds (cd : Nat → UInt8) (n : Nat) (hn : n < 64) (l : Nat) :
    loRow.getD (n / 8) 0 ≤ vOf44 cd n l ∧ vOf44 cd n l ≤ hiRow.getD (n / 8) 0 := by
  have hf := zfld44_lt cd (4 * n + l)
  unfold vOf44 kq44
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

/-- Coefficient k of the response modulo q: 2^17 minus its field. -/
def zcoef44 (cd : Nat → UInt8) (k : Nat) : Nat := (8380417 + 131072 - zfld44 cd k) % 8380417

theorem vOf44_cong (cd : Nat → UInt8) (n l : Nat) :
    vOf44 cd n l % 8380417 = (zcoef44 cd (4 * n + l) : Int) % 8380417 := by
  have hf := zfld44_lt cd (4 * n + l)
  unfold vOf44 zcoef44 kq44
  rw [Int.natCast_emod, Int.ofNat_sub (show zfld44 cd (4 * n + l) ≤ 8380417 + 131072 by omega)]
  split
  · omega
  · split <;> omega

/-! The range check. -/

def ZRange44 (cd : Nat → UInt8) : Prop := ∀ k, k < 256 → InR (zfld44 cd k)

theorem pk_lt (a b c d : Nat) (ha : a < 2^64) (hb : b < 2^64) (hc : c < 2^64) (hd : d < 2^64) :
    pk a b c d < 2^256 := by
  unfold pk; simp only [Nat.reducePow] at *; omega

theorem wadd_pk (a0 a1 a2 a3 b0 b1 b2 b3 : Nat) (h0 : a0 + b0 < 2^64) (h1 : a1 + b1 < 2^64)
    (h2 : a2 + b2 < 2^64) (h3 : a3 + b3 < 2^64) :
    wadd (pk a0 a1 a2 a3) (pk b0 b1 b2 b3) = pk (a0 + b0) (a1 + b1) (a2 + b2) (a3 + b3) := by
  unfold wadd W
  have := pk_lt _ _ _ _ h0 h1 h2 h3
  rw [Nat.mod_eq_of_lt (by unfold pk at *; omega)]
  unfold pk; omega

/-- The flags of a word of four lanes: S = A + y lane by lane, then (B - S) XOR S under the mask. -/
theorem lanes_flags (A B M : Nat) (y S : Nat → Nat) (G : Nat → Prop)
    (hS : wadd A (pk (y 0) (y 1) (y 2) (y 3)) = pk (S 0) (S 1) (S 2) (S 3))
    (hSl : ∀ i, i < 4 → S i < 2^64) (hB : B < 2^64) (hM : M < 2^64)
    (hl : ∀ i, i < 4 → (G i → S i ≤ B ∧ ((B - S i) ^^^ S i) &&& M = 0) ∧
      (¬ G i → (((B + 2^64 - S i) % 2^64) ^^^ S i) &&& M ≠ 0)) :
    wand (pk M M M M) (wxor (wsub (pk B B B B) (wadd A (pk (y 0) (y 1) (y 2) (y 3))))
      (wadd A (pk (y 0) (y 1) (y 2) (y 3)))) = 0 ↔ ∀ i, i < 4 → G i := by
  have c := chainN 4 S (fun _ => B) (fun _ => M) G (fun i hi => ⟨hSl i hi, hB, hM⟩) hl
  rw [catF4, catF4, catF4] at c
  rw [hS]
  have hlt := pk_lt _ _ _ _ (hSl 0 (by decide)) (hSl 1 (by decide)) (hSl 2 (by decide)) (hSl 3 (by decide))
  have e : wsub (pk B B B B) (pk (S 0) (S 1) (S 2) (S 3)) =
      (pk B B B B + 2^(64 * 4) - pk (S 0) (S 1) (S 2) (S 3)) % 2^(64 * 4) := by
    unfold wsub W
    rw [Nat.mod_eq_of_lt hlt]
    congr 1
    have : pk (S 0) (S 1) (S 2) (S 3) ≤ 2^256 := Nat.le_of_lt hlt
    simp only [Nat.reduceMul]
    omega
  rw [e]
  have e2 : ∀ x y : Nat, wand x y = y &&& x := fun x y => Nat.and_comm x y
  have e3 : ∀ x y : Nat, wxor x y = x ^^^ y := fun _ _ => rfl
  rw [e2, e3]
  exact c

theorem E1_pk : E1 = pk la la la la := by decide
theorem E2_pk : E2 = pk lb lb lb lb := by decide
theorem MASK44_pk : MASK44 = pk lm3 lm3 lm3 lm3 := by decide
theorem AL44_pk : AL44 = pk lal lal lal lal := by decide
theorem BL44_pk : BL44 = pk lbl lbl lbl lbl := by decide

theorem blk44_flags (cd : Nat → UInt8) (b : Nat) :
    wand MASK44 (chk44 E1 E2 (Yw44 cd b)) = 0 ↔ ∀ k, k < 12 → InR (zfld44 cd (12 * b + k)) := by
  have hy := (block44_words cd b).1
  let F := fun k => zfld44 cd (12 * b + k)
  have hF : ∀ k, F k < 2^18 := fun k => zfld44_lt cd _
  let y := fun i => lane3 (F (4 + i)) (F i) (F (8 + i))
  let S := fun i => la + y i
  have hyy : Yw44 cd b = pk (y 0) (y 1) (y 2) (y 3) := hy
  have hSl : ∀ i, S i < 2^64 := fun i => lane_lt _ _ _ (hF _) (hF _) (hF _)
  have hS : wadd E1 (pk (y 0) (y 1) (y 2) (y 3)) = pk (S 0) (S 1) (S 2) (S 3) := by
    rw [E1_pk]; exact wadd_pk _ _ _ _ _ _ _ _ (hSl 0) (hSl 1) (hSl 2) (hSl 3)
  unfold chk44
  rw [hyy, MASK44_pk, E2_pk,
    lanes_flags E1 lb lm3 y S (fun i => InR (F (4 + i)) ∧ InR (F i) ∧ InR (F (8 + i))) hS
      (fun i _ => hSl i) (by decide) (by decide)
      (fun i _ => ⟨fun g => lane_in _ _ _ g, fun g => lane_out _ _ _ (hF _) (hF _) (hF _) g⟩)]
  constructor
  · intro h k hk
    rcases (show k < 4 ∨ (4 ≤ k ∧ k < 8) ∨ 8 ≤ k by omega) with h4 | h4 | h4
    · exact (h k h4).2.1
    · have := (h (k - 4) (by omega)).1
      rwa [show 4 + (k - 4) = k by omega] at this
    · have := (h (k - 8) (by omega)).2.2
      rwa [show 8 + (k - 8) = k by omega] at this
  · intro h i hi
    exact ⟨h _ (by omega), h _ (by omega), h _ (by omega)⟩

theorem last44_flags (cd : Nat → UInt8) (hz : ∀ i, 582 ≤ i → cd i = 0) :
    wand MASK44 (chkL44 (yL44 cd)) = 0 ↔ ∀ k, k < 4 → InR (zfld44 cd (252 + k)) := by
  let F := fun k => zfld44 cd (252 + k)
  have hF : ∀ k, F k < 2^18 := fun k => zfld44_lt cd _
  let S := fun i => lal + F i
  have hSl : ∀ i, S i < 2^64 := fun i => laneL_lt _ (hF _)
  have hyy : yL44 cd = pk (F 0) (F 1) (F 2) (F 3) := last44_word cd hz
  have hS : wadd AL44 (pk (F 0) (F 1) (F 2) (F 3)) = pk (S 0) (S 1) (S 2) (S 3) := by
    rw [AL44_pk]; exact wadd_pk _ _ _ _ _ _ _ _ (hSl 0) (hSl 1) (hSl 2) (hSl 3)
  unfold chkL44
  rw [hyy, MASK44_pk, BL44_pk,
    lanes_flags AL44 lbl lm3 F S (fun i => InR (F i)) hS (fun i _ => hSl i) (by decide) (by decide)
      (fun i _ => ⟨fun g => laneL_in _ g, fun g => laneL_out _ (hF _) g⟩)]

theorem accF44_zero (cd : Nat → UInt8) (b : Nat) :
    wand MASK44 (accF44 cd b) = 0 ↔ ∀ j, j ≤ b → ∀ k, k < 12 → InR (zfld44 cd (12 * j + k)) := by
  induction b with
  | zero =>
    show wand MASK44 (chk44 E1 E2 (Yw44 cd 0)) = 0 ↔ _
    rw [blk44_flags]
    constructor
    · intro h j hj
      rw [show j = 0 by omega]; exact h
    · intro h; exact h 0 (Nat.le_refl _)
  | succ b ih =>
    show wand MASK44 (wor (chk44 E1 E2 (Yw44 cd (b + 1))) (accF44 cd b)) = 0 ↔ _
    rw [Dec.wand_wor, blk44_flags, ih]
    constructor
    · rintro ⟨h1, h2⟩ j hj
      by_cases e : j = b + 1
      · rw [e]; exact h1
      · exact h2 j (by omega)
    · intro h
      exact ⟨h (b + 1) (Nat.le_refl _), fun j hj => h j (by omega)⟩

/-- The decoder rejects exactly the responses with a field outside [79, 2^18 - 79]. -/
theorem flag44_zero (cd : Nat → UInt8) (hz : ∀ i, 582 ≤ i → cd i = 0) :
    wand MASK44 (accE44 cd) = 0 ↔ ZRange44 cd := by
  unfold accE44
  rw [Dec.wand_wor, last44_flags cd hz, accF44_zero]
  constructor
  · rintro ⟨hl, hb⟩ k hk
    by_cases h252 : k < 252
    · have := hb (k / 12) (by omega) (k % 12) (Nat.mod_lt _ (by decide))
      rwa [show 12 * (k / 12) + k % 12 = k by omega] at this
    · have := hl (k - 252) (by omega)
      rwa [show 252 + (k - 252) = k by omega] at this
  · intro h
    exact ⟨fun k hk => h _ (by omega), fun j hj k hk => h _ (by omega)⟩

end MLDSA.KS.L5e
