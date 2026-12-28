/- SPDX-License-Identifier: MIT
   L18f: **every field of the corrected host environment of DFQ87G3, from the deployment** (L18c's `Env87G`).

   For the frame E of a call of the deployed DFQ87G3 at s (`V : Env87G G3.TOP G3.N G3.ps E xs W s key addr dir`):
   * the self-call frames `selfOfG V.cm K` (L3c's `CallModelG`) run the runtime at s with its JUMPDEST analysis, so
     they hold the dispatch, the routes, the forward kernel, the terminal and the inlined helper (L18f/Code.lean);
   * `KC87 F := Disp87G F ∧ Kern87G3 F.toEnv` (L18a); `fwdSpec87G3 : FwdSpec87G KC87` (L18a's `fwd87g3_hints_noble`,
     `fwd87g3_resp`, `fwd87g3_draw`, field by field); `FwdRaw87G KC87` is L18e's `fwdRaw87G_of`;
   * `selfCall_env`: L18b's `SelfCall87G E s KC87 (selfOfG V.cm)` (the Evm3 clause of `CallModelG.self`);
   * `term_env`: the call of s on 8,192 bytes with a selector below 256 answers `runCode QT87.termImage` (the
     terminal route, `term_route87`);
   * `shake_env` / `helperCallM_env`: L16i's `HelperCallM E s hS` — the marked inputs `markG ‖ J`, |J| + 168 < 2^256,
     answer `shakeM J` (`shake_dispatch87`, then L4e's `shakeImg_of_code` on the helper bytes [870, 18307), Evm4
     clause of `CallModelG.self`). Only marked inputs: L16i showed that the unmarked `HelperCall` is not derivable;
   * `permEnv_env`: `PermEnv E s keccakF` (the raw route, then L4e's `helper_raw`);
   * `hostEnvS_env`: L18f's `HostEnv87G3S E xs key hS s s s s KC87 (selfOfG V.cm) addr dir` (host code from the
     image, tail `tailSpec87G3S_env`, key fields from `KeyReg87G`). -/
import L18f.Code
import L18f.TailS
import L18e.Refill
import L18d.Acvp
import L16i.VerifyM

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L18f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy
open MLDSA.KS.L18a (Disp87G Kern87G3)
open MLDSA.KS.Host (PermEnv keccakF keccakF_lt encState encState_length)
open MLDSA.KS.Host.M (shakeM)
open L3c (selfOfG)
open L18c (Env87G)

/-- The code predicate of the self-call frames of DFQ87G3: L18a's dispatch and forward kernel. -/
def KC87 (F : Env3) : Prop := Disp87G F ∧ Kern87G3 F.toEnv

/-- **The forward kernel of DFQ87G3 as L18b's `FwdSpec87G`** (L18a). -/
theorem fwdSpec87G3 : L18b.FwdSpec87G KC87 where
  hint F h hsel hsz _ mem rds := MLDSA.KS.L18a.fwd87g3_hints_noble F h.1 h.2 hsel hsz mem rds
  resp F h hsel hsz hz mem rds := MLDSA.KS.L18a.fwd87g3_resp F h.1 h.2 hsel hsz hz mem rds
  draw F h hsel hsz js ss hrec mem rds hmem := MLDSA.KS.L18a.fwd87g3_draw F h.1 h.2 hsel hsz js ss hrec mem rds hmem

/-- **The raw-challenge path of the forward kernel of DFQ87G3** (L18e's `fwdRaw87G_of`). -/
theorem fwdRaw87G3 : L18e.FwdRaw87G KC87 := L18e.fwdRaw87G_of

section
variable {E : Env3} {xs : Nat → Nat} {W : Codes} {s : Nat} {key : Key} {addr : Nat → Nat}
  {dir : Nat → List UInt8} (V : Env87G L18c.G3.TOP L18c.G3.N L18c.G3.ps E xs W s key addr dir)
include V

/-- The self-call frames of the deployed DFQ87G3 hold the dispatch and the forward kernel. -/
theorem selfKC (K : List Nat) : KC87 (selfOfG V.cm K) :=
  ⟨G3c.disp_of_rt _ s (V.selfCode K) (V.selfFrame K).jd (V.selfFrame K).self V.selfLt256,
    G3c.kern_of_rt _ s (V.selfCode K) (V.selfFrame K).jd⟩

/-- **L18b's `SelfCall87G` of the deployed DFQ87G3.** -/
theorem selfCall_env : L18b.SelfCall87G E s KC87 (selfOfG V.cm) :=
  ⟨fun K => (V.selfFrame K).cd, fun K => (V.selfFrame K).size, selfKC V, fun K B m' h => V.selfRet3 K B m' h⟩

/-- **The terminal of the deployed DFQ87G3**: a call of the contract to itself on 8,192 bytes whose selector is
    below 256 answers what `runCode QT87.termImage` answers. -/
theorem term_env : ∀ I, I.length = 8192 → Dec.selector (cdOfL I) < 256 →
    E.toEnv.call s I = runCode QT87.termImage I := by
  intro I hl hsel
  have F := V.selfFrame I
  obtain ⟨m', hr, hc⟩ := term_route87 (selfOfG V.cm I) (selfKC V I).1
    (G3c.termRoute_of_rt _ s (V.selfCode I) F.jd) I F.cd hsel (by rw [F.size, hl])
  rw [(V.selfRet3 I _ m' hr).1, hc]

/-- **The inlined SHAKE256 helper of the deployed DFQ87G3** on marked inputs. -/
theorem shake_env (J : List Nat) (hb : J.length + 168 < 2 ^ 256) :
    E.toEnv.call s (wordBytes markG ++ J) = some (shakeM J) := by
  have F := V.selfFrame (wordBytes markG ++ J)
  have hl : (wordBytes markG ++ J).length = J.length + 32 := by
    rw [List.length_append, Helper.G.markG_len]; omega
  have D := (selfKC V (wordBytes markG ++ J)).1
  have d := shake_dispatch87 _ D (G3c.shakeRoute_of_rt _ s (V.selfCode _) F.jd)
    (by rw [F.cd]; exact MLDSA.KS.L4d.selector_mark J) (fun _ => 0) 0
  obtain ⟨buf, d4⟩ := reach4_of_reach3 _ _ _ [] d (by intro h; cases h)
  obtain ⟨m', buf', r⟩ := Helper.G.shakeImg_of_code _ (G3c.hcode_of_rt _ s (V.selfCode _) F.jd) J F.cd
    (by rw [F.size, hl]) hb D.self buf
  exact V.selfRet4 _ (by rw [hl]; omega) _ m' buf' (reach4_trans d4 r)

/-- **L16i's `HelperCallM` for the helper function of the code** (`hS`), at the address of deployment. -/
theorem helperCallM_env : L16i.HelperCallM E s L16i.hS := L16i.helperCallM_of E s (shake_env V)

/-- **The raw permutation of the deployed DFQ87G3** (`PermEnv … keccakF`). -/
theorem permEnv_env : PermEnv E s keccakF where
  perm S hS := by
    have F := V.selfFrame (encState S)
    have D := (selfKC V (encState S)).1
    have hsel : Dec.selector (selfOfG V.cm (encState S)).toEnv.cd < 256 := by
      rw [F.cd]; exact MLDSA.KS.L4e.selector_encState S (hS 0)
    have d := raw_dispatch87 _ D (G3c.termRoute_of_rt _ s (V.selfCode _) F.jd)
      (G3c.rawRoute_of_rt _ s (V.selfCode _) F.jd) hsel (by rw [F.size, encState_length]) (fun _ => 0) 0
    obtain ⟨buf, d4⟩ := reach4_of_reach3 _ _ _ [] d (by intro h; cases h)
    obtain ⟨m', bb, h⟩ := Helper.G.helper_raw _ (Helper.G.hcode_raw _ (G3c.hcode_of_rt _ s (V.selfCode _) F.jd)) S
      (fun i _ => hS i) F.cd (by rw [F.size, encState_length]) 800 _ (by decide) D.self 0 buf 0
    exact V.selfRet4 _ (by rw [encState_length]; decide) _ m' bb (reach4_trans d4 h)
  lanes S _ i := keccakF_lt S i
  cdz := V.cdz

/-- The key contracts of the deployed DFQ87G3 run L18b's `slabG`. -/
theorem slab_env : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (addr cc) I = runCode (L18b.slabG key cc dir) I := by
  intro cc hcc I
  rw [L18d.slabG_bridge key cc hcc dir]
  exact V.slabCall cc hcc I

/-- **The corrected host environment of the deployed DFQ87G3**, every field from `Env87G`. -/
theorem hostEnvS_env : HostEnv87G3S E xs key L16i.hS s s s s KC87 (selfOfG V.cm) addr dir where
  host := G3c.hostCode_of_rt E s V.code V.jdOK V.selfLt256
  helper := helperCallM_env V
  self := selfCall_env V
  tail := T.tailSpec87G3S_env V key L16i.hS
  term := term_env V
  root := V.root
  rootSize := by have h := V.rootSize; rwa [V.root] at h
  addrLt := V.key.addrLt
  codeBytes := V.codeBytes 0 (by decide)
  dirAddr := V.dirAddr
  dirTr := V.dirTr
  trLen := V.key.trLen
  slab := slab_env V

end

end L18f
