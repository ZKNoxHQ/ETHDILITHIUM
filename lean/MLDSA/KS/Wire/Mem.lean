/- SPDX-License-Identifier: MIT
   Memory and calldata facts for the wire front end: consecutive MSTORE as one write of bytes
   (`wordsMem_eq`), the bytes of a word as `Key.wordBE` writes them (`wordBE_bytes`), and a group of
   23 calldata bytes as the big-endian integer of `Wire.group` (`cdword_div72`). -/
import MLDSA.KS.Wire.Base
import MLDSA.KS.Mem
import MLDSA.Key

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2

/-- The 32 bytes that MSTORE writes for a word: big-endian, the word taken modulo 2^256. -/
def wbytes (w : Nat) : List Nat := (List.range 32).map fun j => w / 256 ^ (31 - j) % 256

theorem wbytes_length (w : Nat) : (wbytes w).length = 32 := by simp [wbytes]

/-- MSTORE of the words `ws` at d, d + 32, ... -/
def wordsMem (mem : Nat → Nat) (d : Nat) : List Nat → (Nat → Nat)
  | [] => mem
  | w :: ws => wordsMem (mstore mem d w) (d + 32) ws

theorem flatMap_wbytes_length (ws : List Nat) : (ws.flatMap wbytes).length = 32 * ws.length := by
  induction ws with
  | nil => rfl
  | cons w ws ih => rw [List.flatMap_cons, List.length_append, ih, wbytes_length, List.length_cons]; omega

theorem wordsMem_eq (ws : List Nat) : ∀ (mem : Nat → Nat) (d : Nat),
    wordsMem mem d ws = writeMem mem d (ws.flatMap wbytes) := by
  induction ws with
  | nil =>
    intro mem d
    funext x
    simp only [wordsMem, writeMem, List.flatMap_nil, List.length_nil]
    rw [if_neg (by omega)]
  | cons w ws ih =>
    intro mem d
    rw [wordsMem, ih]
    funext x
    unfold writeMem mstore
    rw [List.flatMap_cons, List.length_append, wbytes_length]
    simp only [List.getD_eq_getElem?_getD]
    by_cases h1 : d + 32 ≤ x ∧ x < d + 32 + (ws.flatMap wbytes).length
    · rw [if_pos h1, if_pos (by omega), List.getElem?_append_right (by rw [wbytes_length]; omega),
        wbytes_length, show x - d - 32 = x - (d + 32) by omega]
    · rw [if_neg h1]
      by_cases h2 : d ≤ x ∧ x < d + 32
      · rw [if_pos h2, if_pos (by omega), List.getElem?_append_left (by rw [wbytes_length]; omega)]
        simp only [wbytes, List.getElem?_map, List.getElem?_range (show x - d < 32 by omega),
          Option.map_some, Option.getD_some]
        rw [show d + 31 - x = 31 - (x - d) by omega]
      · rw [if_neg h2, if_neg (by omega)]

/-- `Key.wordBE`: the same bytes. -/
theorem wordBE_bytes (n : Nat) : (wordBE n).map UInt8.toNat = wbytes n := by
  unfold wordBE emitLE wbytes
  apply List.ext_getElem
  · simp
  · intro i h1 h2
    simp only [List.length_map, List.length_reverse, List.length_range] at h1
    simp only [List.getElem_map, List.getElem_reverse, List.getElem_range, List.length_map, List.length_range]
    rw [UInt8.toNat_ofNat', Nat.shiftRight_eq_div_pow, show 32 - 1 - i = 31 - i by omega,
      show 2 ^ (8 * (31 - i)) = 256 ^ (31 - i) by rw [Nat.pow_mul]]

/-- The big-endian integer of a list of bytes (`MLDSA.big`) as a fold. -/
theorem big_append (l : Bytes) (b : UInt8) : MLDSA.big (l ++ [b]) = 256 * MLDSA.big l + b.toNat := by
  simp [MLDSA.big, little]

theorem big_bytes (f : Nat → UInt8) (a : Nat) : ∀ n,
    MLDSA.big ((List.range n).map fun i => f (a + i)) = wordN n (fun x => (f x).toNat) a := by
  intro n
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [List.range_succ, List.map_append, List.map_singleton, big_append, ih, wordN_succ]
    omega

/-- A group of 23 bytes of calldata: CALLDATALOAD shifted right by 72 bits. -/
theorem cdword_div72 (cd : Nat → UInt8) (a : Nat) :
    cdword cd a / 2^72 = MLDSA.big ((List.range 23).map fun i => cd (a + i)) := by
  rw [big_bytes, cdword_eq, show (32 : Nat) = 23 + 9 from rfl, wordN_add]
  have h9 := wordN_lt 9 (fun x => (cd x).toNat) (a + 23) (fun i _ => (cd _).toNat_lt)
  rw [show (256 : Nat) ^ 9 = 2^72 by decide] at h9 ⊢
  rw [Nat.mul_comm, Nat.mul_add_div (by decide), Nat.div_eq_of_lt h9, Nat.add_zero]

theorem cdword_div72_lt (cd : Nat → UInt8) (a : Nat) : cdword cd a / 2^72 < 2^184 := by
  rw [cdword_div72, big_bytes]
  have := wordN_lt 23 (fun x => (cd x).toNat) a (fun i _ => (cd _).toNat_lt)
  rw [show (256 : Nat) ^ 23 = 2^184 by decide] at this
  exact this

end MLDSA.KS.Wire
