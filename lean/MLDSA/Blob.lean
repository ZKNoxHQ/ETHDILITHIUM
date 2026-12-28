/- SPDX-License-Identifier: MIT
   Byte-indexed reads from the expanded key returned by the frontend.
   The proof tracks each 32-byte length word, the little-endian order of
   coefficients inside each big-endian word, and the final tr bytes.
-/
import MLDSA.Key

namespace MLDSA

private theorem little_emit (n x : Nat) :
    little (emitLE n x) = x % 256^n := by
  induction n generalizing x with
  | zero => simp [emitLE, little, Nat.mod_one]
  | succ n ih =>
    have step : emitLE (n+1) x = UInt8.ofNat x :: emitLE n (x / 256) := by
      unfold emitLE
      rw [List.range_succ_eq_map, List.map_cons, List.map_map]
      simp only [Nat.mul_zero, Nat.shiftRight_zero]
      congr 2
      funext i
      change UInt8.ofNat (x >>> (8 * (i+1))) = UInt8.ofNat ((x / 256) >>> (8*i))
      rw [Nat.shiftRight_eq_div_pow, Nat.shiftRight_eq_div_pow, Nat.mul_succ,
        Nat.add_comm (8*i), Nat.pow_add, Nat.div_div_eq_div_mul]
    rw [step, little, ih, UInt8.toNat_ofNat', @Nat.pow_succ' 256 n,
      Nat.mod_mul (a := 256) (b := 256^n), Nat.add_comm]

theorem wordBE_size (x : Nat) : (wordBE x).length = 32 := by
  simp [wordBE, emitLE]

theorem wordBE_read (x : Nat) : big (wordBE x) = x % 2^256 := by
  rw [big, wordBE, List.reverse_reverse, little_emit]

private theorem pack32_fits (xs : List Nat) : packE 32 xs < 2^(32*xs.length) := by
  rw [pack_eq]
  induction xs with
  | nil => decide
  | cons x xs ih =>
    have h : packN 32 (x::xs) = x % 2^32 + 2^32 * packN 32 xs := rfl
    rw [h, List.length_cons, Nat.mul_succ, Nat.pow_add]
    omega

private theorem flat_size {α : Type} (xs : List α) (f : α → Bytes) (w : Nat)
    (hw : ∀ x ∈ xs, (f x).length = w) :
    (xs.flatMap f).length = w * xs.length := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    rw [List.flatMap_cons, List.length_append, hw x (by simp),
        ih (fun y hy => hw y (by simp [hy])), List.length_cons, Nat.mul_succ, Nat.add_comm]

/-- A load at a byte offset known to be in bounds. -/
def blobWord (bytes : Bytes) (offset : Nat) : Nat := big ((bytes.drop offset).take 32)

private theorem flat_load {α : Type} (xs : List α) (f : α → Bytes) (w : Nat)
    (hw : ∀ x ∈ xs, (f x).length = w) (i off : Nat) (hi : i < xs.length)
    (hoff : off + 32 ≤ w) :
    blobWord (xs.flatMap f) (w*i + off) = blobWord (f xs[i]) off := by
  induction xs generalizing i with
  | nil => simp at hi
  | cons x xs ih =>
    rw [List.flatMap_cons]
    have hx := hw x (by simp)
    cases i with
    | zero =>
      rw [List.getElem_cons_zero, Nat.mul_zero, Nat.zero_add]
      unfold blobWord
      rw [List.drop_append_of_le_length (by omega : off ≤ (f x).length)]
      rw [List.take_append_of_le_length (show 32 ≤ ((f x).drop off).length by
        rw [List.length_drop]; omega)]
    | succ i =>
      rw [List.getElem_cons_succ, Nat.mul_succ, Nat.add_comm (w*i), Nat.add_assoc,
          ← hx, show (f x).length*i = w*i by rw [hx]]
      unfold blobWord
      rw [List.drop_length_add_append]
      exact ih (fun y hy => hw y (by simp [hy])) i (by simpa using hi)

private def keyWord (a : Array Nat) (i : Nat) : Nat :=
  packE 32 ((List.range 8).map fun j => a.getD (8*i+j) 0)

private theorem poly_size (a : Array Nat) : (serializePoly a).length = 1056 := by
  unfold serializePoly
  rw [List.length_append, wordBE_size, flat_size _ _ 32 (fun _ _ => wordBE_size _),
      List.length_range]

theorem poly_header (a : Array Nat) : blobWord (serializePoly a) 0 = 32 := by
  unfold blobWord serializePoly
  rw [List.drop_zero, List.take_append_of_le_length (by simp [wordBE_size]),
      List.take_of_length_le (by simp [wordBE_size]), wordBE_read]

theorem poly_read (a : Array Nat) (i j : Nat) (hi : i < 32) (hj : j < 8) :
    fieldE 32 (blobWord (serializePoly a) (32 + 32*i)) j =
      (a.getD (8*i+j) 0) % 2^32 := by
  let f := fun k => wordBE (keyWord a k)
  have he : blobWord (serializePoly a) (32 + 32*i) = blobWord ((List.range 32).flatMap f) (32*i + 0) := by
    change blobWord (wordBE 32 ++ (List.range 32).flatMap f) _ = _
    unfold blobWord
    rw [Nat.add_zero, show 32 + 32*i = (wordBE 32).length + 32*i by rw [wordBE_size], List.drop_length_add_append]
  rw [he, flat_load _ f 32 (fun _ _ => wordBE_size _) i 0 (by simpa using hi) (by decide),
      List.getElem_range]
  have hfit : keyWord a i < 2^256 := by
    unfold keyWord
    apply Nat.lt_of_lt_of_eq (pack32_fits _) (by simp)
  have hf : blobWord (f i) 0 = keyWord a i := by
    unfold f blobWord
    rw [List.drop_zero, List.take_of_length_le (by simp [wordBE_size]), wordBE_read,
        Nat.mod_eq_of_lt hfit]
  rw [hf]
  exact key_read a i j hj

/-- Polynomial slots of the expanded public key, matrix first and t1 last. -/
def keySlots (key : Key) : List (Array Nat) :=
  key.a.toList.flatMap Array.toList ++ key.t.toList

private theorem slot_layout (key : Key) :
    serialize key = (keySlots key).flatMap serializePoly ++ (wordBE 64 ++ key.tr) := by
  simp only [serialize, keySlots, List.flatMap_append, List.flatMap_assoc, List.append_assoc]

private theorem slots_size (key : Key) :
    ((keySlots key).flatMap serializePoly).length = 1056 * (keySlots key).length :=
  flat_size _ _ _ (fun x _ => poly_size x)

private theorem load_slot (key : Key) (slot off : Nat)
    (hs : slot < (keySlots key).length) (ho : off + 32 ≤ 1056) :
    blobWord (serialize key) (1056*slot + off) =
      blobWord (serializePoly (keySlots key)[slot]) off := by
  rw [slot_layout, ← flat_load _ _ 1056 (fun x _ => poly_size x) slot off hs ho]
  unfold blobWord
  have hw := slots_size key
  rw [List.drop_append_of_le_length (by omega :
      1056 * slot + off ≤ ((keySlots key).flatMap serializePoly).length)]
  rw [List.take_append_of_le_length (show 32 ≤
    (((keySlots key).flatMap serializePoly).drop (1056*slot + off)).length by
      rw [List.length_drop]; omega)]

theorem blob_header (key : Key) (slot : Nat) (hs : slot < (keySlots key).length) :
    blobWord (serialize key) (1056*slot) = 32 := by
  simpa only [Nat.add_zero] using (load_slot key slot 0 hs (by decide)).trans (poly_header _)

/-- Calldata read of coefficient k in polynomial slot f of the expanded key. -/
def blobCoeff (bytes : Bytes) (f k : Nat) : Nat :=
  fieldE 32 (blobWord bytes (1056*f + (32 + 32*(k/8)))) (k%8)

theorem blob_read (key : Key) (slot k : Nat) (hs : slot < (keySlots key).length)
    (hk : k < 256) :
    blobCoeff (serialize key) slot k = ((keySlots key)[slot].getD k 0) % 2^32 := by
  unfold blobCoeff
  rw [load_slot _ _ _ hs (by omega), poly_read _ _ _ (by omega) (by omega),
    Nat.div_add_mod k 8]

theorem blob_tr (key : Key) :
    blobWord (serialize key) (1056*(keySlots key).length) = 64 ∧
    (serialize key).drop (1056*(keySlots key).length + 32) = key.tr := by
  rw [slot_layout, ← slots_size]
  constructor
  · unfold blobWord
    rw [List.drop_left, List.take_append_of_le_length (by simp [wordBE_size]),
      List.take_of_length_le (by simp [wordBE_size]), wordBE_read]
  · rw [List.drop_length_add_append]
    exact (by simpa only [wordBE_size] using (List.drop_left (l₁:=wordBE 64) (l₂:=key.tr)))

/-- Layout and canonicality conditions for the key consumed by the verifier. -/
structure KeyLayout (p : Level) (key : Key) : Prop where
  rows : key.a.size = p.k
  cols : ∀ row ∈ key.a.toList, row.size = p.l
  shifts : key.t.size = p.k
  digest : key.tr.length = 64
  width : ∀ a ∈ keySlots key, a.size = 256
  canonical : ∀ a ∈ keySlots key, ∀ k, k < 256 → a.getD k 0 < q

private theorem matrix_count (p : Level) (key : Key) (h : KeyLayout p key) :
    (key.a.toList.flatMap Array.toList).length = p.k * p.l := by
  rw [List.length_flatMap]
  have hw : key.a.toList.map (fun x => x.toList.length) =
      key.a.toList.map (fun _ => p.l) :=
    List.map_congr_left (fun x hx => (Array.length_toList).trans (h.cols x hx))
  rw [hw, List.map_const', List.sum_replicate_nat, Array.length_toList, h.rows]

theorem blob_slots (p : Level) (key : Key) (h : KeyLayout p key) :
    (keySlots key).length = p.k * (p.l + 1) := by
  rw [keySlots, List.length_append, matrix_count p key h, Array.length_toList,
    h.shifts, Nat.mul_succ]

theorem blob_size (p : Level) (key : Key) (h : KeyLayout p key) :
    (serialize key).length = p.blobBytes := by
  rw [slot_layout, List.length_append, slots_size, blob_slots p key h, List.length_append,
    wordBE_size, h.digest, Level.blobBytes, Nat.mul_assoc]

theorem blob_canonical_read (p : Level) (key : Key) (h : KeyLayout p key)
    (slot k : Nat) (hs : slot < (keySlots key).length) (hk : k < 256) :
    blobCoeff (serialize key) slot k = (keySlots key)[slot].getD k 0 := by
  have hb := h.canonical _ (List.getElem_mem hs) k hk
  unfold q at hb
  rw [blob_read _ _ _ hs hk, Nat.mod_eq_of_lt (by omega)]

/-- The caller has already checked the polynomial count and length headers. -/
def readBlobPoly (bytes : Bytes) (slot : Nat) : Array Nat :=
  Array.ofFn (fun k : Fin 256 => blobCoeff bytes slot k)

def decodeBlob (p : Level) (bytes : Bytes) : Key where
  a := Array.ofFn fun i : Fin p.k => Array.ofFn fun j : Fin p.l =>
      readBlobPoly bytes (i.val * p.l + j.val)
  t := Array.ofFn fun i : Fin p.k => readBlobPoly bytes (p.k * p.l + i.val)
  tr := bytes.drop (1056 * (p.k * (p.l+1)) + 32)

private theorem read_blob_poly (p : Level) (key : Key) (h : KeyLayout p key)
    (slot : Nat) (a : Array Nat) (ha : (keySlots key)[slot]? = some a) :
    readBlobPoly (serialize key) slot = a := by
  obtain ⟨hs, rfl⟩ := List.getElem?_eq_some_iff.mp ha
  have hw := h.width _ (List.getElem_mem hs)
  unfold readBlobPoly
  apply Array.ext (by rw [Array.size_ofFn, hw])
  intro i hi hj
  rw [Array.getElem_ofFn, blob_canonical_read p key h slot i hs (by simpa using hi),
      Array.getD_eq_getD_getElem?, Array.getElem?_eq_getElem hj]
  rfl

private theorem row_major (rows : List (Array (Array Nat))) (w : Nat)
    (hw : ∀ row ∈ rows, row.size = w) (i j : Nat) (hi : i < rows.length) (hj : j < w) :
    (rows.flatMap Array.toList)[i*w+j]? = rows[i][j]? := by
  induction rows generalizing i with
  | nil => simp at hi
  | cons row rest ih =>
    have hr := hw row (by simp)
    rw [List.flatMap_cons]
    cases i with
    | zero =>
      rw [Nat.zero_mul, Nat.zero_add, List.getElem?_append_left (by simpa [hr]),
        Array.getElem?_toList, List.getElem_cons_zero]
    | succ i =>
      rw [Nat.succ_mul, List.getElem?_append_right (by rw [Array.length_toList, hr]; omega),
        Array.length_toList, hr, show i*w+w+j-w = i*w+j by omega, List.getElem_cons_succ]
      exact ih (fun row' hrow => hw row' (by simp [hrow])) i (by simpa using hi)

/-- Left inverse for the complete serialized layout at all three levels.
    KeyLayout constrains sizes and coefficients only. It does not assert
    that an arbitrary received blob corresponds to a bound public key. -/
theorem blob_decode (p : Level) (key : Key) (h : KeyLayout p key) :
    decodeBlob p (serialize key) = key := by
  have ha : (decodeBlob p (serialize key)).a = key.a := by
    unfold decodeBlob
    dsimp only
    apply Array.ext (by rw [Array.size_ofFn, h.rows])
    intro i hi hi'
    rw [Array.getElem_ofFn]
    have hi0 : i < key.a.toList.length := by simpa using hi'
    have hrow : key.a[i].size = p.l := by
      simpa only [Array.getElem_toList] using h.cols _ (List.getElem_mem hi0)
    apply Array.ext (by rw [Array.size_ofFn, hrow])
    intro j hj hj'
    rw [Array.getElem_ofFn]
    have hj0 : j < p.l := by omega
    apply read_blob_poly p key h
    change (keySlots key)[i*p.l+j]? = some key.a[i][j]
    have hb : i*p.l+j < p.k*p.l := by
      have hh := Nat.mul_le_mul_right p.l (show i+1 ≤ p.k by rw [← h.rows]; omega)
      rw [Nat.succ_mul] at hh
      omega
    rw [keySlots, List.getElem?_append_left (by rw [matrix_count p key h]; exact hb),
        row_major _ _ h.cols i j hi0 hj0, Array.getElem_toList, Array.getElem?_eq_getElem hj']
  have ht : (decodeBlob p (serialize key)).t = key.t := by
    unfold decodeBlob
    dsimp only
    apply Array.ext (by rw [Array.size_ofFn, h.shifts])
    intro i hi hi'
    rw [Array.getElem_ofFn]
    apply read_blob_poly p key h
    change (keySlots key)[p.k*p.l+i]? = some key.t[i]
    rw [keySlots, List.getElem?_append_right (by rw [matrix_count p key h]; omega),
        matrix_count p key h, Nat.add_sub_cancel_left, Array.getElem?_toList,
        Array.getElem?_eq_getElem hi']
  have hd : (decodeBlob p (serialize key)).tr = key.tr := by
    simpa only [decodeBlob, blob_slots p key h] using (blob_tr key).2
  cases key
  exact Key.mk.injEq _ _ _ _ _ _ |>.mpr ⟨ha, ht, hd⟩

private theorem mapM_sound {α β : Type} {xs : List α} {ys : List β} {f : α → Option β}
    (h : xs.mapM f = some ys) :
    ys.length = xs.length ∧ ∀ y ∈ ys, ∃ x, f x = some y := by
  induction xs generalizing ys with
  | nil =>
    simp only [List.mapM_nil, pure, Option.some.injEq] at h
    subst ys
    simp
  | cons a xs ih =>
    simp only [List.mapM_cons, bind, pure, Option.bind_eq_some_iff, Option.some.injEq] at h
    obtain ⟨b,hb,rest,hr,rfl⟩ := h
    obtain ⟨hlen,hall⟩ := ih hr
    constructor
    · simp [hlen]
    · intro v hv
      rcases List.mem_cons.mp hv with rfl | hv
      · exact ⟨a,hb⟩
      · exact hall _ hv

private theorem candidate_bound (bs : Bytes) (x : Nat) (hx : x ∈ candidates bs) : x < q := by
  induction bs using candidates.induct with
  | case1 b0 b1 b2 bs v hv ih =>
    rw [candidates, if_pos hv] at hx
    rcases List.mem_cons.mp hx with rfl | hx
    · exact hv
    · exact ih hx
  | case2 b0 b1 b2 bs v hv ih =>
    rw [candidates, if_neg hv] at hx
    exact ih hx
  | case3 bs h =>
    rw [candidates.eq_2 bs h] at hx
    simp at hx

private def CanonicalPoly (a : Array Nat) : Prop :=
  a.size = 256 ∧ ∀ k, k < 256 → a.getD k 0 < q

private theorem expandA_bound (H : Xof) (rho : Bytes) (i j : Nat) (a : Array Nat)
    (hx : expandA H rho i j = some a) : CanonicalPoly a := by
  unfold expandA at hx
  dsimp only at hx
  split at hx
  · rename_i hsize
    obtain rfl := Option.some.inj hx
    constructor
    · exact (List.size_toArray).trans hsize
    · intro k hk
      have h := (show k < _ from Nat.lt_of_lt_of_eq hk hsize.symm)
      rw [Array.getD_eq_getD_getElem?, Array.getElem?_eq_getElem
        (by rwa [List.size_toArray]), List.getElem_toArray]
      exact candidate_bound _ _ (List.mem_of_mem_take (List.getElem_mem h))
  · contradiction

private theorem array_bound_general (r : Array Int) : CanonicalPoly (toCoeffs (nttRead r)) := by
  unfold toCoeffs
  constructor
  · exact Array.size_ofFn
  · intro k hk
    rw [Array.getD_eq_getD_getElem?, Array.getElem?_eq_getElem (by simpa using hk), Array.getElem_ofFn]
    change ((r.getD k 0 % (q : Int)).toNat < q)
    have hlt := Int.emod_lt_of_pos (r.getD k 0) (by decide : (0 : Int) < (q : Int))
    unfold q at *
    omega

private theorem transform_bound (v : Poly) : CanonicalPoly (transformE false v) := by
  unfold transformE
  exact array_bound_general (nttEvmArray (schedule false) v)

/-- Every successful expansion produces the expected dimensions and all
    coefficients are canonical. Only the digest length is required of H. -/
theorem expanded_layout (p : Level) (H : Xof) (pk : Bytes) (key : Key)
    (hh : (H.hash pk 64).length = 64) (he : expandFront p H pk = some key) :
    KeyLayout p key := by
  simp only [expandFront, batch_key_eq 64 (by decide), expandWith, bind, Option.bind_eq_some_iff, pure, Option.some.injEq] at he
  obtain ⟨rows, hrows, rfl⟩ := he
  obtain ⟨hlen, hall⟩ := mapM_sound hrows
  have row_spec (r : Array (Array Nat)) (hr : r ∈ rows) :
      r.size = p.l ∧ ∀ a ∈ r.toList, CanonicalPoly a := by
    obtain ⟨i,hi⟩ := hall r hr
    obtain ⟨as, ha, hr'⟩ := Option.bind_eq_some_iff.mp hi
    obtain rfl := Option.some.inj hr'
    obtain ⟨hw,hf⟩ := mapM_sound ha
    rw [List.size_toArray, List.toList_toArray]
    constructor
    · simpa using hw
    · intro a h
      obtain ⟨j,hj⟩ := hf a h
      exact expandA_bound _ _ _ _ _ hj
  have spec (a : Array Nat) (ha : a ∈ rows.flatMap Array.toList ++
      (List.range p.k).map (fun i => transformE false (shifted pk i))) : CanonicalPoly a := by
    rcases List.mem_append.mp ha with h | h
    · obtain ⟨r, hr, h⟩ := List.mem_flatMap.mp h
      exact (row_spec r hr).2 a h
    · obtain ⟨i, _, rfl⟩ := List.mem_map.mp h
      exact transform_bound _
  constructor
  · simpa using hlen
  · intro r hr
    exact (row_spec r (by simpa using hr)).1
  · simp
  · exact hh
  · intro a ha
    exact (spec a (by simpa [keySlots] using ha)).1
  · intro a ha
    exact (spec a (by simpa [keySlots] using ha)).2

end MLDSA
