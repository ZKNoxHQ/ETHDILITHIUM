/- SPDX-License-Identifier: MIT
   L4c: `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 against the base model at every tape length, FIPS 204
   at every budget and without budgets, and Anthropic's ML_DSA.Verify, for a transcript whose length
   (66 + |ctx| + |msg|) is not 800 bytes. The transcript of exactly 800 bytes takes the sponge path of
   the host (`tSpInit`, `tBlkFull` …), which is not composed here.

   dfq65g3_verify_ctx_n, dfq65g3_verify_ctx_n_noble: the verdict of the base model for the tape of
     n + 1 blocks of the sponge of P (any n).
   dfq65g3_verify_ctx_fips, dfq65g3_verify_ctx_nist, dfq65g3_verify_ctx_accept_nist: FIPS 204 at any
     budget n + 1 of challenge blocks.
   dfq65g3_verify_ctx_verdict, dfq65g3_verify_ctx_anthropic: the verdict of FIPS 204 without budgets, and
     of Anthropic's ML_DSA.Verify. -/
import MLDSA.KS.HostG3.Ctx
import L4c.G3Complete

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (selector)
open MLDSA.KS.Rec (sgnOf)

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 returns the verdict of the base model for the tape of
    n + 1 blocks of the sponge of P, for a transcript whose length is not 800. -/
theorem dfq65g3_verify_ctx_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (h800 : 66 + ctx.length + msg.length ≠ 800)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (n : Nat) (b : Bool) (hb : coreNoble .l65 (xofN H P n) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  ctx_coreG3 key H (tapeN H P n) E impl helper callee addr dir X
    (fun I => tapeN_lt H P n I (X.shakeBytes I)) (fun I => tapeN_len8 H P n I (X.shakeLen I)) po mo so co msg sig ctx A
    hsl hcl (mu_ne800G3 key H E impl helper callee addr dir X so msg ctx
      (by have := A.mob; have := A.size; omega) h800) hm hs hc
    (fun c hc' => stageTail_nG3 key H E impl helper callee addr dir X P Y hraw (4 + so + 32)
      (by have := A.sob; have := A.size; omega) _ n c hc') b hb

theorem dfq65g3_verify_ctx_n_noble (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN X0 H P n) (pk : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (Y : PermEnv E helper P)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (h800 : 66 + ctx.length + msg.length ≠ 800)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : verifyNoble .l65 X0 pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65g3_verify_ctx_n key H E impl helper callee addr dir X P Y hraw po mo so co msg sig ctx A hsl hcl h800 hm hs
    hc n b (by rw [← core_xofN X0 H P n hx]; exact verify_core X0 pk msg sig ctx key hkey b hb)

theorem dfq65g3_verify_ctx_fips (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (h800 : 66 + ctx.length + msg.length ≠ 800)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : verifyNoble .l65 (fips blocksA (n + 1)) pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65g3_verify_ctx_n_noble (fips blocksA (n + 1)) shakeK keccakF n (xofN_fips blocksA n) pk key hkey E impl helper
    callee addr dir X Y hraw po mo so co msg sig ctx A hsl hcl h800 hm hs hc b hb

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 returns the verdict of FIPS 204 ML-DSA.Verify
    (Algorithm 3) on SHAKE128 and SHAKE256 of FIPS 202, at any budget n + 1 of challenge blocks. -/
theorem dfq65g3_verify_ctx_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (h800 : 66 + ctx.length + msg.length ≠ 800)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65g3_verify_ctx_fips blocksA n pk key hkey E impl helper callee addr dir X Y hraw po mo so co msg sig
    ctx A hsl hcl h800 hm hs hc' b ((fips_eq_noble blocksA (n + 1) pk msg sig ctx key hkey hpk hc).symm.trans hb)

theorem dfq65g3_verify_ctx_accept_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (h800 : 66 + ctx.length + msg.length ≠ 800)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig ctx = some true) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC true), m'), buf') :=
  dfq65g3_verify_ctx_fips blocksA n pk key hkey E impl helper callee addr dir X Y hraw po mo so co msg sig
    ctx A hsl hcl h800 hm hs hc' true (noble_of_fips_accept blocksA (n + 1) pk msg sig ctx hb)

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ65G3 returns the verdict of FIPS 204** ML-DSA.Verify
    (Algorithm 3), for a signature of 3,309 bytes, a context of at most 255 bytes and a transcript whose
    length is not 800, whenever FIPS 204 has a verdict. No budget, no hypothesis on SampleInBall. -/
theorem dfq65g3_verify_ctx_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (h800 : 66 + ctx.length + msg.length ≠ 800)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verdict .l65 pk msg sig ctx b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A', n, hk', -, hv⟩ := verify_lift .l65 a c pk msg sig ctx key b hk hpk hb
  exact dfq65g3_verify_ctx_fips A' n pk key hk' E impl helper callee addr dir X Y hraw po mo so co msg sig
    ctx A hsl hcl h800 hm hs hc' b hv

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ65G3 returns the verdict of Anthropic's ML_DSA.Verify**, for
    a signature of 3,309 bytes, a context of at most 255 bytes and a transcript whose length is not 800,
    whenever that verdict exists. -/
theorem dfq65g3_verify_ctx_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (h800 : 66 + ctx.length + msg.length ≠ 800)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : L7.AVerify .l65 pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65g3_verify_ctx_verdict pk key hkey hpk E impl helper callee addr dir X Y hraw po mo so co msg sig ctx A
    hsl hcl h800 hm hs hc' b (L7.verify_bwd .l65 pk msg sig ctx hcl b hb)

end MLDSA.KS.Host
