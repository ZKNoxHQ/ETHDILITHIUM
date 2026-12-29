/- SPDX-License-Identifier: MIT
   The two layouts of four 64-bit lanes in a word. `weave`: bit z of lane k at bit 4z + k (the layout of
   the kernels). `fieldsW`: lane k in bits 64k to 64k + 63. `dOut_fields`: the six delta swaps of the
   helper turn the first into the second. -/
import X4.RoundDef

set_option autoImplicit false

namespace X4
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Host

/-- The number below 2^n whose bits are `b`. -/
def ofBits (b : Nat → Bool) (n : Nat) : Nat := (List.range n).foldl (fun acc p => acc + (b p).toNat * 2 ^ p) 0

theorem ofBits_aux (b : Nat → Bool) (n : Nat) :
    ofBits b n < 2 ^ n ∧ ∀ p, (ofBits b n).testBit p = (decide (p < n) && b p) := by
  induction n with
  | zero => exact ⟨Nat.one_pos, fun p => by simp [ofBits]⟩
  | succ n ih =>
    obtain ⟨h1, h2⟩ := ih
    have e : ofBits b (n + 1) = 2 ^ n * (b n).toNat + ofBits b n := by
      unfold ofBits; rw [List.range_succ, List.foldl_append]
      simp only [List.foldl_cons, List.foldl_nil]
      rw [Nat.add_comm, Nat.mul_comm]
    have hb : (b n).toNat ≤ 1 := Bool.toNat_le (b n)
    constructor
    · rw [e, Nat.pow_succ]
      have := Nat.mul_le_mul_left (2 ^ n) hb
      omega
    · intro p
      rw [e, Nat.testBit_two_pow_mul_add _ h1]
      by_cases hp : p < n
      · rw [if_pos hp, h2 p]; simp [hp, Nat.lt_succ_of_lt hp]
      · rw [if_neg hp]
        by_cases hpn : p = n
        · subst hpn; rw [Nat.sub_self]; cases b p <;> simp
        · rw [Nat.testBit_lt_two_pow (Nat.lt_of_le_of_lt hb (Nat.one_lt_two_pow (by omega)))]
          simp [show ¬ p < n + 1 by omega]

theorem ofBits_lt (b : Nat → Bool) (n : Nat) : ofBits b n < 2 ^ n := (ofBits_aux b n).1
theorem ofBits_bit (b : Nat → Bool) (n p : Nat) (h : p < n) : (ofBits b n).testBit p = b p := by
  rw [(ofBits_aux b n).2 p]; simp [h]

/-- Bit z of lane k at bit 4z + k. -/
def weave (L : Nat → Nat) : Nat := ofBits (fun p => (L (p % 4)).testBit (p / 4)) 256

/-- Lane k in bits 64k to 64k + 63. -/
def fieldsW (L : Nat → Nat) : Nat := ofBits (fun p => (L (p / 64)).testBit (p % 64)) 256

theorem weave_lt (L : Nat → Nat) : weave L < 2 ^ 256 := ofBits_lt _ _
theorem fieldsW_lt (L : Nat → Nat) : fieldsW L < 2 ^ 256 := ofBits_lt _ _

theorem weave_bit (L : Nat → Nat) (z k : Nat) (hz : z < 64) (hk : k < 4) :
    (weave L).testBit (4 * z + k) = (L k).testBit z := by
  unfold weave
  rw [ofBits_bit _ _ _ (by omega), show (4 * z + k) % 4 = k by omega, show (4 * z + k) / 4 = z by omega]

theorem eq_of_bits (a b n : Nat) (ha : a < 2 ^ n) (hb : b < 2 ^ n) (h : ∀ i, i < n → a.testBit i = b.testBit i) :
    a = b := by
  apply Nat.eq_of_testBit_eq
  intro i
  by_cases hi : i < n
  · exact h i hi
  · have hp : 2 ^ n ≤ 2 ^ i := Nat.pow_le_pow_right (by decide) (by omega)
    rw [Nat.testBit_lt_two_pow (by omega), Nat.testBit_lt_two_pow (by omega)]

theorem lane4_weave (L : Nat → Nat) (k : Nat) (hk : k < 4) (hL : L k < 2 ^ 64) : lane4 (weave L) k = L k :=
  eq_of_bits _ _ 64 (lane4_lt _ _) hL (fun e he => by rw [lane4_bit _ _ _ he, weave_bit L e k he hk])

/-- A word is the weave of its lanes. -/
theorem eq_weave (w : Nat) (L : Nat → Nat) (hw : w < 2 ^ 256) (h : ∀ k, k < 4 → lane4 w k = L k) : w = weave L := by
  refine eq_of_bits _ _ 256 hw (weave_lt _) (fun p hp => ?_)
  have e : p = 4 * (p / 4) + p % 4 := by omega
  have hk : p % 4 < 4 := Nat.mod_lt _ (by decide)
  rw [e, weave_bit L _ _ (by omega) hk, ← h _ hk, lane4_bit _ _ _ (by omega)]

theorem weave_congr (L M : Nat → Nat) (h : ∀ k, k < 4 → L k = M k) : weave L = weave M := by
  refine eq_of_bits _ _ 256 (weave_lt _) (weave_lt _) (fun p hp => ?_)
  unfold weave
  rw [ofBits_bit _ _ _ hp, ofBits_bit _ _ _ hp, h _ (Nat.mod_lt _ (by decide))]

/-- Field k of a word. -/
theorem fieldsW_get (L : Nat → Nat) (k : Nat) (hk : k < 4) (hL : L k < 2 ^ 64) : fieldsW L / 2 ^ (64 * k) % 2 ^ 64 = L k := by
  refine eq_of_bits _ _ 64 (Nat.mod_lt _ (by decide)) hL (fun e he => ?_)
  rw [Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  unfold fieldsW
  rw [ofBits_bit _ _ _ (by omega), show (e + 64 * k) % 64 = e by omega, show (e + 64 * k) / 64 = k by omega]
  simp [he]

/-! Delta swaps. -/

/-- The six words computed by one delta swap of x with shift d and mask m, in the order of the code. -/
def dVals1 (d m x : Nat) : List Nat :=
  let n0 := wshr d x
  let n1 := wxor x n0
  let n2 := wand m n1
  let n3 := wshl d n2
  let n4 := wxor n3 n2
  [n0, n1, n2, n3, n4, wxor n4 x]

def dOut1 (d m x : Nat) : Nat := wxor (wxor (wshl d (wand m (wxor x (wshr d x)))) (wand m (wxor x (wshr d x)))) x

def dNodes1 (d m : Nat) (x : AV) (b : Nat) : List Nd :=
  [.shr (.c d) x, .xor x (.n b), .and (.c m) (.n (b + 1)), .shl (.c d) (.n (b + 2)), .xor (.n (b + 3)) (.n (b + 2)),
    .xor (.n (b + 4)) x]

def dVals : List (Nat × Nat) → Nat → List Nat
  | [], _ => []
  | (d, m) :: sw, x => dVals1 d m x ++ dVals sw (dOut1 d m x)

def dOut (sw : List (Nat × Nat)) (x : Nat) : Nat := sw.foldl (fun x s => dOut1 s.1 s.2 x) x

def dNodes : List (Nat × Nat) → AV → Nat → List Nd
  | [], _, _ => []
  | (d, m) :: sw, x, b => dNodes1 d m x b ++ dNodes sw (.n (b + 5)) (b + 6)

/-- Where bit i of the result of one swap comes from. -/
def sg (d m i : Nat) : Nat := if m.testBit i then i + d else if d ≤ i ∧ m.testBit (i - d) then i - d else i

/-- The swap is well formed: shift below 256, partners inside the word, no bit in two pairs. -/
def swOK (d m : Nat) : Bool := decide (d < 256) && decide (m < 2 ^ 256) && (List.range 256).all fun i =>
  !(m.testBit i) || (decide (i + d < 256) && !(decide (d ≤ i) && m.testBit (i - d)))

theorem dOut1_lt (d m x : Nat) (hx : x < 2 ^ 256) : dOut1 d m x < 2 ^ 256 :=
  wxor_lt _ _ (wxor_lt _ _ (wshl_lt _ _) (wand_lt _ _ (wxor_lt _ _ hx (wshr_lt _ _ hx)))) hx

theorem tb_wshr (d x i : Nat) (hd : d < 256) : (wshr d x).testBit i = x.testBit (i + d) := by
  unfold wshr; rw [if_pos hd, Nat.testBit_div_two_pow, Nat.add_comm]

theorem tb_wshl (d x i : Nat) (hd : d < 256) (hi : i < 256) : (wshl d x).testBit i = (decide (d ≤ i) && x.testBit (i - d)) := by
  unfold wshl
  rw [if_pos hd, W_eq, Nat.testBit_mod_two_pow, Nat.testBit_mul_two_pow]
  simp [hi]

theorem dOut1_bit (d m x i : Nat) (h : swOK d m = true) (hi : i < 256) :
    (dOut1 d m x).testBit i = x.testBit (sg d m i) := by
  simp only [swOK, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at h
  obtain ⟨⟨hd, _⟩, h⟩ := h
  have h1 := h i hi
  unfold dOut1 sg
  rw [tb_wxor, tb_wxor, tb_wshl _ _ _ hd hi, tb_wand, tb_wand, tb_wxor, tb_wxor, tb_wshr _ _ _ hd, tb_wshr _ _ _ hd]
  by_cases hm : m.testBit i = true
  · rw [if_pos hm]
    rw [hm] at h1
    simp only [Bool.not_true, Bool.false_or, Bool.and_eq_true, decide_eq_true_eq, Bool.not_eq_true'] at h1
    have h3 := h1.2
    rw [hm]
    by_cases hdi : d ≤ i
    · simp only [hdi, decide_true, Bool.true_and] at h3 ⊢
      rw [h3]; cases x.testBit i <;> cases x.testBit (i + d) <;> rfl
    · simp only [hdi, decide_false, Bool.false_and]
      cases x.testBit i <;> cases x.testBit (i + d) <;> rfl
  · rw [if_neg hm]
    have hm' : m.testBit i = false := by simpa using hm
    rw [hm']
    by_cases hdi : d ≤ i
    · rw [show i - d + d = i by omega]
      by_cases h2 : m.testBit (i - d) = true
      · rw [if_pos ⟨hdi, h2⟩, h2]
        simp only [hdi, decide_true, Bool.true_and, Bool.false_and, Bool.xor_false]
        cases x.testBit i <;> cases x.testBit (i - d) <;> rfl
      · rw [if_neg (fun h' => h2 h'.2)]
        have h2' : m.testBit (i - d) = false := by simpa using h2
        rw [h2']; simp
    · rw [if_neg (fun h' => hdi h'.1)]
      simp [hdi]

/-- Where bit i of the result of the swaps comes from. -/
def sgs (sw : List (Nat × Nat)) (i : Nat) : Nat := sw.foldr (fun s i => sg s.1 s.2 i) i

theorem sg_lt (d m i : Nat) (h : swOK d m = true) (hi : i < 256) : sg d m i < 256 := by
  simp only [swOK, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at h
  have h1 := h.2 i hi
  unfold sg
  split
  · rename_i hm; rw [hm] at h1
    simp only [Bool.not_true, Bool.false_or, Bool.and_eq_true, decide_eq_true_eq] at h1
    exact h1.1
  · split <;> omega

theorem sgs_lt (sw : List (Nat × Nat)) (h : ∀ s ∈ sw, swOK s.1 s.2 = true) (i : Nat) (hi : i < 256) : sgs sw i < 256 := by
  induction sw with
  | nil => exact hi
  | cons s sw ih => exact sg_lt _ _ _ (h s (by simp)) (ih fun t ht => h t (by simp [ht]))

theorem dOut_bit (sw : List (Nat × Nat)) : (∀ s ∈ sw, swOK s.1 s.2 = true) → ∀ x i, i < 256 →
    (dOut sw x).testBit i = x.testBit (sgs sw i) := by
  induction sw with
  | nil => intro _ x i _; rfl
  | cons s sw ih =>
    intro h x i hi
    have h' : ∀ t ∈ sw, swOK t.1 t.2 = true := fun t ht => h t (by simp [ht])
    show (dOut sw (dOut1 s.1 s.2 x)).testBit i = _
    rw [ih h' _ i hi, dOut1_bit _ _ _ _ (h s (by simp)) (sgs_lt sw h' i hi)]
    rfl

theorem dOut_lt (sw : List (Nat × Nat)) : ∀ x, x < 2 ^ 256 → dOut sw x < 2 ^ 256 := by
  induction sw with
  | nil => exact fun x hx => hx
  | cons s sw ih => exact fun x hx => ih _ (dOut1_lt _ _ _ hx)

theorem dVals_lt (sw : List (Nat × Nat)) : ∀ x, x < 2 ^ 256 → ∀ v ∈ dVals sw x, v < 2 ^ 256 := by
  induction sw with
  | nil => intro x _ v hv; cases hv
  | cons s sw ih =>
    intro x hx v hv
    rcases List.mem_append.mp hv with hv | hv
    · have a0 := wshr_lt s.1 x hx
      have a1 := wxor_lt _ _ hx a0
      have a2 := wand_lt s.2 _ a1
      have a3 := wshl_lt s.1 (wand s.2 (wxor x (wshr s.1 x)))
      have a4 := wxor_lt _ _ a3 a2
      simp only [dVals1, List.mem_cons, List.not_mem_nil, or_false] at hv
      rcases hv with rfl | rfl | rfl | rfl | rfl | rfl
      · exact a0
      · exact a1
      · exact a2
      · exact a3
      · exact a4
      · exact wxor_lt _ _ a4 hx
    · exact ih _ (dOut1_lt _ _ _ hx) v hv

theorem dVals_length (sw : List (Nat × Nat)) : ∀ x, (dVals sw x).length = 6 * sw.length := by
  induction sw with
  | nil => intro x; rfl
  | cons s sw ih => intro x; simp only [dVals, List.length_append, ih, List.length_cons]; simp [dVals1]; omega

theorem dNodes_length (sw : List (Nat × Nat)) : ∀ x b, (dNodes sw x b).length = 6 * sw.length := by
  induction sw with
  | nil => intro x b; rfl
  | cons s sw ih => intro x b; simp only [dNodes, List.length_append, ih, List.length_cons]; simp [dNodes1]; omega

theorem getD_app_ge (l R : List Nat) (n i : Nat) (h : l.length = n) : (l ++ R).getD (n + i) 0 = R.getD i 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), h, Nat.add_sub_cancel_left]

theorem sat_app (val : Nat → Nat) (b n : Nat) (l1 l2 : List Nd) (hn : l1.length = n) (h1 : Sat val b l1)
    (h2 : Sat val (b + n) l2) : Sat val b (l1 ++ l2) := by
  intro k nd hk
  by_cases h : k < l1.length
  · exact h1 k nd (by rwa [List.getElem?_append_left h] at hk)
  · rw [List.getElem?_append_right (by omega)] at hk
    have := h2 _ nd hk
    rwa [show b + n + (k - l1.length) = b + k by omega] at this

/-- The nodes of the swaps hold for their values; the last value is the result. -/
theorem sat_dNodes (val : Nat → Nat) (sw : List (Nat × Nat)) : ∀ (x : Nat) (ref : AV) (b : Nat), dn val ref = x →
    (∀ k, k < 6 * sw.length → val (b + k) = (dVals sw x).getD k 0) → Sat val b (dNodes sw ref b) := by
  induction sw with
  | nil => intro x ref b _ _ k nd hk; cases hk
  | cons s sw ih =>
    obtain ⟨d, m⟩ := s
    intro x ref b hr hv
    have g : ∀ k, k < 6 → val (b + k) = (dVals1 d m x).getD k 0 := by
      intro k hk
      rw [hv k (by simp only [List.length_cons]; omega)]
      exact getD_app (dVals1 d m x) _ k (by simpa [dVals1] using hk)
    have g0 : val b = wshr d x := g 0 (by decide)
    have g1 : val (b + 1) = wxor x (wshr d x) := g 1 (by decide)
    have g2 : val (b + 2) = wand m (wxor x (wshr d x)) := g 2 (by decide)
    have g3 : val (b + 3) = wshl d (wand m (wxor x (wshr d x))) := g 3 (by decide)
    have g4 : val (b + 4) = wxor (wshl d (wand m (wxor x (wshr d x)))) (wand m (wxor x (wshr d x))) := g 4 (by decide)
    have g5 : val (b + 5) = dOut1 d m x := g 5 (by decide)
    refine sat_app val b 6 _ _ rfl ?_ (ih (dOut1 d m x) (.n (b + 5)) (b + 6) g5 ?_)
    · intro k nd hk
      have hk6 : k < 6 := (List.getElem?_eq_some_iff.mp hk).1
      have : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 := by omega
      subst hr
      rcases this with rfl | rfl | rfl | rfl | rfl | rfl <;>
        (simp only [dNodes1, List.getElem?_cons_zero, List.getElem?_cons_succ, Option.some.injEq] at hk; subst hk
         simp only [ev, dn, Nat.add_zero, g0, g1, g2, g3, g4, g5, dOut1])
    · intro k hk
      rw [show b + 6 + k = b + (6 + k) by omega, hv _ (by simp only [List.length_cons]; omega)]
      exact getD_app_ge (dVals1 d m x) _ 6 k rfl

theorem dVals_last (sw : List (Nat × Nat)) : ∀ x, sw ≠ [] → (dVals sw x).getD (6 * sw.length - 1) 0 = dOut sw x := by
  induction sw with
  | nil => intro x h; exact absurd rfl h
  | cons s sw ih =>
    intro x _
    cases sw with
    | nil => rfl
    | cons t sw =>
      have := ih (dOut1 s.1 s.2 x) (by simp)
      show (dVals1 s.1 s.2 x ++ dVals (t :: sw) (dOut1 s.1 s.2 x)).getD _ 0 = _
      rw [show 6 * (s :: t :: sw).length - 1 = 6 + (6 * (t :: sw).length - 1) by simp only [List.length_cons]; omega,
        getD_app_ge _ _ 6 _ rfl, this]
      rfl

/-- The six swaps of the helper. -/
def deint : List (Nat × Nat) := [(3, 0xa0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a),
  (6, 0xcc00cc00cc00cc00cc00cc00cc00cc00cc00cc00cc00cc00cc00cc00cc00cc),
  (12, 0xf0f00000f0f00000f0f00000f0f00000f0f00000f0f00000f0f00000f0f0),
  (24, 0xff00ff0000000000ff00ff0000000000ff00ff0000000000ff00ff00),
  (48, 0xffff0000ffff00000000000000000000ffff0000ffff0000),
  (96, 0xffffffff00000000ffffffff00000000)]

theorem deint_ok : ∀ s ∈ deint, swOK s.1 s.2 = true := by decide +kernel
theorem deint_sg : ∀ p, p < 256 → sgs deint p = 4 * (p % 64) + p / 64 := by decide +kernel

theorem dOut_fields (w : Nat) (hw : w < 2 ^ 256) : dOut deint w = fieldsW (lane4 w) := by
  refine eq_of_bits _ _ 256 (dOut_lt _ _ hw) (fieldsW_lt _) (fun p hp => ?_)
  unfold fieldsW
  rw [dOut_bit _ deint_ok _ _ hp, deint_sg p hp, ofBits_bit _ _ _ hp, lane4_bit _ _ _ (Nat.mod_lt _ (by decide))]

end X4
