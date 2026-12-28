/- SPDX-License-Identifier: MIT
   L22a: the decoded key in memory after `readPubKeyPacked` (the memory `dTab` of L22a/KeyTab.lean): the
   `PubKey memory` struct at 0x5ca0 with the pointer tables of Â and t̂ and the polynomials zero-copy in the blob
   copied at 352 (`keyIn_dTab`), as the key part of `DecIn` asks (`KeyIn`, with its frame lemma). -/
import L22a.KeyTab
import L22a.Split
set_option autoImplicit false

namespace L22a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f
open L21c

/-- The key part of `DecIn` (the fields on pk, tr and the key pointers). -/
structure KeyIn (mem : Nat → Nat) (pk mP : Nat) (key : Key) : Prop where
  aP : wordAt mem pk + 160 ≤ mP ∧ wordAt mem (wordAt mem pk) = 4 ∧
    ∀ i, i < 4 → KeyRow mem (wordAt mem (wordAt mem pk + 32 + 32 * i)) key i ∧
      wordAt mem (wordAt mem pk + 32 + 32 * i) + 160 ≤ mP ∧
      ∀ j, j < 4 → wordAt mem (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j) + 1056 ≤ mP
  tP : wordAt mem (pk + 64) + 160 ≤ mP ∧ wordAt mem (wordAt mem (pk + 64)) = 4 ∧
    ∀ i, i < 4 → KeyPoly mem (wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i)) (key.t.getD i #[]) ∧
      wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i) + 1056 ≤ mP
  lo : 96 ≤ wordAt mem pk ∧ 96 ≤ wordAt mem (pk + 64) ∧
    ∀ i, i < 4 → 96 ≤ wordAt mem (wordAt mem pk + 32 + 32 * i) ∧
      96 ≤ wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i) ∧
      ∀ j, j < 4 → 96 ≤ wordAt mem (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j)
  trl : wordAt mem (wordAt mem (pk + 32)) = 64
  trb : readMem mem (wordAt mem (pk + 32) + 32) 64 = key.tr.map UInt8.toNat
  trB : 96 ≤ wordAt mem (pk + 32) ∧ wordAt mem (pk + 32) + 96 ≤ mP
  pkB : 96 ≤ pk ∧ pk + 96 ≤ mP
  key_lt : KeyLt key

/-- `KeyIn` only reads memory in [96, mP). -/
theorem KeyIn.frame {mem mem' : Nat → Nat} {pk mP : Nat} {key : Key} (D : KeyIn mem pk mP key)
    (hf : ∀ y, 96 ≤ y → y < mP → mem' y = mem y) : KeyIn mem' pk mP key := by
  obtain ⟨⟨a1, a2, a3⟩, ⟨t1, t2, t3⟩, ⟨l1, l2, l3⟩, trl, trb, ⟨tb1, tb2⟩, ⟨pb1, pb2⟩, klt⟩ := D
  have ePk : wordAt mem' pk = wordAt mem pk := wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have ePk32 : wordAt mem' (pk + 32) = wordAt mem (pk + 32) :=
    wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have ePk64 : wordAt mem' (pk + 64) = wordAt mem (pk + 64) :=
    wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have eA : wordAt mem' (wordAt mem pk) = wordAt mem (wordAt mem pk) :=
    wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have eT : wordAt mem' (wordAt mem (pk + 64)) = wordAt mem (wordAt mem (pk + 64)) :=
    wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have eAi : ∀ i, i < 4 → wordAt mem' (wordAt mem pk + 32 + 32 * i) = wordAt mem (wordAt mem pk + 32 + 32 * i) :=
    fun i hi => wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have eTi : ∀ i, i < 4 →
      wordAt mem' (wordAt mem (pk + 64) + 32 + 32 * i) = wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i) :=
    fun i hi => wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have eAij : ∀ i, i < 4 → ∀ j, j < 4 →
      wordAt mem' (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j) =
        wordAt mem (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j) := by
    intro i hi j hj
    have := (a3 i hi).2.1
    have := (l3 i hi).1
    exact wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  refine ⟨⟨?_, ?_, fun i hi => ?_⟩, ⟨?_, ?_, fun i hi => ?_⟩, ⟨?_, ?_, fun i hi => ?_⟩, ?_, ?_, ⟨?_, ?_⟩, ⟨pb1, pb2⟩,
    klt⟩
  · rw [ePk]; exact a1
  · rw [ePk, eA]; exact a2
  · rw [ePk, eAi i hi]
    obtain ⟨⟨r1, r2⟩, r3, r4⟩ := a3 i hi
    have lo3 := l3 i hi
    refine ⟨⟨?_, fun j hj => ?_⟩, r3, fun j hj => ?_⟩
    · rw [wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact r1
    · rw [eAij i hi j hj]
      have := r4 j hj
      have := lo3.2.2 j hj
      exact keyPoly_fr _ _ _ _ (fun y h1 h2 => hf y (by omega) (by omega)) (r2 j hj)
    · rw [eAij i hi j hj]; exact r4 j hj
  · rw [ePk64]; exact t1
  · rw [ePk64, eT]; exact t2
  · rw [ePk64, eTi i hi]
    obtain ⟨r1, r2⟩ := t3 i hi
    have := (l3 i hi).2.1
    exact ⟨keyPoly_fr _ _ _ _ (fun y h1 h2 => hf y (by omega) (by omega)) r1, r2⟩
  · rw [ePk]; exact l1
  · rw [ePk64]; exact l2
  · rw [ePk, eAi i hi, ePk64, eTi i hi]
    refine ⟨(l3 i hi).1, (l3 i hi).2.1, fun j hj => ?_⟩
    rw [eAij i hi j hj]; exact (l3 i hi).2.2 j hj
  · rw [ePk32, wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact trl
  · rw [ePk32, readMem_fr _ _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact trb
  · rw [ePk32]; exact tb1
  · rw [ePk32]; exact tb2

/-! ## The blob -/

theorem encWords_word (ws : List Nat) (w : Nat) (hw : w < ws.length) :
    wl (encWords ws) (32 + 32 * w) = ws.getD w 0 % 2 ^ 256 := by
  unfold encWords
  rw [wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length, show 32 + 32 * w - 32 = 32 * w by omega,
    ← List.append_nil (ws.flatMap wbytes), wl_words ws [] w hw]

/-- A word of the blob inside polynomial Â[i][j]. -/
theorem blob_apoly (key : Key) (htr : key.tr.length = 64) (i j p : Nat) (hi : i < 4) (hj : j < 4)
    (hp : p + 32 ≤ 1056) :
    wl (keyBlob key) (480 + 4384 * i + 1056 * j + p) =
      wl (encWords (compact ((key.a.getD i #[]).getD j #[]))) p := by
  rw [blob_a key htr _ (320 + 4384 * i + 1056 * j + p) (by omega) (by omega),
    aE_in key i (160 + 1056 * j + p) _ hi (by omega) (by omega)]
  unfold rowE
  rw [encDyn_in 1056 _ (polys_len _) j p _ (by simp; omega) hp (by simp only [List.length_map, List.length_range]; omega),
    getD_range_map _ 4 j hj]

/-- A word of the blob inside polynomial t̂[i]. -/
theorem blob_tpoly (key : Key) (htr : key.tr.length = 64) (i p : Nat) (hi : i < 4) (hp : p + 32 ≤ 1056) :
    wl (keyBlob key) (18176 + 1056 * i + p) = wl (encWords (compact (key.t.getD i #[]))) p := by
  rw [blob_t key htr _ (160 + 1056 * i + p) (by omega) (by omega)]
  unfold tE
  rw [encDyn_in 1056 _ (polys_len _) i p _ (by simp; omega) hp (by simp only [List.length_map, List.length_range]; omega),
    getD_range_map _ 4 i hi]

/-- The bytes of tr in the blob. -/
theorem blob_trb (key : Key) (htr : key.tr.length = 64) (i : Nat) (hi : i < 64) :
    (keyBlob key).getD (17888 + i) 0 = (key.tr.getD i 0).toNat := by
  rw [keyBlob_eq]; unfold enc3
  simp only [List.append_assoc]
  rw [getD_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    getD_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    getD_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    getD_app_r _ _ _ (by rw [encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len]; omega),
    encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len]
  unfold encBytes
  simp only [List.append_assoc]
  rw [getD_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    getD_app_l _ _ _ (by rw [List.length_map, htr]; omega),
    show 17888 + i - 32 - 32 - 32 - (32 + (32 + 17696)) - 32 = i by omega]
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getD_eq_getElem?_getD]
  cases key.tr[i]? <;> rfl

theorem fold32_lt (f : Nat → Nat) : ∀ n, (∀ j, j < n → f j < 2 ^ 32) →
    (List.range n).foldl (fun acc j => acc + f j * 2 ^ (32 * j)) 0 < 2 ^ (32 * n) := by
  intro n
  induction n with
  | zero => intro _; simp
  | succ n ih =>
    intro hf
    rw [List.range_succ, List.foldl_append, List.foldl_cons, List.foldl_nil]
    have h1 := ih (fun j hj => hf j (by omega))
    have h2 : f n ≤ 2 ^ 32 - 1 := by have := hf n (by omega); omega
    have h3 : f n * 2 ^ (32 * n) ≤ (2 ^ 32 - 1) * 2 ^ (32 * n) := Nat.mul_le_mul_right _ h2
    have h4 : 2 ^ (32 * (n + 1)) = 2 ^ 32 * 2 ^ (32 * n) := by
      rw [show 32 * (n + 1) = 32 + 32 * n by omega, Nat.pow_add]
    rw [h4]
    generalize 2 ^ (32 * n) = P at *
    generalize (List.foldl (fun acc j => acc + f j * 2 ^ (32 * j)) 0 (List.range n)) = A at *
    have h5 : (2 ^ 32 - 1) * P + P = 2 ^ 32 * P := by
      rw [Nat.sub_mul, Nat.one_mul]
      have : P ≤ 2 ^ 32 * P := Nat.le_mul_of_pos_left _ (by decide)
      omega
    omega

theorem compact_lt (a : Array Nat) (ha : ∀ k, k < 256 → a.getD k 0 < q) (w : Nat) (hw : w < 32) :
    (compact a).getD w 0 < 2 ^ 256 := by
  have h := fold32_lt (fun j => a.getD (8 * w + j) 0) 8
    (fun j hj => Nat.lt_of_lt_of_le (ha (8 * w + j) (by omega)) (by unfold q; decide))
  have e : (2:Nat) ^ (32 * 8) ≤ 2 ^ 256 := Nat.le_refl _
  have h2 := Nat.lt_of_lt_of_le h e
  clear h e
  have key : (compact a).getD w 0 =
      (List.range 8).foldl (fun acc j => acc + a.getD (8 * w + j) 0 * 2 ^ (32 * j)) 0 := by
    unfold compact
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hw, Option.map_some, Option.getD_some]
  exact Nat.lt_of_le_of_lt (Nat.le_of_eq key) h2

/-! ## The key in `dTab` -/

section
variable (E : Env3) (mem : Nat → Nat) (ptr : Nat) (key : Key) (htr : key.tr.length = 64)
  (hc : ∀ j, E.extcode ptr j = (0 :: keyBlob key).getD j 0)

theorem wordAt_shift (g : Nat → Nat) (a c : Nat) (h : c ≤ a) :
    wordAt (fun y => g (y - c)) a = wordAt g (a - c) := by
  unfold wordAt
  have e : ∀ i, a + i - c = a - c + i := fun i => by omega
  simp only [e]

include hc in
theorem dTab_word (a : Nat) (h1 : 352 ≤ a) (h2 : a + 32 ≤ 0x58e0) :
    wordAt (dTab E mem ptr) a = wl (keyBlob key) (a - 352) := by
  rw [MLDSA.KS.Rec.wordAt_congr _ (fun y => E.extcode ptr (y - 351)) a (fun j hj => ?_), wordAt_shift _ a 351 (by omega),
    code_word _ key hc (a - 352) (a - 351) (by omega)]
  rw [dTab_blob E mem ptr (a + j) (by omega) (by omega), show 1 + (a + j - 352) = a + j - 351 by omega]

include hc in
theorem keyPolyA (htr : key.tr.length = 64) (hkl : KeyLt key) (i j P : Nat) (hi : i < 4) (hj : j < 4)
    (hP : P = 832 + 4384 * i + 1056 * j) : KeyPoly (dTab E mem ptr) P ((key.a.getD i #[]).getD j #[]) := by
  subst hP
  refine ⟨?_, fun w hw => ?_⟩
  · rw [dTab_word E mem ptr key hc _ (by omega) (by omega),
      show 832 + 4384 * i + 1056 * j - 352 = 480 + 4384 * i + 1056 * j + 0 by omega,
      blob_apoly key htr i j 0 hi hj (by omega), encWords_w0]
  · rw [dTab_word E mem ptr key hc _ (by omega) (by omega),
      show 832 + 4384 * i + 1056 * j + 32 + 32 * w - 352 = 480 + 4384 * i + 1056 * j + (32 + 32 * w) by omega,
      blob_apoly key htr i j _ hi hj (by omega), encWords_word _ w (by rw [compact_len]; exact hw),
      Nat.mod_eq_of_lt (compact_lt _ (fun k hk => hkl.1 i j k hi hj hk) w hw)]

include hc in
theorem keyPolyT (htr : key.tr.length = 64) (hkl : KeyLt key) (i P : Nat) (hi : i < 4)
    (hP : P = 18528 + 1056 * i) : KeyPoly (dTab E mem ptr) P (key.t.getD i #[]) := by
  subst hP
  refine ⟨?_, fun w hw => ?_⟩
  · rw [dTab_word E mem ptr key hc _ (by omega) (by omega),
      show 18528 + 1056 * i - 352 = 18176 + 1056 * i + 0 by omega,
      blob_tpoly key htr i 0 hi (by omega), encWords_w0]
  · rw [dTab_word E mem ptr key hc _ (by omega) (by omega),
      show 18528 + 1056 * i + 32 + 32 * w - 352 = 18176 + 1056 * i + (32 + 32 * w) by omega,
      blob_tpoly key htr i _ hi (by omega), encWords_word _ w (by rw [compact_len]; exact hw),
      Nat.mod_eq_of_lt (compact_lt _ (fun k hk => hkl.2 i k hi hk) w hw)]

theorem rowPtr (i : Nat) (hi : i < 4) : wordAt (dTab E mem ptr) (0x58e0 + 32 + 32 * i) = 0x5980 + 0xa0 * i := by
  match i, hi with
  | 0, _ => exact dTab_w22784 E mem ptr
  | 1, _ => exact dTab_w22816 E mem ptr
  | 2, _ => exact dTab_w22848 E mem ptr
  | 3, _ => exact dTab_w22880 E mem ptr

theorem rowLen (i : Nat) (hi : i < 4) : wordAt (dTab E mem ptr) (0x5980 + 0xa0 * i) = 4 := by
  match i, hi with
  | 0, _ => exact dTab_w22912 E mem ptr
  | 1, _ => exact dTab_w23072 E mem ptr
  | 2, _ => exact dTab_w23232 E mem ptr
  | 3, _ => exact dTab_w23392 E mem ptr

theorem polyPtrA (i j : Nat) (hi : i < 4) (hj : j < 4) :
    wordAt (dTab E mem ptr) (0x5980 + 0xa0 * i + 32 + 32 * j) = 832 + 4384 * i + 1056 * j := by
  match i, hi, j, hj with
  | 0, _, 0, _ => exact dTab_w22944 E mem ptr
  | 0, _, 1, _ => exact dTab_w22976 E mem ptr
  | 0, _, 2, _ => exact dTab_w23008 E mem ptr
  | 0, _, 3, _ => exact dTab_w23040 E mem ptr
  | 1, _, 0, _ => exact dTab_w23104 E mem ptr
  | 1, _, 1, _ => exact dTab_w23136 E mem ptr
  | 1, _, 2, _ => exact dTab_w23168 E mem ptr
  | 1, _, 3, _ => exact dTab_w23200 E mem ptr
  | 2, _, 0, _ => exact dTab_w23264 E mem ptr
  | 2, _, 1, _ => exact dTab_w23296 E mem ptr
  | 2, _, 2, _ => exact dTab_w23328 E mem ptr
  | 2, _, 3, _ => exact dTab_w23360 E mem ptr
  | 3, _, 0, _ => exact dTab_w23424 E mem ptr
  | 3, _, 1, _ => exact dTab_w23456 E mem ptr
  | 3, _, 2, _ => exact dTab_w23488 E mem ptr
  | 3, _, 3, _ => exact dTab_w23520 E mem ptr

theorem polyPtrT (i : Nat) (hi : i < 4) : wordAt (dTab E mem ptr) (0x5c00 + 32 + 32 * i) = 18528 + 1056 * i := by
  match i, hi with
  | 0, _ => exact dTab_w23584 E mem ptr
  | 1, _ => exact dTab_w23616 E mem ptr
  | 2, _ => exact dTab_w23648 E mem ptr
  | 3, _ => exact dTab_w23680 E mem ptr

include hc in
theorem trBytes (htr : key.tr.length = 64) : readMem (dTab E mem ptr) (0x4720 + 32) 64 = key.tr.map UInt8.toNat := by
  unfold readMem
  apply List.ext_getElem (by rw [List.length_map, List.length_map, List.length_range, htr])
  intro i h1 h2
  rw [List.length_map, List.length_range] at h1
  rw [List.getElem_map, List.getElem_map, List.getElem_range]
  rw [dTab_blob E mem ptr _ (by omega) (by omega), hc,
    show 1 + (0x4720 + 32 + i - 352) = (17888 + i) + 1 by omega, List.getD_cons_succ, blob_trb key htr i h1]
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
  rfl

include hc in
/-- **The decoded key after `readPubKeyPacked`**: `PubKey memory` at 0x5ca0 in `dTab`. -/
theorem keyIn_dTab (htr : key.tr.length = 64) (hkl : KeyLt key) : KeyIn (dTab E mem ptr) 0x5ca0 0x5d00 key := by
  have pA : wordAt (dTab E mem ptr) 0x5ca0 = 0x58e0 := dTab_w23712 E mem ptr
  have pR : wordAt (dTab E mem ptr) (0x5ca0 + 32) = 0x4720 := dTab_w23744 E mem ptr
  have pT : wordAt (dTab E mem ptr) (0x5ca0 + 64) = 0x5c00 := dTab_w23776 E mem ptr
  refine ⟨⟨?_, ?_, fun i hi => ?_⟩, ⟨?_, ?_, fun i hi => ?_⟩,
    ⟨?_, ?_, fun i hi => ?_⟩, ?_, ?_, ⟨?_, ?_⟩, ⟨by decide, by decide⟩, hkl⟩
  · rw [pA]; decide
  · rw [pA]; exact dTab_w22752 E mem ptr
  · rw [pA, rowPtr E mem ptr i hi]
    refine ⟨⟨rowLen E mem ptr i hi, fun j hj => ?_⟩, by omega, fun j hj => ?_⟩
    · rw [polyPtrA E mem ptr i j hi hj]
      exact keyPolyA E mem ptr key hc htr hkl i j _ hi hj rfl
    · rw [polyPtrA E mem ptr i j hi hj]; omega
  · rw [pT]; decide
  · rw [pT]; exact dTab_w23552 E mem ptr
  · rw [pT, polyPtrT E mem ptr i hi]
    exact ⟨keyPolyT E mem ptr key hc htr hkl i _ hi rfl, by omega⟩
  · rw [pA]; decide
  · rw [pT]; decide
  · rw [pA, pT, rowPtr E mem ptr i hi, polyPtrT E mem ptr i hi]
    refine ⟨by omega, by omega, fun j hj => ?_⟩
    rw [polyPtrA E mem ptr i j hi hj]; omega
  · rw [pR, dTab_word E mem ptr key hc _ (by decide) (by decide)]
    exact blob_tr key htr
  · rw [pR]; exact trBytes E mem ptr key hc htr
  · rw [pR]; decide
  · rw [pR]; decide

end

end L22a
