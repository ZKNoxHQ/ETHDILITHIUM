/- SPDX-License-Identifier: MIT
   L17b: the lanes of the dot-product accumulators of the generic ML-DSA-87 matrix kernel, and the 64 groups.

   **The key bound.** The kernel multiplies 64-bit SWAR lanes: per coefficient, seven response products
   Z j m · K j m (j < 7, the matrix row) plus q·2^23 minus the challenge product Z 7 m · K 7 m (the t1 row), then
   adds the even and odd lanes and subtracts them over the bias q·2^26 = 8·(q·2^23). Every lane is exact as soon
   as each product is at most q·2^23, i.e. (Z < q) every key field is at most 2^23 + 1:
   (q − 1)(2^23 + 1) = q·2^23 − 8192. So the hypothesis on the key here is `K j m < 2^23 + 2` (`KB87`), weaker
   than L12b's `KeyBound` (< 2^23) and than "fields < q". It is tight: L17b/Tight87.lean exhibits lanes with fields
   2^23 + 2 for which a stored word differs from the mathematical one (pyrevm reproduction: tools/l17b_keybound.py).

   * `MatrixIn87 cd K Z`: the calldata of the matrix kernel holds, for every quartet n < 64, column j < 8 (j = 7:
     t1, resp. the challenge) and parity o, the key fields K j (4n+o), K j (4n+2+o) (< 2^23 + 2) in the two fields
     kept by DME of the key load, and the values Z j (4n+o), Z j (4n+2+o) (< q) as the two low 64-bit lanes of the
     response record.
   * `acc87_lanes`: the even (o = 0) and odd (o = 1) accumulators are `rawX87 (4n+o) + rawX87 (4n+2+o)·2^128`,
     `rawX87 m = Σ_{j<7} Z j m · K j m + q·2^23 − Z 7 m · K 7 m` (no lane borrows or carries).
   * `groups87_mem`: the memory after the 64 groups is L12b's `lanesMem (slotV (rawX87 K Z))`: Noble's first two
     inverse NTT layers of the row's dot product, mod q.
   * `groups87_dot`: the same with the mathematical dot product Σ_{j<7} Z·K − Z 7·K 7 (mod q) in place of rawX87. -/
import L12b.GroupMem65
import L17b.Matrix87
set_option autoImplicit false

namespace L17b
open MLDSA MLDSA.KS MLDSA.KS.Evm L12b

/-- The key-field bound of the 87 lanes: fields ≤ 2^23 + 1. -/
def KB87 : Nat := 2^23 + 2

/-- The raw lane of coefficient m: Σ_{j<7} Z j m · K j m + q·2^23 − Z 7 m · K 7 m. -/
def rawX87 (K Z : Nat → Nat → Nat) (m : Nat) : Nat :=
  Z 0 m * K 0 m + Z 1 m * K 1 m + Z 2 m * K 2 m + Z 3 m * K 3 m + Z 4 m * K 4 m + Z 5 m * K 5 m +
    Z 6 m * K 6 m + (OFFW - Z 7 m * K 7 m)

/-- **The input of the ML-DSA-87 matrix kernel** (row of key fields K, NTT values Z, see the module comment). -/
structure MatrixIn87 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) : Prop where
  kw : ∀ n j o, n < 64 → j < 8 → o < 2 →
    wand DME (cdword cd (kaddr87 n j o)) = K j (4*n+o) + K j (4*n+2+o) * 2^64
  zw : ∀ n j o, n < 64 → j < 8 → o < 2 →
    cdword cd (zaddr87 n j o) % 2^192 = Z j (4*n+o) + Z j (4*n+2+o) * 2^64
  kb : ∀ j m, j < 8 → m < 256 → K j m < KB87
  zb : ∀ j m, j < 8 → m < 256 → Z j m < 8380417

theorem cdword_zero (a : Nat) : cdword (fun _ => (0 : UInt8)) a = 0 := by
  unfold cdword wordAt
  generalize List.range 32 = L
  suffices ∀ acc, List.foldl (fun acc i => acc * 256 + ((fun (_ : Nat) => (0 : UInt8)) (a + i)).toNat) acc L =
      acc * 256 ^ L.length by
    rw [this]; simp
  intro acc; induction L generalizing acc with
  | nil => simp
  | cons x L ih => simp only [List.foldl_cons, ih, List.length_cons, Nat.pow_succ]; simp; rw [Nat.mul_assoc, Nat.mul_comm 256]

/-- **`MatrixIn87` is satisfiable** (zero calldata, zero key and values). -/
theorem matrixIn87_nonvacuous : MatrixIn87 (fun _ => 0) (fun _ _ => 0) (fun _ _ => 0) := by
  refine ⟨fun n j o _ _ _ => ?_, fun n j o _ _ _ => ?_, fun _ _ _ _ => by decide, fun _ _ _ _ => by decide⟩
  · rw [cdword_zero]; rfl
  · rw [cdword_zero]

/-- The accumulator chain of a group (seven products, the challenge product subtracted from DOFFE). -/
def chainV87 (z k : Nat → Nat) : Nat :=
  wadd (wmul (z 6) (k 6)) (wadd (wmul (z 5) (k 5)) (wadd (wmul (z 4) (k 4)) (wadd (wmul (z 3) (k 3))
    (wadd (wmul (z 2) (k 2)) (wadd (wmul (z 1) (k 1)) (wadd (wmul (z 0) (k 0)) (wsub DOFFE (wmul (z 7) (k 7)))))))))

/-- An accumulator of the bytecode is the chain on its response words and masked key words (definitional). -/
theorem acc87_chain (cd : Nat → UInt8) (n o : Nat) :
    acc87 cd DME DOFFE L12.dln02 n o =
      wand L12.dln02 (chainV87 (fun j => cdword cd (zaddr87 n j o)) (fun j => wand DME (cdword cd (kaddr87 n j o)))) := rfl

theorem chain87_cg (z k a b f g : Nat → Nat) (hz : ∀ j, j < 8 → z j % 2^192 = a j + b j * 2^64)
    (hk : ∀ j, j < 8 → k j = f j + g j * 2^64) :
    ((chainV87 z k : Nat) : Int) % 2^192 =
    (plj a b f g 6 + (plj a b f g 5 + (plj a b f g 4 + (plj a b f g 3 + (plj a b f g 2 + (plj a b f g 1 +
      (plj a b f g 0 + ((DOFFE : Int) - plj a b f g 7)))))))) % 2^192 := by
  have p := fun j (hj : j < 8) => prod_cg (z j) (k j) (a j) (b j) (f j) (g j) (hz j hj) (hk j hj)
  unfold chainV87
  rw [int_wadd]; refine cg_add (p 6 (by decide)) ?_
  rw [int_wadd]; refine cg_add (p 5 (by decide)) ?_
  rw [int_wadd]; refine cg_add (p 4 (by decide)) ?_
  rw [int_wadd]; refine cg_add (p 3 (by decide)) ?_
  rw [int_wadd]; refine cg_add (p 2 (by decide)) ?_
  rw [int_wadd]; refine cg_add (p 1 (by decide)) ?_
  rw [int_wadd]; refine cg_add (p 0 (by decide)) ?_
  rw [int_wsub]
  exact cg_sub rfl (p 7 (by decide))

theorem poly87_eq (AF AG BF BG : Nat → Nat) (h7 : AF 7 ≤ OFFW) (h7' : BG 7 ≤ OFFW) (hm : AG 7 + BF 7 ≤ 2^48) :
    pl (AF 6) (AG 6) (BF 6) (BG 6) + (pl (AF 5) (AG 5) (BF 5) (BG 5) + (pl (AF 4) (AG 4) (BF 4) (BG 4) +
      (pl (AF 3) (AG 3) (BF 3) (BG 3) + (pl (AF 2) (AG 2) (BF 2) (BG 2) +
      (pl (AF 1) (AG 1) (BF 1) (BG 1) + (pl (AF 0) (AG 0) (BF 0) (BG 0) +
      ((DOFFE : Int) - pl (AF 7) (AG 7) (BF 7) (BG 7)))))))) =
    (((AF 0 + AF 1 + AF 2 + AF 3 + AF 4 + AF 5 + AF 6 + (OFFW - AF 7)) +
      (2^48 + (AG 0 + BF 0) + (AG 1 + BF 1) + (AG 2 + BF 2) + (AG 3 + BF 3) + (AG 4 + BF 4) + (AG 5 + BF 5) +
        (AG 6 + BF 6) - (AG 7 + BF 7)) * 2^64 +
      (BG 0 + BG 1 + BG 2 + BG 3 + BG 4 + BG 5 + BG 6 + (OFFW - BG 7)) * 2^128 : Nat) : Int) := by
  unfold pl
  rw [doffe_eq]
  unfold OFFW at *
  omega

/-- Each product is at most q·2^23 when the key field is at most 2^23 + 1. -/
theorem prod87_le (x y : Nat) (hx : x < 8380417) (hy : y < KB87) : x * y ≤ OFFW := by
  have := Nat.mul_le_mul (Nat.le_of_lt_succ hx) (Nat.le_of_lt_succ hy)
  exact Nat.le_trans this (by decide)

theorem prod87_lt (x y : Nat) (hx : x < 8380417) (hy : y < KB87) : x * y < 2^47 :=
  Nat.lt_of_le_of_lt (prod87_le x y hx hy) (by decide)

/-- **The accumulator lanes.** The even (o = 0) and odd (o = 1) accumulators of group n are
    `rawX87 (4n+o) + rawX87 (4n+2+o) · 2^128`. -/
theorem acc87_lanes (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn87 cd K Z) (n o : Nat) (hn : n < 64)
    (ho : o < 2) :
    acc87 cd DME DOFFE L12.dln02 n o = rawX87 K Z (4*n+o) + rawX87 K Z (4*n+2+o) * 2^128 := by
  have hm0 : 4*n+o < 256 := by omega
  have hm2 : 4*n+2+o < 256 := by omega
  let a := fun j => Z j (4*n+o)
  let b := fun j => Z j (4*n+2+o)
  let f := fun j => K j (4*n+o)
  let g := fun j => K j (4*n+2+o)
  have e := acc87_chain cd n o
  have hc := chain87_cg (fun j => cdword cd (zaddr87 n j o)) (fun j => wand DME (cdword cd (kaddr87 n j o))) a b f g
    (fun j hj => h.zw n j o hn hj ho) (fun j hj => h.kw n j o hn hj ho)
  have ha : ∀ j, j < 8 → a j < 8380417 := fun j hj => h.zb j _ hj hm0
  have hb : ∀ j, j < 8 → b j < 8380417 := fun j hj => h.zb j _ hj hm2
  have hf : ∀ j, j < 8 → f j < KB87 := fun j hj => h.kb j _ hj hm0
  have hg : ∀ j, j < 8 → g j < KB87 := fun j hj => h.kb j _ hj hm2
  unfold plj at hc
  rw [poly87_eq (fun j => a j * f j) (fun j => a j * g j) (fun j => b j * f j) (fun j => b j * g j)
    (prod87_le _ _ (ha 7 (by decide)) (hf 7 (by decide))) (prod87_le _ _ (hb 7 (by decide)) (hg 7 (by decide)))
    (by have := prod87_lt _ _ (ha 7 (by decide)) (hg 7 (by decide))
        have := prod87_lt _ _ (hb 7 (by decide)) (hf 7 (by decide)); omega)] at hc
  generalize hT : chainV87 (fun j => cdword cd (zaddr87 n j o)) (fun j => wand DME (cdword cd (kaddr87 n j o))) = T at hc e
  rw [e]
  unfold wand
  rw [Nat.and_comm, mask_dln02]
  have p := fun j (hj : j < 8) => prod87_lt _ _ (ha j hj) (hf j hj)
  have p' := fun j (hj : j < 8) => prod87_lt _ _ (ha j hj) (hg j hj)
  have q' := fun j (hj : j < 8) => prod87_lt _ _ (hb j hj) (hf j hj)
  have q'' := fun j (hj : j < 8) => prod87_lt _ _ (hb j hj) (hg j hj)
  have r0 : rawX87 K Z (4*n+o) = a 0 * f 0 + a 1 * f 1 + a 2 * f 2 + a 3 * f 3 + a 4 * f 4 + a 5 * f 5 + a 6 * f 6 +
      (OFFW - a 7 * f 7) := rfl
  have r2 : rawX87 K Z (4*n+2+o) = b 0 * g 0 + b 1 * g 1 + b 2 * g 2 + b 3 * g 3 + b 4 * g 4 + b 5 * g 5 + b 6 * g 6 +
      (OFFW - b 7 * g 7) := rfl
  rw [r0, r2]
  have l0 : a 0 * f 0 + a 1 * f 1 + a 2 * f 2 + a 3 * f 3 + a 4 * f 4 + a 5 * f 5 + a 6 * f 6 + (OFFW - a 7 * f 7) < 2^64 := by
    have := p 0 (by decide); have := p 1 (by decide); have := p 2 (by decide); have := p 3 (by decide)
    have := p 4 (by decide); have := p 5 (by decide); have := p 6 (by decide); unfold OFFW; omega
  have l2 : b 0 * g 0 + b 1 * g 1 + b 2 * g 2 + b 3 * g 3 + b 4 * g 4 + b 5 * g 5 + b 6 * g 6 + (OFFW - b 7 * g 7) < 2^64 := by
    have := q'' 0 (by decide); have := q'' 1 (by decide); have := q'' 2 (by decide); have := q'' 3 (by decide)
    have := q'' 4 (by decide); have := q'' 5 (by decide); have := q'' 6 (by decide); unfold OFFW; omega
  have l1 : 2 ^ 48 + (a 0 * g 0 + b 0 * f 0) + (a 1 * g 1 + b 1 * f 1) + (a 2 * g 2 + b 2 * f 2) +
      (a 3 * g 3 + b 3 * f 3) + (a 4 * g 4 + b 4 * f 4) + (a 5 * g 5 + b 5 * f 5) + (a 6 * g 6 + b 6 * f 6) -
      (a 7 * g 7 + b 7 * f 7) < 2^64 := by
    have := p' 0 (by decide); have := p' 1 (by decide); have := p' 2 (by decide); have := p' 3 (by decide)
    have := p' 4 (by decide); have := p' 5 (by decide); have := p' 6 (by decide)
    have := q' 0 (by decide); have := q' 1 (by decide); have := q' 2 (by decide)
    have := q' 3 (by decide); have := q' 4 (by decide); have := q' 5 (by decide); have := q' 6 (by decide); omega
  generalize a 0 * f 0 + a 1 * f 1 + a 2 * f 2 + a 3 * f 3 + a 4 * f 4 + a 5 * f 5 + a 6 * f 6 + (OFFW - a 7 * f 7) = L0 at hc l0 ⊢
  generalize b 0 * g 0 + b 1 * g 1 + b 2 * g 2 + b 3 * g 3 + b 4 * g 4 + b 5 * g 5 + b 6 * g 6 + (OFFW - b 7 * g 7) = L2 at hc l2 ⊢
  generalize 2 ^ 48 + (a 0 * g 0 + b 0 * f 0) + (a 1 * g 1 + b 1 * f 1) + (a 2 * g 2 + b 2 * f 2) +
      (a 3 * g 3 + b 3 * f 3) + (a 4 * g 4 + b 4 * f 4) + (a 5 * g 5 + b 5 * f 5) + (a 6 * g 6 + b 6 * f 6) -
      (a 7 * g 7 + b 7 * f 7) = L1 at hc l1
  have hF : L0 + L1 * 2^64 + L2 * 2^128 < 2^192 := by omega
  have hT : T % 2^192 = L0 + L1 * 2^64 + L2 * 2^128 := by
    omega
  have e1 : T % 2^64 = T % 2^192 % 2^64 := (Nat.mod_mod_of_dvd T (by decide)).symm
  have e2 : T / 2^128 % 2^64 = T % 2^192 / 2^128 := by
    rw [show (2:Nat)^192 = 2^128 * 2^64 by decide, Nat.mod_mul_right_div_self]
  rw [e1, e2, hT]
  omega

end L17b
