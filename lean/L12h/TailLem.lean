/- SPDX-License-Identifier: MIT
   L12h: list and word lemmas for the tail of the accept path (2452 -> RETURN). -/
import L12h.RowStep

set_option autoImplicit false

namespace L12h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g

/-- The digest bytes in the calldata. -/
theorem vi_dig (blob sig : List Nat) (dg : Bytes) (hd : dg.length = 32) (i : Nat) (hi : i < 32) :
    (cdOfL (verifyInput blob (dg.map UInt8.toNat) sig) (36 + i)).toNat = (dg.getD i 0).toNat := by
  have := cd_mid (pre4 ++ wbytes 96) (wbytes (128 + blob.length) ++ (wbytes blob.length ++ (blob ++
    (wbytes sig.length ++ (sig ++ List.replicate (ceil32 sig.length - sig.length) 0))))) dg i (by omega)
  have e : (pre4 ++ wbytes 96).length = 36 := by simp [pre4, wbytes_length]
  rw [e] at this
  rw [vi_eq, ← this]
  simp only [List.append_assoc]

theorem tr65 (B : List UInt8) : (decodeBlob .l65 B).tr = B.drop 38048 := rfl

/-- The bytes of tr in the calldata. -/
theorem vi_tr (dig sig : List Nat) (hd : dig.length = 32) (B : List UInt8) (hB : B.length = 38112) (j : Nat)
    (hj : j < 64) :
    (cdOfL (verifyInput (B.map UInt8.toNat) dig sig) (38180 + j)).toNat = ((decodeBlob .l65 B).tr.getD j 0).toNat := by
  rw [show 38180 + j = 132 + (38048 + j) by omega, vi_blob _ _ _ hd B rfl _ (by omega), tr65,
    MLDSA.KS.Host.getD_drop']

theorem getD_map_toNat (l : List UInt8) (j : Nat) : (l.map UInt8.toNat).getD j 0 = (l.getD j 0).toNat := by
  simp only [List.getD_eq_getElem?_getD, List.getElem?_map]
  cases l[j]? <;> rfl

theorem toNat_ofNat_mod (n : Nat) : (UInt8.ofNat n).toNat = n % 256 := rfl

theorem flat_len {α : Type} (f : Nat → List α) (hf : ∀ i, (f i).length = 128) :
    ∀ n, ((List.range n).flatMap f).length = 128 * n
  | 0 => rfl
  | n+1 => by
    rw [List.range_succ, List.flatMap_append, List.length_append, flat_len f hf n]
    simp [hf]
    omega

theorem flat_getD {α : Type} (f : Nat → List α) (d : α) (hf : ∀ i, (f i).length = 128) :
    ∀ n i t, i < n → t < 128 → ((List.range n).flatMap f).getD (128 * i + t) d = (f i).getD t d
  | 0, _, _, h, _ => absurd h (Nat.not_lt_zero _)
  | n+1, i, t, h, ht => by
    rw [List.range_succ, List.flatMap_append]
    have hl := flat_len f hf n
    by_cases hi : i < n
    · rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by rw [hl]; omega), ← List.getD_eq_getElem?_getD]
      exact flat_getD f d hf n i t hi ht
    · have e : i = n := by omega
      subst e
      rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by rw [hl]; omega), hl,
        show 128 * i + t - 128 * i = t by omega, ← List.getD_eq_getElem?_getD]
      simp

/-- A byte of a word whose bytes are bytes. -/
theorem wordN_byte_loc (f : Nat → Nat) (a j : Nat) (h : ∀ i, i < 32 → f (a + i) < 256) (hj : j < 32) :
    wordN 32 f a / 256 ^ (31 - j) % 256 = f (a + j) := by
  have e : wordN 32 f a = wordN 32 (fun x => f x % 256) a :=
    wordN_congr' 32 _ _ a a (fun t ht => (Nat.mod_eq_of_lt (h t ht)).symm)
  rw [e, MLDSA.KS.Q.wordN_byte (fun x => f x % 256) a (fun x => Nat.mod_lt _ (by decide)) 32 j hj]
  exact Nat.mod_eq_of_lt (h j hj)

theorem word_eq_iff (f g : Nat → Nat) (a b : Nat) (hf : ∀ i, i < 32 → f (a + i) < 256)
    (hg : ∀ i, i < 32 → g (b + i) < 256) : wordAt f a = wordAt g b ↔ readMem f a 32 = readMem g b 32 := by
  constructor
  · intro h
    apply (MLDSA.KS.Q.rm_eq_iff _ _ _ _ (rm_length' _ _ _)).mpr
    intro j hj
    rw [MLDSA.KS.Q.rm_getD _ _ _ _ hj, ← wordN_byte_loc f a j hf hj, ← wordN_byte_loc g b j hg hj]
    rw [wordAt_eq, wordAt_eq] at h
    rw [h]
  · intro h
    rw [wordAt_eq, wordAt_eq]
    apply wordN_congr'
    intro t ht
    have := congrArg (fun l => l.getD t 0) h
    simp only [MLDSA.KS.Q.rm_getD _ _ _ _ ht] at this
    exact this

theorem lor_eq_zero (x y : Nat) (h : x ||| y = 0) : x = 0 ∧ y = 0 := by
  constructor <;> apply Nat.eq_of_testBit_eq <;> intro i <;>
  · have := congrArg (fun z => z.testBit i) h
    simp only [Nat.testBit_or, Nat.zero_testBit, Bool.or_eq_false_iff] at this
    simp [this]

/-- The return word of the final comparison. -/
theorem flag_out (A B C D : Nat) :
    wshl 224 (wxor 0xffffffff (wmul (if (if (if wor (wxor A B) (wxor C D) = 0 then 1 else 0) = 0 then 1 else 0) = 0
      then 1 else 0) 0xfdb52ce7)) = (if A = B ∧ C = D then 0x024ad318 else 0xffffffff) * 2^224 := by
  by_cases h : A = B ∧ C = D
  · obtain ⟨rfl, rfl⟩ := h
    have e1 : wor (wxor A A) (wxor C C) = 0 := by simp [wor, wxor]
    rw [if_pos e1, if_pos (⟨rfl, rfl⟩ : A = A ∧ C = C)]
    unfold wshl wxor wmul; rfl
  · have hw : wor (wxor A B) (wxor C D) ≠ 0 := by
      intro hz
      obtain ⟨h1, h2⟩ := lor_eq_zero _ _ hz
      exact h ⟨xor_eq_zero' _ _ h1, xor_eq_zero' _ _ h2⟩
    rw [if_neg hw, if_neg h]
    unfold wshl wxor wmul; rfl

end L12h
