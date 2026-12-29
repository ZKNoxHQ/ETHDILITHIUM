/- SPDX-License-Identifier: MIT
   The end of the two verifiers, from 51387 and 51478: the last hash and the word returned. -/
import H4.Walk
import H4.SimU
import H4.V87G3
import MLDSA.KS.Host.Ctx800
set_option autoImplicit false

namespace MLDSA.KS.H4.V87G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim MLDSA.KS.Q

set_option maxRecDepth 100000

def wT1 : List Ev := [.pu 81 [.c 2432], .pu 1 [.v 6, .c 4627], .wr 55 [.c 3584, .v 7, .c 600], .wr 82 [.c 2528, .c 904625697166532776746648320380374280103671755200316906558262375061821325312], .wr 94 [.c 4184, .c 25792, .c 800], .pu 81 [.c 2176], .pu 90 [], .ca (.v 8) (.c 2456) (.c 0) (.c 96) (.c 2528), .pu 61 [], .pu 24 [.c 96, .v 10], .pu 23 [.v 11, .c 0], .jz (.v 12) true, .pu 81 [.c 64], .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 15, .v 14], .pu 23 [.v 16, .v 13], .pu 81 [.c 2240], .pu 81 [.c 32], .pu 24 [.v 19, .v 18], .pu 23 [.v 20, .v 17], .jz (.v 21) true, .pu 81 [.c 2272], .wr 82 [.c 0, .v 22]]

theorem wT1_ok : walk I1 51598 2000 51478 [] 6 [true, true] =
    some (wT1, 51598, [.c 0, .c 32]) := by decide +kernel

def wT0 : List Ev := [.pu 81 [.c 2432], .pu 1 [.v 6, .c 4627], .wr 55 [.c 3584, .v 7, .c 600], .wr 82 [.c 2528, .c 904625697166532776746648320380374280103671755200316906558262375061821325312], .wr 94 [.c 4184, .c 25792, .c 800], .pu 81 [.c 2176], .pu 90 [], .ca (.v 8) (.c 2456) (.c 0) (.c 96) (.c 2528), .pu 61 [], .pu 24 [.c 96, .v 10], .pu 23 [.v 11, .c 0], .jz (.v 12) true, .pu 81 [.c 64], .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 15, .v 14], .pu 23 [.v 16, .v 13], .pu 81 [.c 2240], .pu 81 [.c 32], .pu 24 [.v 19, .v 18], .pu 23 [.v 20, .v 17], .jz (.v 21) false, .pu 81 [.c 2304], .wr 82 [.c 0, .v 22]]

theorem wT0_ok : walk I1 51609 2000 51478 [] 6 [true, false] =
    some (wT0, 51609, [.c 0, .c 32]) := by decide +kernel

def wO1 : List Ev := [.wr 82 [.c 2464, .c 113442879825381756780770289421709976554868651339350757724360209099554990063616], .pu 81 [.c 2176], .pu 90 [], .ca (.v 6) (.c 1120) (.c 0) (.c 64) (.c 2464), .pu 61 [], .pu 24 [.c 136, .v 8], .pu 23 [.v 9, .c 0], .jz (.v 10) true, .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 12, .v 11], .pu 81 [.c 2240], .pu 81 [.c 32], .pu 24 [.v 15, .v 14], .pu 23 [.v 16, .v 13], .jz (.v 17) true, .pu 81 [.c 2272], .wr 82 [.c 0, .v 18]]

theorem wO1_ok : walk I0 51478 2000 51387 [] 6 [true, true] =
    some (wO1, 51478, [.c 0, .c 32]) := by decide +kernel

def wO0 : List Ev := [.wr 82 [.c 2464, .c 113442879825381756780770289421709976554868651339350757724360209099554990063616], .pu 81 [.c 2176], .pu 90 [], .ca (.v 6) (.c 1120) (.c 0) (.c 64) (.c 2464), .pu 61 [], .pu 24 [.c 136, .v 8], .pu 23 [.v 9, .c 0], .jz (.v 10) true, .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 12, .v 11], .pu 81 [.c 2240], .pu 81 [.c 32], .pu 24 [.v 15, .v 14], .pu 23 [.v 16, .v 13], .jz (.v 17) false, .pu 81 [.c 2304], .wr 82 [.c 0, .v 18]]

theorem wO0_ok : walk I0 51489 2000 51387 [] 6 [true, false] =
    some (wO0, 51489, [.c 0, .c 32]) := by decide +kernel

theorem xor_z {a b : Nat} (h : wxor a b = 0) : a = b := by
  apply Nat.eq_of_testBit_eq
  intro i
  have : (a ^^^ b).testBit i = false := by rw [show a ^^^ b = 0 from h, Nat.zero_testBit]
  rw [Nat.testBit_xor] at this
  cases ha : a.testBit i <;> cases hb : b.testBit i <;> rw [ha, hb] at this <;> first | rfl | cases this

theorem or_z {a b : Nat} (h : wor a b = 0) : a = 0 ∧ b = 0 := by
  have t : ∀ i, (a ||| b).testBit i = false := fun i => by rw [show a ||| b = 0 from h, Nat.zero_testBit]
  constructor <;> apply Nat.eq_of_testBit_eq <;> intro i <;> have := t i <;> rw [Nat.testBit_or, Bool.or_eq_false_iff] at this <;>
    rw [Nat.zero_testBit]
  · exact this.1
  · exact this.2

theorem run_ret {E : Env3} {pc : Nat} (h : E.toEnv.code pc = 0xf3) (a n : Nat) (T : List Nat) (m : Nat → Nat) (rds : Nat)
    (buf : List Nat) : RunEnd E ⟨pc, a :: n :: T, m, rds⟩ buf (.ret (readMem m a n)) := by
  intro g
  obtain ⟨g', e⟩ := step_ret E pc h a n T m rds g buf
  exact ⟨g', buf, reach4_step e⟩

theorem wm_word (m : Nat → Nat) (out : List Nat) (n a : Nat) (h1 : a + 32 ≤ n) (h2 : n ≤ out.length) :
    wordAt (writeMem m 0 (out.take n)) a = wordAt (fun x => out.getD x 0) a := by
  apply Rec.wordAt_congr
  intro j hj
  rw [Host.wm_in_take _ _ _ _ _ (by omega) (by omega) (by omega)]
  show out.getD (a + j - 0) 0 = _
  rw [Nat.sub_zero]

theorem wm_keep (m : Nat → Nat) (out : List Nat) (n a : Nat) (h : n ≤ a) :
    wordAt (writeMem m 0 (out.take n)) a = wordAt m a := by
  apply Rec.wordAt_congr
  intro j hj
  apply Evm2.writeMem_out
  rw [List.length_take]; omega

theorem rm_split (m : Nat → Nat) (a n k : Nat) : readMem m a (n + k) = readMem m a n ++ readMem m (a + n) k := by
  have h := List.take_append_drop n (readMem m a (n + k))
  rw [Host.rm_take, Host.rm_drop] at h
  exact h.symm

/-- The first word that DFQ87G3 gives to itself for a hash. -/
abbrev MARK : Nat := 113442879825381756780770289421709976554868651339350757724360209099554990063616

/-- The end of DFQ87G3, when the helper answers: the two words of the 64 bytes of c̃ are compared. -/
theorem lastO {F : Nat → Nat} {E : Env3} (hI : I0.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat)
    (out : List Nat) (hl : out.length = 136) (hc : E.toEnv.call (wordAt m 2176) (wordBytes MARK ++ readMem m 2496 1088) = some out) :
    RunEnd E ⟨51387, S, m, rds⟩ buf (.ret (if wordAt (fun x => out.getD x 0) 0 = wordAt m 2208 ∧ wordAt (fun x => out.getD x 0) 32 = wordAt m 2240
      then wordBytes (wordAt m 2272) else wordBytes (wordAt m 2304))) := by
  have x1 : wxor 136 136 = 0 := Nat.xor_self _
  have x2 : wor 0 0 = 0 := rfl
  have q4 : readMem (mstore m 2464 MARK) 2464 1120 = wordBytes MARK ++ readMem m 2496 1088 := by
    rw [show 1120 = 32 + 1088 from rfl, rm_split, Host.rm_mstore]
    exact congrArg _ (rm_ext _ _ _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega))
  have k : ∀ a, a + 32 ≤ 2464 → wordAt (mstore m 2464 MARK) a = wordAt m a := fun a h =>
    Rec.wordAt_congr _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega)
  have k0 := k 2176 (by omega)
  have e0 := wm_word (mstore m 2464 MARK) out 64 0 (by omega) (by omega)
  have e6 := wm_word (mstore m 2464 MARK) out 64 32 (by omega) (by omega)
  have e1 := (wm_keep (mstore m 2464 MARK) out 64 2208 (by omega)).trans (k _ (by omega))
  have e7 := (wm_keep (mstore m 2464 MARK) out 64 2240 (by omega)).trans (k _ (by omega))
  have e2 := (wm_keep (mstore m 2464 MARK) out 64 2272 (by omega)).trans (k _ (by omega))
  have e3 := (wm_keep (mstore m 2464 MARK) out 64 2304 (by omega)).trans (k _ (by omega))
  by_cases h : wordAt (fun x => out.getD x 0) 0 = wordAt m 2208 ∧ wordAt (fun x => out.getD x 0) 32 = wordAt m 2240
  · rw [if_pos h]
    have x3 : wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208) = 0 := by rw [h.1]; exact Nat.xor_self _
    have x4 : wxor (wordAt (fun x => out.getD x 0) 32) (wordAt m 2240) = 0 := by rw [h.2]; exact Nat.xor_self _
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2272)) hI _ _ _ _ _ _ _ _ wO1_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wO1, k0, q4, hc, hl, x1, x2, e0, e1, e2, e6, e7, x3, x4, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)
  · rw [if_neg h]
    have x3 : ¬ wor (wxor (wordAt (fun x => out.getD x 0) 32) (wordAt m 2240)) (wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208)) = 0 :=
      fun e => h ⟨xor_z (or_z e).2, xor_z (or_z e).1⟩
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2304)) hI _ _ _ _ _ _ _ _ wO0_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wO0, k0, q4, hc, hl, x1, x2, e0, e1, e3, e6, e7, x3, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)

theorem rm_wb (m : Nat → Nat) (hm : ∀ a, m a < 256) (a : Nat) : readMem m a 32 = wordBytes (wordAt m a) := by
  unfold readMem wordBytes
  apply List.map_congr_left
  intro j hj
  have hj := List.mem_range.mp hj
  have := Rec.bt_wordAt m a j hm hj
  rw [Dec.bt, if_pos hj] at this
  exact this.symm

theorem rm_out (m : Nat → Nat) (a n b : Nat) (o : List Nat) (h : a + n ≤ b ∨ b + o.length ≤ a) :
    readMem (writeMem m b o) a n = readMem m a n :=
  rm_ext _ _ _ _ _ fun j hj => Evm2.writeMem_out _ _ _ _ (by omega)

theorem rm_in (m : Nat → Nat) (a n : Nat) (o : List Nat) (h : o.length = n) : readMem (writeMem m a o) a n = o := by
  subst h
  exact readMem_write_same m a o

theorem wd_out (m : Nat → Nat) (a b : Nat) (o : List Nat) (h : a + 32 ≤ b ∨ b + o.length ≤ a) :
    wordAt (writeMem m b o) a = wordAt m a :=
  Rec.wordAt_congr _ _ _ fun j hj => Evm2.writeMem_out _ _ _ _ (by omega)

/-- The n bytes of the calldata from a. -/
def cdB (E : Env3) (a n : Nat) : List Nat := (List.range n).map fun i => (E.toEnv.cd (a + i)).toNat

/-- The first word that DFQ87G3H gives to its helper for passes 2 and 3. -/
abbrev TAG2 : Nat := 904625697166532776746648320380374280103671755200316906558262375061821325312

/-- The end of DFQ87G3H, when the helper answers 96 bytes: the word `differ` must be zero, and the first 64 bytes must be c̃. -/
theorem lastH {F : Nat → Nat} {E : Env3} (hI : I1.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat)
    (sg : Nat) (hsg : wordAt m 2432 = sg) (hsl : sg + 4627 < 2^256)
    (out : List Nat) (hl : out.length = 96)
    (hc : E.toEnv.call (wordAt m 2176) (wordBytes TAG2 ++ readMem m 2560 1024 ++ cdB E (sg + 4627) 600 ++ readMem m 25792 800) = some out) :
    RunEnd E ⟨51478, S, m, rds⟩ buf (.ret (if wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = wordAt m 2208 ∧
        wordAt (fun x => out.getD x 0) 32 = wordAt m 2240
      then wordBytes (wordAt m 2272) else wordBytes (wordAt m 2304))) := by
  have a1 : wadd sg 4627 = sg + 4627 := Rec.wadd_small _ _ hsl
  have x1 : wxor 96 96 = 0 := Nat.xor_self _
  have x2 : wor 0 0 = 0 := rfl
  have l1 : ∀ a, ((List.range 600).map fun i => (E.toEnv.cd (a + i)).toNat).length = 600 := fun a => by simp
  generalize hm1 : writeMem m 3584 ((List.range 600).map fun i => (E.toEnv.cd (sg + 4627 + i)).toNat) = m1 at *
  have k1 : ∀ a, a + 32 ≤ 3584 → wordAt m1 a = wordAt m a := fun a h => by rw [← hm1]; exact wd_out _ _ _ _ (Or.inl h)
  have r1 : ∀ a n, a + n ≤ 3584 ∨ 4184 ≤ a → readMem m1 a n = readMem m a n := fun a n h => by
    rw [← hm1]; exact rm_out _ _ _ _ _ (by rw [l1]; omega)
  have h1 : readMem m1 3584 600 = cdB E (sg + 4627) 600 := by rw [← hm1]; exact rm_in _ _ _ _ (l1 _)
  generalize hm2 : mstore m1 2528 TAG2 = m2 at *
  have k2 : ∀ a, a + 32 ≤ 2528 → wordAt m2 a = wordAt m1 a := fun a h => by
    rw [← hm2]; exact Rec.wordAt_congr _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega)
  have r2 : ∀ a n, 2560 ≤ a → readMem m2 a n = readMem m1 a n := fun a n h => by
    rw [← hm2]; exact rm_ext _ _ _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega)
  have h2 : readMem m2 2528 32 = wordBytes TAG2 := by rw [← hm2]; exact Host.rm_mstore _ _ _
  have e800 : readMem m2 25792 800 = readMem m 25792 800 := by rw [r2 _ _ (by omega), r1 _ _ (by omega)]
  generalize hm3 : writeMem m2 4184 (readMem m2 25792 800) = m3 at *
  have k3 : ∀ a, a + 32 ≤ 4184 → wordAt m3 a = wordAt m2 a := fun a h => by rw [← hm3]; exact wd_out _ _ _ _ (Or.inl h)
  have k : ∀ a, a + 32 ≤ 2528 → wordAt m3 a = wordAt m a := fun a h => (k3 a (by omega)).trans ((k2 a h).trans (k1 a (by omega)))
  have q4 : readMem m3 2528 2456 = wordBytes TAG2 ++ readMem m 2560 1024 ++ cdB E (sg + 4627) 600 ++ readMem m 25792 800 := by
    rw [show 2456 = 32 + 1024 + 600 + 800 from rfl, rm_split, rm_split, rm_split, ← hm3, rm_in _ _ _ _ (rm_length _ _ _),
      rm_out _ _ _ _ _ (Or.inl (by omega)), rm_out _ _ _ _ _ (Or.inl (by omega)), rm_out _ _ _ _ _ (Or.inl (by omega)), h2,
      r2 _ _ (by omega), r1 _ _ (by omega), r2 _ _ (by omega), h1, e800]
  have k0 := k 2176 (by omega)
  have e0 := wm_word m3 out 96 0 (by omega) (by omega)
  have e4 := wm_word m3 out 96 64 (by omega) (by omega)
  have e1 := (wm_keep m3 out 96 2208 (by omega)).trans (k _ (by omega))
  have e2 := (wm_keep m3 out 96 2272 (by omega)).trans (k _ (by omega))
  have e3 := (wm_keep m3 out 96 2304 (by omega)).trans (k _ (by omega))
  have e6 := wm_word m3 out 96 32 (by omega) (by omega)
  have e7 := (wm_keep m3 out 96 2240 (by omega)).trans (k _ (by omega))
  by_cases h : wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = wordAt m 2208 ∧ wordAt (fun x => out.getD x 0) 32 = wordAt m 2240
  · rw [if_pos h]
    have x3 : wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208) = 0 := by rw [h.2.1]; exact Nat.xor_self _
    have x5 : wxor (wordAt (fun x => out.getD x 0) 32) (wordAt m 2240) = 0 := by rw [h.2.2]; exact Nat.xor_self _
    have x4 := h.1
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2272)) hI _ _ _ _ _ _ _ _ wT1_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wT1, hsg, a1, hm1, hm2, hm3, k0, q4, hc, hl, x1, x2, e0, e1, e2, x3, e4, x4, x5, e6, e7, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)
  · rw [if_neg h]
    have x3 : ¬ wor (wxor (wordAt (fun x => out.getD x 0) 32) (wordAt m 2240)) (wor (wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208)) (wordAt (fun x => out.getD x 0) 64)) = 0 := fun e =>
      h ⟨(or_z (or_z e).2).2, xor_z (or_z (or_z e).2).1, xor_z (or_z e).1⟩
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2304)) hI _ _ _ _ _ _ _ _ wT0_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wT0, hsg, a1, hm1, hm2, hm3, k0, q4, hc, hl, x1, x2, e0, e1, e3, x3, e4, e6, e7, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)

end MLDSA.KS.H4.V87G3
