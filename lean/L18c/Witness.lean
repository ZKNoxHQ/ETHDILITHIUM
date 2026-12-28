/- SPDX-License-Identifier: MIT
   L18c: **non-vacuity** of the headlines of DFQ87G3 / DFQ87G2, closed with the ACVP ML-DSA-87 key.

   The world (L15's `X0`: keccak 0, every CREATE at address 1; `wE`: no code anywhere):
   * the creation transaction from account 0 carries the artifact's init code (`initL`, 71 + TOP bytes) and creates
     the contract at 1 (`Deployed`: the constructor's actual run, `deploy3_exists` / `deploy2_exists`);
   * later, accounts 2, 3, 4 receive the three key contracts of `key` (`slabG key k`), the root (2) followed by its
     directory (the addresses 3 and 4 as 32-byte words, then tr), and slot 0 of the contract is set to 2 (`wK87`,
     `CodeKept`, `KeyReg87GW`);
   * the input is L14b's `cdA87` (4,791 bytes: empty key, zero message, zero 4,627-byte signature) for
     `verify(bytes,bytes32,bytes)`, L14c's `cdB87` (4,887 bytes: empty key, message and context) for
     `verify(bytes,bytes,bytes,bytes)`; value 0.

   * `HypsW87 ic key` / `HypsW87ctx ic key`: every hypothesis of the world headlines after `hV` and the side
     condition; `dfq87g3_world_nonvacuous` (every key with `hkey`), `dfq87g3_world_nonvacuous_closed` (the ACVP key,
     `hkey` and `hpk` included: L14b's `K.hkey_pkLit87`, ExpandA evaluated in the kernel). The same for G2.
   * `Hyps87G ic TOP N ps key` / `Hyps87Gctx …`: every hypothesis of the frame headlines `dfq87g3_correct_of` /
     `_ctx_of` after `hV` and the side condition (deployment `CtorCtxG`/`Returns`/`Installed`, `RunsCode`,
     `CallModelG`, `ExtCodeOf`, `ExtSizeOf`, `KeyReg87G`, ABI, `hcdz`), derived from the world witness:
     `dfq87g3_correct_nonvacuous_closed`, `dfq87g3_correct_ctx_nonvacuous_closed` (and G2).
   * `Env87G` is satisfiable (`env87g3_nonvacuous`), `KeyReg87G` and `KeyReg87GW` too.
   * `_fires`: for any verify theorem `hV` whose side condition holds on the zero signature (e.g. `fun _ => True`),
     the headlines apply to the witness. -/
import L18c.World
import L14b.Witness87
import L14c.Witness87F
import L15.WitG

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L18c.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes Ctx Returns Installed RunsCode ExtCodeOf codeOf)
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict)
open L15 (Ext World codesOf xsW topI topG Deployed CodeKept DeployG worldG WRet WOut X0 wE install initL cdList ByteList)
open L3c (rtO CtorCtxG CallModelG)
open L5j (ExtSizeOf)
open L18c (KeyReg87G KeyReg87GW Env87G slabG VerifyIff87G VerifyIff87GCtx)

/-! The key contracts of the witness: 2 (root), 3, 4. -/

def addrW (k : Nat) : Nat := if k < 3 then 2 + k else 0

/-- The directory of the root: the addresses 3 and 4 as 32-byte words, then tr. -/
def dirW (key : Key) (k : Nat) : List UInt8 :=
  if k = 0 then (List.range 64).map (fun i => UInt8.ofNat (Dec.bt (i % 32) (3 + i / 32))) ++ key.tr else []

/-- The world after the key contracts are created: the runtime rt at 1 (slot 0 holds 2), the key contracts at
    2, 3, 4. -/
def wK87 (rt : List Nat) (key : Key) : World := fun a =>
  if a = 1 then ⟨rt.map UInt8.ofNat, fun _ => 2⟩
  else if 2 ≤ a ∧ a < 5 then ⟨slabG key (a - 2) ++ dirW key (a - 2), fun _ => 0⟩ else wE a

theorem keyRegW87 (rt : List Nat) (key : Key) (htr : key.tr.length = 64) :
    KeyReg87GW (wK87 rt key) 1 key addrW (dirW key) where
  root := rfl
  addrLt k := by
    unfold addrW; split
    · have : 2 + k < 5 := by omega
      exact Nat.lt_of_lt_of_le this (by decide)
    · exact Nat.two_pow_pos 256
  code k hk := by
    unfold codesOf wK87 addrW
    rw [if_pos hk, if_neg (by omega), if_pos (by omega), show 2 + k - 2 = k by omega]
  dirLen := by unfold dirW; rw [if_pos rfl, List.length_append, List.length_map, List.length_range, htr]
  dirAddr k hk i hi := by
    have hb : Dec.bt i (3 + k) < 256 := by unfold Dec.bt; split <;> omega
    unfold dirW addrW
    rw [if_pos rfl, if_pos (by omega), List.getD_eq_getElem?_getD, List.getElem?_append_left (by simp; omega),
      List.getElem?_map, List.getElem?_range (by omega)]
    simp only [Option.map_some, Option.getD_some]
    rw [show (32 * k + i) % 32 = i by omega, show (32 * k + i) / 32 = k by omega, show 2 + (k + 1) = 3 + k by omega]
    exact Nat.mod_eq_of_lt hb
  dirTr i hi := by
    unfold dirW
    rw [if_pos rfl, List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp), List.length_map,
      List.length_range, show 64 + i - 64 = i by omega, ← List.getD_eq_getElem?_getD]
  trLen := htr

/-- The world facts of the witness, for a G-contract whose constructor returns `rtO TOP N ps self`. -/
theorem witW87 (ic : Nat → Nat) (TOP N : Nat) (ps : List Nat) (init : List Nat) (hinit : codeOf init = ic)
    (hdep : ∀ C : Ctx, CtorCtxG C ic → C.value = 0 → Returns C (rtO TOP N ps C.self) [])
    (key : Key) (htr : key.tr.length = 64) :
    Deployed X0 wE 0 init 0 1 (install wE 1 (rtO TOP N ps 1) []) ∧
    CodeKept (install wE 1 (rtO TOP N ps 1) []) (wK87 (rtO TOP N ps 1) key) ∧
    KeyReg87GW (wK87 (rtO TOP N ps 1) key) 1 key addrW (dirW key) := by
  refine ⟨⟨rfl, rfl, rtO TOP N ps 1, [], hdep _ ⟨hinit, (show (1 : Nat) < 2 ^ 160 by decide)⟩ rfl, rfl⟩, ?_,
    keyRegW87 _ key htr⟩
  intro a ha
  by_cases h1 : a = 1
  · subst h1; unfold wK87; rw [if_pos rfl, L15.install_self]
  · rw [L15.install_other _ _ _ _ a h1 (fun _ h => by cases h)] at ha
    exact absurd rfl ha

theorem init3_zero : ∀ p, 71 + G3.TOP ≤ p → G3.initCode p = 0 := fun p hp => by
  unfold G3.initCode G3.initS L3c.imgB
  rw [if_neg (by omega), if_neg (by omega)]

theorem init2_zero : ∀ p, 71 + G2.TOP ≤ p → G2.initCode p = 0 := fun p hp => by
  unfold G2.initCode G2.initS L3c.imgB
  rw [if_neg (by omega), if_neg (by omega)]

/-- tr of an expanded ML-DSA-87 key has 64 bytes. -/
theorem tr87_length (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) :
    key.tr.length = 64 := by
  obtain ⟨a, c, hk⟩ := hkey
  rw [L10.tr_of_expandWith (expandBatched 56) transformN .l87 (fips a c) _ _ hk, Host.fips_hash]
  exact shake256_length _ 64

/-! The calldata of the witness. -/

theorem abiA (X : Ext) (w : World) (s : Nat) :
    Abi3 (topG X w s (cdList L14b.cdA87 4791) 0) 96 128 L14b.K.sig0.length ∧ L14b.msgA.length = 32 ∧
      (∀ i, i < 32 → cdOfL (cdList L14b.cdA87 4791) (36 + i) = L14b.msgA.getD i 0) ∧
      SigAt (cdOfL (cdList L14b.cdA87 4791)) (4 + 128 + 32) L14b.K.sig0 := by
  have hA := L15.cdOfL_cdList L14b.cdA87 4791 (fun i hi => L14b.cdA87_zero i (Or.inl (by omega)))
  have dA : (topG X w s (cdList L14b.cdA87 4791) 0).toEnv.cd = L14b.cdA87 := hA
  obtain ⟨A, hml, hm, hs, -⟩ := L14b.abi3_87 _ dA (by rw [L15.topG_cdsize, L15.cdList_length]) rfl
  exact ⟨A, hml, hm, hs⟩

theorem abiB (X : Ext) (w : World) (s : Nat) :
    Abi4 (topG X w s (cdList L14c.cdB87 4887) 0) 128 160 224 192 ([] : Bytes).length L14b.K.sig0.length
      ([] : Bytes).length ∧
      SigAt (cdOfL (cdList L14c.cdB87 4887)) (4 + 160 + 32) [] ∧
      SigAt (cdOfL (cdList L14c.cdB87 4887)) (4 + 224 + 32) L14b.K.sig0 ∧
      SigAt (cdOfL (cdList L14c.cdB87 4887)) (4 + 192 + 32) [] := by
  have hB := L15.cdOfL_cdList L14c.cdB87 4887 (fun i hi => L14c.cdB87_zero i (by omega))
  have dB : (topG X w s (cdList L14c.cdB87 4887) 0).toEnv.cd = L14c.cdB87 := hB
  obtain ⟨A, hm, hs, hc, -⟩ := L14c.abi4_87 _ dB (by rw [L15.topG_cdsize, L15.cdList_length]) rfl
  exact ⟨A, hm, hs, hc⟩

theorem sig0_length : L14b.K.sig0.length = 4627 := by simp [L14b.K.sig0]

/-! World headlines. -/

/-- The hypotheses of `dfq87g3_correct_world_of` (resp. G2, init code `ic`) after `hV`, `hP`. -/
def HypsW87 (ic : Nat → Nat) (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (I : List Nat) (v : Nat) (po so : Nat) (msg sig : Bytes),
    codeOf init = ic ∧ Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧ KeyReg87GW w2 s key addr dir ∧
    Abi3 (topG X w2 s I v) po so sig.length ∧ msg.length = 32 ∧
    (∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0) ∧ SigAt (cdOfL I) (4 + so + 32) sig

/-- The hypotheses of `dfq87g3_correct_ctx_world_of` (resp. G2) after `hV`. -/
def HypsW87ctx (ic : Nat → Nat) (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (I : List Nat) (v : Nat) (po mo so co : Nat) (msg sig ctx : Bytes),
    codeOf init = ic ∧ Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧ KeyReg87GW w2 s key addr dir ∧
    Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length ∧ sig.length = 4627 ∧ ctx.length ≤ 255 ∧
    SigAt (cdOfL I) (4 + mo + 32) msg ∧ SigAt (cdOfL I) (4 + so + 32) sig ∧ SigAt (cdOfL I) (4 + co + 32) ctx

theorem hypsW87 (ic : Nat → Nat) (TOP N : Nat) (ps : List Nat) (L : Nat) (hz : ∀ p, L ≤ p → ic p = 0)
    (hdep : ∀ C : Ctx, CtorCtxG C ic → C.value = 0 → Returns C (rtO TOP N ps C.self) [])
    (key : Key) (htr : key.tr.length = 64) : HypsW87 ic key ∧ HypsW87ctx ic key := by
  have hinit := L15.codeOf_initL ic L hz
  obtain ⟨hd, hk, K⟩ := witW87 ic TOP N ps (initL ic L) hinit hdep key htr
  obtain ⟨A, hml, hm, hs⟩ := abiA X0 (wK87 (rtO TOP N ps 1) key) 1
  obtain ⟨A', hm', hs', hc'⟩ := abiB X0 (wK87 (rtO TOP N ps 1) key) 1
  exact ⟨⟨X0, wE, 0, initL ic L, 1, _, _, addrW, dirW key, _, 0, 96, 128, L14b.msgA, L14b.K.sig0,
      hinit, hd, hk, K, A, hml, hm, hs⟩,
    ⟨X0, wE, 0, initL ic L, 1, _, _, addrW, dirW key, _, 0, 128, 160, 224, 192, [], L14b.K.sig0, [],
      hinit, hd, hk, K, A', sig0_length, Nat.zero_le _, hm', hs', hc'⟩⟩

/-- **Non-vacuity of the DFQ87G3 world headlines**: for every `pk` and `key` with `hkey`, all their hypotheses
    other than the verify theorem hold together. -/
theorem dfq87g3_world_nonvacuous (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) :
    HypsW87 G3.initCode key ∧ HypsW87ctx G3.initCode key :=
  hypsW87 _ G3.TOP G3.N G3.ps _ init3_zero (fun C D hv => deploy3_exists C D hv) key (tr87_length pk key hkey)

/-- **Non-vacuity of the DFQ87G2 world headlines.** -/
theorem dfq87g2_world_nonvacuous (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) :
    HypsW87 G2.initCode key ∧ HypsW87ctx G2.initCode key :=
  hypsW87 _ G2.TOP G2.N G2.ps _ init2_zero (fun C D hv => deploy2_exists C D hv) key (tr87_length pk key hkey)

/-- **Closed: every hypothesis of the DFQ87G3 world headlines holds together with `hkey` and `hpk`**, for the
    ACVP ML-DSA-87 key (sigVer tgId 5 tcId 63, ExpandA in the kernel, L14b). -/
theorem dfq87g3_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      HypsW87 G3.initCode key ∧ HypsW87ctx G3.initCode key :=
  ⟨L14b.K.pkLit, L14b.K.keyLit, L14b.K.hkey_pkLit87.1, L14b.K.hkey_pkLit87.2,
    dfq87g3_world_nonvacuous _ _ L14b.K.hkey_pkLit87.1⟩

/-- **Closed: the same for DFQ87G2.** -/
theorem dfq87g2_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      HypsW87 G2.initCode key ∧ HypsW87ctx G2.initCode key :=
  ⟨L14b.K.pkLit, L14b.K.keyLit, L14b.K.hkey_pkLit87.1, L14b.K.hkey_pkLit87.2,
    dfq87g2_world_nonvacuous _ _ L14b.K.hkey_pkLit87.1⟩

/-! Frame headlines. -/

/-- The hypotheses of `dfq87g3_correct_of` (init code `ic`) after `hV`, `hP`. -/
def Hyps87G (ic : Nat → Nat) (key : Key) : Prop :=
  ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
    CtorCtxG C ic ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧ CallModelG E W C.self ∧
    ExtCodeOf E W ∧ ExtSizeOf xs W ∧ KeyReg87G E W key addr dir ∧ Abi3 E po so sig.length ∧ msg.length = 32 ∧
    (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧ SigAt E.toEnv.cd (4 + so + 32) sig ∧
    (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)

/-- The hypotheses of `dfq87g3_correct_ctx_of` (init code `ic`) after `hV`. -/
def Hyps87Gctx (ic : Nat → Nat) (key : Key) : Prop :=
  ∃ (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
    CtorCtxG C ic ∧ Returns C out made ∧ Installed W C out made ∧ RunsCode E (W C.self) ∧ CallModelG E W C.self ∧
    ExtCodeOf E W ∧ ExtSizeOf xs W ∧ KeyReg87G E W key addr dir ∧
    Abi4 E po mo so co msg.length sig.length ctx.length ∧ sig.length = 4627 ∧ ctx.length ≤ 255 ∧
    SigAt E.toEnv.cd (4 + mo + 32) msg ∧ SigAt E.toEnv.cd (4 + so + 32) sig ∧ SigAt E.toEnv.cd (4 + co + 32) ctx ∧
    (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)

/-- The frame hypotheses from the world ones (generic in the G-contract). -/
theorem hyps_of_world (ic : Nat → Nat) (TOP N : Nat) (ps : List Nat)
    (hdep : ∀ (C : Ctx), CtorCtxG C ic → ∀ out made, Returns C out made →
      C.value = 0 ∧ made = [] ∧ out = rtO TOP N ps C.self) (hne : 0 < TOP) (key : Key)
    (H : HypsW87 ic key) (H' : HypsW87ctx ic key) : Hyps87G ic key ∧ Hyps87Gctx ic key := by
  obtain ⟨X, w0, cr, init, s, w1, w2, addr, dir, I, v, po, so, msg, sig, hinit, hd, hk, K, A, hml, hm, hs⟩ := H
  obtain ⟨X', w0', cr', init', s', w1', w2', addr', dir', I', v', po', mo', so', co', msg', sig', ctx', hinit', hd',
    hk', K', A', hsl', hcl', hm', hs', hc'⟩ := H'
  have Dp := worldG X w0 cr init ic TOP N ps hinit hdep hne s w1 hd w2 hk
  have Dp' := worldG X' w0' cr' init' ic TOP N ps hinit' hdep hne s' w1' hd' w2' hk'
  have V := L18c.env_world TOP N ps X w0 s init w2 ic Dp key addr dir K I v
  have V' := L18c.env_world TOP N ps X' w0' s' init' w2' ic Dp' key addr' dir' K' I' v'
  exact ⟨⟨_, _, _, _, _, _, addr, dir, po, so, msg, sig, Dp.ctor, Dp.ret, Dp.inst, V.run, V.cm, V.ext, V.xsz,
      V.key, L15.abi3_frame X w2 _ _ s I v po so _ A, hml, hm, hs, V.cdz⟩,
    ⟨_, _, _, _, _, _, addr', dir', po', mo', so', co', msg', sig', ctx', Dp'.ctor, Dp'.ret, Dp'.inst, V'.run, V'.cm,
      V'.ext, V'.xsz, V'.key, L15.abi4_frame X' w2' _ _ s' I' v' po' mo' so' co' _ _ _ A', hsl', hcl', hm', hs', hc',
      V'.cdz⟩⟩

/-- **Closed: every hypothesis of `dfq87g3_correct_of` and `dfq87g3_correct_ctx_of` (other than the verify theorem
    and its side condition) holds together with `hkey` and `hpk`**, for the ACVP ML-DSA-87 key. -/
theorem dfq87g3_correct_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      Hyps87G G3.initCode key ∧ Hyps87Gctx G3.initCode key := by
  obtain ⟨pk, key, hkey, hpk, H, H'⟩ := dfq87g3_world_nonvacuous_closed
  exact ⟨pk, key, hkey, hpk, hyps_of_world _ _ _ _ (fun C D out made h => deploy3_returns C D out made h)
    L18c.TOP3_pos key H H'⟩

/-- **Closed: the same for DFQ87G2.** -/
theorem dfq87g2_correct_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      Hyps87G G2.initCode key ∧ Hyps87Gctx G2.initCode key := by
  obtain ⟨pk, key, hkey, hpk, H, H'⟩ := dfq87g2_world_nonvacuous_closed
  exact ⟨pk, key, hkey, hpk, hyps_of_world _ _ _ _ (fun C D out made h => deploy2_returns C D out made h)
    L18c.TOP2_pos key H H'⟩

/-! The new Props on their own. -/

/-- `Env87G` holds for the transaction's frame of the witness world (DFQ87G3, ACVP key). -/
theorem env87g3_nonvacuous :
    ∃ (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
      Env87G G3.TOP G3.N G3.ps E xs W s L14b.K.keyLit addr dir := by
  have hinit := L15.codeOf_initL G3.initCode _ init3_zero
  obtain ⟨hd, hk, K⟩ := witW87 G3.initCode G3.TOP G3.N G3.ps _ hinit (fun C D hv => deploy3_exists C D hv)
    L14b.K.keyLit L14b.trLit_length
  have Dp := L18c.world3 X0 wE 0 _ hinit 1 _ hd _ hk
  exact ⟨_, _, _, _, _, _, L18c.env_world _ _ _ X0 wE 1 _ _ _ Dp _ _ _ K [] 0⟩

/-- `Env87G` holds for the transaction's frame of the witness world (DFQ87G2, ACVP key). -/
theorem env87g2_nonvacuous :
    ∃ (E : Env3) (xs : Nat → Nat) (W : Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
      Env87G G2.TOP G2.N G2.ps E xs W s L14b.K.keyLit addr dir := by
  have hinit := L15.codeOf_initL G2.initCode _ init2_zero
  obtain ⟨hd, hk, K⟩ := witW87 G2.initCode G2.TOP G2.N G2.ps _ hinit (fun C D hv => deploy2_exists C D hv)
    L14b.K.keyLit L14b.trLit_length
  have Dp := L18c.world2 X0 wE 0 _ hinit 1 _ hd _ hk
  exact ⟨_, _, _, _, _, _, L18c.env_world _ _ _ X0 wE 1 _ _ _ Dp _ _ _ K [] 0⟩

/-- `KeyReg87GW` and `KeyReg87G` are satisfiable for the ACVP key. -/
theorem keyReg87G_nonvacuous :
    (∃ (w : World) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8), KeyReg87GW w s L14b.K.keyLit addr dir) ∧
    (∃ (E : Env3) (W : Codes) (addr : Nat → Nat) (dir : Nat → List UInt8), KeyReg87G E W L14b.K.keyLit addr dir) := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := env87g3_nonvacuous
  exact ⟨⟨_, _, _, _, keyRegW87 (rtO G3.TOP G3.N G3.ps 1) L14b.K.keyLit L14b.trLit_length⟩, ⟨E, W, addr, dir, V.key⟩⟩

/-! The headlines fire. -/

/-- **`dfq87g3_correct_of` fires on the closed witness**, for any verify theorem whose side condition holds on the
    zero signature (in particular `P := fun _ => True`). -/
theorem dfq87g3_correct_fires (P : Bytes → Prop) (hV : VerifyIff87G G3.TOP G3.N G3.ps L14b.K.pkLit L14b.K.keyLit P)
    (hP : P L14b.K.sig0) :
    ∃ (E : Env3) (xs : Nat → Nat) (msg : Bytes),
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 L14b.K.pkLit msg L14b.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 L14b.K.pkLit msg L14b.K.sig0 [] = some true) := by
  have hinit := L15.codeOf_initL G3.initCode _ init3_zero
  obtain ⟨hd, hk, K⟩ := witW87 G3.initCode G3.TOP G3.N G3.ps _ hinit (fun C D hv => deploy3_exists C D hv)
    L14b.K.keyLit L14b.trLit_length
  have Dp := L18c.world3 X0 wE 0 _ hinit 1 _ hd _ hk
  obtain ⟨A, hml, hm, hs⟩ := abiA X0 (wK87 (rtO G3.TOP G3.N G3.ps 1) L14b.K.keyLit) 1
  exact ⟨_, _, _, L18c.dfq87g3_correct_of _ _ P hV _ Dp.ctor _ _ Dp.ret _ Dp.inst _ _
    (L15.frame_runsCode _ _ _ _ _ _) (L16n.callModelG_topI _ _ _ _ _ _) (L15.frame_extCode _ _ _ _ _ _)
    (L16n.xsW_frame _) _ _ (L18c.keyReg_frame _ _ _ _ _ _ _ _ _ K) 96 128 _ _ (L15.abi3_frame _ _ _ _ _ _ _ _ _ _ A)
    hml hm hs (L15.frame_cdz _ _ _ _ _ _) hP⟩

/-- **`dfq87g3_correct_ctx_of` fires on the closed witness** (empty message and context, zero signature). -/
theorem dfq87g3_correct_ctx_fires (hV : VerifyIff87GCtx G3.TOP G3.N G3.ps L14b.K.pkLit L14b.K.keyLit) :
    ∃ (E : Env3) (xs : Nat → Nat),
      (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l87 L14b.K.pkLit [] L14b.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l87 L14b.K.pkLit [] L14b.K.sig0 [] = some true) := by
  have hinit := L15.codeOf_initL G3.initCode _ init3_zero
  obtain ⟨hd, hk, K⟩ := witW87 G3.initCode G3.TOP G3.N G3.ps _ hinit (fun C D hv => deploy3_exists C D hv)
    L14b.K.keyLit L14b.trLit_length
  have Dp := L18c.world3 X0 wE 0 _ hinit 1 _ hd _ hk
  obtain ⟨A, hm, hs, hc⟩ := abiB X0 (wK87 (rtO G3.TOP G3.N G3.ps 1) L14b.K.keyLit) 1
  exact ⟨_, _, L18c.dfq87g3_correct_ctx_of _ _ hV _ Dp.ctor _ _ Dp.ret _ Dp.inst _ _
    (L15.frame_runsCode _ _ _ _ _ _) (L16n.callModelG_topI _ _ _ _ _ _) (L15.frame_extCode _ _ _ _ _ _)
    (L16n.xsW_frame _) _ _ (L18c.keyReg_frame _ _ _ _ _ _ _ _ _ K) 128 160 224 192 _ _ _
    (L15.abi4_frame _ _ _ _ _ _ _ _ _ _ _ _ _ _ A) sig0_length (Nat.zero_le _) hm hs hc (L15.frame_cdz _ _ _ _ _ _)⟩

/-- **`dfq87g3_correct_world_of` fires on the closed world witness.** -/
theorem dfq87g3_world_fires (P : Bytes → Prop) (hV : VerifyIff87G G3.TOP G3.N G3.ps L14b.K.pkLit L14b.K.keyLit P)
    (hP : P L14b.K.sig0) :
    ∃ (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (msg : Bytes),
      L18c.WorldIff87 X w s I v L14b.K.pkLit msg L14b.K.sig0 [] (verdict true) := by
  have hinit := L15.codeOf_initL G3.initCode _ init3_zero
  obtain ⟨hd, hk, K⟩ := witW87 G3.initCode G3.TOP G3.N G3.ps _ hinit (fun C D hv => deploy3_exists C D hv)
    L14b.K.keyLit L14b.trLit_length
  obtain ⟨A, hml, hm, hs⟩ := abiA X0 (wK87 (rtO G3.TOP G3.N G3.ps 1) L14b.K.keyLit) 1
  exact ⟨_, _, _, _, _, _, L18c.dfq87g3_correct_world_of _ _ P hV X0 wE 0 _ hinit 1 _ hd _ hk _ _ K _ 0 96 128 _ _ A
    hml hm hs hP⟩

/-- **`dfq87g3_correct_ctx_world_of` fires on the closed world witness.** -/
theorem dfq87g3_ctx_world_fires (hV : VerifyIff87GCtx G3.TOP G3.N G3.ps L14b.K.pkLit L14b.K.keyLit) :
    ∃ (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat),
      L18c.WorldIff87 X w s I v L14b.K.pkLit [] L14b.K.sig0 [] (wordBytes 1) := by
  have hinit := L15.codeOf_initL G3.initCode _ init3_zero
  obtain ⟨hd, hk, K⟩ := witW87 G3.initCode G3.TOP G3.N G3.ps _ hinit (fun C D hv => deploy3_exists C D hv)
    L14b.K.keyLit L14b.trLit_length
  obtain ⟨A, hm, hs, hc⟩ := abiB X0 (wK87 (rtO G3.TOP G3.N G3.ps 1) L14b.K.keyLit) 1
  exact ⟨_, _, _, _, _, L18c.dfq87g3_correct_ctx_world_of _ _ hV X0 wE 0 _ hinit 1 _ hd _ hk _ _ K _ 0 128 160 224 192
    _ _ _ A sig0_length (Nat.zero_le _) hm hs hc⟩

/-- **`dfq87g2_correct_world_of` fires on the closed world witness.** -/
theorem dfq87g2_world_fires (P : Bytes → Prop) (hV : VerifyIff87G G2.TOP G2.N G2.ps L14b.K.pkLit L14b.K.keyLit P)
    (hP : P L14b.K.sig0) :
    ∃ (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (msg : Bytes),
      L18c.WorldIff87 X w s I v L14b.K.pkLit msg L14b.K.sig0 [] (verdict true) := by
  have hinit := L15.codeOf_initL G2.initCode _ init2_zero
  obtain ⟨hd, hk, K⟩ := witW87 G2.initCode G2.TOP G2.N G2.ps _ hinit (fun C D hv => deploy2_exists C D hv)
    L14b.K.keyLit L14b.trLit_length
  obtain ⟨A, hml, hm, hs⟩ := abiA X0 (wK87 (rtO G2.TOP G2.N G2.ps 1) L14b.K.keyLit) 1
  exact ⟨_, _, _, _, _, _, L18c.dfq87g2_correct_world_of _ _ P hV X0 wE 0 _ hinit 1 _ hd _ hk _ _ K _ 0 96 128 _ _ A
    hml hm hs hP⟩

end L18c.W
