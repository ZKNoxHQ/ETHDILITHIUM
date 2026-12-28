/- SPDX-License-Identifier: MIT
   One round of Keccak-f on four interleaved states: bit e of lane l of state k is bit 4e + k of word l.
   `oW` is the round on the words, with a rotation by s of the four lanes written as the rotation of the
   word by 4s. `round_lane`: on each state it is `kRound`. -/
import X4.Abs
import MLDSA.KS.Helper.KSpec

set_option autoImplicit false

namespace X4
open MLDSA.KS MLDSA.KS.Host MLDSA.KS.Helper

theorem getD_past (l : List Nat) (n : Nat) (h : l.length ≤ n) : l.getD n 0 = 0 := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none h]; rfl

/-- XOR of the first m + 1 words of column x. -/
def pcol (I : Nat → Nat) (x : Nat) : Nat → Nat
  | 0 => I x
  | m + 1 => wxor (I (x + 5 * (m + 1))) (pcol I x m)

/-- The four lanes rotated left by s. -/
def rolW (s v : Nat) : Nat := wor (wshr (256 - 4 * s) v) (wshl (4 * s) v)

def dW (I : Nat → Nat) (x : Nat) : Nat := wxor (pcol I ((x + 4) % 5) 4) (rolW 1 (pcol I ((x + 1) % 5) 4))

/-- Word j after theta, rho and pi. -/
def bW (I : Nat → Nat) (j : Nat) : Nat :=
  match rhoT.getD (piT.getD j 0) 0 with
  | 0 => wxor (dW I (piT.getD j 0 % 5)) (I (piT.getD j 0))
  | s + 1 => rolW (s + 1) (wxor (dW I (piT.getD j 0 % 5)) (I (piT.getD j 0)))

def chW (I : Nat → Nat) (j : Nat) : Nat :=
  wxor (bW I j) (wand (bW I ((j % 5 + 2) % 5 + 5 * (j / 5))) (wnot (bW I ((j % 5 + 1) % 5 + 5 * (j / 5)))))

/-- Word j after the round. -/
def oW (I : Nat → Nat) (rc j : Nat) : Nat := if j = 0 then wxor rc (chW I 0) else chW I j

/-! The same text over any operations. With the operations a variable, the kernel compares the nodes of
    the code with the round as texts. -/

structure Ops where
  xor : Nat → Nat → Nat
  and : Nat → Nat → Nat
  or : Nat → Nat → Nat
  shl : Nat → Nat → Nat
  shr : Nat → Nat → Nat
  not : Nat → Nat

/-- The operations of the EVM. -/
def wO : Ops := ⟨wxor, wand, wor, wshl, wshr, wnot⟩

def pcolG (o : Ops) (I : Nat → Nat) (x : Nat) : Nat → Nat
  | 0 => I x
  | m + 1 => o.xor (I (x + 5 * (m + 1))) (pcolG o I x m)

def rolG (o : Ops) (s v : Nat) : Nat := o.or (o.shr (256 - 4 * s) v) (o.shl (4 * s) v)

def dG (o : Ops) (I : Nat → Nat) (x : Nat) : Nat :=
  o.xor (pcolG o I ((x + 4) % 5) 4) (rolG o 1 (pcolG o I ((x + 1) % 5) 4))

def bG (o : Ops) (I : Nat → Nat) (j : Nat) : Nat :=
  match rhoT.getD (piT.getD j 0) 0 with
  | 0 => o.xor (dG o I (piT.getD j 0 % 5)) (I (piT.getD j 0))
  | s + 1 => rolG o (s + 1) (o.xor (dG o I (piT.getD j 0 % 5)) (I (piT.getD j 0)))

def chG (o : Ops) (I : Nat → Nat) (j : Nat) : Nat :=
  o.xor (bG o I j) (o.and (bG o I ((j % 5 + 2) % 5 + 5 * (j / 5))) (o.not (bG o I ((j % 5 + 1) % 5 + 5 * (j / 5)))))

def oG (o : Ops) (I : Nat → Nat) (rc j : Nat) : Nat := if j = 0 then o.xor rc (chG o I 0) else chG o I j

theorem pcolG_w (I : Nat → Nat) (x m : Nat) : pcolG wO I x m = pcol I x m := by
  induction m with
  | zero => rfl
  | succ m ih => show wxor _ (pcolG wO I x m) = _; rw [ih]; rfl

theorem rolG_w (s v : Nat) : rolG wO s v = rolW s v := rfl

theorem dG_w (I : Nat → Nat) (x : Nat) : dG wO I x = dW I x := by
  unfold dG dW; rw [pcolG_w, pcolG_w, rolG_w]; rfl

theorem bG_w (I : Nat → Nat) (j : Nat) : bG wO I j = bW I j := by
  unfold bG bW; simp only [dG_w, rolG_w]; rfl

theorem chG_w (I : Nat → Nat) (j : Nat) : chG wO I j = chW I j := by
  unfold chG chW; rw [bG_w, bG_w, bG_w]; rfl

theorem oG_w (I : Nat → Nat) (rc j : Nat) : oG wO I rc j = oW I rc j := by
  unfold oG oW; rw [chG_w, chG_w]; rfl

def evG (o : Ops) (val : Nat → Nat) : Nd → Nat
  | .not a => o.not (dn val a)
  | .and a b => o.and (dn val a) (dn val b)
  | .or a b => o.or (dn val a) (dn val b)
  | .xor a b => o.xor (dn val a) (dn val b)
  | .shl a b => o.shl (dn val a) (dn val b)
  | .shr a b => o.shr (dn val a) (dn val b)

theorem evG_w (val : Nat → Nat) (nd : Nd) : evG wO val nd = ev val nd := by cases nd <;> rfl

/-- Lane of state k in an interleaved word. -/
def lane4 (w k : Nat) : Nat := (List.range 64).foldl (fun acc z => acc + (w / 2 ^ (4 * z + k) % 2) * 2 ^ z) 0

theorem lane4_aux (w k n : Nat) :
    (List.range n).foldl (fun acc z => acc + (w / 2 ^ (4 * z + k) % 2) * 2 ^ z) 0 < 2 ^ n ∧
    ∀ e, e < n → ((List.range n).foldl (fun acc z => acc + (w / 2 ^ (4 * z + k) % 2) * 2 ^ z) 0).testBit e
      = w.testBit (4 * e + k) := by
  induction n with
  | zero => exact ⟨by simp, fun e he => absurd he (by omega)⟩
  | succ n ih =>
    rw [List.range_succ, List.foldl_append]
    simp only [List.foldl_cons, List.foldl_nil]
    generalize List.foldl _ 0 (List.range n) = S at ih ⊢
    obtain ⟨h1, h2⟩ := ih
    have hb : w / 2 ^ (4 * n + k) % 2 < 2 := Nat.mod_lt _ (by decide)
    generalize hB : w / 2 ^ (4 * n + k) % 2 = b at hb ⊢
    have hbt : w.testBit (4 * n + k) = decide (b = 1) := by
      rw [Nat.testBit_eq_decide_div_mod_eq, hB]
    refine ⟨?_, ?_⟩
    · rw [Nat.pow_succ]
      have : b * 2 ^ n ≤ 1 * 2 ^ n := Nat.mul_le_mul_right _ (by omega)
      omega
    · intro e he
      rw [Nat.add_comm, Nat.mul_comm, Nat.testBit_two_pow_mul_add _ h1]
      split
      · rename_i hlt; exact h2 e hlt
      · have : e = n := by omega
        subst this
        rw [Nat.sub_self, hbt]
        rcases (show b = 0 ∨ b = 1 by omega) with rfl | rfl <;> decide

theorem lane4_lt (w k : Nat) : lane4 w k < 2 ^ 64 := (lane4_aux w k 64).1
theorem lane4_bit (w k e : Nat) (he : e < 64) : (lane4 w k).testBit e = w.testBit (4 * e + k) := (lane4_aux w k 64).2 e he

/-! Bits. -/

theorem W_eq : W = 2 ^ 256 := rfl

theorem wxor_lt (a b : Nat) (ha : a < 2 ^ 256) (hb : b < 2 ^ 256) : wxor a b < 2 ^ 256 := Nat.xor_lt_two_pow ha hb
theorem wand_lt (a b : Nat) (hb : b < 2 ^ 256) : wand a b < 2 ^ 256 := Nat.and_lt_two_pow a hb
theorem wor_lt (a b : Nat) (ha : a < 2 ^ 256) (hb : b < 2 ^ 256) : wor a b < 2 ^ 256 := Nat.or_lt_two_pow ha hb
theorem wnot_lt (a : Nat) : wnot a < 2 ^ 256 := by unfold wnot; omega
theorem wshl_lt (a b : Nat) : wshl a b < 2 ^ 256 := by
  unfold wshl; split
  · exact Nat.mod_lt _ (by decide)
  · decide
theorem wshr_lt (a b : Nat) (hb : b < 2 ^ 256) : wshr a b < 2 ^ 256 := by
  unfold wshr; split
  · exact Nat.lt_of_le_of_lt (Nat.div_le_self _ _) hb
  · decide

theorem pcol_lt (I : Nat → Nat) (hI : ∀ i, I i < 2 ^ 256) (x m : Nat) : pcol I x m < 2 ^ 256 := by
  induction m with
  | zero => exact hI x
  | succ m ih => exact wxor_lt _ _ (hI _) ih

theorem rolW_lt (s v : Nat) (hv : v < 2 ^ 256) : rolW s v < 2 ^ 256 := wor_lt _ _ (wshr_lt _ _ hv) (wshl_lt _ _)
theorem dW_lt (I : Nat → Nat) (hI : ∀ i, I i < 2 ^ 256) (x : Nat) : dW I x < 2 ^ 256 :=
  wxor_lt _ _ (pcol_lt I hI _ _) (rolW_lt _ _ (pcol_lt I hI _ _))
theorem bW_lt (I : Nat → Nat) (hI : ∀ i, I i < 2 ^ 256) (j : Nat) : bW I j < 2 ^ 256 := by
  unfold bW; split
  · exact wxor_lt _ _ (dW_lt I hI _) (hI _)
  · exact rolW_lt _ _ (wxor_lt _ _ (dW_lt I hI _) (hI _))
theorem chW_lt (I : Nat → Nat) (hI : ∀ i, I i < 2 ^ 256) (j : Nat) : chW I j < 2 ^ 256 :=
  wxor_lt _ _ (bW_lt I hI _) (wand_lt _ _ (wnot_lt _))
theorem oW_lt (I : Nat → Nat) (hI : ∀ i, I i < 2 ^ 256) (rc : Nat) (hr : rc < 2 ^ 256) (j : Nat) : oW I rc j < 2 ^ 256 := by
  unfold oW; split
  · exact wxor_lt _ _ hr (chW_lt I hI _)
  · exact chW_lt I hI _

theorem tb_wxor (a b i : Nat) : (wxor a b).testBit i = (a.testBit i ^^ b.testBit i) := Nat.testBit_xor a b i
theorem tb_wand (a b i : Nat) : (wand a b).testBit i = (a.testBit i && b.testBit i) := Nat.testBit_and a b i
theorem tb_wnot (a i : Nat) (ha : a < 2 ^ 256) (hi : i < 256) : (wnot a).testBit i = !a.testBit i := by
  unfold wnot
  rw [show 2 ^ 256 - 1 - a = 2 ^ 256 - (a + 1) by omega, Nat.testBit_two_pow_sub_succ ha]
  simp [hi]

theorem tb_rolW (s v e k : Nat) (hv : v < 2 ^ 256) (hs : 0 < s) (hs' : s < 64) (he : e < 64) (hk : k < 4) :
    (rolW s v).testBit (4 * e + k) = v.testBit (4 * ((e + 64 - s) % 64) + k) := by
  unfold rolW wor wshr wshl
  rw [if_pos (show 256 - 4 * s < 256 by omega), if_pos (show 4 * s < 256 by omega), W_eq, Nat.testBit_or,
    Nat.testBit_mod_two_pow, Nat.testBit_mul_two_pow, Nat.testBit_div_two_pow]
  by_cases h : e < s
  · have h1 : ¬ (4 * s ≤ 4 * e + k) := by omega
    simp only [h1, decide_false, Bool.false_and, Bool.and_false, Bool.or_false]
    congr 1; omega
  · have h2 : v.testBit (4 * e + k + (256 - 4 * s)) = false :=
      Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hv (Nat.pow_le_pow_right (by decide) (by omega)))
    have h3 : 4 * s ≤ 4 * e + k := by omega
    have h4 : 4 * e + k < 256 := by omega
    rw [h2]
    simp only [h3, h4, decide_true, Bool.true_and, Bool.false_or]
    congr 1; omega

/-! The round on each state. -/

theorem tb_pcol (I : Nat → Nat) (x p : Nat) : (pcol I x 4).testBit p =
    ((I x).testBit p ^^ (I (x + 5)).testBit p ^^ (I (x + 10)).testBit p ^^ (I (x + 15)).testBit p ^^
      (I (x + 20)).testBit p) := by
  simp only [pcol, tb_wxor, Nat.reduceAdd, Nat.reduceMul]
  cases (I x).testBit p <;> cases (I (x + 5)).testBit p <;> cases (I (x + 10)).testBit p <;>
    cases (I (x + 15)).testBit p <;> cases (I (x + 20)).testBit p <;> rfl

theorem kcol_lane (I : Nat → Nat) (x k e : Nat) (he : e < 64) :
    kcol (fun l => lane4 (I l) k) x e = (pcol I x 4).testBit (4 * e + k) := by
  rw [tb_pcol]; unfold kcol
  simp only [lane4_bit _ _ _ he]

theorem dW_bit (I : Nat → Nat) (hI : ∀ i, I i < 2 ^ 256) (x k e : Nat) (he : e < 64) (hk : k < 4) :
    (dW I x).testBit (4 * e + k) = (kcol (fun l => lane4 (I l) k) ((x + 4) % 5) e ^^
      kcol (fun l => lane4 (I l) k) ((x + 1) % 5) ((e + 64 - 1) % 64)) := by
  unfold dW
  rw [tb_wxor, tb_rolW 1 _ e k (pcol_lt I hI _ _) (by decide) (by decide) he hk, kcol_lane I _ k e he,
    kcol_lane I _ k _ (Nat.mod_lt _ (by decide))]

theorem rhoT_lt (i : Nat) : rhoT.getD i 0 < 64 := by
  by_cases h : i < 25
  · revert i; decide
  · rw [getD_past _ _ (by simpa [rhoT] using h)]; decide

theorem bW_bit (I : Nat → Nat) (hI : ∀ i, I i < 2 ^ 256) (j k e : Nat) (he : e < 64) (hk : k < 4) :
    (bW I j).testBit (4 * e + k) = kB (fun l => lane4 (I l) k) j e := by
  unfold bW kB
  have hr := rhoT_lt (piT.getD j 0)
  split
  · rename_i h0
    simp only [h0, if_true]
    rw [tb_wxor, dW_bit I hI _ k e he hk, ← lane4_bit (I _) k e he]
    exact Bool.xor_comm _ _
  · rename_i s h0
    rw [h0] at hr
    simp only [h0]
    rw [if_neg (by omega)]
    rw [tb_rolW (s + 1) _ e k (wxor_lt _ _ (dW_lt I hI _) (hI _)) (by omega) hr he hk, tb_wxor,
      dW_bit I hI _ k _ (Nat.mod_lt _ (by decide)) hk, ← lane4_bit (I _) k _ (Nat.mod_lt _ (by decide))]
    exact Bool.xor_comm _ _

theorem oW_bit (I : Nat → Nat) (hI : ∀ i, I i < 2 ^ 256) (rc c j k e : Nat) (hc : lane4 rc k = c) (he : e < 64)
    (hk : k < 4) : (oW I rc j).testBit (4 * e + k) = kO (fun l => lane4 (I l) k) c j e := by
  have hch : ∀ j, (chW I j).testBit (4 * e + k) = (kB (fun l => lane4 (I l) k) j e ^^
      (!kB (fun l => lane4 (I l) k) ((j % 5 + 1) % 5 + 5 * (j / 5)) e &&
        kB (fun l => lane4 (I l) k) ((j % 5 + 2) % 5 + 5 * (j / 5)) e)) := by
    intro j
    unfold chW
    rw [tb_wxor, tb_wand, tb_wnot _ _ (bW_lt I hI _) (by omega), bW_bit I hI _ k e he hk, bW_bit I hI _ k e he hk,
      bW_bit I hI _ k e he hk, Bool.and_comm]
  unfold oW kO
  split
  · rename_i h0; subst h0
    rw [tb_wxor, hch, ← hc, lane4_bit rc k e he]
    simp only [beq_self_eq_true, Bool.true_and]
    exact Bool.xor_comm _ _
  · rename_i h0
    rw [hch, show (j == 0) = false by simpa using h0, Bool.false_and, Bool.xor_false]

theorem kRound_bit (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) : ∀ l, l < 25 →
    ((kRound a c)[l]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat l e
  | 0, _ => kRound_bit0 a c e he | 1, _ => kRound_bit1 a c e he | 2, _ => kRound_bit2 a c e he
  | 3, _ => kRound_bit3 a c e he | 4, _ => kRound_bit4 a c e he | 5, _ => kRound_bit5 a c e he
  | 6, _ => kRound_bit6 a c e he | 7, _ => kRound_bit7 a c e he | 8, _ => kRound_bit8 a c e he
  | 9, _ => kRound_bit9 a c e he | 10, _ => kRound_bit10 a c e he | 11, _ => kRound_bit11 a c e he
  | 12, _ => kRound_bit12 a c e he | 13, _ => kRound_bit13 a c e he | 14, _ => kRound_bit14 a c e he
  | 15, _ => kRound_bit15 a c e he | 16, _ => kRound_bit16 a c e he | 17, _ => kRound_bit17 a c e he
  | 18, _ => kRound_bit18 a c e he | 19, _ => kRound_bit19 a c e he | 20, _ => kRound_bit20 a c e he
  | 21, _ => kRound_bit21 a c e he | 22, _ => kRound_bit22 a c e he | 23, _ => kRound_bit23 a c e he
  | 24, _ => kRound_bit24 a c e he
  | n + 25, h => absurd h (by omega)

/-- `kO` reads only lanes below 25. -/
theorem kO_congr (A B : Nat → Nat) (h : ∀ i, i < 25 → A i = B i) (c l e : Nat) (hl : l < 25) : kO A c l e = kO B c l e := by
  have hc : ∀ x k, x < 5 → kcol A x k = kcol B x k := by
    intro x k hx; unfold kcol
    rw [h x (by omega), h (x + 5) (by omega), h (x + 10) (by omega), h (x + 15) (by omega), h (x + 20) (by omega)]
  have hp : ∀ j, piT.getD j 0 < 25 := by
    intro j
    by_cases hj : j < 25
    · revert j; decide
    · rw [getD_past _ _ (by simpa [piT] using hj)]; decide
  have hb : ∀ j k, kB A j k = kB B j k := by
    intro j k; unfold kB
    simp only [h _ (hp j), hc _ _ (Nat.mod_lt _ (by decide : 0 < 5))]
  unfold kO
  simp only [hb]

theorem round_lane (I : Nat → Nat) (hI : ∀ i, I i < 2 ^ 256) (rc k : Nat) (hk : k < 4) (a : Array UInt64) (c : UInt64)
    (hc : lane4 rc k = c.toNat) (ha : ∀ l, l < 25 → (a[l]!).toNat = lane4 (I l) k) (j : Nat) (hj : j < 25) :
    ((kRound a c)[j]!).toNat = lane4 (oW I rc j) k := by
  apply Nat.eq_of_testBit_eq
  intro e
  by_cases he : e < 64
  · rw [kRound_bit a c e he j hj, lane4_bit _ _ _ he, oW_bit I hI rc c.toNat j k e hc he hk]
    exact kO_congr _ _ ha _ _ _ hj
  · rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (UInt64.toNat_lt _) (Nat.pow_le_pow_right (by decide) (by omega))),
      Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (lane4_lt _ _) (Nat.pow_le_pow_right (by decide) (by omega)))]

end X4
