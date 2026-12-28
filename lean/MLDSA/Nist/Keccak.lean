/- SPDX-License-Identifier: MIT -/
import MLDSA.Shake
import MLDSA.Nist.Decode

/-!
# KECCAK-p[1600, 24] of FIPS 202 and the permutation of `Shake.lean`

`Shake.lean` keeps the state as 25 words of 64 bits and runs a round lane by
lane. `Fips202.lean` transcribes the standard bit by bit. `bitsOf a` is the
state array of the 25 lanes `a`: A[x, y, z] is bit z of lane x + 5y. The
result of this file is `permute_eq`: the permutation of the model is
KECCAK-p[1600, 24] on that state array.
-/

namespace MLDSA.FIPS202

open MLDSA.FIPS204 (getD_toArray getD_map_range flatMap_congr)

/-! ### State arrays as strings -/

theorem getD_append_left {α : Type} (l l' : List α) (i : Nat) (d : α) (h : i < l.length) :
    (l ++ l').getD i d = l.getD i d := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]

theorem getD_append_right {α : Type} (l l' : List α) (i : Nat) (d : α) (h : l.length ≤ i) :
    (l ++ l').getD i d = l'.getD (i - l.length) d := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right h]

theorem block_length {α : Type} (g : Nat → List α) (m : Nat) (hg : ∀ i, (g i).length = m) :
    ∀ n, ((List.range n).flatMap g).length = n * m
  | 0 => by simp
  | n + 1 => by
    rw [List.range_succ, List.flatMap_append, List.length_append, block_length g m hg n]
    simp [hg, Nat.succ_mul]

theorem block_getD {α : Type} (g : Nat → List α) (m : Nat) (hg : ∀ i, (g i).length = m) (d : α) :
    ∀ (n i j : Nat), i < n → j < m →
      ((List.range n).flatMap g).getD (m * i + j) d = (g i).getD j d
  | 0, _, _, hi, _ => by omega
  | n + 1, i, j, hi, hj => by
    rw [List.range_succ, List.flatMap_append]
    have hlen := block_length g m hg n
    by_cases h : i < n
    · have hlt : m * i + j < ((List.range n).flatMap g).length := by
        rw [hlen]
        calc m * i + j < m * i + m := by omega
          _ = m * (i + 1) := by rw [Nat.mul_succ]
          _ ≤ m * n := Nat.mul_le_mul_left _ h
          _ = n * m := Nat.mul_comm _ _
      rw [getD_append_left _ _ _ _ hlt]
      exact block_getD g m hg d n i j h hj
    · have hin : i = n := by omega
      subst hin
      have hge : ((List.range i).flatMap g).length ≤ m * i + j := by
        rw [hlen, Nat.mul_comm]
        omega
      rw [getD_append_right _ _ _ _ hge, hlen]
      simp only [List.flatMap_cons, List.flatMap_nil, List.append_nil]
      congr 1
      rw [Nat.mul_comm]
      omega

theorem Lane_length (f : Nat → Nat → Nat → Bool) (i j : Nat) : (Lane f i j).length = 64 := by
  simp [Lane, w]

theorem Plane_length (f : Nat → Nat → Nat → Bool) (j : Nat) : (Plane f j).length = 320 := by
  unfold Plane
  rw [block_length _ 64 (fun i => Lane_length f i j)]

theorem state_size (f : Nat → Nat → Nat → Bool) : (state f).size = 1600 := by
  unfold state
  rw [List.size_toArray, block_length _ 320 (Plane_length f)]

/-- Section 3.1.2 after Section 3.1.3: the bits of `state f` are those of f. -/
theorem bit_state (f : Nat → Nat → Nat → Bool) (x y z : Nat) (hx : x < 5) (hy : y < 5)
    (hz : z < 64) : bit (state f) x y z = f x y z := by
  unfold bit state
  rw [getD_toArray, show w * (5 * y + x) + z = 320 * y + (64 * x + z) by simp only [w]; omega,
    block_getD _ 320 (Plane_length f) false 5 y (64 * x + z) hy (by omega)]
  unfold Plane
  rw [block_getD _ 64 (fun i => Lane_length f i y) false 5 x z hx hz]
  unfold Lane
  rw [w, getD_map_range _ _ _ _ hz]

theorem state_congr (f g : Nat → Nat → Nat → Bool)
    (h : ∀ x y z, x < 5 → y < 5 → z < 64 → f x y z = g x y z) : state f = state g := by
  unfold state
  congr 1
  apply flatMap_congr
  intro j hj
  unfold Plane
  apply flatMap_congr
  intro i hi
  unfold Lane
  apply List.map_congr_left
  intro z hz
  exact h i j z (List.mem_range.mp hi) (List.mem_range.mp hj) (by simpa [w] using List.mem_range.mp hz)

/-- A state array is the state array of its own bits. -/
theorem state_bit (f : Nat → Nat → Nat → Bool) : state (bit (state f)) = state f :=
  state_congr _ _ fun x y z hx hy hz => bit_state f x y z hx hy hz

/-! ### The 25 lanes of the model as a state array -/

/-- Bit z of lane x + 5y. -/
def laneBit (a : Array UInt64) (x y z : Nat) : Bool := (a.getD (x + 5 * y) 0).toNat.testBit z

/-- The state array of 25 lanes. -/
def bitsOf (a : Array UInt64) : State := state (laneBit a)

theorem bit_bitsOf (a : Array UInt64) (x y z : Nat) (hx : x < 5) (hy : y < 5) (hz : z < 64) :
    bit (bitsOf a) x y z = (a.getD (x + 5 * y) 0).toNat.testBit z :=
  bit_state _ x y z hx hy hz

/-! ### Bits of 64-bit words -/

theorem tb_xor (u v : UInt64) (z : Nat) :
    (u ^^^ v).toNat.testBit z = xor (u.toNat.testBit z) (v.toNat.testBit z) := by
  rw [UInt64.toNat_xor, Nat.testBit_xor]

theorem tb_and (u v : UInt64) (z : Nat) :
    (u &&& v).toNat.testBit z = (u.toNat.testBit z && v.toNat.testBit z) := by
  rw [UInt64.toNat_and, Nat.testBit_and]

theorem tb_high (u : UInt64) (z : Nat) (hz : 64 ≤ z) : u.toNat.testBit z = false := by
  apply Nat.testBit_lt_two_pow
  calc u.toNat < 2 ^ 64 := u.toNat_lt
    _ ≤ 2 ^ z := Nat.pow_le_pow_right (by decide) hz

theorem tb_not (u : UInt64) (z : Nat) (hz : z < 64) :
    (~~~u).toNat.testBit z = !u.toNat.testBit z := by
  rw [UInt64.toNat_not, show UInt64.size - 1 - u.toNat = 2 ^ 64 - (u.toNat + 1) by
    simp only [UInt64.size]; omega, Nat.testBit_two_pow_sub_succ u.toNat_lt]
  simp [hz]

/-- A rotation to the left by n moves bit z - n to bit z. -/
theorem tb_rol (u n : UInt64) (z : Nat) (hn : n.toNat < 64) (hz : z < 64) :
    (Shake.rol u n).toNat.testBit z = u.toNat.testBit ((z + 64 - n.toNat) % 64) := by
  unfold Shake.rol
  by_cases h0 : n = 0
  · subst h0
    simp only [beq_self_eq_true, if_true]
    congr 1
    show z = (z + 64 - 0) % 64
    omega
  · have hne : (n == 0) = false := by simpa using h0
    have hpos : 0 < n.toNat := by
      apply Nat.pos_of_ne_zero
      intro h
      exact h0 (UInt64.toNat_inj.mp h)
    rw [hne]
    simp only [Bool.false_eq_true, if_false]
    have hsub : (64 - n).toNat = 64 - n.toNat := by
      rw [UInt64.toNat_sub]
      show (2 ^ 64 - n.toNat + 64) % 2 ^ 64 = 64 - n.toNat
      omega
    rw [UInt64.toNat_or, Nat.testBit_or, UInt64.toNat_shiftLeft, UInt64.toNat_shiftRight, hsub,
      Nat.testBit_mod_two_pow, Nat.testBit_shiftLeft, Nat.testBit_shiftRight,
      Nat.mod_eq_of_lt hn, Nat.mod_eq_of_lt (show 64 - n.toNat < 64 by omega)]
    by_cases hzn : n.toNat ≤ z
    · have e1 : (z + 64 - n.toNat) % 64 = z - n.toNat := by omega
      have e2 : u.toNat.testBit (64 - n.toNat + z) = false := tb_high u _ (by omega)
      rw [e1, e2]
      simp [hz, hzn]
    · have e1 : (z + 64 - n.toNat) % 64 = 64 - n.toNat + z := by omega
      rw [e1]
      simp [hz, hzn]

/-! ### The round of the model, lane by lane -/

theorem getD_ofFn {α : Type} {n : Nat} (f : Fin n → α) (i : Nat) (d : α) (h : i < n) :
    (Array.ofFn f).getD i d = f ⟨i, h⟩ := by
  rw [Array.getD_eq_getD_getElem?, Array.getElem?_ofFn, dif_pos h]
  rfl

theorem columns_getD (a : Array UInt64) (x : Nat) (hx : x < 5) :
    (Shake.columns a).getD x 0 =
      a.getD x 0 ^^^ a.getD (x + 5) 0 ^^^ a.getD (x + 10) 0 ^^^ a.getD (x + 15) 0 ^^^
        a.getD (x + 20) 0 := by
  unfold Shake.columns
  rw [getD_ofFn _ _ _ hx]

theorem effect_getD (a : Array UInt64) (x : Nat) (hx : x < 5) :
    (Shake.effect a).getD x 0 =
      (Shake.columns a).getD ((x + 4) % 5) 0 ^^^
        Shake.rol ((Shake.columns a).getD ((x + 1) % 5) 0) 1 := by
  unfold Shake.effect
  dsimp only
  rw [getD_ofFn _ _ _ hx]

theorem moved_getD (a : Array UInt64) (X Y : Nat) (hX : X < 5) (hY : Y < 5) :
    (Shake.moved a).getD (X + 5 * Y) 0 =
      Shake.rol (a.getD ((X + 3 * Y) % 5 + 5 * X) 0 ^^^ (Shake.effect a).getD ((X + 3 * Y) % 5) 0)
        (Shake.rho.getD ((X + 3 * Y) % 5 + 5 * X) 0) := by
  unfold Shake.moved
  dsimp only
  rw [getD_ofFn _ _ _ (show X + 5 * Y < 25 by omega)]
  have h1 : (X + 5 * Y) % 5 = X := by omega
  have h2 : (X + 5 * Y) / 5 = Y := by omega
  simp only [h1, h2]

theorem round_getD (a : Array UInt64) (c : UInt64) (X Y : Nat) (hX : X < 5) (hY : Y < 5) :
    (Shake.round a c).getD (X + 5 * Y) 0 =
      if X + 5 * Y = 0 then
        ((Shake.moved a).getD (X + 5 * Y) 0 ^^^
          (~~~(Shake.moved a).getD ((X + 1) % 5 + 5 * Y) 0 &&&
            (Shake.moved a).getD ((X + 2) % 5 + 5 * Y) 0)) ^^^ c
      else
        (Shake.moved a).getD (X + 5 * Y) 0 ^^^
          (~~~(Shake.moved a).getD ((X + 1) % 5 + 5 * Y) 0 &&&
            (Shake.moved a).getD ((X + 2) % 5 + 5 * Y) 0) := by
  unfold Shake.round
  dsimp only
  rw [getD_ofFn _ _ _ (show X + 5 * Y < 25 by omega)]
  have h1 : (X + 5 * Y) % 5 = X := by omega
  have h2 : (X + 5 * Y) / 5 = Y := by omega
  simp only [h1, h2]

/-! ### The five step mappings -/

/-- θ: the lane with the effect of its column added. -/
theorem theta_bit (a : Array UInt64) (x y z : Nat) (hx : x < 5) (hy : y < 5) (hz : z < 64) :
    bit (theta (bitsOf a)) x y z =
      (a.getD (x + 5 * y) 0 ^^^ (Shake.effect a).getD x 0).toNat.testBit z := by
  have e1 : imod ((x : Int) - 1) 5 = (x + 4) % 5 := by unfold imod; omega
  have e2 : imod ((z : Int) - 1) w = (z + 64 - 1) % 64 := by unfold imod w; omega
  have h1 : (1 : UInt64).toNat = 1 := rfl
  unfold theta
  dsimp only
  rw [bit_state _ _ _ _ hx hy hz, e1, e2, tb_xor, effect_getD a x hx, tb_xor,
    tb_rol _ 1 z (by decide) hz, h1, columns_getD a _ (Nat.mod_lt _ (by decide)),
    columns_getD a _ (Nat.mod_lt _ (by decide))]
  simp (disch := omega) only [tb_xor, bit_bitsOf, Nat.mul_zero, Nat.add_zero, Nat.mul_one,
    Nat.reduceMul]

/-- π: lane (x, y) comes from lane ((x + 3y) mod 5, x). -/
theorem pi_bit (A : State) (x y z : Nat) (hx : x < 5) (hy : y < 5) (hz : z < 64) :
    bit (pi A) x y z = bit A ((x + 3 * y) % 5) x z := by
  unfold pi
  rw [bit_state _ _ _ _ hx hy hz]

/-- χ. -/
theorem chi_bit (A : State) (x y z : Nat) (hx : x < 5) (hy : y < 5) (hz : z < 64) :
    bit (chi A) x y z =
      xor (bit A x y z) (!bit A ((x + 1) % 5) y z && bit A ((x + 2) % 5) y z) := by
  unfold chi
  rw [bit_state _ _ _ _ hx hy hz, Bool.xor_true]

/-- ι. -/
theorem iota_bit (A : State) (ir x y z : Nat) (hx : x < 5) (hy : y < 5) (hz : z < 64) :
    bit (iota A ir) x y z =
      if x = 0 ∧ y = 0 then xor (bit A 0 0 z) (RC ir z) else bit A x y z := by
  unfold iota
  rw [bit_state _ _ _ _ hx hy hz]

/-! ### ρ: the walk of Algorithm 2, followed on the offsets alone -/

/-- One pass of step 3 of Algorithm 2, as in `rho`. -/
def rhoStep (A : State) (s : State × Nat × Nat) (t : Nat) : State × Nat × Nat :=
  (state fun i j z =>
      if i = s.2.1 ∧ j = s.2.2 then
        bit A s.2.1 s.2.2 (imod ((z : Int) - (((t + 1) * (t + 2) / 2 : Nat) : Int)) w)
      else bit s.1 i j z,
    s.2.2, (2 * s.2.1 + 3 * s.2.2) % 5)

/-- The same pass on the table of the offsets written so far. -/
def offStep (s : (Nat → Nat → Option Nat) × Nat × Nat) (t : Nat) :
    (Nat → Nat → Option Nat) × Nat × Nat :=
  (fun i j => if i = s.2.1 ∧ j = s.2.2 then some ((t + 1) * (t + 2) / 2) else s.1 i j,
    s.2.2, (2 * s.2.1 + 3 * s.2.2) % 5)

/-- The bit that an entry of the table of offsets gives to A′[i, j, z]. -/
def follow (A : State) (o : Option Nat) (i j z : Nat) : Bool :=
  match o with
  | some k => bit A i j (imod ((z : Int) - (k : Int)) w)
  | none => false

/-- What a table of offsets says of a state A′. -/
def Follows (A A' : State) (o : Nat → Nat → Option Nat) : Prop :=
  ∀ i j z, i < 5 → j < 5 → z < 64 → bit A' i j z = follow A (o i j) i j z

theorem rho_sim (A : State) : ∀ (ts : List Nat) (A' : State) (o : Nat → Nat → Option Nat)
    (x y : Nat), Follows A A' o →
    (ts.foldl (rhoStep A) (A', x, y)).2 = (ts.foldl offStep (o, x, y)).2 ∧
      Follows A (ts.foldl (rhoStep A) (A', x, y)).1 (ts.foldl offStep (o, x, y)).1
  | [], _, _, _, _, h => ⟨rfl, h⟩
  | t :: ts, A', o, x, y, h => by
    rw [List.foldl_cons, List.foldl_cons]
    refine rho_sim A ts _ _ _ _ ?_
    intro i j z hi hj hz
    show bit (state _) i j z = _
    rw [bit_state _ _ _ _ hi hj hz]
    show (if i = x ∧ j = y then
        bit A x y (imod ((z : Int) - (((t + 1) * (t + 2) / 2 : Nat) : Int)) w)
      else bit A' i j z) =
      follow A (if i = x ∧ j = y then some ((t + 1) * (t + 2) / 2) else o i j) i j z
    by_cases hc : i = x ∧ j = y
    · rw [if_pos hc, if_pos hc, hc.1, hc.2]
      rfl
    · rw [if_neg hc, if_neg hc]
      exact h i j z hi hj hz

/-- The offsets of Algorithm 2 after its 24 passes. -/
def offsets : Nat → Nat → Option Nat :=
  ((List.range 24).foldl offStep (fun i j => if i = 0 ∧ j = 0 then some 0 else none, 1, 0)).1

/-- Modulo 64 they are the rotation table of the model. -/
theorem offsets_table :
    ((List.range 5).all fun i => (List.range 5).all fun j =>
      (offsets i j).map (· % 64) == some (Shake.rho.getD (i + 5 * j) 0).toNat) = true := by
  decide

theorem rho_lt :
    ((List.range 25).all fun i => decide ((Shake.rho.getD i 0).toNat < 64)) = true := by
  decide

/-- ρ: every lane is rotated by its entry of the table. -/
theorem rho_bit (A : State) (x y z : Nat) (hx : x < 5) (hy : y < 5) (hz : z < 64) :
    bit (rho A) x y z =
      bit A x y ((z + 64 - (Shake.rho.getD (x + 5 * y) 0).toNat) % 64) := by
  have h0 : Follows A (state fun x y z => if x = 0 ∧ y = 0 then bit A 0 0 z else false)
      (fun i j => if i = 0 ∧ j = 0 then some 0 else none) := by
    intro i j z hi hj hz
    rw [bit_state _ _ _ _ hi hj hz]
    show (if i = 0 ∧ j = 0 then bit A 0 0 z else false) =
      follow A (if i = 0 ∧ j = 0 then some 0 else none) i j z
    by_cases hc : i = 0 ∧ j = 0
    · rw [if_pos hc, if_pos hc, hc.1, hc.2]
      show bit A 0 0 z = bit A 0 0 (imod ((z : Int) - ((0 : Nat) : Int)) w)
      congr 1
      unfold imod w
      omega
    · rw [if_neg hc, if_neg hc]
      rfl
  have hs := (rho_sim A (List.range 24) _ _ 1 0 h0).2 x y z hx hy hz
  have ht := offsets_table
  rw [List.all_eq_true] at ht
  have ht := ht x (List.mem_range.mpr hx)
  rw [List.all_eq_true] at ht
  have ht := ht y (List.mem_range.mpr hy)
  have hrho : rho A = ((List.range 24).foldl (rhoStep A)
      (state fun x y z => if x = 0 ∧ y = 0 then bit A 0 0 z else false, 1, 0)).1 := rfl
  rw [hrho, hs]
  change follow A (offsets x y) x y z = _
  cases ho : offsets x y with
  | none => rw [ho] at ht; simp at ht
  | some k =>
    rw [ho] at ht
    simp only [Option.map_some, beq_iff_eq, Option.some.injEq] at ht
    show bit A x y (imod ((z : Int) - (k : Int)) w) = _
    congr 1
    unfold imod w
    omega

/-! ### One round -/

/-- θ, ρ and π of the standard are the moved lanes of the model. -/
theorem moved_bit (a : Array UInt64) (X Y z : Nat) (hX : X < 5) (hY : Y < 5) (hz : z < 64) :
    bit (pi (rho (theta (bitsOf a)))) X Y z = ((Shake.moved a).getD (X + 5 * Y) 0).toNat.testBit z := by
  have hx : (X + 3 * Y) % 5 < 5 := Nat.mod_lt _ (by decide)
  have hr : (Shake.rho.getD ((X + 3 * Y) % 5 + 5 * X) 0).toNat < 64 := by
    have h := rho_lt
    rw [List.all_eq_true] at h
    exact of_decide_eq_true (h _ (List.mem_range.mpr (by omega)))
  rw [pi_bit _ _ _ _ hX hY hz, rho_bit _ _ _ _ hx hX hz,
    theta_bit a _ _ _ hx hX (Nat.mod_lt _ (by decide)), moved_getD a X Y hX hY,
    tb_rol _ _ z hr hz]

/-- The round constants of the model are the words RC of Algorithm 6. -/
theorem rc_bit :
    ((List.range 24).all fun ir => (List.range 64).all fun z =>
      (Shake.rc.getD ir 0).toNat.testBit z == RC ir z) = true := by
  decide +kernel

/-- **A round of the model is Rnd of FIPS 202.** -/
theorem round_eq (a : Array UInt64) (ir : Nat) (hir : ir < 24) :
    bitsOf (Shake.round a (Shake.rc.getD ir 0)) = Rnd (bitsOf a) ir := by
  unfold Rnd iota
  apply state_congr
  intro x y z hx hy hz
  have hx1 : (x + 1) % 5 < 5 := Nat.mod_lt _ (by decide)
  have hx2 : (x + 2) % 5 < 5 := Nat.mod_lt _ (by decide)
  have hc := rc_bit
  rw [List.all_eq_true] at hc
  have hc := hc ir (List.mem_range.mpr hir)
  rw [List.all_eq_true] at hc
  have hc := beq_iff_eq.mp (hc z (List.mem_range.mpr hz))
  have hv : (((Shake.moved a).getD (x + 5 * y) 0 ^^^
      (~~~(Shake.moved a).getD ((x + 1) % 5 + 5 * y) 0 &&&
        (Shake.moved a).getD ((x + 2) % 5 + 5 * y) 0)).toNat.testBit z) =
      bit (chi (pi (rho (theta (bitsOf a))))) x y z := by
    rw [chi_bit _ _ _ _ hx hy hz, moved_bit a x y z hx hy hz, moved_bit a _ y z hx1 hy hz,
      moved_bit a _ y z hx2 hy hz, tb_xor, tb_and, tb_not _ _ hz]
  unfold laneBit
  rw [round_getD a _ x y hx hy]
  by_cases h0 : x = 0 ∧ y = 0
  · have h0' : x + 5 * y = 0 := by omega
    rw [if_pos h0', if_pos h0, tb_xor, hv, hc, h0.1, h0.2]
  · have h0' : ¬x + 5 * y = 0 := by omega
    rw [if_neg h0', if_neg h0, hv]

/-! ### The permutation -/

theorem rc_list : Shake.rc.toList = (List.range 24).map fun i => Shake.rc.getD i 0 := by
  decide

theorem rounds_eq : ∀ (L : List Nat) (a : Array UInt64), (∀ i, i ∈ L → i < 24) →
    bitsOf (L.foldl (fun s i => Shake.round s (Shake.rc.getD i 0)) a) =
      L.foldl (fun A i => Rnd A i) (bitsOf a)
  | [], _, _ => rfl
  | i :: L, a, h => by
    rw [List.foldl_cons, List.foldl_cons,
      rounds_eq L _ (fun j hj => h j (List.mem_cons_of_mem _ hj)),
      round_eq a i (h i (List.mem_cons_self ..))]

/-- The string of 1600 bits of 25 lanes. -/
def str (a : Array UInt64) : List Bool := (bitsOf a).toList

theorem str_length (a : Array UInt64) : (str a).length = 1600 := by
  unfold str bitsOf
  rw [Array.length_toList, state_size]

/-- **The permutation of the model is KECCAK-p[1600, 24].** -/
theorem permute_eq (a : Array UInt64) : KeccakP 24 (str a) = str (Shake.permute a) := by
  have hst : (state fun x y z => (str a).getD (w * (5 * y + x) + z) false) = bitsOf a := by
    have : (fun x y z => (str a).getD (w * (5 * y + x) + z) false) = bit (bitsOf a) := by
      funext x y z
      unfold bit str
      rw [List.getD_eq_getElem?_getD, Array.getElem?_toList, Array.getD_eq_getD_getElem?]
    rw [this]
    exact state_bit _
  have hround : (fun (A : State) (i : Nat) => Rnd A (12 + 2 * l - 24 + i)) = fun A i => Rnd A i := by
    funext A i
    congr 1
    simp only [l]
    omega
  unfold KeccakP
  dsimp only
  rw [hst, hround]
  unfold str Shake.permute
  rw [← Array.foldl_toList, rc_list, List.foldl_map,
    rounds_eq _ a (fun i hi => List.mem_range.mp hi)]

end MLDSA.FIPS202
