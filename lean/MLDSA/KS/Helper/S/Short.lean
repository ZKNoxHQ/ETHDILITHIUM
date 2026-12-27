/- SPDX-License-Identifier: MIT
   L2b: the helper on inputs of fewer than 136 bytes, except 48 bytes. Run in a fresh frame whose
   calldata is the input, the code of the helper returns `shakeK` of the input: the first leg absorbs
   the padded block (checked for each length, S/ShortChecks*.lean), the 24 rounds permute it
   (S/ChainS.lean), the output leg returns the first 136 bytes of the state (S/Out.lean). -/
import MLDSA.KS.Helper.S.ShortChecks0
import MLDSA.KS.Helper.S.ShortChecks1
import MLDSA.KS.Helper.S.ShortChecks2
import MLDSA.KS.Helper.S.ShortChecks3
import MLDSA.KS.Helper.S.ShortChecks4

namespace MLDSA.KS.Helper
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

theorem shortCheck_all : ∀ n, n < 136 → n ≠ 48 → shortCheck n = true
  | 0, _, _ => short0_ok
  | 1, _, _ => short1_ok
  | 2, _, _ => short2_ok
  | 3, _, _ => short3_ok
  | 4, _, _ => short4_ok
  | 5, _, _ => short5_ok
  | 6, _, _ => short6_ok
  | 7, _, _ => short7_ok
  | 8, _, _ => short8_ok
  | 9, _, _ => short9_ok
  | 10, _, _ => short10_ok
  | 11, _, _ => short11_ok
  | 12, _, _ => short12_ok
  | 13, _, _ => short13_ok
  | 14, _, _ => short14_ok
  | 15, _, _ => short15_ok
  | 16, _, _ => short16_ok
  | 17, _, _ => short17_ok
  | 18, _, _ => short18_ok
  | 19, _, _ => short19_ok
  | 20, _, _ => short20_ok
  | 21, _, _ => short21_ok
  | 22, _, _ => short22_ok
  | 23, _, _ => short23_ok
  | 24, _, _ => short24_ok
  | 25, _, _ => short25_ok
  | 26, _, _ => short26_ok
  | 27, _, _ => short27_ok
  | 28, _, _ => short28_ok
  | 29, _, _ => short29_ok
  | 30, _, _ => short30_ok
  | 31, _, _ => short31_ok
  | 32, _, _ => short32_ok
  | 33, _, _ => short33_ok
  | 34, _, _ => short34_ok
  | 35, _, _ => short35_ok
  | 36, _, _ => short36_ok
  | 37, _, _ => short37_ok
  | 38, _, _ => short38_ok
  | 39, _, _ => short39_ok
  | 40, _, _ => short40_ok
  | 41, _, _ => short41_ok
  | 42, _, _ => short42_ok
  | 43, _, _ => short43_ok
  | 44, _, _ => short44_ok
  | 45, _, _ => short45_ok
  | 46, _, _ => short46_ok
  | 47, _, _ => short47_ok
  | 49, _, _ => short49_ok
  | 50, _, _ => short50_ok
  | 51, _, _ => short51_ok
  | 52, _, _ => short52_ok
  | 53, _, _ => short53_ok
  | 54, _, _ => short54_ok
  | 55, _, _ => short55_ok
  | 56, _, _ => short56_ok
  | 57, _, _ => short57_ok
  | 58, _, _ => short58_ok
  | 59, _, _ => short59_ok
  | 60, _, _ => short60_ok
  | 61, _, _ => short61_ok
  | 62, _, _ => short62_ok
  | 63, _, _ => short63_ok
  | 64, _, _ => short64_ok
  | 65, _, _ => short65_ok
  | 66, _, _ => short66_ok
  | 67, _, _ => short67_ok
  | 68, _, _ => short68_ok
  | 69, _, _ => short69_ok
  | 70, _, _ => short70_ok
  | 71, _, _ => short71_ok
  | 72, _, _ => short72_ok
  | 73, _, _ => short73_ok
  | 74, _, _ => short74_ok
  | 75, _, _ => short75_ok
  | 76, _, _ => short76_ok
  | 77, _, _ => short77_ok
  | 78, _, _ => short78_ok
  | 79, _, _ => short79_ok
  | 80, _, _ => short80_ok
  | 81, _, _ => short81_ok
  | 82, _, _ => short82_ok
  | 83, _, _ => short83_ok
  | 84, _, _ => short84_ok
  | 85, _, _ => short85_ok
  | 86, _, _ => short86_ok
  | 87, _, _ => short87_ok
  | 88, _, _ => short88_ok
  | 89, _, _ => short89_ok
  | 90, _, _ => short90_ok
  | 91, _, _ => short91_ok
  | 92, _, _ => short92_ok
  | 93, _, _ => short93_ok
  | 94, _, _ => short94_ok
  | 95, _, _ => short95_ok
  | 96, _, _ => short96_ok
  | 97, _, _ => short97_ok
  | 98, _, _ => short98_ok
  | 99, _, _ => short99_ok
  | 100, _, _ => short100_ok
  | 101, _, _ => short101_ok
  | 102, _, _ => short102_ok
  | 103, _, _ => short103_ok
  | 104, _, _ => short104_ok
  | 105, _, _ => short105_ok
  | 106, _, _ => short106_ok
  | 107, _, _ => short107_ok
  | 108, _, _ => short108_ok
  | 109, _, _ => short109_ok
  | 110, _, _ => short110_ok
  | 111, _, _ => short111_ok
  | 112, _, _ => short112_ok
  | 113, _, _ => short113_ok
  | 114, _, _ => short114_ok
  | 115, _, _ => short115_ok
  | 116, _, _ => short116_ok
  | 117, _, _ => short117_ok
  | 118, _, _ => short118_ok
  | 119, _, _ => short119_ok
  | 120, _, _ => short120_ok
  | 121, _, _ => short121_ok
  | 122, _, _ => short122_ok
  | 123, _, _ => short123_ok
  | 124, _, _ => short124_ok
  | 125, _, _ => short125_ok
  | 126, _, _ => short126_ok
  | 127, _, _ => short127_ok
  | 128, _, _ => short128_ok
  | 129, _, _ => short129_ok
  | 130, _, _ => short130_ok
  | 131, _, _ => short131_ok
  | 132, _, _ => short132_ok
  | 133, _, _ => short133_ok
  | 134, _, _ => short134_ok
  | 135, _, _ => short135_ok
  | 48, _, h => absurd rfl h
  | _ + 136, h, _ => absurd h (by omega)

theorem hcode_raw (E : Env3) (hE : HCode E sJds) : HCode E rawJds :=
  ⟨hE.code, fun d hd => hE.jd d (by simp [rawJds, RAWRET] at hd; rcases hd with rfl | rfl <;> decide)⟩

/-- The state after absorbing an input of fewer than 136 bytes from the zero state. -/
theorem absorb_short (I : List Nat) (hn : I.length < 136) :
    absorb keccakF I = keccakF (xorBlock (fun _ => 0) (padBlock I)) := by
  unfold absorb
  rw [Nat.div_eq_of_lt hn]
  rfl

theorem squeeze_congr (S T : Nat → Nat) (n : Nat) (hn : n ≤ 136) (h : ∀ l, l < 17 → S l = T l) :
    squeeze S n = squeeze T n := by
  unfold squeeze
  apply List.map_congr_left
  intro j hj
  rw [List.mem_range] at hj
  rw [h _ (by omega)]

/-- **The helper on fewer than 136 bytes (not 48).** -/
theorem helper_short (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hn : I.length < 136)
    (h48 : I.length ≠ 48) (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  have hchk := shortCheck_all I.length hn h48
  unfold shortCheck at hchk
  split at hchk
  · next pc s hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hchk
    obtain ⟨hpc, h0⟩ := hchk
    subst hpc
    have hC := cdCtx_ok I hI hn E hcd hsz
    obtain ⟨st1, mem1, h1, r1⟩ := pRunS_ok (ρI I) E (cdCtx I.length) sJds hE hC (legShort I.length) 0 1026 ⟨[], memZ⟩ s []
      (fun _ => 0) rds buf ⟨trivial, memZ_ok _⟩ hr
    let S0 := xorBlock (fun _ => 0) (padBlock I)
    have hS0 : ∀ i, S0 i < 2 ^ 64 :=
      xorBlock_lt _ (fun _ => by decide) _ (fun x => getD_byte _ (padBlock_lt I hI) x)
    have h2 := r0_entry (ρI I) (σF I.length) S0 (fun i _ => hS0 i) (σF_ok I hI hn) OUTPUT (by decide) st1 mem1 s h1 h0
    obtain ⟨st2, mem2, h3, r2⟩ := rounds_runS (a0Of S0) (gOf OUTPUT mem1) E (hcode_raw E hE) rds buf st1 mem1 h2
    have h4 := out_run E hE out_ok _ (fun i hi => gOf_label OUTPUT mem1 _ i hi) st2 mem2 rds buf h3
    have e : squeeze (extL (kRC.foldl kRound (a0Of S0)) (gOf OUTPUT mem1)) 136 = shakeK I := by
      unfold shakeK shakeP
      rw [absorb_short I hn]
      apply squeeze_congr _ _ 136 (by decide)
      intro l hl
      rw [extL_lo _ _ _ (by omega)]
      exact lanes_fin S0 l
    rw [← e]
    exact run_end r1 (run_end r2 h4)
  · cases hchk

end MLDSA.KS.Helper
