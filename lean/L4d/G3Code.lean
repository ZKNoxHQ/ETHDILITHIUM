/- SPDX-License-Identifier: MIT
   L4d: DFQ65G3 with its terminal from the code. `HostEnvG3T` is `HostEnvG3` (L4b) without the call-level
   field `term`, plus the bytes of the terminal route in every self-call frame (`TermRouteG`); the
   field `term` is then a theorem (`HostEnvG3T.toHostEnvG3`, by `L4d.term_of_selfG3`). The four headline
   theorems of L4c are restated on `HostEnvG3T`. -/
import L4d.TermG
import L4c.G3Complete
import L4c.G3CtxSound

set_option autoImplicit false

namespace MLDSA.KS.L4d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm

/-- `HostEnvG3` without `term`; instead, every self-call frame holds the terminal route of the code. -/
structure HostEnvG3T (E : Env3) (key : Key) (H : List Nat → List Nat) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  host : HostCodeT E impl helper
  jt : E.toEnv.jd 52846 = true
  glue : CodeAt E.toEnv.code 52846 glueBG3
  inv : CodeAt E.toEnv.code 53388 (invCode 3296)
  gjd : ∀ t ∈ ([52949, 53012, 53075, 53138, 53201, 53264, 53364, 53388] : List Nat), E.toEnv.jd t = true
  self : SelfCallG3 E helper callee
  route : ∀ K, TermRouteG (callee K)
  shake : ∀ J, E.toEnv.call helper (wordBytes markG ++ J) = some (H J)
  shakeLen : ∀ I, (H I).length = 136
  shakeBytes : ∀ I, ∀ v ∈ H I, v < 256
  root : E.sload 0 = addr 0
  addrLt : ∀ k, addr k < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ i, i < 32 → E.extcode (addr 0) (44026 + i) = bt i (addr 1)
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (44026 + 32 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ k, k < 2 → ∀ I, E.toEnv.call (addr k) I = runCode (slabCode key 2 k ++ dir k) I

theorem HostEnvG3T.toHostEnvG3 {E : Env3} {key : Key} {H : List Nat → List Nat} {impl helper : Nat}
    {callee : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8}
    (X : HostEnvG3T E key H impl helper callee addr dir) : HostEnvG3 E key H impl helper callee addr dir where
  host := X.host
  jt := X.jt
  glue := X.glue
  inv := X.inv
  gjd := X.gjd
  self := X.self
  shake := X.shake
  shakeLen := X.shakeLen
  shakeBytes := X.shakeBytes
  term := term_of_selfG3 E helper callee X.self X.route
  root := X.root
  addrLt := X.addrLt
  codeBytes := X.codeBytes
  dirAddr := X.dirAddr
  dirTr := X.dirTr
  trLen := X.trLen
  slab := X.slab

/-- **`verify(bytes,bytes32,bytes)` of DFQ65G3 returns the success word iff FIPS 204 accepts**, with the
    terminal taken from the code (no `term` hypothesis). -/
theorem dfq65g3_verify_iff_code (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3T E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pk msg sig [] true :=
  dfq65g3_verify_iff pk key hkey hpk E impl helper callee addr dir X.toHostEnvG3 Y hraw po so msg sig A hml hm hs

/-- The same against Anthropic's ML_DSA.Verify. -/
theorem dfq65g3_verify_iff_anthropic_code (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3T E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pk msg sig [] = some true :=
  dfq65g3_verify_iff_anthropic pk key hkey hpk E impl helper callee addr dir X.toHostEnvG3 Y hraw po so msg sig A
    hml hm hs

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ65G3 returns 1 iff FIPS 204 accepts** (|ctx| ≤ 255), with the
    terminal taken from the code. -/
theorem dfq65g3_verify_ctx_iff_code (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3T E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true :=
  dfq65g3_verify_ctx_iff pk key hkey hpk E impl helper callee addr dir X.toHostEnvG3 Y hraw po mo so co msg sig ctx
    A hsl hcl hm hs hc'

/-- The same against Anthropic's ML_DSA.Verify. -/
theorem dfq65g3_verify_ctx_iff_anthropic_code (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3T E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pk msg sig ctx = some true :=
  dfq65g3_verify_ctx_iff_anthropic pk key hkey hpk E impl helper callee addr dir X.toHostEnvG3 Y hraw po mo so co
    msg sig ctx A hsl hcl hm hs hc'

end MLDSA.KS.L4d
