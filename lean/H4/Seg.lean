/- SPDX-License-Identifier: MIT
   Segments of a helper, bit by bit.

   A bit of a word that `exec` computes is an XOR of bits of the calldata, of bits of the memory at the
   start and of ones. `segOK` runs a segment and compares, for each word of interest, these sources
   with the ones that the specification gives; `seg_sound` turns one evaluation into a run of the model
   and one equation per bit. -/
import H4.Exec
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q

/-! Sources: 0 is the constant one, 2 (8 a + t) + 1 is bit t of calldata byte a, 2 (8 a + t) + 2 is bit t
    of memory byte a. -/

def sCd (a t : Nat) : Nat := Nat.add (Nat.mul 2 (Nat.add (Nat.mul 8 a) t)) 1
def sMem (a t : Nat) : Nat := Nat.add (Nat.mul 2 (Nat.add (Nat.mul 8 a) t)) 2

/-- Bit q of the big-endian word at a. -/
def sCdW (a q : Nat) : Nat := sCd (Nat.sub (Nat.add a 31) (Nat.div q 8)) (Nat.mod q 8)
def sMemW (a q : Nat) : Nat := sMem (Nat.sub (Nat.add a 31) (Nat.div q 8)) (Nat.mod q 8)

def srcV (cd : Nat → UInt8) (m0 : Nat → Nat) (s : Nat) : Bool :=
  if s = 0 then true else if s % 2 = 1 then (cd (s / 2 / 8)).toNat.testBit (s / 2 % 8)
  else (m0 ((s / 2 - 1) / 8)).testBit ((s / 2 - 1) % 8)

theorem srcV_cd (cd : Nat → UInt8) (m0 : Nat → Nat) (a t : Nat) (ht : t < 8) :
    srcV cd m0 (sCd a t) = (cd a).toNat.testBit t := by
  show srcV cd m0 (2 * (8 * a + t) + 1) = _
  unfold srcV
  rw [if_neg (by omega), if_pos (by omega), show (2 * (8 * a + t) + 1) / 2 / 8 = a by omega,
    show (2 * (8 * a + t) + 1) / 2 % 8 = t by omega]

theorem srcV_mem (cd : Nat → UInt8) (m0 : Nat → Nat) (a t : Nat) (ht : t < 8) :
    srcV cd m0 (sMem a t) = (m0 a).testBit t := by
  show srcV cd m0 (2 * (8 * a + t) + 2) = _
  unfold srcV
  rw [if_neg (by omega), if_neg (by omega), show ((2 * (8 * a + t) + 2) / 2 - 1) / 8 = a by omega,
    show ((2 * (8 * a + t) + 2) / 2 - 1) % 8 = t by omega]

theorem wordAt_testBit (f : Nat → Nat) (hf : ∀ x, f x < 256) (a q : Nat) (hq : q < 256) :
    (wordAt f a).testBit q = (f (a + 31 - q / 8)).testBit (q % 8) := by
  have e := Rec.bt_wordAt f a (31 - q / 8) hf (by omega)
  have : a + (31 - q / 8) = a + 31 - q / 8 := by omega
  rw [← this, ← e]
  unfold Dec.bt
  rw [if_pos (by omega), show (256 : Nat) = 2^8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  rw [show q % 8 + 8 * (31 - (31 - q / 8)) = q by omega]
  simp [Nat.mod_lt]

theorem srcV_cdW (cd : Nat → UInt8) (m0 : Nat → Nat) (a q : Nat) (hq : q < 256) :
    srcV cd m0 (sCdW a q) = (cdword cd a).testBit q := by
  show srcV cd m0 (sCd (a + 31 - q / 8) (q % 8)) = _
  rw [srcV_cd _ _ _ _ (Nat.mod_lt _ (by decide))]
  exact (wordAt_testBit _ (fun x => UInt8.toNat_lt _) a q hq).symm

theorem srcV_memW (cd : Nat → UInt8) (m0 : Nat → Nat) (hm : ∀ x, m0 x < 256) (a q : Nat) (hq : q < 256) :
    srcV cd m0 (sMemW a q) = (wordAt m0 a).testBit q := by
  show srcV cd m0 (sMem (a + 31 - q / 8) (q % 8)) = _
  rw [srcV_mem _ _ _ _ (Nat.mod_lt _ (by decide)), wordAt_testBit m0 hm a q hq]

def xorS (cd : Nat → UInt8) (m0 : Nat → Nat) : List Nat → Bool
  | [] => false
  | s :: L => Bool.xor (srcV cd m0 s) (xorS cd m0 L)

/-- Remove `s` from the list if it is there, add it otherwise. -/
def tog (s : Nat) : List Nat → List Nat
  | [] => [s]
  | x :: L => match Nat.beq s x with
    | true => L
    | false => x :: tog s L

theorem tog_xor (cd : Nat → UInt8) (m0 : Nat → Nat) (s : Nat) (L : List Nat) :
    xorS cd m0 (tog s L) = Bool.xor (srcV cd m0 s) (xorS cd m0 L) := by
  induction L with
  | nil => rfl
  | cons x L ih =>
    unfold tog
    split
    · rename_i h
      rw [Nat.eq_of_beq_eq_true h, xorS, ← Bool.xor_assoc, Bool.xor_self, Bool.false_xor]
    · rw [xorS, ih, xorS, ← Bool.xor_assoc, ← Bool.xor_assoc, Bool.xor_comm (srcV cd m0 x)]

/-- Source of bit p of a term: none when its mask has a zero there. -/
def bitT (t : T) (p : Nat) : Option (Option Nat) :=
  match Nat.testBit t.m p with
  | false => some none
  | true =>
    match Nat.ble t.o (Nat.add p 256) with
    | false => none
    | true =>
      let q := Nat.sub (Nat.add p 256) t.o
      match Nat.blt q 256 with
      | false => none
      | true => match t.a with
        | 0 => some (some 0)
        | a + 1 => match Nat.beq (Nat.mod a 2) 0 with
          | true => some (some (sCdW (Nat.div a 2) q))
          | false => some (some (sMemW (Nat.div a 2) q))

/-- The sources of bit p of a form, toggled into `acc`. -/
def bitL (p : Nat) : Lin → List Nat → Option (List Nat)
  | [], acc => some acc
  | t :: L, acc => match bitT t p with
    | none => none
    | some none => bitL p L acc
    | some (some s) => bitL p L (tog s acc)

theorem bitT_ev (cd : Nat → UInt8) (m0 : Nat → Nat) (hm : ∀ x, m0 x < 256) (t : T) (p : Nat) (r : Option Nat)
    (h : bitT t p = some r) :
    (t.ev (sig cd m0)).testBit p = match r with | none => false | some s => srcV cd m0 s := by
  rw [T.ev_testBit]
  unfold bitT at h
  split at h
  · rename_i hb; cases h; rw [hb, Bool.and_false]
  rename_i hb
  split at h
  · cases h
  rename_i ho
  simp only at h
  split at h
  · cases h
  rename_i hq
  have ho : t.o ≤ p + 256 := Nat.le_of_ble_eq_true ho
  have hq : p + 256 - t.o < 256 := Nat.blt_eq.mp hq
  rw [hb, Bool.and_true, decide_eq_true ho, Bool.true_and]
  split at h
  · rename_i ha; cases h
    rw [ha]
    show (2^256 - 1).testBit _ = srcV cd m0 0
    rw [Nat.testBit_two_pow_sub_one, decide_eq_true hq]; rfl
  · rename_i a ha
    rw [ha]
    split at h
    · rename_i he; cases h
      have he : a % 2 = 0 := Nat.eq_of_beq_eq_true he
      show _ = srcV cd m0 (sCdW (a / 2) (p + 256 - t.o))
      rw [srcV_cdW _ _ _ _ hq]
      unfold sig
      rw [if_neg (by omega), if_pos (by omega), show (a + 1) / 2 = a / 2 by omega]
    · rename_i he; cases h
      have he : a % 2 ≠ 0 := Nat.ne_of_beq_eq_false he
      show _ = srcV cd m0 (sMemW (a / 2) (p + 256 - t.o))
      rw [srcV_memW _ _ hm _ _ hq]
      unfold sig
      rw [if_neg (by omega), if_neg (by omega), show (a + 1) / 2 - 1 = a / 2 by omega]

theorem bitL_ev (cd : Nat → UInt8) (m0 : Nat → Nat) (hm : ∀ x, m0 x < 256) (p : Nat) (L : Lin) :
    ∀ (acc r : List Nat), bitL p L acc = some r →
    xorS cd m0 r = Bool.xor ((ev (sig cd m0) L).testBit p) (xorS cd m0 acc) := by
  induction L with
  | nil => intro acc r h; cases h; simp [ev]
  | cons t L ih =>
    intro acc r h
    unfold bitL at h
    split at h
    · cases h
    · rename_i ht
      rw [ih _ _ h, ev, Nat.testBit_xor, bitT_ev cd m0 hm t p none ht, Bool.false_xor]
    · rename_i s ht
      rw [ih _ _ h, tog_xor, ev, Nat.testBit_xor, bitT_ev cd m0 hm t p (some s) ht, ← Bool.xor_assoc,
        Bool.xor_comm _ (srcV cd m0 s)]

/-! Forms sorted out by halves of the range of bits. -/

/-- The terms that have a bit in [lo, lo + w), where o is 2^w - 1. -/
def keep (lo o : Nat) : Lin → Lin
  | [] => []
  | t :: L => match Nat.beq (Nat.land (Nat.shiftRight t.m lo) o) 0 with
    | true => keep lo o L
    | false => t :: keep lo o L

/-- Bits lo .. lo + 2^n - 1 of a form are the ones of `e`. The terms are sorted out by halves of the range. -/
def chkR (e : Nat → List Nat) : Nat → Nat → Lin → Bool
  | 0, lo, L => match bitL lo L (e lo) with
    | some [] => true
    | _ => false
  | n + 1, lo, L => fN (Nat.pow 2 n) fun w => fN (Nat.sub (Nat.pow 2 w) 1) fun o => fN (Nat.add lo w) fun hi =>
      match chkR e n lo (keep lo o L) with
      | true => chkR e n hi (keep hi o L)
      | false => false

theorem keep_ev (σ : Nat → Nat) (lo w p : Nat) (h1 : lo ≤ p) (h2 : p < lo + w) (L : Lin) :
    (ev σ (keep lo (2^w - 1) L)).testBit p = (ev σ L).testBit p := by
  induction L with
  | nil => rfl
  | cons t L ih =>
    unfold keep
    split
    · rename_i h
      have h := Nat.eq_of_beq_eq_true h
      have ht : t.m.testBit p = false := by
        have := congrArg (fun x => x.testBit (p - lo)) h
        change ((t.m >>> lo) &&& (2^w - 1)).testBit (p - lo) = (0 : Nat).testBit (p - lo) at this
        rw [Nat.testBit_and, Nat.testBit_two_pow_sub_one, Nat.testBit_shiftRight, Nat.zero_testBit,
          show lo + (p - lo) = p by omega] at this
        simpa [show p - lo < w by omega] using this
      show _ = ((t.ev σ) ^^^ ev σ L).testBit p
      rw [ih, Nat.testBit_xor, show (t.ev σ).testBit p = false by unfold T.ev; rw [Nat.testBit_and, ht, Bool.and_false],
        Bool.false_xor]
    · show ((t.ev σ) ^^^ ev σ _).testBit p = ((t.ev σ) ^^^ ev σ L).testBit p
      rw [Nat.testBit_xor, Nat.testBit_xor, ih]

theorem chkR_ev (cd : Nat → UInt8) (m0 : Nat → Nat) (hm : ∀ x, m0 x < 256) (e : Nat → List Nat) :
    ∀ (n lo : Nat) (L : Lin), chkR e n lo L = true → ∀ p, lo ≤ p → p < lo + 2^n →
      (ev (sig cd m0) L).testBit p = xorS cd m0 (e p) := by
  intro n
  induction n with
  | zero =>
    intro lo L h p h1 h2
    have : p = lo := by omega
    subst this
    unfold chkR at h
    split at h
    · rename_i hb
      have := bitL_ev cd m0 hm p L _ _ hb
      simp only [xorS] at this
      cases hx : (ev (sig cd m0) L).testBit p <;> cases hy : xorS cd m0 (e p) <;> simp [hx, hy] at this ⊢
    · cases h
  | succ n ih =>
    intro lo L h p h1 h2
    simp only [chkR, fN_eq] at h
    split at h
    · rename_i ha
      by_cases hp : p < lo + 2^n
      · rw [← ih lo _ ha p h1 hp]
        exact (keep_ev _ lo (2^n) p h1 hp L).symm
      · have h2 : p < lo + 2^n + 2^n := by rw [Nat.pow_succ] at h2; omega
        rw [← ih _ _ h p (by show lo + 2^n ≤ p; omega) h2]
        exact (keep_ev _ (lo + 2^n) (2^n) p (by omega) h2 L).symm
    · cases h

theorem chk256_ev (cd : Nat → UInt8) (m0 : Nat → Nat) (hm : ∀ x, m0 x < 256) (L : Lin) (e : Nat → List Nat)
    (h : chkR e 8 0 L = true) : ∀ p, p < 256 → (ev (sig cd m0) L).testBit p = xorS cd m0 (e p) :=
  fun p hp => chkR_ev cd m0 hm e 8 0 L h p (Nat.zero_le _) (by omega)

/-! Segments. -/

def eqStk : List V → List Nat → Bool
  | [], [] => true
  | .c n :: a, m :: b => Nat.beq n m && eqStk a b
  | _, _ => false

theorem eqStk_map (f : V → Nat) (hf : ∀ n, f (.c n) = n) : ∀ (a : List V) (b : List Nat), eqStk a b = true → a.map f = b := by
  intro a
  induction a with
  | nil => intro b h; cases b with
    | nil => rfl
    | cons _ _ => cases h
  | cons v a ih => intro b h; cases b with
    | nil => cases v <;> cases h
    | cons m b =>
      cases v with
      | c n =>
        simp only [eqStk, Bool.and_eq_true] at h
        rw [List.map_cons, hf, ih b h.2, Nat.eq_of_beq_eq_true h.1]
      | _ => cases h

/-- A word of the final memory and the sources of its 256 bits. -/
structure Goal where
  a : Nat
  e : Nat → List Nat

def goalOK (M : Mem) (g : Goal) : Bool :=
  match load g.a M with
  | some v => match toL v with
    | some L => fL L fun L => chkR g.e 8 0 L
    | none => false
  | none => false

/-- The word that is an OR of n forms, which come in the order `ord`. -/
structure OrGoal where
  a : Nat
  n : Nat
  e : Nat → Nat → List Nat
  ord : List Nat := [24, 23, 22, 21, 20, 19, 18, 17, 16, 13, 12, 15, 14, 9, 8, 11, 10, 5, 4, 7, 6, 1, 0, 2, 3]

/-- The forms are the ones of `ord`, one by one. -/
def zipOK (n : Nat) (e : Nat → Nat → List Nat) : List Lin → List Nat → Bool
  | [], [] => true
  | L :: Ls, i :: I => match chkR (e i) 8 0 L with
    | true => Nat.blt i n && zipOK n e Ls I
    | false => false
  | _, _ => false

theorem zipOK_l (n : Nat) (e : Nat → Nat → List Nat) : ∀ (Ls : List Lin) (I : List Nat), zipOK n e Ls I = true →
    ∀ L ∈ Ls, ∃ i, i < n ∧ chkR (e i) 8 0 L = true := by
  intro Ls
  induction Ls with
  | nil => intro I _ L hL; cases hL
  | cons L Ls ih => intro I h; cases I with
    | nil => cases h
    | cons i I =>
      unfold zipOK at h
      split at h
      · rename_i hc
        simp only [Bool.and_eq_true] at h
        intro M hM
        rcases List.mem_cons.mp hM with rfl | hM
        · exact ⟨i, Nat.blt_eq.mp h.1, hc⟩
        · exact ih I h.2 M hM
      · cases h

theorem zipOK_r (n : Nat) (e : Nat → Nat → List Nat) : ∀ (Ls : List Lin) (I : List Nat), zipOK n e Ls I = true →
    ∀ i ∈ I, ∃ L ∈ Ls, chkR (e i) 8 0 L = true := by
  intro Ls
  induction Ls with
  | nil => intro I h i hi; cases I with
    | nil => cases hi
    | cons _ _ => cases h
  | cons L Ls ih => intro I h; cases I with
    | nil => intro i hi; cases hi
    | cons i I =>
      unfold zipOK at h
      split at h
      · rename_i hc
        simp only [Bool.and_eq_true] at h
        intro j hj
        rcases List.mem_cons.mp hj with rfl | hj
        · exact ⟨L, List.mem_cons_self, hc⟩
        · obtain ⟨M, hM, hc⟩ := ih I h.2 j hj
          exact ⟨M, List.mem_cons_of_mem _ hM, hc⟩
      · cases h

def orOK (M : Mem) (g : OrGoal) : Bool :=
  match load g.a M with
  | some (.o Ls) => fLs Ls fun Ls => zipOK g.n g.e Ls g.ord && (List.range g.n).all (fun i => memN i g.ord) && allLt Ls
  | _ => false

def constV (K : List Nat) : List V := K.map V.c

def tstEq : List (Tst × Bool) → List (Tst × Bool) → Bool
  | [], [] => true
  | (.gt a, s) :: L, (.gt b, t) :: M => Nat.beq a b && (s == t) && tstEq L M
  | (.lt a, s) :: L, (.lt b, t) :: M => Nat.beq a b && (s == t) && tstEq L M
  | (.eq a, s) :: L, (.eq b, t) :: M => Nat.beq a b && (s == t) && tstEq L M
  | _, _ => false

theorem tstEq_eq : ∀ (L M : List (Tst × Bool)), tstEq L M = true → L = M := by
  intro L
  induction L with
  | nil => intro M h; cases M with
    | nil => rfl
    | cons _ _ => cases h
  | cons x L ih => intro M h; cases M with
    | nil => rcases x with ⟨x, s⟩; cases x <;> cases h
    | cons y M =>
      obtain ⟨x, s⟩ := x
      obtain ⟨y, t⟩ := y
      cases x <;> cases y <;> first | (cases h; done) | skip
      all_goals
        simp only [tstEq, Bool.and_eq_true, beq_iff_eq] at h
        obtain ⟨⟨h1, h2⟩, h3⟩ := h
        rw [Nat.eq_of_beq_eq_true h1, h2, ih M h3]

/-- Every written word lies in one of the ranges [a, b). -/
def inR (R : List (Nat × Nat)) (M : Mem) : Bool :=
  M.all fun p => R.any fun r => Nat.ble r.1 p.1 && Nat.ble (Nat.add p.1 32) r.2

structure Sg where
  pc : Nat
  st : List Nat
  br : List Bool
  stop : Nat
  st' : List Nat
  hyp : List (Tst × Bool)
  goals : List Goal
  ors : List OrGoal
  rng : List (Nat × Nat)
  fuel : Nat := 400

def segOK (B : List Blk) (J : List Nat) (s : Sg) : Bool :=
  match exec B J s.stop s.fuel ⟨s.pc, (constV s.st, []), s.br, []⟩ with
  | none => false
  | some y => eqStk y.a.1 s.st' && tstEq y.hyp s.hyp && s.goals.all (goalOK y.a.2) && s.ors.all (orOK y.a.2) &&
      inR s.rng y.a.2

theorem constV_val (σ : Nat → Nat) (z : Nat) (K : List Nat) : (constV K).map (V.val σ z) = K := by
  induction K with
  | nil => rfl
  | cons k K ih =>
    show k :: (constV K).map _ = _
    rw [ih]

theorem orAll_zero (σ : Nat → Nat) (Ls : List Lin) : orAll σ Ls = 0 ↔ ∀ L ∈ Ls, ev σ L = 0 := by
  induction Ls with
  | nil => simp [orAll]
  | cons L Ls ih =>
    rw [orAll, Nat.or_eq_zero_iff, ih]
    simp

theorem zero_of_bits (x : Nat) (hx : x < 2^256) : x = 0 ↔ ∀ p, p < 256 → x.testBit p = false := by
  constructor
  · intro h p _; rw [h, Nat.zero_testBit]
  · intro h
    apply Nat.eq_of_testBit_eq
    intro p
    rw [Nat.zero_testBit]
    by_cases hp : p < 256
    · exact h p hp
    · exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by omega)))

/-- **A segment that passes the check is a run**, with one equation for each bit of each goal. -/
theorem seg_sound (E : Env3) (B : List Blk) (J : List Nat) (C : Has E B J) (s : Sg) (h : segOK B J s = true)
    (hz : Assume E.cdsize s.hyp) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256) (S : List Nat) (rds : Nat) (buf : List Nat) :
    ∃ m', Run E ⟨s.pc, s.st ++ S, m0, rds⟩ buf ⟨s.stop, s.st' ++ S, m', rds⟩ buf ∧ (∀ x, m' x < 256) ∧
      (∀ g ∈ s.goals, ∀ p, p < 256 → (wordAt m' g.a).testBit p = xorS E.toEnv.cd m0 (g.e p)) ∧
      (∀ g ∈ s.ors, (wordAt m' g.a = 0 ↔ ∀ i, i < g.n → ∀ p, p < 256 → xorS E.toEnv.cd m0 (g.e i p) = false)) ∧
      ∀ x, (∀ r ∈ s.rng, x < r.1 ∨ r.2 ≤ x) → m' x = m0 x := by
  unfold segOK at h
  split at h
  · cases h
  rename_i y hy
  simp only [Bool.and_eq_true, List.all_eq_true] at h
  obtain ⟨⟨⟨⟨h1, h2⟩, h3⟩, h4⟩, h5⟩ := h
  have h2 := tstEq_eq _ _ h2
  have H0 : SR E m0 S (constV s.st, []) (s.st ++ S) m0 :=
    ⟨by rw [constV_val], ⟨hm0, by simp, fun _ _ => rfl⟩⟩
  obtain ⟨_, _, st', m', R, H⟩ := exec_sound E B J C m0 hm0 S rds buf s.stop s.fuel _ y hy (by rw [h2]; exact hz) _ _ H0
  obtain ⟨hst, hM⟩ := H
  rw [eqStk_map (V.val (sig E.toEnv.cd m0) E.cdsize) (fun _ => rfl) _ _ h1] at hst
  subst hst
  refine ⟨m', R, hM.lt, ?_, ?_, ?_⟩
  · intro g hg p hp
    have := h3 g hg
    unfold goalOK at this
    split at this
    · rename_i v hv
      split at this
      · rename_i L hL
        rw [fL_eq] at this
        rw [← load_ev E.toEnv.cd m0 hm0 E.cdsize _ m' hM g.a v hv, ← toL_ev _ rfl _ v L hL]
        exact chk256_ev _ _ hm0 L g.e this p hp
      · cases this
    · cases this
  · intro g hg
    have := h4 g hg
    unfold orOK at this
    split at this
    · rename_i Ls hv
      rw [fLs_eq] at this
      simp only [Bool.and_eq_true, List.all_eq_true, List.mem_range] at this
      obtain ⟨⟨a1, a2⟩, a3⟩ := this
      rw [← load_ev E.toEnv.cd m0 hm0 E.cdsize _ m' hM g.a _ hv]
      show orAll _ Ls = 0 ↔ _
      rw [orAll_zero]
      have ltL : ∀ L ∈ Ls, ev (sig E.toEnv.cd m0) L < 2^256 := by
        intro L hL
        clear a1 a2 hv
        induction Ls with
        | nil => simp at hL
        | cons L' Ls ih =>
          simp only [allLt, Bool.and_eq_true] at a3
          rcases List.mem_cons.mp hL with rfl | hL
          · exact ev_lt _ _ (Nat.blt_eq.mp a3.1)
          · exact ih a3.2 hL
      constructor
      · intro hz i hi p hp
        obtain ⟨L, hL, hc⟩ := zipOK_r _ _ _ _ a1 i (memN_mem _ _ (a2 i hi))
        rw [← chk256_ev _ _ hm0 L _ hc p hp, hz L hL, Nat.zero_testBit]
      · intro hz L hL
        obtain ⟨i, hi, hc⟩ := zipOK_l _ _ _ _ a1 L hL
        rw [zero_of_bits _ (ltL L hL)]
        intro p hp
        rw [chk256_ev _ _ hm0 L _ hc p hp, hz i hi p hp]
    · cases this
  · intro x hx
    apply hM.out
    intro p hp
    simp only [inR, List.all_eq_true, List.any_eq_true, Bool.and_eq_true] at h5
    obtain ⟨r, hr, r1, r2⟩ := h5 p hp
    have r1 := Nat.le_of_ble_eq_true r1
    have r2 : p.1 + 32 ≤ r.2 := Nat.le_of_ble_eq_true r2
    have := hx r hr
    omega

end MLDSA.KS.H4
