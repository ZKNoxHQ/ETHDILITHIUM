/- SPDX-License-Identifier: MIT
   L18c: **the environment of a call of the deployed DFQ87G3 / DFQ87G2**, derived from the deployment.

   `Env87G TOP N ps E xs W s key addr dir` collects what the deployment and the account model give the frame E of
   a call of the contract deployed at s (with EXTCODESIZE `xs`, codes `W`):
   * the installed code is the runtime returned by the constructor, `rtO TOP N ps s` (all immutables = s), and E
     runs it with the EVM's JUMPDEST analysis (`RunsCode`);
   * the account model `CallModelG` (L3c: `exec` for any account, the self-call frames of the installed code with
     their Evm3/Evm4 returns), EXTCODECOPY (`ExtCodeOf`) and EXTCODESIZE (`ExtSizeOf`) read the codes;
   * the key registration `KeyReg87G`;
   * CALLDATALOAD past the calldata reads 0 (`hcdz`); s < 2^160.

   `deployed_env87g3` / `deployed_env87g2`: `Env87G` from `CtorCtxG`, `Returns`, `Installed`, `RunsCode`,
   `CallModelG`, `ExtCodeOf`, `ExtSizeOf`, `KeyReg87G`, `hcdz`.

   **Code facts, from the runtime bytes.** Every code fact of a host proof is one kernel check on the image:
   * `Env87G.seg`: `segOK TOP N ps a L = true` (decide +kernel) gives `CodeAt E.code a L`;
   * `Env87G.push`: `pushOK TOP N ps q = true` gives the PUSH32 of s at q - 1 (the immutables);
   * `env3_jd` / `env2_jd`: every JUMPDEST of the runtime (`G3.jds`, from the JUMPDEST analysis of the whole
     runtime `G3.chain_all`) is a jump destination of E;
   * the same for the frames of the self-calls (`selfFrame3`: `FrameOf` of the runtime at s, code from the image,
     jump destinations from `G3.chain_all`).
   **Key facts**: `Env87G.slabCall`, `rootSize`, `dirAddr`, `dirTr`, `codeBytes` (L18c/Key.lean). -/
import L18c.Deploy
import L18c.Key
import L18c.Jd3
import L18c.Jd2

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L18c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Deploy
open L5j (ExtSizeOf)
open L3c (CallModelG CtorCtxG rtO segOK pushOK chainG selfOfG selfOfG_spec)

/-- **The environment of a call of the deployed contract** (see the header). -/
structure Env87G (TOP N : Nat) (ps : List Nat) (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (key : Key)
    (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  selfLt : s < 2 ^ 160
  rt : W s = rtO TOP N ps s
  run : RunsCode E (W s)
  cm : CallModelG E W s
  ext : ExtCodeOf E W
  xsz : ExtSizeOf xs W
  key : KeyReg87G E W key addr dir
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0

/-- **DFQ87G3: the environment from the deployment.** -/
theorem deployed_env87g3 (key : Key) (C : Ctx) (D : CtorCtxG C G3.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self) (hX : ExtCodeOf E W)
    (hXS : ExtSizeOf xs W) (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    Env87G G3.TOP G3.N G3.ps E xs W C.self key addr dir := by
  obtain ⟨-, -, hout⟩ := deploy3_returns C D out made hret
  exact ⟨D.self, hW.self.trans hout, hE, CM, hX, hXS, K, hcdz⟩

/-- **DFQ87G2: the environment from the deployment.** -/
theorem deployed_env87g2 (key : Key) (C : Ctx) (D : CtorCtxG C G2.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made)
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelG E W C.self) (hX : ExtCodeOf E W)
    (hXS : ExtSizeOf xs W) (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87G E W key addr dir)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    Env87G G2.TOP G2.N G2.ps E xs W C.self key addr dir := by
  obtain ⟨-, -, hout⟩ := deploy2_returns C D out made hret
  exact ⟨D.self, hW.self.trans hout, hE, CM, hX, hXS, K, hcdz⟩

namespace Env87G
variable {TOP N : Nat} {ps : List Nat} {E : Env3} {xs : Nat → Nat} {W : Codes} {s : Nat} {key : Key}
  {addr : Nat → Nat} {dir : Nat → List UInt8}

/-- The code of the frame is the runtime image with its immutables set to s. -/
theorem code (V : Env87G TOP N ps E xs W s key addr dir) : ∀ p, E.toEnv.code p = (rtO TOP N ps s).getD p 0 :=
  fun p => by rw [V.run.code, V.rt]

theorem jdOK (V : Env87G TOP N ps E xs W s key addr dir) : JdOK E := V.run.jd

theorem selfLt256 (V : Env87G TOP N ps E xs W s key addr dir) : s < 2 ^ 256 := by
  have := V.selfLt; omega

/-- A region of the runtime, by one kernel check of the image. -/
theorem seg (V : Env87G TOP N ps E xs W s key addr dir) (a : Nat) (L : List Nat)
    (h : segOK TOP N ps a L = true) : CodeAt E.toEnv.code a L :=
  L3c.codeAt_seg TOP N ps s _ V.code a L h

/-- An immutable of the runtime: PUSH32 s at q - 1. -/
theorem push (V : Env87G TOP N ps E xs W s key addr dir) (q : Nat) (h : pushOK TOP N ps q = true) :
    CodeAt E.toEnv.code (q - 1) ((assemble [Op.push 32 s]).map UInt8.toNat) :=
  L3c.codeAt_push TOP N ps s _ V.code q h

/-- Jump destinations, from a JUMPDEST chain of the image. -/
theorem jd (V : Env87G TOP N ps E xs W s key addr dir) (ds : List Nat) (hch : chainG TOP N ps 0 ds = true) :
    ∀ d ∈ ds, E.toEnv.jd d = true :=
  fun d hd => L3c.jd_of_chain TOP N ps s E V.code V.jdOK ds hch d hd

/-- The frame of the self-call with calldata K runs the runtime at s. -/
theorem selfFrame (V : Env87G TOP N ps E xs W s key addr dir) (K : List Nat) :
    FrameOf (selfOfG V.cm K) (W s) s K := (selfOfG_spec V.cm K).1

theorem selfCode (V : Env87G TOP N ps E xs W s key addr dir) (K : List Nat) :
    ∀ p, (selfOfG V.cm K).toEnv.code p = (rtO TOP N ps s).getD p 0 :=
  fun p => by rw [(V.selfFrame K).code, V.rt]

/-- Jump destinations of a self-call frame. -/
theorem selfJd (V : Env87G TOP N ps E xs W s key addr dir) (K : List Nat) (ds : List Nat)
    (hch : chainG TOP N ps 0 ds = true) : ∀ d ∈ ds, (selfOfG V.cm K).toEnv.jd d = true :=
  fun d hd => L3c.jd_of_chain TOP N ps s _ (V.selfCode K) (V.selfFrame K).jd ds hch d hd

/-- A region of the runtime in a self-call frame. -/
theorem selfSeg (V : Env87G TOP N ps E xs W s key addr dir) (K : List Nat) (a : Nat) (L : List Nat)
    (h : segOK TOP N ps a L = true) : CodeAt (selfOfG V.cm K).toEnv.code a L :=
  L3c.codeAt_seg TOP N ps s _ (V.selfCode K) a L h

/-- The Evm3 returns of a self-call frame are the call's answer. -/
theorem selfRet3 (V : Env87G TOP N ps E xs W s key addr dir) (K : List Nat) :
    ∀ B m', Reach3 (selfOfG V.cm K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call s K = some B ∧ ∀ v ∈ B, v < 256 := (selfOfG_spec V.cm K).2.1

/-- The Evm4 returns of a self-call frame (input below 2^256 − 136 bytes) are the call's answer. -/
theorem selfRet4 (V : Env87G TOP N ps E xs W s key addr dir) (K : List Nat) :
    K.length + 136 < 2 ^ 256 → ∀ B m' buf', Evm4.Reach4 (selfOfG V.cm K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])
      ((.ret B, m'), buf') → E.toEnv.call s K = some B := (selfOfG_spec V.cm K).2.2

/-- The calls of the three key contracts run their code. -/
theorem slabCall (V : Env87G TOP N ps E xs W s key addr dir) :
    ∀ k, k < 3 → ∀ I, E.toEnv.call (addr k) I = runCode (slabG key k ++ dir k) I :=
  slabG_call E W s V.cm key addr dir V.key

/-- SLOAD 0 is the root key contract. -/
theorem root (V : Env87G TOP N ps E xs W s key addr dir) : E.sload 0 = addr 0 := V.key.root

/-- EXTCODESIZE of the root key contract is 47,242. -/
theorem rootSize (V : Env87G TOP N ps E xs W s key addr dir) : xs (E.sload 0) = 47242 :=
  keyG_size E W xs V.xsz key addr dir V.key

theorem codeBytes (V : Env87G TOP N ps E xs W s key addr dir) (k : Nat) (hk : k < 3) (i : Nat) :
    E.extcode (addr k) i < 256 := keyG_codeBytes E W V.ext key addr dir V.key k hk i

theorem dirAddr (V : Env87G TOP N ps E xs W s key addr dir) (k : Nat) (hk : k < 2) (i : Nat) (hi : i < 32) :
    E.extcode (addr 0) (47114 + 32 * k + i) = Dec.bt i (addr (k + 1)) :=
  keyG_dirAddr E W V.ext key addr dir V.key k hk i hi

theorem dirTr (V : Env87G TOP N ps E xs W s key addr dir) (i : Nat) (hi : i < 64) :
    E.extcode (addr 0) (47114 + 64 + i) = (key.tr.getD i 0).toNat :=
  keyG_dirTr E W V.ext key addr dir V.key i hi

end Env87G

/-- Every JUMPDEST of the DFQ87G3 runtime is a jump destination of the frame. -/
theorem env3_jd {E : Env3} {xs : Nat → Nat} {W : Codes} {s : Nat} {key : Key} {addr : Nat → Nat}
    {dir : Nat → List UInt8} (V : Env87G G3.TOP G3.N G3.ps E xs W s key addr dir) :
    ∀ d ∈ G3.jds, E.toEnv.jd d = true := V.jd G3.jds G3.chain_all

/-- Every JUMPDEST of the DFQ87G2 runtime is a jump destination of the frame. -/
theorem env2_jd {E : Env3} {xs : Nat → Nat} {W : Codes} {s : Nat} {key : Key} {addr : Nat → Nat}
    {dir : Nat → List UInt8} (V : Env87G G2.TOP G2.N G2.ps E xs W s key addr dir) :
    ∀ d ∈ G2.jds, E.toEnv.jd d = true := V.jd G2.jds G2.chain_all

/-- Every JUMPDEST of the DFQ87G3 runtime is a jump destination of a self-call frame. -/
theorem env3_selfJd {E : Env3} {xs : Nat → Nat} {W : Codes} {s : Nat} {key : Key} {addr : Nat → Nat}
    {dir : Nat → List UInt8} (V : Env87G G3.TOP G3.N G3.ps E xs W s key addr dir) (K : List Nat) :
    ∀ d ∈ G3.jds, (selfOfG V.cm K).toEnv.jd d = true := V.selfJd K G3.jds G3.chain_all

theorem env2_selfJd {E : Env3} {xs : Nat → Nat} {W : Codes} {s : Nat} {key : Key} {addr : Nat → Nat}
    {dir : Nat → List UInt8} (V : Env87G G2.TOP G2.N G2.ps E xs W s key addr dir) (K : List Nat) :
    ∀ d ∈ G2.jds, (selfOfG V.cm K).toEnv.jd d = true := V.selfJd K G2.jds G2.chain_all

end L18c
