/- SPDX-License-Identifier: MIT
   Reading words back from a sequence of MSTOREs. -/
import MLDSA.KS.Evm

namespace MLDSA.KS.Evm

/-- Big-endian value of k bytes. `wordAt f off = wordN 32 f off`. -/
def wordN (k : Nat) (f : Nat → Nat) (off : Nat) : Nat :=
  (List.range k).foldl (fun acc i => acc * 256 + f (off + i)) 0

theorem wordAt_eq (f : Nat → Nat) (off : Nat) : wordAt f off = wordN 32 f off := rfl

theorem wordN_succ (k : Nat) (f : Nat → Nat) (off : Nat) :
    wordN (k+1) f off = wordN k f off * 256 + f (off + k) := by
  simp [wordN, List.range_succ, List.foldl_append]

theorem wordN_add (a b : Nat) (f : Nat → Nat) (off : Nat) :
    wordN (a+b) f off = wordN a f off * 256^b + wordN b f (off+a) := by
  induction b with
  | zero => simp [wordN]
  | succ b ih =>
    rw [← Nat.add_assoc, wordN_succ, ih, wordN_succ, Nat.pow_succ]
    rw [show off + (a + b) = off + a + b by omega]
    simp only [Nat.add_mul, Nat.mul_assoc]
    omega

theorem wordN_congr (k : Nat) (f g : Nat → Nat) (off : Nat) (h : ∀ i, i < k → f (off+i) = g (off+i)) :
    wordN k f off = wordN k g off := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [wordN_succ, wordN_succ, ih (fun i hi => h i (by omega)), h k (by omega)]

theorem wordN_lt (k : Nat) (f : Nat → Nat) (off : Nat) (h : ∀ i, i < k → f (off+i) < 256) :
    wordN k f off < 256^k := by
  induction k with
  | zero => simp [wordN]
  | succ k ih =>
    rw [wordN_succ, Nat.pow_succ]
    have := ih (fun i hi => h i (by omega)); have := h k (by omega)
    have : wordN k f off * 256 + 256 ≤ 256^k * 256 := by
      rw [← Nat.succ_mul]; exact Nat.mul_le_mul_right _ (by omega)
    omega

theorem wordN_mstore_in (k : Nat) (m : Nat → Nat) (base V off : Nat) (h1 : base ≤ off)
    (h2 : off + k ≤ base + 32) :
    wordN k (mstore m base V) off = V / 256 ^ (base + 32 - off - k) % 256 ^ k := by
  induction k with
  | zero => simp [wordN, Nat.mod_one]
  | succ k ih =>
    rw [wordN_succ, ih (by omega)]
    have hb : mstore m base V (off + k) = V / 256 ^ (base + 31 - (off + k)) % 256 := by
      unfold mstore; rw [if_pos (by omega)]
    rw [hb]
    generalize he : base + 31 - (off + k) = e
    have e1 : base + 32 - off - k = e + 1 := by omega
    have e2 : base + 32 - off - (k+1) = e := by omega
    rw [e1, e2, Nat.pow_succ, ← Nat.div_div_eq_div_mul]
    generalize V / 256 ^ e = X
    rw [Nat.pow_succ, Nat.mul_comm (256^k) 256, Nat.mod_mul]
    omega

def mstoreAll (m : Nat → Nat) (L : List (Nat × Nat)) : Nat → Nat :=
  L.foldl (fun m p => mstore m p.1 p.2) m

theorem mstoreAll_append (m : Nat → Nat) (A B : List (Nat × Nat)) :
    mstoreAll m (A ++ B) = mstoreAll (mstoreAll m A) B := List.foldl_append

theorem mstoreAll_cons (m : Nat → Nat) (p : Nat × Nat) (B : List (Nat × Nat)) :
    mstoreAll m (p :: B) = mstoreAll (mstore m p.1 p.2) B := rfl

theorem mstoreAll_skip (m : Nat → Nat) (L : List (Nat × Nat)) (a : Nat)
    (h : ∀ p ∈ L, p.1 + 32 ≤ a ∨ a < p.1) : mstoreAll m L a = m a := by
  induction L generalizing m with
  | nil => rfl
  | cons p L ih =>
    rw [mstoreAll_cons, ih _ (fun r hr => h r (by simp [hr]))]
    unfold mstore
    rw [if_neg]
    have := h p (by simp); omega

/-- A range of k bytes inside the store of V at base, untouched afterwards. -/
theorem read_last (m : Nat → Nat) (pre post : List (Nat × Nat)) (base V k off : Nat)
    (h1 : base ≤ off) (h2 : off + k ≤ base + 32)
    (hp : ∀ p ∈ post, p.1 + 32 ≤ off ∨ off + k ≤ p.1) :
    wordN k (mstoreAll m (pre ++ (base, V) :: post)) off = V / 256 ^ (base + 32 - off - k) % 256 ^ k := by
  rw [← wordN_mstore_in k (mstoreAll m pre) base V off h1 h2]
  apply wordN_congr
  intro i hi
  rw [mstoreAll_append, mstoreAll_cons, mstoreAll_skip]
  intro p hpp; have := hp p hpp; omega

theorem mstore_lt (m : Nat → Nat) (base V a : Nat) (h : m a < 256) : mstore m base V a < 256 := by
  unfold mstore; split
  · exact Nat.mod_lt _ (by decide)
  · exact h

theorem mstoreAll_lt (m : Nat → Nat) (L : List (Nat × Nat)) (h : ∀ a, m a < 256) (a : Nat) :
    mstoreAll m L a < 256 := by
  induction L generalizing m with
  | nil => exact h a
  | cons p L ih => exact ih _ (fun b => mstore_lt _ _ _ _ (h b))

end MLDSA.KS.Evm

namespace MLDSA.KS.Evm
theorem wordN_shift (k : Nat) (f g : Nat → Nat) (off off' : Nat)
    (h : ∀ i, i < k → f (off+i) = g (off'+i)) : wordN k f off = wordN k g off' := by
  induction k with
  | zero => rfl
  | succ k ih => rw [wordN_succ, wordN_succ, ih (fun i hi => h i (by omega)), h k (by omega)]

theorem cdword_eq (cd : Nat → UInt8) (off : Nat) : cdword cd off = wordN 32 (fun a => (cd a).toNat) off := rfl
end MLDSA.KS.Evm
