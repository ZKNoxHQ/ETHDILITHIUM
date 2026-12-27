/- SPDX-License-Identifier: MIT
   The draw-record path of the forward kernel (calldata of 160 bytes).

   The record holds, for each of the 49 accepted draws of SampleInBall, one
   byte for the lane of the index j and one byte for the sign. The path
   replays the insertions of SampleInBall on lanes of eight bytes, then
   falls into the challenge lift.

   move_inv: one draw, on lanes. chain: consecutive draws.
   draw_run: the whole path. On a well-formed record (DrawOK) and a memory
   that is zero on [32, 2080), the 256 lanes hold the result of the 49
   insertions `Ball.insertE` of the base model.
   fwd_draw: the kernel on a draw record returns a block that satisfies
   BlockOK for these coefficients.
   draw_noble: they are the residues of the coefficients built by the
   insertions `Ball.insertN` of the scalar reference. -/
import MLDSA.KS.Dec.DrawData
import MLDSA.KS.Dec.Call

namespace MLDSA.KS.Dec
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.Ball (lane insertE insertN)

/-! Copies of eight bytes. -/

theorem mv_in (mem : Nat → Nat) (d s i : Nat) (h : i < 8) : mv mem d s (d + i) = mem (s + i) := by
  unfold mv
  rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), Nat.add_sub_cancel_left, rm_getD _ _ _ _ h]

theorem mv_out (mem : Nat → Nat) (d s x : Nat) (h : x < d ∨ d + 8 ≤ x) : mv mem d s x = mem x := by
  unfold mv
  exact wm_out _ _ _ _ (by rw [rm_length]; exact h)

/-- The eight bytes at a hold v, most significant first. -/
def LaneAt (mem : Nat → Nat) (a v : Nat) : Prop := ∀ i, i < 8 → mem (a + i) = v / 256 ^ (7 - i) % 256

/-- The sign lanes at 0 and 8, and the lanes p < lim of the challenge. -/
structure DInv (mem : Nat → Nat) (L : Nat → Nat) (lim : Nat) : Prop where
  one : LaneAt mem 0 1
  neg : LaneAt mem 8 8380416
  lanes : ∀ p, p < lim → LaneAt mem (32 + 8 * p) (L p)

/-- The bytes k ≥ klo of the word V stored at 2079. Byte 0 shares its address with lane 255. -/
def Scr (mem : Nat → Nat) (V klo : Nat) : Prop :=
  ∀ k, klo ≤ k → k < 32 → mem (2079 + k) = V / 256 ^ (31 - k) % 256

theorem lane_lt (x : Nat) (h : x < 256) : lane x < 256 :=
  Nat.xor_lt_two_pow (n := 8) h (by decide)

theorem lane_lt255 (j : Nat) (h : j ≤ 251) : lane j < 255 := by
  have h1 := lane_lt j (by omega)
  by_cases e : lane j = 255
  · have e2 := (Ball.lane_eq j 255).mp e
    rw [show lane 255 = 252 by decide] at e2
    omega
  · omega

/-- One draw on lanes: the lane of coefficient i receives the lane of coefficient j, then the lane
    of coefficient j receives the sign. -/
theorem move_inv (mem : Nat → Nat) (L : Nat → Nat) (lim lim' i j s : Nat) (h : DInv mem L lim)
    (hs : s ≤ 1) (hsrc : lane j < lim ∨ lane j = lane i)
    (hlim : ∀ p, p < lim' → p < lim ∨ p = lane i ∨ p = lane j) :
    DInv (mv2 mem (32 + 8 * lane i) (32 + 8 * lane j) (8 * s)) (insertE i j s L) lim' := by
  have out2 (x : Nat) (hx : x < 32) : mv2 mem (32 + 8 * lane i) (32 + 8 * lane j) (8 * s) x = mem x := by
    unfold mv2
    rw [mv_out _ _ _ _ (by omega), mv_out _ _ _ _ (by omega)]
  refine ⟨fun k hk => ?_, fun k hk => ?_, fun p hp k hk => ?_⟩
  · rw [out2 _ (by omega)]; exact h.one k hk
  · rw [out2 _ (by omega)]; exact h.neg k hk
  · by_cases hpj : p = lane j
    · subst hpj
      have e : insertE i j s L (lane j) = if s % 2 = 0 then 1 else q - 1 := if_pos rfl
      rw [e]
      unfold mv2
      rw [mv_in _ _ _ _ hk, mv_out _ _ _ _ (Or.inl (by omega))]
      rcases (by omega : s = 0 ∨ s = 1) with rfl | rfl
      · exact h.one k hk
      · exact h.neg k hk
    · have e : insertE i j s L p = if p = lane i then L (lane j) else L p := if_neg hpj
      rw [e]
      unfold mv2
      rw [mv_out _ _ _ _ (by omega)]
      by_cases hpi : p = lane i
      · subst hpi
        rw [if_pos rfl, mv_in _ _ _ _ hk]
        rcases hsrc with hsrc | hsrc
        · exact h.lanes _ hsrc k hk
        · exact absurd hsrc.symm hpj
      · rw [if_neg hpi, mv_out _ _ _ _ (by omega)]
        rcases hlim p hp with h1 | h1 | h1
        · exact h.lanes p h1 k hk
        · exact absurd h1 hpi
        · exact absurd h1 hpj

theorem move_scr (mem : Nat → Nat) (V klo klo' i j s : Nat) (h : Scr mem V klo) (hk : klo ≤ klo')
    (hi : lane i ≤ 255) (hj : lane j ≤ 255)
    (h0 : klo' = 0 → lane i < 255 ∧ lane j < 255) :
    Scr (mv2 mem (32 + 8 * lane i) (32 + 8 * lane j) (8 * s)) V klo' := by
  intro k hk1 hk2
  have a : (lane i < 255 ∧ lane j < 255) ∨ 1 ≤ k := by
    by_cases h' : klo' = 0
    · exact Or.inl (h0 h')
    · exact Or.inr (by omega)
  unfold mv2
  rw [mv_out _ _ _ _ (by omega), mv_out _ _ _ _ (by omega)]
  exact h k (by omega) hk2

/-! The address of a lane, read from the scratch word. -/

set_option maxRecDepth 100000 in
theorem and2040_all : (List.range 2048).all (fun u => 2040 &&& u == 8 * (u / 8 % 256)) = true := by
  decide +kernel

theorem and2040 (y : Nat) : 2040 &&& y = 8 * (y / 8 % 256) := by
  have h1 : 2040 &&& y = 2040 &&& (y % 2048) := by
    apply Nat.eq_of_testBit_eq
    intro i
    rw [Nat.testBit_and, Nat.testBit_and, show (2048 : Nat) = 2 ^ 11 from rfl, Nat.testBit_mod_two_pow]
    by_cases hi : i < 11
    · simp [hi]
    · have : Nat.testBit 2040 i = false :=
        Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (by decide : 2040 < 2 ^ 11)
          (Nat.pow_le_pow_right (by decide) (by omega)))
      simp [this]
  have h2 := List.all_eq_true.mp and2040_all (y % 2048) (List.mem_range.mpr (Nat.mod_lt _ (by decide)))
  rw [h1, beq_iff_eq.mp h2]
  omega

theorem bt_lt (k G : Nat) : bt k G < 256 := by
  unfold bt
  split
  · exact Nat.mod_lt _ (by decide)
  · decide

theorem window (mem : Nat → Nat) (W k : Nat) (hk : k ≤ 30)
    (h0 : mem (2079 + k) = W / 32 / 256 ^ (31 - k) % 256)
    (h1 : mem (2079 + (k + 1)) = W / 32 / 256 ^ (31 - (k + 1)) % 256) :
    wand 2040 (wordAt mem (2049 + k)) = 8 * bt k W := by
  have e := wordN_add 30 2 mem (2049 + k)
  have e2 : wordN 2 mem (2049 + k + 30) = mem (2079 + k) * 256 + mem (2079 + (k + 1)) := by
    have a1 : wordN 2 mem (2049 + k + 30) =
        (wordN 0 mem (2049 + k + 30) * 256 + mem (2049 + k + 30 + 0)) * 256 + mem (2049 + k + 30 + 1) := by
      rw [show (2 : Nat) = 0 + 1 + 1 from rfl, wordN_succ, wordN_succ]
    rw [a1, show wordN 0 mem (2049 + k + 30) = 0 from rfl, show 2049 + k + 30 + 1 = 2079 + (k + 1) by omega,
      show 2049 + k + 30 + 0 = 2079 + k by omega]
    omega
  rw [wordAt_eq, show (32 : Nat) = 30 + 2 from rfl, e, e2, h0, h1]
  unfold wand bt
  rw [if_pos (by omega), and2040]
  have p : (256 : Nat) ^ (31 - k) = 256 ^ (31 - (k + 1)) * 256 := by
    rw [show 31 - k = 31 - (k + 1) + 1 by omega, Nat.pow_succ]
  rw [p, ← Nat.div_div_eq_div_mul, ← Nat.div_div_eq_div_mul]
  generalize 256 ^ (31 - (k + 1)) = P
  rw [Nat.div_div_eq_div_mul W 32 P, Nat.div_div_eq_div_mul W P 256,
    show W / (32 * P) = W / P / 32 by rw [Nat.mul_comm, Nat.div_div_eq_div_mul],
    show W / (P * 256) = W / P / 256 by rw [Nat.div_div_eq_div_mul]]
  generalize W / P = Y
  generalize wordN 30 mem (2049 + k) = X
  omega

theorem xw_eq (mem : Nat → Nat) (W k ex : Nat) (hk : k ≤ 30) (hex : ex = 0 ∨ ex = 32)
    (h0 : mem (2079 + k) = W / 32 / 256 ^ (31 - k) % 256)
    (h1 : mem (2079 + (k + 1)) = W / 32 / 256 ^ (31 - (k + 1)) % 256) :
    xw mem k ex = 8 * bt k W + ex := by
  have hb := bt_lt k W
  unfold xw
  rcases hex with rfl | rfl
  · rw [if_pos rfl, window mem W k hk h0 h1]; rfl
  · rw [if_neg (by decide), window mem W k hk h0 h1]
    show (32 + 8 * bt k W) % 2 ^ 256 = 8 * bt k W + 32
    rw [Nat.mod_eq_of_lt (by omega)]
    omega

theorem cdword_bt (cd : Nat → UInt8) (off k : Nat) (hk : k < 32) :
    bt k (cdword cd off) = (cd (off + k)).toNat := by
  have e := wordN_add (k + 1) (31 - k) (fun a => (cd a).toNat) off
  rw [show k + 1 + (31 - k) = 32 by omega] at e
  have hlt := wordN_lt (31 - k) (fun a => (cd a).toNat) (off + (k + 1)) (fun i _ => UInt8.toNat_lt _)
  have hb : (cd (off + k)).toNat < 256 := UInt8.toNat_lt _
  unfold bt
  rw [if_pos hk, cdword_eq, e, wordN_succ]
  generalize wordN (31 - k) (fun a => (cd a).toNat) (off + (k + 1)) = B at *
  generalize wordN k (fun a => (cd a).toNat) off = A
  generalize (256 : Nat) ^ (31 - k) = P at *
  have hP : 0 < P := by omega
  rw [Nat.mul_comm, Nat.mul_add_div hP, Nat.div_eq_of_lt hlt]
  show (A * 256 + (cd (off + k)).toNat + 0) % 256 = _
  omega

/-! One draw, then consecutive draws. -/

theorem kOf_le (i : Nat) (hi : i < 49) : kOf i ≤ 30 := by
  unfold kOf; split <;> omega

theorem exOf_cases (i : Nat) : exOf i = 0 ∨ exOf i = 32 := by
  unfold exOf; split
  · exact Or.inl rfl
  · exact Or.inr rfl

theorem step_inv (E : Env3) (R : List Nat) (W G i : Nat) (ops : List Op)
    (hsem : Sem E ops R (kOf i) (dstOf i) (exOf i)) (j s lim lim' klo klo' : Nat) (hi : i < 49)
    (hidx : 8 * bt (kOf i) W + exOf i = 32 + 8 * lane j) (hsg : bt (kOf i) G = 8 * s) (hs1 : s ≤ 1)
    (hjl : lane j ≤ 255) (hsrc : lane j < lim ∨ lane j = lane (207 + i))
    (hlim : ∀ p, p < lim' → p < lim ∨ p = lane (207 + i) ∨ p = lane j)
    (hk : klo ≤ kOf i) (hklo : klo ≤ klo')
    (hscr : klo' = 0 → lane (207 + i) < 255 ∧ lane j < 255)
    (mem : Nat → Nat) (L : Nat → Nat) (m : Nat) (hinv : DInv mem L lim) (hs : Scr mem (W / 32) klo) :
    ∃ mem' m', run1 E ops (.running ⟨G :: R, mem⟩, m) = (.running ⟨G :: R, mem'⟩, m') ∧
      DInv mem' (insertE (207 + i) j s L) lim' ∧ Scr mem' (W / 32) klo' := by
  obtain ⟨m', hm'⟩ := hsem G mem m
  have hk30 := kOf_le i hi
  have hx : xw mem (kOf i) (exOf i) = 32 + 8 * lane j := by
    rw [xw_eq mem W _ _ hk30 (exOf_cases i) (hs _ hk (by omega)) (hs _ (by omega) (by omega)), hidx]
  have htl : lane (207 + i) ≤ 255 := by have := lane_lt (207 + i) (by omega); omega
  refine ⟨_, m', hm', ?_, ?_⟩
  · rw [hx, hsg]
    exact move_inv mem L lim lim' (207 + i) j s hinv hs1 hsrc hlim
  · rw [hx, hsg]
    exact move_scr mem (W / 32) klo klo' (207 + i) j s hs hklo htl hjl hscr

/-- The lanes after draws a, a + 1, ..., a + n - 1, with indices js and signs ss. -/
def foldE (js ss : Nat → Nat) : Nat → Nat → (Nat → Nat) → (Nat → Nat)
  | _, 0, L => L
  | a, n + 1, L => foldE js ss (a + 1) n (insertE (207 + a) (js a) (ss a) L)

/-- The instructions of draws a, a + 1, ..., a + n - 1. -/
def seg : Nat → Nat → List Op
  | _, 0 => []
  | a, n + 1 => its a ++ seg (a + 1) n

theorem chain (E : Env3) (R : List Nat) (W G lim klo : Nat) (js ss : Nat → Nat)
    (hl0 : klo = 0 → lim ≤ 255) (hl1 : lim ≤ 256) :
    ∀ (n a : Nat), a + n ≤ 49 →
      (∀ i, a ≤ i → i < a + n → Sem E (its i) R (kOf i) (dstOf i) (exOf i) ∧
        8 * bt (kOf i) W + exOf i = 32 + 8 * lane (js i) ∧ bt (kOf i) G = 8 * ss i ∧ ss i ≤ 1 ∧
        lane (js i) < lim ∧ lane (207 + i) < lim ∧ klo ≤ kOf i) →
      ∀ (mem : Nat → Nat) (L : Nat → Nat) (m : Nat), DInv mem L lim → Scr mem (W / 32) klo →
      ∃ mem' m', run1 E (seg a n) (.running ⟨G :: R, mem⟩, m) = (.running ⟨G :: R, mem'⟩, m') ∧
        DInv mem' (foldE js ss a n L) lim ∧ Scr mem' (W / 32) klo := by
  intro n
  induction n with
  | zero => intro a _ _ mem L m hinv hs; exact ⟨mem, m, rfl, hinv, hs⟩
  | succ n ih =>
    intro a ha h mem L m hinv hs
    obtain ⟨hsem, hidx, hsg, hs1, hjl, htl, hk⟩ := h a (Nat.le_refl a) (by omega)
    obtain ⟨mem1, m1, r1, inv1, s1⟩ := step_inv E R W G a (its a) hsem (js a) (ss a) lim lim klo klo (by omega)
      hidx hsg hs1 (by omega) (Or.inl hjl) (fun p hp => Or.inl hp) hk (Nat.le_refl _)
      (fun h0 => ⟨by have := hl0 h0; omega, by have := hl0 h0; omega⟩) mem L m hinv hs
    obtain ⟨mem2, m2, r2, inv2, s2⟩ := ih (a + 1) (by omega) (fun i h1 h2 => h i (by omega) (by omega))
      mem1 _ m1 inv1 s1
    refine ⟨mem2, m2, ?_, inv2, s2⟩
    show run1 E (its a ++ seg (a + 1) n) _ = _
    rw [run1_append, r1, r2]

theorem foldE_add (js ss : Nat → Nat) (n k : Nat) : ∀ (a : Nat) (L : Nat → Nat),
    foldE js ss a (n + k) L = foldE js ss (a + n) k (foldE js ss a n L) := by
  induction n with
  | zero => intro a L; rw [Nat.zero_add]; rfl
  | succ n ih =>
    intro a L
    rw [show n + 1 + k = (n + k) + 1 by omega]
    show foldE js ss (a + 1) (n + k) _ = _
    rw [ih, show a + 1 + n = a + (n + 1) by omega]
    rfl

theorem insertE_lt (i j s : Nat) (L : Nat → Nat) (h : ∀ p, L p < q) (p : Nat) : insertE i j s L p < q := by
  unfold insertE
  split
  · split <;> decide
  · split
    · exact h _
    · exact h _

theorem foldE_lt (js ss : Nat → Nat) (n : Nat) : ∀ (a : Nat) (L : Nat → Nat), (∀ p, L p < q) →
    ∀ p, foldE js ss a n L p < q := by
  induction n with
  | zero => intro a L h; exact h
  | succ n ih => intro a L h; exact ih (a + 1) _ (insertE_lt _ _ _ L h)

/-! The record. -/

/-- Draw i of the record: the lane of the index j, at most 207 + i, with an offset of four lanes on
    the first 45 draws, and eight times the sign bit. -/
structure DrawOK (cd : Nat → UInt8) (i j s : Nat) : Prop where
  idx : (cd (if i < 24 then 32 + i else 72 + i)).toNat = if i < 45 then lane j + 4 else lane j
  le : j ≤ 207 + i
  sgn : (cd (if i < 24 then 64 + i else 104 + i)).toNat = 8 * s
  bit : s ≤ 1

/-- The instructions of the path: bytes [10032, 10965) of the kernel. -/
def drawSeg : List Op := drawHead ++ (seg 0 24 ++ (drawMid ++ (seg 24 21 ++ (its 45 ++ seg 46 3))))

set_option maxRecDepth 1000000 in
theorem draw_code : eqNL ((assemble drawSeg).map UInt8.toNat) drawB = true ∧ seg3OK drawSeg = true ∧
    drawB.length = 933 := by decide +kernel

theorem head_run (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E drawHead (.running ⟨S, mem⟩, m) =
      (.running ⟨cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S,
        mstore (mstore mem 0 SENT) 2079 (cdword E.toEnv.cd 32 / 32)⟩, m') := ⟨_, rfl⟩

theorem mid_run (E : Env3) (G : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E drawMid (.running ⟨G :: 5 :: 8 :: 2040 :: S, mem⟩, m) =
      (.running ⟨cdword E.toEnv.cd 128 :: G :: 5 :: 8 :: 2040 :: S,
        mstore mem 2079 (cdword E.toEnv.cd 96 / 32)⟩, m') := ⟨_, rfl⟩

theorem sent_one : ∀ i, i < 8 → SENT / 256 ^ (0 + 31 - (0 + i)) % 256 = 1 / 256 ^ (7 - i) % 256 := by
  decide +kernel

theorem sent_neg : ∀ i, i < 8 → SENT / 256 ^ (0 + 31 - (8 + i)) % 256 = 8380416 / 256 ^ (7 - i) % 256 := by
  decide +kernel

theorem scr_store (mem : Nat → Nat) (V : Nat) : Scr (mstore mem 2079 V) V 0 := by
  intro k _ hk
  unfold mstore
  rw [if_pos (by omega), show 2079 + 31 - (2079 + k) = 31 - k by omega]

theorem inv_store (mem : Nat → Nat) (L : Nat → Nat) (V : Nat) (h : DInv mem L 255) :
    DInv (mstore mem 2079 V) L 255 := by
  refine ⟨fun k hk => ?_, fun k hk => ?_, fun p hp k hk => ?_⟩
  · unfold mstore; rw [if_neg (by omega)]; exact h.one k hk
  · unfold mstore; rw [if_neg (by omega)]; exact h.neg k hk
  · unfold mstore; rw [if_neg (by omega)]; exact h.lanes p hp k hk

theorem inv_head (mem : Nat → Nat) (V : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    DInv (mstore (mstore mem 0 SENT) 2079 V) (fun _ => 0) 255 := by
  refine ⟨fun k hk => ?_, fun k hk => ?_, fun p hp k hk => ?_⟩
  · unfold mstore; rw [if_neg (by omega), if_pos (by omega)]; exact sent_one k hk
  · unfold mstore; rw [if_neg (by omega), if_pos (by omega)]; exact sent_neg k hk
  · unfold mstore; rw [if_neg (by omega), if_neg (by omega), hmem _ (by omega) (by omega)]
    simp

theorem lane252 : lane (207 + 45) = 255 := by decide

/-- The record of a draw of the first half, as the conditions of `step_inv`. -/
theorem condA (cd : Nat → UInt8) (i j s : Nat) (hi : i < 24) (r : DrawOK cd i j s) :
    8 * bt (kOf i) (cdword cd 32) + exOf i = 32 + 8 * lane j ∧ bt (kOf i) (cdword cd 64) = 8 * s ∧ s ≤ 1 := by
  have i1 := r.idx
  have s1 := r.sgn
  rw [if_pos hi] at i1 s1
  rw [if_pos (by omega)] at i1
  have hk : kOf i = i := if_pos hi
  have he : exOf i = 0 := if_pos (by omega)
  rw [hk, he, cdword_bt _ _ _ (by omega), cdword_bt _ _ _ (by omega), i1, s1]
  exact ⟨by omega, rfl, r.bit⟩

/-- The same for the second half. -/
theorem condB (cd : Nat → UInt8) (i j s : Nat) (h24 : 24 ≤ i) (hi : i < 49) (r : DrawOK cd i j s) :
    8 * bt (kOf i) (cdword cd 96) + exOf i = 32 + 8 * lane j ∧ bt (kOf i) (cdword cd 128) = 8 * s ∧ s ≤ 1 := by
  have i1 := r.idx
  have s1 := r.sgn
  rw [if_neg (by omega)] at i1 s1
  have hk : kOf i = i - 24 := if_neg (by omega)
  rw [hk, cdword_bt _ _ _ (by omega), cdword_bt _ _ _ (by omega), show 96 + (i - 24) = 72 + i by omega,
    show 128 + (i - 24) = 104 + i by omega, i1, s1]
  by_cases h45 : i < 45
  · have he : exOf i = 0 := if_pos h45
    rw [he, if_pos h45]
    exact ⟨by omega, rfl, r.bit⟩
  · have he : exOf i = 32 := if_neg h45
    rw [he, if_neg h45]
    exact ⟨by omega, rfl, r.bit⟩

theorem foldE_split (js ss : Nat → Nat) (a n k t : Nat) (L : Nat → Nat) (h : t = n + k) :
    foldE js ss a t L = foldE js ss (a + n) k (foldE js ss a n L) := by
  subst h; exact foldE_add js ss n k a L

theorem foldE_one (js ss : Nat → Nat) (a n : Nat) (L : Nat → Nat) :
    foldE js ss a (n + 1) L = foldE js ss (a + 1) n (insertE (207 + a) (js a) (ss a) L) := rfl

/-- The 49 draws in the four groups of `draw_run`. -/
theorem fold49 (js ss : Nat → Nat) (L : Nat → Nat) : foldE js ss 0 49 L =
    foldE js ss 46 3 (insertE (207 + 45) (js 45) (ss 45) (foldE js ss 24 21 (foldE js ss 0 24 L))) := by
  rw [foldE_split js ss 0 24 25 49 _ rfl, foldE_split js ss (0 + 24) 21 4 25 _ rfl, Nat.zero_add]
  exact foldE_one js ss 45 3 _

/-- The whole path on lanes. -/
theorem draw_run (E : Env3) (js ss : Nat → Nat) (hrec : ∀ i, i < 49 → DrawOK E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (m : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ mem' m', run1 E drawSeg (.running ⟨S, mem⟩, m) =
        (.running ⟨cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S, mem'⟩, m') ∧
      DInv mem' (foldE js ss 0 49 (fun _ => 0)) 256 := by
  have low (i : Nat) (hi : i < 45) : lane (js i) < 255 ∧ lane (207 + i) < 255 :=
    ⟨lane_lt255 _ (by have := (hrec i (by omega)).le; omega), lane_lt255 _ (by omega)⟩
  have any (i : Nat) (hi : i < 49) : lane (js i) < 256 ∧ lane (207 + i) < 256 :=
    ⟨lane_lt _ (by have := (hrec i hi).le; omega), lane_lt _ (by omega)⟩
  -- head
  obtain ⟨m0, r0⟩ := head_run E S mem m
  have inv0 := inv_head mem (cdword E.toEnv.cd 32 / 32) hmem
  have scr0 := scr_store (mstore mem 0 SENT) (cdword E.toEnv.cd 32 / 32)
  -- draws 0 to 23
  obtain ⟨mem1, m1, r1, inv1, _⟩ := chain E (5 :: 8 :: 2040 :: S) (cdword E.toEnv.cd 32) (cdword E.toEnv.cd 64)
    255 0 js ss (fun _ => Nat.le_refl _) (by decide) 24 0 (by decide)
    (fun i _ hi => by
      obtain ⟨c1, c2, c3⟩ := condA E.toEnv.cd i _ _ (by omega) (hrec i (by omega))
      exact ⟨semA E S i (by omega), c1, c2, c3, (low i (by omega)).1, (low i (by omega)).2, Nat.zero_le _⟩)
    _ _ m0 inv0 scr0
  -- second half of the record
  obtain ⟨m2, r2⟩ := mid_run E (cdword E.toEnv.cd 64) S mem1 m1
  have inv2 := inv_store mem1 _ (cdword E.toEnv.cd 96 / 32) inv1
  have scr2 := scr_store mem1 (cdword E.toEnv.cd 96 / 32)
  -- draws 24 to 44
  obtain ⟨mem3, m3, r3, inv3, scr3⟩ := chain E (cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S)
    (cdword E.toEnv.cd 96) (cdword E.toEnv.cd 128) 255 0 js ss (fun _ => Nat.le_refl _) (by decide) 21 24 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3⟩ := condB E.toEnv.cd i _ _ (by omega) (by omega) (hrec i (by omega))
      exact ⟨semB E _ S i h1 (by omega), c1, c2, c3, (low i (by omega)).1, (low i (by omega)).2, Nat.zero_le _⟩)
    _ _ m2 inv2 scr2
  -- draw 45 writes lane 255
  obtain ⟨c1, c2, c3⟩ := condB E.toEnv.cd 45 _ _ (by decide) (by decide) (hrec 45 (by decide))
  obtain ⟨mem4, m4, r4, inv4, scr4⟩ := step_inv E (cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S)
    (cdword E.toEnv.cd 96) (cdword E.toEnv.cd 128) 45 (its 45) (semB E _ S 45 (by decide) (by decide))
    (js 45) (ss 45) 255 256 0 1 (by decide) c1 c2 c3 (by have := (any 45 (by decide)).1; omega)
    (by
      have hle := (hrec 45 (by decide)).le
      by_cases e : js 45 = 252
      · exact Or.inr (by rw [e])
      · exact Or.inl (lane_lt255 _ (by omega)))
    (fun p hp => by rw [lane252]; omega) (Nat.zero_le _) (by decide) (fun h => absurd h (by decide))
    mem3 _ m3 inv3 scr3
  -- draws 46 to 48
  obtain ⟨mem5, m5, r5, inv5, _⟩ := chain E (cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S)
    (cdword E.toEnv.cd 96) (cdword E.toEnv.cd 128) 256 1 js ss (fun h => absurd h (by decide)) (Nat.le_refl _) 3 46
    (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3⟩ := condB E.toEnv.cd i _ _ (by omega) (by omega) (hrec i (by omega))
      refine ⟨semB E _ S i (by omega) (by omega), c1, c2, c3, (any i (by omega)).1, (any i (by omega)).2, ?_⟩
      unfold kOf; rw [if_neg (by omega)]; omega)
    mem4 _ m4 inv4 scr4
  refine ⟨mem5, m5, ?_, ?_⟩
  · unfold drawSeg
    rw [run1_append, r0, run1_append, r1, run1_append, r2, run1_append, r3, run1_append, r4, r5]
  · rw [fold49]
    exact inv5

/-! From lanes to the words of the challenge lift. -/

theorem lane_wordN (mem : Nat → Nat) (a v : Nat) (h : LaneAt mem a v) (k : Nat) (hk : k ≤ 8) :
    wordN k mem a = v / 256 ^ (8 - k) % 256 ^ k := by
  induction k with
  | zero => simp [wordN, Nat.mod_one]
  | succ k ih =>
    rw [wordN_succ, ih (by omega), h k (by omega)]
    generalize he : 7 - k = e
    have e1 : 8 - k = e + 1 := by omega
    have e2 : 8 - (k + 1) = e := by omega
    rw [e1, e2, Nat.pow_succ, ← Nat.div_div_eq_div_mul]
    generalize v / 256 ^ e = X
    rw [Nat.pow_succ, Nat.mul_comm (256 ^ k) 256, Nat.mod_mul]
    omega

theorem lane_word (mem : Nat → Nat) (a v : Nat) (h : LaneAt mem a v) (hv : v < 2 ^ 64) : wordN 8 mem a = v := by
  rw [lane_wordN mem a v h 8 (Nat.le_refl _), show 8 - 8 = 0 from rfl, Nat.pow_zero, Nat.div_one,
    Nat.mod_eq_of_lt (by rw [show (256 : Nat) ^ 8 = 2 ^ 64 by decide]; exact hv)]

theorem lanes_word (mem : Nat → Nat) (a v0 v1 v2 v3 : Nat) (h3 : LaneAt mem a v3) (h2 : LaneAt mem (a + 8) v2)
    (h1 : LaneAt mem (a + 16) v1) (h0 : LaneAt mem (a + 24) v0)
    (b0 : v0 < 2 ^ 64) (b1 : v1 < 2 ^ 64) (b2 : v2 < 2 ^ 64) (b3 : v3 < 2 ^ 64) :
    wordAt mem a = pk v0 v1 v2 v3 := by
  have e1 := wordN_add 24 8 mem a
  have e2 := wordN_add 16 8 mem a
  have e3 := wordN_add 8 8 mem a
  rw [wordAt_eq, show (32 : Nat) = 24 + 8 from rfl, e1, show (24 : Nat) = 16 + 8 from rfl, e2,
    show (16 : Nat) = 8 + 8 from rfl, e3, lane_word mem a v3 h3 b3, lane_word mem (a + 8) v2 h2 b2,
    show a + (8 + 8) = a + 16 from rfl, lane_word mem (a + 16) v1 h1 b1,
    show a + (8 + 8 + 8) = a + 24 from rfl, lane_word mem (a + 24) v0 h0 b0]
  unfold pk
  rw [show (256 : Nat) ^ 8 = 18446744073709551616 by decide]
  omega

theorem lane4 : ∀ n, n < 64 → lane (4 * n) = 4 * n + 3 ∧ lane (4 * n + 1) = 4 * n + 2 ∧
    lane (4 * n + 2) = 4 * n + 1 ∧ lane (4 * n + 3) = 4 * n := by decide

/-- The challenge of a record: coefficient k is in lane k xor 3. -/
def drawC (js ss : Nat → Nat) : Nat → Nat := Ball.unpack (foldE js ss 0 49 (fun _ => 0))

theorem drawC_lt (js ss : Nat → Nat) (k : Nat) : drawC js ss k < 8380417 :=
  foldE_lt js ss 49 0 _ (fun _ => by decide) _

theorem draw_words (mem : Nat → Nat) (js ss : Nat → Nat) (h : DInv mem (foldE js ss 0 49 (fun _ => 0)) 256)
    (n : Nat) (hn : n < 64) :
    wordAt mem (32 * (n + 1)) =
      pk (drawC js ss (4 * n)) (drawC js ss (4 * n + 1)) (drawC js ss (4 * n + 2)) (drawC js ss (4 * n + 3)) := by
  obtain ⟨l0, l1, l2, l3⟩ := lane4 n hn
  have b (p : Nat) : foldE js ss 0 49 (fun _ => 0) p < 2 ^ 64 :=
    Nat.lt_trans (foldE_lt js ss 49 0 _ (fun _ => by decide) p) (by decide)
  unfold drawC Ball.unpack
  rw [l0, l1, l2, l3]
  apply lanes_word
  · have := h.lanes (4 * n) (by omega)
    rw [show 32 + 8 * (4 * n) = 32 * (n + 1) by omega] at this
    exact this
  · have := h.lanes (4 * n + 1) (by omega)
    rw [show 32 + 8 * (4 * n + 1) = 32 * (n + 1) + 8 by omega] at this
    exact this
  · have := h.lanes (4 * n + 2) (by omega)
    rw [show 32 + 8 * (4 * n + 2) = 32 * (n + 1) + 16 by omega] at this
    exact this
  · have := h.lanes (4 * n + 3) (by omega)
    rw [show 32 + 8 * (4 * n + 3) = 32 * (n + 1) + 24 by omega] at this
    exact this
  all_goals exact b _

/-! The kernel on a draw record. -/

/-- The code of the draw-record path of the kernel at kb. -/
structure DrawCode (E : Env3) (kb : Nat) : Prop where
  entry : CodeAt E.toEnv.code kb ((assemble (entryOps kb)).map UInt8.toNat)
  entryJ : E.toEnv.code (kb + 8) = 0x57
  otherD : E.toEnv.jd (kb + 10002) = true
  otherJ : E.toEnv.code (kb + 10002) = 0x5b
  hint : CodeAt E.toEnv.code (kb + 10003) ((assemble (sizeOps 93 (kb + 11305))).map UInt8.toNat)
  hintJ : E.toEnv.code (kb + 10010) = 0x57
  draw : CodeAt E.toEnv.code (kb + 10011) ((assemble (sizeOps 160 (kb + 10031))).map UInt8.toNat)
  drawJ : E.toEnv.code (kb + 10018) = 0x57
  recD : E.toEnv.jd (kb + 10031) = true
  recJ : E.toEnv.code (kb + 10031) = 0x5b
  path : CodeAt E.toEnv.code (kb + 10032) drawB
  liftJ : E.toEnv.code (kb + 10965) = 0x5b
  lift : CodeAt E.toEnv.code (kb + 10966) liftB
  liftP : CodeAt E.toEnv.code (kb + 11301) [0x61, (kb + 3820) / 256, (kb + 3820) % 256, 0x56]
  bodyD : E.toEnv.jd (kb + 3820) = true
  bodyJ : E.toEnv.code (kb + 3820) = 0x5b
  body : CodeAt E.toEnv.code (kb + 3821) bodyB
  bodyR : E.toEnv.code (kb + 9992) = 0xf3

/-- The forward kernel on a draw record. -/
theorem fwd_draw (E : Env3) (kb : Nat) (hkb : kb + 11305 < 65536) (C : DrawCode E kb) (hsz : E.cdsize = 160)
    (js ss : Nat → Nat) (hrec : ∀ i, i < 49 → DrawOK E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC js ss) B := by
  obtain ⟨hcode, hplain, hlen⟩ := draw_code
  have hbytes := eqNL_eq _ _ hcode
  have hlen' : (assemble drawSeg).length = 933 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have s1 := reach3_seg E (entryOps kb) (entry_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry (entry_run E kb S mem)
  rw [show (assemble (entryOps kb)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (kb + 8) (kb + 10002) _ S mem rds 0 C.entryJ
    (xor_ne 644 E.cdsize (by rw [hsz]; decide)) C.otherD)
  have s3 := reach3_step (st3_jumpdest E (kb + 10002) S mem rds 0 C.otherJ)
  have s4 := reach3_seg E (sizeOps 93 (kb + 11305)) (size_plain _ _ (by decide) (by omega)) (kb + 10002 + 1) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 93 (kb + 11305))).length = 7 from rfl, if_neg (by rw [hsz]; decide),
    show kb + 10002 + 1 + 7 = kb + 10010 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10010) (kb + 11305) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10031)) (size_plain _ _ (by decide) (by omega)) (kb + 10010 + 1) S mem rds 0
    _ _ 0 C.draw (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10031))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10010 + 1 + 7 = kb + 10018 by omega] at s6
  have s7 := reach3_step (st3_jumpi_yes E (kb + 10018) (kb + 10031) 1 S mem rds 0 C.drawJ (by decide) C.recD)
  have s8 := reach3_step (st3_jumpdest E (kb + 10031) S mem rds 0 C.recJ)
  obtain ⟨mem', m1, hrun, hinv⟩ := draw_run E js ss hrec S mem 0 hmem
  have s9 := reach3_seg E drawSeg (seg3OK_sound drawSeg hplain) (kb + 10031 + 1) S mem rds 0 _ _ m1
    (by rw [hbytes]; exact C.path) hrun
  rw [hlen', show kb + 10031 + 1 + 933 = kb + 10965 by omega] at s9
  obtain ⟨B, hB, hok⟩ := fwd_lift_ret E.toEnv kb C.liftJ C.lift C.liftP C.bodyD C.bodyJ C.body C.bodyR
    (cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S) mem' rds (drawC js ss)
    (fun k _ => drawC_lt js ss k) (draw_words mem' js ss hinv)
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ m1 (.ret B) hB (fun h => by cases h)
  exact ⟨B, m', reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 hm')))))))), hok⟩

/-- DFQ65X2 called with the selector 0xface6501 and a draw record. -/
theorem dfq65x2_draw (E : Env3) (D : DispX E) (C : DrawCode E 1037) (hsel : selector E.toEnv.cd = 0xface6501)
    (hsz : E.cdsize = 160) (js ss : Nat → Nat) (hrec : ∀ i, i < 49 → DrawOK E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC js ss) B := by
  obtain ⟨B, m', hB, hok⟩ := fwd_draw E 1037 (by decide) C hsz js ss hrec [] mem rds hmem
  exact ⟨B, m', reach3_trans (x2_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ65G2 called with the selector 0xface6501 and a draw record. -/
theorem dfq65g2_draw (E : Env3) (D : DispG E) (C : DrawCode E 40162) (hsel : selector E.toEnv.cd = 0xface6501)
    (hsz : E.cdsize = 160) (js ss : Nat → Nat) (hrec : ∀ i, i < 49 → DrawOK E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC js ss) B := by
  obtain ⟨B, m', hB, hok⟩ := fwd_draw E 40162 (by decide) C hsz js ss hrec _ mem rds hmem
  exact ⟨B, m', reach3_trans (g2_dispatch E D hsel mem rds) hB, hok⟩

/-! The scalar reference. -/

/-- The signed coefficients after the insertions a, a + 1, ..., a + n - 1 of SampleInBall. -/
def foldN (js ss : Nat → Nat) : Nat → Nat → Ball.Signed → Ball.Signed
  | _, 0, p => p
  | a, n + 1, p => foldN js ss (a + 1) n (insertN (207 + a) (js a) (ss a) p)

theorem fold_pack (js ss : Nat → Nat) (n : Nat) : ∀ (a : Nat) (p : Ball.Signed),
    foldE js ss a n (Ball.pack p) = Ball.pack (foldN js ss a n p) := by
  induction n with
  | zero => intro a p; rfl
  | succ n ih =>
    intro a p
    show foldE js ss (a + 1) n (insertE (207 + a) (js a) (ss a) (Ball.pack p)) = _
    rw [Ball.insert_eq, ih]
    rfl

/-- The challenge of a record is the residue modulo q of the polynomial built by the 49 insertions
    of the scalar SampleInBall, from the zero polynomial. -/
theorem draw_noble (js ss : Nat → Nat) (k : Nat) :
    drawC js ss k = Ball.repr (foldN js ss 0 49 (fun _ => 0) k) := by
  have e : (fun _ => 0 : Nat → Nat) = Ball.pack (fun _ => 0) := by
    funext x; rfl
  unfold drawC Ball.unpack
  rw [e, fold_pack]
  unfold Ball.pack
  rw [Ball.lane_lane]

end MLDSA.KS.Dec
