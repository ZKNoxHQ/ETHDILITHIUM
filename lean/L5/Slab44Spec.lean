/- SPDX-License-Identifier: MIT
   What an ML-DSA-44 key contract returns (slab 1.4.0).

   `slab_word`: the word of quartet m in row r, read back from the final
   memory of the contract, holds the four outputs of `rowVals` in the lane
   order of the DF rows (4n at bit 0, 4n+2 at 64, 4n+1 at 128, 4n+3 at 192),
   when the rows are at least 32·nq + 24 bytes apart (736 ≥ 728, 704 ≥ 696,
   2080 ≥ 2072 in the deployed shapes).
   `slabCode`: the contract compiled from a key as slab/key4487.mjs does
   (`compiler(44)`), for the quartets first .. first + nq - 1.
   `slab_rows`: on Z words scaled as by the terminal, every output word is
   Noble's two lazy inverse layers of A·z - t1·c on its quartet. -/
import L5.Slab44Arith
import MLDSA.KS.Q.SlabSpec

set_option autoImplicit false

namespace MLDSA.KS.S44
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.QTerm (phi gainZ zOff range_split)
open MLDSA.KS.Slab (MODQ DOTQ kron49 rowStores row_read wides)

/-! Reading a row word back. -/

theorem rowStores_addr (b : Nat) (o : Nat × Nat × Nat × Nat) (p : Nat × Nat) (hp : p ∈ rowStores b o) :
    b ≤ p.1 ∧ p.1 ≤ b + 24 := by
  simp only [rowStores, List.mem_cons, List.mem_nil_iff, or_false] at hp
  rcases hp with rfl|rfl|rfl|rfl <;> simp

def rowSt (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat) (r : Nat) :
    List (Nat × Nat) :=
  rowStores (outAt st r m) (rowWide K (A r) (zIn cd m) MODQ DOTQ BIAS FIXED)

theorem quartet_addr (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat)
    (p : Nat × Nat) (hp : p ∈ quartetStores cd st m K A) :
    ∃ r, r < 4 ∧ outAt st r m ≤ p.1 ∧ p.1 ≤ outAt st r m + 24 := by
  simp only [quartetStores, List.mem_flatMap, List.mem_range] at hp
  obtain ⟨r, hr, h⟩ := hp
  exact ⟨r, hr, rowStores_addr _ _ p h⟩

theorem quartet_split (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat)
    (r : Nat) (hr : r < 4) :
    ∃ P Q, quartetStores cd st m K A = P ++ rowSt cd st m K A r ++ Q ∧
      ∀ p ∈ Q, ∃ r', r < r' ∧ r' < 4 ∧ outAt st r' m ≤ p.1 ∧ p.1 ≤ outAt st r' m + 24 := by
  have row (r' : Nat) (p : Nat × Nat) (hp : p ∈ rowSt cd st m K A r') :
      outAt st r' m ≤ p.1 ∧ p.1 ≤ outAt st r' m + 24 := rowStores_addr _ _ p hp
  have e : quartetStores cd st m K A = rowSt cd st m K A 0 ++ (rowSt cd st m K A 1 ++
      (rowSt cd st m K A 2 ++ rowSt cd st m K A 3)) := by
    simp only [quartetStores, rowSt, List.range, List.range.loop, List.flatMap_cons, List.flatMap_nil,
      List.append_nil]
  rw [e]
  generalize rowSt cd st m K A = R at row ⊢
  rcases (show r = 0 ∨ r = 1 ∨ r = 2 ∨ r = 3 by omega) with rfl|rfl|rfl|rfl
  · refine ⟨[], R 1 ++ (R 2 ++ R 3), by simp, fun p hp => ?_⟩
    simp only [List.mem_append] at hp
    rcases hp with h|h|h
    · exact ⟨1, by decide, by decide, row 1 p h⟩
    · exact ⟨2, by decide, by decide, row 2 p h⟩
    · exact ⟨3, by decide, by decide, row 3 p h⟩
  · refine ⟨R 0, R 2 ++ R 3, by simp, fun p hp => ?_⟩
    simp only [List.mem_append] at hp
    rcases hp with h|h
    · exact ⟨2, by decide, by decide, row 2 p h⟩
    · exact ⟨3, by decide, by decide, row 3 p h⟩
  · refine ⟨R 0 ++ R 1, R 3, by simp, fun p hp => ?_⟩
    exact ⟨3, by decide, by decide, row 3 p hp⟩
  · refine ⟨R 0 ++ (R 1 ++ R 2), [], by simp, fun p hp => ?_⟩
    simp at hp

theorem rowWide_wides (K : Nat × Nat × Nat) (A Z : Nat → Nat) :
    wides (rowWide K A Z MODQ DOTQ BIAS FIXED) := by
  unfold rowWide wides wmulmod
  simp only [show MODQ ≠ 0 by decide, if_false]
  refine ⟨?_, ?_, ?_, ?_⟩ <;> exact Nat.lt_of_lt_of_le (Nat.mod_lt _ (by decide)) (by decide)

/-- Rows st bytes apart: a store of row r' < r of a later quartet ends below row r. -/
theorem below (st r r' m m' nq : Nat) (hst : 32*nq + 24 ≤ st) (hr : r' < r) (hm' : m' < nq) (p : Nat)
    (hp : p ≤ outAt st r' m' + 24) : p + 32 ≤ outAt st r m := by
  have : st * r' + st ≤ st * r := by
    rw [← Nat.mul_succ]; exact Nat.mul_le_mul_left _ hr
  unfold outAt at *; omega

theorem above (st r r' m m' : Nat) (hst : 32 ≤ st) (hr : r ≤ r') (hm : m ≤ m') (hne : r < r' ∨ m < m') (p : Nat)
    (hp : outAt st r' m' ≤ p) : outAt st r m + 32 ≤ p := by
  have : st * r ≤ st * r' := Nat.mul_le_mul_left _ hr
  rcases hne with h | h
  · have : st * r + st ≤ st * r' := by rw [← Nat.mul_succ]; exact Nat.mul_le_mul_left _ h
    unfold outAt at *; omega
  · unfold outAt at *; omega

/-- The word of quartet m in row r. -/
theorem slab_word (cd : Nat → UInt8) (nq st : Nat) (hst : 32*nq + 24 ≤ st)
    (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) (r m : Nat) (hr : r < 4) (hm : m < nq) :
    wordN 32 (slabMem cd nq st KK AA) (outAt st r m) =
      let o := rowVals (KK m) (AA m r) (zIn cd m)
      Inv.pk o.1 o.2.2.1 o.2.1 o.2.2.2 := by
  obtain ⟨X, hX, hgt⟩ := range_split m nq hm
  obtain ⟨P, Q, hq, hQ⟩ := quartet_split cd st m (KK m) (AA m) r hr
  unfold slabMem
  rw [hX]
  have e : allStores cd st (List.range m ++ m :: X) KK AA =
      (allStores cd st (List.range m) KK AA ++ P) ++
        rowStores (outAt st r m) (rowWide (KK m) (AA m r) (zIn cd m) MODQ DOTQ BIAS FIXED) ++
        (Q ++ allStores cd st X KK AA) := by
    have hq' : quartetStores cd st m (KK m) (AA m) =
        P ++ rowStores (outAt st r m) (rowWide (KK m) (AA m r) (zIn cd m) MODQ DOTQ BIAS FIXED) ++ Q := hq
    simp only [allStores, List.flatMap_append, List.flatMap_cons]
    rw [hq']; simp only [List.append_assoc]
  rw [e]
  apply row_read _ _ _ _ _ (rowWide_wides _ _ _)
  intro p hp
  rcases List.mem_append.mp hp with h | h
  · obtain ⟨r', h1, h2, h3, h4⟩ := hQ p h
    right; exact above st r r' m m (by omega) (by omega) (Nat.le_refl _) (Or.inl h1) _ h3
  · simp only [allStores, List.mem_flatMap] at h
    obtain ⟨m', hm', h⟩ := h
    obtain ⟨r', hr', h3, h4⟩ := quartet_addr cd _ _ _ _ p h
    have hmm := hgt m' hm'
    have hm'n : m' < nq := by
      have : m' ∈ List.range nq := by rw [hX]; simp [hm']
      exact List.mem_range.mp this
    by_cases hrr : r ≤ r'
    · right; exact above st r r' m m' (by omega) hrr (by omega) (Or.inr hmm) _ h3
    · left; exact below st r r' m m' nq hst (by omega) hm'n _ h4

/-! Keys. A contract holds the quartets first .. first + nq - 1. -/

/-- Multipliers of quartet m of the contract. -/
def keyK (first : Nat) (m : Nat) : Nat × Nat × Nat := kq (first + m)
/-- Key word of quartet m, row r, coefficient i: entries A[r][col] and t1[r] of the key. -/
def keyAA (key : Key) (first : Nat) (m r i : Nat) : Nat :=
  slabA (first + m) (keyA key r (first + m)) (keyT key r (first + m)) i

/-- Runtime of a key contract, before its directory. -/
def slabCode (key : Key) (first nq st : Nat) : List UInt8 := slabImage nq st (keyK first) (keyAA key first)

def kOK : Bool := (List.range 65).all fun n =>
  decide ((kq n).1 < 256^27) && decide ((kq n).2.1 < 256^27) && decide ((kq n).2.2 < 256^27)

theorem kOK_true : kOK = true := by decide

theorem kq_fits (n : Nat) : (kq n).1 < 256^27 ∧ (kq n).2.1 < 256^27 ∧ (kq n).2.2 < 256^27 := by
  by_cases hn : n < 65
  · have := List.all_eq_true.mp kOK_true n (List.mem_range.mpr hn)
    simp only [Bool.and_eq_true, decide_eq_true_eq] at this
    exact ⟨this.1.1, this.1.2, this.2⟩
  · have e : kq n = (0, 0, 0) := by
      unfold kq; rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by
        have : kTab.length = 64 := by decide
        omega)]; rfl
    rw [e]; decide

theorem keyFits (key : Key) (first : Nat) : Fits (keyK first) (keyAA key first) := by
  refine ⟨fun m => (kq_fits _).1, fun m => (kq_fits _).2.1, fun m => (kq_fits _).2.2, ?_⟩
  intro m r i
  unfold keyAA slabA
  have := Slab.kronA_lt' (aQ (first + m) (keyA key r (first + m)) (keyT key r (first + m)) i)
    (fun j _ => aQ_lt _ _ _ _ j)
  have p : (256 : Nat)^29 = 2^232 := by decide
  rw [p]
  split <;> omega

/-- A deployed key contract returns `slabOut`, whatever follows its code. -/
theorem slabCode_exec (key : Key) (first nq st : Nat) (hnq : nq ≤ 64) (hst : st * 3 + 32 * nq + 56 < 65536)
    (cd : Nat → UInt8) (rest : List UInt8) :
    exec (slabCode key first nq st ++ rest) cd = .returned (slabOut cd nq st (keyK first) (keyAA key first)) :=
  slab_exec nq st hnq hst _ _ (keyFits key first) cd rest

theorem rowVals_congr (K : Nat × Nat × Nat) (A Z Z' : Nat → Nat) (hz : ∀ i, i < 4 → Z i = Z' i) :
    rowVals K A Z = rowVals K A Z' := by
  unfold rowVals rowWide
  rw [hz 0 (by decide), hz 1 (by decide), hz 2 (by decide), hz 3 (by decide)]

/-- Noble's two lazy inverse layers of quartet n of row r of the key on the
    columns x (x k j: column j of coefficient k, j = 4 the challenge), as the
    four lanes of a DF row word. -/
def quartetWord (key : Key) (r n : Nat) (x : Nat → Nat → Nat) : Nat :=
  let v : Nat → Int := fun i =>
    (dot4 (keyA key r n i) (x (4*n + i)) : Nat) - (keyT key r n i : Int) * x (4*n + i) 4
  Inv.pk (res (y0 v)) (res (y2 n v)) (res (y1 n v)) (res (y3 n v))

/-- What a key contract of 44 returns: on input words that hold the Z words
    of its quartets as the terminal leaves them (columns x, scaled by
    2^j·phi), its code returns `slabOut`, and the output word of quartet m in
    row r holds Noble's two lazy inverse layers of row r of the key on the
    global quartet first + m. -/
theorem slab_rows (key : Key) (first nq st : Nat) (hnq : nq ≤ 64) (hfirst : first + nq ≤ 64)
    (hst : 32*nq + 24 ≤ st) (hst' : st * 3 + 32 * nq + 56 < 65536) (cd : Nat → UInt8) (rest : List UInt8)
    (x : Nat → Nat → Nat)
    (hz : ∀ m, m < nq → ∀ i, i < 4 →
      cdword cd (136*m + zOff i) = kron49 (zS (first + m) (fun k => x (4*(first + m) + k)) i)) :
    exec (slabCode key first nq st ++ rest) cd = .returned (slabOut cd nq st (keyK first) (keyAA key first)) ∧
    ∀ r m, r < 4 → m < nq →
      wordN 32 (slabMem cd nq st (keyK first) (keyAA key first)) (outAt st r m) =
        quartetWord key r (first + m) x := by
  refine ⟨slabCode_exec key first nq st hnq hst' cd rest, fun r m hr hm => ?_⟩
  rw [slab_word cd nq st hst _ _ r m hr hm]
  have hz' : ∀ i, i < 4 → zIn cd m i = kron49 (zS (first + m) (fun k => x (4*(first + m) + k)) i) := by
    intro i hi
    rw [← hz m hm i hi]
    rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl|rfl|rfl|rfl <;>
      simp only [zIn, Slab.zw4, zOff, List.getD_cons_zero, List.getD_cons_succ, Nat.add_zero]
  dsimp only
  rw [rowVals_congr _ _ _ _ hz']
  unfold keyK keyAA
  rw [slab_eq (first + m) (by omega) (keyA key r (first + m)) (keyT key r (first + m))
    (fun k => x (4*(first + m) + k)) _ (fun i _ => rfl)]
  rfl

end MLDSA.KS.S44
