/- SPDX-License-Identifier: MIT
   L6f: `verify(bytes,bytes32,bytes)` of the wire front end on ML-DSA-44 wire keys of **mode 1**, from pc 0
   to KECCAK256: a mask with a clear bit (`vrun44M1D`) and a full mask (`vrun44M1F`). The key is at 132 in the
   calldata (`shift64`); the pieces are L6b's (`wVer44_0`, `wVExit`), `wM1D44'`/`wM1F44'`, the on-chain NTT
   (`nttLoopB`), `wM1Exit` and the loops over A (`mixed_loop`, `a_loop`). -/
import L6f.Set44
import L6d.VRun44

set_option autoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 200000

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

theorem t1v_shift (cd : Nat → UInt8) (cp : Nat) : L6e.t1v (shift64 cd) cp = L6e.t1v cd (cp + 64) := by
  funext k
  unfold L6e.t1v
  rw [L6d.cdword_shift, show cp + 5 * (k / 4) + 64 = cp + 64 + 5 * (k / 4) by omega]

theorem t1Words_shift (cd : Nat → UInt8) (cp : Nat) : t1Words (shift64 cd) cp = t1Words cd (cp + 64) := by
  unfold t1Words
  rw [t1v_shift]

/-- The memory at the head of the loop over t1 in `verify` (mode 1, ML-DSA-44, rho in the key). -/
def vm1D44 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 s : Nat) : Nat → Nat :=
  writeMem (mstore (tplMemRaw1 (preM1D44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0x24ad318 s) E.toEnv.cd
    E.cdsize 135) 0x64c0 64) 0x64e0 ((List.range 64).map fun i => (E.toEnv.cd (167 + i)).toNat)

theorem vm1D44_lt (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 s : Nat) (hmem : ∀ x, mem x < 256) :
    ∀ x, vm1D44 E mem v44 v65 v87 h44 h65 h87 s x < 256 := by
  unfold vm1D44
  refine Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ ?_) (range_toNat_lt _ _)
  rw [tplMemRaw1_eq]
  apply tplMem1_lt
  unfold preM1D44
  refine Rec.mstore_lt _ _ _ (mstores_lt _ _ ?_)
  repeat (first | exact hmem | apply Rec.mstore_lt)

theorem vm1D44_tw (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 s : Nat) :
    ∀ j, j < 80 → wordAt (vm1D44 E mem v44 v65 v87 h44 h65 h87 s) (0x160 + 32 * j) = L6e.twWords.getD j 0 := by
  intro j hj
  unfold vm1D44
  rw [L6e.wordAt_frame (mstores _ twList) _ _ (fun y h1 h2 => by
    rw [Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega), tplMemRaw1_eq,
      tplMem1_out _ _ _ _ _ (by left; omega)]
    unfold preM1D44
    rw [Rec.mstore_out _ _ _ _ (by omega)]), tw_mstores _ j hj]

theorem vm1D44_stAt (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 s : Nat)
    (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0) :
    StAt (vm1D44 E mem v44 v65 v87 h44 h65 h87 s) 0xe80 (T44 (shift64 E.toEnv.cd)) := by
  have h0 := tpl_stAt1 (preM1D44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0x24ad318 s) E.toEnv.cd E.cdsize 135 hz
  rw [← tplMemRaw1_eq, ← L6d.T44_shift] at h0
  apply stAt_frame _ _ _ _ h0
  intro x h1 h2
  unfold vm1D44
  rw [Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega)]

theorem vm1D44_tr (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 s : Nat) :
    readMem (vm1D44 E mem v44 v65 v87 h44 h65 h87 s) 0x64c0 96 =
      wbytes 64 ++ (List.range 64).map fun i => (E.toEnv.cd (167 + i)).toNat := by
  unfold vm1D44
  rw [show (96 : Nat) = 32 + 64 from rfl, readMem_add,
    readMem_disj _ 0x64e0 _ 0x64c0 32 (by left; decide), MLDSA.KS.Wire.mstore_wm,
    readMem_exact2 _ _ _ _ (wbytes_length _), readMem_exact2 _ _ _ _ (by simp)]

/-- The expanded key in memory at the end of the loop over A in `verify` (mode 1, ML-DSA-44). -/
theorem vkey44M1 (cd : Nat → UInt8) (memF : Nat → Nat) (hB : ∀ x, memF x < 256) (W : Nat → List Nat)
    (hW : ∀ j, (W j).length = 33) (hA : ∀ j, j < 16 → WordsAt memF (0x1240 + 1056 * j) (W j))
    (hT : ∀ t, t < 4 → WordsAt memF (0x5440 + 1056 * t) (t1Words (shift64 cd) (167 + 320 * t)))
    (hR : readMem memF 0x64c0 96 = wbytes 64 ++ (List.range 64).map fun i => (shift64 cd (103 + i)).toNat)
    (hWe : ∀ j, j < 16 → W j = polyW (shift64 cd) (T44 (shift64 cd)) 4 (mbit (mask44 (shift64 cd))) j
      (P44M1 (shift64 cd) j)) :
    readMem memF 0x1240 0x52e0 = (serialize (key44M1D (shift64 cd))).map UInt8.toNat := by
  rw [ser44M1D, show (0x52e0 : Nat) = 1056 * 16 + (1056 * 4 + 96) from rfl, readMem_add, readMem_add,
    readMem_polys memF hB W hW 16 0x1240 hA,
    show 0x1240 + 1056 * 16 = 0x5440 from rfl,
    readMem_polys memF hB (fun t => t1Words (shift64 cd) (167 + 320 * t)) (fun t => t1Words_length _ _) 4 0x5440 hT,
    show 0x5440 + 1056 * 4 = 0x64c0 from rfl, hR]
  congr 1
  apply MLDSA.FIPS204.flatMap_congr
  intro j hj
  rw [hWe j (List.mem_range.mp hj)]

/-- **verify, ML-DSA-44 wire keys of mode 1 with a clear bit in the mask, from pc 0 to KECCAK256.** -/
theorem vrun44M1D (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall E wire digest sig) (hn1 : 1379 ≤ wire.length) (hn2 : wire.length < 2^32)
    (hs : sig.length < 2^32)
    (hmode : (E.toEnv.cd 132).toNat = 0x41) (hmask : mask44 (shift64 E.toEnv.cd) ≠ 0xffff) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (hcnt : ∀ j, j < 16 → mbit (mask44 (shift64 E.toEnv.cd)) j = false →
      ((shift64 E.toEnv.cd) (P44M1 (shift64 E.toEnv.cd) j)).toNat ≠ 0)
    (hend : P44M1 (shift64 E.toEnv.cd) 16 = 68 + wire.length) :
    ∃ M rds' buf', readMem M 0x1240 0x52e0 = (serialize (key44M1D (shift64 E.toEnv.cd))).map UInt8.toNat ∧
      Run E ⟨0, S, mem, rds⟩ buf ⟨1340, 0x1240 :: 0x52e0 :: ceil32 sig.length :: 164 ::
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: v44 :: 0x1240 :: 0 :: 32 :: 0x52e0 ::
        0x24ad318 :: S, frameMem M 0x1240 0x52e0 sig.length (cdword E.toEnv.cd 36)
        ((List.range sig.length).map fun i => (E.toEnv.cd (164 + ceil32 wire.length + i)).toNat), rds'⟩ buf' := by
  obtain ⟨c0, c4, c68, c100, cS, csz⟩ := L6d.vcdN E wire digest sig D hn2 hs
  generalize hn : wire.length = n at *
  generalize hsl : sig.length = s at *
  have hcn := ceil32_le n
  have hcs := ceil32_le s
  have w100 : wadd 4 96 = 100 := by decide +kernel
  have wS : wadd 4 (128 + ceil32 n) = 132 + ceil32 n := by rw [wadd_of_lt 4 (128 + ceil32 n) (by omega)]; omega
  have hv160 : (wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = v44 := by
    rw [wand160 _ C.v44Lt]; exact Nat.mod_eq_of_lt (by have := C.v44Lt; omega)
  have s0 := wVer44_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide)
    D.value
    (by rw [csz, wadd_neg (164 + ceil32 n + ceil32 s) 4 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc (by decide) (by omega) (by omega),
      wslt_small' (164 + ceil32 n + ceil32 s - 4) 96 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w100, show wadd 100 31 = 131 by decide +kernel, csz,
      wslt_small' 131 (164 + ceil32 n + ceil32 s) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100, csz, wadd_of_lt 100 n (by omega), wadd_of_lt (100 + n) 32 (by omega)];
        (repeat' split) <;> omega)
    (by rw [c68]; (repeat' split) <;> omega)
    (by rw [c68, wS, wadd_of_lt _ 31 (by omega), csz,
      wslt_small' (132 + ceil32 n + 31) (164 + ceil32 n + ceil32 s) (by omega) (by omega)]; (repeat' split) <;> omega)
    (by rw [c68, wS, cS]; (repeat' split) <;> omega)
    (by rw [c68, wS, cS, csz, wadd_of_lt (132 + ceil32 n) s (by omega),
      wadd_of_lt (132 + ceil32 n + s) 32 (by omega)]; (repeat' split) <;> omega)
  rw [c4, w100, c100, c68, wS, cS, c0, show wadd 100 32 = 132 by decide +kernel,
    wadd_of_lt (132 + ceil32 n) 32 (by omega), show 132 + ceil32 n + 32 = 164 + ceil32 n by omega] at s0
  have hmk := L6d.vmask44 E.toEnv.cd
  have s1 := wM1D44' E v44 v65 v87 h44 h65 h87 C 132 n 0x24ad318 s 0x43c
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c
    (164 :: (164 + ceil32 n) :: 0 :: 32 :: s :: 0x24ad318 :: S) (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode,
      if_neg (show ¬ n = 0 by omega)]; decide +kernel)
    (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode]; decide +kernel)
    (by rw [hv160, if_neg hv]; decide +kernel)
    (by rw [hmk]; exact xor_ne _ _ hmask)
    (by rw [hmk, if_neg (show ¬ (0xffff < mask44 (shift64 E.toEnv.cd)) by have := mask44_lt (shift64 E.toEnv.cd); omega),
      wadd_of_lt 132 n (by omega), show wadd (wadd 0x500 (wadd (wadd 132 2) 33)) 64 = 1511 by decide +kernel,
      if_neg (show ¬ (132 + n < 1511) by omega)]; decide)
  rw [show wadd (wadd (wadd 132 2) 33) 64 = 231 by decide +kernel, show wadd 1 (wadd 132 2) = 135 by decide +kernel,
    show wadd (wadd 132 2) 33 = 167 by decide +kernel, hv160] at s1
  generalize hHm : (wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = hm at s1 hperm
  have hhm : hm < 2^256 := by rw [← hHm]; exact Nat.mod_lt _ (by decide)
  have hvm : v44 < 2^256 := by have := C.v44Lt; omega
  change Run E _ buf ⟨6932, _, vm1D44 E mem v44 v65 v87 h44 h65 h87 s, rds⟩ buf at s1
  generalize hM0 : vm1D44 E mem v44 v65 v87 h44 h65 h87 s = M0 at s1
  have hM0b : ∀ x, M0 x < 256 := by rw [← hM0]; exact vm1D44_lt E mem v44 v65 v87 h44 h65 h87 s hmem
  have hM0tw := vm1D44_tw E mem v44 v65 v87 h44 h65 h87 s
  rw [hM0] at hM0tw
  obtain ⟨M1, r2, hP2, hF2, hB2⟩ := nttLoopB C 1 4 4 [hm, 132, n, 23, 0x43c, v44, 0x52e0, 0x1240]
    (0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: 164 :: (164 + ceil32 n) :: 0 :: 32 :: s ::
      0x24ad318 :: S) rds buf (by decide) (by decide) (by decide) rfl
    (by
      intro w hw
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hw
      rcases hw with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega)
    4 0 0x5440 231 M0 rfl (by decide) (by decide) (by unfold L6e.LIM; decide) hM0tw hM0b
  have s3 := wM1Exit E v44 v65 v87 h44 h65 h87 C 0x140 (0x5440 + 1056 * 4) 4 1 4 (231 + 320 * 4) 0xb60 4 hm 132 n 23
    0x43c v44 0x52e0 0x1240 (0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: 164 ::
      (164 + ceil32 n) :: 0 :: 32 :: s :: 0x24ad318 :: S) M1 rds buf (by decide)
  simp only [Nat.reduceMul, Nat.reduceAdd] at r2 s3
  have hM1T : StAt M1 (0xb60 + 800) (T44 (shift64 E.toEnv.cd)) := by
    have h0 := vm1D44_stAt E mem v44 v65 v87 h44 h65 h87 s hz
    rw [hM0] at h0
    apply stAt_frame _ _ _ _ h0
    intro x h1 h2
    exact hF2 x (by unfold L6e.BUF L6e.LIM; omega)
  have hbit : (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd 132)))) 1) ≠ 0)) = mbit (mask44 (shift64 E.toEnv.cd)) := mask_bit E.toEnv.cd 132
  have hp : ∀ j, ptrAt E.toEnv.cd (T44 (shift64 E.toEnv.cd)) 4 (mbit (mask44 (shift64 E.toEnv.cd))) 0 1511 j =
      P44M1 (shift64 E.toEnv.cd) j + 64 := fun j =>
    (L6d.ptrAt_shift E.toEnv.cd (T44 (shift64 E.toEnv.cd)) 4 (mbit (mask44 (shift64 E.toEnv.cd))) j 0 1447).symm
  have s4 := mixed_loop E v44 v65 v87 h44 h65 h87 C 23 4 0xb60 4 hm 132 n 0x43c v44 0x52e0 0x1240
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c 16
    (164 :: (164 + ceil32 n) :: 0 :: 32 :: s :: 0x24ad318 :: S)
    (T44 (shift64 E.toEnv.cd)) hperm (fun i => tplLanes_lt _ i) (by decide +kernel) (by decide) (by decide)
    (fun f hf => ⟨by omega, by omega⟩) 16 0 0x1240 1511 M1 rds buf (by omega) hB2 hM1T (by decide) (by decide)
  rw [hbit] at s4
  obtain ⟨memF, rdsF, bufF, r4, W4, B4, F4⟩ := s4 (by rw [hp, hend]; omega)
    (fun j hj hz => by
      rw [hp]
      exact hcnt j hj (by
        have := congrFun hbit (0 + j)
        rw [hz] at this
        simp only [ne_eq, not_true_eq_false, decide_false] at this
        rw [Nat.zero_add] at this
        exact this.symm))
  rw [hp] at r4
  have s5 := wVExit E v44 v65 v87 h44 h65 h87 C 23 4 (0x1240 + 1056 * 16) 0xb60 4 hm (0 + 16) 132 n
    (P44M1 (shift64 E.toEnv.cd) 16 + 64) v44 0x52e0 0x1240 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c
    164 (164 + ceil32 n) 0 32 s 0x24ad318 S memF rdsF bufF (by decide +kernel)
    (by rw [wadd_of_lt 132 n (by omega), hend, show 68 + n + 64 = 132 + n by omega]; exact Nat.xor_self _)
  have hframe : ∀ M, wVExit_mem E M 0x52e0 0x1240 (164 + ceil32 n) 0 32 s = frameMem M 0x1240 0x52e0 s
      (cdword E.toEnv.cd 36) ((List.range s).map fun i => (E.toEnv.cd (164 + ceil32 n + i)).toNat) := by
    intro M
    unfold wVExit_mem frameMem
    rw [wadd_neg 0x1240 160 _ (by decide) (by decide) (by decide), wadd_neg 0x1240 128 _ (by decide) (by decide) (by decide),
      wadd_neg 0x1240 96 _ (by decide) (by decide) (by decide), wadd_neg 0x1240 64 _ (by decide) (by decide) (by decide),
      wadd_neg 0x1240 32 _ (by decide) (by decide) (by decide), show wadd 128 0x52e0 = 128 + 0x52e0 by decide +kernel,
      show wadd 0x1240 0x52e0 = 0x1240 + 0x52e0 by decide +kernel, pad_eq s (by omega),
      wadd_of_lt (0x1240 + 0x52e0) (ceil32 s) (by omega),
      wadd_of_lt (0x1240 + 0x52e0) 32 (by decide)]
  rw [hframe, pad_eq s (by omega)] at s5
  refine ⟨memF, rdsF, bufF, ?_, run_trans s0 (run_trans s1 (run_trans r2 (run_trans s3 (run_trans r4 s5))))⟩
  refine vkey44M1 E.toEnv.cd memF B4 _ (fun j => polyW_length _ _ _ _ _ _)
    (fun j hj => by have := W4 j hj; simpa only [Nat.zero_add] using this) ?_ ?_ ?_
  · intro t ht
    have hq := polyAt_words E.toEnv.cd M1 _ _ (hP2 t ht)
    rw [t1Words_shift, show 167 + 320 * t + 64 = 231 + 320 * t by omega]
    exact wordsAt_frame _ _ _ _ hq (fun x h1 h2 => F4 x (Or.inr (by omega))
      (Or.inr (by rw [t1Words_length] at h2; omega)))
  · rw [readMem_congr memF M1 0x64c0 96 (fun i _ => F4 (0x64c0 + i) (Or.inr (by omega)) (Or.inr (by omega))),
      readMem_congr M1 M0 0x64c0 96 (fun i _ => hF2 (0x64c0 + i) (by unfold L6e.BUF L6e.LIM; omega)), ← hM0,
      vm1D44_tr, L6d.range_shift E.toEnv.cd 103 167 64 rfl]
  · intro j _
    rw [L6d.polyW_shift, hp]

/-- The memory at the head of the loop over t1 in `verify` (mode 1, ML-DSA-44, full mask). -/
def vm1F44 (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 s : Nat) : Nat → Nat :=
  writeMem (mstore (preM1F44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0x24ad318 s) 0x64c0 64) 0x64e0
    ((List.range 64).map fun i => (E.toEnv.cd (135 + i)).toNat)

theorem vm1F44_lt (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 s : Nat) (hmem : ∀ x, mem x < 256) :
    ∀ x, vm1F44 E mem v44 v65 v87 h44 h65 h87 s x < 256 := by
  unfold vm1F44
  refine Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ ?_) (range_toNat_lt _ _)
  unfold preM1F44
  refine Rec.mstore_lt _ _ _ (mstores_lt _ _ ?_)
  repeat (first | exact hmem | apply Rec.mstore_lt)

theorem vm1F44_tw (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 s : Nat) :
    ∀ j, j < 80 → wordAt (vm1F44 E mem v44 v65 v87 h44 h65 h87 s) (0x160 + 32 * j) = L6e.twWords.getD j 0 := by
  intro j hj
  unfold vm1F44
  rw [L6e.wordAt_frame (mstores _ twList) _ _ (fun y h1 h2 => by
    rw [Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega)]
    unfold preM1F44
    rw [Rec.mstore_out _ _ _ _ (by omega)]), tw_mstores _ j hj]

theorem vm1F44_tr (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 s : Nat) :
    readMem (vm1F44 E mem v44 v65 v87 h44 h65 h87 s) 0x64c0 96 =
      wbytes 64 ++ (List.range 64).map fun i => (E.toEnv.cd (135 + i)).toNat := by
  unfold vm1F44
  rw [show (96 : Nat) = 32 + 64 from rfl, readMem_add,
    readMem_disj _ 0x64e0 _ 0x64c0 32 (by left; decide), MLDSA.KS.Wire.mstore_wm,
    readMem_exact2 _ _ _ _ (wbytes_length _), readMem_exact2 _ _ _ _ (by simp)]

/-- The expanded key in memory at the end of the loop over A in `verify` (mode 1, ML-DSA-44, full mask). -/
theorem vkey44M1F (cd : Nat → UInt8) (memF : Nat → Nat) (hB : ∀ x, memF x < 256)
    (hA : ∀ j, j < 16 → WordsAt memF (0x1240 + 1056 * j) (polyWords (shift64 cd) (1415 + 736 * j)))
    (hT : ∀ t, t < 4 → WordsAt memF (0x5440 + 1056 * t) (t1Words (shift64 cd) (135 + 320 * t)))
    (hR : readMem memF 0x64c0 96 = wbytes 64 ++ (List.range 64).map fun i => (shift64 cd (71 + i)).toNat) :
    readMem memF 0x1240 0x52e0 = (serialize (key44M1F (shift64 cd))).map UInt8.toNat := by
  rw [ser44M1F, show (0x52e0 : Nat) = 1056 * 16 + (1056 * 4 + 96) from rfl, readMem_add, readMem_add,
    readMem_polys memF hB (fun j => polyWords (shift64 cd) (1415 + 736 * j)) (fun j => polyWords_length _ _) 16 0x1240 hA,
    show 0x1240 + 1056 * 16 = 0x5440 from rfl,
    readMem_polys memF hB (fun t => t1Words (shift64 cd) (135 + 320 * t)) (fun t => t1Words_length _ _) 4 0x5440 hT,
    show 0x5440 + 1056 * 4 = 0x64c0 from rfl, hR]

/-- **verify, ML-DSA-44 wire keys of mode 1 with a full mask, from pc 0 to KECCAK256.** -/
theorem vrun44M1F (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall E wire digest sig) (hlen : wire.length = 13123)
    (hs : sig.length < 2^32)
    (hmode : (E.toEnv.cd 132).toNat = 0x41) (hmask : mask44 (shift64 E.toEnv.cd) = 0xffff) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) :
    ∃ M rds' buf', readMem M 0x1240 0x52e0 = (serialize (key44M1F (shift64 E.toEnv.cd))).map UInt8.toNat ∧
      Run E ⟨0, S, mem, rds⟩ buf ⟨1340, 0x1240 :: 0x52e0 :: ceil32 sig.length :: 164 ::
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: v44 :: 0x1240 :: 0 :: 32 :: 0x52e0 ::
        0x24ad318 :: S, frameMem M 0x1240 0x52e0 sig.length (cdword E.toEnv.cd 36)
        ((List.range sig.length).map fun i => (E.toEnv.cd (164 + ceil32 wire.length + i)).toNat), rds'⟩ buf' := by
  obtain ⟨c0, c4, c68, c100, cS, csz⟩ := L6d.vcdN E wire digest sig D (by omega) hs
  generalize hn : wire.length = n at *
  generalize hsl : sig.length = s at *
  have hcn := ceil32_le n
  have hcs := ceil32_le s
  have w100 : wadd 4 96 = 100 := by decide +kernel
  have wS : wadd 4 (128 + ceil32 n) = 132 + ceil32 n := by rw [wadd_of_lt 4 (128 + ceil32 n) (by omega)]; omega
  have hv160 : (wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = v44 := by
    rw [wand160 _ C.v44Lt]; exact Nat.mod_eq_of_lt (by have := C.v44Lt; omega)
  have s0 := wVer44_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide)
    D.value
    (by rw [csz, wadd_neg (164 + ceil32 n + ceil32 s) 4 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc (by decide) (by omega) (by omega),
      wslt_small' (164 + ceil32 n + ceil32 s - 4) 96 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w100, show wadd 100 31 = 131 by decide +kernel, csz,
      wslt_small' 131 (164 + ceil32 n + ceil32 s) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100, csz, wadd_of_lt 100 n (by omega), wadd_of_lt (100 + n) 32 (by omega)];
        (repeat' split) <;> omega)
    (by rw [c68]; (repeat' split) <;> omega)
    (by rw [c68, wS, wadd_of_lt _ 31 (by omega), csz,
      wslt_small' (132 + ceil32 n + 31) (164 + ceil32 n + ceil32 s) (by omega) (by omega)]; (repeat' split) <;> omega)
    (by rw [c68, wS, cS]; (repeat' split) <;> omega)
    (by rw [c68, wS, cS, csz, wadd_of_lt (132 + ceil32 n) s (by omega),
      wadd_of_lt (132 + ceil32 n + s) 32 (by omega)]; (repeat' split) <;> omega)
  rw [c4, w100, c100, c68, wS, cS, c0, show wadd 100 32 = 132 by decide +kernel,
    wadd_of_lt (132 + ceil32 n) 32 (by omega), show 132 + ceil32 n + 32 = 164 + ceil32 n by omega] at s0
  have hmk := L6d.vmask44 E.toEnv.cd
  have s1 := wM1F44' E v44 v65 v87 h44 h65 h87 C 132 n 0x24ad318 s 0x43c
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c
    (164 :: (164 + ceil32 n) :: 0 :: 32 :: s :: 0x24ad318 :: S) (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode,
      if_neg (show ¬ n = 0 by omega)]; decide +kernel)
    (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode]; decide +kernel)
    (by rw [hmk, hmask])
    (by rw [hv160, if_neg hv]; decide +kernel)
    (by rw [wadd_of_lt 132 n (by omega), hlen]; decide +kernel)
  rw [show wadd (wadd 1 (wadd 132 2)) 64 = 199 by decide +kernel, show wadd 1 (wadd 132 2) = 135 by decide +kernel,
    hv160] at s1
  generalize hHm : (wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = hm at s1
  have hhm : hm < 2^256 := by rw [← hHm]; exact Nat.mod_lt _ (by decide)
  have hvm : v44 < 2^256 := by have := C.v44Lt; omega
  change Run E _ buf ⟨6932, _, vm1F44 E mem v44 v65 v87 h44 h65 h87 s, rds⟩ buf at s1
  generalize hM0 : vm1F44 E mem v44 v65 v87 h44 h65 h87 s = M0 at s1
  have hM0b : ∀ x, M0 x < 256 := by rw [← hM0]; exact vm1F44_lt E mem v44 v65 v87 h44 h65 h87 s hmem
  have hM0tw := vm1F44_tw E mem v44 v65 v87 h44 h65 h87 s
  rw [hM0] at hM0tw
  obtain ⟨M1, r2, hP2, hF2, hB2⟩ := nttLoopB C 1 4 4 [hm, 132, n, 23, 0x43c, v44, 0x52e0, 0x1240]
    (0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: 164 :: (164 + ceil32 n) :: 0 :: 32 :: s ::
      0x24ad318 :: S) rds buf (by decide) (by decide) (by decide) rfl
    (by
      intro w hw
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hw
      rcases hw with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega)
    4 0 0x5440 199 M0 rfl (by decide) (by decide) (by unfold L6e.LIM; decide) hM0tw hM0b
  have s3 := wM1Exit E v44 v65 v87 h44 h65 h87 C 0x140 (0x5440 + 1056 * 4) 4 1 4 (199 + 320 * 4) 0xb60 4 hm 132 n 23
    0x43c v44 0x52e0 0x1240 (0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: 164 ::
      (164 + ceil32 n) :: 0 :: 32 :: s :: 0x24ad318 :: S) M1 rds buf (by decide)
  simp only [Nat.reduceMul, Nat.reduceAdd] at r2 s3
  have s4 := a_loop E v44 v65 v87 h44 h65 h87 C 23 4 0xb60 4 hm 132 n 0x43c v44 0x52e0 0x1240
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c 16
    (164 :: (164 + ceil32 n) :: 0 :: 32 :: s :: 0x24ad318 :: S) rds buf (by decide +kernel)
    (by
      intro f hf
      rw [show wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 240 by
        decide +kernel, hmk, hmask]
      revert f; decide)
    16 0 0x1240 1479 M1 (by decide) (by decide) (by decide) (by decide)
  simp only [Nat.reduceMul, Nat.reduceAdd] at s4
  obtain ⟨B4, F4, W4⟩ := polysMem_props E.toEnv.cd 16 0x1240 1479 M1 hB2
  have s5 := wVExit E v44 v65 v87 h44 h65 h87 C 23 4 (0x1240 + 1056 * 16) 0xb60 4 hm (0 + 16) 132 n
    13255 v44 0x52e0 0x1240 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c
    164 (164 + ceil32 n) 0 32 s 0x24ad318 S (polysMem E.toEnv.cd M1 0x1240 1479 16) rds buf (by decide +kernel)
    (by rw [wadd_of_lt 132 n (by omega), hlen]; decide +kernel)
  simp only [Nat.reduceMul, Nat.reduceAdd] at s5
  have hframe : ∀ M, wVExit_mem E M 0x52e0 0x1240 (164 + ceil32 n) 0 32 s = frameMem M 0x1240 0x52e0 s
      (cdword E.toEnv.cd 36) ((List.range s).map fun i => (E.toEnv.cd (164 + ceil32 n + i)).toNat) := by
    intro M
    unfold wVExit_mem frameMem
    rw [wadd_neg 0x1240 160 _ (by decide) (by decide) (by decide), wadd_neg 0x1240 128 _ (by decide) (by decide) (by decide),
      wadd_neg 0x1240 96 _ (by decide) (by decide) (by decide), wadd_neg 0x1240 64 _ (by decide) (by decide) (by decide),
      wadd_neg 0x1240 32 _ (by decide) (by decide) (by decide), show wadd 128 0x52e0 = 128 + 0x52e0 by decide +kernel,
      show wadd 0x1240 0x52e0 = 0x1240 + 0x52e0 by decide +kernel, pad_eq s (by omega),
      wadd_of_lt (0x1240 + 0x52e0) (ceil32 s) (by omega),
      wadd_of_lt (0x1240 + 0x52e0) 32 (by decide)]
  rw [hframe, pad_eq s (by omega)] at s5
  refine ⟨polysMem E.toEnv.cd M1 0x1240 1479 16, rds, buf, ?_,
    run_trans s0 (run_trans s1 (run_trans r2 (run_trans s3 (run_trans s4 s5))))⟩
  refine vkey44M1F E.toEnv.cd _ B4 (fun j hj => by
    rw [L6d.polyWords_shift, show 1415 + 736 * j + 64 = 1479 + 736 * j by omega]; exact W4 j hj) ?_ ?_
  · intro t ht
    have hq := polyAt_words E.toEnv.cd M1 _ _ (hP2 t ht)
    rw [t1Words_shift, show 135 + 320 * t + 64 = 199 + 320 * t by omega]
    exact wordsAt_frame _ _ _ _ hq (fun x h1 h2 => F4 x (Or.inr (by omega)))
  · rw [readMem_congr _ M1 0x64c0 96 (fun i _ => F4 (0x64c0 + i) (Or.inr (by omega))),
      readMem_congr M1 M0 0x64c0 96 (fun i _ => hF2 (0x64c0 + i) (by unfold L6e.BUF L6e.LIM; omega)), ← hM0,
      vm1F44_tr, L6d.range_shift E.toEnv.cd 71 135 64 rfl]

end L6f
