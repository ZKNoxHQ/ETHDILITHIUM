/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/Rel.lean to the helper V20.
   L2c: valuations for inputs longer than one block. Atoms 0 to 1599 are the lanes of the state (as in
   the rounds); from an origin o on, atom o + 8 i + b is bit b of calldata byte `base + i` (`ρL`), for a
   window of w bytes. `relCtx` gives the calldata words in these atoms (bytes from the size on are zero when the
   size is known). `σB` gives the lanes of the state XOR a block (data bytes, then the padding when the
   block is the last) in these atoms; `σsh` moves the window of calldata atoms by `sh` bits. -/
import L23a.H.T.Mid
import L23a.H.S.Out

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

theorem hcodeRaw (E : Env3) (hE : HCode E sJds) : HCode E rawJds :=
  ⟨hE.code, fun d hd => hE.jd d (by simp [rawJds, RAWRET] at hd; rcases hd with rfl | rfl <;> decide)⟩

theorem absorb_lt136 (I : List Nat) (hn : I.length < 136) :
    absorb keccakF I = keccakF (xorBlock (fun _ => 0) (padBlock I)) := by
  unfold absorb
  rw [Nat.div_eq_of_lt hn]
  rfl

theorem squeeze_eq17 (S T : Nat → Nat) (n : Nat) (hn : n ≤ 136) (h : ∀ l, l < 17 → S l = T l) :
    squeeze S n = squeeze T n := by
  unfold squeeze
  apply List.map_congr_left
  intro j hj
  rw [List.mem_range] at hj
  rw [h _ (by omega)]

theorem wordAt_zero (a : Nat) : wordAt (fun _ => 0) a = 0 := by
  unfold wordAt
  generalize List.range 32 = l
  induction l with
  | nil => rfl
  | cons x l ih => simp only [List.foldl_cons, Nat.zero_mul, Nat.add_zero]; exact ih

/-- The lanes A (atoms below o), then the calldata bytes from `base` on (atom o + 8 i + b: bit b of byte base + i). -/
def ρL (o : Nat) (A : Nat → Nat) (cd : Nat → UInt8) (base : Nat) (α : Nat) : Bool :=
  if α < o then ρA A α else (cd (base + (α - o) / 8)).toNat.testBit ((α - o) % 8)

/-- Byte a + k of the calldata at byte k of a word: an atom inside the window. -/
def relAtom (o w base a k : Nat) : Seg :=
  if base ≤ a + k ∧ a + k < base + w then
    (8, some (.lin (2 ^ (o + 64 * ((a + k - base) / 8) + (8 * ((a + k - base) % 8) + 8 * k + 7) % 64)) false))
  else (8, none)

def relRun (o w : Nat) (zero : Option Nat) (base a k : Nat) : Seg :=
  match zero with
  | some m => if m ≤ a + k then (8, c0) else relAtom o w base a k
  | none => relAtom o w base a k

def relW (o w : Nat) (zero : Option Nat) (base a : Nat) : Word := mergeS ((List.range 32).map (relRun o w zero base a))

def relCtx (o w : Nat) (zero : Option Nat) (base : Nat) : SCtx := ⟨fun a => some (relW o w zero base a), zero⟩

theorem relCtx_ok (o w : Nat) (ho : o % 64 = 0) (hw : o + 8 * w ≤ 4096) (A : Nat → Nat) (E : Env3)
    (zero : Option Nat) (base : Nat)
    (hz : ∀ m, zero = some m → E.cdsize = m ∧ ∀ j, m ≤ j → E.toEnv.cd j = 0) :
    CtxOK (ρL o A E.toEnv.cd base) E (relCtx o w zero base) := by
  refine ⟨fun n h => (hz n h).1, fun a w h => ?_⟩
  simp only [relCtx, Option.some.injEq] at h
  subst h
  have hL : ∀ s ∈ (List.range 32).map (relRun o w zero base a), s.1 = 8 := by
    intro s hs
    obtain ⟨k, _, rfl⟩ := List.mem_map.1 hs
    unfold relRun relAtom; split <;> (try split) <;> (try split) <;> rfl
  have hw : wlen ((List.range 32).map (relRun o w zero base a)) = 256 := by rw [wlen_eight _ hL]; simp
  have hs : SegsOK (ρL o A E.toEnv.cd base) (wbit (cdword E.toEnv.cd a)) 0 ((List.range 32).map (relRun o w zero base a)) := by
    rw [segsOK_iff]
    intro p hp
    rw [hw] at hp
    rw [Nat.zero_add, cellAt_eight _ p hL (by simp; omega), List.getD_eq_getElem?_getD, List.getElem?_map,
      List.getElem?_range (by omega)]
    simp only [Option.map_some, Option.getD_some]
    rw [wbit_cdw _ _ _ hp]
    have hatom : cellOK (posV (ρL o A E.toEnv.cd base) p) ((E.toEnv.cd (a + p / 8)).toNat.testBit (7 - p % 8))
        (relAtom o w base a (p / 8)).2 := by
      unfold relAtom
      split
      · next hin =>
        simp only [cellOK]
        rw [atomAt_eval _ _ _ (by unfold NB; omega)]
        have e : atomAt p (o + 64 * ((a + p / 8 - base) / 8) + (8 * ((a + p / 8 - base) % 8) + 8 * (p / 8) + 7) % 64) =
            o + 8 * (a + p / 8 - base) + (7 - p % 8) := by unfold atomAt; omega
        rw [e]
        unfold ρL
        rw [if_neg (by omega), show (o + 8 * (a + p / 8 - base) + (7 - p % 8) - o) / 8 = a + p / 8 - base by omega,
          show (o + 8 * (a + p / 8 - base) + (7 - p % 8) - o) % 8 = 7 - p % 8 by omega,
          show base + (a + p / 8 - base) = a + p / 8 by omega]
      · trivial
    unfold relRun
    cases zero with
    | none => exact hatom
    | some m =>
      simp only
      split
      · next hle =>
        rw [cellOK_c0, (hz m rfl).2 _ hle]
        simp
      · exact hatom
  obtain ⟨m1, m2⟩ := mergeS_ok _ _ _ 0 hs
  exact ⟨Row.cdword_lt _ _, by unfold relW; rw [m2, hw], m1⟩

/-! The bits of the state XOR a block. -/

theorem ρA_xorBlock (S : Nat → Nat) (B : List Nat) (hB : ∀ x, B.getD x 0 < 256) (α : Nat) (hα : α < 1600) :
    ρA (xorBlock S B) α = if α < 1088 then (ρA S α ^^ (B.getD (α / 8) 0).testBit (α % 8)) else ρA S α := by
  unfold ρA xorBlock
  split
  · next h17 =>
    rw [if_pos (by omega), Nat.testBit_xor]
    unfold laneOf
    rw [testBit_byteL (le64 _ _), byteL_le64 _ hB _ _ (by omega), show 8 * (α / 64) + α % 64 / 8 = α / 8 by omega,
      show α % 64 % 8 = α % 8 by omega]
  · next h17 => rw [if_neg (by omega)]

/-- The lanes of S (if `st`, else zero) XOR a block whose first r bytes are calldata atoms at `off`,
    with the padding of an input of r bytes when `pad`. -/
def σB (st : Bool) (off r : Nat) (pad : Bool) (α : Nat) : Option (Nat × Bool) :=
  if α < 1088 then
    some ((if st then 2 ^ α else 0) ^^^ (if α / 8 < r then 2 ^ (off + α) else 0), pad && padB r (α / 8) (α % 8))
  else if α < 1600 then some (if st then 2 ^ α else 0, false)
  else none

theorem padBlock_bit (D : List Nat) (j b : Nat) (hj : j < 136) (hb : b < 8) :
    ((padBlock D).getD j 0).testBit b = ((decide (j < D.length) && (D.getD j 0).testBit b) ^^ padB D.length j b) := by
  unfold padBlock padB
  rw [getD_range_map 136 _ _ hj, Nat.testBit_xor]
  have h80 := bits_1f_80 b hb
  by_cases h1 : j < D.length
  · have e1 : ¬ j = D.length := by omega
    by_cases h2 : j = 135
    · subst h2; simp [h1, e1, h80]
    · simp [h1, e1, h2]
  · by_cases e1 : j = D.length
    · by_cases h2 : j = 135
      · subst h2; simp [h1, e1, h80]
      · have e3 : ¬ D.length = 135 := by omega
        simp [h1, e1, h2, e3]
    · by_cases h2 : j = 135
      · subst h2; simp [h1, e1, h80]
      · simp [h1, e1, h2]

theorem σB_ok (o : Nat) (ho : 1600 ≤ o) (A S : Nat → Nat) (hSA : ∀ l, l < 25 → S l = A l) (cd : Nat → UInt8)
    (base blk off r : Nat) (st pad : Bool) (hb : base ≤ blk) (hoff : off = o + 8 * (blk - base)) (hoff2 : off + 1088 ≤ 4096)
    (D : List Nat) (hD : ∀ v ∈ D, v < 256) (hDr : D.length = r) (hDcd : ∀ j, j < r → D.getD j 0 = (cd (blk + j)).toNat)
    (hpad : pad = false → r = 136) :
    ∀ α p, σB st off r pad α = some p → α < 1600 ∧
      ρA (xorBlock (if st then S else fun _ => 0) (if pad then padBlock D else D)) α = (par (ρL o A cd base) p.1 ^^ p.2) := by
  intro α p h
  have hBb : ∀ x, (if pad then padBlock D else D).getD x 0 < 256 := by
    intro x; split
    · exact getD_byte _ (padBlock_lt D hD) x
    · exact getD_byte _ hD x
  have hα16 : α < 1600 := by
    unfold σB at h
    split at h
    · omega
    · split at h
      · omega
      · cases h
  have hst : ρA (if st then S else fun _ => 0) α = par (ρL o A cd base) (if st then 2 ^ α else 0) := by
    split
    · rw [par_pow _ _ (by unfold NB; omega)]
      unfold ρL
      rw [if_pos (by omega)]
      unfold ρA; rw [hSA _ (by omega)]
    · rw [par_zero]; unfold ρA; simp
  unfold σB at h
  by_cases hα : α < 1088
  · rw [if_pos hα] at h
    cases h
    refine ⟨by omega, ?_⟩
    rw [ρA_xorBlock _ _ hBb α (by omega), if_pos hα, hst, par_xor]
    have hdata : (if α / 8 < r then par (ρL o A cd base) (2 ^ (off + α)) else false) =
        (decide (α / 8 < r) && (cd (blk + α / 8)).toNat.testBit (α % 8)) := by
      split
      · next hr =>
        rw [par_pow _ _ (by unfold NB; omega)]
        unfold ρL
        rw [if_neg (by omega), hoff, show (o + 8 * (blk - base) + α - o) / 8 = blk - base + α / 8 by omega,
          show (o + 8 * (blk - base) + α - o) % 8 = α % 8 by omega, show base + (blk - base + α / 8) = blk + α / 8 by omega]
        simp [hr]
      · next hr => simp [hr]
    have hx : par (ρL o A cd base) (if α / 8 < r then 2 ^ (off + α) else 0) =
        (if α / 8 < r then par (ρL o A cd base) (2 ^ (off + α)) else false) := by
      split
      · rfl
      · exact par_zero _
    rw [hx, hdata]
    cases pad with
    | true =>
      simp only [↓reduceIte, Bool.true_and]
      rw [padBlock_bit D _ _ (by omega) (Nat.mod_lt _ (by decide)), hDr]
      by_cases hr : α / 8 < r
      · rw [hDcd _ hr]; simp [hr]
      · simp [hr]
    | false =>
      have h136 := hpad rfl
      simp only [Bool.false_eq_true, ↓reduceIte, Bool.false_and, Bool.xor_false]
      rw [hDcd _ (by omega)]; simp [show α / 8 < r by omega]
  · rw [if_neg hα, if_pos hα16] at h
    cases h
    refine ⟨hα16, ?_⟩
    rw [ρA_xorBlock _ _ hBb α hα16, if_neg hα, hst, Bool.xor_false]

/-- Calldata atoms of the window from base' read as atoms of the window from base' - sh / 8. -/
def σsh (sh : Nat) (α : Nat) : Option (Nat × Bool) :=
  if 1600 ≤ α ∧ α + sh < 4096 then some (2 ^ (α + sh), false) else none

theorem σsh_ok (A A' : Nat → Nat) (cd : Nat → UInt8) (base sh : Nat) (h8 : sh % 8 = 0) :
    ∀ α p, σsh sh α = some p → ρL 1600 A' cd (base + sh / 8) α = (par (ρL 1600 A cd base) p.1 ^^ p.2) := by
  intro α p h
  unfold σsh at h
  split at h
  · next hα =>
    cases h
    simp only [Bool.xor_false]
    rw [par_pow _ _ (by unfold NB; omega)]
    unfold ρL
    rw [if_neg (by omega), if_neg (by omega), show (α + sh - 1600) / 8 = (α - 1600) / 8 + sh / 8 by omega,
      show (α + sh - 1600) % 8 = (α - 1600) % 8 by omega, show base + ((α - 1600) / 8 + sh / 8) = base + sh / 8 + (α - 1600) / 8 by omega]
  · cases h

end MLDSA.KS.Helper.V
