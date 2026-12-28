/- SPDX-License-Identifier: MIT
   L6c: the loop over A (5511 → 5511) with explicit and derived polynomials in any order, as the bits
   of the mask say. Polynomial f takes 736 bytes of the key when it is explicit, one count byte b and
   23·(32 - ⌊n/8⌋) bytes when it is derived (n = the coefficients that b blocks accept); the loop
   stores its 33 words at dst + 1056·f. -/
import L6c.TplMem

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The words of polynomial f whose bytes start at ptr in the calldata. -/
def polyW (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) (f ptr : Nat) : List Nat :=
  if bit f then polyWords cd ptr else dWords (accOf (lane4St T (lane4 f l)) (cd ptr).toNat) cd (ptr + 1)

/-- The bytes of the key after polynomial f. -/
def nextP (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) (f ptr : Nat) : Nat :=
  if bit f then ptr + 736 else ptr + 1 + 23 * (32 - (accOf (lane4St T (lane4 f l)) (cd ptr).toNat).length / 8)

/-- The start of polynomial f + j. -/
def ptrAt (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) : Nat → Nat → Nat → Nat
  | _, ptr, 0 => ptr
  | f, ptr, j + 1 => ptrAt cd T l bit (f + 1) (nextP cd T l bit f ptr) j

theorem nextP_ge (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) (f ptr : Nat) :
    ptr + 1 ≤ nextP cd T l bit f ptr := by
  unfold nextP; split <;> omega

theorem ptrAt_mono (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) :
    ∀ m f ptr j, j ≤ m → ptrAt cd T l bit f ptr j ≤ ptrAt cd T l bit f ptr m := by
  intro m
  induction m with
  | zero => intro f ptr j hj; rw [show j = 0 by omega]; exact Nat.le_refl _
  | succ m ih =>
    intro f ptr j hj
    cases j with
    | zero =>
      show ptr ≤ ptrAt cd T l bit (f + 1) (nextP cd T l bit f ptr) m
      have h1 : nextP cd T l bit f ptr ≤ ptrAt cd T l bit (f + 1) (nextP cd T l bit f ptr) m :=
        ih (f + 1) (nextP cd T l bit f ptr) 0 (by omega)
      have := nextP_ge cd T l bit f ptr
      omega
    | succ j => exact ih (f + 1) (nextP cd T l bit f ptr) j (by omega)

theorem ptrAt_ge (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) :
    ∀ m f ptr, ptr + m ≤ ptrAt cd T l bit f ptr m := by
  intro m
  induction m with
  | zero => intro f ptr; simp [ptrAt]
  | succ m ih =>
    intro f ptr
    have := ih (f + 1) (nextP cd T l bit f ptr)
    have := nextP_ge cd T l bit f ptr
    simp only [ptrAt]
    omega

theorem wordsAt_frame (M M' : Nat → Nat) (d : Nat) (L : List Nat) (h : WordsAt M d L)
    (hf : ∀ x, d ≤ x → x < d + 32 * L.length → M' x = M x) : WordsAt M' d L := by
  intro i hi
  rw [← h i hi]
  exact Rec.wordAt_congr _ _ _ (fun j hj => hf _ (by omega) (by omega))

theorem polyWords_length (cd : Nat → UInt8) (p : Nat) : (polyWords cd p).length = 33 := by
  simp [polyWords]

theorem dWords_length (Acc : List Nat) (cd : Nat → UInt8) (p : Nat) (h : Acc.length ≤ 256) :
    (dWords Acc cd p).length = 33 := by
  simp [dWords, grpsL_length]; omega

theorem polyW_length (cd : Nat → UInt8) (T : Nat → Nat) (l : Nat) (bit : Nat → Bool) (f ptr : Nat) :
    (polyW cd T l bit f ptr).length = 33 := by
  unfold polyW; split
  · exact polyWords_length _ _
  · exact dWords_length _ _ _ (accOf_length _ _)

theorem polyWords_lt (cd : Nat → UInt8) (p : Nat) : ∀ v ∈ polyWords cd p, v < 2^256 := by
  intro v hv
  unfold polyWords at hv
  rcases List.mem_cons.mp hv with h | h
  · rw [h]; decide
  · obtain ⟨j, _, rfl⟩ := List.mem_map.mp h
    exact grp_lt cd _

theorem or_step1 (x d m : Nat) (h : x < d ∨ d + 1056 * (m + 1) ≤ x) : x < d + 1056 ∨ d + 1056 + 1056 * m ≤ x := by
  omega

theorem or_step2 (x d m : Nat) (h : x < d ∨ d + 1056 * (m + 1) ≤ x) : x < d ∨ d + 1056 ≤ x := by
  omega

/-- **The loop over A, explicit and derived polynomials** f, ..., f + m - 1. -/
theorem mixed_loop (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (n23 l st k helper w y8 y10 y11 y12 y13 y14 nA : Nat) (S : List Nat) (T : Nat → Nat)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call helper (encState T) = some (encState (keccakF T)))
    (hTl : ∀ i, T i < 2^64) (hkl : wmul k l = nA) (hn : nA < 2^256) (hl : 0 < l)
    (hfl : ∀ f, f < nA → f % l < 256 ∧ f / l < 256) :
    ∀ (m f dst ptr : Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat), f + m ≤ nA →
    (∀ x, mem x < 256) → StAt mem (st + 800) T → st + 1600 ≤ dst → dst + 1056 * m + 4096 < 2^200 →
    ptrAt E.toEnv.cd T l (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) ≠ 0)) f ptr m + 800 < 2^200 →
    (∀ j, j < m → (wand (wshr (f + j) (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) = 0 →
      (E.toEnv.cd (ptrAt E.toEnv.cd T l (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) ≠ 0)) f ptr j)).toNat ≠ 0) →
    ∃ memF rdsF bufF,
      Run E ⟨5511, n23 :: l :: dst :: st :: k :: helper :: f :: w :: y8 :: ptr :: y10 :: y11 :: y12 :: y13 :: y14 :: S,
          mem, rds⟩ buf
        ⟨5511, n23 :: l :: (dst + 1056 * m) :: st :: k :: helper :: (f + m) :: w :: y8 ::
          (ptrAt E.toEnv.cd T l (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) ≠ 0)) f ptr m) ::
          y10 :: y11 :: y12 :: y13 :: y14 :: S, memF, rdsF⟩ bufF ∧
      (∀ j, j < m → WordsAt memF (dst + 1056 * j) (polyW E.toEnv.cd T l (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) ≠ 0)) (f + j)
          (ptrAt E.toEnv.cd T l (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) ≠ 0)) f ptr j))) ∧
      (∀ x, memF x < 256) ∧
      (∀ x, (x < st ∨ st + 800 ≤ x) → (x < dst ∨ dst + 1056 * m ≤ x) → memF x = mem x) := by
  generalize hbit : (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) ≠ 0)) = bit
  have hb : ∀ g, bit g = decide ((wand (wshr g (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) ≠ 0) := fun g => by rw [← hbit]
  intro m
  induction m with
  | zero =>
    intro f dst ptr mem rds buf _ hm _ _ _ _ _
    refine ⟨mem, rds, buf, ?_, fun j hj => absurd hj (by omega), hm, fun x _ _ => rfl⟩
    simp only [Nat.mul_zero, Nat.add_zero, ptrAt]
    exact MLDSA.KS.Wire.run_refl E _ _
  | succ m ih =>
    intro f dst ptr mem rds buf hfm hm hT hlay hdst hptr hcnt
    have hp0 : ptr + 800 < 2^200 := by
      have h0 : ptr ≤ ptrAt E.toEnv.cd T l bit f ptr (m + 1) := ptrAt_mono E.toEnv.cd T l bit (m + 1) f ptr 0 (by omega)
      omega
    have hp1 : ptrAt E.toEnv.cd T l bit (f + 1) (nextP E.toEnv.cd T l bit f ptr) m + 800 < 2^200 := hptr
    have hf1 : f < nA := by omega
    -- one polynomial
    obtain ⟨m1, rd1, b1, r1, W1, B1, F1⟩ : ∃ m1 rd1 b1,
        Run E ⟨5511, n23 :: l :: dst :: st :: k :: helper :: f :: w :: y8 :: ptr :: y10 :: y11 :: y12 :: y13 :: y14 :: S,
          mem, rds⟩ buf
          ⟨5511, n23 :: l :: (dst + 1056) :: st :: k :: helper :: (f + 1) :: w :: y8 :: nextP E.toEnv.cd T l bit f ptr ::
            y10 :: y11 :: y12 :: y13 :: y14 :: S, m1, rd1⟩ b1 ∧
        WordsAt m1 dst (polyW E.toEnv.cd T l bit f ptr) ∧ (∀ x, m1 x < 256) ∧
        (∀ x, (x < st ∨ st + 800 ≤ x) → (x < dst ∨ dst + 1056 ≤ x) → m1 x = mem x) := by
      by_cases hbf : bit f = true
      · have hne : (wand (wshr f (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
            (wshl 8 (cdword E.toEnv.cd w)))) 1) ≠ 0 := by
          rw [hb f] at hbf; exact of_decide_eq_true hbf
        have r := a_turn E v44 v65 v87 h44 h65 h87 C n23 l dst st k helper f w y8 ptr y10 y11 y12 y13 y14 S mem rds buf
          (by rw [hkl]; exact hf1) (by omega) (by omega) (by omega) hne
        unfold polyW nextP
        rw [if_pos hbf, if_pos hbf]
        refine ⟨_, rds, buf, r, ?_, wordsMem_lt _ _ _ hm, ?_⟩
        · intro i hi
          exact wordsMem_at _ _ _ _ hi (polyWords_lt _ _)
        · intro x _ hx
          exact wordsMem_out _ _ _ _ (by rw [polyWords_length]; omega)
      · have hz : (wand (wshr f (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
            (wshl 8 (cdword E.toEnv.cd w)))) 1) = 0 := by
          rw [hb f] at hbf; simpa using hbf
        have hc := hcnt 0 (by omega) (by rw [Nat.add_zero]; exact hz)
        simp only [ptrAt] at hc
        obtain ⟨hfl1, hfl2⟩ := hfl f hf1
        obtain ⟨m1, rd1, b1, r, W, B, F⟩ := derivedRun E v44 v65 v87 h44 h65 h87 C n23 l dst st k helper f w y8 ptr
          y10 y11 y12 y13 y14 S mem rds buf hperm T hm hT hTl (by rw [hkl]; exact hf1) hz hc hl hfl1 hfl2 hlay
          (by omega) (by omega) (by omega)
        unfold polyW nextP
        rw [if_neg hbf, if_neg hbf]
        exact ⟨m1, rd1, b1, r, W, B, F⟩
    have hT1 : StAt m1 (st + 800) T := stAt_frame _ _ _ _ hT (fun x h1 h2 => F1 x (by omega) (by omega))
    obtain ⟨m2, rd2, b2, r2, W2, B2, F2⟩ := ih (f + 1) (dst + 1056) (nextP E.toEnv.cd T l bit f ptr) m1 rd1 b1
      (by omega) B1 hT1 (by omega) (by omega) hp1
      (fun j hj hz => by
        have := hcnt (j + 1) (by omega) (by rw [show f + (j + 1) = f + 1 + j by omega]; exact hz)
        simpa [ptrAt] using this)
    refine ⟨m2, rd2, b2, ?_, ?_, B2, ?_⟩
    · rw [show dst + 1056 * (m + 1) = dst + 1056 + 1056 * m by omega, show f + (m + 1) = f + 1 + m by omega]
      exact run_trans r1 r2
    · intro j hj
      cases j with
      | zero =>
        simp only [Nat.mul_zero, Nat.add_zero, ptrAt]
        exact wordsAt_frame _ _ _ _ W1 (fun x h1 h2 => F2 x (by omega) (by rw [polyW_length] at h2; omega))
      | succ j =>
        have := W2 j (by omega)
        rw [show dst + 1056 + 1056 * j = dst + 1056 * (j + 1) by omega, show f + 1 + j = f + (j + 1) by omega] at this
        simpa only [ptrAt] using this
    · intro x h1 h2
      have e2 : x < dst + 1056 ∨ dst + 1056 + 1056 * m ≤ x := or_step1 x dst m h2
      have e1 : x < dst ∨ dst + 1056 ≤ x := or_step2 x dst m h2
      exact (F2 x h1 e2).trans (F1 x h1 e1)

end L6c
