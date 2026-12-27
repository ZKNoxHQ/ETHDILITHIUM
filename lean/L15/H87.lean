/- SPDX-License-Identifier: MIT
   L15: DFQ87X2 (ML-DSA-87) in the world model.

   `world87`: if, in a world w0 where the helper account holds L2's image, a creation transaction with
   the init code of DFQ87X2 and the helper as argument created s (`Deployed`), and no code changed
   afterwards (`CodeKept`), then the creation frame satisfies L14b's `CtorCtx` (given two facts about
   KECCAK256: the hash of the terminal kernel and the hash of the helper's image is accepted), its
   constructor returned the runtime and created the terminal kernel T, and the codes of the later world
   are installed (`Installed`); s is not the helper; EXTCODEHASH of the helper did not change.

   `dfq87x2_world`, `dfq87x2_world_ctx`: the headline theorems of L14c in the world model. The success
   word returned by the transaction (bounded model) implies FIPS 204's verdict; FIPS 204's verdict
   implies that the transaction returns the success word or leaves the model (a call of 2^32 bytes or
   more). Of L14c's hypotheses, `D`, `hret`, `hW`, `hE`, `CM`, `hX`, `hXS`, `hhash`, `hcdz`, `hH` and
   `hhuge` are derived. -/
import L15.Common
import L14c.Headline87
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 100000

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict)
open MLDSA.KS.Deploy (Codes Installed Ctx Returns helperImg codeOf)
open L14b (KeyReg87 CtorCtx)

theorem rtBytes87_bytes : ∀ v ∈ L14b.rtBytes, v < 256 := by decide +kernel
theorem imgLit87_bytes : ByteList L14b.imgLit := by unfold ByteList; decide +kernel

theorem rtOut87_bytes (h s hs T : Nat) : ByteList (L14b.rtOut h s hs T) := by
  intro v hv
  unfold L14b.rtOut at hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.1 hv
  unfold L14b.rtVal
  split
  · exact Nat.mod_lt _ (by decide)
  · rw [List.getD_eq_getElem?_getD]
    cases e : L14b.rtBytes[i]? with
    | none => show (0 : Nat) < 256; decide
    | some x => exact rtBytes87_bytes x (List.mem_of_getElem? e)

/-- The deployment facts of DFQ87X2 in the world model. -/
structure Deploy87 (X : Ext) (w0 : World) (helper s : Nat) (init : List Nat) (w2 : World) (out : List Nat) (T : Nat) :
    Prop where
  ctor : CtorCtx (ctxD X w0 s init 0) helper
  ret : Returns (ctxD X w0 s init 0) out [(T, L14b.imgLit)]
  inst : Installed (codesOf w2) (ctxD X w0 s init 0) out [(T, L14b.imgLit)]
  ne : s ≠ helper
  hash : hashW X w2 helper = (ctxD X w0 s init 0).codehash helper
  helperCode : codesOf w2 helper = helperImg

/-- **DFQ87X2 deployed in the world model.** -/
theorem world87 (X : Ext) (hkT : X.kec L14b.imgLit = L14b.KJ) (hkH : X.kec helperImg ∈ L14b.allowedHashes)
    (w0 : World) (helper : Nat) (hH0 : codesOf w0 helper = helperImg) (hhl : helper < 2 ^ 160)
    (creator : Nat) (init : List Nat) (hinit : codeOf init = L14b.initCode helper) (hlen : init.length = L14b.initLen + 32)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2) :
    ∃ out T, Deploy87 X w0 helper s init w2 out T := by
  have hHne : (w0 helper).code ≠ [] := ne_nil_of_codes w0 helper _ hH0 helperImg_ne
  have hsh : s ≠ helper := fun e => hHne (e ▸ hd.fresh)
  have hhash0 : hashW X w0 helper = X.kec helperImg := by unfold hashW; rw [if_neg hHne, hH0]
  have D : CtorCtx (ctxD X w0 s init 0) helper :=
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
  obtain ⟨T, -, -, hmade, hout⟩ := L14b.deploy_returns _ helper D out made hret
  subst hmade
  have hT := deployed_made X w0 s init 0 out _ hret (T, L14b.imgLit) (List.mem_singleton_self _)
  have hTs : T ≠ s := hT.2
  have hTh : T ≠ helper := fun e => hHne (e ▸ hT.1)
  have hob : ByteList out := hout ▸ rtOut87_bytes _ _ _ _
  have hone : out ≠ [] := by
    intro e; have h2 := congrArg List.length hout
    rw [L14b.rtOut_length, e] at h2; cases h2
  have himne : L14b.imgLit ≠ [] := by intro e; have := L14b.imgLit_length; rw [e] at this; cases this
  -- the codes of w1
  have c1s : codesOf w1 s = out := by
    unfold codesOf; rw [hw1, install_self]; exact map_toNat_ofNat out hob
  have c1T : codesOf w1 T = L14b.imgLit := by
    unfold codesOf; rw [hw1, install_one _ _ _ _ _ hTs]; exact map_toNat_ofNat _ imgLit87_bytes
  have c1h : codesOf w1 helper = helperImg := by
    unfold codesOf; rw [hw1, install_other _ _ _ _ _ (Ne.symm hsh) (by simpa using hTh)]; exact hH0
  have w1h : (w1 helper).code = (w0 helper).code := by
    rw [hw1, install_other _ _ _ _ _ (Ne.symm hsh) (by simpa using hTh)]
  refine ⟨out, T, D, hret, ⟨?_, ?_⟩, hsh, ?_, ?_⟩
  · show codesOf w2 s = out
    rw [kept_code w1 w2 hk s (ne_nil_of_codes w1 s _ c1s hone), c1s]
  · intro p hp
    rw [List.mem_singleton] at hp
    subst hp
    show codesOf w2 T = L14b.imgLit
    rw [kept_code w1 w2 hk T (ne_nil_of_codes w1 T _ c1T himne), c1T]
  · show hashW X w2 helper = hashW X w0 helper
    have hne1 : (w1 helper).code ≠ [] := by rw [w1h]; exact hHne
    rw [hashW_kept X w1 w2 hk helper hne1]
    unfold hashW
    rw [w1h, if_neg hHne, if_neg hHne]
    unfold codesOf
    rw [w1h]
  · rw [kept_code w1 w2 hk helper (ne_nil_of_codes w1 helper _ c1h helperImg_ne), c1h]

theorem keyReg87_frame (X : Ext) (w : World) (Q Q' : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v : Nat) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg87 (frame X w Q a I v) W key addr dir) : KeyReg87 (frame X w Q' a I v) W key addr dir :=
  ⟨K.root, K.addrLt, K.code, K.dirLen, K.dirAddr, K.dirTr, K.trLen⟩

/-- **DFQ87X2 in the world model** (`verify(bytes,bytes32,bytes)`): the transaction that calls the deployed
    contract returns the success word ⇒ FIPS 204 (and Anthropic's ML_DSA.Verify) accepts; FIPS 204 accepts
    ⇒ the transaction returns the success word, or leaves the model (a call of ≥ 2^32 bytes). -/
theorem dfq87x2_world (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (X : Ext) (hkT : X.kec L14b.imgLit = L14b.KJ) (hkH : X.kec helperImg ∈ L14b.allowedHashes)
    (w0 : World) (helper : Nat) (hH0 : codesOf w0 helper = helperImg) (hhl : helper < 2 ^ 160)
    (creator : Nat) (init : List Nat) (hinit : codeOf init = L14b.initCode helper) (hlen : init.length = L14b.initLen + 32)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (I : List Nat) (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg87 (topG X w2 s I v) (codesOf w2) key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 (topG X w2 s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    ((WRet X w2 s I v (verdict true) → FIPS204.Verdict .l87 pk msg sig [] true) ∧
      (FIPS204.Verdict .l87 pk msg sig [] true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (verdict true) → L7.AVerify .l87 pk msg sig [] = some true) ∧
      (L7.AVerify .l87 pk msg sig [] = some true → WRet X w2 s I v (verdict true) ∨ WOut X w2 s I v)) := by
  obtain ⟨out, T, Dp⟩ := world87 X hkT hkH w0 helper hH0 hhl creator init hinit hlen s w1 hd w2 hk
  have H := L14c.dfq87x2_correct_full pk key hkey hpk _ helper Dp.ctor out T Dp.ret _ Dp.inst
    (topH X w2 helper s I v) (xsW w2) (frame_runsCode X w2 _ s I v) (callModelD_world X w2 helper s I v Dp.ne)
    (frame_extCode X w2 _ s I v) (frame_extSize w2) Dp.hash (frame_cdz X w2 _ s I v) Dp.helperCode
    (topH_hhuge X w2 helper s I v) addr dir (keyReg87_frame X w2 _ _ s I v _ key addr dir K) po so msg sig
    (abi3_frame X w2 _ _ s I v po so _ A) hml hm hs
  exact ⟨world_iff X w2 helper s I v _ _ H.1, world_iff X w2 helper s I v _ _ H.2⟩

/-- **DFQ87X2 in the world model, context entry** (`verify(bytes,bytes,bytes,bytes)`, |sig| = 4627,
    |ctx| ≤ 255). -/
theorem dfq87x2_world_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (X : Ext) (hkT : X.kec L14b.imgLit = L14b.KJ) (hkH : X.kec helperImg ∈ L14b.allowedHashes)
    (w0 : World) (helper : Nat) (hH0 : codesOf w0 helper = helperImg) (hhl : helper < 2 ^ 160)
    (creator : Nat) (init : List Nat) (hinit : codeOf init = L14b.initCode helper) (hlen : init.length = L14b.initLen + 32)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator init 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (I : List Nat) (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg87 (topG X w2 s I v) (codesOf w2) key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes)
    (A : Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt (cdOfL I) (4 + mo + 32) msg) (hs : SigAt (cdOfL I) (4 + so + 32) sig)
    (hc' : SigAt (cdOfL I) (4 + co + 32) ctx) :
    ((WRet X w2 s I v (wordBytes 1) → FIPS204.Verdict .l87 pk msg sig ctx true) ∧
      (FIPS204.Verdict .l87 pk msg sig ctx true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) ∧
    ((WRet X w2 s I v (wordBytes 1) → L7.AVerify .l87 pk msg sig ctx = some true) ∧
      (L7.AVerify .l87 pk msg sig ctx = some true → WRet X w2 s I v (wordBytes 1) ∨ WOut X w2 s I v)) := by
  obtain ⟨out, T, Dp⟩ := world87 X hkT hkH w0 helper hH0 hhl creator init hinit hlen s w1 hd w2 hk
  have H := L14c.dfq87x2_correct_ctx pk key hkey hpk _ helper Dp.ctor out T Dp.ret _ Dp.inst
    (topH X w2 helper s I v) (xsW w2) (frame_runsCode X w2 _ s I v) (callModelD_world X w2 helper s I v Dp.ne)
    (frame_extCode X w2 _ s I v) (frame_extSize w2) Dp.hash (frame_cdz X w2 _ s I v) Dp.helperCode
    (topH_hhuge X w2 helper s I v) addr dir (keyReg87_frame X w2 _ _ s I v _ key addr dir K) po mo so co msg sig ctx
    (abi4_frame X w2 _ _ s I v po mo so co _ _ _ A) hsl hcl hm hs hc'
  exact ⟨world_iff X w2 helper s I v _ _ H.1, world_iff X w2 helper s I v _ _ H.2⟩

end L15
