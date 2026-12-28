/- SPDX-License-Identifier: MIT
   L2: the hypothesis `PermEnv` of the FIPS 204 theorems of DFQ65X2, for the helper given as code.

   `HelperCall E helper hcallee` states that a call of `helper` returns what a run of the helper's
   code (the image `helperN` of fast/f1600_65.hex) returns in a fresh frame with the same calldata.
   With it, `permEnv_of_code` gives `PermEnv E helper keccakF`, and `dfq65x2_verify_nist_code` is
   `dfq65x2_verify_nist` with `Y : PermEnv E helper keccakF` replaced by that hypothesis on the code and
   the hypothesis `cdz` of `PermEnv` (zero calldata past its size). The hypothesis `HostEnv.shake`
   (the helper on inputs whose length is not 800) is unchanged. -/
import MLDSA.KS.Helper.Perm
import MLDSA.KS.Helper.Dests
import MLDSA.KS.Host.Nist

namespace MLDSA.KS.Helper
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

theorem permEnv_of_code (E : Env3) (helper : Nat) (callee : List Nat → Env3) (X : HelperCall E helper callee)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) : PermEnv E helper keccakF :=
  ⟨helper_perm E helper callee X, fun S _ i => keccakF_lt S i, hcdz⟩

/-- `dfq65x2_verify_nist` with the helper given as code on its 800-byte path. -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem dfq65x2_verify_nist_code (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCall E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65x2_verify_nist blocksA n pk key hkey E impl helper hash fw T callee addr dir X
    (permEnv_of_code E helper hcallee Hc hcdz) hraw po so msg sig A hml hm hs hpk hc b hb

end MLDSA.KS.Helper
