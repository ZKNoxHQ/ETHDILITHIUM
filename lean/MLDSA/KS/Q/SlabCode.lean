/- SPDX-License-Identifier: MIT
   The bytecode of the ML-DSA-65 key slabs (bench/key-specific/slab, DFQ65X2
   and DFQ65G2, slab 1.3.0).

   A key contract holds `units` slabs. Slab u evaluates the 16 quartets
   16u..16u+15 of its contract for the six matrix rows. `quartetOps`
   reproduces slab/gen.py::slab: the thirteen shared values of a quartet are
   put on the stack once, then each row computes its two pair words, their
   difference and their sum, and stores four outputs MULMOD(k, X, q·2^192)
   at the first byte of their lanes, from the top lane down. The first
   quartet of a contract pushes the modulus, the mask of the high dot
   product, the bias and the multiplier of output 1; every other quartet
   copies them from the quartet below with DUP13. The key immediates are
   parameters: K (multipliers of outputs 0, 2 and 3), A r i (Kronecker word
   of coefficient i in row r, shifted by 11 or by 5) and T r odd (the two
   negated t1 lanes). `template_eq1` and `template_eq2` check the program
   with zero immediates against the committed templates of slab/slab.json. -/
import MLDSA.KS.Evm
import MLDSA.KS.Mem
import MLDSA.KS.Q.SlabData1
import MLDSA.KS.Q.SlabData2

namespace MLDSA.KS.Slab
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-- q · 2^192, the modulus of the outputs. -/
def MODQ : Nat := 52604730093964041046822434890669722163833253306828950720460357632
/-- 49 bits at bit 201: the high dot product of a pair. -/
def DOTQ : Nat := 1809251394333062339617208122780197476283158828075428768710537184537972047872
/-- (q · 2^26)(1 + 2^201) + 2^167, added before the lane difference. -/
def BIASQ : Nat := 1807484762947860506368831887668335916204134945672572162167210071110862241792
/-- Multiplier of output 1: 1 + (-2^80 mod q)·2^112 + 2^192. -/
def FIXEDQ : Nat := 6277101735386680804808281818358869255250929935784750350337

theorem modQ_eq : MODQ = 8380417 * 2^192 := by decide
theorem dotQ_eq : DOTQ = 2^201 * (2^49 - 1) := by decide
theorem biasQ_eq : BIASQ = (8380417 * 2^26) * (1 + 2^201) + 2^167 := by decide
theorem fixedQ_eq : FIXEDQ = 1 + 2^112 * 7891015 + 2^192 * 1 := by decide

/-- Offset of the output word of quartet m of unit u in row r. -/
def outAt (u r m : Nat) : Nat := 3312*u + 544*r + 32*m + 32

/-- One row: two pair words, then the four outputs stored at b, b+8, b+16, b+24. -/
def rowOps (b : Nat) (A T : Nat → Nat) : List Op :=
  [.dup 13,
   .push 13 (T 1), .dup 14, .mul, .push 29 (A 3), .dup 7, .mul, .dup 13, .and, .add,
   .push 29 (A 1), .dup 5, .mul, .push 1 207, .shr, .add,
   .push 13 (T 0), .dup 14, .mul, .push 29 (A 2), .dup 7, .mul, .dup 14, .and, .add,
   .push 29 (A 0), .dup 5, .mul, .push 1 207, .shr, .add,
   .dup 3, .dup 3, .dup 3, .dup 13, .add, .sub,
   .dup 2, .dup 2, .dup 12, .mulmod, .push 2 b, .mstore,
   .dup 11, .mulmod, .push 2 (b + 8), .mstore,
   .add,
   .dup 2, .dup 2, .dup 13, .mulmod, .push 2 (b + 16), .mstore,
   .dup 10, .mulmod, .push 2 (b + 24), .mstore]

/-- The thirteen shared values of quartet nl of the contract. The first
    quartet pushes the four constants, the others copy them from the quartet
    below (depth 13). -/
def hdrOps (first : Bool) (nl : Nat) (K : Nat × Nat × Nat) : List Op :=
  (if first then [.push 27 MODQ] else [.dup 13]) ++
  [.push 2 (207*nl + 175), .cdl, .push 2 (207*nl + 143), .cdl] ++
  (if first then [.push 32 DOTQ] else [.dup 13]) ++
  [.push 27 K.2.1, .push 27 K.1] ++
  (if first then [.push 32 BIASQ, .push 25 FIXEDQ] else [.dup 13, .dup 13]) ++
  [.push 27 K.2.2, .push 2 (207*nl + 32), .cdl, .push 2 (207*nl + 96), .cdl, .push 2 (207*nl), .cdl,
   .push 2 (207*nl + 64), .cdl]

def rowsOps (u m : Nat) (A T : Nat → Nat → Nat) : List Op :=
  rowOps (outAt u 0 m) (A 0) (T 0) ++ rowOps (outAt u 1 m) (A 1) (T 1) ++
  rowOps (outAt u 2 m) (A 2) (T 2) ++ rowOps (outAt u 3 m) (A 3) (T 3) ++
  rowOps (outAt u 4 m) (A 4) (T 4) ++ rowOps (outAt u 5 m) (A 5) (T 5)

def quartetOps (first : Bool) (u m : Nat) (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat) : List Op :=
  hdrOps first (16*u + m) K ++ rowsOps u m A T

/-- Program order: units upwards, quartets upwards inside a unit. -/
def order (units : Nat) : List (Nat × Nat) :=
  (List.range units).flatMap fun u => (List.range 16).map fun m => (u, m)

def footer (units : Nat) : List Op := [.push 2 (3312*(units - 1) + 3232), .push 1 32, .ret]

/-- Quartets in program order; only the first one pushes its constants. -/
def quartetsOps (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) : Bool → List (Nat × Nat) → List Op
  | _, [] => []
  | first, p :: L => quartetOps first p.1 p.2 (KK (16*p.1 + p.2)) (AA (16*p.1 + p.2)) (TT (16*p.1 + p.2)) ++
      quartetsOps KK AA TT false L

/-- KK nl, AA nl r i and TT nl r odd are the immediates of quartet nl of the contract. -/
def slabProg (units : Nat) (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) : List Op :=
  quartetsOps KK AA TT true (order units) ++ footer units

def slabImage (units : Nat) (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) : List UInt8 :=
  assemble (slabProg units KK AA TT)

/-! Semantics of one row. Z i is the packed response word of coefficient i,
    C odd the challenge pair, K the multipliers of outputs 0, 2 and 3. -/

/-- A pair word: the low dot product at bit 0, the high one at bit 201, and
    the challenge product with its two cross terms. -/
def pairW (xdot aLo aHi t zLo zHi c : Nat) : Nat :=
  wadd (wshr 207 (wmul zLo aLo)) (wadd (wand xdot (wmul zHi aHi)) (wmul c t))

/-- The four stored words of a row: outputs 0, 1, 2, 3. -/
def rowWide (K : Nat × Nat × Nat) (A T Z C : Nat → Nat) (xm xdot xbias xk1 : Nat) :
    Nat × Nat × Nat × Nat :=
  let p1 := pairW xdot (A 1) (A 3) (T 1) (Z 1) (Z 3) (C 1)
  let p0 := pairW xdot (A 0) (A 2) (T 0) (Z 0) (Z 2) (C 0)
  let d := wsub (wadd xbias p0) p1
  let s := wadd p0 p1
  (wmulmod K.1 s xm, wmulmod xk1 d xm, wmulmod K.2.1 s xm, wmulmod K.2.2 d xm)

/-- The four outputs of a row: the residues, above bit 192 of the stored words. -/
def rowVals (K : Nat × Nat × Nat) (A T Z C : Nat → Nat) : Nat × Nat × Nat × Nat :=
  let w := rowWide K A T Z C MODQ DOTQ BIASQ FIXEDQ
  (w.1 / 2^192, w.2.1 / 2^192, w.2.2.1 / 2^192, w.2.2.2 / 2^192)

/-- Stores of one row at b: outputs 3, 1, 2 then 0, eight bytes apart. -/
def rowStores (b : Nat) (w : Nat × Nat × Nat × Nat) : List (Nat × Nat) :=
  [(b, w.2.2.2), (b + 8, w.2.1), (b + 16, w.2.2.1), (b + 24, w.1)]

def zw4 (z0 z1 z2 z3 : Nat) : Nat → Nat := fun i => [z0, z1, z2, z3].getD i 0
def cw2 (c0 c1 : Nat) : Nat → Nat := fun i => [c0, c1].getD i 0

set_option maxRecDepth 10000 in
theorem row_run (cd : Nat → UInt8) (b : Nat) (A T : Nat → Nat)
    (z0 z1 z2 z3 k3 xk1 xbias k0 k2 xdot c0 c1 xm : Nat) (S : List Nat) (m : Nat → Nat) :
    run cd (rowOps b A T)
      (.running ⟨z0 :: z1 :: z2 :: z3 :: k3 :: xk1 :: xbias :: k0 :: k2 :: xdot :: c0 :: c1 :: xm :: S, m⟩) =
    .running ⟨z0 :: z1 :: z2 :: z3 :: k3 :: xk1 :: xbias :: k0 :: k2 :: xdot :: c0 :: c1 :: xm :: S,
      mstoreAll m (rowStores b (rowWide (k0, k2, k3) A T (zw4 z0 z1 z2 z3) (cw2 c0 c1) xm xdot xbias xk1))⟩ := rfl

/-- Words read by quartet nl. -/
def zIn (cd : Nat → UInt8) (nl : Nat) : Nat → Nat :=
  zw4 (cdword cd (207*nl + 64)) (cdword cd (207*nl)) (cdword cd (207*nl + 96)) (cdword cd (207*nl + 32))
def cIn (cd : Nat → UInt8) (nl : Nat) : Nat → Nat := cw2 (cdword cd (207*nl + 143)) (cdword cd (207*nl + 175))

def hdrStack (cd : Nat → UInt8) (nl : Nat) (K : Nat × Nat × Nat) : List Nat :=
  [cdword cd (207*nl + 64), cdword cd (207*nl), cdword cd (207*nl + 96), cdword cd (207*nl + 32),
   K.2.2, FIXEDQ, BIASQ, K.1, K.2.1, DOTQ, cdword cd (207*nl + 143), cdword cd (207*nl + 175), MODQ]

/-- Stores of quartet m of unit u, rows in program order. -/
def quartetStores (cd : Nat → UInt8) (u m : Nat) (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat) :
    List (Nat × Nat) :=
  (List.range 6).flatMap fun r =>
    rowStores (outAt u r m) (rowWide K (A r) (T r) (zIn cd (16*u + m)) (cIn cd (16*u + m)) MODQ DOTQ BIASQ FIXEDQ)

theorem hdr_run (cd : Nat → UInt8) (nl : Nat) (K : Nat × Nat × Nat) (S : List Nat) (m : Nat → Nat) :
    run cd (hdrOps true nl K) (.running ⟨S, m⟩) = .running ⟨hdrStack cd nl K ++ S, m⟩ := rfl

/-- A later quartet finds the four constants of the quartet below at depth 13. -/
theorem hdr_run_dup (cd : Nat → UInt8) (nl : Nat) (K : Nat × Nat × Nat) (nl' : Nat) (K' : Nat × Nat × Nat)
    (S : List Nat) (m : Nat → Nat) :
    run cd (hdrOps false nl K) (.running ⟨hdrStack cd nl' K' ++ S, m⟩) =
      .running ⟨hdrStack cd nl K ++ (hdrStack cd nl' K' ++ S), m⟩ := rfl

theorem rows_run (cd : Nat → UInt8) (u m : Nat) (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat)
    (S : List Nat) (mem : Nat → Nat) :
    run cd (rowsOps u m A T) (.running ⟨hdrStack cd (16*u + m) K ++ S, mem⟩) =
      .running ⟨hdrStack cd (16*u + m) K ++ S, mstoreAll mem (quartetStores cd u m K A T)⟩ := by
  unfold rowsOps
  simp only [run_append]
  obtain ⟨k0, k2, k3⟩ := K
  simp only [hdrStack, List.cons_append, List.nil_append, row_run]
  simp only [quartetStores, List.range, List.range.loop, List.flatMap_cons, List.flatMap_nil,
    List.append_nil, mstoreAll_append]
  rfl

theorem quartet_run (cd : Nat → UInt8) (u m : Nat) (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat)
    (S : List Nat) (mem : Nat → Nat) :
    run cd (quartetOps true u m K A T) (.running ⟨S, mem⟩) =
      .running ⟨hdrStack cd (16*u + m) K ++ S, mstoreAll mem (quartetStores cd u m K A T)⟩ := by
  unfold quartetOps
  rw [run_append, hdr_run, rows_run]

theorem quartet_run_dup (cd : Nat → UInt8) (u m : Nat) (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat)
    (nl' : Nat) (K' : Nat × Nat × Nat) (S : List Nat) (mem : Nat → Nat) :
    run cd (quartetOps false u m K A T) (.running ⟨hdrStack cd nl' K' ++ S, mem⟩) =
      .running ⟨hdrStack cd (16*u + m) K ++ (hdrStack cd nl' K' ++ S),
        mstoreAll mem (quartetStores cd u m K A T)⟩ := by
  unfold quartetOps
  rw [run_append, hdr_run_dup, rows_run]

def allStores (cd : Nat → UInt8) (L : List (Nat × Nat)) (KK : Nat → Nat × Nat × Nat)
    (AA TT : Nat → Nat → Nat → Nat) : List (Nat × Nat) :=
  L.flatMap fun p => quartetStores cd p.1 p.2 (KK (16*p.1 + p.2)) (AA (16*p.1 + p.2)) (TT (16*p.1 + p.2))

/-- Later quartets, started above the thirteen values of some quartet. -/
theorem quartets_run_dup (cd : Nat → UInt8) (L : List (Nat × Nat)) (KK : Nat → Nat × Nat × Nat)
    (AA TT : Nat → Nat → Nat → Nat) (nl' : Nat) (K' : Nat × Nat × Nat) (S : List Nat) (mem : Nat → Nat) :
    ∃ S', run cd (quartetsOps KK AA TT false L) (.running ⟨hdrStack cd nl' K' ++ S, mem⟩) =
      .running ⟨S', mstoreAll mem (allStores cd L KK AA TT)⟩ := by
  induction L generalizing nl' K' S mem with
  | nil => exact ⟨_, rfl⟩
  | cons p L ih =>
    rw [quartetsOps, run_append, quartet_run_dup]
    obtain ⟨S', h⟩ := ih (16*p.1 + p.2) (KK (16*p.1 + p.2)) (hdrStack cd nl' K' ++ S)
      (mstoreAll mem (quartetStores cd p.1 p.2 (KK (16*p.1 + p.2)) (AA (16*p.1 + p.2)) (TT (16*p.1 + p.2))))
    refine ⟨S', ?_⟩
    rw [h]
    simp only [allStores, List.flatMap_cons, mstoreAll_append]

theorem quartets_run (cd : Nat → UInt8) (L : List (Nat × Nat)) (KK : Nat → Nat × Nat × Nat)
    (AA TT : Nat → Nat → Nat → Nat) (S : List Nat) (mem : Nat → Nat) :
    ∃ S', run cd (quartetsOps KK AA TT true L) (.running ⟨S, mem⟩) =
      .running ⟨S', mstoreAll mem (allStores cd L KK AA TT)⟩ := by
  cases L with
  | nil => exact ⟨S, rfl⟩
  | cons p L =>
    rw [quartetsOps, run_append, quartet_run]
    obtain ⟨S', h⟩ := quartets_run_dup cd L KK AA TT (16*p.1 + p.2) (KK (16*p.1 + p.2)) S
      (mstoreAll mem (quartetStores cd p.1 p.2 (KK (16*p.1 + p.2)) (AA (16*p.1 + p.2)) (TT (16*p.1 + p.2))))
    refine ⟨S', ?_⟩
    rw [h]
    simp only [allStores, List.flatMap_cons, mstoreAll_append]

def slabMem (cd : Nat → UInt8) (units : Nat) (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) :
    Nat → Nat :=
  mstoreAll (fun _ => 0) (allStores cd (order units) KK AA TT)

def outSize (units : Nat) : Nat := 3312*(units - 1) + 3232

/-- Returned bytes: [32, 32 + outSize) of the final memory. -/
def slabOut (cd : Nat → UInt8) (units : Nat) (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) :
    List Nat :=
  (List.range (outSize units)).map fun i => slabMem cd units KK AA TT (32 + i)

theorem slab_run (cd : Nat → UInt8) (units : Nat) (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) :
    run cd (slabProg units KK AA TT) (.running ⟨[], fun _ => 0⟩) = .returned (slabOut cd units KK AA TT) := by
  unfold slabProg
  rw [run_append]
  obtain ⟨S', h⟩ := quartets_run cd (order units) KK AA TT [] (fun _ => 0)
  rw [h]
  rfl

/-! Decoding. -/

def plainB : Op → Bool
  | .push w v => decide (w ≤ 32) && decide (v < 256 ^ w)
  | .dup k => decide (1 ≤ k) && decide (k ≤ 16)
  | .swap k => decide (1 ≤ k) && decide (k ≤ 16)
  | .other _ => false
  | _ => true

theorem plain_of (op : Op) (h : plainB op = true) : Plain op := by
  cases op <;> simp_all [plainB, Plain]

/-- Bounds of the immediates. -/
structure Fits (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) : Prop where
  k0 : ∀ nl, (KK nl).1 < 256^27
  k2 : ∀ nl, (KK nl).2.1 < 256^27
  k3 : ∀ nl, (KK nl).2.2 < 256^27
  a : ∀ nl r i, AA nl r i < 256^29
  t : ∀ nl r o, TT nl r o < 256^13

theorem row_plain (b : Nat) (hb : b + 24 < 65536) (A T : Nat → Nat)
    (ha : ∀ i, A i < 256^29) (ht : ∀ o, T o < 256^13) : ∀ op ∈ rowOps b A T, Plain op := by
  have a0 := ha 0; have a1 := ha 1; have a2 := ha 2; have a3 := ha 3; have t0 := ht 0; have t1 := ht 1
  simp only [Nat.reducePow] at a0 a1 a2 a3 t0 t1
  simp only [rowOps, List.forall_mem_cons, List.not_mem_nil, false_implies, forall_const, implies_true, and_true, true_and,
    Plain, Nat.reducePow]
  omega

theorem hdr_plain (first : Bool) (nl : Nat) (hnl : nl < 32) (K : Nat × Nat × Nat)
    (hk : K.1 < 256^27 ∧ K.2.1 < 256^27 ∧ K.2.2 < 256^27) : ∀ op ∈ hdrOps first nl K, Plain op := by
  obtain ⟨k1, k2, k3⟩ := hk
  simp only [Nat.reducePow] at k1 k2 k3
  cases first <;>
    simp only [hdrOps, if_true, Bool.false_eq_true, if_false, List.cons_append, List.nil_append, List.forall_mem_cons,
      List.not_mem_nil, false_implies, forall_const, implies_true, and_true, true_and, Plain, Nat.reducePow,
      MODQ, DOTQ, BIASQ, FIXEDQ] <;>
    omega

theorem quartet_plain (first : Bool) (units u m : Nat) (hu : u < units) (hun : units ≤ 2) (hm : m < 16)
    (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat)
    (hk : K.1 < 256^27 ∧ K.2.1 < 256^27 ∧ K.2.2 < 256^27)
    (ha : ∀ r i, A r i < 256^29) (ht : ∀ r o, T r o < 256^13) :
    ∀ op ∈ quartetOps first u m K A T, Plain op := by
  intro op hop
  unfold quartetOps rowsOps at hop
  simp only [List.mem_append] at hop
  have hb (r : Nat) (hr : r < 6) : outAt u r m + 24 < 65536 := by unfold outAt; omega
  rcases hop with h | (((((h | h) | h) | h) | h) | h)
  · exact hdr_plain first (16*u + m) (by omega) K hk op h
  · exact row_plain _ (hb 0 (by decide)) _ _ (ha 0) (ht 0) op h
  · exact row_plain _ (hb 1 (by decide)) _ _ (ha 1) (ht 1) op h
  · exact row_plain _ (hb 2 (by decide)) _ _ (ha 2) (ht 2) op h
  · exact row_plain _ (hb 3 (by decide)) _ _ (ha 3) (ht 3) op h
  · exact row_plain _ (hb 4 (by decide)) _ _ (ha 4) (ht 4) op h
  · exact row_plain _ (hb 5 (by decide)) _ _ (ha 5) (ht 5) op h

theorem mem_quartetsOps (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) (op : Op) :
    ∀ (first : Bool) (L : List (Nat × Nat)), op ∈ quartetsOps KK AA TT first L →
      ∃ f p, p ∈ L ∧ op ∈ quartetOps f p.1 p.2 (KK (16*p.1 + p.2)) (AA (16*p.1 + p.2)) (TT (16*p.1 + p.2)) := by
  intro first L
  induction L generalizing first with
  | nil => intro h; simp [quartetsOps] at h
  | cons p L ih =>
    intro h
    rw [quartetsOps, List.mem_append] at h
    rcases h with h | h
    · exact ⟨first, p, by simp, h⟩
    · obtain ⟨f, p', hp, h'⟩ := ih false h
      exact ⟨f, p', by simp [hp], h'⟩

theorem mem_order (units : Nat) (p : Nat × Nat) (hp : p ∈ order units) : p.1 < units ∧ p.2 < 16 := by
  simp only [order, List.mem_flatMap, List.mem_range, List.mem_map] at hp
  obtain ⟨u, hu, m, hm, rfl⟩ := hp
  exact ⟨hu, hm⟩

theorem footer_plain (units : Nat) (h2 : units ≤ 2) : ∀ op ∈ footer units, Plain op := by
  simp only [footer, List.forall_mem_cons, List.not_mem_nil, false_implies, forall_const, implies_true,
    and_true, true_and, Plain, Nat.reducePow]
  omega

theorem slab_plain (units : Nat) (h1 : 1 ≤ units) (h2 : units ≤ 2) (KK : Nat → Nat × Nat × Nat)
    (AA TT : Nat → Nat → Nat → Nat) (hf : Fits KK AA TT) : ∀ op ∈ slabProg units KK AA TT, Plain op := by
  intro op hop
  unfold slabProg at hop
  rcases List.mem_append.mp hop with h | h
  · obtain ⟨f, p, hp, h⟩ := mem_quartetsOps KK AA TT op true (order units) h
    have := mem_order units p hp
    exact quartet_plain f units p.1 p.2 this.1 h2 this.2 _ _ _
      ⟨hf.k0 _, hf.k2 _, hf.k3 _⟩ (fun r i => hf.a _ r i) (fun r o => hf.t _ r o) op h
  · exact footer_plain units h2 op h

/-- Execution of a deployed key contract: the slab code, then any directory bytes. -/
theorem slab_exec (units : Nat) (h1 : 1 ≤ units) (h2 : units ≤ 2) (KK : Nat → Nat × Nat × Nat)
    (AA TT : Nat → Nat → Nat → Nat) (hf : Fits KK AA TT) (cd : Nat → UInt8) (rest : List UInt8) :
    exec (slabImage units KK AA TT ++ rest) cd = .returned (slabOut cd units KK AA TT) :=
  exec_assemble _ rest cd _ (slab_plain units h1 h2 KK AA TT hf) (slab_run cd units KK AA TT)

/-! The committed templates. -/

def zK : Nat → Nat × Nat × Nat := fun _ => (0, 0, 0)
def zH : Nat → Nat → Nat → Nat := fun _ _ _ => 0

def templateB (blocks : List (List Nat)) (foot : List Nat) : List Nat := blocks.flatten ++ foot

def qBytes (first : Bool) (p : Nat × Nat) : List Nat :=
  (assemble (quartetOps first p.1 p.2 (0, 0, 0) (zH 0) (zH 0))).map UInt8.toNat

/-- Blocks in program order: the first with pushes, the others with copies. -/
def blocksOf : Bool → List (Nat × Nat) → List (List Nat)
  | _, [] => []
  | first, p :: L => qBytes first p :: blocksOf false L

def sOK (units : Nat) (blocks : List (List Nat)) (foot : List Nat) : Bool :=
  (blocksOf true (order units) == blocks) && ((assemble (footer units)).map UInt8.toNat == foot)

set_option maxRecDepth 100000 in
theorem sOK1 : sOK 1 blockB1 footerB1 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem sOK2 : sOK 2 blockB2 footerB2 = true := by decide +kernel

theorem assemble_append (P Q : List Op) : assemble (P ++ Q) = assemble P ++ assemble Q := by
  unfold assemble; rw [List.flatMap_append]

theorem quartets_bytes (first : Bool) (L : List (Nat × Nat)) :
    (assemble (quartetsOps zK zH zH first L)).map UInt8.toNat = (blocksOf first L).flatten := by
  induction L generalizing first with
  | nil => rfl
  | cons p L ih =>
    rw [quartetsOps, assemble_append, List.map_append, ih false, blocksOf, List.flatten_cons]
    rfl

theorem template_eq (units : Nat) (blocks : List (List Nat)) (foot : List Nat) (h : sOK units blocks foot = true) :
    (slabImage units zK zH zH).map UInt8.toNat = templateB blocks foot := by
  simp only [sOK, Bool.and_eq_true, beq_iff_eq] at h
  obtain ⟨hb, hf⟩ := h
  unfold slabImage slabProg templateB
  rw [assemble_append, List.map_append, quartets_bytes, hb, hf]

theorem template_eq1 : (slabImage 1 zK zH zH).map UInt8.toNat = templateB blockB1 footerB1 :=
  template_eq 1 _ _ sOK1

theorem template_eq2 : (slabImage 2 zK zH zH).map UInt8.toNat = templateB blockB2 footerB2 :=
  template_eq 2 _ _ sOK2

end MLDSA.KS.Slab
