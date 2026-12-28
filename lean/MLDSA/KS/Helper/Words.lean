/- SPDX-License-Identifier: MIT
   Words of 256 bits described by runs, and the instructions on them. -/
import MLDSA.KS.Helper.Runs
import MLDSA.KS.Bits

namespace MLDSA.KS.Helper
open MLDSA.KS MLDSA.KS.Evm

/-- Bit p (from the left) of a 256-bit word. -/
def wbit (x : Nat) : Nat → Bool := fun p => x.testBit (255 - p)

def WordOK (ρ : Nat → Bool) (x : Nat) (w : Word) : Prop :=
  x < 2 ^ 256 ∧ wlen w = 256 ∧ SegsOK ρ (wbit x) 0 w

theorem unit_runs (ρ : Nat → Bool) (bit : Nat → Bool) : ∀ (n : Nat),
    SegsOK ρ bit 0 (bitRuns bit n) ∧ wlen (bitRuns bit n) = n
  | 0 => ⟨trivial, rfl⟩
  | n + 1 => by
    unfold bitRuns
    rw [List.range_succ, List.map_append, segsOK_append, wlen_append]
    obtain ⟨h1, h2⟩ := unit_runs ρ bit n
    unfold bitRuns at h1 h2
    refine ⟨⟨h1, ?_⟩, by rw [h2]; rfl⟩
    rw [h2]
    refine ⟨fun j hj => ?_, trivial⟩
    have : j = 0 := by omega
    subst this
    simp only [Nat.zero_add, Nat.add_zero]
    cases h : bit n <;> simp [cellOK_c0, cellOK_c1]

theorem constW_ok (ρ : Nat → Bool) (v : Nat) (hv : v < 2 ^ 256) : WordOK ρ v (constW v) := by
  have := unit_runs ρ (wbit v) 256
  obtain ⟨h1, h2⟩ := mergeS_ok ρ _ _ 0 this.1
  have e : constW v = mergeS (bitRuns (wbit v) 256) := rfl
  rw [e]
  refine ⟨hv, ?_, h1⟩
  exact h2.trans this.2

/-! The value of a constant word. -/

def valF (acc : Option Nat) (s : Seg) : Option Nat :=
  match acc, s.2.cst with
  | some v, some b => some (v * 2 ^ s.1 + if b then 2 ^ s.1 - 1 else 0)
  | _, _ => none

theorem val_def (w : Word) : w.val? = w.foldl valF (some 0) := rfl

theorem foldl_valF_none (w : List Seg) : w.foldl valF none = none := by
  induction w with
  | nil => rfl
  | cons s w ih => exact ih

theorem valFold (ρ : Nat → Bool) (bit : Nat → Bool) : ∀ (w : List Seg) (v0 v q : Nat), SegsOK ρ bit q w →
    w.foldl valF (some v0) = some v → v / 2 ^ wlen w = v0 ∧ ∀ i, i < wlen w → v.testBit (wlen w - 1 - i) = bit (q + i)
  | [], v0, v, q, _, h => by
    simp only [List.foldl, Option.some.injEq] at h; subst h; exact ⟨by simp [wlen], fun i hi => by simp [wlen] at hi⟩
  | (n, c) :: w, v0, v, q, ⟨h1, h2⟩, h => by
    simp only [List.foldl] at h
    cases hc : c.cst with
    | none => simp only [valF, hc, foldl_valF_none] at h; cases h
    | some b =>
      have hr : (if b then 2 ^ n - 1 else 0) < 2 ^ n := by
        have := Nat.two_pow_pos n; split <;> omega
      simp only [valF, hc] at h
      obtain ⟨i1, i2⟩ := valFold ρ bit w _ v (q + n) h2 h
      rw [wlen_cons]
      simp only
      refine ⟨?_, fun i hi => ?_⟩
      · rw [Nat.add_comm, Nat.pow_add, ← Nat.div_div_eq_div_mul, i1, Nat.mul_comm v0,
          Nat.mul_add_div (Nat.two_pow_pos n), Nat.div_eq_of_lt hr, Nat.add_zero]
      · by_cases hin : i < n
        · rw [show n + wlen w - 1 - i = (n - 1 - i) + wlen w by omega, Nat.testBit_add, i1,
            show v0 * 2 ^ n + (if b then 2 ^ n - 1 else 0) = 2 ^ n * v0 + (if b then 2 ^ n - 1 else 0) by
              rw [Nat.mul_comm], Nat.testBit_two_pow_mul_add _ hr, if_pos (by omega)]
          rw [cst_ok _ _ _ _ hc (h1 i hin)]
          cases b
          · simp
          · simp only [if_true, Nat.testBit_two_pow_sub_one]; simp; omega
        · have := i2 (i - n) (by omega)
          rw [show n + wlen w - 1 - i = wlen w - 1 - (i - n) by omega, this, show q + n + (i - n) = q + i by omega]

theorem val_eq (ρ : Nat → Bool) (x v : Nat) (w : Word) (hw : WordOK ρ x w) (h : w.val? = some v) : x = v := by
  obtain ⟨hx, hl, hs⟩ := hw
  rw [val_def] at h
  obtain ⟨i1, i2⟩ := valFold ρ _ w 0 v 0 hs h
  rw [hl] at i1 i2
  have hv : v < 2 ^ 256 := by
    rcases Nat.lt_or_ge v (2 ^ 256) with h' | h'
    · exact h'
    · have := Nat.div_pos h' (Nat.two_pow_pos 256); omega
  apply Nat.eq_of_testBit_eq
  intro i
  by_cases hi : i < 256
  · have := i2 (255 - i) (by omega)
    rw [show 256 - 1 - (255 - i) = i by omega] at this
    rw [this]; simp only [wbit, Nat.zero_add]; congr 1; omega
  · rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by omega))),
      Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hv (Nat.pow_le_pow_right (by decide) (by omega)))]

/-! Two words described by the same known runs are equal. -/

theorem segs_same (ρ : Nat → Bool) (bit bit' : Nat → Bool) : ∀ (w : List Seg) (q : Nat),
    w.all (fun (_, c) => c.isSome) = true → SegsOK ρ bit q w → SegsOK ρ bit' q w →
      ∀ i, i < wlen w → bit (q + i) = bit' (q + i)
  | [], _, _, _, _, i, hi => by simp [wlen] at hi
  | (n, c) :: w, q, hk, ⟨h1, h2⟩, ⟨g1, g2⟩, i, hi => by
    simp only [List.all_cons, Bool.and_eq_true] at hk
    rw [wlen_cons] at hi
    by_cases hin : i < n
    · have a := h1 i hin
      have b := g1 i hin
      cases c with
      | none => simp at hk
      | some f => simp only [cellOK] at a b; rw [← a, ← b]
    · have := segs_same ρ bit bit' w (q + n) hk.2 h2 g2 (i - n) (by simp only at hi; omega)
      rwa [show q + n + (i - n) = q + i by omega] at this

theorem wordBeq_eq : ∀ (a b : Word), wordBeq a b = true → a = b
  | [], [], _ => rfl
  | (n, x) :: a, (m, y) :: b, h => by
    simp only [wordBeq, List.length_cons, beq_iff_eq, Nat.add_right_cancel_iff, List.zipWith_cons_cons,
      List.all_cons, Bool.and_eq_true, id] at h
    obtain ⟨hl, ⟨hnm, hxy⟩, hr⟩ := h
    rw [hnm, Cell.beq_eq x y hxy, wordBeq_eq a b (by simp [wordBeq, hl, hr])]
  | [], _ :: _, h | _ :: _, [], h => by simp [wordBeq] at h

theorem word_same (ρ : Nat → Bool) (x y : Nat) (w : Word) (hk : w.all (fun (_, c) => c.isSome) = true)
    (hx : WordOK ρ x w) (hy : WordOK ρ y w) : x = y := by
  apply Nat.eq_of_testBit_eq
  intro i
  by_cases hi : i < 256
  · have := segs_same ρ _ _ w 0 hk hx.2.2 hy.2.2 (255 - i) (by rw [hx.2.1]; omega)
    simp only [wbit, Nat.zero_add, show 255 - (255 - i) = i by omega] at this
    exact this
  · rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx.1 (Nat.pow_le_pow_right (by decide) (by omega))),
      Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hy.1 (Nat.pow_le_pow_right (by decide) (by omega)))]

/-! Bitwise instructions. -/

theorem zipW_ok (ρ : Nat → Bool) (f : Cell → Cell → Cell) (g : Bool → Bool → Bool)
    (hf : ∀ σ a b x y, cellOK σ a x → cellOK σ b y → cellOK σ (g a b) (f x y))
    (x y z : Nat) (hz : z < 2 ^ 256) (hb : ∀ i, i < 256 → z.testBit i = g (x.testBit i) (y.testBit i))
    (u v r : Word) (hu : WordOK ρ x u) (hv : WordOK ρ y v) (hr : ok256 (zipW f u v) = some r) : WordOK ρ z r := by
  unfold ok256 at hr
  split at hr
  · rename_i hl
    cases hr
    refine ⟨hz, hl, ?_⟩
    unfold zipW at hl ⊢
    have h1 := zipS_ok ρ f g hf _ _ 1024 u v 0 hu.2.2 hv.2.2
    have h2 := (mergeS_ok ρ _ _ 0 h1).1
    refine segsOK_congr ρ _ _ _ 0 (fun i hi => ?_) h2
    rw [hl] at hi
    simp only [wbit, Nat.zero_add]
    exact hb _ (by omega)
  · cases hr

theorem testBit_not256 (x i : Nat) (hx : x < 2 ^ 256) : (2 ^ 256 - 1 - x).testBit i = (decide (i < 256) && !x.testBit i) := by
  have := BitVec.toNat_not (x := BitVec.ofNat 256 x)
  rw [BitVec.toNat_ofNat, Nat.mod_eq_of_lt hx] at this
  rw [← this, ← BitVec.getLsbD, BitVec.getLsbD_not, BitVec.getLsbD_ofNat]
  by_cases hi : i < 256 <;> simp [hi]

theorem not_ok (ρ : Nat → Bool) (x : Nat) (u : Word) (hu : WordOK ρ x u) : WordOK ρ (2 ^ 256 - 1 - x) (mapW cnot u) := by
  obtain ⟨m1, m2⟩ := map_ok ρ cnot (fun b => !b) (fun σ a x h => cnot_ok σ a x h) _ u 0 hu.2.2
  obtain ⟨g1, g2⟩ := mergeS_ok ρ _ _ 0 m1
  refine ⟨by omega, by unfold mapW; rw [g2, m2, hu.2.1], ?_⟩
  unfold mapW
  refine segsOK_congr ρ _ _ _ 0 (fun i hi => ?_) g1
  rw [g2, m2, hu.2.1] at hi
  simp only [wbit, Nat.zero_add, testBit_not256 x _ hu.1, show 255 - i < 256 by omega, decide_true, Bool.true_and]

/-! Shifts. -/

theorem segs_zero (ρ : Nat → Bool) (bit : Nat → Bool) (n q : Nat) (h : ∀ i, i < n → bit (q + i) = false) :
    SegsOK ρ bit q (zeroW n) ∧ wlen (zeroW n) = n := by
  unfold zeroW
  split
  · rename_i h0; subst h0; exact ⟨trivial, rfl⟩
  · exact ⟨⟨fun j hj => by rw [h j hj]; exact (cellOK_c0 _ _).mpr rfl, trivial⟩, by simp [wlen]⟩

theorem wshl_bit (n x p : Nat) (hp : p < 256) :
    wbit (wshl n x) p = (decide (p + n < 256) && wbit x (p + n)) := by
  unfold wbit wshl W
  split
  · rw [Nat.testBit_mod_two_pow, Nat.testBit_mul_two_pow]
    by_cases h : p + n < 256
    · simp only [show 255 - p < 256 by omega, decide_true, show n ≤ 255 - p by omega, Bool.true_and, h]
      congr 1; omega
    · simp only [h, decide_false, Bool.false_and, show ¬ n ≤ 255 - p by omega, Bool.and_false]
  · simp only [Nat.zero_testBit]
    simp only [show ¬ p + n < 256 by omega, decide_false, Bool.false_and]

theorem wshl_lt (n x : Nat) : wshl n x < 2 ^ 256 := by
  unfold wshl W; split
  · exact Nat.mod_lt _ (Nat.two_pow_pos _)
  · exact Nat.two_pow_pos _

theorem wshlS_ok (ρ : Nat → Bool) (n x : Nat) (w : Word) (hw : WordOK ρ x w) : WordOK ρ (wshl n x) (wshlS n w) := by
  refine ⟨wshl_lt n x, ?_⟩
  unfold wshlS
  split
  · rename_i hn
    obtain ⟨d1, d2⟩ := dropS_ok ρ _ w n 0 hw.2.2 (by rw [hw.2.1]; omega)
    rw [hw.2.1] at d2
    obtain ⟨r1, r2⟩ := rotW_ok ρ (wbit x) (wbit (wshl n x)) (64 - n % 64) (dropS n w) (0 + n) 0 (by omega)
      (fun i hi => by
        rw [d2] at hi; rw [wshl_bit n x _ (by omega)]; simp only [Nat.zero_add]
        have h3 : n + i < 256 := by omega
        rw [Nat.add_comm i n]; simp only [h3, decide_true, Bool.true_and]) d1
    obtain ⟨z1, z2⟩ := segs_zero ρ (wbit (wshl n x)) n (0 + wlen (rotW (64 - n % 64) (dropS n w))) (fun i hi => by
      rw [r2, d2, wshl_bit n x _ (by omega)]; simp only [Nat.zero_add]
      have h3 : ¬ (256 - n + i + n < 256) := by omega
      simp only [h3, decide_false, Bool.false_and])
    have ha := (segsOK_append ρ _ _ _ 0).mpr ⟨r1, z1⟩
    obtain ⟨m1, m2⟩ := mergeS_ok ρ _ _ 0 ha
    refine ⟨?_, m1⟩
    rw [m2, wlen_append, r2, d2, z2]; omega
  · refine ⟨rfl, ⟨fun j hj => ?_, trivial⟩⟩
    rw [wshl_bit n x _ (by simpa using hj)]
    simp only [show ¬ (0 + j + n < 256) by omega, decide_false, Bool.false_and]
    exact (cellOK_c0 _ _).mpr rfl

theorem wshr_bit (n x p : Nat) (hx : x < 2 ^ 256) (hp : p < 256) :
    wbit (wshr n x) p = (decide (n ≤ p) && wbit x (p - n)) := by
  unfold wbit wshr
  split
  · rw [← Nat.shiftRight_eq_div_pow, Nat.testBit_shiftRight]
    by_cases h : n ≤ p
    · simp only [h, decide_true, Bool.true_and]; congr 1; omega
    · simp only [h, decide_false, Bool.false_and]
      exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by omega)))
  · simp only [Nat.zero_testBit, show ¬ n ≤ p by omega, decide_false, Bool.false_and]

theorem wshr_lt (n x : Nat) (hx : x < 2 ^ 256) : wshr n x < 2 ^ 256 := by
  unfold wshr; split
  · exact Nat.lt_of_le_of_lt (Nat.div_le_self _ _) hx
  · exact Nat.two_pow_pos _

theorem wshrS_ok (ρ : Nat → Bool) (n x : Nat) (w : Word) (hw : WordOK ρ x w) : WordOK ρ (wshr n x) (wshrS n w) := by
  refine ⟨wshr_lt n x hw.1, ?_⟩
  unfold wshrS
  split
  · rename_i hn
    obtain ⟨t1, t2⟩ := takeS_ok ρ _ w (256 - n) 0 hw.2.2
    rw [hw.2.1, Nat.min_eq_left (by omega)] at t2
    obtain ⟨z1, z2⟩ := segs_zero ρ (wbit (wshr n x)) n 0 (fun i hi => by
      rw [wshr_bit n x _ hw.1 (by omega)]; simp only [Nat.zero_add, show ¬ n ≤ i by omega, decide_false, Bool.false_and])
    obtain ⟨r1, r2⟩ := rotW_ok ρ (wbit x) (wbit (wshr n x)) (n % 64) (takeS (256 - n) w) 0 (0 + wlen (zeroW n))
      (by rw [z2]; omega) (fun i hi => by
        rw [t2] at hi; rw [z2, wshr_bit n x _ hw.1 (by omega)]
        simp only [Nat.zero_add, show n ≤ n + i by omega, decide_true, Bool.true_and, Nat.add_sub_cancel_left]) t1
    have ha := (segsOK_append ρ _ _ _ 0).mpr ⟨z1, r1⟩
    obtain ⟨m1, m2⟩ := mergeS_ok ρ _ _ 0 ha
    refine ⟨?_, m1⟩
    rw [m2, wlen_append, r2, t2, z2]; omega
  · refine ⟨rfl, ⟨fun j hj => ?_, trivial⟩⟩
    rw [wshr_bit n x _ hw.1 (by simpa using hj)]
    simp only [show ¬ n ≤ 0 + j by omega, decide_false, Bool.false_and]
    exact (cellOK_c0 _ _).mpr rfl

/-! Sums without carries. -/

theorem disjC_ok (σ : Nat → Bool) (a b : Bool) (x y z : Cell) (h : disjC x y = some z) (hx : cellOK σ a x)
    (hy : cellOK σ b y) : cellOK σ (a || b) z ∧ (a && b) = false := by
  unfold disjC at h
  split at h
  · cases h
  · rename_i hn
    cases h
    cases hxz : x.nz
    · have := nz_false σ a x hxz hx; subst this
      simp only [hxz, Bool.false_or, Bool.false_and, Bool.false_eq_true, if_false]; exact ⟨hy, trivial⟩
    · have hyz : y.nz = false := by simp [hxz] at hn; exact hn
      have := nz_false σ b y hyz hy; subst this
      simp only [if_true, Bool.or_false, Bool.and_false]; exact ⟨hx, trivial⟩

theorem disjS_ok (ρ : Nat → Bool) (ba bb : Nat → Bool) : ∀ (n : Nat) (u v r : List Seg) (q : Nat),
    SegsOK ρ ba q u → SegsOK ρ bb q v → disjS n u v = some r →
      SegsOK ρ (fun p => ba p || bb p) q r ∧ wlen r = wlen u ∧ wlen r = wlen v ∧
        ∀ i, i < wlen r → (ba (q + i) && bb (q + i)) = false
  | 0, _, _, _, _, _, _, h => by simp [disjS] at h
  | _ + 1, [], [], r, q, _, _, h => by
    simp only [disjS, Option.some.injEq] at h; subst h; exact ⟨trivial, rfl, rfl, fun i hi => by simp [wlen] at hi⟩
  | _ + 1, [], _ :: _, _, _, _, _, h => by simp [disjS] at h
  | _ + 1, _ :: _, [], _, _, _, _, h => by simp [disjS] at h
  | n + 1, (a, x) :: u, (b, y) :: v, r, q, ⟨hx1, hx2⟩, ⟨hy1, hy2⟩, h => by
    unfold disjS at h
    have key : ∀ (c : Nat) (u' v' : List Seg) (z : Cell), c ≤ a → c ≤ b →
        disjC x y = some z → SegsOK ρ ba (q + c) u' → SegsOK ρ bb (q + c) v' →
        wlen u' + c = wlen ((a, x) :: u) → wlen v' + c = wlen ((b, y) :: v) →
        (disjS n u' v').map ((c, z) :: ·) = some r →
        SegsOK ρ (fun p => ba p || bb p) q r ∧ wlen r = wlen ((a, x) :: u) ∧ wlen r = wlen ((b, y) :: v) ∧
          ∀ i, i < wlen r → (ba (q + i) && bb (q + i)) = false := by
      intro c u' v' z hca hcb hz h1 h2 l1 l2 hm
      cases hd : disjS n u' v' with
      | none => rw [hd] at hm; cases hm
      | some r' =>
        rw [hd] at hm; simp only [Option.map_some, Option.some.injEq] at hm; subst hm
        obtain ⟨i1, i2, i3, i4⟩ := disjS_ok ρ ba bb n u' v' r' (q + c) h1 h2 hd
        refine ⟨⟨fun j hj => (disjC_ok _ _ _ _ _ _ hz (hx1 j (by omega)) (hy1 j (by omega))).1, i1⟩, ?_, ?_, ?_⟩
        · rw [wlen_cons, i2]; simp only; omega
        · rw [wlen_cons, i3]; simp only; omega
        · intro i hi
          rw [wlen_cons] at hi; simp only at hi
          by_cases hic : i < c
          · exact (disjC_ok _ _ _ _ _ _ hz (hx1 i (by omega)) (hy1 i (by omega))).2
          · have := i4 (i - c) (by omega)
            rwa [show q + c + (i - c) = q + i by omega] at this
    split at h
    · rename_i hab; subst hab
      cases hz : disjC x y with
      | none => rw [hz] at h; cases h
      | some z =>
        rw [hz] at h; simp only [Option.bind_some] at h
        exact key a u v z (Nat.le_refl _) (Nat.le_refl _) hz hx2 hy2 (by rw [wlen_cons]; simp only; omega)
          (by rw [wlen_cons]; simp only; omega) h
    · split at h
      · rename_i hne hlt
        cases hz : disjC x y with
        | none => rw [hz] at h; cases h
        | some z =>
          rw [hz] at h; simp only [Option.bind_some] at h
          refine key a u ((b - a, y) :: v) z (Nat.le_refl _) (by omega) hz hx2 ⟨fun j hj => ?_, ?_⟩
            (by rw [wlen_cons]; simp only; omega) (by rw [wlen_cons, wlen_cons]; simp only; omega) h
          · have := hy1 (a + j) (by omega); rwa [← Nat.add_assoc] at this
          · rw [show q + a + (b - a) = q + b by omega]; exact hy2
      · rename_i hne hlt
        cases hz : disjC x y with
        | none => rw [hz] at h; cases h
        | some z =>
          rw [hz] at h; simp only [Option.bind_some] at h
          refine key b ((a - b, x) :: u) v z (by omega) (Nat.le_refl _) hz ⟨fun j hj => ?_, ?_⟩ hy2
            (by rw [wlen_cons, wlen_cons]; simp only; omega) (by rw [wlen_cons]; simp only; omega) h
          · have := hx1 (b + j) (by omega); rwa [← Nat.add_assoc] at this
          · rw [show q + b + (a - b) = q + a by omega]; exact hx2

theorem add_or (A B : Nat) (hA : A < 2 ^ 256) (hB : B < 2 ^ 256) (h : A &&& B = 0) : A + B = A ||| B := by
  have hz : BitVec.ofNat 256 A &&& BitVec.ofNat 256 B = 0#256 := by
    apply BitVec.eq_of_toNat_eq
    simp [Nat.mod_eq_of_lt hA, Nat.mod_eq_of_lt hB, h]
  have e1 := BitVec.toNat_add_of_and_eq_zero hz
  rw [BitVec.add_eq_or_of_and_eq_zero _ _ hz, BitVec.toNat_or] at e1
  simp only [BitVec.toNat_ofNat, Nat.mod_eq_of_lt hA, Nat.mod_eq_of_lt hB] at e1
  exact e1.symm

/-- Two words that have no common bit, as runs. -/
theorem disj_word (ρ : Nat → Bool) (x y : Nat) (u v r : Word) (hu : WordOK ρ x u) (hv : WordOK ρ y v)
    (h : (disjS 1024 u v).map mergeS = some r) : WordOK ρ (x + y) r ∧ x &&& y = 0 := by
  cases hd : disjS 1024 u v with
  | none => rw [hd] at h; cases h
  | some r0 =>
    rw [hd] at h; simp only [Option.map_some, Option.some.injEq] at h; subst h
    obtain ⟨i1, i2, _, i4⟩ := disjS_ok ρ _ _ 1024 u v r0 0 hu.2.2 hv.2.2 hd
    rw [hu.2.1] at i2
    have hand : x &&& y = 0 := by
      apply Nat.eq_of_testBit_eq
      intro i
      rw [Nat.testBit_and, Nat.zero_testBit]
      by_cases hi : i < 256
      · have := i4 (255 - i) (by omega)
        simp only [wbit, Nat.zero_add, show 255 - (255 - i) = i by omega] at this; exact this
      · rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hu.1 (Nat.pow_le_pow_right (by decide) (by omega)))]; rfl
    have hor : x + y = x ||| y := add_or x y hu.1 hv.1 hand
    obtain ⟨m1, m2⟩ := mergeS_ok ρ _ _ 0 i1
    refine ⟨⟨by rw [hor]; exact Nat.or_lt_two_pow hu.1 hv.1, by rw [m2, i2], ?_⟩, hand⟩
    refine segsOK_congr ρ _ _ _ 0 (fun i hi => ?_) m1
    simp only [wbit, hor, Nat.testBit_or]

theorem wshl_eq (k x : Nat) : wshl k x = x * 2 ^ k % 2 ^ 256 := by
  unfold wshl W
  split
  · rfl
  · rename_i hk
    rw [Nat.mul_mod, show 2 ^ k % 2 ^ 256 = 0 from Nat.mod_eq_zero_of_dvd (Nat.pow_dvd_pow 2 (by omega)),
      Nat.mul_zero, Nat.zero_mod]

theorem zero_word (ρ : Nat → Bool) : WordOK ρ 0 [(256, c0)] :=
  ⟨Nat.two_pow_pos _, rfl, ⟨fun j _ => by simp only [wbit, Nat.zero_testBit]; exact (cellOK_c0 _ _).mpr rfl, trivial⟩⟩

theorem shiftSum_ok (ρ : Nat → Bool) (x : Nat) (w : Word) (hw : WordOK ρ x w) :
    ∀ (ks : List Nat) (r : Word), shiftSum w ks = some r → WordOK ρ (ks.map fun k => wshl k x).sum r
  | [], r, h => by simp only [shiftSum, Option.some.injEq] at h; subst h; exact zero_word ρ
  | k :: ks, r, h => by
    simp only [shiftSum] at h
    cases hs : shiftSum w ks with
    | none => rw [hs] at h; cases h
    | some r' =>
      rw [hs] at h; simp only [Option.bind_some] at h
      have := (disj_word ρ _ _ _ _ _ (wshlS_ok ρ k x w hw) (shiftSum_ok ρ x w hw ks r' hs) h).1
      simpa [List.map_cons, List.sum_cons] using this

theorem sum_mod (l : List Nat) (f : Nat → Nat) (W : Nat) :
    (l.map f).sum % W = (l.map fun k => f k % W).sum % W := by
  induction l with
  | nil => rfl
  | cons a l ih => simp only [List.map_cons, List.sum_cons]; rw [Nat.add_mod, ih, ← Nat.add_mod, Nat.add_mod (f a % W),
      Nat.mod_mod, ← Nat.add_mod]

theorem mul_sum (x : Nat) (l : List Nat) : x * (l.map (2 ^ ·)).sum = (l.map fun k => x * 2 ^ k).sum := by
  induction l with
  | nil => simp
  | cons a l ih => simp only [List.map_cons, List.sum_cons, Nat.mul_add, ih]

theorem shiftSum_mul (ρ : Nat → Bool) (x c : Nat) (w r : Word) (hw : WordOK ρ x w) (ks : List Nat)
    (hc : (ks.map (2 ^ ·)).sum = c) (h : shiftSum w ks = some r) : WordOK ρ (x * c % 2 ^ 256) r := by
  have h1 := shiftSum_ok ρ x w hw ks r h
  have e : x * c % 2 ^ 256 = (ks.map fun k => wshl k x).sum := by
    rw [← hc, mul_sum, sum_mod, ← Nat.mod_eq_of_lt h1.1, sum_mod _ (fun k => wshl k x)]
    congr 2
    apply List.map_congr_left
    intro k _
    rw [wshl_eq, Nat.mod_mod]
  rw [e]; exact h1

/-! Negation. -/

theorem negAux_len : ∀ (w : List Seg), wlen (negAux w).1 = wlen w
  | [] => rfl
  | (a, c) :: w => by
    have ih := negAux_len w
    unfold negAux
    cases h : negAux w with
    | mk r found =>
      rw [h] at ih
      simp only at ih ⊢
      split
      · rw [wlen_cons, wlen_cons, ih]
      · split
        · rename_i h2
          simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at h2
          split
          · rename_i h3; subst h3; simp only [List.singleton_append, wlen_cons, ih]
          · simp only [List.cons_append, wlen_cons, wlen_append, ih]; simp [wlen]; omega
        · rw [wlen_cons, wlen_cons, ih]

theorem negAux_unk (ρ : Nat → Bool) : ∀ (w : List Seg), (negAux w).2 = false →
    ∀ (bit : Nat → Bool) (q : Nat), SegsOK ρ bit q (negAux w).1
  | [], _, _, _ => trivial
  | (a, c) :: w, h, bit, q => by
    unfold negAux at h ⊢
    cases hn : negAux w with
    | mk r found =>
      have ih := negAux_unk ρ w
      rw [hn] at h ih
      simp only at h ih ⊢
      split at h
      · cases h
      · split at h
        · cases h
        · rename_i hf hc
          simp only [hf, if_false, Bool.false_eq_true]
          rw [if_neg hc]
          exact ⟨fun _ _ => trivial, ih (by simpa using hf) bit (q + a)⟩

theorem negAux_ok (ρ : Nat → Bool) (bit : Nat → Bool) : ∀ (w : List Seg) (q : Nat), SegsOK ρ bit q w →
    (negAux w).2 = true → ∃ p, q ≤ p ∧ p < q + wlen w ∧ bit p = true ∧
      ∀ bit' : Nat → Bool, (∀ i, q ≤ i → i < p → bit' i = !bit i) → SegsOK ρ bit' q (negAux w).1
  | [], _, _, h => by simp [negAux] at h
  | (a, c) :: w, q, ⟨h1, h2⟩, h => by
    unfold negAux at h ⊢
    cases hn : negAux w with
    | mk r found =>
      rw [hn] at h
      simp only at h ⊢
      cases found with
      | true =>
        have ih := negAux_ok ρ bit w (q + a) h2 (by rw [hn])
        rw [hn] at ih
        obtain ⟨p, hp1, hp2, hp3, hp4⟩ := ih
        refine ⟨p, by omega, by rw [wlen_cons]; simp only; omega, hp3, fun bit' hb => ⟨fun j hj => ?_, hp4 bit' (fun i hi1 hi2 => hb i (by omega) hi2)⟩⟩
        rw [hb (q + j) (by omega) (by omega)]
        exact cnot_ok _ _ _ (h1 j hj)
      | false =>
        simp only [Bool.false_eq_true, if_false] at h ⊢
        split at h
        · rename_i hc
          simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at hc
          rw [if_pos (by simp [hc.1, hc.2])]
          have hunk := negAux_unk ρ w (by rw [hn]) 
          rw [hn] at hunk
          refine ⟨q + (a - 1), by omega, by rw [wlen_cons]; simp only; omega,
            cst_ok _ _ _ _ hc.1 (h1 (a - 1) (by omega)), fun bit' hb => ?_⟩
          split
          · rename_i ha1; subst ha1
            exact ⟨fun _ _ => trivial, hunk bit' _⟩
          · refine ⟨fun j hj => ?_, fun _ _ => trivial, ?_⟩
            · rw [hb (q + j) (by omega) (by omega)]; exact cnot_ok _ _ _ (h1 j (by omega))
            · rw [show q + (a - 1) + 1 = q + a by omega]; exact hunk bit' _
        · cases h

theorem testBit_neg (B t j : Nat) (hB : B < 2 ^ 256) (ht : B.testBit t = true) (htj : t < j) (hj : j < 256) :
    (2 ^ 256 - B).testBit j = !B.testBit j := by
  have hpos : 0 < B := by
    rcases Nat.eq_zero_or_pos B with h | h
    · subst h; simp at ht
    · exact h
  have e : 2 ^ 256 - B = 2 ^ 256 - 1 - (B - 1) := by omega
  rw [e, testBit_not256 _ _ (by omega), show decide (j < 256) = true by simp [hj], Bool.true_and]
  congr 1
  have hu := Nat.mod_lt B (Nat.two_pow_pos (t + 1))
  have hut : (B % 2 ^ (t + 1)).testBit t = true := by rw [Nat.testBit_mod_two_pow]; simp [ht]
  have hge : 2 ^ t ≤ B % 2 ^ (t + 1) := by
    rcases Nat.lt_or_ge (B % 2 ^ (t + 1)) (2 ^ t) with h | h
    · rw [Nat.testBit_lt_two_pow h] at hut; cases hut
    · exact h
  have hB' : B = 2 ^ (t + 1) * (B / 2 ^ (t + 1)) + B % 2 ^ (t + 1) := (Nat.div_add_mod B _).symm
  have hB1 : B - 1 = 2 ^ (t + 1) * (B / 2 ^ (t + 1)) + (B % 2 ^ (t + 1) - 1) := by
    have := Nat.two_pow_pos t; omega
  rw [hB1, Nat.testBit_two_pow_mul_add _ (by omega), if_neg (by omega)]
  conv => rhs; rw [hB', Nat.testBit_two_pow_mul_add _ hu, if_neg (by omega)]

theorem negW_ok (ρ : Nat → Bool) (B : Nat) (s r : Word) (hs : WordOK ρ B s) (h : negW s = some r) :
    0 < B ∧ WordOK ρ (2 ^ 256 - B) r := by
  unfold negW at h
  cases hn : negAux s with
  | mk r0 found =>
    rw [hn] at h
    simp only at h
    cases found with
    | false => simp at h
    | true =>
      simp only [if_true, Option.some.injEq] at h
      subst h
      obtain ⟨p, _, hp2, hp3, hp4⟩ := negAux_ok ρ _ s 0 hs.2.2 (by rw [hn])
      rw [hs.2.1] at hp2
      rw [hn] at hp4
      have hpos : 0 < B := by
        rcases Nat.eq_zero_or_pos B with h0 | h0
        · subst h0; simp [wbit] at hp3
        · exact h0
      refine ⟨hpos, by omega, ?_⟩
      have hl := negAux_len s
      rw [hn] at hl
      obtain ⟨m1, m2⟩ := mergeS_ok ρ _ _ 0 (hp4 (wbit (2 ^ 256 - B)) (fun i _ hi => by
        simp only [wbit]
        exact testBit_neg B (255 - p) (255 - i) hs.1 hp3 (by omega) (by omega)))
      exact ⟨by rw [m2]; simpa [hs.2.1] using hl, m1⟩

theorem mulC_ok (ρ : Nat → Bool) (x c : Nat) (w r : Word) (hw : WordOK ρ x w) (h : mulC w c = some r) :
    WordOK ρ (x * c % 2 ^ 256) r := by
  unfold mulC at h
  simp only at h
  split at h
  · rename_i hc; exact shiftSum_mul ρ x c w r hw _ hc.2 h
  · split at h
    · rename_i hc
      obtain ⟨hc1, _, hc3⟩ := hc
      cases hs : shiftSum w (bitsOf (2 ^ 256 - c)) with
      | none => rw [hs] at h; cases h
      | some s0 =>
        rw [hs] at h; simp only [Option.bind_some] at h
        have h1 := shiftSum_mul ρ x (2 ^ 256 - c) w s0 hw _ hc3 hs
        obtain ⟨hpos, h2⟩ := negW_ok ρ _ s0 r h1 h
        have hsum : (x * c % 2 ^ 256 + x * (2 ^ 256 - c) % 2 ^ 256) % 2 ^ 256 = 0 := by
          rw [← Nat.add_mod, ← Nat.mul_add, show c + (2 ^ 256 - c) = 2 ^ 256 by omega, Nat.mul_mod_left]
        have hA := Nat.mod_lt (x * c) (Nat.two_pow_pos 256)
        have hB := Nat.mod_lt (x * (2 ^ 256 - c)) (Nat.two_pow_pos 256)
        have : x * c % 2 ^ 256 = 2 ^ 256 - x * (2 ^ 256 - c) % 2 ^ 256 := by
          rcases Nat.lt_or_ge (x * c % 2 ^ 256 + x * (2 ^ 256 - c) % 2 ^ 256) (2 ^ 256) with h3 | h3
          · rw [Nat.mod_eq_of_lt h3] at hsum; omega
          · have : (x * c % 2 ^ 256 + x * (2 ^ 256 - c) % 2 ^ 256) % 2 ^ 256 =
                x * c % 2 ^ 256 + x * (2 ^ 256 - c) % 2 ^ 256 - 2 ^ 256 := by
              rw [Nat.mod_eq_sub_mod h3, Nat.mod_eq_of_lt (by omega)]
            omega
        rw [this]; exact h2
    · cases h

theorem mulS_ok (ρ : Nat → Bool) (x y : Nat) (u v r : Word) (hu : WordOK ρ x u) (hv : WordOK ρ y v)
    (h : mulS u v = some r) : WordOK ρ (wmul x y) r := by
  unfold mulS at h
  unfold wmul W
  split at h
  · rename_i a b ha hb
    cases h
    rw [val_eq ρ x _ u hu ha, val_eq ρ y _ v hv hb]
    exact constW_ok ρ _ (Nat.mod_lt _ (Nat.two_pow_pos _))
  · rename_i a ha _
    rw [val_eq ρ x _ u hu ha, Nat.mul_comm]; exact mulC_ok ρ y a v r hv h
  · rename_i b _ hb
    rw [val_eq ρ y _ v hv hb]; exact mulC_ok ρ x b u r hu h
  · cases h

theorem addS_ok (ρ : Nat → Bool) (x y : Nat) (u v r : Word) (hu : WordOK ρ x u) (hv : WordOK ρ y v)
    (h : addS u v = some r) : WordOK ρ (wadd x y) r := by
  unfold addS at h
  unfold wadd W
  split at h
  · rename_i a b ha hb
    cases h
    rw [val_eq ρ x _ u hu ha, val_eq ρ y _ v hv hb]
    exact constW_ok ρ _ (Nat.mod_lt _ (Nat.two_pow_pos _))
  · split at h
    · rename_i hk
      simp only [Bool.and_eq_true] at hk
      cases h
      have e := wordBeq_eq u v hk.1
      subst e
      have := word_same ρ x y u hk.2 hu hv
      subst this
      have := wshlS_ok ρ 1 x u hu
      rwa [wshl_eq, Nat.pow_one, Nat.mul_two] at this
    · obtain ⟨h1, _⟩ := disj_word ρ x y u v r hu hv h
      rw [Nat.mod_eq_of_lt h1.1]; exact h1

end MLDSA.KS.Helper
