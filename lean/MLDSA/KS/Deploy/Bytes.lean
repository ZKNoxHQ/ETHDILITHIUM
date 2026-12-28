/- SPDX-License-Identifier: MIT
   Bytes held in big numbers, for the kernel.

   * `Tr`: a binary trie of 32-byte big-endian words (`cByte`), for the init code and the terminal kernel.
   * A memory of TOP bytes as one big-endian number N (`getB`, `segN`, `putN`): one read or write is a few
     operations on N, which the kernel does with GMP. `segN_byte` and `putN_byte` relate them to bytes. -/
import MLDSA.KS.Deploy.Model

set_option linter.deprecated false

namespace MLDSA.KS.Deploy

inductive Tr where
  | lf (v : Nat)
  | nd (l r : Tr)

def tget : Nat → Tr → Nat → Nat
  | _, .lf v, _ => v
  | 0, .nd _ _, _ => 0
  | d + 1, .nd l r, a => if a % 2 = 0 then tget d l (a / 2) else tget d r (a / 2)

/-- Byte p of data held as a trie of depth 10 of 32-byte big-endian words. -/
def cByte (T : Tr) (p : Nat) : Nat := (tget 10 T (p / 32) >>> (8 * (31 - p % 32))) % 256

/-- (x % 2^m) / 2^k % 2^j = x / 2^k % 2^j when k + j ≤ m. -/
theorem mod_div_mod (x m k j : Nat) (h : k + j ≤ m) : (x % 2 ^ m) / 2 ^ k % 2 ^ j = x / 2 ^ k % 2 ^ j := by
  conv => rhs; rw [← Nat.div_add_mod x (2 ^ m)]
  obtain ⟨r, rfl⟩ : ∃ r, m = k + j + r := ⟨m - (k + j), by omega⟩
  rw [show 2 ^ (k + j + r) = 2 ^ k * (2 ^ j * 2 ^ r) by rw [Nat.pow_add, Nat.pow_add, Nat.mul_assoc]]
  rw [Nat.mul_assoc, Nat.add_comm, Nat.add_mul_div_left _ _ (Nat.pow_pos (by decide))]
  rw [show 2 ^ j * 2 ^ r * (x / (2 ^ k * (2 ^ j * 2 ^ r))) = 2 ^ j * (2 ^ r * (x / (2 ^ k * (2 ^ j * 2 ^ r)))) by
    rw [Nat.mul_assoc]]
  rw [Nat.add_mul_mod_self_left]

theorem split_div (H v r s k : Nat) (hr : r < 2 ^ s) :
    (H * 2 ^ (s + k) + v * 2 ^ s + r) / 2 ^ s = H * 2 ^ k + v := by
  have e : H * 2 ^ (s + k) + v * 2 ^ s + r = r + (H * 2 ^ k + v) * 2 ^ s := by
    rw [Nat.pow_add, Nat.add_mul, Nat.mul_comm (2 ^ s) (2 ^ k), Nat.mul_assoc]; omega
  rw [e, Nat.add_mul_div_right _ _ (Nat.pow_pos (by decide)), Nat.div_eq_of_lt hr, Nat.zero_add]

theorem split_mod (H v r s k : Nat) :
    (H * 2 ^ (s + k) + v * 2 ^ s + r) % 2 ^ s = r % 2 ^ s := by
  have e : H * 2 ^ (s + k) + v * 2 ^ s + r = r + (H * 2 ^ k + v) * 2 ^ s := by
    rw [Nat.pow_add, Nat.add_mul, Nat.mul_comm (2 ^ s) (2 ^ k), Nat.mul_assoc]; omega
  rw [e, Nat.add_mul_mod_self_right]

theorem split_hi (H v r s k j : Nat) (hv : v < 2 ^ k) (hr : r < 2 ^ s) (hj : s + k ≤ j) :
    (H * 2 ^ (s + k) + v * 2 ^ s + r) / 2 ^ j = (H * 2 ^ (s + k)) / 2 ^ j := by
  have hlow : v * 2 ^ s + r < 2 ^ (s + k) := by
    rw [Nat.pow_add]
    have : v * 2 ^ s + 2 ^ s ≤ 2 ^ k * 2 ^ s := by rw [← Nat.succ_mul]; exact Nat.mul_le_mul_right _ hv
    rw [Nat.mul_comm (2 ^ s)]; omega
  obtain ⟨d, rfl⟩ : ∃ d, j = s + k + d := ⟨j - (s + k), by omega⟩
  rw [Nat.pow_add 2 (s + k) d, ← Nat.div_div_eq_div_mul, ← Nat.div_div_eq_div_mul, Nat.add_assoc, Nat.add_comm,
    Nat.add_mul_div_right _ _ (Nat.pow_pos (by decide)), Nat.div_eq_of_lt hlow, Nat.zero_add,
    Nat.mul_div_cancel _ (Nat.pow_pos (by decide))]

/-- Byte x of a memory of TOP bytes held big-endian in N. -/
def getB (TOP N x : Nat) : Nat := N / 2 ^ (8 * (TOP - 1 - x)) % 256

/-- n bytes from a, as one big-endian number. -/
def segN (TOP N a n : Nat) : Nat := N / 2 ^ (8 * (TOP - a - n)) % 2 ^ (8 * n)

/-- Byte i of a big-endian number of n bytes. -/
def nthB (n v i : Nat) : Nat := v / 2 ^ (8 * (n - 1 - i)) % 256

theorem segN_byte (TOP N a n i : Nat) (hi : i < n) (ha : a + n ≤ TOP) :
    nthB n (segN TOP N a n) i = getB TOP N (a + i) := by
  unfold nthB segN getB
  rw [show (256 : Nat) = 2 ^ 8 from rfl, mod_div_mod _ _ _ _ (by omega), Nat.div_div_eq_div_mul, ← Nat.pow_add]
  congr 3
  omega

/-- N with the n bytes at a replaced by the big-endian number v (v < 2^(8n)). -/
def putN (TOP N a n v : Nat) : Nat :=
  N / 2 ^ (8 * (TOP - a)) * 2 ^ (8 * (TOP - a)) + v * 2 ^ (8 * (TOP - a - n)) + N % 2 ^ (8 * (TOP - a - n))

theorem putN_byte (TOP N a n v x : Nat) (hv : v < 2 ^ (8 * n)) (ha : a + n ≤ TOP) (hx : x < TOP) :
    getB TOP (putN TOP N a n v) x = if a ≤ x ∧ x < a + n then nthB n v (x - a) else getB TOP N x := by
  unfold getB putN nthB
  have p256 : (256 : Nat) = 2 ^ 8 := rfl
  have hcs : 8 * (TOP - a) = 8 * (TOP - a - n) + 8 * n := by omega
  rw [hcs]
  have hr := Nat.mod_lt N (Nat.pow_pos (n := 8 * (TOP - a - n)) (by decide : 0 < 2))
  by_cases h1 : a ≤ x ∧ x < a + n
  · rw [if_pos h1]
    have e2 : 8 * (TOP - 1 - x) = 8 * (TOP - a - n) + 8 * (n - 1 - (x - a)) := by omega
    rw [e2, Nat.pow_add 2 (8 * (TOP - a - n)) (8 * (n - 1 - (x - a))), ← Nat.div_div_eq_div_mul, split_div _ _ _ _ _ hr, p256,
      ← mod_div_mod (N / 2 ^ (8 * (TOP - a - n) + 8 * n) * 2 ^ (8 * n) + v) (8 * n) _ 8 (by omega),
      Nat.add_comm, Nat.add_mul_mod_self_right, Nat.mod_eq_of_lt hv]
  · rw [if_neg h1]
    by_cases h2 : x < a
    · rw [split_hi _ _ _ _ _ _ hv hr (by omega)]
      have e2 : 8 * (TOP - 1 - x) = 8 * (TOP - a - n) + 8 * n + (8 * (TOP - 1 - x) - (8 * (TOP - a - n) + 8 * n)) := by omega
      rw [e2, Nat.pow_add 2 (8 * (TOP - a - n) + 8 * n), ← Nat.div_div_eq_div_mul, ← Nat.div_div_eq_div_mul N,
        Nat.mul_div_cancel _ (Nat.pow_pos (by decide))]
    · have h3 : 8 * (TOP - 1 - x) + 8 ≤ 8 * (TOP - a - n) := by omega
      rw [p256, ← mod_div_mod _ _ _ 8 h3, ← mod_div_mod N _ _ 8 h3, split_mod, Nat.mod_mod]


theorem ofBE_foldl (l : List Nat) (acc : Nat) :
    l.foldl (fun acc b => acc * 256 + b) acc = acc * 256 ^ l.length + ofBE l := by
  induction l generalizing acc with
  | nil => simp [ofBE]
  | cons b l ih =>
    simp only [List.foldl_cons, ofBE, List.length_cons]
    rw [ih, ih (0 * 256 + b), Nat.pow_succ]
    simp only [Nat.zero_mul, Nat.zero_add, Nat.add_mul]
    rw [Nat.mul_assoc acc 256, Nat.mul_comm 256 (256 ^ l.length)]
    omega

theorem ofBE_cons (b : Nat) (l : List Nat) : ofBE (b :: l) = b * 256 ^ l.length + ofBE l := by
  unfold ofBE
  simp only [List.foldl_cons, ofBE_foldl, Nat.zero_mul, Nat.zero_add]

theorem ofBE_lt (l : List Nat) (h : ∀ b ∈ l, b < 256) : ofBE l < 2 ^ (8 * l.length) := by
  induction l with
  | nil => simp [ofBE]
  | cons b l ih =>
    rw [ofBE_cons, List.length_cons, Nat.mul_succ, Nat.pow_add, show (2 : Nat) ^ 8 = 256 from rfl, Nat.pow_mul,
      show (2 : Nat) ^ 8 = 256 from rfl]
    have h1 := ih (fun x hx => h x (List.mem_cons_of_mem _ hx))
    rw [Nat.pow_mul, show (2 : Nat) ^ 8 = 256 from rfl] at h1
    have h2 := h b (List.mem_cons_self ..)
    have : b * 256 ^ l.length + ofBE l < (b + 1) * 256 ^ l.length := by rw [Nat.succ_mul]; omega
    have : (b + 1) * 256 ^ l.length ≤ 256 * 256 ^ l.length := Nat.mul_le_mul_right _ h2
    rw [Nat.mul_comm (256 ^ l.length)]
    omega

theorem nthB_ofBE (l : List Nat) (h : ∀ b ∈ l, b < 256) (i : Nat) (hi : i < l.length) :
    nthB l.length (ofBE l) i = l.getD i 0 := by
  induction l generalizing i with
  | nil => simp at hi
  | cons b l ih =>
    have hl := fun x hx => h x (List.mem_cons_of_mem _ hx)
    have hb := h b (List.mem_cons_self ..)
    have hV := ofBE_lt l hl
    rw [List.length_cons] at hi ⊢
    unfold nthB
    rw [ofBE_cons]
    cases i with
    | zero =>
      simp only [Nat.sub_zero, Nat.add_sub_cancel, List.getD_cons_zero]
      rw [show 256 ^ l.length = 2 ^ (8 * l.length) by rw [Nat.pow_mul]; try rfl, Nat.add_comm,
        Nat.add_mul_div_right _ _ (Nat.pow_pos (by decide)), Nat.div_eq_of_lt hV, Nat.zero_add, Nat.mod_eq_of_lt hb]
    | succ j =>
      rw [List.getD_cons_succ, ← ih hl j (by omega)]
      unfold nthB
      have e : 256 ^ l.length = 2 ^ (8 * (l.length - 1 - j)) * 2 ^ (8 * (j + 1)) := by
        rw [← Nat.pow_add, show 8 * (l.length - 1 - j) + 8 * (j + 1) = 8 * l.length by omega, Nat.pow_mul]; try rfl
      rw [show l.length + 1 - 1 - (j + 1) = l.length - 1 - j by omega, e, Nat.add_comm, ← Nat.mul_assoc,
        Nat.mul_comm b, Nat.mul_assoc, Nat.add_mul_div_left _ _ (Nat.pow_pos (by decide : 0 < 2)),
        show 2 ^ (8 * (j + 1)) = 256 * 2 ^ (8 * j) by rw [Nat.mul_succ, Nat.pow_add, Nat.mul_comm]; try rfl]
      rw [Nat.mul_left_comm, Nat.add_mul_mod_self_left]

theorem nthB_word (v i : Nat) (hi : i < 32) : nthB 32 (v % 2 ^ 256) i = v / 256 ^ (31 - i) % 256 := by
  unfold nthB
  rw [show (256 : Nat) = 2 ^ 8 from rfl, show 2 ^ 256 = 2 ^ (8 * 32) from rfl, mod_div_mod _ _ _ _ (by omega),
    ← Nat.pow_mul]
  all_goals (try congr 3) <;> omega

end MLDSA.KS.Deploy
