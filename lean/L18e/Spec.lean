/- SPDX-License-Identifier: MIT
   L18e: **L18b's two code hypotheses of DFQ87G3 discharged on the bytes**, and the headlines without them.

   `RefillSpec87G` (L18b/Full.lean) is provable as stated. Unlike L16i's `RefillSpec` for DFS44G3 (whose code runs
   the refill before the tail checks z, so that a z out of range with a tape that never supplies the draws makes
   the code loop while the spec asks for a verdict; L16j's `RefillSpecT`), L18b's form already has the shape of
   `RefillSpecT`: clause 1 asks for `StageTail87G` only for a challenge c that the n-block tape supplies, and
   clause 2 asks for divergence only when no n-block tape supplies one. And in DFQ87G3 z (and the hints) are checked
   by the forward kernel in the decode stage, before the challenge stage at 57626 is reached at all.

   * `refillSpec87G_of`: `RefillSpec87G` from `HostEnv87G3` (host code, marked helper, self-call, tail, terminal),
     the raw permutation of the helper (`PermEnv E helper P`) and the raw-challenge path of the forward kernel
     (`FwdRaw87G KC`, from L18a for `KC := Disp87G ∧ Kern87G3`).
   * `mu800Spec87G_of` (L18e/Mu800.lean): `Mu800Spec87G` from `HostEnv87G3`, `PermEnv E helper keccakF` and
     `Link800 Hm` (L16m; `link800_hS` for the helper function of the code).
   * Headlines: `dfq87g3_verify_iff_fullR` (verify3), `dfq87g3_verify_iff_fullR_sel` (from the selector),
     `dfq87g3_verify_iff_fullR_ctx` (verify4): L18b's `dfq87g3_verify_iff_full{,_sel,_ctx}` with `RS`/`M8` replaced
     by `FR : FwdRaw87G KC` and `PE : PermEnv E helper keccakF`. -/
import L18e.Loop
import L18e.Mu800
import L18b.Sel

set_option autoImplicit false

namespace L18e
open L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted selector)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Host (PermEnv Abi3 Abi4 SigAt verdict verdictC tapeN blocks absorb keccakF sgn8_congr getD_append_l
  cdBytes)
open L16d.H (hOf)
open L16i (hS)

/-- **`RefillSpec87G` from the bytes of DFQ87G3** (any P with `PermEnv`): clause 1 is `stageTail_refill87G`,
    clause 2 `stage_div87G`. -/
theorem refillSpec87G_of (KC : Env3 → Prop) (FR : FwdRaw87G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (P : (Nat → Nat) → Nat → Nat) (Y : PermEnv E helper P) :
    RefillSpec87G E key Hm P fw helper dir := by
  intro sg ct hno
  refine ⟨fun n c hc => ?_, fun hnv y S mem rds buf hmem hct h64 hfa hfb => ?_⟩
  · have e1 : sgnOf (tapeN (hOf Hm) P n ct) = sgnOf (hOf Hm ct) :=
      sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.helper.len]; omega))
    have e2 : (tapeN (hOf Hm) P n ct).drop 8 = (hOf Hm ct).drop 8 ++ blocks P n (absorb P ct) :=
      List.drop_append_of_le_length (by rw [X.helper.len]; decide)
    rw [e1, e2] at hc
    exact stageTail_refill87G KC FR key Hm E xs impl helper fw T callee addr dir X P Y sg ct n c hno hc
  · exact stage_div87G key Hm E xs impl helper fw T KC callee addr dir X P Y sg y ct hnv S mem rds buf hmem hct h64
      hfa hfb

/-- **`verify(bytes,bytes32,bytes)` of DFQ87G3 returns the success word if and only if FIPS 204 ML-DSA-87.Verify
    accepts** (any budget, no hypothesis on SampleInBall, the refill branch proved on the bytes): L18b's
    `dfq87g3_verify_iff_full` with `RefillSpec87G` replaced by the raw permutation of the helper (`PermEnv`) and
    the raw-challenge path of the forward kernel (`FwdRaw87G`). -/
theorem dfq87g3_verify_iff_fullR (KC : Env3 → Prop) (FS : FwdSpec87G KC) (FR : FwdRaw87G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (PE : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true :=
  dfq87g3_verify_iff_full KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X
    (refillSpec87G_of KC FR key hS E xs impl helper fw T callee addr dir X keccakF PE) po so msg sig A hml hm hs

/-- **A verdict of FIPS 204 is the word that `verify(bytes,bytes32,bytes)` of DFQ87G3 returns**, refill proved. -/
theorem dfq87g3_verify_verdict_fullR (KC : Env3 → Prop) (FS : FwdSpec87G KC) (FR : FwdRaw87G KC) (pk : Bytes)
    (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (PE : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l87 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq87g3_verify_verdict_full KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X
    (refillSpec87G_of KC FR key hS E xs impl helper fw T callee addr dir X keccakF PE) po so msg sig A hml hm hs b hb

/-- **From the selector 0x24ad318 alone** (4 ≤ cdsize < 2^64), refill proved. -/
theorem dfq87g3_verify_iff_fullR_sel (KC : Env3 → Prop) (FS : FwdSpec87G KC) (FR : FwdRaw87G KC) (pk : Bytes)
    (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (PE : PermEnv E helper keccakF)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 4627 ∧
      FIPS204.Verdict .l87 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 4627) [] true :=
  dfq87g3_verify_iff_full_sel KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X
    (refillSpec87G_of KC FR key hS E xs impl helper fw T callee addr dir X keccakF PE) hsel h4 hsz

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ87G3 returns the word 1 if and only if FIPS 204 ML-DSA-87.Verify
    with the context accepts**, every message length (transcripts of exactly 800 bytes through the host's own
    sponge, `mu800Spec87G_of`), refill proved: L18b's `dfq87g3_verify_iff_full_ctx` without `RS` and `M8`. -/
theorem dfq87g3_verify_iff_fullR_ctx (KC : Env3 → Prop) (FS : FwdSpec87G KC) (FR : FwdRaw87G KC) (pk : Bytes)
    (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (PE : PermEnv E helper keccakF)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (verdictC true)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true :=
  dfq87g3_verify_iff_full_ctx KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X
    (refillSpec87G_of KC FR key hS E xs impl helper fw T callee addr dir X keccakF PE)
    (mu800Spec87G_of key hS E xs impl helper fw T KC callee addr dir X PE L16m.link800_hS)
    po mo so co msg sig ctx A hsl hcl hm hs hc

end L18e
