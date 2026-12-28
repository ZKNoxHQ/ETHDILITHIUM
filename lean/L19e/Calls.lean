/- SPDX-License-Identifier: MIT
   L19e: **the calls of the deployed DFQ44G3 to itself** (port of the host-independent part of L18f/Env.lean),
   every fact from `Env44G G3.TOP G3.N G3.ps E xs W s key addr dir` (L19e/Env.lean, the deployed runtime):
   * `selfKC`: every self-call frame holds the dispatch and the forward kernel (`KC44`);
   * `FwdSpec44G` / `fwdSpec44G3`: the three byte-level modes of the forward kernel (L19e/Fwd3.lean);
   * `fwd_resp_env`, `fwd_draw_env`, `fwd_hint_env`: the same, as answers of `E.toEnv.call s K`;
   * `term_env`: a self-call on 10,240 bytes with a selector below 256 answers `runCode QT44.termImage`;
   * `shake_env`, `helperCallM_env`: the inlined SHAKE256 helper on marked inputs;
   * `permEnv_env`: the raw Keccak-f permutation (`PermEnv E s keccakF`). -/
import L19e.Code3
import L19e.Env
import L16i.VerifyM

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy MLDSA.KS.Dec MLDSA.KS.Fwd MLDSA.KS.Deep
open MLDSA.KS.Host (PermEnv keccakF keccakF_lt encState encState_length)
open MLDSA.KS.Host.M (shakeM)
open MLDSA.KS.L5e (ZRange44 DrawOK44 drawC44 zcoef44)
open L3c (selfOfG)

/-- The code predicate of the self-call frames of DFQ44G3: the dispatch and the forward kernel. -/
def KC44 (F : Env3) : Prop := Disp44G F ∧ Kern44G3 F.toEnv

/-- The forward kernel of an ML-DSA-44 key-specific verifier, in the shape of L18b's `FwdSpec87G`. -/
structure FwdSpec44G (KC : Env3 → Prop) : Prop where
  hint : ∀ (E : Env3), KC E → selector E.toEnv.cd = 0xface6501 → E.cdsize = 116 →
    ∀ (mem : Nat → Nat) (rds : Nat),
      (∀ h, hintsNoble .l44 (L5e.idxOf44 E.toEnv.cd) (L5e.cntOf44 E.toEnv.cd) = some h →
        ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 128 ∧
          ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
      (hintsNoble .l44 (L5e.idxOf44 E.toEnv.cd) (L5e.cntOf44 E.toEnv.cd) = none →
        ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m'))
  resp : ∀ (E : Env3), KC E → selector E.toEnv.cd = 0xface6501 → E.cdsize = 582 → (∀ i, 582 ≤ i → E.toEnv.cd i = 0) →
    ∀ (mem : Nat → Nat) (rds : Nat),
      (ZRange44 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef44 E.toEnv.cd) B) ∧
      (¬ ZRange44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m'))
  draw : ∀ (E : Env3), KC E → selector E.toEnv.cd = 0xface6501 → E.cdsize = 160 → ∀ (js ss : Nat → Nat),
    (∀ i, i < 39 → DrawOK44 E.toEnv.cd i (js i) (ss i)) →
    ∀ (mem : Nat → Nat) (rds : Nat), (∀ a, 32 ≤ a → a < 2080 → mem a = 0) →
      ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC44 js ss) B

/-- **The forward kernel of DFQ44G3 as `FwdSpec44G`** (L19e/Fwd3.lean). -/
theorem fwdSpec44G3 : FwdSpec44G KC44 where
  hint F h hsel hsz mem rds := fwd44g3_hints_noble F h.1 h.2 hsel hsz mem rds
  resp F h hsel hsz hz mem rds := fwd44g3_resp F h.1 h.2 hsel hsz hz mem rds
  draw F h hsel hsz js ss hrec mem rds hmem := fwd44g3_draw F h.1 h.2 hsel hsz js ss hrec mem rds hmem

section
variable {E : Env3} {xs : Nat → Nat} {W : Codes} {s : Nat} {key : Key} {addr : Nat → Nat}
  {dir : Nat → List UInt8} (V : Env44G G3.TOP G3.N G3.ps E xs W s key addr dir)
include V

/-- The self-call frames of the deployed DFQ44G3 hold the dispatch and the forward kernel. -/
theorem selfKC (K : List Nat) : KC44 (selfOfG V.cm K) :=
  ⟨G3c.disp_of_rt _ s (V.selfCode K) (V.selfFrame K).jd (V.selfFrame K).self V.selfLt256,
    G3c.kern_of_rt _ s (V.selfCode K) (V.selfFrame K).jd⟩

/-- **The response mode of the deployed DFQ44G3 as a call**: 582 bytes with the kernel's selector. -/
theorem fwd_resp_env (K : List Nat) (hsel : selector (cdOfL K) = 0xface6501) (hl : K.length = 582) :
    (ZRange44 (cdOfL K) → ∃ B, E.toEnv.call s K = some B ∧ BlockOK (zcoef44 (cdOfL K)) B) ∧
    (¬ ZRange44 (cdOfL K) → E.toEnv.call s K = some (wordBytes 1)) := by
  have F := V.selfFrame K
  have hz : ∀ i, 582 ≤ i → (selfOfG V.cm K).toEnv.cd i = 0 := by
    intro i hi; rw [F.cd]; exact Helper.G.cdOfL_zero K i (by omega)
  obtain ⟨r1, r2⟩ := fwdSpec44G3.resp _ (selfKC V K) (by rw [F.cd]; exact hsel) (by rw [F.size, hl]) hz
    (fun _ => 0) 0
  rw [F.cd] at r1 r2
  exact ⟨fun h => by obtain ⟨B, m', hr, hok⟩ := r1 h; exact ⟨B, (V.selfRet3 K B m' hr).1, hok⟩,
    fun h => by obtain ⟨m', hr⟩ := r2 h; exact (V.selfRet3 K _ m' hr).1⟩

/-- **The draw mode of the deployed DFQ44G3 as a call**: 160 bytes, 39 draw records. -/
theorem fwd_draw_env (K : List Nat) (hsel : selector (cdOfL K) = 0xface6501) (hl : K.length = 160)
    (js ss : Nat → Nat) (hrec : ∀ i, i < 39 → DrawOK44 (cdOfL K) i (js i) (ss i)) :
    ∃ B, E.toEnv.call s K = some B ∧ BlockOK (drawC44 js ss) B := by
  have F := V.selfFrame K
  obtain ⟨B, m', hr, hok⟩ := fwdSpec44G3.draw _ (selfKC V K) (by rw [F.cd]; exact hsel) (by rw [F.size, hl])
    js ss (by rw [F.cd]; exact hrec) (fun _ => 0) 0 (fun _ _ _ => rfl)
  exact ⟨B, (V.selfRet3 K B m' hr).1, hok⟩

/-- **The hint mode of the deployed DFQ44G3 as a call**: 116 bytes, Noble's hint decoder. -/
theorem fwd_hint_env (K : List Nat) (hsel : selector (cdOfL K) = 0xface6501) (hl : K.length = 116) :
    (∀ h, hintsNoble .l44 (L5e.idxOf44 (cdOfL K)) (L5e.cntOf44 (cdOfL K)) = some h →
      ∃ B, E.toEnv.call s K = some B ∧ B.length = 128 ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (L5e.idxOf44 (cdOfL K)) (L5e.cntOf44 (cdOfL K)) = none →
      E.toEnv.call s K = some (wordBytes 1)) := by
  have F := V.selfFrame K
  obtain ⟨r1, r2⟩ := fwdSpec44G3.hint _ (selfKC V K) (by rw [F.cd]; exact hsel) (by rw [F.size, hl]) (fun _ => 0) 0
  rw [F.cd] at r1 r2
  exact ⟨fun h hh => by
      obtain ⟨B, ⟨m', hr⟩, hlen, hb⟩ := r1 h hh
      exact ⟨B, (V.selfRet3 K B m' hr).1, hlen, hb⟩,
    fun hh => by obtain ⟨m', hr⟩ := r2 hh; exact (V.selfRet3 K _ m' hr).1⟩

/-- **The terminal of the deployed DFQ44G3**: a call of the contract to itself on 10,240 bytes whose selector
    is below 256 answers what `runCode QT44.termImage` answers. -/
theorem term_env : ∀ I, I.length = 10240 → Dec.selector (cdOfL I) < 256 →
    E.toEnv.call s I = runCode QT44.termImage I := by
  intro I hl hsel
  have F := V.selfFrame I
  obtain ⟨m', hr, hc⟩ := term_route44 (selfOfG V.cm I) (selfKC V I).1
    (G3c.termRoute_of_rt _ s (V.selfCode I) F.jd) I F.cd hsel (by rw [F.size, hl])
  rw [(V.selfRet3 I _ m' hr).1, hc]

/-- **The inlined SHAKE256 helper of the deployed DFQ44G3** on marked inputs. -/
theorem shake_env (J : List Nat) (hb : J.length + 168 < 2 ^ 256) :
    E.toEnv.call s (wordBytes markG ++ J) = some (shakeM J) := by
  have F := V.selfFrame (wordBytes markG ++ J)
  have hl : (wordBytes markG ++ J).length = J.length + 32 := by
    rw [List.length_append, Helper.G.markG_len]; omega
  have D := (selfKC V (wordBytes markG ++ J)).1
  have d := shake_dispatch44 _ D (G3c.shakeRoute_of_rt _ s (V.selfCode _) F.jd)
    (by rw [F.cd]; exact MLDSA.KS.L4d.selector_mark J) (fun _ => 0) 0
  obtain ⟨buf, d4⟩ := reach4_of_reach3 _ _ _ [] d (by intro h; cases h)
  obtain ⟨m', buf', r⟩ := Helper.G.shakeImg_of_code _ (G3c.hcode_of_rt _ s (V.selfCode _) F.jd) J F.cd
    (by rw [F.size, hl]) hb D.self buf
  exact V.selfRet4 _ (by rw [hl]; omega) _ m' buf' (reach4_trans d4 r)

/-- **L16i's `HelperCallM` for the helper function of the code** (`hS`), at the address of deployment. -/
theorem helperCallM_env : L16i.HelperCallM E s L16i.hS := L16i.helperCallM_of E s (shake_env V)

/-- **The raw permutation of the deployed DFQ44G3** (`PermEnv … keccakF`). -/
theorem permEnv_env : PermEnv E s keccakF where
  perm S hS := by
    have F := V.selfFrame (encState S)
    have D := (selfKC V (encState S)).1
    have hsel : Dec.selector (selfOfG V.cm (encState S)).toEnv.cd < 256 := by
      rw [F.cd]; exact MLDSA.KS.L4e.selector_encState S (hS 0)
    have d := raw_dispatch44 _ D (G3c.termRoute_of_rt _ s (V.selfCode _) F.jd)
      (G3c.rawRoute_of_rt _ s (V.selfCode _) F.jd) hsel (by rw [F.size, encState_length]) (fun _ => 0) 0
    obtain ⟨buf, d4⟩ := reach4_of_reach3 _ _ _ [] d (by intro h; cases h)
    obtain ⟨m', bb, h⟩ := Helper.G.helper_raw _ (Helper.G.hcode_raw _ (G3c.hcode_of_rt _ s (V.selfCode _) F.jd)) S
      (fun i _ => hS i) F.cd (by rw [F.size, encState_length]) 800 _ (by decide) D.self 0 buf 0
    exact V.selfRet4 _ (by rw [encState_length]; decide) _ m' bb (reach4_trans d4 h)
  lanes S _ i := keccakF_lt S i
  cdz := V.cdz

end

end L19e
