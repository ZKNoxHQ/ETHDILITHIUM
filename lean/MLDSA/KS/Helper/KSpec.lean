/- SPDX-License-Identifier: MIT
   The round of Host/Keccak.lean (`kRound`) bit by bit: bit e of lane l after the round, as
   theta, rho and pi (`kB`), chi and iota (`kO`) on the bits of the lanes before it. -/
import MLDSA.KS.Host.Keccak

namespace MLDSA.KS.Helper
open MLDSA.KS.Host

theorem tb_bv (x : UInt64) (e : Nat) : x.toNat.testBit e = x.toBitVec.getLsbD e := by
  rw [← UInt64.toNat_toBitVec, BitVec.testBit_toNat]

theorem tb_not (x : UInt64) (e : Nat) (he : e < 64) : (~~~x).toNat.testBit e = !x.toNat.testBit e := by
  rw [tb_bv, tb_bv, UInt64.toBitVec_not, BitVec.getLsbD_not]
  simp [he]

theorem tb_not' (x : UInt64) (e : Nat) (he : e < 64) :
    (18446744073709551615 - x.toNat).testBit e = !x.toNat.testBit e := by
  have := tb_not x e he
  rwa [UInt64.toNat_not] at this

theorem tb_rol (x : UInt64) (n : UInt64) (hn : 0 < n.toNat ∧ n.toNat < 64) (e : Nat) (he : e < 64) :
    (kRol x n).toNat.testBit e = x.toNat.testBit ((e + 64 - n.toNat) % 64) := by
  unfold kRol
  have hn0 : (n == 0) = false := by
    cases h : n == 0
    · rfl
    · simp at h; subst h; simp at hn
  rw [hn0, if_neg (by simp)]
  rw [tb_bv, tb_bv, UInt64.toBitVec_or, UInt64.toBitVec_shiftLeft, UInt64.toBitVec_shiftRight, BitVec.getLsbD_or,
    BitVec.shiftLeft_eq', BitVec.ushiftRight_eq', BitVec.getLsbD_shiftLeft, BitVec.getLsbD_ushiftRight]
  have h1 : (n.toBitVec % 64).toNat = n.toNat := by
    rw [BitVec.toNat_umod]; simp; omega
  have h2 : ((64 - n).toBitVec % 64).toNat = 64 - n.toNat := by
    rw [BitVec.toNat_umod, UInt64.toBitVec_sub]
    simp [BitVec.toNat_sub]
    omega
  rw [h1, h2]
  by_cases hlt : e < n.toNat
  · simp [hlt, he]
    congr 1; omega
  · simp [hlt, he]
    rw [BitVec.getLsbD_of_ge x.toBitVec (64 - n.toNat + e) (by omega), Bool.or_false]
    congr 1; omega

theorem tb_rolm (x : UInt64) (n : UInt64) (hn : 0 < n.toNat ∧ n.toNat < 64) (e K : Nat) :
    (kRol x n).toNat.testBit ((e + K) % 64) = x.toNat.testBit (((e + K) % 64 + 64 - n.toNat) % 64) :=
  tb_rol x n hn _ (Nat.mod_lt _ (by decide))

theorem tb_rol0 (x : UInt64) (e : Nat) : (kRol x 0).toNat.testBit e = x.toNat.testBit e := by
  simp [kRol]

/-- Lane j after pi comes from lane `piT[j]`; lane i is rotated by `rhoT[i]`. -/
def piT : List Nat := [0, 6, 12, 18, 24, 3, 9, 10, 16, 22, 1, 7, 13, 19, 20, 4, 5, 11, 17, 23, 2, 8, 14, 15, 21]
def rhoT : List Nat := [0, 1, 62, 28, 27, 36, 44, 6, 55, 20, 3, 10, 43, 25, 39, 41, 45, 15, 21, 8, 18, 2, 61, 56, 14]

/-- Bit k of the parity of column x. -/
def kcol (A : Nat → Nat) (x k : Nat) : Bool :=
  (A x).testBit k ^^ (A (x + 5)).testBit k ^^ (A (x + 10)).testBit k ^^ (A (x + 15)).testBit k ^^ (A (x + 20)).testBit k

/-- Bit e of lane j after theta, rho and pi. -/
def kB (A : Nat → Nat) (j e : Nat) : Bool :=
  let i := piT.getD j 0
  let n := rhoT.getD i 0
  let k := if n = 0 then e else (e + 64 - n) % 64
  ((A i).testBit k ^^ (kcol A ((i % 5 + 4) % 5) k ^^ kcol A ((i % 5 + 1) % 5) ((k + 64 - 1) % 64)))

/-- Bit e of lane l after the round with constant c. -/
def kO (A : Nat → Nat) (c : Nat) (l e : Nat) : Bool :=
  let x := l % 5; let y := l / 5
  (kB A l e ^^ (!kB A ((x + 1) % 5 + 5 * y) e && kB A ((x + 2) % 5 + 5 * y) e)) ^^ (l == 0 && c.testBit e)

set_option maxHeartbeats 4000000 in
theorem kRound_bit0 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[0]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 0 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit1 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[1]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 1 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit2 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[2]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 2 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit3 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[3]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 3 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit4 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[4]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 4 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit5 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[5]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 5 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit6 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[6]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 6 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit7 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[7]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 7 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit8 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[8]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 8 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit9 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[9]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 9 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit10 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[10]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 10 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit11 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[11]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 11 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit12 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[12]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 12 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit13 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[13]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 13 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit14 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[14]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 14 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit15 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[15]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 15 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit16 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[16]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 16 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit17 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[17]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 17 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit18 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[18]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 18 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit19 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[19]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 19 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit20 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[20]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 20 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit21 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[21]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 21 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit22 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[22]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 22 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit23 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[23]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 23 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

set_option maxHeartbeats 4000000 in
theorem kRound_bit24 (a : Array UInt64) (c : UInt64) (e : Nat) (he : e < 64) :
    ((kRound a c)[24]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat 24 e := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho]
  simp [tb_not' _ _ he, tb_rol, he, tb_rolm, tb_rol0]
  simp [kO, kB, kcol, piT, rhoT]

theorem kRound_bit (a : Array UInt64) (c : UInt64) (l e : Nat) (hl : l < 25) (he : e < 64) :
    ((kRound a c)[l]!).toNat.testBit e = kO (fun s => (a[s]!).toNat) c.toNat l e :=
  match l, hl with
  | 0, _ => kRound_bit0 a c e he
  | 1, _ => kRound_bit1 a c e he
  | 2, _ => kRound_bit2 a c e he
  | 3, _ => kRound_bit3 a c e he
  | 4, _ => kRound_bit4 a c e he
  | 5, _ => kRound_bit5 a c e he
  | 6, _ => kRound_bit6 a c e he
  | 7, _ => kRound_bit7 a c e he
  | 8, _ => kRound_bit8 a c e he
  | 9, _ => kRound_bit9 a c e he
  | 10, _ => kRound_bit10 a c e he
  | 11, _ => kRound_bit11 a c e he
  | 12, _ => kRound_bit12 a c e he
  | 13, _ => kRound_bit13 a c e he
  | 14, _ => kRound_bit14 a c e he
  | 15, _ => kRound_bit15 a c e he
  | 16, _ => kRound_bit16 a c e he
  | 17, _ => kRound_bit17 a c e he
  | 18, _ => kRound_bit18 a c e he
  | 19, _ => kRound_bit19 a c e he
  | 20, _ => kRound_bit20 a c e he
  | 21, _ => kRound_bit21 a c e he
  | 22, _ => kRound_bit22 a c e he
  | 23, _ => kRound_bit23 a c e he
  | 24, _ => kRound_bit24 a c e he
  | _ + 25, h => absurd h (by omega)

end MLDSA.KS.Helper
