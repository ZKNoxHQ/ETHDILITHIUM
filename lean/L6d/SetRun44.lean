/- SPDX-License-Identifier: MIT
   L6d: `setKey(bytes)` of the wire front end on ML-DSA-44 wire keys of mode 0 (`function setKey(bytes calldata
   key) external view returns (bytes memory) { _expand(key, ...); return key; }`): the run from pc 0 to
   RETURN for keys with derived polynomials (`setRun44D`) and explicit keys (`setRun44E`), from L6b's pieces
   (`wSet44_0`, `wSetExit`), L6c's (`wDerS44'`, `mixed_loop`) and L6's (`wExpS44`, `t1_loop`, `a_loop`). -/
import L6d.SetRet
import L6d.VFront44
import MLDSA.KS.Wire.RejModel

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L6d
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-- The canonical calldata of `setKey(bytes)` (selector 0x218ebfa3) on a wire key. -/
structure SetCall (E : Env3) (wire : Bytes) : Prop where
  sel : ∀ i, i < 4 → (E.toEnv.cd i).toNat = ([0x21, 0x8e, 0xbf, 0xa3] : List Nat).getD i 0
  off : ∀ i, i < 32 → (E.toEnv.cd (4 + i)).toNat = (wbytes 32).getD i 0
  len : ∀ i, i < 32 → (E.toEnv.cd (36 + i)).toNat = (wbytes wire.length).getD i 0
  body : ∀ i, i < wire.length → E.toEnv.cd (68 + i) = wire.getD i 0
  size : E.cdsize = 68 + ceil32 wire.length
  value : E.callvalue = 0

theorem cd_selS (cd : Nat → UInt8) (h : ∀ i, i < 4 → (cd i).toNat = ([0x21, 0x8e, 0xbf, 0xa3] : List Nat).getD i 0) :
    wshr 224 (cdword cd 0) = 0x218ebfa3 := by
  have hl := wordN_lt 28 (fun x => (cd x).toNat) 4 (fun i _ => (cd _).toNat_lt)
  have e4 : wordN 4 (fun x => (cd x).toNat) 0 = 0x218ebfa3 := by
    rw [wordN_succ, wordN_succ, wordN_succ, wordN_succ]
    simp only [wordN, List.range_zero, List.foldl_nil, Nat.zero_add]
    rw [h 0 (by decide), h 1 (by decide), h 2 (by decide), h 3 (by decide)]
    decide
  unfold wshr
  rw [if_pos (by decide), cdword_eq, show (32:Nat) = 4 + 28 from rfl, wordN_add, e4]
  simp only [Nat.zero_add, Nat.reducePow] at *
  omega

/-- The calldata facts of `setKey` for a wire key of n bytes. -/
theorem scdN (E : Env3) (wire : Bytes) (D : SetCall E wire) (hn : wire.length < 2^32) :
    wshr 224 (cdword E.toEnv.cd 0) = 0x218ebfa3 ∧ cdword E.toEnv.cd 4 = 32 ∧
      cdword E.toEnv.cd 36 = wire.length ∧ E.cdsize = 68 + ceil32 wire.length :=
  ⟨cd_selS _ D.sel, cdword_of _ _ _ (by decide) D.off, cdword_of _ _ _ (by omega) D.len, D.size⟩

/-- The entry of `setKey`: dispatch and ABI decoding, up to `_expand` (pc 4625). -/
theorem setEntry (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (D : SetCall E wire)
    (hn : wire.length < 2^32) :
    Run E ⟨0, S, mem, rds⟩ buf ⟨4625, 68 :: wire.length :: 0x218ebfa3 :: wire.length :: 699 :: 68 :: wire.length ::
      0x218ebfa3 :: S, mstore mem 64 128, rds⟩ buf := by
  obtain ⟨c0, c4, c36, csz⟩ := scdN E wire D hn
  generalize wire.length = n at *
  have hcn := ceil32_le n
  have w36 : wadd 4 32 = 36 := by decide +kernel
  have s0 := wSet44_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide) (by rw [c0]; decide) D.value
    (by rw [csz, wadd_neg (68 + ceil32 n) 4 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc (by decide)
      (by omega) (by omega), wslt_small' (68 + ceil32 n - 4) 32 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w36, show wadd 36 31 = 67 by decide +kernel, csz,
      wslt_small' 67 (68 + ceil32 n) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w36, c36]; (repeat' split) <;> omega)
    (by rw [c4, w36, c36, csz, wadd_of_lt 36 n (by omega), wadd_of_lt (36 + n) 32 (by omega)]; (repeat' split) <;> omega)
  rw [c4, w36, c36, c0, show wadd 36 32 = 68 by decide +kernel] at s0
  exact s0

/-- The end of `setKey` after the loop over A (pc 5511): the ABI encoding of the key. -/
theorem setEnd (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (y0 y1 y2 y3 y4 y5 y6 y9 y10 y11 y12 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (n F : Nat) (hn : n < 2^32) (hsz : 68 + n ≤ E.cdsize) (hF : wordAt mem 64 = F) (hF1 : 96 ≤ F) (hF2 : F < 2^40)
    (h6 : ¬ y6 < wmul y4 y1) (h9 : y9 = 68 + n) :
    RunEnd E ⟨5511, y0 :: y1 :: y2 :: y3 :: y4 :: y5 :: y6 :: 68 :: n :: y9 :: 699 :: y10 :: y11 :: y12 :: 68 :: n ::
      0x218ebfa3 :: S, mem, rds⟩ buf (.ret (abiBytes ((List.range n).map fun i => (E.toEnv.cd (68 + i)).toNat))) := by
  have hc := ceil32_le n
  have r := wSetExit E v44 v65 v87 h44 h65 h87 C y0 y1 y2 y3 y4 y5 y6 68 n y9 y10 y11 y12 68 n 0x218ebfa3 S mem rds buf
    (by rw [if_neg h6]) (by rw [wadd_of_lt 68 n (by omega), h9]; exact Nat.xor_self _)
    (by rw [if_neg (by omega)])
    (by rw [hF, pad_eq n (by omega), wadd_of_lt (ceil32 n) 32 (by omega), pad_eq _ (by omega), ceil32_ceil,
      wadd_of_lt F (ceil32 n + 32) (by omega), if_neg (by omega), if_neg (by omega)]; decide)
    (by rw [wadd_of_lt 68 n (by omega), if_neg (by omega)])
  rw [setExit_ret E mem F 68 n hF hF1 (by omega)] at r
  exact r

/-- The header of a wire key in the calldata of `setKey` (or `expandKey`): at 68. -/
theorem set_bytes (E : Env3) (wire : Bytes) (D : SetCall E wire) (m : Nat) (hm : m ≤ wire.length) :
    cdBytes E.toEnv.cd 68 m = wire.take m := by
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  have e : cdBytes E.toEnv.cd 68 m = (cdBytes E.toEnv.cd 68 wire.length).take m := by
    rw [show wire.length = m + (wire.length - m) by omega, cdBytes_add, List.take_left' (Wire.cdBytes_length _ _ _)]
  rw [e, hw]

/-! ### ML-DSA-44 -/

/-- **setKey, ML-DSA-44, mode 0, a mask with a clear bit: the run from pc 0 to RETURN.** -/
theorem setRun44D (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (D : SetCall E wire)
    (hn1 : 3043 ≤ wire.length) (hn2 : wire.length < 2^32)
    (hmode : (E.toEnv.cd 68).toNat = 0x40) (hmask : mask44 E.toEnv.cd ≠ 0xffff)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (hcnt : ∀ j, j < 16 → mbit (mask44 E.toEnv.cd) j = false → (E.toEnv.cd (P44 E.toEnv.cd j)).toNat ≠ 0)
    (hend : P44 E.toEnv.cd 16 = 68 + wire.length) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (abiBytes (wire.map UInt8.toNat))) := by
  have hsz := D.size
  have s0 := setEntry E v44 v65 v87 h44 h65 h87 C S mem rds buf wire D hn2
  generalize hn : wire.length = n at *
  have hcn := ceil32_le n
  have hmk : wshr 240 (wshl 8 (cdword E.toEnv.cd 68)) = mask44 E.toEnv.cd := cdword_mask2 _ _
  have s1 := wDerS44' E v44 v65 v87 h44 h65 h87 C 68 n 0x218ebfa3 n 699 68 (n :: 0x218ebfa3 :: S) (mstore mem 64 128) rds buf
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
  generalize hMp : pre44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0x218ebfa3 n = Mp at s1
  generalize hTR : ((List.range 64).map fun i => (E.toEnv.cd (103 + i)).toNat) = TR at s1
  have hF0 : wordAt Mp 64 = 0x5b00 := by
    rw [← hMp]; unfold pre44; rw [rd_same, if_neg (by decide)]
    unfold wmul; rw [Nat.zero_mul, Nat.zero_mod]; decide +kernel
  have hMp : ∀ x, Mp x < 256 := by
    rw [← hMp]; unfold pre44
    repeat (first | exact hmem | apply Rec.mstore_lt)
  have s2 := t1_loop E v44 v65 v87 h44 h65 h87 C 0x5aa0 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 n 23 699 ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 68 (n :: 0x218ebfa3 :: S)
    rds buf (by decide) 4 0x4a20 167 (writeMem (mstore (tplMemRaw Mp E.toEnv.cd E.cdsize 71) 0x5aa0 64) 0x5ac0 TR)
    (by decide) (by decide)
  have s3 := wT1Exit E v44 v65 v87 h44 h65 h87 C 0x5aa0 0x5aa0 4 (167 + 736 * 4) 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 n 23 699 ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820
    68 (n :: 0x218ebfa3 :: S) (polysMem E.toEnv.cd (writeMem (mstore (tplMemRaw Mp E.toEnv.cd E.cdsize 71) 0x5aa0 64) 0x5ac0 TR)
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
  have hF1 : wordAt M1 64 = 0x5b00 := by
    rw [← hM1, wordAt_wm_out _ _ _ _ (by left; decide), wordAt_wm_out _ _ _ _ (by left; decide),
      rd_ne _ _ _ _ (by omega), tplMemRaw_eq, ← hF0]
    exact Rec.wordAt_congr _ _ _ (fun j hj => tplMem_out _ _ _ _ _ (by omega))
  have hbit := mask_bit44 E.toEnv.cd
  have s4 := mixed_loop E v44 v65 v87 h44 h65 h87 C 23 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 n 699 ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 68 16 (n :: 0x218ebfa3 :: S)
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
  have hFF : wordAt memF 64 = 0x5b00 := by
    rw [← hF1]; exact Rec.wordAt_congr _ _ _ (fun j hj => F4 _ (Or.inl (by omega)) (Or.inl (by omega)))
  have s5 := setEnd E v44 v65 v87 h44 h65 h87 C 23 4 (0x820 + 1056 * 16) 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
    (0 + 16) (ptrAt E.toEnv.cd (T44 E.toEnv.cd) 4 (mbit (mask44 E.toEnv.cd)) 0 3111 16)
    ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 S memF rdsF bufF n 0x5b00 hn2
    (by rw [hsz]; omega) hFF (by decide) (by decide) (by decide +kernel) hend
  have hcs := cdBytes_sig _ 68 wire D.body
  rw [hn] at hcs
  rw [hcs] at s5
  exact run_end s0 (run_end s1 (run_end s2 (run_end s3 (run_end r4 s5))))

/-- **setKey, ML-DSA-44, mode 0, every polynomial of Â explicit: the run from pc 0 to RETURN.** -/
theorem setRun44E (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (D : SetCall E wire)
    (hlen : wire.length = 14787)
    (hmode : (E.toEnv.cd 68).toNat = 0x40) (hmask : mask44 E.toEnv.cd = 0xffff)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (abiBytes (wire.map UInt8.toNat))) := by
  have hsz := D.size
  have s0 := setEntry E v44 v65 v87 h44 h65 h87 C S mem rds buf wire D (by omega)
  generalize hn : wire.length = n at *
  have hmk : wshr 240 (wshl 8 (cdword E.toEnv.cd 68)) = mask44 E.toEnv.cd := cdword_mask2 _ _
  have s1 := wExpS44 E v44 v65 v87 h44 h65 h87 C 68 n 0x218ebfa3 n 699 68 (n :: 0x218ebfa3 :: S) (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode,
      if_neg (show ¬ n = 0 by omega)]; decide +kernel)
    (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode]; decide +kernel)
    (by rw [hmk, hmask])
    (by rw [show wand v44 0xffffffffffffffffffffffffffffffffffffffff % 2^256 = wand v44 0xffffffffffffffffffffffffffffffffffffffff from Nat.mod_eq_of_lt (by unfold wand; exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)), if_neg hv]; decide +kernel)
    (by rw [wadd_of_lt 68 n (by omega), hlen]; decide +kernel)
  rw [show wadd (wadd 1 (wadd 68 2)) 64 = 135 by decide +kernel, show wadd 1 (wadd 68 2) = 71 by decide +kernel] at s1
  change Run E _ buf ⟨6868, _, writeMem (mstore (pre44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0x218ebfa3 n) 0x5aa0 64)
    0x5ac0 ((List.range 64).map fun i => (E.toEnv.cd (71 + i)).toNat), rds⟩ buf at s1
  generalize hM0 : writeMem (mstore (pre44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0x218ebfa3 n) 0x5aa0 64) 0x5ac0
    ((List.range 64).map fun i => (E.toEnv.cd (71 + i)).toNat) = M0 at s1
  have hF0 : wordAt M0 64 = 0x5b00 := by
    rw [← hM0, wordAt_wm_out _ _ _ _ (by left; decide), rd_ne _ _ _ _ (by omega)]
    unfold pre44; rw [rd_same, if_neg (by decide)]
    unfold wmul; rw [Nat.zero_mul, Nat.zero_mod]; decide +kernel
  have s2 := t1_loop E v44 v65 v87 h44 h65 h87 C 0x5aa0 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 n 23 699 ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 68 (n :: 0x218ebfa3 :: S)
    rds buf (by decide) 4 0x4a20 135 M0 (by decide) (by decide)
  have s3 := wT1Exit E v44 v65 v87 h44 h65 h87 C 0x5aa0 0x5aa0 4 (135 + 736 * 4) 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 68 n 23 699 ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820
    68 (n :: 0x218ebfa3 :: S) (polysMem E.toEnv.cd M0 0x4a20 135 4) rds buf (by decide)
  have s4 := a_loop E v44 v65 v87 h44 h65 h87 C 23 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
    68 n 699 ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 68 16 (n :: 0x218ebfa3 :: S) rds buf
    (by decide +kernel)
    (by
      intro f hf
      rw [show wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 240 by
        decide +kernel, hmk, hmask]
      revert f; decide)
    16 0 0x820 (135 + 736 * 4) (polysMem E.toEnv.cd M0 0x4a20 135 4) (by decide) (by decide) (by decide) (by decide)
  have hFF : wordAt (polysMem E.toEnv.cd (polysMem E.toEnv.cd M0 0x4a20 135 4) 0x820 (135 + 736 * 4) 16) 64 = 0x5b00 := by
    rw [polysMem_eq, polysMem_eq, wordAt_wm_out _ _ _ _ (by left; decide), wordAt_wm_out _ _ _ _ (by left; decide), hF0]
  have s5 := setEnd E v44 v65 v87 h44 h65 h87 C 23 4 (0x820 + 1056 * 16) 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
    (0 + 16) (135 + 736 * 4 + 736 * 16)
    ((wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 0x52e0 0x820 S _ rds buf n 0x5b00 (by omega)
    (by rw [hsz]; have := ceil32_le n; omega) hFF (by decide) (by decide) (by decide +kernel) (by omega)
  have hcs := cdBytes_sig _ 68 wire D.body
  rw [hn] at hcs
  rw [hcs] at s5
  exact run_end s0 (run_end s1 (run_end s2 (run_end s3 (run_end s4 s5))))

theorem sshape44 (E : Env3) (wire : Bytes) (D : SetCall E wire) (mask : Nat) (hn1 : 3 ≤ wire.length)
    (hhead : wire.take 3 = Wire.headerBytes .l44 false mask) (hm : mask < 2^16) :
    (E.toEnv.cd 68).toNat = 0x40 ∧ mask44 E.toEnv.cd = mask := by
  have h3 := set_bytes E wire D 3 hn1
  rw [hhead] at h3
  have h0 : (E.toEnv.cd 68).toNat = 0x40 := by
    have hb : Wire.cdBytes E.toEnv.cd 68 3 = E.toEnv.cd 68 :: Wire.cdBytes E.toEnv.cd 69 2 := L6c.cdBytes_cons _ 68 2
    rw [hb] at h3
    unfold Wire.headerBytes at h3
    simp only [List.singleton_append] at h3
    rw [(List.cons.inj h3).1]
    rfl
  refine ⟨h0, ?_⟩
  have hh := header44 E.toEnv.cd h0
  rw [h3] at hh
  exact headerBytes_inj .l44 _ _ (Nat.lt_of_lt_of_le (mask44_lt _) (by decide)) (Nat.lt_of_lt_of_le hm (by decide)) hh.symm

/-- **setKey on every ML-DSA-44 wire key of mode 0 that the model decodes.** On the pinned bytecode, a call
    `setKey(wire)` (canonical ABI, `SetCall`) with a wire key of mode 0 and level 44 (header `mask`, any
    mask) of at least 3043 bytes, that `Wire.decode (fips x y)` accepts (x ≥ 255), returns `wire` itself
    (its ABI encoding), when the helper of the level answers Keccak-f[1600] (`hperm`), memory holds bytes
    and the calldata is zero past its end. -/
theorem setKey44_model (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (hx : 255 ≤ x) (wire : Bytes)
    (D : SetCall E wire) (mask : Nat) (hn1 : 3043 ≤ wire.length)
    (hhead : wire.take 3 = Wire.headerBytes .l44 false mask) (hm : mask < 2^16)
    (hdec : ∃ p key, Wire.decode (fips x y) wire = .ok (p, key))
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (abiBytes (wire.map UInt8.toNat))) := by
  obtain ⟨h0, hmk⟩ := sshape44 E wire D mask (by omega) hhead hm
  obtain ⟨p, key, hd⟩ := hdec
  by_cases hfull : mask = 2^16 - 1
  · have hl := MLDSA.Wire.decode_explicit_length (fips x y) .l44 wire (by rw [show 1 + (Level.l44.k * Level.l44.l + 7) / 8 = 3 from rfl, hhead, hfull]; rfl) _ hd
    exact setRun44E E v44 v65 v87 h44 h65 h87 C S mem rds buf wire D hl h0 (by rw [hmk, hfull]) hv
  · have hmask : mask44 E.toEnv.cd ≠ 0xffff := by rw [hmk]; omega
    have hw := cdBytes_wire E.toEnv.cd wire D.body
    rw [← hw] at hd
    obtain ⟨hcnt, hend⟩ := decode44_inv x y hx E.toEnv.cd wire.length h0 hmask hn1 p key hd
    have hn2 : wire.length < 2^32 := by
      have := ptrAt_le E.toEnv.cd (T44 E.toEnv.cd) 4 (mbit (mask44 E.toEnv.cd)) 16 0 3111
      unfold P44 at hend; omega
    exact setRun44D E v44 v65 v87 h44 h65 h87 C S mem rds buf wire D hn1 hn2 h0 hmask hv hmem hz hperm hcnt hend

/-- **setKey on the wire key of a FIPS 204 public key, ML-DSA-44, every valid transport of mode 0.** -/
theorem setKey44_fips (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (hx : 255 ≤ x)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (plan : Wire.Plan) (hT : plan.fipsT1 = false) (hpv : plan.Valid .l44 (fips x y) (pk.take 32))
    (D : SetCall E (Wire.encode .l44 (fips x y) pk key plan))
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (abiBytes ((Wire.encode .l44 (fips x y) pk key plan).map UInt8.toNat))) := by
  have htr := (expanded_layout .l44 (fips x y) pk key (fips_length x y 64 pk) hk).digest
  have hhead := encode_take .l44 (fips x y) pk key plan 3 rfl
  rw [hT] at hhead
  have hdec := Wire.decode_encode .l44 (fips x y) pk key plan hpk hk (fips_length x y 64 pk) hpv
  have hn1 : 3043 ≤ (Wire.encode .l44 (fips x y) pk key plan).length := by
    by_cases hfull : Wire.maskOf 16 plan.blocks = 2^16 - 1
    · rw [encode_full .l44 (fips x y) pk key plan hT hfull, (encode44_shape (fips x y) pk key hk (fips_length x y 64 pk)).1]
      decide
    · have := encode_length_ge .l44 (fips x y) pk key plan hT hfull (by rw [hpk]; decide) htr
      exact Nat.le_trans (by decide) this
  exact setKey44_model E v44 v65 v87 h44 h65 h87 C S mem rds buf x y hx _ D _ hn1 hhead (Wire.maskOf_lt _ _)
    ⟨_, _, hdec⟩ hv hmem hz hperm

end L6d
