/- SPDX-License-Identifier: MIT
   The sponge of the host of DFQ65X2 on the memory: specification and what each group of stores does.

   Specification. `shakeP P I n` is the first n bytes (n at most 136) of the sponge with permutation
   P on 25 lanes, rate 136 bytes and suffix 0x1f: SHAKE256 when P is Keccak-f[1600]. A lane is eight
   bytes, first byte lowest (`le64`, `laneOf`). `absorb` XORs the blocks of 136 bytes into the first
   17 lanes and permutes after each one; the last block is padded (`padBlock`). `squeeze` writes the
   lanes back as bytes.

   Memory. The host keeps the 25 lanes in 25 words (`StAt`), sends them to the helper as 800 bytes
   (`encState`, `stAt_read`, `stAt_write`), and XORs a block into them four lanes at a time
   (`xor4`), each lane taken from a word of the block by the byte reversal of Swar.lean
   (`swar_lanes`).
   xorblock_mem: the 17 stores of a block leave `xorBlock S B` in the state words.
   pad_mem: the copy of the last bytes, the byte 0x1f and the XOR of 0x80 leave `padBlock`.
   sq_word: a word packed from four lanes and reversed holds the bytes of `squeeze`. -/
import MLDSA.KS.Host.Swar

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Q
open MLDSA.KS.Dec (bt)

/-! Lanes. -/

/-- Eight bytes at `a` as a number, first byte lowest. -/
def le64 (f : Nat → Nat) (a : Nat) : Nat := wordN 8 (fun t => f (a + 7 - t)) 0

theorem le64_lt (f : Nat → Nat) (a : Nat) (hf : ∀ x, f x < 256) : le64 f a < 2^64 := by
  have := wordN_lt 8 (fun t => f (a + 7 - t)) 0 (fun i _ => hf _)
  rwa [show (256 : Nat)^8 = 2^64 by decide] at this

theorem le64_congr (f g : Nat → Nat) (a b : Nat) (h : ∀ t, t < 8 → f (a + t) = g (b + t)) : le64 f a = le64 g b := by
  apply wordN_congr
  intro i hi
  show f (a + 7 - (0 + i)) = g (b + 7 - (0 + i))
  have := h (7 - i) (by omega)
  rw [show a + 7 - (0 + i) = a + (7 - i) by omega, show b + 7 - (0 + i) = b + (7 - i) by omega]
  exact this

/-- The four lanes that the host takes from the reversed word read at `a`. -/
theorem swar_lanes (M : Nat → Nat) (hM : ∀ x, M x < 256) (a : Nat) :
    wshr 192 (swar (wordAt M a)) = le64 M a ∧
    wand (wshr 128 (swar (wordAt M a))) 0xffffffffffffffff = le64 M (a + 8) ∧
    wand (wshr 64 (swar (wordAt M a))) 0xffffffffffffffff = le64 M (a + 16) ∧
    wand (swar (wordAt M a)) 0xffffffffffffffff = le64 M (a + 24) := by
  have hW := Rec.wordAt_lt M a hM
  obtain ⟨l0, l1, l2, l3⟩ := lanes4 (swar (wordAt M a)) (swar_lt _ hW)
  have key : ∀ k, k < 4 → wordN 8 (fun t => bt t (swar (wordAt M a))) (8 * k) = le64 M (a + 8 * k) := by
    intro k hk
    apply wordN_shift
    intro i hi
    show bt (8 * k + i) (swar (wordAt M a)) = M (a + 8 * k + 7 - (0 + i))
    rw [swar_byte _ hW _ (by omega), Rec.bt_wordAt M a _ hM (by omega)]
    congr 1
    omega
  rw [l0, l1, l2, l3]
  exact ⟨key 0 (by decide), key 1 (by decide), key 2 (by decide), key 3 (by decide)⟩

/-! The state in memory. -/

/-- The 25 lanes of the state are the 25 words at `st`. -/
def StAt (M : Nat → Nat) (st : Nat) (S : Nat → Nat) : Prop := ∀ i, i < 25 → wordAt M (st + 32 * i) = S i

/-- The 800 bytes of a state: 25 words of 32 bytes. -/
def encState (S : Nat → Nat) : List Nat := (List.range 800).map fun x => bt (x % 32) (S (x / 32))

theorem encState_length (S : Nat → Nat) : (encState S).length = 800 := by simp [encState]

theorem encState_lt (S : Nat → Nat) : ∀ v ∈ encState S, v < 256 := by
  intro v hv
  obtain ⟨x, _, rfl⟩ := List.mem_map.mp hv
  exact Rec.bt_lt _ _

theorem encState_getD (S : Nat → Nat) (x : Nat) (hx : x < 800) : (encState S).getD x 0 = bt (x % 32) (S (x / 32)) :=
  getD_range_map 800 _ x hx

/-- The 800 bytes that the host sends to the helper. -/
theorem stAt_read (M : Nat → Nat) (hM : ∀ x, M x < 256) (st : Nat) (S : Nat → Nat) (h : StAt M st S) :
    readMem M st 800 = encState S := by
  apply rm_of_getD _ _ _ _ (encState_length S)
  intro j hj
  rw [encState_getD S j hj, ← h (j / 32) (by omega), Rec.bt_wordAt M _ _ hM (Nat.mod_lt _ (by decide))]
  congr 1
  omega

/-- The 800 bytes that the helper returns, written over the state. -/
theorem stAt_write (M : Nat → Nat) (st : Nat) (S : Nat → Nat) (hS : ∀ i, S i < 2^256) :
    StAt (writeMem M st (encState S)) st S := by
  intro i hi
  apply Rec.wordAt_bytes _ _ _ (hS i)
  intro j hj
  rw [wm_in _ _ _ _ (by omega) (by rw [encState_length]; omega), encState_getD S _ (by omega)]
  rw [show st + 32 * i + j - st = 32 * i + j by omega, show (32 * i + j) % 32 = j by omega,
    show (32 * i + j) / 32 = i by omega]

theorem stAt_frame (M M' : Nat → Nat) (st : Nat) (S : Nat → Nat) (h : StAt M st S)
    (hf : ∀ x, st ≤ x → x < st + 800 → M' x = M x) : StAt M' st S := by
  intro i hi
  rw [← h i hi]
  exact Rec.wordAt_congr M' M _ (fun j hj => hf _ (by omega) (by omega))

/-- One lane: the word at `st + 32 j` is XORed with `l`. -/
theorem stAt_xor (M : Nat → Nat) (st : Nat) (S : Nat → Nat) (h : StAt M st S) (j l : Nat) (hj : j < 25)
    (hv : S j ^^^ l < 2^256) :
    StAt (mstore M (st + 32 * j) (wxor (wordAt M (st + 32 * j)) l)) st (fun i => if i = j then S j ^^^ l else S i) := by
  intro i hi
  rw [h j hj]
  show wordAt _ _ = if i = j then S j ^^^ l else S i
  by_cases e : i = j
  · subst e
    rw [if_pos rfl]
    exact Rec.wordAt_mstore M _ _ hv
  · rw [if_neg e, ← h i hi]
    apply Rec.wordAt_congr
    intro t ht
    exact Rec.mstore_out M _ _ _ (by omega)

/-- The four stores of one word of a block, on the lanes at `p`, `p + 32`, `p + 64` and `p + 96`. -/
def xor4 (M : Nat → Nat) (p G : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore M p (wxor (wordAt M p) (wshr 192 G))) (p + 32)
    (wxor (wordAt (mstore M p (wxor (wordAt M p) (wshr 192 G))) (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff)))
    (p + 64) (wxor (wordAt (mstore (mstore M p (wxor (wordAt M p) (wshr 192 G))) (p + 32)
      (wxor (wordAt (mstore M p (wxor (wordAt M p) (wshr 192 G))) (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff)))
      (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff))) (p + 96)
    (wxor (wordAt (mstore (mstore (mstore M p (wxor (wordAt M p) (wshr 192 G))) (p + 32)
      (wxor (wordAt (mstore M p (wxor (wordAt M p) (wshr 192 G))) (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff)))
      (p + 64) (wxor (wordAt (mstore (mstore M p (wxor (wordAt M p) (wshr 192 G))) (p + 32)
      (wxor (wordAt (mstore M p (wxor (wordAt M p) (wshr 192 G))) (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff)))
      (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff))) (p + 96)) (wand G 0xffffffffffffffff))

theorem xor4_out (M : Nat → Nat) (p G x : Nat) (h : x < p ∨ p + 128 ≤ x) : xor4 M p G x = M x := by
  unfold xor4
  rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Rec.mstore_out _ _ _ _ (by omega)]

theorem xor4_lt (M : Nat → Nat) (p G : Nat) (hM : ∀ x, M x < 256) : ∀ x, xor4 M p G x < 256 := by
  unfold xor4
  exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hM)))

/-- Four lanes of the state after the stores of the reversed word read at `a`. -/
theorem xor4_st (M : Nat → Nat) (st : Nat) (S : Nat → Nat) (h : StAt M st S) (hS : ∀ i, S i < 2^64) (j : Nat)
    (hj : j + 4 ≤ 25) (N : Nat → Nat) (hN : ∀ x, N x < 256) (a : Nat) :
    StAt (xor4 M (st + 32 * j) (swar (wordAt N a))) st
      (fun i => if j ≤ i ∧ i < j + 4 then S i ^^^ le64 N (a + 8 * (i - j)) else S i) := by
  obtain ⟨l0, l1, l2, l3⟩ := swar_lanes N hN a
  have b : ∀ i k, S i ^^^ le64 N k < 2^256 := fun i k =>
    Nat.lt_of_lt_of_le (Nat.xor_lt_two_pow (hS i) (le64_lt N k hN)) (by decide)
  have s1 := stAt_xor M st S h j (le64 N a) (by omega) (b _ _)
  have s2 := stAt_xor _ st _ s1 (j + 1) (le64 N (a + 8)) (by omega)
    (by show (if j + 1 = j then _ else S (j + 1)) ^^^ _ < _; rw [if_neg (by omega)]; exact b _ _)
  have s3 := stAt_xor _ st _ s2 (j + 2) (le64 N (a + 16)) (by omega)
    (by
      show (if j + 2 = j + 1 then _ else if j + 2 = j then _ else S (j + 2)) ^^^ _ < _
      rw [if_neg (by omega), if_neg (by omega)]; exact b _ _)
  have s4 := stAt_xor _ st _ s3 (j + 3) (le64 N (a + 24)) (by omega)
    (by
      show (if j + 3 = j + 2 then _ else if j + 3 = j + 1 then _ else if j + 3 = j then _ else S (j + 3)) ^^^ _ < _
      rw [if_neg (by omega), if_neg (by omega), if_neg (by omega)]; exact b _ _)
  have e : xor4 M (st + 32 * j) (swar (wordAt N a)) =
      mstore (mstore (mstore (mstore M (st + 32 * j) (wxor (wordAt M (st + 32 * j)) (le64 N a))) (st + 32 * (j + 1))
        (wxor (wordAt (mstore M (st + 32 * j) (wxor (wordAt M (st + 32 * j)) (le64 N a))) (st + 32 * (j + 1)))
          (le64 N (a + 8)))) (st + 32 * (j + 2))
        (wxor (wordAt (mstore (mstore M (st + 32 * j) (wxor (wordAt M (st + 32 * j)) (le64 N a))) (st + 32 * (j + 1))
          (wxor (wordAt (mstore M (st + 32 * j) (wxor (wordAt M (st + 32 * j)) (le64 N a))) (st + 32 * (j + 1)))
          (le64 N (a + 8)))) (st + 32 * (j + 2))) (le64 N (a + 16)))) (st + 32 * (j + 3))
        (wxor (wordAt (mstore (mstore (mstore M (st + 32 * j) (wxor (wordAt M (st + 32 * j)) (le64 N a)))
          (st + 32 * (j + 1))
          (wxor (wordAt (mstore M (st + 32 * j) (wxor (wordAt M (st + 32 * j)) (le64 N a))) (st + 32 * (j + 1)))
          (le64 N (a + 8)))) (st + 32 * (j + 2))
          (wxor (wordAt (mstore (mstore M (st + 32 * j) (wxor (wordAt M (st + 32 * j)) (le64 N a))) (st + 32 * (j + 1))
          (wxor (wordAt (mstore M (st + 32 * j) (wxor (wordAt M (st + 32 * j)) (le64 N a))) (st + 32 * (j + 1)))
          (le64 N (a + 8)))) (st + 32 * (j + 2))) (le64 N (a + 16)))) (st + 32 * (j + 3))) (le64 N (a + 24))) := by
    unfold xor4
    rw [l0, l1, l2, l3, show st + 32 * (j + 1) = st + 32 * j + 32 by omega,
      show st + 32 * (j + 2) = st + 32 * j + 64 by omega, show st + 32 * (j + 3) = st + 32 * j + 96 by omega]
  rw [e]
  intro i hi
  rw [s4 i hi]
  show (if i = j + 3 then (if j + 3 = j + 2 then _ else if j + 3 = j + 1 then _ else if j + 3 = j then _ else S (j + 3)) ^^^ _
    else if i = j + 2 then (if j + 2 = j + 1 then _ else if j + 2 = j then _ else S (j + 2)) ^^^ _
    else if i = j + 1 then (if j + 1 = j then _ else S (j + 1)) ^^^ _
    else if i = j then S j ^^^ _ else S i) = if j ≤ i ∧ i < j + 4 then S i ^^^ le64 N (a + 8 * (i - j)) else S i
  by_cases c3 : i = j + 3
  · subst c3
    rw [if_pos (rfl : j + 3 = j + 3), if_neg (show ¬ j + 3 = j + 2 by omega), if_neg (show ¬ j + 3 = j + 1 by omega),
      if_neg (show ¬ j + 3 = j by omega), if_pos (show j ≤ j + 3 ∧ j + 3 < j + 4 by omega),
      show j + 3 - j = 3 by omega]
  · rw [if_neg c3]
    by_cases c2 : i = j + 2
    · subst c2
      rw [if_pos (rfl : j + 2 = j + 2), if_neg (show ¬ j + 2 = j + 1 by omega), if_neg (show ¬ j + 2 = j by omega),
        if_pos (show j ≤ j + 2 ∧ j + 2 < j + 4 by omega), show j + 2 - j = 2 by omega]
    · rw [if_neg c2]
      by_cases c1 : i = j + 1
      · subst c1
        rw [if_pos (rfl : j + 1 = j + 1), if_neg (show ¬ j + 1 = j by omega),
          if_pos (show j ≤ j + 1 ∧ j + 1 < j + 4 by omega), show j + 1 - j = 1 by omega]
      · rw [if_neg c1]
        by_cases c0 : i = j
        · subst c0
          rw [if_pos (rfl : i = i), if_pos (show i ≤ i ∧ i < i + 4 by omega), Nat.sub_self, Nat.mul_zero, Nat.add_zero]
        · rw [if_neg c0, if_neg (show ¬ (j ≤ i ∧ i < j + 4) by omega)]

/-! The specification. -/

/-- Lane i of a block of bytes. -/
def laneOf (B : List Nat) (i : Nat) : Nat := le64 (fun x => B.getD x 0) (8 * i)

/-- A block of 136 bytes XORed into the first 17 lanes. -/
def xorBlock (S : Nat → Nat) (B : List Nat) : Nat → Nat := fun i => if i < 17 then S i ^^^ laneOf B i else S i

/-- The last block: its bytes, the suffix 0x1f, zeros, and the bit 0x80 of the last byte. -/
def padBlock (B : List Nat) : List Nat :=
  (List.range 136).map fun j =>
    (if j < B.length then B.getD j 0 else if j = B.length then 0x1f else 0) ^^^ (if j = 135 then 0x80 else 0)

/-- `n` full blocks, then the padded rest. -/
def absorbN (P : (Nat → Nat) → Nat → Nat) : Nat → (Nat → Nat) → List Nat → Nat → Nat
  | 0, S, I => P (xorBlock S (padBlock I))
  | n + 1, S, I => absorbN P n (P (xorBlock S (I.take 136))) (I.drop 136)

/-- The state after the input is absorbed, from the zero state. -/
def absorb (P : (Nat → Nat) → Nat → Nat) (I : List Nat) : Nat → Nat := absorbN P (I.length / 136) (fun _ => 0) I

/-- The first n bytes of a state, n at most 136. -/
def squeeze (S : Nat → Nat) (n : Nat) : List Nat := (List.range n).map fun j => S (j / 8) / 256 ^ (j % 8) % 256

/-- The first n bytes, n at most 136, of the sponge with permutation P, rate 136 and suffix 0x1f. -/
def shakeP (P : (Nat → Nat) → Nat → Nat) (I : List Nat) (n : Nat) : List Nat := squeeze (absorb P I) n

theorem laneOf_mem (M : Nat → Nat) (ptr i : Nat) (hi : i < 17) : laneOf (readMem M ptr 136) i = le64 M (ptr + 8 * i) := by
  apply le64_congr
  intro t ht
  show (readMem M ptr 136).getD (8 * i + t) 0 = M (ptr + 8 * i + t)
  rw [rm_getD M ptr 136 _ (by omega), Nat.add_assoc]

theorem xorBlock_lt (S : Nat → Nat) (hS : ∀ i, S i < 2^64) (B : List Nat) (hB : ∀ x, B.getD x 0 < 256) :
    ∀ i, xorBlock S B i < 2^64 := by
  intro i
  unfold xorBlock
  split
  · exact Nat.xor_lt_two_pow (hS i) (le64_lt _ _ hB)
  · exact hS i

/-! A block in memory. -/

/-- The memory after the 16 stores of the four words of the block at `ptr` on the state at `st`. -/
def blockMem4 (M0 : Nat → Nat) (st ptr : Nat) : Nat → Nat :=
  xor4 (xor4 (xor4 (xor4 M0 st (swar (wordAt M0 ptr))) (st + 128)
      (swar (wordAt (xor4 M0 st (swar (wordAt M0 ptr))) (ptr + 32)))) (st + 256)
      (swar (wordAt (xor4 (xor4 M0 st (swar (wordAt M0 ptr))) (st + 128)
        (swar (wordAt (xor4 M0 st (swar (wordAt M0 ptr))) (ptr + 32)))) (ptr + 64)))) (st + 384)
      (swar (wordAt (xor4 (xor4 (xor4 M0 st (swar (wordAt M0 ptr))) (st + 128)
        (swar (wordAt (xor4 M0 st (swar (wordAt M0 ptr))) (ptr + 32)))) (st + 256)
        (swar (wordAt (xor4 (xor4 M0 st (swar (wordAt M0 ptr))) (st + 128)
          (swar (wordAt (xor4 M0 st (swar (wordAt M0 ptr))) (ptr + 32)))) (ptr + 64)))) (ptr + 96)))

/-- The memory after the 17 stores of the block: the last lane is read in the word at `ptr + 104`. -/
def blockMem (M0 : Nat → Nat) (st ptr : Nat) : Nat → Nat :=
  mstore (blockMem4 M0 st ptr) (st + 512)
    (wxor (wordAt (blockMem4 M0 st ptr) (st + 512))
      (wand (swar (wordAt (blockMem4 M0 st ptr) (ptr + 104))) 0xffffffffffffffff))

/-- A block XORed into the state: the 17 stores of the host leave `xorBlock` in the state words, and
    touch nothing outside the first 17 of them. -/
theorem xorblock_mem (M0 : Nat → Nat) (hM : ∀ x, M0 x < 256) (st ptr : Nat) (S : Nat → Nat) (h : StAt M0 st S)
    (hS : ∀ i, S i < 2^64) (hd : ptr + 136 ≤ st ∨ st + 800 ≤ ptr) :
    StAt (blockMem M0 st ptr) st (xorBlock S (readMem M0 ptr 136)) ∧ (∀ x, blockMem M0 st ptr x < 256) ∧
      (∀ x, x < st ∨ st + 544 ≤ x → blockMem M0 st ptr x = M0 x) := by
  -- the four words of the block and the last lane
  generalize e1 : xor4 M0 st (swar (wordAt M0 ptr)) = M1
  have f1 : ∀ x, x < st ∨ st + 128 ≤ x → M1 x = M0 x := fun x hx => by rw [← e1]; exact xor4_out _ _ _ _ hx
  have b1 : ∀ x, M1 x < 256 := by rw [← e1]; exact xor4_lt _ _ _ hM
  have w1 : wordAt M1 (ptr + 32) = wordAt M0 (ptr + 32) :=
    Rec.wordAt_congr _ _ _ (fun j hj => f1 _ (by omega))
  have t1 : StAt M1 st (fun i => if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (ptr + 8 * (i - 0)) else S i) := by
    have := xor4_st M0 st S h hS 0 (by decide) M0 hM ptr
    rw [Nat.mul_zero, Nat.add_zero, e1] at this
    exact this
  generalize hS1 : (fun i => if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (ptr + 8 * (i - 0)) else S i) = S1 at t1
  have c1 : ∀ i, S1 i < 2^64 := by
    intro i; rw [← hS1]; show (if _ then _ else _) < _
    split
    · exact Nat.xor_lt_two_pow (hS i) (le64_lt _ _ hM)
    · exact hS i
  unfold blockMem blockMem4
  rw [e1, w1]
  generalize e2 : xor4 M1 (st + 128) (swar (wordAt M0 (ptr + 32))) = M2
  have f2 : ∀ x, x < st ∨ st + 256 ≤ x → M2 x = M0 x := fun x hx => by
    rw [← e2, xor4_out _ _ _ _ (by omega)]; exact f1 x (by omega)
  have b2 : ∀ x, M2 x < 256 := by rw [← e2]; exact xor4_lt _ _ _ b1
  have w2 : wordAt M2 (ptr + 64) = wordAt M0 (ptr + 64) :=
    Rec.wordAt_congr _ _ _ (fun j hj => f2 _ (by omega))
  have t2 : StAt M2 st (fun i => if 4 ≤ i ∧ i < 4 + 4 then S1 i ^^^ le64 M0 (ptr + 32 + 8 * (i - 4)) else S1 i) := by
    have := xor4_st M1 st S1 t1 c1 4 (by decide) M0 hM (ptr + 32)
    rw [show st + 32 * 4 = st + 128 by omega, e2] at this
    exact this
  generalize hS2 : (fun i => if 4 ≤ i ∧ i < 4 + 4 then S1 i ^^^ le64 M0 (ptr + 32 + 8 * (i - 4)) else S1 i) = S2 at t2
  have c2 : ∀ i, S2 i < 2^64 := by
    intro i; rw [← hS2]; show (if _ then _ else _) < _
    split
    · exact Nat.xor_lt_two_pow (c1 i) (le64_lt _ _ hM)
    · exact c1 i
  rw [w2]
  generalize e3 : xor4 M2 (st + 256) (swar (wordAt M0 (ptr + 64))) = M3
  have f3 : ∀ x, x < st ∨ st + 384 ≤ x → M3 x = M0 x := fun x hx => by
    rw [← e3, xor4_out _ _ _ _ (by omega)]; exact f2 x (by omega)
  have b3 : ∀ x, M3 x < 256 := by rw [← e3]; exact xor4_lt _ _ _ b2
  have w3 : wordAt M3 (ptr + 96) = wordAt M0 (ptr + 96) :=
    Rec.wordAt_congr _ _ _ (fun j hj => f3 _ (by omega))
  have t3 : StAt M3 st (fun i => if 8 ≤ i ∧ i < 8 + 4 then S2 i ^^^ le64 M0 (ptr + 64 + 8 * (i - 8)) else S2 i) := by
    have := xor4_st M2 st S2 t2 c2 8 (by decide) M0 hM (ptr + 64)
    rw [show st + 32 * 8 = st + 256 by omega, e3] at this
    exact this
  generalize hS3 : (fun i => if 8 ≤ i ∧ i < 8 + 4 then S2 i ^^^ le64 M0 (ptr + 64 + 8 * (i - 8)) else S2 i) = S3 at t3
  have c3 : ∀ i, S3 i < 2^64 := by
    intro i; rw [← hS3]; show (if _ then _ else _) < _
    split
    · exact Nat.xor_lt_two_pow (c2 i) (le64_lt _ _ hM)
    · exact c2 i
  rw [w3]
  generalize e4 : xor4 M3 (st + 384) (swar (wordAt M0 (ptr + 96))) = M4
  have f4 : ∀ x, x < st ∨ st + 512 ≤ x → M4 x = M0 x := fun x hx => by
    rw [← e4, xor4_out _ _ _ _ (by omega)]; exact f3 x (by omega)
  have b4 : ∀ x, M4 x < 256 := by rw [← e4]; exact xor4_lt _ _ _ b3
  have w4 : wordAt M4 (ptr + 104) = wordAt M0 (ptr + 104) :=
    Rec.wordAt_congr _ _ _ (fun j hj => f4 _ (by omega))
  have t4 : StAt M4 st (fun i => if 12 ≤ i ∧ i < 12 + 4 then S3 i ^^^ le64 M0 (ptr + 96 + 8 * (i - 12)) else S3 i) := by
    have := xor4_st M3 st S3 t3 c3 12 (by decide) M0 hM (ptr + 96)
    rw [show st + 32 * 12 = st + 384 by omega, e4] at this
    exact this
  generalize hS4 : (fun i => if 12 ≤ i ∧ i < 12 + 4 then S3 i ^^^ le64 M0 (ptr + 96 + 8 * (i - 12)) else S3 i) = S4
    at t4
  have c4 : ∀ i, S4 i < 2^64 := by
    intro i; rw [← hS4]; show (if _ then _ else _) < _
    split
    · exact Nat.xor_lt_two_pow (c3 i) (le64_lt _ _ hM)
    · exact c3 i
  rw [w4, (swar_lanes M0 hM (ptr + 104)).2.2.2]
  have t5 := stAt_xor M4 st S4 t4 16 (le64 M0 (ptr + 104 + 24)) (by decide)
    (Nat.lt_of_lt_of_le (Nat.xor_lt_two_pow (c4 16) (le64_lt _ _ hM)) (by decide))
  rw [show st + 32 * 16 = st + 512 by omega] at t5
  refine ⟨?_, Rec.mstore_lt _ _ _ b4, fun x hx => by rw [Rec.mstore_out _ _ _ _ (by omega)]; exact f4 x (by omega)⟩
  intro i hi
  rw [t5 i hi]
  show (if i = 16 then S4 16 ^^^ le64 M0 (ptr + 104 + 24) else S4 i) = if i < 17 then S i ^^^ laneOf _ i else S i
  by_cases h17 : i < 17
  · rw [if_pos h17, laneOf_mem M0 ptr i h17]
    by_cases q16 : i = 16
    · subst q16
      rw [if_pos rfl, ← hS4, ← hS3, ← hS2, ← hS1]
      show (if 12 ≤ 16 ∧ 16 < 12 + 4 then _ else if 8 ≤ 16 ∧ 16 < 8 + 4 then _ else if 4 ≤ 16 ∧ 16 < 4 + 4 then _
        else if 0 ≤ 16 ∧ 16 < 0 + 4 then _ else S 16) ^^^ _ = _
      rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_neg (by decide)]
    · rw [if_neg q16, ← hS4, ← hS3, ← hS2, ← hS1]
      show (if 12 ≤ i ∧ i < 12 + 4 then (if 8 ≤ i ∧ i < 8 + 4 then (if 4 ≤ i ∧ i < 4 + 4 then
          (if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (ptr + 8 * (i - 0)) else S i) ^^^ le64 M0 (ptr + 32 + 8 * (i - 4))
          else if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (ptr + 8 * (i - 0)) else S i) ^^^
            le64 M0 (ptr + 64 + 8 * (i - 8))
          else if 4 ≤ i ∧ i < 4 + 4 then
          (if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (ptr + 8 * (i - 0)) else S i) ^^^ le64 M0 (ptr + 32 + 8 * (i - 4))
          else if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (ptr + 8 * (i - 0)) else S i) ^^^
            le64 M0 (ptr + 96 + 8 * (i - 12))
        else if 8 ≤ i ∧ i < 8 + 4 then (if 4 ≤ i ∧ i < 4 + 4 then
          (if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (ptr + 8 * (i - 0)) else S i) ^^^ le64 M0 (ptr + 32 + 8 * (i - 4))
          else if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (ptr + 8 * (i - 0)) else S i) ^^^
            le64 M0 (ptr + 64 + 8 * (i - 8))
          else if 4 ≤ i ∧ i < 4 + 4 then
          (if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (ptr + 8 * (i - 0)) else S i) ^^^ le64 M0 (ptr + 32 + 8 * (i - 4))
          else if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (ptr + 8 * (i - 0)) else S i) = _
      have cases : i < 4 ∨ (4 ≤ i ∧ i < 8) ∨ (8 ≤ i ∧ i < 12) ∨ (12 ≤ i ∧ i < 16) := by omega
      rcases cases with q | q | q | q
      · simp (disch := omega) only [if_pos, if_neg]
        rw [show ptr + 8 * (i - 0) = ptr + 8 * i by omega]
      · simp (disch := omega) only [if_pos, if_neg]
        rw [show ptr + 32 + 8 * (i - 4) = ptr + 8 * i by omega]
      · simp (disch := omega) only [if_pos, if_neg]
        rw [show ptr + 64 + 8 * (i - 8) = ptr + 8 * i by omega]
      · simp (disch := omega) only [if_pos, if_neg]
        rw [show ptr + 96 + 8 * (i - 12) = ptr + 8 * i by omega]
  · rw [if_neg h17, if_neg (by omega), ← hS4, ← hS3, ← hS2, ← hS1]
    show (if 12 ≤ i ∧ i < 12 + 4 then _ else if 8 ≤ i ∧ i < 8 + 4 then _ else if 4 ≤ i ∧ i < 4 + 4 then _
      else if 0 ≤ i ∧ i < 0 + 4 then _ else S i) = S i
    rw [if_neg (show ¬ (12 ≤ i ∧ i < 12 + 4) by omega), if_neg (show ¬ (8 ≤ i ∧ i < 8 + 4) by omega),
      if_neg (show ¬ (4 ≤ i ∧ i < 4 + 4) by omega), if_neg (show ¬ (0 ≤ i ∧ i < 0 + 4) by omega)]

/-! The padded block. -/

theorem bt_xor128 (W t : Nat) (ht : t < 32) : bt t (wxor W 128) = bt t W ^^^ (if t = 31 then 128 else 0) := by
  apply Nat.eq_of_testBit_eq
  intro b
  rw [Nat.testBit_xor, bt_testBit _ _ _ ht, bt_testBit _ _ _ ht]
  show (decide (b < 8) && (W ^^^ 128).testBit (8 * (31 - t) + b)) = _
  rw [Nat.testBit_xor, show (128 : Nat) = 2^7 from rfl, Nat.testBit_two_pow]
  by_cases h31 : t = 31
  · subst h31
    rw [if_pos rfl, Nat.testBit_two_pow]
    by_cases hb : b < 8
    · simp [hb]
    · have : ¬ 7 = b := by omega
      simp [hb, this]
  · rw [if_neg h31]
    have : ¬ 7 = 8 * (31 - t) + b := by omega
    simp [this]

/-- The memory after the host has built the last block at `d`: zeros, the last `len` bytes of the
    input, the byte 0x1f, and 0x80 XORed into the last byte. -/
def padMem (M : Nat → Nat) (d ptr len : Nat) (Z : List Nat) : Nat → Nat :=
  mstore (writeMem (writeMem (writeMem M d Z) d (readMem (writeMem M d Z) ptr len)) (d + len) [31]) (d + 104)
    (wxor (wordAt (writeMem (writeMem (writeMem M d Z) d (readMem (writeMem M d Z) ptr len)) (d + len) [31]) (d + 104))
      128)

theorem pad_mem (M : Nat → Nat) (hM : ∀ x, M x < 256) (d ptr len : Nat) (Z : List Nat) (hZl : Z.length = 136)
    (hZ : ∀ i, i < 136 → Z.getD i 0 = 0) (hlen : len < 136) (hd : ptr + len ≤ d ∨ d + 136 ≤ ptr) :
    readMem (padMem M d ptr len Z) d 136 = padBlock (readMem M ptr len) ∧
    (∀ x, padMem M d ptr len Z x < 256) ∧ (∀ x, x < d ∨ d + 136 ≤ x → padMem M d ptr len Z x = M x) := by
  have hZb : ∀ v ∈ Z, v < 256 := by
    intro v hv
    obtain ⟨i, hi, rfl⟩ := List.getElem_of_mem hv
    have := hZ i (by omega)
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi] at this
    simp only [Option.getD_some] at this
    omega
  generalize eF : writeMem (writeMem (writeMem M d Z) d (readMem (writeMem M d Z) ptr len)) (d + len) [31] = F
  have bF : ∀ x, F x < 256 := by
    rw [← eF]
    refine Rec.wm_lt _ _ _ (Rec.wm_lt _ _ _ (Rec.wm_lt _ _ _ hM hZb) (Rec.rm_lt _ _ _ (Rec.wm_lt _ _ _ hM hZb))) ?_
    intro v hv
    simp only [List.mem_singleton] at hv
    omega
  have vF : ∀ j, j < 136 → F (d + j) = if j < len then M (ptr + j) else if j = len then 31 else 0 := by
    intro j hj
    rw [← eF]
    by_cases h1 : j = len
    · subst h1
      rw [if_neg (Nat.lt_irrefl _), if_pos rfl, wm_in _ _ _ _ (Nat.le_refl _) (by simp), Nat.sub_self]
      rfl
    · rw [wm_out _ _ _ _ (by simp; omega)]
      by_cases h2 : j < len
      · rw [if_pos h2, wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), Nat.add_sub_cancel_left,
          rm_getD _ _ _ _ h2, wm_out _ _ _ _ (by omega)]
      · rw [if_neg h2, if_neg h1, wm_out _ _ _ _ (by rw [rm_length]; omega), wm_in _ _ _ _ (by omega) (by omega),
          Nat.add_sub_cancel_left, hZ j hj]
  have oF : ∀ x, x < d ∨ d + 136 ≤ x → F x = M x := by
    intro x hx
    rw [← eF, wm_out _ _ _ _ (by simp; omega), wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by omega)]
  unfold padMem
  rw [eF]
  refine ⟨?_, Rec.mstore_lt _ _ _ bF, fun x hx => by rw [Rec.mstore_out _ _ _ _ (by omega)]; exact oF x hx⟩
  apply rm_of_getD _ _ _ _ (by simp [padBlock])
  intro j hj
  unfold padBlock
  rw [getD_range_map 136 _ j hj, rm_length]
  have rhs : (if j < len then (readMem M ptr len).getD j 0 else if j = len then 31 else 0) =
      (if j < len then M (ptr + j) else if j = len then 31 else 0) := by
    by_cases h2 : j < len
    · rw [if_pos h2, if_pos h2, rm_getD _ _ _ _ h2]
    · rw [if_neg h2, if_neg h2]
  rw [rhs]
  by_cases h104 : 104 ≤ j
  · rw [show d + j = d + 104 + (j - 104) by omega, Rec.mstore_in _ _ _ _ (by omega), bt_xor128 _ _ (by omega),
      Rec.bt_wordAt F _ _ bF (by omega), show d + 104 + (j - 104) = d + j by omega, vF j hj]
    by_cases h135 : j = 135
    · rw [if_pos (show j - 104 = 31 by omega), if_pos h135]
    · rw [if_neg (show ¬ j - 104 = 31 by omega), if_neg h135]
  · rw [Rec.mstore_out _ _ _ _ (by omega), vF j hj, if_neg (show ¬ j = 135 by omega), Nat.xor_zero]

/-! The output words. -/

/-- Four lanes in a word, the first one highest, as the host packs them before the byte reversal. -/
def pack (a b c d : Nat) : Nat := wor (wor (wshl 192 a) (wshl 128 b)) (wor (wshl 64 c) d)

theorem pack_eq (a b c d : Nat) (ha : a < 2^64) (hb : b < 2^64) (hc : c < 2^64) (hd : d < 2^64) :
    pack a b c d = ((a * 2^64 + b) * 2^64 + c) * 2^64 + d := by
  rw [pack, wor, wor, wor, wshl, wshl, wshl, W]
  rw [if_pos (by decide), if_pos (by decide), if_pos (by decide), Nat.mod_eq_of_lt (by omega),
    Nat.mod_eq_of_lt (by omega), Nat.mod_eq_of_lt (by omega)]
  have e1 : c * 2^64 ||| d = 2^64 * c + d := by
    rw [Nat.mul_comm]; exact (Nat.two_pow_add_eq_or_of_lt hd c).symm
  have e2 : a * 2^192 ||| b * 2^128 = 2^128 * (2^64 * a + b) := by
    rw [show a * 2^192 = 2^192 * a by omega]
    rw [← Nat.two_pow_add_eq_or_of_lt (show b * 2^128 < 2^192 by omega) a]
    omega
  rw [e1, e2, ← Nat.two_pow_add_eq_or_of_lt (show 2^64 * c + d < 2^128 by omega)]
  omega

/-- The eight bytes of a lane, highest first, are the last eight bytes of its word. -/
theorem lane_bytes (L : Nat) (hL : L < 2^64) : wordN 8 (fun u => bt (24 + u) L) 0 = L := by
  have e := word_bt L (Nat.lt_of_lt_of_le hL (by decide))
  have s := wordN_add 24 8 (fun t => bt t L) 0
  have b0 := wordN_lt 8 (fun t => bt t L) 24 (fun i _ => Rec.bt_lt _ _)
  simp only [Nat.zero_add, Nat.reduceAdd] at s
  rw [s] at e
  have sh : wordN 8 (fun u => bt (24 + u) L) 0 = wordN 8 (fun t => bt t L) 24 :=
    wordN_shift 8 _ _ 0 24 (fun i _ => by show bt (24 + (0 + i)) L = bt (24 + i) L; rw [Nat.zero_add])
  rw [sh]
  generalize wordN 24 (fun t => bt t L) 0 = A at *
  generalize wordN 8 (fun t => bt t L) 24 = B at *
  rw [show (256 : Nat)^8 = 18446744073709551616 by decide] at e b0
  rw [show (2 : Nat)^64 = 18446744073709551616 by decide] at hL
  omega

/-- Byte 8k + v of a packed word is byte v of lane k, highest first. -/
theorem pack_bt (L : Nat → Nat) (hL : ∀ k, L k < 2^64) (k v : Nat) (hk : k < 4) (hv : v < 8) :
    bt (8 * k + v) (pack (L 0) (L 1) (L 2) (L 3)) = L k / 256 ^ (7 - v) % 256 := by
  have eg : wordAt (fun x => bt (24 + x % 8) (L (x / 8))) 0 = pack (L 0) (L 1) (L 2) (L 3) := by
    rw [wordAt_eq, pack_eq _ _ _ _ (hL 0) (hL 1) (hL 2) (hL 3)]
    have s1 := wordN_add 8 24 (fun x => bt (24 + x % 8) (L (x / 8))) 0
    have s2 := wordN_add 8 16 (fun x => bt (24 + x % 8) (L (x / 8))) 8
    have s3 := wordN_add 8 8 (fun x => bt (24 + x % 8) (L (x / 8))) 16
    simp only [Nat.zero_add, Nat.reduceAdd] at s1 s2 s3
    have q : ∀ j, j < 4 → wordN 8 (fun x => bt (24 + x % 8) (L (x / 8))) (8 * j) = L j := by
      intro j hj
      rw [← lane_bytes (L j) (hL j)]
      apply wordN_shift
      intro i hi
      show bt (24 + (8 * j + i) % 8) (L ((8 * j + i) / 8)) = bt (24 + (0 + i)) (L j)
      rw [show (8 * j + i) % 8 = i by omega, show (8 * j + i) / 8 = j by omega, Nat.zero_add]
    have q0 := q 0 (by decide); have q1 := q 1 (by decide); have q2 := q 2 (by decide); have q3 := q 3 (by decide)
    simp only [Nat.mul_zero, Nat.reduceMul] at q0 q1 q2 q3
    rw [s1, s2, s3, q0, q1, q2, q3]
    have := hL 0; have := hL 1; have := hL 2; have := hL 3
    rw [show (256 : Nat)^24 = 2^192 by decide, show (256 : Nat)^16 = 2^128 by decide, show (256 : Nat)^8 = 2^64 by decide]
    omega
  rw [← eg, Rec.bt_wordAt _ 0 _ (fun x => Rec.bt_lt _ _) (by omega), Nat.zero_add,
    show (8 * k + v) % 8 = v by omega, show (8 * k + v) / 8 = k by omega]
  unfold bt
  rw [if_pos (by omega), show 31 - (24 + v) = 7 - v by omega]

theorem pack_lt (a b c d : Nat) (ha : a < 2^64) (hb : b < 2^64) (hc : c < 2^64) (hd : d < 2^64) :
    pack a b c d < 2^256 := by
  rw [pack_eq a b c d ha hb hc hd]
  omega

/-- Byte t of the reversed word packed from four lanes: byte t mod 8 of lane ⌊t/8⌋, lowest first. -/
theorem pack_byte (L : Nat → Nat) (hL : ∀ k, L k < 2^64) (t : Nat) (ht : t < 32) :
    bt t (swar (pack (L 0) (L 1) (L 2) (L 3))) = L (t / 8) / 256 ^ (t % 8) % 256 := by
  rw [swar_byte _ (pack_lt _ _ _ _ (hL 0) (hL 1) (hL 2) (hL 3)) t ht,
    show 8 * (t / 8) + 7 - t % 8 = 8 * (t / 8) + (7 - t % 8) by omega, pack_bt L hL (t / 8) (7 - t % 8) (by omega) (by omega),
    show 7 - (7 - t % 8) = t % 8 by omega]

/-- The two output words: the first 64 bytes of `squeeze`. -/
theorem sq_mem (M : Nat → Nat) (S : Nat → Nat) (hS : ∀ k, S k < 2^64) (a : Nat) :
    readMem (mstore (mstore M (a + 32) (swar (pack (S 4) (S 5) (S 6) (S 7)))) a (swar (pack (S 0) (S 1) (S 2) (S 3))))
      a 64 = squeeze S 64 := by
  apply rm_of_getD _ _ _ _ (by simp [squeeze])
  intro j hj
  unfold squeeze
  rw [getD_range_map 64 _ j hj]
  by_cases h : j < 32
  · rw [Rec.mstore_in _ _ _ _ h, pack_byte S hS j h]
  · rw [Rec.mstore_out _ _ _ _ (by omega), show a + j = a + 32 + (j - 32) by omega, Rec.mstore_in _ _ _ _ (by omega),
      pack_byte (fun k => S (4 + k)) (fun k => hS _) (j - 32) (by omega)]
    show S (4 + (j - 32) / 8) / 256 ^ ((j - 32) % 8) % 256 = _
    rw [show 4 + (j - 32) / 8 = j / 8 by omega, show (j - 32) % 8 = j % 8 by omega]

end MLDSA.KS.Host
