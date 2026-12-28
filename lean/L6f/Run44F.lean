/- SPDX-License-Identifier: MIT
   L6f: expandKey on an ML-DSA-44 wire key of **mode 1** with a full mask (all of Â explicit, no rho): the run
   from pc 0 to RETURN (`run44M1F`): the entry, `_expand` up to the loop over t1 with the table _TW_WIRE
   written (`wM1F44'`), the loop over t1 = the on-chain NTT (`nttLoopB`), its exit (`wM1Exit`), the loop over A
   of the explicit path (`a_loop`) at the cursor 135 + 320·4, the end (`wAExit`). -/
import L6f.Run44
import L6f.Full
import L6f.MP.wM1F44

set_option autoImplicit false
set_option linter.deprecated false

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-- The memory at the head of the loop over t1 (mode 1, ML-DSA-44, full mask). -/
def m1F44 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) : Nat → Nat :=
  writeMem (mstore (preM1F44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0xf7c01dce n) 0x64c0 64) 0x64e0
    ((List.range 64).map fun i => (E.toEnv.cd (71 + i)).toNat)

theorem m1F44_lt (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) (hmem : ∀ x, mem x < 256) :
    ∀ x, m1F44 E mem v44 v65 v87 h44 h65 h87 n x < 256 := by
  unfold m1F44
  refine Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ ?_) (range_toNat_lt _ _)
  unfold preM1F44
  refine Rec.mstore_lt _ _ _ (mstores_lt _ _ ?_)
  repeat (first | exact hmem | apply Rec.mstore_lt)

theorem m1F44_tw (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) :
    ∀ j, j < 80 → wordAt (m1F44 E mem v44 v65 v87 h44 h65 h87 n) (0x160 + 32 * j) = L6e.twWords.getD j 0 := by
  intro j hj
  unfold m1F44
  rw [L6e.wordAt_frame (mstores _ twList) _ _ (fun y h1 h2 => by
    rw [Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega)]
    unfold preM1F44
    rw [Rec.mstore_out _ _ _ _ (by omega)]), tw_mstores _ j hj]

theorem m1F44_tr (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) :
    readMem (m1F44 E mem v44 v65 v87 h44 h65 h87 n) 0x64c0 96 =
      wbytes 64 ++ (List.range 64).map fun i => (E.toEnv.cd (71 + i)).toNat := by
  unfold m1F44
  rw [show (96 : Nat) = 32 + 64 from rfl, readMem_add,
    readMem_disj _ 0x64e0 _ 0x64c0 32 (by left; decide), MLDSA.KS.Wire.mstore_wm,
    readMem_exact2 _ _ _ _ (wbytes_length _), readMem_exact2 _ _ _ _ (by simp)]

/-- **The run of expandKey, ML-DSA-44, mode 1, full mask.** -/
theorem run44M1F (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (n : Nat)
    (head : ∀ i, i < 68 → (E.toEnv.cd i).toNat = (expandHead n).getD i 0)
    (size : E.cdsize = 68 + 32 * ((n + 31) / 32)) (value : E.callvalue = 0)
    (hn : n = 13123)
    (hmode : (E.toEnv.cd 68).toNat = 0x41) (hmask : mask44 E.toEnv.cd = 0xffff)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) :
    ∃ memF : Nat → Nat,
      RunEnd E ⟨0, S, mem, rds⟩ buf
        (.ret (readMem (wAExit_mem E memF 0x52e0 0x1240)
          (wadd 0x1240 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x52e0))) ∧
      (∀ j, j < 16 → WordsAt memF (0x1240 + 1056 * j) (polyWords E.toEnv.cd (1415 + 736 * j))) ∧
      (∀ t, t < 4 → WordsAt memF (0x5440 + 1056 * t) (t1Words E.toEnv.cd (135 + 320 * t))) ∧
      (∀ x, memF x < 256) ∧
      readMem memF 0x64c0 96 = wbytes 64 ++ (List.range 64).map fun i => (E.toEnv.cd (71 + i)).toNat := by
  subst hn
  have hn256 : 13123 < 2^256 := by decide
  have hpre : ∀ i, i < 36 → (expandHead 13123).getD i 0 = (expandHead 0).getD i 0 := by
    intro i hi
    have hl : ([0xf7, 0xc0, 0x1d, 0xce] ++ wbytes 32 : List Nat).length = 36 := by simp [wbytes_length]
    unfold expandHead
    rw [getD_append_left _ (wbytes 13123) i (by rw [hl]; exact hi), getD_append_left _ (wbytes 0) i (by rw [hl]; exact hi)]
  have c0 : cdword E.toEnv.cd 0 = 0xf7c01dce00000000000000000000000000000000000000000000000000000000 := by
    rw [cdword_head _ _ _ (by decide) head, wordN_congr 32 _ (fun i => (expandHead 0).getD i 0) 0
      (fun i hi => hpre _ (by omega))]
    decide +kernel
  have c4 : cdword E.toEnv.cd 4 = 32 := by
    rw [cdword_head _ _ _ (by decide) head, wordN_congr 32 _ (fun i => (expandHead 0).getD i 0) 4
      (fun i hi => hpre _ (by omega))]
    decide +kernel
  have c36 : cdword E.toEnv.cd 36 = 13123 := expandHead_len _ 13123 hn256 head
  have w36 : wadd 4 32 = 36 := by decide +kernel
  have s0 := wExp44_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [if_neg (show ¬ E.cdsize < 4 by omega)]; decide) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel)
    (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) value
    (by rw [wadd_neg E.cdsize 4 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc (by decide) (by omega) (by omega),
      wslt_small' _ _ (by omega) (by decide), if_neg (show ¬ (E.cdsize - 4 < 32) by omega)])
    (by rw [c4]; decide +kernel)
    (by rw [c4, w36, show wadd 36 31 = 67 by decide +kernel, wslt_small' 67 E.cdsize (by decide) (by omega),
      if_pos (show 67 < E.cdsize by omega)] <;> decide)
    (by rw [c4, w36, c36, if_neg (show ¬ (0xffffffffffffffff < 13123) by omega)])
    (by rw [c4, w36, c36, wadd_of_lt 36 13123 (by omega), wadd_of_lt (36 + 13123) 32 (by omega),
      if_neg (show ¬ (E.cdsize < 36 + 13123 + 32) by omega)])
  rw [c4, w36, c36, c0, show wadd 36 32 = 68 by decide +kernel,
    show wshr 224 0xf7c01dce00000000000000000000000000000000000000000000000000000000 = 0xf7c01dce by
      decide +kernel] at s0
  have hmk : wshr 240 (wshl 8 (cdword E.toEnv.cd 68)) = mask44 E.toEnv.cd := cdword_mask2 _ _
  have hmk : wshr 240 (wshl 8 (cdword E.toEnv.cd 68)) = mask44 E.toEnv.cd := cdword_mask2 _ _
  have s1 := wM1F44' E v44 v65 v87 h44 h65 h87 C 68 13123 0xf7c01dce 13123 300 0xf7c01dce S (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode]; decide +kernel)
    (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode]; decide +kernel)
    (by rw [hmk, hmask])
    (by rw [show wand v44 0xffffffffffffffffffffffffffffffffffffffff % 2^256 = wand v44 0xffffffffffffffffffffffffffffffffffffffff from Nat.mod_eq_of_lt (by unfold wand; exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)), if_neg hv]; decide +kernel)
    (by decide +kernel)
  rw [show wadd (wadd 1 (wadd 68 2)) 64 = 135 by decide +kernel, show wadd 1 (wadd 68 2) = 71 by decide +kernel] at s1
  generalize hHm : (wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = hm at s1
  generalize hVm : (wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = vm at s1
  have hhm : hm < 2^256 := by rw [← hHm]; exact Nat.mod_lt _ (by decide)
  have hvm : vm < 2^256 := by rw [← hVm]; exact Nat.mod_lt _ (by decide)
  change Run E _ buf ⟨6932, _, m1F44 E mem v44 v65 v87 h44 h65 h87 13123, rds⟩ buf at s1
  generalize hM0 : m1F44 E mem v44 v65 v87 h44 h65 h87 13123 = M0 at s1
  have hM0b : ∀ x, M0 x < 256 := by rw [← hM0]; exact m1F44_lt E mem v44 v65 v87 h44 h65 h87 13123 hmem
  have hM0tw := m1F44_tw E mem v44 v65 v87 h44 h65 h87 13123
  rw [hM0] at hM0tw
  -- the loop over t1 (the on-chain NTT)
  obtain ⟨M1, r2, hP2, hF2, hB2⟩ := nttLoopB C 1 4 4 [hm, 68, 13123, 23, 300, vm, 0x52e0, 0x1240]
    (0xf7c01dce :: S) rds buf (by decide) (by decide) (by decide) rfl
    (by
      intro w hw
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hw
      rcases hw with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega)
    4 0 0x5440 135 M0 rfl (by decide) (by decide) (by unfold L6e.LIM; decide) hM0tw hM0b
  have s3 := wM1Exit E v44 v65 v87 h44 h65 h87 C 0x140 (0x5440 + 1056 * 4) 4 1 4 (135 + 320 * 4) 0xb60 4 hm 68 13123 23
    300 vm 0x52e0 0x1240 (0xf7c01dce :: S) M1 rds buf (by decide)
  simp only [Nat.reduceMul, Nat.reduceAdd] at r2 s3
  -- the loop over A, all explicit
  have s4 := a_loop E v44 v65 v87 h44 h65 h87 C 23 4 0xb60 4 hm 68 13123 300 vm 0x52e0 0x1240 0xf7c01dce 16 S rds buf
    (by decide +kernel)
    (by
      intro f hf
      have hb : mbit 0xffff f = true := by revert f hf; decide
      have := congrFun (mask_bit44 E.toEnv.cd) f
      rw [hmask] at this
      rw [hb] at this
      exact of_decide_eq_true this)
    16 0 0x1240 1415 M1 (by decide) (by decide) (by decide) (by decide)
  simp only [Nat.reduceMul, Nat.reduceAdd] at s4
  obtain ⟨BF, FF, WF⟩ := polysMem_props E.toEnv.cd 16 0x1240 1415 M1 hB2
  have s5 := wAExit E v44 v65 v87 h44 h65 h87 C 23 4 (0x1240 + 1056 * 16) 0xb60 4 hm (0 + 16) 68 13123
    13191 vm 0x52e0 0x1240 0xf7c01dce S (polysMem E.toEnv.cd M1 0x1240 1415 16) rds buf (by decide +kernel)
    (by decide +kernel)
  simp only [Nat.reduceMul, Nat.reduceAdd] at s5
  refine ⟨polysMem E.toEnv.cd M1 0x1240 1415 16, run_end s0 (run_end s1 (run_end r2 (run_end s3 (run_end s4 s5)))),
    fun j hj => WF j hj, ?_, BF, ?_⟩
  · intro t ht
    have hp := polyAt_words E.toEnv.cd M1 _ _ (hP2 t ht)
    exact wordsAt_frame _ _ _ _ hp (fun x h1 h2 => FF x (Or.inr (by omega)))
  · rw [readMem_congr _ M1 0x64c0 96 (fun i _ => FF (0x64c0 + i) (Or.inr (by omega))),
      readMem_congr M1 M0 0x64c0 96 (fun i _ => hF2 (0x64c0 + i) (by unfold L6e.BUF L6e.LIM; omega)), ← hM0,
      m1F44_tr]

end L6f
