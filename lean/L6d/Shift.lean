/- SPDX-License-Identifier: MIT
   L6d: the calldata of `verify` seen from its wire key (`shift64`, the key at 132 instead of 68): the
   objects of L6c (groups, words of polynomials, pointers of the loop over A) at an offset of 64. -/
import L6c.Final44
import L6c.Final65
import L6c.Final87
import MLDSA.KS.Wire.Verify44

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L6d
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L6c

theorem cdword_shift (cd : Nat → UInt8) (a : Nat) : cdword (shift64 cd) a = cdword cd (a + 64) := by
  unfold cdword
  rw [wordAt_eq, wordAt_eq]
  unfold wordN
  congr 1
  funext acc i
  show acc * 256 + (cd (a + i + 64)).toNat = acc * 256 + (cd (a + 64 + i)).toNat
  rw [Nat.add_right_comm]

theorem grp_shift (cd : Nat → UInt8) (a : Nat) : Wire.grp (shift64 cd) a = Wire.grp cd (a + 64) := by
  unfold Wire.grp; rw [cdword_shift]

theorem grpsL_shift (cd : Nat → UInt8) : ∀ (r p : Nat), grpsL (shift64 cd) p r = grpsL cd (p + 64) r := by
  intro r
  induction r with
  | zero => intro p; rfl
  | succ r ih =>
    intro p
    show Wire.grp (shift64 cd) p :: grpsL (shift64 cd) (p + 23) r = Wire.grp cd (p + 64) :: grpsL cd (p + 64 + 23) r
    rw [grp_shift, ih, Nat.add_right_comm]

theorem polyWords_shift (cd : Nat → UInt8) (p : Nat) : polyWords (shift64 cd) p = polyWords cd (p + 64) := by
  unfold polyWords
  have h : ∀ j ∈ List.range 32, Wire.grp (shift64 cd) (p + 23 * j) = Wire.grp cd (p + 64 + 23 * j) := by
    intro j _
    rw [grp_shift, Nat.add_right_comm]
  rw [List.map_congr_left h]

theorem dWords_shift (Acc : List Nat) (cd : Nat → UInt8) (p : Nat) :
    dWords Acc (shift64 cd) p = dWords Acc cd (p + 64) := by
  unfold dWords; rw [grpsL_shift]

theorem polyW_shift (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) (f p : Nat) :
    polyW (shift64 cd) T l bit f p = polyW cd T l bit f (p + 64) := by
  unfold polyW
  rw [polyWords_shift, dWords_shift, show p + 1 + 64 = p + 64 + 1 by omega]
  rfl

theorem nextP_shift (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) (f p : Nat) :
    nextP (shift64 cd) T l bit f p + 64 = nextP cd T l bit f (p + 64) := by
  unfold nextP
  show (if bit f then p + 736 else p + 1 + 23 * (32 - (accOf (lane4St T (lane4 f l)) (cd (p + 64)).toNat).length / 8)) + 64 =
    (if bit f then p + 64 + 736 else p + 64 + 1 + 23 * (32 - (accOf (lane4St T (lane4 f l)) (cd (p + 64)).toNat).length / 8))
  split <;> omega

theorem ptrAt_shift (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) :
    ∀ (j f p : Nat), ptrAt (shift64 cd) T l bit f p j + 64 = ptrAt cd T l bit f (p + 64) j := by
  intro j
  induction j with
  | zero => intro f p; rfl
  | succ j ih =>
    intro f p
    show ptrAt (shift64 cd) T l bit (f + 1) (nextP (shift64 cd) T l bit f p) j + 64 =
      ptrAt cd T l bit (f + 1) (nextP cd T l bit f (p + 64)) j
    rw [ih, nextP_shift]

theorem cdBytes_shift' (cd : Nat → UInt8) (a n : Nat) : cdBytes (shift64 cd) a n = cdBytes cd (a + 64) n :=
  cdBytes_shift cd a n

theorem range_shift (cd : Nat → UInt8) (a b n : Nat) (h : a + 64 = b) :
    ((List.range n).map fun i => (shift64 cd (a + i)).toNat) = (List.range n).map fun i => (cd (b + i)).toNat := by
  apply List.map_congr_left
  intro i _
  show (cd (a + i + 64)).toNat = (cd (b + i)).toNat
  rw [← h, Nat.add_right_comm]

end L6d
