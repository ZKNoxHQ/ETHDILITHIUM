/- SPDX-License-Identifier: MIT
   L19e: **DFQ44G3 / DFQ44G2 in L15's world model** (the form of L16n for DFS44G3).

   `dfq44g3_correct_world_of` / `dfq44g3_correct_ctx_world_of` (and G2): for the contract created in world w0 by a
   creation transaction carrying the artifact's init code (`hinit`, `Deployed`), in any later world w2 in which no
   code changed (`CodeKept`), with the key registered (`KeyReg44GW`: slot 0 of the contract, the key
   contract's installed code, its 64-byte directory tr), the transaction that calls it with input I and value v
   returns the success word (bounded model, `WRet`) ⇒ FIPS 204 ML-DSA-44.Verify accepts (and Anthropic's
   `L7.AVerify`); FIPS accepts ⇒ it returns the success word or leaves the model (`WOut`: some frame asks for a call
   of ≥ 2^32 bytes). Generic in the verify theorem `hV` (L19e/Headline.lean).

   Derived from the world (L15, L16n): `CtorCtxG`, `Returns`, `Installed` (`L15.worldG` with `deploy3_returns`),
   `RunsCode`, `hcdz`, `ExtCodeOf`, `ExtSizeOf` (`xsW`), `CallModelG` (ideal calls, `L16n.callModelG_topI`: no
   patch, no `hhuge`), `KeyReg44G` (`keyReg_frame`); the Evm5 run of the ideal frame (EXTCODESIZE included) is moved
   to the bounded model by `L16n.world5_iff`. What stays: `hV`, `hinit`, `Deployed`, `CodeKept`, `KeyReg44GW`, the
   ABI layout of I. No keccak fact (the contract reads no EXTCODEHASH). -/
import L19e.Headline
import L16n.World44

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes RunsCode codeOf)
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict)
open L15 (Ext World frame callI xsW codesOf topI topG Deployed CodeKept WRet WOut DeployG worldG)

/-- **The key registration in the world**: slot 0 of the contract s holds the address of the root key contract;
    the installed code of the key contract is `slabG key ++ dir 0`; its directory is tr (64 bytes). -/
structure KeyReg44GW (w : World) (s : Nat) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  root : (w s).stor 0 = addr 0
  addrLt : ∀ k, addr k < 2 ^ 256
  code : codesOf w (addr 0) = (slabG key ++ dir 0).map UInt8.toNat
  dirLen : (dir 0).length = 64
  dirTr : ∀ i, i < 64 → ((dir 0).getD i 0).toNat = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64

/-- `KeyReg44G` of any frame of the contract s, from the key registration in the world. -/
theorem keyReg_frame (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (s : Nat) (I : List Nat)
    (v : Nat) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44GW w s key addr dir) :
    KeyReg44G (frame X w Q s I v) (codesOf w) key addr dir :=
  ⟨K.root, K.addrLt, K.code, K.dirLen, K.dirTr, K.trLen⟩

theorem TOP3_pos : 0 < G3.TOP := by unfold G3.TOP; decide
theorem TOP2_pos : 0 < G2.TOP := by unfold G2.TOP; decide

/-- **DFQ44G3 created in the world.** -/
theorem world3 (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = G3.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2) :
    DeployG X w0 s init w2 G3.initCode G3.TOP G3.N G3.ps :=
  worldG X w0 creator init _ _ _ _ hinit (fun C D out made h => deploy3_returns C D out made h) TOP3_pos s w1 hd w2 hk

/-- **DFQ44G2 created in the world.** -/
theorem world2 (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = G2.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2) :
    DeployG X w0 s init w2 G2.initCode G2.TOP G2.N G2.ps :=
  worldG X w0 creator init _ _ _ _ hinit (fun C D out made h => deploy2_returns C D out made h) TOP2_pos s w1 hd w2 hk

/-- **The environment `Env44G` of the transaction's frame** (ideal calls), from a world deployment. -/
theorem env_world (TOP N : Nat) (ps : List Nat) (X : Ext) (w0 : World) (s : Nat) (init : List Nat) (w2 : World)
    (ic : Nat → Nat) (Dp : DeployG X w0 s init w2 ic TOP N ps) (key : Key) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (K : KeyReg44GW w2 s key addr dir) (I : List Nat) (v : Nat) :
    Env44G TOP N ps (topI X w2 s I v) (xsW w2) (codesOf w2) s key addr dir :=
  ⟨Dp.ctor.self, Dp.code, L15.frame_runsCode X w2 _ s I v, L16n.callModelG_topI X w2 s I v s,
    L15.frame_extCode X w2 _ s I v, L16n.xsW_frame w2, keyReg_frame X w2 _ s I v key addr dir K,
    L15.frame_cdz X w2 _ s I v⟩

/-- The conclusion of a world headline (`verify(bytes,bytes32,bytes)`). -/
def WorldIff44 (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (pk msg sig ctx : Bytes) (B : List Nat) :
    Prop :=
  ((WRet X w s I v B → FIPS204.Verdict .l44 pk msg sig ctx true) ∧
    (FIPS204.Verdict .l44 pk msg sig ctx true → WRet X w s I v B ∨ WOut X w s I v)) ∧
  ((WRet X w s I v B → L7.AVerify .l44 pk msg sig ctx = some true) ∧
    (L7.AVerify .l44 pk msg sig ctx = some true → WRet X w s I v B ∨ WOut X w s I v))

/-- Generic: an `Env44G` deployment in the world and a verify theorem give the world headline. -/
theorem correct_world_gen (TOP N : Nat) (ps : List Nat) (pk : Bytes) (key : Key) (P : Bytes → Prop)
    (hV : VerifyIff44G TOP N ps pk key P) (X : Ext) (w0 : World) (s : Nat) (init : List Nat) (w2 : World)
    (ic : Nat → Nat) (Dp : DeployG X w0 s init w2 ic TOP N ps) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg44GW w2 s key addr dir) (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes)
    (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) (hP : P sig) :
    WorldIff44 X w2 s I v pk msg sig [] (verdict true) := by
  have H := correct_of_env TOP N ps pk key P hV _ _ _ s addr dir (env_world TOP N ps X w0 s init w2 ic Dp key addr dir K I v)
    po so msg sig (L15.abi3_frame X w2 _ _ s I v po so _ A) hml hm hs hP
  exact ⟨L16n.world5_iff X w2 s I v _ _ H.1, L16n.world5_iff X w2 s I v _ _ H.2⟩

theorem correct_ctx_world_gen (TOP N : Nat) (ps : List Nat) (pk : Bytes) (key : Key)
    (hV : VerifyIff44GCtx TOP N ps pk key) (X : Ext) (w0 : World) (s : Nat) (init : List Nat) (w2 : World)
    (ic : Nat → Nat) (Dp : DeployG X w0 s init w2 ic TOP N ps) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg44GW w2 s key addr dir) (I : List Nat) (v : Nat) (po mo so co : Nat) (msg sig ctx : Bytes)
    (A : Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt (cdOfL I) (4 + mo + 32) msg) (hs : SigAt (cdOfL I) (4 + so + 32) sig)
    (hc' : SigAt (cdOfL I) (4 + co + 32) ctx) :
    WorldIff44 X w2 s I v pk msg sig ctx (wordBytes 1) := by
  have H := correct_ctx_of_env TOP N ps pk key hV _ _ _ s addr dir
    (env_world TOP N ps X w0 s init w2 ic Dp key addr dir K I v)
    po mo so co msg sig ctx (L15.abi4_frame X w2 _ _ s I v po mo so co _ _ _ A) hsl hcl hm hs hc'
  exact ⟨L16n.world5_iff X w2 s I v _ _ H.1, L16n.world5_iff X w2 s I v _ _ H.2⟩

/-! DFQ44G3. -/

/-- **DFQ44G3 in the world model** (`verify(bytes,bytes32,bytes)`), generic in the verify theorem. -/
theorem dfq44g3_correct_world_of (pk : Bytes) (key : Key) (P : Bytes → Prop)
    (hV : VerifyIff44G G3.TOP G3.N G3.ps pk key P)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = G3.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44GW w2 s key addr dir)
    (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) (hP : P sig) :
    ((WRet X w2 s I v (verdict true) → FIPS204.Verdict .l44 pk msg sig [] true) ∧
      (FIPS204.Verdict .l44 pk msg sig [] true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (verdict true) → L7.AVerify .l44 pk msg sig [] = some true) ∧
      (L7.AVerify .l44 pk msg sig [] = some true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) :=
  correct_world_gen _ _ _ pk key P hV X w0 s init w2 _ (world3 X w0 creator init hinit s w1 hd w2 hk) addr dir K I v
    po so msg sig A hml hm hs hP

/-- **DFQ44G3 in the world model, context entry** `verify(bytes,bytes,bytes,bytes)`, generic in the verify
    theorem: the word 1 ⇔ FIPS 204 (with context) ⇔ L7, for |sig| = 2420 and |ctx| ≤ 255. -/
theorem dfq44g3_correct_ctx_world_of (pk : Bytes) (key : Key) (hV : VerifyIff44GCtx G3.TOP G3.N G3.ps pk key)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = G3.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44GW w2 s key addr dir)
    (I : List Nat) (v : Nat) (po mo so co : Nat) (msg sig ctx : Bytes)
    (A : Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt (cdOfL I) (4 + mo + 32) msg) (hs : SigAt (cdOfL I) (4 + so + 32) sig)
    (hc' : SigAt (cdOfL I) (4 + co + 32) ctx) :
    ((WRet X w2 s I v (wordBytes 1) → FIPS204.Verdict .l44 pk msg sig ctx true) ∧
      (FIPS204.Verdict .l44 pk msg sig ctx true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (wordBytes 1) → L7.AVerify .l44 pk msg sig ctx = some true) ∧
      (L7.AVerify .l44 pk msg sig ctx = some true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) :=
  correct_ctx_world_gen _ _ _ pk key hV X w0 s init w2 _ (world3 X w0 creator init hinit s w1 hd w2 hk) addr dir K I v
    po mo so co msg sig ctx A hsl hcl hm hs hc'

/-! DFQ44G2. -/

/-- **DFQ44G2 in the world model** (`verify(bytes,bytes32,bytes)`), generic in the verify theorem. -/
theorem dfq44g2_correct_world_of (pk : Bytes) (key : Key) (P : Bytes → Prop)
    (hV : VerifyIff44G G2.TOP G2.N G2.ps pk key P)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = G2.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44GW w2 s key addr dir)
    (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) (hP : P sig) :
    ((WRet X w2 s I v (verdict true) → FIPS204.Verdict .l44 pk msg sig [] true) ∧
      (FIPS204.Verdict .l44 pk msg sig [] true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (verdict true) → L7.AVerify .l44 pk msg sig [] = some true) ∧
      (L7.AVerify .l44 pk msg sig [] = some true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) :=
  correct_world_gen _ _ _ pk key P hV X w0 s init w2 _ (world2 X w0 creator init hinit s w1 hd w2 hk) addr dir K I v
    po so msg sig A hml hm hs hP

/-- **DFQ44G2 in the world model, context entry**, generic in the verify theorem. -/
theorem dfq44g2_correct_ctx_world_of (pk : Bytes) (key : Key) (hV : VerifyIff44GCtx G2.TOP G2.N G2.ps pk key)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = G2.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44GW w2 s key addr dir)
    (I : List Nat) (v : Nat) (po mo so co : Nat) (msg sig ctx : Bytes)
    (A : Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt (cdOfL I) (4 + mo + 32) msg) (hs : SigAt (cdOfL I) (4 + so + 32) sig)
    (hc' : SigAt (cdOfL I) (4 + co + 32) ctx) :
    ((WRet X w2 s I v (wordBytes 1) → FIPS204.Verdict .l44 pk msg sig ctx true) ∧
      (FIPS204.Verdict .l44 pk msg sig ctx true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (wordBytes 1) → L7.AVerify .l44 pk msg sig ctx = some true) ∧
      (L7.AVerify .l44 pk msg sig ctx = some true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) :=
  correct_ctx_world_gen _ _ _ pk key hV X w0 s init w2 _ (world2 X w0 creator init hinit s w1 hd w2 hk) addr dir K I v
    po mo so co msg sig ctx A hsl hcl hm hs hc'

end L19e
