/- SPDX-License-Identifier: MIT
   What the terminal kernel returns, and the row input it produces. -/
import MLDSA.KS.Terminal
import MLDSA.KS.RowCode

namespace MLDSA.KS.Term
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-! Memory read-back. -/

theorem range_rev_split (n : Nat) : ∀ m, n < m → ∃ X, (List.range m).reverse = X ++ n :: (List.range n).reverse := by
  intro m hm
  induction m with
  | zero => omega
  | succ m ih =>
    by_cases h : n = m
    · subst h; exact ⟨[], by simp [List.range_succ]⟩
    · obtain ⟨X, hX⟩ := ih (by omega)
      exact ⟨m :: X, by rw [List.range_succ, List.reverse_append, hX]; rfl⟩

theorem stores_addr (cd : Nat → UInt8) (xq : Nat) (R : Nat → Nat) (n : Nat) (p : Nat × Nat)
    (hp : p ∈ stores cd xq R n) :
    p.1 = zAddr n 1 ∨ p.1 = 48*n+32 ∨ p.1 = zAddr n 3 ∨ p.1 = 48*n+24 ∨
    p.1 = zAddr n 0 ∨ p.1 = 48*n+8 ∨ p.1 = zAddr n 2 ∨ p.1 = 48*n := by
  simp only [stores, List.mem_cons, List.mem_nil_iff, or_false] at hp
  rcases hp with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> simp

theorem earlier_addr (cd : Nat → UInt8) (n : Nat) (p : Nat × Nat)
    (hp : p ∈ allStores cd (List.range n).reverse) :
    ∃ n', n' < n ∧ (p.1 = zAddr n' 1 ∨ p.1 = 48*n'+32 ∨ p.1 = zAddr n' 3 ∨ p.1 = 48*n'+24 ∨
      p.1 = zAddr n' 0 ∨ p.1 = 48*n'+8 ∨ p.1 = zAddr n' 2 ∨ p.1 = 48*n') := by
  simp only [allStores, List.mem_flatMap, List.mem_reverse, List.mem_range] at hp
  obtain ⟨n', hn', h⟩ := hp
  exact ⟨n', hn', stores_addr _ _ _ _ _ h⟩

/-- Reading k bytes written by quartet n and untouched afterwards. -/
theorem read_q (cd : Nat → UInt8) (n : Nat) (hn : n < 64) (P T : List (Nat × Nat)) (b V k off : Nat)
    (hs : stores cd q (root n) n = P ++ (b, V) :: T) (h1 : b ≤ off) (h2 : off + k ≤ b + 32)
    (hT : ∀ p ∈ T, p.1 + 32 ≤ off ∨ off + k ≤ p.1)
    (hB : ∀ n', n' < n → ∀ a, (a = zAddr n' 1 ∨ a = 48*n'+32 ∨ a = zAddr n' 3 ∨ a = 48*n'+24 ∨
      a = zAddr n' 0 ∨ a = 48*n'+8 ∨ a = zAddr n' 2 ∨ a = 48*n') → a + 32 ≤ off ∨ off + k ≤ a) :
    wordN k (termMem cd) off = V / 256 ^ (b + 32 - off - k) % 256 ^ k := by
  obtain ⟨X, hX⟩ := range_rev_split n 64 hn
  unfold termMem
  rw [hX]
  have e : allStores cd (X ++ n :: (List.range n).reverse) =
      (allStores cd X ++ P) ++ (b, V) :: (T ++ allStores cd (List.range n).reverse) := by
    simp only [allStores, List.flatMap_append, List.flatMap_cons] at *
    rw [hs]; simp
  rw [e]
  apply read_last _ _ _ _ _ _ _ h1 h2
  intro p hp
  rcases List.mem_append.mp hp with h | h
  · exact hT p h
  · obtain ⟨n', hn', ha⟩ := earlier_addr cd n p h
    exact hB n' hn' p.1 ha

def tvq (n idx : Nat) (W : Nat) : Nat := tv q (root n idx) W

theorem zv_read (cd : Nat → UInt8) (n idx : Nat) (hn : n < 64) (hi : idx < 4) :
    wordN 32 (termMem cd) (zAddr n idx) = zv q (root n idx) (inWord cd n) % 256 ^ 32 := by
  have hB : ∀ n', n' < n → ∀ a, (a = zAddr n' 1 ∨ a = 48*n'+32 ∨ a = zAddr n' 3 ∨ a = 48*n'+24 ∨
      a = zAddr n' 0 ∨ a = 48*n'+8 ∨ a = zAddr n' 2 ∨ a = 48*n') →
      a + 32 ≤ zAddr n idx ∨ zAddr n idx + 32 ≤ a := by
    intro n' hn' a ha; unfold zAddr at *; omega
  have hz : ∀ (m : Nat) (h : m = zAddr n idx), m + 32 - zAddr n idx - 32 = 0 := by intro m h; omega
  have : idx = 0 ∨ idx = 1 ∨ idx = 2 ∨ idx = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl
  · rw [read_q cd n hn [(zAddr n 1, _), (48*n+32, _), (zAddr n 3, _), (48*n+24, _)]
      [(48*n+8, _), (zAddr n 2, _), (48*n, _)] (zAddr n _) _ 32 (zAddr n _) (by rfl) (Nat.le_refl _) (Nat.le_refl _) ?_ hB, hz _ rfl,
      Nat.pow_zero, Nat.div_one]
    intro p hp; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hp
    rcases hp with rfl|rfl|rfl <;> simp only [zAddr] <;> omega
  · rw [read_q cd n hn [] [(48*n+32, _), (zAddr n 3, _), (48*n+24, _), (zAddr n 0, _),
      (48*n+8, _), (zAddr n 2, _), (48*n, _)] (zAddr n _) _ 32 (zAddr n _) (by rfl) (Nat.le_refl _) (Nat.le_refl _) ?_ hB, hz _ rfl,
      Nat.pow_zero, Nat.div_one]
    intro p hp; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hp
    rcases hp with rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> simp only [zAddr] <;> omega
  · rw [read_q cd n hn [(zAddr n 1, _), (48*n+32, _), (zAddr n 3, _), (48*n+24, _), (zAddr n 0, _),
      (48*n+8, _)] [(48*n, _)] (zAddr n _) _ 32 (zAddr n _) (by rfl) (Nat.le_refl _) (Nat.le_refl _) ?_ hB, hz _ rfl,
      Nat.pow_zero, Nat.div_one]
    intro p hp; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hp
    rcases hp with rfl <;> simp only [zAddr] <;> omega
  · rw [read_q cd n hn [(zAddr n 1, _), (48*n+32, _)]
      [(48*n+24, _), (zAddr n 0, _), (48*n+8, _), (zAddr n 2, _), (48*n, _)] (zAddr n _) _ 32 (zAddr n _) (by rfl) (Nat.le_refl _) (Nat.le_refl _) ?_ hB,
      hz _ rfl, Nat.pow_zero, Nat.div_one]
    intro p hp; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hp
    rcases hp with rfl|rfl|rfl|rfl|rfl <;> simp only [zAddr] <;> omega

theorem wmul_comm (a b : Nat) : wmul a b = wmul b a := by unfold wmul; rw [Nat.mul_comm]

theorem tvq_lt (n idx W : Nat) : tvq n idx W < q := by
  unfold tvq tv wmod; rw [if_neg (by decide)]; exact Nat.mod_lt _ (by decide)

theorem small_div (V : Nat) (h : V < q) : V / 256 ^ 8 % 256 ^ 8 = 0 := by
  rw [Nat.div_eq_of_lt (by unfold q at h; omega)]

theorem small_mod (V : Nat) (h : V < q) : V / 256 ^ 0 % 256 ^ 8 = V := by
  rw [Nat.pow_zero, Nat.div_one, Nat.mod_eq_of_lt (by unfold q at h; omega)]

theorem split32 (f : Nat → Nat) (off : Nat) :
    wordN 32 f off = wordN 8 f off * 256^24 + wordN 8 f (off+8) * 256^16 + wordN 8 f (off+16) * 256^8 +
      wordN 8 f (off+24) := by
  have a : wordN 32 f off = wordN 8 f off * 256^24 + wordN 24 f (off+8) := wordN_add 8 24 f off
  have b : wordN 24 f (off+8) = wordN 8 f (off+8) * 256^16 + wordN 16 f (off+8+8) := wordN_add 8 16 f _
  have c : wordN 16 f (off+8+8) = wordN 8 f (off+8+8) * 256^8 + wordN 8 f (off+8+8+8) :=
    wordN_add 8 8 f _
  rw [a, b, c, show off+8+8 = off+16 by omega,
    show off+16+8 = off+24 by omega]
  omega

private theorem hB_chal (n off k : Nat) (hn : n < 64) (h1 : 48*n+16 ≤ off) (h2 : off + k ≤ 48*n+64) :
    ∀ n', n' < n → ∀ a, (a = zAddr n' 1 ∨ a = 48*n'+32 ∨ a = zAddr n' 3 ∨ a = 48*n'+24 ∨
      a = zAddr n' 0 ∨ a = 48*n'+8 ∨ a = zAddr n' 2 ∨ a = 48*n') → a + 32 ≤ off ∨ off + k ≤ a := by
  intro n' hn' a ha; unfold zAddr at *; omega

/-- Challenge word read by a row at 15400 + 48n, before its two top lanes. -/
theorem cw_read0 (cd : Nat → UInt8) (n : Nat) (hn : n < 64) :
    wordN 32 (termMem cd) (48*n+8) % 2^192 =
      tvq n 0 (inWord cd n 5) + 2^64 * tvq n 2 (inWord cd n 5) := by
  have c0 := tvq_lt n 0 (inWord cd n 5)
  have c2 := tvq_lt n 2 (inWord cd n 5)
  rw [split32]
  have r1 := read_q cd n hn [(zAddr n 1, _), (48*n+32, _), (zAddr n 3, _), (48*n+24, _), (zAddr n 0, _),
      (48*n+8, _), (zAddr n 2, _)] [] (48*n) _ 8 (48*n+8+8) (by rfl) (by omega) (by omega) (by simp)
      (hB_chal n _ 8 hn (by omega) (by omega))
  have r2 := read_q cd n hn [(zAddr n 1, _), (48*n+32, _), (zAddr n 3, _), (48*n+24, _), (zAddr n 0, _),
      (48*n+8, _), (zAddr n 2, _)] [] (48*n) _ 8 (48*n+8+16) (by rfl) (by omega) (by omega) (by simp)
      (hB_chal n _ 8 hn (by omega) (by omega))
  have r3 := read_q cd n hn [(zAddr n 1, _), (48*n+32, _), (zAddr n 3, _), (48*n+24, _), (zAddr n 0, _)]
      [(zAddr n 2, _), (48*n, _)] (48*n+8) _ 8 (48*n+8+24) (by rfl) (by omega) (by omega)
      (by intro p hp; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hp
          rcases hp with rfl|rfl <;> simp only [zAddr] <;> omega)
      (hB_chal n _ 8 hn (by omega) (by omega))
  rw [r1, r2, r3, show 48*n + 32 - (48*n+8+8) - 8 = 8 by omega, show 48*n + 32 - (48*n+8+16) - 8 = 0 by omega,
    show 48*n + 8 + 32 - (48*n+8+24) - 8 = 0 by omega]
  have e2 : wmod (wmul (root n 2) (inWord cd n 5)) q = tvq n 2 (inWord cd n 5) := rfl
  have e0 : wmod (wmul (inWord cd n 5) (root n 0)) q = tvq n 0 (inWord cd n 5) := by
    unfold tvq tv; rw [wmul_comm]
  rw [e2, e0, small_div _ c2, small_mod _ c2, small_mod _ c0]
  unfold q at c0 c2
  omega

theorem cw_read1 (cd : Nat → UInt8) (n : Nat) (hn : n < 64) :
    wordN 32 (termMem cd) (48*n+32) % 2^192 =
      tvq n 1 (inWord cd n 5) + 2^64 * tvq n 3 (inWord cd n 5) := by
  have c1 := tvq_lt n 1 (inWord cd n 5)
  have c3 := tvq_lt n 3 (inWord cd n 5)
  rw [split32]
  have hT3 : ∀ off, 48*n+40 ≤ off → off + 8 ≤ 48*n+64 → ∀ p ∈ [(zAddr n 0, zv q (root n 0) (inWord cd n)),
      (48*n+8, wmod (wmul (inWord cd n 5) (root n 0)) q), (zAddr n 2, zv q (root n 2) (inWord cd n)),
      (48*n, wmod (wmul (root n 2) (inWord cd n 5)) q)], p.1 + 32 ≤ off ∨ off + 8 ≤ p.1 := by
    intro off ho ho' p hp; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hp
    rcases hp with rfl|rfl|rfl|rfl <;> simp only [zAddr] <;> omega
  have r1 := read_q cd n hn [(zAddr n 1, _), (48*n+32, _), (zAddr n 3, _)] _ (48*n+24) _ 8 (48*n+32+8)
      (by rfl) (by omega) (by omega) (hT3 _ (by omega) (by omega)) (hB_chal n _ 8 hn (by omega) (by omega))
  have r2 := read_q cd n hn [(zAddr n 1, _), (48*n+32, _), (zAddr n 3, _)] _ (48*n+24) _ 8 (48*n+32+16)
      (by rfl) (by omega) (by omega) (hT3 _ (by omega) (by omega)) (hB_chal n _ 8 hn (by omega) (by omega))
  have r3 := read_q cd n hn [(zAddr n 1, _)] [(zAddr n 3, _), (48*n+24, _), (zAddr n 0, _), (48*n+8, _),
      (zAddr n 2, _), (48*n, _)] (48*n+32) _ 8 (48*n+32+24) (by rfl) (by omega) (by omega)
      (by intro p hp; simp only [List.mem_cons, List.mem_nil_iff, or_false] at hp
          rcases hp with rfl|rfl|rfl|rfl|rfl|rfl <;> simp only [zAddr] <;> omega)
      (hB_chal n _ 8 hn (by omega) (by omega))
  rw [r1, r2, r3, show 48*n + 24 + 32 - (48*n+32+8) - 8 = 8 by omega,
    show 48*n + 24 + 32 - (48*n+32+16) - 8 = 0 by omega, show 48*n + 32 + 32 - (48*n+32+24) - 8 = 0 by omega]
  have e3 : wmod (wmul (inWord cd n 5) (root n 3)) q = tvq n 3 (inWord cd n 5) := by
    unfold tvq tv; rw [wmul_comm]
  have e1 : wmod (wmul (inWord cd n 5) (root n 1)) q = tvq n 1 (inWord cd n 5) := by
    unfold tvq tv; rw [wmul_comm]
  rw [e3, e1, small_div _ c3, small_mod _ c3, small_mod _ c1]
  unfold q at c1 c3
  omega

/-! One output: truncated product by the root, then reduction. -/

def lane (W : Nat) : Nat → Nat
  | 0 => W % 2^64
  | 1 => W / 2^64 % 2^64
  | 2 => W / 2^128 % 2^64
  | _ => W / 2^192 % 2^64

def beta (r : Nat) : Nat → Nat
  | 0 => r
  | 1 => 2^64 * (r % 2^192)
  | 2 => 2^128 * (r % 2^128)
  | _ => 2^192 * (r % 2^64)

theorem prod_split (w0 w1 w2 w3 r0 r1 r2 r3 b : Nat) :
    (r0 + b*r1 + b*b*r2 + b*b*b*r3) * (w0 + b*w1 + b*b*w2 + b*b*b*w3) =
      (w0*r0 + b*(w0*r1 + w1*r0) + b*b*(w0*r2 + w1*r1 + w2*r0) + b*b*b*(w0*r3 + w1*r2 + w2*r1 + w3*r0)) +
      b*b*b*b*(w1*r3 + w2*r2 + w3*r1 + b*(w2*r3 + w3*r2) + b*b*(w3*r3)) := by
  simp only [Nat.add_mul, Nat.mul_add]; ac_rfl

theorem digits_beta (w0 w1 w2 w3 r0 r1 r2 r3 b : Nat) :
    w0*r0 + b*(w0*r1 + w1*r0) + b*b*(w0*r2 + w1*r1 + w2*r0) + b*b*b*(w0*r3 + w1*r2 + w2*r1 + w3*r0) =
      w0*(r0 + b*r1 + b*b*r2 + b*b*b*r3) + w1*(b*(r0 + b*r1 + b*b*r2)) + w2*(b*b*(r0 + b*r1)) +
      w3*(b*b*b*r0) := by
  simp only [Nat.add_mul, Nat.mul_add]; ac_rfl

/-- No digit of the retained product overflows, so the truncation keeps
    exactly the products of total weight at most 3. -/
theorem tv_eq (r X : Nat) (hr : r < 2^256) (hX : X < 2^256)
    (c0 : lane X 0 * lane r 0 < 2^64)
    (c1 : lane X 0 * lane r 1 + lane X 1 * lane r 0 < 2^64)
    (c2 : lane X 0 * lane r 2 + lane X 1 * lane r 1 + lane X 2 * lane r 0 < 2^64)
    (c3 : lane X 0 * lane r 3 + lane X 1 * lane r 2 + lane X 2 * lane r 1 + lane X 3 * lane r 0 < 2^64) :
    tv q r X = (lane X 0 * beta r 0 + lane X 1 * beta r 1 + lane X 2 * beta r 2 + lane X 3 * beta r 3) % q := by
  have eX : X = lane X 0 + 2^64*lane X 1 + 2^64*2^64*lane X 2 + 2^64*2^64*2^64*lane X 3 := by
    simp only [lane]; omega
  have er : r = lane r 0 + 2^64*lane r 1 + 2^64*2^64*lane r 2 + 2^64*2^64*2^64*lane r 3 := by
    simp only [lane]; omega
  have b1 : beta r 1 = 2^64*(lane r 0 + 2^64*lane r 1 + 2^64*2^64*lane r 2) := by simp only [beta, lane] <;> omega
  have b2 : beta r 2 = 2^64*2^64*(lane r 0 + 2^64*lane r 1) := by simp only [beta, lane] <;> omega
  have b3 : beta r 3 = 2^64*2^64*2^64*lane r 0 := by simp only [beta, lane] <;> omega
  have b0 : beta r 0 = lane r 0 + 2^64*lane r 1 + 2^64*2^64*lane r 2 + 2^64*2^64*2^64*lane r 3 := by
    simp only [beta]; first | exact er | omega
  unfold tv wmod wmul KS.W
  rw [if_neg (by decide), b0, b1, b2, b3, ← digits_beta]
  congr 1
  generalize lane X 0 = w0 at *; generalize lane X 1 = w1 at *
  generalize lane X 2 = w2 at *; generalize lane X 3 = w3 at *
  generalize lane r 0 = r0 at *; generalize lane r 1 = r1 at *
  generalize lane r 2 = r2 at *; generalize lane r 3 = r3 at *
  subst er; subst eX
  rw [prod_split]
  omega

/-! Weights of the two last forward layers. -/

def eN (n idx l : Nat) : Nat :=
  ([[1, wa n, w6 n, w6 n * wa n % q], [1, q - wa n % q, w6 n, q - w6 n * wa n % q],
    [1, wb n, q - w6 n % q, q - w6 n * wb n % q], [1, q - wb n % q, q - w6 n % q, w6 n * wb n % q]].getD
    idx []).getD l 0

def sumR (r : Nat) : Nat := lane r 0 + lane r 1 + lane r 2 + lane r 3

def termOK (n : Nat) : Bool :=
  (List.range 4).all fun idx =>
    let r := root n idx
    decide (r < 2^256) && decide (sumR r * bound n < 2^64) &&
    (List.range 4).all fun l => decide (beta r l % q = sigma n * eN n idx l % q)

set_option maxRecDepth 100000 in
theorem termOK_all : ∀ n, n < 64 → termOK n = true := by decide +kernel

section
local notation "Q" => (q : Int)

def fyk (n idx : Nat) (V : Nat → Int) : Int :=
  match idx with
  | 0 => fy0 n V | 1 => fy1 n V | 2 => fy2 n V | _ => fy3 n V

def eI (n idx l : Nat) : Int :=
  let a : Int := (w6 n : Nat)
  let b : Int := (wa n : Nat)
  let c : Int := (wb n : Nat)
  ([[1, b, a, a * b], [1, -b, a, -(a * b)], [1, c, -a, -(a * c)], [1, -c, -a, a * c]].getD idx []).getD l 0

attribute [local irreducible] w6 wa wb in
theorem eN_cong (n idx l : Nat) (hi : idx < 4) (hl : l < 4) :
    ((eN n idx l : Nat) : Int) % Q = eI n idx l % Q := by
  have m (x : Nat) : ((q - x % q : Nat) : Int) % Q = (-(x : Int)) % Q := by unfold q; omega
  have c (x : Nat) : ((x % q : Nat) : Int) % Q = (x : Int) % Q := by unfold q; omega
  have hi' : idx = 0 ∨ idx = 1 ∨ idx = 2 ∨ idx = 3 := by omega
  have hl' : l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 := by omega
  rcases hi' with rfl | rfl | rfl | rfl <;> rcases hl' with rfl | rfl | rfl | rfl <;>
    simp only [eN, eI, List.getD_cons_zero, List.getD_cons_succ] <;>
    first | rfl | exact m _ | (rw [c, Int.natCast_mul]) | (rw [m, Int.natCast_mul])

attribute [local irreducible] w6 wa wb in
theorem fy_exact (n idx : Nat) (V : Nat → Int) (hi : idx < 4) :
    fyk n idx V = V 0 * eI n idx 0 + V 1 * eI n idx 1 + V 2 * eI n idx 2 + V 3 * eI n idx 3 := by
  have : idx = 0 ∨ idx = 1 ∨ idx = 2 ∨ idx = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl <;>
    simp only [fyk, fy0, fy1, fy2, fy3, f0, f1, f2, f3, eI, List.getD_cons_zero, List.getD_cons_succ] <;>
    generalize ((w6 n : Nat) : Int) = a <;> generalize ((wa n : Nat) : Int) = b <;>
    generalize ((wb n : Nat) : Int) = c <;>
    simp only [Int.add_mul, Int.mul_add, Int.sub_mul, Int.mul_sub, Int.mul_neg, Int.neg_mul, Int.neg_neg, Int.mul_one, Int.mul_assoc,
      Int.sub_eq_add_neg, Int.neg_add] <;>
    omega

/-- Each output is a dot product of the four inputs with eN. -/
theorem fy_dot (n idx : Nat) (V : Nat → Int) (hi : idx < 4) :
    fyk n idx V % Q = (V 0 * (eN n idx 0 : Nat) + V 1 * (eN n idx 1 : Nat) + V 2 * (eN n idx 2 : Nat) +
      V 3 * (eN n idx 3 : Nat)) % Q := by
  rw [fy_exact n idx V hi]
  have e (l : Nat) (hl : l < 4) := mul_cong (a := V l) rfl (eN_cong n idx l hi hl).symm
  exact add_cong (add_cong (add_cong (e 0 (by decide)) (e 1 (by decide))) (e 2 (by decide))) (e 3 (by decide))

end

/-! Outputs of the terminal kernel. -/

section
local notation "Q" => (q : Int)

/-- One output, for lanes within the bound of the quartet. -/
theorem out_spec (n idx W : Nat) (hn : n < 64) (hi : idx < 4) (hW : W < 2^256)
    (hb : ∀ l, l < 4 → lane W l ≤ bound n) :
    tvq n idx W = res (fyk n idx (fun l => ((sigma n * lane W l : Nat) : Int))) := by
  have chk := termOK_all n hn
  simp only [termOK, List.all_eq_true, List.mem_range, Bool.and_eq_true, decide_eq_true_eq] at chk
  obtain ⟨⟨hr, hs⟩, hbeta⟩ := chk idx hi
  generalize hrr : root n idx = r at hr hs hbeta
  have hle (l m : Nat) (hl : l < 4) : lane W l * lane r m ≤ lane r m * bound n := by
    rw [Nat.mul_comm]; exact Nat.mul_le_mul_left _ (hb l hl)
  have := hle 0 0 (by decide); have := hle 0 1 (by decide); have := hle 0 2 (by decide)
  have := hle 0 3 (by decide); have := hle 1 0 (by decide); have := hle 1 1 (by decide)
  have := hle 1 2 (by decide); have := hle 2 0 (by decide); have := hle 2 1 (by decide)
  have := hle 3 0 (by decide)
  simp only [sumR, Nat.add_mul] at hs
  have ht := tv_eq r W hr hW (by omega) (by omega) (by omega) (by omega)
  unfold tvq; rw [hrr, ht]
  have hc (l : Nat) (hl : l < 4) :
      ((lane W l * beta r l : Nat) : Int) % Q =
        (((sigma n * lane W l : Nat) : Int) * ((eN n idx l : Nat) : Int)) % Q := by
    have e := nat_mod_cong (hbeta l hl)
    rw [Int.natCast_mul, mul_cong rfl e]
    simp only [Int.natCast_mul]
    congr 1; ac_rfl
  have hsum : ((lane W 0 * beta r 0 + lane W 1 * beta r 1 + lane W 2 * beta r 2 + lane W 3 * beta r 3 : Nat) :
      Int) % Q = fyk n idx (fun l => ((sigma n * lane W l : Nat) : Int)) % Q := by
    rw [fy_dot n idx _ hi]
    simp only [Int.natCast_add]
    exact add_cong (add_cong (add_cong (hc 0 (by decide)) (hc 1 (by decide))) (hc 2 (by decide)))
      (hc 3 (by decide))
  unfold res
  rw [← hsum, ← Int.natCast_emod]; rfl

/-- Lanes produced by the forward kernel for the six inputs at offsets
    2048·j + 32·n: bounded, and equal after scaling by sigma n to the
    state of Noble's forward NTT after its first six layers. -/
structure ForwardOut (cd : Nat → UInt8) (u : Nat → Poly) : Prop where
  bounded : ∀ j n l, j < 6 → n < 64 → l < 4 → lane (inWord cd n j) l ≤ bound n
  scaled : ∀ j n l, j < 6 → n < 64 → l < 4 →
    ((sigma n * lane (inWord cd n j) l : Nat) : Int) % Q = (s6 (u j)).getD (4*n + l) 0 % Q

theorem term_transform (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOut cd u) (j n idx : Nat)
    (hj : j < 6) (hn : n < 64) (hi : idx < 4) :
    tvq n idx (inWord cd n j) = (transformE false (u j)).getD (4*n + idx) 0 := by
  have h := forward_split (u j) (fun k => tvq (k/4) (k%4) (inWord cd (k/4) j)) ?_ (4*n+idx) (by omega)
  · simp only [show (4*n+idx)/4 = n by omega, show (4*n+idx)%4 = idx by omega] at h
    exact h
  · constructor
    intro m hm
    refine ⟨fun l => ((sigma m * lane (inWord cd m j) l : Nat) : Int), fun r hr => hf.scaled j m r hj hm hr, ?_⟩
    have o (idx : Nat) (hi : idx < 4) := out_spec m idx (inWord cd m j) hm hi (Row.cdword_lt _ _)
      (fun l hl => hf.bounded j m l hj hm hl)
    simp only [show 4*m/4 = m by omega, show 4*m%4 = 0 by omega, show (4*m+1)/4 = m by omega,
      show (4*m+1)%4 = 1 by omega, show (4*m+2)/4 = m by omega, show (4*m+2)%4 = 2 by omega,
      show (4*m+3)/4 = m by omega, show (4*m+3)%4 = 3 by omega]
    exact ⟨o 0 (by decide), o 1 (by decide), o 2 (by decide), o 3 (by decide)⟩

end

/-! The Kronecker word. -/

theorem wshl_small (s t : Nat) (hs : s ≤ 207) (ht : t < q) : wshl s t = 2^s * t := by
  unfold wshl KS.W
  rw [if_pos (by omega), Nat.mod_eq_of_lt, Nat.mul_comm]
  have : t * 2^s < 2^23 * 2^207 := Nat.mul_lt_mul_of_lt_of_le (by unfold q at ht; omega)
    (Nat.pow_le_pow_right (by decide) hs) (by decide)
  have : (2:Nat)^23 * 2^207 < 2^256 := by decide
  omega

theorem zv_kron (n idx : Nat) (W : Nat → Nat) :
    zv q (root n idx) W = kronZ (fun col => tvq n idx (W col)) := by
  have t (c : Nat) := tvq_lt n idx (W c)
  unfold zv kronZ
  show wor (wshl 11 (tvq n idx (W 4))) (wor (wshl 60 (tvq n idx (W 3))) (wor (wshl 109 (tvq n idx (W 2)))
    (wor (wshl 158 (tvq n idx (W 1))) (wshl 207 (tvq n idx (W 0)))))) = _
  simp only []
  rw [wshl_small 207 _ (by decide) (t 0), wshl_small 158 _ (by decide) (t 1),
    wshl_small 109 _ (by decide) (t 2), wshl_small 60 _ (by decide) (t 3), wshl_small 11 _ (by decide) (t 4)]
  unfold wor
  have ta := t 0; have tb := t 1; have tc := t 2; have td := t 3; have te := t 4
  clear t
  generalize tvq n idx (W 0) = a at *; generalize tvq n idx (W 1) = b at *
  generalize tvq n idx (W 2) = c at *; generalize tvq n idx (W 3) = d at *
  generalize tvq n idx (W 4) = e at *
  unfold q at *
  have s1 : 2^158 * b ||| 2^207 * a = 2^158 * (b + 2^49 * a) := by
    rw [Nat.or_comm, ← Nat.two_pow_add_eq_or_of_lt (show 2^158 * b < 2^207 by omega)]; omega
  rw [s1]
  have s2 : 2^109 * c ||| 2^158 * (b + 2^49 * a) = 2^109 * (c + 2^49 * (b + 2^49 * a)) := by
    rw [Nat.or_comm, ← Nat.two_pow_add_eq_or_of_lt (show 2^109 * c < 2^158 by omega)]; omega
  rw [s2]
  have s3 : 2^60 * d ||| 2^109 * (c + 2^49 * (b + 2^49 * a)) =
      2^60 * (d + 2^49 * (c + 2^49 * (b + 2^49 * a))) := by
    rw [Nat.or_comm, ← Nat.two_pow_add_eq_or_of_lt (show 2^60 * d < 2^109 by omega)]; omega
  rw [s3, Nat.or_comm, ← Nat.two_pow_add_eq_or_of_lt (show 2^11 * e < 2^60 by omega)]
  omega

end MLDSA.KS.Term
