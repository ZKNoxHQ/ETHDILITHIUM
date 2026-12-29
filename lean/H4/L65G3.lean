/- SPDX-License-Identifier: MIT
   The end of the two verifiers, from 53272 and 53363: the last hash and the word returned. -/
import H4.Walk
import H4.SimU
import H4.V65G3
import MLDSA.KS.Q.GlueG2
import MLDSA.KS.Host.Ctx800
set_option autoImplicit false

namespace MLDSA.KS.H4.V65G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim MLDSA.KS.Q

set_option maxRecDepth 100000

def wT1 : List Ev := [.pu 81 [.c 2400], .pu 1 [.v 6, .c 3309], .wr 55 [.c 3296, .v 7, .c 600], .pu 81 [.c 17664], .wr 94 [.c 3896, .c 17696, .v 8], .pu 1 [.c 1368, .v 8], .pu 81 [.c 2176], .pu 90 [], .ca (.v 10) (.v 9) (.c 0) (.c 96) (.c 2528), .pu 61 [], .pu 24 [.c 96, .v 12], .pu 23 [.v 13, .c 0], .jz (.v 14) true, .pu 81 [.c 64], .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 17, .v 16], .pu 23 [.v 18, .v 15], .pu 81 [.c 2240], .pu 81 [.c 16], .pu 24 [.v 21, .v 20], .pu 23 [.v 22, .v 19], .jz (.v 23) true, .pu 81 [.c 2272], .wr 82 [.c 0, .v 24]]

theorem wT1_ok : walk I1 53449 2000 53363 [] 6 [true, true] =
    some (wT1, 53449, [.c 0, .c 32]) := by decide +kernel

def wT0 : List Ev := [.pu 81 [.c 2400], .pu 1 [.v 6, .c 3309], .wr 55 [.c 3296, .v 7, .c 600], .pu 81 [.c 17664], .wr 94 [.c 3896, .c 17696, .v 8], .pu 1 [.c 1368, .v 8], .pu 81 [.c 2176], .pu 90 [], .ca (.v 10) (.v 9) (.c 0) (.c 96) (.c 2528), .pu 61 [], .pu 24 [.c 96, .v 12], .pu 23 [.v 13, .c 0], .jz (.v 14) true, .pu 81 [.c 64], .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 17, .v 16], .pu 23 [.v 18, .v 15], .pu 81 [.c 2240], .pu 81 [.c 16], .pu 24 [.v 21, .v 20], .pu 23 [.v 22, .v 19], .jz (.v 23) false, .pu 81 [.c 2304], .wr 82 [.c 0, .v 24]]

theorem wT0_ok : walk I1 53460 2000 53363 [] 6 [true, false] =
    some (wT0, 53460, [.c 0, .c 32]) := by decide +kernel

def wO1 : List Ev := [.wr 82 [.c 2432, .c 113442879825381756780770289421709976554868651339350757724360209099554990063616], .pu 81 [.c 2176], .pu 90 [], .ca (.v 6) (.c 864) (.c 0) (.c 48) (.c 2432), .pu 61 [], .pu 24 [.c 136, .v 8], .pu 23 [.v 9, .c 0], .jz (.v 10) true, .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 12, .v 11], .pu 81 [.c 2240], .pu 81 [.c 16], .pu 24 [.v 15, .v 14], .pu 23 [.v 16, .v 13], .jz (.v 17) true, .pu 81 [.c 2272], .wr 82 [.c 0, .v 18]]

theorem wO1_ok : walk I0 53363 2000 53272 [] 6 [true, true] =
    some (wO1, 53363, [.c 0, .c 32]) := by decide +kernel

def wO0 : List Ev := [.wr 82 [.c 2432, .c 113442879825381756780770289421709976554868651339350757724360209099554990063616], .pu 81 [.c 2176], .pu 90 [], .ca (.v 6) (.c 864) (.c 0) (.c 48) (.c 2432), .pu 61 [], .pu 24 [.c 136, .v 8], .pu 23 [.v 9, .c 0], .jz (.v 10) true, .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 12, .v 11], .pu 81 [.c 2240], .pu 81 [.c 16], .pu 24 [.v 15, .v 14], .pu 23 [.v 16, .v 13], .jz (.v 17) false, .pu 81 [.c 2304], .wr 82 [.c 0, .v 18]]

theorem wO0_ok : walk I0 53374 2000 53272 [] 6 [true, false] =
    some (wO0, 53374, [.c 0, .c 32]) := by decide +kernel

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

/-- The first word that DFQ65G3 gives to itself for a hash. -/
abbrev MARK : Nat := 113442879825381756780770289421709976554868651339350757724360209099554990063616

/-- The end of DFQ65G3, when the helper answers: the two words of the 48 bytes of c̃ are compared. -/
theorem lastO {F : Nat → Nat} {E : Env3} (hI : I0.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat)
    (out : List Nat) (hl : out.length = 136) (hc : E.toEnv.call (wordAt m 2176) (wordBytes MARK ++ readMem m 2464 832) = some out) :
    RunEnd E ⟨53272, S, m, rds⟩ buf (.ret (if wordAt (fun x => out.getD x 0) 0 = wordAt m 2208 ∧ wordAt (fun x => out.getD x 0) 16 = wordAt m 2240
      then wordBytes (wordAt m 2272) else wordBytes (wordAt m 2304))) := by
  have x1 : wxor 136 136 = 0 := Nat.xor_self _
  have x2 : wor 0 0 = 0 := rfl
  have q4 : readMem (mstore m 2432 MARK) 2432 864 = wordBytes MARK ++ readMem m 2464 832 := by
    rw [show 864 = 32 + 832 from rfl, rm_split, Host.rm_mstore]
    exact congrArg _ (rm_ext _ _ _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega))
  have k : ∀ a, a + 32 ≤ 2432 → wordAt (mstore m 2432 MARK) a = wordAt m a := fun a h =>
    Rec.wordAt_congr _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega)
  have k0 := k 2176 (by omega)
  have e0 := wm_word (mstore m 2432 MARK) out 48 0 (by omega) (by omega)
  have e6 := wm_word (mstore m 2432 MARK) out 48 16 (by omega) (by omega)
  have e1 := (wm_keep (mstore m 2432 MARK) out 48 2208 (by omega)).trans (k _ (by omega))
  have e7 := (wm_keep (mstore m 2432 MARK) out 48 2240 (by omega)).trans (k _ (by omega))
  have e2 := (wm_keep (mstore m 2432 MARK) out 48 2272 (by omega)).trans (k _ (by omega))
  have e3 := (wm_keep (mstore m 2432 MARK) out 48 2304 (by omega)).trans (k _ (by omega))
  by_cases h : wordAt (fun x => out.getD x 0) 0 = wordAt m 2208 ∧ wordAt (fun x => out.getD x 0) 16 = wordAt m 2240
  · rw [if_pos h]
    have x3 : wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208) = 0 := by rw [h.1]; exact Nat.xor_self _
    have x4 : wxor (wordAt (fun x => out.getD x 0) 16) (wordAt m 2240) = 0 := by rw [h.2]; exact Nat.xor_self _
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2272)) hI _ _ _ _ _ _ _ _ wO1_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wO1, k0, q4, hc, hl, x1, x2, e0, e1, e2, e6, e7, x3, x4, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)
  · rw [if_neg h]
    have x3 : ¬ wor (wxor (wordAt (fun x => out.getD x 0) 16) (wordAt m 2240)) (wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208)) = 0 :=
      fun e => h ⟨xor_z (or_z e).2, xor_z (or_z e).1⟩
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2304)) hI _ _ _ _ _ _ _ _ wO0_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wO0, k0, q4, hc, hl, x1, x2, e0, e1, e3, e6, e7, x3, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)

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

/-- The end of DFQ65G3H, when the helper answers 96 bytes: the word `differ` must be zero, and the first 48 bytes must be c̃. -/
theorem lastH {F : Nat → Nat} {E : Env3} (hI : I1.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat)
    (sg n : Nat) (hsg : wordAt m 2400 = sg) (hsl : sg + 3309 < 2^256) (hn : wordAt m 17664 = n) (hn2 : n < 2^32)
    (out : List Nat) (hl : out.length = 96)
    (hc : E.toEnv.call (wordAt m 2176) (readMem m 2528 768 ++ cdB E (sg + 3309) 600 ++ readMem m 17696 n) = some out) :
    RunEnd E ⟨53363, S, m, rds⟩ buf (.ret (if wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = wordAt m 2208 ∧
        wordAt (fun x => out.getD x 0) 16 = wordAt m 2240
      then wordBytes (wordAt m 2272) else wordBytes (wordAt m 2304))) := by
  have a1 : wadd sg 3309 = sg + 3309 := Rec.wadd_small _ _ hsl
  have a2 : wadd 1368 n = 768 + 600 + n := Rec.wadd_small 1368 n (by omega)
  have x1 : wxor 96 96 = 0 := Nat.xor_self _
  have x2 : wor 0 0 = 0 := rfl
  have l1 : ∀ a, ((List.range 600).map fun i => (E.toEnv.cd (a + i)).toNat).length = 600 := fun a => by simp
  have q0 : ∀ m : Nat → Nat, wordAt (writeMem m 3296 ((List.range 600).map fun i => (E.toEnv.cd (sg + 3309 + i)).toNat)) 17664 = wordAt m 17664 :=
    fun m => wd_out _ _ _ _ (Or.inr (by rw [l1]; omega))
  have q1 : ∀ (m : Nat → Nat) a, a + 32 ≤ 3296 → wordAt (writeMem m 3296 ((List.range 600).map fun i => (E.toEnv.cd (sg + 3309 + i)).toNat)) a = wordAt m a :=
    fun m a h => wd_out _ _ _ _ (Or.inl h)
  have q2 : ∀ (m : Nat → Nat) (o : List Nat) a, a + 32 ≤ 3296 → wordAt (writeMem m 3896 o) a = wordAt m a :=
    fun m o a h => wd_out _ _ _ _ (Or.inl (by omega))
  have q3 : readMem (writeMem m 3296 ((List.range 600).map fun i => (E.toEnv.cd (sg + 3309 + i)).toNat)) 17696 n = readMem m 17696 n :=
    rm_out _ _ _ _ _ (Or.inr (by rw [l1]; omega))
  have q4 : readMem (writeMem (writeMem m 3296 ((List.range 600).map fun i => (E.toEnv.cd (sg + 3309 + i)).toNat)) 3896 (readMem m 17696 n))
      2528 (768 + 600 + n) = readMem m 2528 768 ++ cdB E (sg + 3309) 600 ++ readMem m 17696 n := by
    rw [rm_split, rm_split, rm_in _ _ _ _ (rm_length _ _ _), rm_out _ _ _ _ _ (Or.inl (by omega)), rm_out _ _ _ _ _ (Or.inl (by omega)),
      rm_out _ _ _ _ _ (Or.inl (by omega)), rm_in _ _ _ _ (l1 _)]
    rfl
  generalize hm1 : writeMem m 3296 ((List.range 600).map fun i => (E.toEnv.cd (sg + 3309 + i)).toNat) = m1 at *
  generalize hm2 : writeMem m1 3896 (readMem m 17696 n) = m2 at *
  have k : ∀ a, a + 32 ≤ 3296 → wordAt m2 a = wordAt m a := by
    intro a h
    rw [← hm2, q2 _ _ _ h, ← hm1, q1 _ _ h]
  have k0 := k 2176 (by omega)
  have hn' := (q0 m).trans hn
  rw [hm1] at hn'
  have e0 := wm_word m2 out 96 0 (by omega) (by omega)
  have e4 := wm_word m2 out 96 64 (by omega) (by omega)
  have e1 := (wm_keep m2 out 96 2208 (by omega)).trans (k _ (by omega))
  have e2 := (wm_keep m2 out 96 2272 (by omega)).trans (k _ (by omega))
  have e3 := (wm_keep m2 out 96 2304 (by omega)).trans (k _ (by omega))
  have e6 := wm_word m2 out 96 16 (by omega) (by omega)
  have e7 := (wm_keep m2 out 96 2240 (by omega)).trans (k _ (by omega))
  by_cases h : wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = wordAt m 2208 ∧ wordAt (fun x => out.getD x 0) 16 = wordAt m 2240
  · rw [if_pos h]
    have x3 : wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208) = 0 := by rw [h.2.1]; exact Nat.xor_self _
    have x5 : wxor (wordAt (fun x => out.getD x 0) 16) (wordAt m 2240) = 0 := by rw [h.2.2]; exact Nat.xor_self _
    have x4 := h.1
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2272)) hI _ _ _ _ _ _ _ _ wT1_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wT1, hsg, a1, hm1, hn', q3, hm2, a2, k0, q4, hc, hl, x1, x2, e0, e1, e2, x3, e4, x4, x5, e6, e7, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)
  · rw [if_neg h]
    have x3 : ¬ wor (wxor (wordAt (fun x => out.getD x 0) 16) (wordAt m 2240)) (wor (wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208)) (wordAt (fun x => out.getD x 0) 64)) = 0 := fun e =>
      h ⟨(or_z (or_z e).2).2, xor_z (or_z (or_z e).2).1, xor_z (or_z e).1⟩
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2304)) hI _ _ _ _ _ _ _ _ wT0_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wT0, hsg, a1, hm1, hn', q3, hm2, a2, k0, q4, hc, hl, x1, x2, e0, e1, e3, x3, e4, e6, e7, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)

end MLDSA.KS.H4.V65G3
