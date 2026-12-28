/- SPDX-License-Identifier: MIT
   L6c: expandKey on an ML-DSA-44 wire key of mode 0 whose mask has a clear bit: the run from pc 0 to
   RETURN (`run44D`): entry, `_expand` up to the template (`wDerS44'`), the loop over t1, the loop over A
   with explicit and derived polynomials (`mixed_loop`), the end (`wAExit`). -/
import L6c.DerS44

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The mask of the ML-DSA-44 key at 68 in the calldata. -/
def mask44 (cd : Nat → UInt8) : Nat := (cd 69).toNat * 256 + (cd 70).toNat

/-- The template of rho of the key at 68. -/
def T44 (cd : Nat → UInt8) : Nat → Nat := tplLanes (Wire.cdBytes cd 71 32)

/-- The start of polynomial j of A in the calldata. -/
def P44 (cd : Nat → UInt8) (j : Nat) : Nat := ptrAt cd (T44 cd) 4 (mbit (mask44 cd)) 0 3111 j

theorem polysBytes_lt (cd : Nat → UInt8) (p m : Nat) : ∀ v ∈ polysBytes cd p m, v < 256 := by
  intro v hv
  unfold polysBytes at hv
  obtain ⟨i, _, hi⟩ := List.mem_flatMap.mp hv
  unfold spBytes at hi
  obtain ⟨b, _, rfl⟩ := List.mem_map.mp hi
  exact UInt8.toNat_lt _

theorem map_toNat_lt (L : List UInt8) : ∀ v ∈ L.map UInt8.toNat, v < 256 := by
  intro v hv
  obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv
  exact UInt8.toNat_lt _

theorem range_toNat_lt (f : Nat → UInt8) (n : Nat) : ∀ v ∈ (List.range n).map (fun i => (f i).toNat), v < 256 := by
  intro v hv
  obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv
  exact UInt8.toNat_lt _

theorem readMem_congr (M M' : Nat → Nat) (a n : Nat) (h : ∀ i, i < n → M (a + i) = M' (a + i)) :
    readMem M a n = readMem M' a n := by
  unfold readMem
  apply List.map_congr_left
  intro i hi
  exact h i (List.mem_range.mp hi)

theorem xor_ne (x y : Nat) (h : x ≠ y) : wxor x y ≠ 0 := by
  intro hx
  apply h
  apply Nat.eq_of_testBit_eq
  intro i
  have := congrArg (fun z => Nat.testBit z i) hx
  simp only [wxor, Nat.testBit_xor, Nat.zero_testBit] at this
  revert this
  cases x.testBit i <;> cases y.testBit i <;> simp

theorem mask44_lt (cd : Nat → UInt8) : mask44 cd < 2^16 := by
  unfold mask44; have := (cd 69).toNat_lt; have := (cd 70).toNat_lt; omega

theorem mask_bit44 (cd : Nat → UInt8) :
    (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword cd 68)))) 1) ≠ 0)) = mbit (mask44 cd) := mask_bit cd 68

theorem getD_append_left (L1 L2 : List Nat) (i : Nat) (h : i < L1.length) : (L1 ++ L2).getD i 0 = L1.getD i 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]

/-- **The run of expandKey, ML-DSA-44, mode 0, a mask with a clear bit.** -/
theorem run44D (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (n : Nat)
    (head : ∀ i, i < 68 → (E.toEnv.cd i).toNat = (expandHead n).getD i 0)
    (size : E.cdsize = 68 + 32 * ((n + 31) / 32)) (value : E.callvalue = 0)
    (hn1 : 3043 ≤ n) (hn2 : n < 2^32)
    (hmode : (E.toEnv.cd 68).toNat = 0x40) (hmask : mask44 E.toEnv.cd ≠ 0xffff)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (hcnt : ∀ j, j < 16 → mbit (mask44 E.toEnv.cd) j = false → (E.toEnv.cd (P44 E.toEnv.cd j)).toNat ≠ 0)
    (hend : P44 E.toEnv.cd 16 = 68 + n) :
    ∃ memF : Nat → Nat,
      RunEnd E ⟨0, S, mem, rds⟩ buf
        (.ret (readMem (wAExit_mem E memF 0x52e0 0x820)
          (wadd 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0) (wadd 64 0x52e0))) ∧
      (∀ j, j < 16 → WordsAt memF (0x820 + 1056 * j) (polyW E.toEnv.cd (T44 E.toEnv.cd) 4 (mbit (mask44 E.toEnv.cd)) j
        (P44 E.toEnv.cd j))) ∧
      (∀ x, memF x < 256) ∧
      readMem memF 0x4a20 4320 = polysBytes E.toEnv.cd 167 4 ++ (wbytes 64 ++
        (List.range 64).map fun i => (E.toEnv.cd (103 + i)).toNat) := by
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
  have hcs : 68 + n ≤ E.cdsize ∧ E.cdsize < 2^40 := by rw [size]; omega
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
  have s1 := wDerS44' E v44 v65 v87 h44 h65 h87 C 68 n 0xf7c01dce n 300 0xf7c01dce S (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode,
      if_neg (show ¬ n = 0 by omega)]; decide +kernel)
    (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode]; decide +kernel)
    (by rw [show wand v44 0xffffffffffffffffffffffffffffffffffffffff % 2^256 = wand v44 0xffffffffffffffffffffffffffffffffffffffff from Nat.mod_eq_of_lt (by unfold wand; exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)), if_neg hv]; decide +kernel)
    (by rw [hmk]; exact xor_ne _ _ hmask)
    (by rw [hmk, if_neg (show ¬ (0xffff < mask44 E.toEnv.cd) by have := mask44_lt E.toEnv.cd; omega),
      wadd_of_lt 68 n (by omega), show wadd (wadd 0xb80 (wadd (wadd 68 2) 33)) 64 = 3111 by decide +kernel,
      if_neg (show ¬ (68 + n < 3111) by omega)]; decide)
  rw [show wadd (wadd (wadd 68 2) 33) 64 = 167 by decide +kernel, show wadd 1 (wadd 68 2) = 71 by decide +kernel,
    show wadd (wadd 68 2) 33 = 103 by decide +kernel] at s1
  -- the memory after _expand: the template, the length word of tr, tr
  generalize hMp : pre44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0xf7c01dce n = Mp at s1
  generalize hTR : ((List.range 64).map fun i => (E.toEnv.cd (103 + i)).toNat) = TR at s1
  have hTRl : TR.length = 64 := by rw [← hTR]; simp
  have hMp : ∀ x, Mp x < 256 := by
    rw [← hMp]; unfold pre44
    repeat (first | exact hmem | apply Rec.mstore_lt)
  have s2 := t1_loop E v44 v65 v87 h44 h65 h87 C 0x5aa0 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 n 23 300 ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 0xf7c01dce S
    rds buf (by decide) 4 0x4a20 167 (writeMem (mstore (tplMemRaw Mp E.toEnv.cd E.cdsize 71) 0x5aa0 64) 0x5ac0 TR)
    (by decide) (by decide)
  have s3 := wT1Exit E v44 v65 v87 h44 h65 h87 C 0x5aa0 0x5aa0 4 (167 + 736 * 4) 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 n 23 300 ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820
    0xf7c01dce S (polysMem E.toEnv.cd (writeMem (mstore (tplMemRaw Mp E.toEnv.cd E.cdsize 71) 0x5aa0 64) 0x5ac0 TR)
      0x4a20 167 4) rds buf (by decide)
  generalize hM1 : polysMem E.toEnv.cd (writeMem (mstore (tplMemRaw Mp E.toEnv.cd E.cdsize 71) 0x5aa0 64) 0x5ac0 TR)
      0x4a20 167 4 = M1 at s2 s3
  rw [polysMem_eq] at hM1
  have hM1b : ∀ x, M1 x < 256 := by
    rw [← hM1]
    refine Rec.wm_lt _ _ _ (Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ ?_) (by rw [← hTR]; exact range_toNat_lt _ _))
      (polysBytes_lt _ _ _)
    rw [tplMemRaw_eq]; exact tplMem_lt _ _ _ _ hMp
  have hM1T : StAt M1 (320 + 800) (T44 E.toEnv.cd) := by
    have h0 := tpl_stAt Mp E.toEnv.cd E.cdsize 71 hz
    rw [← tplMemRaw_eq] at h0
    apply stAt_frame _ _ _ _ h0
    intro x h1 h2
    rw [← hM1, Q.wm_out _ _ _ _ (by left; omega), Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega)]
  have hbit := mask_bit44 E.toEnv.cd
  have s4 := mixed_loop E v44 v65 v87 h44 h65 h87 C 23 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 n 300 ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 0xf7c01dce 16 S
    (T44 E.toEnv.cd) hperm (fun i => tplLanes_lt _ i) (by decide +kernel) (by decide) (by decide)
    (fun f hf => ⟨by omega, by omega⟩) 16 0 0x820 3111 M1 rds buf (by omega) hM1b hM1T (by decide) (by decide)
  rw [hbit] at s4
  obtain ⟨memF, rdsF, bufF, r4, W4, B4, F4⟩ := s4 (by unfold P44 at hend; rw [hend]; omega)
    (fun j hj hz => hcnt j hj (by
      have := congrFun hbit (0 + j)
      rw [hz] at this
      simp only [ne_eq, not_true_eq_false, decide_false] at this
      rw [Nat.zero_add] at this
      exact this.symm))
  have s5 := wAExit E v44 v65 v87 h44 h65 h87 C 23 4 (0x820 + 1056 * 16) 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) (0 + 16) 68 n
    (P44 E.toEnv.cd 16) ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 0xf7c01dce S memF rdsF bufF (by decide +kernel)
    (by rw [wadd_of_lt 68 n (by omega), hend]; exact Nat.xor_self _)
  refine ⟨memF, run_end s0 (run_end s1 (run_end s2 (run_end s3 (run_end r4 s5)))), ?_, B4, ?_⟩
  · intro j hj
    have := W4 j hj
    simpa only [Nat.zero_add, P44] using this
  · rw [readMem_congr memF M1 0x4a20 4320 (fun i _ => F4 (0x4a20 + i) (Or.inr (by omega)) (Or.inr (by omega))), ← hM1,
      show (4320 : Nat) = 4224 + (32 + 64) from rfl, readMem_add, readMem_add]
    simp only [Nat.reduceAdd]
    have hPB := polysBytes_length E.toEnv.cd 167 4
    rw [readMem_exact2 _ _ _ _ hPB,
      readMem_disj _ 0x4a20 (polysBytes E.toEnv.cd 167 4) 0x5aa0 32 (by right; rw [hPB]; decide),
      readMem_disj _ 0x4a20 (polysBytes E.toEnv.cd 167 4) 0x5ac0 64 (by right; rw [hPB]; decide),
      readMem_disj _ 0x5ac0 TR 0x5aa0 32 (by left; decide), MLDSA.KS.Wire.mstore_wm,
      readMem_exact2 _ _ _ _ (wbytes_length _), readMem_exact2 _ _ _ _ hTRl]

end L6c
