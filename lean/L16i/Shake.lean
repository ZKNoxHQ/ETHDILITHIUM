/- SPDX-License-Identifier: MIT
   L16i: the answers of the SHAKE helper embedded in DFS44G3 / DFS44G3C, from the code of the deployed runtime.

   The host calls its own address (impl = helper = the address of deployment) with the marker word
   0xface6504 ‖ J. In that frame the dispatch (pc 0: PUSH32 self, ADDRESS EQ, JUMPI 802; 803: the selector is not
   0xface6501; 819: it is 0xface6504, JUMPI 1134) reaches the JUMPDEST 1134 with the stack [0xface6504, self], and
   from 1135 on the runtime holds L4e's helper relocated by +5 (`Helper.GS`, the port L16i/HK of L4e). There the
   frame returns `shakeM J` (`Helper.GS.helper_shake_all`).

   * `RtS/RtC.hk_of_rt`: `Helper.GS.HCode` (the bytes [861, 18312) and the jump destinations of the SHAKE route) for a
     frame running the runtime that the constructor returns (one kernel check `natOK`, JUMPDEST analysis of L16d).
   * `shake_run`: from pc 0 to RETURN of `shakeM J`, for |J| + 168 < 2^256.
   * `call_shakeS/C`: with L3c's self-call model `CallModelG` (a self-call runs one frame of the runtime; its Evm4
     result is the answer for inputs below 2^256 − 136 bytes), `call self (wordBytes markG ++ J) = some (shakeM J)`
     for every J with |J| + 168 < 2^256. No hypothesis on longer inputs is used (the host's inputs have 32 and 98
     bytes after the marker). -/
import L16i.HK.UMain
import L16d.Headline
import L3c.World
import L4d.ShakeG
import L4e.World

set_option autoImplicit false

namespace L16i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deploy L3c MLDSA.KS.Q
open MLDSA.KS.Host.M (shakeM)
open MLDSA.KS.Host (encState keccakF)
open L16d.H (HCode hA bA s33 k33 r33 s803 k803 r803 s819 k819 r819 s830 k830 r830 s845 k845 r845)


/-! The dispatch of a marked call. -/

/-- From pc 0 to the first byte of the embedded helper (1135), for a frame of the contract at its own address whose
    selector is 0xface6504. -/
theorem shake_dispatch (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (hself : E.self = impl) (hsel : wshr 224 (cdword E.toEnv.cd 0) = 0xface6504)
    (b1134 : E.toEnv.code 1134 = 0x5b) (j1134 : E.toEnv.jd 1134 = true) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨0, [], mem, rds⟩ buf ⟨1135, [0xface6504, impl], mem, rds⟩ buf := by
  have s : Run E ⟨0, [], mem, rds⟩ buf _ _ := run_imm E 0 33 rfl impl C.implLt _ _ _ _ C.i0
  replace s := run_trans s (run_seg E 33 hA C.a 0 s33 6 k33 33 39 rfl rfl _ _ _ _ _ _ (r33 E _ _ _))
  replace s := run_trans s (run_jumpi_yes E 39 802 _ _ _ _ _ (byteAt E 33 hA C.a 6 87 39 (bA (6, 87) (by decide)) rfl)
    (by rw [hself, if_pos rfl]; decide) (C.jd 802 (by decide)))
  replace s := run_trans s (run_jumpdest E 802 803 rfl _ _ _ _ (byteAt E 33 hA C.a 769 91 802 (bA (769, 91) (by decide)) rfl))
  replace s := run_trans s (run_seg E 33 hA C.a 770 s803 15 k803 803 818 rfl rfl _ _ _ _ _ _ (r803 E _ _))
  replace s := run_trans s (run_jumpi_no E 818 819 rfl _ _ _ _ _ _ (byteAt E 33 hA C.a 785 87 818 (bA (785, 87) (by decide)) rfl)
    (by rw [hsel]; decide))
  replace s := run_trans s (run_seg E 33 hA C.a 786 s819 10 k819 819 829 rfl rfl _ _ _ _ _ _ (r819 E _ _ _))
  replace s := run_trans s (run_jumpi_yes E 829 0x46e _ _ _ _ _ (byteAt E 33 hA C.a 796 87 829 (bA (796, 87) (by decide)) rfl)
    (by rw [hsel]; decide) j1134)
  replace s := run_trans s (run_jumpdest E 0x46e 1135 rfl _ _ _ _ b1134)
  rw [hsel] at s
  exact s

/-- **The embedded helper from pc 0**: a frame of the contract at its own address, holding the host regions of
    L16d and the helper image, with calldata `marker ++ J`, returns `shakeM J`. -/
theorem shake_run (F : Env3) (impl helper fw ksz kof : Nat) (C : HCode F impl helper fw ksz kof)
    (K : Helper.GS.HCode F Helper.GS.sJds) (hself : F.self = impl)
    (b1134 : F.toEnv.code 1134 = 0x5b) (j1134 : F.toEnv.jd 1134 = true)
    (J : List Nat) (hcd : F.toEnv.cd = cdOfL (wordBytes markG ++ J)) (hsz : F.cdsize = J.length + 32)
    (hb : J.length + 168 < 2 ^ 256) (buf : List Nat) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ buf (.ret (shakeM J)) := by
  have hsel : wshr 224 (cdword F.toEnv.cd 0) = 0xface6504 := by
    rw [hcd]; exact L4d.selector_mark J
  have d := shake_dispatch F impl helper fw ksz kof C hself hsel b1134 j1134 (fun _ => 0) 0 buf
  have h := Helper.GS.helper_shake_all F K (J.map (· % 256)) (MLDSA.KS.Helper.map_mod_bytes J)
    (by rw [List.length_map]; exact hb) (by rw [hcd]; exact Helper.GS.cdOfL_mI_mod J)
    (by rw [hsz, List.length_map]) 0xface6504 impl (by decide) C.implLt 0 buf
  exact run_end d h



/-! The raw permutation route (an 800-byte call whose selector is below 256). -/

/-- From pc 0 to the raw route at 861 (DFQ65G3's raw entry 870 moved by -9), stack [800, self]. -/
theorem raw_dispatch (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (hself : E.self = impl) (hsel : wshr 224 (cdword E.toEnv.cd 0) < 256) (hsz : E.cdsize = 800)
    (j844 : E.toEnv.jd 844 = true) (j861 : E.toEnv.jd 861 = true) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, [], mem, rds⟩ buf ⟨861, [800, impl], mem, rds⟩ buf := by
  have n1 : ¬ (0xface6501 = wshr 224 (cdword E.toEnv.cd 0)) :=
    fun h => by rw [← h] at hsel; exact absurd hsel (by decide)
  have n4 : ¬ (0xface6504 = wshr 224 (cdword E.toEnv.cd 0)) :=
    fun h => by rw [← h] at hsel; exact absurd hsel (by decide)
  have s : Run E ⟨0, [], mem, rds⟩ buf _ _ := run_imm E 0 33 rfl impl C.implLt _ _ _ _ C.i0
  replace s := run_trans s (run_seg E 33 hA C.a 0 s33 6 k33 33 39 rfl rfl _ _ _ _ _ _ (r33 E _ _ _))
  replace s := run_trans s (run_jumpi_yes E 39 802 _ _ _ _ _ (byteAt E 33 hA C.a 6 87 39 (bA (6, 87) (by decide)) rfl)
    (by rw [hself, if_pos rfl]; decide) (C.jd 802 (by decide)))
  replace s := run_trans s (run_jumpdest E 802 803 rfl _ _ _ _ (byteAt E 33 hA C.a 769 91 802 (bA (769, 91) (by decide)) rfl))
  replace s := run_trans s (run_seg E 33 hA C.a 770 s803 15 k803 803 818 rfl rfl _ _ _ _ _ _ (r803 E _ _))
  replace s := run_trans s (run_jumpi_no E 818 819 rfl _ _ _ _ _ _ (byteAt E 33 hA C.a 785 87 818 (bA (785, 87) (by decide)) rfl)
    (if_neg n1))
  replace s := run_trans s (run_seg E 33 hA C.a 786 s819 10 k819 819 829 rfl rfl _ _ _ _ _ _ (r819 E _ _ _))
  replace s := run_trans s (run_jumpi_no E 829 830 rfl _ _ _ _ _ _ (byteAt E 33 hA C.a 796 87 829 (bA (796, 87) (by decide)) rfl)
    (if_neg n4))
  replace s := run_trans s (run_seg E 33 hA C.a 797 s830 8 k830 830 838 rfl rfl _ _ _ _ _ _ (r830 E _ _ _))
  replace s := run_trans s (run_jumpi_yes E 838 844 _ _ _ _ _ (byteAt E 33 hA C.a 805 87 838 (bA (805, 87) (by decide)) rfl)
    (by rw [if_pos hsel]; decide) j844)
  replace s := run_trans s (run_jumpdest E 844 845 rfl _ _ _ _ (byteAt E 33 hA C.a 811 91 844 (bA (811, 91) (by decide)) rfl))
  replace s := run_trans s (run_seg E 33 hA C.a 812 s845 10 k845 845 855 rfl rfl _ _ _ _ _ _ (r845 E _ _ _))
  replace s := run_trans s (run_jumpi_yes E 855 861 _ _ _ _ _ (byteAt E 33 hA C.a 822 87 855 (bA (822, 87) (by decide)) rfl)
    (by rw [hsz, if_pos rfl]; decide) j861)
  rw [hsz] at s
  exact s

/-- **The raw permutation from pc 0**: a frame of the contract at its own address with an encoded state of 25
    lanes as calldata returns the encoding of `keccakF` of the state. -/
theorem raw_run (F : Env3) (impl helper fw ksz kof : Nat) (C : HCode F impl helper fw ksz kof)
    (K : Helper.GS.HCode F Helper.GS.sJds) (hself : F.self = impl)
    (j844 : F.toEnv.jd 844 = true) (j861 : F.toEnv.jd 861 = true)
    (S : Nat → Nat) (hS : ∀ i, S i < 2 ^ 64) (hcd : F.toEnv.cd = cdOfL (encState S)) (hsz : F.cdsize = 800)
    (buf : List Nat) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ buf (.ret (encState (keccakF S))) := by
  have hsel : wshr 224 (cdword F.toEnv.cd 0) < 256 := by
    rw [hcd]; exact MLDSA.KS.L4e.selector_encState S (hS 0)
  have d := raw_dispatch F impl helper fw ksz kof C hself hsel hsz j844 j861 (fun _ => 0) 0 buf
  exact run_end d (Helper.GS.helper_raw F (Helper.GS.hcode_raw F K) S (fun i _ => hS i) hcd hsz 800 impl (by decide)
    C.implLt 0 buf)

/-! The deployed DFS44G3. -/

namespace RtS
open L16d (ps)

theorem r_helper : natOK L16d.TOP L16d.S.N ps 861 17451 Helper.GS.gN = true := by decide +kernel
theorem r_b1134 : segOK L16d.TOP L16d.S.N ps 1134 [0x5b] = true := by decide +kernel
theorem jd_more : (1134 :: 844 :: 861 :: Helper.GS.sJds).all (L16d.S.jds.contains ·) = true := by decide

/-- The bytes [861, 18312) of the runtime of DFS44G3 are the helper image, with the jump destinations of the
    SHAKE route. -/
theorem hk_of_rt (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.S.N ps s).getD p 0) (hj : JdOK F) :
    Helper.GS.HCode F Helper.GS.sJds where
  code p h1 h2 := by
    have e := code_nat L16d.TOP L16d.S.N ps s _ hc 861 17451 Helper.GS.gN r_helper (p - 861)
      (by simp only [Helper.GS.gBase, Helper.GS.gLen] at h1 h2; omega)
    rw [show 861 + (p - 861) = p by simp only [Helper.GS.gBase] at h1; omega] at e
    rw [e]
    unfold nthB Helper.GS.gByte
    simp only [Helper.GS.gBase, Helper.GS.gLen] at h1 h2 ⊢
    rw [show 861 + 17451 - 1 - p = 17451 - 1 - (p - 861) by omega, Nat.pow_mul]
  jd d hd := jd_of_chain_all L16d.TOP L16d.S.N ps s F hc hj L16d.S.jds L16d.S.chain_all _ jd_more d (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ hd)))

theorem j1134 (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.S.N ps s).getD p 0) (hj : JdOK F) :
    F.toEnv.jd 1134 = true :=
  jd_of_chain_all L16d.TOP L16d.S.N ps s F hc hj L16d.S.jds L16d.S.chain_all _ jd_more 1134 (by decide)

theorem j844 (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.S.N ps s).getD p 0) (hj : JdOK F) :
    F.toEnv.jd 844 = true :=
  jd_of_chain_all L16d.TOP L16d.S.N ps s F hc hj L16d.S.jds L16d.S.chain_all _ jd_more 844 (by decide)

theorem j861 (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.S.N ps s).getD p 0) (hj : JdOK F) :
    F.toEnv.jd 861 = true :=
  jd_of_chain_all L16d.TOP L16d.S.N ps s F hc hj L16d.S.jds L16d.S.chain_all _ jd_more 861 (by decide)

/-- **The helper's answers of the deployed DFS44G3**: with L3c's self-call model, the call of the contract to
    itself on the marker word and J (|J| + 168 < 2^256) answers `shakeM J`. -/
theorem call_shake (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3) (CM : CallModelG E W C.self)
    (J : List Nat) (hb : J.length + 168 < 2 ^ 256) :
    E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J) := by
  obtain ⟨-, -, hout⟩ := L16d.deployS_returns C D out made hret
  have hs : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨hF, -, h4⟩ := selfOfG_spec CM (wordBytes markG ++ J)
  have hcF : ∀ p, (selfOfG CM (wordBytes markG ++ J)).toEnv.code p = (rtO L16d.TOP L16d.S.N ps C.self).getD p 0 :=
    fun p => by rw [hF.code, hW.self, hout]
  have hl : (wordBytes markG ++ J).length = J.length + 32 := by
    rw [List.length_append, Helper.GS.markG_len]; omega
  obtain ⟨m', buf', r⟩ := shake_run _ C.self C.self C.self _ _ (L16d.S.hcode_of_rt _ C.self hcF hF.jd hs)
    (hk_of_rt _ C.self hcF hF.jd) hF.self (code_seg L16d.TOP L16d.S.N ps C.self _ hcF 1134 0x5b r_b1134)
    (j1134 _ C.self hcF hF.jd) J hF.cd (by rw [hF.size, hl]) hb [] 0
  exact h4 (by rw [hl]; omega) _ m' buf' r

end RtS

/-! The deployed DFS44G3C. -/

namespace RtC
open L16d (ps)

theorem r_helper : natOK L16d.TOP L16d.C.N ps 861 17451 Helper.GS.gN = true := by decide +kernel
theorem r_b1134 : segOK L16d.TOP L16d.C.N ps 1134 [0x5b] = true := by decide +kernel
theorem jd_more : (1134 :: 844 :: 861 :: Helper.GS.sJds).all (L16d.C.jds.contains ·) = true := by decide

/-- The bytes [861, 18312) of the runtime of DFS44G3C are the helper image, with the jump destinations of the
    SHAKE route. -/
theorem hk_of_rt (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.C.N ps s).getD p 0) (hj : JdOK F) :
    Helper.GS.HCode F Helper.GS.sJds where
  code p h1 h2 := by
    have e := code_nat L16d.TOP L16d.C.N ps s _ hc 861 17451 Helper.GS.gN r_helper (p - 861)
      (by simp only [Helper.GS.gBase, Helper.GS.gLen] at h1 h2; omega)
    rw [show 861 + (p - 861) = p by simp only [Helper.GS.gBase] at h1; omega] at e
    rw [e]
    unfold nthB Helper.GS.gByte
    simp only [Helper.GS.gBase, Helper.GS.gLen] at h1 h2 ⊢
    rw [show 861 + 17451 - 1 - p = 17451 - 1 - (p - 861) by omega, Nat.pow_mul]
  jd d hd := jd_of_chain_all L16d.TOP L16d.C.N ps s F hc hj L16d.C.jds L16d.C.chain_all _ jd_more d (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ hd)))

theorem j1134 (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.C.N ps s).getD p 0) (hj : JdOK F) :
    F.toEnv.jd 1134 = true :=
  jd_of_chain_all L16d.TOP L16d.C.N ps s F hc hj L16d.C.jds L16d.C.chain_all _ jd_more 1134 (by decide)

theorem j844 (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.C.N ps s).getD p 0) (hj : JdOK F) :
    F.toEnv.jd 844 = true :=
  jd_of_chain_all L16d.TOP L16d.C.N ps s F hc hj L16d.C.jds L16d.C.chain_all _ jd_more 844 (by decide)

theorem j861 (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.C.N ps s).getD p 0) (hj : JdOK F) :
    F.toEnv.jd 861 = true :=
  jd_of_chain_all L16d.TOP L16d.C.N ps s F hc hj L16d.C.jds L16d.C.chain_all _ jd_more 861 (by decide)

/-- **The helper's answers of the deployed DFS44G3C**: with L3c's self-call model, the call of the contract to
    itself on the marker word and J (|J| + 168 < 2^256) answers `shakeM J`. -/
theorem call_shake (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3) (CM : CallModelG E W C.self)
    (J : List Nat) (hb : J.length + 168 < 2 ^ 256) :
    E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J) := by
  obtain ⟨-, -, hout⟩ := L16d.deployC_returns C D out made hret
  have hs : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨hF, -, h4⟩ := selfOfG_spec CM (wordBytes markG ++ J)
  have hcF : ∀ p, (selfOfG CM (wordBytes markG ++ J)).toEnv.code p = (rtO L16d.TOP L16d.C.N ps C.self).getD p 0 :=
    fun p => by rw [hF.code, hW.self, hout]
  have hl : (wordBytes markG ++ J).length = J.length + 32 := by
    rw [List.length_append, Helper.GS.markG_len]; omega
  obtain ⟨m', buf', r⟩ := shake_run _ C.self C.self C.self _ _ (L16d.C.hcode_of_rt _ C.self hcF hF.jd hs)
    (hk_of_rt _ C.self hcF hF.jd) hF.self (code_seg L16d.TOP L16d.C.N ps C.self _ hcF 1134 0x5b r_b1134)
    (j1134 _ C.self hcF hF.jd) J hF.cd (by rw [hF.size, hl]) hb [] 0
  exact h4 (by rw [hl]; omega) _ m' buf' r

end RtC

end L16i
