/- SPDX-License-Identifier: MIT
   L11: **ExpandA of a concrete ML-DSA-65 public key, in the kernel.**

   `expand_pkLit`: for every `c`, `expandNoble .l65 (fips 5 c) pkLit = some keyLit`, where `pkLit` is the public
   key of ACVP ML-DSA-65 sigVer test case 33 (`L11.Pk`) and `keyLit` is explicit: its 30 matrix entries are the
   literal arrays `L11.R{i}.A{j}` (`L11/Row/R{i}.lean`, five SHAKE128 blocks each), its six `t` rows the literal
   arrays `L11.T.T{i}` (`L11/T.lean`) and its `tr` the 64 bytes `L11.Tr.trLit` (`L11/Tr.lean`). Every Keccak-f call
   (150 for ExpandA, 15 for tr) is one `decide +kernel` evaluation; the streams are assembled by the general
   block lemmas of `L11.Sponge`. No native evaluation: the kernel checks every step. -/
import L11.Row.R0
import L11.Row.R1
import L11.Row.R2
import L11.Row.R3
import L11.Row.R4
import L11.Row.R5
import L11.T
import L11.Tr

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L11
open MLDSA

/-- The matrix entries of `pkLit`, row-major. -/
def entryLit : Nat → Nat → Array Nat
  | 0, 0 => R0.A0 | 0, 1 => R0.A1 | 0, 2 => R0.A2 | 0, 3 => R0.A3 | 0, 4 => R0.A4
  | 1, 0 => R1.A0 | 1, 1 => R1.A1 | 1, 2 => R1.A2 | 1, 3 => R1.A3 | 1, 4 => R1.A4
  | 2, 0 => R2.A0 | 2, 1 => R2.A1 | 2, 2 => R2.A2 | 2, 3 => R2.A3 | 2, 4 => R2.A4
  | 3, 0 => R3.A0 | 3, 1 => R3.A1 | 3, 2 => R3.A2 | 3, 3 => R3.A3 | 3, 4 => R3.A4
  | 4, 0 => R4.A0 | 4, 1 => R4.A1 | 4, 2 => R4.A2 | 4, 3 => R4.A3 | 4, 4 => R4.A4
  | 5, 0 => R5.A0 | 5, 1 => R5.A1 | 5, 2 => R5.A2 | 5, 3 => R5.A3 | 5, 4 => R5.A4
  | _, _ => #[]

/-- The expanded key of `pkLit`: matrix, t rows and tr, all literal. -/
def keyLit : Key where
  a := #[#[R0.A0, R0.A1, R0.A2, R0.A3, R0.A4], #[R1.A0, R1.A1, R1.A2, R1.A3, R1.A4],
    #[R2.A0, R2.A1, R2.A2, R2.A3, R2.A4], #[R3.A0, R3.A1, R3.A2, R3.A3, R3.A4],
    #[R4.A0, R4.A1, R4.A2, R4.A3, R4.A4], #[R5.A0, R5.A1, R5.A2, R5.A3, R5.A4]]
  t := #[T.T0, T.T1, T.T2, T.T3, T.T4, T.T5]
  tr := Tr.trLit

theorem entries (c : Nat) : ∀ i, i < Level.l65.k → ∀ j, j < Level.l65.l →
    expandBatched 56 (fips 5 c) (pkLit.take 32) i j = some (entryLit i j)
  | 0, _, 0, _ => R0.entry0 c | 0, _, 1, _ => R0.entry1 c | 0, _, 2, _ => R0.entry2 c
  | 0, _, 3, _ => R0.entry3 c | 0, _, 4, _ => R0.entry4 c
  | 1, _, 0, _ => R1.entry0 c | 1, _, 1, _ => R1.entry1 c | 1, _, 2, _ => R1.entry2 c
  | 1, _, 3, _ => R1.entry3 c | 1, _, 4, _ => R1.entry4 c
  | 2, _, 0, _ => R2.entry0 c | 2, _, 1, _ => R2.entry1 c | 2, _, 2, _ => R2.entry2 c
  | 2, _, 3, _ => R2.entry3 c | 2, _, 4, _ => R2.entry4 c
  | 3, _, 0, _ => R3.entry0 c | 3, _, 1, _ => R3.entry1 c | 3, _, 2, _ => R3.entry2 c
  | 3, _, 3, _ => R3.entry3 c | 3, _, 4, _ => R3.entry4 c
  | 4, _, 0, _ => R4.entry0 c | 4, _, 1, _ => R4.entry1 c | 4, _, 2, _ => R4.entry2 c
  | 4, _, 3, _ => R4.entry3 c | 4, _, 4, _ => R4.entry4 c
  | 5, _, 0, _ => R5.entry0 c | 5, _, 1, _ => R5.entry1 c | 5, _, 2, _ => R5.entry2 c
  | 5, _, 3, _ => R5.entry3 c | 5, _, 4, _ => R5.entry4 c
  | i + 6, hi, _, _ => absurd hi (by show ¬ (i + 6 < 6); omega)
  | _, _, j + 5, hj => absurd hj (by show ¬ (j + 5 < 5); omega)

/-- **ExpandA ends on `pkLit`, with five SHAKE128 blocks per entry, and returns `keyLit`** (for every budget `c`
    of the challenge stream, which ExpandA does not read). -/
theorem expand_pkLit (c : Nat) : expandNoble .l65 (fips 5 c) pkLit = some keyLit := by
  unfold expandNoble
  rw [expandWith_of (expandBatched 56) transformN .l65 (fips 5 c) pkLit entryLit (entries c)]
  have hk : (List.range Level.l65.k) = [0, 1, 2, 3, 4, 5] := rfl
  have hl : (List.range Level.l65.l) = [0, 1, 2, 3, 4] := rfl
  have hh : (fips 5 c).hash pkLit 64 = Tr.trLit := Tr.tr_eq
  rw [hk, hl, hh]
  simp only [List.map_cons, List.map_nil, T.t0, T.t1, T.t2, T.t3, T.t4, T.t5]
  rfl

/-- `hkey` and `hpk` of the headline theorems hold together for `pkLit` and `keyLit`. -/
theorem hkey_pkLit : (∃ a c, expandNoble .l65 (fips a c) pkLit = some keyLit) ∧ pkLit.length = 1952 :=
  ⟨⟨5, 0, expand_pkLit 0⟩, pkLit_length⟩

end L11
