/- SPDX-License-Identifier: MIT
   From the key contracts of ML-DSA-44 to Noble's w1 bytes of a row.

   A slab output word (L5: S44.quartetWord) holds Noble's two lazy inverse
   layers of row r of A·ẑ - t1·ĉ at positions 4n, 4n+2, 4n+1, 4n+3. With
   y44 the lanes of those words, the inlined 44 kernel computes w1Bytes44,
   which is nobleRow .l44 of the row (vOf_y44: the model inverse of these
   lanes is Noble's transformN true of the row's dotNoble values). -/
import L5b.Inl44
import L5.Phase44
import MLDSA.KS.Q.TailNoble

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- The four responses and the challenge in the NTT domain, as Noble's arguments. -/
def zOf44 (u : Nat → Poly) : Vec := ((List.range 4).map fun j => transformE false (u j)).toArray
def cOf44 (u : Nat → Poly) : Array Nat := transformE false (u 4)

theorem zOf44_get (u : Nat → Poly) (j : Nat) (hj : j < 4) : (zOf44 u).getD j #[] = transformE false (u j) := by
  simp [zOf44, Array.getD_eq_getD_getElem?, List.getElem?_range hj]

theorem zOf44_canon (u : Nat → Poly) : ∀ j k, ((zOf44 u).getD j #[]).getD k 0 < q := by
  intro j k
  by_cases hj : j < 4
  · rw [zOf44_get u j hj]; exact transform_canonical false (u j) k
  · have hs : (zOf44 u).size = 4 := by simp [zOf44]
    have : (zOf44 u).getD j #[] = #[] := by
      rw [Array.getD_eq_getD_getElem?, Array.getElem?_eq_none (by omega)]; rfl
    rw [this]; simp; decide

theorem cOf44_canon (u : Nat → Poly) : Canonical (cOf44 u) := transform_canonical false (u 4)

/-- Noble's dot value of row r, coefficient k (before the inverse NTT). -/
def v44 (key : Key) (u : Nat → Poly) (r k : Nat) : Nat :=
  dotEvm (matrixInput .l44 key (zOf44 u) r k) ((cOf44 u).getD k 0) ((key.t.getD r #[]).getD k 0)

theorem dotEvm_cong4 (a z : Nat → Nat) (c t : Nat) :
    ((dotEvm ((List.range 4).map fun j => (a j, z j)) c t : Nat) : Int) % (q : Int) =
      (((a 0*z 0 + a 1*z 1 + a 2*z 2 + a 3*z 3 : Nat) : Int) - (t : Int) * c) % (q : Int) := by
  have hs : dotEvm ((List.range 4).map fun j => (a j, z j)) c t =
      (((dotOffset : Int) - (↑(c * t) : Int) + ↑(a 0 * z 0 + (a 1 * z 1 + (a 2 * z 2 + (a 3 * z 3 + 0)))))
        % (q : Int)).toNat := rfl
  rw [hs, Int.toNat_of_nonneg (Int.emod_nonneg _ (by decide)), Int.emod_emod_of_dvd _ (Int.dvd_refl _)]
  unfold dotOffset q
  simp only [Int.natCast_add, Int.natCast_mul, Int.natCast_pow, Int.natCast_zero]
  rw [Int.mul_comm (c : Int) (t : Int)]
  omega

theorem v44_cong (key : Key) (u : Nat → Poly) (r n i : Nat) :
    ((v44 key u r (4 * n + i) : Nat) : Int) % (q : Int) =
      ((S44.dot4 (keyA key r n i) (S44.nttCols u (4 * n + i)) : Nat) -
        (keyT key r n i : Int) * S44.nttCols u (4 * n + i) 4) % (q : Int) := by
  unfold v44 matrixInput
  simp only [Level.l]
  rw [dotEvm_cong4]
  unfold S44.dot4 keyA keyT S44.nttCols cOf44
  rw [zOf44_get u 0 (by decide), zOf44_get u 1 (by decide), zOf44_get u 2 (by decide), zOf44_get u 3 (by decide)]

/-- Lane values: o44 (4n + i) is Noble's layer value at position 4n + i. -/
def o44 (key : Key) (u : Nat → Poly) (r m : Nat) : Nat :=
  let V : Nat → Int := fun i => (v44 key u r (4 * (m / 4) + i) : Int)
  match m % 4 with
  | 0 => res (y0 V) | 1 => res (y1 (m / 4) V) | 2 => res (y2 (m / 4) V) | _ => res (y3 (m / 4) V)

def y44 (key : Key) (u : Nat → Poly) (r : Nat) : Nat → Nat → Nat :=
  fun n l => if n < 64 ∧ l < 4 then o44 key u r (4 * n + rho l) else 0

theorem rowSpec44 (key : Key) (u : Nat → Poly) (r : Nat) : RowSpec (v44 key u r) (o44 key u r) := by
  constructor
  intro n _
  simp only [o44]
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
  · simp only [show (4 * n) / 4 = n by omega, show (4 * n) % 4 = 0 by omega, show (4 * n + 1) / 4 = n by omega,
      show (4 * n + 1) % 4 = 1 by omega, show (4 * n + 2) / 4 = n by omega, show (4 * n + 2) % 4 = 2 by omega,
      show (4 * n + 3) / 4 = n by omega, show (4 * n + 3) % 4 = 3 by omega]

theorem res_lt'' (y : Int) : res y < 8380417 := MLDSA.KS.Q.res_lt' y

theorem o44_lt (key : Key) (u : Nat → Poly) (r m : Nat) : o44 key u r m < 8380417 := by
  unfold o44; split <;> exact res_lt'' _

theorem y44_lt (key : Key) (u : Nat → Poly) (r : Nat) : ∀ n l, y44 key u r n l < 8380417 := by
  intro n l; unfold y44; split
  · exact o44_lt _ _ _ _
  · decide

theorem vOf_y44 (key : Key) (u : Nat → Poly) (r : Nat) :
    vOf (y44 key u r) = transformN true (fun k => dotNoble (matrixInput .l44 key (zOf44 u) r k)
      ((cOf44 u).getD k 0) ((key.t.getD r #[]).getD k 0)) := by
  have hs : start (oOf (y44 key u r)) = start (o44 key u r) := by
    unfold start
    refine congrArg Array.ofFn (funext fun m => ?_)
    have hm := m.isLt
    have hl : m.val % 4 < 4 := Nat.mod_lt _ (by decide)
    unfold oOf y44
    rw [if_pos ⟨by omega, rho_lt' _ hl⟩, rho_rho _ hl, show 4 * (m.val / 4) + m.val % 4 = m.val by omega]
  unfold vOf
  rw [hs, inverse_split _ _ (rowSpec44 key u r), transform_eq]
  exact congrArg (transformN true) (funext fun k => dot_eq _ _ _)

/-- A slab output word is the pk of the lanes y44. -/
theorem quartetWord_y44 (key : Key) (u : Nat → Poly) (r n : Nat) (hn : n < 64) :
    S44.quartetWord key r n (S44.nttCols u) =
      pk (y44 key u r n 0) (y44 key u r n 1) (y44 key u r n 2) (y44 key u r n 3) := by
  let x : Nat → Nat → Nat := fun i => S44.nttCols u (4 * n + i)
  let V : Nat → Int := fun i => (v44 key u r (4 * n + i) : Int)
  let W : Nat → Int := fun i => (S44.dot4 (keyA key r n i) (S44.nttCols u (4 * n + i)) : Nat) -
    (keyT key r n i : Int) * S44.nttCols u (4 * n + i) 4
  have e1 := S44.slab_eq n hn (keyA key r n) (keyT key r n) x V (fun i _ => v44_cong key u r n i)
  have e2 := S44.slab_eq n hn (keyA key r n) (keyT key r n) x W (fun i _ => rfl)
  rw [e1] at e2
  simp only [Prod.mk.injEq] at e2
  obtain ⟨h0, h1, h2, h3⟩ := e2
  unfold S44.quartetWord
  simp only []
  rw [← h0, ← h1, ← h2, ← h3]
  unfold y44 o44
  simp only [hn, true_and, show (0 : Nat) < 4 by decide, show (1 : Nat) < 4 by decide, show (2 : Nat) < 4 by decide,
    show (3 : Nat) < 4 by decide, if_true]
  simp only [rho, List.getD_cons_zero, List.getD_cons_succ, show (4 * n + 0) / 4 = n by omega,
    show (4 * n + 0) % 4 = 0 by omega, show (4 * n + 1) / 4 = n by omega,
    show (4 * n + 1) % 4 = 1 by omega, show (4 * n + 2) / 4 = n by omega, show (4 * n + 2) % 4 = 2 by omega,
    show (4 * n + 3) / 4 = n by omega, show (4 * n + 3) % 4 = 3 by omega]
  rfl

/-- The 192 bytes of w1 for row r, with mask bits equal to the hint bits: nobleRow .l44. -/
theorem w1_44 (key : Key) (u : Nat → Poly) (h : Rows) (r : Nat) (mask : Nat)
    (hm : ∀ k, k < 256 → mask.testBit k = (h[r]?.getD (fun _ => false)) k) :
    w1Bytes44 (y44 key u r) mask = (nobleRow .l44 key (zOf44 u) (cOf44 u) h r).map UInt8.toNat := by
  unfold w1Bytes44 w1Coeffs44 nobleRow
  rw [vOf_y44 key u r]
  have e : ((List.range 256).map fun k => hintNoble .l44 (invScaled (transformN true (fun k => dotNoble
      (matrixInput .l44 key (zOf44 u) r k) ((cOf44 u).getD k 0) ((key.t.getD r #[]).getD k 0))) k) (mask.testBit k)) =
      (List.range 256).map fun k => hintNoble .l44 (invScaled (transformN true (fun k => dotNoble
      (matrixInput .l44 key (zOf44 u) r k) ((cOf44 u).getD k 0) ((key.t.getD r #[]).getD k 0))) k)
        ((h[r]?.getD (fun _ => false)) k) := by
    apply List.map_congr_left
    intro k hk
    rw [hm k (List.mem_range.mp hk)]
  rw [e]
  rfl

end MLDSA.KS.L5b
