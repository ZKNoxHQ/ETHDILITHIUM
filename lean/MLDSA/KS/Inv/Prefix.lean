/- SPDX-License-Identifier: MIT
   Header, six octets, blocks 1 and 0: execution from the empty state, for
   calldata holding the 64 row windows. -/
import MLDSA.KS.Inv.Prog
import MLDSA.KS.Inv.Blk10

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-- Calldata layout: window n at 24 + 32n holds four canonical lanes. -/
structure CdIn (cd : Nat → UInt8) (y : Nat → Nat → Nat) : Prop where
  lt : ∀ n l, y n l < 8380417
  win : ∀ n, n < 64 → cdword cd (24 + 32*n) = pk (y n 0) (y n 1) (y n 2) (y n 3)

/-- Inputs of block j: window 8j + k, lane l. -/
def xb (y : Nat → Nat → Nat) (j : Nat) (k l : Nat) : Nat := y (8*j + k) l

set_option maxRecDepth 100000 in
theorem hdr_stack (cd : Nat → UInt8) (m : Nat → Nat) :
    (hdrOut cd m (fun i => hdrK.getD i 0)).1 = regStack L16 MX L6 LO HI SC [] := by
  unfold hdrOut
  dsimp only
  unfold regStack L16 L6 LO HI SC MX pk q
  decide

def octOK : Bool := (List.range 6).all fun i => (List.range 13).all fun k =>
  octKf i k == factor (octRf i k) && decide (octRf i k < 8380417)

set_option maxRecDepth 100000 in
theorem octOK_true : octOK = true := by decide +kernel

theorem oct_consts : ∀ i, i < 6 → ∀ k, k < 13 → octKf i k = factor (octRf i k) ∧ octRf i k < 8380417 := by
  intro i hi k hk
  have h := List.all_eq_true.mp (List.all_eq_true.mp octOK_true i (List.mem_range.mpr hi)) k (List.mem_range.mpr hk)
  simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at h
  exact h

set_option maxRecDepth 100000 in
theorem oct_base : ∀ i, i < 6 → octB i = 24 + 256 * (7 - i) := by decide

def blk10OK : Bool := (List.range 26).all fun i =>
  blk10K.getD i 0 == factor (blk10Rf i) && decide (blk10Rf i < 8380417)

set_option maxRecDepth 100000 in
theorem blk10OK_true : blk10OK = true := by decide +kernel

theorem blk10_consts : ∀ i, i < 26 → blk10K.getD i 0 = factor (blk10Rf i) ∧ blk10Rf i < 8380417 := by
  intro i hi
  have h := List.all_eq_true.mp blk10OK_true i (List.mem_range.mpr hi)
  simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at h
  exact h

/-- Stores of octet i on its inputs. -/
def octSt (y : Nat → Nat → Nat) (i : Nat) : List (Nat × Nat) :=
  octOut (octB i) (octRf i) (xb y (7 - i))

theorem oct_step (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (i : Nat) (hi : i < 6)
    (S : List Nat) (m : Nat → Nat) :
    run cd (octOps (octB i) (octKf i)) (.running ⟨regStack L16 MX L6 LO HI SC S, m⟩) =
      .running ⟨regStack L16 MX L6 LO HI SC S, mstoreAll m (octSt y i)⟩ := by
  have hs := oct_spec cd (octB i) (octKf i) (octRf i) (xb y (7 - i))
    (fun k hk => (oct_consts i hi k hk).1) (fun k hk => (oct_consts i hi k hk).2) (fun k l => h.lt _ _)
    (fun k hk => by
      rw [oct_base i hi, show 24 + 256 * (7 - i) + 32 * k = 24 + 32 * (8 * (7 - i) + k) by omega]
      exact h.win _ (by omega))
  rw [oct_run, hs]
  rfl

/-- Memory after the six octets. -/
def memOct (y : Nat → Nat → Nat) (m0 : Nat → Nat) : Nat → Nat :=
  mstoreAll m0 (octSt y 0 ++ octSt y 1 ++ octSt y 2 ++ octSt y 3 ++ octSt y 4 ++ octSt y 5)

theorem blk10_step (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (m : Nat → Nat) :
    run cd (blk10Ops (fun i => blk10K.getD i 0)) (.running ⟨regStack L16 MX L6 LO HI SC [], m⟩) =
      .running ⟨blk10Stack blk10Rf y, mstoreAll m (blk10Stores blk10Rf y)⟩ := by
  have e := blk10_run cd m (fun i => blk10K.getD i 0) L16 MX L6 LO HI SC []
  rw [blk10_spec cd m _ blk10Rf y (fun k hk => (blk10_consts k hk).1) (fun k hk => (blk10_consts k hk).2)
    (fun k l => h.lt _ _) (fun k hk => h.win k (by omega)), List.append_nil] at e
  exact e

/-- Header, octets and blocks 1 and 0. -/
def preOps : List Op :=
  hdrOps (fun i => hdrK.getD i 0) ++
  octOps (octB 0) (octKf 0) ++ octOps (octB 1) (octKf 1) ++ octOps (octB 2) (octKf 2) ++
  octOps (octB 3) (octKf 3) ++ octOps (octB 4) (octKf 4) ++ octOps (octB 5) (octKf 5) ++
  blk10Ops (fun i => blk10K.getD i 0)

theorem pre_run (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (m0 : Nat → Nat) :
    run cd preOps (.running ⟨[], m0⟩) =
      .running ⟨blk10Stack blk10Rf y, mstoreAll (memOct y m0) (blk10Stores blk10Rf y)⟩ := by
  unfold preOps
  simp only [run_append]
  rw [hdr_run, List.append_nil]
  have hs := hdr_stack cd m0
  rw [hs]
  show run cd _ (run cd _ (run cd _ (run cd _ (run cd _ (run cd _ (run cd _
    (.running ⟨regStack L16 MX L6 LO HI SC [], m0⟩))))))) = _
  rw [oct_step cd y h 0 (by decide), oct_step cd y h 1 (by decide), oct_step cd y h 2 (by decide),
    oct_step cd y h 3 (by decide), oct_step cd y h 4 (by decide), oct_step cd y h 5 (by decide), blk10_step cd y h]
  unfold memOct
  simp only [mstoreAll_append]

end MLDSA.KS.Inv
