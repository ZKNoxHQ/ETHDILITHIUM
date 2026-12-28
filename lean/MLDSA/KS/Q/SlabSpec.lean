/- SPDX-License-Identifier: MIT
   What a key slab returns (slab 1.3.0).

   `slab_word`: the word of quartet m of unit u in row r, read back from the
   final memory of the slab, holds the four outputs of `rowVals` in the lane
   order of the DF rows (4n at bit 0, 4n+2 at 64, 4n+1 at 128, 4n+3 at 192).
   Each output is stored as a 32-byte word at the first byte of its lane;
   the 24 bytes behind it are overwritten by the stores that follow.
   `slab_quartet`: for a key compiled as in slab/key.mjs and the inputs
   scaled as by the terminal, those outputs are `quartetOut`, the outputs of
   the DFX row of the same quartet. -/
import MLDSA.KS.Q.SlabArith
import MLDSA.KS.Verify
import MLDSA.KS.Inv.Swar
import MLDSA.KS.Q.Read

namespace MLDSA.KS.Slab
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-! Order of the quartets. -/

def before (units u m : Nat) : List (Nat × Nat) := (order units).takeWhile (· ≠ (u, m))
def after (units u m : Nat) : List (Nat × Nat) := ((order units).dropWhile (· ≠ (u, m))).tail

theorem dropWhile_ne {α : Type} [DecidableEq α] (l : List α) (x : α) (h : x ∈ l) :
    l.dropWhile (· ≠ x) = x :: (l.dropWhile (· ≠ x)).tail := by
  induction l with
  | nil => simp at h
  | cons y l ih =>
    by_cases e : y = x
    · subst e; simp
    · have h' : x ∈ l := by
        rcases List.mem_cons.mp h with h | h
        · exact absurd h.symm e
        · exact h
      simp only [List.dropWhile_cons, ne_eq, e, not_false_eq_true, decide_true]
      exact ih h'

def afterOK (units : Nat) : Bool :=
  (List.range units).all fun u => (List.range 16).all fun m =>
    decide ((u, m) ∈ order units) &&
    (after units u m).all fun p => (p.1 == u && decide (m < p.2) && decide (p.2 < 16)) || (decide (u < p.1) && decide (p.1 < units) && decide (p.2 < 16))

theorem afterOK1 : afterOK 1 = true := by decide
theorem afterOK2 : afterOK 2 = true := by decide

theorem order_split (units : Nat) (hu1 : afterOK units = true) (u m : Nat) (hu : u < units) (hm : m < 16) :
    order units = before units u m ++ (u, m) :: after units u m ∧
      ∀ p ∈ after units u m, (p.1 = u ∧ m < p.2 ∧ p.2 < 16) ∨ (u < p.1 ∧ p.1 < units ∧ p.2 < 16) := by
  have h := List.all_eq_true.mp hu1 u (List.mem_range.mpr hu)
  have h' := List.all_eq_true.mp h m (List.mem_range.mpr hm)
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h'
  obtain ⟨hmem, hall⟩ := h'
  refine ⟨?_, fun p hp => ?_⟩
  · unfold before after
    rw [← dropWhile_ne _ _ hmem, List.takeWhile_append_dropWhile]
  · have := List.all_eq_true.mp hall p hp
    simp only [Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq, and_assoc] at this
    exact this

/-! Addresses of the stores. -/

theorem rowStores_addr (b : Nat) (o : Nat × Nat × Nat × Nat) (p : Nat × Nat) (hp : p ∈ rowStores b o) :
    p.1 = b ∨ p.1 = b + 8 ∨ p.1 = b + 16 ∨ p.1 = b + 24 := by
  simp only [rowStores, List.mem_cons, List.mem_nil_iff, or_false] at hp
  rcases hp with rfl|rfl|rfl|rfl <;> simp

theorem quartet_addr (cd : Nat → UInt8) (u m : Nat) (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat)
    (p : Nat × Nat) (hp : p ∈ quartetStores cd u m K A T) :
    ∃ r, r < 6 ∧ outAt u r m ≤ p.1 ∧ p.1 ≤ outAt u r m + 24 := by
  simp only [quartetStores, List.mem_flatMap, List.mem_range] at hp
  obtain ⟨r, hr, h⟩ := hp
  refine ⟨r, hr, ?_⟩
  rcases rowStores_addr _ _ p h with e|e|e|e <;> rw [e] <;> omega

def rowSt (cd : Nat → UInt8) (u m : Nat) (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat) (r : Nat) :
    List (Nat × Nat) :=
  rowStores (outAt u r m) (rowWide K (A r) (T r) (zIn cd (16*u + m)) (cIn cd (16*u + m)) MODQ DOTQ BIASQ FIXEDQ)

theorem quartetStores_eq (cd : Nat → UInt8) (u m : Nat) (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat) :
    quartetStores cd u m K A T = rowSt cd u m K A T 0 ++ (rowSt cd u m K A T 1 ++ (rowSt cd u m K A T 2 ++
      (rowSt cd u m K A T 3 ++ (rowSt cd u m K A T 4 ++ rowSt cd u m K A T 5)))) := by
  simp only [quartetStores, rowSt, List.range, List.range.loop, List.flatMap_cons, List.flatMap_nil,
    List.append_nil]

theorem quartet_split (cd : Nat → UInt8) (u m : Nat) (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat)
    (r : Nat) (hr : r < 6) :
    ∃ P Q, quartetStores cd u m K A T = P ++ rowSt cd u m K A T r ++ Q ∧
      ∀ p ∈ Q, ∃ r', r < r' ∧ r' < 6 ∧ outAt u r' m ≤ p.1 ∧ p.1 ≤ outAt u r' m + 24 := by
  have row (r' : Nat) (p : Nat × Nat) (hp : p ∈ rowSt cd u m K A T r') :
      outAt u r' m ≤ p.1 ∧ p.1 ≤ outAt u r' m + 24 := by
    rcases rowStores_addr _ _ p hp with e|e|e|e <;> rw [e] <;> omega
  rw [quartetStores_eq]
  generalize rowSt cd u m K A T = R at row ⊢
  rcases (show r = 0 ∨ r = 1 ∨ r = 2 ∨ r = 3 ∨ r = 4 ∨ r = 5 by omega) with rfl|rfl|rfl|rfl|rfl|rfl
  · refine ⟨[], R 1 ++ (R 2 ++ (R 3 ++ (R 4 ++ R 5))), by simp, fun p hp => ?_⟩
    simp only [List.mem_append] at hp
    rcases hp with h|h|h|h|h
    · exact ⟨1, by decide, by decide, row 1 p h⟩
    · exact ⟨2, by decide, by decide, row 2 p h⟩
    · exact ⟨3, by decide, by decide, row 3 p h⟩
    · exact ⟨4, by decide, by decide, row 4 p h⟩
    · exact ⟨5, by decide, by decide, row 5 p h⟩
  · refine ⟨R 0, R 2 ++ (R 3 ++ (R 4 ++ R 5)), by simp, fun p hp => ?_⟩
    simp only [List.mem_append] at hp
    rcases hp with h|h|h|h
    · exact ⟨2, by decide, by decide, row 2 p h⟩
    · exact ⟨3, by decide, by decide, row 3 p h⟩
    · exact ⟨4, by decide, by decide, row 4 p h⟩
    · exact ⟨5, by decide, by decide, row 5 p h⟩
  · refine ⟨R 0 ++ R 1, R 3 ++ (R 4 ++ R 5), by simp, fun p hp => ?_⟩
    simp only [List.mem_append] at hp
    rcases hp with h|h|h
    · exact ⟨3, by decide, by decide, row 3 p h⟩
    · exact ⟨4, by decide, by decide, row 4 p h⟩
    · exact ⟨5, by decide, by decide, row 5 p h⟩
  · refine ⟨R 0 ++ (R 1 ++ R 2), R 4 ++ R 5, by simp, fun p hp => ?_⟩
    simp only [List.mem_append] at hp
    rcases hp with h|h
    · exact ⟨4, by decide, by decide, row 4 p h⟩
    · exact ⟨5, by decide, by decide, row 5 p h⟩
  · refine ⟨R 0 ++ (R 1 ++ (R 2 ++ R 3)), R 5, by simp, fun p hp => ?_⟩
    exact ⟨5, by decide, by decide, row 5 p hp⟩
  · refine ⟨R 0 ++ (R 1 ++ (R 2 ++ (R 3 ++ R 4))), [], by simp, fun p hp => ?_⟩
    simp at hp

/-! Reading a row word back. -/

def wides (w : Nat × Nat × Nat × Nat) : Prop := w.1 < 2^256 ∧ w.2.1 < 2^256 ∧ w.2.2.1 < 2^256 ∧ w.2.2.2 < 2^256

theorem word_of_pieces (f : Nat → Nat) (b : Nat) :
    wordN 32 f b = wordN 8 f b * 2^192 + wordN 8 f (b+8) * 2^128 + wordN 8 f (b+16) * 2^64 +
      wordN 8 f (b+24) := by
  have e1 := wordN_add 8 24 f b
  have e2 := wordN_add 8 16 f (b+8)
  have e3 := wordN_add 8 8 f (b+16)
  simp only [Nat.add_assoc, Nat.reduceAdd] at e1 e2 e3
  rw [show (32 : Nat) = 8 + 24 by rfl, e1, e2, e3]
  have p1 : (256 : Nat)^24 = 2^192 := by decide
  have p2 : (256 : Nat)^16 = 2^128 := by decide
  have p3 : (256 : Nat)^8 = 2^64 := by decide
  rw [p1, p2, p3]
  omega

/-- Reading the four stores of a row, untouched afterwards: every lane is
    the top eight bytes of its store. -/
theorem row_read (m : Nat → Nat) (pre post : List (Nat × Nat)) (b : Nat)
    (w : Nat × Nat × Nat × Nat) (hw : wides w)
    (hp : ∀ p ∈ post, p.1 + 32 ≤ b ∨ b + 32 ≤ p.1) :
    wordN 32 (mstoreAll m (pre ++ rowStores b w ++ post)) b =
      Inv.pk (w.1 / 2^192) (w.2.2.1 / 2^192) (w.2.1 / 2^192) (w.2.2.2 / 2^192) := by
  obtain ⟨h0, h1, h2, h3⟩ := hw
  have eL : rowStores b w =
      [(0, w.2.2.2), (8, w.2.1), (16, w.2.2.1), (24, w.1)].map (fun p => (b + p.1, p.2)) := rfl
  rw [word_of_pieces, eL]
  have r0 := read_idx m b [(0, w.2.2.2), (8, w.2.1), (16, w.2.2.1), (24, w.1)] pre post 0 0 8
    (by show covers [0, 8, 16, 24] 0 0 8 = true; decide)
    (fun p h => by have := hp p h; omega)
  have r1 := read_idx m b [(0, w.2.2.2), (8, w.2.1), (16, w.2.2.1), (24, w.1)] pre post 1 8 8
    (by show covers [0, 8, 16, 24] 1 8 8 = true; decide)
    (fun p h => by have := hp p h; omega)
  have r2 := read_idx m b [(0, w.2.2.2), (8, w.2.1), (16, w.2.2.1), (24, w.1)] pre post 2 16 8
    (by show covers [0, 8, 16, 24] 2 16 8 = true; decide)
    (fun p h => by have := hp p h; omega)
  have r3 := read_idx m b [(0, w.2.2.2), (8, w.2.1), (16, w.2.2.1), (24, w.1)] pre post 3 24 8
    (by show covers [0, 8, 16, 24] 3 24 8 = true; decide)
    (fun p h => by have := hp p h; omega)
  simp only [Nat.add_zero, List.getD_cons_zero, List.getD_cons_succ, Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3
  rw [r0, r1, r2, r3]
  have p1 : (256 : Nat)^24 = 2^192 := by decide
  have p3 : (256 : Nat)^8 = 2^64 := by decide
  rw [p1, p3]
  generalize w.1 = a0 at *; generalize w.2.1 = a1 at *
  generalize w.2.2.1 = a2 at *; generalize w.2.2.2 = a3 at *
  unfold Inv.pk; omega

theorem rowWide_wides (K : Nat × Nat × Nat) (A T Z C : Nat → Nat) :
    wides (rowWide K A T Z C MODQ DOTQ BIASQ FIXEDQ) := by
  unfold rowWide wides wmulmod
  simp only [show MODQ ≠ 0 by decide, if_false]
  refine ⟨?_, ?_, ?_, ?_⟩ <;> exact Nat.lt_of_lt_of_le (Nat.mod_lt _ (by decide)) (by decide)

/-- The word of quartet m of unit u in row r. -/
theorem slab_word (cd : Nat → UInt8) (units : Nat) (hok : afterOK units = true)
    (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) (u r m : Nat)
    (hu : u < units) (hr : r < 6) (hm : m < 16) :
    wordN 32 (slabMem cd units KK AA TT) (outAt u r m) =
      let o := rowVals (KK (16*u + m)) (AA (16*u + m) r) (TT (16*u + m) r) (zIn cd (16*u + m))
        (cIn cd (16*u + m))
      Inv.pk o.1 o.2.2.1 o.2.1 o.2.2.2 := by
  obtain ⟨ho, hafter⟩ := order_split units hok u m hu hm
  obtain ⟨P, Q, hq, hQ⟩ := quartet_split cd u m (KK (16*u + m)) (AA (16*u + m)) (TT (16*u + m)) r hr
  unfold slabMem
  rw [ho]
  have e : allStores cd (before units u m ++ (u, m) :: after units u m) KK AA TT =
      (allStores cd (before units u m) KK AA TT ++ P) ++
        rowStores (outAt u r m) (rowWide (KK (16*u + m)) (AA (16*u + m) r) (TT (16*u + m) r)
          (zIn cd (16*u + m)) (cIn cd (16*u + m)) MODQ DOTQ BIASQ FIXEDQ) ++
        (Q ++ allStores cd (after units u m) KK AA TT) := by
    have hq' : quartetStores cd u m (KK (16*u + m)) (AA (16*u + m)) (TT (16*u + m)) =
        P ++ rowStores (outAt u r m) (rowWide (KK (16*u + m)) (AA (16*u + m) r) (TT (16*u + m) r)
          (zIn cd (16*u + m)) (cIn cd (16*u + m)) MODQ DOTQ BIASQ FIXEDQ) ++ Q := hq
    simp only [allStores, List.flatMap_append, List.flatMap_cons]
    rw [hq']; simp only [List.append_assoc]
  rw [e]
  apply row_read _ _ _ _ _ (rowWide_wides _ _ _ _ _)
  intro p hp
  rcases List.mem_append.mp hp with h | h
  · obtain ⟨r', h1, h2, h3, h4⟩ := hQ p h
    unfold outAt at *; omega
  · simp only [allStores, List.mem_flatMap] at h
    obtain ⟨q', hq', h⟩ := h
    obtain ⟨r', hr', h3, h4⟩ := quartet_addr cd _ _ _ _ _ p h
    have := hafter q' hq'
    unfold outAt at *; omega

/-! Keys. Contract c of a shape with `units` slabs holds quartets 16·units·c onwards. -/

def keyK (units c : Nat) (nl : Nat) : Nat × Nat × Nat := kq (16*units*c + nl)
def keyAA (key : Key) (units c : Nat) (nl r i : Nat) : Nat := slabA (16*units*c + nl) (keyA key r (16*units*c + nl)) i
def keyTT (key : Key) (units c : Nat) (nl r odd : Nat) : Nat := slabT (16*units*c + nl) (keyT key r (16*units*c + nl)) odd

/-- Runtime of key contract c, before its directory. -/
def slabCode (key : Key) (units c : Nat) : List UInt8 := slabImage units (keyK units c) (keyAA key units c) (keyTT key units c)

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
        have : kTabQ.length = 64 := by decide
        omega)]; rfl
    rw [e]; decide

theorem kronA_lt' (a : Nat → Nat) (h : ∀ i, i < 5 → a i < q) : kronA a < 2^220 := by
  have h0 := h 0 (by decide); have h1 := h 1 (by decide); have h2 := h 2 (by decide)
  have h3 := h 3 (by decide); have h4 := h 4 (by decide)
  unfold kronA
  generalize a 0 = x0 at *; generalize a 1 = x1 at *; generalize a 2 = x2 at *
  generalize a 3 = x3 at *; generalize a 4 = x4 at *
  unfold q at *
  omega

theorem keyFits (key : Key) (units c : Nat) : Fits (keyK units c) (keyAA key units c) (keyTT key units c) := by
  refine ⟨fun nl => (kq_fits _).1, fun nl => (kq_fits _).2.1, fun nl => (kq_fits _).2.2, ?_, ?_⟩
  · intro nl r i
    unfold keyAA slabA
    have := kronA_lt' (aQ (16*units*c + nl) (keyA key r (16*units*c + nl)) i) (fun j _ => aQ_lt _ _ _ j)
    have p : (256 : Nat)^29 = 2^232 := by decide
    rw [p]
    split <;> omega
  · intro nl r o
    unfold keyTT slabT
    have a := tneg_lt (16*units*c + nl) (keyT key r (16*units*c + nl)) o
    have b := tneg_lt (16*units*c + nl) (keyT key r (16*units*c + nl)) (o+2)
    have p : (256 : Nat)^13 = 2^104 := by decide
    rw [p]; unfold q at a b; omega

/-- A deployed key contract returns `slabOut`, whatever follows its code. -/
theorem slabCode_exec (key : Key) (units c : Nat) (h1 : 1 ≤ units) (h2 : units ≤ 2) (cd : Nat → UInt8)
    (rest : List UInt8) :
    exec (slabCode key units c ++ rest) cd = .returned (slabOut cd units (keyK units c) (keyAA key units c)
      (keyTT key units c)) :=
  slab_exec units h1 h2 _ _ _ (keyFits key units c) cd rest

/-! Values. -/

theorem rowVals_congr (K : Nat × Nat × Nat) (A T Z Z' C C' : Nat → Nat)
    (hz : ∀ i, i < 4 → Z i = Z' i) (hc : ∀ i, i < 2 → C i = C' i) :
    rowVals K A T Z C = rowVals K A T Z' C' := by
  unfold rowVals rowWide
  rw [hz 0 (by decide), hz 1 (by decide), hz 2 (by decide), hz 3 (by decide), hc 0 (by decide),
    hc 1 (by decide)]

/-- A slab row of a compiled key, on the responses and the challenge scaled
    as by the terminal, returns the outputs of the DFX row of the same quartet. -/
theorem slab_quartet (key : Key) (z : Vec) (c : Array Nat) (i n : Nat) (hn : n < 64)
    (hz : ∀ j k, (z.getD j #[]).getD k 0 < q) (hc : Canonical c) :
    rowVals (kq n) (slabA n (keyA key i n)) (slabT n (keyT key i n))
      (fun r => kron49 (zScaled n (respZ z n) r)) (pairC (cScaled n (chalC c n))) = quartetOut key z c i n := by
  let v : Nat → Int := fun r => (dot5 (keyA key i n r) (respZ z n r) : Nat) - (keyT key i n r : Int) * chalC c n r
  have hv : ∀ r, r < 4 → v r % (q : Int) =
      ((dot5 (keyA key i n r) (respZ z n r) : Nat) - (keyT key i n r : Int) * chalC c n r) % (q : Int) :=
    fun r _ => rfl
  have hin : Inputs (respZ z n) (chalC c n) (chalW c n) := by
    have h1 (r) : chalC c n r < q := hc _
    refine ⟨fun r col _ _ => hz _ _, fun r _ => hc _, fun odd _ => ?_, fun odd _ => ?_⟩
    · have := h1 odd; have := h1 (odd+2); unfold chalW W q at *; omega
    · have := h1 odd; have := h1 (odd+2); unfold chalW q at *; omega
  rw [slab_eq n hn (keyA key i n) (keyT key i n) (respZ z n) (chalC c n) v hv]
  unfold quartetOut rowA rowT
  rw [quartet_eq n hn (keyA key i n) (keyT key i n) (respZ z n) (chalC c n) (chalW c n) v hin hv]

end MLDSA.KS.Slab
