/- SPDX-License-Identifier: MIT
   L20a: **the forward kernel paths of DFQ44G2 from byte 0 and its calls to itself** (L19e/Fwd3.lean and
   L19e/Calls.lean for DFQ44G2), every fact from `Env44G G2.TOP G2.N G2.ps E xs W s key addr dir` (L19e/Env.lean,
   the deployed runtime):
   * `fwd44g2_resp`, `_draw`, `_raw`, `_hints`, `_hints_noble`: L5e's `dfq44x2_response`, `dfq44x2_draw`,
     `dfq44x2_hints(_noble)` and L5c's `dfq44x2_raw` for DFQ44G2 (dispatch `Disp44G`, kernel `Kern44G2`: DFQ44X2's
     kernel at 37346, L20a/X2At.lean; hint decoder at 48867, L19e/H2*);
   * `selfKC2`: every self-call frame holds the dispatch and the forward kernel (`KC44G2`);
   * `fwdSpec44G2`: the three byte-level modes of the forward kernel (`L19e.FwdSpec44G KC44G2`);
   * `fwd_resp_env2`, `fwd_draw_env2`, `fwd_hint_env2`: the same, as answers of `E.toEnv.call s K`;
   * `term_env2`: a self-call on 10,240 bytes with a selector below 256 answers `runCode QT44.termImage`;
   * `shake_env2`, `helperCallM_env2`: the inlined SHAKE256 helper on marked inputs;
   * `permEnv_env2`: the raw Keccak-f permutation (`PermEnv E s keccakF`). -/
import L20a.Code2
import L19e.Calls
import L16i.VerifyM

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy MLDSA.KS.Dec MLDSA.KS.Fwd MLDSA.KS.Deep
open MLDSA.KS.Host (PermEnv keccakF keccakF_lt encState encState_length)
open MLDSA.KS.Host.M (shakeM)
open MLDSA.KS.L5e (ZRange44 DrawOK44 drawC44 zcoef44)
open L3c (selfOfG)
open L19e (Disp44G Env44G FwdSpec44G g44_dispatch term_route44 shake_dispatch44 raw_dispatch44)
open MLDSA.KS.Inv (pk)

/-! ## The paths from byte 0 -/

/-- DFQ44G2 called with the selector 0xface6501 and one polynomial of the response (582 bytes): the
    transformed block when every coefficient is in range, the word 1 otherwise. -/
theorem fwd44g2_resp (E : Env3) (D : Disp44G E) (K : Kern44G2 E)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 582) (hz : ∀ i, 582 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange44 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef44 E.toEnv.cd) B) ∧
    (¬ ZRange44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := g44_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := x2_response E 37346 (by decide) K.code hsz hz _ mem rds
  exact ⟨fun h => by obtain ⟨B, m', hB, hok⟩ := r1 h; exact ⟨B, m', reach3_trans d hB, hok⟩,
    fun h => by obtain ⟨m', hB⟩ := r2 h; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ44G2 called with the selector 0xface6501 and a draw record of 160 bytes (39 draws). -/
theorem fwd44g2_draw (E : Env3) (D : Disp44G E) (K : Kern44G2 E)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 160) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 39 → DrawOK44 E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC44 js ss) B := by
  obtain ⟨B, m', hB, hok⟩ := x2_draw E 37346 (by decide) K.code hsz js ss hrec _ mem rds hmem
  exact ⟨B, m', reach3_trans (g44_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ44G2 called with the selector 0xface6501 and a raw challenge (a size other than 582, 116, 160). -/
theorem fwd44g2_raw (E : Env3) (D : Disp44G E) (K : Kern44G2 E)
    (hsel : selector E.toEnv.cd = 0xface6501)
    (h582 : E.cdsize ≠ 582) (h116 : E.cdsize ≠ 116) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨B, m', hB, hok⟩ := x2_raw E 37346 (by decide) K.code h582 h116 h160 c hcq hraw _ mem rds
  exact ⟨B, m', reach3_trans (g44_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ44G2 called with the selector 0xface6501 and a hint section of 116 bytes. -/
theorem fwd44g2_hints (E : Env3) (D : Disp44G E) (K : Kern44G2 E)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 116) (mem : Nat → Nat) (rds : Nat) :
    (L5e.HintAcc44 E.toEnv.cd →
      ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ L5e.HintOut44 E.toEnv.cd B) ∧
    (¬ L5e.HintAcc44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := reach3_trans (g44_dispatch E D hsel mem rds)
    (to_hintsX E 37346 (by decide) K.code (K.hint.dest _ (by decide)) hsz _ mem rds)
  obtain ⟨r1, r2⟩ := L19e.H2.hints44_from E K.hint hsz [selector E.toEnv.cd, E.self] mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans d hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ44G2 called with the selector 0xface6501 and a hint section of 116 bytes: the four rows of
    Noble's decoder as masks, or the word 1 when Noble's decoder rejects the section. -/
theorem fwd44g2_hints_noble (E : Env3) (D : Disp44G E) (K : Kern44G2 E)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 116) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l44 (L5e.idxOf44 E.toEnv.cd) (L5e.cntOf44 E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 128 ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (L5e.idxOf44 E.toEnv.cd) (L5e.cntOf44 E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := fwd44g2_hints E D K hsel hsz mem rds
  exact L5e.noble_of_acc44 E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

/-- The code predicate of the self-call frames of DFQ44G2: the dispatch and the forward kernel. -/
def KC44G2 (F : Env3) : Prop := Disp44G F ∧ Kern44G2 F

/-- **The forward kernel of DFQ44G2 as `FwdSpec44G`** (L19e's statement of the three modes). -/
theorem fwdSpec44G2 : FwdSpec44G KC44G2 where
  hint F h hsel hsz mem rds := fwd44g2_hints_noble F h.1 h.2 hsel hsz mem rds
  resp F h hsel hsz hz mem rds := fwd44g2_resp F h.1 h.2 hsel hsz hz mem rds
  draw F h hsel hsz js ss hrec mem rds hmem := fwd44g2_draw F h.1 h.2 hsel hsz js ss hrec mem rds hmem

section
variable {E : Env3} {xs : Nat → Nat} {W : Codes} {s : Nat} {key : Key} {addr : Nat → Nat}
  {dir : Nat → List UInt8} (V : Env44G L19e.G2.TOP L19e.G2.N L19e.G2.ps E xs W s key addr dir)
include V

/-- The self-call frames of the deployed DFQ44G2 hold the dispatch and the forward kernel. -/
theorem selfKC2 (K : List Nat) : KC44G2 (selfOfG V.cm K) :=
  ⟨G2c.disp_of_rt _ s (V.selfCode K) (V.selfFrame K).jd (V.selfFrame K).self V.selfLt256,
    G2c.kern_of_rt _ s (V.selfCode K) (V.selfFrame K).jd⟩

/-- **The response mode of the deployed DFQ44G2 as a call**: 582 bytes with the kernel's selector. -/
theorem fwd_resp_env2 (K : List Nat) (hsel : selector (cdOfL K) = 0xface6501) (hl : K.length = 582) :
    (ZRange44 (cdOfL K) → ∃ B, E.toEnv.call s K = some B ∧ BlockOK (zcoef44 (cdOfL K)) B) ∧
    (¬ ZRange44 (cdOfL K) → E.toEnv.call s K = some (wordBytes 1)) := by
  have F := V.selfFrame K
  have hz : ∀ i, 582 ≤ i → (selfOfG V.cm K).toEnv.cd i = 0 := by
    intro i hi; rw [F.cd]; exact Helper.G.cdOfL_zero K i (by omega)
  obtain ⟨r1, r2⟩ := fwdSpec44G2.resp _ (selfKC2 V K) (by rw [F.cd]; exact hsel) (by rw [F.size, hl]) hz
    (fun _ => 0) 0
  rw [F.cd] at r1 r2
  exact ⟨fun h => by obtain ⟨B, m', hr, hok⟩ := r1 h; exact ⟨B, (V.selfRet3 K B m' hr).1, hok⟩,
    fun h => by obtain ⟨m', hr⟩ := r2 h; exact (V.selfRet3 K _ m' hr).1⟩

/-- **The draw mode of the deployed DFQ44G2 as a call**: 160 bytes, 39 draw records. -/
theorem fwd_draw_env2 (K : List Nat) (hsel : selector (cdOfL K) = 0xface6501) (hl : K.length = 160)
    (js ss : Nat → Nat) (hrec : ∀ i, i < 39 → DrawOK44 (cdOfL K) i (js i) (ss i)) :
    ∃ B, E.toEnv.call s K = some B ∧ BlockOK (drawC44 js ss) B := by
  have F := V.selfFrame K
  obtain ⟨B, m', hr, hok⟩ := fwdSpec44G2.draw _ (selfKC2 V K) (by rw [F.cd]; exact hsel) (by rw [F.size, hl])
    js ss (by rw [F.cd]; exact hrec) (fun _ => 0) 0 (fun _ _ _ => rfl)
  exact ⟨B, (V.selfRet3 K B m' hr).1, hok⟩

/-- **The hint mode of the deployed DFQ44G2 as a call**: 116 bytes, Noble's hint decoder. -/
theorem fwd_hint_env2 (K : List Nat) (hsel : selector (cdOfL K) = 0xface6501) (hl : K.length = 116) :
    (∀ h, hintsNoble .l44 (L5e.idxOf44 (cdOfL K)) (L5e.cntOf44 (cdOfL K)) = some h →
      ∃ B, E.toEnv.call s K = some B ∧ B.length = 128 ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (L5e.idxOf44 (cdOfL K)) (L5e.cntOf44 (cdOfL K)) = none →
      E.toEnv.call s K = some (wordBytes 1)) := by
  have F := V.selfFrame K
  obtain ⟨r1, r2⟩ := fwdSpec44G2.hint _ (selfKC2 V K) (by rw [F.cd]; exact hsel) (by rw [F.size, hl]) (fun _ => 0) 0
  rw [F.cd] at r1 r2
  exact ⟨fun h hh => by
      obtain ⟨B, ⟨m', hr⟩, hlen, hb⟩ := r1 h hh
      exact ⟨B, (V.selfRet3 K B m' hr).1, hlen, hb⟩,
    fun hh => by obtain ⟨m', hr⟩ := r2 hh; exact (V.selfRet3 K _ m' hr).1⟩

/-- **The terminal of the deployed DFQ44G2**: a call of the contract to itself on 10,240 bytes whose selector
    is below 256 answers what `runCode QT44.termImage` answers. -/
theorem term_env2 : ∀ I, I.length = 10240 → Dec.selector (cdOfL I) < 256 →
    E.toEnv.call s I = runCode QT44.termImage I := by
  intro I hl hsel
  have F := V.selfFrame I
  obtain ⟨m', hr, hc⟩ := term_route44 (selfOfG V.cm I) (selfKC2 V I).1
    (G2c.termRoute_of_rt _ s (V.selfCode I) F.jd) I F.cd hsel (by rw [F.size, hl])
  rw [(V.selfRet3 I _ m' hr).1, hc]

/-- **The inlined SHAKE256 helper of the deployed DFQ44G2** on marked inputs. -/
theorem shake_env2 (J : List Nat) (hb : J.length + 168 < 2 ^ 256) :
    E.toEnv.call s (wordBytes markG ++ J) = some (shakeM J) := by
  have F := V.selfFrame (wordBytes markG ++ J)
  have hl : (wordBytes markG ++ J).length = J.length + 32 := by
    rw [List.length_append, Helper.G.markG_len]; omega
  have D := (selfKC2 V (wordBytes markG ++ J)).1
  have d := shake_dispatch44 _ D (G2c.shakeRoute_of_rt _ s (V.selfCode _) F.jd)
    (by rw [F.cd]; exact MLDSA.KS.L4d.selector_mark J) (fun _ => 0) 0
  obtain ⟨buf, d4⟩ := reach4_of_reach3 _ _ _ [] d (by intro h; cases h)
  obtain ⟨m', buf', r⟩ := Helper.G.shakeImg_of_code _ (G2c.hcode_of_rt _ s (V.selfCode _) F.jd) J F.cd
    (by rw [F.size, hl]) hb D.self buf
  exact V.selfRet4 _ (by rw [hl]; omega) _ m' buf' (reach4_trans d4 r)

/-- **L16i's `HelperCallM` for the helper function of the code** (`hS`), at the address of deployment. -/
theorem helperCallM_env2 : L16i.HelperCallM E s L16i.hS := L16i.helperCallM_of E s (shake_env2 V)

/-- **The raw permutation of the deployed DFQ44G2** (`PermEnv … keccakF`). -/
theorem permEnv_env2 : PermEnv E s keccakF where
  perm S hS := by
    have F := V.selfFrame (encState S)
    have D := (selfKC2 V (encState S)).1
    have hsel : Dec.selector (selfOfG V.cm (encState S)).toEnv.cd < 256 := by
      rw [F.cd]; exact MLDSA.KS.L4e.selector_encState S (hS 0)
    have d := raw_dispatch44 _ D (G2c.termRoute_of_rt _ s (V.selfCode _) F.jd)
      (G2c.rawRoute_of_rt _ s (V.selfCode _) F.jd) hsel (by rw [F.size, encState_length]) (fun _ => 0) 0
    obtain ⟨buf, d4⟩ := reach4_of_reach3 _ _ _ [] d (by intro h; cases h)
    obtain ⟨m', bb, h⟩ := Helper.G.helper_raw _ (Helper.G.hcode_raw _ (G2c.hcode_of_rt _ s (V.selfCode _) F.jd)) S
      (fun i _ => hS i) F.cd (by rw [F.size, encState_length]) 800 _ (by decide) D.self 0 buf 0
    exact V.selfRet4 _ (by rw [encState_length]; decide) _ m' bb (reach4_trans d4 h)
  lanes S _ i := keccakF_lt S i
  cdz := V.cdz

end

end L20a
