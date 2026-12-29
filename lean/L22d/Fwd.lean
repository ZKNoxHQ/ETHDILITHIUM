/- SPDX-License-Identifier: MIT
   L22d: the forward NTT `nttFwMontPackedDotTb` (L21d's `fwOut`) is the lane split of Noble's NTT(f mod q).

   * `col_sound`: one column of the first pass (program `p1`, checked by `chk1`): the eight stored words are
     the packed coefficients `gtab 3` (three stages) of their inputs, lanes in the row intervals;
   * `oct_sound`: one octet of the second pass (program `p2`, checked by `chk2`): the sixteen stored words are
     the dot products, with the keys `kK`, `kU` of `_TW_DOT`, of words that are `gtab 6` (six stages);
   * the memory: which words each piece reads and keeps (L21d's frames, L22d/Link.lean);
   * the last two stages: the key weights (`kapOK`) make the dot products Noble's `fy0 .. fy3` (`FwdSpec`),
     hence `forward_split`; `ntt_residue_eq` moves from f to f mod q.

   **`arith_fwd (E) : FwOK E`.** -/
import L22d.Chk
import L22d.Link
import L22d.Tab
import L6e.Ntt
set_option autoImplicit false

namespace L22d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Inv MLDSA.KS.Fwd L6e L19f L21d

/-! ## The abstract runs, per column and per octet -/

/-- A word whose four lanes lie in [lo, hi] and are, modulo q, the packed vector G applied to the inputs. -/
def PW (x : Nat → Nat → Int) (lo hi : Int) (G : Nat) (w : Nat) : Prop :=
  ∃ e : Nat → Int, w = ipk (e 0) (e 1) (e 2) (e 3) ∧
    ∀ i, i < 4 → lo ≤ e i ∧ e i ≤ hi ∧ e i % 8380417 = evP 64 G (x i) % 8380417

theorem chk1_all (k : Nat) (hk : k < 8) : chk1 k = true := by
  match k, hk with
  | 0, _ => exact chk1_0
  | 1, _ => exact chk1_1
  | 2, _ => exact chk1_2
  | 3, _ => exact chk1_3
  | 4, _ => exact chk1_4
  | 5, _ => exact chk1_5
  | 6, _ => exact chk1_6
  | 7, _ => exact chk1_7

theorem chk2_all (k : Nat) (hk : k < 8) : chk2 k = true := by
  match k, hk with
  | 0, _ => exact chk2_0
  | 1, _ => exact chk2_1
  | 2, _ => exact chk2_2
  | 3, _ => exact chk2_3
  | 4, _ => exact chk2_4
  | 5, _ => exact chk2_5
  | 6, _ => exact chk2_6
  | 7, _ => exact chk2_7

theorem inp1_sc : inp1.all (scA 8) = true := by decide

theorem inp2_sc (k : Nat) : (inp2 k).all (scA 8) = true := by
  simp only [inp2, List.all_cons, List.all_nil, scA, Bool.and_true]
  decide

theorem G1_length (k : Nat) : (G1 k).length = 8 := by simp [G1]
theorem G2_length (k : Nat) : (G2 k).length = 8 := by simp [G2]

/-- The soundness of a successful abstract run, for one entry. -/
theorem run_sound (x ρ : Nat → Nat → Int) (env : List Nat) (inp : List AW) (Γ0 : List Var) (P : List Ent)
    (hv : Valid x ρ Γ0) (henv : RepWL ρ env inp) (hs : inp.all (scA Γ0.length) = true) (Γ : List Var)
    (avs : List AW) (he : arunW inp Γ0 P [] = some (Γ, avs)) (r : Nat) :
    ∃ ρ', Valid x ρ' Γ ∧ RepW ρ' ((runV env P []).getD r 0) (avs.getD r (.c 0)) := by
  obtain ⟨ρ', hv', hr, _⟩ := arunW_sound x env inp P Γ0 ρ [] [] Γ avs hv henv hs trivial rfl he
  exact ⟨ρ', hv', repWL_getD ρ' _ _ hr r⟩

/-- **One column of the first pass.** The inputs: lane i of variable j is x i (k + 8 j), in [0, 2q). -/
theorem col_sound (x : Nat → Nat → Int) (k : Nat) (hk : k < 8) (env : List Nat)
    (henv : RepWL (fun i j => x i (k + 8 * j)) env inp1)
    (hx : ∀ i j, i < 4 → j < 8 → 0 ≤ x i (k + 8 * j) ∧ x i (k + 8 * j) ≤ 2 * 8380417 - 1)
    (s : Nat) (hs : s < 8) :
    PW x (rowLo.getD (p1row.getD s 0) 0) (rowHi.getD (p1row.getD s 0) 0) ((gtab 3).getD (k + 8 * p1row.getD s 0) 0)
      ((runV env p1 []).getD (p1out.getD s 0) 0) := by
  have hc := chk1_all k hk
  unfold chk1 at hc
  split at hc
  · rename_i Γ avs he
    have hv : Valid x (fun i j => x i (k + 8 * j)) (G1 k) := by
      intro v hv i hi
      rw [G1_length] at hv
      simp only [G1, List.getElem_map, List.getElem_range]
      refine ⟨(hx i v hi hv).1, (hx i v hi hv).2, ?_⟩
      rw [Int.sub_zero]
      exact Means.unit (k + 8 * v) (by omega) (x i)
    obtain ⟨ρ', hv', h1⟩ := run_sound x _ env inp1 (G1 k) p1 hv henv (by rw [G1_length]; exact inp1_sc) Γ avs he
      (p1out.getD s 0)
    have hall : linOK Γ (avs.getD (p1out.getD s 0) (.c 0)) (rowLo.getD (p1row.getD s 0) 0)
        (rowHi.getD (p1row.getD s 0) 0) ((gtab 3).getD (k + 8 * p1row.getD s 0) 0) = true :=
      List.all_eq_true.mp hc s (List.mem_range.mpr hs)
    exact linOK_sound x ρ' Γ _ _ _ _ _ hv' h1 hall
  · exact absurd hc Bool.false_ne_true

/-- The output of a dot-product store: two lane vectors that are the six-stage word G, and the word. -/
def DW (x : Nat → Nat → Int) (neg : Bool) (K1 K2 G : Nat) (w : Nat) : Prop :=
  ∃ e1 e2 : Nat → Int, LaneOK x G e1 ∧ LaneOK x G e2 ∧
    w = KS.res (dotS4 neg K1 (e1 0) (e1 1) (e1 2) (e1 3)) + 2 ^ 64 * KS.res (dotS4 neg K2 (e2 0) (e2 1) (e2 2) (e2 3))

theorem kap_all (n : Nat) (hn : n < 64) : kapOK n = true :=
  List.all_eq_true.mp kapOK_all n (List.mem_range.mpr hn)

theorem kap_lt (n : Nat) (hn : n < 64) : (∀ l, l < 4 → cpw (kK n) l < 2 ^ 224) ∧ (∀ l, l < 4 → cpw (kU n) l < 2 ^ 224) := by
  have h := kap_all n hn
  unfold kapOK at h
  simp only [Bool.and_eq_true] at h
  have h4 := List.all_eq_true.mp h.1.1.1.1.1.1.1.1
  constructor
  · intro l hl
    have := h4 l (List.mem_range.mpr hl)
    simp only [Bool.and_eq_true, decide_eq_true_eq] at this
    exact this.1
  · intro l hl
    have := h4 l (List.mem_range.mpr hl)
    simp only [Bool.and_eq_true, decide_eq_true_eq] at this
    exact this.2

/-- **One octet of the second pass.** The inputs: lane i of variable j is E j i, in the row-k interval and
    meaning `gtab 3` of word 8 k + j. -/
theorem oct_sound (x : Nat → Nat → Int) (k : Nat) (hk : k < 8) (env : List Nat) (E : Nat → Nat → Int)
    (henv : RepWL (fun i j => E j i) env (inp2 k))
    (hE : ∀ j i, j < 8 → i < 4 → rowLo.getD k 0 ≤ E j i ∧ E j i ≤ rowHi.getD k 0 ∧
      Means ((gtab 3).getD (8 * k + j) 0) (gbound 3) (x i) (E j i))
    (s : Nat) (hs : s < 16) :
    DW x (s % 2 == 1) (kK (8 * k + s / 2)) (kU (8 * k + s / 2)) ((gtab 6).getD (8 * k + s / 2) 0)
      ((runV env p2 []).getD (p2out.getD s 0) 0) := by
  have hc := chk2_all k hk
  unfold chk2 at hc
  split at hc
  · rename_i Γ avs he
    have hv : Valid x (fun i j => E j i) (G2 k) := by
      intro v hv i hi
      rw [G2_length] at hv
      simp only [G2, List.getElem_map, List.getElem_range]
      refine ⟨(hE v i hv hi).1, (hE v i hv hi).2.1, ?_⟩
      rw [Int.sub_zero]
      exact (hE v i hv hi).2.2
    obtain ⟨ρ', hv', h1⟩ := run_sound x _ env (inp2 k) (G2 k) p2 hv henv (by rw [G2_length]; exact inp2_sc k) Γ avs he
      (p2out.getD s 0)
    have hall : outOK Γ (avs.getD (p2out.getD s 0) (.c 0)) (s % 2 == 1) (kK (8 * k + s / 2)) (kU (8 * k + s / 2))
        ((gtab 6).getD (8 * k + s / 2) 0) = true := List.all_eq_true.mp hc s (List.mem_range.mpr hs)
    obtain ⟨hK1, hK2⟩ := kap_lt (8 * k + s / 2) (by omega)
    exact outOK_sound x ρ' Γ _ _ _ _ _ _ hv' h1 hall hK1 hK2
  · exact absurd hc Bool.false_ne_true

/-! ## The last two stages: the dot products are Noble's `fy0 .. fy3` -/

/-- The signed weight of lane l of a dot product (odd lanes negated when `neg`). -/
def sc (neg : Bool) (K l : Nat) : Int := if neg && l % 2 == 1 then -((cpw K l : Nat) : Int) else ((cpw K l : Nat) : Int)

theorem dotS4_sc (neg : Bool) (K : Nat) (e0 e1 e2 e3 : Int) :
    dotS4 neg K e0 e1 e2 e3 = e0 * sc neg K 0 + e1 * sc neg K 1 + e2 * sc neg K 2 + e3 * sc neg K 3 := by
  cases neg
  · simp only [dotS4, sc, Bool.false_and, Bool.false_eq_true, ite_false]
  · have h1 : (true && 1 % 2 == 1) = true := rfl
    have h3 : (true && 3 % 2 == 1) = true := rfl
    have h0 : (true && 0 % 2 == 1) = false := rfl
    have h2 : (true && 2 % 2 == 1) = false := rfl
    simp only [dotS4, sc, h0, h1, h2, h3, ite_true, Bool.false_eq_true, ite_false, ite_true, Int.mul_neg]
    generalize e0 * ((cpw K 0 : Nat) : Int) = a0
    generalize e1 * ((cpw K 1 : Nat) : Int) = a1
    generalize e2 * ((cpw K 2 : Nat) : Int) = a2
    generalize e3 * ((cpw K 3 : Nat) : Int) = a3
    omega

theorem dot_fyr (neg : Bool) (K r n : Nat) (hr : r < 4) (e V : Nat → Int)
    (hV : ∀ l, l < 4 → e l % (q : Int) = V l % (q : Int))
    (hc : ∀ l, l < 4 → sc neg K l % (q : Int) = tco r l n % (q : Int)) :
    KS.res (dotS4 neg K (e 0) (e 1) (e 2) (e 3)) = KS.res (fyr r n V) := by
  unfold KS.res
  congr 1
  rw [dotS4_sc, fy_tco r n hr]
  have m : ∀ l, l < 4 → (e l * sc neg K l) % (q : Int) = (tco r l n * V l) % (q : Int) := fun l hl => by
    rw [Int.mul_comm (tco r l n)]; exact mul_cong (hV l hl) (hc l hl)
  exact add_cong (add_cong (add_cong (m 0 (by decide)) (m 1 (by decide))) (m 2 (by decide))) (m 3 (by decide))

theorem zeta_lt (k : Nat) : zeta k < 8380417 := by unfold zeta; exact Nat.mod_lt _ (by decide)

theorem cast_cong (a b : Nat) (h : a % 8380417 = b % 8380417) : (a : Int) % (q : Int) = (b : Int) % (q : Int) := by
  have e : (q : Int) = 8380417 := rfl
  rw [e]; omega

/-- The key weights, modulo q, are the coefficients `tco` of the last two stages. -/
theorem kap_tco (n : Nat) (hn : n < 64) (l : Nat) (hl : l < 4) :
    sc false (kK n) l % (q : Int) = tco 0 l n % (q : Int) ∧ sc true (kK n) l % (q : Int) = tco 1 l n % (q : Int) ∧
    sc false (kU n) l % (q : Int) = tco 2 l n % (q : Int) ∧ sc true (kU n) l % (q : Int) = tco 3 l n % (q : Int) := by
  have h := kap_all n hn
  unfold kapOK at h
  simp only [Bool.and_eq_true, beq_iff_eq] at h
  obtain ⟨⟨⟨⟨⟨⟨⟨⟨_, a0⟩, a1⟩, a2⟩, a3⟩, b0⟩, b1⟩, b2⟩, b3⟩ := h
  have hq : (q : Int) = 8380417 := rfl
  have w6l := zeta_lt (64 + n)
  have e6 : ((8380417 - w6 n : Nat) : Int) = 8380417 - ((w6 n : Nat) : Int) := by unfold w6; omega
  have c0 := cast_cong _ 1 (by rw [a0])
  have c1 := cast_cong _ (wa n) (by rw [a1]; unfold wa; exact (Nat.mod_eq_of_lt (zeta_lt _)).symm)
  have c2 := cast_cong _ (w6 n) (by rw [a2]; unfold w6; exact (Nat.mod_eq_of_lt (zeta_lt _)).symm)
  have c3 := cast_cong _ (w6 n * wa n) (by rw [a3])
  have d0 := cast_cong _ 1 (by rw [b0])
  have d1 := cast_cong _ (wb n) (by rw [b1]; unfold wb; exact (Nat.mod_eq_of_lt (zeta_lt _)).symm)
  have d2 := cast_cong _ (8380417 - w6 n) (by rw [b2])
  have d3 := cast_cong _ ((8380417 - w6 n) * wb n) (by rw [b3])
  rw [hq] at c0 c1 c2 c3 d0 d1 d2 d3 ⊢
  rw [Int.natCast_mul] at c3 d3
  rw [e6] at d2 d3
  rw [Int.sub_mul] at d3
  have l4 : l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 := by omega
  rcases l4 with rfl | rfl | rfl | rfl <;> simp only [sc, tco] <;>
    (try simp only [Bool.false_and, Bool.false_eq_true, ite_false]) <;>
    (try simp only [show (true && 1 % 2 == 1) = true from rfl, show (true && 3 % 2 == 1) = true from rfl,
      show (true && 0 % 2 == 1) = false from rfl, show (true && 2 % 2 == 1) = false from rfl,
      ite_true, Bool.false_eq_true, ite_false]) <;>
    generalize ((w6 n : Nat) : Int) = c6 at * <;> generalize ((wa n : Nat) : Int) = ca at * <;>
    generalize ((wb n : Nat) : Int) = cb at * <;>
    (try generalize c6 * ca = P at *) <;> (try generalize c6 * cb = P at *) <;> omega

/-! ## Reads of the input words modulo 2^256 -/

def Arg.isR : Arg → Bool
  | .r _ => true
  | _ => false

/-- The reads of an entry are only used by an addition, a subtraction or a product (which see them mod 2^256). -/
def Ent.rdOK : Ent → Bool
  | .bin o a b => (o == .add || o == .sub || o == .mul) || (!a.isR && !b.isR)
  | .mm a b c => !a.isR && !b.isR && !c.isR

theorem p1_rdOK : p1.all Ent.rdOK = true := by decide

theorem getD_mod (env : List Nat) (i : Nat) :
    (env.map (· % 2 ^ 256)).getD i 0 = env.getD i 0 % 2 ^ 256 := by
  simp only [List.getD_eq_getElem?_getD, List.getElem?_map]
  cases env[i]? <;> rfl

theorem argV_mod (env acc : List Nat) (a : Arg) :
    argV (env.map (· % 2 ^ 256)) acc a = if a.isR then argV env acc a % 2 ^ 256 else argV env acc a := by
  cases a with
  | k v => rfl
  | r i => exact getD_mod env i
  | v j => rfl

theorem f_mod (o : BOp) (h : (o == .add || o == .sub || o == .mul) = true) :
    (∀ x y : Nat, o.f (x % 2 ^ 256) y = o.f x y) ∧ (∀ x y : Nat, o.f x (y % 2 ^ 256) = o.f x y) := by
  cases o <;> simp at h <;> simp only [BOp.f, wadd, wsub, wmul, W] <;>
    first
    | exact ⟨fun x y => Nat.mod_add_mod _ _ _, fun x y => Nat.add_mod_mod _ _ _⟩
    | exact ⟨fun x y => Nat.mod_add_mod _ _ _, fun x y => by rw [Nat.mod_mod]⟩
    | exact ⟨fun x y => Nat.mod_mul_mod _ _ _, fun x y => Nat.mul_mod_mod _ _ _⟩

theorem entV_mod (env acc : List Nat) (e : Ent) (h : e.rdOK = true) :
    entV (env.map (· % 2 ^ 256)) acc e = entV env acc e := by
  cases e with
  | bin o a b =>
    simp only [Ent.rdOK, Bool.or_eq_true, Bool.and_eq_true, Bool.not_eq_true'] at h
    simp only [entV, argV_mod]
    rcases h with h | ⟨ha, hb⟩
    · have hf := f_mod o (by simpa using h)
      split <;> split <;> simp only [hf.1, hf.2]
    · simp only [ha, hb, Bool.false_eq_true, ite_false]
  | mm a b c =>
    simp only [Ent.rdOK, Bool.and_eq_true, Bool.not_eq_true'] at h
    simp only [entV, argV_mod, h.1.1, h.1.2, h.2, Bool.false_eq_true, ite_false]

theorem runV_mod (env : List Nat) : ∀ (es : List Ent) (acc : List Nat), es.all Ent.rdOK = true →
    runV (env.map (· % 2 ^ 256)) es acc = runV env es acc
  | [], _, _ => rfl
  | e :: es, acc, h => by
    simp only [List.all_cons, Bool.and_eq_true] at h
    simp only [runV, entV_mod env acc e h.1]
    exact runV_mod env es _ h.2

/-! ## The words read by the programs -/

theorem env1_rep (y0 : Nat) (mem : Nat → Nat) (ρ : Nat → Nat → Int) (hr : y0 + 1824 < 2 ^ 256)
    (h0 : wordAt mem 0 % 2 ^ 256 = Q4_7) (h32 : wordAt mem 32 % 2 ^ 256 = FW_PRE)
    (hw : ∀ j, j < 8 → wordAt mem (y0 + 256 * j) % 2 ^ 256 = ipk (ρ 0 j) (ρ 1 j) (ρ 2 j) (ρ 3 j)) :
    RepWL ρ ((env1 y0 mem).map (· % 2 ^ 256)) inp1 := by
  unfold env1 inp1
  simp only [List.map_cons, List.map_nil, RepWL, RepW, lanes_var', and_true]
  rw [wadd_s y0 1024 (by omega), wadd_s y0 512 (by omega), wadd_s y0 1536 (by omega), wadd_s y0 256 (by omega),
    wadd_s y0 1792 (by omega), wadd_s y0 768 (by omega), wadd_s y0 1280 (by omega)]
  exact ⟨hw 0 (by decide), h0, hw 4 (by decide), hw 2 (by decide), h32, hw 6 (by decide), hw 1 (by decide),
    hw 7 (by decide), hw 3 (by decide), hw 5 (by decide)⟩

theorem env2_rep (k y0 y1 y3 : Nat) (mem : Nat → Nat) (ρ : Nat → Nat → Int)
    (hr0 : y0 + 256 < 2 ^ 256) (hr1 : y1 + 64 < 2 ^ 256) (hr3 : y3 + 256 < 2 ^ 256)
    (h0 : wordAt mem 0 = LOW) (h32 : wordAt mem 32 = 8380417)
    (hw : ∀ j, j < 8 → wordAt mem (y0 + 32 * j) = ipk (ρ 0 j) (ρ 1 j) (ρ 2 j) (ρ 3 j))
    (ht1 : ∀ i, i < 2 → wordAt mem (y1 + 32 * i) = twDot.getD (2 * k + i) 0)
    (ht3 : ∀ i, i < 8 → wordAt mem (y3 + 32 * i) = twDot.getD (16 + 8 * k + i) 0) :
    RepWL ρ (env2 y0 y1 y3 mem) (inp2 k) := by
  unfold env2 inp2
  simp only [RepWL, RepW, lanes_var', and_true]
  rw [wadd_s y0 128 (by omega), wadd_s y0 192 (by omega), wadd_s y0 64 (by omega), wadd_s y0 32 (by omega),
    wadd_s y0 160 (by omega), wadd_s y0 96 (by omega), wadd_s 224 y0 (by omega), wadd_s y1 32 (by omega),
    wadd_s y3 32 (by omega), wadd_s y3 64 (by omega), wadd_s y3 96 (by omega), wadd_s y3 128 (by omega),
    wadd_s 160 y3 (by omega), wadd_s y3 192 (by omega), wadd_s y3 224 (by omega),
    Nat.add_comm 224 y0, Nat.add_comm 160 y3]
  exact ⟨hw 0 (by decide), hw 4 (by decide), ht1 0 (by decide), hw 6 (by decide), hw 2 (by decide),
    hw 1 (by decide), hw 5 (by decide), hw 3 (by decide), hw 7 (by decide), ht1 1 (by decide), h0,
    ht3 0 (by decide), h32, ht3 1 (by decide), ht3 2 (by decide), ht3 3 (by decide), ht3 4 (by decide),
    ht3 5 (by decide), ht3 6 (by decide), ht3 7 (by decide)⟩

/-! ## The memory of the routine -/

section Mem
variable (E : Env3) (A tb d ret : Nat) (mem : Nat → Nat)

theorem woutF (y x : Nat) (cs : List Nat) (h : ∀ c ∈ cs, x < y + c ∨ y + c + 32 ≤ x) : WOut y cs x := h

theorem fw1M_scr (L : FwLay A tb d) (k : Nat) (hk : k ≤ 7) :
    wordAt (fw1M E A tb d ret mem k) 0 = Q4_7 ∧ wordAt (fw1M E A tb d ret mem k) 32 = FW_PRE := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  induction k with
  | zero => exact ⟨fwEntry_scr0 E A tb d ret mem, fwEntry_scr32 E A tb d ret mem⟩
  | succ k ih =>
    have h := ih (by omega)
    show wordAt (fw1Next_mem E (A + 32 + 32 * k) (A + 288) (A + 32) d tb ret (fw1M E A tb d ret mem k)) 0 = Q4_7 ∧
      wordAt (fw1Next_mem E (A + 32 + 32 * k) (A + 288) (A + 32) d tb ret (fw1M E A tb d ret mem k)) 32 = FW_PRE
    rw [fw1Next_keep0 _ _ _ _ _ _ _ _ (by omega) (by omega), fw1Next_keep32 _ _ _ _ _ _ _ _ (by omega) (by omega)]
    exact h

/-- Before column k, the words of the columns k .. 7 are the input words. -/
theorem fw1M_orig (L : FwLay A tb d) (k : Nat) (hk : k ≤ 7) (w : Nat) (hw : w < 64) (hkw : k ≤ w % 8) :
    wordAt (fw1M E A tb d ret mem k) (A + 32 + 32 * w) = wordAt mem (A + 32 + 32 * w) := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  induction k with
  | zero =>
    exact wordAt_ext _ _ (A + 32 + 32 * w) (fun x h1 h2 => fwEntry_mem_fr E A tb d ret mem (by omega) (by omega) x
      (woutF _ _ _ (fun c hc => by simp at hc)) (by omega))
  | succ k ih =>
    show wordAt (fw1Next_mem E (A + 32 + 32 * k) (A + 288) (A + 32) d tb ret (fw1M E A tb d ret mem k)) _ = _
    rw [wordAt_ext _ (fw1M E A tb d ret mem k) (A + 32 + 32 * w) (fun x h1 h2 => fw1Next_mem_fr E _ _ _ _ _ _ _ (by omega) (by omega) x
      (woutF _ _ _ (fun c hc => by
        simp only [List.mem_cons, List.mem_nil_iff, or_false] at hc
        rcases hc with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega)) (by omega))]
    exact ih (by omega) (by omega)

/-- After column c, its words stay through the later columns. -/
theorem fw1M_keep (L : FwLay A tb d) (c j : Nat) (hj : j < 8) : ∀ m, c + 1 + m ≤ 7 →
    wordAt (fw1M E A tb d ret mem (c + 1 + m)) (A + 32 + 32 * (c + 8 * j)) =
      wordAt (fw1M E A tb d ret mem (c + 1)) (A + 32 + 32 * (c + 8 * j))
  | 0, _ => rfl
  | m + 1, hm => by
    have L' := L
    obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
    show wordAt (fw1Next_mem E (A + 32 + 32 * (c + 1 + m)) (A + 288) (A + 32) d tb ret
      (fw1M E A tb d ret mem (c + 1 + m))) _ = _
    rw [wordAt_ext _ (fw1M E A tb d ret mem (c + 1 + m)) (A + 32 + 32 * (c + 8 * j)) (fun x h1 h2 => fw1Next_mem_fr E _ _ _ _ _ _ _ (by omega)
      (by omega) x (woutF _ _ _ (fun c hc => by
        simp only [List.mem_cons, List.mem_nil_iff, or_false] at hc
        rcases hc with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega)) (by omega))]
    exact fw1M_keep L c j hj m (by omega)

theorem p1row_lt (s : Nat) (hs : s < 8) : p1row.getD s 0 < 8 := by
  match s, hs with
  | 0, _ => decide | 1, _ => decide | 2, _ => decide | 3, _ => decide
  | 4, _ => decide | 5, _ => decide | 6, _ => decide | 7, _ => decide

/-- **The first pass**: word c + 8 (p1row s) is store s of column c. -/
theorem fw1Out_word (L : FwLay A tb d) (c : Nat) (hc : c < 8) (s : Nat) (hs : s < 8) :
    wordAt (fw1Out E A tb d ret mem) (A + 32 + 32 * (c + 8 * p1row.getD s 0)) =
      (runV (env1 (A + 32 + 32 * c) (fw1M E A tb d ret mem c)) p1 []).getD (p1out.getD s 0) 0 % 2 ^ 256 := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  have hr := p1row_lt s hs
  have ea : ∀ y, y = A + 32 + 32 * c → y + 256 * p1row.getD s 0 = A + 32 + 32 * (c + 8 * p1row.getD s 0) := by
    intro y hy; omega
  unfold fw1Out
  by_cases h7 : c = 7
  · subst h7
    rw [← ea (A + 32 + 32 * 7) rfl]
    exact fw1Last_rd E _ _ _ _ _ _ _ (by omega) (by omega) s hs
  · rw [wordAt_ext _ (fw1M E A tb d ret mem 7) (A + 32 + 32 * (c + 8 * p1row.getD s 0)) (fun x h1 h2 => fw1Last_mem_fr E _ _ _ _ _ _ _ (by omega)
      (by omega) x (woutF _ _ _ (fun c hc => by
        simp only [List.mem_cons, List.mem_nil_iff, or_false] at hc
        rcases hc with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega)) (by omega))]
    rw [show 7 = c + 1 + (6 - c) by omega, fw1M_keep E A tb d ret mem L c _ hr (6 - c) (by omega)]
    show wordAt (fw1Next_mem E (A + 32 + 32 * c) (A + 288) (A + 32) d tb ret (fw1M E A tb d ret mem c)) _ = _
    rw [← ea (A + 32 + 32 * c) rfl]
    exact fw1Next_rd E _ _ _ _ _ _ _ (by omega) (by omega) s hs

theorem fw2M_scr (L : FwLay A tb d) (k : Nat) (hk : k ≤ 8) :
    wordAt (fw2M E A tb d ret mem k) 0 = LOW ∧ wordAt (fw2M E A tb d ret mem k) 32 = 8380417 := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  induction k with
  | zero =>
    exact ⟨fw1Last_scr0 E _ _ _ _ _ _ _ (by omega) (by omega), fw1Last_scr32 E _ _ _ _ _ _ _ (by omega) (by omega)⟩
  | succ k ih =>
    have h := ih (by omega)
    show wordAt (fw2Body_mem E (A + 32 + 256 * k) (tb + 64 * k) (d + 512 * k) (tb + 512 + 256 * k) (tb + 0xa00) ret
      (fw2M E A tb d ret mem k)) 0 = LOW ∧ wordAt (fw2Body_mem E (A + 32 + 256 * k) (tb + 64 * k) (d + 512 * k)
      (tb + 512 + 256 * k) (tb + 0xa00) ret (fw2M E A tb d ret mem k)) 32 = 8380417
    rw [fw2Body_keep0 _ _ _ _ _ _ _ _ (by omega) (by omega), fw2Body_keep32 _ _ _ _ _ _ _ _ (by omega) (by omega)]
    exact h

theorem fw2Body_fr' (L : FwLay A tb d) (k : Nat) (hk : k < 8) (M : Nat → Nat) (x : Nat)
    (hx : x < d + 512 * k ∨ d + 512 * k + 512 ≤ x) (hs : 64 ≤ x) :
    fw2Body_mem E (A + 32 + 256 * k) (tb + 64 * k) (d + 512 * k) (tb + 512 + 256 * k) (tb + 0xa00) ret M x = M x := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  exact fw2Body_mem_fr E _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega)
    (by omega) (by omega) (by omega) (by omega) x (woutF _ _ _ (fun c hc => by
      simp only [List.mem_cons, List.mem_nil_iff, or_false] at hc
      rcases hc with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
        omega)) hs

/-- The second pass does not touch the array A. -/
theorem fw2M_A (L : FwLay A tb d) (k : Nat) (hk : k ≤ 8) (w : Nat) (hw : w < 64) :
    wordAt (fw2M E A tb d ret mem k) (A + 32 + 32 * w) = wordAt (fw1Out E A tb d ret mem) (A + 32 + 32 * w) := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  induction k with
  | zero => rfl
  | succ k ih =>
    show wordAt (fw2Body_mem E (A + 32 + 256 * k) (tb + 64 * k) (d + 512 * k) (tb + 512 + 256 * k) (tb + 0xa00) ret
      (fw2M E A tb d ret mem k)) _ = _
    rw [wordAt_ext _ (fw2M E A tb d ret mem k) (A + 32 + 32 * w) (fun x h1 h2 => fw2Body_fr' E A tb d ret L k (by omega) _ x
      (by omega) (by omega))]
    exact ih (by omega)

/-- The table is untouched. -/
theorem fw2M_tab (L : FwLay A tb d) (hat : A + 2080 ≤ tb ∨ tb + 2560 ≤ A) (k : Nat) (hk : k ≤ 8) (i : Nat)
    (hi : i < 80) :
    wordAt (fw2M E A tb d ret mem k) (tb + 32 * i) = wordAt mem (tb + 32 * i) := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  exact wordAt_ext _ _ (tb + 32 * i) (fun x h1 h2 => fw2M_fr E A tb d ret L mem k hk x (by omega) (by omega) (by omega))

/-- **The second pass**: store s of octet k, kept by the later octets. -/
theorem fw2_out (L : FwLay A tb d) (k : Nat) (hk : k < 8) (s : Nat) (hs : s < 16) : ∀ m, k + 1 + m ≤ 8 →
    wordAt (fw2M E A tb d ret mem (k + 1 + m)) (d + 512 * k + 32 * s) =
      (runV (env2 (A + 32 + 256 * k) (tb + 64 * k) (tb + 512 + 256 * k) (fw2M E A tb d ret mem k)) p2 []).getD
        (p2out.getD s 0) 0 % 2 ^ 256
  | 0, _ => by
    have L' := L
    obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
    exact fw2Body_rd E _ _ _ _ _ _ _ (by omega) (by omega) s hs
  | m + 1, hm => by
    have L' := L
    obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
    show wordAt (fw2Body_mem E (A + 32 + 256 * (k + 1 + m)) (tb + 64 * (k + 1 + m)) (d + 512 * (k + 1 + m))
      (tb + 512 + 256 * (k + 1 + m)) (tb + 0xa00) ret (fw2M E A tb d ret mem (k + 1 + m))) _ = _
    rw [wordAt_ext _ (fw2M E A tb d ret mem (k + 1 + m)) (d + 512 * k + 32 * s) (fun x h1 h2 => fw2Body_fr' E A tb d ret L (k + 1 + m)
      (by omega) _ x (by omega) (by omega))]
    exact fw2_out L k hk s hs m (by omega)

end Mem

/-! ## The words after the first pass -/

/-- Lane i of the inputs: coefficient 4 n + i of f. -/
def xf (f : Nat → Nat) (i : Nat) : Nat → Int := fun n => ((f (4 * n + i) : Nat) : Int)

theorem word_split (W : Nat) :
    W % 2 ^ 256 = W % 2 ^ 64 + 2 ^ 64 * (W / 2 ^ 64 % 2 ^ 64) + 2 ^ 128 * (W / 2 ^ 128 % 2 ^ 64) +
      2 ^ 192 * (W / 2 ^ 192 % 2 ^ 64) := by
  omega

theorem lane0 (W : Nat) : L21d.K.lane W 0 = W % 2 ^ 64 := by simp [L21d.K.lane]
theorem lane1 (W : Nat) : L21d.K.lane W 1 = W / 2 ^ 64 % 2 ^ 64 := rfl
theorem lane2 (W : Nat) : L21d.K.lane W 2 = W / 2 ^ 128 % 2 ^ 64 := rfl
theorem lane3 (W : Nat) : L21d.K.lane W 3 = W / 2 ^ 192 % 2 ^ 64 := rfl

theorem pk_word (W : Nat) : W % 2 ^ 256 = pk (L21d.K.lane W 0) (L21d.K.lane W 1) (L21d.K.lane W 2) (L21d.K.lane W 3) := by
  rw [lane0, lane1, lane2, lane3, word_split]; rfl

theorem lane_pk' (a0 a1 a2 a3 : Nat) (h0 : a0 < 2 ^ 64) (h1 : a1 < 2 ^ 64) (h2 : a2 < 2 ^ 64) (h3 : a3 < 2 ^ 64) :
    L21d.K.lane (pk a0 a1 a2 a3) 0 = a0 ∧ L21d.K.lane (pk a0 a1 a2 a3) 1 = a1 ∧ L21d.K.lane (pk a0 a1 a2 a3) 2 = a2 ∧
      L21d.K.lane (pk a0 a1 a2 a3) 3 = a3 := by
  rw [lane0, lane1, lane2, lane3]; unfold pk; omega

/-- The input words, from `Packed`. -/
theorem packed_word (mem : Nat → Nat) (A : Nat) (f : Nat → Nat) (hP : L21d.K.Packed mem A f)
    (hf : ∀ k, k < 256 → f k < 2 * 8380417) (w : Nat) (hw : w < 64) :
    wordAt mem (A + 32 + 32 * w) % 2 ^ 256 = ipk (xf f 0 w) (xf f 1 w) (xf f 2 w) (xf f 3 w) := by
  have hl : ∀ l, l < 4 → L21d.K.lane (wordAt mem (A + 32 + 32 * w)) l = f (4 * w + l) := by
    intro l hl
    have := hP.2 (4 * w + l) (by omega)
    rw [show (4 * w + l) / 4 = w by omega, show (4 * w + l) % 4 = l by omega] at this
    exact this
  rw [pk_word, hl 0 (by decide), hl 1 (by decide), hl 2 (by decide), hl 3 (by decide)]
  have b := fun l (h : l < 4) => hf (4 * w + l) (by omega)
  rw [pk_ipk _ _ _ _ (by have := b 0 (by decide); omega) (by have := b 1 (by decide); omega)
    (by have := b 2 (by decide); omega) (by have := b 3 (by decide); omega)]
  rfl

/-- Three stages of Noble's forward NTT, packed (`gtab 3`), from the KS forward domain. -/
theorem tinv3 (f : Nat → Nat) : TInv (fun m => ((f m : Nat) : Int)) (gtab 3) (gbound 3)
    (fstageF 2 (fstageF 1 (fstageF 0 (fun m => ((f m : Nat) : Int))))) := by
  have base : TInv (fun m => ((f m : Nat) : Int)) (gtab 0) (gbound 0) (fun m => ((f m : Nat) : Int)) := by
    intro k hk
    show Means (((List.range 64).map (PB ^ ·)).getD (k / 4) 0) 1 _ _
    rw [range_map_getD 64 _ _ (by omega)]
    have e : ((f k : Nat) : Int) = ctx (fun m => ((f m : Nat) : Int)) k (k / 4) := by
      simp only [ctx]; rw [show 4 * (k / 4) + k % 4 = k by omega]
    have := Means.unit (k / 4) (by omega) (ctx (fun m => ((f m : Nat) : Int)) k)
    rw [← e] at this
    exact this
  exact gstep_inv 2 (by decide) _ _ _ _ (gstep_inv 1 (by decide) _ _ _ _ (gstep_inv 0 (by decide) _ _ _ _ base))

theorem gbound3 : gbound 3 < PB := by decide +kernel

theorem ctx_xf (f : Nat → Nat) (w i : Nat) (hi : i < 4) :
    ctx (fun m => ((f m : Nat) : Int)) (4 * w + i) = xf f i := by
  funext n; simp only [ctx, xf]; rw [show (4 * w + i) % 4 = i by omega]

theorem means3 (f : Nat → Nat) (w : Nat) (hw : w < 64) (i : Nat) (hi : i < 4) (e : Int)
    (he : e % 8380417 = evP 64 ((gtab 3).getD w 0) (xf f i) % 8380417) :
    Means ((gtab 3).getD w 0) (gbound 3) (xf f i) e := by
  have M := tinv3 f (4 * w + i) (by omega)
  rw [show (4 * w + i) / 4 = w by omega, ctx_xf f w i hi] at M
  exact M.congr (he.trans (M.evP gbound3).symm)

def srow : List Nat := [0, 1, 4, 5, 6, 7, 2, 3]

theorem srow_ok (r : Nat) (hr : r < 8) : srow.getD r 0 < 8 ∧ p1row.getD (srow.getD r 0) 0 = r := by
  match r, hr with
  | 0, _ => decide | 1, _ => decide | 2, _ => decide | 3, _ => decide
  | 4, _ => decide | 5, _ => decide | 6, _ => decide | 7, _ => decide

theorem PW_lt (x : Nat → Nat → Int) (lo hi : Int) (G w : Nat) (h : PW x lo hi G w) : w < 2 ^ 256 := by
  obtain ⟨e, rfl, _⟩ := h; exact Fwd.ipk_lt _ _ _ _

/-- **The first pass**: word w is `gtab 3` of the inputs, lanes in the interval of its row. -/
theorem pass1 (E : Env3) (A tb d ret : Nat) (mem : Nat → Nat) (L : FwLay A tb d) (f : Nat → Nat)
    (hP : L21d.K.Packed mem A f) (hf : ∀ k, k < 256 → f k < 2 * 8380417) (w : Nat) (hw : w < 64) :
    PW (xf f) (rowLo.getD (w / 8) 0) (rowHi.getD (w / 8) 0) ((gtab 3).getD w 0)
      (wordAt (fw1Out E A tb d ret mem) (A + 32 + 32 * w)) := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  obtain ⟨hs8, hsr⟩ := srow_ok (w / 8) (by omega)
  have ew : w = w % 8 + 8 * p1row.getD (srow.getD (w / 8) 0) 0 := by rw [hsr]; omega
  have ew8 : w / 8 = p1row.getD (srow.getD (w / 8) 0) 0 := hsr.symm
  generalize srow.getD (w / 8) 0 = s at hs8 hsr ew ew8
  rw [ew8, ew, fw1Out_word E A tb d ret mem L (w % 8) (by omega) s hs8]
  have henv := env1_rep (A + 32 + 32 * (w % 8)) (fw1M E A tb d ret mem (w % 8)) (fun i j => xf f i (w % 8 + 8 * j))
    (by omega) (by rw [(fw1M_scr E A tb d ret mem L (w % 8) (by omega)).1]; decide)
    (by rw [(fw1M_scr E A tb d ret mem L (w % 8) (by omega)).2]; decide)
    (fun j hj => by
      rw [show A + 32 + 32 * (w % 8) + 256 * j = A + 32 + 32 * (w % 8 + 8 * j) by omega,
        fw1M_orig E A tb d ret mem L (w % 8) (by omega) _ (by omega) (by omega)]
      exact packed_word mem A f hP hf _ (by omega))
  have hb : ∀ i j, i < 4 → j < 8 → 0 ≤ xf f i (w % 8 + 8 * j) ∧ xf f i (w % 8 + 8 * j) ≤ 2 * 8380417 - 1 := by
    intro i j hi hj
    have := hf (4 * (w % 8 + 8 * j) + i) (by omega)
    simp only [xf]; omega
  have := col_sound (xf f) (w % 8) (by omega) _ henv hb s hs8
  rw [runV_mod _ _ _ p1_rdOK] at this
  rw [Nat.mod_eq_of_lt (PW_lt _ _ _ _ _ this)]
  exact this

/-! ## The words after the second pass -/

theorem PW_lanes (x : Nat → Nat → Int) (lo hi : Int) (G w : Nat) (h : PW x lo hi G w) (hlo : 0 ≤ lo)
    (hhi : hi < 2 ^ 64) :
    w = ipk (L21d.K.lane w 0) (L21d.K.lane w 1) (L21d.K.lane w 2) (L21d.K.lane w 3) ∧
      ∀ i, i < 4 → lo ≤ (L21d.K.lane w i : Int) ∧ (L21d.K.lane w i : Int) ≤ hi ∧
        (L21d.K.lane w i : Int) % 8380417 = evP 64 G (x i) % 8380417 := by
  obtain ⟨e, rfl, he⟩ := h
  have b := fun i (hi : i < 4) => he i hi
  have b0 := b 0 (by decide); have b1 := b 1 (by decide); have b2 := b 2 (by decide); have b3 := b 3 (by decide)
  rw [ipk_pk _ _ _ _ ⟨by omega, by omega⟩ ⟨by omega, by omega⟩ ⟨by omega, by omega⟩ ⟨by omega, by omega⟩]
  obtain ⟨l0, l1, l2, l3⟩ := lane_pk' (e 0).toNat (e 1).toNat (e 2).toNat (e 3).toNat (by omega) (by omega)
    (by omega) (by omega)
  have hl : ∀ i, i < 4 → ((L21d.K.lane (pk (e 0).toNat (e 1).toNat (e 2).toNat (e 3).toNat) i : Nat) : Int) = e i := by
    intro i hi
    rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl | rfl | rfl | rfl
    · rw [l0]; omega
    · rw [l1]; omega
    · rw [l2]; omega
    · rw [l3]; omega
  refine ⟨?_, fun i hi => by rw [hl i hi]; exact he i hi⟩
  rw [hl 0 (by decide), hl 1 (by decide), hl 2 (by decide), hl 3 (by decide),
    ipk_pk _ _ _ _ ⟨by omega, by omega⟩ ⟨by omega, by omega⟩ ⟨by omega, by omega⟩ ⟨by omega, by omega⟩]

theorem rowLo_nonneg (k : Nat) (hk : k < 8) : 0 ≤ rowLo.getD k 0 ∧ rowHi.getD k 0 < 2 ^ 64 := by
  match k, hk with
  | 0, _ => decide | 1, _ => decide | 2, _ => decide | 3, _ => decide
  | 4, _ => decide | 5, _ => decide | 6, _ => decide | 7, _ => decide

theorem DW_lt (x : Nat → Nat → Int) (neg : Bool) (K1 K2 G w : Nat) (h : DW x neg K1 K2 G w) : w < 2 ^ 256 := by
  obtain ⟨e1, e2, _, _, rfl⟩ := h
  have := res_lt (dotS4 neg K1 (e1 0) (e1 1) (e1 2) (e1 3))
  have := res_lt (dotS4 neg K2 (e2 0) (e2 1) (e2 2) (e2 3))
  omega

/-- **The second pass**: store s of octet k is the dot product of word 8 k + s / 2 (`gtab 6`) with its keys. -/
theorem pass2 (E : Env3) (A tb d ret : Nat) (mem : Nat → Nat) (L : FwLay A tb d)
    (hat : A + 2080 ≤ tb ∨ tb + 2560 ≤ A) (hT : ∀ i, i < 80 → wordAt mem (tb + 32 * i) = twDot.getD i 0)
    (f : Nat → Nat) (hP : L21d.K.Packed mem A f) (hf : ∀ k, k < 256 → f k < 2 * 8380417)
    (k : Nat) (hk : k < 8) (s : Nat) (hs : s < 16) :
    DW (xf f) (s % 2 == 1) (kK (8 * k + s / 2)) (kU (8 * k + s / 2)) ((gtab 6).getD (8 * k + s / 2) 0)
      (wordAt (fw2M E A tb d ret mem 8) (d + 512 * k + 32 * s)) := by
  have L' := L
  obtain ⟨a0, a1, t0, t1, d0, d1, da, dt⟩ := L'
  let W : Nat → Nat := fun j => wordAt (fw1Out E A tb d ret mem) (A + 32 + 32 * (8 * k + j))
  have hW : ∀ j, j < 8 → PW (xf f) (rowLo.getD k 0) (rowHi.getD k 0) ((gtab 3).getD (8 * k + j) 0) (W j) := by
    intro j hj
    have := pass1 E A tb d ret mem L f hP hf (8 * k + j) (by omega)
    rwa [show (8 * k + j) / 8 = k by omega] at this
  have hl := fun j (hj : j < 8) => PW_lanes _ _ _ _ _ (hW j hj) (rowLo_nonneg k hk).1 (rowLo_nonneg k hk).2
  have henv := env2_rep k (A + 32 + 256 * k) (tb + 64 * k) (tb + 512 + 256 * k) (fw2M E A tb d ret mem k)
    (fun i j => (L21d.K.lane (W j) i : Int)) (by omega) (by omega) (by omega)
    (fw2M_scr E A tb d ret mem L k (by omega)).1 (fw2M_scr E A tb d ret mem L k (by omega)).2
    (fun j hj => by
      rw [show A + 32 + 256 * k + 32 * j = A + 32 + 32 * (8 * k + j) by omega,
        fw2M_A E A tb d ret mem L k (by omega) _ (by omega)]
      exact (hl j hj).1)
    (fun i hi => by
      rw [show tb + 64 * k + 32 * i = tb + 32 * (2 * k + i) by omega,
        fw2M_tab E A tb d ret mem L hat k (by omega) _ (by omega)]
      exact hT _ (by omega))
    (fun i hi => by
      rw [show tb + 512 + 256 * k + 32 * i = tb + 32 * (16 + 8 * k + i) by omega,
        fw2M_tab E A tb d ret mem L hat k (by omega) _ (by omega)]
      exact hT _ (by omega))
  have hE : ∀ j i, j < 8 → i < 4 → rowLo.getD k 0 ≤ (L21d.K.lane (W j) i : Int) ∧
      (L21d.K.lane (W j) i : Int) ≤ rowHi.getD k 0 ∧
      Means ((gtab 3).getD (8 * k + j) 0) (gbound 3) (xf f i) (L21d.K.lane (W j) i : Int) := by
    intro j i hj hi
    obtain ⟨b1, b2, b3⟩ := (hl j hj).2 i hi
    exact ⟨b1, b2, means3 f (8 * k + j) (by omega) i hi _ b3⟩
  have hD := oct_sound (xf f) k hk _ (fun j i => (L21d.K.lane (W j) i : Int)) henv hE s hs
  have hO := fw2_out E A tb d ret mem L k hk s hs (7 - k) (by omega)
  rw [show k + 1 + (7 - k) = 8 by omega] at hO
  rw [hO, Nat.mod_eq_of_lt (DW_lt _ _ _ _ _ _ hD)]
  exact hD

/-! ## Noble's NTT -/

theorem transform_mod (f : Nat → Nat) : transformN false (fun k => f k % q) = transformE false f := by
  have h := ntt_residue_eq (schedule false) f (fun k => f k % q) (fun i => (Nat.mod_mod _ _).symm)
  show toCoeffs (nttNoble (schedule false) (fun k => f k % q)) = toCoeffs (nttEvm (schedule false) f)
  rw [h]

theorem lane_s6 (f : Nat → Nat) (n : Nat) (hn : n < 64) (e : Nat → Int) (he : LaneOK (xf f) ((gtab 6).getD n 0) e) :
    ∀ l, l < 4 → e l % (q : Int) = (s6 f).getD (4 * n + l) 0 % (q : Int) := by
  intro l hl
  have h1 := (he l hl).2.2
  have h2 := s6_packed f (4 * n + l) (by omega)
  rw [show (4 * n + l) / 4 = n by omega, ctx_xf f n l hl] at h2
  have hq : (q : Int) = 8380417 := rfl
  rw [hq, h1, h2]

/-- A lane of an output word is coefficient 4 n + r of Noble's NTT. -/
theorem out_val (f : Nat → Nat) (n : Nat) (hn : n < 64) (r : Nat) (hr : r < 4) (neg : Bool) (K : Nat) (e : Nat → Int)
    (he : LaneOK (xf f) ((gtab 6).getD n 0) e) (hc : ∀ l, l < 4 → sc neg K l % (q : Int) = tco r l n % (q : Int)) :
    KS.res (dotS4 neg K (e 0) (e 1) (e 2) (e 3)) = (transformE false f).getD (4 * n + r) 0 := by
  rw [fwd_res f (4 * n + r) (by omega), show (4 * n + r) % 4 = r by omega, show (4 * n + r) / 4 = n by omega]
  exact dot_fyr neg K r n hr e _ (lane_s6 f n hn e he) hc

/-- **`L22d.arith_fwd`**: conjunct 2 of the split. What `nttFwMontPackedDotTb` leaves at d is the lane split of
    Noble's forward NTT of f mod q, with canonical entries. -/
theorem arith_fwd (E : Env3) : FwOK E := by
  rintro mem d v ⟨mem0, F, a, f, ret, _, hTab, hP, hf, h96a, h96d, ha, hd, hF, hDad, hDaF, hDdF, rfl, hAg⟩
  have hT := arith_tables E mem0 F hTab
  obtain ⟨_, _, h96F, _⟩ := hTab
  unfold L21d.K.Disj at hDad hDaF hDdF
  unfold L21d.K.tabSize at hF hDaF hDdF
  have L : FwLay a (F + 32) d := ⟨by omega, by omega, by omega, by omega, by omega, by omega, by omega, by omega⟩
  have hat : a + 2080 ≤ F + 32 ∨ F + 32 + 2560 ≤ a := by omega
  have hf' : ∀ k, k < 256 → f k < 2 * 8380417 := hf
  have hT' : ∀ i, i < 80 → wordAt mem0 (F + 32 + 32 * i) = twDot.getD i 0 := fun i hi => hT.2 i (by omega)
  rw [transform_mod]
  have hres : ∀ k, k < 256 → (transformE false f).getD k 0 < q := fun k hk => by
    rw [fwd_res f k hk]; exact res_lt _
  refine ⟨hres, fun n hn => ?_⟩
  have hrd : ∀ o, o < 2 → wordAt mem (d + 64 * n + 32 * o) =
      wordAt (fw2M E a (F + 32) d ret mem0 8) (d + 512 * (n / 8) + 32 * (2 * (n % 8) + o)) := by
    intro o ho
    rw [show d + 512 * (n / 8) + 32 * (2 * (n % 8) + o) = d + 64 * n + 32 * o by omega]
    exact wordAt_ext _ _ _ (fun x h1 h2 => hAg x (by omega) (by omega))
  have D0 := pass2 E a (F + 32) d ret mem0 L hat hT' f hP hf' (n / 8) (by omega) (2 * (n % 8) + 0) (by omega)
  have D1 := pass2 E a (F + 32) d ret mem0 L hat hT' f hP hf' (n / 8) (by omega) (2 * (n % 8) + 1) (by omega)
  have b0 : ((2 * (n % 8) + 0) % 2 == 1) = false := by rw [show (2 * (n % 8) + 0) % 2 = 0 by omega]; rfl
  have b1 : ((2 * (n % 8) + 1) % 2 == 1) = true := by rw [show (2 * (n % 8) + 1) % 2 = 1 by omega]; rfl
  rw [b0, show 8 * (n / 8) + (2 * (n % 8) + 0) / 2 = n by omega, ← hrd 0 (by decide)] at D0
  rw [b1, show 8 * (n / 8) + (2 * (n % 8) + 1) / 2 = n by omega, ← hrd 1 (by decide)] at D1
  obtain ⟨e1, e2, he1, he2, hw0⟩ := D0
  obtain ⟨e3, e4, he3, he4, hw1⟩ := D1
  have v0 := out_val f n hn 0 (by decide) false (kK n) e1 he1 (fun l hl => (kap_tco n hn l hl).1)
  have v2 := out_val f n hn 2 (by decide) false (kU n) e2 he2 (fun l hl => (kap_tco n hn l hl).2.2.1)
  have v1 := out_val f n hn 1 (by decide) true (kK n) e3 he3 (fun l hl => (kap_tco n hn l hl).2.1)
  have v3 := out_val f n hn 3 (by decide) true (kU n) e4 he4 (fun l hl => (kap_tco n hn l hl).2.2.2)
  rw [Nat.mul_zero, Nat.add_zero] at hw0
  rw [Nat.mul_one] at hw1
  rw [Nat.add_zero] at v0
  rw [hw0, hw1, v0, v1, v2, v3]
  exact ⟨rfl, rfl⟩

/-- Non-vacuity of `SplitM`: the zero polynomial's lane split (all words zero) satisfies it. -/
theorem splitM_witness : SplitM (fun _ => 0) 0 (Array.replicate 256 0) := by
  refine ⟨fun k hk => ?_, fun n hn => ?_⟩
  · simp [Array.getD, hk]; decide
  · have e : ∀ a, wordAt (fun _ => 0) a = 0 := fun a => by
      unfold wordAt; generalize List.range 32 = l; induction l <;> simp_all
    simp [e, Array.getD]

/-! ## What is left of L21d's obligation -/

/-- `AccR` gives `AccRM` (the tables and the lane splits of the matvec inputs in mathematical form). -/
theorem accRM_of_accR (E : Env3) (mem : Nat → Nat) (p : Nat) (v : Poly) (h : AccR E mem p v) : AccRM E mem p v :=
  accRM_of E (arith_tables E) (arith_fwd E) mem p v h

/-- With conjuncts 1 and 2 proved, L21d's `ArithOK` reduces to L22e's conjunct `MvIvOK`. -/
theorem arithOK_of_mvIv (E : Env3) (hR : MvIvOK E) : ArithOK E :=
  arithOK_of_split E (arith_tables E) (arith_fwd E) hR

theorem kernelSpecs_of_mvIv (E : Env3) (C : ECode E) (hR : MvIvOK E) : L21d.K.KernelSpecs E :=
  kernelSpecs_of_split E C (arith_tables E) (arith_fwd E) hR

end L22d
