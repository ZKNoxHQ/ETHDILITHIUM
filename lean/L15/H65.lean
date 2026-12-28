/- SPDX-License-Identifier: MIT
   L15: DFQ65X2 (ML-DSA-65, keyspecific2) in the world model.

   `world65`: the deployment facts (L3's `CtorCtx`, the constructor's return, the installed codes) from a
   creation transaction in the world model, as `world44`.

   `rt65_noExt`: no instruction start of the deployed runtime holds EXTCODESIZE, whatever the immutables
   (`wcheck` over the runtime image, `decide +kernel`). So a run of the world model (Evm5) of the deployed
   contract is a run of Evm4, the model of L10's theorems (`world_iff4`).

   `dfq65x2_world`, `dfq65x2_world_ctx`: L10's `dfq65x2_correct(_ctx)` in the world model. Of L10's
   hypotheses, `D`, `hret`, `hW`, `hE`, `CM`, `hX`, `hhash`, `hcdz`, `hH` and `hhuge` are derived. -/
import L15.Common
import L15.NoExt
import Headline
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 100000

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt Ends)
open MLDSA.KS.Deploy (Codes Installed Ctx Returns helperImg codeOf KeyReg)


/-! No EXTCODESIZE at a start of the runtime. -/

theorem patches65_in : ∀ q ∈ Deploy.patches, q.1 + 32 ≤ 24438 := by decide

theorem patchAt65_out (p : Nat) (hp : 24438 ≤ p) : Deploy.patchAt p = none := by
  unfold Deploy.patchAt
  rw [List.find?_eq_none]
  intro q hq
  have := patches65_in q hq
  simp only [Bool.and_eq_true, decide_eq_true_eq, not_and, Nat.not_lt]
  intro _
  omega

theorem rt65_check :
    wcheck Deploy.rtK 24438 (fun p => !(Deploy.patchAt p).isSome && Deploy.rtK p != 0x3b) 24438 0 = true := by
  decide +kernel

theorem rt65_noExt (h s hs T : Nat) :
    ∀ p, Start (fun q => (Deploy.rtOut h s hs T).getD q 0) p → (Deploy.rtOut h s hs T).getD p 0 ≠ 0x3b :=
  noExt_of_check _ Deploy.rtK 24438 (fun p => (Deploy.patchAt p).isSome) rt65_check
    (fun p hp => Deploy.rtOut_off h s hs T p (by simpa using hp))
    (fun p hp => by simp [patchAt65_out p hp])
    (fun p hp => by unfold Deploy.rtK; rw [if_neg (by omega)])


theorem imgLit65_bytes : ByteList Deploy.imgLit := by
  intro v hv
  unfold Deploy.imgLit at hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.1 hv
  exact Nat.mod_lt _ (by decide)

theorem rtOut65_bytes (h s hs T : Nat) : ByteList (Deploy.rtOut h s hs T) := by
  intro v hv
  unfold Deploy.rtOut at hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.1 hv
  unfold Deploy.rtVal
  split
  · exact Nat.mod_lt _ (by decide)
  · exact Nat.mod_lt _ (by decide)

theorem rtOut65_length (h s hs T : Nat) : (Deploy.rtOut h s hs T).length = 24438 := by simp [Deploy.rtOut]

/-- The deployment facts of DFQ65X2 in the world model. -/
structure Deploy65 (X : Ext) (w0 : World) (helper s : Nat) (init : List Nat) (w2 : World) (out : List Nat) (T : Nat) :
    Prop where
  ctor : Deploy.CtorCtx (ctxD X w0 s init 0) helper
  ret : Returns (ctxD X w0 s init 0) out [(T, Deploy.imgLit)]
  inst : Installed (codesOf w2) (ctxD X w0 s init 0) out [(T, Deploy.imgLit)]
  ne : s ≠ helper
  hash : hashW X w2 helper = (ctxD X w0 s init 0).codehash helper
  helperCode : codesOf w2 helper = helperImg
  noExt : ∀ p, Start (fun q => (codesOf w2 s).getD q 0) p → (codesOf w2 s).getD p 0 ≠ 0x3b

/-- **DFQ65X2 deployed in the world model.** -/
theorem world65 (X : Ext) (hkT : X.kec Deploy.imgLit = Deploy.KJ) (hkH : X.kec helperImg ∈ Deploy.allowedHashes)
    (w0 : World) (helper : Nat) (hH0 : codesOf w0 helper = helperImg) (hhl : helper < 2 ^ 160)
    (creator : Nat) (init : List Nat) (hinit : codeOf init = Deploy.initCode helper) (hlen : init.length = Deploy.initLen + 32)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2) :
    ∃ out T, Deploy65 X w0 helper s init w2 out T := by
  have hHne : (w0 helper).code ≠ [] := ne_nil_of_codes w0 helper _ hH0 helperImg_ne
  have hsh : s ≠ helper := fun e => hHne (e ▸ hd.fresh)
  have hhash0 : hashW X w0 helper = X.kec helperImg := by unfold hashW; rw [if_neg hHne, hH0]
  have D : Deploy.CtorCtx (ctxD X w0 s init 0) helper :=
    { code := hinit
      size := hlen
      self := by rw [hd.addr]; have := X.newLt creator init; show X.newAddr creator init < 2 ^ 256; omega
      value := rfl
      helperLt := hhl
      codehash := fun a => by
        show hashW X w0 a < 2 ^ 256
        unfold hashW; split
        · exact Nat.two_pow_pos 256
        · exact X.kecLt _
      kec := X.kecLt
      allowed := by show hashW X w0 helper ∈ _; rw [hhash0]; exact hkH
      kecImg := hkT
      create := createOK_mk X w0 1024 s init 0 }
  obtain ⟨out, made, hret, hw1⟩ := hd.ran
  obtain ⟨T, -, -, hmade, hout⟩ := Deploy.deploy_returns _ helper D out made hret
  subst hmade
  have hT := deployed_made X w0 s init 0 out _ hret (T, Deploy.imgLit) (List.mem_singleton_self _)
  have hTs : T ≠ s := hT.2
  have hTh : T ≠ helper := fun e => hHne (e ▸ hT.1)
  have hob : ByteList out := hout ▸ rtOut65_bytes _ _ _ _
  have hone : out ≠ [] := by
    intro e; have h2 := congrArg List.length hout
    rw [rtOut65_length, e] at h2; cases h2
  have himne : Deploy.imgLit ≠ [] := by intro e; have := Deploy.imgLit_length; rw [e] at this; cases this
  -- the codes of w1
  have c1s : codesOf w1 s = out := by
    unfold codesOf; rw [hw1, install_self]; exact map_toNat_ofNat out hob
  have c1T : codesOf w1 T = Deploy.imgLit := by
    unfold codesOf; rw [hw1, install_one _ _ _ _ _ hTs]; exact map_toNat_ofNat _ imgLit65_bytes
  have c1h : codesOf w1 helper = helperImg := by
    unfold codesOf; rw [hw1, install_other _ _ _ _ _ (Ne.symm hsh) (by simpa using hTh)]; exact hH0
  have w1h : (w1 helper).code = (w0 helper).code := by
    rw [hw1, install_other _ _ _ _ _ (Ne.symm hsh) (by simpa using hTh)]
  have c2s : codesOf w2 s = out := by
    rw [kept_code w1 w2 hk s (ne_nil_of_codes w1 s _ c1s hone), c1s]
  refine ⟨out, T, D, hret, ⟨?_, ?_⟩, hsh, ?_, ?_, ?_⟩
  · show codesOf w2 s = out
    rw [kept_code w1 w2 hk s (ne_nil_of_codes w1 s _ c1s hone), c1s]
  · intro p hp
    rw [List.mem_singleton] at hp
    subst hp
    show codesOf w2 T = Deploy.imgLit
    rw [kept_code w1 w2 hk T (ne_nil_of_codes w1 T _ c1T himne), c1T]
  · show hashW X w2 helper = hashW X w0 helper
    have hne1 : (w1 helper).code ≠ [] := by rw [w1h]; exact hHne
    rw [hashW_kept X w1 w2 hk helper hne1]
    unfold hashW
    rw [w1h, if_neg hHne, if_neg hHne]
    unfold codesOf
    rw [w1h]
  · rw [kept_code w1 w2 hk helper (ne_nil_of_codes w1 helper _ c1h helperImg_ne), c1h]
  · rw [c2s, hout]; exact rt65_noExt _ _ _ _

/-- The frame of a transaction runs Evm4 when no start of the code holds EXTCODESIZE. -/
theorem world_iff4 (X : Ext) (w : World) (helper s : Nat) (I : List Nat) (v : Nat) (B : List Nat) (P : Prop)
    (h3b : ∀ p, Start (fun q => (codesOf w s).getD q 0) p → (codesOf w s).getD p 0 ≠ 0x3b)
    (h : Ends (topH X w helper s I v) (.ret B) ↔ P) :
    (WRet X w s I v B → P) ∧ (P → WRet X w s I v B ∨ WOut X w s I v) := by
  have hc : ∀ p, (topH X w helper s I v).toEnv.code p = (codesOf w s).getD p 0 := fun p => codeFn_eq _ p
  have hcf : (topH X w helper s I v).toEnv.code = fun q => (codesOf w s).getD q 0 := funext hc
  have hJ : JdStart (topH X w helper s I v) := fun d hd => isJD_start _ d hd
  have h3 : ∀ p, Start (topH X w helper s I v).toEnv.code p → (topH X w helper s I v).toEnv.code p ≠ 0x3b := by
    rw [hcf]; exact h3b
  refine ⟨fun hw => h.1 ?_, fun hp => ?_⟩
  · obtain ⟨m, b, hr⟩ := wret_ideal X w s I v _ (topH_calls_small X w helper) B hw
    exact ⟨m, b, reach4_of_reach5 _ (xsW w) hJ h3 _ hr⟩
  · obtain ⟨m, b, hr⟩ := h.2 hp
    exact ideal_wret X w s I v _ (topH_calls_small X w helper) B m b (reach5_of_reach4' _ (xsW w) B m b hr)

theorem keyReg_frame (X : Ext) (w : World) (Q Q' : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v : Nat) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg (frame X w Q a I v) W key addr dir) : KeyReg (frame X w Q' a I v) W key addr dir :=
  ⟨K.root, K.addrLt, K.code, K.dirAddr, K.dirTr, K.trLen⟩

/-- **DFQ65X2 in the world model** (`verify(bytes,bytes32,bytes)`): the transaction that calls the deployed
    contract returns the success word ⇒ FIPS 204 (and Anthropic's ML_DSA.Verify) accepts; FIPS 204 accepts
    ⇒ the transaction returns the success word, or leaves the model (a call of ≥ 2^32 bytes). -/
theorem dfq65x2_world (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (X : Ext) (hkT : X.kec Deploy.imgLit = Deploy.KJ) (hkH : X.kec helperImg ∈ Deploy.allowedHashes)
    (w0 : World) (helper : Nat) (hH0 : codesOf w0 helper = helperImg) (hhl : helper < 2 ^ 160)
    (creator : Nat) (init : List Nat) (hinit : codeOf init = Deploy.initCode helper)
    (hlen : init.length = Deploy.initLen + 32)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (I : List Nat) (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg (topG X w2 s I v) (codesOf w2) key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    ((WRet X w2 s I v (wordBytes Host.OKW) → FIPS204.Verdict .l65 pk msg sig [] true) ∧
      (FIPS204.Verdict .l65 pk msg sig [] true → WRet X w2 s I v (wordBytes Host.OKW) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (wordBytes Host.OKW) → L7.AVerify .l65 pk msg sig [] = some true) ∧
      (L7.AVerify .l65 pk msg sig [] = some true → WRet X w2 s I v (wordBytes Host.OKW) ∨ WOut X w2 s I v)) := by
  obtain ⟨out, T, Dp⟩ := world65 X hkT hkH w0 helper hH0 hhl creator init hinit hlen s w1 hd w2 hk
  have H := L10.dfq65x2_correct pk key hkey hpk _ helper Dp.ctor out T Dp.ret _ Dp.inst
    (topH X w2 helper s I v) (frame_runsCode X w2 _ s I v) (callModelD_world X w2 helper s I v Dp.ne)
    (frame_extCode X w2 _ s I v) Dp.hash (frame_cdz X w2 _ s I v) Dp.helperCode
    (topH_hhuge X w2 helper s I v) addr dir (keyReg_frame X w2 _ _ s I v _ key addr dir K) po so msg sig
    (abi3_frame X w2 _ _ s I v po so _ A) hml hm hs
  have h3b := Dp.noExt
  exact ⟨world_iff4 X w2 helper s I v _ _ h3b H.1, world_iff4 X w2 helper s I v _ _ h3b H.2⟩

/-- **DFQ65X2 in the world model, context entry** (`verify(bytes,bytes,bytes,bytes)`, every |ctx| and |sig|). -/
theorem dfq65x2_world_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (X : Ext) (hkT : X.kec Deploy.imgLit = Deploy.KJ) (hkH : X.kec helperImg ∈ Deploy.allowedHashes)
    (w0 : World) (helper : Nat) (hH0 : codesOf w0 helper = helperImg) (hhl : helper < 2 ^ 160)
    (creator : Nat) (init : List Nat) (hinit : codeOf init = Deploy.initCode helper)
    (hlen : init.length = Deploy.initLen + 32)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (I : List Nat) (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg (topG X w2 s I v) (codesOf w2) key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes)
    (A : Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length)
    (hm : SigAt (cdOfL I) (4 + mo + 32) msg) (hs : SigAt (cdOfL I) (4 + so + 32) sig)
    (hc' : SigAt (cdOfL I) (4 + co + 32) ctx) :
    ((WRet X w2 s I v (wordBytes 1) → FIPS204.Verdict .l65 pk msg sig ctx true) ∧
      (FIPS204.Verdict .l65 pk msg sig ctx true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (wordBytes 1) → L7.AVerify .l65 pk msg sig ctx = some true) ∧
      (L7.AVerify .l65 pk msg sig ctx = some true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) := by
  obtain ⟨out, T, Dp⟩ := world65 X hkT hkH w0 helper hH0 hhl creator init hinit hlen s w1 hd w2 hk
  have H := L10.dfq65x2_correct_ctx pk key hkey hpk _ helper Dp.ctor out T Dp.ret _ Dp.inst
    (topH X w2 helper s I v) (frame_runsCode X w2 _ s I v) (callModelD_world X w2 helper s I v Dp.ne)
    (frame_extCode X w2 _ s I v) Dp.hash (frame_cdz X w2 _ s I v) Dp.helperCode
    (topH_hhuge X w2 helper s I v) addr dir (keyReg_frame X w2 _ _ s I v _ key addr dir K) po mo so co msg sig ctx
    (abi4_frame X w2 _ _ s I v po mo so co _ _ _ A) hm hs hc'
  have h3b := Dp.noExt
  exact ⟨world_iff4 X w2 helper s I v _ _ h3b H.1, world_iff4 X w2 helper s I v _ _ h3b H.2⟩

end L15
