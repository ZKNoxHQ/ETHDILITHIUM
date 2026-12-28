/- SPDX-License-Identifier: MIT
   L17f: the sub-calls of a frame of the generic ML-DSA-87 verifier (as L12g/Sub.lean for 65).

   L17b's `VerifierModel87` says that a call to the verifier runs a frame of its pinned runtime (`Frame87`), but it
   leaves the frame's own STATICCALLs unconstrained. The runtime calls three accounts (immutables `fw`, `mx`, `hp`):
   the forward kernel, the matrix kernel and the SHAKE helper. As in L12g (L15's world: the callee runs its
   installed code):

   * `SubCalls87 F hp fw mx hc`: every call of F to `fw` (input below 2^32 bytes) has a frame running the 87
     forward kernel (`L17d.FwdCode87`), to `mx` a frame running the 87 matrix kernel (`L17b.matrix87Code`), to `hp`
     a frame running the helper's code `hc` with the EVM's JUMPDEST analysis; a RETURN of that frame (Evm4, from
     its start) is the answer of the call (`L12g.KFrame`, `L12g.RetAns`, `L12g.RunsC`);
   * `VerifierModel87S E v hp hh fw mx hc`: `VerifierModel87` whose frames also satisfy `SubCalls87`
     (`VerifierModel87S.toModel` forgets the sub-calls).

   Answers of the kernels and of the helper, from L17d and L12f: `fwd_hints_none87` / `fwd_hints_some87`
   (115-byte hint mode), `fwd_dec_bad87` / `fwd_dec_good87` (644-byte response mode), `fwd_draw_call87`
   (128-byte draw record), `fwd_raw_call87` (2048-byte raw mode), `mx_row87` (a matrix row, L17d
   `matrix87_reach3`), `helper170Ans87` (the helper image `L12f.img170`: SHAKE256 / Keccak-f). -/
import L17b.Call87
import L17d.Witness
import L17d.FwdRaw87
import L17d.Row87
import L12h.Discharge
import L12i.Stage
set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open L12 (resOut start0)
open L12g (KFrame RunsC RetAns ans_of_reach3 cdOfL_past FwdOut65 Helper170Ans HelperSpec170)
open L17b (Frame87 VerifierModel87)

/-- **The sub-calls of a verifier frame F of ML-DSA-87**: the forward kernel at `fw`, the matrix kernel at `mx`
    and the helper of code `hc` at `hp` run their code; a RETURN of the callee's frame is the answer. -/
structure SubCalls87 (F : Env3) (hp fw mx : Nat) (hc : List UInt8) : Prop where
  fwd : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3, L17d.FwdCode87 G ∧ KFrame G I ∧ RetAns F fw I G
  mat : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3,
    (∀ p, G.toEnv.code p = (L17b.matrix87Code.getD p 0).toNat) ∧ KFrame G I ∧ RetAns F mx I G
  helper : ∀ I : List Nat, I.length < 2^32 → ∃ G : Env3, RunsC G hc ∧ KFrame G I ∧ RetAns F hp I G

/-- **Calls of E to v run the generic ML-DSA-87 verifier, whose own calls run the kernels and the helper.** -/
structure VerifierModel87S (E : Env3) (v hp hh fw mx : Nat) (hc : List UInt8) : Prop where
  frame : ∀ I : List Nat, I.length < 2^64 → ∃ F : Env3, Frame87 F hp hh fw mx I ∧ SubCalls87 F hp fw mx hc ∧
    ∀ r m' bb, Halted r → Reach4 F start0 ((r, m'), bb) → E.toEnv.call v I = resOut r

theorem VerifierModel87S.toModel {E : Env3} {v hp hh fw mx : Nat} {hc : List UInt8}
    (M : VerifierModel87S E v hp hh fw mx hc) : VerifierModel87 E v hp hh fw mx :=
  ⟨fun I hI => by
    obtain ⟨F, Fr, -, h⟩ := M.frame I hI
    exact ⟨F, Fr, h⟩⟩

section
variable {F : Env3} {hp fw mx : Nat} {hc : List UInt8}

/-! ### The forward kernel -/

/-- The forward kernel in hint mode (115 bytes), invalid hints: the word 1. -/
theorem fwd_hints_none87 (S : SubCalls87 F hp fw mx hc) (I : List Nat) (hI : I.length = 115)
    (h : hintsNoble .l87 (MLDSA.KS.L17dH.idxOf87 (cdOfL I)) (MLDSA.KS.L17dH.cntOf87 (cdOfL I)) = none) :
    F.toEnv.call fw I = some (wordBytes 1) := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  have := (L17d.fwd87_hints_noble G FC (by rw [K.size, hI]) [] (fun _ => 0) 0).2 (by rw [K.cd]; exact h)
  obtain ⟨m', hr⟩ := this
  exact ans_of_reach3 R _ m' hr

/-- The forward kernel in hint mode (115 bytes), valid hints: 256 bytes whose word r holds the hint bits of row r. -/
theorem fwd_hints_some87 (S : SubCalls87 F hp fw mx hc) (I : List Nat) (hI : I.length = 115) (hR : Rows)
    (h : hintsNoble .l87 (MLDSA.KS.L17dH.idxOf87 (cdOfL I)) (MLDSA.KS.L17dH.cntOf87 (cdOfL I)) = some hR) :
    ∃ B, F.toEnv.call fw I = some B ∧ B.length = 256 ∧
      ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  have := (L17d.fwd87_hints_noble G FC (by rw [K.size, hI]) [] (fun _ => 0) 0).1 hR (by rw [K.cd]; exact h)
  obtain ⟨B, ⟨m', hr⟩, hl, hb⟩ := this
  exact ⟨B, ans_of_reach3 R _ m' hr, hl, hb⟩

/-- The forward kernel in response mode (644 bytes), a coefficient out of range: the word 1. -/
theorem fwd_dec_bad87 (S : SubCalls87 F hp fw mx hc) (I : List Nat) (hI : I.length = 644)
    (h : ¬ MLDSA.KS.L5g.ZRange87 (cdOfL I)) : F.toEnv.call fw I = some (wordBytes 1) := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  obtain ⟨m', hr⟩ := L17d.fwd87_resp_bad G FC (by rw [K.size, hI])
    (fun i hi => by rw [K.cd]; exact cdOfL_past I i (by omega)) (by rw [K.cd]; exact h)
  exact ans_of_reach3 R _ m' hr

/-- The forward call on an in-range response polynomial answers the output contract (NTT of z). -/
theorem fwd_dec_good87 (S : SubCalls87 F hp fw mx hc) (I : List Nat) (hI : I.length = 644)
    (h : MLDSA.KS.L5g.ZRange87 (cdOfL I)) :
    ∃ B, F.toEnv.call fw I = some B ∧
      FwdOut65 B (fun k => (transformE false (MLDSA.KS.Dec.zcoef (cdOfL I))).getD k 0) := by
  obtain ⟨G, FC, K, R⟩ := S.fwd I (by omega)
  obtain ⟨B, m, hr, hB⟩ := L17d.fwdSpec87.dec G FC (by rw [K.size, hI])
    (fun i hi => by rw [K.cd]; exact cdOfL_past I i (by omega)) (by rw [K.cd]; exact h)
  rw [K.cd] at hB
  exact ⟨B, ans_of_reach3 R B m hr, hB⟩

/-- The forward kernel on a 128-byte draw record of the 60 insertions of SampleInBall. -/
theorem fwd_draw_call87 (S : SubCalls87 F hp fw mx hc) (K : List Nat) (hK : K.length = 128) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 60 → MLDSA.KS.L5g.DrawOK87 (L12i.shCd (cdOfL K)) i (js i) (ss i)) :
    F.toEnv.call fw K = some (L12e.fwdOut fun k => (transformE false (MLDSA.KS.L5g.drawC87 js ss)).getD k 0) := by
  obtain ⟨G, FC, KF, R⟩ := S.fwd K (by omega)
  obtain ⟨m', h⟩ := L17d.fwd87_draw G FC (by rw [KF.size, hK]) js ss (fun i hi => by rw [KF.cd]; exact hrec i hi) []
    (fun _ => 0) 0 (fun _ _ _ => rfl)
  exact ans_of_reach3 R _ m' h

/-- The forward kernel in its raw mode (2048 bytes: the challenge's coefficients as 64 packed words). -/
theorem fwd_raw_call87 (S : SubCalls87 F hp fw mx hc) (K : List Nat) (hK : K.length = 2048) (c : Nat → Nat)
    (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword (cdOfL K) (32 * n) =
      MLDSA.KS.Inv.pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    F.toEnv.call fw K = some (L12e.fwdOut fun k => (transformE false c).getD k 0) := by
  obtain ⟨G, FC, KF, R⟩ := S.fwd K (by omega)
  obtain ⟨m', h⟩ := L17d.fwd87_raw_full G FC (by rw [KF.size, hK]; decide) (by rw [KF.size, hK]; decide)
    (by rw [KF.size, hK]; decide) c hcq (fun n hn => by rw [KF.cd]; exact hraw n hn) [] (fun _ => 0) 0
  exact ans_of_reach3 R _ m' h

/-! ### The matrix kernel -/

/-- **A matrix row**: on an input with L17b's `MatrixIn87` layout for row i of the key, z and c, whose hint word
    (at 24640) carries the hint bits of row i, the matrix kernel answers nist-lean's `evmRow` (= `nobleRow`). -/
theorem mx_row87 (S : SubCalls87 F hp fw mx hc) (I : List Nat) (hI : I.length < 2^32) (key : Key) (z : Vec)
    (c : Array Nat) (hR : Rows) (err : PhaseError) (i : Nat)
    (h : L17b.MatrixIn87 (cdOfL I) (L17d.Krow87 key i) (L17d.Zrow87 z c))
    (hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k = (cdword (cdOfL I) 24640).testBit k) :
    ∃ B : List Nat, F.toEnv.call mx I = some B ∧
      B.map UInt8.ofNat = evmRow .l87 key z c hR err i ∧ B.map UInt8.ofNat = nobleRow .l87 key z c hR i := by
  obtain ⟨G, hcode, K, R⟩ := S.mat I hI
  obtain ⟨B, ⟨m', hr⟩, h1, h2⟩ := L17d.matrix87_reach3 G hcode key z c hR err i (by rw [K.cd]; exact h)
    (by rw [K.cd]; exact hbits)
  exact ⟨B, ans_of_reach3 R _ m' hr, h1, h2⟩

/-! ### The helper -/

/-- The helper call on n < 2^32 bytes, n ≠ 800: the first SHAKE256 block of the input. -/
theorem helper_shake87 (S : SubCalls87 F hp fw mx hc) (HS : HelperSpec170 hc) (I : List Nat) (hI : I.length < 2^32)
    (h8 : I.length ≠ 800) : F.toEnv.call hp I = some (MLDSA.KS.Host.shakeK (I.map (· % 256))) := by
  obtain ⟨G, RC, K, R⟩ := S.helper I hI
  obtain ⟨m, bb, hr⟩ := HS.shake G I RC K hI h8
  exact R _ m bb hr

/-- `HelperSpec170` for the helper's code gives L12f's oracle statement for the calls of a verifier frame. -/
theorem helper170Ans_of87 (S : SubCalls87 F hp fw mx hc) (HS : HelperSpec170 hc) : Helper170Ans F.toEnv.call hp where
  shake I hI hl h8 := by
    have e : I.map (· % 256) = I.map id := List.map_congr_left (fun v hv => Nat.mod_eq_of_lt (hI v hv))
    rw [helper_shake87 S HS I hl h8, e, List.map_id]
  perm S' hS := by
    have hl : (MLDSA.KS.Host.encState S').length = 800 := MLDSA.KS.Host.encState_length S'
    obtain ⟨G, RC, K, R⟩ := S.helper _ (by rw [hl]; decide)
    obtain ⟨m, bb, hr⟩ := HS.perm G S' RC K hS
    exact R _ m bb hr

/-- **The helper's answers in every verifier frame whose helper runs the pinned image `f1600_170`.** -/
theorem helper170Ans87 (S : SubCalls87 F hp fw mx L12f.img170) : Helper170Ans F.toEnv.call hp :=
  helper170Ans_of87 S L12h.helperSpec170_img

end

end L17f
