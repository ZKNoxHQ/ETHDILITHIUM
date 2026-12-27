import Standards.Fips204.Lemmas.Bits

/-! Algorithms 20 and 21 of FIPS 204: the encoding of hints is one-to-one. Without Mathlib. -/
namespace Standards.Fips204

/-- The places of the ones in `f`, in rising order. -/
def places (f : R₂) : List Nat := ((List.finRange 256).filter (f[·])).map (·.val)

/-- The places of the ones in the first `i` polynomials, one list after the other. -/
def marks {k : Nat} (h : Vector R₂ k) (i : Nat) : List Nat := (h.toList.take i).flatMap places

private theorem mem_places (f : R₂) (j : Nat) : j ∈ places f ↔ ∃ h : j < 256, f[j] := by
  simp only [places, List.mem_map, List.mem_filter, List.mem_finRange, true_and]
  exact ⟨fun ⟨a, h, e⟩ => e ▸ ⟨a.isLt, h⟩, fun ⟨h, e⟩ => ⟨⟨j, h⟩, e, rfl⟩⟩

private theorem places_rising (f : R₂) : (places f).Pairwise (· < ·) :=
  List.pairwise_map.2 (.filter _ (List.pairwise_iff_getElem.2 (by simp)))

private theorem eq_of_rising {l l' : List Nat} (h : l.Pairwise (· < ·)) (h' : l'.Pairwise (· < ·))
    (e : ∀ x, x ∈ l ↔ x ∈ l') : l = l' := by
  induction l generalizing l' with
  | nil => exact (List.eq_nil_iff_forall_not_mem.2 (by simpa using e)).symm
  | cons a l ih =>
    cases l' with
    | nil => simpa using e a
    | cons b l' =>
      simp only [List.pairwise_cons, List.mem_cons] at h h' e
      obtain rfl : a = b := by have := e a; have := e b; grind
      rw [ih h.2 h'.2 fun x => by have := e x; grind]

private theorem marks_succ {k} (h : Vector R₂ k) (i : Fin k) : marks h (i + 1) = marks h i ++ places h[i] := by
  simp [marks, List.take_succ_eq_append_getElem (show i < h.toList.length by simp)]

private theorem marks_prefix {k} (h : Vector R₂ k) (i : Nat) : marks h i <+: marks h k := by
  refine ⟨(h.toList.drop i).flatMap places, ?_⟩
  rw [marks, ← List.flatMap_append, List.take_append_drop, marks, List.take_of_length_le (by simp)]

theorem length_marks {k} (h : Vector R₂ k) : (marks h k).length = ones h := by
  have (f : R₂) : (places f).length = f.count 1 := by
    rw [← Vector.count_toList, show f.toList = (List.finRange 256).map (f[·]) from List.ext_getElem (by simp) (by simp),
      List.count_eq_length_filter, List.filter_map]
    simp [places, Function.comp_def]
  simp [marks, List.take_of_length_le, ones, ← Vector.sum_toList, this, Vector.toList_map]

/-- Byte `t` as a number, and 0 beyond the end. -/
def byteAt {n : Nat} (y : 𝔹 n) (t : Nat) : Nat := (y[t]?.getD 0).toNat

private theorem byteAt_eq {n} (y : 𝔹 n) (t : Nat) (h : t < n) : y[t].toNat = byteAt y t := by simp [byteAt, h]

variable [P : ParameterSet]

/-- 7.1: the first `ω` bytes of `y` say where the ones of `h` are, and the last `k` how many there are so far. -/
structure Encodes (y : 𝔹 (ω + k)) (h : Vector R₂ k) : Prop where
  le : ones h ≤ ω
  places : ∀ t < ω, byteAt y t = (marks h k)[t]?.getD 0
  counts : ∀ i < k, byteAt y (ω + i) = (marks h (i + 1)).length

theorem Encodes.unique {y y' h} (e : Encodes y h) (e' : Encodes y' h) : y = y' := by
  ext1 t ht
  rw [← BitVec.toNat_inj, byteAt_eq, byteAt_eq]
  by_cases c : t < ω
  · rw [e.places t c, e'.places t c]
  · obtain ⟨i, rfl⟩ := Nat.exists_eq_add_of_le (Nat.le_of_not_lt c)
    rw [e.counts i (by omega), e'.counts i (by omega)]

omit P in
private theorem foldl_write {n} (l : List (Fin 256)) (y : 𝔹 n) (a : Nat) :
    let s := l.foldl (fun (s : 𝔹 n × Nat) j => (s.1.setIfInBounds s.2 (.ofFin j), s.2 + 1)) (y, a)
    s.2 = a + l.length ∧ ∀ t < n, byteAt s.1 t =
      if a ≤ t ∧ t < a + l.length then (l.map (·.val))[t - a]?.getD 0 else byteAt y t := by
  induction l generalizing y a with
  | nil => simp; omega
  | cons j l ih =>
    refine ⟨by rw [List.foldl_cons, (ih ..).1]; simp; omega, fun t ht => ?_⟩
    rw [List.foldl_cons, (ih ..).2 t ht]
    by_cases e : t = a
    · rw [if_no (by omega)]; simp [e, byteAt, e ▸ ht]
    · by_cases c : a + 1 ≤ t
      · rw [show t - a = t - (a + 1) + 1 by omega]; simp [byteAt, Ne.symm e]; grind
      · simp [byteAt, Ne.symm e]; grind

/-- Algorithm 20 records every place, so that no write is out of bounds. -/
theorem HintBitPack_encodes (h hh) : Encodes (HintBitPack h hh) h := by
  have := P.range
  have le (i) : (marks h i).length ≤ ω := Nat.le_trans (marks_prefix h i).length_le (length_marks h ▸ hh)
  simp only [HintBitPack, ite_pure_yield, List.forIn_pure_yield_eq_foldl, bind_pure_comp, map_pure, Id.run_pure]
  refine (fun x => ⟨hh, x.2.1, fun i hi => x.2.2 i hi⟩) (foldl_finRange (fun i (s : 𝔹 (ω + k) × Nat) =>
    s.2 = (marks h i).length ∧ (∀ t < ω, byteAt s.1 t = (marks h i)[t]?.getD 0) ∧
      ∀ i' < i, byteAt s.1 (ω + i') = (marks h (i' + 1)).length)
    ⟨rfl, fun t _ => by simp [byteAt, marks, show t < ω + k by omega], by simp⟩ fun i s ⟨h₁, h₂, h₃⟩ => ?_)
  have w := foldl_write ((List.finRange 256).filter (h[i][·])) s.1 s.2
  simp only [List.foldl_filter] at w
  simp only [ne_eq, bit_zero, Bool.not_eq_false]
  generalize List.foldl _ (s.1, s.2) _ = s' at w ⊢
  have len := le (i + 1)
  have e : s'.2 = (marks h (i + 1)).length := by simp [w.1, marks_succ, h₁, places]
  refine ⟨e, fun t ht => ?_, fun i' hi => ?_⟩
  · rw [← byteAt_eq _ _ (by omega), Vector.getElem_set_ne _ _ (by omega), byteAt_eq, w.2 t (by omega), marks_succ,
      List.getElem?_append, h₁, h₂ t ht]
    unfold places; grind
  · rw [← byteAt_eq _ _ (by omega), Vector.getElem_set]
    split
    next c => rw [← Nat.add_left_cancel c, BitVec.toNat_ofNat, e]; omega
    next => rw [byteAt_eq, w.2 _ (by omega), if_no (by omega), h₃ i' (by omega)]

section
variable (y : 𝔹 (ω + k))

/-- The bytes from `a` up to `b`. -/
private def segment (a b : Nat) : List Nat := (List.range' a (b - a)).map (byteAt y)

omit P in
private def row (l : List Nat) : R₂ := .ofFn fun j => j.val ∈ l

private theorem segment_append {a b c} (h : a ≤ b ∧ b ≤ c) : segment y a c = segment y a b ++ segment y b c := by
  rw [segment, segment, segment, ← List.map_append, show c - a = b - a + (c - b) by omega, ← List.range'_append_1,
    show a + (b - a) = b by omega]

private theorem while_eq_some (i : Fin k) (hy) (First : Nat) (H : Vector R₂ k) (Index : Nat) (r)
    (hI : First ≤ Index ∧ Index ≤ byteAt y (ω + i)) (rising : (segment y First Index).Pairwise (· < ·)) :
    HintBitUnpack.while y i hy First (H.set i (row (segment y First Index))) Index = some r ↔
      (segment y First (byteAt y (ω + i))).Pairwise (· < ·) ∧
        r = (H.set i (row (segment y First (byteAt y (ω + i)))), byteAt y (ω + i)) := by
  obtain ⟨n, hn⟩ := Nat.exists_eq_add_of_le hI.2
  have e := byteAt_eq y (ω + i) (by omega)
  induction n generalizing Index with
  | zero => rw [HintBitUnpack.while, dif_no (by omega), hn]; simp [rising, eq_comm]
  | succ n ih =>
    have next : segment y First (Index + 1) = segment y First Index ++ [byteAt y Index] := by
      rw [segment_append y ⟨hI.1, Nat.le_succ _⟩]; simp [segment]
    have last (c : First < Index) : segment y First Index = segment y First (Index - 1) ++ [byteAt y (Index - 1)] := by
      rw [segment_append y (b := Index - 1) (by omega)]; simp [segment, show Index - (Index - 1) = 1 by omega]
    rw [HintBitUnpack.while, dif_yes (by omega)]
    simp only [byteAt_eq]
    split
    next c =>
      rw [segment_append y (b := Index + 1) (c := byteAt y (ω + i)) (by omega), next, last c.1]
      simp [List.pairwise_append]; omega
    next c =>
      refine .trans (Iff.of_eq ?_) (ih (Index + 1) (by omega) ?_ (by omega) e)
      · congr 2; ext1 j hj; simp only [Vector.set_set, Vector.getElem_set]; split
        · ext1; simp [row, next, Vector.getElem_set]; grind
        · rfl
      · rw [next]
        by_cases c' : First < Index
        · rw [last c'] at rising ⊢; simp [List.pairwise_append] at rising ⊢
          -- 4.36 port: `grind` no longer closes this goal; the same argument by hand.
          have hlt : byteAt y (Index - 1) < byteAt y Index := by omega
          exact ⟨rising.1, hlt, fun a ha => ⟨rising.2 a ha, Nat.lt_trans (rising.2 a ha) hlt⟩⟩
        · simp [segment, show Index - First = 0 by omega]

omit P in
/-- A loop that can stop with `⊥`, whose state before pass `i` is `S i` as long as the checks `V` have held. -/
private theorem forIn_eq_some {σ : Type} {n : Nat} (S : Nat → σ) (V : Nat → Prop)
    (f : Fin n → σ → Option (ForInStep σ)) (hf : ∀ i r, f i (S i) = some r ↔ V i ∧ r = .yield (S (i + 1))) (r) :
    forIn (List.finRange n) (S 0) f = some r ↔ (∀ i < n, V i) ∧ r = S n := by
  induction n generalizing S V with
  | zero => simp [eq_comm]
  | succ n ih =>
    have := ih (fun i => S (i + 1)) (fun i => V (i + 1)) (fun i => f i.succ) fun i => hf i.succ
    simp only [List.finRange_succ, List.forIn_cons, List.forIn_map, Option.bind_eq_bind, Option.bind_eq_some_iff,
      Nat.forall_lt_succ_left']
    refine ⟨fun ⟨a, h₁, h₂⟩ => ?_, fun h => ⟨_, (hf 0 _).2 ⟨h.1.1, rfl⟩, this.2 ⟨h.1.2, h.2⟩⟩⟩
    obtain ⟨v, rfl⟩ := (hf 0 a).1 h₁
    exact ⟨⟨v, (this.1 h₂).1⟩, (this.1 h₂).2⟩

omit P in
private theorem forIn_check {ι : Type} (l : List ι) (c : ι → Prop) [DecidablePred c] (r) :
    (forIn l () fun x _ => if c x then some (ForInStep.yield ()) else none) = some r ↔ ∀ x ∈ l, c x := by
  induction l with
  | nil => simp
  | cons a l ih => by_cases h : c a <;> simp [h, ih]

/-- Where the places for polynomial `i` begin. -/
private def cut : Nat → Nat
  | 0 => 0
  | i + 1 => byteAt y (ω + i)

private def rows (i : Nat) : Vector R₂ k :=
  .ofFn fun r => if r < i then row (segment y (cut y r) (cut y (r + 1))) else 0

private def Checks (i : Nat) : Prop :=
  (cut y i ≤ cut y (i + 1) ∧ cut y (i + 1) ≤ ω) ∧ (segment y (cut y i) (cut y (i + 1))).Pairwise (· < ·)

private theorem unpack_eq_some (h) : HintBitUnpack y = some h ↔
    (∀ i < k, Checks y i) ∧ (∀ t, cut y k ≤ t → t < ω → byteAt y t = 0) ∧ h = rows y k := by
  have := P.range
  have zero : ((0, 0) : Vector R₂ k × Nat) = (rows y 0, cut y 0) := Prod.ext (by ext1; simp [rows]) rfl
  simp only [HintBitUnpack, Option.bind_eq_bind, Option.bind_none, Option.pure_def, Option.bind_eq_some_iff, zero,
    ne_eq, ite_not, forIn_check]
  refine .trans (exists_congr fun r => and_congr_left' (forIn_eq_some (fun i => (rows y i, cut y i)) (Checks y) _
    (fun i r => ?_) r)) ?_
  rotate_left
  · simp only [between, List.mem_map, List.mem_finRange, ← BitVec.toNat_inj, byteAt_eq]
    refine ⟨?_, fun ⟨h₁, h₂, h₃⟩ => ⟨_, ⟨h₁, rfl⟩, (), ?_, by rw [h₃]⟩⟩
    · rintro ⟨_, ⟨h₁, rfl⟩, _, h₂, h₃⟩
      refine ⟨h₁, fun t _ _ => h₂ ⟨t, by omega⟩ ⟨⟨t - cut y k, by omega⟩, trivial, by simp; omega⟩, ?_⟩
      exact (Option.some.inj h₃).symm
    · rintro ⟨t, ht⟩ -; exact h₂ t ht.1 (by omega)
  · have old : rows y i = (rows y i).set i (row (segment y (cut y i) (cut y i))) := by
      ext1 j hj; simp only [Vector.getElem_set]; split
      next c => subst c; ext1; simp [rows, row, segment]
      · rfl
    have new : (rows y i).set i (row (segment y (cut y i) (byteAt y (ω + i)))) = rows y (i + 1) := by
      ext1; simp only [Vector.getElem_set, rows, Vector.getElem_ofFn]; grind [cut]
    have e := byteAt_eq y (ω + i) (by omega)
    rw [Checks, show cut y (i + 1) = byteAt y (ω + i) from rfl]
    dsimp only
    split
    · simp; omega
    · have w (r) := while_eq_some y i (by omega) (cut y i) (rows y i) (cut y i) r (by omega) (by simp [segment])
      simp only [← old, new] at w
      simp only [Option.bind_eq_some_iff, w]
      exact ⟨by rintro ⟨_, ⟨c, rfl⟩, ⟨⟩⟩; exact ⟨⟨by omega, c⟩, rfl⟩, fun c => ⟨_, ⟨c.1.2, rfl⟩, c.2 ▸ rfl⟩⟩

omit P in
private theorem row_places (f : R₂) : row (places f) = f := by ext1 j hj; simp [row, mem_places]

private theorem places_row {a b} (h : (segment y a b).Pairwise (· < ·)) : places (row (segment y a b)) = segment y a b :=
  eq_of_rising (places_rising _) h fun x => by
    have (hx : x ∈ segment y a b) : x < 256 := by obtain ⟨_, _, rfl⟩ := List.mem_map.1 hx; exact BitVec.isLt _
    simp [mem_places, row]; grind

/-- Algorithm 21 accepts exactly the encodings of hints with at most `ω` ones. -/
theorem HintBitUnpack_eq_some (h) : HintBitUnpack y = some h ↔ Encodes y h := by
  rw [unpack_eq_some]
  constructor
  · rintro ⟨checks, rest, rfl⟩
    have all (i) (hi : i ≤ k) : marks (rows y k) i = segment y 0 (cut y i) ∧ cut y i ≤ ω := by
      induction i with
      | zero => exact ⟨rfl, Nat.zero_le _⟩
      | succ i ih =>
        have ⟨c, rising⟩ := checks i hi
        refine ⟨?_, c.2⟩
        rw [marks_succ _ ⟨i, hi⟩, (ih (by omega)).1, segment_append y ⟨Nat.zero_le _, c.1⟩, ← places_row y rising]
        simp [rows]
    refine ⟨?_, fun t ht => ?_, fun i hi => ?_⟩
    · rw [← length_marks, (all k (Nat.le_refl _)).1]; simpa [segment] using (all k (Nat.le_refl _)).2
    · rw [(all k (Nat.le_refl _)).1]
      by_cases c : t < cut y k
      · simp [segment, c]
      · simp [segment, c, rest t (by omega) ht]
    · rw [(all _ hi).1]; simp [segment, cut]
  · intro e
    have cuts (i) (hi : i ≤ k) : cut y i = (marks h i).length := by
      cases i with
      | zero => rfl
      | succ i => exact e.counts i hi
    have le (i) : (marks h i).length ≤ ω := Nat.le_trans (marks_prefix h i).length_le (length_marks h ▸ e.le)
    have seg (i : Fin k) : segment y (cut y i) (cut y (i + 1)) = places h[i] := by
      have := le (i + 1)
      obtain ⟨rest, pre⟩ := marks_prefix h (i + 1)
      rw [cuts i (by omega), cuts _ i.isLt, marks_succ] at *
      refine List.ext_getElem (by simp [segment]) fun t _ ht => ?_
      simp only [List.length_append, Fin.getElem_fin] at this ht
      simp [segment, e.places _ (show (marks h i).length + t < ω by omega), ← pre, List.getElem?_append_right,
        List.getElem?_append_left, ht]
    refine ⟨fun i hi => ⟨?_, seg ⟨i, hi⟩ ▸ places_rising _⟩, fun t h₁ h₂ => ?_, ?_⟩
    · rw [cuts i (by omega), cuts _ hi]; exact ⟨by simp [marks_succ h ⟨i, hi⟩], le _⟩
    · rw [e.places t h₂, List.getElem?_eq_none (cuts k (Nat.le_refl _) ▸ h₁)]; rfl
    · ext1 i hi; simp [rows, seg ⟨i, hi⟩, row_places]
end

theorem HintBitUnpack_HintBitPack (h hh) : HintBitUnpack (HintBitPack h hh) = some h :=
  (HintBitUnpack_eq_some ..).2 (HintBitPack_encodes h hh)

/-- A hint that Algorithm 21 accepts has at most `ω` ones and no other encoding. -/
theorem HintBitPack_HintBitUnpack {y h} (e : HintBitUnpack y = some h) : ∃ hh : ones h ≤ ω, HintBitPack h hh = y :=
  have e := (HintBitUnpack_eq_some ..).1 e
  ⟨e.le, (HintBitPack_encodes ..).unique e⟩

end Standards.Fips204
