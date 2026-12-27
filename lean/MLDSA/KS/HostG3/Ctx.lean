/- SPDX-License-Identifier: MIT
   L4c: DFQ65G3, `verify(bytes,bytes,bytes,bytes)`, the entry with a context, from the first byte of the
   runtime to RETURN (port of Host/Ctx.lean to the host of DFQ65G3).

   The entry (`tEnterC`, `tSetupC`) decodes four byte strings, writes the transcript tr, 0, the length
   of the context, the context, the message (tr at 0x3d80, the rest at 0x3dc0), runs the decode stage
   of the three-argument entry with the return address 482 (`tDecodeC`, `tRejectC0` to `tRejectC5`),
   hashes the transcript with one marked call of the contract when its length is not 800 (`tMuC`), and
   then the challenge stage and the tail of the three-argument entry. The frame returns the word 1 or
   the word 0 (`verdictC`).

   dfq65g3_verify_ctx_n: the verdict of the base model for the tape of n + 1 blocks of the sponge of P;
   dfq65g3_verify_ctx_fips: FIPS 204 ML-DSA.Verify at any budget n + 1, for a transcript whose length
   is not 800 (the transcript of exactly 800 bytes takes the sponge path of the host, `HostG3/Ctx800`). -/
import MLDSA.KS.HostG3.Full
import MLDSA.KS.Host.Ctx

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef PolyOf selector)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.KS.Term (ForwardOut)

/-! The decode stage on the paths of this entry. -/

/-- The kernel rejects the hint section. -/
theorem rejC0G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (cr : E.toEnv.call helper (kHint E.toEnv.cd sg) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := tRejectC0 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The kernel rejects polynomial 0 of the response. -/
theorem rejC1G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (cr : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := tRejectC1 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The kernel rejects polynomial 1 of the response. -/
theorem rejC2G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (cr : E.toEnv.call helper (kPoly E.toEnv.cd sg 1) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := tRejectC2 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 B1 (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call helper (readMem (d2G3 E sg mem B0 B1) 0x25ac 644) = _; rw [in2G3 E sg mem B0 B1]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The kernel rejects polynomial 2 of the response. -/
theorem rejC3G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call helper (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (cr : E.toEnv.call helper (kPoly E.toEnv.cd sg 2) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := tRejectC3 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 B1 B2 (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call helper (readMem (d2G3 E sg mem B0 B1) 0x25ac 644) = _; rw [in2G3 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call helper (readMem (d3G3 E sg mem B0 B1 B2) 0x282c 644) = _; rw [in3G3 E sg mem B0 B1 B2]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The kernel rejects polynomial 3 of the response. -/
theorem rejC4G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call helper (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call helper (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (cr : E.toEnv.call helper (kPoly E.toEnv.cd sg 3) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := tRejectC4 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call helper (readMem (d2G3 E sg mem B0 B1) 0x25ac 644) = _; rw [in2G3 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call helper (readMem (d3G3 E sg mem B0 B1 B2) 0x282c 644) = _; rw [in3G3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call helper (readMem (d4G3 E sg mem B0 B1 B2 B3) 0x2aac 644) = _; rw [in4G3 E sg mem B0 B1 B2 B3]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The kernel rejects polynomial 4 of the response. -/
theorem rejC5G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call helper (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call helper (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call helper (kPoly E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (cr : E.toEnv.call helper (kPoly E.toEnv.cd sg 4) = some (wordBytes 1)) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := tRejectC5 E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 (wordBytes 1)
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call helper (readMem (d2G3 E sg mem B0 B1) 0x25ac 644) = _; rw [in2G3 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call helper (readMem (d3G3 E sg mem B0 B1 B2) 0x282c 644) = _; rw [in3G3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call helper (readMem (d4G3 E sg mem B0 B1 B2 B3) 0x2aac 644) = _; rw [in4G3 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call helper (readMem (d5G3 E sg mem B0 B1 B2 B3 B4) 0x2d2c 644) = _; rw [in5G3 E sg mem B0 B1 B2 B3 B4]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The six calls accepted: the path to 61648. -/
theorem decode_pathCG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 B5 : List Nat)
    (c0 : E.toEnv.call helper (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call helper (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call helper (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call helper (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call helper (kPoly E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call helper (kPoly E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048) :
    Run E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, mem, rds⟩ buf
      ⟨61648, 0x34e0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, d6G3 E sg mem B0 B1 B2 B3 B4 B5, 2048⟩ B5 := by
  have r := tDecodeC E impl helper C sg helper y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5
    (by show E.toEnv.call helper (readMem (d0G3 E sg mem) 0xc20 93) = _; rw [in0G3 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call helper (readMem (d1G3 E sg mem B0) 0x232c 644) = _; rw [in1G3 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call helper (readMem (d2G3 E sg mem B0 B1) 0x25ac 644) = _; rw [in2G3 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call helper (readMem (d3G3 E sg mem B0 B1 B2) 0x282c 644) = _; rw [in3G3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call helper (readMem (d4G3 E sg mem B0 B1 B2 B3) 0x2aac 644) = _; rw [in4G3 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call helper (readMem (d5G3 E sg mem B0 B1 B2 B3 B4) 0x2d2c 644) = _; rw [in5G3 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
  rw [l5] at r
  exact r


theorem decode_rejectCG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (callee : List Nat → Env3)
    (SC : SelfCallG3 E helper callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none ∨
      ∃ j, j < 5 ∧ ¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j))) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, mem, rds⟩ buf
      (.ret (wordBytes 0)) := by
  obtain ⟨hh1, hh2⟩ := call_hintG3 E helper callee SC sg
  have P := fun j => call_polyG3 E helper callee SC sg j
  cases hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) with
  | none => exact rejC0G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
  | some hr =>
    obtain ⟨B0, c0, l0, -, -⟩ := hh1 hr hn
    by_cases z0 : ZRange (cdOfL (kPoly E.toEnv.cd sg 0))
    · obtain ⟨B1, c1, ok1, -⟩ := (P 0).1 z0
      by_cases z1 : ZRange (cdOfL (kPoly E.toEnv.cd sg 1))
      · obtain ⟨B2, c2, ok2, -⟩ := (P 1).1 z1
        by_cases z2 : ZRange (cdOfL (kPoly E.toEnv.cd sg 2))
        · obtain ⟨B3, c3, ok3, -⟩ := (P 2).1 z2
          by_cases z3 : ZRange (cdOfL (kPoly E.toEnv.cd sg 3))
          · obtain ⟨B4, c4, ok4, -⟩ := (P 3).1 z3
            by_cases z4 : ZRange (cdOfL (kPoly E.toEnv.cd sg 4))
            · exfalso
              rcases h with h | ⟨j, hj, hz⟩
              · rw [hn] at h; cases h
              · have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 := by omega
                rcases this with rfl | rfl | rfl | rfl | rfl
                · exact hz z0
                · exact hz z1
                · exact hz z2
                · exact hz z3
                · exact hz z4
            · exact rejC5G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1
                c3 ok3.1 c4 ok4.1 ((P 4).2 z4)
          · exact rejC4G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1
              c3 ok3.1 ((P 3).2 z3)
        · exact rejC3G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rejC2G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1 ((P 1).2 z1)
    · exact rejC1G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0 ((P 0).2 z0)

/-- The hint section and the five polynomials accepted: the stage reaches 61648 with the mask words,
    the forward blocks and c̃ in place. -/
theorem decode_acceptCG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (callee : List Nat → Env3)
    (SC : SelfCallG3 E helper callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat)
    (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, mem, rds⟩ buf
        ⟨61648, 0x34e0 :: y2 :: y3 :: 482 :: y4 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 6 → ∀ k, (wordAt M (3104 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 5 → BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) (readMem M (3296 + 2048 * j) 2048)) ∧
      (∀ i, i < 48 → M (13568 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3104 ∨ 13616 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x5610 ∧
      wordAt M 13536 = 48 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hintG3 E helper callee SC sg).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (call_polyG3 E helper callee SC sg 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (call_polyG3 E helper callee SC sg 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (call_polyG3 E helper callee SC sg 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (call_polyG3 E helper callee SC sg 3).1 (hz 3 (by omega))
  obtain ⟨B5, c5, ok5, b5⟩ := (call_polyG3 E helper callee SC sg 4).1 (hz 4 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, r5, mc, fr⟩ := d6G3_read E sg mem B0 B1 B2 B3 B4 B5 l0 ok1.1 ok2.1 ok3.1 ok4.1 ok5.1
  refine ⟨d6G3 E sg mem B0 B1 B2 B3 B4 B5, B5,
    decode_pathCG3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1
      c4 ok4.1 c5 ok5.1,
    d6G3_lt E sg mem hmem B0 B1 B2 B3 B4 B5 b0 b1 b2 b3 b4 b5, ?_, ?_, mc, fr, d6G3_fp E sg mem B0 B1 B2 B3 B4 B5,
    d6G3_len E sg mem B0 B1 B2 B3 B4 B5⟩
  · intro r hr6 k
    have e : wordAt (d6G3 E sg mem B0 B1 B2 B3 B4 B5) (3104 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3104 + 32 * r + i = 3104 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr6 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 := by omega
    rcases this with rfl | rfl | rfl | rfl | rfl
    · rw [show 3296 + 2048 * 0 = 3296 from rfl, r1]; exact ok1
    · rw [show 3296 + 2048 * 1 = 5344 from rfl, r2]; exact ok2
    · rw [show 3296 + 2048 * 2 = 7392 from rfl, r3]; exact ok3
    · rw [show 3296 + 2048 * 3 = 9440 from rfl, r4]; exact ok4
    · rw [show 3296 + 2048 * 4 = 11488 from rfl, r5]; exact ok5


/-! The entry. -/

/-- From the first byte of the runtime to the test of the signature length. -/
theorem entry_runCG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (po mo so co ml sl cl : Nat) (A : Abi4 E po mo so co ml sl cl) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨417, 544 :: wxor sl 0xced :: 0 :: cl :: ml :: (4 + mo + 32) :: (4 + so + 32) :: (4 + co + 32) :: 0x67874cf ::
        impl :: S, mstore mem 64 128, rds⟩ buf := by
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
    · exact tHeadSelf E impl helper C S mem rds buf (by rw [if_pos hs]; decide) (by rw [hsel]; decide)
        (by rw [hsel]; decide) (by rw [hsel]; decide)
    · exact tHeadOther E impl helper C S mem rds buf (by rw [if_neg hs])
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po 0 A.hpo A.hpk h1 (by omega)
  obtain ⟨m1, m2, m3, m4⟩ := abi_arg E 36 mo ml A.hmo A.hml h1 h4
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl A.hso A.hsl h1 h5
  obtain ⟨c1, c2, c3, c4⟩ := abi_arg E 100 co cl A.hco A.hcl h1 h6
  have r := tEnterC E impl helper C impl S mem rds buf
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

/-- The memory at the decode stage: the transcript after tr and the two return words. `cx` and `mx` are
    the calldata offsets of the context and of the message, `cl` and `ml` their lengths. -/
abbrev e6cG3 (E : Env3) (mem : Nat → Nat) (cl ml cx mx : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (writeMem (writeMem (mstore (mstore mem 64 128) 0x3dc0 (wshl 240 cl)) 0x3dc2
    ((List.range cl).map fun i => (E.toEnv.cd (cx + i)).toNat)) (wadd 0x3dc2 cl)
    ((List.range ml).map fun i => (E.toEnv.cd (mx + i)).toNat)) 0x3d60 (wadd 66 (wadd cl ml))) 64
    (wadd (wadd cl ml) 0x3dc2)) 0x8e0 1) 0x900 0

/-- A signature of 3,309 bytes and a context of at most 255 bytes: the run reaches the decode stage. -/
theorem entry_setupCG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (po mo so co ml cl : Nat) (A : Abi4 E po mo so co ml 3309 cl) (hcl : cl ≤ 255)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨61295, (4 + so + 32) :: helper :: 0xf0d0 :: helper :: (4 + so + 32) :: 482 :: 0x67874cf :: impl :: S,
        e6cG3 E mem cl ml (4 + co + 32) (4 + mo + 32), rds⟩ buf := by
  have r1 := entry_runCG3 E impl helper C po mo so co ml 3309 cl A S mem rds buf
  have r2 := tSetupC E impl helper C (wxor 3309 0xced) 0 cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf impl S (mstore mem 64 128) rds buf (by decide) rfl (by rw [if_neg (by omega)])
  exact run_trans r1 r2

/-- From the end of the decode stage to the challenge stage, on the path of this entry. -/
theorem mu_runCG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (y0 y1 y2 y3 : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (tl : Nat) (htl : wordAt mem 0x3d60 = tl) (hlt : tl + 32 < 2^256)
    (h800 : tl ≠ 800) (out : List Nat)
    (hc : E.toEnv.call y0 (wordBytes markG ++ readMem (u1G3 E mem) 0x3d80 tl) = some out) (hl : out.length = 136) :
    Run E ⟨61648, 0x34e0 :: y0 :: y1 :: 482 :: y2 :: y3 :: S, mem, rds⟩ buf
      ⟨61846, 0x34e0 :: y1 :: y0 :: y2 :: y3 :: S, u2G3 E mem out, 136⟩ out := by
  have e : wordAt (u1G3 E mem) 0x3d60 = tl := by
    rw [← htl]
    apply Rec.wordAt_congr
    intro j hj
    simp only [u1G3, u0G3]
    memr
  have r := tMuC E impl helper C y0 y1 y2 y3 S mem rds buf out
    (by show wsub (wordAt (u1G3 E mem) 0x3d60) 800 ≠ 0; rw [e]; exact wsub_ne _ _ (by omega) (by decide) h800)
    (by
      show E.toEnv.call y0 (readMem (mstore (u1G3 E mem) 0x3d60 markG) 0x3d60 (wadd (wordAt (u1G3 E mem) 0x3d60) 32)) = some out
      rw [e, Rec.wadd_small _ _ hlt, Nat.add_comm, rm_mark3]
      exact hc)
    (by rw [hl]; decide)
  rw [hl] at r
  exact r

section
attribute [local irreducible] mstore writeMem readMem

/-- The memory at the decode stage: bytes, the transcript length, the transcript after tr (zero, the
    length of the context, the context, the message) at 15808, the return words 1 and 0. -/
theorem e6cG3_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (cl ml cx mx : Nat) (hcl : cl ≤ 255)
    (hml : ml < 2^64) :
    (∀ a, e6cG3 E mem cl ml cx mx a < 256) ∧ wordAt (e6cG3 E mem cl ml cx mx) 0x3d60 = 66 + cl + ml ∧
    (∀ i, i < 2 + cl + ml → e6cG3 E mem cl ml cx mx (0x3dc0 + i) =
      if i = 0 then 0 else if i = 1 then cl else if i < 2 + cl then (E.toEnv.cd (cx + (i - 2))).toNat
        else (E.toEnv.cd (mx + (i - 2 - cl))).toNat) ∧
    readMem (e6cG3 E mem cl ml cx mx) 2272 32 = wordBytes 1 ∧ readMem (e6cG3 E mem cl ml cx mx) 2304 32 = wordBytes 0 := by
  have e1 : wadd cl ml = cl + ml := Rec.wadd_small _ _ (by omega)
  have e2 : wadd 66 (cl + ml) = 66 + cl + ml := by rw [Rec.wadd_small _ _ (by omega)]; omega
  have e3 : wadd 0x3dc2 cl = 0x3dc2 + cl := Rec.wadd_small _ _ (by omega)
  refine ⟨?_, ?_, ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_⟩
  · simp only [e6cG3]
    repeat (first | exact hmem | apply Rec.mstore_lt | apply Rec.wm_lt | apply cdc_lt)
  · apply Rec.wordAt_bytes _ _ _ (by omega)
    intro j hj
    simp only [e6cG3, e1, e2, e3]
    memr
  · intro i hi
    simp only [e6cG3, e1, e2, e3]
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
    simp only [e6cG3, e1, e2, e3]
    memr
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e6cG3, e1, e2, e3]
    memr

end

/-- The transcript that the host hashes: tr, zero, the length of the context, the context, the message. -/
theorem transcript_eqCG3 (E : Env3) (M1 : Nat → Nat) (key : Key) (msg ctx : Bytes) (htr : key.tr.length = 64)
    (hcl : ctx.length ≤ 255)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (44026 + 32 + i) = (key.tr.getD i 0).toNat)
    (hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x3dc0 + i) =
      if i = 0 then 0 else if i = 1 then ctx.length else if i < 2 + ctx.length then (ctx.getD (i - 2) 0).toNat
        else (msg.getD (i - 2 - ctx.length) 0).toNat) :
    readMem (u1G3 E M1) 0x3d80 (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat := by
  obtain ⟨t1, t2⟩ := u1G3_read E M1
  apply rm_of_getD _ _ _ _ (by simp [msgN, htr]; omega)
  intro i hi
  rw [getD_map_toNat]
  unfold msgN
  by_cases h : i < 64
  · rw [t1 i h, hx i h, getD_append_l _ _ _ _ (by rw [htr]; exact h)]
  · obtain ⟨k, rfl⟩ : ∃ k, i = 64 + k := ⟨i - 64, by omega⟩
    rw [show 0x3d80 + (64 + k) = 0x3dc0 + k by omega, t2 _ (by omega), hm1 _ (by omega),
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


/-! The message hash and the composition. -/

/-- The stage that computes µ, as the rest of the proof uses it: from the end of the decode stage to the
    challenge stage, with the first 64 bytes of H of the transcript at 2464, the address of the root key
    contract and the directory, and the memory of the decode stage elsewhere. The contract computes µ in
    one marked call when the transcript does not have 800 bytes (`mu_ne800G3`). -/
def MuRunG3 (E : Env3) (H : List Nat → List Nat) (key : Key) (impl helper so : Nat) (msg ctx : Bytes) : Prop :=
  ∀ (M1 : Nat → Nat) (rds : Nat) (buf : List Nat), (∀ a, M1 a < 256) →
    wordAt M1 0x3d60 = 66 + ctx.length + msg.length → wordAt M1 64 = 0x5610 →
    readMem (u1G3 E M1) 0x3d80 (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat →
    ∃ M2 rds2 buf2, Run E ⟨61648, 0x34e0 :: helper :: (4 + so + 32) :: 482 :: 0x67874cf :: impl :: [], M1, rds⟩ buf
        ⟨61846, [0x34e0, 4 + so + 32, helper, 0x67874cf, impl], M2, rds2⟩ buf2 ∧
      (∀ a, M2 a < 256) ∧ readMem M2 2464 64 = (H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64 ∧
      (∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0)) ∧
      (∀ i, i < 96 → M2 (2368 + i) = E.extcode (E.sload 0) (44026 + i)) ∧
      (∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2528 ≤ a ∧ a < 15712) → M2 a = M1 a) ∧
      wordAt M2 64 = 0x5610

/-- A transcript whose length is not 800: one marked call of the contract. -/
theorem mu_ne800G3 (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (so : Nat) (msg ctx : Bytes)
    (hlt : 66 + ctx.length + msg.length + 32 < 2^256) (h800 : 66 + ctx.length + msg.length ≠ 800) :
    MuRunG3 E H key impl helper so msg ctx := by
  intro M1 rds buf hM1 tl hfp hT
  have r3 := mu_runCG3 E impl helper X.host helper (4 + so + 32) 0x67874cf impl [] M1 rds buf
    (66 + ctx.length + msg.length) tl hlt h800 (H (readMem (u1G3 E M1) 0x3d80 (66 + ctx.length + msg.length)))
    (X.shake _) (X.shakeLen _)
  rw [hT] at r3
  generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at r3
  obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2G3_read E M1 hM1 (H Tm) (X.shakeBytes Tm) (by rw [X.shakeLen]; decide)
    (by rw [X.root]; exact X.codeBytes)
  have e64 : wordAt (u2G3 E M1 (H Tm)) 64 = 0x5610 := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
  refine ⟨u2G3 E M1 (H Tm), 136, H Tm, r3, hM2, ?_, hroot, hdir, fun a ha => hfr2 a (by omega) (by omega), e64⟩
  apply rm_of_getD _ _ _ _ (by rw [List.length_take, X.shakeLen]; rfl)
  intro i hi
  rw [hmu i hi, getD_take' _ _ _ _ hi]

set_option maxHeartbeats 800000 in
/-- `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 from the first byte of the runtime to RETURN, for either
    way of computing µ and for any tape `Tp` of the challenge whose challenge stage and tail are given. -/
theorem ctx_coreG3 (key : Key) (H Tp : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (hmuR : MuRunG3 E H key impl helper so msg ctx)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (ST : ∀ c, sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c →
      StageTailG3x E key H helper (4 + so + 32) dir ((sig.take 48).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l65 (xofT H Tp) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') := by
  suffices h : RunEnd E ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) from h 0
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hmlt : msg.length < 2^64 := by have := A.mob; have := A.size; omega
  have A' : Abi4 E po mo so co msg.length 3309 ctx.length := hsl ▸ A
  have r1 := entry_setupCG3 E impl helper X.host po mo so co msg.length ctx.length A' hcl [] (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6cG3_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32)
    (4 + mo + 32) hcl hmlt
  rcases core_cases_x (xofT H Tp) key msg sig ctx b hb with ⟨hl, _⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hcc, rfl⟩
  · exact absurd hsl hl
  · -- the hint section is rejected
    have r2 := decode_rejectCG3 E impl helper X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) 0x67874cf impl
      [] (e6cG3 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 []
      (Or.inl (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn))
    exact run_end r1 r2
  · -- a polynomial of the response is out of range
    have nz : ¬ ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd (4 + so + 32) j)) := by
      intro h
      have := (good_iff _ _ sig hl hs).mpr h
      rw [hg] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj5, hnz⟩ := Classical.not_imp.mp hj
    have r2 := decode_rejectCG3 E impl helper X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) 0x67874cf impl
      [] (e6cG3 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 [] (Or.inr ⟨j, hj5, hnz⟩)
    exact run_end r1 r2
  · -- the comparison of c̃
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp1, hl48⟩ := decode_acceptCG3 E impl helper X.host callee X.self
      (4 + so + 32) hsg helper (4 + so + 32) 0x67874cf impl []
      (e6cG3 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) eb 0 [] hr
      (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn) ((good_iff _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x3d60 = 66 + ctx.length + msg.length := by
      rw [← elen]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x3dc0 + i) =
        if i = 0 then 0 else if i = 1 then ctx.length else if i < 2 + ctx.length then (ctx.getD (i - 2) 0).toNat
          else (msg.getD (i - 2 - ctx.length) 0).toNat := by
      intro i hi
      rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), etr i hi]
      by_cases h0 : i = 0
      · rw [if_pos h0, if_pos h0]
      · rw [if_neg h0, if_neg h0]
        by_cases h1 : i = 1
        · rw [if_pos h1, if_pos h1]
        · rw [if_neg h1, if_neg h1]
          by_cases h2 : i < 2 + ctx.length
          · rw [if_pos h2, if_pos h2, hc _ (by omega)]
          · rw [if_neg h2, if_neg h2, hm _ (by omega)]
    have hT := transcript_eqCG3 E M1 key msg ctx X.trLen hcl (by rw [X.root]; exact X.dirTr) hm1
    obtain ⟨M2, rds2, buf2, r3, hM2, hmu, hroot, hdir, hkeep, e64⟩ := hmuR M1 2048 o1 hM1 tl hfp1 hT
    generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at hmu
    -- the memory at the challenge stage
    have keep : ∀ a n, 2528 ≤ a → a + n ≤ 15712 → readMem M2 a n = readMem M1 a n := fun a n h1 h2 =>
      rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
    have keepw : ∀ a, 2528 ≤ a → a + 32 ≤ 15712 → wordAt M2 a = wordAt M1 a := fun a h1 h2 =>
      Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
    have hct2 : readMem M2 13568 48 = (sig.take 48).map UInt8.toNat := by
      rw [keep _ _ (by omega) (by omega)]
      apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
      intro i hi
      rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
    have hc' : sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c := by
      rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
      exact hcc
    have hz : ∀ j, j < 5 → BlockOK (zN (fields .l65 sig) j) (readMem M2 (3296 + 2048 * j) 2048) := by
      intro j hj
      rw [keep _ _ (by omega) (by omega)]
      apply blockOK_congr _ _ _ _ (hblk j hj)
      intro k hk
      rw [fields65]
      exact Dec.zcoef_noble _ _ j (kPoly_poly _ _ sig hl hs j hj) k hk
    have hS : ∀ k, k < 2 → ∀ I, E.toEnv.call (wordAt M2 (2336 + 32 * k)) I =
        runCode (slabCode key 2 k ++ dir k) I := by
      intro k hk I
      have e : wordAt M2 (2336 + 32 * k) = addr k := by
        apply word_of _ _ _ (X.addrLt k)
        intro i hi
        have : k = 0 ∨ k = 1 := by omega
        rcases this with rfl | rfl
        · rw [hroot i hi, X.root]
        · rw [show 2336 + 32 * 1 + i = 2368 + i by omega, hdir _ (by omega), X.root]
          exact X.dirAddr i hi
      rw [e]
      exact X.slab k hk I
    have r4 := ST c hc' (zN (fields .l65 sig)) hr 0x67874cf [impl] M2 rds2 buf2 hM2 hct2
      (by rw [keepw _ (by omega) (by omega)]; exact hl48) e64 hz
      (fun r hr6 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr6 k) hS
    have r := run_end (run_trans (run_trans r1 r2) r3) r4
    -- the returned word
    have eok2 : readMem M2 2272 32 = wordBytes 1 := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hkeep _ (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have efail2 : readMem M2 2304 32 = wordBytes 0 := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hkeep _ (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    rw [eok2, efail2, hmu] at r
    -- the input of the last hash and the comparison
    have ez : zOf (fun j => if j < 5 then zN (fields .l65 sig) j else c) = responseN .l65 (fields .l65 sig) := by
      unfold zOf responseN
      apply congrArg List.toArray
      apply List.map_congr_left
      intro j hj
      show transformE false (if j < 5 then zN (fields .l65 sig) j else c) = _
      rw [if_pos (List.mem_range.mp hj), transform_eq]
      rfl
    have ec : cOf (fun j => if j < 5 then zN (fields .l65 sig) j else c) = transformN false c := by
      show transformE false (if (5 : Nat) < 5 then zN (fields .l65 sig) 5 else c) = _
      rw [if_neg (by decide), transform_eq]
    rw [ez, ec] at r
    have ew : ((List.range 6).flatMap fun r =>
        (nobleRow .l65 key (responseN .l65 (fields .l65 sig)) (transformN false c) hr r).map UInt8.toNat) =
        (wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat := by
      unfold wN
      rw [List.map_flatMap]
      rfl
    rw [ew] at r
    have ein : (H Tm).take 64 ++ (wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat =
        ((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat := by
      rw [List.map_append]
      show _ = (((H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
      rw [hTm, map_toNat_ofNat _ (take_lt _ _ (X.shakeBytes Tm))]
    rw [ein] at r
    have cmp := cmp48 sig (by omega)
      (H (((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat))
      (by rw [X.shakeLen]; decide) (X.shakeBytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
      (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
    unfold verdictC
    by_cases hcmp : sig.take 48 = (xofT H Tp).hash
        ((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l65 key (fields .l65 sig) hr c) 48
    · rw [if_pos (cmp.mpr hcmp)] at r
      rw [decide_eq_true hcmp, if_pos rfl]
      exact r
    · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
      rw [decide_eq_false hcmp, if_neg (by decide)]
      exact r

end MLDSA.KS.Host
