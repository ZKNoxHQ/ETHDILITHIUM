/- SPDX-License-Identifier: MIT
   The end of DFS44G3H: the last hash and the word returned, from 23199, and the word returned after a rejection by the
   guard on z, at 21153. -/
import H4.F65G3
import H4.V44G3
import H4.W44G
set_option autoImplicit false

namespace MLDSA.KS.H4.V44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim MLDSA.KS.Q
open MLDSA.KS.H4.V65G3 (xor_z or_z run_ret wm_word wm_keep rm_split MARK rm_out rm_in wd_out cdB cdB_len cdB_lt rm_lst wb_len wb_lt wb_word rm_wb
  wb_inj)

set_option maxRecDepth 100000

def wT1 : List Ev := [.wr 94 [.c 3072, .c 0, .c 192], .pu 81 [.c 2368], .pu 1 [.v 6, .c 2420], .wr 55 [.c 3264, .v 7, .c 600], .pu 81 [.c 15584], .wr 94 [.c 3864, .c 15616, .v 8], .pu 1 [.c 1368, .v 8], .pu 81 [.c 2176], .pu 90 [], .ca (.v 10) (.v 9) (.c 0) (.c 96) (.c 2496), .pu 61 [], .pu 24 [.c 96, .v 12], .pu 23 [.v 13, .c 0], .jz (.v 14) true, .pu 81 [.c 64], .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 17, .v 16], .pu 23 [.v 18, .v 15], .jz (.v 19) true, .pu 81 [.c 2272], .wr 82 [.c 0, .v 20]]

theorem wT1_ok : walk I1 23284 2000 23199 [] 6 [true, true] =
    some (wT1, 23284, [.c 0, .c 32]) := by decide +kernel

def wT0 : List Ev := [.wr 94 [.c 3072, .c 0, .c 192], .pu 81 [.c 2368], .pu 1 [.v 6, .c 2420], .wr 55 [.c 3264, .v 7, .c 600], .pu 81 [.c 15584], .wr 94 [.c 3864, .c 15616, .v 8], .pu 1 [.c 1368, .v 8], .pu 81 [.c 2176], .pu 90 [], .ca (.v 10) (.v 9) (.c 0) (.c 96) (.c 2496), .pu 61 [], .pu 24 [.c 96, .v 12], .pu 23 [.v 13, .c 0], .jz (.v 14) true, .pu 81 [.c 64], .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 17, .v 16], .pu 23 [.v 18, .v 15], .jz (.v 19) false, .pu 81 [.c 2304], .wr 82 [.c 0, .v 20]]

theorem wT0_ok : walk I1 23295 2000 23199 [] 6 [true, false] =
    some (wT0, 23295, [.c 0, .c 32]) := by decide +kernel

def wJ : List Ev := [.pu 22 [.c 421249168243504186484348872795312321961936694987029985736358100992, .v 9], .pu 22 [.c 26959946692259047110358157647523084345948977219345024347616260915200, .v 8], .pu 23 [.v 11, .v 10], .pu 22 [.c 1684996672974016745937395491181249287847746779948119942945432403968, .v 7], .pu 23 [.v 13, .v 12], .pu 22 [.c 102844132912289994478821562679471728800408084181343576510431232, .v 6], .pu 23 [.v 15, .v 14], .jz (.v 16) false, .pu 81 [.c 2304], .wr 82 [.c 0, .v 17]]

theorem wJ_ok : walk I1 23295 2000 21153 [.v 6, .v 7, .v 8, .v 9] 10 [false] =
    some (wJ, 23295, [.c 0, .c 32, .v 6, .v 7, .v 8, .v 9]) := by decide +kernel

/-- The memory at the last hash: the last row of w1, that the tail leaves at 0, goes to its place. -/
abbrev mrow (m : Nat → Nat) : Nat → Nat := writeMem m 3072 (readMem m 0 192)

theorem mrow_w (m : Nat → Nat) (a : Nat) (h : a + 32 ≤ 3072 ∨ 3264 ≤ a) : wordAt (mrow m) a = wordAt m a :=
  wd_out _ _ _ _ (by rw [rm_length]; omega)

/-- The end of DFS44G3H, when the helper answers 96 bytes: the word `differ` must be zero, and the first word must be c̃. -/
theorem lastH {F : Nat → Nat} {E : Env3} (hI : I1.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat)
    (sg n : Nat) (hsg : wordAt m 2368 = sg) (hsl : sg + 2420 < 2^256) (hn : wordAt m 15584 = n) (hn2 : n < 2^32)
    (out : List Nat) (hl : out.length = 96)
    (hc : E.toEnv.call (wordAt m 2176) (readMem (mrow m) 2496 768 ++ cdB E (sg + 2420) 600 ++ readMem m 15616 n) = some out) :
    RunEnd E ⟨23199, S, m, rds⟩ buf (.ret (if wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = wordAt m 2208
      then wordBytes (wordAt m 2272) else wordBytes (wordAt m 2304))) := by
  have a1 : wadd sg 2420 = sg + 2420 := Rec.wadd_small _ _ hsl
  have a2 : wadd 1368 n = 768 + 600 + n := Rec.wadd_small 1368 n (by omega)
  have x1 : wxor 96 96 = 0 := Nat.xor_self _
  have x2 : wor 0 0 = 0 := rfl
  have l1 : ∀ a, ((List.range 600).map fun i => (E.toEnv.cd (a + i)).toNat).length = 600 := fun a => by simp
  have q5 : readMem m 15616 n = readMem (mrow m) 15616 n := (rm_out _ _ _ _ _ (Or.inr (by rw [rm_length]; omega))).symm
  have w0 := mrow_w m 2176 (by omega)
  have w1 := mrow_w m 2208 (by omega)
  have w2 := mrow_w m 2272 (by omega)
  have w3 := mrow_w m 2304 (by omega)
  have w4 := (mrow_w m 2368 (by omega)).trans hsg
  have w5 := (mrow_w m 15584 (by omega)).trans hn
  rw [q5, ← w0] at hc
  rw [← w1, ← w2, ← w3]
  clear w0 w1 w2 w3 q5 hsg hn
  generalize hm0 : mrow m = M at *
  have q3 : readMem (writeMem M 3264 ((List.range 600).map fun i => (E.toEnv.cd (sg + 2420 + i)).toNat)) 15616 n = readMem M 15616 n :=
    rm_out _ _ _ _ _ (Or.inr (by rw [l1]; omega))
  have q4 : readMem (writeMem (writeMem M 3264 ((List.range 600).map fun i => (E.toEnv.cd (sg + 2420 + i)).toNat)) 3864 (readMem M 15616 n))
      2496 (768 + 600 + n) = readMem M 2496 768 ++ cdB E (sg + 2420) 600 ++ readMem M 15616 n := by
    rw [rm_split, rm_split, rm_in _ _ _ _ (rm_length _ _ _), rm_out _ _ _ _ _ (Or.inl (by omega)), rm_out _ _ _ _ _ (Or.inl (by omega)),
      rm_out _ _ _ _ _ (Or.inl (by omega)), rm_in _ _ _ _ (l1 _)]
    rfl
  have hn' : wordAt (writeMem M 3264 ((List.range 600).map fun i => (E.toEnv.cd (sg + 2420 + i)).toNat)) 15584 = n :=
    (wd_out _ _ _ _ (Or.inr (by rw [l1]; omega))).trans w5
  have k : ∀ a, a + 32 ≤ 3264 → wordAt (writeMem (writeMem M 3264 ((List.range 600).map fun i => (E.toEnv.cd (sg + 2420 + i)).toNat)) 3864
      (readMem M 15616 n)) a = wordAt M a := by
    intro a h
    rw [wd_out _ _ _ _ (Or.inl (by omega)), wd_out _ _ _ _ (Or.inl h)]
  generalize hm1 : writeMem M 3264 ((List.range 600).map fun i => (E.toEnv.cd (sg + 2420 + i)).toNat) = m1 at *
  generalize hm2 : writeMem m1 3864 (readMem M 15616 n) = m2 at *
  have k0 := k 2176 (by omega)
  have e0 := wm_word m2 out 96 0 (by omega) (by omega)
  have e4 := wm_word m2 out 96 64 (by omega) (by omega)
  have e1 := (wm_keep m2 out 96 2208 (by omega)).trans (k _ (by omega))
  have e2 := (wm_keep m2 out 96 2272 (by omega)).trans (k _ (by omega))
  have e3 := (wm_keep m2 out 96 2304 (by omega)).trans (k _ (by omega))
  by_cases h : wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = wordAt M 2208
  · rw [if_pos h]
    have x3 : wxor (wordAt (fun x => out.getD x 0) 0) (wordAt M 2208) = 0 := by rw [h.2]; exact Nat.xor_self _
    have x3' : wxor (wordAt M 2208) (wordAt (fun x => out.getD x 0) 0) = 0 := by rw [h.2]; exact Nat.xor_self _
    have x4 := h.1
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt M 2272)) hI _ _ _ _ _ _ _ _ wT1_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wT1, hm0, w4, a1, hm1, hn', q3, hm2, a2, k0, q4, hc, hl, x1, x2, e0, e1, e2, x3, x3', e4, x4, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)
  · rw [if_neg h]
    have x3 : ¬ wor (wxor (wordAt (fun x => out.getD x 0) 0) (wordAt M 2208)) (wordAt (fun x => out.getD x 0) 64) = 0 := fun e =>
      h ⟨(or_z e).2, xor_z (or_z e).1⟩
    have x3' : ¬ wor (wxor (wordAt M 2208) (wordAt (fun x => out.getD x 0) 0)) (wordAt (fun x => out.getD x 0) 64) = 0 := fun e =>
      h ⟨(or_z e).2, (xor_z (or_z e).1).symm⟩
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt M 2304)) hI _ _ _ _ _ _ _ _ wT0_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wT0, hm0, w4, a1, hm1, hn', q3, hm2, a2, k0, q4, hc, hl, x1, x2, e0, e1, e3, x3, x3', e4, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)

/-- The guard on z rejects: DFS44G3H returns the failure word. -/
theorem guardR {F : Nat → Nat} {E : Env3} (hI : I1.Ok F E) (a0 a1 a2 a3 : Nat) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hg : L16b.guardVal a0 a1 a2 a3 ≠ 0) :
    RunEnd E ⟨21153, a3 :: a2 :: a1 :: a0 :: S, m, rds⟩ buf (.ret (wordBytes (wordAt m 2304))) := by
  let ρ0 : Nat → Nat := fun i => if i = 6 then a3 else if i = 7 then a2 else if i = 8 then a1 else if i = 9 then a0 else F i
  have hg' : wor (wand 102844132912289994478821562679471728800408084181343576510431232 a3) (wor (wand 1684996672974016745937395491181249287847746779948119942945432403968 a2)
      (wor (wand 26959946692259047110358157647523084345948977219345024347616260915200 a1)
        (wand 421249168243504186484348872795312321961936694987029985736358100992 a0))) ≠ 0 := hg
  obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2304)) hI _ _ _ _ _ _ _ _ wJ_ok
      (by decide) (bdB_iff (by decide)) ρ0 m rds buf (fun i hi => by have : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]) (by
        play [wJ, ρ0, hg', Host.rm_mstore, exists_eq_left'])
  rw [← h5]
  exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 _ m' r b)

end MLDSA.KS.H4.V44G3
