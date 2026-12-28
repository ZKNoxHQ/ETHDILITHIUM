/- SPDX-License-Identifier: MIT
   W4: the model `Wire4x.decode` on bytes of the calldata. A key at w that the model decodes has the shape that the
   bytecode reads (`decode4_cd`): mode and mask, nonzero counts, a last polynomial that ends with the key; and the
   bytes of its expanded key are the words that the bytecode writes (`keyBytes`). -/
import W4.Model
import W4.ALoop
import L6c.Model
import L6c.Inv
import L6c.Ser
import L6c.Run44Base
import L6c.Expand44D
import L6f.T1
import MLDSA.KS.Wire.RejModel

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire

/-! ### The places of a key at w -/

/-- The place of rho. -/
def rhoAt (p : Level) (w : Nat) : Nat := w + 1 + (p.k * p.l + 7) / 8
/-- The place of tr: rho is absent when every polynomial is explicit. -/
def trAt (p : Level) (w mask : Nat) : Nat := rhoAt p w + if mask = 2 ^ (p.k * p.l) - 1 then 0 else 32
/-- The bytes of a polynomial of t1. -/
def t1Sz (f : Bool) : Nat := if f then 320 else 736
/-- The place of the counts. -/
def csAt (p : Level) (w mask : Nat) (f : Bool) : Nat := trAt p w mask + 64 + t1Sz f * p.k

/-- The parameters of the loops over A for a key at w, with the work area at B. -/
def parOf (cd : Nat → UInt8) (p : Level) (w mask : Nat) (f : Bool) (B : Nat) : Par :=
  ⟨B, p.l, p.k, w, csAt p w mask f, mbit mask, tplLanes (Wire.cdBytes cd (rhoAt p w) 32)⟩

/-- The start of polynomial j of A. -/
def aAt (cd : Nat → UInt8) (P : Par) (j : Nat) : Nat := pAt P cd (P.cs + rk P.mb P.nA) j

/-- The words of the polynomial of t1 at ptr. -/
def tW (cd : Nat → UInt8) (f : Bool) (ptr : Nat) : List Nat := if f then L6f.t1Words cd ptr else polyWords cd ptr

/-- The bytes of the expanded key. -/
def keyBytes (cd : Nat → UInt8) (p : Level) (w mask : Nat) (f : Bool) (P : Par) : List Nat :=
  ((List.range (p.k * p.l)).flatMap fun j => (pW P cd j (aAt cd P j)).flatMap wbytes) ++
    (((List.range p.k).flatMap fun i => (tW cd f (trAt p w mask + 64 + t1Sz f * i)).flatMap wbytes) ++
      (wbytes 64 ++ (List.range 64).map fun i => (cd (trAt p w mask + i)).toNat))

theorem rk_rank (mask : Nat) : ∀ f, rk (mbit mask) f = Wire4x.rank mask f
  | 0 => rfl
  | f + 1 => by
    unfold rk Wire4x.rank
    rw [rk_rank mask f]
    unfold mbit
    by_cases h : mask / 2 ^ f % 2 = 1 <;> simp [h]

/-! ### The header -/

theorem levelOf_inv (m : Nat) (p : Level) (h : Wire.levelOf m = some p) : m = Wire.code p := by
  unfold Wire.levelOf at h
  split at h <;> first | (injection h with h; subst h; rfl) | cases h

theorem header_inv (cd : Nat → UInt8) (w n : Nat) (hd : Wire.Head) (r : Bytes)
    (h : Wire.header (Wire.cdBytes cd w n) = .ok (hd, r)) :
    (cd w).toNat = 64 * Wire.code hd.p + hd.fipsT1.toNat ∧ hd.mask < 2 ^ (hd.p.k * hd.p.l) ∧
      hd.mask = MLDSA.big (Wire.cdBytes cd (w + 1) ((hd.p.k * hd.p.l + 7) / 8)) ∧
      1 + (hd.p.k * hd.p.l + 7) / 8 ≤ n ∧
      r = Wire.cdBytes cd (rhoAt hd.p w) (n - (1 + (hd.p.k * hd.p.l + 7) / 8)) := by
  unfold Wire.header at h
  obtain ⟨c1, r1, h1, h2⟩ := Wire.andThen_ok h
  obtain ⟨hn1, hc1, hr1⟩ := take_inv cd w n 1 c1 r1 h1
  have hc : c1.getD 0 0 = cd w := by rw [hc1]; simp [Wire.cdBytes]
  dsimp only at h2
  rw [hc] at h2
  split at h2
  · cases h2
  · rename_i p hp
    have hlev := levelOf_inv _ _ hp
    split at h2
    · cases h2
    · rename_i hm
      obtain ⟨c2, r2, h3, h4⟩ := Wire.andThen_ok h2
      rw [hr1] at h3
      obtain ⟨hn2, hc2, hr2⟩ := take_inv cd (w + 1) (n - 1) _ c2 r2 h3
      split at h4
      · cases h4
      · rename_i hmk
        injection h4 with h4
        obtain ⟨e1, e2⟩ := Prod.mk.inj h4
        subst e1
        refine ⟨?_, by simpa using hmk, by rw [hc2], by dsimp only; omega, ?_⟩
        · dsimp only
          by_cases h1 : (cd w).toNat % 64 = 1
          · rw [decide_eq_true h1]; show _ = _ + 1; omega
          · rw [decide_eq_false h1]; show _ = _ + 0; omega
        · rw [← e2, hr2]
          unfold rhoAt
          congr 1
          dsimp only
          omega

/-! ### A polynomial of A -/

/-- The calldata at ptr with the byte c in front. -/
def withB (cd : Nat → UInt8) (c : UInt8) (ptr : Nat) : Nat → UInt8 := fun x => if x = 0 then c else cd (ptr + x - 1)

theorem withB_tail (cd : Nat → UInt8) (c : UInt8) (ptr n : Nat) : Wire.cdBytes (withB cd c ptr) 1 n = Wire.cdBytes cd ptr n := by
  unfold Wire.cdBytes
  apply List.map_congr_left
  intro i _
  show (if 1 + i = 0 then c else cd (ptr + (1 + i) - 1)) = _
  rw [if_neg (by omega), show ptr + (1 + i) - 1 = ptr + i by omega]

theorem withB_cons (cd : Nat → UInt8) (c : UInt8) (ptr n : Nat) :
    Wire.cdBytes (withB cd c ptr) 0 (1 + n) = c :: Wire.cdBytes cd ptr n := by
  rw [cdBytes_cons, Nat.zero_add, withB_tail]; rfl

/-- The coefficients of polynomial j in the model. -/
def pM (cd : Nat → UInt8) (P : Par) (j ptr : Nat) : List Nat :=
  if P.mb j then Wire.fields23 32 (Wire.cdBytes cd ptr 736) else dPoly (P.acc cd j) cd ptr

theorem ser_pM (cd : Nat → UInt8) (P : Par) (j ptr : Nat) :
    (serializePoly (pM cd P j ptr).toArray).map UInt8.toNat = (pW P cd j ptr).flatMap wbytes := by
  unfold pM pW
  split
  · exact ser_explicit cd ptr
  · exact ser_derived _ cd ptr (accOf_length _ _)

theorem polyA4_inv (a c : Nat) (ha : 255 ≤ a) (rho : Bytes) (cd : Nat → UInt8) (p : Level) (w mask : Nat) (f : Bool)
    (B : Nat) (cs : Bytes) (hcs : ∀ j, j < p.k * p.l → mbit mask j = false →
      cs.getD (Wire4x.rank mask j) 0 = cd (csAt p w mask f + rk (mbit mask) j))
    (hρ : mask ≠ 2 ^ (p.k * p.l) - 1 → rho = Wire.cdBytes cd (rhoAt p w) 32) (j ptr L : Nat) (x : List Nat) (r : Bytes)
    (hj : j < p.k * p.l) (h1 : j % p.l < 256) (h2 : j / p.l < 256)
    (h : Wire4x.polyA (fips a c) rho p mask cs j (Wire.cdBytes cd ptr L) = .ok (x, r)) :
    (mbit mask j = false → (parOf cd p w mask f B).cnt cd j ≠ 0) ∧ pNext (parOf cd p w mask f B) cd j ptr ≤ ptr + L ∧
      r = Wire.cdBytes cd (pNext (parOf cd p w mask f B) cd j ptr) (ptr + L - pNext (parOf cd p w mask f B) cd j ptr) ∧
      x = pM cd (parOf cd p w mask f B) j ptr := by
  unfold Wire4x.polyA at h
  unfold pNext pM
  show _ ∧ (if mbit mask j then _ else _) ≤ _ ∧ r = Wire.cdBytes cd (if mbit mask j then _ else _)
    (ptr + L - (if mbit mask j then _ else _)) ∧ x = if mbit mask j then _ else _
  by_cases hm : mask / 2 ^ j % 2 = 1
  · have hb : mbit mask j = true := decide_eq_true hm
    rw [if_pos hm] at h
    simp only [hb, if_true]
    unfold Wire.poly23 at h
    obtain ⟨c', r', ht, h3⟩ := Wire.andThen_ok h
    obtain ⟨hn, hc', hr'⟩ := take_inv cd ptr L 736 c' r' ht
    injection h3 with h3
    obtain ⟨e1, e2⟩ := Prod.mk.inj h3
    refine ⟨fun hf => absurd hf (by decide), by omega, ?_, by rw [← e1, hc']⟩
    rw [← e2, hr', show ptr + L - (ptr + 736) = L - 736 by omega]
  · have hb : mbit mask j = false := by unfold mbit; simpa using hm
    have hne : mask ≠ 2 ^ (p.k * p.l) - 1 := fun h => hm (h ▸ Wire.full_bit _ j hj)
    have hρ' := hρ hne
    have hρl : rho.length = 32 := by rw [hρ', Wire.cdBytes_length]
    rw [if_neg hm, hcs j hj hb, ← withB_cons] at h
    simp only [hb, Bool.false_eq_true, if_false]
    generalize hcb : cd (csAt p w mask f + rk (mbit mask) j) = cb at h
    have hc0 : withB cd cb ptr 0 = cb := rfl
    have hacc : accAt (withB cd cb ptr) rho p.l j 0 = (parOf cd p w mask f B).acc cd j := by
      unfold accAt Par.acc Par.st Par.cnt parOf
      dsimp only
      rw [hc0, hρ', hcb]
    have h' : Wire.polyA (fips a c) rho p 0 j (Wire.cdBytes (withB cd cb ptr) 0 (1 + L)) = .ok (x, r) := by
      unfold Wire.polyA; rw [if_neg (by rw [Nat.zero_div]; decide)]; exact h
    have hz : mbit 0 j = false := by unfold mbit; rw [Nat.zero_div]; rfl
    obtain ⟨i1, i2, i3⟩ := polyA_inv a c ha rho hρl (withB cd cb ptr) p 0 j 0 (1 + L) x r h1 h2 h'
    have hcne := i1 hz
    rw [hc0] at hcne
    rw [nextP_len, hz, hacc] at i2 i3
    simp only [Bool.false_eq_true, if_false, Nat.zero_add] at i2 i3
    have hcnt : (parOf cd p w mask f B).cnt cd j = cb.toNat := by
      show (cd (csAt p w mask f + rk (mbit mask) j)).toNat = _
      rw [hcb]
    refine ⟨fun _ => by rw [hcnt]; exact hcne, by omega, ?_, ?_⟩
    · rw [i3]
      generalize 23 * (32 - ((parOf cd p w mask f B).acc cd j).length / 8) = e
      unfold Wire.cdBytes
      rw [show 1 + L - (1 + e) = ptr + L - (ptr + e) by omega]
      apply List.map_congr_left
      intro i _
      show (if 1 + e + i = 0 then cb else cd (ptr + (1 + e + i) - 1)) = _
      rw [if_neg (by omega), show ptr + (1 + e + i) - 1 = ptr + e + i by omega]
    · have hd := derived_cd a c ha rho hρl (withB cd cb ptr) p.l j 0 r (by rw [hc0]; exact hcne) h1 h2
      rw [hacc] at hd
      have e : Wire.cdBytes (withB cd cb ptr) 0 (1 + L) =
          Wire.cdBytes (withB cd cb ptr) 0 (1 + 23 * (32 - ((parOf cd p w mask f B).acc cd j).length / 8)) ++ r := by
        have := Wire.cdBytes_add (withB cd cb ptr) 0 (1 + 23 * (32 - ((parOf cd p w mask f B).acc cd j).length / 8))
          (1 + L - (1 + 23 * (32 - ((parOf cd p w mask f B).acc cd j).length / 8)))
        rw [Nat.zero_add, ← i3, Nat.add_sub_cancel' i2] at this
        exact this
      rw [e, hd] at h
      injection h with h
      have hx := (Prod.mk.inj h).1
      rw [← hx]
      unfold dPoly
      rw [Nat.zero_add, withB_tail]

/-- The loop over A. -/
theorem many_polyA4_inv (a c : Nat) (ha : 255 ≤ a) (rho : Bytes) (cd : Nat → UInt8) (p : Level) (w mask : Nat) (f : Bool)
    (B : Nat) (cs : Bytes) (hcs : ∀ j, j < p.k * p.l → mbit mask j = false →
      cs.getD (Wire4x.rank mask j) 0 = cd (csAt p w mask f + rk (mbit mask) j))
    (hρ : mask ≠ 2 ^ (p.k * p.l) - 1 → rho = Wire.cdBytes cd (rhoAt p w) 32)
    (hfl : ∀ j, j < p.k * p.l → j % p.l < 256 ∧ j / p.l < 256) (p0 e : Nat) :
    ∀ (m j : Nat) (xs : List (List Nat)) (rest : Bytes), j + m = p.k * p.l →
      pAt (parOf cd p w mask f B) cd p0 j ≤ e →
      Wire.many (Wire4x.polyA (fips a c) rho p mask cs) j m
        (Wire.cdBytes cd (pAt (parOf cd p w mask f B) cd p0 j) (e - pAt (parOf cd p w mask f B) cd p0 j)) = .ok (xs, rest) →
      (∀ i, j ≤ i → i < p.k * p.l → mbit mask i = false → (parOf cd p w mask f B).cnt cd i ≠ 0) ∧
      pAt (parOf cd p w mask f B) cd p0 (p.k * p.l) ≤ e ∧
      rest = Wire.cdBytes cd (pAt (parOf cd p w mask f B) cd p0 (p.k * p.l)) (e - pAt (parOf cd p w mask f B) cd p0 (p.k * p.l)) ∧
      xs = (List.range m).map fun i => pM cd (parOf cd p w mask f B) (j + i) (pAt (parOf cd p w mask f B) cd p0 (j + i)) := by
  intro m
  induction m with
  | zero =>
    intro j xs rest hj hle h
    have hj' : j = p.k * p.l := by omega
    subst hj'
    simp only [Wire.many] at h
    injection h with h
    obtain ⟨e1, e2⟩ := Prod.mk.inj h
    exact ⟨fun i h1 h2 => absurd h2 (by omega), hle, e2.symm, e1.symm⟩
  | succ m ih =>
    intro j xs rest hj hle h
    simp only [Wire.many] at h
    obtain ⟨x, r1, hp, h2⟩ := Wire.andThen_ok h
    obtain ⟨xs', r2, hq, h3⟩ := Wire.andThen_ok h2
    injection h3 with h3
    obtain ⟨e1, e2⟩ := Prod.mk.inj h3
    have hfj := hfl j (by omega)
    obtain ⟨i1, i2, i3, i4⟩ := polyA4_inv a c ha rho cd p w mask f B cs hcs hρ j _ _ x r1 (by omega) hfj.1 hfj.2 hp
    rw [Nat.add_sub_cancel' hle] at i2 i3
    rw [i3] at hq
    obtain ⟨k1, k2, k3, k4⟩ := ih (j + 1) xs' r2 (by omega) i2 hq
    refine ⟨fun i h1 h2 hb => ?_, k2, by rw [← e2]; exact k3, ?_⟩
    · by_cases hij : i = j
      · subst hij; exact i1 hb
      · exact k1 i (by omega) h2 hb
    · rw [← e1, i4, k4, List.range_succ_eq_map, List.map_cons, List.map_map]
      congr 1
      apply List.map_congr_left
      intro i _
      show pM _ _ (j + 1 + i) _ = pM _ _ (j + (i + 1)) _
      rw [show j + 1 + i = j + (i + 1) by omega]

/-! ### The polynomials of t1 -/

/-- The coefficients of the polynomial of t1 at ptr in the model. -/
def tM (cd : Nat → UInt8) (f : Bool) (ptr : Nat) : List Nat :=
  if f then L6f.t1Poly cd ptr else Wire.fields23 32 (Wire.cdBytes cd ptr 736)

theorem ser_tM (cd : Nat → UInt8) (f : Bool) (ptr : Nat) :
    (serializePoly (tM cd f ptr).toArray).map UInt8.toNat = (tW cd f ptr).flatMap wbytes := by
  unfold tM tW
  split
  · exact L6f.ser_t1 cd ptr
  · exact ser_explicit cd ptr

theorem t_inv (cd : Nat → UInt8) (f : Bool) (ptr L : Nat) (x : List Nat) (r : Bytes)
    (h : (if f then Wire.polyT1 else Wire.poly23) (Wire.cdBytes cd ptr L) = .ok (x, r)) :
    t1Sz f ≤ L ∧ x = tM cd f ptr ∧ r = Wire.cdBytes cd (ptr + t1Sz f) (L - t1Sz f) := by
  cases f with
  | true =>
    simp only [if_true] at h
    have h0 := h
    unfold Wire.polyT1 at h
    obtain ⟨c', r', ht, h3⟩ := Wire.andThen_ok h
    obtain ⟨hn, _, hr'⟩ := take_inv cd ptr L 320 c' r' ht
    injection h3 with h3
    have e2 := (Prod.mk.inj h3).2
    have hr : r = Wire.cdBytes cd (ptr + 320) (L - 320) := by rw [← e2, hr']
    refine ⟨hn, ?_, hr⟩
    have e := Wire.cdBytes_add cd ptr 320 (L - 320)
    rw [Nat.add_sub_cancel' hn] at e
    rw [e, L6f.polyT1_chunk] at h0
    injection h0 with h0
    exact (Prod.mk.inj h0).1.symm
  | false =>
    simp only [Bool.false_eq_true, if_false] at h
    unfold Wire.poly23 at h
    obtain ⟨c', r', ht, h3⟩ := Wire.andThen_ok h
    obtain ⟨hn, hc', hr'⟩ := take_inv cd ptr L 736 c' r' ht
    injection h3 with h3
    obtain ⟨e1, e2⟩ := Prod.mk.inj h3
    exact ⟨hn, by rw [← e1, hc']; rfl, by rw [← e2, hr']; rfl⟩

theorem many_t_inv (cd : Nat → UInt8) (f : Bool) : ∀ (m j ptr L : Nat) (xs : List (List Nat)) (r : Bytes),
    Wire.many (fun _ => if f then Wire.polyT1 else Wire.poly23) j m (Wire.cdBytes cd ptr L) = .ok (xs, r) →
    t1Sz f * m ≤ L ∧ xs = ((List.range m).map fun i => tM cd f (ptr + t1Sz f * i)) ∧
      r = Wire.cdBytes cd (ptr + t1Sz f * m) (L - t1Sz f * m) := by
  intro m
  induction m with
  | zero =>
    intro j ptr L xs r h
    simp only [Wire.many] at h
    injection h with h
    obtain ⟨e1, e2⟩ := Prod.mk.inj h
    exact ⟨Nat.zero_le _, e1.symm, e2.symm⟩
  | succ m ih =>
    intro j ptr L xs r h
    simp only [Wire.many] at h
    obtain ⟨x, r1, hp, h2⟩ := Wire.andThen_ok h
    obtain ⟨xs', r2, hq, h3⟩ := Wire.andThen_ok h2
    injection h3 with h3
    obtain ⟨e1, e2⟩ := Prod.mk.inj h3
    obtain ⟨i1, i2, i3⟩ := t_inv cd f ptr L x r1 hp
    rw [i3] at hq
    obtain ⟨k1, k2, k3⟩ := ih (j + 1) _ _ xs' r2 hq
    have hs : t1Sz f * (m + 1) = t1Sz f * m + t1Sz f := Nat.mul_succ _ _
    refine ⟨by omega, ?_, ?_⟩
    · rw [← e1, i2, k2, List.range_succ_eq_map, List.map_cons, List.map_map]
      congr 1
      apply List.map_congr_left
      intro i _
      show tM cd f _ = tM cd f (ptr + t1Sz f * (i + 1))
      rw [show t1Sz f * (i + 1) = t1Sz f * i + t1Sz f from Nat.mul_succ _ _]
      congr 1; omega
    · rw [← e2, k3, hs]
      congr 1 <;> omega

/-! ### The key -/

theorem level_kl (p : Level) : ∀ j, j < p.k * p.l → j % p.l < 256 ∧ j / p.l < 256 := by
  intro j hj
  have hl : 0 < p.l ∧ p.l < 256 ∧ p.k < 256 := by cases p <;> decide
  exact ⟨Nat.lt_trans (Nat.mod_lt _ hl.1) hl.2.1,
    Nat.lt_trans (Nat.div_lt_of_lt_mul (by rw [Nat.mul_comm]; exact hj)) hl.2.2⟩

/-- **A key at w that the model decodes, as the bytecode reads it.** -/
theorem decode4_cd (a c : Nat) (ha : 255 ≤ a) (cd : Nat → UInt8) (w n B : Nat) (p : Level) (K : Key)
    (h : Wire4x.decode (fips a c) (Wire.cdBytes cd w n) = .ok (p, K)) :
    ∃ (f : Bool) (mask : Nat), mask < 2 ^ (p.k * p.l) ∧ (cd w).toNat = 64 * Wire.code p + f.toNat ∧
      mask = MLDSA.big (Wire.cdBytes cd (w + 1) ((p.k * p.l + 7) / 8)) ∧
      csAt p w mask f + rk (mbit mask) (p.k * p.l) ≤ w + n ∧
      (∀ j, j < p.k * p.l → mbit mask j = false → (parOf cd p w mask f B).cnt cd j ≠ 0) ∧
      aAt cd (parOf cd p w mask f B) (p.k * p.l) = w + n ∧
      (serialize K).map UInt8.toNat = keyBytes cd p w mask f (parOf cd p w mask f B) := by
  unfold Wire4x.decode at h
  obtain ⟨hd, r1, h1, h2⟩ := Wire.andThen_ok h
  obtain ⟨rho, r2, h3, h4⟩ := Wire.andThen_ok h2
  obtain ⟨tr, r3, h5, h6⟩ := Wire.andThen_ok h4
  obtain ⟨t, r4, h7, h8⟩ := Wire.andThen_ok h6
  obtain ⟨cs, r5, h9, h10⟩ := Wire.andThen_ok h8
  obtain ⟨xs, r6, h11, h12⟩ := Wire.andThen_ok h10
  obtain ⟨a1, a2, a3, a4, a5⟩ := header_inv cd w n hd r1 h1
  obtain ⟨p', f, mask⟩ := hd
  dsimp only at *
  split at h12
  rotate_left
  · cases h12
  rename_i hr6
  injection h12 with h12
  obtain ⟨hp, hK⟩ := Prod.mk.inj h12
  subst hp
  -- rho
  have hrho : (mask ≠ 2 ^ (p'.k * p'.l) - 1 → rho = Wire.cdBytes cd (rhoAt p' w) 32) ∧ trAt p' w mask ≤ w + n ∧
      r2 = Wire.cdBytes cd (trAt p' w mask) (w + n - trAt p' w mask) := by
    rw [a5] at h3
    unfold Wire.seed at h3
    unfold trAt
    split at h3
    · rename_i hfull
      injection h3 with h3
      have e2 := (Prod.mk.inj h3).2
      rw [if_pos hfull]
      refine ⟨fun hne => absurd hfull hne, by unfold rhoAt; omega, ?_⟩
      rw [← e2, Nat.add_zero]
      congr 1
      unfold rhoAt; omega
    · rename_i hfull
      obtain ⟨b1, b2, b3⟩ := take_inv cd _ _ 32 rho r2 h3
      rw [if_neg hfull]
      refine ⟨fun _ => b2, by unfold rhoAt; omega, ?_⟩
      rw [b3]
      congr 1
      unfold rhoAt; omega
  obtain ⟨hρ, htr, hr2⟩ := hrho
  rw [hr2] at h5
  obtain ⟨c1, c2, c3⟩ := take_inv cd _ _ 64 tr r3 h5
  rw [c3] at h7
  obtain ⟨d1, d2, d3⟩ := many_t_inv cd f p'.k 0 _ _ t r4 h7
  rw [d3] at h9
  obtain ⟨e1, e2, e3⟩ := take_inv cd _ _ _ cs r5 h9
  have hcsA : trAt p' w mask + 64 + t1Sz f * p'.k = csAt p' w mask f := rfl
  rw [hcsA] at e2 e3
  have hP : (parOf cd p' w mask f B).cs + rk (parOf cd p' w mask f B).mb (parOf cd p' w mask f B).nA =
      csAt p' w mask f + Wire4x.rank mask (p'.k * p'.l) := by
    show csAt p' w mask f + rk (mbit mask) (p'.k * p'.l) = _
    rw [rk_rank]
  have hrank : ∀ j, j < p'.k * p'.l → mbit mask j = false → Wire4x.rank mask j < Wire4x.rank mask (p'.k * p'.l) := by
    intro j hj hb
    have mono : ∀ m, j + 1 ≤ m → Wire4x.rank mask (j + 1) ≤ Wire4x.rank mask m := by
      intro m hm
      induction m with
      | zero => omega
      | succ m ih =>
        by_cases hjm : j = m
        · rw [hjm]; exact Nat.le_refl _
        · exact Nat.le_trans (ih (by omega)) (by
            show _ ≤ Wire4x.rank mask m + _
            exact Nat.le_add_right _ _)
    have hs : Wire4x.rank mask (j + 1) = Wire4x.rank mask j + 1 := by
      show Wire4x.rank mask j + _ = _
      rw [if_neg (by simpa [mbit] using hb)]
    have := mono (p'.k * p'.l) hj
    omega
  have hcs : ∀ j, j < p'.k * p'.l → mbit mask j = false →
      cs.getD (Wire4x.rank mask j) 0 = cd (csAt p' w mask f + rk (mbit mask) j) := by
    intro j hj hb
    have hlt := hrank j hj hb
    rw [e2, rk_rank, List.getD_eq_getElem?_getD]
    unfold Wire.cdBytes
    rw [List.getElem?_map, List.getElem?_range hlt]
    rfl
  have hle : csAt p' w mask f + Wire4x.rank mask (p'.k * p'.l) ≤ w + n := by rw [← hcsA]; omega
  have hr5 : r5 = Wire.cdBytes cd (pAt (parOf cd p' w mask f B) cd (csAt p' w mask f + Wire4x.rank mask (p'.k * p'.l)) 0)
      (w + n - pAt (parOf cd p' w mask f B) cd (csAt p' w mask f + Wire4x.rank mask (p'.k * p'.l)) 0) := by
    rw [e3]
    show Wire.cdBytes cd _ _ = Wire.cdBytes cd (csAt p' w mask f + Wire4x.rank mask (p'.k * p'.l)) _
    congr 1
    show _ = w + n - (csAt p' w mask f + Wire4x.rank mask (p'.k * p'.l))
    rw [← hcsA]; omega
  rw [hr5] at h11
  obtain ⟨g1, g2, g3, g4⟩ := many_polyA4_inv a c ha rho cd p' w mask f B cs hcs hρ (level_kl p') _ (w + n) (p'.k * p'.l) 0
    xs r6 (by omega) hle h11
  have hend : pAt (parOf cd p' w mask f B) cd (csAt p' w mask f + Wire4x.rank mask (p'.k * p'.l)) (p'.k * p'.l) = w + n := by
    rw [g3, Wire.cdBytes_length] at hr6; omega
  refine ⟨f, mask, a2, a1, a3, by rw [rk_rank]; exact hle, fun j hj => g1 j (Nat.zero_le _) hj, ?_, ?_⟩
  · unfold aAt; rw [hP]; exact hend
  · rw [← hK]
    unfold serialize keyBytes
    rw [partA_gen]
    simp only [List.map_append, List.map_flatMap, wordBE_bytes, List.append_assoc]
    refine L6f.app_eq ?_ (L6f.app_eq ?_ (L6f.app_eq rfl ?_))
    · apply MLDSA.FIPS204.flatMap_congr
      intro j hj
      have hj' := List.mem_range.mp hj
      rw [g4, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hj', Option.map_some, Option.getD_some,
        Nat.zero_add, ser_pM]
      unfold aAt; rw [hP]
    · rw [d2]
      simp only [List.toList_toArray, List.map_map, List.flatMap_map]
      apply MLDSA.FIPS204.flatMap_congr
      intro i _
      exact ser_tM cd f _
    · rw [c2]
      unfold Wire.cdBytes
      rw [List.map_map]
      rfl

end W4
