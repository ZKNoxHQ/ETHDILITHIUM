/- SPDX-License-Identifier: MIT
   L12g: the results of the two parallel lots, as explicit hypotheses.

   * `FwdSpec65` (lot L12e, the forward kernel's NTT body): on a 644-byte response-mode input whose coefficients
     are in range (`ZRange`, L12d `fwd65_dec`), the forward kernel returns 3080 bytes in the KS forward-kernel output
     contract `FwdOut65`: the word at 48 n + 24 o (o < 2) holds, in its low 192 bits, the two 64-bit lanes
     V (4n+o) and V (4n+2+o), where V is the NTT (`transformE false`, nist-lean) of the decoded coefficients
     (`zcoef`, KS), each below q. This is the layout of L12b's `MatrixIn65.zw` (the matrix kernel reads the five
     answers at 3080 j) and what tools/l12b_check.py checks on the pyrevm trace (Z = NTT(z_j)).
   * `HelperSpec170 hc` (lot L12f, the generic SHAKE helper f1600_170): a frame running the helper's code `hc`
     on an input of n < 2^32 bytes, n ≠ 800, returns the 136-byte first block of SHAKE256 of the input (L2's
     `HelperCall`/`shakeK` shape); on 800 bytes (25 words) it returns Keccak-f of the state (L2's `PermEnv` shape).

   `fwd_dec_good`, `helper_shake`: the answers of the calls of a verifier frame (`SubCalls65`) under these
   hypotheses. -/
import L12g.Sub
import MLDSA.KS.Helper.Perm
import MLDSA.KS.Host.ShakeLink
set_option autoImplicit false

namespace L12g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q L12 L12d

/-- **The KS forward-kernel output contract**: B is 3080 bytes holding the values V (each below q) in the
    lanes of the matrix kernel. -/
def FwdOut65 (B : List Nat) (V : Nat → Nat) : Prop :=
  B.length = 3080 ∧ (∀ x ∈ B, x < 256) ∧ (∀ m, m < 256 → V m < 8380417) ∧
    ∀ n o, n < 64 → o < 2 →
      wordN 32 (fun x => B.getD x 0) (48 * n + 24 * o) % 2^192 = V (4 * n + o) + V (4 * n + 2 + o) * 2^64

/-- **The forward kernel on a response polynomial (hypothesis: lot L12e).** -/
structure FwdSpec65 : Prop where
  dec : ∀ G : Env3, FwdCode65 G → G.cdsize = 644 → (∀ i, 644 ≤ i → G.toEnv.cd i = 0) →
    MLDSA.KS.Dec.ZRange G.toEnv.cd →
    ∃ B m, Reach3 G (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m) ∧
      FwdOut65 B (fun k => (transformE false (MLDSA.KS.Dec.zcoef G.toEnv.cd)).getD k 0)

/-- **The generic SHAKE helper (hypothesis: lot L12f)**, for the code `hc`. -/
structure HelperSpec170 (hc : List UInt8) : Prop where
  shake : ∀ (G : Env3) (I : List Nat), RunsC G hc → KFrame G I → I.length < 2^32 → I.length ≠ 800 →
    ∃ m bb, Reach4 G start0 ((.ret (MLDSA.KS.Host.shakeK (I.map (· % 256))), m), bb)
  perm : ∀ (G : Env3) (S : Nat → Nat), RunsC G hc → KFrame G (MLDSA.KS.Host.encState S) → (∀ i, S i < 2^64) →
    ∃ m bb, Reach4 G start0 ((.ret (MLDSA.KS.Host.encState (MLDSA.KS.Host.keccakF S)), m), bb)

/-- The forward call on an in-range response polynomial answers the output contract. -/
theorem fwd_dec_good {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls65 F hp fw mx hc) (FS : FwdSpec65)
    (I : List Nat) (hI : I.length = 644) (h : MLDSA.KS.Dec.ZRange (cdOfL I)) :
    ∃ B, F.toEnv.call fw I = some B ∧
      FwdOut65 B (fun k => (transformE false (MLDSA.KS.Dec.zcoef (cdOfL I))).getD k 0) := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  obtain ⟨B, m, hr, hB⟩ := FS.dec G FC (by rw [K.size, hI])
    (fun i hi => by rw [K.cd]; exact cdOfL_past I i (by omega)) (by rw [K.cd]; exact h)
  rw [K.cd] at hB
  exact ⟨B, ans_of_reach3 R B m hr, hB⟩

/-- The helper call on n < 2^32 bytes, n ≠ 800: the first SHAKE256 block of the input. -/
theorem helper_shake {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls65 F hp fw mx hc)
    (HS : HelperSpec170 hc) (I : List Nat) (hI : I.length < 2^32) (h8 : I.length ≠ 800) :
    F.toEnv.call hp I = some (MLDSA.KS.Host.shakeK (I.map (· % 256))) := by
  obtain ⟨G, RC, K, R⟩ := S.helper I hI
  obtain ⟨m, bb, hr⟩ := HS.shake G I RC K hI h8
  exact R _ m bb hr

/-- **Lot L12f's announced oracle-level statement** (`L12f.Helper170Spec`, draft REPORT of L12f), copied with the
    same fields: the call oracle Q answers SHAKE256's first block on byte inputs below 2^32 bytes but 800, and
    Keccak-f on 800-byte states. `L12f.helper170_spec`/`helper170_world` are announced to give it for the frames
    of a world whose helper account holds the image `f1600_170`. -/
structure Helper170Ans (Q : Nat → List Nat → Option (List Nat)) (hp : Nat) : Prop where
  shake : ∀ I : List Nat, (∀ v ∈ I, v < 256) → I.length < 2 ^ 32 → I.length ≠ 800 →
    Q hp I = some (MLDSA.KS.Host.shakeK I)
  perm : ∀ S : Nat → Nat, (∀ i, S i < 2 ^ 64) →
    Q hp (MLDSA.KS.Host.encState S) = some (MLDSA.KS.Host.encState (MLDSA.KS.Host.keccakF S))

/-- `HelperSpec170` for the helper's code gives L12f's oracle statement for the calls of a verifier frame. -/
theorem helper170Ans_of {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls65 F hp fw mx hc)
    (HS : HelperSpec170 hc) : Helper170Ans F.toEnv.call hp where
  shake I hI hl h8 := by
    have e : I.map (· % 256) = I.map id := List.map_congr_left (fun v hv => Nat.mod_eq_of_lt (hI v hv))
    rw [helper_shake S HS I hl h8, e, List.map_id]
  perm S' hS := by
    have hl : (MLDSA.KS.Host.encState S').length = 800 := MLDSA.KS.Host.encState_length S'
    obtain ⟨G, RC, K, R⟩ := S.helper _ (by rw [hl]; decide)
    obtain ⟨m, bb, hr⟩ := HS.perm G S' RC K hS
    exact R _ m bb hr

end L12g
