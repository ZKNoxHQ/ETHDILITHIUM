/- SPDX-License-Identifier: MIT
   L15: non-vacuity of `dfq44x2_world` and `dfq44x2_world_ctx` (the world of Wit.lean with L5j's
   witness codes: helper image at 2, the kernel created at 3, the key contracts at 4..). Only `hkey`
   (with `hpk`) is not constructed: every key with a 64-byte `tr` works. -/
import L15.H44
import L15.Wit65
import L14a.Witness
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt)
open MLDSA.KS.Deploy (Codes Ctx Returns codeOf helperImg KeyReg)

/-- The hypotheses of `dfq44x2_world` other than `hkey`, `hpk`. -/
def Hyps44 (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (helper creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (I : List Nat)
    (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
    X.kec L5j.imgLit = L5j.KJ ∧ X.kec helperImg ∈ L5j.allowedHashes ∧ codesOf w0 helper = helperImg ∧
    helper < 2 ^ 160 ∧ codeOf init = L5j.initCode helper ∧ init.length = L5j.initLen + 32 ∧
    Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧ L5j.KeyReg44 (topG X w2 s I v) (codesOf w2) key addr dir ∧
    Abi3 (topG X w2 s I v) po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0) ∧
    SigAt (cdOfL I) (4 + so + 32) sig

/-- The hypotheses of `dfq44x2_world_ctx` other than `hkey`, `hpk`. -/
def Hyps44ctx (key : Key) : Prop :=
  ∃ (X : Ext) (w0 : World) (helper creator : Nat) (init : List Nat) (s : Nat) (w1 w2 : World) (I : List Nat)
    (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8) (po mo so co : Nat) (msg sig ctx : Bytes),
    X.kec L5j.imgLit = L5j.KJ ∧ X.kec helperImg ∈ L5j.allowedHashes ∧ codesOf w0 helper = helperImg ∧
    helper < 2 ^ 160 ∧ codeOf init = L5j.initCode helper ∧ init.length = L5j.initLen + 32 ∧
    Deployed X w0 creator init 0 s w1 ∧ CodeKept w1 w2 ∧ L5j.KeyReg44 (topG X w2 s I v) (codesOf w2) key addr dir ∧
    Abi4 (topG X w2 s I v) po mo so co msg.length sig.length ctx.length ∧
    SigAt (cdOfL I) (4 + mo + 32) msg ∧ SigAt (cdOfL I) (4 + so + 32) sig ∧ SigAt (cdOfL I) (4 + co + 32) ctx

theorem H0_lt44 : L5j.H0 < 2 ^ 256 := by unfold L5j.H0; decide

/-- **Non-vacuity of `dfq44x2_world` and `dfq44x2_world_ctx`** for every key with a 64-byte `tr` (so for every
    key with `hkey`, by L10's `tr_length`). -/
theorem dfq44x2_world_nonvacuous (key : Key) (htr : key.tr.length = 64) : Hyps44 key ∧ Hyps44ctx key := by
  have hz : ∀ p, L5j.initLen + 32 ≤ p → L5j.initCode 2 p = 0 := fun p hp => by
    unfold L5j.initCode; rw [if_neg (by omega), if_neg (by omega)]
  have hinit := codeOf_initL (L5j.initCode 2) (L5j.initLen + 32) hz
  have hlen : (initL (L5j.initCode 2) (L5j.initLen + 32)).length = L5j.initLen + 32 := by simp [initL]
  obtain ⟨hcode, hsize, hself, hval, hch, hkec, hch2, hkimg, hcr⟩ := ctxF L5j.imgLit L5j.KJ L5j.KJ_lt
    helperImg L5j.H0 H0_lt44 L5j.helperImg_ne_imgLit helperImg_ne helperImg_bytes
    (initL (L5j.initCode 2) (L5j.initLen + 32))
  have D : L5j.CtorCtx (ctxD (XF L5j.imgLit L5j.KJ L5j.KJ_lt helperImg L5j.H0 H0_lt44) (w0F helperImg) 1
      (initL (L5j.initCode 2) (L5j.initLen + 32)) 0) 2 :=
    { code := hcode.trans hinit, size := hsize.trans hlen, self := by rw [hself]; decide, value := hval,
      helperLt := by decide, codehash := hch, kec := hkec, allowed := by rw [hch2]; exact L5j.H0_allowed,
      kecImg := hkimg, create := hcr }
  obtain ⟨out, hret⟩ := L5j.deploy_exists44 _ 2 D 3
    (createXF _ _ _ _ _ _ _ L5j.stubLit L5j.stub_run)
  have hd := deployedF _ _ _ _ _ _ _ out hret
  have hk := keptF helperImg L5j.imgLit out (L5j.W0 key) (L5j.W0_2 key) (L5j.W0_3 key)
  have K : ∀ I, L5j.KeyReg44 (topG (XF L5j.imgLit L5j.KJ L5j.KJ_lt helperImg L5j.H0 H0_lt44)
      (wOfO out (L5j.W0 key)) 1 I 0) (codesOf (wOfO out (L5j.W0 key))) key L5j.addr0 (L5j.dir0 key) := fun I =>
    have K0 := L5j.keyReg44_0 key htr (fun _ => 0) 0 0
    ⟨rfl, K0.addrLt, fun cc hcc => by
      rw [codesOf_wOfO out _ _ (by unfold L5j.addr0; rw [if_pos hcc]; omega) _ (L5j.W0_key key cc hcc)]
      exact K0.code cc hcc, K0.dirLen, K0.dirAddr, K0.dirTr, K0.trLen⟩
  have hkT := XF_img L5j.imgLit L5j.KJ L5j.KJ_lt helperImg L5j.H0 H0_lt44
  have hkH : (XF L5j.imgLit L5j.KJ L5j.KJ_lt helperImg L5j.H0 H0_lt44).kec helperImg ∈ L5j.allowedHashes := by
    rw [XF_hI _ _ _ _ _ _ L5j.helperImg_ne_imgLit]; exact L5j.H0_allowed
  have hH := helperBytes helperImg helperImg_bytes
  have hA := cdOfL_cdList L5j.cdA44 2584 (fun i hi => L5j.cdA44_zero i (Or.inl (by omega)))
  have hB := cdOfL_cdList L14a.cdB44 2680 (fun i hi => L14a.cdB44_zero i (by omega))
  have dA : (topG (XF L5j.imgLit L5j.KJ L5j.KJ_lt helperImg L5j.H0 H0_lt44) (wOfO out (L5j.W0 key)) 1 (cdList L5j.cdA44 2584) 0).toEnv.cd = L5j.cdA44 := hA
  have dB : (topG (XF L5j.imgLit L5j.KJ L5j.KJ_lt helperImg L5j.H0 H0_lt44) (wOfO out (L5j.W0 key)) 1 (cdList L14a.cdB44 2680) 0).toEnv.cd = L14a.cdB44 := hB
  obtain ⟨A, hml, hm, hs, -⟩ := L5j.abi3_44 _ dA (by rw [topG_cdsize, cdList_length]) rfl
  obtain ⟨A', hm', hs', hc', -⟩ := L14a.abi4_44 _ dB (by rw [topG_cdsize, cdList_length]) rfl
  exact ⟨⟨_, _, 2, 0, _, 1, _, _, _, 0, L5j.addr0, L5j.dir0 key, 96, 128, L5j.msgA, L5j.K.sig0,
      hkT, hkH, hH, by decide, hinit, hlen, hd, hk, K _, A, hml, hm, hs⟩,
    ⟨_, _, 2, 0, _, 1, _, _, _, 0, L5j.addr0, L5j.dir0 key, 128, 160, 224, 192, [], L5j.K.sig0, [],
      hkT, hkH, hH, by decide, hinit, hlen, hd, hk, K _, A', hm', hs', hc'⟩⟩

end L15
