/- SPDX-License-Identifier: MIT
   L16n: non-vacuity of the world headlines of DFS44G3 / DFS44G3C, closed with the ACVP ML-DSA-44 key.

   The world (L15's `X0`: keccak 0, every CREATE at address 1; `wE`: no code anywhere):
   * the creation transaction from account 0 carries the artifact's init code (`initL`, 68 + 51,091 bytes) and
     creates the contract at 1 (`Deployed`: the constructor's actual run, L16d's `deployS/C_exists`);
   * later, account 2 receives the ACVP key contract followed by tr (L16c `acvpCode ++ acvpTr`, resp. L16f's
     compact `acvpCodeC ++ acvpTrC`) and slot 0 of the contract is set to 2 (`wKS`, `CodeKept`);
   * the transaction's input is L5j's `cdA44` (2,584 bytes: empty key, zero message, zero signature), value 0.
   `HypsWS key` / `HypsWC key`: every hypothesis of `dfs44g3(c)_correct_world` after `hkey`, `hpk`.
   `dfs44g3(c)_world_nonvacuous_closed`: they hold together with `hkey`, `hpk` (ACVP key). `_fires`: the headline
   applied to that witness. -/
import L16n.World44
import L16k.Witness
import L15.WitG

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L16n.W
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes Ctx Returns codeOf)
open MLDSA.KS.Host (Abi3 SigAt verdict)
open L15 (Ext World codesOf topG Deployed CodeKept WRet WOut X0 wE install initL cdList)
open L3c (rtO CtorCtxG)
open L16n (KeyRegW)

/-- The hypotheses of `dfs44g3_correct_world` after `hkey`, `hpk`. -/
def HypsWS (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (kc I : List Nat) (v : Nat)
    (po so : Nat) (msg sig : Bytes),
    codeOf init = L16d.S.initCode ∧ Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧
    KeyRegW w2 s key kc 53046 ∧ Abi3 (topG X w2 s I v) po so sig.length ∧ msg.length = 32 ∧
    (∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0) ∧ SigAt (cdOfL I) (4 + so + 32) sig

/-- The hypotheses of `dfs44g3c_correct_world` after `hkey`, `hpk`. -/
def HypsWC (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (kc I : List Nat) (v : Nat)
    (po so : Nat) (msg sig : Bytes),
    codeOf init = L16d.C.initCode ∧ Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧
    KeyRegW w2 s key kc 47659 ∧ Abi3 (topG X w2 s I v) po so sig.length ∧ msg.length = 32 ∧
    (∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0) ∧ SigAt (cdOfL I) (4 + so + 32) sig

/-- The world after the key contract is created: the runtime at 1 (slot 0 holds 2), the key contract at 2. -/
def wKS (rt kc : List Nat) : World := fun a =>
  if a = 1 then ⟨rt.map UInt8.ofNat, fun _ => 2⟩ else if a = 2 then ⟨kc.map UInt8.ofNat, fun _ => 0⟩ else wE a

theorem init_zero (N : Nat) : ∀ p, 68 + L16d.TOP ≤ p → L16d.initS N p = 0 := fun p hp => by
  unfold L16d.initS L3c.imgB
  rw [if_neg (by omega), if_neg (by omega)]

/-- The creation, the kept code and the key registration of the witness (generic in the runtime). -/
theorem witW (ic : Nat → Nat) (N : Nat) (hic : ic = L16d.initS N)
    (hdep : ∀ C : Ctx, CtorCtxG C ic → C.value = 0 → Returns C (rtO L16d.TOP N L16d.ps C.self) [])
    (kc tr : List Nat) (hb : L15.ByteList (kc ++ tr)) (htr : tr = L5j.K.keyLit.tr.map UInt8.toNat) (ksz : Nat)
    (hl : kc.length = ksz) (hok : L16n.KeyCodeOK L5j.K.keyLit kc) :
    codeOf (initL ic (68 + L16d.TOP)) = ic ∧
    Deployed X0 wE 0 (initL ic (68 + L16d.TOP)) 0 1 (install wE 1 (rtO L16d.TOP N L16d.ps 1) []) ∧
    CodeKept (install wE 1 (rtO L16d.TOP N L16d.ps 1) []) (wKS (rtO L16d.TOP N L16d.ps 1) (kc ++ tr)) ∧
    KeyRegW (wKS (rtO L16d.TOP N L16d.ps 1) (kc ++ tr)) 1 L5j.K.keyLit kc ksz := by
  have hinit : codeOf (initL ic (68 + L16d.TOP)) = ic :=
    L15.codeOf_initL ic _ (fun p hp => by rw [hic]; exact init_zero N p hp)
  refine ⟨hinit, ⟨rfl, rfl, _, [], hdep _ ⟨hinit, (show (1 : Nat) < 2 ^ 160 by decide)⟩ rfl, rfl⟩, ?_, ?_⟩
  · intro a ha
    by_cases h1 : a = 1
    · subst h1; unfold wKS; rw [if_pos rfl, L15.install_self]
    · rw [L15.install_other _ _ _ _ a h1 (fun _ h => by cases h)] at ha
      exact absurd rfl ha
  · refine ⟨by show (2 : Nat) < 2 ^ 256; decide, ?_, hl, L5j.trLit_length, hok⟩
    show ((kc ++ tr).map UInt8.ofNat).map UInt8.toNat = _
    rw [L15.map_toNat_ofNat _ hb, htr]

theorem bytes_acvp : L15.ByteList (L16c.acvpCode ++ L16c.acvpTr) := L16k.W.bytes_of_all _ L16k.W.acvp_bytes

theorem bytes_acvpC : L15.ByteList (L16f.acvpCodeC ++ L16f.acvpTrC) := L16k.W.bytes_of_all _ L16k.W.acvpC_bytes

theorem trC : L16f.acvpTrC = L5j.K.keyLit.tr.map UInt8.toNat := by rw [L16f.acvpC_root.2]; exact L16k.W.acvp_tr

/-- The calldata of the witness. -/
theorem abiW (X : Ext) (w : World) :
    Abi3 (topG X w 1 (cdList L5j.cdA44 2584) 0) 96 128 L5j.K.sig0.length ∧ L5j.msgA.length = 32 ∧
      (∀ i, i < 32 → cdOfL (cdList L5j.cdA44 2584) (36 + i) = L5j.msgA.getD i 0) ∧
      SigAt (cdOfL (cdList L5j.cdA44 2584)) (4 + 128 + 32) L5j.K.sig0 := by
  have hA := L15.cdOfL_cdList L5j.cdA44 2584 (fun i hi => L5j.cdA44_zero i (Or.inl (by omega)))
  have dA : (topG X w 1 (cdList L5j.cdA44 2584) 0).toEnv.cd = L5j.cdA44 := hA
  obtain ⟨A, hml, hm, hs, -⟩ := L5j.abi3_44 _ dA (by rw [L15.topG_cdsize, L15.cdList_length]) rfl
  exact ⟨A, hml, hm, hs⟩

/-- **Every hypothesis of `dfs44g3_correct_world` holds together, for the ACVP ML-DSA-44 key.** -/
theorem dfs44g3_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      HypsWS key := by
  obtain ⟨hinit, hd, hk, K⟩ := witW L16d.S.initCode L16d.S.N rfl (fun C D hv => L16d.deployS_exists C D hv)
    L16c.acvpCode L16c.acvpTr bytes_acvp L16k.W.acvp_tr 53046 L16c.acvp_len L16n.keyCodeOK_acvp
  obtain ⟨A, hml, hm, hs⟩ := abiW X0 (wKS (rtO L16d.TOP L16d.S.N L16d.ps 1) (L16c.acvpCode ++ L16c.acvpTr))
  exact ⟨_, _, L16k.W.hkeyLit, L5j.K.pkLit_length, X0, wE, 0, _, 1, _, _, L16c.acvpCode, _, 0, 96, 128,
    L5j.msgA, L5j.K.sig0, hinit, hd, hk, K, A, hml, hm, hs⟩

/-- **Every hypothesis of `dfs44g3c_correct_world` holds together, for the ACVP ML-DSA-44 key** (compact). -/
theorem dfs44g3c_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      HypsWC key := by
  obtain ⟨hinit, hd, hk, K⟩ := witW L16d.C.initCode L16d.C.N rfl (fun C D hv => L16d.deployC_exists C D hv)
    L16f.acvpCodeC L16f.acvpTrC bytes_acvpC trC 47659 L16f.acvpC_len L16n.keyCodeOK_acvpC
  obtain ⟨A, hml, hm, hs⟩ := abiW X0 (wKS (rtO L16d.TOP L16d.C.N L16d.ps 1) (L16f.acvpCodeC ++ L16f.acvpTrC))
  exact ⟨_, _, L16k.W.hkeyLit, L5j.K.pkLit_length, X0, wE, 0, _, 1, _, _, L16f.acvpCodeC, _, 0, 96, 128,
    L5j.msgA, L5j.K.sig0, hinit, hd, hk, K, A, hml, hm, hs⟩

/-- The conclusion of the world headline for a world, a transaction and a signature. -/
def WorldIff (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat) (pk msg sig : Bytes) : Prop :=
  ((WRet X w s I v (verdict true) → FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (FIPS204.Verdict .l44 pk msg sig [] true → WRet X w s I v (verdict true) ∨ WOut X w s I v)) ∧
  ((WRet X w s I v (verdict true) → L7.AVerify .l44 pk msg sig [] = some true) ∧
    (L7.AVerify .l44 pk msg sig [] = some true → WRet X w s I v (verdict true) ∨ WOut X w s I v))

/-- **`dfs44g3_correct_world` fires** on the closed witness. -/
theorem dfs44g3_world_fires : ∃ (pk : Bytes) (key : Key) (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat)
    (msg sig : Bytes), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ WorldIff X w s I v pk msg sig := by
  obtain ⟨pk, key, hkey, hpk, X, w0, cr, init, s, w1, w2, kc, I, v, po, so, msg, sig, hinit, hd, hk, K, A, hml, hm,
    hs⟩ := dfs44g3_world_nonvacuous_closed
  exact ⟨pk, key, X, w2, s, I, v, msg, sig, hkey,
    L16n.dfs44g3_correct_world pk key hkey hpk X w0 cr init hinit s w1 hd w2 hk kc K I v po so msg sig A hml hm hs⟩

/-- **`dfs44g3c_correct_world` fires** on the closed witness. -/
theorem dfs44g3c_world_fires : ∃ (pk : Bytes) (key : Key) (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat)
    (msg sig : Bytes), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ WorldIff X w s I v pk msg sig := by
  obtain ⟨pk, key, hkey, hpk, X, w0, cr, init, s, w1, w2, kc, I, v, po, so, msg, sig, hinit, hd, hk, K, A, hml, hm,
    hs⟩ := dfs44g3c_world_nonvacuous_closed
  exact ⟨pk, key, X, w2, s, I, v, msg, sig, hkey,
    L16n.dfs44g3c_correct_world pk key hkey hpk X w0 cr init hinit s w1 hd w2 hk kc K I v po so msg sig A hml hm hs⟩

/-- `KeyRegW` with the inline template is satisfiable as a Prop (for the ACVP key code it is `witW`); its other
    constructor `keyRegW_inline` needs only the template's constants to fit a PUSH28. -/
theorem keyRegW_nonvacuous : ∃ (w : World) (s : Nat) (kc : List Nat), KeyRegW w s L5j.K.keyLit kc 53046 := by
  obtain ⟨-, -, -, K⟩ := witW L16d.S.initCode L16d.S.N rfl (fun C D hv => L16d.deployS_exists C D hv)
    L16c.acvpCode L16c.acvpTr bytes_acvp L16k.W.acvp_tr 53046 L16c.acvp_len L16n.keyCodeOK_acvp
  exact ⟨_, _, _, K⟩

end L16n.W
