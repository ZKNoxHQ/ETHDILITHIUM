/- SPDX-License-Identifier: MIT
   L16j: L16g's four response calls of the tail (`resp_step`, `resp_run`, L16g/Resp.lean) with any returndata size
   at the entry of the tail (L16g fixes 136, the size after the helper's block on c̃; after the refill the last call
   is a raw permutation call, 800 bytes, or the marked call, 136 bytes). Same proofs. -/
import L16g.Resp

set_option autoImplicit false

namespace L16g.T
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4
open L16b (Arg aval decIn fwdOut fwdE residVals guardWords zfM liftF decEnv outVal Code44)

theorem resp_stepR (E : Env3) (C44 : Code44 E) (ρ mem : Nat → Nat) (R buf : List Nat) (rds : Nat)
    (hres : ∀ i, i < 24 → ρ i = residVals.getD i 0) (hb : ∀ x, mem x < 256)
    (hz : ∀ x, 154 ≤ x → x < 160 → mem x = 0) (hret : E.toEnv.jd (ρ 28) = true)
    (pc' : Nat) (st' : (Arg → Nat) → List Nat) (mem'' : (Arg → Nat) → (Nat → Nat) → (Nat → Nat))
    (P : ∀ f m, Run E ⟨ρ 28, fwdOut.tail.map f ++ R, m, rds⟩ buf ⟨pc', st' f, mem'' f m, rds⟩ buf) :
    ∃ (w : Nat → Nat) (m' : Nat → Nat),
      ((∀ j, j < 4 → w j &&& guardWords.getD j 0 = 0) ↔ ∀ F, F < 256 → MLDSA.KS.L5e.InR (zfM mem F)) ∧
      (∀ x, (x < 160 ∨ 213 ≤ x) → m' x = mem x) ∧ (∀ x, m' x < 256) ∧
      Run E ⟨23302, decIn.map (aval ρ) ++ R, mem, rds⟩ buf ⟨pc', st' (outVal ρ w mem), mem'' (outVal ρ w mem) m', rds⟩ buf := by
  obtain ⟨w, m', hg, hm, hmb, K⟩ := L16g.kernel_spec_b E C44 ρ mem R rds buf hres hb hz hret
  exact ⟨w, m', hg, hm, hmb, run_trans K (P _ _)⟩


/-- **The four response calls of the tail.** From 19049 with a memory of bytes whose bytes 154..159 are zero:
    the run reaches the guard (21062). `D r` is the memory of call r (response r copied to ZB, `zfM_of`), `w r`
    its guard words, `f3` the values that the last call left (accumulators `accAfter w`, residents); the
    outputs E^r_n = `fwdE (xword (liftF (D r))) n` are at ZS + 2048 r + 32 n; the memory is unchanged outside
    [160, 213) and [ZS, 11520). -/
theorem resp_runR (E : Env3) (TC : TCode E) (C44 : Code44 E) (M : Nat → Nat) (S buf : List Nat) (rds : Nat)
    (hb : ∀ x, M x < 256) (hz : ∀ x, 154 ≤ x → x < 160 → M x = 0) :
    ∃ (w : Nat → Nat → Nat) (D : Nat → Nat → Nat) (M4 : Nat → Nat) (f3 : Arg → Nat),
      (∀ r, r < 4 → ((∀ j, j < 4 → w r j &&& guardWords.getD j 0 = 0) ↔
        ∀ F, F < 256 → MLDSA.KS.L5e.InR (zfM (D r) F))) ∧
      (∀ r, r < 4 → ∀ i, i < 576 → D r (10912 + i) = M (10912 + 576 * r + i)) ∧
      (∀ r n, r < 4 → n < 64 →
        wordAt M4 (3264 + 2048 * r + 32 * n) = L16b.S16a.fwdE (L16b.S16a.xword (liftF (D r))) n) ∧
      (∀ x, (x < 160 ∨ 213 ≤ x) → (x < 3264 ∨ 11520 ≤ x) → M4 x = M x) ∧ (∀ x, M4 x < 256) ∧
      (∀ j, j < 4 → f3 (.v (24 + j)) = L16b.accAfter w j) ∧ (∀ i, i < 24 → f3 (.v i) = residVals.getD i 0) ∧
      Run E ⟨19049, S, M, rds⟩ buf ⟨21062, (fwdOut.tail.drop 128).map f3 ++ S, M4, rds⟩ buf := by
  have T0 := pT0 E TC S M rds buf
  rw [← stack0 S] at T0
  -- call 0
  obtain ⟨w0, m0, hg0, hm0, hb0, K0⟩ := resp_stepR E C44 ρ0 M S buf rds ρ0_res hb hz (TC.jd 19727 (by decide)) _ _ _
    (fun f m => pR0F E TC f S m rds buf)
  rw [← stackN] at K0
  generalize hf0 : outVal ρ0 w0 M = f0 at K0
  generalize hD1 : mcopyM (mstoreAll m0 (colSt 0 f0)) 0x2aa0 0x2ce0 608 = D1 at K0
  have eD1 : ∀ x, (x < 160 ∨ 213 ≤ x) → (x < 3264 ∨ 5312 ≤ x) → (x < 10912 ∨ 11520 ≤ x) → D1 x = M x := by
    intro x h1 h2 h3
    rw [← hD1, mcopyM_out _ _ _ _ _ h3, colSt_out _ _ _ _ (by omega), hm0 x h1]
  have bD1 : ∀ x, D1 x < 256 := fun x => by
    rw [← hD1]; exact mcopyM_lt _ (fun y => colSt_lt _ hb0 _ _ y) _ _ _ _
  have zD1 : ∀ i, i < 576 → D1 (10912 + i) = M (10912 + 576 * 1 + i) := by
    intro i hi
    rw [← hD1, mcopyM_in _ _ _ _ _ (by omega), colSt_out _ _ _ _ (by omega), hm0 _ (by omega)]
  -- call 1
  have r1 : ∀ i, i < 24 → ρN f0 20065 i = residVals.getD i 0 := fun i hi => by
    rw [← hf0]; exact ρN_res ρ0 w0 M 20065 ρ0_res i hi
  obtain ⟨w1, m1, hg1, hm1, hb1, K1⟩ := resp_stepR E C44 (ρN f0 20065) D1 S buf rds r1 bD1
    (fun x h1 h2 => by rw [eD1 x (by omega) (by omega) (by omega)]; exact hz x h1 h2) (TC.jd 20065 (by decide)) _ _ _
    (fun f m => pR1F E TC f S m rds buf)
  rw [← stackN] at K1
  generalize hf1 : outVal (ρN f0 20065) w1 D1 = f1 at K1
  generalize hD2 : mcopyM (mstoreAll m1 (colSt 1 f1)) 0x2aa0 0x2f20 608 = D2 at K1
  have eD2 : ∀ x, (x < 160 ∨ 213 ≤ x) → (x < 3264 ∨ 7360 ≤ x) → (x < 10912 ∨ 11520 ≤ x) → D2 x = M x := by
    intro x h1 h2 h3
    rw [← hD2, mcopyM_out _ _ _ _ _ h3, colSt_out _ _ _ _ (by omega), hm1 x h1, eD1 x h1 (by omega) h3]
  have bD2 : ∀ x, D2 x < 256 := fun x => by
    rw [← hD2]; exact mcopyM_lt _ (fun y => colSt_lt _ hb1 _ _ y) _ _ _ _
  have zD2 : ∀ i, i < 576 → D2 (10912 + i) = M (10912 + 576 * 2 + i) := by
    intro i hi
    rw [← hD2, mcopyM_in _ _ _ _ _ (by omega), colSt_out _ _ _ _ (by omega), hm1 _ (by omega),
      eD1 _ (by omega) (by omega) (by omega)]
  -- call 2
  have r2 : ∀ i, i < 24 → ρN f1 20403 i = residVals.getD i 0 := fun i hi => by
    rw [← hf1]; exact ρN_res _ w1 D1 20403 r1 i hi
  obtain ⟨w2, m2, hg2, hm2, hb2, K2⟩ := resp_stepR E C44 (ρN f1 20403) D2 S buf rds r2 bD2
    (fun x h1 h2 => by rw [eD2 x (by omega) (by omega) (by omega)]; exact hz x h1 h2) (TC.jd 20403 (by decide)) _ _ _
    (fun f m => pR2F E TC f S m rds buf)
  rw [← stackN] at K2
  generalize hf2 : outVal (ρN f1 20403) w2 D2 = f2 at K2
  generalize hD3 : mcopyM (mstoreAll m2 (colSt 2 f2)) 0x2aa0 0x3160 608 = D3 at K2
  have eD3 : ∀ x, (x < 160 ∨ 213 ≤ x) → (x < 3264 ∨ 9408 ≤ x) → (x < 10912 ∨ 11520 ≤ x) → D3 x = M x := by
    intro x h1 h2 h3
    rw [← hD3, mcopyM_out _ _ _ _ _ h3, colSt_out _ _ _ _ (by omega), hm2 x h1, eD2 x h1 (by omega) h3]
  have bD3 : ∀ x, D3 x < 256 := fun x => by
    rw [← hD3]; exact mcopyM_lt _ (fun y => colSt_lt _ hb2 _ _ y) _ _ _ _
  have zD3 : ∀ i, i < 576 → D3 (10912 + i) = M (10912 + 576 * 3 + i) := by
    intro i hi
    rw [← hD3, mcopyM_in _ _ _ _ _ (by omega), colSt_out _ _ _ _ (by omega), hm2 _ (by omega),
      eD2 _ (by omega) (by omega) (by omega)]
  -- call 3
  have r3 : ∀ i, i < 24 → ρN f2 20741 i = residVals.getD i 0 := fun i hi => by
    rw [← hf2]; exact ρN_res _ w2 D2 20741 r2 i hi
  obtain ⟨w3, m3, hg3, hm3, hb3, K3⟩ := resp_stepR E C44 (ρN f2 20741) D3 S buf rds r3 bD3
    (fun x h1 h2 => by rw [eD3 x (by omega) (by omega) (by omega)]; exact hz x h1 h2) (TC.jd 20741 (by decide)) _ _ _
    (fun f m => pR3F E TC f S m rds buf)
  generalize hf3 : outVal (ρN f2 20741) w3 D3 = f3 at K3
  -- the result
  let w : Nat → Nat → Nat := fun r => if r = 0 then w0 else if r = 1 then w1 else if r = 2 then w2 else w3
  let D : Nat → Nat → Nat := fun r => if r = 0 then M else if r = 1 then D1 else if r = 2 then D2 else D3
  have eM4 : ∀ x, (x < 160 ∨ 213 ≤ x) → (x < 3264 ∨ 11520 ≤ x) → mstoreAll m3 (colSt 3 f3) x = M x := by
    intro x h1 h2
    rw [colSt_out _ _ _ _ (by omega), hm3 x h1, eD3 x h1 (by omega) (by omega)]
  refine ⟨w, D, mstoreAll m3 (colSt 3 f3), f3, ?_, ?_, ?_, eM4, colSt_lt _ hb3 _ _, ?_, ?_,
    run_trans T0 (run_trans K0 (run_trans K1 (run_trans K2 K3)))⟩
  · intro r hr
    rcases (show r = 0 ∨ r = 1 ∨ r = 2 ∨ r = 3 by omega) with rfl | rfl | rfl | rfl
    · exact hg0
    · exact hg1
    · exact hg2
    · exact hg3
  · intro r hr i hi
    rcases (show r = 0 ∨ r = 1 ∨ r = 2 ∨ r = 3 by omega) with rfl | rfl | rfl | rfl
    · show M _ = M _; rfl
    · exact zD1 i hi
    · exact zD2 i hi
    · exact zD3 i hi
  · intro r n hr hn
    have hv : ∀ (ρ w mem : Nat → Nat) (f : Arg → Nat), outVal ρ w mem = f →
        f (.v (fwdE.getD n 0)) < 2 ^ 256 := fun ρ w mem f h => by rw [← h]; exact outVal_E_lt _ _ _ _ hn
    rcases (show r = 0 ∨ r = 1 ∨ r = 2 ∨ r = 3 by omega) with rfl | rfl | rfl | rfl
    · show _ = L16b.S16a.fwdE (L16b.S16a.xword (liftF M)) n
      rw [word_congr _ (mstoreAll m0 (colSt 0 f0)) _ (fun x h1 h2 => by
        rw [colSt_out _ _ _ _ (by omega), hm3 x (by omega), ← hD3, mcopyM_out _ _ _ _ _ (by omega),
          colSt_out _ _ _ _ (by omega), hm2 x (by omega), ← hD2, mcopyM_out _ _ _ _ _ (by omega),
          colSt_out _ _ _ _ (by omega), hm1 x (by omega), ← hD1, mcopyM_out _ _ _ _ _ (by omega)]),
        colSt_word _ _ _ _ hn (hv _ _ _ _ hf0), ← hf0, outVal_E _ _ _ _ hn]
    · show _ = L16b.S16a.fwdE (L16b.S16a.xword (liftF D1)) n
      rw [word_congr _ (mstoreAll m1 (colSt 1 f1)) _ (fun x h1 h2 => by
        rw [colSt_out _ _ _ _ (by omega), hm3 x (by omega), ← hD3, mcopyM_out _ _ _ _ _ (by omega),
          colSt_out _ _ _ _ (by omega), hm2 x (by omega), ← hD2, mcopyM_out _ _ _ _ _ (by omega)]),
        colSt_word _ _ _ _ hn (hv _ _ _ _ hf1), ← hf1, outVal_E _ _ _ _ hn]
    · show _ = L16b.S16a.fwdE (L16b.S16a.xword (liftF D2)) n
      rw [word_congr _ (mstoreAll m2 (colSt 2 f2)) _ (fun x h1 h2 => by
        rw [colSt_out _ _ _ _ (by omega), hm3 x (by omega), ← hD3, mcopyM_out _ _ _ _ _ (by omega)]),
        colSt_word _ _ _ _ hn (hv _ _ _ _ hf2), ← hf2, outVal_E _ _ _ _ hn]
    · show _ = L16b.S16a.fwdE (L16b.S16a.xword (liftF D3)) n
      rw [colSt_word _ _ _ _ hn (hv _ _ _ _ hf3), ← hf3, outVal_E _ _ _ _ hn]
  · intro j hj
    rw [← hf3, outVal_acc _ _ _ _ (by omega) (by omega), ρN_lt _ _ _ (by omega), ← hf2, outVal_acc _ _ _ _ (by omega) (by omega),
      ρN_lt _ _ _ (by omega), ← hf1, outVal_acc _ _ _ _ (by omega) (by omega), ρN_lt _ _ _ (by omega), ← hf0, outVal_acc _ _ _ _ (by omega) (by omega),
      ρ0_acc _ (by omega) (by omega), Nat.add_sub_cancel_left]
    rfl
  · intro i hi
    rw [← hf3, outVal_res _ _ _ _ hi]
    exact r3 i hi

end L16g.T
