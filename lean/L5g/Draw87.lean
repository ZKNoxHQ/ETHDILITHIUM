/- SPDX-License-Identifier: MIT
   The draw-record path of DFQ87X2 (calldata of 160 bytes).

   The record holds, for each of the 60 accepted draws of SampleInBall (tau = 60), one byte for the
   lane of the index j and one byte for the sign: draws 0 to 31 in the words at 32 (indices) and 64
   (signs), draws 32 to 59 in the words at 96 and 128. The path (runtime [11041, 12174)) replays the
   insertions of SampleInBall on lanes of eight bytes, then falls into the challenge lift (12174),
   which jumps to the NTT body. The lane machinery (DInv, Scr, move_inv, move_scr, xw_eq) is the one
   of DFQ65X2 (MLDSA/KS/Dec/Draw). Two differences with DFQ65X2/DFQ44X2:
   - the first word of indices is stored shifted left by 3 at 2080 (not right by 5 at 2079): its
     bytes 1 to 31 are those of Scr (W / 32), and byte 31 of the record is read through the extra
     byte at 2111 (`window31`);
   - draw 0 reads its index byte from the stack (BYTE 0, SHL 3).

   draw87_run: the whole path. fwd87_draw: the kernel from 1009. dfq87x2_draw: the contract from 0.
   draw87_noble: the coefficients are the residues of the 60 insertions `Ball.insertN` of the scalar
   reference. -/
import L5g.Draw87Code
import L5g.Resp87
import MLDSA.KS.Dec.Draw

set_option autoImplicit false

namespace MLDSA.KS.L5g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.Ball (lane insertE insertN)
open MLDSA.KS.Dec (DInv Scr LaneAt bt bt_lt xw xw_eq mv2 mv_out move_inv move_scr lane_lt lane_lt255 cdword_bt
  SENT scr_store inv_store insertE_lt lanes_word lane4 and2040 sent_one sent_neg selector sizeOps size_plain
  size_run xor_ne)

/-! ## One draw on lanes -/

theorem mv2_high (mem : Nat → Nat) (i j b : Nat) (hi : lane i ≤ 255) (hj : lane j ≤ 255) (x : Nat)
    (hx : 2080 ≤ x) : mv2 mem (32 + 8 * lane i) (32 + 8 * lane j) b x = mem x := by
  unfold mv2
  rw [mv_out _ _ _ _ (by omega), mv_out _ _ _ _ (by omega)]

/-- One draw: the lanes get the insertion of coefficient 196 + i, the scratch above the lanes is
    unchanged. -/
theorem step87 (E : Env3) (R : List Nat) (ops : List Op) (X : (Nat → Nat) → Nat) (k i j s G : Nat)
    (hsem : Sem87 E ops R X k (dstOf87 i)) (hi : i < 60) (lim lim' klo klo' V : Nat)
    (mem : Nat → Nat) (L : Nat → Nat) (m : Nat)
    (hx : X mem = 32 + 8 * lane j) (hsg : bt k G = 8 * s) (hs1 : s ≤ 1)
    (hjl : lane j ≤ 255) (hsrc : lane j < lim ∨ lane j = lane (196 + i))
    (hlim : ∀ p, p < lim' → p < lim ∨ p = lane (196 + i) ∨ p = lane j) (hklo : klo ≤ klo')
    (hscr : klo' = 0 → lane (196 + i) < 255 ∧ lane j < 255)
    (hinv : DInv mem L lim) (hs : Scr mem V klo) :
    ∃ mem' m', run1 E ops (.running ⟨G :: R, mem⟩, m) = (.running ⟨G :: R, mem'⟩, m') ∧
      DInv mem' (insertE (196 + i) j s L) lim' ∧ Scr mem' V klo' ∧ ∀ x, 2080 ≤ x → mem' x = mem x := by
  obtain ⟨m', hm'⟩ := hsem G mem m
  have htl : lane (196 + i) ≤ 255 := by have := lane_lt (196 + i) (by omega); omega
  refine ⟨_, m', hm', ?_, ?_, ?_⟩
  · rw [hx, hsg]
    exact move_inv mem L lim lim' (196 + i) j s hinv hs1 hsrc hlim
  · rw [hx, hsg]
    exact move_scr mem V klo klo' (196 + i) j s hs hklo htl hjl hscr
  · intro x hx2
    rw [hx, hsg]
    exact mv2_high mem (196 + i) j (8 * s) htl hjl x hx2

/-- The lanes after draws a, a + 1, ..., a + n - 1, with indices js and signs ss. -/
def foldE87 (js ss : Nat → Nat) : Nat → Nat → (Nat → Nat) → (Nat → Nat)
  | _, 0, L => L
  | a, n + 1, L => foldE87 js ss (a + 1) n (insertE (196 + a) (js a) (ss a) L)

/-- Consecutive draws that read their index through Dec.xw, with the scratch from byte 1 on and an
    invariant Q of the memory above the lanes. -/
theorem chain87 (E : Env3) (R : List Nat) (V G lim : Nat) (Q : (Nat → Nat) → Prop) (js ss : Nat → Nat)
    (hQ : ∀ mem mem', (∀ x, 2080 ≤ x → mem' x = mem x) → Q mem → Q mem') (hl1 : lim ≤ 256) :
    ∀ (n a : Nat), a + n ≤ 60 →
      (∀ i, a ≤ i → i < a + n →
        Sem87 E (its87 i) R (fun mem => xw mem (dkOf87 i) (exOf87 i)) (dkOf87 i) (dstOf87 i) ∧
        (∀ mem, Scr mem V 1 → Q mem → xw mem (dkOf87 i) (exOf87 i) = 32 + 8 * lane (js i)) ∧
        bt (dkOf87 i) G = 8 * ss i ∧ ss i ≤ 1 ∧ lane (js i) < lim ∧ lane (196 + i) < lim) →
      ∀ (mem : Nat → Nat) (L : Nat → Nat) (m : Nat), DInv mem L lim → Scr mem V 1 → Q mem →
      ∃ mem' m', run1 E (seg87d a n) (.running ⟨G :: R, mem⟩, m) = (.running ⟨G :: R, mem'⟩, m') ∧
        DInv mem' (foldE87 js ss a n L) lim ∧ Scr mem' V 1 ∧ Q mem' := by
  intro n
  induction n with
  | zero => intro a _ _ mem L m hinv hs hq; exact ⟨mem, m, rfl, hinv, hs, hq⟩
  | succ n ih =>
    intro a ha h mem L m hinv hs hq
    obtain ⟨hsem, hidx, hsg, hs1, hjl, htl⟩ := h a (Nat.le_refl a) (by omega)
    obtain ⟨mem1, m1, r1, inv1, s1, hi1⟩ := step87 E R (its87 a) _ (dkOf87 a) a (js a) (ss a) G hsem (by omega)
      lim lim 1 1 V mem L m (hidx mem hs hq) hsg hs1 (by omega) (Or.inl hjl) (fun p hp => Or.inl hp)
      (Nat.le_refl _) (fun h0 => absurd h0 (by decide)) hinv hs
    obtain ⟨mem2, m2, r2, inv2, s2, q2⟩ := ih (a + 1) (by omega) (fun i h1 h2 => h i (by omega) (by omega))
      mem1 _ m1 inv1 s1 (hQ mem mem1 hi1 hq)
    refine ⟨mem2, m2, ?_, inv2, s2, q2⟩
    show run1 E (its87 a ++ seg87d (a + 1) n) _ = _
    rw [run1_append, r1, r2]

theorem foldE87_add (js ss : Nat → Nat) (n k : Nat) : ∀ (a : Nat) (L : Nat → Nat),
    foldE87 js ss a (n + k) L = foldE87 js ss (a + n) k (foldE87 js ss a n L) := by
  induction n with
  | zero => intro a L; rw [Nat.zero_add]; rfl
  | succ n ih =>
    intro a L
    rw [show n + 1 + k = (n + k) + 1 by omega]
    show foldE87 js ss (a + 1) (n + k) _ = _
    rw [ih, show a + 1 + n = a + (n + 1) by omega]
    rfl

theorem foldE87_lt (js ss : Nat → Nat) (n : Nat) : ∀ (a : Nat) (L : Nat → Nat), (∀ p, L p < q) →
    ∀ p, foldE87 js ss a n L p < q := by
  induction n with
  | zero => intro a L h; exact h
  | succ n ih => intro a L h; exact ih (a + 1) _ (insertE_lt _ _ _ L h)

theorem foldE87_one (js ss : Nat → Nat) (a n : Nat) (L : Nat → Nat) :
    foldE87 js ss a (n + 1) L = foldE87 js ss (a + 1) n (insertE (196 + a) (js a) (ss a) L) := rfl

/-- The 60 draws in the groups of `draw87_run`: 0, 1-31, 32, 33-55, 56, 57-59. -/
theorem fold60 (js ss : Nat → Nat) (L : Nat → Nat) : foldE87 js ss 0 60 L =
    foldE87 js ss 57 3 (insertE (196 + 56) (js 56) (ss 56) (foldE87 js ss 33 23
      (insertE (196 + 32) (js 32) (ss 32) (foldE87 js ss 1 31 (insertE (196 + 0) (js 0) (ss 0) L))))) := by
  have e1 := foldE87_add js ss 32 28 0 L
  have e2 := foldE87_add js ss 24 4 32 (foldE87 js ss 0 32 L)
  rw [Nat.zero_add] at e1
  rw [show (32 : Nat) + 24 = 56 from rfl] at e2
  rw [show (60 : Nat) = 32 + 28 from rfl, e1, show (28 : Nat) = 24 + 4 from rfl, e2,
    show (4 : Nat) = 3 + 1 from rfl, foldE87_one js ss 56 3, show (24 : Nat) = 23 + 1 from rfl,
    foldE87_one js ss 32 23, show (32 : Nat) = 31 + 1 from rfl, foldE87_one js ss 0 31]

/-! ## The scratch of the first half -/

theorem bits_eq (W k : Nat) (hk1 : 1 ≤ k) (hk : k < 32) :
    (W * 2 ^ 3 % 2 ^ 256) / 2 ^ (8 * (32 - k)) % 2 ^ 8 = W / 2 ^ (5 + 8 * (31 - k)) % 2 ^ 8 := by
  apply Nat.eq_of_testBit_eq
  intro t
  rw [Nat.testBit_mod_two_pow, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow, Nat.testBit_div_two_pow,
    Nat.testBit_mod_two_pow, ← Nat.shiftLeft_eq, Nat.testBit_shiftLeft]
  by_cases ht : t < 8
  · have a1 : t + 8 * (32 - k) < 256 := by omega
    have a2 : t + 8 * (32 - k) ≥ 3 := by omega
    have a3 : t + 8 * (32 - k) - 3 = t + (5 + 8 * (31 - k)) := by omega
    simp [ht, a1, a2, a3]
  · simp [ht]

theorem shl3_byte (W k : Nat) (hk1 : 1 ≤ k) (hk : k < 32) :
    wshl 3 W / 256 ^ (2080 + 31 - (2079 + k)) % 256 = W / 32 / 256 ^ (31 - k) % 256 := by
  have e1 : wshl 3 W = W * 2^3 % 2^256 := by unfold wshl MLDSA.KS.W; rw [if_pos (by decide)]
  have p1 : (256 : Nat) ^ (2080 + 31 - (2079 + k)) = 2 ^ (8 * (32 - k)) := by
    rw [show 2080 + 31 - (2079 + k) = 32 - k by omega, show (256 : Nat) = 2^8 from rfl, ← Nat.pow_mul]
  have p2 : W / 32 / 256 ^ (31 - k) = W / 2 ^ (5 + 8 * (31 - k)) := by
    rw [Nat.div_div_eq_div_mul, show (256 : Nat) = 2^8 from rfl, ← Nat.pow_mul, show (32 : Nat) = 2^5 from rfl,
      ← Nat.pow_add]
  rw [e1, p1, p2]
  exact bits_eq W k hk1 hk

theorem shl3_low (W : Nat) : wshl 3 W / 256 ^ (2080 + 31 - 2111) % 256 = W * 8 % 256 := by
  unfold wshl MLDSA.KS.W
  rw [if_pos (by decide), show 2080 + 31 - 2111 = 0 from rfl, Nat.pow_zero, Nat.div_one,
    Nat.mod_mod_of_dvd _ (by decide)]

/-- The first half: bytes 1 to 31 of W / 32 at 2080 to 2110, and W * 8 mod 256 at 2111. -/
theorem scr_head87 (mem : Nat → Nat) (W : Nat) :
    Scr (mstore mem 2080 (wshl 3 W)) (W / 32) 1 ∧ mstore mem 2080 (wshl 3 W) 2111 = W * 8 % 256 := by
  constructor
  · intro k hk1 hk
    unfold mstore
    rw [if_pos (by omega)]
    exact shl3_byte W k hk1 hk
  · unfold mstore
    rw [if_pos (by omega)]
    exact shl3_low W

theorem window31 (mem : Nat → Nat) (W : Nat) (h0 : mem 2110 = W / 32 % 256) (h1 : mem 2111 = W * 8 % 256) :
    wand 2040 (wordAt mem 2080) = 8 * bt 31 W := by
  have e := wordN_add 30 2 mem 2080
  have e2 : wordN 2 mem (2080 + 30) = mem 2110 * 256 + mem 2111 := by
    have a1 : wordN 2 mem (2080 + 30) =
        (wordN 0 mem (2080 + 30) * 256 + mem (2080 + 30 + 0)) * 256 + mem (2080 + 30 + 1) := by
      rw [show (2 : Nat) = 0 + 1 + 1 from rfl, wordN_succ, wordN_succ]
    rw [a1, show wordN 0 mem (2080 + 30) = 0 from rfl, show (2080 : Nat) + 30 + 0 = 2110 from rfl,
      show (2080 : Nat) + 30 + 1 = 2111 from rfl]
    omega
  rw [wordAt_eq, show (32 : Nat) = 30 + 2 from rfl, e, e2, h0, h1]
  unfold wand bt
  rw [if_pos (by omega), and2040, show 31 - 31 = 0 from rfl, Nat.pow_zero, Nat.div_one]
  generalize wordN 30 mem 2080 = X
  omega

theorem xw31 (mem : Nat → Nat) (W : Nat) (h0 : mem 2110 = W / 32 % 256) (h1 : mem 2111 = W * 8 % 256) :
    xw mem 31 0 = 8 * bt 31 W := by
  unfold xw
  rw [if_pos rfl]
  exact window31 mem W h0 h1

/-- The address read by a draw of the first half (k = 1 to 31). -/
theorem xwA (mem : Nat → Nat) (W k : Nat) (hk1 : 1 ≤ k) (hk : k < 32) (hs : Scr mem (W / 32) 1)
    (h1 : mem 2111 = W * 8 % 256) : xw mem k 0 = 8 * bt k W := by
  by_cases h31 : k = 31
  · subst h31
    exact xw31 mem W (by
      have := hs 31 (by decide) (by decide)
      rw [this, show 31 - 31 = 0 from rfl, Nat.pow_zero, Nat.div_one]) h1
  · have := xw_eq mem W k 0 (by omega) (Or.inl rfl) (hs k hk1 hk) (hs (k + 1) (by omega) (by omega))
    exact this

/-- The address read by a draw of the second half (k = 0 to 27). -/
theorem xwB (mem : Nat → Nat) (W k ex klo : Nat) (hex : ex = 0 ∨ ex = 32) (hk : k ≤ 27) (hlo : klo ≤ k)
    (hs : Scr mem (W / 32) klo) : xw mem k ex = 8 * bt k W + ex :=
  xw_eq mem W k ex (by omega) hex (hs k hlo (by omega)) (hs (k + 1) (by omega) (by omega))

theorem inv_head87 (mem : Nat → Nat) (V : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    DInv (mstore (mstore mem 0 SENT) 2080 V) (fun _ => 0) 255 := by
  refine ⟨fun k hk => ?_, fun k hk => ?_, fun p hp k hk => ?_⟩
  · unfold mstore; rw [if_neg (by omega), if_pos (by omega)]; exact sent_one k hk
  · unfold mstore; rw [if_neg (by omega), if_pos (by omega)]; exact sent_neg k hk
  · unfold mstore; rw [if_neg (by omega), if_neg (by omega), hmem _ (by omega) (by omega)]
    simp

theorem head87_run (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E draw87Head (.running ⟨S, mem⟩, m) =
      (.running ⟨cdword E.toEnv.cd 64 :: cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S,
        mstore (mstore mem 0 SENT) 2080 (wshl 3 (cdword E.toEnv.cd 32))⟩, m') := ⟨_, rfl⟩

theorem mid87_run (E : Env3) (G W : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E draw87Mid (.running ⟨G :: W :: 8 :: 3 :: 2040 :: S, mem⟩, m) =
      (.running ⟨cdword E.toEnv.cd 128 :: G :: W :: 8 :: 3 :: 2040 :: S,
        mstore mem 2079 (cdword E.toEnv.cd 96 / 32)⟩, m') := ⟨_, rfl⟩

/-! ## The record -/

/-- Draw i of the record: the lane of the index j, at most 196 + i, with an offset of four lanes on
    the first 56 draws, and eight times the sign bit. Draws 0 to 31 use the calldata bytes 32 + i
    (index) and 64 + i (sign), draws 32 to 59 the bytes 64 + i and 96 + i. -/
structure DrawOK87 (cd : Nat → UInt8) (i j s : Nat) : Prop where
  idx : (cd (if i < 32 then 32 + i else 64 + i)).toNat = if i < 56 then lane j + 4 else lane j
  le : j ≤ 196 + i
  sgn : (cd (if i < 32 then 64 + i else 96 + i)).toNat = 8 * s
  bit : s ≤ 1

theorem condA87 (cd : Nat → UInt8) (i j s : Nat) (hi : i < 32) (r : DrawOK87 cd i j s) :
    bt (dkOf87 i) (cdword cd 32) = lane j + 4 ∧ bt (dkOf87 i) (cdword cd 64) = 8 * s ∧ s ≤ 1 ∧
      dkOf87 i = i ∧ exOf87 i = 0 := by
  have i1 := r.idx
  have s1 := r.sgn
  rw [if_pos hi] at i1 s1
  rw [if_pos (by omega)] at i1
  have hk : dkOf87 i = i := if_pos hi
  have he : exOf87 i = 0 := if_pos (by omega)
  rw [hk, cdword_bt _ _ _ (by omega), cdword_bt _ _ _ (by omega), i1, s1]
  exact ⟨rfl, rfl, r.bit, rfl, he⟩

theorem condB87 (cd : Nat → UInt8) (i j s : Nat) (h32 : 32 ≤ i) (hi : i < 60) (r : DrawOK87 cd i j s) :
    8 * bt (dkOf87 i) (cdword cd 96) + exOf87 i = 32 + 8 * lane j ∧ bt (dkOf87 i) (cdword cd 128) = 8 * s ∧
      s ≤ 1 ∧ (exOf87 i = 0 ∨ exOf87 i = 32) ∧ dkOf87 i = i - 32 := by
  have i1 := r.idx
  have s1 := r.sgn
  rw [if_neg (by omega)] at i1 s1
  have hk : dkOf87 i = i - 32 := if_neg (by omega)
  rw [hk, cdword_bt _ _ _ (by omega), cdword_bt _ _ _ (by omega), show 96 + (i - 32) = 64 + i by omega,
    show 128 + (i - 32) = 96 + i by omega, i1, s1]
  by_cases h56 : i < 56
  · have he : exOf87 i = 0 := if_pos h56
    rw [he, if_pos h56]
    exact ⟨by omega, rfl, r.bit, Or.inl rfl, rfl⟩
  · have he : exOf87 i = 32 := if_neg h56
    rw [he, if_neg h56]
    exact ⟨by omega, rfl, r.bit, Or.inr rfl, rfl⟩

theorem lane252_87 : lane (196 + 56) = 255 := by decide

theorem cdword_lt (cd : Nat → UInt8) (o : Nat) : cdword cd o < 2^256 := by
  have := wordN_lt 32 (fun a => (cd a).toNat) o (fun i _ => UInt8.toNat_lt _)
  rw [cdword_eq]
  exact this

theorem seg_split87 : seg87d 32 28 = its87 32 ++ (seg87d 33 23 ++ (its87 56 ++ seg87d 57 3)) := rfl
theorem seg_split87A : seg87d 0 32 = its87 0 ++ seg87d 1 31 := rfl

/-- The whole path on lanes. -/
theorem draw87_run (E : Env3) (js ss : Nat → Nat) (hrec : ∀ i, i < 60 → DrawOK87 E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (m : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ mem' m', run1 E drawSeg87 (.running ⟨S, mem⟩, m) =
        (.running ⟨cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S,
          mem'⟩, m') ∧
      DInv mem' (foldE87 js ss 0 60 (fun _ => 0)) 256 := by
  have low (i : Nat) (hi : i < 56) : lane (js i) < 255 ∧ lane (196 + i) < 255 :=
    ⟨lane_lt255 _ (by have := (hrec i (by omega)).le; omega), lane_lt255 _ (by omega)⟩
  have any (i : Nat) (hi : i < 60) : lane (js i) < 256 ∧ lane (196 + i) < 256 :=
    ⟨lane_lt _ (by have := (hrec i hi).le; omega), lane_lt _ (by omega)⟩
  -- head
  obtain ⟨m0, r0⟩ := head87_run E S mem m
  have inv0 := inv_head87 mem (wshl 3 (cdword E.toEnv.cd 32)) hmem
  obtain ⟨scr0, low0⟩ := scr_head87 (mstore mem 0 SENT) (cdword E.toEnv.cd 32)
  -- draw 0
  obtain ⟨a0, s0', -, -, -⟩ := condA87 E.toEnv.cd 0 _ _ (by decide) (hrec 0 (by decide))
  obtain ⟨mem1, m1, r1, inv1, scr1, hi1⟩ := step87 E (cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S) (its87 0)
    (fun _ => wshl 3 (bt 0 (cdword E.toEnv.cd 32))) 0 0 (js 0) (ss 0) (cdword E.toEnv.cd 64)
    (it87_0 E _ S) (by decide) 255 255 1 1 _ _ _ m0
    (by
      have hb := bt_lt 0 (cdword E.toEnv.cd 32)
      show wshl 3 (bt 0 (cdword E.toEnv.cd 32)) = _
      unfold wshl W
      rw [if_pos (by decide), Nat.mod_eq_of_lt (by omega)]
      rw [show dkOf87 0 = 0 from rfl] at a0
      rw [a0]; omega)
    (by rw [show dkOf87 0 = 0 from rfl] at s0'; exact s0') (hrec 0 (by decide)).bit
    (by have := (low 0 (by decide)).1; omega) (Or.inl (low 0 (by decide)).1) (fun p hp => Or.inl hp)
    (Nat.le_refl _) (fun h => absurd h (by decide)) inv0 scr0
  -- draws 1 to 31
  obtain ⟨mem2, m2, r2, inv2, -, -⟩ := chain87 E (cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S)
    (cdword E.toEnv.cd 32 / 32) (cdword E.toEnv.cd 64) 255 (fun M => M 2111 = cdword E.toEnv.cd 32 * 8 % 256) js ss
    (fun M M' h hq => by rw [h 2111 (by decide)]; exact hq) (by decide) 31 1 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3, ck, ce⟩ := condA87 E.toEnv.cd i _ _ (by omega) (hrec i (by omega))
      refine ⟨semA87 E _ S i h1 (by omega), fun M hs hq => ?_, c2, c3, (low i (by omega)).1, (low i (by omega)).2⟩
      rw [ck] at c1
      rw [ck, ce, xwA M _ i h1 (by omega) hs hq, c1]
      omega)
    mem1 _ m1 inv1 scr1 (by rw [hi1 2111 (by decide)]; exact low0)
  -- second half of the record
  obtain ⟨m3, r3⟩ := mid87_run E (cdword E.toEnv.cd 64) (cdword E.toEnv.cd 32) S mem2 m2
  have inv3 := inv_store mem2 _ (cdword E.toEnv.cd 96 / 32) inv2
  have scr3 := scr_store mem2 (cdword E.toEnv.cd 96 / 32)
  -- draw 32 (byte 0 of the second words, scratch from byte 0)
  obtain ⟨b1, b2, b3, bex, bk⟩ := condB87 E.toEnv.cd 32 _ _ (by decide) (by decide) (hrec 32 (by decide))
  obtain ⟨mem4, m4, r4, inv4, scr4, -⟩ := step87 E (cdword E.toEnv.cd 64 :: cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S)
    (its87 32) _ (dkOf87 32) 32 (js 32) (ss 32) (cdword E.toEnv.cd 128)
    (semB87 E _ _ S 32 (by decide) (by decide)) (by decide) 255 255 0 1 _ _ _ m3
    (by rw [xwB _ _ _ _ 0 bex (by rw [bk]; decide) (Nat.zero_le _) scr3]; exact b1) b2 b3
    (by have := (low 32 (by decide)).1; omega) (Or.inl (low 32 (by decide)).1) (fun p hp => Or.inl hp)
    (Nat.zero_le _) (fun h => absurd h (by decide)) inv3 scr3
  -- draws 33 to 55
  obtain ⟨mem5, m5, r5, inv5, scr5, -⟩ := chain87 E (cdword E.toEnv.cd 64 :: cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S)
    (cdword E.toEnv.cd 96 / 32) (cdword E.toEnv.cd 128) 255 (fun _ => True) js ss (fun _ _ _ _ => trivial)
    (by decide) 23 33 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3, ce, ck⟩ := condB87 E.toEnv.cd i _ _ (by omega) (by omega) (hrec i (by omega))
      refine ⟨semB87 E _ _ S i (by omega) (by omega), fun M hs _ => ?_, c2, c3, (low i (by omega)).1,
        (low i (by omega)).2⟩
      rw [xwB M _ _ _ 1 ce (by rw [ck]; omega) (by rw [ck]; omega) hs]
      exact c1)
    mem4 _ m4 inv4 scr4 trivial
  -- draw 56 writes lane 255
  obtain ⟨d1, d2, d3, dex, dk⟩ := condB87 E.toEnv.cd 56 _ _ (by decide) (by decide) (hrec 56 (by decide))
  obtain ⟨mem6, m6, r6, inv6, scr6, -⟩ := step87 E (cdword E.toEnv.cd 64 :: cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S)
    (its87 56) _ (dkOf87 56) 56 (js 56) (ss 56) (cdword E.toEnv.cd 128)
    (semB87 E _ _ S 56 (by decide) (by decide)) (by decide) 255 256 1 1 _ _ _ m5
    (by rw [xwB _ _ _ _ 1 dex (by rw [dk]; decide) (by rw [dk]; decide) scr5]; exact d1) d2 d3
    (by have := (any 56 (by decide)).1; omega)
    (by
      have hle := (hrec 56 (by decide)).le
      by_cases e : js 56 = 252
      · exact Or.inr (by rw [e])
      · exact Or.inl (lane_lt255 _ (by omega)))
    (fun p hp => by rw [lane252_87]; omega) (Nat.le_refl _) (fun h => absurd h (by decide)) inv5 scr5
  -- draws 57 to 59
  obtain ⟨mem7, m7, r7, inv7, -, -⟩ := chain87 E (cdword E.toEnv.cd 64 :: cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S)
    (cdword E.toEnv.cd 96 / 32) (cdword E.toEnv.cd 128) 256 (fun _ => True) js ss (fun _ _ _ _ => trivial)
    (Nat.le_refl _) 3 57 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3, ce, ck⟩ := condB87 E.toEnv.cd i _ _ (by omega) (by omega) (hrec i (by omega))
      refine ⟨semB87 E _ _ S i (by omega) (by omega), fun M hs _ => ?_, c2, c3, (any i (by omega)).1,
        (any i (by omega)).2⟩
      rw [xwB M _ _ _ 1 ce (by rw [ck]; omega) (by rw [ck]; omega) hs]
      exact c1)
    mem6 _ m6 inv6 scr6 trivial
  refine ⟨mem7, m7, ?_, ?_⟩
  · unfold drawSeg87
    rw [seg_split87A, seg_split87]
    simp only [run1_append]
    rw [r0, r1, r2, r3, r4, r5, r6, r7]
  · rw [fold60]
    exact inv7

/-! ## From lanes to the words of the challenge lift -/

/-- The challenge of a record: coefficient k is in lane k xor 3. -/
def drawC87 (js ss : Nat → Nat) : Nat → Nat := Ball.unpack (foldE87 js ss 0 60 (fun _ => 0))

theorem drawC87_lt (js ss : Nat → Nat) (k : Nat) : drawC87 js ss k < 8380417 :=
  foldE87_lt js ss 60 0 _ (fun _ => by decide) _

theorem draw87_words (mem : Nat → Nat) (js ss : Nat → Nat) (h : DInv mem (foldE87 js ss 0 60 (fun _ => 0)) 256)
    (n : Nat) (hn : n < 64) :
    wordAt mem (32 * (n + 1)) =
      pk (drawC87 js ss (4 * n)) (drawC87 js ss (4 * n + 1)) (drawC87 js ss (4 * n + 2))
        (drawC87 js ss (4 * n + 3)) := by
  obtain ⟨l0, l1, l2, l3⟩ := lane4 n hn
  have b (p : Nat) : foldE87 js ss 0 60 (fun _ => 0) p < 2 ^ 64 :=
    Nat.lt_trans (foldE87_lt js ss 60 0 _ (fun _ => by decide) p) (by decide)
  unfold drawC87 Ball.unpack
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

/-! ## The kernel on a draw record -/

/-- The forward kernel of DFQ87X2 (at 1009) on a draw record. -/
theorem fwd87_draw (E : Env3) (K : Kern87 E.toEnv) (hjd : E.toEnv.jd 11041 = true) (hsz : E.cdsize = 160)
    (js ss : Nat → Nat) (hrec : ∀ i, i < 60 → DrawOK87 E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC87 js ss) B := by
  have hcode := draw87_bytes
  have hplain := draw87_plain
  have hlen := draw87_len
  obtain ⟨-, b0, sE, b9, -⟩ := kern87A_ok
  obtain ⟨-, -, b10399, sH, b10407, sD, b10415, -, -, -, -, -⟩ := kern87B_ok
  have s0 := reach3_step (st3_jumpdest E 1009 S mem rds 0 (kA87_byte E.toEnv K 0 _ (by decide) b0))
  have s1 := reach3_seg E entryOps87 (seg3OK_sound _ (by decide)) (1009 + 1) S mem rds 0 _ _ 0
    (kA87_slice E.toEnv K 1 _ sE) (entry87_run E S mem)
  rw [show (assemble entryOps87).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (1009 + 1 + 8) 11012 _ S mem rds 0 (kA87_byte E.toEnv K 9 _ (by decide) b9)
    (xor_ne 644 E.cdsize (by rw [hsz]; decide)) K.jdOther)
  have s3 := reach3_step (st3_jumpdest E 11012 S mem rds 0 (kB87_byte E.toEnv K 10 _ (by decide) b10399))
  have s4 := reach3_seg E (sizeOps 115 12514) (size_plain _ _ (by decide) (by decide)) (11012 + 1) S mem rds 0
    _ _ 0 (kB87_slice E.toEnv K 11 _ sH) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 115 12514)).length = 7 from rfl, if_neg (by rw [hsz]; decide)] at s4
  have s5 := reach3_step (st3_jumpi_no E (11012 + 1 + 7) 12514 S mem rds 0 (kB87_byte E.toEnv K 18 _ (by decide) b10407))
  have s6 := reach3_seg E (sizeOps 160 11041) (size_plain _ _ (by decide) (by decide)) (11012 + 1 + 7 + 1) S mem rds 0
    _ _ 0 (kB87_slice E.toEnv K 19 _ sD) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 11041)).length = 7 from rfl, if_pos hsz.symm] at s6
  have s7 := reach3_step (st3_jumpi_yes E (11012 + 1 + 7 + 1 + 7) 11041 1 S mem rds 0
    (kB87_byte E.toEnv K 26 _ (by decide) b10415) (by decide) hjd)
  have s8 := reach3_step (st3_jumpdest E 11041 S mem rds 0 (kB87_byte E.toEnv K 39 _ (by decide) (by decide +kernel)))
  obtain ⟨mem', m1, hrun, hinv⟩ := draw87_run E js ss hrec S mem 0 hmem
  have hc : CodeAt E.toEnv.code 11042 ((assemble drawSeg87).map UInt8.toNat) := by
    have := codeAt_dropTake87 E.toEnv.code 11002 _ K.kernB 40 1132
    rw [eqNL_eq _ _ hcode]
    exact this
  have s9 := reach3_seg E drawSeg87 (seg3OK_sound drawSeg87 hplain) (11041 + 1) S mem rds 0 _ _ m1 hc hrun
  rw [hlen] at s9
  obtain ⟨B, hB, hok⟩ := fwd87_lift_ret E.toEnv K
    (cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S) mem' rds
    (drawC87 js ss) (fun k _ => drawC87_lt js ss k) (draw87_words mem' js ss hinv)
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ m1 (.ret B) hB (fun h => by cases h)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 hm'))))))))), hok⟩

/-- DFQ87X2 called with the selector 0xface6501 and a draw record of 160 bytes. -/
theorem dfq87x2_draw (E : Env3) (D : Disp87 E) (K : Kern87 E.toEnv) (hjd : E.toEnv.jd 11041 = true)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 160) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 60 → DrawOK87 E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC87 js ss) B := by
  obtain ⟨B, m', hB, hok⟩ := fwd87_draw E K hjd hsz js ss hrec [] mem rds hmem
  exact ⟨B, m', reach3_trans (x87_dispatch E D hsel mem rds) hB, hok⟩

/-! ## The scalar reference -/

/-- The signed coefficients after the insertions a, a + 1, ..., a + n - 1 of SampleInBall (tau = 60). -/
def foldN87 (js ss : Nat → Nat) : Nat → Nat → Ball.Signed → Ball.Signed
  | _, 0, p => p
  | a, n + 1, p => foldN87 js ss (a + 1) n (insertN (196 + a) (js a) (ss a) p)

theorem fold87_pack (js ss : Nat → Nat) (n : Nat) : ∀ (a : Nat) (p : Ball.Signed),
    foldE87 js ss a n (Ball.pack p) = Ball.pack (foldN87 js ss a n p) := by
  induction n with
  | zero => intro a p; rfl
  | succ n ih =>
    intro a p
    show foldE87 js ss (a + 1) n (insertE (196 + a) (js a) (ss a) (Ball.pack p)) = _
    rw [Ball.insert_eq, ih]
    rfl

/-- The challenge of a record is the residue modulo q of the polynomial built by the 60 insertions
    of the scalar SampleInBall, from the zero polynomial. -/
theorem draw87_noble (js ss : Nat → Nat) (k : Nat) :
    drawC87 js ss k = Ball.repr (foldN87 js ss 0 60 (fun _ => 0) k) := by
  have e : (fun _ => 0 : Nat → Nat) = Ball.pack (fun _ => 0) := by
    funext x; rfl
  unfold drawC87 Ball.unpack
  rw [e, fold87_pack]
  unfold Ball.pack
  rw [Ball.lane_lane]

end MLDSA.KS.L5g
