/- SPDX-License-Identifier: MIT
   The end of the two verifiers, from 13566: the last hash and the word returned. -/
import H4.Walk
import H4.SimU
import H4.V44X2
import MLDSA.KS.Q.GlueG2
import MLDSA.KS.Host.Ctx800
set_option autoImplicit false

namespace MLDSA.KS.H4.V44X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim MLDSA.KS.Q

set_option maxRecDepth 100000

def wT1 : List Ev := [.pu 81 [.c 2432], .pu 1 [.v 6, .c 2420], .wr 55 [.c 3328, .v 7, .c 600], .pu 81 [.c 15648], .wr 94 [.c 3928, .c 15680, .v 8], .pu 1 [.c 1368, .v 8], .pu 81 [.c 2176], .pu 90 [], .ca (.v 10) (.v 9) (.c 0) (.c 96) (.c 2560), .pu 61 [], .pu 24 [.c 96, .v 12], .pu 23 [.v 13, .c 0], .jz (.v 14) true, .pu 81 [.c 64], .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 17, .v 16], .pu 23 [.v 18, .v 15], .jz (.v 19) true, .pu 81 [.c 2272], .wr 82 [.c 0, .v 20]]

theorem wT1_ok : walk I1 13643 2000 13566 [] 6 [true, true] =
    some (wT1, 13643, [.c 0, .c 32]) := by decide +kernel

def wT0 : List Ev := [.pu 81 [.c 2432], .pu 1 [.v 6, .c 2420], .wr 55 [.c 3328, .v 7, .c 600], .pu 81 [.c 15648], .wr 94 [.c 3928, .c 15680, .v 8], .pu 1 [.c 1368, .v 8], .pu 81 [.c 2176], .pu 90 [], .ca (.v 10) (.v 9) (.c 0) (.c 96) (.c 2560), .pu 61 [], .pu 24 [.c 96, .v 12], .pu 23 [.v 13, .c 0], .jz (.v 14) true, .pu 81 [.c 64], .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 17, .v 16], .pu 23 [.v 18, .v 15], .jz (.v 19) false, .pu 81 [.c 2304], .wr 82 [.c 0, .v 20]]

theorem wT0_ok : walk I1 13654 2000 13566 [] 6 [true, false] =
    some (wT0, 13654, [.c 0, .c 32]) := by decide +kernel

def wL2 : List Ev := [.wr 82 [.c 0, .c 4294967295], .wr 82 [.c 32, .c 0]]

theorem wL2_ok : walk I1 988 2000 972 [] 6 [] =
    some (wL2, 988, [.c 28, .c 32]) := by decide +kernel

def wO1 : List Ev := [.pu 81 [.c 2176], .pu 90 [], .ca (.v 6) (.c 832) (.c 0) (.c 32) (.c 2496), .pu 61 [], .pu 24 [.c 136, .v 8], .pu 23 [.v 9, .c 0], .jz (.v 10) true, .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 12, .v 11], .jz (.v 13) true, .pu 81 [.c 2272], .wr 82 [.c 0, .v 14]]

theorem wO1_ok : walk I0 13611 2000 13566 [] 6 [true, true] =
    some (wO1, 13611, [.c 0, .c 32]) := by decide +kernel

def wO0 : List Ev := [.pu 81 [.c 2176], .pu 90 [], .ca (.v 6) (.c 832) (.c 0) (.c 32) (.c 2496), .pu 61 [], .pu 24 [.c 136, .v 8], .pu 23 [.v 9, .c 0], .jz (.v 10) true, .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 12, .v 11], .jz (.v 13) false, .pu 81 [.c 2304], .wr 82 [.c 0, .v 14]]

theorem wO0_ok : walk I0 13622 2000 13566 [] 6 [true, false] =
    some (wO0, 13622, [.c 0, .c 32]) := by decide +kernel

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

/-- The end of DFQ44X2, when the helper answers. -/
theorem lastO {F : Nat → Nat} {E : Env3} (hI : I0.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat)
    (out : List Nat) (hl : out.length = 136) (hc : E.toEnv.call (wordAt m 2176) (readMem m 2496 832) = some out) :
    RunEnd E ⟨13566, S, m, rds⟩ buf (.ret (if wordAt (fun x => out.getD x 0) 0 = wordAt m 2208 then wordBytes (wordAt m 2272)
      else wordBytes (wordAt m 2304))) := by
  have x1 : wxor 136 136 = 0 := Nat.xor_self _
  have x2 : wor 0 0 = 0 := rfl
  have e0 := wm_word m out 32 0 (by omega) (by omega)
  have e1 := wm_keep m out 32 2208 (by omega)
  have e2 := wm_keep m out 32 2272 (by omega)
  have e3 := wm_keep m out 32 2304 (by omega)
  by_cases h : wordAt (fun x => out.getD x 0) 0 = wordAt m 2208
  · rw [if_pos h]
    have x3 : wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208) = 0 := by rw [h]; exact Nat.xor_self _
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2272)) hI _ _ _ _ _ _ _ _ wO1_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wO1, hc, hl, x1, x2, e0, e1, e2, x3, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)
  · rw [if_neg h]
    have x3 : ¬ wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208) = 0 := fun e => h (xor_z e)
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2304)) hI _ _ _ _ _ _ _ _ wO0_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wO0, hc, hl, x1, x2, e0, e1, e3, x3, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)

theorem rm_split (m : Nat → Nat) (a n k : Nat) : readMem m a (n + k) = readMem m a n ++ readMem m (a + n) k := by
  have h := List.take_append_drop n (readMem m a (n + k))
  rw [Host.rm_take, Host.rm_drop] at h
  exact h.symm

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

/-- The end of DFQ44X2H, when the helper answers 96 bytes: the word `differ` must be zero, and the first word must be c̃. -/
theorem lastH {F : Nat → Nat} {E : Env3} (hI : I1.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat)
    (sg n : Nat) (hsg : wordAt m 2432 = sg) (hsl : sg + 2420 < 2^256) (hn : wordAt m 15648 = n) (hn2 : n < 2^32)
    (out : List Nat) (hl : out.length = 96)
    (hc : E.toEnv.call (wordAt m 2176) (readMem m 2560 768 ++ cdB E (sg + 2420) 600 ++ readMem m 15680 n) = some out) :
    RunEnd E ⟨13566, S, m, rds⟩ buf (.ret (if wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = wordAt m 2208
      then wordBytes (wordAt m 2272) else wordBytes (wordAt m 2304))) := by
  have a1 : wadd sg 2420 = sg + 2420 := Rec.wadd_small _ _ hsl
  have a2 : wadd 1368 n = 768 + 600 + n := Rec.wadd_small 1368 n (by omega)
  have x1 : wxor 96 96 = 0 := Nat.xor_self _
  have x2 : wor 0 0 = 0 := rfl
  have l1 : ∀ a, ((List.range 600).map fun i => (E.toEnv.cd (a + i)).toNat).length = 600 := fun a => by simp
  have q0 : ∀ m : Nat → Nat, wordAt (writeMem m 3328 ((List.range 600).map fun i => (E.toEnv.cd (sg + 2420 + i)).toNat)) 15648 = wordAt m 15648 :=
    fun m => wd_out _ _ _ _ (Or.inr (by rw [l1]; omega))
  have q1 : ∀ (m : Nat → Nat) a, a + 32 ≤ 3328 → wordAt (writeMem m 3328 ((List.range 600).map fun i => (E.toEnv.cd (sg + 2420 + i)).toNat)) a = wordAt m a :=
    fun m a h => wd_out _ _ _ _ (Or.inl h)
  have q2 : ∀ (m : Nat → Nat) (o : List Nat) a, a + 32 ≤ 3328 → wordAt (writeMem m 3928 o) a = wordAt m a :=
    fun m o a h => wd_out _ _ _ _ (Or.inl (by omega))
  have q3 : readMem (writeMem m 3328 ((List.range 600).map fun i => (E.toEnv.cd (sg + 2420 + i)).toNat)) 15680 n = readMem m 15680 n :=
    rm_out _ _ _ _ _ (Or.inr (by rw [l1]; omega))
  have q4 : readMem (writeMem (writeMem m 3328 ((List.range 600).map fun i => (E.toEnv.cd (sg + 2420 + i)).toNat)) 3928 (readMem m 15680 n))
      2560 (768 + 600 + n) = readMem m 2560 768 ++ cdB E (sg + 2420) 600 ++ readMem m 15680 n := by
    rw [rm_split, rm_split, rm_in _ _ _ _ (rm_length _ _ _), rm_out _ _ _ _ _ (Or.inl (by omega)), rm_out _ _ _ _ _ (Or.inl (by omega)),
      rm_out _ _ _ _ _ (Or.inl (by omega)), rm_in _ _ _ _ (l1 _)]
    rfl
  generalize hm1 : writeMem m 3328 ((List.range 600).map fun i => (E.toEnv.cd (sg + 2420 + i)).toNat) = m1 at *
  generalize hm2 : writeMem m1 3928 (readMem m 15680 n) = m2 at *
  have k : ∀ a, a + 32 ≤ 3328 → wordAt m2 a = wordAt m a := by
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
  by_cases h : wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = wordAt m 2208
  · rw [if_pos h]
    have x3 : wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208) = 0 := by rw [h.2]; exact Nat.xor_self _
    have x4 := h.1
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2272)) hI _ _ _ _ _ _ _ _ wT1_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wT1, hsg, a1, hm1, hn', q3, hm2, a2, k0, q4, hc, hl, x1, x2, e0, e1, e2, x3, e4, x4, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)
  · rw [if_neg h]
    have x3 : ¬ wor (wxor (wordAt (fun x => out.getD x 0) 0) (wordAt m 2208)) (wordAt (fun x => out.getD x 0) 64) = 0 := fun e =>
      h ⟨(or_z e).2, xor_z (or_z e).1⟩
    obtain ⟨ρ, m', r, b, h5, h⟩ := walk_run (T := S) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes (wordAt m 2304)) hI _ _ _ _ _ _ _ _ wT0_ok
      (by decide) nofun F m rds buf (fun _ _ => rfl) (by
        play [wT0, hsg, a1, hm1, hn', q3, hm2, a2, k0, q4, hc, hl, x1, x2, e0, e1, e3, x3, e4, Host.rm_mstore, exists_eq_left'])
    rw [← h5]
    exact run_end h (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r b)

end MLDSA.KS.H4.V44X2
