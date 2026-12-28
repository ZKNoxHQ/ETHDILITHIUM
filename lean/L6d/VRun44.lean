/- SPDX-License-Identifier: MIT
   L6d: `verify(bytes,bytes32,bytes)` of the wire front end on ML-DSA-44 wire keys of mode 0 whose mask has
   a clear bit (derived polynomials of Â through the SHAKE helper), with a key of any length: the run from
   pc 0 to KECCAK256 (`vrun44D`). The calldata offsets of the key, the signature and the frame are symbolic
   in the length of the key (L6b's `vrun44` is fixed at 14787 bytes). The pieces are L6b's (`wVer44_0`,
   `wVExit`) and L6c's (`wDerS44'`, `t1_loop`, `wT1Exit`, `mixed_loop`), all generic in their stack. -/
import L6d.Shift

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L6d
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-- The calldata facts of `verify` for a wire key of n bytes and a signature of s bytes. -/
theorem vcdN (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (hn : wire.length < 2^32) (hs : sig.length < 2^32) :
    wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 ∧ cdword E.toEnv.cd 4 = 96 ∧
      cdword E.toEnv.cd 68 = 128 + ceil32 wire.length ∧ cdword E.toEnv.cd 100 = wire.length ∧
      cdword E.toEnv.cd (132 + ceil32 wire.length) = sig.length ∧
      E.cdsize = 164 + ceil32 wire.length + ceil32 sig.length := by
  have hc := ceil32_le wire.length
  refine ⟨cd_sel _ D.sel, cdword_of _ _ _ (by decide) D.off, cdword_of _ _ _ (by omega) D.soff,
    cdword_of _ _ _ (by omega) D.len, cdword_of _ _ _ (by omega) D.slen, D.size⟩

/-- The mask of the ML-DSA-44 key of `verify` in the calldata (bytes 133 and 134). -/
theorem vmask44 (cd : Nat → UInt8) : wshr 240 (wshl 8 (cdword cd 132)) = mask44 (shift64 cd) := by
  rw [show (132 : Nat) = 68 + 64 from rfl, ← cdword_shift]; exact cdword_mask2 _ 68

theorem T44_shift (cd : Nat → UInt8) : T44 (shift64 cd) = tplLanes (cdBytes cd 135 32) := by
  unfold T44; rw [cdBytes_shift]

/-- **verify, ML-DSA-44 wire keys of mode 0 with a clear bit in the mask, from pc 0 to KECCAK256.** The
    shape hypotheses (`hcnt`, `hend`) are those of L6c's `expandKey44_derived`, on the key as `verify`
    sees it (`shift64`). -/
theorem vrun44D (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall E wire digest sig) (hn1 : 3043 ≤ wire.length) (hn2 : wire.length < 2^32)
    (hs : sig.length < 2^32)
    (hmode : (E.toEnv.cd 132).toNat = 0x40) (hmask : mask44 (shift64 E.toEnv.cd) ≠ 0xffff) (hv : v44 ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (hcnt : ∀ j, j < 16 → mbit (mask44 (shift64 E.toEnv.cd)) j = false →
      ((shift64 E.toEnv.cd) (P44 (shift64 E.toEnv.cd) j)).toNat ≠ 0)
    (hend : P44 (shift64 E.toEnv.cd) 16 = 68 + wire.length) :
    ∃ M rds' buf', readMem M 0x820 0x52e0 = (serialize (key44D (shift64 E.toEnv.cd))).map UInt8.toNat ∧
      Run E ⟨0, S, mem, rds⟩ buf ⟨1340, 0x820 :: 0x52e0 :: ceil32 sig.length :: 164 ::
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: v44 :: 0x820 :: 0 :: 32 :: 0x52e0 ::
        0x24ad318 :: S, frameMem M 0x820 0x52e0 sig.length (cdword E.toEnv.cd 36)
        ((List.range sig.length).map fun i => (E.toEnv.cd (164 + ceil32 wire.length + i)).toNat), rds'⟩ buf' := by
  obtain ⟨c0, c4, c68, c100, cS, csz⟩ := vcdN E wire digest sig D hn2 hs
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
  have hmk := vmask44 E.toEnv.cd
  have s1 := wDerS44' E v44 v65 v87 h44 h65 h87 C 132 n 0x24ad318 s 0x43c
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c
    (164 :: (164 + ceil32 n) :: 0 :: 32 :: s :: 0x24ad318 :: S) (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode,
      if_neg (show ¬ n = 0 by omega)]; decide +kernel)
    (by rw [if_pos (show (0:Nat) < 32 by decide), cdword_byte0, hmode]; decide +kernel)
    (by rw [hv160, if_neg hv]; decide +kernel)
    (by rw [hmk]; exact xor_ne _ _ hmask)
    (by rw [hmk, if_neg (show ¬ (0xffff < mask44 (shift64 E.toEnv.cd)) by have := mask44_lt (shift64 E.toEnv.cd); omega),
      wadd_of_lt 132 n (by omega), show wadd (wadd 0xb80 (wadd (wadd 132 2) 33)) 64 = 3175 by decide +kernel,
      if_neg (show ¬ (132 + n < 3175) by omega)]; decide)
  rw [show wadd (wadd (wadd 132 2) 33) 64 = 231 by decide +kernel, show wadd 1 (wadd 132 2) = 135 by decide +kernel,
    show wadd (wadd 132 2) 33 = 167 by decide +kernel, hv160] at s1
  generalize hMp : pre44 E (mstore mem 64 128) v44 v65 v87 h44 h65 h87 0x24ad318 s = Mp at s1
  generalize hTR : ((List.range 64).map fun i => (E.toEnv.cd (167 + i)).toNat) = TR at s1
  have hTRl : TR.length = 64 := by rw [← hTR]; simp
  have hMp : ∀ x, Mp x < 256 := by
    rw [← hMp]; unfold pre44
    repeat (first | exact hmem | apply Rec.mstore_lt)
  have s2 := t1_loop E v44 v65 v87 h44 h65 h87 C 0x5aa0 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
    132 n 23 0x43c v44 0x52e0 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c
    (164 :: (164 + ceil32 n) :: 0 :: 32 :: s :: 0x24ad318 :: S)
    rds buf (by decide) 4 0x4a20 231 (writeMem (mstore (tplMemRaw Mp E.toEnv.cd E.cdsize 135) 0x5aa0 64) 0x5ac0 TR)
    (by decide) (by decide)
  have s3 := wT1Exit E v44 v65 v87 h44 h65 h87 C 0x5aa0 0x5aa0 4 (231 + 736 * 4) 320 4
    ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 132 n 23 0x43c v44 0x52e0 0x820
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c
    (164 :: (164 + ceil32 n) :: 0 :: 32 :: s :: 0x24ad318 :: S)
    (polysMem E.toEnv.cd (writeMem (mstore (tplMemRaw Mp E.toEnv.cd E.cdsize 135) 0x5aa0 64) 0x5ac0 TR)
      0x4a20 231 4) rds buf (by decide)
  generalize hM1 : polysMem E.toEnv.cd (writeMem (mstore (tplMemRaw Mp E.toEnv.cd E.cdsize 135) 0x5aa0 64) 0x5ac0 TR)
      0x4a20 231 4 = M1 at s2 s3
  rw [polysMem_eq] at hM1
  have hM1b : ∀ x, M1 x < 256 := by
    rw [← hM1]
    refine Rec.wm_lt _ _ _ (Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ ?_) (by rw [← hTR]; exact range_toNat_lt _ _))
      (polysBytes_lt _ _ _)
    rw [tplMemRaw_eq]; exact tplMem_lt _ _ _ _ hMp
  have hM1T : StAt M1 (320 + 800) (T44 (shift64 E.toEnv.cd)) := by
    have h0 := tpl_stAt Mp E.toEnv.cd E.cdsize 135 hz
    rw [← tplMemRaw_eq, ← T44_shift] at h0
    apply stAt_frame _ _ _ _ h0
    intro x h1 h2
    rw [← hM1, Q.wm_out _ _ _ _ (by left; omega), Q.wm_out _ _ _ _ (by left; omega), Rec.mstore_out _ _ _ _ (by omega)]
  have hbit : (fun g => decide ((wand (wshr g (wshr (wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd 132)))) 1) ≠ 0)) = mbit (mask44 (shift64 E.toEnv.cd)) := mask_bit E.toEnv.cd 132
  have hp : ∀ j, ptrAt E.toEnv.cd (T44 (shift64 E.toEnv.cd)) 4 (mbit (mask44 (shift64 E.toEnv.cd))) 0 3175 j =
      P44 (shift64 E.toEnv.cd) j + 64 := fun j =>
    (ptrAt_shift E.toEnv.cd (T44 (shift64 E.toEnv.cd)) 4 (mbit (mask44 (shift64 E.toEnv.cd))) j 0 3111).symm
  have s4 := mixed_loop E v44 v65 v87 h44 h65 h87 C 23 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
    132 n 0x43c v44 0x52e0 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c 16
    (164 :: (164 + ceil32 n) :: 0 :: 32 :: s :: 0x24ad318 :: S)
    (T44 (shift64 E.toEnv.cd)) hperm (fun i => tplLanes_lt _ i) (by decide +kernel) (by decide) (by decide)
    (fun f hf => ⟨by omega, by omega⟩) 16 0 0x820 3175 M1 rds buf (by omega) hM1b hM1T (by decide) (by decide)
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
  have s5 := wVExit E v44 v65 v87 h44 h65 h87 C 23 4 (0x820 + 1056 * 16) 320 4
    ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) (0 + 16) 132 n
    (P44 (shift64 E.toEnv.cd) 16 + 64) v44 0x52e0 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c
    164 (164 + ceil32 n) 0 32 s 0x24ad318 S memF rdsF bufF (by decide +kernel)
    (by rw [wadd_of_lt 132 n (by omega), hend, show 68 + n + 64 = 132 + n by omega]; exact Nat.xor_self _)
  have hframe : ∀ M, wVExit_mem E M 0x52e0 0x820 (164 + ceil32 n) 0 32 s = frameMem M 0x820 0x52e0 s (cdword E.toEnv.cd 36)
      ((List.range s).map fun i => (E.toEnv.cd (164 + ceil32 n + i)).toNat) := by
    intro M
    unfold wVExit_mem frameMem
    rw [wadd_neg 0x820 160 _ (by decide) (by decide) (by decide), wadd_neg 0x820 128 _ (by decide) (by decide) (by decide),
      wadd_neg 0x820 96 _ (by decide) (by decide) (by decide), wadd_neg 0x820 64 _ (by decide) (by decide) (by decide),
      wadd_neg 0x820 32 _ (by decide) (by decide) (by decide), show wadd 128 0x52e0 = 128 + 0x52e0 by decide +kernel,
      show wadd 0x820 0x52e0 = 0x820 + 0x52e0 by decide +kernel, pad_eq s (by omega),
      wadd_of_lt (0x820 + 0x52e0) (ceil32 s) (by omega),
      wadd_of_lt (0x820 + 0x52e0) 32 (by decide)]
  rw [hframe, pad_eq s (by omega)] at s5
  refine ⟨memF, rdsF, bufF, ?_, run_trans s0 (run_trans s1 (run_trans s2 (run_trans s3 (run_trans r4 s5))))⟩
  -- the expanded key in memory
  have hA : readMem memF 0x820 16896 = (List.range 16).flatMap fun j =>
      (polyW (shift64 E.toEnv.cd) (T44 (shift64 E.toEnv.cd)) 4 (mbit (mask44 (shift64 E.toEnv.cd))) j
        (P44 (shift64 E.toEnv.cd) j)).flatMap wbytes := by
    rw [show (16896 : Nat) = 1056 * 16 from rfl,
      readMem_polys memF B4 (fun j => polyW E.toEnv.cd (T44 (shift64 E.toEnv.cd)) 4 (mbit (mask44 (shift64 E.toEnv.cd))) j
        (P44 (shift64 E.toEnv.cd) j + 64)) (fun j => polyW_length _ _ _ _ _ _) 16 0x820
        (fun j hj => by have := W4 j hj; simpa only [Nat.zero_add, hp] using this)]
    apply MLDSA.FIPS204.flatMap_congr
    intro j _
    rw [polyW_shift]
  have hR : readMem memF 0x4a20 4320 = polysBytes E.toEnv.cd 231 4 ++ (wbytes 64 ++ TR) := by
    rw [readMem_congr memF M1 0x4a20 4320 (fun i _ => F4 (0x4a20 + i) (Or.inr (by omega)) (Or.inr (by omega))), ← hM1,
      show (4320 : Nat) = 4224 + (32 + 64) from rfl, readMem_add, readMem_add]
    simp only [Nat.reduceAdd]
    have hPB := polysBytes_length E.toEnv.cd 231 4
    rw [readMem_exact2 _ _ _ _ hPB,
      readMem_disj _ 0x4a20 (polysBytes E.toEnv.cd 231 4) 0x5aa0 32 (by right; rw [hPB]; decide),
      readMem_disj _ 0x4a20 (polysBytes E.toEnv.cd 231 4) 0x5ac0 64 (by right; rw [hPB]; decide),
      readMem_disj _ 0x5ac0 TR 0x5aa0 32 (by left; decide), MLDSA.KS.Wire.mstore_wm,
      readMem_exact2 _ _ _ _ (wbytes_length _), readMem_exact2 _ _ _ _ hTRl]
  rw [show (0x52e0 : Nat) = 16896 + 4320 from rfl, readMem_add, hA, hR, ser44D, polysBytes_shift, ← hTR,
    range_shift E.toEnv.cd 103 167 64 rfl]

end L6d
