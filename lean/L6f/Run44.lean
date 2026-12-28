/- SPDX-License-Identifier: MIT
   L6f: expandKey on an ML-DSA-44 wire key of **mode 1** (t1 in the 10-bit form of FIPS 204) whose mask has a
   clear bit: the run from pc 0 to RETURN (`run44M1D`): the entry (`wExp44_0`), `_expand` up to the loop over
   t1 with the table _TW_WIRE and the template written (`wM1D44'`), the loop over t1 = the on-chain NTT
   (`nttLoopB`, L6e), its exit (`wM1Exit`), the loop over A at the cursor 167 + 320·4 (L6c's `mixed_loop`),
   the end (`wAExit`). -/
import L6f.T1
import L6f.Mem
import L6f.MP.wM1D44
import L6f.MP.wM1Exit
import L6c.Final44

set_option autoImplicit false
set_option linter.deprecated false

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-- The start of polynomial j of A in a mode-1 ML-DSA-44 key at 68 (A after t1 at 167 + 320·4). -/
def P44M1 (cd : Nat → UInt8) (j : Nat) : Nat := ptrAt cd (T44 cd) 4 (mbit (mask44 cd)) 0 1447 j

/-- The memory at the head of the loop over t1 (mode 1, ML-DSA-44, rho in the key). -/
def m1D44 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) : Nat → Nat :=
  writeMem (mstore (tplMemRaw1 (preM1D44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0xf7c01dce n) E.toEnv.cd
    E.cdsize 71) 0x64c0 64) 0x64e0 ((List.range 64).map fun i => (E.toEnv.cd (103 + i)).toNat)

theorem m1D44_lt (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) (hmem : ∀ x, mem x < 256) :
    ∀ x, m1D44 E mem v44 v65 v87 h44 h65 h87 n x < 256 := by
  unfold m1D44
  refine Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ ?_) (range_toNat_lt _ _)
  rw [tplMemRaw1_eq]
  apply tplMem1_lt
  unfold preM1D44
  refine Rec.mstore_lt _ _ _ (mstores_lt _ _ ?_)
  repeat (first | exact hmem | apply Rec.mstore_lt)

theorem m1D44_tw (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) :
    ∀ j, j < 80 → wordAt (m1D44 E mem v44 v65 v87 h44 h65 h87 n) (0x160 + 32 * j) = L6e.twWords.getD j 0 := by
  intro j hj
  unfold m1D44
  rw [L6e.wordAt_frame (mstores _ twList) _ _ (fun y h1 h2 => by
    rw [Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega), tplMemRaw1_eq,
      tplMem1_out _ _ _ _ _ (by left; omega)]
    unfold preM1D44
    rw [Rec.mstore_out _ _ _ _ (by omega)]), tw_mstores _ j hj]

theorem m1D44_stAt (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat)
    (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0) :
    StAt (m1D44 E mem v44 v65 v87 h44 h65 h87 n) 0xe80 (T44 E.toEnv.cd) := by
  have h0 := tpl_stAt1 (preM1D44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0xf7c01dce n) E.toEnv.cd E.cdsize 71 hz
  rw [← tplMemRaw1_eq] at h0
  apply stAt_frame _ _ _ _ h0
  intro x h1 h2
  unfold m1D44
  rw [Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega)]

theorem m1D44_tr (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) :
    readMem (m1D44 E mem v44 v65 v87 h44 h65 h87 n) 0x64c0 96 =
      wbytes 64 ++ (List.range 64).map fun i => (E.toEnv.cd (103 + i)).toNat := by
  unfold m1D44
  rw [show (96 : Nat) = 32 + 64 from rfl, readMem_add,
    readMem_disj _ 0x64e0 _ 0x64c0 32 (by left; decide), MLDSA.KS.Wire.mstore_wm,
    readMem_exact2 _ _ _ _ (wbytes_length _), readMem_exact2 _ _ _ _ (by simp)]

/-- **The run of expandKey, ML-DSA-44, mode 1, a mask with a clear bit.** -/
theorem run44M1D (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (n : Nat)
    (head : ∀ i, i < 68 → (E.toEnv.cd i).toNat = (expandHead n).getD i 0)
    (size : E.cdsize = 68 + 32 * ((n + 31) / 32)) (value : E.callvalue = 0)
    (hn1 : 1379 ≤ n) (hn2 : n < 2^32)
    (hmode : (E.toEnv.cd 68).toNat = 0x41) (hmask : mask44 E.toEnv.cd ≠ 0xffff)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (hcnt : ∀ j, j < 16 → mbit (mask44 E.toEnv.cd) j = false → (E.toEnv.cd (P44M1 E.toEnv.cd j)).toNat ≠ 0)
    (hend : P44M1 E.toEnv.cd 16 = 68 + n) :
    ∃ memF : Nat → Nat,
      RunEnd E ⟨0, S, mem, rds⟩ buf
        (.ret (readMem (wAExit_mem E memF 0x52e0 0x1240)
          (wadd 0x1240 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x52e0))) ∧
      (∀ j, j < 16 → WordsAt memF (0x1240 + 1056 * j) (polyW E.toEnv.cd (T44 E.toEnv.cd) 4
        (mbit (mask44 E.toEnv.cd)) j (P44M1 E.toEnv.cd j))) ∧
      (∀ t, t < 4 → WordsAt memF (0x5440 + 1056 * t) (t1Words E.toEnv.cd (167 + 320 * t))) ∧
      (∀ x, memF x < 256) ∧
      readMem memF 0x64c0 96 = wbytes 64 ++ (List.range 64).map fun i => (E.toEnv.cd (103 + i)).toNat := by
  have hn256 : n < 2^256 := Nat.lt_trans hn2 (by decide)
  have hpre : ∀ i, i < 36 → (expandHead n).getD i 0 = (expandHead 0).getD i 0 := by
    intro i hi
    have hl : ([0xf7, 0xc0, 0x1d, 0xce] ++ wbytes 32 : List Nat).length = 36 := by simp [wbytes_length]
    unfold expandHead
    rw [getD_append_left _ (wbytes n) i (by rw [hl]; exact hi), getD_append_left _ (wbytes 0) i (by rw [hl]; exact hi)]
  have c0 : cdword E.toEnv.cd 0 = 0xf7c01dce00000000000000000000000000000000000000000000000000000000 := by
    rw [cdword_head _ _ _ (by decide) head, wordN_congr 32 _ (fun i => (expandHead 0).getD i 0) 0
      (fun i hi => hpre _ (by omega))]
    decide +kernel
  have c4 : cdword E.toEnv.cd 4 = 32 := by
    rw [cdword_head _ _ _ (by decide) head, wordN_congr 32 _ (fun i => (expandHead 0).getD i 0) 4
      (fun i hi => hpre _ (by omega))]
    decide +kernel
  have c36 : cdword E.toEnv.cd 36 = n := expandHead_len _ n hn256 head
  have w36 : wadd 4 32 = 36 := by decide +kernel
  have s0 := wExp44_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [if_neg (show ¬ E.cdsize < 4 by omega)]; decide) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel)
    (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) value
    (by rw [wadd_neg E.cdsize 4 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc (by decide) (by omega) (by omega),
      wslt_small' _ _ (by omega) (by decide), if_neg (show ¬ (E.cdsize - 4 < 32) by omega)])
    (by rw [c4]; decide +kernel)
    (by rw [c4, w36, show wadd 36 31 = 67 by decide +kernel, wslt_small' 67 E.cdsize (by decide) (by omega),
      if_pos (show 67 < E.cdsize by omega)] <;> decide)
    (by rw [c4, w36, c36, if_neg (show ¬ (0xffffffffffffffff < n) by omega)])
    (by rw [c4, w36, c36, wadd_of_lt 36 n (by omega), wadd_of_lt (36 + n) 32 (by omega),
      if_neg (show ¬ (E.cdsize < 36 + n + 32) by omega)])
  rw [c4, w36, c36, c0, show wadd 36 32 = 68 by decide +kernel,
    show wshr 224 0xf7c01dce00000000000000000000000000000000000000000000000000000000 = 0xf7c01dce by
      decide +kernel] at s0
  have hmk : wshr 240 (wshl 8 (cdword E.toEnv.cd 68)) = mask44 E.toEnv.cd := cdword_mask2 _ _
  have s1 := wM1D44' E v44 v65 v87 h44 h65 h87 C 68 n 0xf7c01dce n 300 0xf7c01dce S (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode,
      if_neg (show ¬ n = 0 by omega)]; decide +kernel)
    (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode]; decide +kernel)
    (by rw [show wand v44 0xffffffffffffffffffffffffffffffffffffffff % 2^256 = wand v44 0xffffffffffffffffffffffffffffffffffffffff from Nat.mod_eq_of_lt (by unfold wand; exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)), if_neg hv]; decide +kernel)
    (by rw [hmk]; exact xor_ne _ _ hmask)
    (by rw [hmk, if_neg (show ¬ (0xffff < mask44 E.toEnv.cd) by have := mask44_lt E.toEnv.cd; omega),
      wadd_of_lt 68 n (by omega), show wadd (wadd 0x500 (wadd (wadd 68 2) 33)) 64 = 1447 by decide +kernel,
      if_neg (show ¬ (68 + n < 1447) by omega)]; decide)
  rw [show wadd (wadd (wadd 68 2) 33) 64 = 167 by decide +kernel, show wadd 1 (wadd 68 2) = 71 by decide +kernel,
    show wadd (wadd 68 2) 33 = 103 by decide +kernel] at s1
  generalize hHm : (wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = hm at s1 hperm
  generalize hVm : (wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = vm at s1
  have hhm : hm < 2^256 := by rw [← hHm]; exact Nat.mod_lt _ (by decide)
  have hvm : vm < 2^256 := by rw [← hVm]; exact Nat.mod_lt _ (by decide)
  change Run E _ buf ⟨6932, _, m1D44 E mem v44 v65 v87 h44 h65 h87 n, rds⟩ buf at s1
  generalize hM0 : m1D44 E mem v44 v65 v87 h44 h65 h87 n = M0 at s1
  have hM0b : ∀ x, M0 x < 256 := by rw [← hM0]; exact m1D44_lt E mem v44 v65 v87 h44 h65 h87 n hmem
  have hM0tw := m1D44_tw E mem v44 v65 v87 h44 h65 h87 n
  rw [hM0] at hM0tw
  -- the loop over t1 (the on-chain NTT)
  obtain ⟨M1, r2, hP2, hF2, hB2⟩ := nttLoopB C 1 4 4 [hm, 68, n, 23, 300, vm, 0x52e0, 0x1240]
    (0xf7c01dce :: S) rds buf (by decide) (by decide) (by decide) rfl
    (by
      intro w hw
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hw
      rcases hw with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega)
    4 0 0x5440 167 M0 rfl (by decide) (by decide) (by unfold L6e.LIM; decide) hM0tw hM0b
  have s3 := wM1Exit E v44 v65 v87 h44 h65 h87 C 0x140 (0x5440 + 1056 * 4) 4 1 4 (167 + 320 * 4) 0xb60 4 hm 68 n 23 300
    vm 0x52e0 0x1240 (0xf7c01dce :: S) M1 rds buf (by decide)
  simp only [Nat.reduceMul, Nat.reduceAdd] at r2 s3
  -- the loop over A
  have hM1T : StAt M1 (0xb60 + 800) (T44 E.toEnv.cd) := by
    have h0 := m1D44_stAt E mem v44 v65 v87 h44 h65 h87 n hz
    rw [hM0] at h0
    apply stAt_frame _ _ _ _ h0
    intro x h1 h2
    exact hF2 x (by unfold L6e.BUF L6e.LIM; omega)
  have hbit := mask_bit44 E.toEnv.cd
  have s4 := mixed_loop E v44 v65 v87 h44 h65 h87 C 23 4 0xb60 4 hm 68 n 300 vm 0x52e0 0x1240 0xf7c01dce 16 S
    (T44 E.toEnv.cd) hperm (fun i => tplLanes_lt _ i) (by decide +kernel) (by decide) (by decide)
    (fun f hf => ⟨by omega, by omega⟩) 16 0 0x1240 1447 M1 rds buf (by omega) hB2 hM1T (by decide) (by decide)
  rw [hbit] at s4
  obtain ⟨memF, rdsF, bufF, r4, W4, B4, F4⟩ := s4 (by unfold P44M1 at hend; rw [hend]; omega)
    (fun j hj hz => hcnt j hj (by
      have := congrFun hbit (0 + j)
      rw [hz] at this
      simp only [ne_eq, not_true_eq_false, decide_false] at this
      rw [Nat.zero_add] at this
      exact this.symm))
  have s5 := wAExit E v44 v65 v87 h44 h65 h87 C 23 4 (0x1240 + 1056 * 16) 0xb60 4 hm (0 + 16) 68 n
    (P44M1 E.toEnv.cd 16) vm 0x52e0 0x1240 0xf7c01dce S memF rdsF bufF (by decide +kernel)
    (by rw [wadd_of_lt 68 n (by omega), hend]; exact Nat.xor_self _)
  refine ⟨memF, run_end s0 (run_end s1 (run_end r2 (run_end s3 (run_end r4 s5)))), ?_, ?_, B4, ?_⟩
  · intro j hj
    have := W4 j hj
    simpa only [Nat.zero_add, P44M1] using this
  · intro t ht
    have hp := polyAt_words E.toEnv.cd M1 _ _ (hP2 t ht)
    exact wordsAt_frame _ _ _ _ hp (fun x h1 h2 => F4 x (Or.inr (by omega))
      (Or.inr (by rw [t1Words_length] at h2; omega)))
  · rw [readMem_congr memF M1 0x64c0 96 (fun i _ => F4 (0x64c0 + i) (Or.inr (by omega)) (Or.inr (by omega))),
      readMem_congr M1 M0 0x64c0 96 (fun i _ => hF2 (0x64c0 + i) (by unfold L6e.BUF L6e.LIM; omega)), ← hM0,
      m1D44_tr]

end L6f
