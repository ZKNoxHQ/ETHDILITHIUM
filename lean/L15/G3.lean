/- SPDX-License-Identifier: MIT
   L15: DFQ65G3 in the world model (see HG2.lean). -/
import L15.HG2
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 100000

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt Ends)
open MLDSA.KS.Deploy (Codes Installed Ctx Returns codeOf FrameOf RunsCode)
open MLDSA.KS.L4e (HugeG)
open MLDSA.KS.Host.M (shakeM)
open L3c (rtO imgB inP CtorCtxG KeyRegG CallModelG)

theorem rtG3_check :
    wcheck (imgB L3c.G3.TOP L3c.G3.N) L3c.G3.TOP
      (fun p => !inP L3c.G3.ps p && imgB L3c.G3.TOP L3c.G3.N p != 0x3b) L3c.G3.TOP 0 = true := by
  decide +kernel

theorem rtG3_noExt (s : Nat) :
    ∀ p, Start (fun q => (rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps s).getD q 0) p →
      (rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps s).getD p 0 ≠ 0x3b :=
  noExt_of_check _ _ L3c.G3.TOP (inP L3c.G3.ps) rtG3_check
    (fun p hp => L3c.rtO_off _ _ _ s p hp)
    (fun p hp => by
      rw [Bool.eq_false_iff]; intro h
      simp [inP, L3c.inW, L3c.G3.ps] at h
      unfold L3c.G3.TOP at hp; omega)
    (fun p hp => by unfold imgB; rw [if_neg (by omega)])

theorem rtG3_exec (s : Nat) (cd : Nat → UInt8) :
    exec ((rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps s).map UInt8.ofNat) cd = .failed := by
  have hc : ∀ p, (fun p => (rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps s).getD p 0) p =
      (rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps s).getD p 0 := fun _ => rfl
  have p0 := L3c.codeAt_push L3c.G3.TOP L3c.G3.N L3c.G3.ps s _ hc 1 L3c.G3.r_push1 0
    (by simp [assemble, enc, Evm.be_length])
  have d := L3c.codeAt_seg L3c.G3.TOP L3c.G3.N L3c.G3.ps s _ hc 33 _ L3c.G3.r_disp
  exact L3c.W.exec_rt_failed _ (by rw [L3c.rtO_length]; decide) p0 (d 0 (by decide)) (d 1 (by decide)) cd

theorem rtG3_marked (X : Ext) (w : World) (s : Nat) (hs : s < 2 ^ 256)
    (hw : codesOf w s = rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps s) (J B : List Nat) (m' : Nat) :
    ¬ Reach3 (frame X w (callI X w 1023) s (wordBytes markG ++ J) 0) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') := by
  have hc : ∀ p, (frame X w (callI X w 1023) s (wordBytes markG ++ J) 0).toEnv.code p =
      (rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps s).getD p 0 := fun p => (codeFn_eq _ p).trans (by rw [← hw]; rfl)
  have hj := (frame_frameOf X w (callI X w 1023) s (wordBytes markG ++ J) 0).jd
  exact L4e.noRet3_marked _ (L3c.G3.dispG_of_rt _ s hc hj rfl hs) (L3c.G3.shakeRoute_of_rt _ s hc hj)
    (L3c.G3.hcode_of_rt _ s hc hj) J rfl B m'

theorem worldG3 (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L3c.G3.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2) :
    DeployG X w0 s init w2 L3c.G3.initCode L3c.G3.TOP L3c.G3.N L3c.G3.ps :=
  worldG X w0 creator init _ _ _ _ hinit (fun C D out made h => L3c.deployG3_returns C D out made h) (by decide)
    s w1 hd w2 hk

/-- **DFQ65G3 in the world model** (`verify(bytes,bytes32,bytes)`): the transaction that calls the deployed
    contract returns the success word ⇒ FIPS 204 (and Anthropic's ML_DSA.Verify) accepts; FIPS 204 accepts
    ⇒ the transaction returns the success word, or leaves the model (a call of ≥ 2^32 bytes). -/
theorem dfq65g3_world (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L3c.G3.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (I : List Nat) (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyRegG (topG X w2 s I v) (codesOf w2) key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    ((WRet X w2 s I v (wordBytes Host.OKW) → FIPS204.Verdict .l65 pk msg sig [] true) ∧
      (FIPS204.Verdict .l65 pk msg sig [] true → WRet X w2 s I v (wordBytes Host.OKW) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (wordBytes Host.OKW) → L7.AVerify .l65 pk msg sig [] = some true) ∧
      (L7.AVerify .l65 pk msg sig [] = some true → WRet X w2 s I v (wordBytes Host.OKW) ∨ WOut X w2 s I v)) := by
  have Dp := worldG3 X w0 creator init hinit s w1 hd w2 hk
  have hsl : s < 2 ^ 256 := by have := Dp.ctor.self; change s < 2 ^ 160 at this; omega
  have H := L3c.dfq65g3_correct_deployed pk key hkey hpk _ Dp.ctor _ _ Dp.ret _ Dp.inst
    (topHG X w2 s I v) (frame_runsCode X w2 _ s I v)
    (callModelG_world X w2 s I v (fun cd => by rw [Dp.code]; exact rtG3_exec s cd)
      (rtG3_marked X w2 s hsl Dp.code))
    (frame_extCode X w2 _ s I v) (frame_cdz X w2 _ s I v) (topHG_hhuge X w2 s I v) addr dir
    (keyRegG_frame X w2 _ _ s I v _ key addr dir K) po so msg sig (abi3_frame X w2 _ _ s I v po so _ A) hml hm hs
  have h3b : ∀ p, Start (fun q => (codesOf w2 s).getD q 0) p → (codesOf w2 s).getD p 0 ≠ 0x3b := by
    rw [Dp.code]; exact rtG3_noExt s
  exact ⟨world_iff4Q X w2 _ (patchG_small s _) s I v _ _ h3b H.1,
    world_iff4Q X w2 _ (patchG_small s _) s I v _ _ h3b H.2⟩

/-- **DFQ65G3 in the world model, context entry** (`verify(bytes,bytes,bytes,bytes)`). -/
theorem dfq65g3_world_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (hinit : codeOf init = L3c.G3.initCode)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (I : List Nat) (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyRegG (topG X w2 s I v) (codesOf w2) key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes)
    (A : Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length)
    (hm : SigAt (cdOfL I) (4 + mo + 32) msg) (hs : SigAt (cdOfL I) (4 + so + 32) sig)
    (hc' : SigAt (cdOfL I) (4 + co + 32) ctx) :
    ((WRet X w2 s I v (wordBytes 1) → FIPS204.Verdict .l65 pk msg sig ctx true) ∧
      (FIPS204.Verdict .l65 pk msg sig ctx true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (wordBytes 1) → L7.AVerify .l65 pk msg sig ctx = some true) ∧
      (L7.AVerify .l65 pk msg sig ctx = some true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) := by
  have Dp := worldG3 X w0 creator init hinit s w1 hd w2 hk
  have hsl : s < 2 ^ 256 := by have := Dp.ctor.self; change s < 2 ^ 160 at this; omega
  have H := L3c.dfq65g3_correct_deployed_ctx pk key hkey hpk _ Dp.ctor _ _ Dp.ret _ Dp.inst
    (topHG X w2 s I v) (frame_runsCode X w2 _ s I v)
    (callModelG_world X w2 s I v (fun cd => by rw [Dp.code]; exact rtG3_exec s cd)
      (rtG3_marked X w2 s hsl Dp.code))
    (frame_extCode X w2 _ s I v) (frame_cdz X w2 _ s I v) (topHG_hhuge X w2 s I v) addr dir
    (keyRegG_frame X w2 _ _ s I v _ key addr dir K) po mo so co msg sig ctx
    (abi4_frame X w2 _ _ s I v po mo so co _ _ _ A) hm hs hc'
  have h3b : ∀ p, Start (fun q => (codesOf w2 s).getD q 0) p → (codesOf w2 s).getD p 0 ≠ 0x3b := by
    rw [Dp.code]; exact rtG3_noExt s
  exact ⟨world_iff4Q X w2 _ (patchG_small s _) s I v _ _ h3b H.1,
    world_iff4Q X w2 _ (patchG_small s _) s I v _ _ h3b H.2⟩

end L15
