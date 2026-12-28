/- SPDX-License-Identifier: MIT
   L20b: the refill branch of DFQ44G3 proved from the bytes (port of L18f/E/Spec.lean to DFQ44G3).

   refillSpec44G_of: `RefillSpec44G` from `HostEnv44G3S`, the raw permutation of the helper (`PermEnv`) and the
     raw-challenge path of the forward kernel (`FwdRaw44G`); clause 1 is `stageTail_refill44G`, clause 2
     `stage_div44G_rt`.
   dfq44g3_verify_iff_fullR, dfq44g3_verify_verdict_fullR: L20b's `dfq44g3_verify_iff_full` / `_verdict_full`
     without `RefillSpec44G`. -/
import L20b.Full
import L20b.Refill
import L20b.RfLoop

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted selector)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Host (PermEnv Abi3 SigAt verdict tapeN blocks absorb keccakF sgn8_congr getD_append_l)
open L16d.H (hOf)

/-- **`RefillSpec44G` from the bytes of DFQ44G3** (any P with `PermEnv`). -/
theorem refillSpec44G_of (KC : Env3 → Prop) (FR : FwdRaw44G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (P : (Nat → Nat) → Nat → Nat) (Y : PermEnv E helper P) :
    RefillSpec44G E key Hm P fw helper dir := by
  intro sg ct hno
  refine ⟨fun n c hc => ?_, fun hnv y S mem rds buf hmem hct h64 hfa hfb => ?_⟩
  · have e1 : sgnOf (tapeN (hOf Hm) P n ct) = sgnOf (hOf Hm ct) :=
      sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.helper.len]; omega))
    have e2 : (tapeN (hOf Hm) P n ct).drop 8 = (hOf Hm ct).drop 8 ++ blocks P n (absorb P ct) :=
      List.drop_append_of_le_length (by rw [X.helper.len]; decide)
    rw [e1, e2] at hc
    exact stageTail_refill44G KC FR key Hm E xs impl helper fw T callee addr dir X P Y sg ct n c hno hc
  · exact stage_div44G_rt key Hm E xs impl helper fw T KC callee addr dir X P Y sg y ct hnv S mem rds buf hmem hct
      h64 hfa hfb

/-- **`verify(bytes,bytes32,bytes)` of DFQ44G3 returns the success word if and only if FIPS 204 ML-DSA-44.Verify
    accepts** (any budget, no hypothesis on SampleInBall, the refill branch proved on the bytes). -/
theorem dfq44g3_verify_iff_fullR (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (FR : FwdRaw44G KC) (pk : Bytes)
    (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key L16i.hS impl helper fw T KC callee addr dir)
    (PE : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true :=
  dfq44g3_verify_iff_full KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X
    (refillSpec44G_of KC FR key L16i.hS E xs impl helper fw T callee addr dir X keccakF PE) po so msg sig A hml hm hs

/-- **A verdict of FIPS 204 is the word that `verify(bytes,bytes32,bytes)` of DFQ44G3 returns**, refill proved. -/
theorem dfq44g3_verify_verdict_fullR (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (FR : FwdRaw44G KC) (pk : Bytes)
    (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key L16i.hS impl helper fw T KC callee addr dir)
    (PE : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l44 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44g3_verify_verdict_full KC FS pk key hkey hpk E xs impl helper fw T callee addr dir X
    (refillSpec44G_of KC FR key L16i.hS E xs impl helper fw T callee addr dir X keccakF PE) po so msg sig A hml hm hs b hb

end L20b
