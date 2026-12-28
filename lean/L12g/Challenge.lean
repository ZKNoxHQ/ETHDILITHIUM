/- SPDX-License-Identifier: MIT
   L12g: the accepting path of the generic ML-DSA-65 verifier up to the challenge seed.

   `frame_challenge`: on a 3309-byte signature with well-formed hints and an in-range response, a key of the right
   shape, the verifier's frame (bytecode, sub-calls running the installed kernels, `FwdSpec65` of lot L12e,
   lot L12f's oracle statement `Helper170Ans`, which `HelperSpec170` gives by `helper170Ans_of`) runs from pc 0 to pc 2417, after `_prepareChallenge65`'s helper call, with
   * at 898 the 192-byte hint rows of the forward kernel (word r = the hint bits of row r);
   * at 1090 + 3080 j the forward kernel's NTT of response polynomial j (`ZOk`, contract `FwdOut65`);
   * at 18338 the first SHAKE256 block of c~ (`shakeK`, the first 136 bytes of the challenge tape), also in
     returndata.
   The rest of the path (SampleInBall's filterDraws loop and refills from pc 2417, the forward call on the
   challenge, the six matrix calls, w1, μ and the final comparison) is `AcceptRest65`. -/
import L12g.Reject

set_option autoImplicit false

namespace L12g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12b L12d
open MLDSA.KS.Hint (idxOf cntOf)

/-- The forward kernel's answer on response polynomial j. -/
def ZOk (cd : Nat → UInt8) (j : Nat) (Z : List Nat) : Prop :=
  FwdOut65 Z (fun k => (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn cd 38276 j)))).getD k 0)

/-- The challenge seed c~ as the helper receives it. -/
def ctIn (cd : Nat → UInt8) : List Nat := (List.range 48).map fun i => (cd (38276 + i)).toNat

/-- The stack at pc 2417. -/
def stC (fw hp : Nat) : List Nat :=
  [1, 18338, fw, 128, 16490, 0, 1090, 898, 132, hp, 258, 38276, 783, 128, 0xfdb52ce7, 0x24ad318]

theorem frame_challenge (F : Env3) (hp hh fw mx : Nat) (hc : List UInt8) (B : List UInt8) (dig : List Nat)
    (sig : Bytes) (Fr : Frame65 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (SC : SubCalls65 F hp fw mx hc) (FS : FwdSpec65) (HA : Helper170Ans F.toEnv.call hp)
    (hd : dig.length = 32) (hB : B.length = 38112) (hs : sig.length = 3309) (hsh : shape .l65 B = true)
    (hR : Rows) (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hR)
    (hg : goodN .l65 (fields .l65 sig) = true) :
    ∃ Bh Z0 Z1 Z2 Z3 Z4 : List Nat, Bh.length = 192 ∧
      (∀ r, r < 6 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k) ∧
      ZOk F.toEnv.cd 0 Z0 ∧ ZOk F.toEnv.cd 1 Z1 ∧ ZOk F.toEnv.cd 2 Z2 ∧ ZOk F.toEnv.cd 3 Z3 ∧ ZOk F.toEnv.cd 4 Z4 ∧
      Run F ⟨0, [], fun _ => 0, 0⟩ []
        ⟨2417, stC fw hp, writeMem (mstore (mstore (memD F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4) 64 25922) 16490 48) 18338
          ((MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).take 136),
          (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).length⟩
        (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)) := by
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd 38276 sig := by rw [Fr.cd]; exact sigAt_vi B dig hd hB sig
  have C := Fr.code
  rw [← hint_idx _ sig hs SA, ← hint_cnt _ sig hs SA] at hn
  have hz := (good_iff65 _ sig hs SA).mp hg
  obtain ⟨Bh, hcB, hBl, hBr⟩ := fwd_hints_some SC _ (hintIn_len _ _) hR hn
  have pl : ∀ j, (polyIn F.toEnv.cd 38276 j).length = 644 := fun j => by simp [polyIn]
  obtain ⟨Z0, hc0, hO0⟩ := fwd_dec_good SC FS _ (pl 0) (hz 0 (by decide))
  obtain ⟨Z1, hc1, hO1⟩ := fwd_dec_good SC FS _ (pl 1) (hz 1 (by decide))
  obtain ⟨Z2, hc2, hO2⟩ := fwd_dec_good SC FS _ (pl 2) (hz 2 (by decide))
  obtain ⟨Z3, hc3, hO3⟩ := fwd_dec_good SC FS _ (pl 3) (hz 3 (by decide))
  obtain ⟨Z4, hc4, hO4⟩ := fwd_dec_good SC FS _ (pl 4) (hz 4 (by decide))
  have hT := HA.shake (ctIn F.toEnv.cd)
    (fun v hv => by
      obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
      exact UInt8.toNat_lt _) (by simp [ctIn]) (by simp [ctIn])
  refine ⟨Bh, Z0, Z1, Z2, Z3, Z4, hBl, hBr, hO0, hO1, hO2, hO3, hO4, ?_⟩
  have r0 := to_hint F hp hh fw mx B dig sig Fr hd hB hs hsh Bh hcB
  have zr0 := memZ_read F.toEnv.cd Bh
  have r1 := run_trans r0 (hint_to_z1 F hp hh fw mx C Bh _ hBl hc0)
  have zr1 := zread_keep _ _ zr0 1090 (by omega) Z0
  have r2 := run_trans r1 (z_step2 F hp hh fw mx C _ zr1 Z0 _ hO0.1 hc1)
  have zr2 := zread_keep _ _ zr1 4170 (by omega) Z1
  have r3 := run_trans r2 (z_step3 F hp hh fw mx C _ zr2 Z1 _ hO1.1 hc2)
  have zr3 := zread_keep _ _ zr2 7250 (by omega) Z2
  have r4 := run_trans r3 (z_step4 F hp hh fw mx C _ zr3 Z2 _ hO2.1 hc3)
  have zr4 := zread_keep _ _ zr3 10330 (by omega) Z3
  have r5 := run_trans r4 (z_step5 F hp hh fw mx C _ zr4 Z3 _ hO3.1 hc4)
  exact run_trans r5 (z_dec F hp hh fw mx C F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4 _ hO4.1 hT)

end L12g
