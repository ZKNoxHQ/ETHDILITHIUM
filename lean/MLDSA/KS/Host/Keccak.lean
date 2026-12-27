/- SPDX-License-Identifier: MIT
   Keccak-f[1600] on 25 lanes given as numbers.

   The statements on a transcript of 800 bytes (Ctx800.lean) and on the refill of the challenge
   (Full.lean) take the permutation P as a parameter. `keccakF` is the permutation of the statements
   against the base model (ShakeLink.lean): `kRound` is a copy of the text of the round of
   MLDSA/Shake.lean, and `keccakF` is the 24 rounds on a state held as a function. `kscheck` evaluates
   `shakeP keccakF` (through `shakeL`, see `shakeP_list`) against SHAKE256 of Python hashlib, and
   `keccakF` against the helper in revm on states of 800 bytes. `keccakF_lt` is the hypothesis `lanes`
   of `Perm800` and of `PermEnv` for it. -/
import MLDSA.KS.Host.Sponge
import MLDSA.KS.Host.BallN

namespace MLDSA.KS.Host

def kRC : Array UInt64 := #[
  0x0000000000000001, 0x0000000000008082, 0x800000000000808a, 0x8000000080008000,
  0x000000000000808b, 0x0000000080000001, 0x8000000080008081, 0x8000000000008009,
  0x000000000000008a, 0x0000000000000088, 0x0000000080008009, 0x000000008000000a,
  0x000000008000808b, 0x800000000000008b, 0x8000000000008089, 0x8000000000008003,
  0x8000000000008002, 0x8000000000000080, 0x000000000000800a, 0x800000008000000a,
  0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]

def kRho : Array UInt64 := #[
   0,  1, 62, 28, 27,
  36, 44,  6, 55, 20,
   3, 10, 43, 25, 39,
  41, 45, 15, 21,  8,
  18,  2, 61, 56, 14]

def kRol (x n : UInt64) : UInt64 := if n == 0 then x else (x <<< n) ||| (x >>> (64 - n))

/-- One round: theta, rho and pi, chi, iota. Lane x + 5y. -/
def kRound (a : Array UInt64) (constant : UInt64) : Array UInt64 := Id.run do
  let mut c := #[]
  for x in [:5] do
    c := c.push (a[x]! ^^^ a[x+5]! ^^^ a[x+10]! ^^^ a[x+15]! ^^^ a[x+20]!)
  let mut b := Array.replicate 25 (0 : UInt64)
  for x in [:5] do
    let d := c[(x+4)%5]! ^^^ kRol c[(x+1)%5]! 1
    for y in [:5] do
      let i := x + 5*y
      let j := y + 5*((2*x+3*y)%5)
      b := b.set! j (kRol (a[i]! ^^^ d) kRho[i]!)
  let mut out := #[]
  for y in [:5] do
    for x in [:5] do
      out := out.push (b[x+5*y]! ^^^ ((~~~b[(x+1)%5+5*y]!) &&& b[(x+2)%5+5*y]!))
  return out.set! 0 (out[0]! ^^^ constant)

/-! The sponge on lists. A state held as a function is evaluated again at every read by the compiled
    code, so the tests run the specification on lists of 25 lanes; `shakeP_list` identifies the two. -/

/-- A permutation on lists of 25 lanes as a permutation on states held as functions. -/
def fnOf (PL : List Nat → List Nat) (S : Nat → Nat) : Nat → Nat := fun i => (PL ((List.range 25).map S)).getD i 0

def xorBlockL (S : List Nat) (B : List Nat) : List Nat :=
  (List.range 25).map fun i => if i < 17 then S.getD i 0 ^^^ laneOf B i else S.getD i 0

def absorbNL (PL : List Nat → List Nat) : Nat → List Nat → List Nat → List Nat
  | 0, S, I => PL (xorBlockL S (padBlock I))
  | n + 1, S, I => absorbNL PL n (PL (xorBlockL S (I.take 136))) (I.drop 136)

def squeezeL (S : List Nat) (n : Nat) : List Nat := (List.range n).map fun j => S.getD (j / 8) 0 / 256 ^ (j % 8) % 256

/-- `shakeP` on lists. -/
def shakeL (PL : List Nat → List Nat) (I : List Nat) (n : Nat) : List Nat :=
  squeezeL (absorbNL PL (I.length / 136) (List.replicate 25 0) I) n

theorem xorBlock_list (Sf : Nat → Nat) (Sl : List Nat) (B : List Nat) (h : ∀ i, i < 25 → Sf i = Sl.getD i 0) :
    (List.range 25).map (xorBlock Sf B) = xorBlockL Sl B := by
  apply List.map_congr_left
  intro i hi
  show (if i < 17 then Sf i ^^^ laneOf B i else Sf i) = _
  rw [h i (List.mem_range.mp hi)]

theorem absorbN_list (PL : List Nat → List Nat) : ∀ (n : Nat) (Sf : Nat → Nat) (Sl : List Nat) (I : List Nat),
    (∀ i, i < 25 → Sf i = Sl.getD i 0) → ∀ i, absorbN (fnOf PL) n Sf I i = (absorbNL PL n Sl I).getD i 0 := by
  intro n
  induction n with
  | zero =>
    intro Sf Sl I h i
    show (PL ((List.range 25).map (xorBlock Sf (padBlock I)))).getD i 0 = _
    rw [xorBlock_list Sf Sl _ h]
    rfl
  | succ n ih =>
    intro Sf Sl I h i
    show absorbN (fnOf PL) n (fnOf PL (xorBlock Sf (I.take 136))) (I.drop 136) i = _
    refine ih _ (PL (xorBlockL Sl (I.take 136))) _ (fun j _ => ?_) i
    show (PL ((List.range 25).map (xorBlock Sf (I.take 136)))).getD j 0 = _
    rw [xorBlock_list Sf Sl _ h]

/-- The specification on states held as functions is the one on lists. -/
theorem shakeP_list (PL : List Nat → List Nat) (I : List Nat) (n : Nat) : shakeP (fnOf PL) I n = shakeL PL I n := by
  unfold shakeP shakeL squeeze squeezeL absorb
  apply List.map_congr_left
  intro j _
  rw [absorbN_list PL _ (fun _ => 0) (List.replicate 25 0) I (fun i hi => by
    rw [List.getD_eq_getElem?_getD, List.getElem?_replicate]; split <;> rfl)]

/-- Keccak-f[1600] on a list of 25 lanes, each taken modulo 2^64. -/
def keccakL (S : List Nat) : List Nat :=
  ((kRC.foldl kRound ((Array.range 25).map fun i => UInt64.ofNat (S.getD i 0))).toList).map UInt64.toNat

/-- Keccak-f[1600] on a state held as a function. -/
def keccakF : (Nat → Nat) → Nat → Nat := fnOf keccakL

theorem keccakF_lt (S : Nat → Nat) (i : Nat) : keccakF S i < 2^64 := by
  show (List.map UInt64.toNat _).getD i 0 < 2^64
  rw [List.getD_eq_getElem?_getD, List.getElem?_map]
  cases h : ((kRC.foldl kRound ((Array.range 25).map fun i => UInt64.ofNat (((List.range 25).map S).getD i 0))).toList)[i]? with
  | none => exact Nat.two_pow_pos _
  | some v => exact UInt64.toNat_lt v

/-! The tape of the challenge on lists. -/

/-- `blocks` on lists: the state is cut to 25 lanes after each permutation. -/
def blocksL (PL : List Nat → List Nat) : Nat → List Nat → List Nat
  | 0, _ => []
  | n + 1, S => squeezeL (PL S) 136 ++ blocksL PL n ((List.range 25).map fun i => (PL S).getD i 0)

theorem blocks_list (PL : List Nat → List Nat) : ∀ (n : Nat) (Sf : Nat → Nat),
    blocks (fnOf PL) n Sf = blocksL PL n ((List.range 25).map Sf) := by
  intro n
  induction n with
  | zero => intro Sf; rfl
  | succ n ih =>
    intro Sf
    show squeeze (fnOf PL Sf) 136 ++ blocks (fnOf PL) n (fnOf PL Sf) = _
    rw [ih (fnOf PL Sf)]
    rfl

/-- `tapeN` on lists, for a permutation on lists of 25 lanes. -/
def tapeL (PL : List Nat → List Nat) (H : List Nat → List Nat) (n : Nat) (ct : List Nat) : List Nat :=
  H ct ++ blocksL PL n ((List.range 25).map fun i =>
    (absorbNL PL (ct.length / 136) (List.replicate 25 0) ct).getD i 0)

theorem tapeN_list (PL : List Nat → List Nat) (H : List Nat → List Nat) (n : Nat) (ct : List Nat) :
    tapeN H (fnOf PL) n ct = tapeL PL H n ct := by
  unfold tapeN tapeL absorb
  rw [blocks_list]
  congr 2
  apply List.map_congr_left
  intro i _
  exact absorbN_list PL _ (fun _ => 0) (List.replicate 25 0) ct (fun i hi => by
    rw [List.getD_eq_getElem?_getD, List.getElem?_replicate]; split <;> rfl) i

end MLDSA.KS.Host
