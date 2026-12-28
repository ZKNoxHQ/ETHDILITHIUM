/- SPDX-License-Identifier: MIT
   L22b: the Keccak PRNG stream (`L19f.EthMLDSA.stream`) byte by byte, as `sampleInBallKeccakPacked` reads it:
   byte g is byte g % 32 (from the most significant end) of the word of block g / 32,
   keccak256(state ‖ uint64_be(g / 32)); and the 40-byte inputs that the bytecode hashes (state at 0, counter
   word at 32). -/
import L19f.Spec
import L22b.Cw
set_option autoImplicit false

namespace L22b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L19f L19f.EthMLDSA

/-- The word of block b (KECCAK256 of the state and the 8-byte big-endian counter). -/
def poolW (kec : List Nat → Nat) (st : Bytes) (b : Nat) : Nat := kec ((st ++ be64 b).map UInt8.toNat)

theorem u8 (x : Nat) : (UInt8.ofNat x).toNat = x % 256 := by simp

theorem wordBytes_length (w : Nat) : (wordBytes w).length = 32 := by simp [wordBytes]

theorem block_eq (kec : List Nat → Nat) (st : Bytes) (b : Nat) : block kec st b = wordBytes (poolW kec st b) := rfl

theorem stream_succ (kec : List Nat → Nat) (n : Nat) (inp : Bytes) :
    stream kec (n + 1) inp = stream kec n inp ++ block kec (state kec inp) n := by
  unfold stream
  rw [List.range_succ, List.flatMap_append]
  simp

theorem stream_length (kec : List Nat → Nat) (n : Nat) (inp : Bytes) : (stream kec n inp).length = 32 * n := by
  induction n with
  | zero => simp [stream]
  | succ n ih => rw [stream_succ, List.length_append, ih, block_eq, wordBytes_length]; omega

theorem wordBytes_get (w k : Nat) (hk : k < 32) :
    (wordBytes w)[k]? = some (UInt8.ofNat (w / 256 ^ (31 - k) % 256)) := by
  unfold wordBytes
  rw [List.getElem?_map, List.getElem?_range hk]
  rfl

/-- Byte g of the stream (g below its length) is byte g % 32 of the word of block g / 32. -/
theorem stream_get (kec : List Nat → Nat) (inp : Bytes) : ∀ (n g : Nat), g < 32 * n →
    (stream kec n inp)[g]? = some (UInt8.ofNat (byteAt (poolW kec (state kec inp) (g / 32)) (g % 32)))
  | 0, g, h => by omega
  | n + 1, g, h => by
    rw [stream_succ]
    by_cases hg : g < 32 * n
    · rw [List.getElem?_append_left (by rw [stream_length]; exact hg)]
      exact stream_get kec inp n g hg
    · rw [List.getElem?_append_right (by rw [stream_length]; omega), stream_length, block_eq,
        wordBytes_get _ _ (by omega), byteAt, if_pos (by omega), show g / 32 = n by omega,
        show g % 32 = g - 32 * n by omega]

theorem toNat_ofNat_byte (x : Nat) (h : x < 256) : (UInt8.ofNat x).toNat = x := by
  rw [u8]; exact Nat.mod_eq_of_lt h

theorem byteAt_lt (pool pos : Nat) : byteAt pool pos < 256 := by
  unfold byteAt; split
  · exact Nat.mod_lt _ (by decide)
  · decide

/-- The tape from g on: its head is byte g of the stream. -/
theorem tape_cons (T : Bytes) (g x : Nat) (xs : List Nat) (h : (T.drop g).map UInt8.toNat = x :: xs) :
    g < T.length ∧ T[g]?.map UInt8.toNat = some x ∧ (T.drop (g + 1)).map UInt8.toNat = xs := by
  cases e : T.drop g with
  | nil => rw [e] at h; cases h
  | cons b rest =>
    rw [e] at h
    simp only [List.map_cons, List.cons.injEq] at h
    have hl : g < T.length := by
      have := congrArg List.length e
      simp at this; omega
    refine ⟨hl, ?_, ?_⟩
    · have : (T.drop g)[0]? = some b := by rw [e]; rfl
      rw [List.getElem?_drop, Nat.add_zero] at this
      rw [this, Option.map_some, h.1]
    · rw [← List.drop_drop, e]; simpa using h.2

/-- `mstore m 0 w` holds the 32 bytes of w at 0. -/
theorem readMem_mstore0 (m : Nat → Nat) (w : Nat) : readMem (mstore m 0 w) 0 32 = (wordBytes w).map UInt8.toNat := by
  unfold readMem wordBytes
  rw [List.map_map]
  apply List.map_congr_left
  intro i hi
  have hi' := List.mem_range.mp hi
  simp only [Function.comp, mstore, Nat.zero_add]
  rw [if_pos (by omega), u8, Nat.mod_mod]

theorem be64_get (b k : Nat) (hk : k < 8) : ((be64 b).map UInt8.toNat)[k]? = some (b / 256 ^ (7 - k) % 256) := by
  unfold be64
  rw [List.map_map, List.getElem?_map, List.getElem?_range hk]
  simp only [Function.comp, u8, Option.map_some, Nat.mod_mod]

theorem counter_byte (b k : Nat) (hk : k < 8) :
    wshl 192 (b % 2^256) / 256 ^ (31 - k) % 256 = b / 256 ^ (7 - k) % 256 := by
  unfold wshl W
  rw [if_pos (by decide)]
  have : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 ∨ k = 6 ∨ k = 7 := by omega
  rcases this with h | h | h | h | h | h | h | h <;> subst h <;> simp <;> omega

/-- The 40 bytes that the refill hashes: the state (kept at 0) and the counter word stored at 32. -/
theorem readMem_refill (m : Nat → Nat) (st : Bytes) (hst : readMem m 0 32 = st.map UInt8.toNat) (b : Nat) :
    readMem (mstore m 32 (wshl 192 (b % 2^256))) 0 40 = (st ++ be64 b).map UInt8.toNat := by
  have hl : st.length = 32 := by
    have := congrArg List.length hst; simp [readMem] at this; omega
  apply List.ext_getElem?
  intro k
  by_cases hk : k < 40
  · rw [List.map_append]
    unfold readMem
    rw [List.getElem?_map, List.getElem?_range hk, Option.map_some]
    by_cases h32 : k < 32
    · rw [List.getElem?_append_left (by simp [hl]; omega), mstore, if_neg (by omega)]
      have := congrArg (fun l => l[k]?) hst
      simp only [readMem, List.getElem?_map, List.getElem?_range h32, Option.map_some, Nat.zero_add] at this
      rw [Nat.zero_add, this, List.getElem?_map]
    · rw [List.getElem?_append_right (by simp [hl]; omega), List.length_map, hl, mstore, if_pos (by omega),
        be64_get _ _ (by omega), Nat.zero_add, show 32 + 31 - k = 31 - (k - 32) by omega, counter_byte _ _ (by omega)]
  · rw [List.getElem?_eq_none (by simp [readMem]; omega), List.getElem?_eq_none (by simp [be64, hl]; omega)]

/-- The 40 bytes of block 0: the state stored at 0 and the zero word at 32. -/
theorem readMem_block0 (m : Nat → Nat) (w : Nat) :
    readMem (mstore (mstore m 0 w) 32 0) 0 40 = (wordBytes w ++ be64 0).map UInt8.toNat := by
  have h := readMem_refill (mstore m 0 w) (wordBytes w) (readMem_mstore0 m w) 0
  rwa [show wshl 192 (0 % 2^256) = 0 by decide] at h

end L22b
