/- SPDX-License-Identifier: MIT
   L5j: **ExpandA of a concrete ML-DSA-44 public key, in the kernel** (the method of L11).

   `expand_pkLit44`: for every `c`, `expandNoble .l44 (fips 5 c) pkLit = some keyLit`, where `pkLit` is the public
   key of ACVP ML-DSA-44 sigVer test case 3 (`L5j.K.pkLit`) and `keyLit` is explicit: its 16 matrix entries are
   the literal arrays `L5j.K.R{i}.A{j}` (five SHAKE128 blocks each), its four `t` rows `L5j.K.T.T{i}` and its `tr`
   `L5j.K.Tr.trLit`. Every Keccak-f call is one `decide +kernel` evaluation (tools/l5j_key.py prints the states).

   `oneBlock_zero`: L5f's one-block side condition `hc` holds for the zero signature of 2420 bytes (its
   commitment hash is 32 zero bytes; SampleInBall reads 40 of the 136 bytes of one SHAKE256 block). -/
import L5j.Key.R0
import L5j.Key.R1
import L5j.Key.R2
import L5j.Key.R3
import L5j.Key.T
import L5j.Key.Tr
import L5j.Key.Ball
import MLDSA.Nist

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L5j.K
open MLDSA L11

/-- The matrix entries of `pkLit`, row-major. -/
def entryLit : Nat → Nat → Array Nat
  | 0, 0 => R0.A0 | 0, 1 => R0.A1 | 0, 2 => R0.A2 | 0, 3 => R0.A3
  | 1, 0 => R1.A0 | 1, 1 => R1.A1 | 1, 2 => R1.A2 | 1, 3 => R1.A3
  | 2, 0 => R2.A0 | 2, 1 => R2.A1 | 2, 2 => R2.A2 | 2, 3 => R2.A3
  | 3, 0 => R3.A0 | 3, 1 => R3.A1 | 3, 2 => R3.A2 | 3, 3 => R3.A3
  | _, _ => #[]

/-- The expanded key of `pkLit`: matrix, t rows and tr, all literal. -/
def keyLit : Key where
  a := #[#[R0.A0, R0.A1, R0.A2, R0.A3], #[R1.A0, R1.A1, R1.A2, R1.A3],
    #[R2.A0, R2.A1, R2.A2, R2.A3], #[R3.A0, R3.A1, R3.A2, R3.A3]]
  t := #[T.T0, T.T1, T.T2, T.T3]
  tr := Tr.trLit

theorem entries (c : Nat) : ∀ i, i < Level.l44.k → ∀ j, j < Level.l44.l →
    expandBatched 56 (fips 5 c) (pkLit.take 32) i j = some (entryLit i j)
  | 0, _, 0, _ => R0.entry0 c | 0, _, 1, _ => R0.entry1 c | 0, _, 2, _ => R0.entry2 c | 0, _, 3, _ => R0.entry3 c
  | 1, _, 0, _ => R1.entry0 c | 1, _, 1, _ => R1.entry1 c | 1, _, 2, _ => R1.entry2 c | 1, _, 3, _ => R1.entry3 c
  | 2, _, 0, _ => R2.entry0 c | 2, _, 1, _ => R2.entry1 c | 2, _, 2, _ => R2.entry2 c | 2, _, 3, _ => R2.entry3 c
  | 3, _, 0, _ => R3.entry0 c | 3, _, 1, _ => R3.entry1 c | 3, _, 2, _ => R3.entry2 c | 3, _, 3, _ => R3.entry3 c
  | i + 4, hi, _, _ => absurd hi (by show ¬ (i + 4 < 4); omega)
  | _, _, j + 4, hj => absurd hj (by show ¬ (j + 4 < 4); omega)

/-- **ExpandA ends on `pkLit`, with five SHAKE128 blocks per entry, and returns `keyLit`.** -/
theorem expand_pkLit44 (c : Nat) : expandNoble .l44 (fips 5 c) pkLit = some keyLit := by
  unfold expandNoble
  rw [expandWith_of (expandBatched 56) transformN .l44 (fips 5 c) pkLit entryLit (entries c)]
  have hk : (List.range Level.l44.k) = [0, 1, 2, 3] := rfl
  have hl : (List.range Level.l44.l) = [0, 1, 2, 3] := rfl
  have hh : (fips 5 c).hash pkLit 64 = Tr.trLit := Tr.tr_eq
  rw [hk, hl, hh]
  simp only [List.map_cons, List.map_nil, T.t0, T.t1, T.t2, T.t3]
  rfl

/-- `hkey` and `hpk` of `dfq44x2_correct` hold together for `pkLit` and `keyLit`. -/
theorem hkey_pkLit44 : (∃ a c, expandNoble .l44 (fips a c) pkLit = some keyLit) ∧ pkLit.length = 1312 :=
  ⟨⟨5, 0, expand_pkLit44 0⟩, pkLit_length⟩

/-- The zero signature of ML-DSA-44 (2420 bytes). -/
def sig0 : Bytes := List.replicate 2420 0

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

theorem ballX_eq (z : Bytes) (hz : z = List.replicate 32 0) : (fips 0 1).ball z = ballX.ball z := by
  subst hz
  rw [fips_ball' 0 1, Ball.ball_eq]
  rfl

/-- **L5f's side condition `hc` holds for the zero signature.** -/
theorem oneBlock_zero :
    (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig0).1).isSome := by
  have e1 : (FIPS204.sigDecode .l44 sig0).1 = List.replicate 32 0 := by
    show sig0.take 32 = _
    unfold sig0
    rw [List.take_replicate]
    rfl
  rw [e1, ← fips_standard 0 1, sampleInBall_congr .l44 (fips 0 1) ballX _ (ballX_eq _ rfl)]
  decide +kernel

end L5j.K
