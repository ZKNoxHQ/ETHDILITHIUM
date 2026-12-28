/- SPDX-License-Identifier: MIT -/
import MLDSA.Wire
import MLDSA.Nist

/-!
# Wire keys of a FIPS 204 public key

The encoder of `bench/mldsa/tx/wire.py` as a function of a transport plan,
and the proof that the front end of `Wire.lean` rebuilds, from every such
key, the expanded key of the public key: `decode_encode`. With `Nist.lean`
this gives the verdict of the front end against FIPS 204: `nist_wire_verify`.
-/
namespace MLDSA.Wire
open MLDSA.FIPS204

/-! ### Lists -/

private theorem flatMap_length {α : Type} (f : Nat → List α) (w n : Nat)
    (hw : ∀ i, i < n → (f i).length = w) : ((List.range n).flatMap f).length = w * n := by
  induction n generalizing f with
  | zero => rfl
  | succ n ih =>
    rw [List.range_succ_eq_map, List.flatMap_cons, List.flatMap_map, List.length_append,
      hw 0 (by omega), ih (fun i => f (i + 1)) (fun i hi => hw (i + 1) (by omega)), Nat.mul_succ,
      Nat.add_comm]

/-- Chunk m of a concatenation of chunks of the same size. -/
private theorem flatMap_chunk {α : Type} (f : Nat → List α) (w n m : Nat)
    (hw : ∀ i, i < n → (f i).length = w) (hm : m < n) :
    (((List.range n).flatMap f).drop (w * m)).take w = f m := by
  induction n generalizing f m with
  | zero => omega
  | succ n ih =>
    rw [List.range_succ_eq_map, List.flatMap_cons, List.flatMap_map]
    cases m with
    | zero => rw [Nat.mul_zero, List.drop_zero, List.take_left' (hw 0 (by omega))]
    | succ m =>
      have h0 := hw 0 (by omega)
      rw [Nat.mul_succ, Nat.add_comm, ← h0, List.drop_length_add_append, h0]
      exact ih (fun i => f (i + 1)) m (fun i hi => hw (i + 1) (by omega)) (by omega)

/-- c fields per group, group after group, are the fields in order. -/
private theorem range_flat {α : Type} (g : Nat → α) (c w : Nat) :
    ((List.range w).flatMap fun m => (List.range c).map fun t => g (c * m + t)) =
      (List.range (c * w)).map g := by
  induction w with
  | zero => rfl
  | succ w ih =>
    rw [List.range_succ, List.flatMap_append, ih, Nat.mul_succ, List.range_add, List.map_append,
      List.map_map]
    simp

private theorem map_range_getD {α : Type} (l : List α) (n : Nat) (d : α) (h : l.length = n) :
    (List.range n).map (fun i => l.getD i d) = l := by
  apply List.ext_getElem?
  intro i
  rw [List.getElem?_map]
  by_cases hi : i < n
  · rw [List.getElem?_range hi]
    show some (l.getD i d) = l[i]?
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    rfl
  · rw [List.getElem?_eq_none (by simp; omega), List.getElem?_eq_none (by omega)]
    rfl

private theorem map_range_drop {α : Type} (l : List α) (a n : Nat) (d : α)
    (h : l.length = a + n) : (List.range n).map (fun i => l.getD (a + i) d) = l.drop a := by
  have := map_range_getD (l.drop a) n d (by rw [List.length_drop]; omega)
  rw [← this]
  apply List.map_congr_left
  intro i _
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_drop]

/-! ### Fields -/

/-- n bytes, most significant first. -/
def emitBE (n x : Nat) : Bytes := (emitLE n x).reverse

theorem emitBE_length (n x : Nat) : (emitBE n x).length = n := by
  simp [emitBE, emitLE]

private theorem little_emit (n x : Nat) : little (emitLE n x) = x % 256 ^ n := by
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

theorem big_emitBE (n x : Nat) (h : x < 256 ^ n) : big (emitBE n x) = x := by
  rw [big, emitBE, List.reverse_reverse, little_emit, Nat.mod_eq_of_lt h]

private theorem packN_lt (w : Nat) (xs : List Nat) : packN w xs < 2 ^ (w * xs.length) := by
  induction xs with
  | nil => simp [packN]
  | cons x xs ih =>
    have h : packN w (x :: xs) = x % 2 ^ w + 2 ^ w * packN w xs := rfl
    have hx : x % 2 ^ w < 2 ^ w := Nat.mod_lt _ (Nat.pow_pos (by decide))
    rw [h, List.length_cons, Nat.mul_succ, Nat.pow_add, Nat.mul_comm (2 ^ (w * xs.length))]
    have := Nat.mul_le_mul_left (2 ^ w) (Nat.succ_le_of_lt ih)
    rw [Nat.mul_succ] at this
    omega

/-- The fields of a packed group. -/
private theorem group_pack (width count size : Nat) (cs : Nat → Nat)
    (hsize : 8 * size = width * count) (hc : ∀ t, cs t < 2 ^ width) :
    group width count (emitBE size (packN width ((List.range count).map cs))) =
      (List.range count).map cs := by
  have hfit : packN width ((List.range count).map cs) < 256 ^ size := by
    have := packN_lt width ((List.range count).map cs)
    rw [List.length_map, List.length_range, ← hsize, Nat.pow_mul] at this
    exact this
  unfold group
  rw [big_emitBE _ _ hfit]
  apply List.map_congr_left
  intro t ht
  have ht' : t < count := List.mem_range.mp ht
  rw [pack_read _ _ t (by simp [ht'])]
  simp only [List.getElem_map, List.getElem_range]
  exact Nat.mod_eq_of_lt (hc t)

/-- `words` words of a polynomial from word `first`, in 23-bit fields. -/
def pack23 (c : Nat → Nat) (first words : Nat) : Bytes :=
  (List.range words).flatMap fun m =>
    emitBE 23 (packN 23 ((List.range 8).map fun t => c (8 * (first + m) + t)))

theorem pack23_length (c : Nat → Nat) (first words : Nat) :
    (pack23 c first words).length = 23 * words :=
  flatMap_length _ 23 words (fun _ _ => emitBE_length _ _)

/-- Reading back the 23-bit fields of coefficients below 2^23. -/
theorem fields23_pack23 (c : Nat → Nat) (first words : Nat) (hc : ∀ n, c n < 2 ^ 23) :
    fields23 words (pack23 c first words) =
      (List.range (8 * words)).map fun n => c (8 * first + n) := by
  unfold fields23 fields
  rw [← range_flat (fun n => c (8 * first + n)) 8 words]
  apply flatMap_congr
  intro m hm
  have hm' : m < words := List.mem_range.mp hm
  rw [pack23, flatMap_chunk _ 23 words m (fun _ _ => emitBE_length _ _) hm',
    group_pack 23 8 23 _ (by decide) (fun t => hc _)]
  apply List.map_congr_left
  intro t _
  rw [Nat.mul_add, Nat.add_assoc]

/-! ### The 10-bit t1 -/

/-- Field k of chunk j, for chunks of F fields of w bits on B bytes. -/
theorem field_slice (bs : Bytes) (w F B j k : Nat) (hB : 8 * B = F * w) (hk : k < F) :
    fieldN w (little ((bs.drop (j * B)).take B)) k = fieldN w (little bs) (F * j + k) := by
  have e1 : (256 : Nat) ^ B = 2 ^ (F * w) := by
    rw [show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul, hB]
  have e2 : (256 : Nat) ^ (j * B) = 2 ^ (w * (F * j)) := by
    rw [show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul]
    congr 1
    calc 8 * (j * B) = j * (8 * B) := by ac_rfl
      _ = j * (F * w) := by rw [hB]
      _ = w * (F * j) := by ac_rfl
  have hfit : w * k + w ≤ F * w := by
    have := Nat.mul_le_mul_right w (by omega : k + 1 ≤ F)
    rw [Nat.succ_mul] at this
    rw [Nat.mul_comm w k]
    exact this
  rw [fieldN, fieldN, little_take, little_drop, e1, e2, mod_div_mod _ _ _ _ hfit,
    Nat.div_div_eq_div_mul, ← Nat.pow_add, ← Nat.mul_add]

/-- The 10-bit t1 of a FIPS 204 key in the groups of the wire key: the five
bytes of each group, in reverse order. -/
def t1Wire (chunk : Bytes) : Bytes :=
  (List.range 64).flatMap fun n => ((chunk.drop (5 * n)).take 5).reverse

private theorem t1Wire_piece (chunk : Bytes) (h : chunk.length = 320) (i : Nat) (hi : i < 64) :
    (((chunk.drop (5 * i)).take 5).reverse).length = 5 := by
  simp only [List.length_reverse, List.length_take, List.length_drop]
  omega

theorem t1Wire_length (chunk : Bytes) (h : chunk.length = 320) : (t1Wire chunk).length = 320 :=
  flatMap_length _ 5 64 (t1Wire_piece chunk h)

/-- The front end reads in the wire groups the fields of SimpleBitUnpack. -/
theorem fields10_t1Wire (chunk : Bytes) (h : chunk.length = 320) :
    fields10 (t1Wire chunk) = (List.range 256).map fun n => fieldN 10 (little chunk) n := by
  unfold fields10 fields
  rw [← range_flat (fun n => fieldN 10 (little chunk) n) 4 64]
  apply flatMap_congr
  intro m hm
  have hm' : m < 64 := List.mem_range.mp hm
  rw [t1Wire, flatMap_chunk _ 5 64 m (t1Wire_piece chunk h) hm']
  unfold group
  apply List.map_congr_left
  intro t ht
  rw [big, List.reverse_reverse, Nat.mul_comm 5 m,
    field_slice chunk 10 4 5 m t (by decide) (List.mem_range.mp ht)]

/-! ### Readers on encoded values -/

theorem take_append (c rest : Bytes) (n : Nat) (h : c.length = n) :
    take n (c ++ rest) = .ok (c, rest) := by
  unfold take
  rw [if_pos (by rw [List.length_append]; omega), List.take_left' h, List.drop_left' h]

theorem poly23_pack (c : Nat → Nat) (rest : Bytes) (hc : ∀ n, c n < 2 ^ 23) :
    poly23 (pack23 c 0 32 ++ rest) = .ok ((List.range 256).map c, rest) := by
  unfold poly23
  rw [take_append _ _ 736 (pack23_length c 0 32)]
  show Except.ok (fields23 32 (pack23 c 0 32), rest) = _
  rw [fields23_pack23 c 0 32 hc]
  simp

/-- The forward transform reads its 256 inputs only. -/
theorem transformE_congr (v v' : Nat → Nat) (h : ∀ k, k < 256 → v k = v' k) :
    transformE false v = transformE false v' := by
  rw [transform_eq, transform_eq]
  unfold transformN
  dsimp only
  rw [noble_forward, noble_forward,
    poly_congr (fun i => (v i : Int)) (fun i => (v' i : Int))
      (fun k hk => by show ((v k : Nat) : Int) = v' k; rw [h k hk])]

theorem polyT1_wire (pk : Bytes) (i : Nat) (rest : Bytes)
    (hlen : ((pk.drop (32 + 320 * i)).take 320).length = 320) :
    polyT1 (t1Wire ((pk.drop (32 + 320 * i)).take 320) ++ rest) =
      .ok ((transformE false (shifted pk i)).toList, rest) := by
  unfold polyT1
  rw [take_append _ _ 320 (t1Wire_length _ hlen)]
  show Except.ok ((transformE false fun k =>
    (fields10 (t1Wire ((pk.drop (32 + 320 * i)).take 320))).getD k 0 * 8192).toList, rest) = _
  rw [fields10_t1Wire _ hlen,
    transformE_congr _ (shifted pk i) (fun k hk => by rw [getD_map_range _ _ _ _ hk]; rfl)]

/-! ### Mode and mask -/

/-- The level code in bits 6 and 7 of the mode. -/
def code : Level → Nat
  | .l44 => 1
  | .l65 => 2
  | .l87 => 3

/-- The mask of a transport: bit f is set when polynomial f is explicit. -/
def maskOf (n : Nat) (blocks : Nat → Option Nat) : Nat :=
  bitsNat ((List.range n).map fun f => (blocks f).isNone)

theorem maskOf_lt (n : Nat) (blocks : Nat → Option Nat) : maskOf n blocks < 2 ^ n := by
  have := bitsNat_lt ((List.range n).map fun f => (blocks f).isNone)
  rw [List.length_map, List.length_range] at this
  exact this

theorem maskOf_bit (n : Nat) (blocks : Nat → Option Nat) (f : Nat) (hf : f < n) :
    maskOf n blocks / 2 ^ f % 2 = 1 ↔ blocks f = none := by
  have h := bit_getD ((List.range n).map fun f => (blocks f).isNone) f
  rw [getD_map_range _ _ _ _ hf] at h
  unfold maskOf
  cases hb : blocks f with
  | none => rw [hb] at h; simpa using h.symm
  | some b => rw [hb] at h; simpa using h.symm

theorem full_bit (n f : Nat) (hf : f < n) : (2 ^ n - 1) / 2 ^ f % 2 = 1 := by
  have h := Nat.testBit_two_pow_sub_one n f
  rw [Nat.testBit_eq_decide_div_mod_eq] at h
  simpa [hf] using h

/-- Mode byte and mask of a wire key. -/
def headerBytes (p : Level) (fipsT1 : Bool) (mask : Nat) : Bytes :=
  [UInt8.ofNat (64 * code p + fipsT1.toNat)] ++ emitBE ((p.k * p.l + 7) / 8) mask

theorem header_bytes (p : Level) (fipsT1 : Bool) (mask : Nat) (rest : Bytes)
    (hm : mask < 2 ^ (p.k * p.l)) :
    header (headerBytes p fipsT1 mask ++ rest) = .ok (⟨p, fipsT1, mask⟩, rest) := by
  have hmode : (([UInt8.ofNat (64 * code p + fipsT1.toNat)] : Bytes).getD 0 0).toNat =
      64 * code p + fipsT1.toNat := by
    cases p <;> cases fipsT1 <;> rfl
  have hlev : levelOf ((64 * code p + fipsT1.toNat) / 64) = some p := by
    cases p <;> cases fipsT1 <;> rfl
  have hres : ¬(64 * code p + fipsT1.toNat) % 64 > 1 := by
    cases p <;> cases fipsT1 <;> decide
  have hbit : decide ((64 * code p + fipsT1.toNat) % 64 = 1) = fipsT1 := by
    cases p <;> cases fipsT1 <;> rfl
  have hM : 2 ^ (p.k * p.l) ≤ 256 ^ ((p.k * p.l + 7) / 8) := by
    cases p <;> decide
  unfold header headerBytes
  rw [List.append_assoc, take_append _ _ 1 rfl]
  simp only [andThen, hmode, hlev, hres, if_false]
  rw [take_append _ _ _ (emitBE_length _ _)]
  simp only [andThen, big_emitBE _ _ (Nat.lt_of_lt_of_le hm hM), hbit,
    if_neg (Nat.not_le.mpr hm)]

/-! ### Polynomials of Â -/

private theorem candidates_lt (m : Nat) : ∀ (bs : Bytes), bs.length ≤ m →
    ∀ x ∈ candidates bs, x < q := by
  induction m with
  | zero =>
    intro bs hl x hx
    have : bs = [] := List.eq_nil_of_length_eq_zero (by omega)
    subst this
    simp [candidates] at hx
  | succ m ih =>
    intro bs hl x hx
    match bs, hl, hx with
    | [], _, hx => simp [candidates] at hx
    | [_], _, hx => simp [candidates] at hx
    | [_, _], _, hx => simp [candidates] at hx
    | b0 :: b1 :: b2 :: rest, hl, hx =>
      have hr : rest.length ≤ m := by
        simp only [List.length_cons] at hl
        omega
      rw [candidates] at hx
      split at hx
      · rcases List.mem_cons.mp hx with h | h
        · rw [h]; assumption
        · exact ih rest hr x h
      · exact ih rest hr x hx

private theorem take_prefix {α : Type} (P S : List α) (n : Nat) :
    P.take n = ((P ++ S).take n).take (P.take n).length := by
  by_cases h : n ≤ P.length
  · rw [List.take_append_of_le_length h, List.take_length]
  · have hn : n = P.length + (n - P.length) := by omega
    rw [List.take_of_length_le (by omega), hn, List.take_length_add_append, List.take_left' rfl]

/-- The SHAKE128 stream of polynomial f = row·ℓ + col of Â. -/
def streamOf (H : Xof) (p : Level) (rho : Bytes) (f : Nat) : Bytes :=
  H.matrix (rho ++ [UInt8.ofNat (f % p.l), UInt8.ofNat (f / p.l)])

/-- The words that the first b blocks of a stream fill. -/
def wordsOf (stream : Bytes) (b : Nat) : Nat :=
  ((candidates (stream.take (168 * b))).take 256).length / 8

/-- A polynomial derived from b blocks and completed by its other words is
the polynomial of RejNTTPoly. -/
theorem derived_encode (H : Xof) (rho : Bytes) (row col b : Nat) (P : List Nat) (rest : Bytes)
    (hb : 1 ≤ b ∧ b ≤ 255)
    (hP : P = (candidates (H.matrix (rho ++ [UInt8.ofNat col, UInt8.ofNat row]))).take 256)
    (hlen : P.length = 256)
    (hstream : ¬(((candidates ((H.matrix (rho ++ [UInt8.ofNat col, UInt8.ofNat row])).take
        (168 * b))).take 256).length < 256 ∧
      (H.matrix (rho ++ [UInt8.ofNat col, UInt8.ofNat row])).length < 168 * b)) :
    derived H rho row col ([UInt8.ofNat b] ++
      (pack23 (fun n => P.getD n 0)
        (wordsOf (H.matrix (rho ++ [UInt8.ofNat col, UInt8.ofNat row])) b)
        (32 - wordsOf (H.matrix (rho ++ [UInt8.ofNat col, UInt8.ofNat row])) b) ++ rest)) =
      .ok (P, rest) := by
  unfold derived
  generalize H.matrix (rho ++ [UInt8.ofNat col, UInt8.ofNat row]) = stream at *
  have hcount : (([UInt8.ofNat b] : Bytes).getD 0 0).toNat = b := by
    show (UInt8.ofNat b).toNat = b
    rw [UInt8.toNat_ofNat']
    omega
  -- what the first b blocks accept is a prefix of the polynomial
  have hacc : (candidates (stream.take (168 * b))).take 256 =
      P.take ((candidates (stream.take (168 * b))).take 256).length := by
    have hsplit := split_triples (56 * b) stream
    rw [show 3 * (56 * b) = 168 * b by omega] at hsplit
    rw [hP, ← hsplit]
    exact take_prefix _ _ 256
  have hL : ((candidates (stream.take (168 * b))).take 256).length ≤ 256 := by
    rw [List.length_take]
    omega
  have hc : ∀ n, (fun n => P.getD n 0) n < 2 ^ 23 := by
    intro n
    show P.getD n 0 < 2 ^ 23
    rw [List.getD_eq_getElem?_getD]
    cases hn : P[n]? with
    | none => decide
    | some x =>
      have hx : x ∈ candidates stream := by
        have := List.mem_of_getElem? hn
        rw [hP] at this
        exact List.mem_of_mem_take this
      have := candidates_lt _ stream (Nat.le_refl _) x hx
      unfold q at this
      show x < 2 ^ 23
      omega
  rw [take_append _ _ 1 rfl]
  simp only [andThen, hcount]
  rw [if_neg (by omega), if_neg hstream]
  unfold wordsOf
  rw [take_append _ _ _ (pack23_length _ _ _)]
  simp only [andThen]
  rw [fields23_pack23 _ _ _ hc]
  generalize hLL : ((candidates (stream.take (168 * b))).take 256).length = L at *
  have hw : 8 * (L / 8) ≤ L := Nat.mul_div_le L 8
  have h1 : ((candidates (stream.take (168 * b))).take 256).take (8 * (L / 8)) = P.take (8 * (L / 8)) := by
    rw [hacc, List.take_take, Nat.min_eq_left hw]
  have h2 : (List.range (8 * (32 - L / 8))).map (fun n => P.getD (8 * (L / 8) + n) 0) =
      P.drop (8 * (L / 8)) := map_range_drop P _ _ 0 (by omega)
  rw [h1, h2, List.take_append_drop]

/-! ### Sequences -/

theorem many_encode {α : Type} (parse : Nat → Parser α) (enc : Nat → Bytes) (val : Nat → α) :
    ∀ (n start : Nat) (rest : Bytes),
      (∀ f r, start ≤ f → f < start + n → parse f (enc f ++ r) = .ok (val f, r)) →
      many parse start n (((List.range n).flatMap fun i => enc (start + i)) ++ rest) =
        .ok ((List.range n).map fun i => val (start + i), rest) := by
  intro n
  induction n with
  | zero => intro start rest _; rfl
  | succ n ih =>
    intro start rest h
    have hshift (g : Nat → Bytes) : ((List.range (n + 1)).flatMap fun i => g (start + i)) =
        g start ++ ((List.range n).flatMap fun i => g (start + 1 + i)) := by
      rw [List.range_succ_eq_map, List.flatMap_cons, List.flatMap_map]
      congr 1
      apply flatMap_congr
      intro i _
      rw [Nat.add_right_comm, Nat.add_assoc]
    have hvals : ((List.range (n + 1)).map fun i => val (start + i)) =
        val start :: ((List.range n).map fun i => val (start + 1 + i)) := by
      rw [List.range_succ_eq_map, List.map_cons, List.map_map]
      congr 1
      apply List.map_congr_left
      intro i _
      show val (start + (i + 1)) = val (start + 1 + i)
      rw [Nat.add_right_comm, Nat.add_assoc]
    rw [hshift, hvals, List.append_assoc, many]
    dsimp only
    rw [h start _ (Nat.le_refl _) (by omega)]
    simp only [andThen]
    rw [ih (start + 1) rest (fun f r h1 h2 => h f r (by omega) (by omega))]

/-! ### The wire key of a public key -/

/-- A transport: the form of t1 and, for each polynomial of Â, the number of
SHAKE128 blocks from which the front end derives it (`none`: explicit). -/
structure Plan where
  fipsT1 : Bool
  blocks : Nat → Option Nat

/-- Polynomial i of t1: the 10-bit t1 of the FIPS 204 key, or the 23-bit
fields of NTT(t1·2^13). -/
def encodeT (pk : Bytes) (key : Key) (fipsT1 : Bool) (i : Nat) : Bytes :=
  if fipsT1 then t1Wire ((pk.drop (32 + 320 * i)).take 320)
  else pack23 (fun n => (key.t.getD i #[]).getD n 0) 0 32

/-- Polynomial f of Â: its 32 words, or a count of blocks and the words that
these blocks do not fill. -/
def encodeA (H : Xof) (p : Level) (rho : Bytes) (key : Key) (blocks : Nat → Option Nat)
    (f : Nat) : Bytes :=
  match blocks f with
  | none => pack23 (fun n => ((key.a.getD (f / p.l) #[]).getD (f % p.l) #[]).getD n 0) 0 32
  | some b =>
    [UInt8.ofNat b] ++
      pack23 (fun n => ((key.a.getD (f / p.l) #[]).getD (f % p.l) #[]).getD n 0)
        (wordsOf (streamOf H p rho f) b) (32 - wordsOf (streamOf H p rho f) b)

/-- The wire key of the FIPS 204 public key `pk`, whose expanded key is
`key`, for a transport (`encode` of bench/mldsa/tx/wire.py). -/
def encode (p : Level) (H : Xof) (pk : Bytes) (key : Key) (plan : Plan) : Bytes :=
  headerBytes p plan.fipsT1 (maskOf (p.k * p.l) plan.blocks) ++
    ((if maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1 then [] else pk.take 32) ++
      (key.tr ++
        (((List.range p.k).flatMap fun i => encodeT pk key plan.fipsT1 i) ++
          ((List.range (p.k * p.l)).flatMap fun f =>
            encodeA H p (pk.take 32) key plan.blocks f))))

/-- A transport that the front end can follow: counts of one byte, at least
one block, and SHAKE128 streams of the model that reach the blocks asked. -/
structure Plan.Valid (p : Level) (H : Xof) (rho : Bytes) (plan : Plan) : Prop where
  count : ∀ f b, plan.blocks f = some b → 1 ≤ b ∧ b ≤ 255
  stream : ∀ f b, plan.blocks f = some b →
    ¬(((candidates ((streamOf H p rho f).take (168 * b))).take 256).length < 256 ∧
      (streamOf H p rho f).length < 168 * b)

private theorem mapM_some {α β : Type} (f : α → Option β) :
    ∀ (xs : List α) (ys : List β), xs.mapM f = some ys →
      ys.length = xs.length ∧ ∀ i (h : i < xs.length), some (f xs[i]) = some ys[i]? := by
  intro xs
  induction xs with
  | nil =>
    intro ys h
    rw [List.mapM_nil] at h
    cases h
    exact ⟨rfl, fun i hi => absurd hi (Nat.not_lt_zero i)⟩
  | cons x xs ih =>
    intro ys h
    rw [List.mapM_cons] at h
    cases hx : f x with
    | none => rw [hx] at h; cases h
    | some y =>
      cases hr : xs.mapM f with
      | none => rw [hx, hr] at h; cases h
      | some zs =>
        rw [hx, hr] at h
        cases h
        obtain ⟨hl, hi⟩ := ih zs hr
        refine ⟨by simp [hl], ?_⟩
        intro i h
        cases i with
        | zero => simp [hx]
        | succ i => simpa using hi i (by simpa using h)

private theorem mapM_range {β : Type} (f : Nat → Option β) (n : Nat) (ys : List β) (d : β)
    (h : (List.range n).mapM f = some ys) :
    ys.length = n ∧ ∀ i, i < n → f i = some (ys.getD i d) := by
  obtain ⟨hl, hi⟩ := mapM_some f _ ys h
  rw [List.length_range] at hl
  refine ⟨hl, ?_⟩
  intro i hin
  have := hi i (by rw [List.length_range]; exact hin)
  rw [List.getElem_range, Option.some.injEq] at this
  rw [this, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
  rfl

/-- What a successful ExpandA returns: k rows of ℓ polynomials, each the
first 256 candidates of its stream. -/
private theorem expandA_facts (p : Level) (H : Xof) (rho : Bytes) (A : List (List (List Nat)))
    (hA : ExpandA p H rho = some A) :
    A.length = p.k ∧ (∀ i, i < p.k → (A.getD i []).length = p.l) ∧
    ∀ f, f < p.k * p.l →
      (A.getD (f / p.l) []).getD (f % p.l) [] = (candidates (streamOf H p rho f)).take 256 ∧
      ((A.getD (f / p.l) []).getD (f % p.l) []).length = 256 := by
  have hl : 0 < p.l := by cases p <;> decide
  unfold ExpandA at hA
  obtain ⟨hlen, hrows⟩ := mapM_range _ _ A [] hA
  refine ⟨hlen, fun i hi => (mapM_range _ _ _ [] (hrows i hi)).1, ?_⟩
  intro f hf
  have hi : f / p.l < p.k := Nat.div_lt_of_lt_mul (by rw [Nat.mul_comm]; exact hf)
  have hj : f % p.l < p.l := Nat.mod_lt _ hl
  have hpoly := (mapM_range _ _ _ [] (hrows _ hi)).2 _ hj
  unfold RejNTTPoly at hpoly
  rw [rejWhile_eq _ _ _ (Nat.le_refl _), IntegerToBytes_one, IntegerToBytes_one,
    List.append_assoc] at hpoly
  unfold streamOf
  by_cases hc : ((candidates (H.matrix (rho ++ ([UInt8.ofNat (f % p.l)] ++
      [UInt8.ofNat (f / p.l)])))).take 256).length = 256
  · rw [if_pos hc, Option.some.injEq] at hpoly
    exact ⟨hpoly.symm, by rw [← hpoly]; exact hc⟩
  · rw [if_neg hc] at hpoly
    cases hpoly

private theorem rows_eq (p : Level) (A : List (List (List Nat))) (hk : A.length = p.k)
    (hl : ∀ i, i < p.k → (A.getD i []).length = p.l) :
    rows p ((List.range (p.k * p.l)).map fun f => (A.getD (f / p.l) []).getD (f % p.l) []) =
      A := by
  have hpos : 0 < p.l := by cases p <;> decide
  unfold rows
  rw [← map_range_getD A p.k [] hk]
  apply List.map_congr_left
  intro i hi
  have hi' : i < p.k := List.mem_range.mp hi
  rw [map_range_getD A p.k [] hk, ← map_range_getD (A.getD i []) p.l [] (hl i hi')]
  apply List.map_congr_left
  intro j hj
  have hj' : j < p.l := List.mem_range.mp hj
  have hlt : i * p.l + j < p.k * p.l := by
    have := Nat.mul_le_mul_right p.l (Nat.succ_le_of_lt hi')
    rw [Nat.succ_mul] at this
    omega
  rw [getD_map_range _ _ _ _ hlt, Nat.mul_comm i, Nat.mul_add_div hpos, Nat.mul_add_mod,
    Nat.div_eq_of_lt hj', Nat.mod_eq_of_lt hj', Nat.add_zero]

private theorem transformN_size (v : Nat → Nat) : (transformN false v).size = 256 := by
  simp [transformN, toCoeffs]

private theorem transformN_lt (v : Nat → Nat) (n : Nat) : (transformN false v).getD n 0 < q := by
  by_cases hn : n < 256
  · have h := transformN_get false v n hn
    have hlt : coeff (nttNobleArray (schedule false) v) n % (q : Int) < (q : Int) :=
      Int.emod_lt_of_pos _ (by decide)
    omega
  · rw [Array.getD_eq_getD_getElem?, Array.getElem?_eq_none (by rw [transformN_size]; omega)]
    decide

private theorem toList_range (T : Array Nat) (h : T.size = 256) :
    (List.range 256).map (fun n => T.getD n 0) = T.toList := by
  have := map_range_getD T.toList 256 0 (by simpa using h)
  rw [← this]
  apply List.map_congr_left
  intro n _
  rw [Array.getD_eq_getD_getElem?, List.getD_eq_getElem?_getD, Array.getElem?_toList]

private theorem prefix_getD_lt (stream : Bytes) (P : List Nat)
    (hP : P = (candidates stream).take 256) (n : Nat) : P.getD n 0 < 2 ^ 23 := by
  rw [List.getD_eq_getElem?_getD]
  cases hn : P[n]? with
  | none => decide
  | some x =>
    have hx : x ∈ candidates stream := by
      have := List.mem_of_getElem? hn
      rw [hP] at this
      exact List.mem_of_mem_take this
    have := candidates_lt _ stream (Nat.le_refl _) x hx
    unfold q at this
    show x < 2 ^ 23
    omega

/-- **The front end rebuilds the expanded key.** For every FIPS 204 public
key, every transport that the front end can follow and both forms of t1,
decoding the wire key gives the level and the expanded key of the public
key: the one that `expandFront` computes and that `serialized_fips` and
`nist_accept` are about. -/
theorem decode_encode (p : Level) (H : Xof) (pk : Bytes) (key : Key) (plan : Plan)
    (hpk : pk.length = p.pkBytes) (hk : expandFront p H pk = some key)
    (hh : (H.hash pk 64).length = 64) (hv : plan.Valid p H (pk.take 32)) :
    decode H (encode p H pk key plan) = .ok (p, key) := by
  rw [expand_eq, expandNoble_eq] at hk
  cases hA : ExpandA p H (pk.take 32) with
  | none => rw [hA] at hk; cases hk
  | some A =>
    rw [hA] at hk
    have hkey : (⟨matrixOf A,
        ((List.range p.k).map fun i => transformN false (shifted pk i)).toArray,
        H.hash pk 64⟩ : Key) = key := Option.some.inj hk
    have ka : key.a = matrixOf A := by rw [← hkey]
    have kt : key.t = ((List.range p.k).map fun i => transformN false (shifted pk i)).toArray := by
      rw [← hkey]
    have ktr : key.tr = H.hash pk 64 := by rw [← hkey]
    obtain ⟨hAk, hAl, hpoly⟩ := expandA_facts p H _ A hA
    have hpk32 : (pk.take 32).length = 32 := by
      rw [List.length_take, hpk, Level.pkBytes]
      omega
    -- the polynomials of t1, in both forms
    have ht : ∀ i r, 0 ≤ i → i < 0 + p.k →
        (fun _ : Nat => if plan.fipsT1 then polyT1 else poly23) i
            (encodeT pk key plan.fipsT1 i ++ r) =
          .ok ((transformN false (shifted pk i)).toList, r) := by
      intro i r _ hi
      have hi' : i < p.k := by omega
      unfold encodeT
      cases plan.fipsT1 with
      | true =>
        have hlen : ((pk.drop (32 + 320 * i)).take 320).length = 320 := by
          rw [List.length_take, List.length_drop, hpk, Level.pkBytes]
          omega
        simp only [if_true]
        rw [polyT1_wire pk i r hlen, transform_eq]
      | false =>
        simp only [Bool.false_eq_true, if_false]
        have hT : key.t.getD i #[] = transformN false (shifted pk i) := by
          rw [kt, getD_toArray, getD_map_range _ _ _ _ hi']
        rw [hT, poly23_pack _ r (fun n => by
          have := transformN_lt (shifted pk i) n
          unfold q at this
          show (transformN false (shifted pk i)).getD n 0 < 2 ^ 23
          omega), toList_range _ (transformN_size _)]
    -- the polynomials of Â, explicit or derived
    have ha : ∀ (rho' : Bytes),
        (maskOf (p.k * p.l) plan.blocks ≠ 2 ^ (p.k * p.l) - 1 → rho' = pk.take 32) →
        ∀ f r, 0 ≤ f → f < 0 + p.k * p.l →
        polyA H rho' p (maskOf (p.k * p.l) plan.blocks) f
            (encodeA H p (pk.take 32) key plan.blocks f ++ r) =
          .ok ((A.getD (f / p.l) []).getD (f % p.l) [], r) := by
      intro rho' hrho f r _ hf
      have hf' : f < p.k * p.l := by omega
      obtain ⟨hP, hlen⟩ := hpoly f hf'
      have hc : (fun n => ((key.a.getD (f / p.l) #[]).getD (f % p.l) #[]).getD n 0) =
          fun n => ((A.getD (f / p.l) []).getD (f % p.l) []).getD n 0 := by
        funext n
        rw [ka, matrixOf_get]
      unfold encodeA polyA
      rw [hc]
      cases hb : plan.blocks f with
      | none =>
        rw [if_pos ((maskOf_bit _ _ f hf').mpr hb)]
        dsimp only
        rw [poly23_pack _ r (prefix_getD_lt _ _ hP), map_range_getD _ 256 0 hlen]
      | some b =>
        have hbit : ¬maskOf (p.k * p.l) plan.blocks / 2 ^ f % 2 = 1 := by
          intro h
          have := (maskOf_bit _ _ f hf').mp h
          rw [hb] at this
          cases this
        have hne : maskOf (p.k * p.l) plan.blocks ≠ 2 ^ (p.k * p.l) - 1 := by
          intro h
          exact hbit (h ▸ full_bit _ f hf')
        rw [if_neg hbit, hrho hne]
        dsimp only
        rw [List.append_assoc]
        exact derived_encode H (pk.take 32) (f / p.l) (f % p.l) b _ r (hv.count f b hb) hP hlen
          (hv.stream f b hb)
    unfold decode encode
    rw [header_bytes _ _ _ _ (maskOf_lt _ _)]
    simp only [andThen]
    have hseed : ∀ rest, seed p (maskOf (p.k * p.l) plan.blocks)
        ((if maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1 then [] else pk.take 32) ++
          rest) =
        .ok (if maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1 then [] else pk.take 32,
          rest) := by
      intro rest
      unfold seed
      by_cases hfull : maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1
      · simp only [if_pos hfull]
        rfl
      · simp only [if_neg hfull]
        exact take_append _ _ 32 hpk32
    rw [hseed]
    simp only [andThen]
    rw [take_append _ _ 64 (by rw [ktr]; exact hh)]
    simp only [andThen]
    have hmt := many_encode (fun _ : Nat => if plan.fipsT1 then polyT1 else poly23)
      (encodeT pk key plan.fipsT1) (fun i => (transformN false (shifted pk i)).toList) p.k 0
    simp only [Nat.zero_add] at hmt
    rw [hmt _ (by simpa using ht)]
    simp only [andThen]
    have hma := many_encode
      (polyA H (if maskOf (p.k * p.l) plan.blocks = 2 ^ (p.k * p.l) - 1 then [] else pk.take 32)
        p (maskOf (p.k * p.l) plan.blocks))
      (encodeA H p (pk.take 32) key plan.blocks)
      (fun f => (A.getD (f / p.l) []).getD (f % p.l) []) (p.k * p.l) 0 []
    simp only [Nat.zero_add, List.append_nil] at hma
    rw [hma (by simpa using ha _ (fun hne => by rw [if_neg hne]))]
    simp only [andThen, List.length_nil, if_true]
    rw [rows_eq p A hAk hAl, List.map_map]
    have hts : (List.range p.k).map (List.toArray ∘ fun i => (transformN false (shifted pk i)).toList) =
        (List.range p.k).map fun i => transformN false (shifted pk i) := by
      apply List.map_congr_left
      intro i _
      exact Array.toArray_toList
    rw [hts, ← hkey]
    rfl

end MLDSA.Wire

/-! ### The front end against FIPS 204 -/
namespace MLDSA

/-- `verify` of the front end on the wire key of a public key: the answer of
the verifier on the expanded key of that public key, and that expanded key. -/
theorem wire_verify_eq (p : Level) (H : Xof) (pk : Bytes) (key : Key) (plan : Wire.Plan)
    (digest : Digest) (sig : Bytes) (err : PhaseError) (a b : Nat)
    (hpk : pk.length = p.pkBytes) (hk : expandFront p H pk = some key)
    (hh : (H.hash pk 64).length = 64) (hv : plan.Valid p H (pk.take 32)) :
    Wire.verify H (Wire.encode p H pk key plan) digest sig err a b =
      .ok (walletCall p H (serialize key) digest sig err a b, serialize key) := by
  unfold Wire.verify
  rw [Wire.decode_encode p H pk key plan hpk hk hh hv]

/-- **Through the front end, a wire key of a FIPS 204 public key verifies as
FIPS 204 does.** For every transport that the front end can follow, `verify`
returns the magic value, with the expanded key of `pk`, exactly when
ML-DSA.Verify accepts the 32-byte message under `pk` with an empty context. -/
theorem nist_wire_accept (p : Level) (x y : Nat) (pk : Bytes) (key : Key) (plan : Wire.Plan)
    (digest : Digest) (sig : Bytes) (err : PhaseError) (a b : Nat)
    (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hv : plan.Valid p (fips x y) (pk.take 32)) :
    Wire.verify (fips x y) (Wire.encode p (fips x y) pk key plan) digest sig err a b =
        .ok (some (walletCode true), serialize key) ↔
      FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true := by
  rw [wire_verify_eq p _ pk key plan digest sig err a b hpk hk (fips_length x y 64 pk) hv,
    ← nist_wallet_call p x y pk digest sig key err a b hpk hk]
  constructor
  · intro h
    injection h with h
    exact (Prod.mk.inj h).1
  · intro h
    rw [h]

/-- The magic value is an answer of a verifier on a key of its own size. -/
private theorem accepted_size (p : Level) (H : Xof) (blob : Bytes) (digest : Digest)
    (sig : Bytes) (err : PhaseError) (a b : Nat)
    (h : walletCall p H blob digest sig err a b = some (walletCode true)) :
    blob.length = p.blobBytes := by
  unfold walletCall at h
  by_cases hs : sig.length ≠ p.sigBytes
  · rw [if_pos hs] at h
    simp [walletCode] at h
  · rw [if_neg hs] at h
    by_cases hshape : shape p blob = false
    · rw [if_pos hshape] at h
      simp [walletCode] at h
    · have ht : shape p blob = true := by
        cases hsb : shape p blob
        · exact absurd hsb hshape
        · rfl
      unfold shape at ht
      simp only [Bool.and_eq_true, decide_eq_true_eq] at ht
      exact ht.1.1

/-- **No wire key makes the front end accept what FIPS 204 rejects.** If
`verify` returns the magic value on some wire key, whatever its bytes, and the
expanded key that it reports is the expanded key of the public key `pk` of
level `p`, then ML-DSA.Verify accepts under `pk`. The account compares the
keccak256 of the reported key with its commitment: this is the second
hypothesis, up to a collision of keccak256. -/
theorem nist_wire_sound (p : Level) (x y : Nat) (pk : Bytes) (key : Key) (wire : Bytes)
    (digest : Digest) (sig : Bytes) (err : PhaseError) (a b : Nat)
    (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : Wire.verify (fips x y) wire digest sig err a b =
      .ok (some (walletCode true), serialize key)) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val sig [] = some true := by
  unfold Wire.verify at hacc
  cases hd : Wire.decode (fips x y) wire with
  | error e => rw [hd] at hacc; cases hacc
  | ok v =>
    obtain ⟨p', key'⟩ := v
    rw [hd] at hacc
    injection hacc with hacc
    obtain ⟨hcall, hblob⟩ := Prod.mk.inj hacc
    rw [hblob] at hcall
    have hsize := accepted_size p' _ _ digest sig err a b hcall
    have hlayout := expanded_layout p (fips x y) pk key (fips_length x y 64 pk) hk
    rw [blob_size p key hlayout] at hsize
    have hp : p' = p := by
      cases p <;> cases p' <;> simp [Level.blobBytes, Level.k, Level.l] at hsize <;> rfl
    rw [hp] at hcall
    exact (nist_wallet_call p x y pk digest sig key err a b hpk hk).mp hcall

/-- The same without budgets: a wire key that makes the front end accept,
with the expanded key of `pk`, carries a signature that FIPS 204 accepts. -/
theorem nist_wire_verdict (p : Level) (x y : Nat) (pk : Bytes) (key : Key) (wire : Bytes)
    (digest : Digest) (sig : Bytes) (err : PhaseError) (a b : Nat)
    (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key)
    (hacc : Wire.verify (fips x y) wire digest sig err a b =
      .ok (some (walletCode true), serialize key)) :
    FIPS204.Verdict p pk digest.val sig [] true :=
  ⟨x, y, nist_wire_sound p x y pk key wire digest sig err a b hpk hk hacc⟩

end MLDSA
