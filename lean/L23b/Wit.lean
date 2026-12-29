/- SPDX-License-Identifier: MIT
   L23b: **closed non-vacuity** of `dfq65g3_proxy_correct(_ctx)`.

   The world (L15's witness, plus the proxy): `X0` (keccak 0, CREATE at address 1), `wE` (no code); account 0
   creates DFQ65G3 at 1 from the devnet's init code `g3Bin ++ devTag` (the artifact followed by
   "ZKNOXHegotaPocv24"; `Deployed`: the run of the tagged constructor); then (`wP`, `CodeKept`) the proxy to 1 at
   address 2, whose slot 0 holds 4, and the slab contracts at 4 and 5 (L3c's directory). The calldata is L10's
   `cdA` / `cdB`; the key is the ACVP key of L11 (`hkey`, `hpk` included). The proxy is not the implementation
   (2 ≠ 1): the run is a genuine DELEGATECALL. -/
import L23b.World7
import L15.WitClosed
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L23b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt)
open MLDSA.KS.Deploy (Codes Ctx Returns codeOf)
open L15 (World Ext codesOf Deployed CodeKept install X0 wE wK)
open L3c (rtO CtorCtxG KeyRegG)

/-- The runtime of DFQ65G3 deployed at 1. -/
def rt1 : List Nat := rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps 1

/-- The world with the proxy to 1 at 2 (slot 0 = 4), the runtime at 1, the slabs at 4 and 5. -/
def wP (key : Key) : World := fun a => if a = 2 then ⟨proxyU 1, fun _ => 4⟩ else wK rt1 key a

/-- All hypotheses of `dfq65g3_proxy_correct` but `hkey`, `hpk`, with the devnet's tag and a proxy distinct from
    the implementation. -/
def HypsP (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (creator : Nat) (L tag : List Nat) (s : Nat) (w1 w2 : World) (p : Nat) (I : List Nat)
    (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
    codeOf L = L3c.G3.initCode ∧ L.length = binLen ∧ tag = devTag ∧ Deployed X w0 creator (L ++ tag) 0 s w1 ∧
    CodeKept w1 w2 ∧ (w2 p).code = proxyU s ∧ p ≠ s ∧
    KeyRegG (frameD X w2 (QG X w2) p s I v) (codesOf w2) key addr dir ∧
    Abi3 (frameD X w2 (QG X w2) p s I v) po so sig.length ∧
    msg.length = 32 ∧ (∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0) ∧ SigAt (cdOfL I) (4 + so + 32) sig

/-- The same for the context entry. -/
def HypsPctx (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (creator : Nat) (L tag : List Nat) (s : Nat) (w1 w2 : World) (p : Nat) (I : List Nat)
    (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
    codeOf L = L3c.G3.initCode ∧ L.length = binLen ∧ tag = devTag ∧ Deployed X w0 creator (L ++ tag) 0 s w1 ∧
    CodeKept w1 w2 ∧ (w2 p).code = proxyU s ∧ p ≠ s ∧
    KeyRegG (frameD X w2 (QG X w2) p s I v) (codesOf w2) key addr dir ∧
    Abi4 (frameD X w2 (QG X w2) p s I v) po mo so co msg.length sig.length ctx.length ∧
    SigAt (cdOfL I) (4 + mo + 32) msg ∧ SigAt (cdOfL I) (4 + so + 32) sig ∧ SigAt (cdOfL I) (4 + co + 32) ctx

theorem deployedP : Deployed X0 wE 0 (g3Bin ++ devTag) 0 1 (install wE 1 rt1 []) :=
  ⟨rfl, rfl, rt1, [], deployT_exists devTag _ ⟨codeOf_tagged g3Bin devTag codeOf_g3Bin g3Bin_length,
    (show (1 : Nat) < 2 ^ 160 by decide)⟩ rfl, rfl⟩

theorem keptP (key : Key) : CodeKept (install wE 1 rt1 []) (wP key) := by
  intro a ha
  by_cases h1 : a = 1
  · subst h1; unfold wP wK; rw [if_neg (by decide), if_pos rfl, L15.install_self]
  · rw [L15.install_other _ _ _ _ a h1 (fun _ h => by cases h)] at ha
    exact absurd rfl ha

theorem keyRegP (key : Key) (htr : key.tr.length = 64) (I : List Nat) :
    KeyRegG (frameD X0 (wP key) (QG X0 (wP key)) 2 1 I 0) (codesOf (wP key)) key L3c.W.addrW (L3c.W.dirW key) := by
  have K := L3c.W.keyRegW rt1 key htr (fun _ => 0) 0 0
  refine ⟨rfl, K.addrLt, fun k hk => ?_, K.dirAddr, K.dirTr, K.trLen⟩
  have h2 : L3c.W.addrW k ≠ 2 := by unfold L3c.W.addrW; rw [if_pos hk]; omega
  have e : codesOf (wP key) (L3c.W.addrW k) = codesOf (wK rt1 key) (L3c.W.addrW k) := by
    unfold codesOf wP; rw [if_neg h2]
  rw [e, L15.codes_wK rt1 key (L15.rtO_bytes _ _ _ 1)]
  exact K.code k hk

theorem hypsP (key : Key) (htr : key.tr.length = 64) : HypsP key ∧ HypsPctx key := by
  have hA := L15.cdOfL_cdList L10.cdA 3473 (fun i hi => L10.cdA_zero i (Or.inl (by omega)))
  have hB := L15.cdOfL_cdList L10.cdB 3569 (fun i hi => L10.cdB_zero i (by omega))
  have nA : (frameD X0 (wP key) (QG X0 (wP key)) 2 1 (L15.cdList L10.cdA 3473) 0).cdsize = 3473 :=
    L15.cdList_length _ _
  have nB : (frameD X0 (wP key) (QG X0 (wP key)) 2 1 (L15.cdList L10.cdB 3569) 0).cdsize = 3569 :=
    L15.cdList_length _ _
  have dA : (frameD X0 (wP key) (QG X0 (wP key)) 2 1 (L15.cdList L10.cdA 3473) 0).toEnv.cd = L10.cdA := hA
  have dB : (frameD X0 (wP key) (QG X0 (wP key)) 2 1 (L15.cdList L10.cdB 3569) 0).toEnv.cd = L10.cdB := hB
  obtain ⟨A, hml, hm, hs, -⟩ := L10.abi3_example _ dA nA rfl
  obtain ⟨A', hm', hs', hc', -⟩ := L10.abi4_example _ dB nB rfl
  exact ⟨⟨X0, wE, 0, g3Bin, devTag, 1, _, wP key, 2, _, 0, L3c.W.addrW, L3c.W.dirW key, 96, 128, L10.msgA,
      L10.sigA, codeOf_g3Bin, g3Bin_length, rfl, deployedP, keptP key, rfl, by decide, keyRegP key htr _, A, hml,
      hm, hs⟩,
    ⟨X0, wE, 0, g3Bin, devTag, 1, _, wP key, 2, _, 0, L3c.W.addrW, L3c.W.dirW key, 128, 160, 224, 192, [],
      L10.sigA, [], codeOf_g3Bin, g3Bin_length, rfl, deployedP, keptP key, rfl, by decide, keyRegP key htr _, A',
      hm', hs', hc'⟩⟩

/-- **Every hypothesis of `dfq65g3_proxy_correct` and of `dfq65g3_proxy_correct_ctx` holds**, `hkey` and `hpk`
    included (the ACVP key of L11), with the devnet's tag and a proxy at an address other than the
    implementation's. -/
theorem dfq65g3_proxy_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l65 (fips a c) pk = some key) ∧ pk.length = 1952 ∧
      HypsP key ∧ HypsPctx key :=
  ⟨L11.pkLit, L11.keyLit, L11.hkey_pkLit.1, L11.hkey_pkLit.2,
    hypsP L11.keyLit (L10.tr_length 5 0 _ _ (L11.expand_pkLit 0))⟩

end L23b
