import L7.HintZ
import L7.Ntt
/-! Algorithms 16 to 19, 23, 27 and 28 of FIPS 204: ZKNOX's transcription against Anthropic's. -/
namespace L7
open Standards Standards.Fips204

theorem length_of_bvs {m : Nat} (s : MLDSA.Bytes) (vA : 𝔹 m) (hv : vA.toList = bvs s) : s.length = m := by
  have := congrArg List.length hv
  simpa [bvs] using this.symm

/-- A piece of a string, cut out of both transcriptions. -/
theorem sub_toList {m n : Nat} (s : MLDSA.Bytes) (vA : 𝔹 m) (hv : vA.toList = bvs s) (off : Nat) (w : 𝔹 n)
    (hle : off + n ≤ m) (hw : ∀ j (hj : j < n), w[j] = vA[off + j]) : w.toList = bvs ((s.drop off).take n) := by
  have hl := length_of_bvs s vA hv
  apply List.ext_getElem?
  intro j
  by_cases hj : j < n
  · have e1 : w.toList[j]? = some vA[off + j] := by
      rw [Vector.getElem?_toList, Vector.getElem?_eq_getElem hj, hw j hj]
    have e2 : vA.toList[off + j]? = some vA[off + j] := by
      rw [Vector.getElem?_toList, Vector.getElem?_eq_getElem (by omega)]
    rw [e1, ← e2, hv]
    simp only [bvs, List.getElem?_map, List.getElem?_take, hj, if_true, List.getElem?_drop]
  · rw [List.getElem?_eq_none (by simp; omega), List.getElem?_eq_none (by simp [bvs]; omega)]

/-- The numbers of `c` bits each that both transcriptions read from a string. -/
theorem unpack_eq (c : Nat) (v : MLDSA.Bytes) (vA : 𝔹 (32 * c)) (hv : vA.toList = bvs v) (i : Nat) (hi : i < 256) :
    MLDSA.FIPS204.BitsToInteger ((MLDSA.FIPS204.BytesToBits v).drop (i * c)) c = (unpack c vA)[i] := by
  have hic : (i + 1) * c ≤ 256 * c := Nat.mul_le_mul_right c hi
  rw [L7.BitsToInteger_eq, BytesToBits_eq', ← hv]
  simp only [unpack, Vector.getElem_ofFn]
  rw [Fips204.BitsToInteger_eq]
  congr 1
  apply List.ext_getElem
  · simp; rw [Nat.succ_mul] at hic; omega
  · intro j h1 h2
    simp only [List.getElem_take, List.getElem_drop, Vector.getElem_toList, Vector.getElem_ofFn]

/-- Algorithm 18 of the two transcriptions. -/
theorem simpleBitUnpack_eq (b : Nat) (hb : MLDSA.FIPS204.bitlen b = bitlen b) (v : MLDSA.Bytes)
    (vA : 𝔹 (32 * bitlen b)) (hv : vA.toList = bvs v) (i : Nat) (hi : i < 256) :
    MLDSA.FIPS204.coeff (MLDSA.FIPS204.SimpleBitUnpack v b) i = (SimpleBitUnpack b vA)[i] := by
  unfold MLDSA.FIPS204.SimpleBitUnpack
  rw [coeff_poly _ _ hi, SimpleBitUnpack_eq, Vector.getElem_map]
  rw [hb, unpack_eq _ v vA hv i hi]

/-- Algorithm 19 of the two transcriptions. -/
theorem bitUnpack_eq (a b : Nat) (hb : MLDSA.FIPS204.bitlen (a + b) = bitlen (a + b)) (v : MLDSA.Bytes)
    (vA : 𝔹 (32 * bitlen (a + b))) (hv : vA.toList = bvs v) (i : Nat) (hi : i < 256) :
    MLDSA.FIPS204.coeff (MLDSA.FIPS204.BitUnpack v a b) i = (BitUnpack a b vA)[i] := by
  unfold MLDSA.FIPS204.BitUnpack
  rw [coeff_poly _ _ hi, BitUnpack_eq, Vector.getElem_map]
  rw [hb, unpack_eq _ v vA hv i hi]

end L7

namespace L7
open Standards Standards.Fips204

theorem PS_lam (p : MLDSA.Level) : @ParameterSet.lam (PS p) = MLDSA.FIPS204.lambda p := by cases p <;> rfl
theorem PS_gamma1 (p : MLDSA.Level) : @ParameterSet.γ₁ (PS p) = p.gamma1 := by cases p <;> rfl

theorem t1_bits : MLDSA.FIPS204.bitlen (MLDSA.q - 1) - MLDSA.FIPS204.d = bitlen (q - 1) - d := by decide
theorem t1_b : MLDSA.FIPS204.bitlen (2 ^ (bitlen (q - 1) - d) - 1) = bitlen (2 ^ (bitlen (q - 1) - d) - 1) := by
  decide
theorem t1_n : bitlen (2 ^ (bitlen (q - 1) - d) - 1) = bitlen (q - 1) - d := by decide

set_option maxRecDepth 20000 in
/-- Algorithm 23 of the two transcriptions. -/
theorem pkDecode_eq (p : MLDSA.Level) (pk : MLDSA.Bytes) (pkA : PublicKey (P := PS p)) (h : pkA.toList = bvs pk) :
    (pkDecode (P := PS p) pkA).1.toList = bvs (MLDSA.FIPS204.pkDecode p pk).1 ∧
      ∀ (i : Fin (PS p).k) (x : Nat) (hx : x < 256),
        MLDSA.FIPS204.coeff (((MLDSA.FIPS204.pkDecode p pk).2).getD i.val #[]) x = (pkDecode (P := PS p) pkA).2[i][x] := by
  have hk := PS_k p
  refine ⟨?_, fun i x hx => ?_⟩
  · simp only [pkDecode, MLDSA.FIPS204.pkDecode]
    rw [← List.drop_zero (l := pk)]
    exact sub_toList pk pkA h 0 _ (by omega) fun j hj => by simp [Nat.zero_add]
  · have hi : i.val < p.k := hk ▸ i.isLt
    simp only [pkDecode, MLDSA.FIPS204.pkDecode, t1_bits, List.getD_eq_getElem?_getD, List.getElem?_map,
      List.getElem?_range hi, Option.map_some, Option.getD_some, Fin.getElem_fin, Vector.getElem_ofFn]
    refine simpleBitUnpack_eq _ t1_b _ _ ?_ x hx
    refine sub_toList pk pkA h _ _ ?_ fun j hj => ?_
    · show 32 + i.val * (32 * (bitlen (q - 1) - d)) + 32 * (bitlen (q - 1) - d) ≤
        32 + 32 * (PS p).k * (bitlen (q - 1) - d)
      generalize bitlen (q - 1) - d = m
      have hm := Nat.mul_le_mul_right (32 * m) (show i.val + 1 ≤ (PS p).k from i.isLt)
      rw [Nat.add_mul, Nat.one_mul] at hm
      rw [Nat.mul_comm 32 (PS p).k, Nat.mul_assoc]
      omega
    · have hj' : j < 32 * (bitlen (q - 1) - d) := by rw [← t1_n]; exact hj
      refine (getElem_parts _ _ _ _ _ i.isLt hj').trans ?_
      rw [getElem_split_snd]
      congr 1; omega

theorem sig_n (p : MLDSA.Level) :
    32 * (1 + MLDSA.FIPS204.bitlen (@ParameterSet.γ₁ (PS p) - 1)) =
      32 * bitlen (@ParameterSet.γ₁ (PS p) - 1 + @ParameterSet.γ₁ (PS p)) := by
  cases p <;> decide
theorem z_b (p : MLDSA.Level) :
    MLDSA.FIPS204.bitlen (@ParameterSet.γ₁ (PS p) - 1 + @ParameterSet.γ₁ (PS p)) =
      bitlen (@ParameterSet.γ₁ (PS p) - 1 + @ParameterSet.γ₁ (PS p)) := by
  cases p <;> decide

section
variable (p : MLDSA.Level) (sig : MLDSA.Bytes) (sigA : Signature (P := PS p)) (h : sigA.toList = bvs sig)
include h

omit h in
theorem sig_layout : (PS p).lam / 4 + (PS p).ℓ * (32 * bitlen ((PS p).γ₁ - 1 + (PS p).γ₁)) + ((PS p).ω + (PS p).k) =
      (PS p).lam / 4 + (PS p).ℓ * 32 * (1 + bitlen ((PS p).γ₁ - 1)) + (PS p).ω + (PS p).k := by
  rw [bitlen_γ₁ (P := PS p), Nat.mul_assoc]; omega

theorem sigDecode_c : (sigDecode (P := PS p) sigA).1.toList = bvs (MLDSA.FIPS204.sigDecode p sig).1 := by
  have len := length_of_bvs sig sigA h
  have hx := sig_layout p
  simp only [sigDecode, MLDSA.FIPS204.sigDecode, ← PS_lam p]
  rw [← List.drop_zero (l := sig)]
  exact sub_toList sig sigA h 0 _ (by omega) fun j hj => by simp [Nat.zero_add]

set_option maxRecDepth 20000 in
theorem sigDecode_z (i : Fin (PS p).ℓ) (x : Nat) (hx' : x < 256) :
    MLDSA.FIPS204.coeff (((MLDSA.FIPS204.sigDecode p sig).2.1).getD i.val #[]) x =
      (sigDecode (P := PS p) sigA).2.1[i][x] := by
  have hx := sig_layout p
  have hi : i.val < (PS p).ℓ := i.isLt
  simp only [sigDecode, MLDSA.FIPS204.sigDecode, ← PS_gamma1 p, ← PS_lam p, ← PS_l p, sig_n p]
  simp only [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi, Option.map_some,
    Option.getD_some, Fin.getElem_fin, Vector.getElem_ofFn]
  refine bitUnpack_eq (@ParameterSet.γ₁ (PS p) - 1) (@ParameterSet.γ₁ (PS p)) (z_b p) _ _ ?_ x hx'
  refine sub_toList sig sigA h _ _ ?_ fun j hj => ?_
  · generalize 32 * bitlen ((PS p).γ₁ - 1 + (PS p).γ₁) = m at hx ⊢
    have hm := Nat.mul_le_mul_right m (show i.val + 1 ≤ (PS p).ℓ from i.isLt)
    rw [Nat.add_mul, Nat.one_mul] at hm
    omega
  · refine (getElem_parts _ _ _ _ _ i.isLt hj).trans ?_
    rw [getElem_split_snd, getElem_split_fst]
    congr 1; omega

theorem sigDecode_h :
    ((MLDSA.FIPS204.sigDecode p sig).2.2 = none ↔ (sigDecode (P := PS p) sigA).2.2 = none) ∧
      ∀ rows hA, (MLDSA.FIPS204.sigDecode p sig).2.2 = some rows → (sigDecode (P := PS p) sigA).2.2 = some hA →
        ∀ (i : Fin (PS p).k) (j : Fin 256), rows.getD i.val (fun _ => false) j.val = hA[i][j] := by
  have len := length_of_bvs sig sigA h
  have hx := sig_layout p
  have hy : (split _ ((PS p).ω + (PS p).k) sigA (σ_length (P := PS p))).2.toList =
      bvs ((sig.drop ((PS p).lam / 4 + (PS p).ℓ * (32 * bitlen ((PS p).γ₁ - 1 + (PS p).γ₁)))).take
        ((PS p).ω + (PS p).k)) :=
    sub_toList sig sigA h _ _ (by omega) fun j hj => by rw [getElem_split_snd]
  have e := HU.hintBitUnpack_eq p _ _ hy
  simp only [sigDecode, MLDSA.FIPS204.sigDecode, ← PS_gamma1 p, ← PS_lam p, ← PS_l p, ← HU.PS_omega p, ← PS_k p,
    sig_n p]
  exact e

end

/-! ## Algorithms 16 and 28 -/

theorem toList_flatMap {α β : Type} {n m : Nat} (xs : Vector α n) (f : α → Vector β m) :
    (xs.flatMap f).toList = xs.toList.flatMap (fun a => (f a).toList) := by
  rcases xs with ⟨xs, rfl⟩
  simp only [Vector.flatMap, Vector.toList]
  simp [Array.toList_flatMap]

theorem toList_flatten {α : Type} {n m : Nat} (xs : Vector (Vector α m) n) :
    xs.flatten.toList = xs.toList.flatMap (fun a => a.toList) := by
  rcases xs with ⟨xs, rfl⟩
  simp [Vector.flatten, Vector.toList, List.flatMap, Function.comp_def]

/-- Algorithm 9 of the two transcriptions. -/
theorem integerToBits_eq (x α : Nat) : MLDSA.FIPS204.IntegerToBits x α = (Fips204.IntegerToBits x α).toList := by
  have h : ∀ α x i (hi : i < α), (MLDSA.FIPS204.IntegerToBits x α)[i]'(by
      rw [MLDSA.FIPS204.IntegerToBits_length]; exact hi) = x.testBit i := by
    intro α
    induction α with
    | zero => intro x i hi; omega
    | succ α ih =>
      intro x i hi
      cases i with
      | zero => simp [MLDSA.FIPS204.IntegerToBits, Nat.testBit_zero]
      | succ i =>
        simp only [MLDSA.FIPS204.IntegerToBits, List.getElem_cons_succ]
        rw [ih (x / 2) i (by omega), Nat.testBit_succ]
  apply List.ext_getElem (by simp [MLDSA.FIPS204.IntegerToBits_length])
  intro i h1 h2
  rw [h α x i (by simpa using h2), Vector.getElem_toList, getElem_IntegerToBits]

theorem BitsToBytes_cast {α β : Nat} (h : α = β) (y : Vector Bool α) :
    (BitsToBytes (y.cast h)).toList = (BitsToBytes y).toList := by subst h; rfl

/-- Algorithm 16 of the two transcriptions. -/
theorem simpleBitPack_eq (b : Nat) (hb : MLDSA.FIPS204.bitlen b = bitlen b) (w : Array Int) (wA : R)
    (hw : ∀ x (hx : x < 256), MLDSA.FIPS204.coeff w x = wA[x]) (h : Within 0 b wA) :
    bvs (MLDSA.FIPS204.SimpleBitPack w b) = (SimpleBitPack wA b h).toList := by
  rw [SimpleBitPack_eq]
  unfold pack MLDSA.FIPS204.SimpleBitPack
  rw [Vector.toList_cast]
  have e : 256 * bitlen b = 8 * (32 * bitlen b) := by omega
  rw [← BitsToBytes_cast e, Fips204.BitsToBytes_eq, Vector.toList_cast, ← L7.BitsToBytes_eq]
  congr 1
  rw [Vector.toList_cast, toList_flatMap, Vector.toList_map, hb]
  have hl : (List.range 256).map (MLDSA.FIPS204.coeff w) = wA.toList :=
    List.ext_getElem (by simp) (fun i h1 h2 => by simp at h1; simp [hw i h1])
  rw [← hl, List.flatMap_map, List.flatMap_map]
  simp only [integerToBits_eq]

theorem w1_b (p : MLDSA.Level) : (MLDSA.q - 1) / (2 * p.gamma2) - 1 = (q - 1) / (2 * @ParameterSet.γ₂ (PS p)) - 1 := by
  cases p <;> rfl

theorem w1_bitlen (p : MLDSA.Level) : MLDSA.FIPS204.bitlen ((q - 1) / (2 * @ParameterSet.γ₂ (PS p)) - 1) =
    bitlen ((q - 1) / (2 * @ParameterSet.γ₂ (PS p)) - 1) := by
  cases p <;> decide

/-- Algorithm 28 of the two transcriptions. -/
theorem w1Encode_eq (p : MLDSA.Level) (w1 : List (Array Int)) (wA : Vector R (PS p).k)
    (hw : ∀ (i : Fin (PS p).k) (x : Nat) (hx : x < 256), MLDSA.FIPS204.coeff (w1.getD i.val #[]) x = wA[i][x]) (h) :
    bvs (MLDSA.FIPS204.w1Encode p w1) = (w1Encode (P := PS p) wA h).toList := by
  unfold MLDSA.FIPS204.w1Encode w1Encode
  rw [Vector.toList_cast, toList_flatten, Vector.toList_ofFn, w1_b, bvs, List.map_flatMap, ← PS_k p]
  simp only [List.flatMap]
  congr 1
  apply List.ext_getElem (by simp)
  intro i h1 h2
  simp only [List.length_map, List.length_range] at h1
  simp only [List.getElem_map, List.getElem_range, List.getElem_ofFn]
  exact simpleBitPack_eq _ (w1_bitlen p) _ _ (fun x hx => hw ⟨i, h1⟩ x hx) _
end L7
