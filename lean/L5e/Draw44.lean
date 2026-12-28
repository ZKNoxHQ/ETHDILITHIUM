/- SPDX-License-Identifier: MIT
   The draw-record path of DFQ44X2 (calldata of 160 bytes).

   The record holds, for each of the 39 accepted draws of SampleInBall
   (tau = 39), one byte for the lane of the index j and one byte for the
   sign. The path (runtime [11437, 12191)) replays the insertions of
   SampleInBall on lanes of eight bytes, then falls into the challenge lift
   (12191), which jumps to the NTT body. The lane machinery (DInv, Scr,
   move_inv, move_scr, xw_eq) is the one of DFQ65X2 (MLDSA/KS/Dec/Draw).

   draw44_run: the whole path. fwd44_draw: the kernel from 1009.
   dfq44x2_draw: the contract from 0. draw44_noble: the coefficients are
   the residues of the 39 insertions `Ball.insertN` of the scalar
   reference. -/
import L5e.Draw44Code
import L5e.Code44
import L5c.Raw44
import MLDSA.KS.Dec.Draw

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.Ball (lane insertE insertN)
open MLDSA.KS.Dec (Sem DInv Scr LaneAt bt bt_lt xw_eq move_inv move_scr lane_lt lane_lt255 cdword_bt SENT
  scr_store inv_store inv_head insertE_lt lanes_word lane4 head_run mid_run drawHead drawMid selector sizeOps
  size_plain size_run xor_ne)
open MLDSA.KS.L5c (Kern44 Disp44 kern44A_ok kern44B_ok kA_byte kA_slice kB_byte kB_slice entryOps44 entry44_run
  x44_dispatch fwd44_lift_ret)

theorem dkOf44_le (i : Nat) (hi : i < 39) : dkOf44 i ≤ 30 := by
  unfold dkOf44; split <;> omega

theorem exOf44_cases (i : Nat) : exOf44 i = 0 ∨ exOf44 i = 32 := by
  unfold exOf44; split
  · exact Or.inl rfl
  · exact Or.inr rfl

theorem step44_inv (E : Env3) (R : List Nat) (W G i : Nat) (ops : List Op)
    (hsem : Sem E ops R (dkOf44 i) (dstOf44 i) (exOf44 i)) (j s lim lim' klo klo' : Nat) (hi : i < 39)
    (hidx : 8 * bt (dkOf44 i) W + exOf44 i = 32 + 8 * lane j) (hsg : bt (dkOf44 i) G = 8 * s) (hs1 : s ≤ 1)
    (hjl : lane j ≤ 255) (hsrc : lane j < lim ∨ lane j = lane (217 + i))
    (hlim : ∀ p, p < lim' → p < lim ∨ p = lane (217 + i) ∨ p = lane j)
    (hk : klo ≤ dkOf44 i) (hklo : klo ≤ klo')
    (hscr : klo' = 0 → lane (217 + i) < 255 ∧ lane j < 255)
    (mem : Nat → Nat) (L : Nat → Nat) (m : Nat) (hinv : DInv mem L lim) (hs : Scr mem (W / 32) klo) :
    ∃ mem' m', run1 E ops (.running ⟨G :: R, mem⟩, m) = (.running ⟨G :: R, mem'⟩, m') ∧
      DInv mem' (insertE (217 + i) j s L) lim' ∧ Scr mem' (W / 32) klo' := by
  obtain ⟨m', hm'⟩ := hsem G mem m
  have hk30 := dkOf44_le i hi
  have hx : Dec.xw mem (dkOf44 i) (exOf44 i) = 32 + 8 * lane j := by
    rw [xw_eq mem W _ _ hk30 (exOf44_cases i) (hs _ hk (by omega)) (hs _ (by omega) (by omega)), hidx]
  have htl : lane (217 + i) ≤ 255 := by have := lane_lt (217 + i) (by omega); omega
  refine ⟨_, m', hm', ?_, ?_⟩
  · rw [hx, hsg]
    exact move_inv mem L lim lim' (217 + i) j s hinv hs1 hsrc hlim
  · rw [hx, hsg]
    exact move_scr mem (W / 32) klo klo' (217 + i) j s hs hklo htl hjl hscr

/-- The lanes after draws a, a + 1, ..., a + n - 1, with indices js and signs ss. -/
def foldE44 (js ss : Nat → Nat) : Nat → Nat → (Nat → Nat) → (Nat → Nat)
  | _, 0, L => L
  | a, n + 1, L => foldE44 js ss (a + 1) n (insertE (217 + a) (js a) (ss a) L)

theorem chain44 (E : Env3) (R : List Nat) (W G lim klo : Nat) (js ss : Nat → Nat)
    (hl0 : klo = 0 → lim ≤ 255) (hl1 : lim ≤ 256) :
    ∀ (n a : Nat), a + n ≤ 39 →
      (∀ i, a ≤ i → i < a + n → Sem E (its44 i) R (dkOf44 i) (dstOf44 i) (exOf44 i) ∧
        8 * bt (dkOf44 i) W + exOf44 i = 32 + 8 * lane (js i) ∧ bt (dkOf44 i) G = 8 * ss i ∧ ss i ≤ 1 ∧
        lane (js i) < lim ∧ lane (217 + i) < lim ∧ klo ≤ dkOf44 i) →
      ∀ (mem : Nat → Nat) (L : Nat → Nat) (m : Nat), DInv mem L lim → Scr mem (W / 32) klo →
      ∃ mem' m', run1 E (seg44d a n) (.running ⟨G :: R, mem⟩, m) = (.running ⟨G :: R, mem'⟩, m') ∧
        DInv mem' (foldE44 js ss a n L) lim ∧ Scr mem' (W / 32) klo := by
  intro n
  induction n with
  | zero => intro a _ _ mem L m hinv hs; exact ⟨mem, m, rfl, hinv, hs⟩
  | succ n ih =>
    intro a ha h mem L m hinv hs
    obtain ⟨hsem, hidx, hsg, hs1, hjl, htl, hk⟩ := h a (Nat.le_refl a) (by omega)
    obtain ⟨mem1, m1, r1, inv1, s1⟩ := step44_inv E R W G a (its44 a) hsem (js a) (ss a) lim lim klo klo (by omega)
      hidx hsg hs1 (by omega) (Or.inl hjl) (fun p hp => Or.inl hp) hk (Nat.le_refl _)
      (fun h0 => ⟨by have := hl0 h0; omega, by have := hl0 h0; omega⟩) mem L m hinv hs
    obtain ⟨mem2, m2, r2, inv2, s2⟩ := ih (a + 1) (by omega) (fun i h1 h2 => h i (by omega) (by omega))
      mem1 _ m1 inv1 s1
    refine ⟨mem2, m2, ?_, inv2, s2⟩
    show run1 E (its44 a ++ seg44d (a + 1) n) _ = _
    rw [run1_append, r1, r2]

theorem foldE44_add (js ss : Nat → Nat) (n k : Nat) : ∀ (a : Nat) (L : Nat → Nat),
    foldE44 js ss a (n + k) L = foldE44 js ss (a + n) k (foldE44 js ss a n L) := by
  induction n with
  | zero => intro a L; rw [Nat.zero_add]; rfl
  | succ n ih =>
    intro a L
    rw [show n + 1 + k = (n + k) + 1 by omega]
    show foldE44 js ss (a + 1) (n + k) _ = _
    rw [ih, show a + 1 + n = a + (n + 1) by omega]
    rfl

theorem foldE44_lt (js ss : Nat → Nat) (n : Nat) : ∀ (a : Nat) (L : Nat → Nat), (∀ p, L p < q) →
    ∀ p, foldE44 js ss a n L p < q := by
  induction n with
  | zero => intro a L h; exact h
  | succ n ih => intro a L h; exact ih (a + 1) _ (insertE_lt _ _ _ L h)

/-! The record. -/

/-- Draw i of the record: the lane of the index j, at most 217 + i, with an offset of four lanes on
    the first 35 draws, and eight times the sign bit. -/
structure DrawOK44 (cd : Nat → UInt8) (i j s : Nat) : Prop where
  idx : (cd (if i < 24 then 32 + i else 72 + i)).toNat = if i < 35 then lane j + 4 else lane j
  le : j ≤ 217 + i
  sgn : (cd (if i < 24 then 64 + i else 104 + i)).toNat = 8 * s
  bit : s ≤ 1

theorem head44_eq : draw44Head = drawHead := rfl
theorem mid44_eq : draw44Mid = drawMid := rfl

theorem lane252_44 : lane (217 + 35) = 255 := by decide

theorem condA44 (cd : Nat → UInt8) (i j s : Nat) (hi : i < 24) (r : DrawOK44 cd i j s) :
    8 * bt (dkOf44 i) (cdword cd 32) + exOf44 i = 32 + 8 * lane j ∧ bt (dkOf44 i) (cdword cd 64) = 8 * s ∧ s ≤ 1 := by
  have i1 := r.idx
  have s1 := r.sgn
  rw [if_pos hi] at i1 s1
  rw [if_pos (by omega)] at i1
  have hk : dkOf44 i = i := if_pos hi
  have he : exOf44 i = 0 := if_pos (by omega)
  rw [hk, he, cdword_bt _ _ _ (by omega), cdword_bt _ _ _ (by omega), i1, s1]
  exact ⟨by omega, rfl, r.bit⟩

theorem condB44 (cd : Nat → UInt8) (i j s : Nat) (h24 : 24 ≤ i) (hi : i < 39) (r : DrawOK44 cd i j s) :
    8 * bt (dkOf44 i) (cdword cd 96) + exOf44 i = 32 + 8 * lane j ∧ bt (dkOf44 i) (cdword cd 128) = 8 * s ∧ s ≤ 1 := by
  have i1 := r.idx
  have s1 := r.sgn
  rw [if_neg (by omega)] at i1 s1
  have hk : dkOf44 i = i - 24 := if_neg (by omega)
  rw [hk, cdword_bt _ _ _ (by omega), cdword_bt _ _ _ (by omega), show 96 + (i - 24) = 72 + i by omega,
    show 128 + (i - 24) = 104 + i by omega, i1, s1]
  by_cases h35 : i < 35
  · have he : exOf44 i = 0 := if_pos h35
    rw [he, if_pos h35]
    exact ⟨by omega, rfl, r.bit⟩
  · have he : exOf44 i = 32 := if_neg h35
    rw [he, if_neg h35]
    exact ⟨by omega, rfl, r.bit⟩

theorem foldE44_one (js ss : Nat → Nat) (a n : Nat) (L : Nat → Nat) :
    foldE44 js ss a (n + 1) L = foldE44 js ss (a + 1) n (insertE (217 + a) (js a) (ss a) L) := rfl

theorem fold39 (js ss : Nat → Nat) (L : Nat → Nat) : foldE44 js ss 0 39 L =
    foldE44 js ss 36 3 (insertE (217 + 35) (js 35) (ss 35) (foldE44 js ss 24 11 (foldE44 js ss 0 24 L))) := by
  have e1 := foldE44_add js ss 24 15 0 L
  have e2 := foldE44_add js ss 11 4 24 (foldE44 js ss 0 24 L)
  have e3 := foldE44_one js ss 35 3 (foldE44 js ss 24 11 (foldE44 js ss 0 24 L))
  rw [Nat.zero_add] at e1
  rw [show (24 : Nat) + 11 = 35 from rfl] at e2
  rw [show (35 : Nat) + 1 = 36 from rfl] at e3
  rw [show (39 : Nat) = 24 + 15 from rfl, e1, show (15 : Nat) = 11 + 4 from rfl, e2, show (4 : Nat) = 3 + 1 from rfl, e3]

theorem seg44d_split : seg44d 35 4 = its44 35 ++ seg44d 36 3 := rfl

/-- The whole path on lanes. -/
theorem draw44_run (E : Env3) (js ss : Nat → Nat) (hrec : ∀ i, i < 39 → DrawOK44 E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (m : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ mem' m', run1 E drawSeg44 (.running ⟨S, mem⟩, m) =
        (.running ⟨cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S, mem'⟩, m') ∧
      DInv mem' (foldE44 js ss 0 39 (fun _ => 0)) 256 := by
  have low (i : Nat) (hi : i < 35) : lane (js i) < 255 ∧ lane (217 + i) < 255 :=
    ⟨lane_lt255 _ (by have := (hrec i (by omega)).le; omega), lane_lt255 _ (by omega)⟩
  have any (i : Nat) (hi : i < 39) : lane (js i) < 256 ∧ lane (217 + i) < 256 :=
    ⟨lane_lt _ (by have := (hrec i hi).le; omega), lane_lt _ (by omega)⟩
  obtain ⟨m0, r0⟩ := head_run E S mem m
  have inv0 := inv_head mem (cdword E.toEnv.cd 32 / 32) hmem
  have scr0 := scr_store (mstore mem 0 SENT) (cdword E.toEnv.cd 32 / 32)
  -- draws 0 to 23
  obtain ⟨mem1, m1, r1, inv1, _⟩ := chain44 E (5 :: 8 :: 2040 :: S) (cdword E.toEnv.cd 32) (cdword E.toEnv.cd 64)
    255 0 js ss (fun _ => Nat.le_refl _) (by decide) 24 0 (by decide)
    (fun i _ hi => by
      obtain ⟨c1, c2, c3⟩ := condA44 E.toEnv.cd i _ _ (by omega) (hrec i (by omega))
      exact ⟨semA44 E S i (by omega), c1, c2, c3, (low i (by omega)).1, (low i (by omega)).2, Nat.zero_le _⟩)
    _ _ m0 inv0 scr0
  obtain ⟨m2, r2⟩ := mid_run E (cdword E.toEnv.cd 64) S mem1 m1
  have inv2 := inv_store mem1 _ (cdword E.toEnv.cd 96 / 32) inv1
  have scr2 := scr_store mem1 (cdword E.toEnv.cd 96 / 32)
  -- draws 24 to 34
  obtain ⟨mem3, m3, r3, inv3, scr3⟩ := chain44 E (cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S)
    (cdword E.toEnv.cd 96) (cdword E.toEnv.cd 128) 255 0 js ss (fun _ => Nat.le_refl _) (by decide) 11 24 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3⟩ := condB44 E.toEnv.cd i _ _ (by omega) (by omega) (hrec i (by omega))
      exact ⟨semB44 E _ S i h1 (by omega), c1, c2, c3, (low i (by omega)).1, (low i (by omega)).2, Nat.zero_le _⟩)
    _ _ m2 inv2 scr2
  -- draw 35 writes lane 255
  obtain ⟨c1, c2, c3⟩ := condB44 E.toEnv.cd 35 _ _ (by decide) (by decide) (hrec 35 (by decide))
  obtain ⟨mem4, m4, r4, inv4, scr4⟩ := step44_inv E (cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S)
    (cdword E.toEnv.cd 96) (cdword E.toEnv.cd 128) 35 (its44 35) (semB44 E _ S 35 (by decide) (by decide))
    (js 35) (ss 35) 255 256 0 1 (by decide) c1 c2 c3 (by have := (any 35 (by decide)).1; omega)
    (by
      have hle := (hrec 35 (by decide)).le
      by_cases e : js 35 = 252
      · exact Or.inr (by rw [e])
      · exact Or.inl (lane_lt255 _ (by omega)))
    (fun p hp => by rw [lane252_44]; omega) (Nat.zero_le _) (by decide) (fun h => absurd h (by decide))
    mem3 _ m3 inv3 scr3
  -- draws 36 to 38
  obtain ⟨mem5, m5, r5, inv5, _⟩ := chain44 E (cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S)
    (cdword E.toEnv.cd 96) (cdword E.toEnv.cd 128) 256 1 js ss (fun h => absurd h (by decide)) (Nat.le_refl _) 3 36
    (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3⟩ := condB44 E.toEnv.cd i _ _ (by omega) (by omega) (hrec i (by omega))
      refine ⟨semB44 E _ S i (by omega) (by omega), c1, c2, c3, (any i (by omega)).1, (any i (by omega)).2, ?_⟩
      unfold dkOf44; rw [if_neg (by omega)]; omega)
    mem4 _ m4 inv4 scr4
  refine ⟨mem5, m5, ?_, ?_⟩
  · unfold drawSeg44
    rw [head44_eq, mid44_eq, seg44d_split, run1_append, r0, run1_append, r1, run1_append, r2, run1_append, r3,
      run1_append, r4, r5]
  · rw [fold39]
    exact inv5

/-! From lanes to the words of the challenge lift. -/

/-- The challenge of a record: coefficient k is in lane k xor 3. -/
def drawC44 (js ss : Nat → Nat) : Nat → Nat := Ball.unpack (foldE44 js ss 0 39 (fun _ => 0))

theorem drawC44_lt (js ss : Nat → Nat) (k : Nat) : drawC44 js ss k < 8380417 :=
  foldE44_lt js ss 39 0 _ (fun _ => by decide) _

theorem draw44_words (mem : Nat → Nat) (js ss : Nat → Nat) (h : DInv mem (foldE44 js ss 0 39 (fun _ => 0)) 256)
    (n : Nat) (hn : n < 64) :
    wordAt mem (32 * (n + 1)) =
      pk (drawC44 js ss (4 * n)) (drawC44 js ss (4 * n + 1)) (drawC44 js ss (4 * n + 2))
        (drawC44 js ss (4 * n + 3)) := by
  obtain ⟨l0, l1, l2, l3⟩ := lane4 n hn
  have b (p : Nat) : foldE44 js ss 0 39 (fun _ => 0) p < 2 ^ 64 :=
    Nat.lt_trans (foldE44_lt js ss 39 0 _ (fun _ => by decide) p) (by decide)
  unfold drawC44 Ball.unpack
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

/-- The forward kernel of DFQ44X2 (at 1009) on a draw record. -/
theorem fwd44_draw (E : Env3) (K : Kern44 E.toEnv) (hjd : E.toEnv.jd 11437 = true) (hsz : E.cdsize = 160)
    (js ss : Nat → Nat) (hrec : ∀ i, i < 39 → DrawOK44 E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC44 js ss) B := by
  have hcode := draw44_bytes
  have hplain := draw44_plain
  have hlen := draw44_len
  obtain ⟨-, b0, sE, b9, -⟩ := kern44A_ok
  obtain ⟨-, -, b10399, sH, b10407, sD, b10415, -, -, b793, -, -⟩ := kern44B_ok
  have s0 := reach3_step (st3_jumpdest E 1009 S mem rds 0 (kA_byte E.toEnv K 0 _ (by decide) b0))
  have s1 := reach3_seg E entryOps44 (seg3OK_sound _ (by decide)) (1009 + 1) S mem rds 0 _ _ 0
    (kA_slice E.toEnv K 1 _ sE) (entry44_run E S mem)
  rw [show (assemble entryOps44).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (1009 + 1 + 8) 11408 _ S mem rds 0 (kA_byte E.toEnv K 9 _ (by decide) b9)
    (xor_ne 582 E.cdsize (by rw [hsz]; decide)) K.jdOther)
  have s3 := reach3_step (st3_jumpdest E 11408 S mem rds 0 (kB_byte E.toEnv K 10 _ (by decide) b10399))
  have s4 := reach3_seg E (sizeOps 116 12531) (size_plain _ _ (by decide) (by decide)) (11408 + 1) S mem rds 0
    _ _ 0 (kB_slice E.toEnv K 11 _ sH) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 12531)).length = 7 from rfl, if_neg (by rw [hsz]; decide)] at s4
  have s5 := reach3_step (st3_jumpi_no E (11408 + 1 + 7) 12531 S mem rds 0 (kB_byte E.toEnv K 18 _ (by decide) b10407))
  have s6 := reach3_seg E (sizeOps 160 11437) (size_plain _ _ (by decide) (by decide)) (11408 + 1 + 7 + 1) S mem rds 0
    _ _ 0 (kB_slice E.toEnv K 19 _ sD) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 11437)).length = 7 from rfl, if_pos hsz.symm] at s6
  have s7 := reach3_step (st3_jumpi_yes E (11408 + 1 + 7 + 1 + 7) 11437 1 S mem rds 0
    (kB_byte E.toEnv K 26 _ (by decide) b10415) (by decide) hjd)
  have s8 := reach3_step (st3_jumpdest E 11437 S mem rds 0 (kB_byte E.toEnv K 39 _ (by decide) (by decide +kernel)))
  obtain ⟨mem', m1, hrun, hinv⟩ := draw44_run E js ss hrec S mem 0 hmem
  have hc : CodeAt E.toEnv.code 11438 ((assemble drawSeg44).map UInt8.toNat) := by
    have := codeAt_dropTake E.toEnv.code 11398 _ K.kernB 40 753
    rw [eqNL_eq _ _ hcode]
    exact this
  have s9 := reach3_seg E drawSeg44 (seg3OK_sound drawSeg44 hplain) (11437 + 1) S mem rds 0 _ _ m1 hc hrun
  rw [hlen] at s9
  obtain ⟨B, hB, hok⟩ := fwd44_lift_ret E.toEnv K
    (cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S) mem' rds (drawC44 js ss)
    (fun k _ => drawC44_lt js ss k) (draw44_words mem' js ss hinv)
  have s10 : Reach3 E (.run ⟨11437 + 1 + 753, cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S,
      mem', rds⟩, m1) (.run ⟨12191, cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S, mem', rds⟩,
      m1) := reach3_refl _ _
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ m1 (.ret B) hB (fun h => by cases h)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 (reach3_trans s10 hm')))))))))), hok⟩

/-- DFQ44X2 called with the selector 0xface6501 and a draw record of 160 bytes. -/
theorem dfq44x2_draw (E : Env3) (D : Disp44 E) (K : Kern44 E.toEnv) (hjd : E.toEnv.jd 11437 = true)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 160) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 39 → DrawOK44 E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC44 js ss) B := by
  obtain ⟨B, m', hB, hok⟩ := fwd44_draw E K hjd hsz js ss hrec [] mem rds hmem
  exact ⟨B, m', reach3_trans (x44_dispatch E D hsel mem rds) hB, hok⟩

/-! The scalar reference. -/

/-- The signed coefficients after the insertions a, a + 1, ..., a + n - 1 of SampleInBall (tau = 39). -/
def foldN44 (js ss : Nat → Nat) : Nat → Nat → Ball.Signed → Ball.Signed
  | _, 0, p => p
  | a, n + 1, p => foldN44 js ss (a + 1) n (insertN (217 + a) (js a) (ss a) p)

theorem fold44_pack (js ss : Nat → Nat) (n : Nat) : ∀ (a : Nat) (p : Ball.Signed),
    foldE44 js ss a n (Ball.pack p) = Ball.pack (foldN44 js ss a n p) := by
  induction n with
  | zero => intro a p; rfl
  | succ n ih =>
    intro a p
    show foldE44 js ss (a + 1) n (insertE (217 + a) (js a) (ss a) (Ball.pack p)) = _
    rw [Ball.insert_eq, ih]
    rfl

/-- The challenge of a record is the residue modulo q of the polynomial built by the 39 insertions
    of the scalar SampleInBall, from the zero polynomial. -/
theorem draw44_noble (js ss : Nat → Nat) (k : Nat) :
    drawC44 js ss k = Ball.repr (foldN44 js ss 0 39 (fun _ => 0) k) := by
  have e : (fun _ => 0 : Nat → Nat) = Ball.pack (fun _ => 0) := by
    funext x; rfl
  unfold drawC44 Ball.unpack
  rw [e, fold44_pack]
  unfold Ball.pack
  rw [Ball.lane_lane]

end MLDSA.KS.L5e
