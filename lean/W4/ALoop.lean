/- SPDX-License-Identifier: MIT
   W4: the last loop over A (7887): the explicit polynomials, the words of the calldata of the others, and the length
   word of every polynomial. -/
import W4.Unpack
import W4.GroupS

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (weave weave_lt)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The words of polynomial f whose bytes start at ptr in the calldata (the count is not among them). -/
def pW (P : Par) (cd : Nat → UInt8) (f ptr : Nat) : List Nat :=
  if P.mb f then polyWords cd ptr else dWords (P.acc cd f) cd ptr

/-- The bytes of the key after polynomial f. -/
def pNext (P : Par) (cd : Nat → UInt8) (f ptr : Nat) : Nat :=
  if P.mb f then ptr + 736 else ptr + 23 * (32 - (P.acc cd f).length / 8)

/-- The start of polynomial f when the first one starts at p. -/
def pAt (P : Par) (cd : Nat → UInt8) (p : Nat) : Nat → Nat
  | 0 => p
  | f + 1 => pNext P cd f (pAt P cd p f)

theorem pNext_le (P : Par) (cd : Nat → UInt8) (f ptr : Nat) : ptr ≤ pNext P cd f ptr ∧ pNext P cd f ptr ≤ ptr + 736 := by
  unfold pNext; split <;> omega

theorem pAt_le (P : Par) (cd : Nat → UInt8) (p : Nat) : ∀ f, p ≤ pAt P cd p f ∧ pAt P cd p f ≤ p + 736 * f
  | 0 => ⟨Nat.le_refl _, Nat.le_refl _⟩
  | f + 1 => by
    have h1 := pAt_le P cd p f
    have h2 := pNext_le P cd f (pAt P cd p f)
    show p ≤ pNext P cd f (pAt P cd p f) ∧ pNext P cd f (pAt P cd p f) ≤ _
    omega

theorem pW_length (P : Par) (cd : Nat → UInt8) (f ptr : Nat) : (pW P cd f ptr).length = 33 := by
  unfold pW
  split
  · exact polyWords_length _ _
  · exact dWords_length _ _ _ (accOf_length _ _)

theorem wordAt_b0 (m : Nat → Nat) (a : Nat) (hm : ∀ x, m x < 256) :
    (if 0 < 32 then wordAt m a / 256 ^ (31 - 0) % 256 else 0) = m a := by
  rw [if_pos (by decide)]
  have h : wordAt m a = m a * 256^31 + wordN 31 m (a + 1) := by
    show wordN 32 m a = _
    rw [show (32 : Nat) = 1 + 31 from rfl, wordN_add]
    simp [wordN]
  have hr := wordN_lt 31 m (a + 1) (fun i _ => hm _)
  have hA := hm a
  rw [h, show 31 - 0 = 31 from rfl]
  generalize wordN 31 m (a + 1) = r at hr
  have : (256 : Nat)^31 > 0 := Nat.pow_pos (by decide)
  rw [Nat.add_comm, Nat.add_mul_div_right _ _ this, Nat.div_eq_of_lt hr, Nat.zero_add, Nat.mod_eq_of_lt hA]

/-- The state of the loop before polynomial f. -/
structure AInv (P : Par) (cd : Nat → UInt8) (p : Nat) (m0 : Nat → Nat) (f : Nat) (mem : Nat → Nat) : Prop where
  bytes : ∀ x, mem x < 256
  done : ∀ j, j < f → WordsAt mem (P.pk + 1056 * j) (pW P cd j (pAt P cd p j))
  words : ∀ i, f ≤ i → i < P.nA → P.mb i = false → Words mem (P.dst i) (P.acc cd i)
  frame : ∀ x, (x < P.pk ∨ P.pk + 1056 * P.nA ≤ x) → mem x = m0 x

theorem aLoop (E : Env3) (K : Imms) (C : W4Code E K) (P : Par) (H : ParOK P E.toEnv.cd) (p n : Nat) (S : List Nat)
    (hp : p < 2^65) (m0 : Nat → Nat) (hB : wordAt m0 320 = P.B)
    (hfill : ∀ i, i < P.nA → P.mb i = false → m0 (P.B + 2528 + i) = (P.acc E.toEnv.cd i).length / 8)
    (rds : Nat) (buf : List Nat) (N : Nat) :
    ∀ (f : Nat) (mem : Nat → Nat), f + N = P.nA → AInv P E.toEnv.cd p m0 f mem →
      ∃ mem', Run E ⟨7887, P.l :: (P.nA + 7) :: (P.pk + 1056 * f) :: P.k :: f :: P.w :: n :: pAt P E.toEnv.cd p f :: S,
            mem, rds⟩ buf
          ⟨7887, P.l :: (P.nA + 7) :: (P.pk + 1056 * P.nA) :: P.k :: P.nA :: P.w :: n :: pAt P E.toEnv.cd p P.nA :: S,
            mem', rds⟩ buf ∧ AInv P E.toEnv.cd p m0 P.nA mem' := by
  have hB0 := H.B0
  have hB1 := H.B1
  have hn := H.nA
  have epk : P.pk = P.B + 4480 := rfl
  induction N with
  | zero =>
    intro f mem hf I
    have : f = P.nA := by omega
    subst this
    exact ⟨mem, MLDSA.KS.Wire.run_refl E _ _, I⟩
  | succ N ih =>
    intro f mem hf I
    have hf1 : f < P.nA := by omega
    have hpt := pAt_le P E.toEnv.cd p f
    have hlt : (if f < wmul P.k P.l then 1 else 0) ≠ 0 := by
      rw [nA_wmul P _ H, if_pos hf1]; decide
    have hmask := H.mask f hf1
    unfold maskW at hmask
    -- the step
    obtain ⟨m1, r1, b1, W1, F1⟩ : ∃ m1, Run E ⟨7887, P.l :: (P.nA + 7) :: (P.pk + 1056 * f) :: P.k :: f :: P.w :: n ::
          pAt P E.toEnv.cd p f :: S, mem, rds⟩ buf
        ⟨7887, P.l :: (P.nA + 7) :: (P.pk + 1056 * f + 1056) :: P.k :: (f + 1) :: P.w :: n ::
          pNext P E.toEnv.cd f (pAt P E.toEnv.cd p f) :: S, m1, rds⟩ buf ∧ (∀ x, m1 x < 256) ∧
        WordsAt m1 (P.pk + 1056 * f) (pW P E.toEnv.cd f (pAt P E.toEnv.cd p f)) ∧
        (∀ x, (x < P.pk + 1056 * f ∨ P.pk + 1056 * f + 1056 ≤ x) → m1 x = mem x) := by
      generalize pAt P E.toEnv.cd p f = ptr at hpt
      generalize hd : P.pk + 1056 * f = d
      have hd1 : 4832 ≤ d ∧ d < 2^65 := by omega
      by_cases hb : P.mb f = true
      · rw [if_pos hb] at hmask
        have s := wAE E K C P.l (P.nA + 7) d P.k f P.w n ptr S mem rds buf hlt (by rw [hmask]; decide)
        rw [wadd_small _ _ (by omega), wadd_small _ _ (by omega), wadd_small _ _ (by omega),
          wAE_mem_eq _ _ _ _ (by omega) (by omega)] at s
        unfold pNext pW
        rw [if_pos hb, if_pos hb]
        exact ⟨_, s, wordsMem_lt _ _ _ I.bytes, fun i hi => wordsMem_at _ _ _ _ hi (polyWords_lt _ _),
          fun x hx => wordsMem_out _ _ _ _ (by rw [polyWords_length]; omega)⟩
      · have hb' : P.mb f = false := by simpa using hb
        rw [if_neg hb] at hmask
        have e320 : wordAt mem 320 = P.B := by
          rw [Rec.wordAt_congr _ m0 _ (fun t ht => I.frame _ (by omega)), hB]
        have s := wAU E K C P.l (P.nA + 7) d P.k f P.w n ptr P.B S mem rds buf e320 (by omega)
          (by rw [wadd_small P.B f (by omega), wadd_small (P.B + f) 0x9e0 (by omega)]; omega) hlt hmask
        unfold wAU_mem at s
        rw [wadd_small P.B f (by omega), wadd_small (P.B + f) 0x9e0 (by omega), wordAt_b0 _ _ I.bytes,
          show P.B + f + 0x9e0 = P.B + 2528 + f by omega, I.frame _ (by omega), hfill f hf1 hb'] at s
        have hAl : (P.acc E.toEnv.cd f).length ≤ 256 := accOf_length _ _
        have hwd := I.words f (Nat.le_refl _) hf1 hb'
        have edst : P.dst f = d + 32 := by unfold Par.dst; omega
        rw [edst] at hwd
        unfold pNext pW
        rw [if_neg hb, if_neg hb]
        generalize P.acc E.toEnv.cd f = Acc at s hAl hwd ⊢
        have hshl : wshl 5 (Acc.length / 8) = 32 * (Acc.length / 8) := by
          unfold wshl W; rw [if_pos (by decide)]; omega
        rw [hshl, wadd_small d _ (by omega), wadd_small (d + _) 32 (by omega), wadd_small d 0x420 (by omega)] at s
        have u := unpackRun E K C (d + 1056) (32 - Acc.length / 8) ptr
          (0x1f59 :: 1 :: P.l :: (P.nA + 7) :: (d + 1056) :: P.k :: P.w :: n :: f :: S) rds buf (mstore mem d 32)
          (by omega) (by omega) (by omega) (by omega)
        rw [show d + 1056 - 32 * (32 - Acc.length / 8) = d + 32 * (Acc.length / 8) + 32 by omega] at u
        have v := wU1A E K C (d + 1056) (ptr + 23 * (32 - Acc.length / 8)) (d + 1056) 1 P.l (P.nA + 7) (d + 1056) P.k
          P.w n f S (wordsMem (mstore mem d 32) (d + 32 * (Acc.length / 8) + 32)
            (grpsL E.toEnv.cd ptr (32 - Acc.length / 8))) rds buf (by rw [if_neg (Nat.lt_irrefl _)])
        rw [wadd_small f 1 (by omega)] at v
        refine ⟨_, run_trans s (run_trans u v), wordsMem_lt _ _ _ (Rec.mstore_lt _ _ _ I.bytes), ?_, ?_⟩
        · intro i hi
          unfold dWords at hi ⊢
          simp only [List.length_cons, List.length_append, List.length_map, List.length_range, grpsL_length] at hi
          by_cases h0 : i = 0
          · subst h0
            simp only [Nat.mul_zero, Nat.add_zero, List.getD_cons_zero]
            rw [Rec.wordAt_congr _ (mstore mem d 32) _ (fun j hj => wordsMem_out _ _ _ _ (by omega)),
              Rec.wordAt_mstore _ _ _ (by decide)]
          · obtain ⟨j, rfl⟩ : ∃ j, i = j + 1 := ⟨i - 1, by omega⟩
            rw [List.getD_cons_succ]
            by_cases hj : j < Acc.length / 8
            · rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by simp; omega), List.getElem?_map,
                List.getElem?_range hj, Option.map_some, Option.getD_some,
                Rec.wordAt_congr _ mem _ (fun t ht => by
                  rw [wordsMem_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]),
                show d + 32 * (j + 1) = d + 32 + 32 * j by omega, hwd j hj]
            · rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp; omega), List.length_map,
                List.length_range, ← List.getD_eq_getElem?_getD,
                show d + 32 * (j + 1) = d + 32 * (Acc.length / 8) + 32 + 32 * (j - Acc.length / 8) by omega,
                wordsMem_at _ _ _ _ (by rw [grpsL_length]; omega) (grpsL_lt _ _ _)]
        · intro x hx
          rw [wordsMem_out _ _ _ _ (by rw [grpsL_length]; omega), Rec.mstore_out _ _ _ _ (by omega)]
    have I1 : AInv P E.toEnv.cd p m0 (f + 1) m1 := by
      refine ⟨b1, ?_, ?_, ?_⟩
      · intro j hj
        by_cases hjf : j = f
        · subst hjf; exact W1
        · exact wordsAt_frame _ _ _ _ (I.done j (by omega)) (fun x h1 h2 => F1 x (by rw [pW_length] at h2; omega))
      · intro i hi hi2 hb w hw
        have hl : (P.acc E.toEnv.cd i).length ≤ 256 := accOf_length _ _
        rw [Rec.wordAt_congr _ mem _ (fun t ht => F1 _ (by unfold Par.dst; omega)), I.words i (by omega) hi2 hb w hw]
      · intro x hx
        rw [F1 x (by omega), I.frame x hx]
    obtain ⟨m2, r2, I2⟩ := ih (f + 1) m1 (by omega) I1
    rw [show P.pk + 1056 * (f + 1) = P.pk + 1056 * f + 1056 by omega] at r2
    exact ⟨m2, run_trans r1 r2, I2⟩

end W4
