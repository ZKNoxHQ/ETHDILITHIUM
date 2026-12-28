import L7.HintA
import L7.Sample
/-! Algorithm 21 (HintBitUnpack): ZKNOX's transcription against Anthropic's.
Both are characterized by the same checks on the bytes. -/
namespace L7.HU
open Standards Standards.Fips204

/-! ## ZKNOX's side -/

/-- The bytes from `a` up to `b`, as numbers. -/
def zseg (y : MLDSA.Bytes) (a b : Nat) : List Nat := (List.range' a (b - a)).map (MLDSA.FIPS204.byteAt y)

/-- The row with ones at the places in `l`. -/
def zrow (l : List Nat) : Nat → Bool := fun j => decide (j ∈ l)

/-- Where the places of polynomial `i` begin. -/
def zcut (om : Nat) (y : MLDSA.Bytes) : Nat → Nat
  | 0 => 0
  | i + 1 => MLDSA.FIPS204.byteAt y (om + i)

def ZChecks (om : Nat) (y : MLDSA.Bytes) (i : Nat) : Prop :=
  (zcut om y i ≤ zcut om y (i + 1) ∧ zcut om y (i + 1) ≤ om) ∧
    (zseg y (zcut om y i) (zcut om y (i + 1))).Pairwise (· < ·)

theorem zseg_append (y : MLDSA.Bytes) {a b c : Nat} (h : a ≤ b ∧ b ≤ c) :
    zseg y a c = zseg y a b ++ zseg y b c := by
  rw [zseg, zseg, zseg, ← List.map_append, show c - a = b - a + (c - b) by omega, ← List.range'_append_1,
    show a + (b - a) = b by omega]

theorem zwhile (y : MLDSA.Bytes) (First Index stop : Nat) (hI : First ≤ Index ∧ Index ≤ stop)
    (rising : (zseg y First Index).Pairwise (· < ·)) (r : Nat → Bool) :
    MLDSA.FIPS204.hintWhile y First (zrow (zseg y First Index)) Index (stop - Index) = some r ↔
      (zseg y First stop).Pairwise (· < ·) ∧ r = zrow (zseg y First stop) := by
  obtain ⟨n, hn⟩ := Nat.exists_eq_add_of_le hI.2
  subst hn
  induction n generalizing Index with
  | zero =>
    simp only [Nat.add_zero, Nat.sub_self, MLDSA.FIPS204.hintWhile, Option.some.injEq]
    exact ⟨fun h => ⟨rising, h.symm⟩, fun h => h.2.symm⟩
  | succ n ih =>
    have next : zseg y First (Index + 1) = zseg y First Index ++ [MLDSA.FIPS204.byteAt y Index] := by
      rw [zseg_append y ⟨hI.1, Nat.le_succ _⟩]; simp [zseg]
    have last (c : First < Index) : zseg y First Index =
        zseg y First (Index - 1) ++ [MLDSA.FIPS204.byteAt y (Index - 1)] := by
      rw [zseg_append y (b := Index - 1) (by omega)]; simp [zseg, show Index - (Index - 1) = 1 by omega]
    rw [show Index + (n + 1) - Index = n + 1 by omega, MLDSA.FIPS204.hintWhile]
    split
    next c =>
      rw [zseg_append y (b := Index + 1) (c := Index + (n + 1)) (by omega), next, last c.1]
      simp [List.pairwise_append]; omega
    next c =>
      have row : (fun j => if j = MLDSA.FIPS204.byteAt y Index then true else zrow (zseg y First Index) j) =
          zrow (zseg y First (Index + 1)) := by
        funext j; rw [next]; simp only [zrow, List.mem_append, List.mem_cons, List.not_mem_nil, or_false]
        by_cases e : j = MLDSA.FIPS204.byteAt y Index <;> simp [e]
      dsimp only
      rw [row]
      have rising' : (zseg y First (Index + 1)).Pairwise (· < ·) := by
        rw [next]
        by_cases c' : First < Index
        · have hlt : MLDSA.FIPS204.byteAt y (Index - 1) < MLDSA.FIPS204.byteAt y Index := by omega
          rw [List.pairwise_append]
          refine ⟨rising, List.pairwise_singleton _ _, fun a ha b hb => ?_⟩
          simp only [List.mem_cons, List.not_mem_nil, or_false] at hb; subst hb
          rw [last c', List.pairwise_append] at rising
          rw [last c', List.mem_append, List.mem_singleton] at ha
          rcases ha with ha | rfl
          · exact Nat.lt_trans (rising.2.2 a ha _ (List.mem_singleton.2 rfl)) hlt
          · exact hlt
        · simp [zseg, show Index - First = 0 by omega]
      have := ih (Index + 1) (rising := rising') (hI := ⟨by omega, by omega⟩)
      rwa [show Index + 1 + n - (Index + 1) = n by omega, show Index + 1 + n = Index + (n + 1) by omega] at this

theorem zrow_nil (y : MLDSA.Bytes) (a : Nat) : zrow (zseg y a a) = fun _ => false := by
  funext j; simp [zrow, zseg]

theorem zfor (p : MLDSA.Level) (y : MLDSA.Bytes) : ∀ (n i : Nat), i + n = p.k → ∀ res,
    MLDSA.FIPS204.hintFor p y i n (zcut p.omega y i) = some res ↔
      (∀ t, i ≤ t → t < p.k → ZChecks p.omega y t) ∧
        res = ((List.range' i n).map (fun t => zrow (zseg y (zcut p.omega y t) (zcut p.omega y (t + 1)))),
          zcut p.omega y p.k) := by
  intro n
  induction n with
  | zero =>
    intro i hi res
    subst hi
    simp only [MLDSA.FIPS204.hintFor, Option.some.injEq, List.range'_zero, List.map_nil]
    exact ⟨fun h => ⟨fun t h1 h2 => absurd h2 (by omega), h.symm⟩, fun h => h.2.symm⟩
  | succ n ih =>
    intro i hi res
    have hstop : MLDSA.FIPS204.byteAt y (p.omega + i) = zcut p.omega y (i + 1) := rfl
    simp only [MLDSA.FIPS204.hintFor, hstop]
    split
    next c =>
      simp only [reduceCtorEq, false_iff, not_and]
      intro h; have := (h i (Nat.le_refl _) (by omega)).1; omega
    next c =>
      rw [← zrow_nil y (zcut p.omega y i)]
      have w := zwhile y (zcut p.omega y i) (zcut p.omega y i) (zcut p.omega y (i + 1)) ⟨Nat.le_refl _, by omega⟩
        (by simp [zseg])
      cases hw : MLDSA.FIPS204.hintWhile y (zcut p.omega y i) (zrow (zseg y (zcut p.omega y i) (zcut p.omega y i)))
          (zcut p.omega y i) (zcut p.omega y (i + 1) - zcut p.omega y i) with
      | none =>
        simp only [reduceCtorEq, false_iff, not_and]
        intro h; exfalso
        have := (w (zrow (zseg y (zcut p.omega y i) (zcut p.omega y (i + 1))))).2
          ⟨(h i (Nat.le_refl _) (by omega)).2, rfl⟩
        rw [hw] at this; cases this
      | some row =>
        rw [hw] at w
        obtain ⟨wr, rfl⟩ := (w row).1 rfl
        have ih' := ih (i + 1) (by omega)
        cases hf : MLDSA.FIPS204.hintFor p y (i + 1) n (zcut p.omega y (i + 1)) with
        | none =>
          simp only [reduceCtorEq, false_iff, not_and]
          intro h; exfalso
          have := (ih' _).2 ⟨fun t h1 h2 => h t (by omega) h2, rfl⟩
          rw [hf] at this; cases this
        | some r' =>
          obtain ⟨rows, last⟩ := r'
          obtain ⟨hc, he⟩ := (ih' _).1 hf
          simp only [Prod.mk.injEq] at he
          obtain ⟨rfl, rfl⟩ := he
          simp only [List.range'_succ, List.map_cons, Option.some.injEq]
          constructor
          · intro e
            refine ⟨fun t h1 h2 => ?_, e.symm⟩
            by_cases ht : t = i
            · subst ht; exact ⟨⟨by omega, by omega⟩, wr⟩
            · exact hc t (by omega) h2
          · intro h; exact h.2.symm

theorem zunpack (p : MLDSA.Level) (y : MLDSA.Bytes) (hy : p.omega ≤ y.length) (rows : List (Nat → Bool)) :
    MLDSA.FIPS204.HintBitUnpack p y = some rows ↔
      (∀ t < p.k, ZChecks p.omega y t) ∧
        (∀ t, zcut p.omega y p.k ≤ t → t < p.omega → MLDSA.FIPS204.byteAt y t = 0) ∧
          rows = (List.range p.k).map (fun t => zrow (zseg y (zcut p.omega y t) (zcut p.omega y (t + 1)))) := by
  unfold MLDSA.FIPS204.HintBitUnpack
  have f := zfor p y p.k 0 (by omega)
  rw [show zcut p.omega y 0 = 0 from rfl] at f
  cases hf : MLDSA.FIPS204.hintFor p y 0 p.k 0 with
  | none =>
    simp only [reduceCtorEq, false_iff, not_and]
    intro h; exfalso
    have := (f _).2 ⟨fun t _ h2 => h t h2, rfl⟩
    rw [hf] at this; cases this
  | some res =>
    obtain ⟨hc, rfl⟩ := (f res).1 hf
    rw [← List.range_eq_range']
    have rest : (((y.take p.omega).drop (zcut p.omega y p.k)).all (· == 0) = true) ↔
        ∀ t, zcut p.omega y p.k ≤ t → t < p.omega → MLDSA.FIPS204.byteAt y t = 0 := by
      rw [List.all_eq_true]
      constructor
      · intro h t h1 h2
        have hm : y[t]'(by omega) ∈ (y.take p.omega).drop (zcut p.omega y p.k) := by
          rw [List.mem_iff_getElem]
          refine ⟨t - zcut p.omega y p.k, by simp; omega, ?_⟩
          simp [show zcut p.omega y p.k + (t - zcut p.omega y p.k) = t by omega]
        have := h _ hm
        simp only [beq_iff_eq] at this
        simp [MLDSA.FIPS204.byteAt, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (show t < y.length by omega), this]
      · intro h x hx
        rw [List.mem_iff_getElem] at hx
        obtain ⟨j, hj, rfl⟩ := hx
        simp only [List.length_drop, List.length_take] at hj
        have := h (zcut p.omega y p.k + j) (by omega) (by omega)
        simp only [MLDSA.FIPS204.byteAt, List.getD_eq_getElem?_getD,
          List.getElem?_eq_getElem (show zcut p.omega y p.k + j < y.length by omega), Option.getD_some] at this
        simp only [List.getElem_drop, List.getElem_take, beq_iff_eq]
        exact UInt8.toNat_inj.mp (by simpa using this)
    by_cases hr : ((y.take p.omega).drop (zcut p.omega y p.k)).all (· == 0) = true
    · simp only [hr, if_true, Option.some.injEq]
      exact ⟨fun e => ⟨fun t h => hc t (Nat.zero_le _) h, rest.1 hr, e.symm⟩, fun h => h.2.2.symm⟩
    · simp only [hr, Bool.false_eq_true, if_false, reduceCtorEq, false_iff, not_and]
      exact fun _ h => absurd (rest.2 h) hr

/-! ## The bridge -/

theorem byteAt_bvs {n : Nat} (y : MLDSA.Bytes) (yA : 𝔹 n) (hy : yA.toList = bvs y) (t : Nat) :
    byteAt yA t = MLDSA.FIPS204.byteAt y t := by
  unfold byteAt MLDSA.FIPS204.byteAt
  rw [← Vector.getElem?_toList, hy, List.getD_eq_getElem?_getD]
  simp only [bvs, List.getElem?_map]
  cases y[t]? <;> rfl

theorem PS_omega (p : MLDSA.Level) : @ParameterSet.ω (PS p) = p.omega := by cases p <;> rfl

section
variable (p : MLDSA.Level) (y : MLDSA.Bytes)
  (yA : 𝔹 (@ParameterSet.ω (PS p) + @ParameterSet.k (PS p))) (hy : yA.toList = bvs y)
include hy

theorem aseg_eq (a b : Nat) : aseg (P := PS p) yA a b = zseg y a b := by
  have e : byteAt yA = MLDSA.FIPS204.byteAt y := funext (byteAt_bvs y yA hy)
  simp only [aseg, zseg, e]

theorem acut_eq (i : Nat) : acut (P := PS p) yA i = zcut p.omega y i := by
  cases i with
  | zero => rfl
  | succ i => simp only [acut, zcut, byteAt_bvs y yA hy, PS_omega]

theorem AChecks_iff (i : Nat) : AChecks (P := PS p) yA i ↔ ZChecks p.omega y i := by
  simp only [AChecks, ZChecks, acut_eq p y yA hy, aseg_eq p y yA hy, PS_omega]

/-- Algorithm 21: both transcriptions reject the same strings, and accept with the same hints. -/
theorem hintBitUnpack_eq :
    (MLDSA.FIPS204.HintBitUnpack p y = none ↔ HintBitUnpack (P := PS p) yA = none) ∧
      ∀ rows hA, MLDSA.FIPS204.HintBitUnpack p y = some rows → HintBitUnpack (P := PS p) yA = some hA →
        ∀ (i : Fin (PS p).k) (j : Fin 256), rows.getD i.val (fun _ => false) j.val = hA[i][j] := by
  have hlen : y.length = p.omega + p.k := by
    have := congrArg List.length hy
    simp only [Vector.length_toList, bvs, List.length_map, PS_omega, PS_k] at this
    omega
  have hz := zunpack p y (by omega)
  have ha := aunpack_eq_some (P := PS p) yA
  have key : ((∀ i < (PS p).k, AChecks (P := PS p) yA i) ∧ (∀ t, acut (P := PS p) yA (PS p).k ≤ t → t < (PS p).ω → byteAt yA t = 0)) ↔
      ((∀ t < p.k, ZChecks p.omega y t) ∧
        (∀ t, zcut p.omega y p.k ≤ t → t < p.omega → MLDSA.FIPS204.byteAt y t = 0)) := by
    simp only [AChecks_iff p y yA hy, acut_eq p y yA hy, byteAt_bvs y yA hy, PS_omega, PS_k]
  refine ⟨?_, fun rows hA e1 e2 i j => ?_⟩
  · rw [Option.eq_none_iff_forall_ne_some, Option.eq_none_iff_forall_ne_some]
    constructor
    · intro h hA e
      obtain ⟨c1, c2, -⟩ := (ha hA).1 e
      exact h _ ((hz _).2 ⟨(key.1 ⟨c1, c2⟩).1, (key.1 ⟨c1, c2⟩).2, rfl⟩)
    · intro h rows e
      obtain ⟨c1, c2, -⟩ := (hz rows).1 e
      exact h _ ((ha _).2 ⟨(key.2 ⟨c1, c2⟩).1, (key.2 ⟨c1, c2⟩).2, rfl⟩)
  · obtain ⟨-, -, rfl⟩ := (hz rows).1 e1
    obtain ⟨-, -, rfl⟩ := (ha hA).1 e2
    have hi : i.val < p.k := PS_k p ▸ i.isLt
    simp only [arows, Fin.getElem_fin, Vector.getElem_ofFn, i.isLt, if_true, arow, zrow, aseg_eq p y yA hy, acut_eq p y yA hy,
      List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi, Option.map_some, Option.getD_some]
end

end L7.HU
