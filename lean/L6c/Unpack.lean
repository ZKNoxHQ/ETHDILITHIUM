/- SPDX-License-Identifier: MIT
   L6c: unpack23 after derive (1573, 1582): the words of a derived polynomial that its blocks do not fill,
   eight at a time while eight remain (`wU8`), then one at a time (`wU1`). -/
import L6c.Link
import L6c.DPaths
import MLDSA.KS.Wire.Loops

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem wU1_mem_eq (E : Env3) (mem : Nat → Nat) (y0 y1 : Nat) :
    wU1_mem E mem y0 y1 = wordsMem mem y0 [Wire.grp E.toEnv.cd y1] := by
  unfold wU1_mem
  rw [swo_eq, swo_eq, swo_eq, wshr72]
  rfl



/-- The groups from p: r words. -/
def grpsL (cd : Nat → UInt8) : Nat → Nat → List Nat
  | _, 0 => []
  | p, r + 1 => Wire.grp cd p :: grpsL cd (p + 23) r

theorem grpsL_succ (cd : Nat → UInt8) (p r : Nat) :
    grpsL cd p (r + 1) = Wire.grp cd p :: grpsL cd (p + 23) r := rfl

theorem grpsL_zero (cd : Nat → UInt8) (p : Nat) : grpsL cd p 0 = [] := rfl

theorem grpsL_add (cd : Nat → UInt8) : ∀ (p r s : Nat),
    grpsL cd p (r + s) = grpsL cd p r ++ grpsL cd (p + 23 * r) s
  | p, 0, s => by rw [Nat.zero_add, grpsL_zero, List.nil_append, Nat.mul_zero, Nat.add_zero]
  | p, r + 1, s => by
    rw [show r + 1 + s = (r + s) + 1 by omega, grpsL_succ, grpsL_succ, grpsL_add cd (p + 23) r s, List.cons_append,
      show p + 23 + 23 * r = p + 23 * (r + 1) by omega]

theorem grpsL_length (cd : Nat → UInt8) : ∀ (p r : Nat), (grpsL cd p r).length = r
  | _, 0 => rfl
  | p, r + 1 => by rw [grpsL_succ, List.length_cons, grpsL_length cd (p + 23) r]

/-- The single-word loop. -/
theorem u1Loop (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (e : Nat) (S : List Nat) (rds : Nat) (buf : List Nat) (he : e < 2^200) :
    ∀ (r p : Nat) (mem : Nat → Nat), 32 * r ≤ e → p + 23 * r < 2^200 →
      Run E ⟨1582, (e - 32 * r) :: p :: e :: S, mem, rds⟩ buf
        ⟨1582, e :: (p + 23 * r) :: e :: S, wordsMem mem (e - 32 * r) (grpsL E.toEnv.cd p r), rds⟩ buf
  | 0, p, mem, _, _ => by
    simp only [Nat.mul_zero, Nat.sub_zero, Nat.add_zero, grpsL_zero, wordsMem]
    exact run_refl E _ _
  | r + 1, p, mem, h1, h2 => by
    have s := wU1 E v44 v65 v87 h44 h65 h87 C (e - 32 * (r + 1)) p e S mem rds buf (by rw [if_pos (by omega)]; decide)
    rw [wadd_small _ _ (by omega), wadd_small _ _ (by omega), show e - 32 * (r + 1) + 32 = e - 32 * r by omega,
      wU1_mem_eq] at s
    have r2 := u1Loop E v44 v65 v87 h44 h65 h87 C e S rds buf he r (p + 23)
      (wordsMem mem (e - 32 * (r + 1)) [Wire.grp E.toEnv.cd p]) (by omega) (by omega)
    rw [show p + 23 + 23 * r = p + 23 * (r + 1) by omega] at r2
    have e2 : grpsL E.toEnv.cd p (r + 1) = [Wire.grp E.toEnv.cd p] ++ grpsL E.toEnv.cd (p + 23) r := by
      rw [grpsL_succ]; rfl
    rw [e2, wordsMem_append, show e - 32 * (r + 1) + 32 * [Wire.grp E.toEnv.cd p].length = e - 32 * r by
      simp; omega]
    exact run_trans s r2

theorem grpsL_range (cd : Nat → UInt8) (p : Nat) :
    ∀ n, grpsL cd p n = (List.range n).map (fun j => Wire.grp cd (p + 23 * j))
  | 0 => rfl
  | n + 1 => by
    rw [grpsL_add cd p n 1, grpsL_range cd p n, List.range_succ, List.map_append, List.map_cons, List.map_nil,
      grpsL_succ, grpsL_zero]

theorem wneg224 (x : Nat) (h1 : 224 ≤ x) (h2 : x < 2^256) :
    wadd x 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff20 = x - 224 :=
  wadd_neg x 224 _ (by decide +kernel) h1 h2

/-- The loop of eight words. -/
theorem u8Loop (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (e r0 z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 z15 z16 z17 z18 : Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (he : e < 2^200) (hr0 : r0 < 8) :
    ∀ (m p : Nat) (mem : Nat → Nat), 32 * (8 * m + r0) ≤ e → p + 184 * m < 2^200 →
      Run E ⟨1573, (e - 224) :: (e - 32 * (8 * m + r0)) :: p :: e :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 ::
          z12 :: z13 :: z14 :: z15 :: z16 :: z17 :: z18 :: S, mem, rds⟩ buf
        ⟨1573, (e - 224) :: (e - 32 * r0) :: (p + 184 * m) :: e :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 ::
          z12 :: z13 :: z14 :: z15 :: z16 :: z17 :: z18 :: S,
          wordsMem mem (e - 32 * (8 * m + r0)) (grpsL E.toEnv.cd p (8 * m)), rds⟩ buf
  | 0, p, mem, _, _ => by
    simp only [Nat.mul_zero, Nat.zero_add, Nat.add_zero, grpsL_zero, wordsMem]
    exact run_refl E _ _
  | m + 1, p, mem, h1, h2 => by
    have s := wU8 E v44 v65 v87 h44 h65 h87 C (e - 224) (e - 32 * (8 * (m + 1) + r0)) p e z4 z5 z6 z7 z8 z9 z10
      z11 z12 z13 z14 z15 z16 z17 z18 S mem rds buf (by rw [if_pos (by omega)]; decide)
    rw [wadd_small _ _ (by omega), wadd_small _ _ (by omega),
      show e - 32 * (8 * (m + 1) + r0) + 256 = e - 32 * (8 * m + r0) by omega,
      wU8_mem_eq _ _ _ _ (by omega) (by omega), ← grpsL_range] at s
    have r2 := u8Loop E v44 v65 v87 h44 h65 h87 C e r0 z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 z15 z16 z17 z18 S rds buf
      he hr0 m (p + 184) (wordsMem mem (e - 32 * (8 * (m + 1) + r0)) (grpsL E.toEnv.cd p 8)) (by omega) (by omega)
    rw [show p + 184 + 184 * m = p + 184 * (m + 1) by omega, wordsMem_append2 _ _ _ _ _ (by
      rw [grpsL_length]; omega), show 184 = 23 * 8 from rfl, ← grpsL_add,
      show 8 + 8 * m = 8 * (m + 1) by omega] at r2
    exact run_trans s r2

/-- unpack23 of the last r words before e, from p: eight at a time, then one at a time, then back to the
    loop over A. -/
theorem unpackRun (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (e r p y3 y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 : Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (mem : Nat → Nat) (he : e < 2^200) (hr : 32 * r ≤ e) (hp : p + 23 * r < 2^200) (her : 224 ≤ e) :
    Run E ⟨1573, (e - 224) :: (e - 32 * r) :: p :: e :: 0x1637 :: y3 :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 :: y10 ::
        y11 :: y12 :: y13 :: y14 :: y15 :: y16 :: S, mem, rds⟩ buf
      ⟨5511, y5 :: y4 :: y7 :: y8 :: y9 :: y10 :: (wadd y13 y3) :: y11 :: y12 :: (p + 23 * r) :: y14 :: y15 :: y16 :: S,
        wordsMem mem (e - 32 * r) (grpsL E.toEnv.cd p r), rds⟩ buf := by
  have r1 := u8Loop E v44 v65 v87 h44 h65 h87 C e (r % 8) 0x1637 y3 y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 y16 S
    rds buf he (Nat.mod_lt _ (by decide)) (r / 8) p mem (by omega) (by omega)
  rw [show 8 * (r / 8) + r % 8 = r by omega] at r1
  have x1 := wU8Exit E v44 v65 v87 h44 h65 h87 C (e - 224) (e - 32 * (r % 8))
    ((p + 184 * (r / 8)) :: e :: 0x1637 :: y3 :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 :: y10 :: y11 :: y12 :: y13 :: y14 ::
      y15 :: y16 :: S) (wordsMem mem (e - 32 * r) (grpsL E.toEnv.cd p (8 * (r / 8)))) rds buf (by rw [if_neg (by omega)])
  have r2 := u1Loop E v44 v65 v87 h44 h65 h87 C e (0x1637 :: y3 :: y4 :: y5 :: y6 :: y7 :: y8 :: y9 :: y10 :: y11 ::
    y12 :: y13 :: y14 :: y15 :: y16 :: S) rds buf he (r % 8) (p + 184 * (r / 8))
    (wordsMem mem (e - 32 * r) (grpsL E.toEnv.cd p (8 * (r / 8)))) (by omega) (by omega)
  have x2 := wU1Exit E v44 v65 v87 h44 h65 h87 C e (p + 184 * (r / 8) + 23 * (r % 8)) e y3 y4 y5 y6 y7 y8 y9 y10 y11
    y12 y13 (y14 :: y15 :: y16 :: S) (wordsMem (wordsMem mem (e - 32 * r) (grpsL E.toEnv.cd p (8 * (r / 8))))
      (e - 32 * (r % 8)) (grpsL E.toEnv.cd (p + 184 * (r / 8)) (r % 8))) rds buf (by rw [if_neg (by omega)])
  have r3 := run_trans r1 (run_trans x1 (run_trans r2 x2))
  rw [wordsMem_append2 _ _ _ _ _ (by rw [grpsL_length]; omega), show 184 * (r / 8) = 23 * (8 * (r / 8)) by omega,
    ← grpsL_add, show 8 * (r / 8) + r % 8 = r by omega, show p + 23 * (8 * (r / 8)) + 23 * (r % 8) = p + 23 * r by omega] at r3
  exact r3

end L6c
