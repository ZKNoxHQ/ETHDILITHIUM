/- SPDX-License-Identifier: MIT
   The nodes of n rounds, a valuation that satisfies them, and Keccak-f on the four states. -/
import X4.Round

set_option autoImplicit false

namespace X4
open MLDSA.KS MLDSA.KS.Host MLDSA.KS.Helper

/-- The text of a round: nodes, values, position of the output words. -/
structure Txt where
  rel : List Nd
  vals : (Nat → Nat) → Nat → List Nat
  out : List Nat

def txU : Txt := ⟨relU, valsU wO, outU⟩
def txL : Txt := ⟨relL, valsL wO, outL⟩

structure TxtOK (T : Txt) : Prop where
  len : T.rel.length = 213
  vlen : ∀ I rc, (T.vals I rc).length = 213
  sem : ∀ I rc, T.rel.map (ev (env (T.vals I rc) I rc)) = T.vals I rc
  olen : T.out.length = 25
  olt : ∀ j, j < 25 → T.out.getD j 0 < 213
  outv : ∀ I rc j, j < 25 → (T.vals I rc).getD (T.out.getD j 0) 0 = oW I rc j
  lt : ∀ I rc, (∀ i, I i < 2 ^ 256) → rc < 2 ^ 256 → ∀ v ∈ T.vals I rc, v < 2 ^ 256

/-- The output words of the round whose first node is b. -/
def outs (T : Txt) (b : Nat) : List AV := T.out.map fun k => .n (b + k)

/-- The nodes of n rounds from round r on. -/
def rounds (T : Txt) (rcA : Nat → AV) : Nat → Nat → Nat → List AV → List Nd
  | 0, _, _, _ => []
  | n + 1, r, b, ins => T.rel.map (renN ins (rcA r) b) ++ rounds T rcA n (r + 1) (b + 213) (outs T b)

theorem dn_ren (val : Nat → Nat) (ins : List AV) (rcA : AV) (b : Nat) (I : Nat → Nat) (rc : Nat)
    (vs : List Nat) (hi : ∀ i, i < 25 → dn val (ins.getD i (.c 0)) = I i) (hr : dn val rcA = rc)
    (hv : ∀ k, val (b + k) = vs.getD k 0 ∨ 213 ≤ k) (a : AV) (ha : ∀ i, a = .n i → i < 26 + 213) :
    dn val (renA ins rcA b a) = dn (env vs I rc) a := by
  cases a with
  | c v => rfl
  | n i =>
    have := ha i rfl
    show dn val (if i < 25 then ins.getD i (.c 0) else if i = 25 then rcA else .n (b + (i - 26))) = env vs I rc i
    unfold env
    by_cases h : i < 25
    · rw [if_pos h, if_pos h]; exact hi i h
    · by_cases h' : i = 25
      · rw [if_neg h, if_neg h, if_pos h', if_pos h']; exact hr
      · rw [if_neg h, if_neg h, if_neg h', if_neg h']
        rcases hv (i - 26) with h1 | h1
        · exact h1
        · omega

def argsLt (n : Nat) : Nd → Bool
  | .not a => lt1 a
  | .and a b | .or a b | .xor a b | .shl a b | .shr a b => lt1 a && lt1 b
where lt1 : AV → Bool
  | .c _ => true
  | .n i => decide (i < n)

theorem ev_ren (val : Nat → Nat) (ins : List AV) (rcA : AV) (b : Nat) (e : Nat → Nat)
    (h : ∀ a, argsLt.lt1 239 a = true → dn val (renA ins rcA b a) = dn e a) (nd : Nd) (hn : argsLt 239 nd = true) :
    ev val (renN ins rcA b nd) = ev e nd := by
  cases nd <;> simp only [argsLt, Bool.and_eq_true] at hn <;> simp only [renN, ev]
  · rw [h _ hn]
  all_goals rw [h _ hn.1, h _ hn.2]

theorem sat_append (val : Nat → Nat) (b : Nat) (l1 l2 : List Nd) (h1 : Sat val b l1) (h2 : Sat val (b + l1.length) l2) :
    Sat val b (l1 ++ l2) := by
  intro k nd hk
  by_cases h : k < l1.length
  · rw [List.getElem?_append_left h] at hk; exact h1 k nd hk
  · rw [List.getElem?_append_right (by omega)] at hk
    have := h2 _ nd hk
    rwa [show b + l1.length + (k - l1.length) = b + k by omega] at this

theorem sat_round (T : Txt) (H : TxtOK T) (hargs : T.rel.all (argsLt 239) = true) (val : Nat → Nat) (ins : List AV)
    (rcA : AV) (b : Nat) (I : Nat → Nat) (rc : Nat) (hi : ∀ i, i < 25 → dn val (ins.getD i (.c 0)) = I i)
    (hr : dn val rcA = rc) (hv : ∀ k, k < 213 → val (b + k) = (T.vals I rc).getD k 0) :
    Sat val b (T.rel.map (renN ins rcA b)) := by
  intro k nd hk
  rw [List.getElem?_map] at hk
  cases h : T.rel[k]? with
  | none => rw [h] at hk; cases hk
  | some n0 =>
    rw [h] at hk
    simp only [Option.map_some, Option.some.injEq] at hk
    subst hk
    have hk' : k < 213 := by
      rw [← H.len]
      rcases Nat.lt_or_ge k T.rel.length with h1 | h1
      · exact h1
      · rw [List.getElem?_eq_none h1] at h; cases h
    rw [hv k hk', ← H.sem I rc, List.getD_eq_getElem?_getD, List.getElem?_map, h]
    refine (ev_ren val ins rcA b _ (fun a ha => ?_) n0 (List.all_eq_true.mp hargs _ (List.mem_of_getElem? h))).symm
    refine dn_ren val ins rcA b I rc _ hi hr (fun j => ?_) a (fun i hi' => ?_)
    · by_cases hj : j < 213
      · exact Or.inl (hv j hj)
      · exact Or.inr (by omega)
    · subst hi'; simpa [argsLt.lt1] using ha

/-- Words before round r. -/
def WS (rcs : Nat → Nat) (I0 : Nat → Nat) : Nat → Nat → Nat
  | 0 => I0
  | r + 1 => oW (WS rcs I0 r) (rcs r)

theorem WS_lt (rcs I0 : Nat → Nat) (h0 : ∀ i, I0 i < 2 ^ 256) (hr : ∀ r, rcs r < 2 ^ 256) (r : Nat) :
    ∀ i, WS rcs I0 r i < 2 ^ 256 := by
  induction r with
  | zero => exact h0
  | succ r ih => exact fun i => oW_lt _ ih _ (hr r) i

theorem outs_getD (T : Txt) (H : TxtOK T) (val : Nat → Nat) (b j : Nat) (hj : j < 25) :
    dn val ((outs T b).getD j (.c 0)) = val (b + T.out.getD j 0) := by
  unfold outs
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getD_eq_getElem?_getD]
  rw [List.getElem?_eq_getElem (by rw [H.olen]; exact hj)]
  rfl

theorem sat_rounds (T : Txt) (H : TxtOK T) (hargs : T.rel.all (argsLt 239) = true) (val : Nat → Nat) (rcA : Nat → AV)
    (rcs I0 : Nat → Nat) (hrc : ∀ r, dn val (rcA r) = rcs r) (n : Nat) : ∀ (r b : Nat) (ins : List AV),
    (∀ i, i < 25 → dn val (ins.getD i (.c 0)) = WS rcs I0 r i) →
    (∀ s k, s < n → k < 213 → val (b + 213 * s + k) = (T.vals (WS rcs I0 (r + s)) (rcs (r + s))).getD k 0) →
    Sat val b (rounds T rcA n r b ins) := by
  induction n with
  | zero => intro r b ins _ _ k nd hk; cases hk
  | succ n ih =>
    intro r b ins hi hv
    refine sat_append val b _ _ ?_ ?_
    · refine sat_round T H hargs val ins (rcA r) b _ (rcs r) hi (hrc r) (fun k hk => ?_)
      have := hv 0 k (by omega) hk
      simpa using this
    · rw [List.length_map, H.len]
      apply ih
      · intro i hi'
        rw [outs_getD T H val b i hi']
        have := hv 0 (T.out.getD i 0) (by omega) (H.olt i hi')
        rw [Nat.mul_zero, Nat.add_zero, Nat.add_zero] at this
        rw [this, H.outv _ _ i hi']
        rfl
      · intro s k hs hk
        have := hv (s + 1) k (by omega) hk
        rw [show b + 213 + 213 * s + k = b + 213 * (s + 1) + k by omega, show r + 1 + s = r + (s + 1) by omega]
        exact this

/-- The valuation: `ini` below b, then the values of the rounds. -/
def valR (T : Txt) (rcs I0 : Nat → Nat) (b r : Nat) (ini : Nat → Nat) (i : Nat) : Nat :=
  if i < b then ini i else (T.vals (WS rcs I0 (r + (i - b) / 213)) (rcs (r + (i - b) / 213))).getD ((i - b) % 213) 0

theorem valR_lt (T : Txt) (H : TxtOK T) (rcs I0 : Nat → Nat) (b r : Nat) (ini : Nat → Nat) (hi : ∀ i, ini i < 2 ^ 256)
    (h0 : ∀ i, I0 i < 2 ^ 256) (hr : ∀ r, rcs r < 2 ^ 256) (i : Nat) : valR T rcs I0 b r ini i < 2 ^ 256 := by
  unfold valR
  split
  · exact hi i
  · rw [List.getD_eq_getElem?_getD]
    cases h : (T.vals (WS rcs I0 (r + (i - b) / 213)) (rcs (r + (i - b) / 213)))[(i - b) % 213]? with
    | none => exact Nat.two_pow_pos _
    | some v => exact H.lt _ _ (WS_lt rcs I0 h0 hr _) (hr _) v (List.mem_of_getElem? h)

theorem valR_node (T : Txt) (rcs I0 : Nat → Nat) (b r : Nat) (ini : Nat → Nat) (s k : Nat) (hk : k < 213) :
    valR T rcs I0 b r ini (b + 213 * s + k) = (T.vals (WS rcs I0 (r + s)) (rcs (r + s))).getD k 0 := by
  unfold valR
  rw [if_neg (by omega), show (b + 213 * s + k - b) / 213 = s by omega, show (b + 213 * s + k - b) % 213 = k by omega]

/-- Words after the last of n rounds, read at the output nodes. -/
theorem valR_out (T : Txt) (H : TxtOK T) (rcs I0 : Nat → Nat) (b r : Nat) (ini : Nat → Nat) (n j : Nat) (hj : j < 25) :
    dn (valR T rcs I0 b r ini) ((outs T (b + 213 * n)).getD j (.c 0)) = WS rcs I0 (r + n + 1) j := by
  rw [outs_getD T H _ _ j hj, valR_node _ _ _ _ _ _ _ _ (H.olt j hj), H.outv _ _ j hj]
  rfl

/-! The two texts. -/

theorem relU_args : txU.rel.all (argsLt 239) = true := by decide +kernel
theorem relL_args : txL.rel.all (argsLt 239) = true := by decide +kernel

theorem outU_vals (I : Nat → Nat) (rc : Nat) :
    (List.range 25).map (fun j => (valsU wO I rc).getD (outU.getD j 0) 0) = (List.range 25).map (oW I rc) := by
  rw [outU_G]; exact List.map_congr_left fun j _ => oG_w I rc j
theorem outL_vals (I : Nat → Nat) (rc : Nat) :
    (List.range 25).map (fun j => (valsL wO I rc).getD (outL.getD j 0) 0) =
      oW I rc 0 :: (List.range 24).map (fun j => oW I rc (j + 1)) := by
  rw [outL_G, chG_w, show wO.xor (chW I 0) rc = oW I rc 0 from Nat.xor_comm _ _]
  exact congrArg _ (List.map_congr_left fun j _ => oG_w I rc (j + 1))

theorem map_range_eq {f g : Nat → Nat} (n : Nat) (h : (List.range n).map f = (List.range n).map g) (j : Nat) (hj : j < n) :
    f j = g j := by
  have := congrArg (fun l => l[j]?) h
  simpa [hj] using this

theorem valsU_lt (I : Nat → Nat) (rc : Nat) (hI : ∀ i, I i < 2 ^ 256) (hr : rc < 2 ^ 256) : ∀ v ∈ valsU wO I rc, v < 2 ^ 256 := by
  have h1 := pcol_lt I hI
  have h2 := dW_lt I hI
  have h3 := bW_lt I hI
  have h4 := chW_lt I hI
  have h5 := wshl_lt
  have h6 := wnot_lt
  simp only [valsU, List.forall_mem_cons, List.not_mem_nil, false_implies, implies_true, and_true, pcolG_w, rolG_w, dG_w,
    bG_w, chG_w]
  simp only [wO]
  simp only [h1, h2, h3, h4, h5, h6, rolW_lt, wshr_lt, wand_lt, wxor_lt, hI, hr, and_self]

theorem valsL_lt (I : Nat → Nat) (rc : Nat) (hI : ∀ i, I i < 2 ^ 256) (hr : rc < 2 ^ 256) : ∀ v ∈ valsL wO I rc, v < 2 ^ 256 := by
  have h1 := pcol_lt I hI
  have h2 := dW_lt I hI
  have h3 := bW_lt I hI
  have h4 := chW_lt I hI
  have h5 := wshl_lt
  have h6 := wnot_lt
  simp only [valsL, List.forall_mem_cons, List.not_mem_nil, false_implies, implies_true, and_true, pcolG_w, rolG_w, dG_w,
    bG_w, chG_w]
  simp only [wO]
  simp only [h1, h2, h3, h4, h5, h6, rolW_lt, wshr_lt, wand_lt, wxor_lt, hI, hr, and_self]

theorem okU : TxtOK txU where
  len := by decide +kernel
  vlen := fun I rc => by krfl
  sem := relU_vals
  olen := by decide
  olt := by decide
  outv := fun I rc j hj => map_range_eq 25 (outU_vals I rc) j hj
  lt := valsU_lt

theorem okL : TxtOK txL where
  len := by decide +kernel
  vlen := fun I rc => by krfl
  sem := relL_vals
  olen := by decide
  olt := by decide
  outv := by
    intro I rc j hj
    refine map_range_eq (f := fun j => (valsL wO I rc).getD (outL.getD j 0) 0) (g := oW I rc) 25 ?_ j hj
    exact (outL_vals I rc).trans rfl
  lt := valsL_lt

/-! The 24 rounds are Keccak-f on each state. -/

/-- The constant of round r, interleaved four times. -/
def rcW (r : Nat) : Nat := ([
  0xf,
  0xf0000000f00000f0,
  0xf00000000000000000000000000000000000000000000000f0000000f000f0f0,
  0xf0000000000000000000000000000000f000000000000000f000000000000000,
  0xf0000000f000f0ff,
  0xf000000000000000000000000000000f,
  0xf0000000000000000000000000000000f000000000000000f0000000f000000f,
  0xf00000000000000000000000000000000000000000000000f00000000000f00f,
  0xf000f0f0,
  0xf000f000,
  0xf000000000000000f00000000000f00f,
  0xf000000000000000000000000000f0f0,
  0xf000000000000000f0000000f000f0ff,
  0xf0000000000000000000000000000000000000000000000000000000f000f0ff,
  0xf00000000000000000000000000000000000000000000000f0000000f000f00f,
  0xf00000000000000000000000000000000000000000000000f0000000000000ff,
  0xf00000000000000000000000000000000000000000000000f0000000000000f0,
  0xf0000000000000000000000000000000000000000000000000000000f0000000,
  0xf00000000000f0f0,
  0xf0000000000000000000000000000000f000000000000000000000000000f0f0,
  0xf0000000000000000000000000000000f000000000000000f0000000f000000f,
  0xf00000000000000000000000000000000000000000000000f0000000f0000000,
  0xf000000000000000000000000000000f,
  0xf0000000000000000000000000000000f000000000000000f00000000000f000] : List Nat).getD r 0

/-- Lanes of the initial array of `keccakL`. -/
def a0Of (S : Nat → Nat) : Array UInt64 := (Array.range 25).map fun i => UInt64.ofNat (((List.range 25).map S).getD i 0)

theorem lanes_a0 (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64) (l : Nat) (hl : l < 25) :
    ((a0Of S)[l]!).toNat = S l := by
  unfold a0Of
  rw [getElem!_pos _ _ (by simp; omega)]
  simp [hl, Nat.mod_eq_of_lt (hS l hl)]

theorem lanes_fin (S : Nat → Nat) (l : Nat) : ((kRC.foldl kRound (a0Of S))[l]!).toNat = keccakF S l := by
  unfold keccakF fnOf keccakL a0Of
  generalize kRC.foldl kRound _ = arr
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, Array.getElem?_toList]
  by_cases h : l < arr.size
  · rw [getElem!_pos arr l h, Array.getElem?_eq_getElem h]; rfl
  · rw [getElem!_neg arr l h, Array.getElem?_eq_none (by omega)]; rfl

/-- The array after r rounds. -/
def aR (a0 : Array UInt64) (r : Nat) : Array UInt64 := (kRC.toList.take r).foldl kRound a0

theorem aR_succ (a0 : Array UInt64) (r : Nat) (hr : r < 24) : aR a0 (r + 1) = kRound (aR a0 r) (kRC.toList.getD r 0) := by
  unfold aR
  have h : r < kRC.toList.length := hr
  rw [List.take_succ_eq_append_getElem h, List.foldl_append, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h]
  rfl

theorem aR_24 (a0 : Array UInt64) : aR a0 24 = kRC.foldl kRound a0 := by
  unfold aR
  rw [List.take_of_length_le (Nat.le_refl 24), Array.foldl_toList]

end X4
