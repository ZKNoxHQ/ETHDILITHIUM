/- SPDX-License-Identifier: MIT
   Octets of blocks 7..2: three inverse layers on eight words, lane by lane. -/
import MLDSA.KS.Inv.Lanes
import MLDSA.KS.Inv.Exec

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

def L16 : Nat := pk 134086672 134086672 134086672 134086672
def L6 : Nat := pk 50282502 50282502 50282502 50282502

theorem L16_ipk : L16 = ipk 134086672 134086672 134086672 134086672 := pk_ipk _ _ _ _ (by decide) (by decide) (by decide) (by decide)
theorem L6_ipk : L6 = ipk 50282502 50282502 50282502 50282502 := pk_ipk _ _ _ _ (by decide) (by decide) (by decide) (by decide)

theorem in_ipk (cd : Nat → UInt8) (a : Nat) (x0 x1 x2 x3 : Nat) (h : cdword cd a = pk x0 x1 x2 x3)
    (h0 : x0 < 8380417) (h1 : x1 < 8380417) (h2 : x2 < 8380417) (h3 : x3 < 8380417) :
    cdword cd a = ipk x0 x1 x2 x3 := by
  rw [h]; exact pk_ipk _ _ _ _ (by omega) (by omega) (by omega) (by omega)

/-- Output of an octet in memory slot k (offset 32k), one lane, from the
    eight input lanes v and the thirteen roots R. -/
def octV (R : Nat → Nat) (v : Nat → Int) : Nat → Int
  | 0 => v 7 + v 6 + (v 5 + (50282502 + v 4)) + (v 1 + (134086672 + v 0) + (v 3 + v 2))
  | 1 => (res (R 3) (R 4) (134086672 + v 0 - v 1) (v 2 - v 3) : Int) +
          (res (R 7) (R 8) (50282502 + v 4 - v 5) (v 6 - v 7) : Int)
  | 2 => res (R 12) (R 11) (v 1 + (134086672 + v 0) - (v 3 + v 2)) (v 5 + (50282502 + v 4) - (v 7 + v 6))
  | 3 => (res (R 1) (R 2) (134086672 + v 0 - v 1) (v 2 - v 3) : Int) +
          (res (R 5) (R 6) (50282502 + v 4 - v 5) (v 6 - v 7) : Int)
  | 4 => res (R 0) 0 (v 1 + (134086672 + v 0) + (v 3 + v 2) - (v 7 + v 6 + (v 5 + (50282502 + v 4)))) 0
  | 5 => res (R 0) 0 ((res (R 3) (R 4) (134086672 + v 0 - v 1) (v 2 - v 3) : Int) -
          ((res (R 7) (R 8) (50282502 + v 4 - v 5) (v 6 - v 7) : Int) - 50282502)) 0
  | 6 => res (R 9) (R 10) (v 1 + (134086672 + v 0) - (v 3 + v 2)) (v 5 + (50282502 + v 4) - (v 7 + v 6))
  | 7 => res (R 0) 0 ((res (R 1) (R 2) (134086672 + v 0 - v 1) (v 2 - v 3) : Int) -
          ((res (R 5) (R 6) (50282502 + v 4 - v 5) (v 6 - v 7) : Int) - 50282502)) 0
  | _ => 0

/-- Lane l of the eight input words. -/
def laneIn (x : Nat → Nat → Nat) (l : Nat) : Nat → Int := fun k => (x k l : Int)

/-- Output word of slot k. -/
def octW (R : Nat → Nat) (x : Nat → Nat → Nat) (k : Nat) : Nat :=
  ipk (octV R (laneIn x 0) k) (octV R (laneIn x 1) k) (octV R (laneIn x 2) k) (octV R (laneIn x 3) k)

/-- The eight stores of an octet, in program order. -/
def octOut (b : Nat) (R : Nat → Nat) (x : Nat → Nat → Nat) : List (Nat × Nat) :=
  [7, 3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)

set_option maxRecDepth 100000 in
set_option maxHeartbeats 4000000 in
theorem oct_spec (cd : Nat → UInt8) (b : Nat) (K R : Nat → Nat) (x : Nat → Nat → Nat)
    (hK : ∀ i, i < 13 → K i = factor (R i)) (hR : ∀ i, i < 13 → R i < 8380417) (hx : ∀ k l, x k l < 8380417)
    (hin : ∀ k, k < 8 → cdword cd (b + 32*k) = pk (x k 0) (x k 1) (x k 2) (x k 3)) :
    octStores cd b K L16 MX L6 LO HI SC = octOut b R x := by
  have i (k : Nat) (hk : k < 8) := in_ipk cd _ _ _ _ _ (hin k hk) (hx k 0) (hx k 1) (hx k 2) (hx k 3)
  have i0 : cdword cd (b + 0) = _ := i 0 (by decide)
  have i1 : cdword cd (b + 32) = _ := i 1 (by decide)
  have i2 : cdword cd (b + 64) = _ := i 2 (by decide)
  have i3 : cdword cd (b + 96) = _ := i 3 (by decide)
  have i4 : cdword cd (b + 128) = _ := i 4 (by decide)
  have i5 : cdword cd (b + 160) = _ := i 5 (by decide)
  have i6 : cdword cd (b + 192) = _ := i 6 (by decide)
  have i7 : cdword cd (b + 224) = _ := i 7 (by decide)
  have r0 := hR 0 (by decide); have r1 := hR 1 (by decide); have r2 := hR 2 (by decide); have r3 := hR 3 (by decide); have r4 := hR 4 (by decide)
  have r5 := hR 5 (by decide); have r6 := hR 6 (by decide); have r7 := hR 7 (by decide); have r8 := hR 8 (by decide); have r9 := hR 9 (by decide)
  have r10 := hR 10 (by decide); have r11 := hR 11 (by decide); have r12 := hR 12 (by decide)
  have x00 := hx 0 0; have x01 := hx 0 1; have x02 := hx 0 2; have x03 := hx 0 3
  have x10 := hx 1 0; have x11 := hx 1 1; have x12 := hx 1 2; have x13 := hx 1 3
  have x20 := hx 2 0; have x21 := hx 2 1; have x22 := hx 2 2; have x23 := hx 2 3
  have x30 := hx 3 0; have x31 := hx 3 1; have x32 := hx 3 2; have x33 := hx 3 3
  have x40 := hx 4 0; have x41 := hx 4 1; have x42 := hx 4 2; have x43 := hx 4 3
  have x50 := hx 5 0; have x51 := hx 5 1; have x52 := hx 5 2; have x53 := hx 5 3
  have x60 := hx 6 0; have x61 := hx 6 1; have x62 := hx 6 2; have x63 := hx 6 3
  have x70 := hx 7 0; have x71 := hx 7 1; have x72 := hx 7 2; have x73 := hx 7 3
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
  unfold octStores
  dsimp only
  simp only [i0, i1, i2, i3, i4, i5, i6, i7, k0, k1, k2, k3, k4, k5, k6, k7, k8, k9, k10, k11, k12, L16_ipk, L6_ipk, ipk_wadd, ipk_wsub, ipk_wmul, ipk_wmul', rec_fold]
  simp (disch := ((try simp only [SP, res, qI]); omega)) only [rec_swap, rec_ipk, rec_one, pk_res, ipk_wadd, ipk_wsub, ipk_wmul, ipk_wmul', rec_fold]
  rfl

end MLDSA.KS.Inv
