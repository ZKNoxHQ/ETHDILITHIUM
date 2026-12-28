import Standards.Basic.Recompile
import Standards.Fips202.Lemmas

/-!
An efficient twin of FIPS 202. Each function at the end is proved equal to the definition of the same name,
and `csimp` makes compiled code in importing files call the twin. Nothing here needs to be read for trust.
-/
namespace Standards.Fips202.Fast

/-! ## KECCAK-p[1600, nr] on lanes -/

structure Lanes where
  (a00 a10 a20 a30 a40
   a01 a11 a21 a31 a41
   a02 a12 a22 a32 a42
   a03 a13 a23 a33 a43
   a04 a14 a24 a34 a44 : UInt64)

@[inline] def Lanes.of (f : Nat → Nat → UInt64) : Lanes :=
  ⟨f 0 0, f 1 0, f 2 0, f 3 0, f 4 0,
   f 0 1, f 1 1, f 2 1, f 3 1, f 4 1,
   f 0 2, f 1 2, f 2 2, f 3 2, f 4 2,
   f 0 3, f 1 3, f 2 3, f 3 3, f 4 3,
   f 0 4, f 1 4, f 2 4, f 3 4, f 4 4⟩

def Lanes.lane (s : Lanes) (x y : Nat) : UInt64 :=
  match x % 5 + 5 * (y % 5) with
  | 0 => s.a00 | 1 => s.a10 | 2 => s.a20 | 3 => s.a30 | 4 => s.a40
  | 5 => s.a01 | 6 => s.a11 | 7 => s.a21 | 8 => s.a31 | 9 => s.a41
  | 10 => s.a02 | 11 => s.a12 | 12 => s.a22 | 13 => s.a32 | 14 => s.a42
  | 15 => s.a03 | 16 => s.a13 | 17 => s.a23 | 18 => s.a33 | 19 => s.a43
  | 20 => s.a04 | 21 => s.a14 | 22 => s.a24 | 23 => s.a34 | _ => s.a44

@[inline] def rot (v n : UInt64) : UInt64 := v <<< n ||| v >>> (64 - n)

def offsets : Lanes :=
  ⟨0, 1, 62, 28, 27, 36, 44, 6, 55, 20, 3, 10, 43, 25, 39, 41, 45, 15, 21, 8, 18, 2, 61, 56, 14⟩

/-! Lane `(x, y)` after each step. -/

def parity (s : Lanes) (x _y : Nat) : UInt64 :=
  s.lane x 0 ^^^ s.lane x 1 ^^^ s.lane x 2 ^^^ s.lane x 3 ^^^ s.lane x 4
def θ (s C : Lanes) (x y : Nat) : UInt64 :=
  s.lane x y ^^^ (C.lane (x + 4) 0 ^^^ rot (C.lane (x + 1) 0) 1)
def ρ (s : Lanes) (x y : Nat) : UInt64 := rot (s.lane x y) (offsets.lane x y)
def π (s : Lanes) (x y : Nat) : UInt64 := s.lane (x + 3 * y) x
def χ (s : Lanes) (x y : Nat) : UInt64 := s.lane x y ^^^ (~~~s.lane (x + 1) y &&& s.lane (x + 2) y)
def ι (s : Lanes) (rc : UInt64) (x y : Nat) : UInt64 :=
  if x = 0 ∧ y = 0 then s.lane x y ^^^ rc else s.lane x y

/-- A round, unrolled. -/
def round (s : Lanes) (rc : UInt64) : Lanes :=
  let c0 := s.a00 ^^^ s.a01 ^^^ s.a02 ^^^ s.a03 ^^^ s.a04
  let c1 := s.a10 ^^^ s.a11 ^^^ s.a12 ^^^ s.a13 ^^^ s.a14
  let c2 := s.a20 ^^^ s.a21 ^^^ s.a22 ^^^ s.a23 ^^^ s.a24
  let c3 := s.a30 ^^^ s.a31 ^^^ s.a32 ^^^ s.a33 ^^^ s.a34
  let c4 := s.a40 ^^^ s.a41 ^^^ s.a42 ^^^ s.a43 ^^^ s.a44
  let d0 := c4 ^^^ rot c1 1
  let d1 := c0 ^^^ rot c2 1
  let d2 := c1 ^^^ rot c3 1
  let d3 := c2 ^^^ rot c4 1
  let d4 := c3 ^^^ rot c0 1
  let b00 := rot (s.a00 ^^^ d0) 0; let b10 := rot (s.a11 ^^^ d1) 44; let b20 := rot (s.a22 ^^^ d2) 43
  let b30 := rot (s.a33 ^^^ d3) 21; let b40 := rot (s.a44 ^^^ d4) 14
  let b01 := rot (s.a30 ^^^ d3) 28; let b11 := rot (s.a41 ^^^ d4) 20; let b21 := rot (s.a02 ^^^ d0) 3
  let b31 := rot (s.a13 ^^^ d1) 45; let b41 := rot (s.a24 ^^^ d2) 61
  let b02 := rot (s.a10 ^^^ d1) 1; let b12 := rot (s.a21 ^^^ d2) 6; let b22 := rot (s.a32 ^^^ d3) 25
  let b32 := rot (s.a43 ^^^ d4) 8; let b42 := rot (s.a04 ^^^ d0) 18
  let b03 := rot (s.a40 ^^^ d4) 27; let b13 := rot (s.a01 ^^^ d0) 36; let b23 := rot (s.a12 ^^^ d1) 10
  let b33 := rot (s.a23 ^^^ d2) 15; let b43 := rot (s.a34 ^^^ d3) 56
  let b04 := rot (s.a20 ^^^ d2) 62; let b14 := rot (s.a31 ^^^ d3) 55; let b24 := rot (s.a42 ^^^ d4) 39
  let b34 := rot (s.a03 ^^^ d0) 41; let b44 := rot (s.a14 ^^^ d1) 2
  ⟨b00 ^^^ ~~~b10 &&& b20 ^^^ rc, b10 ^^^ ~~~b20 &&& b30, b20 ^^^ ~~~b30 &&& b40,
   b30 ^^^ ~~~b40 &&& b00, b40 ^^^ ~~~b00 &&& b10,
   b01 ^^^ ~~~b11 &&& b21, b11 ^^^ ~~~b21 &&& b31, b21 ^^^ ~~~b31 &&& b41,
   b31 ^^^ ~~~b41 &&& b01, b41 ^^^ ~~~b01 &&& b11,
   b02 ^^^ ~~~b12 &&& b22, b12 ^^^ ~~~b22 &&& b32, b22 ^^^ ~~~b32 &&& b42,
   b32 ^^^ ~~~b42 &&& b02, b42 ^^^ ~~~b02 &&& b12,
   b03 ^^^ ~~~b13 &&& b23, b13 ^^^ ~~~b23 &&& b33, b23 ^^^ ~~~b33 &&& b43,
   b33 ^^^ ~~~b43 &&& b03, b43 ^^^ ~~~b03 &&& b13,
   b04 ^^^ ~~~b14 &&& b24, b14 ^^^ ~~~b24 &&& b34, b24 ^^^ ~~~b34 &&& b44,
   b34 ^^^ ~~~b44 &&& b04, b44 ^^^ ~~~b04 &&& b14⟩

theorem round_eq (s rc) :
    round s rc = .of (ι (.of (χ (.of (π (.of (ρ (.of (θ s (.of (parity s)))))))))) rc) := by rfl

/-- Up to `n` bits as a lane, the first least significant. -/
def pack : Nat → Bits → UInt64
  | n + 1, b :: X => pack n X <<< 1 ||| if b then 1 else 0
  | _, _ => 0

def packs : Nat → Bits → List UInt64
  | 0, _ => []
  | n + 1, X => pack 64 X :: packs n (X.drop 64)

def constants : Array UInt64 := #[
  0x0000000000000001, 0x0000000000008082, 0x800000000000808a, 0x8000000080008000, 0x000000000000808b,
  0x0000000080000001, 0x8000000080008081, 0x8000000000008009, 0x000000000000008a, 0x0000000000000088,
  0x0000000080008009, 0x000000008000000a, 0x000000008000808b, 0x800000000000008b, 0x8000000000008089,
  0x8000000000008003, 0x8000000000008002, 0x8000000000000080, 0x000000000000800a, 0x800000008000000a,
  0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]

def constant (ir : Int) : UInt64 :=
  if 0 ≤ ir ∧ ir < 24 then constants.getD ir.toNat 0 else pack 64 ((List.range 64).map (RC 1600 ir))

def Rnd (s : Lanes) (ir : Int) : Lanes := round s (constant ir)

def permute (nr : Nat) (s : Lanes) : Lanes := (fromTo (24 - nr) 23).foldl Rnd s

@[inline] def bit (v : UInt64) (z : Nat) : Bool := v >>> z.toUInt64 &&& 1 != 0

/-- The state after `X`, extended with zeros, is added to it. -/
def Lanes.add (s : Lanes) (X : Bits) : Lanes :=
  let a := (packs 25 X).toArray
  .of fun x y => s.lane x y ^^^ a.getD (5 * y + x) 0

/-- The first `k` bits of the state. -/
def Lanes.out (s : Lanes) (k : Nat) : Bits :=
  let a := ((List.range 25).map fun i => s.lane i (i / 5)).toArray
  List.ofFn fun i : Fin k => bit (a.getD (i / 64) 0) (i % 64)

def zero : Lanes := .of fun _ _ => 0

/-! ## A sponge on any representation `σ` of the state, linear in input and output -/

section
variable {σ : Type} (f : σ → σ) (add : σ → Bits → σ) (out : σ → Nat → Bits) (r : Nat)

@[specialize] def absorb : Nat → σ → Bits → σ
  | 0, s, _ => s
  | n + 1, s, P => absorb n (f (add s (P.take r))) (P.drop r)

@[specialize] def squeeze : Nat → σ → Nat → Bits
  | 0, s, d => out s d
  | n + 1, s, d => out s r ++ squeeze n (f s) (d - r)

@[inline] def sponge (zero : σ) (P : Bits) (d : Nat) : Bits :=
  squeeze f out r ((d - 1) / r) (absorb f add r (P.length / r) zero P) d
end

/-! ## The lanes compute the step mappings -/

theorem bit_eq (v : UInt64) {z : Nat} (h : z < 64) : bit v z = v.toBitVec.getLsbD z := by
  have : z % 18446744073709551616 % 64 = z := by omega
  rw [Bool.eq_iff_iff]
  simp [bit, ← UInt64.toBitVec_inj, BitVec.and_one_eq_setWidth_ofBool_getLsbD, this]
  cases v.toBitVec.getLsbD z <;> simp

theorem getLsbD_rot (v n : UInt64) (hn : n.toNat < 64) {z : Nat} (hz : z < 64) :
    (rot v n).toBitVec.getLsbD z = v.toBitVec.getLsbD ((z + 64 - n.toNat) % 64) := by
  have e : (18446744073709551616 - n.toNat + 64) % 64 = (64 - n.toNat) % 64 := by omega
  simp [rot, hz, Nat.mod_eq_of_lt hn, e]
  by_cases h0 : n.toNat = 0
  · simp [h0, Nat.mod_eq_of_lt hz, hz]
  by_cases h : z < n.toNat
  · simp [h]; congr 1; omega
  · rw [BitVec.getLsbD_of_ge _ ((64 - n.toNat) % 64 + z) (by omega)]; simp [h]; congr 1; omega

theorem getLsbD_pack (n : Nat) (X : Bits) {z : Nat} (hz : z < 64) :
    (pack n X).toBitVec.getLsbD z = (decide (z < n) && X.getD z false) := by
  fun_induction pack n X generalizing z with
  | case1 n b X ih =>
    cases z with
    | zero => cases b <;> simp
    | succ z => cases b <;> simpa [hz, show z < 64 by omega] using ih (show z < 64 by omega)
  | case2 n X h => cases n <;> cases X <;> simp_all

theorem getD_packs (n : Nat) (X : Bits) {k : Nat} (h : k < n) :
    (packs n X).toArray.getD k 0 = pack 64 (X.drop (64 * k)) := by
  induction n generalizing X k with
  | zero => omega
  | succ n ih =>
    cases k with
    | zero => simp [packs]
    | succ k => simpa [packs, Nat.mul_succ, Nat.add_comm] using ih (X.drop 64) (show k < n by omega)

theorem lane_of (f : Nat → Nat → UInt64) (x y : Nat) : (Lanes.of f).lane x y = f (x % 5) (y % 5) := by
  have hx := Nat.mod_lt x (show 0 < 5 by omega); have hy := Nat.mod_lt y (show 0 < 5 by omega)
  unfold Lanes.lane
  generalize x % 5 = x at *; generalize y % 5 = y at *
  match x, y with
  | 0, 0 | 1, 0 | 2, 0 | 3, 0 | 4, 0 | 0, 1 | 1, 1 | 2, 1 | 3, 1 | 4, 1 | 0, 2 | 1, 2 | 2, 2 | 3, 2 | 4, 2
  | 0, 3 | 1, 3 | 2, 3 | 3, 3 | 4, 3 | 0, 4 | 1, 4 | 2, 4 | 3, 4 | 4, 4 => rfl
  | _ + 5, _ | _, _ + 5 => omega

theorem lane_congr (s : Lanes) {x y x' y' : Nat} (hx : x % 5 = x' % 5) (hy : y % 5 = y' % 5) :
    s.lane x y = s.lane x' y' := by simp only [Lanes.lane, hx, hy]

/-- The state array that lanes stand for. -/
def Lanes.array (s : Lanes) : StateArray 1600 :=
  Fips202.array fun x y z => (s.lane x y).toBitVec.getLsbD z

theorem get_array (s : Lanes) (x y z) : s.array[x, y, z] = (s.lane x y).toBitVec.getLsbD z :=
  Fips202.get_array ..

theorem array_of (f : Nat → Nat → UInt64) {A : StateArray 1600}
    (h : ∀ (x y : Fin 5) (z : Fin (w 1600)), z.val < 64 → (f x y).toBitVec.getLsbD z = A[x, y, z]) :
    (Lanes.of f).array = A :=
  StateArray.ext fun x y z => by
    rw [get_array, lane_of, Nat.mod_eq_of_lt x.isLt, Nat.mod_eq_of_lt y.isLt, h x y z z.isLt]

theorem array_θ (s : Lanes) : (Lanes.of (θ s (.of (parity s)))).array = Fips202.θ s.array :=
  array_of _ fun x y z hz => by
    have e1 : (((x : Int) - 1) mod 5).val = (x + 4) % 5 := by rw [val_mod]; omega
    have e2 : (((x : Int) + 1) mod 5).val = (x + 1) % 5 := by rw [val_mod]; omega
    have e3 : (((z : Int) - 1) mod w 1600).val = (z + 64 - 1) % 64 := by rw [val_mod]; simp [w]; omega
    rw [Fips202.θ, Fips202.get_array]
    simp only [get_array, θ, UInt64.toBitVec_xor, BitVec.getLsbD_xor,
      getLsbD_rot _ 1 (by decide) hz, lane_of, parity, e1, e2, e3]
    rfl

theorem array_ρ (s : Lanes) : (Lanes.of (ρ s)).array = Fips202.ρ s.array :=
  array_of _ fun x y z hz => by
    have : (offsets.lane x y).toNat = offset x y % 64 := by revert x y; decide +kernel
    rw [get_ρ, get_array, ρ, getLsbD_rot _ _ (by omega) hz, val_mod]
    congr 1; simp [w]; omega

theorem array_π (s : Lanes) : (Lanes.of (π s)).array = Fips202.π s.array :=
  array_of _ fun x y z _ => by
    rw [Fips202.π, Fips202.get_array, get_array, π, lane_congr s (y := x) _ rfl]
    rw [val_mod]; omega

theorem array_χ (s : Lanes) : (Lanes.of (χ s)).array = Fips202.χ s.array :=
  array_of _ fun x y z hz => by
    have e (k : Nat) : s.lane (((x : Int) + k) mod 5).val y = s.lane (x + k) y :=
      lane_congr s (by rw [val_mod]; omega) rfl
    rw [Fips202.χ, Fips202.get_array, get_array, get_array, get_array, χ, ← e 1, ← e 2]
    simp [hz]

theorem getLsbD_constant (ir : Int) {z : Nat} (hz : z < 64) :
    (constant ir).toBitVec.getLsbD z = RC 1600 ir z := by
  have table : ∀ i < 24, ∀ z < 64, (constants.getD i 0).toBitVec.getLsbD z = RC 1600 (i : Nat) z := by
    decide +kernel
  unfold constant
  split
  · rw [table _ (by omega) _ hz]; congr 1; omega
  · rw [getLsbD_pack _ _ hz]; simp [hz]

theorem array_Rnd (s : Lanes) (ir : Int) : (Rnd s ir).array = Fips202.Rnd s.array ir := by
  rw [Rnd, round_eq, Fips202.Rnd, ← array_θ, ← array_ρ, ← array_π, ← array_χ]
  refine array_of _ fun x y z hz => ?_
  simp only [get_ι, get_array, ι, Fin.ext_iff, Fin.val_zero]
  split <;> simp [← getLsbD_constant _ hz]

/-- The string that lanes stand for. -/
def Lanes.string (s : Lanes) : Vector Bool 1600 := toBitString s.array

theorem getElem_string (s : Lanes) (i : Nat) (h : i < 1600) :
    s.string[i] = (s.lane (i / 64) (i / 64 / 5)).toBitVec.getLsbD (i % 64) := by
  rw [Lanes.string, getElem_toBitString _ ⟨i / 64 % 5, by omega⟩ ⟨i / 64 / 5, by omega⟩ ⟨i % 64, by simp [w]; omega⟩
    i (by simp [w]; omega), get_array, lane_congr s (x' := i / 64) (by simp) rfl]

theorem string_permute (nr : Nat) (s : Lanes) : (permute nr s).string = KECCAK_p 1600 nr s.string := by
  rw [KECCAK_p_eq, Lanes.string, Lanes.string, toStateArray_toBitString, permute]
  exact congrArg _ (List.foldl_hom Lanes.array fun s ir => (array_Rnd s ir).symm).symm

theorem getElem_add (s : Lanes) (X : Bits) (i : Nat) (h : i < 1600) :
    (s.add X).string[i] = (s.string[i] ^^ X.getD i false) := by
  have : 5 * (i / 64 / 5 % 5) + i / 64 % 5 = i / 64 := by omega
  rw [getElem_string, getElem_string, Lanes.add, lane_of, this, getD_packs _ _ (by omega),
    UInt64.toBitVec_xor, BitVec.getLsbD_xor, getLsbD_pack _ _ (by omega),
    lane_congr s (x' := i / 64) (y' := i / 64 / 5) (by simp) (by simp)]
  simp [Nat.mod_lt, Nat.div_add_mod]

theorem out_eq (s : Lanes) (k : Nat) (h : k ≤ 1600) : s.out k = s.string.toList.take k := by
  refine List.ext_getElem (by simp [Lanes.out, h]) fun i hi _ => ?_
  have : i < k := by simpa [Lanes.out] using hi
  simp [Lanes.out, getElem_string, bit_eq, Nat.mod_lt, show i / 64 < 25 by omega]

theorem string_zero : zero.string = zeros 1600 := by
  ext i h; simp [getElem_string, zero, lane_of]

/-! ## The sponge computes Algorithm 8 -/

theorem sponge_eq {σ : Type} {b : Nat} {f' : σ → σ} {add : σ → Bits → σ} {out : σ → Nat → Bits} {zero : σ}
    {f : Vector Bool b → Vector Bool b} {r : Nat} (hr : 0 < r ∧ r < b) (string : σ → Vector Bool b)
    (hf : ∀ s, string (f' s) = f (string s))
    (hadd : ∀ s (X : Vector Bool r), string (add s X) = string s ^^^ (X ++ zeros (b - r)).cast (by omega))
    (hout : ∀ s, ∀ k ≤ r, out s k = (string s).toList.take k) (hzero : string zero = zeros b)
    (pad : Pad) [pad.IsRule] (N : Bits) (d : Nat) :
    have : NeZero r := ⟨by omega⟩
    sponge f' add out r zero (N ++ pad r N.length) d = SPONGE f pad r N d hr := by
  have hab (n s P) (h : n ≤ P.length / r) : string (absorb f' add r n s P) = (List.finRange n).foldl
      (fun S i => f (S ^^^ (block r P (i.castLE h) ++ zeros (b - r)).cast (by omega))) (string s) := by
    induction n generalizing s P with
    | zero => rfl
    | succ n ih =>
      have hP : r ≤ P.length := (Nat.div_pos_iff.1 (show 0 < P.length / r by omega)).2
      have : n ≤ (P.drop r).length / r := by rw [Nat.div_eq_sub_div hr.1 hP] at h; simpa using h
      rw [absorb, ih _ _ this, List.finRange_succ, List.foldl_cons, List.foldl_map, hf,
        ← hadd s (block r P _)]
      simp [block, Nat.mul_succ, Nat.add_comm]
  have hsq (n s d Z) (e : d = Z.length + (d - Z.length)) (h : n = (d - Z.length - 1) / r) :
      Z ++ squeeze f' out r n s (d - Z.length) = Fips202.squeeze f r d hr (string s) Z := by
    induction n generalizing s Z with
    | zero =>
      have := (Nat.div_eq_zero_iff_lt hr.1).1 h.symm
      rw [Fips202.squeeze, squeeze, hout _ _ (by omega)]
      simp [show d ≤ Z.length + min r b by omega, List.take_append, List.take_take, List.take_of_length_le (show Z.length ≤ d by omega),
        show d - Z.length ≤ r by omega]
    | succ n ih =>
      have : r ≤ d - Z.length - 1 := (Nat.div_pos_iff.1 (show 0 < (d - Z.length - 1) / r by omega)).2
      have len : (Z ++ (Trunc r (string s)).toList).length = Z.length + r := by bound
      rw [Nat.div_eq_sub_div hr.1 this] at h
      have e' : d - (Z.length + r) - 1 = d - Z.length - 1 - r := by omega
      rw [Fips202.squeeze]
      simp only [show ¬ d ≤ (Z ++ (Trunc r (string s)).toList).length by omega, ↓reduceDIte]
      rw [← hf, ← ih _ _ (by omega) (by rw [len, e']; omega), len, squeeze, hout _ _ (Nat.le_refl r)]
      simp [Nat.sub_sub]
  refine (hsq _ _ d [] (by simp) rfl).trans ?_
  rw [hab _ _ _ (Nat.le_refl _), hzero]
  simp [SPONGE]

/-! ## The twins -/

theorem eq_mk {n : Nat} {v : Vector Bool n} {X : Bits} {h} (e : X = v.toList) : v = ⟨X.toArray, h⟩ := by
  subst e; rfl

def KECCAK_p (b : Nat) [Width b] (nr : Nat) (S : Vector Bool b) : Vector Bool b :=
  if h : b = 1600 then ⟨((permute nr (zero.add S)).out 1600).toArray, by
    rw [Lanes.out, List.size_toArray, List.length_ofFn, h]⟩
  else Fips202.KECCAK_p b nr S

@[csimp] theorem KECCAK_p_eq : @Fips202.KECCAK_p = @KECCAK_p := by
  funext b _ nr S
  unfold KECCAK_p
  split
  · subst b
    have : (zero.add S).string = S := by ext i h; simp [getElem_add, string_zero, h]
    refine eq_mk ?_
    rw [out_eq _ _ (Nat.le_refl _), string_permute, this, List.take_of_length_le (by simp)]
  · rfl

def addBlock {b : Nat} (r : Nat) (hr : r < b) (S : Vector Bool b) (X : Bits) : Vector Bool b :=
  if h : r ≤ X.length then S ^^^ (first r X ++ zeros (b - r)).cast (by omega) else S

theorem sponge_vector {b : Nat} (f : Vector Bool b → Vector Bool b) (pad : Pad) [pad.IsRule] (r N d)
    (hr : 0 < r ∧ r < b) :
    have : NeZero r := ⟨by omega⟩
    sponge f (addBlock r hr.2) (fun S k => S.toList.take k) r (zeros b) (N ++ pad r N.length) d =
      SPONGE f pad r N d hr :=
  sponge_eq (f := f) (add := addBlock r hr.2) hr id (fun _ => rfl) (fun S X => by simp [addBlock, first, List.take_of_length_le]; rfl)
    (fun _ _ _ => rfl) rfl pad N d

def SPONGE {b : Nat} (f : Vector Bool b → Vector Bool b) (pad : Pad) [pad.IsRule] (r : Nat) (N : Bits)
    (d : Nat) (hr : 0 < r ∧ r < b) : Vector Bool d :=
  have : NeZero r := ⟨by omega⟩
  ⟨(sponge f (addBlock r hr.2) (fun S k => S.toList.take k) r (zeros b) (N ++ pad r N.length) d).toArray,
    by simp [sponge_vector f pad r N d hr]⟩

@[csimp] theorem SPONGE_eq : @Fips202.SPONGE = @SPONGE := by
  funext b f pad _ r N d hr; exact eq_mk (sponge_vector f pad r N d hr)

theorem sponge_lanes (c : Nat) (N : Bits) (d : Nat) (h : 0 < c ∧ c < 1600) :
    have : NeZero (1600 - c) := ⟨by omega⟩
    sponge (permute 24) Lanes.add Lanes.out (1600 - c) zero (N ++ pad10s1 (1600 - c) N.length) d =
      Fips202.KECCAK c N d h :=
  sponge_eq _ Lanes.string (string_permute 24)
    (fun s X => by ext i hi; simp [getElem_add, Vector.getElem_append]; split <;> simp_all)
    (fun s k hk => out_eq s k (by omega)) string_zero pad10s1 N d

def KECCAK (c : Nat) (N : Bits) (d : Nat) (h : 0 < c ∧ c < 1600) : Vector Bool d :=
  have : NeZero (1600 - c) := ⟨by omega⟩
  ⟨(sponge (permute 24) Lanes.add Lanes.out (1600 - c) zero (N ++ pad10s1 (1600 - c) N.length) d).toArray,
    by simp [sponge_lanes c N d h]⟩

@[csimp] theorem KECCAK_eq : @Fips202.KECCAK = @KECCAK := by
  funext c N d h; exact eq_mk (sponge_lanes c N d h)

end Fast

recompile KECCAK_f KECCAK_family SHA3_224 SHA3_256 SHA3_384 SHA3_512 SHAKE128 SHAKE256 RawSHAKE128 RawSHAKE256
  Alternate.SHAKE128 Alternate.SHAKE256 SHA3_224.bytes SHA3_256.bytes SHA3_384.bytes SHA3_512.bytes

end Standards.Fips202
