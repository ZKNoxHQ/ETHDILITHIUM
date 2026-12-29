/- SPDX-License-Identifier: MIT
   L20e: folding of `wadd` on the affine addresses `P + n` (P the free pointer of the context entry, or the offset
   of the signature in the calldata), used by the generated pieces (tools/l20e_gen.py). -/
import MLDSA.KS.Wire.Explicit
set_option autoImplicit false

namespace L20e
open MLDSA.KS MLDSA.KS.Evm

theorem fA (P a b c : Nat) (hP : P < 2^64) (h : a + b = c) (hc : c < 2^64) : wadd (P + a) b = P + c := by
  rw [MLDSA.KS.Wire.wadd_of_lt _ _ (by omega)]; omega

theorem fA' (P a b c : Nat) (hP : P < 2^64) (h : a + b = c) (hc : c < 2^64) : wadd b (P + a) = P + c := by
  rw [MLDSA.KS.Wire.wadd_of_lt2 _ _ (by omega)]; omega

theorem fN (P a b c : Nat) (hP : P < 2^64) (hb : b < 2^256) (h : c + (2^256 - b) = a) (ha : a < 2^64) :
    wadd (P + a) b = P + c := by
  unfold wadd W
  have e : P + a + b = (P + c) + 2^256 := by omega
  rw [e, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

theorem fN' (P a b c : Nat) (hP : P < 2^64) (hb : b < 2^256) (h : c + (2^256 - b) = a) (ha : a < 2^64) :
    wadd b (P + a) = P + c := by
  unfold wadd W
  have e : b + (P + a) = (P + c) + 2^256 := by omega
  rw [e, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

theorem fB (P b : Nat) (hP : P < 2^64) (hb : b < 2^64) : wadd P b = P + b :=
  MLDSA.KS.Wire.wadd_of_lt _ _ (by omega)

theorem fB' (P b : Nat) (hP : P < 2^64) (hb : b < 2^64) : wadd b P = P + b := by
  rw [MLDSA.KS.Wire.wadd_of_lt2 _ _ (by omega)]

/-- The bounds of the base Q of a ported memory layout (Q = 22906 in L17g, Q = P + 22648 in the context entry). -/
class QB (Q : Nat) : Prop where
  lo : 1024 ≤ Q
  hi : Q + 2^20 < 2^32

theorem wN1 (a b : Nat) (h : a + b < 2^256) : wadd a b = a + b := MLDSA.KS.Wire.wadd_of_lt _ _ h

theorem wN2 (Q a b : Nat) (h0 : Q + a < 2^256) (h1 : 2^256 - b ≤ a) (h2 : b < 2^256) :
    wadd (Q + a) b = Q + (a - (2^256 - b)) := by
  unfold wadd W
  have e : Q + a + b = (Q + (a - (2^256 - b))) + 2^256 := by omega
  rw [e, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

theorem wA (Q a b : Nat) (h : Q + a + b < 2^256) : wadd (Q + a) b = Q + (a + b) := by
  rw [MLDSA.KS.Wire.wadd_of_lt _ _ h, Nat.add_assoc]

theorem wB (Q a b : Nat) (h : b + (Q + a) < 2^256) : wadd b (Q + a) = Q + (b + a) := by
  rw [MLDSA.KS.Wire.wadd_of_lt _ _ h]; omega

instance qb22906 : QB 22906 := ⟨by decide, by decide⟩

/-- The bounds of the free pointer P of the context entry (P = 226 + |ctx| + |m|, |ctx| ≤ 255, |m| < 2^31). -/
class PB (P : Nat) : Prop where
  lo : 226 ≤ P
  hi : P + 2^21 < 2^32

instance pb258 : PB 258 := ⟨by decide, by decide⟩

instance qb_of_pb (P : Nat) [h : PB P] : QB (P + 22648) := ⟨by have := h.lo; omega, by have := h.hi; omega⟩

end L20e

set_option hygiene false in
/-- `omega` with the bounds of `Q` (the instance `hQ : L20e.QB Q`) when it is in scope. -/
macro "qo" : tactic => `(tactic| first | omega | (have := hQ.lo; have := hQ.hi; omega))

set_option hygiene false in
/-- `decide`, or a `wadd` fold on `Q`-affine terms. -/
macro "qn" : tactic => `(tactic| (simp (disch := qo) only [L20e.wA, L20e.wB, L20e.wN2, Nat.add_assoc, Nat.reduceAdd,
  Nat.reduceSub, Nat.reducePow] <;> try simp (disch := qo) only [L20e.wN1, Nat.add_assoc, Nat.reduceAdd]))

set_option hygiene false in
/-- the normal form `Q + n` of the addresses (`wadd` folded, numerals merged) in a hypothesis. -/
macro "qn" " at " h:ident : tactic => `(tactic| (simp (disch := qo) only [L20e.wA, L20e.wB, L20e.wN2, Nat.add_assoc,
  Nat.reduceAdd, Nat.reduceSub, Nat.reducePow] at $h:ident <;> try simp (disch := qo) only [L20e.wN1, Nat.add_assoc,
  Nat.reduceAdd] at $h:ident))

set_option hygiene false in
/-- `decide`, or a `wadd` fold on `Q`-affine terms. -/
macro "wq" : tactic => `(tactic| first | decide | qo | (unfold MLDSA.KS.wadd MLDSA.KS.W; qo) |
  (simp only [MLDSA.KS.wadd, MLDSA.KS.W]; (repeat' split) <;> first | decide | qo))
