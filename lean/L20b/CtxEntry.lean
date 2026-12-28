/- SPDX-License-Identifier: MIT
   L20b: `verify(bytes,bytes,bytes,bytes)` of DFQ44G3, the entry with a context, from the first byte of the
   runtime to the challenge stage (port of L18b/CtxEntry.lean to DFQ44G3: the decode stage of L20b/Decode.lean on
   the path pieces `pRejectC0`-`pRejectC4`, `pDecodeC` of L20b/HCtx.lean, the entry `pEnterC`, `pSetupC`, `pDirC`,
   `pMuC`).

   rejC0-rejC4, decode_pathC, decode_rejectC, decode_acceptC: the decode stage on this path (a rejection returns
     the word 0).
   entry_runC44, entry_setupC44, e6c44_read: the entry up to the decode stage and its memory.
   mu_runC44: from the decode stage to the challenge stage at 58848 when the transcript is not 800 bytes long.
   transcript_eqC44: the transcript is `msgN key.tr ctx msg`. -/
import L20b.Verify
import L20b.HCtx
import MLDSA.KS.Host.Ctx

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (Abi4 abi_arg false_ret marker rm_of_getD wordBytes_getD wordBytes_length cdc_lt cd_idx shl240
  wslt_small wsub_ne getD_map_toNat getD_append_l getD_append_r toNat_ofNat getD_range_map take_lt)
open MLDSA.KS.Dec (bt selector)
open MLDSA.KS.L5e (ZRange44 zcoef44 idxOf44 cntOf44)
open MLDSA.KS.H44 (SELW kHint44 kPoly44 kHint44_len kPoly44_len kHint44_lt kPoly44_lt kHint44_sel kPoly44_sel)
open L19e (FwdSpec44G)

/-! The decode stage on the path of this entry. -/

/-- The stack at the decode stage, on the path of the context entry. -/
abbrev dstkC (sg fw y2 y3 y4 y5 : Nat) (S : List Nat) : List Nat :=
  sg :: fw :: 0xe50b :: y2 :: y3 :: y4 :: 482 :: y5 :: S

theorem rejC0 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (cr : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some (wordBytes 1)) :
    RunEnd E ⟨58284, dstkC sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC0 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact cr) (by decide)
    (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC1 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some (wordBytes 1)) :
    RunEnd E ⟨58284, dstkC sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC1 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e3a 582) = _; rw [in1 E sg mem B0]; exact cr) (by decide)
    (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC2 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some (wordBytes 1)) :
    RunEnd E ⟨58284, dstkC sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC2 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e3a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x207a 582) = _; rw [in2 E sg mem B0 B1]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC3 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 2) = some (wordBytes 1)) :
    RunEnd E ⟨58284, dstkC sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC3 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e3a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x207a 582) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x22ba 582) = _; rw [in3 E sg mem B0 B1 B2]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC4 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (cr : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 3) = some (wordBytes 1)) :
    RunEnd E ⟨58284, dstkC sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC4 E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e3a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x207a 582) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x22ba 582) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x24fa 582) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The five calls accepted: the path to 58635. -/
theorem decode_pathC (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 : List Nat)
    (c0 : E.toEnv.call fw (kHint44 E.toEnv.cd sg) = some B0) (l0 : B0.length = 128)
    (c1 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly44 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048) :
    Run E ⟨58284, dstkC sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
      ⟨58635, 0x2cc0 :: y2 :: y3 :: y4 :: 482 :: y5 :: S, d5 E sg mem B0 B1 B2 B3 B4, 2048⟩ B4 := by
  have r := pDecodeC E impl helper fw T C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc40 116) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x1e3a 582) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x207a 582) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x22ba 582) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x24fa 582) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
  rw [l4] at r
  exact r


/-- A rejected hint section or a rejected polynomial: the frame returns the word 0. -/
theorem decode_rejectC (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (KC : Env3 → Prop) (FS : FwdSpec44G KC) (callee : List Nat → Env3) (SC : SelfCall44G E fw KC callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = none ∨
      ∃ j, j < 4 ∧ ¬ ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j))) :
    RunEnd E ⟨58284, dstkC sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  obtain ⟨hh1, hh2⟩ := call_hint44 KC FS E fw callee SC sg
  have P := fun j => call_poly44 KC FS E fw callee SC sg j
  cases hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) with
  | none => exact rejC0 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
  | some hr =>
    obtain ⟨B0, c0, l0, -, -⟩ := hh1 hr hn
    by_cases z0 : ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg 0))
    · obtain ⟨B1, c1, ok1, -⟩ := (P 0).1 z0
      by_cases z1 : ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg 1))
      · obtain ⟨B2, c2, ok2, -⟩ := (P 1).1 z1
        by_cases z2 : ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg 2))
        · obtain ⟨B3, c3, ok3, -⟩ := (P 2).1 z2
          by_cases z3 : ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg 3))
          · exfalso
            rcases h with h | ⟨j, hj, hz⟩
            · rw [hn] at h; cases h
            · have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 := by omega
              rcases this with rfl | rfl | rfl | rfl
              · exact hz z0
              · exact hz z1
              · exact hz z2
              · exact hz z3
          · exact rejC4 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1
              c3 ok3.1 ((P 3).2 z3)
        · exact rejC3 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rejC2 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1 ((P 1).2 z1)
    · exact rejC1 E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0 ((P 0).2 z0)

/-- The hint section and the four polynomials accepted: the stage reaches 58635 with the mask words,
    the forward blocks and c̃ in place. -/
theorem decode_acceptC (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (KC : Env3 → Prop) (FS : FwdSpec44G KC) (callee : List Nat → Env3) (SC : SelfCall44G E fw KC callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 4 → ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨58284, dstkC sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
        ⟨58635, 0x2cc0 :: y2 :: y3 :: y4 :: 482 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 4 → ∀ k, (wordAt M (3136 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 4 → BlockOK (zcoef44 (cdOfL (kPoly44 E.toEnv.cd sg j))) (readMem M (3264 + 2048 * j) 2048)) ∧
      (∀ i, i < 32 → M (11488 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3136 ∨ 11520 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x5da0 ∧
      wordAt M 11456 = 32 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hint44 KC FS E fw callee SC sg).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (call_poly44 KC FS E fw callee SC sg 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (call_poly44 KC FS E fw callee SC sg 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (call_poly44 KC FS E fw callee SC sg 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (call_poly44 KC FS E fw callee SC sg 3).1 (hz 3 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, mc, fr⟩ := d5_read E sg mem B0 B1 B2 B3 B4 l0 ok1.1 ok2.1 ok3.1 ok4.1
  refine ⟨d5 E sg mem B0 B1 B2 B3 B4, B4,
    decode_pathC E impl helper fw T C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1
      c3 ok3.1 c4 ok4.1,
    d5_lt E sg mem hmem B0 B1 B2 B3 B4 b0 b1 b2 b3 b4, ?_, ?_, mc, fr, d5_fp E sg mem B0 B1 B2 B3 B4,
    d5_len E sg mem B0 B1 B2 B3 B4⟩
  · intro r hr4 k
    have e : wordAt (d5 E sg mem B0 B1 B2 B3 B4) (3136 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3136 + 32 * r + i = 3136 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr4 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 := by omega
    rcases this with rfl | rfl | rfl | rfl
    · rw [show 3264 + 2048 * 0 = 3264 from rfl, r1]; exact ok1
    · rw [show 3264 + 2048 * 1 = 5312 from rfl, r2]; exact ok2
    · rw [show 3264 + 2048 * 2 = 7360 from rfl, r3]; exact ok3
    · rw [show 3264 + 2048 * 3 = 9408 from rfl, r4]; exact ok4


/-! The entry. -/

/-- From the first byte of the runtime to the test of the signature length. -/
theorem entry_runC44 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (po mo so co ml sl cl : Nat) (A : Abi4 E po mo so co ml sl cl) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨417, 544 :: wxor sl 0x974 :: 0 :: cl :: ml :: (4 + mo + 32) :: (4 + so + 32) :: (4 + co + 32) :: 0x67874cf :: impl :: S,
        mstore mem 64 128, rds⟩ buf := by
  have hsel : wshr 224 (cdword E.toEnv.cd 0) = 0x67874cf := A.sel
  have h1 := A.size
  have h2 := A.head
  have h3 := A.pob
  have h4 := A.mob
  have h5 := A.sob
  have h6 := A.cob
  have w0 : wadd E.cdsize (2^256 - 1 - 3) = E.cdsize - 4 := by
    show (E.cdsize + (2^256 - 1 - 3)) % 2^256 = E.cdsize - 4
    omega
  have r0 : Run E ⟨0, S, mem, rds⟩ buf ⟨40, impl :: S, mem, rds⟩ buf := by
    by_cases hs : E.self = impl
    · exact pHeadSelf E impl helper fw T C S mem rds buf (by rw [if_pos hs]; decide) (by rw [hsel]; decide)
        (by rw [hsel]; decide) (by rw [hsel]; decide)
    · exact pHeadOther E impl helper fw T C S mem rds buf (by rw [if_neg hs])
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po 0 A.hpo A.hpk h1 (by omega)
  obtain ⟨m1, m2, m3, m4⟩ := abi_arg E 36 mo ml A.hmo A.hml h1 h4
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl A.hso A.hsl h1 h5
  obtain ⟨c1, c2, c3, c4⟩ := abi_arg E 100 co cl A.hco A.hcl h1 h6
  have r := pEnterC E impl helper fw T C (impl :: S) mem rds buf
    (by rw [if_neg (show ¬ E.cdsize < 4 by omega)]; decide)
    (by rw [hsel]; decide)
    (by rw [hsel]; decide)
    A.value
    (by rw [w0, wslt_small _ _ (by omega) (by decide), if_neg (by omega)])
    p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 c1 c2 c3 c4
  rw [A.hso, A.hpo, A.hco, A.hmo, Rec.wadd_small 4 so (by omega), Rec.wadd_small 4 po (by omega),
    Rec.wadd_small 4 co (by omega), Rec.wadd_small 4 mo (by omega), A.hsl, A.hpk, A.hcl, A.hml,
    Rec.wadd_small (4 + mo) 32 (by omega), Rec.wadd_small (4 + so) 32 (by omega),
    Rec.wadd_small (4 + co) 32 (by omega), hsel] at r
  exact run_trans r0 r

/-- The memory at the decode stage: the transcript and the two return words. `cx` and `mx` are the
    calldata offsets of the context and of the message, `cl` and `ml` their lengths. -/
abbrev e6c44 (E : Env3) (mem : Nat → Nat) (cl ml cx mx : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (writeMem (writeMem (mstore (mstore mem 64 128) 0x35a0 (wshl 240 cl)) 0x35a2
    ((List.range cl).map fun i => (E.toEnv.cd (cx + i)).toNat)) (wadd 0x35a2 cl)
    ((List.range ml).map fun i => (E.toEnv.cd (mx + i)).toNat)) 0x3540 (wadd 66 (wadd cl ml))) 64
    (wadd (wadd cl ml) 0x35a2)) 0x8e0 1) 0x900 0

/-- A signature of 2,420 bytes and a context of at most 255 bytes: the run reaches the decode stage. -/
theorem entry_setupC44 (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (po mo so co ml cl : Nat) (A : Abi4 E po mo so co ml 2420 cl) (hcl : cl ≤ 255)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨58284, dstkC (4 + so + 32) fw helper (4 + so + 32) fw 0x67874cf (impl :: S),
        e6c44 E mem cl ml (4 + co + 32) (4 + mo + 32), rds⟩ buf := by
  have r1 := entry_runC44 E impl helper fw T C po mo so co ml 2420 cl A S mem rds buf
  have r2 := pSetupC E impl helper fw T C (wxor 2420 0x974) 0 cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf (impl :: S) (mstore mem 64 128) rds buf (by decide) rfl
    (by rw [if_neg (by omega)])
  exact run_trans r1 r2

/-- From the end of the decode stage to the challenge stage, on the path of this entry, for a transcript
    whose length is not 800 and a root contract of 51,898 bytes. -/
theorem mu_runC44 (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T) (y0 y1 y2 y3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : xs (E.sload 0) = 51898) (tl : Nat) (htl : wordAt mem 0x3540 = tl) (hlt : tl + 32 < 2^256)
    (h800 : tl ≠ 800) (out : List Nat)
    (hc : E.toEnv.call y0 (wordBytes MARK ++ readMem (u1 E mem) 0x3560 tl) = some out)
    (hl : out.length = 136) :
    Run5 E xs ⟨58635, 0x2cc0 :: y0 :: y1 :: y2 :: 482 :: y3 :: S, mem, rds⟩ buf
      ⟨58848, 0x2cc0 :: y2 :: y0 :: y1 :: y3 :: S, u2 E mem out, 136⟩ out := by
  have e : wordAt (u1 E mem) 0x3540 = tl := by
    rw [← htl]
    apply Rec.wordAt_congr
    intro j hj
    simp only [u1, u0]
    memr
  have r1 := run5_of_run E xs (pDirC E impl helper fw T C y0 y1 y2 y3 S mem rds buf)
  have r2 := dir_extsize E xs impl helper fw T C
    (0xcaba :: E.sload 0 :: y0 :: y1 :: y2 :: 0x2cc0 :: y3 :: S) mem rds buf (E.sload 0)
  have r3 := pMuC E impl helper fw T C (xs (E.sload 0)) (E.sload 0) y0 y1 y2 y3 S mem rds buf out
    (by rw [hsz]; decide)
    (by show wsub (wordAt (u1 E mem) 0x3540) 800 ≠ 0; rw [e]; exact wsub_ne _ _ (by omega) (by decide) h800)
    (by show E.toEnv.call y0 (readMem (mstore (u1 E mem) 0x3540 MARK) 0x3540 (wadd (wordAt (u1 E mem) 0x3540) 32)) = some out
        rw [e, Rec.wadd_small tl 32 (by omega), Nat.add_comm, muIn_eq]; exact hc)
    (by rw [hl]; decide)
  rw [hl] at r3
  exact run5_trans r1 (run5_trans r2 (run5_of_run E xs r3))

section
attribute [local irreducible] mstore writeMem readMem

/-- The memory at the decode stage: bytes, the transcript length, the transcript after tr (zero, the
    length of the context, the context, the message) at 13728, the return words 1 and 0. -/
theorem e6c44_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (cl ml cx mx : Nat) (hcl : cl ≤ 255)
    (hml : ml < 2^64) :
    (∀ a, e6c44 E mem cl ml cx mx a < 256) ∧ wordAt (e6c44 E mem cl ml cx mx) 0x3540 = 66 + cl + ml ∧
    (∀ i, i < 2 + cl + ml → e6c44 E mem cl ml cx mx (0x35a0 + i) =
      if i = 0 then 0 else if i = 1 then cl else if i < 2 + cl then (E.toEnv.cd (cx + (i - 2))).toNat
        else (E.toEnv.cd (mx + (i - 2 - cl))).toNat) ∧
    readMem (e6c44 E mem cl ml cx mx) 2272 32 = wordBytes 1 ∧
    readMem (e6c44 E mem cl ml cx mx) 2304 32 = wordBytes 0 := by
  have e1 : wadd cl ml = cl + ml := Rec.wadd_small _ _ (by omega)
  have e2 : wadd 66 (cl + ml) = 66 + cl + ml := by rw [Rec.wadd_small _ _ (by omega)]; omega
  have e3 : wadd 0x35a2 cl = 0x35a2 + cl := Rec.wadd_small _ _ (by omega)
  refine ⟨?_, ?_, ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_⟩
  · simp only [e6c44]
    repeat (first | exact hmem | apply Rec.mstore_lt | apply Rec.wm_lt | apply cdc_lt)
  · apply Rec.wordAt_bytes _ _ _ (by omega)
    intro j hj
    simp only [e6c44, e1, e2, e3]
    memr
  · intro i hi
    simp only [e6c44, e1, e2, e3]
    by_cases h0 : i = 0
    · subst h0
      rw [if_pos rfl]
      memr
      exact (shl240 cl (by omega)).1
    · rw [if_neg h0]
      by_cases h1 : i = 1
      · subst h1
        rw [if_pos rfl]
        memr
        exact (shl240 cl (by omega)).2
      · rw [if_neg h1]
        by_cases h2 : i < 2 + cl
        · rw [if_pos h2]
          memr
          exact cd_idx _ _ _ (by omega)
        · rw [if_neg h2]
          memr
          exact cd_idx _ _ _ (by omega)
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e6c44, e1, e2, e3]
    memr
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e6c44, e1, e2, e3]
    memr

end

/-- The transcript that the host hashes: tr, zero, the length of the context, the context, the message. -/
theorem transcript_eqC44 (E : Env3) (M1 : Nat → Nat) (key : Key) (msg ctx : Bytes) (htr : key.tr.length = 64)
    (hcl : ctx.length ≤ 255)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (51834 + i) = (key.tr.getD i 0).toNat)
    (hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x35a0 + i) =
      if i = 0 then 0 else if i = 1 then ctx.length else if i < 2 + ctx.length then (ctx.getD (i - 2) 0).toNat
        else (msg.getD (i - 2 - ctx.length) 0).toNat) :
    readMem (u1 E M1) 0x3560 (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat := by
  obtain ⟨t1, t2⟩ := u1_read E M1
  apply rm_of_getD _ _ _ _ (by simp [msgN, htr]; omega)
  intro i hi
  rw [getD_map_toNat]
  unfold msgN
  by_cases h : i < 64
  · rw [t1 i h, hx i h, getD_append_l _ _ _ _ (by rw [htr]; exact h)]
  · obtain ⟨k, rfl⟩ : ∃ k, i = 64 + k := ⟨i - 64, by omega⟩
    rw [show 0x3560 + (64 + k) = 0x35a0 + k by omega, t2 _ (by omega), hm1 _ (by omega),
      getD_append_r _ _ _ _ (by rw [htr]; omega), htr, show 64 + k - 64 = k by omega]
    match k with
    | 0 => rfl
    | 1 =>
      show ctx.length = (UInt8.ofNat ctx.length).toNat
      rw [toNat_ofNat _ (by omega)]
    | k + 2 =>
      rw [if_neg (by omega), if_neg (by omega)]
      show _ = ((ctx ++ msg).getD k 0).toNat
      by_cases hk : k < ctx.length
      · rw [if_pos (by omega), getD_append_l _ _ _ _ hk, show k + 2 - 2 = k by omega]
      · rw [if_neg (by omega), getD_append_r _ _ _ _ (by omega), show k + 2 - 2 - ctx.length = k - ctx.length by omega]

end L20b
