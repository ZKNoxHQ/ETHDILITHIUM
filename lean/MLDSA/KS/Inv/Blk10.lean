/- SPDX-License-Identifier: MIT
   Blocks 1 and 0 of the inverse kernel: two octets whose outputs stay
   partly on the stack. -/
import MLDSA.KS.Inv.Octet

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-- Lane l of output slot k of the octet with roots R on inputs x. -/
def ow (R : Nat → Nat) (x : Nat → Nat → Nat) (k : Nat) (l : Nat) : Int := octV R (laneIn x l) k

/-- Roots of block 0 follow those of block 1 in the constant list of the segment. -/
def rb0 (R : Nat → Nat) (i : Nat) : Nat := R (i + 13)

/-- Inputs of block 1. -/
def x1 (x : Nat → Nat → Nat) (k l : Nat) : Nat := x (k + 8) l

/-- Stack after blocks 1 and 0, top first. Slot 4 of the two blocks is
    already combined by the first butterfly of the next layer. -/
def blk10Stack (R : Nat → Nat) (x : Nat → Nat → Nat) : List Nat :=
  [W4 (fun l => ow (rb0 R) x 4 l + ow R (x1 x) 4 l), W4 (fun l => ow (rb0 R) x 4 l - ow R (x1 x) 4 l),
   W4 (ow (rb0 R) x 0), W4 (ow (rb0 R) x 5), W4 (ow (rb0 R) x 7), W4 (ow (rb0 R) x 3),
   W4 (ow (rb0 R) x 6), W4 (ow (rb0 R) x 1), W4 (ow (rb0 R) x 2), W4 (ow R (x1 x) 2), 0,
   W4 (ow R (x1 x) 0), W4 (ow R (x1 x) 4)]

/-- Slots 7, 3, 5, 1 and 6 of block 1 go to memory. -/
def blk10Stores (R : Nat → Nat) (x : Nat → Nat → Nat) : List (Nat × Nat) :=
  [7, 3, 5, 1, 6].map fun k => (280 + 32*k, W4 (ow R (x1 x) k))

set_option maxRecDepth 100000 in
set_option maxHeartbeats 8000000 in
theorem blk10_spec (cd : Nat → UInt8) (m : Nat → Nat) (K R : Nat → Nat) (x : Nat → Nat → Nat)
    (hK : ∀ i, i < 26 → K i = factor (R i)) (hR : ∀ i, i < 26 → R i < 8380417) (hx : ∀ k l, x k l < 8380417)
    (hin : ∀ k, k < 16 → cdword cd (24 + 32*k) = pk (x k 0) (x k 1) (x k 2) (x k 3)) :
    blk10Out cd m K L16 MX L6 LO HI SC = (blk10Stack R x, mstoreAll m (blk10Stores R x)) := by
  have i (k : Nat) (hk : k < 16) := in_ipk cd _ _ _ _ _ (hin k hk) (hx k 0) (hx k 1) (hx k 2) (hx k 3)
  have i0 : cdword cd 24 = _ := i 0 (by decide)
  have i1 : cdword cd 56 = _ := i 1 (by decide)
  have i2 : cdword cd 88 = _ := i 2 (by decide)
  have i3 : cdword cd 120 = _ := i 3 (by decide)
  have i4 : cdword cd 152 = _ := i 4 (by decide)
  have i5 : cdword cd 184 = _ := i 5 (by decide)
  have i6 : cdword cd 216 = _ := i 6 (by decide)
  have i7 : cdword cd 248 = _ := i 7 (by decide)
  have i8 : cdword cd 280 = _ := i 8 (by decide)
  have i9 : cdword cd 312 = _ := i 9 (by decide)
  have i10 : cdword cd 344 = _ := i 10 (by decide)
  have i11 : cdword cd 376 = _ := i 11 (by decide)
  have i12 : cdword cd 408 = _ := i 12 (by decide)
  have i13 : cdword cd 440 = _ := i 13 (by decide)
  have i14 : cdword cd 472 = _ := i 14 (by decide)
  have i15 : cdword cd 504 = _ := i 15 (by decide)
  have r0 := hR 0 (by decide); have r1 := hR 1 (by decide); have r2 := hR 2 (by decide); have r3 := hR 3 (by decide); have r4 := hR 4 (by decide)
  have r5 := hR 5 (by decide); have r6 := hR 6 (by decide); have r7 := hR 7 (by decide); have r8 := hR 8 (by decide); have r9 := hR 9 (by decide)
  have r10 := hR 10 (by decide); have r11 := hR 11 (by decide); have r12 := hR 12 (by decide); have r13 := hR 13 (by decide); have r14 := hR 14 (by decide)
  have r15 := hR 15 (by decide); have r16 := hR 16 (by decide); have r17 := hR 17 (by decide); have r18 := hR 18 (by decide); have r19 := hR 19 (by decide)
  have r20 := hR 20 (by decide); have r21 := hR 21 (by decide); have r22 := hR 22 (by decide); have r23 := hR 23 (by decide); have r24 := hR 24 (by decide)
  have r25 := hR 25 (by decide)
  have bx (k l : Nat) := hx k l
  have x00 := hx 0 0; have x01 := hx 0 1; have x02 := hx 0 2; have x03 := hx 0 3
  have x10 := hx 1 0; have x11 := hx 1 1; have x12 := hx 1 2; have x13 := hx 1 3
  have x20 := hx 2 0; have x21 := hx 2 1; have x22 := hx 2 2; have x23 := hx 2 3
  have x30 := hx 3 0; have x31 := hx 3 1; have x32 := hx 3 2; have x33 := hx 3 3
  have x40 := hx 4 0; have x41 := hx 4 1; have x42 := hx 4 2; have x43 := hx 4 3
  have x50 := hx 5 0; have x51 := hx 5 1; have x52 := hx 5 2; have x53 := hx 5 3
  have x60 := hx 6 0; have x61 := hx 6 1; have x62 := hx 6 2; have x63 := hx 6 3
  have x70 := hx 7 0; have x71 := hx 7 1; have x72 := hx 7 2; have x73 := hx 7 3
  have x80 := hx 8 0; have x81 := hx 8 1; have x82 := hx 8 2; have x83 := hx 8 3
  have x90 := hx 9 0; have x91 := hx 9 1; have x92 := hx 9 2; have x93 := hx 9 3
  have xa0 := hx 10 0; have xa1 := hx 10 1; have xa2 := hx 10 2; have xa3 := hx 10 3
  have xb0 := hx 11 0; have xb1 := hx 11 1; have xb2 := hx 11 2; have xb3 := hx 11 3
  have xc0 := hx 12 0; have xc1 := hx 12 1; have xc2 := hx 12 2; have xc3 := hx 12 3
  have xd0 := hx 13 0; have xd1 := hx 13 1; have xd2 := hx 13 2; have xd3 := hx 13 3
  have xe0 := hx 14 0; have xe1 := hx 14 1; have xe2 := hx 14 2; have xe3 := hx 14 3
  have xf0 := hx 15 0; have xf1 := hx 15 1; have xf2 := hx 15 2; have xf3 := hx 15 3
  have k0 := hK 0 (by decide)
  have k1 := hK 1 (by decide)
  have k2 := hK 2 (by decide)
  have k3 := hK 3 (by decide)
  have k4 := hK 4 (by decide)
  have k5 := hK 5 (by decide)
  have k6 := hK 6 (by decide)
  have k7 := hK 7 (by decide)
  have k8 := hK 8 (by decide)
  have k9 := hK 9 (by decide)
  have k10 := hK 10 (by decide)
  have k11 := hK 11 (by decide)
  have k12 := hK 12 (by decide)
  have k13 := hK 13 (by decide)
  have k14 := hK 14 (by decide)
  have k15 := hK 15 (by decide)
  have k16 := hK 16 (by decide)
  have k17 := hK 17 (by decide)
  have k18 := hK 18 (by decide)
  have k19 := hK 19 (by decide)
  have k20 := hK 20 (by decide)
  have k21 := hK 21 (by decide)
  have k22 := hK 22 (by decide)
  have k23 := hK 23 (by decide)
  have k24 := hK 24 (by decide)
  have k25 := hK 25 (by decide)
  unfold blk10Out
  simp only [i0, i1, i2, i3, i4, i5, i6, i7, i8, i9, i10, i11, i12, i13, i14, i15, k0, k1, k2, k3, k4, k5, k6, k7, k8, k9, k10, k11, k12, k13, k14, k15, k16, k17, k18, k19, k20, k21, k22, k23, k24, k25, L16_ipk, L6_ipk,
    ipk_wadd, ipk_wsub, ipk_wmul, ipk_wmul', wand_HI, wand_LO, wmulmod_SC, rec_fold]
  simp (disch := ((try simp only [SP, res, qI]); omega)) only [rec_swap, rec_ipk, rec_one, pk_res, ipk_wadd,
    ipk_wsub, ipk_wmul, ipk_wmul', rec_fold]
  rfl

end MLDSA.KS.Inv
