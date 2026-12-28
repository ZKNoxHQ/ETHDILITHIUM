/- SPDX-License-Identifier: MIT
   L15: non-vacuity of `dfq65x2_world` and `dfq65x2_world_ctx` (the world of Wit.lean with L10's
   witness codes: helper image at 2, the kernel created at 3, the key contracts at 4..7). Only `hkey`
   (with `hpk`) is not constructed: every key with a 64-byte `tr` works. -/
import L15.H65
import L15.WitG
import Headline.Witness
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt)
open MLDSA.KS.Deploy (Codes Ctx Returns codeOf helperImg KeyReg)

theorem helperImg_bytes : ByteList helperImg := by
  intro v hv
  unfold helperImg at hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.1 hv
  unfold Helper.helperByte
  exact Nat.mod_lt _ (by decide)

/-- The hypotheses of `dfq65x2_world` other than `hkey`, `hpk`. -/
def Hyps65 (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (helper creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (I : List Nat)
    (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
    X.kec Deploy.imgLit = Deploy.KJ ∧ X.kec helperImg ∈ Deploy.allowedHashes ∧ codesOf w0 helper = helperImg ∧
    helper < 2 ^ 160 ∧ codeOf init = Deploy.initCode helper ∧ init.length = Deploy.initLen + 32 ∧
    Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧ KeyReg (topG X w2 s I v) (codesOf w2) key addr dir ∧
    Abi3 (topG X w2 s I v) po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0) ∧
    SigAt (cdOfL I) (4 + so + 32) sig

/-- The hypotheses of `dfq65x2_world_ctx` other than `hkey`, `hpk`. -/
def Hyps65ctx (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (helper creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (I : List Nat)
    (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
    X.kec Deploy.imgLit = Deploy.KJ ∧ X.kec helperImg ∈ Deploy.allowedHashes ∧ codesOf w0 helper = helperImg ∧
    helper < 2 ^ 160 ∧ codeOf init = Deploy.initCode helper ∧ init.length = Deploy.initLen + 32 ∧
    Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧ KeyReg (topG X w2 s I v) (codesOf w2) key addr dir ∧
    Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length ∧
    SigAt (cdOfL I) (4 + mo + 32) msg ∧ SigAt (cdOfL I) (4 + so + 32) sig ∧ SigAt (cdOfL I) (4 + co + 32) ctx

theorem H0_lt : L10.H0 < 2 ^ 256 := by unfold L10.H0; decide

/-- **Non-vacuity of `dfq65x2_world` and `dfq65x2_world_ctx`** for every key with a 64-byte `tr` (so for every
    key with `hkey`, by L10's `tr_length`). -/
theorem dfq65x2_world_nonvacuous (key : Key) (htr : key.tr.length = 64) : Hyps65 key ∧ Hyps65ctx key := by
  have hz : ∀ p, Deploy.initLen + 32 ≤ p → Deploy.initCode 2 p = 0 := fun p hp => by
    unfold Deploy.initCode; rw [if_neg (by omega), if_neg (by omega)]
  have hinit := codeOf_initL (Deploy.initCode 2) (Deploy.initLen + 32) hz
  have hlen : (initL (Deploy.initCode 2) (Deploy.initLen + 32)).length = Deploy.initLen + 32 := by simp [initL]
  obtain ⟨hcode, hsize, hself, hval, hch, hkec, hch2, hkimg, hcr⟩ := ctxF Deploy.imgLit Deploy.KJ Deploy.KJ_lt
    helperImg L10.H0 H0_lt L10.helperImg_ne_imgLit helperImg_ne helperImg_bytes
    (initL (Deploy.initCode 2) (Deploy.initLen + 32))
  have D : Deploy.CtorCtx (ctxD (XF Deploy.imgLit Deploy.KJ Deploy.KJ_lt helperImg L10.H0 H0_lt) (w0F helperImg) 1
      (initL (Deploy.initCode 2) (Deploy.initLen + 32)) 0) 2 :=
    { code := hcode.trans hinit, size := hsize.trans hlen, self := by rw [hself]; decide, value := hval,
      helperLt := by decide, codehash := hch, kec := hkec, allowed := by rw [hch2]; exact L10.H0_allowed,
      kecImg := hkimg, create := hcr }
  obtain ⟨out, hret⟩ := L10.deploy_exists _ 2 D 3
    (createXF _ _ _ _ _ _ _ Deploy.stubLit Deploy.stub_run)
  have hd := deployedF _ _ _ _ _ _ _ out hret
  have hk := keptF helperImg Deploy.imgLit out (L10.W0 key) (L10.W0_2 key) (L10.W0_3 key)
  have K : ∀ I, KeyReg (topG (XF Deploy.imgLit Deploy.KJ Deploy.KJ_lt helperImg L10.H0 H0_lt)
      (wOfO out (L10.W0 key)) 1 I 0) (codesOf (wOfO out (L10.W0 key))) key L10.addr0 (L10.dir0 key) := fun I =>
    have K0 := L10.keyReg0 key htr (fun _ => 0) 0 0
    ⟨rfl, K0.addrLt, fun cc hcc => by
      rw [codesOf_wOfO out _ _ (by unfold L10.addr0; rw [if_pos hcc]; omega) _ (L10.W0_key key cc hcc)]
      exact K0.code cc hcc, K0.dirAddr, K0.dirTr, K0.trLen⟩
  have hkT := XF_img Deploy.imgLit Deploy.KJ Deploy.KJ_lt helperImg L10.H0 H0_lt
  have hkH : (XF Deploy.imgLit Deploy.KJ Deploy.KJ_lt helperImg L10.H0 H0_lt).kec helperImg ∈ Deploy.allowedHashes := by
    rw [XF_hI _ _ _ _ _ _ L10.helperImg_ne_imgLit]; exact L10.H0_allowed
  have hH := helperBytes helperImg helperImg_bytes
  have hA := cdOfL_cdList L10.cdA 3473 (fun i hi => L10.cdA_zero i (Or.inl (by omega)))
  have hB := cdOfL_cdList L10.cdB 3569 (fun i hi => L10.cdB_zero i (by omega))
  have dA : (topG (XF Deploy.imgLit Deploy.KJ Deploy.KJ_lt helperImg L10.H0 H0_lt) (wOfO out (L10.W0 key)) 1 (cdList L10.cdA 3473) 0).toEnv.cd = L10.cdA := hA
  have dB : (topG (XF Deploy.imgLit Deploy.KJ Deploy.KJ_lt helperImg L10.H0 H0_lt) (wOfO out (L10.W0 key)) 1 (cdList L10.cdB 3569) 0).toEnv.cd = L10.cdB := hB
  obtain ⟨A, hml, hm, hs, -⟩ := L10.abi3_example _ dA (by rw [topG_cdsize, cdList_length]) rfl
  obtain ⟨A', hm', hs', hc', -⟩ := L10.abi4_example _ dB (by rw [topG_cdsize, cdList_length]) rfl
  exact ⟨⟨_, _, 2, 0, _, 1, _, _, _, 0, L10.addr0, L10.dir0 key, 96, 128, L10.msgA, L10.sigA,
      hkT, hkH, hH, by decide, hinit, hlen, hd, hk, K _, A, hml, hm, hs⟩,
    ⟨_, _, 2, 0, _, 1, _, _, _, 0, L10.addr0, L10.dir0 key, 128, 160, 224, 192, [], L10.sigA, [],
      hkT, hkH, hH, by decide, hinit, hlen, hd, hk, K _, A', hm', hs', hc'⟩⟩

end L15
