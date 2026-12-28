/- SPDX-License-Identifier: MIT
   L17a: the lanes of the dot-product accumulators of the generic ML-DSA-44 matrix kernel (the ML-DSA-44 instance of
   L12b/Lanes65.lean; the level-free lemmas of L12b are reused).

   `MatrixIn44 cd K Z`: the calldata of the matrix kernel holds, for every quartet n < 64, column j < 5 (j = 4: the
   challenge, resp. t1) and parity o, the key fields K j (4n+o), K j (4n+2+o) in the two 32-bit
   fields kept by DME of the key load (below KB44 = 2^23 + 2), and the NTT values Z j (4n+o), Z j (4n+2+o) (below q) as the two low 64-bit
   lanes of the response record. tools/l17a_check.py checks on a pyrevm trace of the deployed verifier that its four
   calls of the kernel pass exactly K = the blob coefficients of the row and Z = NTT(z_j), NTT(c).

   `acc_lanes44`: the even (o = 0) and odd (o = 1) accumulators are `rawX44 (4n+o) + rawX44 (4n+2+o)·2^128`, where
   `rawX44 m = Σ_{j<4} Z j m · K j m + q·2^23 − Z 4 m · K 4 m` (no lane borrows or carries).

   **The key bound.** The bound K < 2^23 + 2 is what the lane arithmetic needs: the t1 lane `OFFW − Z 4 m · K 4 m`
   must not borrow for any Z 4 m < q (`OFFW = q·2^23`), and (Group: the bias `BB = q·2^26` minus the odd raw lane)
   the odd lane must stay below `BB`. KeyBound44.lean states the exact bound and its sharpness. -/
import L17a.Matrix44
import L12b.Lanes65
set_option autoImplicit false

namespace L17a
open MLDSA MLDSA.KS MLDSA.KS.Evm
open L12b (DME DOFFE OFFW doffe_eq int_wadd int_wmul int_wsub cg_add cg_sub cg_mul pl prod_cg mask_dln02 prod_le prod_lt)
open L12 (dln02)

/-- The raw lane of coefficient m: Σ_{j<4} Z j m · K j m + q·2^23 − Z 4 m · K 4 m. -/
def rawX44 (K Z : Nat → Nat → Nat) (m : Nat) : Nat :=
  Z 0 m * K 0 m + Z 1 m * K 1 m + Z 2 m * K 2 m + Z 3 m * K 3 m + (OFFW - Z 4 m * K 4 m)

/-- The key-field bound of the lane arithmetic: 2^23 + 2 (exact, KeyBound44.lean). (q − 1)(2^23 + 1) = q·2^23 − 8192. -/
def KB44 : Nat := 2^23 + 2

/-- Each product is at most q·2^23 when the key field is at most 2^23 + 1. -/
theorem prod44_le (x y : Nat) (hx : x < 8380417) (hy : y < KB44) : x * y ≤ OFFW := by
  have := Nat.mul_le_mul (Nat.le_of_lt_succ hx) (Nat.le_of_lt_succ hy)
  exact Nat.le_trans this (by decide)

theorem prod44_lt (x y : Nat) (hx : x < 8380417) (hy : y < KB44) : x * y < 2^47 :=
  Nat.lt_of_le_of_lt (prod44_le x y hx hy) (by decide)

/-- **The input of the ML-DSA-44 matrix kernel** (row of key fields K, NTT values Z, see the module comment). -/
structure MatrixIn44 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) : Prop where
  kw : ∀ n j o, n < 64 → j < 5 → o < 2 →
    wand DME (cdword cd (kaddr n j o)) = K j (4*n+o) + K j (4*n+2+o) * 2^64
  zw : ∀ n j o, n < 64 → j < 5 → o < 2 →
    cdword cd (zaddr n j o) % 2^192 = Z j (4*n+o) + Z j (4*n+2+o) * 2^64
  kb : ∀ j m, j < 5 → m < 256 → K j m < KB44
  zb : ∀ j m, j < 5 → m < 256 → Z j m < 8380417

/-- **`MatrixIn44` is satisfiable** (zero calldata, zero key and values). -/
theorem matrixIn44_nonvacuous : MatrixIn44 (fun _ => 0) (fun _ _ => 0) (fun _ _ => 0) := by
  have h := L12b.matrixIn65_nonvacuous
  refine ⟨fun n j o hn _ ho => ?_, fun n j o hn _ ho => ?_, fun _ _ _ _ => by unfold KB44; decide, fun _ _ _ _ => by decide⟩
  · have := h.kw n 0 o hn (by decide) ho
    have e : ∀ a b, cdword (fun _ => (0 : UInt8)) a = cdword (fun _ => (0 : UInt8)) b := fun _ _ => by
      unfold cdword wordAt; simp
    rw [e (kaddr n j o) (L12.kaddr n 0 o)]; exact this
  · have := h.zw n 0 o hn (by decide) ho
    have e : ∀ a b, cdword (fun _ => (0 : UInt8)) a = cdword (fun _ => (0 : UInt8)) b := fun _ _ => by
      unfold cdword wordAt; simp
    rw [e (zaddr n j o) (L12.zaddr n 0 o)]; exact this

/-- The lane polynomial of column j. -/
def plj (a b f g : Nat → Nat) (j : Nat) : Int := pl (a j * f j) (a j * g j) (b j * f j) (b j * g j)

/-- The accumulator chain of a group (four products, the challenge product subtracted from DOFFE). -/
def chainV44 (z k : Nat → Nat) : Nat :=
  wadd (wmul (z 3) (k 3)) (wadd (wmul (z 2) (k 2)) (wadd (wmul (z 1) (k 1))
    (wadd (wmul (z 0) (k 0)) (wsub DOFFE (wmul (z 4) (k 4))))))

theorem chain_cg44 (z k a b f g : Nat → Nat) (hz : ∀ j, j < 5 → z j % 2^192 = a j + b j * 2^64)
    (hk : ∀ j, j < 5 → k j = f j + g j * 2^64) :
    ((chainV44 z k : Nat) : Int) % 2^192 =
    (plj a b f g 3 + (plj a b f g 2 + (plj a b f g 1 + (plj a b f g 0 +
      ((DOFFE : Int) - plj a b f g 4))))) % 2^192 := by
  have p := fun j (hj : j < 5) => prod_cg (z j) (k j) (a j) (b j) (f j) (g j) (hz j hj) (hk j hj)
  unfold chainV44
  rw [int_wadd]
  refine cg_add (p 3 (by decide)) ?_
  rw [int_wadd]
  refine cg_add (p 2 (by decide)) ?_
  rw [int_wadd]
  refine cg_add (p 1 (by decide)) ?_
  rw [int_wadd]
  refine cg_add (p 0 (by decide)) ?_
  rw [int_wsub]
  exact cg_sub rfl (p 4 (by decide))

theorem poly_eq44 (AF AG BF BG : Nat → Nat) (h4 : AF 4 ≤ OFFW) (h4' : BG 4 ≤ OFFW) (hm : AG 4 + BF 4 ≤ 2^48) :
    pl (AF 3) (AG 3) (BF 3) (BG 3) + (pl (AF 2) (AG 2) (BF 2) (BG 2) +
      (pl (AF 1) (AG 1) (BF 1) (BG 1) + (pl (AF 0) (AG 0) (BF 0) (BG 0) +
      ((DOFFE : Int) - pl (AF 4) (AG 4) (BF 4) (BG 4))))) =
    (((AF 0 + AF 1 + AF 2 + AF 3 + (OFFW - AF 4)) +
      (2^48 + (AG 0 + BF 0) + (AG 1 + BF 1) + (AG 2 + BF 2) + (AG 3 + BF 3) - (AG 4 + BF 4)) * 2^64 +
      (BG 0 + BG 1 + BG 2 + BG 3 + (OFFW - BG 4)) * 2^128 : Nat) : Int) := by
  unfold pl
  rw [doffe_eq]
  unfold OFFW at *
  omega

/-- **The accumulator lanes** of the ML-DSA-44 kernel. -/
theorem acc_lanes44 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn44 cd K Z) (n o : Nat) (hn : n < 64)
    (ho : o < 2) :
    acc cd DME DOFFE dln02 n o = rawX44 K Z (4*n+o) + rawX44 K Z (4*n+2+o) * 2^128 := by
  have hm0 : 4*n+o < 256 := by omega
  have hm2 : 4*n+2+o < 256 := by omega
  let a := fun j => Z j (4*n+o)
  let b := fun j => Z j (4*n+2+o)
  let f := fun j => K j (4*n+o)
  let g := fun j => K j (4*n+2+o)
  have e : acc cd DME DOFFE dln02 n o =
      wand dln02 (chainV44 (fun j => cdword cd (zaddr n j o)) (fun j => wand DME (cdword cd (kaddr n j o)))) := rfl
  have hc := chain_cg44 (fun j => cdword cd (zaddr n j o)) (fun j => wand DME (cdword cd (kaddr n j o))) a b f g
    (fun j hj => h.zw n j o hn hj ho) (fun j hj => h.kw n j o hn hj ho)
  have ha : ∀ j, j < 5 → a j < 8380417 := fun j hj => h.zb j _ hj hm0
  have hb : ∀ j, j < 5 → b j < 8380417 := fun j hj => h.zb j _ hj hm2
  have hf : ∀ j, j < 5 → f j < KB44 := fun j hj => h.kb j _ hj hm0
  have hg : ∀ j, j < 5 → g j < KB44 := fun j hj => h.kb j _ hj hm2
  unfold plj at hc
  rw [poly_eq44 (fun j => a j * f j) (fun j => a j * g j) (fun j => b j * f j) (fun j => b j * g j)
    (prod44_le _ _ (ha 4 (by decide)) (hf 4 (by decide))) (prod44_le _ _ (hb 4 (by decide)) (hg 4 (by decide)))
    (by have := prod44_lt _ _ (ha 4 (by decide)) (hg 4 (by decide))
        have := prod44_lt _ _ (hb 4 (by decide)) (hf 4 (by decide)); omega)] at hc
  generalize hT : chainV44 (fun j => cdword cd (zaddr n j o)) (fun j => wand DME (cdword cd (kaddr n j o))) = T at hc e
  rw [e]
  unfold wand
  rw [Nat.and_comm, mask_dln02]
  have p := fun j (hj : j < 5) => prod44_lt _ _ (ha j hj) (hf j hj)
  have p' := fun j (hj : j < 5) => prod44_lt _ _ (ha j hj) (hg j hj)
  have q' := fun j (hj : j < 5) => prod44_lt _ _ (hb j hj) (hf j hj)
  have q'' := fun j (hj : j < 5) => prod44_lt _ _ (hb j hj) (hg j hj)
  have r0 : rawX44 K Z (4*n+o) = a 0 * f 0 + a 1 * f 1 + a 2 * f 2 + a 3 * f 3 + (OFFW - a 4 * f 4) := rfl
  have r2 : rawX44 K Z (4*n+2+o) = b 0 * g 0 + b 1 * g 1 + b 2 * g 2 + b 3 * g 3 + (OFFW - b 4 * g 4) := rfl
  rw [r0, r2]
  have l0 : a 0 * f 0 + a 1 * f 1 + a 2 * f 2 + a 3 * f 3 + (OFFW - a 4 * f 4) < 2^64 := by
    have := p 0 (by decide); have := p 1 (by decide); have := p 2 (by decide); have := p 3 (by decide)
    unfold OFFW; omega
  have l2 : b 0 * g 0 + b 1 * g 1 + b 2 * g 2 + b 3 * g 3 + (OFFW - b 4 * g 4) < 2^64 := by
    have := q'' 0 (by decide); have := q'' 1 (by decide); have := q'' 2 (by decide); have := q'' 3 (by decide)
    unfold OFFW; omega
  have l1 : 2 ^ 48 + (a 0 * g 0 + b 0 * f 0) + (a 1 * g 1 + b 1 * f 1) + (a 2 * g 2 + b 2 * f 2) +
      (a 3 * g 3 + b 3 * f 3) - (a 4 * g 4 + b 4 * f 4) < 2^64 := by
    have := p' 0 (by decide); have := p' 1 (by decide); have := p' 2 (by decide); have := p' 3 (by decide)
    have := q' 0 (by decide); have := q' 1 (by decide); have := q' 2 (by decide); have := q' 3 (by decide)
    omega
  generalize a 0 * f 0 + a 1 * f 1 + a 2 * f 2 + a 3 * f 3 + (OFFW - a 4 * f 4) = L0 at hc l0 ⊢
  generalize b 0 * g 0 + b 1 * g 1 + b 2 * g 2 + b 3 * g 3 + (OFFW - b 4 * g 4) = L2 at hc l2 ⊢
  generalize 2 ^ 48 + (a 0 * g 0 + b 0 * f 0) + (a 1 * g 1 + b 1 * f 1) + (a 2 * g 2 + b 2 * f 2) +
      (a 3 * g 3 + b 3 * f 3) - (a 4 * g 4 + b 4 * f 4) = L1 at hc l1
  have hF : L0 + L1 * 2^64 + L2 * 2^128 < 2^192 := by omega
  have hT : T % 2^192 = L0 + L1 * 2^64 + L2 * 2^128 := by
    omega
  have e1 : T % 2^64 = T % 2^192 % 2^64 := (Nat.mod_mod_of_dvd T (by decide)).symm
  have e2 : T / 2^128 % 2^64 = T % 2^192 / 2^128 := by
    rw [show (2:Nat)^192 = 2^128 * 2^64 by decide, Nat.mod_mul_right_div_self]
  rw [e1, e2, hT]
  omega

theorem rawX44_le (K Z : Nat → Nat → Nat) (m : Nat) (h : ∀ j, j < 5 → Z j m < 8380417 ∧ K j m < KB44) :
    rawX44 K Z m ≤ 5 * OFFW := by
  have p : ∀ j, j < 5 → Z j m * K j m ≤ OFFW := fun j hj => prod44_le _ _ (h j hj).1 (h j hj).2
  have := p 0 (by decide); have := p 1 (by decide); have := p 2 (by decide); have := p 3 (by decide)
  unfold rawX44; omega

end L17a
