/- SPDX-License-Identifier: MIT
   L16e: **the last stage of s_inv is UseHint and w1 packing** (sring/inv.py `last`).

   For any 64 words N_v (the inputs of the extraction) and any hint mask M < 2^256, the 32 stores `lastSto` of
   L16c write at byte d < 192 the byte d of `packN 6 A`, where A_k = ((f_k xor h_k) + 1) mod 88 / 2 with f_k the
   extracted half-step index `extractLane (N (k mod 64)) (k / 64)` and h_k bit k of M. -/
import L16e.LastW
import L16c.Extract
set_option autoImplicit false

namespace L16e
open MLDSA MLDSA.KS MLDSA.KS.Evm L16c

/-! ### Small facts -/

theorem pat_length (P : Nat → Nat → Bt) : (pat P).length = 256 := by simp [pat]

theorem pat_getD (P : Nat → Nat → Bt) (b i : Nat) (hb : b < 32) (hi : i < 8) :
    (pat P).getD (8 * b + i) .z = P b i := by
  unfold pat
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
  simp only [Option.map_some, Option.getD_some]
  congr 1 <;> omega

theorem slot_le (x : Nat) : slot x ≤ 3 := by
  unfold slot
  rcases (by omega : x < 4 ∨ 4 ≤ x) with h | h
  · rcases (by omega : x = 0 ∨ x = 1 ∨ x = 2 ∨ x = 3) with rfl | rfl | rfl | rfl <;> decide
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by simp [SLOTs]; omega)]; simp

theorem coefOf_lt (g b : Nat) (hg : g < 16) (hb : isF b = true) : coefOf g b < 256 := by
  unfold isF at hb; simp only [decide_eq_true_eq] at hb
  unfold coefOf; have := slot_le ((b - 4) % 7); omega

theorem testBit_hi (x i : Nat) (hx : x < 128) (hi : 7 ≤ i) : x.testBit i = false :=
  Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (by
    have : 2 ^ 7 ≤ 2 ^ i := Nat.pow_le_pow_right (by decide) hi
    simpa using this))

theorem extractLane_le (N t : Nat) : S16a.extractLane N t ≤ 87 := by
  unfold S16a.extractLane S16a.lane S16a.B
  have h1 : (N + S16a.DELTA) % S16a.W256 / 2 ^ 56 ^ t % 2 ^ 56 < 2 ^ 56 := Nat.mod_lt _ (by decide)
  generalize (N + S16a.DELTA) % S16a.W256 / 2 ^ 56 ^ t % 2 ^ 56 = x at *
  have h2 : x / 2 ^ 7 * 2 ^ 7 ≤ x := Nat.div_mul_le_self _ _
  have h3 : x / 2 ^ 7 * 2 ^ 7 * 88 < 88 * 2 ^ 56 := by omega
  have := (Nat.div_lt_iff_lt_mul (Nat.two_pow_pos 56)).mpr h3
  omega

/-! ### Bytes -/

theorem bwN_add (f g : Nat → Nat) : ∀ n, bwN n f + bwN n g = bwN n (fun b => f b + g b) := by
  intro n; induction n with
  | zero => rfl
  | succ n ih => simp only [bwN]; rw [← ih, Nat.add_mul]; omega

theorem bw_add (f g : Nat → Nat) : bw f + bw g = bw (fun b => f b + g b) := bwN_add f g 32

theorem bwN_mul (c : Nat) (f : Nat → Nat) : ∀ n, c * bwN n f = bwN n (fun b => c * f b) := by
  intro n; induction n with
  | zero => simp [bwN]
  | succ n ih => simp only [bwN]; rw [Nat.mul_add, ih, Nat.mul_assoc]

theorem bw_mul (c : Nat) (f : Nat → Nat) : c * bw f = bw (fun b => c * f b) := bwN_mul c f 32

theorem bwN_congr (f g : Nat → Nat) : ∀ n, (∀ b, b < n → f b = g b) → bwN n f = bwN n g := by
  intro n; induction n with
  | zero => intro _; rfl
  | succ n ih => intro h; simp only [bwN]; rw [ih (fun b hb => h b (by omega)), h n (by omega)]

theorem bw_congr (f g : Nat → Nat) (h : ∀ b, b < 32 → f b = g b) : bw f = bw g := bwN_congr f g 32 h

theorem bwN_le (f g : Nat → Nat) (h : ∀ b, g b ≤ f b) : ∀ n, bwN n g ≤ bwN n f := by
  intro n; induction n with
  | zero => exact Nat.le_refl _
  | succ n ih => simp only [bwN]; exact Nat.add_le_add ih (Nat.mul_le_mul_right _ (h n))

theorem bw_le (f g : Nat → Nat) (h : ∀ b, g b ≤ f b) : bw g ≤ bw f := bwN_le f g h 32

theorem bw_sub (f g : Nat → Nat) (h : ∀ b, g b ≤ f b) : bw f - bw g = bw (fun b => f b - g b) := by
  have e := bw_add (fun b => f b - g b) g
  rw [bw_congr (fun b => f b - g b + g b) f (fun b _ => by have := h b; omega)] at e
  omega

theorem bw_xor (f g : Nat → Nat) (hf : ∀ b, f b < 256) (hg : ∀ b, g b < 256) :
    bw f ^^^ bw g = bw (fun b => f b ^^^ g b) := by
  have hfg : ∀ b, f b ^^^ g b < 256 := fun b => Nat.xor_lt_two_pow (n := 8) (hf b) (hg b)
  apply Nat.eq_of_testBit_eq
  intro n
  rw [Nat.testBit_xor]
  by_cases hn : n < 256
  · have e : n = 8 * (n / 8) + n % 8 := by omega
    rw [e, bw_testBit f hf _ _ (by omega) (by omega), bw_testBit g hg _ _ (by omega) (by omega),
      bw_testBit _ hfg _ _ (by omega) (by omega), Nat.testBit_xor]
  · have hl : ∀ h : Nat → Nat, (∀ b, h b < 256) → (bw h).testBit n = false := fun h hh =>
      Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (bw_lt h hh) (Nat.pow_le_pow_right (by decide) (by omega)))
    rw [hl f hf, hl g hg, hl _ hfg]; rfl

theorem bw_and_shr7 (l f : Nat → Nat) (hl : ∀ b, l b ≤ 1) (hf : ∀ b, f b < 256) :
    bw l &&& bw f / 2 ^ 7 = bw (fun b => l b * (f b / 128 % 2)) := by
  have hl' : ∀ b, l b < 256 := fun b => by have := hl b; omega
  have hr : ∀ b, l b * (f b / 128 % 2) < 256 := fun b => by
    have := hl b; have : f b / 128 % 2 ≤ 1 := by omega
    have : l b * (f b / 128 % 2) ≤ 1 * 1 := Nat.mul_le_mul (by omega) this
    omega
  apply Nat.eq_of_testBit_eq
  intro n
  rw [Nat.testBit_and, Nat.testBit_div_two_pow]
  by_cases hn : n < 256
  · have e : n = 8 * (n / 8) + n % 8 := by omega
    rw [e, bw_testBit l hl' _ _ (by omega) (by omega), bw_testBit _ hr _ _ (by omega) (by omega)]
    generalize hb : n / 8 = b
    generalize hi : n % 8 = i
    have hi8 : i < 8 := by omega
    have hb32 : b < 32 := by omega
    rcases (by have := hl b; omega : l b = 0 ∨ l b = 1) with h0 | h1
    · rw [h0]; simp
    · rw [h1, Nat.one_mul]
      by_cases hi0 : i = 0
      · subst hi0
        rw [show 8 * b + 0 + 7 = 8 * b + 7 by omega, bw_testBit f hf b 7 hb32 (by decide)]
        simp only [Nat.testBit_zero, Nat.testBit_eq_decide_div_mod_eq]
        simp
      · have h1t : (1 : Nat).testBit i = false := testBit_one_ne i hi0
        rw [h1t, Bool.false_and]
        exact (testBit_small _ i (by omega) hi0).symm
  · have hl2 : ∀ h : Nat → Nat, (∀ b, h b < 256) → (bw h).testBit n = false := fun h hh =>
      Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (bw_lt h hh) (Nat.pow_le_pow_right (by decide) (by omega)))
    rw [hl2 l hl', hl2 _ hr]; rfl
where
  testBit_one_ne (i : Nat) (hi : i ≠ 0) : (1 : Nat).testBit i = false := by
    rcases i with _ | i
    · exact absurd rfl hi
    · rw [Nat.testBit_succ]; simp
  testBit_small (x i : Nat) (hx : x ≤ 1) (hi : i ≠ 0) : x.testBit i = false := by
    rcases i with _ | i
    · exact absurd rfl hi
    · rw [Nat.testBit_succ, show x / 2 = 0 by omega]; simp

/-! ### The extracted words -/

def eB (L : Nat → Nat) (s b : Nat) : Nat := if isE s b then L ((b - 7 - s) / 7) else 0

theorem bwN_single (c x : Nat) : ∀ n, bwN n (fun b => if b = c then x else 0) = if c < n then x * 256 ^ c else 0 := by
  intro n; induction n with
  | zero => simp [bwN]
  | succ n ih =>
    show bwN n _ + (if n = c then x else 0) * 256 ^ n = _
    rw [ih]
    by_cases h : c = n
    · subst h; simp
    · rw [if_neg (Ne.symm h), Nat.zero_mul, Nat.add_zero]
      by_cases h2 : c < n
      · rw [if_pos h2, if_pos (by omega)]
      · rw [if_neg h2, if_neg (by omega)]

theorem bw_single (c x : Nat) (hc : c < 32) : bw (fun b => if b = c then x else 0) = x * 256 ^ c := by
  unfold bw; rw [bwN_single, if_pos hc]

theorem eB_split (L : Nat → Nat) (s : Nat) (hs : s < 4) :
    bw (eB L s) = L 0 * 256 ^ (7 + s) + L 1 * 256 ^ (14 + s) + L 2 * 256 ^ (21 + s) + L 3 * 256 ^ (28 + s) := by
  have e : bw (eB L s) = bw (fun b => (if b = 7 + s then L 0 else 0) + (if b = 14 + s then L 1 else 0) +
      (if b = 21 + s then L 2 else 0) + (if b = 28 + s then L 3 else 0)) := by
    apply bw_congr
    intro b _
    unfold eB isE
    by_cases h0 : b = 7 + s
    · subst h0; simp
    by_cases h1 : b = 14 + s
    · subst h1; simp [show (14 + s - 7 - s) / 7 = 1 by omega, show (14 + s - 7 - s) % 7 = 0 by omega]
    by_cases h2 : b = 21 + s
    · subst h2; simp [show (21 + s - 7 - s) / 7 = 2 by omega, show (21 + s - 7 - s) % 7 = 0 by omega]
    by_cases h3 : b = 28 + s
    · subst h3; simp [show (28 + s - 7 - s) / 7 = 3 by omega, show (28 + s - 7 - s) % 7 = 0 by omega]
    rw [if_neg h0, if_neg h1, if_neg h2, if_neg h3]
    have : ¬ (7 + s ≤ b ∧ (b - 7 - s) % 7 = 0 ∧ (b - 7 - s) / 7 < 4) := by omega
    simp [this]
  rw [e, ← bw_add, ← bw_add, ← bw_add, bw_single _ _ (by omega), bw_single _ _ (by omega),
    bw_single _ _ (by omega), bw_single _ _ (by omega)]

theorem ext_bw (L : Nat → Nat) (s : Nat) (hs : s < 4) :
    (0 + 72057594037927936 * (L 0 + 72057594037927936 * (L 1 + 72057594037927936 * (L 2 +
      72057594037927936 * L 3)))) * 2 ^ (8 * s) = bw (eB L s) := by
  rw [eB_split L s hs]
  rcases (by omega : s = 0 ∨ s = 1 ∨ s = 2 ∨ s = 3) with rfl | rfl | rfl | rfl <;>
    simp only [Nat.reducePow, Nat.reduceMul, Nat.reduceAdd] <;> omega

/-- Values: f_k (the extracted half-step index of coefficient k), and the environment of the first stage. -/
def val (N : Nat → Nat) (k : Nat) : Nat := S16a.extractLane (N (k % 64)) (k / 64)

def env1 (N : Nat → Nat) (M : Nat) (a : Nat) : Bool :=
  if a < 4096 then (val N (a / 8)).testBit (a % 8) else M.testBit (a - 4096)

theorem slotOf_lt (v : Nat) : slotOf v < 4 := by
  unfold slotOf; have := slot_le (v % 4); unfold slot at this; omega

theorem rep_E (N : Nat → Nat) (M v : Nat) (hv : v < 64) :
    Rep (env1 N M) (eW v) (extWord (N v) (slotOf v)) := by
  rw [extWord_lanes _ _ (slotOf_lt v)]
  rw [ext_bw (fun t => S16a.extractLane (N v) t) _ (slotOf_lt v)]
  apply bw_rep _ _ (pat_length _)
  · intro b; unfold eB; dsimp only; split
    · have := extractLane_le (N v) ((b - 7 - slotOf v) / 7); omega
    · omega
  · intro b i hb hi
    try unfold eW
    rw [pat_getD _ b i hb hi]
    unfold eB
    by_cases hE : isE (slotOf v) b = true
    · have hE' := hE
      unfold isE at hE'; simp only [decide_eq_true_eq] at hE'
      by_cases hi7 : i < 7
      · simp only [hE, hi7, decide_true, Bool.and_self, ite_true, Bt.ok]
        unfold env1
        rw [if_pos (by omega), show (8 * (v + 64 * ((b - 7 - slotOf v) / 7)) + i) / 8 = v + 64 * ((b - 7 - slotOf v) / 7)
          by omega, show (8 * (v + 64 * ((b - 7 - slotOf v) / 7)) + i) % 8 = i by omega]
        unfold val
        rw [show (v + 64 * ((b - 7 - slotOf v) / 7)) % 64 = v by omega,
          show (v + 64 * ((b - 7 - slotOf v) / 7)) / 64 = (b - 7 - slotOf v) / 7 by omega]
      · simp only [hE, hi7, decide_false, Bool.and_false, ite_true, Bool.false_eq_true, ite_false, Bt.ok]
        exact testBit_hi _ _ (by have := extractLane_le (N v) ((b - 7 - slotOf v) / 7); omega) (by omega)
    · simp only [hE, Bool.false_and, Bool.false_eq_true, ite_false, Bt.ok]
      simp

/-! ### G and H -/

theorem chk_G (g : Nat) (hg : g < 16) : GW g = gW g := by
  have := List.all_eq_true.mp chkG_ok g (List.mem_range.mpr hg)
  simpa using this

theorem chk_H (g : Nat) (hg : g < 16) : HW g = hW g := by
  have := List.all_eq_true.mp chkH_ok g (List.mem_range.mpr hg)
  simpa using this

def Gv (Ef : Nat → Nat) (g : Nat) : Nat := wshr 24 (wadd (wadd (wadd (Ef (4 * g)) (Ef (4 * g + 1))) (Ef (4 * g + 2))) (Ef (4 * g + 3)))
def srcV (M g : Nat) : Nat := if g = 0 then M else wshr (4 * g) M
def Hv (M g : Nat) : Nat := wand (rv 14) (wmul SPREADc (wand (rv 13) (wmul R1c (wand (rv 12) (srcV M g)))))

def gB (N : Nat → Nat) (g b : Nat) : Nat := if isF b then val N (coefOf g b) else 0
def hB (M g b : Nat) : Nat := if isF b then (M.testBit (coefOf g b)).toNat else 0

theorem val_le (N : Nat → Nat) (k : Nat) : val N k ≤ 87 := extractLane_le _ _

theorem G_bw (N : Nat → Nat) (M g : Nat) (hg : g < 16) :
    Gv (fun v => extWord (N v) (slotOf v)) g = bw (gB N g) := by
  have R : Rep (env1 N M) (GW g) (Gv (fun v => extWord (N v) (slotOf v)) g) :=
    rep_shr _ 24 (by decide) _ _ (rep_add _ _ _ _ _ (rep_add _ _ _ _ _ (rep_add _ _ _ _ _
      (rep_E N M _ (by omega)) (rep_E N M _ (by omega))) (rep_E N M _ (by omega))) (rep_E N M _ (by omega)))
  rw [chk_G g hg] at R
  apply rep_bw _ _ _ R
  · intro b; unfold gB; split
    · have := val_le N (coefOf g b); omega
    · omega
  · intro b i hb hi
    unfold gW
    rw [pat_getD _ b i hb hi]
    unfold gB
    by_cases hF : isF b = true
    · have hk := coefOf_lt g b hg hF
      by_cases hi7 : i < 7
      · simp only [hF, hi7, decide_true, Bool.and_self, ite_true, Bt.ok]
        refine ⟨by simp, ?_⟩
        unfold env1
        rw [if_pos (by omega), show (8 * coefOf g b + i) / 8 = coefOf g b by omega,
          show (8 * coefOf g b + i) % 8 = i by omega]
      · simp only [hF, hi7, decide_false, Bool.and_false, Bool.false_eq_true, ite_false, ite_true, Bt.ok]
        refine ⟨by simp, ?_⟩
        exact testBit_hi _ _ (by have := val_le N (coefOf g b); omega) (by omega)
    · simp only [hF, Bool.false_and, Bool.false_eq_true, ite_false, Bt.ok]
      exact ⟨by simp, by simp⟩

theorem rep_idM (N : Nat → Nat) (M : Nat) (hM : M < 2 ^ 256) : Rep (env1 N M) idM M := by
  refine ⟨by simp [idM], hM, fun p => ?_⟩
  by_cases hp : p < 256
  · unfold idM
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]
    simp only [Option.map_some, Option.getD_some, Bt.ok]
    unfold env1
    rw [if_neg (by omega), show 4096 + p - 4096 = p by omega]
  · rw [getD_ge _ _ (by simp [idM]; omega)]
    exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hM (Nat.pow_le_pow_right (by decide) (by omega)))

theorem H_bw (N : Nat → Nat) (M g : Nat) (hg : g < 16) (hM : M < 2 ^ 256) : Hv M g = bw (hB M g) := by
  have Rs : Rep (env1 N M) (srcW g) (srcV M g) := by
    unfold srcW srcV
    split
    · exact rep_idM N M hM
    · exact rep_shr _ _ (by omega) _ _ (rep_idM N M hM)
  have R : Rep (env1 N M) (HW g) (Hv M g) :=
    rep_and _ _ _ _ (rep_mul _ _ (by decide) _ _ (rep_and _ _ _ _ (rep_mul _ _ (by decide) _ _
      (rep_and _ _ _ _ Rs))))
  rw [chk_H g hg] at R
  apply rep_bw _ _ _ R
  · intro b; unfold hB; split
    · cases M.testBit (coefOf g b) <;> decide
    · omega
  · intro b i hb hi
    unfold hW
    rw [pat_getD _ b i hb hi]
    unfold hB
    by_cases hF : isF b = true
    · have hk := coefOf_lt g b hg hF
      by_cases hi0 : i = 0
      · subst hi0
        simp only [hF, decide_true, Bool.and_self, ite_true, Bt.ok]
        refine ⟨by simp, ?_⟩
        unfold env1
        rw [if_neg (by omega), show 4096 + coefOf g b - 4096 = coefOf g b by omega]
        cases M.testBit (coefOf g b) <;> rfl
      · simp only [hF, hi0, decide_false, Bool.and_false, Bool.false_eq_true, ite_false, ite_true, Bt.ok]
        refine ⟨by simp, ?_⟩
        rcases i with _ | i
        · exact absurd rfl hi0
        · rw [Nat.testBit_succ]; cases M.testBit (coefOf g b) <;> simp
    · simp only [hF, Bool.false_and, Bool.false_eq_true, ite_false, Bt.ok]
      exact ⟨by simp, by simp⟩

/-! ### The arithmetic of the bytes: X = (G xor H) + 1, reduced mod 88 -/

def lsb (b : Nat) : Nat := if isF b then 1 else 0

theorem rv14_eq : rv 14 = bw lsb := by decide +kernel
theorem rv15_eq : rv 15 = bw (fun b => 40 * lsb b) := by decide +kernel

theorem wxor_eq (a b : Nat) : wxor a b = a ^^^ b := rfl
theorem wand_eq (a b : Nat) : wand a b = a &&& b := rfl
theorem wshr7 (x : Nat) : wshr 7 x = x / 2 ^ 7 := by unfold wshr; rw [if_pos (by decide)]
theorem wmul_bw (c : Nat) (f : Nat → Nat) (h : ∀ b, c * f b < 256) : wmul c (bw f) = bw (fun b => c * f b) := by
  unfold wmul W; rw [bw_mul, Nat.mod_eq_of_lt (bw_lt _ h)]

def Xcv (G H : Nat) : Nat :=
  wsub (wadd (rv 14) (wxor G H)) (wmul 88 (wand (rv 14) (wshr 7 (wadd (rv 15) (wadd (rv 14) (wxor G H))))))

theorem byte_ok : ∀ a, a < 88 → ∀ h, h < 2 →
    (a ^^^ h) ≤ 87 ∧ 88 * (1 * ((40 + (1 + (a ^^^ h))) / 128 % 2)) ≤ 1 + (a ^^^ h) ∧
    1 + (a ^^^ h) - 88 * (1 * ((40 + (1 + (a ^^^ h))) / 128 % 2)) = ((a ^^^ h) + 1) % 88 := by decide

theorem wadd_bw (f g : Nat → Nat) (h : ∀ b, f b + g b < 256) : wadd (bw f) (bw g) = bw (fun b => f b + g b) := by
  unfold wadd W; rw [bw_add, Nat.mod_eq_of_lt (bw_lt _ h)]

theorem wsub_le (a b : Nat) (hb : b ≤ a) (ha : a < W) : wsub a b = a - b := by
  unfold wsub; unfold W at *; rw [Nat.mod_eq_of_lt (by omega : b < 2 ^ 256)]; omega

theorem arith (gf hf : Nat → Nat) (hg : ∀ b, gf b ≤ 87) (hgz : ∀ b, isF b = false → gf b = 0)
    (hh : ∀ b, hf b ≤ 1) (hhz : ∀ b, isF b = false → hf b = 0) :
    Xcv (bw gf) (bw hf) = bw (fun b => if isF b then ((gf b ^^^ hf b) + 1) % 88 else 0) := by
  have hl : ∀ b, lsb b ≤ 1 := fun b => by unfold lsb; split <;> omega
  have hx : ∀ b, (gf b ^^^ hf b) ≤ 87 := fun b => (byte_ok _ (by have := hg b; omega) _ (by have := hh b; omega)).1
  unfold Xcv
  rewrite [wxor_eq,
    bw_xor gf hf (fun b => by have := hg b; omega) (fun b => by have := hh b; omega), rv14_eq, rv15_eq]
  rewrite [wadd_bw _ _ (fun b => by have := hl b; have := hx b; omega)]
  rewrite [wadd_bw _ _ (fun b => by have := hl b; have := hx b; omega)]
  rewrite [wshr7, wand_eq]
  rewrite [bw_and_shr7 _ _ hl (fun b => by have := hl b; have := hx b; omega)]
  have ht : ∀ b, lsb b * ((40 * lsb b + (lsb b + (gf b ^^^ hf b))) / 128 % 2) ≤ 1 := fun b => by
    have := hl b
    have : (40 * lsb b + (lsb b + (gf b ^^^ hf b))) / 128 % 2 ≤ 1 := by omega
    have : lsb b * ((40 * lsb b + (lsb b + (gf b ^^^ hf b))) / 128 % 2) ≤ 1 * 1 := Nat.mul_le_mul (by omega) this
    omega
  have hm := wmul_bw 88 (fun b => lsb b * ((40 * lsb b + (lsb b + (gf b ^^^ hf b))) / 128 % 2))
    (fun b => by have := ht b; omega)
  rewrite [hm]
  have hpt : ∀ b, 88 * (lsb b * ((40 * lsb b + (lsb b + (gf b ^^^ hf b))) / 128 % 2)) ≤ lsb b + (gf b ^^^ hf b) := by
    intro b; unfold lsb; split
    · exact (byte_ok _ (by have := hg b; omega) _ (by have := hh b; omega)).2.1
    · simp
  have hle := bw_le _ _ hpt
  rewrite [wsub_le _ _ hle (bw_lt _ (fun b => by have := hl b; have := hx b; omega)), bw_sub _ _ hpt]
  apply bw_congr
  intro b _
  unfold lsb
  by_cases hF : isF b = true
  · simp only [hF, ite_true]
    exact (byte_ok _ (by have := hg b; omega) _ (by have := hh b; omega)).2.2
  · have hF' : isF b = false := by simpa using hF
    simp only [hF', Bool.false_eq_true, ite_false, hgz b hF', hhz b hF']
    decide

/-! ### The packing -/

/-- The corrected field of coefficient k: ((f_k xor h_k) + 1) mod 88 (twice UseHint, plus the parity bit). -/
def yv (N : Nat → Nat) (M k : Nat) : Nat := ((val N k ^^^ (M.testBit k).toNat) + 1) % 88

def env2 (N : Nat → Nat) (M a : Nat) : Bool := (yv N M (a / 8)).testBit (a % 8)

def Vv (Xc : Nat) : Nat :=
  wand (rv 16) (wadd (wadd (wmul (PMULTs.getD 0 0) (wand (rv 21) Xc)) (wmul (PMULTs.getD 1 0) (wand (rv 22) Xc)))
    (wmul (PMULTs.getD 2 0) (wand (rv 23) Xc)))

def grpV (Ef : Nat → Nat) (M g : Nat) : Nat := Vv (Xcv (Gv Ef g) (Hv M g))
def VPv (Ef : Nat → Nat) (M p : Nat) : Nat := wadd (grpV Ef M (2 * p)) (wshr 24 (grpV Ef M (2 * p + 1)))
def Sv (Ef : Nat → Nat) (M n : Nat) : Nat :=
  if n / 8 < 3 then wshl (168 - 56 * (n / 8)) (VPv Ef M (n % 8)) else VPv Ef M (n % 8)

theorem Xc_bw (N : Nat → Nat) (M g : Nat) (hg : g < 16) (hM : M < 2 ^ 256) :
    Xcv (Gv (fun v => extWord (N v) (slotOf v)) g) (Hv M g) =
      bw (fun b => if isF b then yv N M (coefOf g b) else 0) := by
  rw [G_bw N M g hg, H_bw N M g hg hM]
  rw [arith (gB N g) (hB M g) (fun b => by unfold gB; split <;> simp [val_le])
    (fun b hb => by unfold gB; simp [hb]) (fun b => by unfold hB; split <;> (try cases M.testBit (coefOf g b)) <;> decide)
    (fun b hb => by unfold hB; simp [hb])]
  apply bw_congr
  intro b _
  unfold gB hB yv
  split <;> rfl

theorem yv_lt (N : Nat → Nat) (M k : Nat) : yv N M k < 88 := Nat.mod_lt _ (by decide)

theorem rep_Xc (N : Nat → Nat) (M g : Nat) (hg : g < 16) (hM : M < 2 ^ 256) :
    Rep (env2 N M) (gW g) (Xcv (Gv (fun v => extWord (N v) (slotOf v)) g) (Hv M g)) := by
  rw [Xc_bw N M g hg hM]
  apply bw_rep _ _ (pat_length _)
  · intro b; split
    · have := yv_lt N M (coefOf g b); omega
    · omega
  · intro b i hb hi
    try unfold gW
    rw [pat_getD _ b i hb hi]
    by_cases hF : isF b = true
    · by_cases hi7 : i < 7
      · simp only [hF, hi7, decide_true, Bool.and_self, ite_true, Bt.ok]
        unfold env2
        rw [show (8 * coefOf g b + i) / 8 = coefOf g b by omega, show (8 * coefOf g b + i) % 8 = i by omega]
      · simp only [hF, hi7, decide_false, Bool.and_false, Bool.false_eq_true, ite_false, ite_true, Bt.ok]
        exact testBit_hi _ _ (by have := yv_lt N M (coefOf g b); omega) (by omega)
    · simp only [hF, Bool.false_and, Bool.false_eq_true, ite_false, Bt.ok]
      simp

theorem rep_V (env : Nat → Bool) (g : Nat) (x : Nat) (h : Rep env (gW g) x) : Rep env (VW g) (Vv x) :=
  rep_and _ _ _ _ (rep_add _ _ _ _ _ (rep_add _ _ _ _ _
    (rep_mul _ _ (by decide) _ _ (rep_and _ _ _ _ h)) (rep_mul _ _ (by decide) _ _ (rep_and _ _ _ _ h)))
    (rep_mul _ _ (by decide) _ _ (rep_and _ _ _ _ h)))

theorem rep_S (N : Nat → Nat) (M n : Nat) (hn : n < 32) (hM : M < 2 ^ 256) :
    Rep (env2 N M) (SW n) (Sv (fun v => extWord (N v) (slotOf v)) M n) := by
  have hVP : ∀ p, p < 8 → Rep (env2 N M) (VPW p) (VPv (fun v => extWord (N v) (slotOf v)) M p) := fun p hp =>
    rep_add _ _ _ _ _ (rep_V _ _ _ (rep_Xc N M _ (by omega) hM))
      (rep_shr _ 24 (by decide) _ _ (rep_V _ _ _ (rep_Xc N M _ (by omega) hM)))
  unfold SW Sv
  split
  · exact rep_shl _ _ _ _ (hVP _ (by omega))
  · exact hVP _ (by omega)

/-! ### The stores -/

theorem grpE_eval (Ef : Nat → Nat) (M g : Nat) :
    (grpE (fun v => .k (Ef v)) (.k M) g).eval V0 = grpV Ef M g := by
  unfold grpE
  simp only [Ex.eval, addE, subE]
  repeat rewrite [binop_16]
  repeat rewrite [binop_1]
  repeat rewrite [binop_2]
  repeat rewrite [binop_3]
  repeat rewrite [binop_18]
  repeat rewrite [binop_1c]
  rewrite [show (21 : Nat) + 0 = 21 from rfl, show (21 : Nat) + 1 = 22 from rfl, show (21 : Nat) + 2 = 23 from rfl]
  unfold grpV Vv Xcv Gv Hv srcV
  by_cases h : g = 0
  · rewrite [if_pos h, if_pos h]
    exact rfl
  · rewrite [if_neg h, if_neg h]
    repeat rewrite [binop_1c]
    exact rfl

theorem vpE_eval (Ef : Nat → Nat) (M p : Nat) : (vpE (fun v => .k (Ef v)) (.k M) p).eval V0 = VPv Ef M p := by
  unfold vpE addE VPv
  simp only [Ex.eval, binop_1, binop_1c, grpE_eval]

theorem flatMap_range (F : Nat → Nat → Nat × Ex) (b : Nat) (hb : 0 < b) : ∀ a,
    (List.range a).flatMap (fun k => (List.range b).map (fun p => F k p)) =
      (List.range (a * b)).map (fun n => F (n / b) (n % b)) := by
  intro a
  induction a with
  | zero => simp
  | succ a ih =>
    rw [List.range_succ, List.flatMap_append, ih, Nat.succ_mul, List.range_add, List.map_append, List.map_map]
    simp only [List.flatMap_cons, List.flatMap_nil, List.append_nil]
    congr 1
    apply List.map_congr_left
    intro p hp
    have := List.mem_range.mp hp
    simp only [Function.comp]
    rw [show (a * b + p) / b = a by
          rw [Nat.add_comm, Nat.add_mul_div_right _ _ hb, Nat.div_eq_of_lt this, Nat.zero_add],
        show (a * b + p) % b = p by rw [Nat.add_comm, Nat.add_mul_mod_self_right, Nat.mod_eq_of_lt this]]

theorem lastSto_eq (Ef : Nat → Nat) (M : Nat) :
    lastSto Ef M = (List.range 32).map fun n => (6 * n, Sv Ef M n) := by
  unfold lastSto stoE
  rw [flatMap_range _ 8 (by decide) 4, List.map_map]
  apply List.map_congr_left
  intro n hn
  have := List.mem_range.mp hn
  simp only [Function.comp]
  congr 1
  · omega
  · unfold Sv
    by_cases h : n / 8 < 3
    · simp only [h, if_true, Ex.eval, binop_1b, vpE_eval]
    · simp only [h, if_false, vpE_eval]

theorem mstoreAll_six (m : Nat → Nat) (S : Nat → Nat) : ∀ n d, d < 6 * n →
    mstoreAll m ((List.range n).map fun k => (6 * k, S k)) d = S (d / 6) / 256 ^ (6 * (d / 6) + 31 - d) % 256 := by
  intro n
  induction n with
  | zero => intro d hd; omega
  | succ n ih =>
    intro d hd
    rw [List.range_succ, List.map_append, mstoreAll_append]
    simp only [List.map_cons, List.map_nil]
    rw [mstoreAll_cons]
    simp only [mstoreAll, List.foldl_nil]
    unfold mstore
    by_cases h : 6 * n ≤ d
    · rw [if_pos ⟨h, by omega⟩, show d / 6 = n by omega]
    · rw [if_neg (by omega)]
      exact ih d (by omega)

/-! ### Bits of the output -/

theorem byte_testBit (x k i : Nat) : (x / 256 ^ k % 256).testBit i = (decide (i < 8) && x.testBit (8 * k + i)) := by
  rw [show (256 : Nat) = 2 ^ 8 by rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow,
    Nat.add_comm i]

theorem packN_testBit (L : List Nat) : ∀ k r, r < 6 → (packN 6 L).testBit (6 * k + r) = (L.getD k 0 % 64).testBit r := by
  induction L with
  | nil => intro k r _; simp [packN]
  | cons x xs ih =>
    intro k r hr
    have e : packN 6 (x :: xs) = 2 ^ 6 * packN 6 xs + x % 2 ^ 6 := by
      show x % 2 ^ 6 + 2 ^ 6 * packN 6 xs = _; omega
    rw [e, Nat.testBit_two_pow_mul_add _ (Nat.mod_lt _ (by decide))]
    rcases k with _ | k
    · rw [if_pos (by omega)]; simp
    · rw [if_neg (by omega), show 6 * (k + 1) + r - 6 = 6 * k + r by omega, ih k r hr]; simp

theorem chk_store (n e i : Nat) (hn : n < 32) (he : e < 6) (hi : i < 8) :
    (SW n).getD (8 * (31 - e) + i) .z = .a (8 * ((8 * (6 * n + e) + i) / 6) + (8 * (6 * n + e) + i) % 6 + 1) := by
  have h1 := List.all_eq_true.mp chkS_ok n (List.mem_range.mpr hn)
  unfold chkStore at h1
  have h2 := List.all_eq_true.mp h1 e (List.mem_range.mpr he)
  have h3 := List.all_eq_true.mp h2 i (List.mem_range.mpr hi)
  simpa using h3

/-- **The last stage of s_inv** (sring/inv.py `last`): byte d < 192 of the memory after the 32 stores of
    `lastSto` is byte d of `packN 6 A`, A_k = yv k / 2 = ((f_k xor h_k) + 1) mod 88 / 2. -/
theorem last_bytes (N : Nat → Nat) (M : Nat) (hM : M < 2 ^ 256) (m : Nat → Nat) (d : Nat) (hd : d < 192) :
    mstoreAll m (lastSto (fun v => extWord (N v) (slotOf v)) M) d =
      packN 6 ((List.range 256).map fun k => yv N M k / 2) / 2 ^ (8 * d) % 256 := by
  rewrite [lastSto_eq, mstoreAll_six _ _ 32 d (by omega)]
  rewrite [show (2 : Nat) ^ (8 * d) = 256 ^ d by rw [Nat.pow_mul]]
  apply Nat.eq_of_testBit_eq
  intro i
  rewrite [byte_testBit, byte_testBit]
  by_cases hi : i < 8
  · rewrite [decide_eq_true hi, Bool.true_and, Bool.true_and]
    have R := (rep_S N M (d / 6) (by omega) hM).2.2 (8 * (6 * (d / 6) + 31 - d) + i)
    rewrite [show 6 * (d / 6) + 31 - d = 31 - d % 6 by omega, chk_store (d / 6) (d % 6) i (by omega) (by omega) hi,
      show 6 * (d / 6) + d % 6 = d by omega] at R
    simp only [Bt.ok] at R
    rewrite [show 6 * (d / 6) + 31 - d = 31 - d % 6 by omega, R]
    have hkr : 8 * d + i = 6 * ((8 * d + i) / 6) + (8 * d + i) % 6 := by omega
    have hk256 : (8 * d + i) / 6 < 256 := by omega
    have hr6 : (8 * d + i) % 6 < 6 := Nat.mod_lt _ (by decide)
    generalize (8 * d + i) / 6 = k at *
    generalize (8 * d + i) % 6 = r at *
    rewrite [hkr, packN_testBit _ k r hr6]
    unfold env2
    rewrite [show (8 * k + r + 1) / 8 = k by omega, show (8 * k + r + 1) % 8 = r + 1 by omega]
    rewrite [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hk256]
    rewrite [Option.map_some, Option.getD_some]
    rewrite [Nat.mod_eq_of_lt (by have := yv_lt N M k; omega), Nat.testBit_succ]
    exact rfl
  · rewrite [decide_eq_false hi, Bool.false_and, Bool.false_and]
    exact rfl

end L16e
