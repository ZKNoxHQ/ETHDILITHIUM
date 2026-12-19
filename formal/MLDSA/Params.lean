/- SPDX-License-Identifier: MIT
   ML-DSA parameters for the external pure mode of Noble 0.5.4. -/
import Std

namespace MLDSA

inductive Level where
  | l44 | l65 | l87
deriving DecidableEq, Repr, Inhabited

def q : Nat := 8380417

namespace Level
def k : Level → Nat | .l44 => 4 | .l65 => 6 | .l87 => 8
def l : Level → Nat | .l44 => 4 | .l65 => 5 | .l87 => 7
def tau : Level → Nat | .l44 => 39 | .l65 => 49 | .l87 => 60
def omega : Level → Nat | .l44 => 80 | .l65 => 55 | .l87 => 75
def beta : Level → Nat | .l44 => 78 | .l65 => 196 | .l87 => 120
def gamma1 : Level → Nat | .l44 => 131072 | _ => 524288
def gamma2 : Level → Nat | .l44 => 95232 | _ => 261888
def m : Level → Nat | .l44 => 44 | _ => 16
def ct : Level → Nat | .l44 => 32 | .l65 => 48 | .l87 => 64
def zBits : Level → Nat | .l44 => 18 | _ => 20
def wBits : Level → Nat | .l44 => 6 | _ => 4
def sigBytes (p : Level) := p.ct + p.l * 32 * p.zBits + p.omega + p.k
def pkBytes (p : Level) := 32 + 320 * p.k
def blobBytes (p : Level) := 1056 * p.k * (p.l + 1) + 96

theorem widths (p : Level) :
    2^p.zBits = 2*p.gamma1 ∧ 2*p.gamma2*p.m = q-1 ∧
    p.l ≤ 7 ∧ p.m ≤ 2^p.wBits ∧ p.tau ≤ 64 := by
  cases p <;> decide

end Level
end MLDSA
