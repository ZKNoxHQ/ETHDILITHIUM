/- SPDX-License-Identifier: MIT
   Closed forms of the first six stages of Noble's forward NTT, the stages
   computed by the forward kernel: definitions and kernel checks. The six
   stages act on the 64 words (four positions each) in the same way in every
   lane, so the coefficients are tabulated per word, packed (Pack.lean). -/
import MLDSA.KS.Forward
import MLDSA.KS.Inv.Noble0
import MLDSA.KS.Fwd.Pack

namespace MLDSA.KS.Fwd
open MLDSA MLDSA.KS MLDSA.KS.Inv

/-- The butterfly of forward stage s that touches position k. -/
def fbfly (s k : Nat) : Butterfly :=
  let half := 2 ^ (7 - s)
  let w := zeta (2 ^ s + k / (2 * half))
  if k % (2 * half) < half then ⟨k, k + half, w, false⟩ else ⟨k - half, k, w, false⟩

def fstageOK (s : Nat) : Bool := (List.range 256).all fun k =>
  decide (fbfly s k ∈ fwdStage s) && (fbfly s k).i % 4 == k % 4 && (fbfly s k).j % 4 == k % 4

def fstageF (s : Nat) (f : Nat → Int) (k : Nat) : Int :=
  if k < 256 then
    if k % (2 * 2 ^ (7 - s)) < 2 ^ (7 - s) then f (fbfly s k).i + f (fbfly s k).j * ((fbfly s k).twiddle : Int)
    else f (fbfly s k).i - f (fbfly s k).j * ((fbfly s k).twiddle : Int)
  else 0

def fcompF (f : Nat → Int) : Nat → Int :=
  fstageF 5 (fstageF 4 (fstageF 3 (fstageF 2 (fstageF 1 (fstageF 0 f)))))

/-! The same butterflies on words. -/

def gI (s n : Nat) : Nat := if n % (2 * 2 ^ (5 - s)) < 2 ^ (5 - s) then n else n - 2 ^ (5 - s)
def gJ (s n : Nat) : Nat := if n % (2 * 2 ^ (5 - s)) < 2 ^ (5 - s) then n + 2 ^ (5 - s) else n
def gW (s n : Nat) : Nat := zeta (2 ^ s + n / (2 * 2 ^ (5 - s)))
def gPlus (s n : Nat) : Bool := decide (n % (2 * 2 ^ (5 - s)) < 2 ^ (5 - s))

def glinkOK (s : Nat) : Bool := (List.range 256).all fun k =>
  (fbfly s k).i / 4 == gI s (k / 4) && (fbfly s k).j / 4 == gJ s (k / 4) &&
  (fbfly s k).twiddle == gW s (k / 4) &&
  (decide (k % (2 * 2 ^ (7 - s)) < 2 ^ (7 - s)) == gPlus s (k / 4)) &&
  decide (gW s (k / 4) ≤ 8380417) && decide ((fbfly s k).i < 256) && decide ((fbfly s k).j < 256)

def gstep (s : Nat) (T : List Nat) (n : Nat) : Nat :=
  if gPlus s n then T.getD (gI s n) 0 + gW s n * T.getD (gJ s n) 0
  else T.getD (gI s n) 0 + (8380417 - gW s n) * T.getD (gJ s n) 0

/-- Packed coefficients of the 64 words after s stages. -/
def gtab : Nat → List Nat
  | 0 => (List.range 64).map (PB ^ ·)
  | s + 1 => (List.range 64).map (gstep s (gtab s))

def gbound : Nat → Nat
  | 0 => 1
  | s + 1 => gbound s + 8380417 * gbound s

set_option maxRecDepth 100000 in
theorem fstageOK_true : [0, 1, 2, 3, 4, 5].all fstageOK = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem glinkOK_true : [0, 1, 2, 3, 4, 5].all glinkOK = true := by decide +kernel

theorem gbound6 : gbound 6 < PB := by decide +kernel

set_option maxRecDepth 100000 in
theorem fwf0 : WellFormedF (fwdStage 0) := by unfold WellFormedF; decide +kernel
set_option maxRecDepth 100000 in
theorem fwf1 : WellFormedF (fwdStage 1) := by unfold WellFormedF; decide +kernel
set_option maxRecDepth 100000 in
theorem fwf2 : WellFormedF (fwdStage 2) := by unfold WellFormedF; decide +kernel
set_option maxRecDepth 100000 in
theorem fwf3 : WellFormedF (fwdStage 3) := by unfold WellFormedF; decide +kernel
set_option maxRecDepth 100000 in
theorem fwf4 : WellFormedF (fwdStage 4) := by unfold WellFormedF; decide +kernel
set_option maxRecDepth 100000 in
theorem fwf5 : WellFormedF (fwdStage 5) := by unfold WellFormedF; decide +kernel

end MLDSA.KS.Fwd
