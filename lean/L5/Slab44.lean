/- SPDX-License-Identifier: MIT
   The bytecode of the ML-DSA-44 key contracts (slab/gen4487.py `slab(44, nq,
   stride)`, slab 1.4.0; DFQ44X2: three contracts of 22, 21 and 21 quartets,
   rows 736 or 704 bytes apart; DFQ44G2: one contract of 64 quartets, rows
   2080 bytes apart).

   A contract evaluates its nq quartets for the four matrix rows. Quartet m
   reads the four Z words of record m of its input (136 bytes per record, Z
   word of coefficient i at 64, 0, 96, 32), keeps eleven values on the stack
   (the four Z words, the multipliers k3, k1 = 2^192, k2, k0, the bias, the
   mask of the high dot product and the modulus q·2^192), and for each row
   computes two pair words (the low dot product shifted right by 207 bits
   plus the high one masked at bit 201), their biased difference and their
   sum, and stores four outputs MULMOD(k, X, q·2^192) at the first byte of
   their lanes, from the top lane down. The first quartet pushes the four
   shared constants, the others copy them with DUP11. The key immediates are
   parameters: KK m (k0, k2, k3) and AA m r i (Kronecker word of coefficient
   i in row r, shifted by 11 or by 5). `template_eq` checks the program with
   zero immediates against the committed templates of slab/slab44.json. -/
import MLDSA.KS.Q.SlabCode
import L5.SData44

set_option autoImplicit false

namespace MLDSA.KS.S44
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Slab (MODQ DOTQ rowStores zw4 plainB plain_of assemble_append)

/-- (q · 2^26)(1 + 2^201), added before the lane difference. -/
def BIAS : Nat := 1807484762947860506368831700596126337848561415600913574482983555151496740864
/-- Multiplier of output 1: 2^192. -/
def FIXED : Nat := 6277101735386680763835789423207666416102355444464034512896

theorem bias_eq : BIAS = (8380417 * 2^26) * (1 + 2^201) := by decide
theorem fixed_eq : FIXED = 2^192 := by decide

/-- Offset of the output word of quartet m in row r, rows st bytes apart. -/
def outAt (st r m : Nat) : Nat := st*r + 32*m + 32

/-- One row: two pair words, then the four outputs stored at b, b+8, b+16, b+24. -/
def rowOps (b : Nat) (A : Nat → Nat) : List Op :=
  [.dup 11,
   .push 29 (A 3), .dup 6, .mul, .dup 11, .and, .push 29 (A 1), .dup 5, .mul, .push 1 207, .shr, .add,
   .push 29 (A 2), .dup 6, .mul, .dup 12, .and, .push 29 (A 0), .dup 5, .mul, .push 1 207, .shr, .add,
   .dup 3, .dup 3, .dup 3, .dup 12, .add, .sub,
   .dup 2, .dup 2, .dup 12, .mulmod, .push 2 b, .mstore,
   .dup 12, .mulmod, .push 2 (b + 8), .mstore,
   .add,
   .dup 2, .dup 2, .dup 12, .mulmod, .push 2 (b + 16), .mstore,
   .dup 12, .mulmod, .push 2 (b + 24), .mstore]

/-- The eleven shared values of quartet m; the first quartet pushes the
    constants, the others copy them from the quartet below (depth 11). -/
def hdrOps (first : Bool) (m : Nat) (K : Nat × Nat × Nat) : List Op :=
  (if first then [.push 27 MODQ] else [.dup 11]) ++ [.push 27 K.1] ++
  (if first then [.push 32 DOTQ] else [.dup 11]) ++ [.push 27 K.2.1] ++
  (if first then [.push 25 FIXED, .push 32 BIAS] else [.dup 11, .dup 11]) ++
  [.push 27 K.2.2, .push 2 (136*m + 32), .cdl, .push 2 (136*m + 96), .cdl, .push 2 (136*m), .cdl,
   .push 2 (136*m + 64), .cdl]

def rowsOps (st m : Nat) (A : Nat → Nat → Nat) : List Op :=
  rowOps (outAt st 0 m) (A 0) ++ rowOps (outAt st 1 m) (A 1) ++ rowOps (outAt st 2 m) (A 2) ++
  rowOps (outAt st 3 m) (A 3)

def quartetOps (first : Bool) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat) : List Op :=
  hdrOps first m K ++ rowsOps st m A

def footer (nq st : Nat) : List Op := [.push 2 (st*3 + 32*nq), .push 1 32, .ret]

/-- Quartets in program order; only the first one pushes its constants. -/
def quartetsOps (st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) :
    Bool → List Nat → List Op
  | _, [] => []
  | first, m :: L => quartetOps first st m (KK m) (AA m) ++ quartetsOps st KK AA false L

/-- KK m and AA m r i are the immediates of quartet m of the contract. -/
def slabProg (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) : List Op :=
  quartetsOps st KK AA true (List.range nq) ++ footer nq st

def slabImage (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) : List UInt8 :=
  assemble (slabProg nq st KK AA)

/-! Semantics of one row. Z i is the Z word of coefficient i, K the multipliers of outputs 0, 2 and 3. -/

/-- A pair word: the low dot product at bit 0, the high one at bit 201. -/
def pairW (xdot aLo aHi zLo zHi : Nat) : Nat :=
  wadd (wshr 207 (wmul zLo aLo)) (wand xdot (wmul zHi aHi))

/-- The four stored words of a row: outputs 0, 1, 2, 3. -/
def rowWide (K : Nat × Nat × Nat) (A Z : Nat → Nat) (xm xdot xbias xk1 : Nat) : Nat × Nat × Nat × Nat :=
  let p1 := pairW xdot (A 1) (A 3) (Z 1) (Z 3)
  let p0 := pairW xdot (A 0) (A 2) (Z 0) (Z 2)
  let d := wsub (wadd xbias p0) p1
  let s := wadd p0 p1
  (wmulmod K.1 s xm, wmulmod xk1 d xm, wmulmod K.2.1 s xm, wmulmod K.2.2 d xm)

/-- The four outputs of a row: the residues, above bit 192 of the stored words. -/
def rowVals (K : Nat × Nat × Nat) (A Z : Nat → Nat) : Nat × Nat × Nat × Nat :=
  let w := rowWide K A Z MODQ DOTQ BIAS FIXED
  (w.1 / 2^192, w.2.1 / 2^192, w.2.2.1 / 2^192, w.2.2.2 / 2^192)

set_option maxRecDepth 10000 in
theorem row_run (cd : Nat → UInt8) (b : Nat) (A : Nat → Nat)
    (z0 z1 z2 z3 k3 xbias xk1 k2 xdot k0 xm : Nat) (S : List Nat) (m : Nat → Nat) :
    run cd (rowOps b A)
      (.running ⟨z0 :: z1 :: z2 :: z3 :: k3 :: xbias :: xk1 :: k2 :: xdot :: k0 :: xm :: S, m⟩) =
    .running ⟨z0 :: z1 :: z2 :: z3 :: k3 :: xbias :: xk1 :: k2 :: xdot :: k0 :: xm :: S,
      mstoreAll m (rowStores b (rowWide (k0, k2, k3) A (zw4 z0 z1 z2 z3) xm xdot xbias xk1))⟩ := rfl

/-- Words read by quartet m: Z i is the Z word of coefficient 4m + i of record m. -/
def zIn (cd : Nat → UInt8) (m : Nat) : Nat → Nat :=
  zw4 (cdword cd (136*m + 64)) (cdword cd (136*m)) (cdword cd (136*m + 96)) (cdword cd (136*m + 32))

def hdrStack (cd : Nat → UInt8) (m : Nat) (K : Nat × Nat × Nat) : List Nat :=
  [cdword cd (136*m + 64), cdword cd (136*m), cdword cd (136*m + 96), cdword cd (136*m + 32),
   K.2.2, BIAS, FIXED, K.2.1, DOTQ, K.1, MODQ]

/-- Stores of quartet m, rows in program order. -/
def quartetStores (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat) :
    List (Nat × Nat) :=
  (List.range 4).flatMap fun r => rowStores (outAt st r m) (rowWide K (A r) (zIn cd m) MODQ DOTQ BIAS FIXED)

theorem hdr_run (cd : Nat → UInt8) (m : Nat) (K : Nat × Nat × Nat) (S : List Nat) (mem : Nat → Nat) :
    run cd (hdrOps true m K) (.running ⟨S, mem⟩) = .running ⟨hdrStack cd m K ++ S, mem⟩ := rfl

theorem hdr_run_dup (cd : Nat → UInt8) (m : Nat) (K : Nat × Nat × Nat) (m' : Nat) (K' : Nat × Nat × Nat)
    (S : List Nat) (mem : Nat → Nat) :
    run cd (hdrOps false m K) (.running ⟨hdrStack cd m' K' ++ S, mem⟩) =
      .running ⟨hdrStack cd m K ++ (hdrStack cd m' K' ++ S), mem⟩ := rfl

theorem rows_run (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat)
    (S : List Nat) (mem : Nat → Nat) :
    run cd (rowsOps st m A) (.running ⟨hdrStack cd m K ++ S, mem⟩) =
      .running ⟨hdrStack cd m K ++ S, mstoreAll mem (quartetStores cd st m K A)⟩ := by
  unfold rowsOps
  simp only [run_append]
  obtain ⟨k0, k2, k3⟩ := K
  simp only [hdrStack, List.cons_append, List.nil_append, row_run]
  simp only [quartetStores, List.range, List.range.loop, List.flatMap_cons, List.flatMap_nil,
    List.append_nil, mstoreAll_append]
  rfl

theorem quartet_run (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat)
    (S : List Nat) (mem : Nat → Nat) :
    run cd (quartetOps true st m K A) (.running ⟨S, mem⟩) =
      .running ⟨hdrStack cd m K ++ S, mstoreAll mem (quartetStores cd st m K A)⟩ := by
  unfold quartetOps
  rw [run_append, hdr_run, rows_run]

theorem quartet_run_dup (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat)
    (m' : Nat) (K' : Nat × Nat × Nat) (S : List Nat) (mem : Nat → Nat) :
    run cd (quartetOps false st m K A) (.running ⟨hdrStack cd m' K' ++ S, mem⟩) =
      .running ⟨hdrStack cd m K ++ (hdrStack cd m' K' ++ S), mstoreAll mem (quartetStores cd st m K A)⟩ := by
  unfold quartetOps
  rw [run_append, hdr_run_dup, rows_run]

def allStores (cd : Nat → UInt8) (st : Nat) (L : List Nat) (KK : Nat → Nat × Nat × Nat)
    (AA : Nat → Nat → Nat → Nat) : List (Nat × Nat) :=
  L.flatMap fun m => quartetStores cd st m (KK m) (AA m)

theorem quartets_run_dup (cd : Nat → UInt8) (st : Nat) (L : List Nat) (KK : Nat → Nat × Nat × Nat)
    (AA : Nat → Nat → Nat → Nat) (m' : Nat) (K' : Nat × Nat × Nat) (S : List Nat) (mem : Nat → Nat) :
    ∃ S', run cd (quartetsOps st KK AA false L) (.running ⟨hdrStack cd m' K' ++ S, mem⟩) =
      .running ⟨S', mstoreAll mem (allStores cd st L KK AA)⟩ := by
  induction L generalizing m' K' S mem with
  | nil => exact ⟨_, rfl⟩
  | cons p L ih =>
    rw [quartetsOps, run_append, quartet_run_dup]
    obtain ⟨S', h⟩ := ih p (KK p) (hdrStack cd m' K' ++ S) (mstoreAll mem (quartetStores cd st p (KK p) (AA p)))
    refine ⟨S', ?_⟩
    rw [h]
    simp only [allStores, List.flatMap_cons, mstoreAll_append]

theorem quartets_run (cd : Nat → UInt8) (st : Nat) (L : List Nat) (KK : Nat → Nat × Nat × Nat)
    (AA : Nat → Nat → Nat → Nat) (S : List Nat) (mem : Nat → Nat) :
    ∃ S', run cd (quartetsOps st KK AA true L) (.running ⟨S, mem⟩) =
      .running ⟨S', mstoreAll mem (allStores cd st L KK AA)⟩ := by
  cases L with
  | nil => exact ⟨S, rfl⟩
  | cons p L =>
    rw [quartetsOps, run_append, quartet_run]
    obtain ⟨S', h⟩ := quartets_run_dup cd st L KK AA p (KK p) S (mstoreAll mem (quartetStores cd st p (KK p) (AA p)))
    refine ⟨S', ?_⟩
    rw [h]
    simp only [allStores, List.flatMap_cons, mstoreAll_append]

def slabMem (cd : Nat → UInt8) (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) :
    Nat → Nat :=
  mstoreAll (fun _ => 0) (allStores cd st (List.range nq) KK AA)

def outSize (nq st : Nat) : Nat := st*3 + 32*nq

/-- Returned bytes: [32, 32 + outSize) of the final memory. -/
def slabOut (cd : Nat → UInt8) (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) :
    List Nat :=
  (List.range (outSize nq st)).map fun i => slabMem cd nq st KK AA (32 + i)

theorem slab_run (cd : Nat → UInt8) (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) :
    run cd (slabProg nq st KK AA) (.running ⟨[], fun _ => 0⟩) = .returned (slabOut cd nq st KK AA) := by
  unfold slabProg
  rw [run_append]
  obtain ⟨S', h⟩ := quartets_run cd st (List.range nq) KK AA [] (fun _ => 0)
  rw [h]
  rfl

/-! Decoding. -/

/-- Bounds of the immediates. -/
structure Fits (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) : Prop where
  k0 : ∀ m, (KK m).1 < 256^27
  k2 : ∀ m, (KK m).2.1 < 256^27
  k3 : ∀ m, (KK m).2.2 < 256^27
  a : ∀ m r i, AA m r i < 256^29

theorem row_plain (b : Nat) (hb : b + 24 < 65536) (A : Nat → Nat) (ha : ∀ i, A i < 256^29) :
    ∀ op ∈ rowOps b A, Plain op := by
  have a0 := ha 0; have a1 := ha 1; have a2 := ha 2; have a3 := ha 3
  simp only [Nat.reducePow] at a0 a1 a2 a3
  simp only [rowOps, List.forall_mem_cons, List.not_mem_nil, false_implies, forall_const, implies_true,
    and_true, true_and, Plain, Nat.reducePow]
  omega

theorem hdr_plain (first : Bool) (m : Nat) (hm : m < 64) (K : Nat × Nat × Nat)
    (hk : K.1 < 256^27 ∧ K.2.1 < 256^27 ∧ K.2.2 < 256^27) : ∀ op ∈ hdrOps first m K, Plain op := by
  obtain ⟨k1, k2, k3⟩ := hk
  simp only [Nat.reducePow] at k1 k2 k3
  cases first <;>
    simp only [hdrOps, if_true, Bool.false_eq_true, if_false, List.cons_append, List.nil_append,
      List.forall_mem_cons, List.not_mem_nil, false_implies, forall_const, implies_true, and_true, true_and,
      Plain, Nat.reducePow, MODQ, DOTQ, BIAS, FIXED] <;>
    omega

theorem quartet_plain (first : Bool) (nq st m : Nat) (hm : m < nq) (hnq : nq ≤ 64)
    (hst : st * 3 + 32 * nq + 56 < 65536) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat)
    (hk : K.1 < 256^27 ∧ K.2.1 < 256^27 ∧ K.2.2 < 256^27) (ha : ∀ r i, A r i < 256^29) :
    ∀ op ∈ quartetOps first st m K A, Plain op := by
  intro op hop
  unfold quartetOps rowsOps at hop
  simp only [List.mem_append] at hop
  have hb (r : Nat) (hr : r < 4) : outAt st r m + 24 < 65536 := by
    unfold outAt
    have : st * r ≤ st * 3 := Nat.mul_le_mul_left _ (by omega)
    omega
  rcases hop with h | (((h | h) | h) | h)
  · exact hdr_plain first m (by omega) K hk op h
  · exact row_plain _ (hb 0 (by decide)) _ (ha 0) op h
  · exact row_plain _ (hb 1 (by decide)) _ (ha 1) op h
  · exact row_plain _ (hb 2 (by decide)) _ (ha 2) op h
  · exact row_plain _ (hb 3 (by decide)) _ (ha 3) op h

theorem mem_quartetsOps (st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) (op : Op) :
    ∀ (first : Bool) (L : List Nat), op ∈ quartetsOps st KK AA first L →
      ∃ f m, m ∈ L ∧ op ∈ quartetOps f st m (KK m) (AA m) := by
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

theorem slab_plain (nq st : Nat) (hnq : nq ≤ 64) (hst : st * 3 + 32 * nq + 56 < 65536)
    (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) (hf : Fits KK AA) :
    ∀ op ∈ slabProg nq st KK AA, Plain op := by
  intro op hop
  unfold slabProg at hop
  rcases List.mem_append.mp hop with h | h
  · obtain ⟨f, m, hm, h⟩ := mem_quartetsOps st KK AA op true (List.range nq) h
    exact quartet_plain f nq st m (List.mem_range.mp hm) hnq hst _ _
      ⟨hf.k0 _, hf.k2 _, hf.k3 _⟩ (fun r i => hf.a _ r i) op h
  · have hft : ∀ op ∈ footer nq st, Plain op := by
      simp only [footer, List.forall_mem_cons, List.not_mem_nil, false_implies, forall_const, implies_true,
        and_true, true_and, Plain, Nat.reducePow]
      omega
    exact hft op h

/-- Execution of a deployed key contract: the slab code, then any directory bytes. -/
theorem slab_exec (nq st : Nat) (hnq : nq ≤ 64) (hst : st * 3 + 32 * nq + 56 < 65536)
    (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) (hf : Fits KK AA) (cd : Nat → UInt8)
    (rest : List UInt8) :
    exec (slabImage nq st KK AA ++ rest) cd = .returned (slabOut cd nq st KK AA) :=
  exec_assemble _ rest cd _ (slab_plain nq st hnq hst KK AA hf) (slab_run cd nq st KK AA)

/-! The committed templates. -/

def zK : Nat → Nat × Nat × Nat := fun _ => (0, 0, 0)
def zH : Nat → Nat → Nat → Nat := fun _ _ _ => 0

def qBytes (first : Bool) (st m : Nat) : List Nat :=
  (assemble (quartetOps first st m (0, 0, 0) (zH 0))).map UInt8.toNat

def blocksOf (st : Nat) : Bool → List Nat → List (List Nat)
  | _, [] => []
  | first, m :: L => qBytes first st m :: blocksOf st false L

def sOK (nq st : Nat) (blocks : List (List Nat)) (foot : List Nat) : Bool :=
  (blocksOf st true (List.range nq) == blocks) && ((assemble (footer nq st)).map UInt8.toNat == foot)

theorem quartets_bytes (st : Nat) (first : Bool) (L : List Nat) :
    (assemble (quartetsOps st zK zH first L)).map UInt8.toNat = (blocksOf st first L).flatten := by
  induction L generalizing first with
  | nil => rfl
  | cons p L ih =>
    rw [quartetsOps, assemble_append, List.map_append, ih false, blocksOf, List.flatten_cons]
    rfl

theorem template_eq (nq st : Nat) (blocks : List (List Nat)) (foot : List Nat) (h : sOK nq st blocks foot = true) :
    (slabImage nq st zK zH).map UInt8.toNat = blocks.flatten ++ foot := by
  simp only [sOK, Bool.and_eq_true, beq_iff_eq] at h
  obtain ⟨hb, hf⟩ := h
  unfold slabImage slabProg
  rw [assemble_append, List.map_append, quartets_bytes, hb, hf]

set_option maxRecDepth 100000 in
theorem sOK_22 : sOK 22 736 blocks_22_736 footer_22_736 = true := by decide +kernel
set_option maxRecDepth 100000 in
theorem sOK_21 : sOK 21 704 blocks_21_704 footer_21_704 = true := by decide +kernel
set_option maxRecDepth 100000 in
theorem sOK_64 : sOK 64 2080 blocks_64_2080 footer_64_2080 = true := by decide +kernel

/-- The programs with zero immediates are the committed templates (checked
    against slab/slab44.json by tools/l5_slab_gen.py). -/
theorem template_22 : (slabImage 22 736 zK zH).map UInt8.toNat = blocks_22_736.flatten ++ footer_22_736 :=
  template_eq _ _ _ _ sOK_22
theorem template_21 : (slabImage 21 704 zK zH).map UInt8.toNat = blocks_21_704.flatten ++ footer_21_704 :=
  template_eq _ _ _ _ sOK_21
theorem template_64 : (slabImage 64 2080 zK zH).map UInt8.toNat = blocks_64_2080.flatten ++ footer_64_2080 :=
  template_eq _ _ _ _ sOK_64

end MLDSA.KS.S44
