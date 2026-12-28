/- SPDX-License-Identifier: MIT
   L6f: `setKey(bytes)` of the wire front end on ML-DSA-44 wire keys of **mode 1** (t1 in the 10-bit form of
   FIPS 204): the run from pc 0 to RETURN for a mask with a clear bit (`setRun44M1D`) and a full mask
   (`setRun44M1F`), from L6d's `setEntry`/`setEnd`, the pieces `wM1D44'`/`wM1F44'`, the on-chain NTT
   (`nttLoopB`), `wM1Exit` and the loops over A (`mixed_loop`, `a_loop`); then every mode-1 key that the model
   decodes (`setKey44_mode1_model`) and the mode-1 wire key of a FIPS 204 public key (`setKey44_mode1_fips`). -/
import L6f.Fips44
import L6d.SetRun44

set_option autoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 200000

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-- The memory at the head of the loop over t1 in `setKey` (mode 1, ML-DSA-44, rho in the key). -/
def sm1D44 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) : Nat → Nat :=
  writeMem (mstore (tplMemRaw1 (preM1D44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0x218ebfa3 n) E.toEnv.cd
    E.cdsize 71) 0x64c0 64) 0x64e0 ((List.range 64).map fun i => (E.toEnv.cd (103 + i)).toNat)

theorem sm1D44_lt (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) (hmem : ∀ x, mem x < 256) :
    ∀ x, sm1D44 E mem v44 v65 v87 h44 h65 h87 n x < 256 := by
  unfold sm1D44
  refine Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ ?_) (range_toNat_lt _ _)
  rw [tplMemRaw1_eq]
  apply tplMem1_lt
  unfold preM1D44
  refine Rec.mstore_lt _ _ _ (mstores_lt _ _ ?_)
  repeat (first | exact hmem | apply Rec.mstore_lt)

theorem sm1D44_tw (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) :
    ∀ j, j < 80 → wordAt (sm1D44 E mem v44 v65 v87 h44 h65 h87 n) (0x160 + 32 * j) = L6e.twWords.getD j 0 := by
  intro j hj
  unfold sm1D44
  rw [L6e.wordAt_frame (mstores _ twList) _ _ (fun y h1 h2 => by
    rw [Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega), tplMemRaw1_eq,
      tplMem1_out _ _ _ _ _ (by left; omega)]
    unfold preM1D44
    rw [Rec.mstore_out _ _ _ _ (by omega)]), tw_mstores _ j hj]

theorem sm1D44_stAt (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat)
    (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0) :
    StAt (sm1D44 E mem v44 v65 v87 h44 h65 h87 n) 0xe80 (T44 E.toEnv.cd) := by
  have h0 := tpl_stAt1 (preM1D44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0x218ebfa3 n) E.toEnv.cd E.cdsize 71 hz
  rw [← tplMemRaw1_eq] at h0
  apply stAt_frame _ _ _ _ h0
  intro x h1 h2
  unfold sm1D44
  rw [Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega)]

theorem sm1D44_fp (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) :
    wordAt (sm1D44 E mem v44 v65 v87 h44 h65 h87 n) 64 = 0x6520 := by
  unfold sm1D44
  rw [L6d.wordAt_wm_out _ _ _ _ (by left; decide), rd_ne _ _ _ _ (by omega), tplMemRaw1_eq]
  rw [Rec.wordAt_congr _ _ _ (fun j hj => tplMem1_out _ _ _ _ _ (by left; omega))]
  unfold preM1D44
  rw [rd_same, if_neg (by decide)]
  unfold wmul; rw [Nat.zero_mul, Nat.zero_mod]; decide +kernel

/-- **setKey, ML-DSA-44, mode 1, a mask with a clear bit: the run from pc 0 to RETURN.** -/
theorem setRun44M1D (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (D : L6d.SetCall E wire)
    (hn1 : 1379 ≤ wire.length) (hn2 : wire.length < 2^32)
    (hmode : (E.toEnv.cd 68).toNat = 0x41) (hmask : mask44 E.toEnv.cd ≠ 0xffff)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (hcnt : ∀ j, j < 16 → mbit (mask44 E.toEnv.cd) j = false → (E.toEnv.cd (P44M1 E.toEnv.cd j)).toNat ≠ 0)
    (hend : P44M1 E.toEnv.cd 16 = 68 + wire.length) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (L6d.abiBytes (wire.map UInt8.toNat))) := by
  have hsz := D.size
  have s0 := L6d.setEntry E v44 v65 v87 h44 h65 h87 C S mem rds buf wire D hn2
  generalize hn : wire.length = n at *
  have hcn := ceil32_le n
  have hmk : wshr 240 (wshl 8 (cdword E.toEnv.cd 68)) = mask44 E.toEnv.cd := cdword_mask2 _ _
  have s1 := wM1D44' E v44 v65 v87 h44 h65 h87 C 68 n 0x218ebfa3 n 699 68 (n :: 0x218ebfa3 :: S) (mstore mem 64 128)
    rds buf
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
  change Run E _ buf ⟨6932, _, sm1D44 E mem v44 v65 v87 h44 h65 h87 n, rds⟩ buf at s1
  generalize hM0 : sm1D44 E mem v44 v65 v87 h44 h65 h87 n = M0 at s1
  have hM0b : ∀ x, M0 x < 256 := by rw [← hM0]; exact sm1D44_lt E mem v44 v65 v87 h44 h65 h87 n hmem
  have hM0tw := sm1D44_tw E mem v44 v65 v87 h44 h65 h87 n
  rw [hM0] at hM0tw
  obtain ⟨M1, r2, _, hF2, hB2⟩ := nttLoopB C 1 4 4 [hm, 68, n, 23, 699, vm, 0x52e0, 0x1240]
    (68 :: n :: 0x218ebfa3 :: S) rds buf (by decide) (by decide) (by decide) rfl
    (by
      intro w hw
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hw
      rcases hw with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega)
    4 0 0x5440 167 M0 rfl (by decide) (by decide) (by unfold L6e.LIM; decide) hM0tw hM0b
  have s3 := wM1Exit E v44 v65 v87 h44 h65 h87 C 0x140 (0x5440 + 1056 * 4) 4 1 4 (167 + 320 * 4) 0xb60 4 hm 68 n 23 699
    vm 0x52e0 0x1240 (68 :: n :: 0x218ebfa3 :: S) M1 rds buf (by decide)
  simp only [Nat.reduceMul, Nat.reduceAdd] at r2 s3
  have hM1T : StAt M1 (0xb60 + 800) (T44 E.toEnv.cd) := by
    have h0 := sm1D44_stAt E mem v44 v65 v87 h44 h65 h87 n hz
    rw [hM0] at h0
    apply stAt_frame _ _ _ _ h0
    intro x h1 h2
    exact hF2 x (by unfold L6e.BUF L6e.LIM; omega)
  have hF1 : wordAt M1 64 = 0x6520 := by
    rw [← sm1D44_fp E mem v44 v65 v87 h44 h65 h87 n, hM0]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hF2 _ (by unfold L6e.BUF L6e.LIM; omega))
  have hbit := mask_bit44 E.toEnv.cd
  have s4 := mixed_loop E v44 v65 v87 h44 h65 h87 C 23 4 0xb60 4 hm 68 n 699 vm 0x52e0 0x1240 68 16
    (n :: 0x218ebfa3 :: S) (T44 E.toEnv.cd) hperm (fun i => tplLanes_lt _ i) (by decide +kernel) (by decide) (by decide)
    (fun f hf => ⟨by omega, by omega⟩) 16 0 0x1240 1447 M1 rds buf (by omega) hB2 hM1T (by decide) (by decide)
  rw [hbit] at s4
  obtain ⟨memF, rdsF, bufF, r4, _, _, F4⟩ := s4 (by unfold P44M1 at hend; rw [hend]; omega)
    (fun j hj hz => hcnt j hj (by
      have := congrFun hbit (0 + j)
      rw [hz] at this
      simp only [ne_eq, not_true_eq_false, decide_false] at this
      rw [Nat.zero_add] at this
      exact this.symm))
  have hFF : wordAt memF 64 = 0x6520 := by
    rw [← hF1]; exact Rec.wordAt_congr _ _ _ (fun j hj => F4 _ (Or.inl (by omega)) (Or.inl (by omega)))
  have s5 := L6d.setEnd E v44 v65 v87 h44 h65 h87 C 23 4 (0x1240 + 1056 * 16) 0xb60 4 hm
    (0 + 16) (P44M1 E.toEnv.cd 16) vm 0x52e0 0x1240 S memF rdsF bufF n 0x6520 hn2
    (by rw [hsz]; omega) hFF (by decide) (by decide) (by decide +kernel) hend
  have hcs := cdBytes_sig _ 68 wire D.body
  rw [hn] at hcs
  rw [hcs] at s5
  exact run_end s0 (run_end s1 (run_end r2 (run_end s3 (run_end r4 s5))))

/-- The memory at the head of the loop over t1 in `setKey` (mode 1, ML-DSA-44, full mask). -/
def sm1F44 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) : Nat → Nat :=
  writeMem (mstore (preM1F44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0x218ebfa3 n) 0x64c0 64) 0x64e0
    ((List.range 64).map fun i => (E.toEnv.cd (71 + i)).toNat)

theorem sm1F44_lt (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) (hmem : ∀ x, mem x < 256) :
    ∀ x, sm1F44 E mem v44 v65 v87 h44 h65 h87 n x < 256 := by
  unfold sm1F44
  refine Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ ?_) (range_toNat_lt _ _)
  unfold preM1F44
  refine Rec.mstore_lt _ _ _ (mstores_lt _ _ ?_)
  repeat (first | exact hmem | apply Rec.mstore_lt)

theorem sm1F44_tw (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) :
    ∀ j, j < 80 → wordAt (sm1F44 E mem v44 v65 v87 h44 h65 h87 n) (0x160 + 32 * j) = L6e.twWords.getD j 0 := by
  intro j hj
  unfold sm1F44
  rw [L6e.wordAt_frame (mstores _ twList) _ _ (fun y h1 h2 => by
    rw [Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega)]
    unfold preM1F44
    rw [Rec.mstore_out _ _ _ _ (by omega)]), tw_mstores _ j hj]

theorem sm1F44_fp (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 n : Nat) :
    wordAt (sm1F44 E mem v44 v65 v87 h44 h65 h87 n) 64 = 0x6520 := by
  unfold sm1F44
  rw [L6d.wordAt_wm_out _ _ _ _ (by left; decide), rd_ne _ _ _ _ (by omega)]
  unfold preM1F44
  rw [rd_same, if_neg (by decide)]
  unfold wmul; rw [Nat.zero_mul, Nat.zero_mod]; decide +kernel

/-- **setKey, ML-DSA-44, mode 1, full mask: the run from pc 0 to RETURN.** -/
theorem setRun44M1F (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (D : L6d.SetCall E wire)
    (hlen : wire.length = 13123)
    (hmode : (E.toEnv.cd 68).toNat = 0x41) (hmask : mask44 E.toEnv.cd = 0xffff)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (L6d.abiBytes (wire.map UInt8.toNat))) := by
  have hsz := D.size
  have s0 := L6d.setEntry E v44 v65 v87 h44 h65 h87 C S mem rds buf wire D (by omega)
  generalize hn : wire.length = n at *
  have hmk : wshr 240 (wshl 8 (cdword E.toEnv.cd 68)) = mask44 E.toEnv.cd := cdword_mask2 _ _
  have s1 := wM1F44' E v44 v65 v87 h44 h65 h87 C 68 n 0x218ebfa3 n 699 68 (n :: 0x218ebfa3 :: S) (mstore mem 64 128)
    rds buf
    (by rw [rd_same]) (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode,
      if_neg (show ¬ n = 0 by omega)]; decide +kernel)
    (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode]; decide +kernel)
    (by rw [hmk, hmask])
    (by rw [show wand v44 0xffffffffffffffffffffffffffffffffffffffff % 2^256 = wand v44 0xffffffffffffffffffffffffffffffffffffffff from Nat.mod_eq_of_lt (by unfold wand; exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)), if_neg hv]; decide +kernel)
    (by rw [wadd_of_lt 68 n (by omega), hlen]; decide +kernel)
  rw [show wadd (wadd 1 (wadd 68 2)) 64 = 135 by decide +kernel, show wadd 1 (wadd 68 2) = 71 by decide +kernel] at s1
  generalize hHm : (wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = hm at s1
  generalize hVm : (wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = vm at s1
  have hhm : hm < 2^256 := by rw [← hHm]; exact Nat.mod_lt _ (by decide)
  have hvm : vm < 2^256 := by rw [← hVm]; exact Nat.mod_lt _ (by decide)
  change Run E _ buf ⟨6932, _, sm1F44 E mem v44 v65 v87 h44 h65 h87 n, rds⟩ buf at s1
  generalize hM0 : sm1F44 E mem v44 v65 v87 h44 h65 h87 n = M0 at s1
  have hM0b : ∀ x, M0 x < 256 := by rw [← hM0]; exact sm1F44_lt E mem v44 v65 v87 h44 h65 h87 n hmem
  have hM0tw := sm1F44_tw E mem v44 v65 v87 h44 h65 h87 n
  rw [hM0] at hM0tw
  obtain ⟨M1, r2, _, hF2, hB2⟩ := nttLoopB C 1 4 4 [hm, 68, n, 23, 699, vm, 0x52e0, 0x1240]
    (68 :: n :: 0x218ebfa3 :: S) rds buf (by decide) (by decide) (by decide) rfl
    (by
      intro w hw
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hw
      rcases hw with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega)
    4 0 0x5440 135 M0 rfl (by decide) (by decide) (by unfold L6e.LIM; decide) hM0tw hM0b
  have s3 := wM1Exit E v44 v65 v87 h44 h65 h87 C 0x140 (0x5440 + 1056 * 4) 4 1 4 (135 + 320 * 4) 0xb60 4 hm 68 n 23 699
    vm 0x52e0 0x1240 (68 :: n :: 0x218ebfa3 :: S) M1 rds buf (by decide)
  simp only [Nat.reduceMul, Nat.reduceAdd] at r2 s3
  have hF1 : wordAt M1 64 = 0x6520 := by
    rw [← sm1F44_fp E mem v44 v65 v87 h44 h65 h87 n, hM0]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hF2 _ (by unfold L6e.BUF L6e.LIM; omega))
  have s4 := a_loop E v44 v65 v87 h44 h65 h87 C 23 4 0xb60 4 hm 68 n 699 vm 0x52e0 0x1240 68 16 (n :: 0x218ebfa3 :: S)
    rds buf (by decide +kernel)
    (by
      intro f hf
      rw [show wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 240 by
        decide +kernel, hmk, hmask]
      revert f; decide)
    16 0 0x1240 1415 M1 (by decide) (by decide) (by decide) (by decide)
  simp only [Nat.reduceMul, Nat.reduceAdd] at s4
  obtain ⟨_, FF, _⟩ := polysMem_props E.toEnv.cd 16 0x1240 1415 M1 hB2
  have hFF : wordAt (polysMem E.toEnv.cd M1 0x1240 1415 16) 64 = 0x6520 := by
    rw [← hF1]; exact Rec.wordAt_congr _ _ _ (fun j hj => FF _ (Or.inl (by omega)))
  have s5 := L6d.setEnd E v44 v65 v87 h44 h65 h87 C 23 4 (0x1240 + 1056 * 16) 0xb60 4 hm
    (0 + 16) 13191 vm 0x52e0 0x1240 S _ rds buf n 0x6520 (by omega)
    (by rw [hsz]; have := ceil32_le n; omega) hFF (by decide) (by decide) (by decide +kernel) (by omega)
  have hcs := cdBytes_sig _ 68 wire D.body
  rw [hn] at hcs
  rw [hcs] at s5
  exact run_end s0 (run_end s1 (run_end r2 (run_end s3 (run_end s4 s5))))

/-- The shape of a mode-1 ML-DSA-44 wire key at 68 in the calldata of `setKey`. -/
theorem sshape44M1 (E : Env3) (wire : Bytes) (D : L6d.SetCall E wire) (mask : Nat) (hn : 3 ≤ wire.length)
    (hhead : wire.take 3 = Wire.headerBytes .l44 true mask) (hm : mask < 2^16) :
    (E.toEnv.cd 68).toNat = 0x41 ∧ mask44 E.toEnv.cd = mask := by
  have h3 := L6d.set_bytes E wire D 3 hn
  rw [hhead] at h3
  have h1 : wire.take 1 = [0x41] := by
    rw [show wire.take 1 = (wire.take 3).take 1 by rw [List.take_take]; rfl, hhead]
    rfl
  have h0 : (E.toEnv.cd 68).toNat = 0x41 := by
    have e : wire.getD 0 0 = (wire.take 1).getD 0 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, show 0 < 1 from Nat.one_pos, if_true]
    rw [show (68 : Nat) = 68 + 0 from rfl, D.body 0 (by omega), e, h1]
    rfl
  refine ⟨h0, ?_⟩
  have hh := header44M1 E.toEnv.cd h0
  rw [h3] at hh
  exact headerBytes_injT .l44 _ _ (Nat.lt_of_lt_of_le (mask44_lt _) (by decide)) (Nat.lt_of_lt_of_le hm (by decide)) hh.symm

/-- **setKey on every ML-DSA-44 wire key of mode 1 that the model decodes.** On the pinned bytecode, a call
    `setKey(wire)` (canonical ABI, `SetCall`) with a wire key of mode 1 and level 44 (header `mask`, any
    mask) that `Wire.decode (fips x y)` accepts (x ≥ 255) returns `wire` itself (its ABI encoding), when the
    helper of the level answers Keccak-f[1600] (`hperm`), memory holds bytes and the calldata is zero past
    its end. -/
theorem setKey44_mode1_model (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (hx : 255 ≤ x) (wire : Bytes)
    (D : L6d.SetCall E wire) (mask : Nat)
    (hhead : wire.take 3 = Wire.headerBytes .l44 true mask) (hm : mask < 2^16)
    (hdec : ∃ p key, Wire.decode (fips x y) wire = .ok (p, key))
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (L6d.abiBytes (wire.map UInt8.toNat))) := by
  have hn3 : 3 ≤ wire.length := by
    have := congrArg List.length hhead
    rw [List.length_take, show (Wire.headerBytes .l44 true mask).length = 3 by
      unfold Wire.headerBytes; rw [List.length_append, Wire.emitBE_length]; rfl] at this
    omega
  obtain ⟨h0, hmk⟩ := sshape44M1 E wire D mask hn3 hhead hm
  obtain ⟨p, key, hd⟩ := hdec
  by_cases hfull : mask = 2^16 - 1
  · have hl := decode_m1full_length (fips x y) .l44 wire
      (by show List.take 3 _ = Wire.headerBytes .l44 true (2^16-1); rw [← hfull]; exact hhead) _ hd
    exact setRun44M1F E v44 v65 v87 h44 h65 h87 C S mem rds buf wire D hl h0 (by rw [hmk, hfull]) hv hmem
  · have hmask : mask44 E.toEnv.cd ≠ 0xffff := by rw [hmk]; exact hfull
    have hn1 := decode_m1_length_ge (fips x y) .l44 mask hm hfull wire hhead _ hd
    have hw := cdBytes_wire E.toEnv.cd wire D.body
    rw [← hw] at hd
    obtain ⟨hcnt, hend⟩ := decode44M1_inv x y hx E.toEnv.cd wire.length h0 hmask
      (by simp only [Level.k, Level.l] at hn1; omega) p key hd
    have hn2 : wire.length < 2^32 := by
      have := L6d.ptrAt_le E.toEnv.cd (T44 E.toEnv.cd) 4 (mbit (mask44 E.toEnv.cd)) 16 0 1447
      unfold P44M1 at hend; omega
    exact setRun44M1D E v44 v65 v87 h44 h65 h87 C S mem rds buf wire D (by simp only [Level.k, Level.l] at hn1; omega)
      hn2 h0 hmask hv hmem hz hperm hcnt hend

/-- **setKey on the mode-1 wire key of a FIPS 204 public key, ML-DSA-44, every valid transport of mode 1.** -/
theorem setKey44_mode1_fips (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (hx : 255 ≤ x)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (plan : Wire.Plan) (hT : plan.fipsT1 = true) (hpv : plan.Valid .l44 (fips x y) (pk.take 32))
    (D : L6d.SetCall E (Wire.encode .l44 (fips x y) pk key plan))
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd E ⟨0, S, mem, rds⟩ buf
      (.ret (L6d.abiBytes ((Wire.encode .l44 (fips x y) pk key plan).map UInt8.toNat))) := by
  have hhead := L6d.encode_take .l44 (fips x y) pk key plan 3 rfl
  rw [hT] at hhead
  have hdec := Wire.decode_encode .l44 (fips x y) pk key plan hpk hk (fips_length x y 64 pk) hpv
  exact setKey44_mode1_model E v44 v65 v87 h44 h65 h87 C S mem rds buf x y hx _ D _ hhead (Wire.maskOf_lt _ _)
    ⟨_, _, hdec⟩ hv hmem hz hperm

end L6f
