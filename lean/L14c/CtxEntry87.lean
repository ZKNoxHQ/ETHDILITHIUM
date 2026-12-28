/- SPDX-License-Identifier: MIT
   L14c: `verify(bytes,bytes,bytes,bytes)` of DFQ87X2, the entry with a context, from the first byte of the
   runtime to the challenge stage (port of L5h/CtxEntry44.lean to ML-DSA-87, on the path pieces `pEnterC`,
   `pSetupC`, `pDecodeC`, `pRejectC0`-`pRejectC7`, `pDirC`, `pMuC` of L14c/H87XCtx.lean).

   The entry decodes four byte strings (key argument, message, signature, context; calldata predicate
   `Host.Abi4`, selector 0x067874cf), and for a signature of 4,627 bytes and a context of at most 255 bytes
   writes the transcript tr, 0, the length of the context, the context, the message, then runs the stages of
   `verify(bytes,bytes32,bytes)` with other return addresses on the stack.

   rejC*_87, decode_pathC87, decode_rejectC87, decode_acceptC87: L5k's decode stage on this path (a
     rejection returns the word 0).
   entry_runC87, entry_setupC87, e6c87_read: the entry up to the decode stage and its memory.
   mu_runC87: from the decode stage to the challenge stage at 22310 when the transcript is not 800 bytes long.
   transcript_eqC87: the transcript is `msgN key.tr ctx msg`. -/
import L5k.Verify87
import L14c.H87XCtx
import MLDSA.KS.Host.Ctx

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (Abi4 abi_arg false_ret marker rm_of_getD wordBytes_getD wordBytes_length cdc_lt cd_idx shl240
  wslt_small wsub_ne getD_map_toNat getD_append_l getD_append_r toNat_ofNat)
open MLDSA.KS.Dec (bt selector zcoef)
open MLDSA.KS.L5g (ZRange87)

/-! The decode stage on the paths of this entry. -/

/-- The stack at the decode stage. -/
abbrev dstkC87 (sg fw y2 y3 y4 y5 : Nat) (S : List Nat) : List Nat :=
  sg :: fw :: 0x5651 :: y2 :: y3 :: y4 :: 584 :: y5 :: S

theorem rejC0_87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (cr : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC0 E impl helper hash fw T C X sg fw y2 y3 y4 y5 S mem rds buf  (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC1_87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC1 E impl helper hash fw T C X sg fw y2 y3 y4 y5 S mem rds buf B0 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC2_87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC2 E impl helper hash fw T C X sg fw y2 y3 y4 y5 S mem rds buf B0 B1 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC3_87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC3 E impl helper hash fw T C X sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC4_87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC4 E impl helper hash fw T C X sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x373c 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC5_87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC5 E impl helper hash fw T C X sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x373c 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x39bc 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC6_87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 B5 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 5) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC6 E impl helper hash fw T C X sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x373c 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x39bc 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
    (by show E.toEnv.call fw (readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 0x3c3c 644) = _; rw [in6 E sg mem B0 B1 B2 B3 B4 B5]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

theorem rejC7_87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (B0 B1 B2 B3 B4 B5 B6 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048)
    (c6 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 5) = some B6) (l6 : B6.length = 2048)
    (cr : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 6) = some (wordBytes 1)) :
    RunEnd E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  have r := pRejectC7 E impl helper hash fw T C X sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 (wordBytes 1)
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x373c 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x39bc 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
    (by show E.toEnv.call fw (readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 0x3c3c 644) = _; rw [in6 E sg mem B0 B1 B2 B3 B4 B5]; exact c6) (by rw [l6]; decide)
    (by show E.toEnv.call fw (readMem (d7 E sg mem B0 B1 B2 B3 B4 B5 B6) 0x3ebc 644) = _; rw [in7 E sg mem B0 B1 B2 B3 B4 B5 B6]; exact cr)
    (by decide) (by decide) (by decide) (marker _)
  rw [false_ret] at r
  exact r

/-- The eight calls accepted: the path to 22097. -/
theorem decode_pathC87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E) (sg : Nat)
    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (B0 B1 B2 B3 B4 B5 B6 B7 : List Nat)
    (c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)
    (c1 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 0) = some B1) (l1 : B1.length = 2048)
    (c2 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 1) = some B2) (l2 : B2.length = 2048)
    (c3 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 2) = some B3) (l3 : B3.length = 2048)
    (c4 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 3) = some B4) (l4 : B4.length = 2048)
    (c5 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 4) = some B5) (l5 : B5.length = 2048)
    (c6 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 5) = some B6) (l6 : B6.length = 2048)
    (c7 : E.toEnv.call fw (kPoly87 E.toEnv.cd sg 6) = some B7) (l7 : B7.length = 2048) :
    Run E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
      ⟨22097, 0x4660 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7, 2048⟩ B7 := by
  have r := pDecodeC E impl helper hash fw T C X sg fw y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 B7
    (by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0) (by rw [l0]; decide)
    (by show E.toEnv.call fw (readMem (d1 E sg mem B0) 0x2fbc 644) = _; rw [in1 E sg mem B0]; exact c1) (by rw [l1]; decide)
    (by show E.toEnv.call fw (readMem (d2 E sg mem B0 B1) 0x323c 644) = _; rw [in2 E sg mem B0 B1]; exact c2) (by rw [l2]; decide)
    (by show E.toEnv.call fw (readMem (d3 E sg mem B0 B1 B2) 0x34bc 644) = _; rw [in3 E sg mem B0 B1 B2]; exact c3) (by rw [l3]; decide)
    (by show E.toEnv.call fw (readMem (d4 E sg mem B0 B1 B2 B3) 0x373c 644) = _; rw [in4 E sg mem B0 B1 B2 B3]; exact c4) (by rw [l4]; decide)
    (by show E.toEnv.call fw (readMem (d5 E sg mem B0 B1 B2 B3 B4) 0x39bc 644) = _; rw [in5 E sg mem B0 B1 B2 B3 B4]; exact c5) (by rw [l5]; decide)
    (by show E.toEnv.call fw (readMem (d6 E sg mem B0 B1 B2 B3 B4 B5) 0x3c3c 644) = _; rw [in6 E sg mem B0 B1 B2 B3 B4 B5]; exact c6) (by rw [l6]; decide)
    (by show E.toEnv.call fw (readMem (d7 E sg mem B0 B1 B2 B3 B4 B5 B6) 0x3ebc 644) = _; rw [in7 E sg mem B0 B1 B2 B3 B4 B5 B6]; exact c7) (by rw [l7]; decide)
  rw [l7] at r
  exact r

section
attribute [local irreducible] mstore writeMem readMem

theorem decode_rejectC87 (HS : Hint87Spec) (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E)
    (callee : List Nat → Env3) (SC : SelfCall87 E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = none ∨
      ∃ j, j < 7 ∧ ¬ ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j))) :
    RunEnd E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes 0)) := by
  obtain ⟨hh1, hh2⟩ := call_hint87 HS E fw callee SC sg
  have P := fun j => call_poly87 E fw callee SC sg j
  cases hn : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) with
  | none => exact rejC0_87 E impl helper hash fw T C X sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
  | some hr =>
    obtain ⟨B0, c0, l0, -, -⟩ := hh1 hr hn
    by_cases z0 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 0))
    · obtain ⟨B1, c1, ok1, -⟩ := (P 0).1 z0
      by_cases z1 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 1))
      · obtain ⟨B2, c2, ok2, -⟩ := (P 1).1 z1
        by_cases z2 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 2))
        · obtain ⟨B3, c3, ok3, -⟩ := (P 2).1 z2
          by_cases z3 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 3))
          · obtain ⟨B4, c4, ok4, -⟩ := (P 3).1 z3
            by_cases z4 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 4))
            · obtain ⟨B5, c5, ok5, -⟩ := (P 4).1 z4
              by_cases z5 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 5))
              · obtain ⟨B6, c6, ok6, -⟩ := (P 5).1 z5
                by_cases z6 : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg 6))
                · obtain ⟨B7, c7, ok7, -⟩ := (P 6).1 z6
                  exfalso
                  rcases h with h | ⟨j, hj, hz⟩
                  · rw [hn] at h; cases h
                  · have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 := by omega
                    rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl
                    · exact hz z0
                    · exact hz z1
                    · exact hz z2
                    · exact hz z3
                    · exact hz z4
                    · exact hz z5
                    · exact hz z6
                · exact rejC7_87 E impl helper hash fw T C X sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1 c5 ok5.1 c6 ok6.1
                    ((P 6).2 z6)
              · exact rejC6_87 E impl helper hash fw T C X sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1 c5 ok5.1
                  ((P 5).2 z5)
            · exact rejC5_87 E impl helper hash fw T C X sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1
                ((P 4).2 z4)
          · exact rejC4_87 E impl helper hash fw T C X sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1
              ((P 3).2 z3)
        · exact rejC3_87 E impl helper hash fw T C X sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rejC2_87 E impl helper hash fw T C X sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1
          ((P 1).2 z1)
    · exact rejC1_87 E impl helper hash fw T C X sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0
        ((P 0).2 z0)

/-- The hint section and the seven polynomials accepted (the context entry): the stage reaches 22097 with the mask words,
    the forward blocks and c̃ in place. -/
theorem decode_acceptC87 (HS : Hint87Spec) (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (X : HostCode87X E)
    (callee : List Nat → Env3) (SC : SelfCall87 E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)
    (S : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 7 → ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨21637, dstkC87 sg fw y2 y3 y4 y5 S, mem, rds⟩ buf
        ⟨22097, 0x4660 :: y2 :: y3 :: y4 :: 584 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 8 → ∀ k, (wordAt M (3424 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 7 → BlockOK (zcoef (cdOfL (kPoly87 E.toEnv.cd sg j))) (readMem M (3680 + 2048 * j) 2048)) ∧
      (∀ i, i < 64 → M (18048 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3424 ∨ 18112 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x8fa0 ∧
      wordAt M 18016 = 64 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hint87 HS E fw callee SC sg).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (call_poly87 E fw callee SC sg 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (call_poly87 E fw callee SC sg 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (call_poly87 E fw callee SC sg 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (call_poly87 E fw callee SC sg 3).1 (hz 3 (by omega))
  obtain ⟨B5, c5, ok5, b5⟩ := (call_poly87 E fw callee SC sg 4).1 (hz 4 (by omega))
  obtain ⟨B6, c6, ok6, b6⟩ := (call_poly87 E fw callee SC sg 5).1 (hz 5 (by omega))
  obtain ⟨B7, c7, ok7, b7⟩ := (call_poly87 E fw callee SC sg 6).1 (hz 6 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, r5, r6, r7, mc, fr⟩ := d8_read E sg mem B0 B1 B2 B3 B4 B5 B6 B7 l0 ok1.1 ok2.1 ok3.1 ok4.1 ok5.1 ok6.1 ok7.1
  refine ⟨d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7, B7,
    decode_pathC87 E impl helper hash fw T C X sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 B6 B7 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1 c4 ok4.1 c5 ok5.1 c6 ok6.1 c7 ok7.1,
    d8_lt E sg mem hmem B0 B1 B2 B3 B4 B5 B6 B7 b0 b1 b2 b3 b4 b5 b6 b7, ?_, ?_, mc, fr, d8_fp E sg mem B0 B1 B2 B3 B4 B5 B6 B7,
    d8_len E sg mem B0 B1 B2 B3 B4 B5 B6 B7⟩
  · intro r hr8 k
    have e : wordAt (d8 E sg mem B0 B1 B2 B3 B4 B5 B6 B7) (3424 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3424 + 32 * r + i = 3424 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr8 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 := by omega
    rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · rw [show 3680 + 2048 * 0 = 3680 from rfl, r1]; exact ok1
    · rw [show 3680 + 2048 * 1 = 5728 from rfl, r2]; exact ok2
    · rw [show 3680 + 2048 * 2 = 7776 from rfl, r3]; exact ok3
    · rw [show 3680 + 2048 * 3 = 9824 from rfl, r4]; exact ok4
    · rw [show 3680 + 2048 * 4 = 11872 from rfl, r5]; exact ok5
    · rw [show 3680 + 2048 * 5 = 13920 from rfl, r6]; exact ok6
    · rw [show 3680 + 2048 * 6 = 15968 from rfl, r7]; exact ok7

end

/-! The entry. -/

/-- From the first byte of the runtime to the test of the signature length. -/
theorem entry_runC87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (X : HostCode87X E) (po mo so co ml sl cl : Nat) (A : Abi4 E po mo so co ml sl cl) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨447, 659 :: wxor sl 0x1213 :: 0 :: cl :: ml :: (4 + mo + 32) :: (4 + so + 32) :: (4 + co + 32) :: 0x67874cf :: S,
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
    · exact pHeadSelf E impl helper hash fw T C S mem rds buf (by rw [if_pos hs]; decide) (by rw [hsel]; decide)
    · exact pHeadOther E impl helper hash fw T C S mem rds buf (by rw [if_neg hs])
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po 0 A.hpo A.hpk h1 (by omega)
  obtain ⟨m1, m2, m3, m4⟩ := abi_arg E 36 mo ml A.hmo A.hml h1 h4
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl A.hso A.hsl h1 h5
  obtain ⟨c1, c2, c3, c4⟩ := abi_arg E 100 co cl A.hco A.hcl h1 h6
  have r := pEnterC E impl helper hash fw T C X S mem rds buf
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
abbrev e6c87 (E : Env3) (mem : Nat → Nat) (cl ml cx mx : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (writeMem (writeMem (mstore (mstore mem 64 128) 0x4f40 (wshl 240 cl)) 0x4f42
    ((List.range cl).map fun i => (E.toEnv.cd (cx + i)).toNat)) (wadd 0x4f42 cl)
    ((List.range ml).map fun i => (E.toEnv.cd (mx + i)).toNat)) 0x4ee0 (wadd 66 (wadd cl ml))) 64
    (wadd (wadd cl ml) 0x4f42)) 0x8e0 1) 0x900 0

/-- A signature of 4,627 bytes and a context of at most 255 bytes: the run reaches the decode stage. -/
theorem entry_setupC87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (X : HostCode87X E) (po mo so co ml cl : Nat) (A : Abi4 E po mo so co ml 4627 cl) (hcl : cl ≤ 255)
    (hcode : E.codehash helper = hash) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨21637, dstkC87 (4 + so + 32) fw (4 + so + 32) helper fw 0x67874cf S,
        e6c87 E mem cl ml (4 + co + 32) (4 + mo + 32), rds⟩ buf := by
  have r1 := entry_runC87 E impl helper hash fw T C X po mo so co ml 4627 cl A S mem rds buf
  have r2 := pSetupC E impl helper hash fw T C X (wxor 4627 0x1213) 0 cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf S (mstore mem 64 128) rds buf (by decide) (by rw [hcode]; exact Nat.xor_self _) rfl
    (by rw [if_neg (by omega)])
  exact run_trans r1 r2

/-- From the end of the decode stage to the challenge stage, on the path of this entry, for a transcript
    whose length is not 800 and a root contract of 23,842 bytes. -/
theorem mu_runC87 (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (X : HostCode87X E) (y0 y1 y2 y3 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : xs (E.sload 0) = 23842) (tl : Nat) (htl : wordAt mem 0x4ee0 = tl) (hlt : tl < 2^256)
    (h800 : tl ≠ 800) (out : List Nat) (hc : E.toEnv.call y1 (readMem (u1 E mem) 0x4f00 tl) = some out)
    (hl : out.length = 136) :
    Run5 E xs ⟨22097, 0x4660 :: y0 :: y1 :: y2 :: 584 :: y3 :: S, mem, rds⟩ buf
      ⟨22310, 0x4660 :: y2 :: y0 :: y1 :: y3 :: S, u2 E mem out, 136⟩ out := by
  have e : wordAt (u1 E mem) 0x4ee0 = tl := by
    rw [← htl]
    apply Rec.wordAt_congr
    intro j hj
    simp only [u1, u0]
    memr
  have r1 := run5_of_run E xs (pDirC E impl helper hash fw T C X y0 y1 y2 y3 S mem rds buf)
  have r2 := dir_extsize E xs impl helper hash fw T C
    (0x5d22 :: E.sload 0 :: y0 :: y1 :: y2 :: 0x4660 :: y3 :: S) mem rds buf (E.sload 0)
  have r3 := pMuC E impl helper hash fw T C X (xs (E.sload 0)) (E.sload 0) y0 y1 y2 y3 S mem rds buf out
    (by rw [hsz]; decide)
    (by show wsub (wordAt (u1 E mem) 0x4ee0) 800 ≠ 0; rw [e]; exact wsub_ne _ _ hlt (by decide) h800)
    (by show E.toEnv.call y1 (readMem (u1 E mem) 0x4f00 (wordAt (u1 E mem) 0x4ee0)) = some out; rw [e]; exact hc)
    (by rw [hl]; decide)
  rw [hl] at r3
  exact run5_trans r1 (run5_trans r2 (run5_of_run E xs r3))

section
attribute [local irreducible] mstore writeMem readMem

/-- The memory at the decode stage: bytes, the transcript length, the transcript after tr (zero, the
    length of the context, the context, the message) at 20288, the return words 1 and 0. -/
theorem e6c87_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (cl ml cx mx : Nat) (hcl : cl ≤ 255)
    (hml : ml < 2^64) :
    (∀ a, e6c87 E mem cl ml cx mx a < 256) ∧ wordAt (e6c87 E mem cl ml cx mx) 0x4ee0 = 66 + cl + ml ∧
    (∀ i, i < 2 + cl + ml → e6c87 E mem cl ml cx mx (0x4f40 + i) =
      if i = 0 then 0 else if i = 1 then cl else if i < 2 + cl then (E.toEnv.cd (cx + (i - 2))).toNat
        else (E.toEnv.cd (mx + (i - 2 - cl))).toNat) ∧
    readMem (e6c87 E mem cl ml cx mx) 2272 32 = wordBytes 1 ∧
    readMem (e6c87 E mem cl ml cx mx) 2304 32 = wordBytes 0 := by
  have e1 : wadd cl ml = cl + ml := Rec.wadd_small _ _ (by omega)
  have e2 : wadd 66 (cl + ml) = 66 + cl + ml := by rw [Rec.wadd_small _ _ (by omega)]; omega
  have e3 : wadd 0x4f42 cl = 0x4f42 + cl := Rec.wadd_small _ _ (by omega)
  refine ⟨?_, ?_, ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_, rm_of_getD _ _ _ _ (wordBytes_length _) ?_⟩
  · simp only [e6c87]
    repeat (first | exact hmem | apply Rec.mstore_lt | apply Rec.wm_lt | apply cdc_lt)
  · apply Rec.wordAt_bytes _ _ _ (by omega)
    intro j hj
    simp only [e6c87, e1, e2, e3]
    memr
  · intro i hi
    simp only [e6c87, e1, e2, e3]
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
    simp only [e6c87, e1, e2, e3]
    memr
  · intro i hi
    rw [wordBytes_getD _ i hi]
    simp only [e6c87, e1, e2, e3]
    memr

end

/-- The transcript that the host hashes: tr, zero, the length of the context, the context, the message. -/
theorem transcript_eqC87 (E : Env3) (M1 : Nat → Nat) (key : Key) (msg ctx : Bytes) (htr : key.tr.length = 64)
    (hcl : ctx.length ≤ 255)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (23618 + 160 + i) = (key.tr.getD i 0).toNat)
    (hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x4f40 + i) =
      if i = 0 then 0 else if i = 1 then ctx.length else if i < 2 + ctx.length then (ctx.getD (i - 2) 0).toNat
        else (msg.getD (i - 2 - ctx.length) 0).toNat) :
    readMem (u1 E M1) 0x4f00 (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat := by
  obtain ⟨t1, t2⟩ := u1_read E M1
  apply rm_of_getD _ _ _ _ (by simp [msgN, htr]; omega)
  intro i hi
  rw [getD_map_toNat]
  unfold msgN
  by_cases h : i < 64
  · rw [t1 i h, hx i h, getD_append_l _ _ _ _ (by rw [htr]; exact h)]
  · obtain ⟨k, rfl⟩ : ∃ k, i = 64 + k := ⟨i - 64, by omega⟩
    rw [show 0x4f00 + (64 + k) = 0x4f40 + k by omega, t2 _ (by omega), hm1 _ (by omega),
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

end MLDSA.KS.H87
