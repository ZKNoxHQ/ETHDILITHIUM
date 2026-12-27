/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/Chain8.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: `leg_run` and `start_ok` with memory [544, 552) zero (L2c's `Helper/T/Chain8.lean`, relocated): the FIRST
   chain of the 832- and 1088-byte inputs. -/
import L16i.HK.Chain2
import L16i.HK.ChainS8
import MLDSA.KS.Helper.T.Chain8

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

def startK8 (L : Nat) (F : List Seg) : SState := ⟨finW ++ constW L :: (cvals.reverse.map constW ++ botW), memLo ++ F ++ zero8⟩

def legCheck8 (C : SCtx) (ps : List PieceS) (pc0 : Nat) (s0 : SState) (σ : Nat → Option (Nat × Bool)) (L' sh : Nat)
    (F' : List Seg) : Bool :=
  match pRunS C sJds ps pc0 s0 with
  | some (pc, s) => pc == 2161 && r0Check σ L' s && revalMG (σsh sh) 4352 s.mem ((2304, none) :: F') &&
      leS 8192 s.mem ((4352, none) :: zero8)
  | none => false

theorem start_ok8 (a : Array UInt64) (G : Nat → Nat) (L : Nat) (hL : L < 2 ^ 256)
    (hG : ∀ i, i < 4 → extL a G (57 + i) = L / 2 ^ (64 * (3 - i)) % 2 ^ 64) (cd : Nat → UInt8) (base : Nat)
    (F : List Seg) (hF2 : wlen F = 2048) (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (extL a G)) st mem finStateS8)
    (hF : SegsOK (ρL 1600 (extL a G) cd base) (bitM mem) 2304 F) : StOK (ρL 1600 (extL a G) cd base) st mem (startK8 L F) := by
  obtain ⟨h1, h2⟩ := hs
  obtain ⟨h3, h4⟩ := (memS8_iff _ (ρL 1600 (extL a G) cd base) mem).1 h2
  have h5 := start_ok a G L hL hG cd base F st mem ⟨h1, h3⟩ hF
  refine ⟨h5.1, h5.2.1, ?_⟩
  unfold startK8
  rw [segsOK_append, wlen_append, hF2, show wlen memLo = 2304 by decide]
  exact ⟨h5.2.2, h4⟩

/-- **A leg, then the 24 rounds, memory [544, 552) zero.** -/
theorem leg_run8 (E : Env3) (hE : HCode E sJds) (I : List Nat) (hcd : E.toEnv.cd = cdOfL (wordBytes markG ++ I))
    (hsz : E.cdsize = I.length + 32) (zero : Option Nat) (base : Nat) (hz : ∀ m, zero = some m → I.length = m)
    (ps : List PieceS) (pc0 : Nat) (s0 : SState) (σ : Nat → Option (Nat × Bool)) (L' sh : Nat) (F' : List Seg)
    (hchk : legCheck8 (relG 1600 312 zero base) ps pc0 s0 σ L' sh F' = true) (hL' : L' < 2 ^ 256) (h8 : sh % 8 = 0)
    (A : Nat → Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hs : StOK (ρL 1600 A (cdOfL I) base) st mem s0) (S' : Nat → Nat) (hS' : ∀ i, i < 25 → S' i < 2 ^ 64)
    (hσ : ∀ α p, σ α = some p → α < 1600 ∧ ρA S' α = (par (ρL 1600 A (cdOfL I) base) p.1 ^^ p.2)) :
    ∃ st' mem' G', Run E ⟨pc0, st, mem, rds⟩ buf ⟨13532, st', mem', rds⟩ buf ∧
      StOK (ρA (extL (kRC.foldl kRound (a0Of S')) G')) st' mem' finStateS8 ∧
      (∀ i, i < 4 → extL (kRC.foldl kRound (a0Of S')) G' (57 + i) = L' / 2 ^ (64 * (3 - i)) % 2 ^ 64) ∧
      wlen F' = 2048 ∧ (∀ A', SegsOK (ρL 1600 A' (cdOfL I) (base + sh / 8)) (bitM mem') 2304 F') := by
  unfold legCheck8 at hchk
  split at hchk
  · next pc s hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hchk
    obtain ⟨⟨⟨hpc, h0⟩, hF⟩, hZ⟩ := hchk
    subst hpc
    obtain ⟨st1, mem1, hs1, r1⟩ := pRunS_ok _ E _ sJds hE (relG312_ok A E I hcd hsz zero base hz) ps pc0 2161 s0 s st mem rds buf
      hs hr
    have h2 := r0_entry _ σ S' hS' hσ L' hL' st1 mem1 s hs1 h0
    have hz8 : SegsOK (ρA (extL (a0Of S') (gOf L' mem1))) (bitM mem1) 4352 zero8 := by
      have := (leS_ok _ _ 8192 _ _ 0 hZ hs1.2.2).2
      exact segs_free _ _ _ _ _ (by decide) (by simpa using this)
    have h2' : StOK (ρA (extL (a0Of S') (gOf L' mem1))) st1 mem1 (inStateS8 0) :=
      ⟨h2.1, (memS8_iff _ _ mem1).2 ⟨h2.2, hz8⟩⟩
    obtain ⟨st2, mem2, h3, r2⟩ := rounds_runS8 (a0Of S') (gOf L' mem1) E (hcodeRaw E hE) rds buf st1 mem1 h2'
    have hwF : wlen F' = 2048 := by
      unfold revalMG at hF
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hF
      have := hF.1.1
      rw [wlen_cons] at this
      simp only at this
      omega
    refine ⟨st2, mem2, gOf L' mem1, run_trans r1 r2, h3, fun i hi => gOf_label L' mem1 _ i hi, hwF, fun A' => ?_⟩
    have hm := revalMG_ok _ (ρL 1600 A' (cdOfL I) (base + sh / 8)) (σsh sh) (σsh_ok A A' (cdOfL I) base sh h8) _ _ _ _
      hs1.2.2 hF
    have hm2 : SegsOK (ρL 1600 A' (cdOfL I) (base + sh / 8)) (bitM mem1) 2304 F' := by
      have := hm.2
      simpa using this
    have h3m := ((memS8_iff _ (ρA (extL (kRC.foldl kRound (a0Of S')) (gOf L' mem1))) mem2).1 h3.2).1
    have hsame := frame_same _ mem1 mem2 hs1.2.1 (fun c hc => gOf_frame L' mem1 _ c hc) h3m
    refine segsOK_congr _ _ _ F' 2304 (fun i hi => ?_) hm2
    unfold bitM
    rw [hsame _ (by omega) (by omega)]
  · cases hchk

end MLDSA.KS.Helper.GS
