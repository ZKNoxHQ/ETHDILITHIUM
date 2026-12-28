/- SPDX-License-Identifier: MIT
   L14b: **ExpandA of a concrete ML-DSA-87 public key, in the kernel** (the method of L11 and L5j/Key.lean).

   `expand_pkLit87`: for every `c`, `expandNoble .l87 (fips 5 c) pkLit = some keyLit`, where `pkLit` is the public
   key of ACVP ML-DSA-87 sigVer test case 63 (`L14b.K.pkLit`) and `keyLit` is explicit: its 56 matrix entries are
   the literal arrays `L14b.K.R{i}{a,b}.A{j}` (five SHAKE128 blocks each), its eight `t` rows `L14b.K.T.T{i}`
   and its `tr` `L14b.K.Tr.trLit`. Every Keccak-f call is one `decide +kernel` evaluation (tools/l14b_key.py
   prints the states).

   `oneBlock_zero87`: L5k's one-block side condition `hc` holds for the zero signature of 4627 bytes (its
   commitment hash is 64 zero bytes; SampleInBall reads within the 136 bytes of one SHAKE256 block). -/
import L14b.Key87.R0a
import L14b.Key87.R0b
import L14b.Key87.R1a
import L14b.Key87.R1b
import L14b.Key87.R2a
import L14b.Key87.R2b
import L14b.Key87.R3a
import L14b.Key87.R3b
import L14b.Key87.R4a
import L14b.Key87.R4b
import L14b.Key87.R5a
import L14b.Key87.R5b
import L14b.Key87.R6a
import L14b.Key87.R6b
import L14b.Key87.R7a
import L14b.Key87.R7b
import L14b.Key87.T0
import L14b.Key87.T1
import L14b.Key87.Tr
import L14b.Key87.Ball
import MLDSA.Nist

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L14b.K
open MLDSA L11

/-- The matrix entries of `pkLit`, row-major. -/
def entryLit : Nat → Nat → Array Nat
  | 0, 0 => R0a.A0
  | 0, 1 => R0a.A1
  | 0, 2 => R0a.A2
  | 0, 3 => R0a.A3
  | 0, 4 => R0b.A4
  | 0, 5 => R0b.A5
  | 0, 6 => R0b.A6
  | 1, 0 => R1a.A0
  | 1, 1 => R1a.A1
  | 1, 2 => R1a.A2
  | 1, 3 => R1a.A3
  | 1, 4 => R1b.A4
  | 1, 5 => R1b.A5
  | 1, 6 => R1b.A6
  | 2, 0 => R2a.A0
  | 2, 1 => R2a.A1
  | 2, 2 => R2a.A2
  | 2, 3 => R2a.A3
  | 2, 4 => R2b.A4
  | 2, 5 => R2b.A5
  | 2, 6 => R2b.A6
  | 3, 0 => R3a.A0
  | 3, 1 => R3a.A1
  | 3, 2 => R3a.A2
  | 3, 3 => R3a.A3
  | 3, 4 => R3b.A4
  | 3, 5 => R3b.A5
  | 3, 6 => R3b.A6
  | 4, 0 => R4a.A0
  | 4, 1 => R4a.A1
  | 4, 2 => R4a.A2
  | 4, 3 => R4a.A3
  | 4, 4 => R4b.A4
  | 4, 5 => R4b.A5
  | 4, 6 => R4b.A6
  | 5, 0 => R5a.A0
  | 5, 1 => R5a.A1
  | 5, 2 => R5a.A2
  | 5, 3 => R5a.A3
  | 5, 4 => R5b.A4
  | 5, 5 => R5b.A5
  | 5, 6 => R5b.A6
  | 6, 0 => R6a.A0
  | 6, 1 => R6a.A1
  | 6, 2 => R6a.A2
  | 6, 3 => R6a.A3
  | 6, 4 => R6b.A4
  | 6, 5 => R6b.A5
  | 6, 6 => R6b.A6
  | 7, 0 => R7a.A0
  | 7, 1 => R7a.A1
  | 7, 2 => R7a.A2
  | 7, 3 => R7a.A3
  | 7, 4 => R7b.A4
  | 7, 5 => R7b.A5
  | 7, 6 => R7b.A6
  | _, _ => #[]

/-- The expanded key of `pkLit`: matrix, t rows and tr, all literal. -/
def keyLit : Key where
  a := #[#[R0a.A0, R0a.A1, R0a.A2, R0a.A3, R0b.A4, R0b.A5, R0b.A6], #[R1a.A0, R1a.A1, R1a.A2, R1a.A3, R1b.A4, R1b.A5, R1b.A6], #[R2a.A0, R2a.A1, R2a.A2, R2a.A3, R2b.A4, R2b.A5, R2b.A6], #[R3a.A0, R3a.A1, R3a.A2, R3a.A3, R3b.A4, R3b.A5, R3b.A6], #[R4a.A0, R4a.A1, R4a.A2, R4a.A3, R4b.A4, R4b.A5, R4b.A6], #[R5a.A0, R5a.A1, R5a.A2, R5a.A3, R5b.A4, R5b.A5, R5b.A6], #[R6a.A0, R6a.A1, R6a.A2, R6a.A3, R6b.A4, R6b.A5, R6b.A6], #[R7a.A0, R7a.A1, R7a.A2, R7a.A3, R7b.A4, R7b.A5, R7b.A6]]
  t := #[T.T0, T.T1, T.T2, T.T3, T.T4, T.T5, T.T6, T.T7]
  tr := Tr.trLit

theorem entries (c : Nat) : ∀ i, i < Level.l87.k → ∀ j, j < Level.l87.l →
    expandBatched 56 (fips 5 c) (pkLit.take 32) i j = some (entryLit i j)
  | 0, _, 0, _ => R0a.entry0 c | 0, _, 1, _ => R0a.entry1 c | 0, _, 2, _ => R0a.entry2 c | 0, _, 3, _ => R0a.entry3 c | 0, _, 4, _ => R0b.entry4 c | 0, _, 5, _ => R0b.entry5 c | 0, _, 6, _ => R0b.entry6 c
  | 1, _, 0, _ => R1a.entry0 c | 1, _, 1, _ => R1a.entry1 c | 1, _, 2, _ => R1a.entry2 c | 1, _, 3, _ => R1a.entry3 c | 1, _, 4, _ => R1b.entry4 c | 1, _, 5, _ => R1b.entry5 c | 1, _, 6, _ => R1b.entry6 c
  | 2, _, 0, _ => R2a.entry0 c | 2, _, 1, _ => R2a.entry1 c | 2, _, 2, _ => R2a.entry2 c | 2, _, 3, _ => R2a.entry3 c | 2, _, 4, _ => R2b.entry4 c | 2, _, 5, _ => R2b.entry5 c | 2, _, 6, _ => R2b.entry6 c
  | 3, _, 0, _ => R3a.entry0 c | 3, _, 1, _ => R3a.entry1 c | 3, _, 2, _ => R3a.entry2 c | 3, _, 3, _ => R3a.entry3 c | 3, _, 4, _ => R3b.entry4 c | 3, _, 5, _ => R3b.entry5 c | 3, _, 6, _ => R3b.entry6 c
  | 4, _, 0, _ => R4a.entry0 c | 4, _, 1, _ => R4a.entry1 c | 4, _, 2, _ => R4a.entry2 c | 4, _, 3, _ => R4a.entry3 c | 4, _, 4, _ => R4b.entry4 c | 4, _, 5, _ => R4b.entry5 c | 4, _, 6, _ => R4b.entry6 c
  | 5, _, 0, _ => R5a.entry0 c | 5, _, 1, _ => R5a.entry1 c | 5, _, 2, _ => R5a.entry2 c | 5, _, 3, _ => R5a.entry3 c | 5, _, 4, _ => R5b.entry4 c | 5, _, 5, _ => R5b.entry5 c | 5, _, 6, _ => R5b.entry6 c
  | 6, _, 0, _ => R6a.entry0 c | 6, _, 1, _ => R6a.entry1 c | 6, _, 2, _ => R6a.entry2 c | 6, _, 3, _ => R6a.entry3 c | 6, _, 4, _ => R6b.entry4 c | 6, _, 5, _ => R6b.entry5 c | 6, _, 6, _ => R6b.entry6 c
  | 7, _, 0, _ => R7a.entry0 c | 7, _, 1, _ => R7a.entry1 c | 7, _, 2, _ => R7a.entry2 c | 7, _, 3, _ => R7a.entry3 c | 7, _, 4, _ => R7b.entry4 c | 7, _, 5, _ => R7b.entry5 c | 7, _, 6, _ => R7b.entry6 c
  | i + 8, hi, _, _ => absurd hi (by show ¬ (i + 8 < 8); omega)
  | _, _, j + 7, hj => absurd hj (by show ¬ (j + 7 < 7); omega)

/-- **ExpandA ends on `pkLit`, with five SHAKE128 blocks per entry, and returns `keyLit`.** -/
theorem expand_pkLit87 (c : Nat) : expandNoble .l87 (fips 5 c) pkLit = some keyLit := by
  unfold expandNoble
  rw [expandWith_of (expandBatched 56) transformN .l87 (fips 5 c) pkLit entryLit (entries c)]
  have hk : (List.range Level.l87.k) = [0, 1, 2, 3, 4, 5, 6, 7] := rfl
  have hl : (List.range Level.l87.l) = [0, 1, 2, 3, 4, 5, 6] := rfl
  have hh : (fips 5 c).hash pkLit 64 = Tr.trLit := Tr.tr_eq
  rw [hk, hl, hh]
  simp only [List.map_cons, List.map_nil, T.t0, T.t1, T.t2, T.t3, T.t4, T.t5, T.t6, T.t7]
  rfl

/-- `hkey` and `hpk` of `dfq87x2_correct` hold together for `pkLit` and `keyLit`. -/
theorem hkey_pkLit87 : (∃ a c, expandNoble .l87 (fips a c) pkLit = some keyLit) ∧ pkLit.length = 2592 :=
  ⟨⟨5, 0, expand_pkLit87 0⟩, pkLit_length⟩

/-- The zero signature of ML-DSA-87 (4627 bytes). -/
def sig0 : Bytes := List.replicate 4627 0

theorem sampleInBall_congr (p : Level) (H H' : Xof) (rho : Bytes) (h : H.ball rho = H'.ball rho) :
    FIPS204.SampleInBall p H rho = FIPS204.SampleInBall p H' rho := by
  unfold FIPS204.SampleInBall
  rw [h]

/-- The XOF whose ball stream is the literal block `Ball.ballLit`. -/
def ballX : Xof where
  matrix _ := []
  ball _ := Ball.ballLit
  hash _ _ := []

theorem fips_ball' (a c : Nat) (ct : Bytes) : (fips a c).ball ct = shake256 ct (136 * c) := rfl

theorem ballX_eq (z : Bytes) (hz : z = List.replicate 64 0) : (fips 0 1).ball z = ballX.ball z := by
  subst hz
  rw [fips_ball' 0 1, Ball.ball_eq]
  rfl

/-- **L5k's side condition `hc` holds for the zero signature.** -/
theorem oneBlock_zero87 :
    (FIPS204.SampleInBall .l87 (FIPS204.shake 0 1) (FIPS204.sigDecode .l87 sig0).1).isSome := by
  have e1 : (FIPS204.sigDecode .l87 sig0).1 = List.replicate 64 0 := by
    show sig0.take 64 = _
    unfold sig0
    rw [List.take_replicate]
    rfl
  rw [e1, ← fips_standard 0 1, sampleInBall_congr .l87 (fips 0 1) ballX _ (ballX_eq _ rfl)]
  decide +kernel

end L14b.K
