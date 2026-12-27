/- SPDX-License-Identifier: MIT
   Non-vacuity of the hypothesis structures introduced by L5f.

   - `codeOf`: a code given by disjoint regions; `codeOf_at` places each region.
   - code44_nonvacuous: one environment whose code holds the host of DFQ44X2 (`HostCode`, its
     immutables and 20 regions), the challenge stage (`RecCode44`, with its two filter loops
     `LoopAt44`), the glue and the inverse kernel of the tail at 13267 / 13636 with their jump
     destinations: the code fields of `HostEnv44` hold together.
   - kernelCode44_nonvacuous: `KernelCode44` holds for the runtime frame of L5c.
   - b1_ok / b2_ok (Stage44) are instances of `BOKc`; `xof44_fips` (Nist44) is an instance of `XofOf44`. -/
import L5f.Nist44
import L5c.Witness44

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.R44 (RecCode44 recA recT recB recC recJD loop1_44 loop2_44 LoopAt44 B1 B2)

/-- A code made of regions: the first region that contains the pc gives the byte. -/
def codeOf : List (Nat × List Nat) → Nat → Nat
  | [], _ => 0
  | (b, L) :: rs, x => if b ≤ x ∧ x < b + L.length then L.getD (x - b) 0 else codeOf rs x

/-- Two regions do not overlap. -/
def Disj (p q : Nat × List Nat) : Prop := p.1 + p.2.length ≤ q.1 ∨ q.1 + q.2.length ≤ p.1

instance (p q : Nat × List Nat) : Decidable (Disj p q) := by unfold Disj; infer_instance

theorem codeOf_at : ∀ (rs : List (Nat × List Nat)) (k b : Nat) (L : List Nat), rs[k]? = some (b, L) →
    rs.Pairwise Disj → CodeAt (codeOf rs) b L := by
  intro rs
  induction rs with
  | nil => intro k b L h; simp at h
  | cons p rs ih =>
    intro k b L h hp
    obtain ⟨b0, L0⟩ := p
    rw [List.pairwise_cons] at hp
    cases k with
    | zero =>
      simp only [List.getElem?_cons_zero, Option.some.injEq, Prod.mk.injEq] at h
      obtain ⟨rfl, rfl⟩ := h
      intro i hi
      unfold codeOf
      rw [if_pos (by omega), show b0 + i - b0 = i by omega]
    | succ k =>
      simp only [List.getElem?_cons_succ] at h
      have hm : (b, L) ∈ rs := List.mem_of_getElem? h
      have hd := hp.1 (b, L) hm
      unfold Disj at hd
      simp only at hd
      intro i hi
      unfold codeOf
      rw [if_neg (by omega)]
      exact ih k b L h hp.2 i hi

def p32 (v : Nat) : List Nat := (assemble [Op.push 32 v]).map UInt8.toNat

/-- The regions of DFQ44X2 that L5f and L5c read, with immutables impl = 0, helper = 1, hash = 2, fw = 3
    and the terminal T = 4. -/
def regs44 : List (Nat × List Nat) :=
  [(0, p32 0), (33, hA), (85, hK), (152, p32 1), (185, hL), (283, hH), (448, p32 2), (481, p32 1), (514, hI),
   (515, hJ), (593, hM), (672, hB), (766, p32 2), (799, p32 1), (832, hC), (833, hD), (13267, L5b.glueB44),
   (13636, L5b.invCode44 3328), (21381, hE), (21751, p32 3), (21784, hT), (21785, p32 1), (21818, hF),
   (21885, hN), (22040, recA), (22146, p32 4), (22179, recT), (22197, hR), (22223, recB), (22632, hO),
   (22668, hG), (22715, hP), (22799, recC), (23207, hS), (23765, hQ)]

set_option maxRecDepth 100000 in
theorem regs44_disj : regs44.Pairwise Disj := by decide +kernel

def env44C : Env3 where
  toEnv := { code := codeOf regs44, jd := fun _ => true, cd := fun _ => 0, gas := 0, call := fun _ _ => none }
  cdsize := 0
  self := 0

theorem at44 (k b : Nat) (L : List Nat) (h : regs44[k]? = some (b, L)) : CodeAt env44C.toEnv.code b L :=
  codeOf_at regs44 k b L h regs44_disj

/-- The code fields of `HostEnv44` hold together in one environment. -/
theorem code44_nonvacuous :
    HostCode env44C 0 1 2 3 ∧ RecCode44 env44C 4 ∧ CodeAt env44C.toEnv.code 13267 L5b.glueB44 ∧
      CodeAt env44C.toEnv.code 13636 (L5b.invCode44 3328) ∧
      (∀ t ∈ ([13399, 13452, 13505, 13558, 13612, 13636] : List Nat), env44C.toEnv.jd t = true) ∧
      LoopAt44 env44C B1 22803 ∧ LoopAt44 env44C B2 23010 := by
  have R : RecCode44 env44C 4 :=
    ⟨at44 24 _ _ rfl, at44 25 _ _ rfl, at44 26 _ _ rfl, at44 28 _ _ rfl, at44 32 _ _ rfl, fun _ _ => rfl, rfl⟩
  refine ⟨⟨by decide, by decide, by decide, by decide, at44 0 _ _ rfl, at44 3 _ _ rfl, at44 6 _ _ rfl,
    at44 7 _ _ rfl, at44 12 _ _ rfl, at44 13 _ _ rfl, at44 19 _ _ rfl, at44 21 _ _ rfl, at44 1 _ _ rfl,
    at44 2 _ _ rfl, at44 4 _ _ rfl, at44 5 _ _ rfl, at44 8 _ _ rfl, at44 9 _ _ rfl, at44 10 _ _ rfl,
    at44 11 _ _ rfl, at44 14 _ _ rfl, at44 15 _ _ rfl, at44 18 _ _ rfl, at44 20 _ _ rfl, at44 22 _ _ rfl,
    at44 23 _ _ rfl, at44 29 _ _ rfl, at44 30 _ _ rfl, at44 31 _ _ rfl, at44 27 _ _ rfl, at44 33 _ _ rfl,
    at44 34 _ _ rfl, fun _ _ => rfl, rfl, rfl⟩, R, at44 16 _ _ rfl, at44 17 _ _ rfl, fun _ _ => rfl,
    loop1_44 _ _ R, loop2_44 _ _ R⟩

/-- `KernelCode44` holds for the runtime frame of L5c (`env3Rt44`). -/
theorem kernelCode44_nonvacuous (s : Nat) (hs : s < 2^256) : KernelCode44 (L5c.env3Rt44 s) :=
  ⟨(L5c.disp44_kern44_nonvacuous s hs).1, (L5c.disp44_kern44_nonvacuous s hs).2, rfl, rfl, fun _ _ => rfl⟩

end MLDSA.KS.H44
