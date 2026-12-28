/- SPDX-License-Identifier: MIT
   DFQ65X2: `verify(bytes,bytes,bytes,bytes)`, the entry with a context, from the first byte of the
   runtime to RETURN, against the verification of the base model.

   The entry decodes four byte strings (key argument, message, signature, context), reverts on a
   signature length other than 3,309 or a context of more than 255 bytes, and writes the transcript
   tr, 0, the length of the context, the context, the message. It then runs the stages of
   `verify(bytes,bytes32,bytes)` with other return addresses on the stack: the pieces of its paths are
   generated separately (`pEnterC`, `pSetupC`, `pDecodeC`, `pMuC`, `pRejectC0` to `pRejectC5`) and the
   statements of Host/Decode and Host/Mu are restated on them. The frame returns the word 1 or the
   word 0.

   dfq65x2_verify_ctx: the frame returns 1 when the base model accepts and 0 when it rejects, for a
   signature of 3,309 bytes, a context of at most 255 bytes and a transcript whose length is not 800.
   The host hashes a transcript of exactly 800 bytes through another path, which is not proved. -/
import MLDSA.KS.Host.Verify

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef PolyOf selector)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Rec (RecCode sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.KS.Term (ForwardOut)

/-! The decode stage on the paths of this entry. -/

/-- The word returned on a rejection: false. -/
theorem false_ret (M : Nat → Nat) :
    readMem (mstore M 0 (if (if 0 = 0 then 1 else 0) = 0 then 1 else 0)) 0 32 = wordBytes 0 := by
  rw [rm_mstore]
  rfl

/-- The kernel rejects the hint section. -/
theorem rejC0 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (cr : E.toEnv.call fw (kHint E.toEnv.cd sg) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC0 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The kernel rejects polynomial 0 of the response. -/
theorem rejC1 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (cr : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC1 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The kernel rejects polynomial 1 of the response. -/
theorem rejC2 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (cr : E.toEnv.call fw (kPoly E.toEnv.cd sg 1) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC2 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x25ec 644) = _; rw [in2 E sg mem B0 B1]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The kernel rejects polynomial 2 of the response. -/
theorem rejC3 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (cr : E.toEnv.call fw (kPoly E.toEnv.cd sg 2) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC3 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x25ec 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x286c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The kernel rejects polynomial 3 of the response. -/
theorem rejC4 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (cr : E.toEnv.call fw (kPoly E.toEnv.cd sg 3) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC4 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x25ec 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x286c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x2aec 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The kernel rejects polynomial 4 of the response. -/
theorem rejC5 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (cr : E.toEnv.call fw (kPoly E.toEnv.cd sg 4) = some (wordBytes 1)) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC5 E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x25ec 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x286c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x2aec 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x2d6c 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact cr) (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The six calls accepted: the path to 22039. -/
theorem decode_pathC (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (sg : Nat) (hsg : sg < 2^64)
    (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 B5 : List Nat)
    (c0 : E.toEnv.call fw (kHint E.toEnv.cd sg) = some B0) (l0 : B0.length = 192)
    (c1 : E.toEnv.call fw (kPoly E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call fw (kPoly E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048) :
    Run E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, mem, rds⟩ buf
      ⟨22039, 0x3520 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, d6 E sg mem B0 B1 B2 B3 B4 B5, 2048⟩ B5 := by
  have r := pDecodeC E impl helper hash fw C sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xc60 93) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x236c 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x25ec 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x286c 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x2aec 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x2d6c 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
  rw [l5] at r
  exact r

/-- A rejected hint section or a rejected polynomial: the frame returns false. -/
theorem decode_rejectC (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (callee : List Nat → Env3)
    (SC : SelfCall E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none ∨
      ∃ j, j < 5 ∧ ¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j))) :
    RunEnd E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, mem, rds⟩ buf
      (.ret (wordBytes 0)) := by
  obtain ⟨hh1, hh2⟩ := call_hint E fw callee SC sg
  have P := fun j => call_poly E fw callee SC sg j
  cases hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) with
  | none => exact rejC0 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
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
            · exact rejC5 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1
                c3 ok3.1 c4 ok4.1 ((P 4).2 z4)
          · exact rejC4 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1
              c3 ok3.1 ((P 3).2 z3)
        · exact rejC3 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rejC2 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1 ((P 1).2 z1)
    · exact rejC1 E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0 ((P 0).2 z0)

/-- The hint section and the five polynomials accepted: the stage reaches 22039 with the mask words,
    the forward blocks and c̃ in place. -/
theorem decode_acceptC (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (callee : List Nat → Env3)
    (SC : SelfCall E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat)
    (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨21652, sg :: fw :: 0x5617 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, mem, rds⟩ buf
        ⟨22039, 0x3520 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 6 → ∀ k, (wordAt M (3168 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 5 → BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) (readMem M (3360 + 2048 * j) 2048)) ∧
      (∀ i, i < 48 → M (13632 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3168 ∨ 13680 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x5650 ∧
      wordAt M 13600 = 48 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hint E fw callee SC sg).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (call_poly E fw callee SC sg 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (call_poly E fw callee SC sg 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (call_poly E fw callee SC sg 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (call_poly E fw callee SC sg 3).1 (hz 3 (by omega))
  obtain ⟨B5, c5, ok5, b5⟩ := (call_poly E fw callee SC sg 4).1 (hz 4 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, r5, mc, fr⟩ := d6_read E sg mem B0 B1 B2 B3 B4 B5 l0 ok1.1 ok2.1 ok3.1 ok4.1 ok5.1
  refine ⟨d6 E sg mem B0 B1 B2 B3 B4 B5, B5,
    decode_pathC E impl helper hash fw C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1
      c4 ok4.1 c5 ok5.1,
    d6_lt E sg mem hmem B0 B1 B2 B3 B4 B5 b0 b1 b2 b3 b4 b5, ?_, ?_, mc, fr, d6_fp E sg mem B0 B1 B2 B3 B4 B5,
    d6_len E sg mem B0 B1 B2 B3 B4 B5⟩
  · intro r hr6 k
    have e : wordAt (d6 E sg mem B0 B1 B2 B3 B4 B5) (3168 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3168 + 32 * r + i = 3168 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr6 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 := by omega
    rcases this with rfl | rfl | rfl | rfl | rfl
    · rw [show 3360 + 2048 * 0 = 3360 from rfl, r1]; exact ok1
    · rw [show 3360 + 2048 * 1 = 5408 from rfl, r2]; exact ok2
    · rw [show 3360 + 2048 * 2 = 7456 from rfl, r3]; exact ok3
    · rw [show 3360 + 2048 * 3 = 9504 from rfl, r4]; exact ok4
    · rw [show 3360 + 2048 * 4 = 11552 from rfl, r5]; exact ok5

/-! The entry. -/

/-- The calldata of `verify(bytes pk, bytes m, bytes signature, bytes ctx)` as the ABI decoder accepts
    it: four offsets after the selector, an empty first string, and the lengths and bounds of the three
    others. The bytes of a string start 32 bytes after its length word. -/
structure Abi4 (E : Env3) (po mo so co ml sl cl : Nat) : Prop where
  sel : selector E.toEnv.cd = 0x67874cf
  value : E.callvalue = 0
  size : E.cdsize < 2^64
  head : 132 ≤ E.cdsize
  hpo : cdword E.toEnv.cd 4 = po
  hmo : cdword E.toEnv.cd 36 = mo
  hso : cdword E.toEnv.cd 68 = so
  hco : cdword E.toEnv.cd 100 = co
  hpk : cdword E.toEnv.cd (4 + po) = 0
  hml : cdword E.toEnv.cd (4 + mo) = ml
  hsl : cdword E.toEnv.cd (4 + so) = sl
  hcl : cdword E.toEnv.cd (4 + co) = cl
  pob : 4 + po + 32 ≤ E.cdsize
  mob : 4 + mo + 32 + ml ≤ E.cdsize
  sob : 4 + so + 32 + sl ≤ E.cdsize
  cob : 4 + co + 32 + cl ≤ E.cdsize

/-- The four tests of the ABI decoder on one byte string: its offset word at `hd`, its length l. -/
theorem abi_arg (E : Env3) (hd o l : Nat) (ho : cdword E.toEnv.cd hd = o) (hl : cdword E.toEnv.cd (4 + o) = l)
    (hsz : E.cdsize < 2^64) (hb : 4 + o + 32 + l ≤ E.cdsize) :
    (if 0xffffffffffffffff < cdword E.toEnv.cd hd then 1 else 0) = 0 ∧
    (if (wslt (wadd (wadd 4 (cdword E.toEnv.cd hd)) 31) E.cdsize) = 0 then 1 else 0) = 0 ∧
    (if 0xffffffffffffffff < (cdword E.toEnv.cd (wadd 4 (cdword E.toEnv.cd hd))) then 1 else 0) = 0 ∧
    (if E.cdsize < (wadd (wadd (wadd 4 (cdword E.toEnv.cd hd)) (cdword E.toEnv.cd (wadd 4 (cdword E.toEnv.cd hd)))) 32)
      then 1 else 0) = 0 := by
  have w1 : wadd 4 o = 4 + o := Rec.wadd_small 4 o (by omega)
  have w2 : wadd (4 + o) 31 = 4 + o + 31 := Rec.wadd_small _ _ (by omega)
  have w3 : wadd (4 + o) l = 4 + o + l := Rec.wadd_small _ _ (by omega)
  have w4 : wadd (4 + o + l) 32 = 4 + o + l + 32 := Rec.wadd_small _ _ (by omega)
  rw [ho, w1, hl, w2, w3, w4]
  refine ⟨by rw [if_neg (by omega)], ?_, by rw [if_neg (by omega)], by rw [if_neg (by omega)]⟩
  rw [wslt_small _ _ (by omega) (by omega), if_pos (show 4 + o + 31 < E.cdsize by omega)]
  decide

/-- From the first byte of the runtime to the test of the signature length. -/
theorem entry_runC (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (po mo so co ml sl cl : Nat) (A : Abi4 E po mo so co ml sl cl) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨447, 686 :: wxor sl 0xced :: 0 :: cl :: ml :: (4 + mo + 32) :: (4 + so + 32) :: (4 + co + 32) :: 0x67874cf :: S,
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
  have r0 : Run E ⟨0, S, mem, rds⟩ buf ⟨39, S, mem, rds⟩ buf := by
    by_cases hs : E.self = impl
    · exact pHeadSelf E impl helper hash fw C S mem rds buf (by rw [if_pos hs]; decide) (by rw [hsel]; decide)
    · exact pHeadOther E impl helper hash fw C S mem rds buf (by rw [if_neg hs])
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po 0 A.hpo A.hpk h1 (by omega)
  obtain ⟨m1, m2, m3, m4⟩ := abi_arg E 36 mo ml A.hmo A.hml h1 h4
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl A.hso A.hsl h1 h5
  obtain ⟨c1, c2, c3, c4⟩ := abi_arg E 100 co cl A.hco A.hcl h1 h6
  have r := pEnterC E impl helper hash fw C S mem rds buf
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
abbrev e6c (E : Env3) (mem : Nat → Nat) (cl ml cx mx : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (writeMem (writeMem (mstore (mstore mem 64 128) 0x3e00 (wshl 240 cl)) 0x3e02
    ((List.range cl).map fun i => (E.toEnv.cd (cx + i)).toNat)) (wadd 0x3e02 cl)
    ((List.range ml).map fun i => (E.toEnv.cd (mx + i)).toNat)) 0x3da0 (wadd 66 (wadd cl ml))) 64
    (wadd (wadd cl ml) 0x3e02)) 0x8e0 1) 0x900 0

/-- A signature of 3,309 bytes and a context of at most 255 bytes: the run reaches the decode stage. -/
theorem entry_setupC (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (po mo so co ml cl : Nat) (A : Abi4 E po mo so co ml 3309 cl) (hcl : cl ≤ 255)
    (hcode : E.codehash helper = hash) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨21652, (4 + so + 32) :: fw :: 0x5617 :: (4 + so + 32) :: helper :: fw :: 584 :: 0x67874cf :: S,
        e6c E mem cl ml (4 + co + 32) (4 + mo + 32), rds⟩ buf := by
  have r1 := entry_runC E impl helper hash fw C po mo so co ml 3309 cl A S mem rds buf
  have r2 := pSetupC E impl helper hash fw C (wxor 3309 0xced) 0 cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf S (mstore mem 64 128) rds buf (by decide) (by rw [hcode]; exact wsub_self _) rfl
    (by rw [if_neg (by omega)])
  exact run_trans r1 r2

/-- From the end of the decode stage to the challenge stage, on the path of this entry. -/
theorem mu_runC (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (y0 y1 y2 y3 : Nat)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (tl : Nat) (htl : wordAt mem 0x3da0 = tl)
    (hlt : tl < 2^256) (h800 : tl ≠ 800) (out : List Nat)
    (hc : E.toEnv.call y1 (readMem (u1 E mem) 0x3dc0 tl) = some out) (hl : out.length = 136) :
    Run E ⟨22039, 0x3520 :: y0 :: y1 :: y2 :: 584 :: y3 :: S, mem, rds⟩ buf
      ⟨22241, 0x3520 :: y2 :: y0 :: y1 :: y3 :: S, u2 E mem out, 136⟩ out := by
  have e : wordAt (u1 E mem) 0x3da0 = tl := by
    rw [← htl]
    apply Rec.wordAt_congr
    intro j hj
    simp only [u1, u0]
    memr
  have r := pMuC E impl helper hash fw C y0 y1 y2 y3 S mem rds buf out
    (by show wsub (wordAt (u1 E mem) 0x3da0) 800 ≠ 0; rw [e]; exact wsub_ne _ _ hlt (by decide) h800)
    (by show E.toEnv.call y1 (readMem (u1 E mem) 0x3dc0 (wordAt (u1 E mem) 0x3da0)) = some out; rw [e]; exact hc)
    (by rw [hl]; decide)
  rw [hl] at r
  exact r

/-- The two bytes written in front of the context: zero and its length. -/
theorem shl240 : ∀ cl, cl < 256 → bt 0 (wshl 240 cl) = 0 ∧ bt 1 (wshl 240 cl) = cl := by decide +kernel

section
attribute [local irreducible] mstore writeMem readMem

/-- The memory at the decode stage: bytes, the transcript length, the transcript after tr (zero, the
    length of the context, the context, the message) at 15872, the return words 1 and 0. -/
theorem e6c_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (cl ml cx mx : Nat) (hcl : cl ≤ 255)
    (hml : ml < 2^64) :
    (∀ a, e6c E mem cl ml cx mx a < 256) ∧ wordAt (e6c E mem cl ml cx mx) 0x3da0 = 66 + cl + ml ∧
    (∀ i, i < 2 + cl + ml → e6c E mem cl ml cx mx (0x3e00 + i) =
      if i = 0 then 0 else if i = 1 then cl else if i < 2 + cl then (E.toEnv.cd (cx + (i - 2))).toNat
        else (E.toEnv.cd (mx + (i - 2 - cl))).toNat) ∧
    readMem (e6c E mem cl ml cx mx) 2272 32 = wordBytes 1 ∧ readMem (e6c E mem cl ml cx mx) 2304 32 = wordBytes 0 := by
  have e1 : wadd cl ml = cl + ml := Rec.wadd_small _ _ (by omega)
  have e2 : wadd 66 (cl + ml) = 66 + cl + ml := by rw [Rec.wadd_small _ _ (by omega)]; omega
  have e3 : wadd 0x3e02 cl = 0x3e02 + cl := Rec.wadd_small _ _ (by omega)
  refine ⟨?_, ?_, ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_⟩
  · simp only [e6c]
    repeat (first | exact hmem | apply Rec.mstore_lt | apply Rec.wm_lt | apply cdc_lt)
  · apply Rec.wordAt_bytes _ _ _ (by omega)
    intro j hj
    simp only [e6c, e1, e2, e3]
    memr
  · intro i hi
    simp only [e6c, e1, e2, e3]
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
    simp only [e6c, e1, e2, e3]
    memr
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e6c, e1, e2, e3]
    memr

end

/-- The transcript that the host hashes: tr, zero, the length of the context, the context, the message. -/
theorem transcript_eqC (E : Env3) (M1 : Nat → Nat) (key : Key) (msg ctx : Bytes) (htr : key.tr.length = 64)
    (hcl : ctx.length ≤ 255)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (22074 + 96 + i) = (key.tr.getD i 0).toNat)
    (hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x3e00 + i) =
      if i = 0 then 0 else if i = 1 then ctx.length else if i < 2 + ctx.length then (ctx.getD (i - 2) 0).toNat
        else (msg.getD (i - 2 - ctx.length) 0).toNat) :
    readMem (u1 E M1) 0x3dc0 (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat := by
  obtain ⟨t1, t2⟩ := u1_read E M1
  apply rm_of_getD _ _ _ _ (by simp [msgN, htr]; omega)
  intro i hi
  rw [getD_map_toNat]
  unfold msgN
  by_cases h : i < 64
  · rw [t1 i h, hx i h, getD_append_l _ _ _ _ (by rw [htr]; exact h)]
  · obtain ⟨k, rfl⟩ : ∃ k, i = 64 + k := ⟨i - 64, by omega⟩
    rw [show 0x3dc0 + (64 + k) = 0x3e00 + k by omega, t2 _ (by omega), hm1 _ (by omega),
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

/-- The word that this `verify` returns: 1 or 0. -/
def verdictC (b : Bool) : List Nat := wordBytes (if b = true then 1 else 0)

/-- From the challenge stage to RETURN, for any memory that holds µ at 2528, the address of the root key
    contract and the directory, and what the decode stage left: the blocks of the response, the hint
    masks, c̃ and the two return words. The frame returns the word 1 exactly when c̃ is the hash of µ
    followed by the w1 encoding. Both ways of computing µ end here, and so do both ways of drawing the
    challenge: `ST` is the challenge stage and the tail for the tape `Tp`. -/
theorem ctx_tail (key : Key) (H Tp : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (so : Nat) (msg sig ctx : Bytes) (hl : sig.length = 3309) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hr : Rows) (c : Nat → Nat)
    (hcc : sampleNoble .l65 (signs ((xofT H Tp).ball (sig.take 48))) (draws ((xofT H Tp).ball (sig.take 48))) = some c)
    (ST : ∀ c, sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c →
      StageTail E key H fw helper (4 + so + 32) dir ((sig.take 48).map UInt8.toNat) c)
    (M1 M2 : Nat → Nat) (rds2 : Nat) (buf2 : List Nat) (h48 : wordAt M1 13600 = 48)
    (hfa : 17696 ≤ wordAt M2 64) (hfb : wordAt M2 64 < 2^32)
    (hmask : ∀ r, r < 6 → ∀ k, (wordAt M1 (3168 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (hblk : ∀ j, j < 5 → BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd (4 + so + 32) j))) (readMem M1 (3360 + 2048 * j) 2048))
    (hct : ∀ i, i < 48 → M1 (13632 + i) = (E.toEnv.cd (4 + so + 32 + i)).toNat)
    (eok : readMem M1 2272 32 = wordBytes 1) (efail : readMem M1 2304 32 = wordBytes 0)
    (hM2 : ∀ a, M2 a < 256)
    (hmu : readMem M2 2528 64 = (H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64)
    (hroot : ∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0))
    (hdir : ∀ i, i < 160 → M2 (2368 + i) = E.extcode (E.sload 0) (22074 + i))
    (hkeep : ∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2592 ≤ a ∧ a < 15808) → M2 a = M1 a) :
    RunEnd E ⟨22241, [0x3520, fw, 4 + so + 32, helper, 0x67874cf], M2, rds2⟩ buf2
      (.ret (verdictC (decide (sig.take 48 = (xofT H Tp).hash
        ((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l65 key (fields .l65 sig) hr c) 48)))) := by
  generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at hmu
  -- the memory at the challenge stage
  have keep : ∀ a n, 2592 ≤ a → a + n ≤ 15808 → readMem (M2) a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have keepw : ∀ a, 2592 ≤ a → a + 32 ≤ 15808 → wordAt (M2) a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have hct2 : readMem (M2) 13632 48 = (sig.take 48).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have hc' : sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
      ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c := by
    rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
    exact hcc
  have hz : ∀ j, j < 5 → BlockOK (zN (fields .l65 sig) j) (readMem (M2) (3360 + 2048 * j) 2048) := by
    intro j hj
    rw [keep _ _ (by omega) (by omega)]
    apply blockOK_congr _ _ _ _ (hblk j hj)
    intro k hk
    rw [fields65]
    exact Dec.zcoef_noble _ _ j (kPoly_poly _ _ sig hl hs j hj) k hk
  have hS : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (wordAt (M2) (2336 + 32 * cc)) I =
      runCode (slabCode key 1 cc ++ dir cc) I := by
    intro cc hcc4 I
    have e : wordAt (M2) (2336 + 32 * cc) = addr cc := by
      apply word_of _ _ _ (X.addrLt cc)
      intro i hi
      cases cc with
      | zero => rw [hroot i hi, X.root]
      | succ n =>
        rw [show 2336 + 32 * (n + 1) + i = 2368 + (32 * n + i) by omega, hdir _ (by omega), X.root,
          ← Nat.add_assoc]
        exact X.dirAddr n (by omega) i hi
    rw [e]
    exact X.slab cc hcc4 I
  have r := ST c hc' (zN (fields .l65 sig)) hr [0x67874cf] M2 rds2 buf2 hM2 hct2
    (by rw [keepw _ (by omega) (by omega)]; exact h48) hfa hfb hz
    (fun r hr6 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr6 k) hS
  dsimp only at r
  -- the returned word
  have eok2 : readMem (M2) 2272 32 = wordBytes 1 := by
    rw [← eok]
    exact rm_ext _ _ _ _ _ (fun j hj => hkeep _ (Or.inl (by omega)))
  have efail2 : readMem (M2) 2304 32 = wordBytes 0 := by
    rw [← efail]
    exact rm_ext _ _ _ _ _ (fun j hj => hkeep _ (Or.inl (by omega)))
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

/-- The stage that computes µ, as the rest of the proof uses it: from the end of the decode stage to
    the challenge stage, with the first 64 bytes of H of the transcript at 2528, the address of the root
    key contract and the directory, and the memory of the decode stage elsewhere. The helper computes µ
    in one call when the transcript does not have 800 bytes (`mu_ne800`); the host computes it through
    its own sponge when it has (`mu_800` of Ctx800.lean). -/
def MuRun (E : Env3) (H : List Nat → List Nat) (key : Key) (helper fw so : Nat) (msg ctx : Bytes) : Prop :=
  ∀ (M1 : Nat → Nat) (rds : Nat) (buf : List Nat), (∀ a, M1 a < 256) →
    wordAt M1 0x3da0 = 66 + ctx.length + msg.length → wordAt M1 64 = 0x5650 →
    readMem (u1 E M1) 0x3dc0 (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat →
    ∃ M2 rds2 buf2, Run E ⟨22039, 0x3520 :: (4 + so + 32) :: helper :: fw :: 584 :: 0x67874cf :: [], M1, rds⟩ buf
        ⟨22241, [0x3520, fw, 4 + so + 32, helper, 0x67874cf], M2, rds2⟩ buf2 ∧
      (∀ a, M2 a < 256) ∧ readMem M2 2528 64 = (H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64 ∧
      (∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0)) ∧
      (∀ i, i < 160 → M2 (2368 + i) = E.extcode (E.sload 0) (22074 + i)) ∧
      (∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2592 ≤ a ∧ a < 15808) → M2 a = M1 a) ∧
      17696 ≤ wordAt M2 64 ∧ wordAt M2 64 < 2^32

/-- A transcript whose length is not 800: one call of the helper. -/
theorem mu_ne800 (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (so : Nat) (msg ctx : Bytes)
    (hlt : 66 + ctx.length + msg.length < 2^256) (h800 : 66 + ctx.length + msg.length ≠ 800) :
    MuRun E H key helper fw so msg ctx := by
  intro M1 rds buf hM1 tl hfp hT
  have r3 := mu_runC E impl helper hash fw X.host (4 + so + 32) helper fw 0x67874cf [] M1 rds buf
    (66 + ctx.length + msg.length) tl hlt h800 (H (readMem (u1 E M1) 0x3dc0 (66 + ctx.length + msg.length)))
    (X.shake _ (by rw [rm_length]; exact h800)) (X.shakeLen _)
  rw [hT] at r3
  generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at r3
  obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2_read E M1 hM1 (H Tm) (X.shakeBytes Tm) (by rw [X.shakeLen]; decide)
    (by rw [X.root]; exact X.codeBytes)
  have e64 : wordAt (u2 E M1 (H Tm)) 64 = 0x5650 := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
  refine ⟨u2 E M1 (H Tm), 136, H Tm, r3, hM2, ?_, hroot, hdir, fun a ha => hfr2 a (by omega) (by omega),
    by rw [e64]; decide, by rw [e64]; decide⟩
  apply rm_of_getD _ _ _ _ (by rw [List.length_take, X.shakeLen]; rfl)
  intro i hi
  rw [hmu i hi, getD_take' _ _ _ _ hi]

/-- `verify(bytes,bytes,bytes,bytes)` from the first byte of the runtime to RETURN, for either way of
    computing µ and for any tape `Tp` of the challenge whose challenge stage and tail are given. -/
theorem ctx_core (key : Key) (H Tp : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (hmu : MuRun E H key helper fw so msg ctx)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (ST : ∀ c, sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c →
      StageTail E key H fw helper (4 + so + 32) dir ((sig.take 48).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l65 (xofT H Tp) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') := by
  suffices h : RunEnd E ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) from h 0
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hmlt : msg.length < 2^64 := by have := A.mob; have := A.size; omega
  have A' : Abi4 E po mo so co msg.length 3309 ctx.length := hsl ▸ A
  have r1 := entry_setupC E impl helper hash fw X.host po mo so co msg.length ctx.length A' hcl X.helperHash []
    (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6c_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32) (4 + mo + 32)
    hcl hmlt
  rcases core_cases_x (xofT H Tp) key msg sig ctx b hb with ⟨hl, _⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hcc, rfl⟩
  · exact absurd hsl hl
  · -- the hint section is rejected
    have r2 := decode_rejectC E impl helper hash fw X.host callee X.self (4 + so + 32) hsg (4 + so + 32) helper fw
      0x67874cf [] (e6c E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 []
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
    have r2 := decode_rejectC E impl helper hash fw X.host callee X.self (4 + so + 32) hsg (4 + so + 32) helper fw
      0x67874cf [] (e6c E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 [] (Or.inr ⟨j, hj5, hnz⟩)
    exact run_end r1 r2
  · -- the comparison of c̃
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp, hl48⟩ := decode_acceptC E impl helper hash fw X.host callee X.self
      (4 + so + 32) hsg (4 + so + 32) helper fw 0x67874cf []
      (e6c E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) eb 0 [] hr
      (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn) ((good_iff _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x3da0 = 66 + ctx.length + msg.length := by
      rw [← elen]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x3e00 + i) =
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
    have hT := transcript_eqC E M1 key msg ctx X.trLen hcl (by rw [X.root]; exact X.dirTr) hm1
    obtain ⟨M2, rds2, buf2, r3, hM2, hmu2, hroot, hdir, hkeep, hfa, hfb⟩ := hmu M1 2048 o1 hM1 tl hfp hT
    -- from the challenge stage to RETURN
    have eok1 : readMem M1 2272 32 = wordBytes 1 := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => hfr1 _ (Or.inr (by omega)) (Or.inl (by omega)))
    have efail1 : readMem M1 2304 32 = wordBytes 0 := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => hfr1 _ (Or.inr (by omega)) (Or.inl (by omega)))
    have r4 := ctx_tail key H Tp E impl helper hash fw T callee addr dir X hTb hTl so msg sig ctx hl hs hr c hcc ST M1
      M2 rds2 buf2 hl48 hfa hfb (fun r hr6 k => hmask r hr6 k) hblk hct eok1 efail1 hM2 hmu2 hroot hdir hkeep
    exact run_end (run_trans (run_trans r1 r2) r3) r4

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ65X2 returns the verdict of the base model, for a signature
    of 3,309 bytes, a context of at most 255 bytes and a transcript whose length is not 800. -/
theorem dfq65x2_verify_ctx (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (h800 : 66 + ctx.length + msg.length ≠ 800)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : coreNoble .l65 (xofOf H) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  ctx_core key H H E impl helper hash fw T callee addr dir X X.shakeBytes (fun I => by rw [X.shakeLen]; decide)
    po mo so co msg sig ctx A hsl hcl
    (mu_ne800 key H E impl helper hash fw T callee addr dir X so msg ctx
      (by have := A.mob; have := A.size; omega) h800) hm hs hc
    (fun c hc' => stageTail_rec key H E impl helper hash fw T callee addr dir X (4 + so + 32)
      (by have := A.sob; have := A.size; omega) _ c hc') b hb

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ65X2 returns the verdict of `verifyNoble` on the public key
    whose expansion the key contracts hold, for an XOF that the helper computes. -/
theorem dfq65x2_verify_ctx_noble (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf X0 H) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 X0 pk = some key) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (h800 : 66 + ctx.length + msg.length ≠ 800)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : verifyNoble .l65 X0 pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') := by
  have hcl : ctx.length ≤ 255 := by
    unfold verifyNoble at hb
    simp only [bind, pure] at hb
    split at hb
    · cases hb
    · rename_i h
      simp only [Bool.or_eq_true, bne_iff_ne, decide_eq_true_eq, not_or, Nat.not_lt] at h
      exact h.2
  exact dfq65x2_verify_ctx key H E impl helper hash fw T callee addr dir X po mo so co msg sig ctx A hsl hcl h800 hm
    hs hc b (by rw [← core_xof X0 H hx]; exact verify_core X0 pk msg sig ctx key hkey b hb)

end MLDSA.KS.Host
