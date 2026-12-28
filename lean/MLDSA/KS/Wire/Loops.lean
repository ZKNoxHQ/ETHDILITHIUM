/- SPDX-License-Identifier: MIT
   The loops of the explicit path: the polynomials of t1 (`t1_loop`) and the explicit polynomials of A
   (`a_loop`), each a sequence of `serializePoly` images (`polysMem`). -/
import MLDSA.KS.Wire.Explicit
namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4
attribute [local irreducible] grp wordsMem wU8_mem wT1Next_mem
/-- One polynomial of t1: the length word, four turns of unpack23, the return to the loop. -/
theorem t1_turn (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (d e a2 p z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hde : d + 1056 ≤ e) (he : e < 2^256) (hp : p + 736 < 2^256) :
    Run E ⟨6868, d :: e :: a2 :: p :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: z12 :: z13 :: z14 :: S, mem, rds⟩ buf
      ⟨6868, (d + 1056) :: e :: a2 :: (p + 736) :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: z12 :: z13 :: z14 :: S,
        wordsMem mem d (polyWords E.toEnv.cd p), rds⟩ buf := by
  have s := wT1Next E v44 v65 v87 h44 h65 h87 C d e a2 p z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 S mem rds buf
    (by rw [if_pos (by omega)]; decide)
  rw [show wadd d 0x420 = d + 1056 from wadd_of_lt _ _ (by omega),
    wadd_neg (d + 1056) 224 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff20
      (by decide +kernel) (by omega) (by omega), show d + 1056 - 224 = d + 832 by omega,
    show wadd d 32 = d + 32 from wadd_of_lt _ _ (by omega)] at s
  have u0 := wU8 E v44 v65 v87 h44 h65 h87 C (d + 832) (d + 32) p (d + 1056) 0x1afd (d + 1056) a2 e
    z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 S (wT1Next_mem E mem d) rds buf (by rw [if_pos (by omega)]; decide)
  rw [show wadd (d + 32) 256 = d + 288 from wadd_of_lt _ _ (by omega),
    show wadd p 184 = p + 184 from wadd_of_lt _ _ (by omega)] at u0
  have u1 := wU8 E v44 v65 v87 h44 h65 h87 C (d + 832) (d + 288) (p + 184) (d + 1056) 0x1afd (d + 1056) a2 e
    z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 S (wU8_mem E (wT1Next_mem E mem d) (d + 32) p) rds buf (by rw [if_pos (by omega)]; decide)
  rw [show wadd (d + 288) 256 = d + 544 from wadd_of_lt _ _ (by omega),
    show wadd (p + 184) 184 = p + 368 from wadd_of_lt _ _ (by omega)] at u1
  have u2 := wU8 E v44 v65 v87 h44 h65 h87 C (d + 832) (d + 544) (p + 368) (d + 1056) 0x1afd (d + 1056) a2 e
    z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 S (wU8_mem E (wU8_mem E (wT1Next_mem E mem d) (d + 32) p) (d + 288) (p + 184)) rds buf (by rw [if_pos (by omega)]; decide)
  rw [show wadd (d + 544) 256 = d + 800 from wadd_of_lt _ _ (by omega),
    show wadd (p + 368) 184 = p + 552 from wadd_of_lt _ _ (by omega)] at u2
  have u3 := wU8 E v44 v65 v87 h44 h65 h87 C (d + 832) (d + 800) (p + 552) (d + 1056) 0x1afd (d + 1056) a2 e
    z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 S (wU8_mem E (wU8_mem E (wU8_mem E (wT1Next_mem E mem d) (d + 32) p) (d + 288) (p + 184)) (d + 544) (p + 368)) rds buf (by rw [if_pos (by omega)]; decide)
  rw [show wadd (d + 800) 256 = d + 1056 from wadd_of_lt _ _ (by omega),
    show wadd (p + 552) 184 = p + 736 from wadd_of_lt _ _ (by omega)] at u3
  have x := wUExit E v44 v65 v87 h44 h65 h87 C (d + 832) (d + 1056) (p + 736) (d + 1056) (d + 1056) a2 e
    z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 S (wU8_mem E (wU8_mem E (wU8_mem E (wU8_mem E (wT1Next_mem E mem d) (d + 32) p) (d + 288) (p + 184)) (d + 544) (p + 368)) (d + 800) (p + 552)) rds buf (by rw [if_neg (by omega)]) (by rw [if_neg (by omega)])
  have r := run_trans s (run_trans u0 (run_trans u1 (run_trans u2 (run_trans u3 x))))
  rw [wU8_mem_eq _ _ _ _ (by omega) (by omega), wU8_mem_eq _ _ _ _ (by omega) (by omega),
    wU8_mem_eq _ _ _ _ (by omega) (by omega), wU8_mem_eq _ _ _ _ (by omega) (by omega),
    wT1Next_mem_eq, poly_chain] at r
  exact r

/-- The loop over t1: m polynomials. -/
theorem t1_loop (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (e a2 z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 : Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (he : e < 2^256) :
    ∀ (m d p : Nat) (mem : Nat → Nat), d + 1056 * m = e → p + 736 * m < 2^256 →
    Run E ⟨6868, d :: e :: a2 :: p :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: z12 :: z13 :: z14 :: S, mem, rds⟩ buf
      ⟨6868, e :: e :: a2 :: (p + 736 * m) :: z4 :: z5 :: z6 :: z7 :: z8 :: z9 :: z10 :: z11 :: z12 :: z13 :: z14 :: S,
        polysMem E.toEnv.cd mem d p m, rds⟩ buf := by
  intro m
  induction m with
  | zero =>
    intro d p mem hd _
    rw [Nat.mul_zero, Nat.add_zero] at hd
    subst hd
    rw [Nat.mul_zero, Nat.add_zero]
    exact run_refl E _ _
  | succ m ih =>
    intro d p mem hd hp
    have r1 := t1_turn E v44 v65 v87 h44 h65 h87 C d e a2 p z4 z5 z6 z7 z8 z9 z10 z11 z12 z13 z14 S mem rds buf
      (by omega) he (by omega)
    have r2 := ih (d + 1056) (p + 736) (wordsMem mem d (polyWords E.toEnv.cd p)) (by omega) (by omega)
    rw [show p + 736 + 736 * m = p + 736 * (m + 1) by omega] at r2
    exact run_trans r1 r2

/-- One explicit polynomial of A. -/
theorem a_turn (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (n23 l dst y3 k y5 f w y8 ptr y10 y11 y12 y13 y14 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hkl : f < wmul k l) (hd : dst + 1056 < 2^256) (hp : ptr + 736 < 2^256) (hf : f + 1 < 2^256)
    (hbit : (wand (wshr f (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) ≠ 0) :
    Run E ⟨5511, n23 :: l :: dst :: y3 :: k :: y5 :: f :: w :: y8 :: ptr :: y10 :: y11 :: y12 :: y13 :: y14 :: S, mem, rds⟩ buf
      ⟨5511, n23 :: l :: (dst + 1056) :: y3 :: k :: y5 :: (f + 1) :: w :: y8 :: (ptr + 736) :: y10 :: y11 :: y12 :: y13 :: y14 :: S,
        wordsMem mem dst (polyWords E.toEnv.cd ptr), rds⟩ buf := by
  have s := wAExplicit E v44 v65 v87 h44 h65 h87 C n23 l dst y3 k y5 f w y8 ptr y10 y11 y12 y13 y14 S mem rds buf
    (by rw [if_pos hkl]; decide) hbit
  rw [show wadd dst 0x420 = dst + 1056 from wadd_of_lt _ _ hd, show wadd f 1 = f + 1 from wadd_of_lt _ _ hf,
    show wadd 736 ptr = ptr + 736 from wadd_of_lt2 _ _ (by omega), wAExplicit_mem_eq _ _ _ _ (by omega) (by omega)] at s
  exact s

/-- The loop over A, explicit polynomials f, ..., f + m - 1. -/
theorem a_loop (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (n23 l y3 k y5 w y8 y10 y11 y12 y13 y14 nA : Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (hkl : wmul k l = nA)
    (hbit : ∀ f, f < nA → (wand (wshr f (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) ≠ 0) :
    ∀ (m f dst ptr : Nat) (mem : Nat → Nat), f + m ≤ nA → nA < 2^256 → dst + 1056 * m < 2^256 → ptr + 736 * m < 2^256 →
    Run E ⟨5511, n23 :: l :: dst :: y3 :: k :: y5 :: f :: w :: y8 :: ptr :: y10 :: y11 :: y12 :: y13 :: y14 :: S, mem, rds⟩ buf
      ⟨5511, n23 :: l :: (dst + 1056 * m) :: y3 :: k :: y5 :: (f + m) :: w :: y8 :: (ptr + 736 * m) :: y10 :: y11 :: y12 :: y13 :: y14 :: S,
        polysMem E.toEnv.cd mem dst ptr m, rds⟩ buf := by
  intro m
  induction m with
  | zero =>
    intro f dst ptr mem _ _ _ _
    simp only [Nat.mul_zero, Nat.add_zero]
    exact run_refl E _ _
  | succ m ih =>
    intro f dst ptr mem hf hn hd hp
    have r1 := a_turn E v44 v65 v87 h44 h65 h87 C n23 l dst y3 k y5 f w y8 ptr y10 y11 y12 y13 y14 S mem rds buf
      (by rw [hkl]; omega) (by omega) (by omega) (by omega) (hbit f (by omega))
    have r2 := ih (f + 1) (dst + 1056) (ptr + 736) (wordsMem mem dst (polyWords E.toEnv.cd ptr))
      (by omega) hn (by omega) (by omega)
    rw [show dst + 1056 + 1056 * m = dst + 1056 * (m + 1) by omega, show f + 1 + m = f + (m + 1) by omega,
      show ptr + 736 + 736 * m = ptr + 736 * (m + 1) by omega] at r2
    exact run_trans r1 r2

end MLDSA.KS.Wire
