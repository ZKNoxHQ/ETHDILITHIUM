/- SPDX-License-Identifier: MIT
   L16c: the inverse kernel (sring/inv.py `body`) as expressions: the junction words D at ZS + 32 idx (leaves
   `.ld`), L16a's `invN` (twiddle at load, transform, phase, untwist), the extraction (DELTA, HI7, 88 << 8 s,
   FM_s), and the last stage (`last`: UseHint by ((f xor h) + 1) >> 1 mod 44 with the hint mask M = `.inp 1`,
   the three masked products of the packing, the 32 overlapping stores). -/
import L16c.InvT
import L16c.SpecE
set_option autoImplicit false

namespace L16c

/-- Resident i of the tail (HI 0, LOU 1, NP 2, K1 3, K2 4, NPL 5, Z1..Z3 6..8, K3 9, DELTA 10, HI7 11, NIB 12,
    NIBU 13, LSB 14, C40 15, VMASK 16, FM0..FM3 17..20, PM0..PM2 21..23, ACC0..ACC3 24..27). -/
def rv (i : Nat) : Nat := tailRes.getD i 0

/-- Junction word idx of the row, at ZS + 32 idx. -/
def Dld (idx : Nat) : Ex := .ld (ZS + 32 * idx)

open S16a in
def invInE (u n0 : Nat) : Ex :=
  liftedE n0 K3 (LIFT1 * NP) (.mm (Dld (8 * u + n0)) (.k (invTwid u n0)))

def invYE (v : Nat) : Ex := phaseE (zdft8E true (invInE (v % 8)) (v / 8))

def invNE (v : Nat) : Ex := .mm (invYE v) (.k (S16a.UT (v / 8)))

def slotOf (v : Nat) : Nat := SLOTs.getD (v % 4) 0

/-- inv.py `extract`: E_v = FM_s & ((HI7 & (N_v + DELTA)) * (88 << 8 s)), s = SLOT[v mod 4]. -/
def extE (v : Nat) : Ex :=
  .bin 0x16 (.k (rv (17 + slotOf v))) (.bin 0x02 (.k (88 * 2 ^ (8 * slotOf v)))
    (.bin 0x16 (.k (rv 11)) (addE (.k S16a.DELTA) (invNE v))))

/-- inv.py `last`, group g: the 24-bit fields of the four words 4g .. 4g + 3 after UseHint (word V). -/
def grpE (E : Nat → Ex) (M : Ex) (g : Nat) : Ex :=
  let a := addE (E (4 * g)) (E (4 * g + 1))
  let b := addE a (E (4 * g + 2))
  let c := addE b (E (4 * g + 3))
  let G := Ex.bin 0x1c (.k 24) c
  let src := if g = 0 then M else Ex.bin 0x1c (.k (4 * g)) M
  let h0 := Ex.bin 0x16 (.k (rv 12)) src
  let h1 := Ex.bin 0x02 (.k R1c) h0
  let h2 := Ex.bin 0x16 (.k (rv 13)) h1
  let h3 := Ex.bin 0x02 (.k SPREADc) h2
  let H := Ex.bin 0x16 (.k (rv 14)) h3
  let x0 := Ex.bin 0x18 G H
  let X := addE (.k (rv 14)) x0
  let t0 := addE (.k (rv 15)) X
  let t1 := Ex.bin 0x1c (.k 7) t0
  let t2 := Ex.bin 0x16 (.k (rv 14)) t1
  let t3 := Ex.bin 0x02 (.k 88) t2
  let Xc := subE X t3
  let r := fun i => Ex.bin 0x02 (.k (PMULTs.getD i 0)) (Ex.bin 0x16 (.k (rv (21 + i))) Xc)
  Ex.bin 0x16 (.k (rv 16)) (addE (addE (r 0) (r 1)) (r 2))

/-- The word of the pair of groups 2p, 2p + 1. -/
def vpE (E : Nat → Ex) (M : Ex) (p : Nat) : Ex := addE (grpE E M (2 * p)) (Ex.bin 0x1c (.k 24) (grpE E M (2 * p + 1)))

/-- The 32 stores of `last` at OUT = 0, in order: word p shifted left by 168 − 56 k at 48 k + 6 p. -/
def stoE (E : Nat → Ex) (M : Ex) : List (Nat × Ex) := (List.range 4).flatMap fun k => (List.range 8).map fun p =>
  (48 * k + 6 * p, if k < 3 then Ex.bin 0x1b (.k (168 - 56 * k)) (vpE E M p) else vpE E M p)

/-- The stack of the host at s_inv, top first: M, ret, then the residents (ACC0..ACC3 are inputs 100..103). -/
def resEx : List Ex := (List.range 28).map fun i => if i < 24 then Ex.k (rv i) else Ex.inp (100 + i - 24)
def inv0St : List Ex := .inp 1 :: .inp 0 :: resEx.reverse
def invEndSt : List Ex := .inp 0 :: resEx.reverse

def stoEqB : List (Nat × Ex) → List (Nat × Ex) → Bool
  | [], [] => true
  | (a, x) :: l, (b, y) :: r => a == b && eqC x y && stoEqB l r
  | _, _ => false

def invOK : Bool :=
  match symRun ⟨inv0St, []⟩ invProg with
  | some s => listEqC s.st invEndSt && stoEqB s.sto.reverse (stoE extE (.inp 1))
  | none => false

end L16c
