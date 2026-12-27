/- SPDX-License-Identifier: MIT
   L6c: the fields that derive reads are the SHAKE128 candidates of FIPS 204 RejNTTPoly.

   The output of SHAKE128 is its blocks (`L11.sponge_blocks`); the lanes of the permutation of the base model
   are `keccakF` of the lanes (`fnA_permute`); the candidate t of group g of a block is the triple of bytes
   24g + 3t, which is field t of the 192-bit group (`tri_cf`). -/
import L6c.Block
import MLDSA.KS.Host.ShakeLink
import L11.Sponge

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Host

theorem permute_size (a : Array UInt64) (h : a.size = 25) : (Shake.permute a).size = 25 := by
  rw [← kPermute_eq]; exact kPermute_size a h

theorem fnA_perm (a : Array UInt64) (h : a.size = 25) : fnA (Shake.permute a) = keccakF (fnA a) := by
  rw [← kPermute_eq]; exact fnA_permute a h

theorem byteAt_toNat (t : Array UInt64) (o : Nat) : (L11.byteAt t o).toNat = fnA t (o / 8) / 2^(8 * (o % 8)) % 256 := by
  unfold L11.byteAt fnA
  rw [UInt64.toNat_toUInt8, UInt64.toNat_shiftRight, Nat.shiftRight_eq_div_pow]
  show (t.getD (o / 8) 0).toNat / 2 ^ ((UInt64.ofNat (8 * (o % 8))).toNat % 64) % 2^8 = _
  rw [UInt64.toNat_ofNat', show 8 * (o % 8) % 2 ^ 64 % 64 = 8 * (o % 8) by omega]

/-- The candidate of the triple at o. -/
def tri (G : Nat → Nat) (o : Nat) : Nat := (G o + 256 * G (o + 1) + 65536 * G (o + 2)) % 8388608

theorem cand_range' (g : Nat → UInt8) : ∀ (n a : Nat),
    candidates ((List.range' a (3 * n)).map g) = ((List.range' a n 3).map (tri fun o => (g o).toNat)).filter (· < q)
  | 0, a => by simp [candidates]
  | n + 1, a => by
    have ih := cand_range' g n (a + 3)
    rw [show 3 * (n + 1) = 3 * n + 2 + 1 by omega, List.range'_succ, List.range'_succ, List.range'_succ,
      List.map_cons, List.map_cons, List.map_cons, show a + 1 + 1 + 1 = a + 3 by omega, show a + 1 + 1 = a + 2 by omega,
      List.range'_succ, List.map_cons, List.filter_cons]
    simp only [candidates]
    rw [ih]
    unfold tri
    split <;> simp_all

theorem restF_range (S : Nat → Nat) (G : Nat → Nat) (g : Nat)
    (h : ∀ u, u < 8 → tri G (24 * g + 3 * u) = cf (grp S g) u) :
    ∀ (m j : Nat), j + m ≤ 8 → restF (grp S g) j m = (List.range' (24 * g + 3 * j) m 3).map (tri G)
  | 0, _, _ => rfl
  | m + 1, j, hm => by
    rw [restF, List.range'_succ, List.map_cons, h j (by omega), restF_range S G g h m (j + 1) (by omega)]
    congr 3

theorem groupsF_range (S : Nat → Nat) (G : Nat → Nat) :
    ∀ (n g : Nat), (∀ k u, g ≤ k → k < g + n → u < 8 → tri G (24 * k + 3 * u) = cf (grp S k) u) →
      groupsF S g n = (List.range' (24 * g) (8 * n) 3).map (tri G)
  | 0, _, _ => rfl
  | n + 1, g, h => by
    rw [groupsF, restF_range S G g (fun u hu => h g u (Nat.le_refl _) (by omega) hu) 8 0 (by omega),
      groupsF_range S G n (g + 1) (fun k u h1 h2 hu => h k u (by omega) (by omega) hu), ← List.map_append,
      show 8 * (n + 1) = 8 + 8 * n by omega, ← List.range'_append]
    congr 3

/-- Candidate u of group g from the bytes of the lanes. -/
theorem tri_cf (A B C u : Nat) (hA : A < 2^64) (hB : B < 2^64) (_hC : C < 2^64) (hu : u < 8)
    (G : Nat → Nat) (hG : ∀ o, o < 24 → G o = (if o / 8 = 0 then A else if o / 8 = 1 then B else C) / 2^(8 * (o % 8)) % 256) :
    tri G (3 * u) = cf (A + 2^64 * B + 2^128 * C) u := by
  unfold tri cf
  rw [hG _ (by omega), hG _ (by omega), hG _ (by omega)]
  match u, hu with
  | 0, _ => simp only [Nat.reducePow, Nat.reduceMul, Nat.reduceDiv, Nat.reduceMod, Nat.reduceAdd] at *; simp; omega
  | 1, _ => simp only [Nat.reducePow, Nat.reduceMul, Nat.reduceDiv, Nat.reduceMod, Nat.reduceAdd] at *; simp; omega
  | 2, _ => simp only [Nat.reducePow, Nat.reduceMul, Nat.reduceDiv, Nat.reduceMod, Nat.reduceAdd] at *; simp; omega
  | 3, _ => simp only [Nat.reducePow, Nat.reduceMul, Nat.reduceDiv, Nat.reduceMod, Nat.reduceAdd] at *; simp; omega
  | 4, _ => simp only [Nat.reducePow, Nat.reduceMul, Nat.reduceDiv, Nat.reduceMod, Nat.reduceAdd] at *; simp; omega
  | 5, _ => simp only [Nat.reducePow, Nat.reduceMul, Nat.reduceDiv, Nat.reduceMod, Nat.reduceAdd] at *; simp; omega
  | 6, _ => simp only [Nat.reducePow, Nat.reduceMul, Nat.reduceDiv, Nat.reduceMod, Nat.reduceAdd] at *; simp; omega
  | 7, _ => simp only [Nat.reducePow, Nat.reduceMul, Nat.reduceDiv, Nat.reduceMod, Nat.reduceAdd] at *; simp; omega

theorem bytesOf_cands (t : Array UInt64) :
    candidates (L11.bytesOf 168 t) = (groupsF (fnA t) 0 7).filter (· < q) := by
  unfold L11.bytesOf
  rw [List.range_eq_range', show 168 = 3 * 56 by rfl, cand_range']
  congr 1
  symm
  apply groupsF_range (fnA t) _ 7 0
  intro k u _ hk hu
  have := tri_cf (fnA t (3 * k)) (fnA t (3 * k + 1)) (fnA t (3 * k + 2)) u (fnA_lt _ _) (fnA_lt _ _) (fnA_lt _ _) hu
    (fun o => (L11.byteAt t (24 * k + o)).toNat) (fun o ho => by
      rw [byteAt_toNat, show (24 * k + o) / 8 = 3 * k + o / 8 by omega, show (24 * k + o) % 8 = o % 8 by omega]
      by_cases h0 : o / 8 = 0
      · rw [if_pos h0, h0, Nat.add_zero]
      · by_cases h1 : o / 8 = 1
        · rw [if_neg h0, if_pos h1, h1]
        · rw [if_neg h0, if_neg h1, show o / 8 = 2 by omega])
  unfold tri at this ⊢
  unfold grp
  simp only [Nat.add_assoc] at this ⊢
  exact this

theorem cands_append (X Y : Bytes) (n : Nat) (hX : X.length = 3 * n) :
    candidates (X ++ Y) = candidates X ++ candidates Y := by
  rw [← split_triples n (X ++ Y), List.take_append_of_le_length (by omega), List.take_of_length_le (by omega),
    List.drop_append_of_le_length (by omega), List.drop_of_length_le (by omega), List.nil_append]

theorem cands_blocks : ∀ (b : Nat) (s : Array UInt64), s.size = 25 →
    candidates (L11.blocks 168 b s) = (blocksF keccakF (fnA s) b).filter (· < q)
  | 0, _, _ => rfl
  | b + 1, s, hs => by
    rw [L11.blocks, cands_append _ _ 56 (by simp [L11.bytesOf]), bytesOf_cands,
      cands_blocks b _ (permute_size s hs), fnA_perm s hs, blocksF, List.filter_append]

theorem inject_size (a : Array UInt64) (i : Nat) (b : UInt8) : (Shake.inject a i b).size = a.size := by
  unfold Shake.inject; simp

theorem absorb_size (rate : Nat) : ∀ (bytes : List UInt8) (s : Array UInt64) (pos : Nat), s.size = 25 →
    (Shake.absorb rate bytes s pos).1.size = 25
  | [], _, _, h => h
  | b :: bytes, s, pos, h => by
    rw [Shake.absorb]
    split
    · exact absorb_size rate bytes _ 0 (permute_size _ (by rw [inject_size]; exact h))
    · exact absorb_size rate bytes _ _ (by rw [inject_size]; exact h)

theorem padded_size (rate : Nat) (bytes : List UInt8) : (Shake.padded rate bytes).size = 25 := by
  unfold Shake.padded
  rw [inject_size, inject_size]
  exact absorb_size rate bytes _ 0 (by simp)

/-- **The candidates of the first b blocks of SHAKE128** are the fields that derive reads from the states
    `keccakF^(k+1)` of the padded state. -/
theorem shake_cands (seed : Bytes) (b : Nat) :
    candidates (shake128 seed (168 * b)) = (blocksF keccakF (fnA (Shake.padded 168 seed)) b).filter (· < q) := by
  unfold shake128
  rw [L11.sponge_blocks 168 b (by decide), cands_blocks b _ (padded_size 168 seed)]

theorem shake_take (seed : Bytes) (a b : Nat) (h : b ≤ a) :
    (shake128 seed (168 * a)).take (168 * b) = shake128 seed (168 * b) := by
  unfold shake128 Shake.sponge
  have := Shake.squeeze_take 168 (168 * b) (168 * a) (Shake.padded 168 seed) #[] (by omega)
  simpa using this

end L6c
