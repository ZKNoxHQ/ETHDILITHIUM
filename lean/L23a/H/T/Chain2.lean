/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/Chain2.lean to the helper V20.
   L2c: a leg of the helper between two permutations, and the permutation after it. A leg runs from
   pc 0 (first block) or from pc 12370 (end of the previous permutation, `startK`: the seven words of the
   lanes, the label, the constants, memory [288, 544) given by a template F under the calldata window
   `base`) to the jump to 1000. `legCheck` asks that the words at 1000 be the atom template of the
   lanes given by σ, with the next label L', and that memory [288, 544) be the template F' under the
   window moved by sh bits (the spilled windows that the next leg reads). `leg_run`: the leg and the
   24 rounds after it. -/
import L23a.H.T.Rel

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

def finW : List Word := stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6]

/-- The state at pc 12370 with the label L and memory [288, 544) given by F. -/
def startK (L : Nat) (F : List Seg) : SState := ⟨finW ++ constW L :: cvals.reverse.map constW, memLo ++ F⟩

def σid (α : Nat) : Option (Nat × Bool) := if α < 1600 then some (2 ^ α, false) else none

theorem finW_id : revalWsG σid finW finW = true := by decide +kernel

def legCheck (C : SCtx) (ps : List PieceS) (pc0 : Nat) (s0 : SState) (σ : Nat → Option (Nat × Bool)) (L' sh : Nat)
    (F' : List Seg) : Bool :=
  match pRunS C sJds ps pc0 s0 with
  | some (pc, s) => pc == 1000 && r0Check σ L' s && revalMG (σsh sh) 4352 s.mem ((2304, none) :: F')
  | none => false

theorem wordsOK_split (ρ : Nat → Bool) : ∀ (st : List Nat) (ws vs : List Word), WordsOK ρ st (ws ++ vs) →
    ∃ xs ys, st = xs ++ ys ∧ WordsOK ρ xs ws ∧ WordsOK ρ ys vs
  | st, [], vs, h => ⟨[], st, rfl, trivial, h⟩
  | x :: st, w :: ws, vs, ⟨h1, h2⟩ => by
    obtain ⟨xs, ys, rfl, h3, h4⟩ := wordsOK_split ρ st ws vs h2
    exact ⟨x :: xs, ys, rfl, ⟨h1, h3⟩, h4⟩
  | [], _ :: _, _, h => by simp [WordsOK] at h

/-- The state after the rounds, with the label L, as the start of a leg. -/
theorem start_ok (a : Array UInt64) (G : Nat → Nat) (L : Nat) (hL : L < 2 ^ 256)
    (hG : ∀ i, i < 4 → extL a G (57 + i) = L / 2 ^ (64 * (3 - i)) % 2 ^ 64) (cd : Nat → UInt8) (base : Nat)
    (F : List Seg) (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (extL a G)) st mem finStateS)
    (hF : SegsOK (ρL 1600 (extL a G) cd base) (bitM mem) 2304 F) : StOK (ρL 1600 (extL a G) cd base) st mem (startK L F) := by
  obtain ⟨h1, h2⟩ := hs
  have hσ : ∀ α p, σid α = some p → ρL 1600 (extL a G) cd base α = (par (ρA (extL a G)) p.1 ^^ p.2) := by
    intro α p h
    unfold σid at h
    split at h
    · next hα => cases h; simp only [Bool.xor_false]; rw [par_pow _ _ (by unfold NB; omega)]; unfold ρL; rw [if_pos hα]
    · cases h
  obtain ⟨xs, ys, rfl, g1, g2⟩ := wordsOK_split _ st finW lowStackS h1
  obtain ⟨y, zs, rfl, k1, k2⟩ := wordsOK_cons _ ys _ _ g2
  have hy := label_val _ L y hL hG k1
  subst hy
  refine ⟨wordsOK_append _ xs (y :: zs) finW _ (revalWsG_ok _ _ σid hσ xs finW finW g1 finW_id)
    ⟨constW_ok _ y hL, words_free _ _ zs _ (by decide) k2⟩, h2.1, ?_⟩
  have hm := (segsOK_append _ _ memLo frameS 0).1 h2.2
  refine (segsOK_append _ _ memLo F 0).2 ⟨segs_free _ _ _ memLo 0 memLo_free hm.1, ?_⟩
  exact hF

/-- **A leg, then the 24 rounds.** -/
theorem leg_run (E : Env3) (hE : HCode E sJds) (zero : Option Nat) (base : Nat)
    (hz : ∀ m, zero = some m → E.cdsize = m ∧ ∀ j, m ≤ j → E.toEnv.cd j = 0)
    (ps : List PieceS) (pc0 : Nat) (s0 : SState) (σ : Nat → Option (Nat × Bool)) (L' sh : Nat) (F' : List Seg)
    (hchk : legCheck (relCtx 1600 312 zero base) ps pc0 s0 σ L' sh F' = true) (hL' : L' < 2 ^ 256) (h8 : sh % 8 = 0)
    (A : Nat → Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hs : StOK (ρL 1600 A E.toEnv.cd base) st mem s0) (S' : Nat → Nat) (hS' : ∀ i, i < 25 → S' i < 2 ^ 64)
    (hσ : ∀ α p, σ α = some p → α < 1600 ∧ ρA S' α = (par (ρL 1600 A E.toEnv.cd base) p.1 ^^ p.2)) :
    ∃ st' mem' G', Run E ⟨pc0, st, mem, rds⟩ buf ⟨12370, st', mem', rds⟩ buf ∧
      StOK (ρA (extL (kRC.foldl kRound (a0Of S')) G')) st' mem' finStateS ∧
      (∀ i, i < 4 → extL (kRC.foldl kRound (a0Of S')) G' (57 + i) = L' / 2 ^ (64 * (3 - i)) % 2 ^ 64) ∧
      (∀ A', SegsOK (ρL 1600 A' E.toEnv.cd (base + sh / 8)) (bitM mem') 2304 F') := by
  unfold legCheck at hchk
  split at hchk
  · next pc s hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hchk
    obtain ⟨⟨hpc, h0⟩, hF⟩ := hchk
    subst hpc
    obtain ⟨st1, mem1, hs1, r1⟩ := pRunS_ok _ E _ sJds hE (relCtx_ok 1600 312 (by decide) (by decide) A E zero base hz) ps pc0 1000 s0 s st mem rds buf
      hs hr
    have h2 := r0_entry _ σ S' hS' hσ L' hL' st1 mem1 s hs1 h0
    obtain ⟨st2, mem2, h3, r2⟩ := rounds_runS (a0Of S') (gOf L' mem1) E (hcodeRaw E hE) rds buf st1 mem1 h2
    refine ⟨st2, mem2, gOf L' mem1, run_trans r1 r2, h3, fun i hi => gOf_label L' mem1 _ i hi, fun A' => ?_⟩
    have hwF : wlen F' = 2048 := by
      unfold revalMG at hF
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hF
      have := hF.1.1
      rw [wlen_cons] at this
      simp only at this
      omega
    have hm := revalMG_ok _ (ρL 1600 A' E.toEnv.cd (base + sh / 8)) (σsh sh) (σsh_ok A A' E.toEnv.cd base sh h8) _ _ _ _
      hs1.2.2 hF
    have hm2 : SegsOK (ρL 1600 A' E.toEnv.cd (base + sh / 8)) (bitM mem1) 2304 F' := by
      have := hm.2
      simpa using this
    have hsame := frame_same _ mem1 mem2 hs1.2.1 (fun c hc => gOf_frame L' mem1 _ c hc) h3.2
    refine segsOK_congr _ _ _ F' 2304 (fun i hi => ?_) hm2
    unfold bitM
    rw [hsame _ (by omega) (by omega)]
  · cases hchk

end MLDSA.KS.Helper.V
