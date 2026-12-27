/- SPDX-License-Identifier: MIT
   From the key contracts of ML-DSA-87 to Noble's w1 bytes of a row.

   A slab output word (L5: S87.quartetWord) holds Noble's two lazy inverse
   layers of row r of A·ẑ - t1·ĉ at positions 4n, 4n+2, 4n+1, 4n+3. With
   y87 the lanes of those words, the inlined 87 kernel computes Inv.w1Bytes,
   which is nobleRow .l87 of the row (the 87 and 65 hint functions coincide:
   same gamma2, m = 16, four bits per coefficient). -/
import L5d.Call87
import L5.Phase87
import L5b.Row44

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- Seven responses (u 0 0..3, u 1 0..2) and the challenge (u 1 3) in the NTT domain. -/
def zOf87 (u : Nat → Nat → Poly) : Vec := ((List.range 7).map fun j => transformE false (u (j / 4) (j % 4))).toArray
def cOf87 (u : Nat → Nat → Poly) : Array Nat := transformE false (u 1 3)

theorem zOf87_get (u : Nat → Nat → Poly) (j : Nat) (hj : j < 7) :
    (zOf87 u).getD j #[] = transformE false (u (j / 4) (j % 4)) := by
  simp [zOf87, Array.getD_eq_getD_getElem?, List.getElem?_range hj]

theorem zOf87_canon (u : Nat → Nat → Poly) : ∀ j k, ((zOf87 u).getD j #[]).getD k 0 < q := by
  intro j k
  by_cases hj : j < 7
  · rw [zOf87_get u j hj]; exact transform_canonical false _ k
  · have hs : (zOf87 u).size = 7 := by simp [zOf87]
    have : (zOf87 u).getD j #[] = #[] := by
      rw [Array.getD_eq_getD_getElem?, Array.getElem?_eq_none (by omega)]; rfl
    rw [this]; simp; decide

theorem cOf87_canon (u : Nat → Nat → Poly) : Canonical (cOf87 u) := transform_canonical false (u 1 3)

/-- Noble's dot value of row r, coefficient k (before the inverse NTT). -/
def v87 (key : Key) (u : Nat → Nat → Poly) (r k : Nat) : Nat :=
  dotEvm (matrixInput .l87 key (zOf87 u) r k) ((cOf87 u).getD k 0) ((key.t.getD r #[]).getD k 0)

theorem dotEvm_cong7 (a z : Nat → Nat) (c t : Nat) :
    ((dotEvm ((List.range 7).map fun j => (a j, z j)) c t : Nat) : Int) % (q : Int) =
      (((a 0*z 0 + a 1*z 1 + a 2*z 2 + a 3*z 3 + a 4*z 4 + a 5*z 5 + a 6*z 6 : Nat) : Int) - (t : Int) * c)
        % (q : Int) := by
  have hs : dotEvm ((List.range 7).map fun j => (a j, z j)) c t =
      (((dotOffset : Int) - (↑(c * t) : Int) + ↑(a 0 * z 0 + (a 1 * z 1 + (a 2 * z 2 + (a 3 * z 3 +
        (a 4 * z 4 + (a 5 * z 5 + (a 6 * z 6 + 0))))))))
        % (q : Int)).toNat := rfl
  rw [hs, Int.toNat_of_nonneg (Int.emod_nonneg _ (by decide)), Int.emod_emod_of_dvd _ (Int.dvd_refl _)]
  unfold dotOffset q
  simp only [Int.natCast_add, Int.natCast_mul, Int.natCast_pow, Int.natCast_zero]
  rw [Int.mul_comm (c : Int) (t : Int)]
  omega

theorem v87_cong (key : Key) (u : Nat → Nat → Poly) (r n i : Nat) :
    ((v87 key u r (4 * n + i) : Nat) : Int) % (q : Int) =
      ((S87.dot7 (keyA key r n i) (S87.nttCols u (4 * n + i)) : Nat) -
        (keyT key r n i : Int) * S87.nttCols u (4 * n + i) 7) % (q : Int) := by
  unfold v87 matrixInput
  simp only [Level.l]
  rw [dotEvm_cong7]
  unfold S87.dot7 keyA keyT S87.nttCols cOf87
  rw [zOf87_get u 0 (by decide), zOf87_get u 1 (by decide), zOf87_get u 2 (by decide), zOf87_get u 3 (by decide),
    zOf87_get u 4 (by decide), zOf87_get u 5 (by decide), zOf87_get u 6 (by decide)]

/-- Lane values: o87 (4n + i) is Noble's layer value at position 4n + i. -/
def o87 (key : Key) (u : Nat → Nat → Poly) (r m : Nat) : Nat :=
  let V : Nat → Int := fun i => (v87 key u r (4 * (m / 4) + i) : Int)
  match m % 4 with
  | 0 => res (y0 V) | 1 => res (y1 (m / 4) V) | 2 => res (y2 (m / 4) V) | _ => res (y3 (m / 4) V)

def y87 (key : Key) (u : Nat → Nat → Poly) (r : Nat) : Nat → Nat → Nat :=
  fun n l => if n < 64 ∧ l < 4 then o87 key u r (4 * n + rho l) else 0

theorem rowSpec87 (key : Key) (u : Nat → Nat → Poly) (r : Nat) : RowSpec (v87 key u r) (o87 key u r) := by
  constructor
  intro n _
  simp only [o87]
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
  · simp only [show (4 * n) / 4 = n by omega, show (4 * n) % 4 = 0 by omega, show (4 * n + 1) / 4 = n by omega,
      show (4 * n + 1) % 4 = 1 by omega, show (4 * n + 2) / 4 = n by omega, show (4 * n + 2) % 4 = 2 by omega,
      show (4 * n + 3) / 4 = n by omega, show (4 * n + 3) % 4 = 3 by omega]

theorem o87_lt (key : Key) (u : Nat → Nat → Poly) (r m : Nat) : o87 key u r m < 8380417 := by
  unfold o87; split <;> exact L5b.res_lt'' _

theorem y87_lt (key : Key) (u : Nat → Nat → Poly) (r : Nat) : ∀ n l, y87 key u r n l < 8380417 := by
  intro n l; unfold y87; split
  · exact o87_lt _ _ _ _
  · decide

theorem vOf_y87 (key : Key) (u : Nat → Nat → Poly) (r : Nat) :
    vOf (y87 key u r) = transformN true (fun k => dotNoble (matrixInput .l87 key (zOf87 u) r k)
      ((cOf87 u).getD k 0) ((key.t.getD r #[]).getD k 0)) := by
  have hs : start (oOf (y87 key u r)) = start (o87 key u r) := by
    unfold start
    refine congrArg Array.ofFn (funext fun m => ?_)
    have hm := m.isLt
    have hl : m.val % 4 < 4 := Nat.mod_lt _ (by decide)
    unfold oOf y87
    rw [if_pos ⟨by omega, rho_lt' _ hl⟩, rho_rho _ hl, show 4 * (m.val / 4) + m.val % 4 = m.val by omega]
  unfold vOf
  rw [hs, inverse_split _ _ (rowSpec87 key u r), transform_eq]
  exact congrArg (transformN true) (funext fun k => dot_eq _ _ _)

/-- A slab output word of 87 is the pk of the lanes y87. -/
theorem quartetWord_y87 (key : Key) (u : Nat → Nat → Poly) (r n : Nat) (hn : n < 64) :
    S87.quartetWord key r n (S87.nttCols u) =
      pk (y87 key u r n 0) (y87 key u r n 1) (y87 key u r n 2) (y87 key u r n 3) := by
  let x : Nat → Nat → Nat := fun i => S87.nttCols u (4 * n + i)
  let V : Nat → Int := fun i => (v87 key u r (4 * n + i) : Int)
  let W : Nat → Int := fun i => (S87.dot7 (keyA key r n i) (S87.nttCols u (4 * n + i)) : Nat) -
    (keyT key r n i : Int) * S87.nttCols u (4 * n + i) 7
  have e1 := S87.slab_eq n hn (keyA key r n) (keyT key r n) x V (fun i _ => v87_cong key u r n i)
  have e2 := S87.slab_eq n hn (keyA key r n) (keyT key r n) x W (fun i _ => rfl)
  rw [e1] at e2
  simp only [Prod.mk.injEq] at e2
  obtain ⟨h0, h1, h2, h3⟩ := e2
  unfold S87.quartetWord
  simp only []
  rw [← h0, ← h1, ← h2, ← h3]
  unfold y87 o87
  simp only [hn, true_and, show (0 : Nat) < 4 by decide, show (1 : Nat) < 4 by decide, show (2 : Nat) < 4 by decide,
    show (3 : Nat) < 4 by decide, if_true]
  simp only [rho, List.getD_cons_zero, List.getD_cons_succ, show (4 * n + 0) / 4 = n by omega,
    show (4 * n + 0) % 4 = 0 by omega, show (4 * n + 1) / 4 = n by omega,
    show (4 * n + 1) % 4 = 1 by omega, show (4 * n + 2) / 4 = n by omega, show (4 * n + 2) % 4 = 2 by omega,
    show (4 * n + 3) / 4 = n by omega, show (4 * n + 3) % 4 = 3 by omega]
  rfl

theorem hint87_65 : hintNoble .l87 = hintNoble .l65 := rfl

/-- The 128 bytes of w1 for row r, with mask bits equal to the hint bits: nobleRow .l87. -/
theorem w1_87 (key : Key) (u : Nat → Nat → Poly) (h : Rows) (r : Nat) (mask : Nat)
    (hm : ∀ k, k < 256 → mask.testBit k = (h[r]?.getD (fun _ => false)) k) :
    w1Bytes (y87 key u r) mask = (nobleRow .l87 key (zOf87 u) (cOf87 u) h r).map UInt8.toNat := by
  unfold w1Bytes w1Coeffs nobleRow
  rw [vOf_y87 key u r, ← hint87_65]
  have e : ((List.range 256).map fun k => hintNoble .l87 (invScaled (transformN true (fun k => dotNoble
      (matrixInput .l87 key (zOf87 u) r k) ((cOf87 u).getD k 0) ((key.t.getD r #[]).getD k 0))) k) (mask.testBit k)) =
      (List.range 256).map fun k => hintNoble .l87 (invScaled (transformN true (fun k => dotNoble
      (matrixInput .l87 key (zOf87 u) r k) ((cOf87 u).getD k 0) ((key.t.getD r #[]).getD k 0))) k)
        ((h[r]?.getD (fun _ => false)) k) := by
    apply List.map_congr_left
    intro k hk
    rw [hm k (List.mem_range.mp hk)]
  rw [e]
  rfl

end MLDSA.KS.L5d
