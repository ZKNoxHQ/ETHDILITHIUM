/- SPDX-License-Identifier: MIT
   L17f: `decode` of the generic ML-DSA-87 verifier as one chain over the seven forward calls, the early
   rejections, and the frame up to the challenge seed (as L12g's Chain, Reject and Challenge for 65).

   * `memK cd B Z k`: the memory after the hint call and k forward answers (`memK … 7 = memD87`);
   * `z_run`: from the hint call's answer to the answer of forward call k;
   * `frame_early87`: on malformed hints or an out-of-range response the frame returns the failure word;
   * `wallet_early87`, `verifier_early87`: nist-lean's `walletCall` answers `walletCode false` on these inputs, and
     so does the verifier (from `VerifierModel87S`);
   * `frame_challenge87`: on well-formed hints and an in-range response, the run from pc 0 to pc 3458 (after the
     helper's answer on c~), with the hint masks (`fwd_hints_some87`), NTT(z_j) (`ZOk87`) and the first SHAKE256
     block of c~ (`shakeK (ctIn87 cd)`) in memory. -/
import L17f.Early
set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L17b
open L12 (resOut start0 vi_short)
open L12g (rm_wm_out failW FwdOut65 Helper170Ans)
open L12b (KeyBound)
open MLDSA.KS.Host (SigAt)
open MLDSA.KS.L17dH (idxOf87 cntOf87)
open MLDSA.KS.L5g (ZRange87)

/-- The memory after the hint call (answer B) and the first k forward answers. -/
def memK (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) : Nat → (Nat → Nat)
  | 0 => memZ87 cd B
  | k + 1 => writeMem (memK cd B Z k) (1346 + 3080 * k) ((Z k).take 3080)

theorem memK_7 (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) : memK cd B Z 7 = memD87 cd B Z := rfl

theorem memK_read (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) : ∀ k, k ≤ 7 → ZRead87 cd (memK cd B Z k)
  | 0, _ => memZ_read87 cd B
  | k + 1, h => zread_keep87 cd _ (memK_read cd B Z k (by omega)) _ (by omega) _

/-- **The chain of forward calls**: after the hint call's 256-byte answer, the forward calls 0 .. k (the first k
    answering 3080 bytes Z j, call k answering W). -/
theorem z_run (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (Bh : List Nat) (hBh : Bh.length = 256)
    (Z : Nat → List Nat) : ∀ k, k < 7 →
    (∀ j, j < k → F.toEnv.call fw (polyIn87 F.toEnv.cd 67844 j) = some (Z j) ∧ (Z j).length = 3080) →
    ∀ W, F.toEnv.call fw (polyIn87 F.toEnv.cd 67844 k) = some W →
    Run F ⟨2804, stH87 fw hp, writeMem (memT87 F.toEnv.cd) 1090 (Bh.take 256), Bh.length⟩ Bh
      ⟨3117 + 27 * k, if k = 6 then stZ7 fw hp else stZ87 fw hp, writeMem (memK F.toEnv.cd Bh Z k) (1346 + 3080 * k) (W.take 3080),
        W.length⟩ W
  | 0, _, _, W, hW => hint_to_z87 F hp hh fw mx C Bh W hBh hW
  | k + 1, hk, hZ, W, hW => by
    have r := z_run F hp hh fw mx C Bh hBh Z k (by omega) (fun j hj => hZ j (by omega)) (Z k) (hZ k (by omega)).1
    rw [if_neg (by omega)] at r
    have s := z_step87 F hp hh fw mx C (memK F.toEnv.cd Bh Z (k + 1)) (memK_read _ _ _ _ (by omega)) (Z k) W
      (hZ k (by omega)).2 (k + 1) ⟨by omega, hk⟩ hW
    rw [Nat.add_sub_cancel] at s
    exact run_trans r s

/-! ### The calls of `decode` on a signature -/

/-- The forward kernel's answer on response polynomial j. -/
def ZOk87 (cd : Nat → UInt8) (j : Nat) (Z : List Nat) : Prop :=
  FwdOut65 Z (fun k => (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn87 cd 67844 j)))).getD k 0)

theorem shape_len87 (blob : Bytes) (h : shape .l87 blob = true) : blob.length = 67680 := by
  unfold shape at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  exact h.1.1

/-- The first index below n where P fails. -/
theorem first_bad (P : Nat → Prop) : ∀ n, (∃ j, j < n ∧ ¬ P j) → ∃ k, k < n ∧ ¬ P k ∧ ∀ j, j < k → P j
  | 0, ⟨_, h, _⟩ => absurd h (Nat.not_lt_zero _)
  | n + 1, ⟨j, hj, hp⟩ => by
    by_cases h : ∃ j, j < n ∧ ¬ P j
    · obtain ⟨k, hk, h1, h2⟩ := first_bad P n h
      exact ⟨k, by omega, h1, h2⟩
    · have hn : j = n := by
        apply Classical.byContradiction
        intro hne
        exact h ⟨j, by omega, hp⟩
      subst hn
      exact ⟨j, by omega, hp, fun i hi => Classical.byContradiction fun hc => h ⟨i, hi, hc⟩⟩

/-- **The frame on malformed hints or an out-of-range response returns the failure word.** -/
theorem frame_early87 (F : Env3) (hp hh fw mx : Nat) (hc : List UInt8) (B : List UInt8) (dig : List Nat) (sig : Bytes)
    (Fr : Frame87 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (SC : SubCalls87 F hp fw mx hc)
    (hd : dig.length = 32) (hB : B.length = 67680) (hs : sig.length = 4627) (hsh : shape .l87 B = true)
    (hbad : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = none ∨ goodN .l87 (fields .l87 sig) = false) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.ret failW) := by
  have SA : SigAt F.toEnv.cd 67844 sig := by rw [Fr.cd]; exact sigAt_vi87 B dig hd hB sig
  have C := Fr.code
  rw [← hint_idx87 _ sig hs SA, ← hint_cnt87 _ sig hs SA] at hbad
  cases hn : hintsNoble .l87 (idxOf87 (cdOfL (hintIn87 F.toEnv.cd 67844))) (cntOf87 (cdOfL (hintIn87 F.toEnv.cd 67844))) with
  | none => exact hint_bad87 F hp hh fw mx hc B dig sig Fr SC hd hB hs hsh hn
  | some hR =>
    have hg : ¬ ∀ j, j < 7 → ZRange87 (cdOfL (polyIn87 F.toEnv.cd 67844 j)) := by
      rw [← good_iff87' _ sig hs SA]
      rcases hbad with h | h
      · rw [hn] at h; exact absurd h (by simp)
      · rw [h]; decide
    obtain ⟨Bh, hcB, hBl, -⟩ := fwd_hints_some87 SC _ (hintIn87_len _ _) hR hn
    have r0 := to_hint87 F hp hh fw mx B dig sig Fr hd hB hs hsh Bh hcB
    -- the first polynomial out of range
    have hex : ∃ j, j < 7 ∧ ¬ ZRange87 (cdOfL (polyIn87 F.toEnv.cd 67844 j)) := by
      apply Classical.byContradiction
      intro hne
      exact hg (fun j hj => Classical.byContradiction fun h => hne ⟨j, hj, h⟩)
    obtain ⟨k, hk1, hk2, hlow⟩ := first_bad (fun j => ZRange87 (cdOfL (polyIn87 F.toEnv.cd 67844 j))) 7 hex
    have hk : k < 7 ∧ ¬ ZRange87 (cdOfL (polyIn87 F.toEnv.cd 67844 k)) := ⟨hk1, hk2⟩
    have hZ : ∀ j, ∃ Z : List Nat, j < k → F.toEnv.call fw (polyIn87 F.toEnv.cd 67844 j) = some Z ∧ ZOk87 F.toEnv.cd j Z := by
      intro j
      by_cases h : j < k
      · obtain ⟨Z, h1, h2⟩ := fwd_dec_good87 SC _ (polyIn87_len _ _ _) (hlow j h)
        exact ⟨Z, fun _ => ⟨h1, h2⟩⟩
      · exact ⟨[], fun h' => absurd h' h⟩
    obtain ⟨Z, hZ⟩ : ∃ Z : Nat → List Nat, ∀ j, j < k → F.toEnv.call fw (polyIn87 F.toEnv.cd 67844 j) = some (Z j) ∧
        ZOk87 F.toEnv.cd j (Z j) := ⟨fun j => Classical.choose (hZ j), fun j => Classical.choose_spec (hZ j)⟩
    have r1 := z_run F hp hh fw mx C Bh hBl Z k hk.1 (fun j hj => ⟨(hZ j hj).1, (hZ j hj).2.1⟩) _
      (fwd_dec_bad87 SC _ (polyIn87_len _ _ _) hk.2)
    exact run_end (run_trans r0 r1) (z_bad87 F hp hh fw mx C _ k hk.1)

/-- The verifier's answer from its frames' ends (`VerifierModel87S`). -/
theorem call_of_endS87 {E : Env3} {v hp hh fw mx : Nat} {hc : List UInt8} (M : VerifierModel87S E v hp hh fw mx hc)
    (I : List Nat) (hI : I.length < 2^64) (r : Res) (hr : Halted r)
    (hrun : ∀ F, Frame87 F hp hh fw mx I → SubCalls87 F hp fw mx hc → RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] r) :
    E.toEnv.call v I = resOut r := by
  obtain ⟨F, Fr, SC, hF⟩ := M.frame I hI
  obtain ⟨m', bb, h⟩ := hrun F Fr SC 0
  exact hF r m' bb hr h

/-- **`walletCall` on malformed hints or an out-of-range response** answers `walletCode false`. -/
theorem wallet_early87 (x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hs : sig.length = 4627) (hsh : shape .l87 blob = true)
    (hbad : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = none ∨ goodN .l87 (fields .l87 sig) = false) :
    walletCall .l87 (fips x y) blob digest sig err a b = some (walletCode false) := by
  unfold walletCall publicCore
  rw [show Level.l87.sigBytes = 4627 by decide, if_neg (by rw [hs]; decide), if_neg (by rw [hsh]; decide),
    if_pos hsh]
  unfold coreWith
  rw [← hints_eq] at hbad
  have hn : goodPacked .l87 (fields .l87 sig) = goodN .l87 (fields .l87 sig) := by
    rw [packed_evm_eq, good_eq]
  rcases hbad with h | h
  · simp [hs, h]
  · cases hh : hintsEvm .l87 (indices .l87 sig) (counts .l87 sig) with
    | none => simp [hs, hh]
    | some hR => simp [hs, hh, hn, h]

/-- **The verifier's answer on malformed hints or an out-of-range response**, from the bytecode and its
    sub-calls. -/
theorem verifier_early87 (E : Env3) (v hp hh fw mx : Nat) (hc : List UInt8) (M : VerifierModel87S E v hp hh fw mx hc)
    (x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hb : blob.length < 2^32) (hs : sig.length = 4627) (hsh : shape .l87 blob = true)
    (hbad : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = none ∨ goodN .l87 (fields .l87 sig) = false) :
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l87 (fips x y) blob digest sig err a b).bind replyOut := by
  have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
  have hI := vi_short (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) hd
    (by rw [List.length_map]; omega) (by rw [List.length_map]; omega)
  rw [wallet_early87 x y err a b blob digest sig hs hsh hbad]
  show _ = some (wbytes ((0xffffffff : UInt32).toNat * 2^224))
  exact call_of_endS87 M _ hI (.ret _) trivial
    (fun F Fr SC => frame_early87 F hp hh fw mx hc blob _ sig Fr SC hd (shape_len87 blob hsh) hs hsh hbad)

/-! ### The frame to the challenge seed -/

theorem ctIn87_bytes (cd : Nat → UInt8) : ∀ v ∈ ctIn87 cd, v < 256 := by
  intro v hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
  exact UInt8.toNat_lt _

/-- **From pc 0 to the helper's answer on c~ (pc 3458)**, on well-formed hints and an in-range response. -/
theorem frame_challenge87 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (dig : List Nat)
    (sig : Bytes) (Fr : Frame87 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (SC : SubCalls87 F hp fw mx L12f.img170)
    (hd : dig.length = 32) (hB : B.length = 67680) (hs : sig.length = 4627) (hsh : shape .l87 B = true)
    (hR : Rows) (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hR)
    (hg : goodN .l87 (fields .l87 sig) = true) :
    ∃ (Bh : List Nat) (Z : Nat → List Nat), Bh.length = 256 ∧
      (∀ r, r < 8 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 7 → ZOk87 F.toEnv.cd j (Z j)) ∧
      Run F ⟨0, [], fun _ => 0, 0⟩ []
        ⟨3458, stC87 fw hp, memC87 F.toEnv.cd Bh Z (MLDSA.KS.Host.shakeK (ctIn87 F.toEnv.cd)),
          (MLDSA.KS.Host.shakeK (ctIn87 F.toEnv.cd)).length⟩
        (MLDSA.KS.Host.shakeK (ctIn87 F.toEnv.cd)) := by
  have SA : SigAt F.toEnv.cd 67844 sig := by rw [Fr.cd]; exact sigAt_vi87 B dig hd hB sig
  have C := Fr.code
  rw [← hint_idx87 _ sig hs SA, ← hint_cnt87 _ sig hs SA] at hn
  have hz := (good_iff87' _ sig hs SA).mp hg
  obtain ⟨Bh, hcB, hBl, hBr⟩ := fwd_hints_some87 SC _ (hintIn87_len _ _) hR hn
  have hZ : ∀ j, ∃ Z : List Nat, j < 7 → F.toEnv.call fw (polyIn87 F.toEnv.cd 67844 j) = some Z ∧ ZOk87 F.toEnv.cd j Z := by
    intro j
    by_cases h : j < 7
    · obtain ⟨Z, h1, h2⟩ := fwd_dec_good87 SC _ (polyIn87_len _ _ _) (hz j h)
      exact ⟨Z, fun _ => ⟨h1, h2⟩⟩
    · exact ⟨[], fun h' => absurd h' h⟩
  obtain ⟨Z, hZ⟩ : ∃ Z : Nat → List Nat, ∀ j, j < 7 → F.toEnv.call fw (polyIn87 F.toEnv.cd 67844 j) = some (Z j) ∧
      ZOk87 F.toEnv.cd j (Z j) := ⟨fun j => Classical.choose (hZ j), fun j => Classical.choose_spec (hZ j)⟩
  have hT := (helper170Ans87 SC).shake (ctIn87 F.toEnv.cd) (ctIn87_bytes _) (by simp [ctIn87]) (by simp [ctIn87])
  refine ⟨Bh, Z, hBl, hBr, fun j hj => (hZ j hj).2, ?_⟩
  have r0 := to_hint87 F hp hh fw mx B dig sig Fr hd hB hs hsh Bh hcB
  have r1 := z_run F hp hh fw mx C Bh hBl Z 6 (by decide) (fun j hj => ⟨(hZ j (by omega)).1, (hZ j (by omega)).2.1⟩)
    (Z 6) (hZ 6 (by decide)).1
  rw [if_pos rfl] at r1
  exact run_trans r0 (run_trans r1 (z_dec87 F hp hh fw mx C F.toEnv.cd Bh Z _ (hZ 6 (by decide)).2.1 hT))

end L17f
