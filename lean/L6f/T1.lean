/- SPDX-License-Identifier: MIT
   L6f: the link from L6e's `t1v` (the inputs of the on-chain NTT, read from the calldata with CALLDATALOAD)
   to the model of Wire.lean (`fields10`, `polyT1`): coefficient k of 2^13·t1 is field k of the 10-bit t1
   (`t1v_eq`), so the NTT that the loop writes is the polynomial that `polyT1` reads (`t1Poly`), and the 33
   words that the loop leaves at d (`PolyAt`) are the bytes of `serializePoly` of it (`ser_t1`). -/
import L6f.LoopB
import L6c.Ser
import L6c.Run44Base
import MLDSA.WireKey

set_option autoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 200000

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L6c

theorem app_eq {α : Type} {a b c d : List α} (h1 : a = b) (h2 : c = d) : a ++ c = b ++ d := by rw [h1, h2]

/-- The 40 bits of the calldata at a. -/
theorem cdword_div216 (cd : Nat → UInt8) (a : Nat) :
    cdword cd a / 2^216 = MLDSA.big (Wire.cdBytes cd a 5) := by
  obtain ⟨R, hR, e⟩ := cdword_split cd a 4 (by decide)
  rw [big_cdBytes, e, show (5 : Nat) = 1 + 4 from rfl, wordN_add]
  simp only [wordN, List.range_one, List.foldl_cons, List.foldl_nil, Nat.zero_mul, Nat.zero_add]
  rw [show (2 : Nat) ^ 216 = 256 ^ (31 - 4) by decide,
    show (cd a).toNat * 256 ^ 31 = ((cd a).toNat * 256 ^ 4) * 256 ^ (31 - 4) by
      rw [Nat.mul_assoc, ← Nat.pow_add]]
  rw [← Nat.add_mul, Nat.add_comm _ R, Nat.add_mul_div_right _ _ (Nat.pow_pos (by decide)), Nat.div_eq_of_lt hR, Nat.zero_add]
  simp only [Nat.add_zero]

theorem flat4_getD (f : Nat → List Nat) (hf : ∀ m, (f m).length = 4) :
    ∀ (n i j : Nat), i < n → j < 4 → ((List.range n).flatMap f).getD (4 * i + j) 0 = (f i).getD j 0 := by
  have hl : ∀ n, ((List.range n).flatMap f).length = 4 * n := by
    intro n
    induction n with
    | zero => rfl
    | succ n ih => rw [List.range_succ, List.flatMap_append, List.length_append, ih]; simp [hf]; omega
  intro n
  induction n with
  | zero => intro i j hi; omega
  | succ n ih =>
    intro i j hi hj
    rw [List.range_succ, List.flatMap_append, List.getD_eq_getElem?_getD]
    by_cases h : i < n
    · rw [List.getElem?_append_left (by rw [hl]; omega), ← List.getD_eq_getElem?_getD]
      exact ih i j h hj
    · have hi' : i = n := by omega
      subst hi'
      rw [List.getElem?_append_right (by rw [hl]; omega), hl]
      simp only [List.flatMap_cons, List.flatMap_nil, List.append_nil]
      rw [show 4 * i + j - 4 * i = j by omega, ← List.getD_eq_getElem?_getD]

theorem cdBytes_chunk5 (cd : Nat → UInt8) (a i : Nat) (hi : i < 64) :
    ((Wire.cdBytes cd a 320).drop (5 * i)).take 5 = Wire.cdBytes cd (a + 5 * i) 5 := by
  apply List.ext_getElem
  · simp [Wire.cdBytes]; omega
  · intro n h1 h2
    simp only [Wire.cdBytes, List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
    rw [Nat.add_assoc]

theorem fields10_getD (cd : Nat → UInt8) (cp k : Nat) (hk : k < 256) :
    (Wire.fields10 (Wire.cdBytes cd cp 320)).getD k 0 =
      fieldN 10 (MLDSA.big (Wire.cdBytes cd (cp + 5 * (k / 4)) 5)) (k % 4) := by
  unfold Wire.fields10 Wire.fields
  rw [show k = 4 * (k / 4) + k % 4 by omega, flat4_getD _ (fun m => by simp [Wire.group]) 64 (k / 4) (k % 4)
    (by omega) (Nat.mod_lt _ (by decide))]
  rw [show (4 * (k / 4) + k % 4) / 4 = k / 4 by omega, show (4 * (k / 4) + k % 4) % 4 = k % 4 by omega,
    cdBytes_chunk5 cd cp (k / 4) (by omega)]
  unfold Wire.group
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (Nat.mod_lt _ (by decide))]
  rfl

/-- Coefficient k of 2^13·t1 that the loop reads is field k of the 10-bit t1, times 2^13. -/
theorem t1v_eq (cd : Nat → UInt8) (cp k : Nat) (hk : k < 256) :
    L6e.t1v cd cp k = (Wire.fields10 (Wire.cdBytes cd cp 320)).getD k 0 * 8192 := by
  rw [fields10_getD cd cp k hk, ← cdword_div216]
  unfold L6e.t1v L6e.fld fieldN
  rw [Nat.mul_comm]

/-- The polynomial that `polyT1` reads at cp. -/
@[irreducible] def t1Poly (cd : Nat → UInt8) (cp : Nat) : List Nat :=
  (transformE false fun k => (Wire.fields10 (Wire.cdBytes cd cp 320)).getD k 0 * 8192).toList

theorem t1Poly_eq (cd : Nat → UInt8) (cp : Nat) : t1Poly cd cp = (transformE false (L6e.t1v cd cp)).toList := by
  unfold t1Poly
  rw [MLDSA.Wire.transformE_congr _ _ (fun k hk => (t1v_eq cd cp k hk).symm)]

theorem polyT1_chunk (cd : Nat → UInt8) (a : Nat) (r : Bytes) :
    Wire.polyT1 (Wire.cdBytes cd a 320 ++ r) = .ok (t1Poly cd a, r) := by
  unfold Wire.polyT1
  rw [Wire.take_append _ _ 320 (cdBytes_length _ _ _)]
  unfold t1Poly
  rfl

/-- The polynomials of t1 of a mode-1 wire key: k groups of 320 bytes from p. -/
def t1Polys (cd : Nat → UInt8) (p k : Nat) : List (List Nat) := (List.range k).map fun i => t1Poly cd (p + 320 * i)

theorem many_polyT1 {parse : Nat → Wire.Parser (List Nat)} (cd : Nat → UInt8) (p n : Nat) (rest : Bytes)
    (hp : ∀ f r, f < n → parse f r = Wire.polyT1 r) :
    Wire.many parse 0 n (((List.range n).flatMap fun i => Wire.cdBytes cd (p + 320 * i) 320) ++ rest) =
      .ok (t1Polys cd p n, rest) := by
  have := Wire.many_encode parse (fun i => Wire.cdBytes cd (p + 320 * i) 320)
    (fun i => t1Poly cd (p + 320 * i)) n 0 rest
    (fun f r _ h2 => by rw [hp f _ (by omega), polyT1_chunk])
  simp only [Nat.zero_add] at this
  exact this

theorem cdBytes_flat320 (cd : Nat → UInt8) (a : Nat) : ∀ n,
    Wire.cdBytes cd a (320 * n) = (List.range n).flatMap fun i => Wire.cdBytes cd (a + 320 * i) 320 := by
  intro n
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [Nat.mul_succ, cdBytes_add, ih, List.range_succ, List.flatMap_append]
    simp

/-! ### the words of a polynomial of t1 -/

theorem packE32_pkv : ∀ (L : List Nat), (∀ v ∈ L, v < 2^32) → packE 32 L = L6e.pkv L
  | [], _ => rfl
  | v :: L, h => by
    have hv := h v List.mem_cons_self
    have ih := packE32_pkv L (fun w hw => h w (List.mem_cons_of_mem _ hw))
    show (packE 32 L <<< 32) + (v &&& (2^32 - 1)) = v + 2^32 * L6e.pkv L
    rw [ih, Nat.shiftLeft_eq, Nat.and_two_pow_sub_one_eq_mod, Nat.mod_eq_of_lt hv]
    omega

/-- The 33 words of the polynomial of t1 at cp in the expanded key. -/
def t1Words (cd : Nat → UInt8) (cp : Nat) : List Nat :=
  32 :: (List.range 32).map fun m => L6e.pkv ((List.range 8).map fun j => (transformE false (L6e.t1v cd cp)).getD (8 * m + j) 0)

theorem t1Words_length (cd : Nat → UInt8) (cp : Nat) : (t1Words cd cp).length = 33 := by
  simp [t1Words]

theorem ser_t1 (cd : Nat → UInt8) (cp : Nat) :
    (serializePoly (t1Poly cd cp).toArray).map UInt8.toNat = (t1Words cd cp).flatMap wbytes := by
  have hP : ∀ k, (t1Poly cd cp).getD k 0 = (transformE false (L6e.t1v cd cp)).getD k 0 := by
    intro k
    rw [t1Poly_eq, List.getD_eq_getElem?_getD, Array.getElem?_toList, ← Array.getD_eq_getD_getElem?]
  unfold t1Words
  refine ser_words (t1Poly cd cp) _ (by rw [List.length_map, List.length_range]) ?_
  intro i hi
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
  simp only [Option.map_some, Option.getD_some, hP]
  rw [← packE32_pkv]
  · intro v hv
    obtain ⟨j, _, rfl⟩ := List.mem_map.mp hv
    have := MLDSA.KS.transform_canonical false (L6e.t1v cd cp) (8 * i + j)
    exact Nat.lt_trans this (by decide)

theorem polyAt_words (cd : Nat → UInt8) (M : Nat → Nat) (d cp : Nat) (h : L6e.PolyAt cd M d cp) :
    WordsAt M d (t1Words cd cp) := by
  intro i hi
  rw [t1Words_length] at hi
  cases i with
  | zero => simpa [t1Words] using h.1
  | succ m =>
    rw [show d + 32 * (m + 1) = d + 32 + 32 * m by omega, h.2 m (by omega)]
    simp only [t1Words, List.getD_cons_succ]
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
    rfl

end L6f
