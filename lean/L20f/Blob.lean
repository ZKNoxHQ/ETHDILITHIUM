/- SPDX-License-Identifier: MIT
   L20f: the words of the key blob (L19f/Key.lean, `keyBlob`) that `readPubKeyPacked` reads before it
   uses the polynomials: the offsets and lengths of the ABI encoding, the same for every key whose `tr` has
   64 bytes (`blob_words`). `wl L p` is the 32-byte big-endian word at byte p of the byte list L. -/
import L19f.Key
import MLDSA.KS.Wire.Base
set_option autoImplicit false
set_option linter.deprecated false
set_option linter.unusedVariables false

namespace L20f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L19f.EthMLDSA

theorem getD_app_l (A B : List Nat) (n : Nat) (h : n < A.length) : (A ++ B).getD n 0 = A.getD n 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]

theorem getD_app_r (A B : List Nat) (n : Nat) (h : A.length ≤ n) : (A ++ B).getD n 0 = B.getD (n - A.length) 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right h]

/-- The word at byte p of a list of bytes (0 past its end). -/
def wl (L : List Nat) (p : Nat) : Nat := wordAt (fun j => L.getD j 0) p

theorem wl_cons (x : Nat) (L : List Nat) (p : Nat) : wl (x :: L) (p + 1) = wl L p := by
  unfold wl
  rw [wordAt_eq, wordAt_eq]
  apply Evm.wordN_shift
  intro i _
  rw [show p + 1 + i = (p + i) + 1 by omega]
  rfl

theorem wl_app_l (A B : List Nat) (p : Nat) (h : p + 32 ≤ A.length) : wl (A ++ B) p = wl A p := by
  unfold wl
  rw [wordAt_eq, wordAt_eq]
  apply Evm.wordN_shift
  intro i hi
  rw [getD_app_l _ _ _ (by omega)]

theorem wl_app_r (A B : List Nat) (p : Nat) (h : A.length ≤ p) : wl (A ++ B) p = wl B (p - A.length) := by
  unfold wl
  rw [wordAt_eq, wordAt_eq]
  apply Evm.wordN_shift
  intro i hi
  rw [getD_app_r _ _ _ (by omega)]
  congr 1
  omega

theorem wl_wbytes (v : Nat) (B : List Nat) : wl (wbytes v ++ B) 0 = v % 2 ^ 256 := by
  rw [← rd_same (fun _ => 0) 0 v]
  unfold wl
  rw [wordAt_eq, wordAt_eq]
  apply Evm.wordN_shift
  intro i hi
  rw [getD_app_l _ _ _ (by rw [wbytes_length]; omega)]
  unfold mstore wbytes
  rw [if_pos (by omega), List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
  simp only [Option.map_some, Option.getD_some, Nat.zero_add]

theorem wl_wbytes' (v : Nat) : wl (wbytes v) 0 = v % 2 ^ 256 := by
  have := wl_wbytes v []
  rwa [List.append_nil] at this

theorem wl_words (ws : List Nat) (B : List Nat) : ∀ k, k < ws.length →
    wl (ws.flatMap wbytes ++ B) (32 * k) = ws.getD k 0 % 2 ^ 256 := by
  induction ws with
  | nil => intro k hk; simp at hk
  | cons w ws ih =>
    intro k hk
    rw [List.flatMap_cons, List.append_assoc]
    cases k with
    | zero => rw [Nat.mul_zero, wl_wbytes]; rfl
    | succ k =>
      rw [wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
        show 32 * (k + 1) - 32 = 32 * k by omega, ih k (by simp at hk; omega)]
      rfl

theorem wl_flatten (L : Nat) (B : List Nat) (p : Nat) (hp : p + 32 ≤ L) : ∀ (items : List (List Nat)) (k : Nat),
    k < items.length → (∀ it ∈ items, it.length = L) →
    wl (items.flatten ++ B) (k * L + p) = wl (items.getD k []) p := by
  intro items
  induction items with
  | nil => intro k hk; simp at hk
  | cons it items ih =>
    intro k hk hL
    rw [List.flatten_cons, List.append_assoc]
    have hit : it.length = L := hL it (by simp)
    cases k with
    | zero =>
      rw [Nat.zero_mul, Nat.zero_add, wl_app_l _ _ _ (by omega)]
      rfl
    | succ k =>
      rw [wl_app_r _ _ _ (by rw [hit, Nat.succ_mul]; omega), hit,
        show (k + 1) * L + p - L = k * L + p by rw [Nat.succ_mul]; omega,
        ih k (by simp at hk; omega) (fun x hx => hL x (by simp [hx]))]
      rfl


/-! The ABI encodings of L19f/Key.lean. -/

theorem take_sum (L : Nat) : ∀ (items : List (List Nat)) (k : Nat), (∀ it ∈ items, it.length = L) →
    ((items.take k).map List.length).sum = min k items.length * L := by
  intro items
  induction items with
  | nil => intro k _; simp
  | cons it items ih =>
    intro k hL
    cases k with
    | zero => simp
    | succ k =>
      rw [List.take_succ_cons, List.map_cons, List.sum_cons, ih k (fun x hx => hL x (by simp [hx])),
        hL it (by simp), List.length_cons, Nat.succ_min_succ, Nat.succ_mul]
      omega

theorem flatten_len (L : Nat) : ∀ (items : List (List Nat)), (∀ it ∈ items, it.length = L) →
    items.flatten.length = items.length * L := by
  intro items
  induction items with
  | nil => intro _; simp
  | cons it items ih =>
    intro hL
    rw [List.flatten_cons, List.length_append, ih (fun x hx => hL x (by simp [hx])), hL it (by simp),
      List.length_cons, Nat.succ_mul]
    omega

/-- The offsets of `encDyn` for items of length L. -/
theorem encDyn_offs (L : Nat) (items : List (List Nat)) (hL : ∀ it ∈ items, it.length = L) :
    ((List.range items.length).map fun k => 32 * items.length + ((items.take k).map List.length).sum) =
      (List.range items.length).map fun k => 32 * items.length + k * L := by
  apply List.map_congr_left
  intro k hk
  rw [take_sum L items k hL, Nat.min_eq_left (by simp at hk; omega)]

theorem encDyn_len (L : Nat) (items : List (List Nat)) (hL : ∀ it ∈ items, it.length = L) :
    (encDyn items).length = 32 + 32 * items.length + items.length * L := by
  dsimp only [encDyn]
  simp only [List.length_append, wbytes_length, flatMap_wbytes_length, List.length_map, List.length_range,
    flatten_len L items hL]

theorem encDyn_w0 (items : List (List Nat)) : wl (encDyn items) 0 = items.length % 2 ^ 256 := by
  dsimp only [encDyn]
  rw [List.append_assoc, wl_wbytes]

theorem encDyn_off (L : Nat) (items : List (List Nat)) (hL : ∀ it ∈ items, it.length = L) (k q : Nat)
    (hk : k < items.length) (hq : q = 32 + 32 * k) :
    wl (encDyn items) q = (32 * items.length + k * L) % 2 ^ 256 := by
  subst hq
  dsimp only [encDyn]
  rw [encDyn_offs L items hL, List.append_assoc,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length, show 32 + 32 * k - 32 = 32 * k by omega,
    wl_words _ _ k (by simp; omega)]
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hk]
  rfl

theorem encDyn_in (L : Nat) (items : List (List Nat)) (hL : ∀ it ∈ items, it.length = L) (k p q : Nat)
    (hk : k < items.length) (hp : p + 32 ≤ L) (hq : q = 32 + 32 * items.length + k * L + p) :
    wl (encDyn items) q = wl (items.getD k []) p := by
  subst hq
  dsimp only [encDyn]
  rw [← List.append_nil items.flatten,
    wl_app_r _ _ _ (by simp only [List.length_append, wbytes_length, flatMap_wbytes_length, List.length_map, List.length_range]; omega)]
  simp only [List.length_append, wbytes_length, flatMap_wbytes_length, List.length_map, List.length_range]
  rw [show 32 + 32 * items.length + k * L + p - (32 + 32 * items.length) = k * L + p by omega,
    wl_flatten L [] p hp items k hk hL]

theorem getD_range_map (f : Nat → List Nat) (n k : Nat) (hk : k < n) :
    ((List.range n).map f).getD k [] = f k := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hk]
  rfl

theorem compact_len (a : Array Nat) : (compact a).length = 32 := by simp [compact]

theorem encWords_len (a : Array Nat) : (encWords (compact a)).length = 1056 := by
  unfold encWords
  rw [List.length_append, wbytes_length, flatMap_wbytes_length, compact_len]

theorem encWords_w0 (a : Array Nat) : wl (encWords (compact a)) 0 = 32 := by
  unfold encWords
  rw [wl_wbytes, compact_len]

theorem enc1_w0 (e : List Nat) : wl (enc1 e) 0 = 32 := by
  unfold enc1
  rw [wl_wbytes]

theorem enc1_in (e : List Nat) (p q : Nat) (hq : q = 32 + p) : wl (enc1 e) q = wl e p := by
  subst hq
  unfold enc1
  rw [wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length, Nat.add_sub_cancel_left]

theorem enc1_len (e : List Nat) : (enc1 e).length = 32 + e.length := by
  unfold enc1
  rw [List.length_append, wbytes_length]

theorem encBytes_len (b : List Nat) (h : b.length % 32 = 0) : (encBytes b).length = 32 + b.length := by
  unfold encBytes
  rw [h]
  simp [wbytes_length]

theorem encBytes_w0 (b : List Nat) : wl (encBytes b) 0 = b.length % 2 ^ 256 := by
  unfold encBytes
  rw [List.append_assoc, wl_wbytes]

theorem encBytes_in (b : List Nat) (p q : Nat) (hp : p + 32 ≤ b.length) (hq : q = 32 + p) :
    wl (encBytes b) q = wl b p := by
  subst hq
  unfold encBytes
  rw [List.append_assoc, wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length, Nat.add_sub_cancel_left,
    wl_app_l _ _ _ hp]

/-! The layout of the key blob. -/

/-- Row i of Â: the encoding of its four polynomials. -/
def rowE (key : Key) (i : Nat) : List Nat :=
  encDyn ((List.range 4).map fun j => encWords (compact ((key.a.getD i #[]).getD j #[])))

/-- Â: the encoding of its four rows. -/
def aE (key : Key) : List Nat := encDyn ((List.range 4).map fun i => rowE key i)

/-- t̂: the encoding of its four polynomials. -/
def tE (key : Key) : List Nat := encDyn ((List.range 4).map fun i => encWords (compact (key.t.getD i #[])))

theorem keyBlob_eq (key : Key) :
    keyBlob key = enc3 (enc1 (aE key)) (key.tr.map UInt8.toNat) (enc1 (tE key)) := rfl

theorem polys_len (f : Nat → Array Nat) :
    ∀ it ∈ (List.range 4).map (fun j => encWords (compact (f j))), it.length = 1056 := by
  intro it hit
  simp only [List.mem_map] at hit
  obtain ⟨j, _, rfl⟩ := hit
  exact encWords_len _

theorem rowE_len (key : Key) (i : Nat) : (rowE key i).length = 4384 := by
  unfold rowE
  rw [encDyn_len 1056 _ (polys_len _)]
  simp

theorem rows_len (key : Key) : ∀ it ∈ (List.range 4).map (fun i => rowE key i), it.length = 4384 := by
  intro it hit
  simp only [List.mem_map] at hit
  obtain ⟨j, _, rfl⟩ := hit
  exact rowE_len key j

theorem aE_len (key : Key) : (aE key).length = 17696 := by
  unfold aE
  rw [encDyn_len 4384 _ (rows_len key)]
  simp

theorem tE_len (key : Key) : (tE key).length = 4384 := by
  unfold tE
  rw [encDyn_len 1056 _ (polys_len _)]
  simp

/-- A word of a four-polynomial encoding (a row of Â, or t̂): count, offsets, polynomial lengths. -/
theorem polys_w0 (f : Nat → Array Nat) : wl (encDyn ((List.range 4).map fun j => encWords (compact (f j)))) 0 = 4 := by
  rw [encDyn_w0]; simp

theorem polys_off (f : Nat → Array Nat) (k q : Nat) (hk : k < 4) (hq : q = 32 + 32 * k) :
    wl (encDyn ((List.range 4).map fun j => encWords (compact (f j)))) q = 128 + k * 1056 := by
  rw [encDyn_off 1056 _ (polys_len f) k q (by simp; omega) hq]
  simp only [List.length_map, List.length_range]
  exact Nat.mod_eq_of_lt (by omega)

theorem polys_len_word (f : Nat → Array Nat) (k q : Nat) (hk : k < 4) (hq : q = 160 + 1056 * k) :
    wl (encDyn ((List.range 4).map fun j => encWords (compact (f j)))) q = 32 := by
  rw [encDyn_in 1056 _ (polys_len f) k 0 q (by simp; omega) (by omega) (by simp only [List.length_map, List.length_range]; omega),
    getD_range_map _ 4 k hk, encWords_w0]

theorem aE_w0 (key : Key) : wl (aE key) 0 = 4 := by
  unfold aE; rw [encDyn_w0]; simp

theorem aE_off (key : Key) (k q : Nat) (hk : k < 4) (hq : q = 32 + 32 * k) : wl (aE key) q = 128 + k * 4384 := by
  unfold aE
  rw [encDyn_off 4384 _ (rows_len key) k q (by simp; omega) hq]
  simp only [List.length_map, List.length_range]
  exact Nat.mod_eq_of_lt (by omega)

theorem aE_in (key : Key) (k p q : Nat) (hk : k < 4) (hp : p + 32 ≤ 4384) (hq : q = 160 + 4384 * k + p) :
    wl (aE key) q = wl (rowE key k) p := by
  unfold aE
  rw [encDyn_in 4384 _ (rows_len key) k p q (by simp; omega) hp (by simp only [List.length_map, List.length_range]; omega),
    getD_range_map _ 4 k hk]

/-- The words of the blob: the three offsets, then Â, tr and t̂. -/
theorem blob_h0 (key : Key) (htr : key.tr.length = 64) : wl (keyBlob key) 0 = 96 := by
  rw [keyBlob_eq]; unfold enc3
  simp only [List.append_assoc]
  rw [wl_wbytes]

theorem blob_h1 (key : Key) (htr : key.tr.length = 64) : wl (keyBlob key) 32 = 0x45c0 := by
  rw [keyBlob_eq]; unfold enc3
  simp only [List.append_assoc]
  rw [wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length, wl_wbytes,
    encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len]

theorem blob_h2 (key : Key) (htr : key.tr.length = 64) : wl (keyBlob key) 64 = 0x4620 := by
  rw [keyBlob_eq]; unfold enc3
  simp only [List.append_assoc]
  rw [wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length, wl_wbytes,
    encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len,
    encBytes_len _ (by rw [List.length_map, htr]), List.length_map, htr]

/-- A word of the blob inside Â (from byte 160 of the blob: the encoding `aE`). -/
theorem blob_a (key : Key) (htr : key.tr.length = 64) (q r : Nat) (hr : r + 32 ≤ 17696) (hq : q = 160 + r) :
    wl (keyBlob key) q = wl (aE key) r := by
  subst hq
  rw [keyBlob_eq]; unfold enc3
  simp only [List.append_assoc]
  rw [wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_l _ _ _ (by rw [encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len]; omega),
    encBytes_in _ (r + 32) _ (by rw [enc1_len, aE_len]; omega) (by omega),
    enc1_in _ r _ (by omega)]

theorem blob_a0 (key : Key) (htr : key.tr.length = 64) : wl (keyBlob key) 128 = 32 := by
  rw [keyBlob_eq]; unfold enc3
  simp only [List.append_assoc]
  rw [wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_l _ _ _ (by rw [encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len]; omega),
    encBytes_in _ 0 _ (by rw [enc1_len, aE_len]; omega) (by omega), enc1_w0]

/-- The length word of tr. -/
theorem blob_tr (key : Key) (htr : key.tr.length = 64) : wl (keyBlob key) 17856 = 64 := by
  rw [keyBlob_eq]; unfold enc3
  simp only [List.append_assoc]
  rw [wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len]; omega),
    encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len,
    show 17856 - 32 - 32 - 32 - (32 + (32 + 17696)) = 0 by rfl,
    wl_app_l _ _ _ (by rw [encBytes_len _ (by rw [List.length_map, htr]), List.length_map, htr]; omega),
    encBytes_w0, List.length_map, htr]

/-- A word of the blob inside t̂ (from byte 18016 of the blob: the encoding `tE`). -/
theorem blob_t (key : Key) (htr : key.tr.length = 64) (q r : Nat) (hr : r + 32 ≤ 4384) (hq : q = 18016 + r) :
    wl (keyBlob key) q = wl (tE key) r := by
  subst hq
  rw [keyBlob_eq]; unfold enc3
  simp only [List.append_assoc]
  rw [wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len]; omega),
    encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len,
    wl_app_r _ _ _ (by rw [encBytes_len _ (by rw [List.length_map, htr]), List.length_map, htr]; omega),
    encBytes_len _ (by rw [List.length_map, htr]), List.length_map, htr,
    encBytes_in _ (r + 32) _ (by rw [enc1_len, tE_len]; omega) (by omega), enc1_in _ r _ (by omega)]

theorem blob_t0 (key : Key) (htr : key.tr.length = 64) : wl (keyBlob key) 17984 = 32 := by
  rw [keyBlob_eq]; unfold enc3
  simp only [List.append_assoc]
  rw [wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [wbytes_length]; omega), wbytes_length,
    wl_app_r _ _ _ (by rw [encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len]; omega),
    encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len,
    wl_app_r _ _ _ (by rw [encBytes_len _ (by rw [List.length_map, htr]), List.length_map, htr]; omega),
    encBytes_len _ (by rw [List.length_map, htr]), List.length_map, htr,
    encBytes_in _ 0 _ (by rw [enc1_len, tE_len]; omega) (by omega), enc1_w0]

/-- A code word of an account whose code is `0x00 ‖ keyBlob key` (the code that SSTORE2 installs). -/
theorem code_word (g : Nat → Nat) (key : Key) (hg : ∀ j, g j = (0 :: keyBlob key).getD j 0) (q o : Nat)
    (ho : o = q + 1) : wordAt g o = wl (keyBlob key) q := by
  subst ho
  have e : g = fun j => (0 :: keyBlob key).getD j 0 := funext hg
  rw [e]
  exact wl_cons 0 (keyBlob key) q

end L20f
