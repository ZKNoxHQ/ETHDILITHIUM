/- SPDX-License-Identifier: MIT
   L15: non-vacuity of the world headlines of DFQ65G2 and DFQ65G3.

   The world: `X0` (keccak 0, CREATE at address 1), `wE` (no code anywhere), the artifact's init code as a list,
   created by account 0 at 1 (`Deployed`: the constructor's run of L3c), then the two slab contracts at 4 and 5
   with L3c's directory, and slot 0 of the contract set to 4 (`wK`, `CodeKept`). The calldata is L10's
   `cdA` (`verify(bytes,bytes32,bytes)`) and `cdB` (context entry). Only `hkey` (with `hpk`) is not constructed. -/
import L15.G2
import L15.G3
import L15.Wit
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt Ends)
open MLDSA.KS.Deploy (Codes Installed Ctx Returns codeOf)
open L3c (rtO CtorCtxG KeyRegG)

/-- The world's abstractions of the witness: keccak 0, every CREATE at address 1. -/
def X0 : Ext where
  kec _ := 0
  kecLt _ := Nat.two_pow_pos 256
  newAddr _ _ := 1
  newPos _ _ := Nat.one_pos
  newLt _ _ := by decide

/-- The empty world. -/
def wE : World := fun _ => ⟨[], fun _ => 0⟩

/-- The world after the key contracts are created: the runtime at 1 (slot 0 holds 4), slab contracts at 4, 5. -/
def wK (rt : List Nat) (key : Key) : World := fun a =>
  if a = 1 then ⟨rt.map UInt8.ofNat, fun _ => 4⟩
  else if 4 ≤ a ∧ a < 6 then ⟨Slab.slabCode key 2 (a - 4) ++ L3c.W.dirW key (a - 4), fun _ => 0⟩ else wE a

theorem codes_wK (rt : List Nat) (key : Key) (hb : ByteList rt) : codesOf (wK rt key) = L3c.W.W0 rt key := by
  funext a
  unfold codesOf wK L3c.W.W0
  by_cases h1 : a = 1
  · rw [if_pos h1, if_pos h1]; exact map_toNat_ofNat rt hb
  · rw [if_neg h1, if_neg h1]
    by_cases h4 : 4 ≤ a ∧ a < 6
    · rw [if_pos h4, if_pos h4]
    · rw [if_neg h4, if_neg h4]; rfl

theorem rtO_bytes (TOP N : Nat) (ps : List Nat) (s : Nat) : ByteList (rtO TOP N ps s) := by
  intro x hx
  unfold rtO at hx
  obtain ⟨i, _, rfl⟩ := List.mem_map.1 hx
  unfold L3c.outV
  split
  · exact Nat.mod_lt _ (by decide)
  · unfold MLDSA.KS.Deploy.getB; exact Nat.mod_lt _ (by decide)

/-- The world facts of the witness, for a G-contract whose constructor returns `rtO TOP N ps self`. -/
theorem witG (ic : Nat → Nat) (TOP N : Nat) (ps : List Nat) (init : List Nat) (hinit : codeOf init = ic)
    (hdep : ∀ C : Ctx, CtorCtxG C ic → C.value = 0 → Returns C (rtO TOP N ps C.self) [])
    (key : Key) (htr : key.tr.length = 64) (I : List Nat) :
    Deployed X0 wE 0 init 0 1 (install wE 1 (rtO TOP N ps 1) []) ∧
    CodeKept (install wE 1 (rtO TOP N ps 1) []) (wK (rtO TOP N ps 1) key) ∧
    KeyRegG (topG X0 (wK (rtO TOP N ps 1) key) 1 I 0) (codesOf (wK (rtO TOP N ps 1) key)) key L3c.W.addrW
      (L3c.W.dirW key) := by
  refine ⟨⟨rfl, rfl, rtO TOP N ps 1, [], hdep _ ⟨hinit, (show (1 : Nat) < 2 ^ 160 by decide)⟩ rfl, rfl⟩, ?_, ?_⟩
  · intro a ha
    by_cases h1 : a = 1
    · subst h1; unfold wK; rw [if_pos rfl, install_self]
    · rw [install_other _ _ _ _ a h1 (fun _ h => by cases h)] at ha
      exact absurd rfl ha
  · have K := L3c.W.keyRegW (rtO TOP N ps 1) key htr (fun _ => 0) 0 0
    rw [codes_wK _ key (rtO_bytes TOP N ps 1)]
    exact ⟨rfl, K.addrLt, K.code, K.dirAddr, K.dirTr, K.trLen⟩

/-- The init code of a G-contract, as a list. -/
def initL (ic : Nat → Nat) (L : Nat) : List Nat := (List.range L).map ic

theorem codeOf_initL (ic : Nat → Nat) (L : Nat) (hz : ∀ p, L ≤ p → ic p = 0) : codeOf (initL ic L) = ic := by
  funext p
  unfold codeOf initL
  by_cases hp : p < L
  · rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]; rfl
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by simp; omega), hz p (by omega)]; rfl

theorem initG2_zero : ∀ p, 45 + L3c.G2.TOP ≤ p → L3c.G2.initCode p = 0 := fun p hp => by
  unfold L3c.G2.initCode L3c.initG L3c.imgB
  rw [if_neg (by omega), if_neg (by omega)]

theorem initG3_zero : ∀ p, 45 + L3c.G3.TOP ≤ p → L3c.G3.initCode p = 0 := fun p hp => by
  unfold L3c.G3.initCode L3c.initG L3c.imgB
  rw [if_neg (by omega), if_neg (by omega)]

/-- The hypotheses of `dfq65g2_world` other than `hkey`, `hpk` hold together, for every key with `hkey`. -/
def HypsG (ic : Nat → Nat) (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (I : List Nat) (v : Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
    codeOf init = ic ∧ Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧
    KeyRegG (topG X w2 s I v) (codesOf w2) key addr dir ∧ Abi3 (topG X w2 s I v) po so sig.length ∧
    msg.length = 32 ∧ (∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0) ∧ SigAt (cdOfL I) (4 + so + 32) sig

/-- The same for the context entry. -/
def HypsGctx (ic : Nat → Nat) (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (I : List Nat) (v : Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
    codeOf init = ic ∧ Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧
    KeyRegG (topG X w2 s I v) (codesOf w2) key addr dir ∧
    Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length ∧
    SigAt (cdOfL I) (4 + mo + 32) msg ∧ SigAt (cdOfL I) (4 + so + 32) sig ∧ SigAt (cdOfL I) (4 + co + 32) ctx

theorem hypsG (ic : Nat → Nat) (TOP N : Nat) (ps : List Nat) (L : Nat) (hz : ∀ p, L ≤ p → ic p = 0)
    (hdep : ∀ C : Ctx, CtorCtxG C ic → C.value = 0 → Returns C (rtO TOP N ps C.self) [])
    (key : Key) (htr : key.tr.length = 64) : HypsG ic key ∧ HypsGctx ic key := by
  have hinit := codeOf_initL ic L hz
  obtain ⟨hd, hk, K⟩ := witG ic TOP N ps (initL ic L) hinit hdep key htr (cdList L10.cdA 3473)
  obtain ⟨-, -, K'⟩ := witG ic TOP N ps (initL ic L) hinit hdep key htr (cdList L10.cdB 3569)
  have hA := cdOfL_cdList L10.cdA 3473 (fun i hi => L10.cdA_zero i (Or.inl (by omega)))
  have hB := cdOfL_cdList L10.cdB 3569 (fun i hi => L10.cdB_zero i (by omega))
  have nA : (topG X0 (wK (rtO TOP N ps 1) key) 1 (cdList L10.cdA 3473) 0).cdsize = 3473 := by
    rw [topG_cdsize, cdList_length]
  have nB : (topG X0 (wK (rtO TOP N ps 1) key) 1 (cdList L10.cdB 3569) 0).cdsize = 3569 := by
    rw [topG_cdsize, cdList_length]
  have vA : (topG X0 (wK (rtO TOP N ps 1) key) 1 (cdList L10.cdA 3473) 0).callvalue = 0 := rfl
  have vB : (topG X0 (wK (rtO TOP N ps 1) key) 1 (cdList L10.cdB 3569) 0).callvalue = 0 := rfl
  have dA : (topG X0 (wK (rtO TOP N ps 1) key) 1 (cdList L10.cdA 3473) 0).toEnv.cd = L10.cdA := hA
  have dB : (topG X0 (wK (rtO TOP N ps 1) key) 1 (cdList L10.cdB 3569) 0).toEnv.cd = L10.cdB := hB
  obtain ⟨A, hml, hm, hs, -⟩ := L10.abi3_example _ dA nA vA
  obtain ⟨A', hm', hs', hc', -⟩ := L10.abi4_example _ dB nB vB
  exact ⟨⟨X0, wE, 0, initL ic L, 1, _, _, _, 0, L3c.W.addrW, L3c.W.dirW key, 96, 128, L10.msgA, L10.sigA,
      hinit, hd, hk, K, A, hml, hm, hs⟩,
    ⟨X0, wE, 0, initL ic L, 1, _, _, _, 0, L3c.W.addrW, L3c.W.dirW key, 128, 160, 224, 192, [], L10.sigA, [],
      hinit, hd, hk, K', A', hm', hs', hc'⟩⟩

/-- **Non-vacuity of `dfq65g2_world` and `dfq65g2_world_ctx`**: for every `pk` and `key` with `hkey`, all their
    other hypotheses hold together. -/
theorem dfq65g2_world_nonvacuous (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) :
    HypsG L3c.G2.initCode key ∧ HypsGctx L3c.G2.initCode key := by
  obtain ⟨a, c, hk⟩ := hkey
  exact hypsG _ L3c.G2.TOP L3c.G2.N L3c.G2.ps _ initG2_zero (fun C D hv => L3c.deployG2_exists C D hv) key
    (L10.tr_length a c pk key hk)

/-- **Non-vacuity of `dfq65g3_world` and `dfq65g3_world_ctx`.** -/
theorem dfq65g3_world_nonvacuous (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) :
    HypsG L3c.G3.initCode key ∧ HypsGctx L3c.G3.initCode key := by
  obtain ⟨a, c, hk⟩ := hkey
  exact hypsG _ L3c.G3.TOP L3c.G3.N L3c.G3.ps _ initG3_zero (fun C D hv => L3c.deployG3_exists C D hv) key
    (L10.tr_length a c pk key hk)

end L15
