/- SPDX-License-Identifier: MIT
   L6c: the model of Wire.lean on the polynomials of A that the bytecode reads. With the XOF `fips a c`
   (SHAKE128 cut after a ≥ 255 blocks, so that no count byte reaches its end), a derived polynomial
   parses to `dPoly` of the coefficients that the bytecode accepts (`derived_cd`), and the k·ℓ
   polynomials of A parse to the list `polysA` (`many_polyA`), whose bytes are those that the loop over
   A leaves in memory (`ser_polyW`). -/
import L6c.Mixed

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem cdBytes_cons (cd : Nat → UInt8) (a n : Nat) :
    Wire.cdBytes cd a (1 + n) = cd a :: Wire.cdBytes cd (a + 1) n := by
  rw [cdBytes_add]
  simp [Wire.cdBytes]

/-- The coefficients that the bytecode accepts for polynomial f, from the count byte at ptr. -/
def accAt (cd : Nat → UInt8) (rho : Bytes) (l f ptr : Nat) : List Nat :=
  accOf (lane4St (tplLanes rho) (lane4 f l)) (cd ptr).toNat

theorem accAt_eq (rho : Bytes) (hρ : rho.length = 32) (a : Nat) (ha : 255 ≤ a) (cd : Nat → UInt8) (l f ptr : Nat)
    (h1 : f % l < 256) (h2 : f / l < 256) :
    (candidates ((shake128 (rho ++ [UInt8.ofNat (f % l), UInt8.ofNat (f / l)]) (168 * a)).take
      (168 * (cd ptr).toNat))).take 256 = accAt cd rho l f ptr := by
  have hb : (cd ptr).toNat ≤ a := Nat.le_trans (Nat.le_of_lt_succ (UInt8.toNat_lt _)) ha
  rw [shake_take _ _ _ hb, shake_cands]
  unfold accAt accOf
  rw [blocksF_congr _ _ (fun i hi => padded_lanes rho hρ f l h1 h2 i hi)]

/-- **A derived polynomial in the model**: the count byte at ptr, then the 23-bit fields of the words that
    the blocks do not fill. -/
theorem derived_cd (a c : Nat) (ha : 255 ≤ a) (rho : Bytes) (hρ : rho.length = 32) (cd : Nat → UInt8)
    (l f ptr : Nat) (r : Bytes) (hcnt : (cd ptr).toNat ≠ 0) (h1 : f % l < 256) (h2 : f / l < 256) :
    Wire.derived (fips a c) rho (f / l) (f % l)
      (Wire.cdBytes cd ptr (1 + 23 * (32 - (accAt cd rho l f ptr).length / 8)) ++ r) =
      .ok (dPoly (accAt cd rho l f ptr) cd (ptr + 1), r) := by
  unfold Wire.derived
  rw [cdBytes_cons, show cd ptr :: Wire.cdBytes cd (ptr + 1) (23 * (32 - (accAt cd rho l f ptr).length / 8)) ++ r =
    [cd ptr] ++ (Wire.cdBytes cd (ptr + 1) (23 * (32 - (accAt cd rho l f ptr).length / 8)) ++ r) from rfl,
    Wire.take_append _ _ 1 rfl]
  simp only [Wire.andThen, List.getD_cons_zero]
  rw [if_neg hcnt]
  have hm : (fips a c).matrix (rho ++ [UInt8.ofNat (f % l), UInt8.ofNat (f / l)]) =
      shake128 (rho ++ [UInt8.ofNat (f % l), UInt8.ofNat (f / l)]) (168 * a) := rfl
  simp only [hm, accAt_eq rho hρ a ha cd l f ptr h1 h2, shake128_length]
  have hb : (cd ptr).toNat ≤ a := Nat.le_trans (Nat.le_of_lt_succ (UInt8.toNat_lt _)) ha
  rw [if_neg (by omega), Wire.take_append _ _ _ (Wire.cdBytes_length _ _ _)]
  rfl

theorem poly23_cd (cd : Nat → UInt8) (ptr : Nat) (r : Bytes) :
    Wire.poly23 (Wire.cdBytes cd ptr 736 ++ r) = .ok (Wire.fields23 32 (Wire.cdBytes cd ptr 736), r) :=
  poly23_chunk cd ptr r

/-- The bit of polynomial f in the mask. -/
def mbit (mask : Nat) : Nat → Bool := fun g => decide (mask / 2 ^ g % 2 = 1)

/-- The polynomial of the model at f, whose bytes start at ptr. -/
def polyM (cd : Nat → UInt8) (rho : Bytes) (l mask f ptr : Nat) : List Nat :=
  if mbit mask f then Wire.fields23 32 (Wire.cdBytes cd ptr 736) else dPoly (accAt cd rho l f ptr) cd (ptr + 1)

theorem nextP_len (cd : Nat → UInt8) (rho : Bytes) (l mask f ptr : Nat) :
    nextP cd (tplLanes rho) l (mbit mask) f ptr =
      ptr + (if mbit mask f then 736 else 1 + 23 * (32 - (accAt cd rho l f ptr).length / 8)) := by
  unfold nextP accAt; split <;> omega

theorem polyA_cd (a c : Nat) (ha : 255 ≤ a) (rho : Bytes) (hρ : rho.length = 32) (cd : Nat → UInt8)
    (p : Level) (mask f ptr : Nat) (r : Bytes)
    (hcnt : mbit mask f = false → (cd ptr).toNat ≠ 0) (h1 : f % p.l < 256) (h2 : f / p.l < 256) :
    Wire.polyA (fips a c) rho p mask f (Wire.cdBytes cd ptr (nextP cd (tplLanes rho) p.l (mbit mask) f ptr - ptr) ++ r) =
      .ok (polyM cd rho p.l mask f ptr, r) := by
  unfold Wire.polyA polyM
  rw [nextP_len]
  by_cases hm : mbit mask f = true
  · have hm' : mask / 2 ^ f % 2 = 1 := of_decide_eq_true hm
    rw [if_pos hm', if_pos hm, if_pos hm, show ptr + 736 - ptr = 736 by omega]
    exact poly23_cd cd ptr r
  · have hm' : ¬ mask / 2 ^ f % 2 = 1 := fun h => hm (decide_eq_true h)
    rw [if_neg hm', if_neg hm, if_neg hm,
      show ptr + (1 + 23 * (32 - (accAt cd rho p.l f ptr).length / 8)) - ptr =
        1 + 23 * (32 - (accAt cd rho p.l f ptr).length / 8) by omega]
    exact derived_cd a c ha rho hρ cd p.l f ptr r (hcnt (by simpa using hm)) h1 h2

theorem ptrAt_succ (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) :
    ∀ j g ptr, ptrAt cd T l bit g ptr (j + 1) = nextP cd T l bit (g + j) (ptrAt cd T l bit g ptr j) := by
  intro j
  induction j with
  | zero => intro g ptr; rfl
  | succ j ih =>
    intro g ptr
    show ptrAt cd T l bit (g + 1) (nextP cd T l bit g ptr) (j + 1) = _
    rw [ih, show g + 1 + j = g + (j + 1) by omega]
    rfl

theorem cdBytes_walk (cd : Nat → UInt8) (P : Nat → Nat) (hP : ∀ j, P j ≤ P (j + 1)) :
    ∀ n, Wire.cdBytes cd (P 0) (P n - P 0) = (List.range n).flatMap fun j => Wire.cdBytes cd (P j) (P (j + 1) - P j) := by
  have mono : ∀ i j, i ≤ j → P i ≤ P j := by
    intro i j hij
    induction j with
    | zero => rw [show i = 0 by omega]; exact Nat.le_refl _
    | succ j ih =>
      by_cases h : i = j + 1
      · rw [h]; exact Nat.le_refl _
      · exact Nat.le_trans (ih (by omega)) (hP j)
  intro n
  induction n with
  | zero => simp [Wire.cdBytes]
  | succ n ih =>
    rw [List.range_succ, List.flatMap_append, ← ih, List.flatMap_cons, List.flatMap_nil, List.append_nil,
      show P (n + 1) - P 0 = (P n - P 0) + (P (n + 1) - P n) by have := mono 0 n (by omega); have := hP n; omega,
      cdBytes_add, show P 0 + (P n - P 0) = P n by have := mono 0 n (by omega); omega]

/-- The k·ℓ polynomials of A in the model. -/
def polysA (cd : Nat → UInt8) (rho : Bytes) (l mask ptr n : Nat) : List (List Nat) :=
  (List.range n).map fun f => polyM cd rho l mask f (ptrAt cd (tplLanes rho) l (mbit mask) 0 ptr f)

/-- **The polynomials of A in the model.** -/
theorem many_polyA (a c : Nat) (ha : 255 ≤ a) (rho : Bytes) (hρ : rho.length = 32) (cd : Nat → UInt8)
    (p : Level) (mask ptr n : Nat) (r : Bytes)
    (hfl : ∀ f, f < n → f % p.l < 256 ∧ f / p.l < 256)
    (hcnt : ∀ f, f < n → mbit mask f = false →
      (cd (ptrAt cd (tplLanes rho) p.l (mbit mask) 0 ptr f)).toNat ≠ 0) :
    Wire.many (Wire.polyA (fips a c) rho p mask) 0 n
      (Wire.cdBytes cd ptr (ptrAt cd (tplLanes rho) p.l (mbit mask) 0 ptr n - ptr) ++ r) =
      .ok (polysA cd rho p.l mask ptr n, r) := by
  have hw := cdBytes_walk cd (fun j => ptrAt cd (tplLanes rho) p.l (mbit mask) 0 ptr j)
    (fun j => by rw [ptrAt_succ]; exact Nat.le_trans (Nat.le_succ _) (nextP_ge _ _ _ _ _ _)) n
  rw [show ptrAt cd (tplLanes rho) p.l (mbit mask) 0 ptr 0 = ptr from rfl] at hw
  rw [hw]
  have := Wire.many_encode (Wire.polyA (fips a c) rho p mask)
    (fun j => Wire.cdBytes cd (ptrAt cd (tplLanes rho) p.l (mbit mask) 0 ptr j)
      (ptrAt cd (tplLanes rho) p.l (mbit mask) 0 ptr (j + 1) - ptrAt cd (tplLanes rho) p.l (mbit mask) 0 ptr j))
    (fun f => polyM cd rho p.l mask f (ptrAt cd (tplLanes rho) p.l (mbit mask) 0 ptr f)) n 0 r
    (fun f r' _ hf => by
      simp only [Nat.zero_add] at hf ⊢
      rw [ptrAt_succ, Nat.zero_add]
      exact polyA_cd a c ha rho hρ cd p mask f _ r' (hcnt f hf) (hfl f hf).1 (hfl f hf).2)
  simp only [Nat.zero_add] at this
  exact this

/-- The bytes of a polynomial of the model are those of its words in the loop. -/
theorem ser_polyM (cd : Nat → UInt8) (rho : Bytes) (l mask f ptr : Nat) :
    (serializePoly (polyM cd rho l mask f ptr).toArray).map UInt8.toNat =
      (polyW cd (tplLanes rho) l (mbit mask) f ptr).flatMap wbytes := by
  unfold polyM polyW
  split
  · exact ser_explicit cd ptr
  · exact ser_derived _ cd (ptr + 1) (accOf_length _ _)

end L6c
