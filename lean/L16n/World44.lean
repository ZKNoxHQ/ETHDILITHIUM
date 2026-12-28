/- SPDX-License-Identifier: MIT
   L16n: **DFS44G3 / DFS44G3C in L15's world model.**

   `dfs44g3_correct_world` / `dfs44g3c_correct_world`: for the contract created in world w0 by a creation
   transaction carrying the artifact's init code, in any later world w2 in which no code changed, the transaction
   that calls it with input I and value v returns the success word (bounded model, `WRet`) ⇒ FIPS 204
   ML-DSA-44.Verify accepts (and Anthropic's L7 ML_DSA.Verify); FIPS accepts ⇒ it returns the success word or
   leaves the model (`WOut`: some frame asks for a call of ≥ 2^32 bytes).

   Every hypothesis of L16l's `dfs44g3(c)_correct_closed(_G)` is derived from the world:
   * `CtorCtxG`, `Returns`, `Installed` from `Deployed` + `CodeKept` + `hinit` (`worldS/C`);
   * `RunsCode` and `hcdz` from the frame (`frame_runsCode`, `frame_cdz`);
   * `CallModelG` (hence `CallModelM/H/R`) from the ideal calls (`callModelG_topI`);
   * `KeyEnv` from the key registration `KeyRegW` (`keyEnv_world`), whose EXTCODESIZE is read from the world;
   * the Evm5 run of the ideal frame is moved to the bounded model by `world5_iff` (EXTCODESIZE included).
   What stays: `hkey`, `hpk`, `hinit`, `hd : Deployed`, `hk : CodeKept`, the key registration `K : KeyRegW`, the
   ABI layout of I (`A`, `hml`, `hm`, `hs`). No keccak fact is needed (the closed headlines read no EXTCODEHASH).

   `dfs44g3(c)_world_sides`: FIPS accepts ⇒ the transaction returns the success word or leaves the model, and every
   bounded return is the success word; FIPS rejects ⇒ the transaction never returns the success word; FIPS rejects
   and some n-block tape supplies the challenge ⇒ it returns the failure word or leaves the model. -/
import L16n.Key
import L16l.Closed

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L16n
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes RunsCode codeOf)
open MLDSA.KS.Host (Abi3 SigAt verdict xofN keccakF)
open L15 (Ext World frame callI xsW codesOf topI topG Deployed CodeKept WRet WOut)
open L16d.H (hOf)

/-- The frame facts of L16l's headlines in the world (generic in the deployment). -/
theorem abiI (X : Ext) (w : World) (s : Nat) (I : List Nat) (v po so sl : Nat) (A : Abi3 (topG X w s I v) po so sl) :
    Abi3 (topI X w s I v) po so sl := L15.abi3_frame X w _ _ s I v po so sl A

/-- **DFS44G3 in the world model** (`verify(bytes,bytes32,bytes)`). -/
theorem dfs44g3_correct_world (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L16d.S.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (kc : List Nat) (K : KeyRegW w2 s key kc 53046)
    (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    ((WRet X w2 s I v (verdict true) → FIPS204.Verdict .l44 pk msg sig [] true) ∧
      (FIPS204.Verdict .l44 pk msg sig [] true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (verdict true) → L7.AVerify .l44 pk msg sig [] = some true) ∧
      (L7.AVerify .l44 pk msg sig [] = some true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) := by
  have Dp := worldS X w0 creator init hinit s w1 hd w2 hk
  have H := L16l.dfs44g3_correct_closed_G pk key hkey hpk _ Dp.ctor _ _ Dp.ret _ Dp.inst (topI X w2 s I v) (xsW w2)
    (L15.frame_runsCode X w2 _ s I v) (callModelG_topI X w2 s I v s) (keyEnv_world X w2 s I v key kc 53046 K)
    po so msg sig (abiI X w2 s I v po so _ A) hml hm hs (L15.frame_cdz X w2 _ s I v)
  exact ⟨world5_iff X w2 s I v _ _ H.1, world5_iff X w2 s I v _ _ H.2⟩

/-- **DFS44G3C in the world model** (compact key contract, 47,659 + 64 bytes). -/
theorem dfs44g3c_correct_world (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L16d.C.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (kc : List Nat) (K : KeyRegW w2 s key kc 47659)
    (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    ((WRet X w2 s I v (verdict true) → FIPS204.Verdict .l44 pk msg sig [] true) ∧
      (FIPS204.Verdict .l44 pk msg sig [] true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (verdict true) → L7.AVerify .l44 pk msg sig [] = some true) ∧
      (L7.AVerify .l44 pk msg sig [] = some true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) := by
  have Dp := worldC X w0 creator init hinit s w1 hd w2 hk
  have H := L16l.dfs44g3c_correct_closed_G pk key hkey hpk _ Dp.ctor _ _ Dp.ret _ Dp.inst (topI X w2 s I v) (xsW w2)
    (L15.frame_runsCode X w2 _ s I v) (callModelG_topI X w2 s I v s) (keyEnv_world X w2 s I v key kc 47659 K)
    po so msg sig (abiI X w2 s I v po so _ A) hml hm hs (L15.frame_cdz X w2 _ s I v)
  exact ⟨world5_iff X w2 s I v _ _ H.1, world5_iff X w2 s I v _ _ H.2⟩

/-! The two sides. -/

/-- The world form of L16l's sides (generic). -/
theorem sides_world (pk : Bytes) (msg sig : Bytes) (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat)
    (H : (FIPS204.Verdict .l44 pk msg sig [] true →
      Ends5 (topI X w s I v) (xsW w) (.ret (verdict true)) ∧
        ∀ r, Halted5 r → Ends5 (topI X w s I v) (xsW w) r → r = .ret (verdict true)) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true →
      ∀ m' buf', ¬ Reach5 (topI X w s I v) (xsW w) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])
        ((.ret (verdict true), m'), buf')) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true → ∀ (n : Nat) (c : Nat → Nat),
      sampleNoble .l44 (signs ((xofN (hOf L16i.hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf L16i.hS) keccakF n).ball (sig.take 32))) = some c →
      RunEnd5 (topI X w s I v) (xsW w) ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict false)))) :
    (FIPS204.Verdict .l44 pk msg sig [] true →
      (WRet X w s I v (verdict true) ∨ WOut X w s I v) ∧ ∀ B, WRet X w s I v B → B = verdict true) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true → ¬ WRet X w s I v (verdict true)) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true → ∀ (n : Nat) (c : Nat → Nat),
      sampleNoble .l44 (signs ((xofN (hOf L16i.hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf L16i.hS) keccakF n).ball (sig.take 32))) = some c →
      WRet X w s I v (verdict false) ∨ WOut X w s I v) := by
  refine ⟨fun hb => ?_, fun hb hw => ?_, fun hb n c hc => ?_⟩
  · obtain ⟨h1, h2⟩ := H.1 hb
    exact ⟨wret_of_ends5 X w s I v _ h1, world5_unique X w s I v _ h2⟩
  · obtain ⟨m, b, hr⟩ := ends5_of_wret X w s I v _ hw
    exact H.2.1 hb m b hr
  · exact wret_of_ends5 X w s I v _ (ends5_of _ _ _ (H.2.2 hb n c hc))

/-- **DFS44G3 in the world model, the two sides stated apart.** -/
theorem dfs44g3_world_sides (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L16d.S.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (kc : List Nat) (K : KeyRegW w2 s key kc 53046)
    (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    (FIPS204.Verdict .l44 pk msg sig [] true →
      (WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v) ∧ ∀ B, WRet X w2 s I v B → B = verdict true) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true → ¬ WRet X w2 s I v (verdict true)) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true → ∀ (n : Nat) (c : Nat → Nat),
      sampleNoble .l44 (signs ((xofN (hOf L16i.hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf L16i.hS) keccakF n).ball (sig.take 32))) = some c →
      WRet X w2 s I v (verdict false) ∨ WOut X w2 s I v) := by
  have Dp := worldS X w0 creator init hinit s w1 hd w2 hk
  have CG := callModelG_topI X w2 s I v s
  exact sides_world pk msg sig X w2 s I v
    (L16l.dfs44g3_closed_sides pk key hkey hpk _ Dp.ctor _ _ Dp.ret _ Dp.inst (topI X w2 s I v) (xsW w2)
      (L15.frame_runsCode X w2 _ s I v) (L16i.CallModelM.of_G CG) (L16k.CallModelH.of_G CG)
      (L16i.CallModelR.of_G CG) (keyEnv_world X w2 s I v key kc 53046 K)
      po so msg sig (abiI X w2 s I v po so _ A) hml hm hs (L15.frame_cdz X w2 _ s I v))

/-- **DFS44G3C in the world model, the two sides stated apart.** -/
theorem dfs44g3c_world_sides (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L16d.C.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (kc : List Nat) (K : KeyRegW w2 s key kc 47659)
    (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    (FIPS204.Verdict .l44 pk msg sig [] true →
      (WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v) ∧ ∀ B, WRet X w2 s I v B → B = verdict true) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true → ¬ WRet X w2 s I v (verdict true)) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true → ∀ (n : Nat) (c : Nat → Nat),
      sampleNoble .l44 (signs ((xofN (hOf L16i.hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf L16i.hS) keccakF n).ball (sig.take 32))) = some c →
      WRet X w2 s I v (verdict false) ∨ WOut X w2 s I v) := by
  have Dp := worldC X w0 creator init hinit s w1 hd w2 hk
  have CG := callModelG_topI X w2 s I v s
  exact sides_world pk msg sig X w2 s I v
    (L16l.dfs44g3c_closed_sides pk key hkey hpk _ Dp.ctor _ _ Dp.ret _ Dp.inst (topI X w2 s I v) (xsW w2)
      (L15.frame_runsCode X w2 _ s I v) (L16i.CallModelM.of_G CG) (L16k.CallModelH.of_G CG)
      (L16i.CallModelR.of_G CG) (keyEnv_world X w2 s I v key kc 47659 K)
      po so msg sig (abiI X w2 s I v po so _ A) hml hm hs (L15.frame_cdz X w2 _ s I v))

/-- **DFS44G3 with the inline key contract of `key`** (L16c's template, constants fitting a PUSH28). -/
theorem keyRegW_inline (w : World) (s : Nat) (key : Key) (hlt : (w s).stor 0 < 2 ^ 256)
    (hcode : codesOf w ((w s).stor 0) = inlineCode key ++ key.tr.map UInt8.toNat) (htr : key.tr.length = 64)
    (hC : ∀ n i j, L16h.keyC key n i j < 256 ^ 28) : KeyRegW w s key (inlineCode key) 53046 :=
  ⟨hlt, hcode, inlineCode_length key, htr, keyCodeOK_inline key hC⟩

/-- **DFS44G3C with the compact key contract of `key`.** -/
theorem keyRegW_compact (w : World) (s : Nat) (key : Key) (hlt : (w s).stor 0 < 2 ^ 256)
    (hcode : codesOf w ((w s).stor 0) = compactCode key ++ key.tr.map UInt8.toNat) (htr : key.tr.length = 64)
    (hC : ∀ n i j, L16h.keyC key n i j < 256 ^ 28) : KeyRegW w s key (compactCode key) 47659 :=
  ⟨hlt, hcode, compactCode_length key, htr, keyCodeOK_compact key hC⟩

end L16n
