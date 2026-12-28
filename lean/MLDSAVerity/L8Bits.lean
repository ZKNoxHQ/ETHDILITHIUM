-- SPDX-License-Identifier: MIT
import Lean
/-! L8: kernel-checked replacement for the SAT-based bit-vector decision calls of the Verity modules.

    `bit_ext` proves an equality of bit vectors whose bits are Boolean functions of the bits of the
    operands at fixed offsets (bitwise operations, shifts and rotations by literals, `++`,
    `extractLsb'`, `setWidth`, literals). It reduces `x = y` to the conjunction over all bit indices
    `i < w` of `x.getLsbD i = y.getLsbD i` (`allBelow`), evaluates every index with `simp`, and
    closes the remaining Boolean identities with `simp` (`decide := true`). No native code. -/
namespace L8

/-- `allBelow n P` is `P 0 ∧ … ∧ P (n-1)`, unfolded by `simp` for a literal `n`. -/
def allBelow : Nat → (Nat → Prop) → Prop
  | 0, _ => True
  | n+1, P => allBelow n P ∧ P n

theorem allBelow_spec : ∀ {n : Nat} {P : Nat → Prop}, allBelow n P → ∀ i < n, P i
  | 0, _, _, i, hi => absurd hi (Nat.not_lt_zero i)
  | n+1, _, h, i, hi => by
    rcases Nat.lt_succ_iff_lt_or_eq.mp hi with h' | rfl
    · exact allBelow_spec h.1 i h'
    · exact h.2

theorem getElem_eq_getLsbD' {w : Nat} (x : BitVec w) (i : Nat) (h : i < w) :
    x[i] = x.getLsbD i := (BitVec.getLsbD_eq_getElem h).symm

theorem eq_of_allBelow {w : Nat} {x y : BitVec w}
    (h : allBelow w (fun i => x.getLsbD i = y.getLsbD i)) : x = y :=
  BitVec.eq_of_getLsbD_eq (fun i hi => allBelow_spec h i hi)

end L8

open Lean Meta Elab Tactic in
/-- Close a goal that is a Boolean identity in bits of bit vectors: generalize every
    `getLsbD`/`getElem`/`msb` atom of type `Bool`, revert them, and `decide`. -/
elab "bool_tauto" : tactic => do
  let g ← getMainGoal
  g.withContext do
    let t ← instantiateMVars (← g.getType)
    let isAtom (e : Expr) : Bool :=
      e.isAppOfArity ``BitVec.getLsbD 3 || e.isAppOfArity ``GetElem.getElem 8 ||
        e.isAppOfArity ``BitVec.msb 2
    let rec go (e : Expr) (acc : Array Expr) : Array Expr :=
      if isAtom e then (if acc.contains e then acc else acc.push e)
      else match e with
        | .app f a => go a (go f acc)
        | .mdata _ b => go b acc
        | _ => acc
    let acc := go t #[]
    let args := acc.map fun e => ({ expr := e } : GeneralizeArg)
    let (fvars, g') ← g.generalize args
    let g'' ← g'.revert fvars
    replaceMainGoal [g''.2]
  evalTactic (← `(tactic| decide))

/-- Bitwise extensionality over all bit indices, each evaluated by `simp`. -/
macro "bit_ext" : tactic => `(tactic|
  set_option maxRecDepth 100000 in set_option maxHeartbeats 20000000 in (
  apply L8.eq_of_allBelow
  simp only [L8.allBelow, true_and]
  repeat' apply And.intro
  all_goals simp only [BitVec.natCast_eq_ofNat, BitVec.ofNat_eq_ofNat, BitVec.getLsbD_xor, BitVec.getLsbD_and, BitVec.getLsbD_or,
    BitVec.getLsbD_not, BitVec.getLsbD_append, BitVec.getLsbD_extractLsb', BitVec.getLsbD_ofNat,
    BitVec.getLsbD_shiftLeft, BitVec.getLsbD_ushiftRight, BitVec.getLsbD_setWidth,
    BitVec.getLsbD_zero, BitVec.getLsbD_allOnes, BitVec.getLsbD_cast, BitVec.getLsbD_twoPow,
    BitVec.getLsbD_one]
  all_goals try simp (config := { decide := true })
  all_goals try simp only [L8.getElem_eq_getLsbD']
  all_goals bool_tauto))

namespace L8

/-- A product by `2^k + 1` is a disjoint sum of two shifted copies. -/
theorem mul_twoPow_add_one {w : Nat} (a : BitVec w) (k : Nat) (h : a &&& (a <<< k) = 0#w) :
    a * (BitVec.twoPow w k + 1#w) = a ||| (a <<< k) := by
  rw [BitVec.mul_add, BitVec.mul_twoPow_eq_shiftLeft, BitVec.mul_one, BitVec.add_comm,
    BitVec.add_eq_or_of_and_eq_zero _ _ h]

/-- Addition of operands with disjoint bits is a bitwise or. -/
theorem add_disjoint {w : Nat} (x y : BitVec w) (h : x &&& y = 0#w) : x + y = x ||| y :=
  BitVec.add_eq_or_of_and_eq_zero x y h

end L8

namespace L8

/-- A product by the literal `2^k + 1` is a disjoint sum of two shifted copies. -/
theorem mul_lit_one {w : Nat} (a : BitVec w) (c k : Nat) (hc : c = 2^k + 1)
    (h : a &&& (a <<< k) = 0#w) : a * BitVec.ofNat w c = a ||| (a <<< k) := by
  have : BitVec.ofNat w c = BitVec.twoPow w k + 1#w := by
    subst hc; apply BitVec.eq_of_toNat_eq
    simp only [BitVec.toNat_ofNat, BitVec.toNat_add, BitVec.toNat_twoPow, BitVec.toNat_ofNat]
    rw [Nat.add_mod]
  rw [this]; exact mul_twoPow_add_one a k h

/-- A product by the literal `2^j + 2^k` is a disjoint sum of two shifted copies. -/
theorem mul_lit_two {w : Nat} (a : BitVec w) (c j k : Nat) (hc : c = 2^j + 2^k)
    (h : (a <<< j) &&& (a <<< k) = 0#w) : a * BitVec.ofNat w c = (a <<< j) ||| (a <<< k) := by
  have : BitVec.ofNat w c = BitVec.twoPow w j + BitVec.twoPow w k := by
    subst hc; apply BitVec.eq_of_toNat_eq
    simp only [BitVec.toNat_ofNat, BitVec.toNat_add, BitVec.toNat_twoPow]
    rw [Nat.add_mod]
  rw [this, BitVec.mul_add, BitVec.mul_twoPow_eq_shiftLeft, BitVec.mul_twoPow_eq_shiftLeft,
    BitVec.add_eq_or_of_and_eq_zero _ _ h]

end L8

namespace L8

theorem allBelow_of_forall {n : Nat} {P : Nat → Prop} (h : ∀ i < n, P i) : allBelow n P := by
  induction n with
  | zero => trivial
  | succ n ih => exact ⟨ih (fun i hi => h i (Nat.lt_succ_of_lt hi)), h n (Nat.lt_succ_self n)⟩

/-- A masked word is zero iff every bit of the mask selects a zero bit. -/
theorem and_eq_zero_iff {w : Nat} (e M : BitVec w) :
    e &&& M = 0 ↔ allBelow w (fun i => M.getLsbD i = true → e.getLsbD i = false) := by
  constructor
  · intro h; apply allBelow_of_forall; intro i hi hm
    have := congrArg (fun z => z.getLsbD i) h
    simpa [BitVec.getLsbD_and, hm, Bool.and_true] using this
  · intro h; apply BitVec.eq_of_getLsbD_eq; intro i hi
    have := allBelow_spec h i hi
    simp only [BitVec.getLsbD_and]
    cases hm : M.getLsbD i <;> simp_all

end L8

namespace L8

/-- A product by `(1 <<< k) + 1` (the exchange multiplier) is a disjoint sum of two copies. -/
theorem mul_shl_one_add {w : Nat} (a : BitVec w) (k : Nat) (h : a &&& (a <<< k) = 0#w) :
    a * (((1 : BitVec w) <<< k) + 1) = a ||| (a <<< k) :=
  mul_twoPow_add_one a k h

theorem mul_ofNat_add {w : Nat} (a : BitVec w) (p q : Nat) :
    a * BitVec.ofNat w (p + q) = a * BitVec.ofNat w p + a * BitVec.ofNat w q := by
  rw [← BitVec.mul_add]; congr 1
  apply BitVec.eq_of_toNat_eq
  simp only [BitVec.toNat_ofNat, BitVec.toNat_add]
  exact Nat.add_mod p q _

theorem mul_ofNat_pow {w : Nat} (a : BitVec w) (k : Nat) :
    a * BitVec.ofNat w (2^k) = a <<< k := by
  rw [← BitVec.mul_twoPow_eq_shiftLeft]; congr 1
  apply BitVec.eq_of_toNat_eq
  rw [BitVec.toNat_ofNat, BitVec.toNat_twoPow]

theorem mul_ofNat_one {w : Nat} (a : BitVec w) : a * BitVec.ofNat w 1 = a := by
  rw [show BitVec.ofNat w 1 = 1#w from rfl, BitVec.mul_one]

end L8

namespace L8

/-- Index map of one exchange step: a bit selected by `m` takes the bit `k` above it, and that bit
    takes it back. -/
def swapIdx {w : Nat} (m : BitVec w) (k i : Nat) : Nat :=
  if m.getLsbD i then i + k else if k ≤ i ∧ m.getLsbD (i - k) then i - k else i

/-- With disjoint `m` and `m <<< k`, the exchange `y ^ (((y ^ (y >>> k)) & m) * (2^k + 1))` is the
    bit permutation `swapIdx`. -/
theorem exchange_getLsbD {w : Nat} (y m : BitVec w) (k : Nat) (hd : m &&& (m <<< k) = 0#w)
    (i : Nat) (hi : i < w) :
    (y ^^^ (((y ^^^ (y >>> k)) &&& m) * (((1 : BitVec w) <<< k) + 1))).getLsbD i =
      y.getLsbD (swapIdx m k i) := by
  have hdj : ∀ j, j < w → k ≤ j → m.getLsbD j = true → m.getLsbD (j - k) = false := by
    intro j hj hk hm
    have := congrArg (fun z => z.getLsbD j) hd
    simp only [BitVec.getLsbD_and, BitVec.getLsbD_shiftLeft, BitVec.getLsbD_zero, hm, hj, hk,
      decide_true, Bool.true_and, Bool.not_true, Bool.false_and] at this
    simpa [Nat.not_lt.mpr hk] using this
  have ht : ((y ^^^ (y >>> k)) &&& m) &&& (((y ^^^ (y >>> k)) &&& m) <<< k) = 0#w := by
    apply BitVec.eq_of_getLsbD_eq; intro j hj
    simp only [BitVec.getLsbD_and, BitVec.getLsbD_shiftLeft, BitVec.getLsbD_zero, hj, decide_true,
      Bool.true_and]
    by_cases hk : k ≤ j
    · by_cases hm : m.getLsbD j
      · simp [hdj j hj hk hm]
      · simp [hm]
    · simp [Nat.not_le.mp hk]
  rw [mul_shl_one_add _ _ ht]
  simp only [swapIdx, BitVec.getLsbD_xor, BitVec.getLsbD_or, BitVec.getLsbD_and,
    BitVec.getLsbD_shiftLeft, BitVec.getLsbD_ushiftRight, hi, decide_true, Bool.true_and]
  by_cases hm : m.getLsbD i
  · by_cases hk : k ≤ i
    · simp [hm, hdj i hi hk hm, Nat.add_comm k i]
    · simp [hm, Nat.not_le.mp hk, Nat.add_comm k i]
  · by_cases hk : k ≤ i
    · have e : k + (i - k) = i := by omega
      by_cases hm' : m.getLsbD (i - k)
      · have hm0 : m.getLsbD i = false := by simpa using hm
        simp only [hm0, hm', hk, Nat.not_lt.mpr hk, e, Bool.false_eq_true, ite_false, ite_true,
          and_self, decide_true, Bool.not_false, Bool.true_and, Bool.and_true, Bool.and_false,
          Bool.false_or, Bool.or_false, Bool.not_true, Bool.false_and, decide_false]
        generalize y.getLsbD i = a
        generalize y.getLsbD (i - k) = b
        cases a <;> cases b <;> rfl
      · simp [hm, hm', hk, Nat.not_lt.mpr hk]
    · simp [hm, hk, Nat.not_le.mp hk]
end L8
