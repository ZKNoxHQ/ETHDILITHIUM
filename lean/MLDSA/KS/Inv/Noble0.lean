/- SPDX-License-Identifier: MIT
   Definitions for the link of the inverse kernel with Noble (see Noble.lean):
   linear forms, the expression language and its soundness, the kernel's
   residues as expressions, the closed forms of the model's last six stages. -/
import MLDSA.KS.Inv.TailSpec
import MLDSA.KS.Layers
import MLDSA.Verify

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS


/-! ## Dense linear forms over the 64 inputs of a lane -/

def evV : List Int → (Nat → Int) → Int
  | [], _ => 0
  | a :: L, x => a * x 0 + evV L (fun n => x (n + 1))

def vadd : List Int → List Int → List Int
  | [], L => L
  | a :: L, [] => a :: L
  | a :: L1, b :: L2 => (a + b) :: vadd L1 L2

def vscale (c : Int) (L : List Int) : List Int := L.map (c * ·)

def zerosV : Nat → List Int
  | 0 => []
  | k + 1 => 0 :: zerosV k

def unitV : Nat → Nat → List Int
  | 0, _ => []
  | k + 1, 0 => 1 :: zerosV k
  | k + 1, n + 1 => 0 :: unitV k n

theorem evV_vadd (L1 L2 : List Int) (x : Nat → Int) : evV (vadd L1 L2) x = evV L1 x + evV L2 x := by
  induction L1 generalizing L2 x with
  | nil => simp [vadd, evV]
  | cons a L ih =>
    cases L2 with
    | nil => simp [vadd, evV]
    | cons b L2 =>
      simp only [vadd, evV, ih]
      rw [Int.add_mul]
      omega

theorem evV_vscale (c : Int) (L : List Int) (x : Nat → Int) : evV (vscale c L) x = c * evV L x := by
  induction L generalizing x with
  | nil => simp [vscale, evV]
  | cons a L ih =>
    simp only [vscale, List.map_cons, evV] at ih ⊢
    rw [ih, Int.mul_add, Int.mul_assoc]

theorem evV_zeros (k : Nat) (x : Nat → Int) : evV (zerosV k) x = 0 := by
  induction k generalizing x with
  | zero => rfl
  | succ k ih => simp [zerosV, evV, ih]

theorem evV_unit (k n : Nat) (x : Nat → Int) (h : n < k) : evV (unitV k n) x = x n := by
  induction k generalizing n x with
  | zero => omega
  | succ k ih =>
    cases n with
    | zero => simp [unitV, evV, evV_zeros]
    | succ n => simp only [unitV, evV, Int.zero_mul, Int.zero_add]; exact ih n _ (by omega)

theorem evV_mod (L : List Int) (x : Nat → Int) (h : L.all (fun a => decide (a % 8380417 = 0)) = true) :
    evV L x % 8380417 = 0 := by
  induction L generalizing x with
  | nil => rfl
  | cons a L ih =>
    simp only [List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at h
    simp only [evV]
    have h1 := ih (fun n => x (n + 1)) h.2
    have h2 : a * x 0 % 8380417 = 0 := by rw [Int.mul_emod, h.1, Int.zero_mul, Int.zero_emod]
    omega

/-! ## Expressions linear modulo q -/

inductive LE where
  | var (n : Nat)
  | lit (c : Int)
  | add (a b : LE)
  | sub (a b : LE)
  | mulc (c : Int) (a : LE)
  | res (r s : Nat) (a b : LE)

def LE.eval (x : Nat → Int) : LE → Int
  | .var n => x n
  | .lit c => c
  | .add a b => a.eval x + b.eval x
  | .sub a b => a.eval x - b.eval x
  | .mulc c a => c * a.eval x
  | .res r s a b => (MLDSA.KS.Inv.res r s (a.eval x) (b.eval x) : Int)

def LE.lin : LE → List Int
  | .var n => unitV 64 n
  | .lit _ => []
  | .add a b => vadd a.lin b.lin
  | .sub a b => vadd a.lin (vscale (-1) b.lin)
  | .mulc c a => vscale c a.lin
  | .res r s a b => vadd (vscale r a.lin) (vscale s b.lin)

def LE.cst : LE → Int
  | .var _ => 0
  | .lit c => c
  | .add a b => a.cst + b.cst
  | .sub a b => a.cst - b.cst
  | .mulc c a => c * a.cst
  | .res r s a b => r * a.cst + s * b.cst

def LE.ok : LE → Bool
  | .var n => decide (n < 64)
  | .lit _ => true
  | .add a b => a.ok && b.ok
  | .sub a b => a.ok && b.ok
  | .mulc _ a => a.ok
  | .res _ _ a b => a.ok && b.ok

theorem mul_cong (c A B : Int) (h : A % 8380417 = B % 8380417) : c * A % 8380417 = c * B % 8380417 := by
  rw [Int.mul_emod, h, ← Int.mul_emod]

theorem res_cast (r s : Nat) (a b : Int) :
    ((MLDSA.KS.Inv.res r s a b : Nat) : Int) = ((r : Int) * a + (s : Int) * b) % 8380417 := by
  unfold MLDSA.KS.Inv.res qI
  exact Int.toNat_of_nonneg (Int.emod_nonneg _ (by decide))

theorem LE.sound (e : LE) (x : Nat → Int) (h : e.ok = true) :
    e.eval x % 8380417 = (evV e.lin x + e.cst) % 8380417 := by
  induction e with
  | var n =>
    simp only [LE.ok, decide_eq_true_eq] at h
    simp only [LE.eval, LE.lin, LE.cst, evV_unit 64 n x h, Int.add_zero]
  | lit c => simp [LE.eval, LE.lin, LE.cst, evV]
  | add a b iha ihb =>
    simp only [LE.ok, Bool.and_eq_true] at h
    have ha := iha h.1; have hb := ihb h.2
    simp only [LE.eval, LE.lin, LE.cst, evV_vadd]
    omega
  | sub a b iha ihb =>
    simp only [LE.ok, Bool.and_eq_true] at h
    have ha := iha h.1; have hb := ihb h.2
    simp only [LE.eval, LE.lin, LE.cst, evV_vadd, evV_vscale]
    omega
  | mulc c a iha =>
    simp only [LE.ok] at h
    have ha := mul_cong c _ _ (iha h)
    simp only [LE.eval, LE.lin, LE.cst, evV_vscale]
    rw [Int.mul_add] at ha
    omega
  | res r s a b iha ihb =>
    simp only [LE.ok, Bool.and_eq_true] at h
    have ha := mul_cong r _ _ (iha h.1)
    have hb := mul_cong s _ _ (ihb h.2)
    rw [Int.mul_add] at ha hb
    simp only [LE.eval, LE.lin, LE.cst, evV_vadd, evV_vscale, res_cast]
    omega

/-! ## The kernel's residues as expressions -/

section
open LE

/-- octV with input k read from variable ix k. -/
def octE (R : Nat → Nat) (ix : Nat → Nat) : Nat → LE
  | 0 => add (add (add (var (ix 7)) (var (ix 6))) (add (var (ix 5)) (add (lit 50282502) (var (ix 4)))))
          (add (add (var (ix 1)) (add (lit 134086672) (var (ix 0)))) (add (var (ix 3)) (var (ix 2))))
  | 1 => add (LE.res (R 3) (R 4) (sub (add (lit 134086672) (var (ix 0))) (var (ix 1))) (sub (var (ix 2)) (var (ix 3))))
          (LE.res (R 7) (R 8) (sub (add (lit 50282502) (var (ix 4))) (var (ix 5))) (sub (var (ix 6)) (var (ix 7))))
  | 2 => LE.res (R 12) (R 11)
          (sub (add (var (ix 1)) (add (lit 134086672) (var (ix 0)))) (add (var (ix 3)) (var (ix 2))))
          (sub (add (var (ix 5)) (add (lit 50282502) (var (ix 4)))) (add (var (ix 7)) (var (ix 6))))
  | 3 => add (LE.res (R 1) (R 2) (sub (add (lit 134086672) (var (ix 0))) (var (ix 1))) (sub (var (ix 2)) (var (ix 3))))
          (LE.res (R 5) (R 6) (sub (add (lit 50282502) (var (ix 4))) (var (ix 5))) (sub (var (ix 6)) (var (ix 7))))
  | 4 => LE.res (R 0) 0
          (sub (add (add (var (ix 1)) (add (lit 134086672) (var (ix 0)))) (add (var (ix 3)) (var (ix 2))))
            (add (add (var (ix 7)) (var (ix 6))) (add (var (ix 5)) (add (lit 50282502) (var (ix 4))))))
          (lit 0)
  | 5 => LE.res (R 0) 0
          (sub (LE.res (R 3) (R 4) (sub (add (lit 134086672) (var (ix 0))) (var (ix 1))) (sub (var (ix 2)) (var (ix 3))))
            (sub (LE.res (R 7) (R 8) (sub (add (lit 50282502) (var (ix 4))) (var (ix 5))) (sub (var (ix 6)) (var (ix 7))))
              (lit 50282502)))
          (lit 0)
  | 6 => LE.res (R 9) (R 10)
          (sub (add (var (ix 1)) (add (lit 134086672) (var (ix 0)))) (add (var (ix 3)) (var (ix 2))))
          (sub (add (var (ix 5)) (add (lit 50282502) (var (ix 4)))) (add (var (ix 7)) (var (ix 6))))
  | 7 => LE.res (R 0) 0
          (sub (LE.res (R 1) (R 2) (sub (add (lit 134086672) (var (ix 0))) (var (ix 1))) (sub (var (ix 2)) (var (ix 3))))
            (sub (LE.res (R 5) (R 6) (sub (add (lit 50282502) (var (ix 4))) (var (ix 5))) (sub (var (ix 6)) (var (ix 7))))
              (lit 50282502)))
          (lit 0)
  | _ => lit 0

theorem octE_eval (R : Nat → Nat) (ix : Nat → Nat) (x : Nat → Int) (k : Nat) :
    (octE R ix k).eval x = octV R (fun i => x (ix i)) k := by
  match k with
  | 0 => rfl
  | 1 => rfl
  | 2 => rfl
  | 3 => rfl
  | 4 => rfl
  | 5 => rfl
  | 6 => rfl
  | 7 => rfl
  | _ + 8 => rfl

/-- Roots of block j. -/
def blkR : Nat → Nat → Nat
  | 0 => rb0 blk10Rf
  | 1 => blk10Rf
  | j + 2 => octRf (5 - j)

def blkE (j c : Nat) : LE := octE (blkR j) (fun k => 8 * j + k) c

theorem uu_eval (y : Nat → Nat → Nat) (j c l : Nat) :
    uu y j c l = (blkE j c).eval (fun n => (y n l : Int)) := by
  unfold blkE
  rw [octE_eval]
  match j with
  | 0 =>
    show octV (rb0 blk10Rf) (laneIn y l) c = _
    congr 1; funext i; simp [laneIn]
  | 1 =>
    show octV blk10Rf (laneIn (x1 y) l) c = _
    congr 1; funext i; simp [laneIn, x1, Nat.add_comm]
  | j + 2 => rfl

def colE (c j : Nat) : LE := sub (blkE j c) (lit (off c))

def operandsE (o : Phase.Out) (v : Nat → LE) : LE × LE × LE × LE :=
  let s0 := add (add (v 0) (lit 0)) (v 1)
  let s1 := add (v 2) (v 3)
  let s2 := add (v 4) (v 5)
  let s3 := add (v 6) (v 7)
  match o with
  | .o0 => (sub (add (add s0 s1) (add s2 s3)) (lit 0), lit 0, lit 0, lit 0)
  | .o4 => (sub (add s0 s1) (add s2 s3), lit 0, lit 0, lit 0)
  | .o2 | .o6 => (sub s0 s1, sub s2 s3, lit 0, lit 0)
  | _ => (sub (add (v 0) (lit 0)) (v 1), sub (v 2) (v 3), sub (v 4) (v 5), sub (v 6) (v 7))

def dotE (w : Phase.Four) (t : LE × LE × LE × LE) : LE :=
  add (add (add (mulc w.1 t.1) (mulc w.2.1 t.2.1)) (mulc w.2.2.1 t.2.2.1)) (mulc w.2.2.2 t.2.2.2)

/-- Residue of word (c, j) of a lane, before reduction. -/
def sE (c j : Nat) : LE := dotE (Phase.inverse (outOf j)) (operandsE (outOf j) (colE c))

end

def evalF (x : Nat → Int) (t : LE × LE × LE × LE) : Phase.Four :=
  (t.1.eval x, t.2.1.eval x, t.2.2.1.eval x, t.2.2.2.eval x)

theorem operandsE_eval (o : Phase.Out) (v : Nat → LE) (x : Nat → Int) :
    evalF x (operandsE o v) = Phase.operands o (fun j : Fin 8 => (v j).eval x) 0 := by
  cases o <;> rfl

theorem sE_eval (y : Nat → Nat → Nat) (c j l : Nat) :
    (sE c j).eval (fun n => (y n l : Int)) =
      Phase.dot (Phase.inverse (outOf j)) (Phase.operands (outOf j) (colV (uu y) c l) 0) := by
  have e : (sE c j).eval (fun n => (y n l : Int)) =
      Phase.dot (Phase.inverse (outOf j)) (evalF (fun n => (y n l : Int)) (operandsE (outOf j) (colE c))) := rfl
  rw [e, operandsE_eval]
  congr 2
  funext jj
  simp only [colE, LE.eval, colV, uu_eval]

/-! ## The model's six last stages in closed form -/

/-- The butterfly of stage s that touches position k. -/
def bflyOf (s k : Nat) : Butterfly :=
  let h := 2 ^ s
  let w := q - zeta (2 * 2 ^ (7 - s) - 1 - k / (2 * h))
  if k % (2 * h) < h then ⟨k, k + h, w, true⟩ else ⟨k - h, k, w, true⟩

def stageOK (s : Nat) : Bool := (List.range 256).all fun k =>
  decide (bflyOf s k ∈ stageList s) && (bflyOf s k).i % 4 == k % 4 && (bflyOf s k).j % 4 == k % 4

def stageF (s : Nat) (f : Nat → Int) (k : Nat) : Int :=
  if k < 256 then
    if k % (2 * 2 ^ s) < 2 ^ s then f (bflyOf s k).i + f (bflyOf s k).j
    else (f (bflyOf s k).i - f (bflyOf s k).j) * ((bflyOf s k).twiddle : Int)
  else 0

def compF (f : Nat → Int) : Nat → Int :=
  stageF 7 (stageF 6 (stageF 5 (stageF 4 (stageF 3 (stageF 2 f)))))

/-! Linear forms of the stages. Position k carries the inputs of its class k % 4. -/

def ctx (X : Nat → Int) (k : Nat) : Nat → Int := fun n => X (4 * n + k % 4)

def stageL (s : Nat) (F : Nat → List Int) (k : Nat) : List Int :=
  if k < 256 then
    if k % (2 * 2 ^ s) < 2 ^ s then vadd (F (bflyOf s k).i) (F (bflyOf s k).j)
    else vscale ((bflyOf s k).twiddle : Int) (vadd (F (bflyOf s k).i) (vscale (-1) (F (bflyOf s k).j)))
  else []

def compL (F : Nat → List Int) : Nat → List Int :=
  stageL 7 (stageL 6 (stageL 5 (stageL 4 (stageL 3 (stageL 2 F)))))

def F0 (k : Nat) : List Int := if k < 256 then unitV 64 (k / 4) else []


/-! ## The comparison -/

def chkK (k : Nat) : Bool :=
  let e := sE (k % 32 / 4) (k / 32)
  e.ok && decide (e.cst % 8380417 = 0) &&
    (vadd e.lin (vscale (-8347681) (compL F0 k))).all (fun a => decide (a % 8380417 = 0))

def chkRange (a b : Nat) : Bool := (List.range b).all fun i => chkK (a + i)

/-- Row positions from the lanes of the 64 row words. -/
def oOf (y : Nat → Nat → Nat) (m : Nat) : Nat := y (m / 4) (rho (m % 4))

/-- The model's inverse output for that row (before scaling by 256⁻¹). -/
def vOf (y : Nat → Nat → Nat) : Array Nat := toCoeffs (nttRead (restList.foldl lazyStep (start (oOf y))))

end MLDSA.KS.Inv
