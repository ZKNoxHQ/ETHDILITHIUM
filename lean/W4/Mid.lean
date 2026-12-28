/- SPDX-License-Identifier: MIT
   W4: from the header (7613) to the entry of A (7784): the length and mask checks, tr, and t1 (mode 0: unpacked from
   23 bits; mode 1: the transform of the 10-bit coefficients). -/
import W4.Head
import L6f.Mem

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The table of the transform, at 0x240, and the two slots that go with it. -/
def TabOK (m : Nat → Nat) : Prop := ∀ j, j < 80 → wordAt m (0x240 + 32 * j) = L6e.twWords.getD j 0

/-- What the tail of the key is at the end: tr after the polynomials. -/
def TrMem (cd : Nat → UInt8) (p : Level) (B tr : Nat) (m : Nat → Nat) : Prop :=
  readMem m (B + 4480 + 1056 * (p.k * p.l + p.k)) 96 = wbytes 64 ++ (List.range 64).map fun i => (cd (tr + i)).toNat

theorem trMem_ok (cd : Nat → UInt8) (p : Level) (B tr : Nat) (m : Nat → Nat) :
    TrMem cd p B tr (writeMem (mstore m (B + 4480 + 1056 * (p.k * p.l + p.k)) 64)
      (B + 4480 + 1056 * (p.k * p.l + p.k) + 32) ((List.range 64).map fun i => (cd (tr + i)).toNat)) := by
  unfold TrMem
  rw [show (96 : Nat) = 32 + 64 from rfl, readMem_add, readMem_disj _ _ _ _ 32 (by left; omega), MLDSA.KS.Wire.mstore_wm,
    readMem_exact2 _ _ _ _ (wbytes_length _), readMem_exact2 _ _ _ _ (by simp)]

theorem t1Words_ptr (cd : Nat → UInt8) (f : Bool) (x : Nat) : (tW cd f x).length = 33 := by
  unfold tW; split
  · exact L6f.t1Words_length _ _
  · exact polyWords_length _ _

/-- 7613 → 7784. -/
theorem midRun (E : Env3) (K : Imms) (C : W4Code E K) (p : Level) (w n mask B y2 helper a b : Nat) (f : Bool) (S : List Nat)
    (m : Nat → Nat) (rds : Nat) (buf : List Nat) (hB0 : 352 ≤ B) (hB1 : B < 2^64) (hw : w < 2^63) (hn : n < 2^63)
    (hsB : wordAt m 320 = B) (hb : ∀ x, m x < 256)
    (hmk : mask = MLDSA.big (Wire.cdBytes E.toEnv.cd (w + 1) ((p.k * p.l + 7) / 8))) (hm : mask < 2 ^ (p.k * p.l))
    (hlen : trAt p w mask + 64 + t1Sz f * p.k ≤ w + n)
    (hf1 : f = true → B = 0xc40 ∧ y2 = 0x220 ∧ TabOK m ∧ helper < 2^256 ∧ a < 2^256 ∧ b < 2^256) :
    ∃ m', Run E ⟨7613, y2 :: f.toNat :: trAt p w mask :: (p.k * p.l + 7) :: p.l :: p.k :: w :: n :: helper :: a :: b :: S, m, rds⟩ buf
        ⟨7784, csAt p w mask f :: (p.k * p.l + 7) :: p.l :: p.k :: w :: n :: helper :: a :: b :: S, m', rds⟩ buf ∧
      (∀ x, m' x < 256) ∧ (∀ x, 64 ≤ x → x < B + 4480 → m' x = m x) ∧
      (∀ i, i < p.k → WordsAt m' (B + 4480 + 1056 * (p.k * p.l + i)) (tW E.toEnv.cd f (trAt p w mask + 64 + t1Sz f * i))) ∧
      TrMem E.toEnv.cd p B (trAt p w mask) m' := by
  have hmw := maskW_big E.toEnv.cd p w
  rw [← hmk] at hmw
  unfold maskW at hmw
  have hkl : wmul p.k p.l = p.k * p.l ∧ wmul p.l p.k = p.k * p.l ∧
      wadd (wshl (wmul p.k p.l) 1) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff = 2 ^ (p.k * p.l) - 1 ∧
      wmul (wadd (wmul p.k p.l) p.k) 0x420 = 1056 * (p.k * p.l + p.k) ∧ wmul (wmul p.k p.l) 0x420 = 1056 * (p.k * p.l) ∧
      wmul p.k 0x420 = 1056 * p.k ∧
      wmul p.k (wadd 320 (wmul 1 416)) = 736 * p.k ∧ wmul p.k (wadd 320 (wmul 0 416)) = 320 * p.k ∧ p.k ≤ 8 ∧ 0 < p.k ∧
      p.k * p.l ≤ 56 := by
    cases p <;> decide +kernel
  obtain ⟨k1, k1', k2, k3, k4, k4', k5, k6, k7, k7', k8⟩ := hkl
  have htr : w ≤ trAt p w mask ∧ trAt p w mask < 2^63 + 100 := by
    unfold trAt rhoAt; split <;> omega
  have a0 : ∀ c, c < 2^65 → wadd B c = B + c := fun c hc => wadd_small _ _ (by omega)
  have ek : (p.k * p.l + 7) = (p.k * p.l + 7) := rfl
  have bad : ∀ s, s ≤ 736 * p.k → trAt p w mask + 64 + s ≤ w + n →
      (wor (if 2 ^ (p.k * p.l) - 1 < mask then 1 else 0)
        (if wadd w n < wadd (wadd s (trAt p w mask)) 64 then 1 else 0)) = 0 := by
    intro s hs hl
    rw [wadd_small w n (by omega), wadd_small s _ (by omega), wadd_small _ 64 (by omega), if_neg (by omega), if_neg (by omega)]
    rfl
  have frTr : ∀ (M : Nat → Nat) (x : Nat), (x < B + 4480 + 1056 * (p.k * p.l + p.k)) →
      writeMem (mstore M (B + 4480 + 1056 * (p.k * p.l + p.k)) 64) (B + 4480 + 1056 * (p.k * p.l + p.k) + 32)
        ((List.range 64).map fun i => (E.toEnv.cd (trAt p w mask + i)).toNat) x = M x := by
    intro M x hx
    rw [Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by left; omega)]
  have ltTr : ∀ x, writeMem (mstore m (B + 4480 + 1056 * (p.k * p.l + p.k)) 64) (B + 4480 + 1056 * (p.k * p.l + p.k) + 32)
        ((List.range 64).map fun i => (E.toEnv.cd (trAt p w mask + i)).toNat) x < 256 := by
    refine Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hb) ?_
    intro z hz
    obtain ⟨i, _, rfl⟩ := List.mem_map.mp hz
    exact UInt8.toNat_lt _
  have e1 : wadd (wadd B (1056 * (p.k * p.l + p.k))) 0x1180 = B + 4480 + 1056 * (p.k * p.l + p.k) := by
    rw [a0 _ (by omega), wadd_small _ _ (by omega)]; omega
  have e2 : wadd (wadd B (1056 * (p.k * p.l + p.k))) 0x11a0 = B + 4480 + 1056 * (p.k * p.l + p.k) + 32 := by
    rw [a0 _ (by omega), wadd_small _ _ (by omega)]; omega
  have e3 : wadd (wadd B (1056 * (p.k * p.l))) 0x1180 = B + 4480 + 1056 * (p.k * p.l) := by
    rw [a0 _ (by omega), wadd_small _ _ (by omega)]; omega
  have o1 := trMem_ok E.toEnv.cd p B (trAt p w mask) m
  revert frTr ltTr o1
  generalize hM1 : writeMem (mstore m (B + 4480 + 1056 * (p.k * p.l + p.k)) 64) (B + 4480 + 1056 * (p.k * p.l + p.k) + 32)
        ((List.range 64).map fun i => (E.toEnv.cd (trAt p w mask + i)).toNat) = M1
  intro frTr ltTr o1
  have fr1 : ∀ x, x < B + 4480 + 1056 * (p.k * p.l + p.k) → M1 x = m x := by
    intro x hx; rw [← hM1]; exact frTr m x hx
  have hs1 : wordAt M1 320 = B := by
    rw [Rec.wordAt_congr M1 m _ (fun j hj => fr1 _ (by omega))]; exact hsB
  cases f with
  | false =>
    have hl : trAt p w mask + 64 + 736 * p.k ≤ w + n := hlen
    have s := wTr E K C y2 0 (trAt p w mask) (p.k * p.l + 7) p.l p.k w n B (helper :: a :: b :: S) m rds buf hsB
      (by rw [k3, e1]; omega)
      (by rw [k2, hmw, if_pos (rfl : (0:Nat) = 0), k5]; exact bad _ (Nat.le_refl _) (by omega)) rfl (by decide)
    unfold wTr_mem at s
    rw [k3, e1, e2, hM1, wadd_small _ 64 (by omega)] at s
    have s2 := run_trans s (wT0In E K C (trAt p w mask + 64) (p.k * p.l + 7) p.l p.k B (w :: n :: helper :: a :: b :: S) M1 rds buf hs1)
    rw [k4, e3, k4', a0 _ (by omega), wadd_small (1056 * p.k) _ (by omega), wadd_small _ 0x1180 (by omega),
      show 1056 * p.k + (B + 1056 * (p.k * p.l)) + 0x1180 = B + 4480 + 1056 * (p.k * p.l) + 1056 * p.k by omega] at s2
    obtain ⟨m', r, h1, h2, h3⟩ := t0Loop E K C (B + 4480 + 1056 * (p.k * p.l)) (trAt p w mask + 64)
      ((p.k * p.l + 7) :: p.l :: p.k :: w :: n :: helper :: a :: b :: S) rds buf M1 (by omega) (by omega) p.k (by omega) p.k
      0 M1 (by omega) ltTr (fun j hj => absurd hj (Nat.not_lt_zero j)) (fun _ _ => rfl)
    refine ⟨m', run_trans s2 r, h1, fun x _ hx => ?_, fun i hi => ?_, ?_⟩
    · rw [h3 x (by left; omega), fr1 x (by omega)]
    · have := h2 i hi
      rw [show B + 4480 + 1056 * (p.k * p.l) + 1056 * i = B + 4480 + 1056 * (p.k * p.l + i) by omega] at this
      exact this
    · unfold TrMem at o1 ⊢
      rw [readMem_congr m' M1 _ 96 (fun i _ => h3 _ (by right; omega))]; exact o1
  | true =>
    obtain ⟨eB, ey, htab, c1, c2, c3⟩ := hf1 rfl
    subst ey
    have hl : trAt p w mask + 64 + 320 * p.k ≤ w + n := hlen
    have s := wTrM E K C 0x220 1 (trAt p w mask) (p.k * p.l + 7) p.l p.k w n B (helper :: a :: b :: S) m rds buf hsB
      (by rw [k3, e1]; omega)
      (by rw [k2, hmw, if_neg (by decide : ¬ (1:Nat) = 0), k6]; exact bad _ (by omega) (by omega)) (by decide)
    unfold wTrM_mem at s
    rw [k3, e1, e2, hM1, wadd_small _ 64 (by omega)] at s
    have s2 := run_trans s (wT1In E K C 0x220 1 (trAt p w mask + 64) (p.k * p.l + 7) p.l p.k B (w :: n :: helper :: a :: b :: S) M1 rds buf hs1)
    rw [k4, e3] at s2
    have hl8 : p.l < 2^256 := by cases p <;> decide
    obtain ⟨m', r, h1, h2, h3⟩ := N.nttLoop (E := E) (K := K) C (p.k * p.l + 7) p.l p.k [w, n, helper, a, b] S rds buf
      (by omega) hl8 (by omega) rfl
      (by
        intro z hz
        simp only [List.mem_cons, List.not_mem_nil, or_false] at hz
        rcases hz with rfl | rfl | rfl | rfl | rfl
        · omega
        · omega
        · exact c1
        · exact c2
        · exact c3)
      p.k 0 (B + 4480 + 1056 * (p.k * p.l)) (trAt p w mask + 64) M1 (by omega) (by omega) (by omega)
      (by have : 16 ≤ p.k * p.l := by cases p <;> decide
          unfold N.LIM; omega)
      (by
        intro j hj
        rw [Rec.wordAt_congr M1 m _ (fun i hi => fr1 _ (by omega))]; exact htab j hj)
      (by rw [show (0x140 : Nat) = 320 from rfl, hs1, eB]) ltTr
    have h16 : 16 ≤ p.k * p.l := by cases p <;> decide
    refine ⟨m', run_trans s2 r, h3, fun x hx0 hx => ?_, fun i hi => ?_, ?_⟩
    · rw [h2 x (by unfold N.BUF N.LIM; omega), fr1 x (by omega)]
    · have := L6f.polyAt_words _ _ _ _ (h1 i hi)
      rw [show B + 4480 + 1056 * (p.k * p.l) + 1056 * i = B + 4480 + 1056 * (p.k * p.l + i) by omega] at this
      exact this
    · unfold TrMem at o1 ⊢
      rw [readMem_congr m' M1 _ 96 (fun i _ => h2 _ (by unfold N.BUF N.LIM; omega))]; exact o1

end W4
