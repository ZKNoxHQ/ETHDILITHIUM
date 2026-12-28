/- SPDX-License-Identifier: MIT
   L12b: the lanes of the dot-product accumulators of the generic ML-DSA-65 matrix kernel.

   `MatrixIn65 cd K Z`: the calldata of the matrix kernel holds, for every quartet n < 64, column j < 6 (j = 5:
   the challenge, resp. t1) and parity o, the key fields K j (4n+o), K j (4n+2+o) (below 2^23) in the two
   32-bit fields kept by DME of the key load, and the NTT values Z j (4n+o), Z j (4n+2+o) (below q) as the two
   low 64-bit lanes of the response record (third lane zero). A pyrevm trace of the deployed verifier
   (tools/l12b_trace.py) shows that its six calls of the kernel pass exactly K = the blob coefficients of the
   row and Z = NTT(z_j), NTT(c), canonical.

   `acc_lanes`: the even (o = 0) and odd (o = 1) accumulators are `rawX (4n+o) + rawX (4n+2+o)·2^128`, where
   `rawX m = Σ_{j<5} Z j m · K j m + q·2^23 − Z 5 m · K 5 m` (no lane borrows or carries). -/
import L12.Matrix65
set_option autoImplicit false

namespace L12b
open MLDSA MLDSA.KS MLDSA.KS.Evm L12

def qq : Nat := 8380417
def DME : Nat := 0xffffffff00000000ffffffff
def DOFFE : Nat := 0x3ff000800000000100000000000000003ff000800000
def OFFW : Nat := 8380417 * 2^23

theorem doffe_eq : DOFFE = OFFW + 2^48 * 2^64 + OFFW * 2^128 := by decide

/-- The raw lane of coefficient m: Σ_{j<5} Z j m · K j m + q·2^23 − Z 5 m · K 5 m. -/
def rawX (K Z : Nat → Nat → Nat) (m : Nat) : Nat :=
  Z 0 m * K 0 m + Z 1 m * K 1 m + Z 2 m * K 2 m + Z 3 m * K 3 m + Z 4 m * K 4 m + (OFFW - Z 5 m * K 5 m)

/-- **The input of the matrix kernel** (row of key fields K, NTT values Z, see the module comment). -/
structure MatrixIn65 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) : Prop where
  kw : ∀ n j o, n < 64 → j < 6 → o < 2 →
    wand DME (cdword cd (kaddr n j o)) = K j (4*n+o) + K j (4*n+2+o) * 2^64
  zw : ∀ n j o, n < 64 → j < 6 → o < 2 →
    cdword cd (zaddr n j o) % 2^192 = Z j (4*n+o) + Z j (4*n+2+o) * 2^64
  kb : ∀ j m, j < 6 → m < 256 → K j m < 2^23
  zb : ∀ j m, j < 6 → m < 256 → Z j m < 8380417

/-- **`MatrixIn65` is satisfiable** (zero calldata, zero key and values). -/
theorem matrixIn65_nonvacuous : MatrixIn65 (fun _ => 0) (fun _ _ => 0) (fun _ _ => 0) := by
  have h0 : ∀ a, cdword (fun _ => (0 : UInt8)) a = 0 := by
    intro a; unfold cdword wordAt
    generalize List.range 32 = L
    suffices ∀ acc, List.foldl (fun acc i => acc * 256 + ((fun (_ : Nat) => (0 : UInt8)) (a + i)).toNat) acc L = acc * 256 ^ L.length by
      rw [this]; simp
    intro acc; induction L generalizing acc with
    | nil => simp
    | cons x L ih => simp only [List.foldl_cons, ih, List.length_cons, Nat.pow_succ]; simp; rw [Nat.mul_assoc, Nat.mul_comm 256]
  refine ⟨fun n j o _ _ _ => ?_, fun n j o _ _ _ => ?_, fun _ _ _ _ => by decide, fun _ _ _ _ => by decide⟩
  · rw [h0]; rfl
  · rw [h0]

/-! ### Int congruences modulo 2^192 -/

theorem int_wadd (a b : Nat) : ((wadd a b : Nat) : Int) % 2^192 = ((a : Int) + b) % 2^192 := by
  unfold wadd W
  rw [Int.natCast_emod, Int.emod_emod_of_dvd _ (by decide)]; push_cast; rfl

theorem int_wmul (a b : Nat) : ((wmul a b : Nat) : Int) % 2^192 = ((a : Int) * b) % 2^192 := by
  unfold wmul W
  rw [Int.natCast_emod, Int.emod_emod_of_dvd _ (by decide)]; push_cast; rfl

theorem int_sub_gen (a b N c P : Nat) (hN : N = P * c) (hpos : 0 < N) :
    ((((a + (N - b % N)) % N : Nat)) : Int) % P = ((a : Int) - b) % P := by
  have hdvd : (P : Int) ∣ (N : Int) := ⟨c, by rw [hN, Int.natCast_mul]⟩
  rw [Int.natCast_emod, Int.emod_emod_of_dvd _ hdvd]
  have hb := Nat.mod_lt b hpos
  have hd := Nat.mod_add_div b N
  have e : (((a + (N - b % N)) : Nat) : Int) = ((a : Int) - b) + (((b / N + 1) * c : Nat) : Int) * P := by
    have h2 : ((b / N + 1) * c : Nat) * P = N * (b / N) + N := by
      rw [Nat.mul_assoc, Nat.mul_comm c P, ← hN, Nat.add_mul, Nat.one_mul, Nat.mul_comm]
    have h3 : (((b / N + 1) * c : Nat) : Int) * P = ((N * (b / N) + N : Nat) : Int) := by
      rw [← Int.natCast_mul, h2]
    rw [h3]
    generalize N * (b / N) = e at hd ⊢
    omega
  rw [e, Int.add_mul_emod_self_right]

theorem int_wsub (a b : Nat) : ((wsub a b : Nat) : Int) % 2^192 = ((a : Int) - b) % 2^192 := by
  unfold wsub W
  exact int_sub_gen a b (2^256) (2^64) (2^192) (by decide) (by decide)

theorem cg_add {x x' y y' : Int} (hx : x % 2^192 = x' % 2^192) (hy : y % 2^192 = y' % 2^192) :
    (x + y) % 2^192 = (x' + y') % 2^192 := by
  rw [Int.add_emod, hx, hy, ← Int.add_emod]

theorem cg_sub {x x' y y' : Int} (hx : x % 2^192 = x' % 2^192) (hy : y % 2^192 = y' % 2^192) :
    (x - y) % 2^192 = (x' - y') % 2^192 := by
  rw [Int.sub_emod, hx, hy, ← Int.sub_emod]

theorem cg_mul {x x' y y' : Int} (hx : x % 2^192 = x' % 2^192) (hy : y % 2^192 = y' % 2^192) :
    (x * y) % 2^192 = (x' * y') % 2^192 := by
  rw [Int.mul_emod, hx, hy, ← Int.mul_emod]

theorem prod_lanes (a b f g : Int) :
    (a + b * 2^64) * (f + g * 2^64) = a * f + (a * g + b * f) * 2^64 + b * g * 2^128 := by
  have e : (2^128 : Int) = 2^64 * 2^64 := by decide
  rw [e]
  simp only [Int.add_mul, Int.mul_add, Int.mul_assoc]
  ac_rfl

/-- The lane polynomial of one product. -/
def pl (af ag bf bg : Nat) : Int := (af : Int) + ((ag : Int) + (bf : Int)) * 2^64 + (bg : Int) * 2^128

/-- The lane polynomial of column j. -/
def plj (a b f g : Nat → Nat) (j : Nat) : Int := pl (a j * f j) (a j * g j) (b j * f j) (b j * g j)

/-- One product of a response word with a masked key word, modulo 2^192. -/
theorem prod_cg (z k a b f g : Nat) (hz : z % 2^192 = a + b * 2^64) (hk : k = f + g * 2^64) :
    ((wmul z k : Nat) : Int) % 2^192 = pl (a * f) (a * g) (b * f) (b * g) % 2^192 := by
  rw [int_wmul]
  have h1 : (z : Int) % 2^192 = ((a + b * 2^64 : Nat) : Int) % 2^192 := by
    rw [← hz, Int.natCast_emod, Int.natCast_pow]; exact (Int.emod_emod_of_dvd _ (Int.dvd_refl _)).symm
  rw [cg_mul h1 (rfl : (k : Int) % 2^192 = (k : Int) % 2^192), hk]
  congr 1
  unfold pl
  simp only [Int.natCast_add, Int.natCast_mul]
  exact prod_lanes _ _ _ _

/-- The accumulator chain of a group (products by column, the challenge product subtracted from DOFFE). -/
def chainV (z k : Nat → Nat) : Nat :=
  wadd (wmul (z 4) (k 4)) (wadd (wmul (z 3) (k 3)) (wadd (wmul (z 2) (k 2)) (wadd (wmul (z 1) (k 1))
    (wadd (wmul (z 0) (k 0)) (wsub DOFFE (wmul (z 5) (k 5)))))))

/-- The accumulator chain of a group, modulo 2^192, as the lane polynomial. -/
theorem chain_cg (z k a b f g : Nat → Nat) (hz : ∀ j, j < 6 → z j % 2^192 = a j + b j * 2^64)
    (hk : ∀ j, j < 6 → k j = f j + g j * 2^64) :
    ((chainV z k : Nat) : Int) % 2^192 =
    (plj a b f g 4 + (plj a b f g 3 + (plj a b f g 2 + (plj a b f g 1 + (plj a b f g 0 +
      ((DOFFE : Int) - plj a b f g 5)))))) % 2^192 := by
  have p := fun j (hj : j < 6) => prod_cg (z j) (k j) (a j) (b j) (f j) (g j) (hz j hj) (hk j hj)
  unfold chainV
  rw [int_wadd]
  refine cg_add (p 4 (by decide)) ?_
  rw [int_wadd]
  refine cg_add (p 3 (by decide)) ?_
  rw [int_wadd]
  refine cg_add (p 2 (by decide)) ?_
  rw [int_wadd]
  refine cg_add (p 1 (by decide)) ?_
  rw [int_wadd]
  refine cg_add (p 0 (by decide)) ?_
  rw [int_wsub]
  exact cg_sub rfl (p 5 (by decide))

theorem mask_dln02 (x : Nat) : x &&& dln02 = x % 2^64 + (x / 2^128 % 2^64) * 2^128 := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and]
  have hd : dln02 = (2^64 - 1) + (2^64 - 1) * 2^128 := by decide
  have hlo : ∀ y, y < 2^128 → ∀ c, (y + c * 2^128).testBit i = if i < 128 then y.testBit i else c.testBit (i - 128) := by
    intro y hy c
    rw [Nat.mul_comm, Nat.add_comm, Nat.testBit_two_pow_mul_add c hy]
  rw [hd, hlo _ (by decide), hlo _ (Nat.lt_of_lt_of_le (Nat.mod_lt _ (by decide)) (by decide))]
  simp only [Nat.testBit_two_pow_sub_one, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  by_cases h : i < 128
  · simp only [h, ite_true]
    by_cases h2 : i < 64 <;> simp [h2]
  · simp only [h, ite_false]
    by_cases h2 : i - 128 < 64 <;> simp [h2]
    congr 1; omega

/-- The middle lane (masked out): the cross products, offset by 2^48. -/
def midX (a b f g : Nat → Nat) : Nat :=
  2^48 + (a 0 * g 0 + b 0 * f 0) + (a 1 * g 1 + b 1 * f 1) + (a 2 * g 2 + b 2 * f 2) + (a 3 * g 3 + b 3 * f 3) +
    (a 4 * g 4 + b 4 * f 4) - (a 5 * g 5 + b 5 * f 5)

theorem poly_eq (AF AG BF BG : Nat → Nat) (h5 : AF 5 ≤ OFFW) (h5' : BG 5 ≤ OFFW) (hm : AG 5 + BF 5 ≤ 2^48) :
    pl (AF 4) (AG 4) (BF 4) (BG 4) + (pl (AF 3) (AG 3) (BF 3) (BG 3) + (pl (AF 2) (AG 2) (BF 2) (BG 2) +
      (pl (AF 1) (AG 1) (BF 1) (BG 1) + (pl (AF 0) (AG 0) (BF 0) (BG 0) +
      ((DOFFE : Int) - pl (AF 5) (AG 5) (BF 5) (BG 5)))))) =
    (((AF 0 + AF 1 + AF 2 + AF 3 + AF 4 + (OFFW - AF 5)) +
      (2^48 + (AG 0 + BF 0) + (AG 1 + BF 1) + (AG 2 + BF 2) + (AG 3 + BF 3) + (AG 4 + BF 4) - (AG 5 + BF 5)) * 2^64 +
      (BG 0 + BG 1 + BG 2 + BG 3 + BG 4 + (OFFW - BG 5)) * 2^128 : Nat) : Int) := by
  unfold pl
  rw [doffe_eq]
  unfold OFFW at *
  omega

theorem prod_le (x y : Nat) (hx : x < 8380417) (hy : y < 2^23) : x * y ≤ OFFW := by
  unfold OFFW
  exact Nat.mul_le_mul (Nat.le_of_lt hx) (Nat.le_of_lt hy)

theorem prod_lt (x y : Nat) (hx : x < 8380417) (hy : y < 2^23) : x * y < 2^47 :=
  Nat.lt_of_le_of_lt (Nat.mul_le_mul (Nat.le_of_lt hx) (Nat.le_of_lt hy)) (by decide)

/-- **The accumulator lanes.** The even (o = 0) and odd (o = 1) accumulators of group n are
    `rawX (4n+o) + rawX (4n+2+o) · 2^128`. -/
theorem acc_lanes (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn65 cd K Z) (n o : Nat) (hn : n < 64)
    (ho : o < 2) :
    acc cd DME DOFFE dln02 n o = rawX K Z (4*n+o) + rawX K Z (4*n+2+o) * 2^128 := by
  have hm0 : 4*n+o < 256 := by omega
  have hm2 : 4*n+2+o < 256 := by omega
  let a := fun j => Z j (4*n+o)
  let b := fun j => Z j (4*n+2+o)
  let f := fun j => K j (4*n+o)
  let g := fun j => K j (4*n+2+o)
  have e : acc cd DME DOFFE dln02 n o =
      wand dln02 (chainV (fun j => cdword cd (zaddr n j o)) (fun j => wand DME (cdword cd (kaddr n j o)))) := rfl
  have hc := chain_cg (fun j => cdword cd (zaddr n j o)) (fun j => wand DME (cdword cd (kaddr n j o))) a b f g
    (fun j hj => h.zw n j o hn hj ho) (fun j hj => h.kw n j o hn hj ho)
  have ha : ∀ j, j < 6 → a j < 8380417 := fun j hj => h.zb j _ hj hm0
  have hb : ∀ j, j < 6 → b j < 8380417 := fun j hj => h.zb j _ hj hm2
  have hf : ∀ j, j < 6 → f j < 2^23 := fun j hj => h.kb j _ hj hm0
  have hg : ∀ j, j < 6 → g j < 2^23 := fun j hj => h.kb j _ hj hm2
  unfold plj at hc
  rw [poly_eq (fun j => a j * f j) (fun j => a j * g j) (fun j => b j * f j) (fun j => b j * g j)
    (prod_le _ _ (ha 5 (by decide)) (hf 5 (by decide))) (prod_le _ _ (hb 5 (by decide)) (hg 5 (by decide)))
    (by have := prod_lt _ _ (ha 5 (by decide)) (hg 5 (by decide))
        have := prod_lt _ _ (hb 5 (by decide)) (hf 5 (by decide)); omega)] at hc
  generalize hT : chainV (fun j => cdword cd (zaddr n j o)) (fun j => wand DME (cdword cd (kaddr n j o))) = T at hc e
  rw [e]
  unfold wand
  rw [Nat.and_comm, mask_dln02]
  have p := fun j (hj : j < 6) => prod_lt _ _ (ha j hj) (hf j hj)
  have p' := fun j (hj : j < 6) => prod_lt _ _ (ha j hj) (hg j hj)
  have q' := fun j (hj : j < 6) => prod_lt _ _ (hb j hj) (hf j hj)
  have q'' := fun j (hj : j < 6) => prod_lt _ _ (hb j hj) (hg j hj)
  have r0 : rawX K Z (4*n+o) = a 0 * f 0 + a 1 * f 1 + a 2 * f 2 + a 3 * f 3 + a 4 * f 4 + (OFFW - a 5 * f 5) := rfl
  have r2 : rawX K Z (4*n+2+o) = b 0 * g 0 + b 1 * g 1 + b 2 * g 2 + b 3 * g 3 + b 4 * g 4 + (OFFW - b 5 * g 5) := rfl
  rw [r0, r2]
  have l0 : a 0 * f 0 + a 1 * f 1 + a 2 * f 2 + a 3 * f 3 + a 4 * f 4 + (OFFW - a 5 * f 5) < 2^64 := by
    have := p 0 (by decide); have := p 1 (by decide); have := p 2 (by decide); have := p 3 (by decide)
    have := p 4 (by decide); unfold OFFW; omega
  have l2 : b 0 * g 0 + b 1 * g 1 + b 2 * g 2 + b 3 * g 3 + b 4 * g 4 + (OFFW - b 5 * g 5) < 2^64 := by
    have := q'' 0 (by decide); have := q'' 1 (by decide); have := q'' 2 (by decide); have := q'' 3 (by decide)
    have := q'' 4 (by decide); unfold OFFW; omega
  have l1 : 2 ^ 48 + (a 0 * g 0 + b 0 * f 0) + (a 1 * g 1 + b 1 * f 1) + (a 2 * g 2 + b 2 * f 2) +
      (a 3 * g 3 + b 3 * f 3) + (a 4 * g 4 + b 4 * f 4) - (a 5 * g 5 + b 5 * f 5) < 2^64 := by
    have := p' 0 (by decide); have := p' 1 (by decide); have := p' 2 (by decide); have := p' 3 (by decide)
    have := p' 4 (by decide); have := q' 0 (by decide); have := q' 1 (by decide); have := q' 2 (by decide)
    have := q' 3 (by decide); have := q' 4 (by decide); omega
  generalize a 0 * f 0 + a 1 * f 1 + a 2 * f 2 + a 3 * f 3 + a 4 * f 4 + (OFFW - a 5 * f 5) = L0 at hc l0 ⊢
  generalize b 0 * g 0 + b 1 * g 1 + b 2 * g 2 + b 3 * g 3 + b 4 * g 4 + (OFFW - b 5 * g 5) = L2 at hc l2 ⊢
  generalize 2 ^ 48 + (a 0 * g 0 + b 0 * f 0) + (a 1 * g 1 + b 1 * f 1) + (a 2 * g 2 + b 2 * f 2) +
      (a 3 * g 3 + b 3 * f 3) + (a 4 * g 4 + b 4 * f 4) - (a 5 * g 5 + b 5 * f 5) = L1 at hc l1
  have hF : L0 + L1 * 2^64 + L2 * 2^128 < 2^192 := by omega
  have hT : T % 2^192 = L0 + L1 * 2^64 + L2 * 2^128 := by
    omega
  have e1 : T % 2^64 = T % 2^192 % 2^64 := (Nat.mod_mod_of_dvd T (by decide)).symm
  have e2 : T / 2^128 % 2^64 = T % 2^192 / 2^128 := by
    rw [show (2:Nat)^192 = 2^128 * 2^64 by decide, Nat.mod_mul_right_div_self]
  rw [e1, e2, hT]
  omega
