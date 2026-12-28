/- SPDX-License-Identifier: MIT
   L19e: **non-vacuity** of the headlines of DFQ44G3 / DFQ44G2, closed with the ACVP ML-DSA-44 key.

   The world (L15's `X0`: keccak 0, every CREATE at address 1; `wE`: no code anywhere):
   * the creation transaction from account 0 carries the artifact's init code (`initL`, 71 + TOP bytes) and creates
     the contract at 1 (`Deployed`: the constructor's actual run, `deploy3_exists` / `deploy2_exists`);
   * later, account 2 receives the key contract of `key` (`slabG key`) followed by its directory (tr), and slot 0
     of the contract is set to 2 (`wK44`,
     `CodeKept`, `KeyReg44GW`);
   * the input is L5j's `cdA44` (2,584 bytes: empty key, zero message, zero 2,420-byte signature) for
     `verify(bytes,bytes32,bytes)`, L14a's `cdB44` (2,680 bytes: empty key, message and context) for
     `verify(bytes,bytes,bytes,bytes)`; value 0.

   * `HypsW44 ic key` / `HypsW44ctx ic key`: every hypothesis of the world headlines after `hV` and the side
     condition; `dfq44g3_world_nonvacuous` (every key with `hkey`), `dfq44g3_world_nonvacuous_closed` (the ACVP key,
     `hkey` and `hpk` included: L5j's `K.hkey_pkLit44`, ExpandA evaluated in the kernel). The same for G2.
   * `Hyps44G ic TOP N ps key` / `Hyps44Gctx …`: every hypothesis of the frame headlines `dfq44g3_correct_of` /
     `_ctx_of` after `hV` and the side condition (deployment `CtorCtxG`/`Returns`/`Installed`, `RunsCode`,
     `CallModelG`, `ExtCodeOf`, `ExtSizeOf`, `KeyReg44G`, ABI, `hcdz`), derived from the world witness:
     `dfq44g3_correct_nonvacuous_closed`, `dfq44g3_correct_ctx_nonvacuous_closed` (and G2).
   * `Env44G` is satisfiable (`env44g3_nonvacuous`), `KeyReg44G` and `KeyReg44GW` too.
   * `_fires`: for any verify theorem `hV` whose side condition holds on the zero signature (e.g. `fun _ => True`),
     the headlines apply to the witness. -/
import L19e.World
import L5j.Witness
import L14a.Witness
import L15.WitG

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19e.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes Ctx Returns Installed RunsCode ExtCodeOf codeOf)
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict)
open L15 (Ext World codesOf xsW topI topG Deployed CodeKept DeployG worldG WRet WOut X0 wE install initL cdList ByteList)
open L3c (rtO CtorCtxG CallModelG)
open L5j (ExtSizeOf)
open L19e (KeyReg44G KeyReg44GW Env44G slabG VerifyIff44G VerifyIff44GCtx)

/-! The key contract of the witness: account 2. -/

def addrW (_k : Nat) : Nat := 2

/-- The directory of the root: tr. -/
def dirW (key : Key) (k : Nat) : List UInt8 := if k = 0 then key.tr else []

/-- The world after the key contract is created: the runtime rt at 1 (slot 0 holds 2), the key contract at 2. -/
def wK44 (rt : List Nat) (key : Key) : World := fun a =>
  if a = 1 then ⟨rt.map UInt8.ofNat, fun _ => 2⟩
  else if a = 2 then ⟨slabG key ++ dirW key 0, fun _ => 0⟩ else wE a

theorem keyRegW44 (rt : List Nat) (key : Key) (htr : key.tr.length = 64) :
    KeyReg44GW (wK44 rt key) 1 key addrW (dirW key) where
  root := rfl
  addrLt _ := by unfold addrW; decide
  code := by
    unfold codesOf wK44 addrW
    rw [if_neg (by omega), if_pos rfl]
  dirLen := by unfold dirW; rw [if_pos rfl, htr]
  dirTr i _ := by unfold dirW; rw [if_pos rfl]
  trLen := htr

/-- The world facts of the witness, for a G-contract whose constructor returns `rtO TOP N ps self`. -/
theorem witW44 (ic : Nat → Nat) (TOP N : Nat) (ps : List Nat) (init : List Nat) (hinit : codeOf init = ic)
    (hdep : ∀ C : Ctx, CtorCtxG C ic → C.value = 0 → Returns C (rtO TOP N ps C.self) [])
    (key : Key) (htr : key.tr.length = 64) :
    Deployed X0 wE 0 init 0 1 (install wE 1 (rtO TOP N ps 1) []) ∧
    CodeKept (install wE 1 (rtO TOP N ps 1) []) (wK44 (rtO TOP N ps 1) key) ∧
    KeyReg44GW (wK44 (rtO TOP N ps 1) key) 1 key addrW (dirW key) := by
  refine ⟨⟨rfl, rfl, rtO TOP N ps 1, [], hdep _ ⟨hinit, (show (1 : Nat) < 2 ^ 160 by decide)⟩ rfl, rfl⟩, ?_,
    keyRegW44 _ key htr⟩
  intro a ha
  by_cases h1 : a = 1
  · subst h1; unfold wK44; rw [if_pos rfl, L15.install_self]
  · rw [L15.install_other _ _ _ _ a h1 (fun _ h => by cases h)] at ha
    exact absurd rfl ha

theorem init3_zero : ∀ p, 71 + G3.TOP ≤ p → G3.initCode p = 0 := fun p hp => by
  unfold G3.initCode G3.initS L3c.imgB
  rw [if_neg (by omega), if_neg (by omega)]

theorem init2_zero : ∀ p, 71 + G2.TOP ≤ p → G2.initCode p = 0 := fun p hp => by
  unfold G2.initCode G2.initS L3c.imgB
  rw [if_neg (by omega), if_neg (by omega)]

/-- tr of an expanded ML-DSA-44 key has 64 bytes. -/
theorem tr44_length (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) :
    key.tr.length = 64 := by
  obtain ⟨a, c, hk⟩ := hkey
  rw [L10.tr_of_expandWith (expandBatched 56) transformN .l44 (fips a c) _ _ hk, Host.fips_hash]
  exact shake256_length _ 64

/-! The calldata of the witness. -/

theorem abiA (X : Ext) (w : World) (s : Nat) :
    Abi3 (topG X w s (cdList L5j.cdA44 2584) 0) 96 128 L5j.K.sig0.length ∧ L5j.msgA.length = 32 ∧
      (∀ i, i < 32 → cdOfL (cdList L5j.cdA44 2584) (36 + i) = L5j.msgA.getD i 0) ∧
      SigAt (cdOfL (cdList L5j.cdA44 2584)) (4 + 128 + 32) L5j.K.sig0 := by
  have hA := L15.cdOfL_cdList L5j.cdA44 2584 (fun i hi => L5j.cdA44_zero i (Or.inl (by omega)))
  have dA : (topG X w s (cdList L5j.cdA44 2584) 0).toEnv.cd = L5j.cdA44 := hA
  obtain ⟨A, hml, hm, hs, -⟩ := L5j.abi3_44 _ dA (by rw [L15.topG_cdsize, L15.cdList_length]) rfl
  exact ⟨A, hml, hm, hs⟩

theorem abiB (X : Ext) (w : World) (s : Nat) :
    Abi4 (topG X w s (cdList L14a.cdB44 2680) 0) 128 160 224 192 ([] : Bytes).length L5j.K.sig0.length
      ([] : Bytes).length ∧
      SigAt (cdOfL (cdList L14a.cdB44 2680)) (4 + 160 + 32) [] ∧
      SigAt (cdOfL (cdList L14a.cdB44 2680)) (4 + 224 + 32) L5j.K.sig0 ∧
      SigAt (cdOfL (cdList L14a.cdB44 2680)) (4 + 192 + 32) [] := by
  have hB := L15.cdOfL_cdList L14a.cdB44 2680 (fun i hi => L14a.cdB44_zero i (by omega))
  have dB : (topG X w s (cdList L14a.cdB44 2680) 0).toEnv.cd = L14a.cdB44 := hB
  obtain ⟨A, hm, hs, hc, -⟩ := L14a.abi4_44 _ dB (by rw [L15.topG_cdsize, L15.cdList_length]) rfl
  exact ⟨A, hm, hs, hc⟩

theorem sig0_length : L5j.K.sig0.length = 2420 := by simp [L5j.K.sig0]

/-! World headlines. -/

/-- The hypotheses of `dfq44g3_correct_world_of` (resp. G2, init code `ic`) after `hV`, `hP`. -/
def HypsW44 (ic : Nat → Nat) (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes),
    codeOf init = ic ∧ Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧ KeyReg44GW w2 s key addr dir ∧
    Abi3 (topG X w2 s I v) po so sig.length ∧ msg.length = 32 ∧
    (∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0) ∧ SigAt (cdOfL I) (4 + so + 32) sig

/-- The hypotheses of `dfq44g3_correct_ctx_world_of` (resp. G2) after `hV`. -/
def HypsW44ctx (ic : Nat → Nat) (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (I : List Nat) (v : Nat) (po mo so co : Nat) (msg sig ctx : Bytes),
    codeOf init = ic ∧ Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧ KeyReg44GW w2 s key addr dir ∧
    Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length ∧ sig.length = 2420 ∧ ctx.length ≤ 255 ∧
    SigAt (cdOfL I) (4 + mo + 32) msg ∧ SigAt (cdOfL I) (4 + so + 32) sig ∧ SigAt (cdOfL I) (4 + co + 32) ctx

theorem hypsW44 (ic : Nat → Nat) (TOP N : Nat) (ps : List Nat) (L : Nat) (hz : ∀ p, L ≤ p → ic p = 0)
    (hdep : ∀ C : Ctx, CtorCtxG C ic → C.value = 0 → Returns C (rtO TOP N ps C.self) [])
    (key : Key) (htr : key.tr.length = 64) : HypsW44 ic key ∧ HypsW44ctx ic key := by
  have hinit := L15.codeOf_initL ic L hz
  obtain ⟨hd, hk, K⟩ := witW44 ic TOP N ps (initL ic L) hinit hdep key htr
  obtain ⟨A, hml, hm, hs⟩ := abiA X0 (wK44 (rtO TOP N ps 1) key) 1
  obtain ⟨A', hm', hs', hc'⟩ := abiB X0 (wK44 (rtO TOP N ps 1) key) 1
  exact ⟨⟨X0, wE, 0, initL ic L, 1, _, _, addrW, dirW key, _, 0, 96, 128, L5j.msgA, L5j.K.sig0,
      hinit, hd, hk, K, A, hml, hm, hs⟩,
    ⟨X0, wE, 0, initL ic L, 1, _, _, addrW, dirW key, _, 0, 128, 160, 224, 192, [], L5j.K.sig0, [],
      hinit, hd, hk, K, A', sig0_length, Nat.zero_le _, hm', hs', hc'⟩⟩

/-- **Non-vacuity of the DFQ44G3 world headlines**: for every `pk` and `key` with `hkey`, all their hypotheses
    other than the verify theorem hold together. -/
theorem dfq44g3_world_nonvacuous (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) :
    HypsW44 G3.initCode key ∧ HypsW44ctx G3.initCode key :=
  hypsW44 _ G3.TOP G3.N G3.ps _ init3_zero (fun C D hv => deploy3_exists C D hv) key (tr44_length pk key hkey)

/-- **Non-vacuity of the DFQ44G2 world headlines.** -/
theorem dfq44g2_world_nonvacuous (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) :
    HypsW44 G2.initCode key ∧ HypsW44ctx G2.initCode key :=
  hypsW44 _ G2.TOP G2.N G2.ps _ init2_zero (fun C D hv => deploy2_exists C D hv) key (tr44_length pk key hkey)

/-- **Closed: every hypothesis of the DFQ44G3 world headlines holds together with `hkey` and `hpk`**, for the
    ACVP ML-DSA-44 key (sigVer tcId 3, ExpandA in the kernel, L5j). -/
theorem dfq44g3_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      HypsW44 G3.initCode key ∧ HypsW44ctx G3.initCode key :=
  ⟨L5j.K.pkLit, L5j.K.keyLit, L5j.K.hkey_pkLit44.1, L5j.K.hkey_pkLit44.2,
    dfq44g3_world_nonvacuous _ _ L5j.K.hkey_pkLit44.1⟩

/-- **Closed: the same for DFQ44G2.** -/
theorem dfq44g2_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      HypsW44 G2.initCode key ∧ HypsW44ctx G2.initCode key :=
  ⟨L5j.K.pkLit, L5j.K.keyLit, L5j.K.hkey_pkLit44.1, L5j.K.hkey_pkLit44.2,
    dfq44g2_world_nonvacuous _ _ L5j.K.hkey_pkLit44.1⟩

/-! Frame headlines. -/

/-- The hypotheses of `dfq44g3_correct_of` (init code `ic`) after `hV`, `hP`. -/
def Hyps44G (ic : Nat → Nat) (key : Key) : Prop :=
  ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
    CtorCtxG C ic ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧ CallModelG E W C.self ∧
    ExtCodeOf E W ∧ ExtSizeOf xs W ∧ KeyReg44G E W key addr dir ∧ Abi3 E po so sig.length ∧ msg.length = 32 ∧
    (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧ SigAt E.toEnv.cd (4 + so + 32) sig ∧
    (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)

/-- The hypotheses of `dfq44g3_correct_ctx_of` (init code `ic`) after `hV`. -/
def Hyps44Gctx (ic : Nat → Nat) (key : Key) : Prop :=
  ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
    CtorCtxG C ic ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧ CallModelG E W C.self ∧
    ExtCodeOf E W ∧ ExtSizeOf xs W ∧ KeyReg44G E W key addr dir ∧
    Abi4 E po mo so co msg.length sig.length ctx.length ∧ sig.length = 2420 ∧ ctx.length ≤ 255 ∧
    SigAt E.toEnv.cd (4 + mo + 32) msg ∧ SigAt E.toEnv.cd (4 + so + 32) sig ∧ SigAt E.toEnv.cd (4 + co + 32) ctx ∧
    (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)

/-- The frame hypotheses from the world ones (generic in the G-contract). -/
theorem hyps_of_world (ic : Nat → Nat) (TOP N : Nat) (ps : List Nat)
    (hdep : ∀ (C : Ctx), CtorCtxG C ic → ∀ out made, Returns C out made →
      C.value = 0 ∧ made = [] ∧ out = rtO TOP N ps C.self) (hne : 0 < TOP) (key : Key)
    (H : HypsW44 ic key) (H' : HypsW44ctx ic key) : Hyps44G ic key ∧ Hyps44Gctx ic key := by
  obtain ⟨X, w0, cr, init, s, w1, w2, addr, dir, I, v, po, so, msg, sig, hinit, hd, hk, K, A, hml, hm, hs⟩ := H
  obtain ⟨X', w0', cr', init', s', w1', w2', addr', dir', I', v', po', mo', so', co', msg', sig', ctx', hinit', hd',
    hk', K', A', hsl', hcl', hm', hs', hc'⟩ := H'
  have Dp := worldG X w0 cr init ic TOP N ps hinit hdep hne s w1 hd w2 hk
  have Dp' := worldG X' w0' cr' init' ic TOP N ps hinit' hdep hne s' w1' hd' w2' hk'
  have V := L19e.env_world TOP N ps X w0 s init w2 ic Dp key addr dir K I v
  have V' := L19e.env_world TOP N ps X' w0' s' init' w2' ic Dp' key addr' dir' K' I' v'
  exact ⟨⟨_, _, _, _, _, _, addr, dir, po, so, msg, sig, Dp.ctor, Dp.ret, Dp.inst, V.run, V.cm, V.ext, V.xsz,
      V.key, L15.abi3_frame X w2 _ _ s I v po so _ A, hml, hm, hs, V.cdz⟩,
    ⟨_, _, _, _, _, _, addr', dir', po', mo', so', co', msg', sig', ctx', Dp'.ctor, Dp'.ret, Dp'.inst, V'.run, V'.cm,
      V'.ext, V'.xsz, V'.key, L15.abi4_frame X' w2' _ _ s' I' v' po' mo' so' co' _ _ _ A', hsl', hcl', hm', hs', hc',
      V'.cdz⟩⟩

/-- **Closed: every hypothesis of `dfq44g3_correct_of` and `dfq44g3_correct_ctx_of` (other than the verify theorem
    and its side condition) holds together with `hkey` and `hpk`**, for the ACVP ML-DSA-44 key. -/
theorem dfq44g3_correct_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      Hyps44G G3.initCode key ∧ Hyps44Gctx G3.initCode key := by
  obtain ⟨pk, key, hkey, hpk, H, H'⟩ := dfq44g3_world_nonvacuous_closed
  exact ⟨pk, key, hkey, hpk, hyps_of_world _ _ _ _ (fun C D out made h => deploy3_returns C D out made h)
    L19e.TOP3_pos key H H'⟩

/-- **Closed: the same for DFQ44G2.** -/
theorem dfq44g2_correct_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      Hyps44G G2.initCode key ∧ Hyps44Gctx G2.initCode key := by
  obtain ⟨pk, key, hkey, hpk, H, H'⟩ := dfq44g2_world_nonvacuous_closed
  exact ⟨pk, key, hkey, hpk, hyps_of_world _ _ _ _ (fun C D out made h => deploy2_returns C D out made h)
    L19e.TOP2_pos key H H'⟩

/-! The new Props on their own. -/

/-- `Env44G` holds for the transaction's frame of the witness world (DFQ44G3, ACVP key). -/
theorem env44g3_nonvacuous :
    ∃ (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
      Env44G G3.TOP G3.N G3.ps E xs W s L5j.K.keyLit addr dir := by
  have hinit := L15.codeOf_initL G3.initCode _ init3_zero
  obtain ⟨hd, hk, K⟩ := witW44 G3.initCode G3.TOP G3.N G3.ps _ hinit (fun C D hv => deploy3_exists C D hv)
    L5j.K.keyLit L5j.trLit_length
  have Dp := L19e.world3 X0 wE 0 _ hinit 1 _ hd _ hk
  exact ⟨_, _, _, _, _, _, L19e.env_world _ _ _ X0 wE 1 _ _ _ Dp _ _ _ K [] 0⟩

/-- `Env44G` holds for the transaction's frame of the witness world (DFQ44G2, ACVP key). -/
theorem env44g2_nonvacuous :
    ∃ (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
      Env44G G2.TOP G2.N G2.ps E xs W s L5j.K.keyLit addr dir := by
  have hinit := L15.codeOf_initL G2.initCode _ init2_zero
  obtain ⟨hd, hk, K⟩ := witW44 G2.initCode G2.TOP G2.N G2.ps _ hinit (fun C D hv => deploy2_exists C D hv)
    L5j.K.keyLit L5j.trLit_length
  have Dp := L19e.world2 X0 wE 0 _ hinit 1 _ hd _ hk
  exact ⟨_, _, _, _, _, _, L19e.env_world _ _ _ X0 wE 1 _ _ _ Dp _ _ _ K [] 0⟩

/-- `KeyReg44GW` and `KeyReg44G` are satisfiable for the ACVP key. -/
theorem keyReg44G_nonvacuous :
    (∃ (w : World) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8), KeyReg44GW w s L5j.K.keyLit addr dir) ∧
    (∃ (E : Env3) (W : Codes) (addr : Nat → Nat) (dir : Nat → List UInt8), KeyReg44G E W L5j.K.keyLit addr dir) := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := env44g3_nonvacuous
  exact ⟨⟨_, _, _, _, keyRegW44 (rtO G3.TOP G3.N G3.ps 1) L5j.K.keyLit L5j.trLit_length⟩, ⟨E, W, addr, dir, V.key⟩⟩

/-! The headlines fire. -/

/-- **`dfq44g3_correct_of` fires on the closed witness**, for any verify theorem whose side condition holds on the
    zero signature (in particular `P := fun _ => True`). -/
theorem dfq44g3_correct_fires (P : Bytes → Prop) (hV : VerifyIff44G G3.TOP G3.N G3.ps L5j.K.pkLit L5j.K.keyLit P)
    (hP : P L5j.K.sig0) :
    ∃ (E : Env3) (xs : Nat → Nat) (msg : Bytes),
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 L5j.K.pkLit msg L5j.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 L5j.K.pkLit msg L5j.K.sig0 [] = some true) := by
  have hinit := L15.codeOf_initL G3.initCode _ init3_zero
  obtain ⟨hd, hk, K⟩ := witW44 G3.initCode G3.TOP G3.N G3.ps _ hinit (fun C D hv => deploy3_exists C D hv)
    L5j.K.keyLit L5j.trLit_length
  have Dp := L19e.world3 X0 wE 0 _ hinit 1 _ hd _ hk
  obtain ⟨A, hml, hm, hs⟩ := abiA X0 (wK44 (rtO G3.TOP G3.N G3.ps 1) L5j.K.keyLit) 1
  exact ⟨_, _, _, L19e.dfq44g3_correct_of _ _ P hV _ Dp.ctor _ _ Dp.ret _ Dp.inst _ _
    (L15.frame_runsCode _ _ _ _ _ _) (L16n.callModelG_topI _ _ _ _ _ _) (L15.frame_extCode _ _ _ _ _ _)
    (L16n.xsW_frame _) _ _ (L19e.keyReg_frame _ _ _ _ _ _ _ _ _ K) 96 128 _ _ (L15.abi3_frame _ _ _ _ _ _ _ _ _ _ A)
    hml hm hs (L15.frame_cdz _ _ _ _ _ _) hP⟩

/-- **`dfq44g3_correct_ctx_of` fires on the closed witness** (empty message and context, zero signature). -/
theorem dfq44g3_correct_ctx_fires (hV : VerifyIff44GCtx G3.TOP G3.N G3.ps L5j.K.pkLit L5j.K.keyLit) :
    ∃ (E : Env3) (xs : Nat → Nat),
      (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 L5j.K.pkLit [] L5j.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 L5j.K.pkLit [] L5j.K.sig0 [] = some true) := by
  have hinit := L15.codeOf_initL G3.initCode _ init3_zero
  obtain ⟨hd, hk, K⟩ := witW44 G3.initCode G3.TOP G3.N G3.ps _ hinit (fun C D hv => deploy3_exists C D hv)
    L5j.K.keyLit L5j.trLit_length
  have Dp := L19e.world3 X0 wE 0 _ hinit 1 _ hd _ hk
  obtain ⟨A, hm, hs, hc⟩ := abiB X0 (wK44 (rtO G3.TOP G3.N G3.ps 1) L5j.K.keyLit) 1
  exact ⟨_, _, L19e.dfq44g3_correct_ctx_of _ _ hV _ Dp.ctor _ _ Dp.ret _ Dp.inst _ _
    (L15.frame_runsCode _ _ _ _ _ _) (L16n.callModelG_topI _ _ _ _ _ _) (L15.frame_extCode _ _ _ _ _ _)
    (L16n.xsW_frame _) _ _ (L19e.keyReg_frame _ _ _ _ _ _ _ _ _ K) 128 160 224 192 _ _ _
    (L15.abi4_frame _ _ _ _ _ _ _ _ _ _ _ _ _ _ A) sig0_length (Nat.zero_le _) hm hs hc (L15.frame_cdz _ _ _ _ _ _)⟩

/-- **`dfq44g3_correct_world_of` fires on the closed world witness.** -/
theorem dfq44g3_world_fires (P : Bytes → Prop) (hV : VerifyIff44G G3.TOP G3.N G3.ps L5j.K.pkLit L5j.K.keyLit P)
    (hP : P L5j.K.sig0) :
    ∃ (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (msg : Bytes),
      L19e.WorldIff44 X w s I v L5j.K.pkLit msg L5j.K.sig0 [] (verdict true) := by
  have hinit := L15.codeOf_initL G3.initCode _ init3_zero
  obtain ⟨hd, hk, K⟩ := witW44 G3.initCode G3.TOP G3.N G3.ps _ hinit (fun C D hv => deploy3_exists C D hv)
    L5j.K.keyLit L5j.trLit_length
  obtain ⟨A, hml, hm, hs⟩ := abiA X0 (wK44 (rtO G3.TOP G3.N G3.ps 1) L5j.K.keyLit) 1
  exact ⟨_, _, _, _, _, _, L19e.dfq44g3_correct_world_of _ _ P hV X0 wE 0 _ hinit 1 _ hd _ hk _ _ K _ 0 96 128 _ _ A
    hml hm hs hP⟩

/-- **`dfq44g3_correct_ctx_world_of` fires on the closed world witness.** -/
theorem dfq44g3_ctx_world_fires (hV : VerifyIff44GCtx G3.TOP G3.N G3.ps L5j.K.pkLit L5j.K.keyLit) :
    ∃ (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat),
      L19e.WorldIff44 X w s I v L5j.K.pkLit [] L5j.K.sig0 [] (wordBytes 1) := by
  have hinit := L15.codeOf_initL G3.initCode _ init3_zero
  obtain ⟨hd, hk, K⟩ := witW44 G3.initCode G3.TOP G3.N G3.ps _ hinit (fun C D hv => deploy3_exists C D hv)
    L5j.K.keyLit L5j.trLit_length
  obtain ⟨A, hm, hs, hc⟩ := abiB X0 (wK44 (rtO G3.TOP G3.N G3.ps 1) L5j.K.keyLit) 1
  exact ⟨_, _, _, _, _, L19e.dfq44g3_correct_ctx_world_of _ _ hV X0 wE 0 _ hinit 1 _ hd _ hk _ _ K _ 0 128 160 224 192
    _ _ _ A sig0_length (Nat.zero_le _) hm hs hc⟩

/-- **`dfq44g2_correct_world_of` fires on the closed world witness.** -/
theorem dfq44g2_world_fires (P : Bytes → Prop) (hV : VerifyIff44G G2.TOP G2.N G2.ps L5j.K.pkLit L5j.K.keyLit P)
    (hP : P L5j.K.sig0) :
    ∃ (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (msg : Bytes),
      L19e.WorldIff44 X w s I v L5j.K.pkLit msg L5j.K.sig0 [] (verdict true) := by
  have hinit := L15.codeOf_initL G2.initCode _ init2_zero
  obtain ⟨hd, hk, K⟩ := witW44 G2.initCode G2.TOP G2.N G2.ps _ hinit (fun C D hv => deploy2_exists C D hv)
    L5j.K.keyLit L5j.trLit_length
  obtain ⟨A, hml, hm, hs⟩ := abiA X0 (wK44 (rtO G2.TOP G2.N G2.ps 1) L5j.K.keyLit) 1
  exact ⟨_, _, _, _, _, _, L19e.dfq44g2_correct_world_of _ _ P hV X0 wE 0 _ hinit 1 _ hd _ hk _ _ K _ 0 96 128 _ _ A
    hml hm hs hP⟩

end L19e.W
