/- SPDX-License-Identifier: MIT
   L16m: **µ on a transcript of exactly 800 bytes** in the host of DFS44G3 / DFS44G3C: from the end of the hint
   stage (48701) through the root size test (Evm5) and the host's own sponge (L16m/Sponge.lean) to the challenge
   stage (48910) (port of L5h `mu_run800_44`).

   * `mu_run800G`: the run, with the first 64 bytes of `shakeP keccakF` of the 800 bytes at 0x980 and the memory
     below the sponge state unchanged from L16d's `mv0`.
   * `hmem_transfer`: an `HMem` memory with µ replaced: any memory equal to it on [96, 0x3540) outside µ.
   * `hmem800`: the memory at the challenge stage on this path is an `HMem` with µ of the base model with context,
     for any helper whose first 64 bytes on an 800-byte input are those of `shakeP keccakF` (`Link800`). -/
import L16m.Sponge
import L16m.Host4

set_option autoImplicit false

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (StAt encState xorBlock xorBlock_lt rm_getD_lt shakeP absorb absorbM absorbM_congr absorbM_lt
  absorbN_mem getD_range_map bt_zero keccakF PermEnv SigAt rm_of_getD map_toNat_ofNat take_lt)
open L16d.H (HCode MARK hOf mmu mv0 muIn dd dh cdc)
open L16i (HelperCallM)

section
attribute [local irreducible] mstore writeMem readMem

theorem mv0_frame (E : Env3) (kof : Nat) (M : Nat → Nat) (x : Nat) (h1 : x < 0x920 ∨ 0x980 ≤ x)
    (h2 : x < 0x3560 ∨ 0x35a0 ≤ x) : mv0 E kof M x = M x := by
  simp only [mv0]
  memr

end

/-- **A transcript of 800 bytes**: from the end of the hint stage to the challenge stage through the sponge of
    the host. -/
theorem mu_run800G (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (PE : PermEnv E helper keccakF) (sg y2 : Nat) (S : List Nat) (M1 : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM1 : ∀ a, M1 a < 256) (hsz : xs (E.sload 0) = ksz) (htl : wordAt M1 0x3540 = 800)
    (hfp : wordAt M1 64 = 0x5da0) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    ∃ M2 rds2 buf2, Run5 E xs ⟨48701, 0x2cc0 :: sg :: helper :: y2 :: S, M1, rds⟩ buf
        ⟨48910, 0x2cc0 :: helper :: sg :: S, M2, rds2⟩ buf2 ∧
      (∀ a, M2 a < 256) ∧ readMem M2 0x980 64 = shakeP keccakF (readMem (mv0 E kof M1) 0x3560 800) 64 ∧
      (∀ x, (x < 64 ∨ 96 ≤ x) → (x < 0x980 ∨ 0x9c0 ≤ x) → x < 0x5da0 → M2 x = mv0 E kof M1 x) ∧
      wordAt M2 64 = 0x60c0 := by
  have hU : ∀ a, mv0 E kof M1 a < 256 := by
    have h0 : ∀ a, writeMem (mstore M1 0x920 (E.sload 0)) 0x940
        ((List.range 64).map fun i => E.extcode (E.sload 0) (kof + i)) a < 256 :=
      Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hM1) (MLDSA.KS.Host.map_lt _ _ (fun i => hx _))
    exact Rec.wm_lt _ _ _ h0 (Rec.rm_lt _ _ _ h0)
  have eU1 : wordAt (mv0 E kof M1) 0x3540 = 800 := by rw [L16d.H.mv0_len, htl]
  have eU2 : wordAt (mv0 E kof M1) 64 = 0x5da0 := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => mv0_frame E kof M1 _ (by omega) (by omega))
  have q1 := run5_of_run E xs (L16d.H.qMu0 E impl helper fw ksz kof C sg helper y2 S M1 rds buf)
  have q2 := run5_extsize E xs 48716 48717 rfl (E.sload 0)
    (ksz :: E.sload 0 :: sg :: helper :: 0x2cc0 :: S) M1 rds buf
    (byteAt E 48715 L16d.H.hH C.h 1 0x3b 48716 ⟨by decide, by decide⟩ rfl)
  have r0 := L16d.H.qSpInit E impl helper fw ksz kof C (xs (E.sload 0)) ksz (E.sload 0) sg helper S M1 rds buf
    (by rw [hsz]; exact L16d.H.wsub_self ksz (by have := C.kszLt; omega))
    (by show wsub (wordAt (mv0 E kof M1) 0x3540) 800 = 0; rw [eU1]; decide)
    (by
      show wor (if 0xffffffffffffffff < wadd (wordAt (mv0 E kof M1) 64) 800 then 1 else 0)
        (if wadd (wordAt (mv0 E kof M1) 64) 800 < wordAt (mv0 E kof M1) 64 then 1 else 0) = 0
      rw [eU2]; decide)
  have r0' : Run E ⟨48717, xs (E.sload 0) :: ksz :: E.sload 0 :: sg :: helper :: 0x2cc0 :: S, M1, rds⟩ buf
      ⟨48779, 0x3560 :: helper :: wordAt (mv0 E kof M1) 64 :: sg :: 0x2cc0 ::
        wordAt (writeMem (mstore (mv0 E kof M1) 64 (wadd (wordAt (mv0 E kof M1) 64) 800)) (wordAt (mv0 E kof M1) 64)
          ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 0x3540 :: S,
        writeMem (mstore (mv0 E kof M1) 64 (wadd (wordAt (mv0 E kof M1) 64) 800)) (wordAt (mv0 E kof M1) 64)
          ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r0
  clear r0
  rw [eU2, show wadd 0x5da0 800 = 0x60c0 by decide] at r0'
  generalize hUe : mv0 E kof M1 = U at r0' hU eU1 eU2
  generalize hM0e : writeMem (mstore U 64 0x60c0) 0x5da0 ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = M0 at r0'
  have hZb : ∀ v ∈ (List.range 800).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat), v < 256 :=
    MLDSA.KS.Host.map_lt _ _ (fun i => UInt8.toNat_lt _)
  have hM0 : ∀ x, M0 x < 256 := by rw [← hM0e]; exact Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hU) hZb
  have hf0 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 0x5da0 ∨ 0x60c0 ≤ x) → M0 x = U x := by
    intro x h1 h2
    rw [← hM0e, wm_out _ _ _ _ (by simp; omega), Rec.mstore_out _ _ _ _ (by omega)]
  have hSt0 : StAt M0 0x5da0 (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos _)
    intro j hj
    rw [← hM0e, wm_in _ _ _ _ (by omega) (by simp; omega), getD_range_map 800 _ _ (by omega), PE.cdz _ (by omega),
      bt_zero]
    rfl
  have hlen0 : wordAt M0 0x3540 = 800 := by
    rw [← eU1]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf0 _ (by omega) (by omega))
  have hfp0 : wordAt M0 64 = 0x60c0 := by
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    rw [← hM0e, wm_out _ _ _ _ (by simp; omega), Rec.mstore_in _ _ _ _ hj]
  rw [hlen0] at r0'
  -- five full blocks
  obtain ⟨M5, rds5, buf5, r5, hSt5, hM5, hf5⟩ := blocks_runG E impl helper fw ksz kof C keccakF helper PE.perm
    PE.lanes sg 0x5da0 S (by decide) 5 0x3560 800 M0 rds buf (fun _ => 0) hM0 hSt0 (fun _ => Nat.two_pow_pos _)
    (by decide) (by decide) (Or.inl (by decide)) (by decide)
  have hS5 := absorbM_lt keccakF PE.lanes 5 (fun _ => 0) M0 0x3560 hM0 (fun _ => Nat.two_pow_pos _)
  have hfp5 : wordAt M5 64 = 0x60c0 := by
    rw [← hfp0]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf5 _ (by omega))
  -- the last block and the output
  obtain ⟨M', r6, hmu, hM', hf'⟩ := block_lastG E impl helper fw ksz kof C keccakF helper PE.perm PE.lanes PE.cdz
    (0x3560 + 136 * 5) 0x5da0 sg (800 - 136 * 5) 0x60c0 S M5 rds5 buf5 _ hM5 hSt5 hS5 (by decide) hfp5
    (by decide) (by decide) (by decide) (Or.inl (by decide)) (Or.inr (by decide)) (by decide)
  refine ⟨M', 800, _, run5_trans q1 (run5_trans q2 (run5_of_run E xs (run_trans r0'
    (run_trans r5 r6)))), hM', ?_, ?_, ?_⟩
  · rw [hmu]
    unfold shakeP absorb
    rw [rm_length, show (800 : Nat) / 136 = 5 from rfl]
    have e := absorbN_mem keccakF 5 (fun _ => 0) U 0x3560 120
    rw [show 136 * 5 + 120 = 800 from rfl] at e
    rw [e, absorbM_congr keccakF 5 (fun _ => 0) U M0 0x3560 (fun x h1 h2 => hf0 x (by omega) (by omega)),
      rm_ext M5 U (0x3560 + 136 * 5) (0x3560 + 136 * 5) (800 - 136 * 5)
        (fun j hj => by rw [hf5 _ (by omega), hf0 _ (by omega) (by omega)])]
  · intro x h1 h2 h3
    rw [hf' x h2 (Or.inl h3) (Or.inl (by omega)), hf5 x (Or.inl h3), hf0 x h1 (Or.inl h3)]
  · rw [← hfp5]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf' _ (by omega) (by omega) (by omega))

/-- An `HMem` memory with µ replaced. -/
theorem hmem_transfer (E : Env3) (sg : Nat) (B : List Nat) (okw failw : Nat) (mu0 mu : List Nat) (M0 M2 : Nat → Nat)
    (HM0 : HMem E sg B okw failw mu0 M0) (hb : ∀ a, M2 a < 256)
    (hfr : ∀ x, 96 ≤ x → x < 0x3540 → (x < 0x980 ∨ 0x9c0 ≤ x) → M2 x = M0 x)
    (hmu : readMem M2 0x980 64 = mu) : HMem E sg B okw failw mu M2 where
  bytes := hb
  zero := fun a h1 h2 => by rw [hfr a h1 (by omega) (by omega)]; exact HM0.zero a h1 h2
  z := fun i hi => by rw [hfr _ (by omega) (by omega) (by omega)]; exact HM0.z i hi
  hB := fun t ht => by rw [hfr _ (by omega) (by omega) (by omega)]; exact HM0.hB t ht
  mu := hmu
  ct := fun t ht => by rw [hfr _ (by omega) (by omega) (by omega)]; exact HM0.ct t ht
  ok := by rw [← HM0.ok]; exact rm_ext _ _ _ _ _ (fun j hj => hfr _ (by omega) (by omega) (by omega))
  fail := by rw [← HM0.fail]; exact rm_ext _ _ _ _ _ (fun j hj => hfr _ (by omega) (by omega) (by omega))
  root := by
    rw [← HM0.root]; exact Rec.wordAt_congr _ _ _ (fun j hj => hfr _ (by omega) (by omega) (by omega))

/-- What the 800-byte path needs from the helper: its first 64 bytes on a marked 800-byte input are those of the
    sponge of Keccak-f[1600] (true of the helper of the code, `link800_hS`). -/
def Link800 (Hm : List Nat → List Nat) : Prop :=
  ∀ J, J.length = 800 → (∀ v ∈ J, v < 256) → (hOf Hm J).take 64 = shakeP keccakF J 64

theorem link800_hS : Link800 L16i.hS := by
  intro J _ hJ
  rw [L16i.hOf_hS, MLDSA.KS.Host.M.shakeM_bytes J hJ]
  exact MLDSA.KS.Host.squeeze_take _ 64 136 (by decide)

/-- **The memory of the 800-byte path at the challenge stage is an `HMem`** with µ of the base model with
    context and the reply words 1 / 0. -/
theorem hmem800 (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (helper : Nat) (HM : HelperCallM E helper Hm)
    (HL : Link800 Hm)
    (key : Key) (sg : Nat) (hsg : sg < 2 ^ 64) (B : List Nat) (hBl : B.length = 128) (hBb : ∀ v ∈ B, v < 256)
    (msg ctx : Bytes) (cx mx : Nat) (h800 : 66 + ctx.length + msg.length = 800)
    (hcl : ctx.length ≤ 255) (hml : msg.length < 2 ^ 64) (hc : SigAt E.toEnv.cd cx ctx) (hm : SigAt E.toEnv.cd mx msg)
    (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat)
    (hxb : ∀ i, E.extcode (E.sload 0) i < 256) (hroot : E.sload 0 < 2 ^ 256)
    (M2 : Nat → Nat) (hb : ∀ a, M2 a < 256)
    (hmu : readMem M2 0x980 64 =
      shakeP keccakF (readMem (mv0 E kof (dd E sg (e4 E (fun _ => 0) ctx.length msg.length cx mx) B)) 0x3560 800) 64)
    (hfr : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 0x980 ∨ 0x9c0 ≤ x) → x < 0x5da0 →
      M2 x = mv0 E kof (dd E sg (e4 E (fun _ => 0) ctx.length msg.length cx mx) B) x) :
    HMem E sg B 1 0 (muOf Hm key ctx msg) M2 := by
  obtain ⟨eb, -, -, eok, efail, efr⟩ := e4_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _) ctx.length msg.length cx
    mx hcl hml
  have H0 := hmem_mmu E kof sg hsg B hBl hBb _ eb (fun a h1 h2 h3 => efr a h1 (by omega) h3) 1 0 eok efail
    (List.replicate 136 0) (by simp) (by simp) hxb hroot
  have hJ := transcript4 E kof sg B key msg ctx cx mx hcl hml hc hm htr hx
  rw [h800] at hJ
  have hJ' : readMem (mv0 E kof (dd E sg (e4 E (fun _ => 0) ctx.length msg.length cx mx) B)) 0x3560 800 =
      (msgN key.tr ctx msg).map UInt8.toNat := by
    rw [← hJ]; exact rm_ext _ _ _ _ _ (fun j hj => (Rec.mstore_out _ _ _ _ (Or.inr (by omega))).symm)
  apply hmem_transfer E sg B 1 0 _ _ _ M2 H0 hb
  · intro x h1 h2 h3
    rw [hfr x (Or.inr h1) h3 (by omega)]
    simp only [mmu]
    rw [Rec.mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by simp; omega), Rec.mstore_out _ _ _ _ (by omega)]
  · rw [hmu, hJ']
    have hl : ((msgN key.tr ctx msg).map UInt8.toNat).length = 800 := by
      have := congrArg List.length hJ'
      rw [rm_length] at this
      exact this.symm
    rw [← HL _ hl (L16i.map_toNat_lt _)]
    show _ = (((Hm (wordBytes MARK ++ (msgN key.tr ctx msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map
      UInt8.toNat
    rw [map_toNat_ofNat _ (take_lt _ _ (HM.bytes _))]

end L16m
