/- SPDX-License-Identifier: MIT
   L20e: the run of the context entry from pc 0 to the helper's answer on c~ (pc 3458), on well-formed hints and
   an in-range response, in both clones of the decode (generic, P ≠ 258: L19b's `zG_run` and `cDec`; P = 258:
   `zK_run` and `cKDec`), ending in the memory `memC4` (L20e/QMem). -/
import L20e.QMem
import L19b.Decode87

set_option autoImplicit false

namespace L20e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L17b L17f
open L19b (verifyCtxInput)
open L19b.C87 (memT4 memZ4 memK4 cdB stG stKj stZ74 stK7 to_hint4 zG_run zK_run hint_idx4 hint_cnt4 good_iff4
  sigAt_vc cDec cKDec dC dM dS)
open L12i (map_bytes)
open MLDSA.KS.Host (SigAt shakeK shakeK_length)

/-- The 64 bytes read by the helper at pc 3457: c~ (the copy of the signature at P + 22680). -/
theorem rct0 (cd : Nat → UInt8) (dC dM cl ml sg P : Nat) (Bh : List Nat) (Z : Nat → List Nat) (v : Nat) :
    readMem (mstore (mstore (memK4 cd dC dM cl ml sg P Bh Z 7) 64 v) (P + 22648) 64) (P + 22680) 64 = cdB cd sg 64 := by
  apply (rm_eq_iff _ _ _ _ (by simp [cdB])).mpr
  intro j hj
  rw [MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
    memK4_top _ _ _ _ _ _ _ _ _ 7 (by decide) _ (by omega)]
  unfold memZ4 cdB
  rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), MLDSA.KS.Host.getD_range_map _ _ _ hj,
    show P + 22680 + j - (P + 22680) = j by omega]

set_option maxRecDepth 200000 in
/-- **From pc 0 to the helper's answer on c~ (pc 3458)** in the context entry. -/
theorem frameP (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (msg ctx : List Nat) (sig : Bytes)
    (Fr : Frame87 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg (sig.map UInt8.toNat) ctx))
    (SC : SubCalls87 F hp fw mx L12f.img170)
    (hB : B.length = 67680) (hm : msg.length < 2^31) (hc : ctx.length ≤ 255) (hs : sig.length = 4627)
    (hsh : shape .l87 B = true) (hR : Rows) (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hR)
    (hg : goodN .l87 (fields .l87 sig) = true) (P : Nat) (hP : P = 226 + ctx.length + msg.length) :
    ∃ (Bh : List Nat) (Z : Nat → List Nat), Bh.length = 256 ∧
      (∀ r, r < 8 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 7 → ZOkP F.toEnv.cd (dS (B.map UInt8.toNat) msg) j (Z j)) ∧
      Run F ⟨0, [], fun _ => 0, 0⟩ []
        ⟨3458, 1 :: (P + 24496) :: fw :: 128 :: (P + 22648) :: 0 :: (P + 1088) :: (P + 832) :: 164 :: hp :: P ::
          dS (B.map UInt8.toNat) msg :: 576 :: 128 :: 0x67874cf :: [],
          memC4 F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat)) ctx.length
            msg.length (dS (B.map UInt8.toNat) msg) P Bh Z (shakeK (cdB F.toEnv.cd (dS (B.map UInt8.toNat) msg) 64)),
          136⟩
        (shakeK (cdB F.toEnv.cd (dS (B.map UInt8.toNat) msg) 64)) := by
  have hsl : (sig.map UInt8.toNat).length = 4627 := by rw [List.length_map, hs]
  have SA : SigAt F.toEnv.cd (dS (B.map UInt8.toNat) msg) sig := by rw [Fr.cd]; exact sigAt_vc _ msg sig ctx
  have C := Fr.code
  rw [← hint_idx4 _ _ sig hs SA, ← hint_cnt4 _ _ sig hs SA] at hn
  have hz := (good_iff4 _ _ sig hs SA).mp hg
  obtain ⟨Bh, hcB, hBl, hBr⟩ := fwd_hints_some87 SC _ (hintIn87_len _ _) hR hn
  have hZ : ∀ j, ∃ Z : List Nat, j < 7 → F.toEnv.call fw (polyIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg) j) = some Z ∧
      ZOkP F.toEnv.cd (dS (B.map UInt8.toNat) msg) j Z := by
    intro j
    by_cases h : j < 7
    · obtain ⟨Z, h1, h2⟩ := fwd_dec_good87 SC _ (polyIn87_len _ _ _) (hz j h)
      exact ⟨Z, fun _ => ⟨h1, h2⟩⟩
    · exact ⟨[], fun h' => absurd h' h⟩
  obtain ⟨Z, hZ⟩ : ∃ Z : Nat → List Nat, ∀ j, j < 7 →
      F.toEnv.call fw (polyIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg) j) = some (Z j) ∧
      ZOkP F.toEnv.cd (dS (B.map UInt8.toNat) msg) j (Z j) :=
    ⟨fun j => Classical.choose (hZ j), fun j => Classical.choose_spec (hZ j)⟩
  have hT := (helper170Ans87 SC).shake (cdB F.toEnv.cd (dS (B.map UInt8.toNat) msg) 64) (map_bytes _ _)
    (by simp [cdB]) (by simp [cdB])
  refine ⟨Bh, Z, hBl, hBr, fun j hj => (hZ j hj).2, ?_⟩
  have r0 := to_hint4 F hp hh fw mx B msg _ ctx Fr hB (by omega) hc hsl hsh Bh hcB
  rw [← hP] at r0
  have hZ' : ∀ j, j < 6 → F.toEnv.call fw (polyIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg) j) = some (Z j) ∧
      (Z j).length = 3080 := fun j hj => ⟨(hZ j (by omega)).1, (hZ j (by omega)).2.1⟩
  have hZ6 : (Z 6).length = 3080 := (hZ 6 (by decide)).2.1
  by_cases h258 : P = 258
  · subst h258
    have r1 := zK_run F hp hh fw mx C (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat))
      ctx.length msg.length (dS (B.map UInt8.toNat) msg) Bh hBl Z 6 (by decide) hZ' (Z 6) (hZ 6 (by decide)).1
    unfold stKj at r1
    rw [if_pos rfl] at r1
    unfold stK7 at r1
    have e7 : memK4 F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat)) ctx.length
        msg.length (dS (B.map UInt8.toNat) msg) 258 Bh Z 7 = writeMem (memK4 F.toEnv.cd (dC (B.map UInt8.toNat) msg
          (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat)) ctx.length msg.length (dS (B.map UInt8.toNat) msg) 258 Bh Z 6)
          (258 + 1088 + 3080 * 6) ((Z 6).take 3080) := rfl
    rw [show 3117 + 27 * 6 = 3279 from rfl, ← e7] at r1
    have r2 := cKDec F hp hh fw mx C fw 1346 1090 164 hp 258 (dS (B.map UInt8.toNat) msg) 128 0x67874cf
      (shakeK (cdB F.toEnv.cd (dS (B.map UInt8.toNat) msg) 64)) []
      (memK4 F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat)) ctx.length
        msg.length (dS (B.map UInt8.toNat) msg) 258 Bh Z 7) (Z 6).length (Z 6) (by rw [hZ6]; decide +kernel)
      (by
        show F.toEnv.call hp (readMem (mstore (mstore _ 64 0x8682) (258 + 22648) 64) (258 + 22680) 64) = _
        rw [rct0]; exact hT)
    rw [shakeK_length] at r2
    have r12 := run_trans r1 r2
    have r := run_trans r0 r12
    exact r
  · have r1 := zG_run F hp hh fw mx C (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat))
      ctx.length msg.length (dS (B.map UInt8.toNat) msg) P (by omega) h258 Bh hBl Z 6 (by decide) hZ' (Z 6)
      (hZ 6 (by decide)).1
    unfold stG at r1
    rw [if_pos rfl] at r1
    unfold stZ74 at r1
    have e7 : memK4 F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat)) ctx.length
        msg.length (dS (B.map UInt8.toNat) msg) P Bh Z 7 = writeMem (memK4 F.toEnv.cd (dC (B.map UInt8.toNat) msg
          (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat)) ctx.length msg.length (dS (B.map UInt8.toNat) msg) P Bh Z 6)
          (P + 1088 + 3080 * 6) ((Z 6).take 3080) := rfl
    rw [show L19b.C87.pcG 6 = 3036 from rfl, ← e7] at r1
    have e1 : wadd (P + 1088) 0x5438 = P + 22648 := (wadd_of_lt _ _ (by omega)).trans (by omega)
    have e2 : wadd (P + 22648) 0x738 = P + 24496 := (wadd_of_lt _ _ (by omega)).trans (by omega)
    have e3 : wadd (P + 1088) 0x8140 = P + 34176 := (wadd_of_lt _ _ (by omega)).trans (by omega)
    have e4 : wadd (P + 22648) 32 = P + 22680 := (wadd_of_lt _ _ (by omega)).trans (by omega)
    have r2 := cDec F hp hh fw mx C (P + 1088) fw (P + 1088) (P + 832) 164 hp P (dS (B.map UInt8.toNat) msg) 128
      0x67874cf (shakeK (cdB F.toEnv.cd (dS (B.map UInt8.toNat) msg) 64)) []
      (memK4 F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat)) ctx.length
        msg.length (dS (B.map UInt8.toNat) msg) P Bh Z 7) (Z 6).length (Z 6) (by rw [hZ6]; decide +kernel)
      (by rw [e1, if_neg (by omega)])
      (by rw [e1, e3, e4, rct0]; exact hT)
    rw [e1, e2, e3, shakeK_length] at r2
    exact run_trans r0 (run_trans r1 r2)

end L20e
