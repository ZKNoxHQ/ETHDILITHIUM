/- SPDX-License-Identifier: MIT
   L23a: L2b's S/Short.lean for the helper V20 (written from it by hand: V20's 48-byte input enters the rounds at R0
   like every other input of fewer than 136 bytes, so 48 is no longer excluded). Run in a fresh frame whose calldata
   is the input, the code of the helper returns `shakeK` of the input: the first leg absorbs the padded block
   (checked for each length, S/ShortChecks*.lean), the 24 rounds permute it (S/ChainS.lean), the output leg returns
   the first 136 bytes of the state (S/Out.lean). -/
import L23a.H.S.ShortChecks0
import L23a.H.S.ShortChecks1
import L23a.H.S.ShortChecks2
import L23a.H.S.ShortChecks3
import L23a.H.S.ShortChecks4

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

theorem shortCheck_all : ∀ n, n < 136 → shortCheck n = true
  | 0, _ => short0_ok
  | 1, _ => short1_ok
  | 2, _ => short2_ok
  | 3, _ => short3_ok
  | 4, _ => short4_ok
  | 5, _ => short5_ok
  | 6, _ => short6_ok
  | 7, _ => short7_ok
  | 8, _ => short8_ok
  | 9, _ => short9_ok
  | 10, _ => short10_ok
  | 11, _ => short11_ok
  | 12, _ => short12_ok
  | 13, _ => short13_ok
  | 14, _ => short14_ok
  | 15, _ => short15_ok
  | 16, _ => short16_ok
  | 17, _ => short17_ok
  | 18, _ => short18_ok
  | 19, _ => short19_ok
  | 20, _ => short20_ok
  | 21, _ => short21_ok
  | 22, _ => short22_ok
  | 23, _ => short23_ok
  | 24, _ => short24_ok
  | 25, _ => short25_ok
  | 26, _ => short26_ok
  | 27, _ => short27_ok
  | 28, _ => short28_ok
  | 29, _ => short29_ok
  | 30, _ => short30_ok
  | 31, _ => short31_ok
  | 32, _ => short32_ok
  | 33, _ => short33_ok
  | 34, _ => short34_ok
  | 35, _ => short35_ok
  | 36, _ => short36_ok
  | 37, _ => short37_ok
  | 38, _ => short38_ok
  | 39, _ => short39_ok
  | 40, _ => short40_ok
  | 41, _ => short41_ok
  | 42, _ => short42_ok
  | 43, _ => short43_ok
  | 44, _ => short44_ok
  | 45, _ => short45_ok
  | 46, _ => short46_ok
  | 47, _ => short47_ok
  | 48, _ => short48_ok
  | 49, _ => short49_ok
  | 50, _ => short50_ok
  | 51, _ => short51_ok
  | 52, _ => short52_ok
  | 53, _ => short53_ok
  | 54, _ => short54_ok
  | 55, _ => short55_ok
  | 56, _ => short56_ok
  | 57, _ => short57_ok
  | 58, _ => short58_ok
  | 59, _ => short59_ok
  | 60, _ => short60_ok
  | 61, _ => short61_ok
  | 62, _ => short62_ok
  | 63, _ => short63_ok
  | 64, _ => short64_ok
  | 65, _ => short65_ok
  | 66, _ => short66_ok
  | 67, _ => short67_ok
  | 68, _ => short68_ok
  | 69, _ => short69_ok
  | 70, _ => short70_ok
  | 71, _ => short71_ok
  | 72, _ => short72_ok
  | 73, _ => short73_ok
  | 74, _ => short74_ok
  | 75, _ => short75_ok
  | 76, _ => short76_ok
  | 77, _ => short77_ok
  | 78, _ => short78_ok
  | 79, _ => short79_ok
  | 80, _ => short80_ok
  | 81, _ => short81_ok
  | 82, _ => short82_ok
  | 83, _ => short83_ok
  | 84, _ => short84_ok
  | 85, _ => short85_ok
  | 86, _ => short86_ok
  | 87, _ => short87_ok
  | 88, _ => short88_ok
  | 89, _ => short89_ok
  | 90, _ => short90_ok
  | 91, _ => short91_ok
  | 92, _ => short92_ok
  | 93, _ => short93_ok
  | 94, _ => short94_ok
  | 95, _ => short95_ok
  | 96, _ => short96_ok
  | 97, _ => short97_ok
  | 98, _ => short98_ok
  | 99, _ => short99_ok
  | 100, _ => short100_ok
  | 101, _ => short101_ok
  | 102, _ => short102_ok
  | 103, _ => short103_ok
  | 104, _ => short104_ok
  | 105, _ => short105_ok
  | 106, _ => short106_ok
  | 107, _ => short107_ok
  | 108, _ => short108_ok
  | 109, _ => short109_ok
  | 110, _ => short110_ok
  | 111, _ => short111_ok
  | 112, _ => short112_ok
  | 113, _ => short113_ok
  | 114, _ => short114_ok
  | 115, _ => short115_ok
  | 116, _ => short116_ok
  | 117, _ => short117_ok
  | 118, _ => short118_ok
  | 119, _ => short119_ok
  | 120, _ => short120_ok
  | 121, _ => short121_ok
  | 122, _ => short122_ok
  | 123, _ => short123_ok
  | 124, _ => short124_ok
  | 125, _ => short125_ok
  | 126, _ => short126_ok
  | 127, _ => short127_ok
  | 128, _ => short128_ok
  | 129, _ => short129_ok
  | 130, _ => short130_ok
  | 131, _ => short131_ok
  | 132, _ => short132_ok
  | 133, _ => short133_ok
  | 134, _ => short134_ok
  | 135, _ => short135_ok
  | _ + 136, h => absurd h (by omega)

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

/-- **The helper V20 on fewer than 136 bytes.** -/
theorem helper_short (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hn : I.length < 136)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  have hchk := shortCheck_all I.length hn
  unfold shortCheck at hchk
  split at hchk
  · next pc s hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hchk
    obtain ⟨hpc, h0⟩ := hchk
    subst hpc
    have hC := cdCtx_ok I hI hn E hcd hsz
    obtain ⟨st1, mem1, h1, r1⟩ := pRunS_ok (ρI I) E (cdCtx I.length) sJds hE hC (legShort I.length) 0 1000 ⟨[], memZ⟩ s []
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

end MLDSA.KS.Helper.V
