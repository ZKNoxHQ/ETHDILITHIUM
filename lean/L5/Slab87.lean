/- SPDX-License-Identifier: MIT
   The bytecode of the ML-DSA-87 key contracts (slab/gen4487.py `slab(87, nq,
   stride)`, slab 1.4.0; DFQ87X2: six contracts of 11, 11, 11, 11, 10 and 10
   quartets, rows 384 bytes apart; DFQ87G2: three contracts of 22, 21 and 21
   quartets, rows 736 or 704 bytes apart).

   A contract evaluates its nq quartets for the eight matrix rows. A
   coefficient has two Z words (group 0: responses 0 to 3, group 1:
   responses 4 to 6 and the challenge), each loaded seven bytes late from the
   two blocks of the terminal output, 8,192 bytes apart (Z word of
   coefficient i of quartet m at 128m + 64, 0, 96, 32, + 8192g). Quartet m
   keeps fifteen values on the stack (the eight Z words, k3, the bias,
   k1 = 2^192, k2, the mask of the high dot product at bit 203, k0 and the
   modulus q·2^192); for each row the dot product of a coefficient is the sum
   of the products of its two Z words by two key words; then the outputs are
   those of the 44 contracts. The first quartet pushes the four shared
   constants, the others copy them with DUP15. The key immediates are
   parameters: KK m (k0, k2, k3) and AA m r i g (key word of coefficient i,
   group g, in row r, shifted by 4 or by 0). `template_eq` checks the program
   with zero immediates against the committed templates of slab/slab87.json. -/
import MLDSA.KS.Q.SlabCode
import MLDSA.KS.Q.Terminal
import L5.SData87

set_option autoImplicit false

namespace MLDSA.KS.S87
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Slab (MODQ rowStores plainB plain_of assemble_append)

/-- (q · 2^26)(1 + 2^203), added before the lane difference. -/
def BIAS : Nat := 7229939051791442025475326802384505351394245662403654297931932533405192814592
/-- 49 bits at bit 203: the high dot product of a pair. -/
def DOT : Nat := 7237005577332249358468832491120789905132635312301715074842148738151888191488
/-- Multiplier of output 1: 2^192. -/
def FIXED : Nat := 6277101735386680763835789423207666416102355444464034512896

theorem bias_eq : BIAS = (8380417 * 2^26) * (1 + 2^203) := by decide
theorem dot_eq : DOT = 2^203 * (2^49 - 1) := by decide
theorem fixed_eq : FIXED = 2^192 := by decide

/-- Offset of the output word of quartet m in row r, rows st bytes apart. -/
def outAt (st r m : Nat) : Nat := st*r + 32*m + 32

/-- One row: two pair words, then the four outputs stored at b, b+8, b+16, b+24.
    A i g is the key word of coefficient i, group g. -/
def rowOps (b : Nat) (A : Nat → Nat → Nat) : List Op :=
  [.dup 15,
   .push 22 (A 3 0), .dup 9, .mul, .push 22 (A 3 1), .dup 11, .mul, .add, .dup 15, .and,
   .push 22 (A 1 0), .dup 6, .mul, .push 22 (A 1 1), .dup 8, .mul, .add, .push 1 207, .shr, .add,
   .push 22 (A 2 0), .dup 8, .mul, .push 22 (A 2 1), .dup 10, .mul, .add, .dup 16, .and,
   .push 22 (A 0 0), .dup 5, .mul, .push 22 (A 0 1), .dup 7, .mul, .add, .push 1 207, .shr, .add,
   .dup 3, .dup 3, .dup 3, .dup 16, .add, .sub,
   .dup 2, .dup 2, .dup 16, .mulmod, .push 2 b, .mstore,
   .dup 16, .mulmod, .push 2 (b + 8), .mstore,
   .add,
   .dup 2, .dup 2, .dup 16, .mulmod, .push 2 (b + 16), .mstore,
   .dup 16, .mulmod, .push 2 (b + 24), .mstore]

/-- Calldata offset of the Z word of coefficient i, group g, of quartet m: seven bytes late. -/
def zAt (m i g : Nat) : Nat := 128*m + QTerm.zOff i + 8192*g + 7

/-- The fifteen shared values of quartet m; the first quartet pushes the
    constants, the others copy them from the quartet below (depth 15). -/
def hdrOps (first : Bool) (m : Nat) (K : Nat × Nat × Nat) : List Op :=
  (if first then [.push 27 MODQ] else [.dup 15]) ++ [.push 27 K.1] ++
  (if first then [.push 32 DOT] else [.dup 15]) ++ [.push 27 K.2.1] ++
  (if first then [.push 25 FIXED, .push 32 BIAS] else [.dup 15, .dup 15]) ++
  [.push 27 K.2.2, .push 2 (128*m + 32 + 8192 + 7), .cdl, .push 2 (128*m + 32 + 7), .cdl,
   .push 2 (128*m + 96 + 8192 + 7), .cdl, .push 2 (128*m + 96 + 7), .cdl,
   .push 2 (128*m + 8192 + 7), .cdl, .push 2 (128*m + 7), .cdl,
   .push 2 (128*m + 64 + 8192 + 7), .cdl, .push 2 (128*m + 64 + 7), .cdl]

def rowsOps (st m : Nat) (A : Nat → Nat → Nat → Nat) : List Op :=
  rowOps (outAt st 0 m) (A 0) ++ rowOps (outAt st 1 m) (A 1) ++ rowOps (outAt st 2 m) (A 2) ++
  rowOps (outAt st 3 m) (A 3) ++ rowOps (outAt st 4 m) (A 4) ++ rowOps (outAt st 5 m) (A 5) ++
  rowOps (outAt st 6 m) (A 6) ++ rowOps (outAt st 7 m) (A 7)

def quartetOps (first : Bool) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat → Nat) : List Op :=
  hdrOps first m K ++ rowsOps st m A

def footer (nq st : Nat) : List Op := [.push 2 (st*7 + 32*nq), .push 1 32, .ret]

/-- Quartets in program order; only the first one pushes its constants. -/
def quartetsOps (st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) :
    Bool → List Nat → List Op
  | _, [] => []
  | first, m :: L => quartetOps first st m (KK m) (AA m) ++ quartetsOps st KK AA false L

/-- KK m and AA m r i g are the immediates of quartet m of the contract. -/
def slabProg (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) : List Op :=
  quartetsOps st KK AA true (List.range nq) ++ footer nq st

def slabImage (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) : List UInt8 :=
  assemble (slabProg nq st KK AA)

/-! Semantics of one row. Z i g is the Z word of coefficient i, group g, K the multipliers of outputs 0, 2 and 3. -/

/-- A pair word: the low dot product at bit 0, the high one at bit 203. -/
def pairW (xdot : Nat) (aLo aHi zLo zHi : Nat → Nat) : Nat :=
  wadd (wshr 207 (wadd (wmul (zLo 1) (aLo 1)) (wmul (zLo 0) (aLo 0))))
    (wand xdot (wadd (wmul (zHi 1) (aHi 1)) (wmul (zHi 0) (aHi 0))))

/-- The four stored words of a row: outputs 0, 1, 2, 3. -/
def rowWide (K : Nat × Nat × Nat) (A Z : Nat → Nat → Nat) (xm xdot xbias xk1 : Nat) : Nat × Nat × Nat × Nat :=
  let p1 := pairW xdot (A 1) (A 3) (Z 1) (Z 3)
  let p0 := pairW xdot (A 0) (A 2) (Z 0) (Z 2)
  let d := wsub (wadd xbias p0) p1
  let s := wadd p0 p1
  (wmulmod K.1 s xm, wmulmod xk1 d xm, wmulmod K.2.1 s xm, wmulmod K.2.2 d xm)

/-- The four outputs of a row: the residues, above bit 192 of the stored words. -/
def rowVals (K : Nat × Nat × Nat) (A Z : Nat → Nat → Nat) : Nat × Nat × Nat × Nat :=
  let w := rowWide K A Z MODQ DOT BIAS FIXED
  (w.1 / 2^192, w.2.1 / 2^192, w.2.2.1 / 2^192, w.2.2.2 / 2^192)

/-- The eight Z words, coefficient i and group g. -/
def zw8 (z00 z01 z10 z11 z20 z21 z30 z31 : Nat) : Nat → Nat → Nat :=
  fun i g => [z00, z01, z10, z11, z20, z21, z30, z31].getD (2*i + g) 0

set_option maxRecDepth 10000 in
theorem row_run (cd : Nat → UInt8) (b : Nat) (A : Nat → Nat → Nat)
    (z00 z01 z10 z11 z20 z21 z30 z31 k3 xbias xk1 k2 xdot k0 xm : Nat) (S : List Nat) (m : Nat → Nat) :
    run cd (rowOps b A)
      (.running ⟨z00 :: z01 :: z10 :: z11 :: z20 :: z21 :: z30 :: z31 :: k3 :: xbias :: xk1 :: k2 :: xdot ::
        k0 :: xm :: S, m⟩) =
    .running ⟨z00 :: z01 :: z10 :: z11 :: z20 :: z21 :: z30 :: z31 :: k3 :: xbias :: xk1 :: k2 :: xdot ::
        k0 :: xm :: S,
      mstoreAll m (rowStores b (rowWide (k0, k2, k3) A (zw8 z00 z01 z10 z11 z20 z21 z30 z31) xm xdot xbias xk1))⟩ :=
  rfl

/-- Words read by quartet m. -/
def zIn (cd : Nat → UInt8) (m : Nat) : Nat → Nat → Nat :=
  zw8 (cdword cd (zAt m 0 0)) (cdword cd (zAt m 0 1)) (cdword cd (zAt m 1 0)) (cdword cd (zAt m 1 1))
    (cdword cd (zAt m 2 0)) (cdword cd (zAt m 2 1)) (cdword cd (zAt m 3 0)) (cdword cd (zAt m 3 1))

def hdrStack (cd : Nat → UInt8) (m : Nat) (K : Nat × Nat × Nat) : List Nat :=
  [cdword cd (zAt m 0 0), cdword cd (zAt m 0 1), cdword cd (zAt m 1 0), cdword cd (zAt m 1 1),
   cdword cd (zAt m 2 0), cdword cd (zAt m 2 1), cdword cd (zAt m 3 0), cdword cd (zAt m 3 1),
   K.2.2, BIAS, FIXED, K.2.1, DOT, K.1, MODQ]

/-- Stores of quartet m, rows in program order. -/
def quartetStores (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat → Nat) :
    List (Nat × Nat) :=
  (List.range 8).flatMap fun r => rowStores (outAt st r m) (rowWide K (A r) (zIn cd m) MODQ DOT BIAS FIXED)

theorem hdr_run (cd : Nat → UInt8) (m : Nat) (K : Nat × Nat × Nat) (S : List Nat) (mem : Nat → Nat) :
    run cd (hdrOps true m K) (.running ⟨S, mem⟩) = .running ⟨hdrStack cd m K ++ S, mem⟩ := rfl

theorem hdr_run_dup (cd : Nat → UInt8) (m : Nat) (K : Nat × Nat × Nat) (m' : Nat) (K' : Nat × Nat × Nat)
    (S : List Nat) (mem : Nat → Nat) :
    run cd (hdrOps false m K) (.running ⟨hdrStack cd m' K' ++ S, mem⟩) =
      .running ⟨hdrStack cd m K ++ (hdrStack cd m' K' ++ S), mem⟩ := rfl

theorem rows_run (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat → Nat)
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

theorem quartet_run (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat → Nat)
    (S : List Nat) (mem : Nat → Nat) :
    run cd (quartetOps true st m K A) (.running ⟨S, mem⟩) =
      .running ⟨hdrStack cd m K ++ S, mstoreAll mem (quartetStores cd st m K A)⟩ := by
  unfold quartetOps
  rw [run_append, hdr_run, rows_run]

theorem quartet_run_dup (cd : Nat → UInt8) (st m : Nat) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat → Nat)
    (m' : Nat) (K' : Nat × Nat × Nat) (S : List Nat) (mem : Nat → Nat) :
    run cd (quartetOps false st m K A) (.running ⟨hdrStack cd m' K' ++ S, mem⟩) =
      .running ⟨hdrStack cd m K ++ (hdrStack cd m' K' ++ S), mstoreAll mem (quartetStores cd st m K A)⟩ := by
  unfold quartetOps
  rw [run_append, hdr_run_dup, rows_run]

def allStores (cd : Nat → UInt8) (st : Nat) (L : List Nat) (KK : Nat → Nat × Nat × Nat)
    (AA : Nat → Nat → Nat → Nat → Nat) : List (Nat × Nat) :=
  L.flatMap fun m => quartetStores cd st m (KK m) (AA m)

theorem quartets_run_dup (cd : Nat → UInt8) (st : Nat) (L : List Nat) (KK : Nat → Nat × Nat × Nat)
    (AA : Nat → Nat → Nat → Nat → Nat) (m' : Nat) (K' : Nat × Nat × Nat) (S : List Nat) (mem : Nat → Nat) :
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
    (AA : Nat → Nat → Nat → Nat → Nat) (S : List Nat) (mem : Nat → Nat) :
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

def slabMem (cd : Nat → UInt8) (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) :
    Nat → Nat :=
  mstoreAll (fun _ => 0) (allStores cd st (List.range nq) KK AA)

def outSize (nq st : Nat) : Nat := st*7 + 32*nq

/-- Returned bytes: [32, 32 + outSize) of the final memory. -/
def slabOut (cd : Nat → UInt8) (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) :
    List Nat :=
  (List.range (outSize nq st)).map fun i => slabMem cd nq st KK AA (32 + i)

theorem slab_run (cd : Nat → UInt8) (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) :
    run cd (slabProg nq st KK AA) (.running ⟨[], fun _ => 0⟩) = .returned (slabOut cd nq st KK AA) := by
  unfold slabProg
  rw [run_append]
  obtain ⟨S', h⟩ := quartets_run cd st (List.range nq) KK AA [] (fun _ => 0)
  rw [h]
  rfl

/-! Decoding. -/

/-- Bounds of the immediates. -/
structure Fits (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) : Prop where
  k0 : ∀ m, (KK m).1 < 256^27
  k2 : ∀ m, (KK m).2.1 < 256^27
  k3 : ∀ m, (KK m).2.2 < 256^27
  a : ∀ m r i g, AA m r i g < 256^22

theorem row_plain (b : Nat) (hb : b + 24 < 65536) (A : Nat → Nat → Nat) (ha : ∀ i g, A i g < 256^22) :
    ∀ op ∈ rowOps b A, Plain op := by
  have a0 := ha 0 0; have a1 := ha 1 0; have a2 := ha 2 0; have a3 := ha 3 0
  have a4 := ha 0 1; have a5 := ha 1 1; have a6 := ha 2 1; have a7 := ha 3 1
  simp only [Nat.reducePow] at a0 a1 a2 a3 a4 a5 a6 a7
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
      Plain, Nat.reducePow, MODQ, DOT, BIAS, FIXED] <;>
    omega

theorem quartet_plain (first : Bool) (nq st m : Nat) (hm : m < nq) (hnq : nq ≤ 64)
    (hst : st * 7 + 32 * nq + 56 < 65536) (K : Nat × Nat × Nat) (A : Nat → Nat → Nat → Nat)
    (hk : K.1 < 256^27 ∧ K.2.1 < 256^27 ∧ K.2.2 < 256^27) (ha : ∀ r i g, A r i g < 256^22) :
    ∀ op ∈ quartetOps first st m K A, Plain op := by
  intro op hop
  unfold quartetOps rowsOps at hop
  simp only [List.mem_append] at hop
  have hb (r : Nat) (hr : r < 8) : outAt st r m + 24 < 65536 := by
    unfold outAt
    have : st * r ≤ st * 7 := Nat.mul_le_mul_left _ (by omega)
    omega
  rcases hop with h | (((((((h | h) | h) | h) | h) | h) | h) | h)
  · exact hdr_plain first m (by omega) K hk op h
  · exact row_plain _ (hb 0 (by decide)) _ (ha 0) op h
  · exact row_plain _ (hb 1 (by decide)) _ (ha 1) op h
  · exact row_plain _ (hb 2 (by decide)) _ (ha 2) op h
  · exact row_plain _ (hb 3 (by decide)) _ (ha 3) op h
  · exact row_plain _ (hb 4 (by decide)) _ (ha 4) op h
  · exact row_plain _ (hb 5 (by decide)) _ (ha 5) op h
  · exact row_plain _ (hb 6 (by decide)) _ (ha 6) op h
  · exact row_plain _ (hb 7 (by decide)) _ (ha 7) op h

theorem mem_quartetsOps (st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) (op : Op) :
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

theorem slab_plain (nq st : Nat) (hnq : nq ≤ 64) (hst : st * 7 + 32 * nq + 56 < 65536)
    (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) (hf : Fits KK AA) :
    ∀ op ∈ slabProg nq st KK AA, Plain op := by
  intro op hop
  unfold slabProg at hop
  rcases List.mem_append.mp hop with h | h
  · obtain ⟨f, m, hm, h⟩ := mem_quartetsOps st KK AA op true (List.range nq) h
    exact quartet_plain f nq st m (List.mem_range.mp hm) hnq hst _ _
      ⟨hf.k0 _, hf.k2 _, hf.k3 _⟩ (fun r i g => hf.a _ r i g) op h
  · have hft : ∀ op ∈ footer nq st, Plain op := by
      simp only [footer, List.forall_mem_cons, List.not_mem_nil, false_implies, forall_const, implies_true,
        and_true, true_and, Plain, Nat.reducePow]
      omega
    exact hft op h

/-- Execution of a deployed key contract: the slab code, then any directory bytes. -/
theorem slab_exec (nq st : Nat) (hnq : nq ≤ 64) (hst : st * 7 + 32 * nq + 56 < 65536)
    (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) (hf : Fits KK AA) (cd : Nat → UInt8)
    (rest : List UInt8) :
    exec (slabImage nq st KK AA ++ rest) cd = .returned (slabOut cd nq st KK AA) :=
  exec_assemble _ rest cd _ (slab_plain nq st hnq hst KK AA hf) (slab_run cd nq st KK AA)

/-! The committed templates. -/

def zK : Nat → Nat × Nat × Nat := fun _ => (0, 0, 0)
def zH : Nat → Nat → Nat → Nat → Nat := fun _ _ _ _ => 0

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
theorem sOK_11 : sOK 11 384 blocks_11_384 footer_11_384 = true := by decide +kernel
set_option maxRecDepth 100000 in
theorem sOK_10 : sOK 10 384 blocks_10_384 footer_10_384 = true := by decide +kernel
set_option maxRecDepth 100000 in
theorem sOK_22 : sOK 22 736 blocks_22_736 footer_22_736 = true := by decide +kernel
set_option maxRecDepth 100000 in
theorem sOK_21 : sOK 21 704 blocks_21_704 footer_21_704 = true := by decide +kernel

/-- The programs with zero immediates are the committed templates (checked
    against slab/slab87.json by tools/l5_slab_gen.py). -/
theorem template_11 : (slabImage 11 384 zK zH).map UInt8.toNat = blocks_11_384.flatten ++ footer_11_384 :=
  template_eq _ _ _ _ sOK_11
theorem template_10 : (slabImage 10 384 zK zH).map UInt8.toNat = blocks_10_384.flatten ++ footer_10_384 :=
  template_eq _ _ _ _ sOK_10
theorem template_22 : (slabImage 22 736 zK zH).map UInt8.toNat = blocks_22_736.flatten ++ footer_22_736 :=
  template_eq _ _ _ _ sOK_22
theorem template_21 : (slabImage 21 704 zK zH).map UInt8.toNat = blocks_21_704.flatten ++ footer_21_704 :=
  template_eq _ _ _ _ sOK_21

end MLDSA.KS.S87
