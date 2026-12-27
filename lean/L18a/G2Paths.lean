/- SPDX-License-Identifier: MIT
   The four self-call paths of the forward kernel of DFQ87G2, from the first byte of the kernel at kb.

   The kernel of DFQ87G2 is the kernel of DFQ87X2 (L5g, at 1010 in DFQ87X2) moved to kb = 35779: its
   two-byte addresses move with it (tools/l18a_gen.py). Kernel-relative layout: entry test 644, the
   87 response decoder `L5g.dec87B` [9, 3816), the transform JUMPDEST 3820 and `bodyB`, RETURN 9992,
   reject 9993, route 10002 (size 115: hint decoder at 11504; 160: draw at 10031; else raw), the draw
   path `L5g.draw87B` [10032, 11164), the lift JUMPDEST 11164, `liftB`, PUSH2 kb + 3820, JUMP at 11503.
   `G2Code87 E kb` lists the bytes that the response, draw and raw paths run. -/
import L18a.G3Paths

set_option autoImplicit false

namespace MLDSA.KS.L18a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd MLDSA.KS.Dec MLDSA.KS.Q MLDSA.KS.Deep
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.KS.L5g (ZRange87 DrawOK87 drawC87 drawC87_lt draw87_run draw87_words drawSeg87 draw87B dec87B)

/-- CALLDATACOPY(32, 32, 2048), then PUSH2 of the lift of the X2 layout, before its JUMP. -/
def rawOpsX87 (kb : Nat) : List Op := [.push 2 2048, .push 1 32, .push 1 32, .other 0x37, .push 2 (kb + 11164)]

/-- The bytes of the forward kernel of DFQ87X2's layout at kb that its response, draw and raw paths run. -/
structure G2Code87 (E : Env3) (kb : Nat) : Prop where
  entry : CodeAt E.toEnv.code kb ((assemble (entryOps kb)).map UInt8.toNat)
  entryJ : E.toEnv.code (kb + 8) = 0x57
  dec : CodeAt E.toEnv.code (kb + 9) dec87B
  push : CodeAt E.toEnv.code (kb + 3816) ((assemble [Op.push 2 (kb + 9993)]).map UInt8.toNat)
  pushJ : E.toEnv.code (kb + 3819) = 0x57
  bodyD : E.toEnv.jd (kb + 3820) = true
  bodyJ : E.toEnv.code (kb + 3820) = 0x5b
  body : CodeAt E.toEnv.code (kb + 3821) bodyB
  bodyR : E.toEnv.code (kb + 9992) = 0xf3
  rejD : E.toEnv.jd (kb + 9993) = true
  rejJ : E.toEnv.code (kb + 9993) = 0x5b
  rej : CodeAt E.toEnv.code (kb + 9994) ((assemble rejectOps).map UInt8.toNat)
  rejR : E.toEnv.code (kb + 10001) = 0xf3
  otherD : E.toEnv.jd (kb + 10002) = true
  otherJ : E.toEnv.code (kb + 10002) = 0x5b
  hint : CodeAt E.toEnv.code (kb + 10003) ((assemble (sizeOps 115 (kb + 11504))).map UInt8.toNat)
  hintJ : E.toEnv.code (kb + 10010) = 0x57
  draw : CodeAt E.toEnv.code (kb + 10011) ((assemble (sizeOps 160 (kb + 10031))).map UInt8.toNat)
  drawJ : E.toEnv.code (kb + 10018) = 0x57
  raw : CodeAt E.toEnv.code (kb + 10019) ((assemble (rawOpsX87 kb)).map UInt8.toNat)
  rawJ : E.toEnv.code (kb + 10030) = 0x56
  recD : E.toEnv.jd (kb + 10031) = true
  recJ : E.toEnv.code (kb + 10031) = 0x5b
  path : CodeAt E.toEnv.code (kb + 10032) draw87B
  liftD : E.toEnv.jd (kb + 11164) = true
  liftJ : E.toEnv.code (kb + 11164) = 0x5b
  lift : CodeAt E.toEnv.code (kb + 11165) liftB
  back : CodeAt E.toEnv.code (kb + 11500) ((assemble [Op.push 2 (kb + 3820)]).map UInt8.toNat)
  backJ : E.toEnv.code (kb + 11503) = 0x56

/-- The lift, then the transform from memory (the X2 layout). -/
theorem liftX87_ret (E : Env3) (kb : Nat) (hkb : kb + 11504 < 65536) (C : G2Code87 E kb) (S : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    ∃ B m', Reach3 E (.run ⟨kb + 11164, S, mem, rds⟩, m) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have s0 := reach3_step (st3_jumpdest E (kb + 11164) S mem rds m C.liftJ)
  obtain ⟨m1, s1⟩ := reach3_ops E liftOps hseg (kb + 11164 + 1) S mem rds m S (liftMem mem)
    (by rw [hbytes]; exact C.lift) (lift_run E.toEnv.cd S mem)
  rw [hlen', show kb + 11164 + 1 + 335 = kb + 11500 by omega] at s1
  obtain ⟨m2, s2⟩ := reach3_ops E [Op.push 2 (kb + 3820)] (by simp [Inv.plainB, evm1B]; omega) (kb + 11500)
    S (liftMem mem) rds m1 ((kb + 3820) :: S) (liftMem mem) C.back rfl
  rw [show kb + 11500 + (assemble [Op.push 2 (kb + 3820)]).length = kb + 11503 from rfl] at s2
  have s3 := reach3_step (st3_jump E (kb + 11503) (kb + 3820) S (liftMem mem) rds m2 C.backJ C.bodyD)
  obtain ⟨B, s4, hok⟩ := fwd_body_ret E.toEnv (kb + 3820) C.bodyJ
    (by rw [show kb + 3820 + 1 = kb + 3821 by omega]; exact C.body)
    (by rw [show kb + 3820 + 6172 = kb + 9992 by omega]; exact C.bodyR) S (liftMem mem) rds c (liftV c)
    (liftMem_word mem c hcq hraw)
    (by
      intro n hn i hi
      have hci := hcq (4 * n + i) (by omega)
      unfold liftV
      rcases rows n hn with ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ <;> rw [h1, h2] <;> omega)
    (by
      intro n hn i hi
      unfold liftV
      rcases rows n hn with ⟨h1, _, _⟩ | ⟨h1, _, _⟩ | ⟨h1, _, _⟩ <;> rw [h1] <;> omega)
  obtain ⟨m', s5⟩ := reach3_of_reach E _ m2 (.ret B) s4 (fun h => by cases h)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s5))), hok⟩

theorem rawX87_plain (kb : Nat) (hkb : kb + 11164 < 65536) : ∀ op ∈ rawOpsX87 kb, Plain3 op := by
  intro op hop
  simp only [rawOpsX87, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x37, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem rawX87_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) :
    run1 E (rawOpsX87 kb) (.running ⟨S, mem⟩, 0) = (.running ⟨(kb + 11164) :: S, rawMem E.toEnv.cd mem⟩, 2080) :=
  rfl

theorem to_otherX87 (E : Env3) (kb : Nat) (hkb : kb + 11504 < 65536) (C : G2Code87 E kb) (h644 : E.cdsize ≠ 644)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.run ⟨kb + 10003, S, mem, rds⟩, 0) := by
  have s1 := reach3_seg E (entryOps kb) (entry_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry
    (entry_run E kb S mem)
  rw [show (assemble (entryOps kb)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (kb + 8) (kb + 10002) _ S mem rds 0 C.entryJ
    (xor_ne 644 E.cdsize (fun h => h644 h.symm)) C.otherD)
  have s3 := reach3_step (st3_jumpdest E (kb + 10002) S mem rds 0 C.otherJ)
  exact reach3_trans s1 (reach3_trans s2 s3)

/-- The forward kernel of DFQ87G2 on one polynomial of the response (L5g's proof at kb). -/
theorem x87_response (E : Env3) (kb : Nat) (hkb : kb + 11504 < 65536) (C : G2Code87 E kb)
    (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) :=
  L5g.fwd87_response_at E kb (by omega) C.entry C.entryJ C.dec C.push C.pushJ C.bodyJ C.body C.bodyR C.rejJ C.rejD
    C.rej C.rejR hsz hz S mem rds

/-- The forward kernel of DFQ87G2 on a raw challenge. -/
theorem x87_raw (E : Env3) (kb : Nat) (hkb : kb + 11504 < 65536) (C : G2Code87 E kb)
    (h644 : E.cdsize ≠ 644) (h115 : E.cdsize ≠ 115) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  have s0 := to_otherX87 E kb hkb C h644 S mem rds
  have s4 := reach3_seg E (sizeOps 115 (kb + 11504)) (size_plain _ _ (by decide) (by omega)) (kb + 10003) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 115 (kb + 11504))).length = 7 from rfl, if_neg (fun h => h115 h.symm),
    show kb + 10003 + 7 = kb + 10010 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10010) (kb + 11504) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10031)) (size_plain _ _ (by decide) (by omega)) (kb + 10010 + 1) S mem rds 0
    _ _ 0 C.draw (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10031))).length = 7 from rfl, if_neg (fun h => h160 h.symm),
    show kb + 10010 + 1 + 7 = kb + 10018 by omega] at s6
  have s7 := reach3_step (st3_jumpi_no E (kb + 10018) (kb + 10031) S mem rds 0 C.drawJ)
  have s8 := reach3_seg E (rawOpsX87 kb) (rawX87_plain kb (by omega)) (kb + 10018 + 1) S mem rds 0 _ _ 2080 C.raw
    (rawX87_run E kb S mem)
  rw [show (assemble (rawOpsX87 kb)).length = 11 from rfl, show kb + 10018 + 1 + 11 = kb + 10030 by omega] at s8
  have s9 := reach3_step (st3_jump E (kb + 10030) (kb + 11164) S (rawMem E.toEnv.cd mem) rds 2080 C.rawJ C.liftD)
  obtain ⟨B, m', s10, hok⟩ := liftX87_ret E kb hkb C S (rawMem E.toEnv.cd mem) rds 2080 c hcq
    (fun n hn => by rw [rawMem_word _ _ n hn, hraw n hn])
  exact ⟨B, m', reach3_trans s0 (reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7
    (reach3_trans s8 (reach3_trans s9 s10)))))), hok⟩

/-- The forward kernel of DFQ87G2 on a draw record of 60 draws. -/
theorem x87_draw (E : Env3) (kb : Nat) (hkb : kb + 11504 < 65536) (C : G2Code87 E kb) (hsz : E.cdsize = 160)
    (js ss : Nat → Nat) (hrec : ∀ i, i < 60 → DrawOK87 E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC87 js ss) B := by
  have hbytes := eqNL_eq _ _ L5g.draw87_bytes
  have hlen := L5g.draw87_len
  have s0 := to_otherX87 E kb hkb C (by rw [hsz]; decide) S mem rds
  have s4 := reach3_seg E (sizeOps 115 (kb + 11504)) (size_plain _ _ (by decide) (by omega)) (kb + 10003) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 115 (kb + 11504))).length = 7 from rfl, if_neg (by rw [hsz]; decide),
    show kb + 10003 + 7 = kb + 10010 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10010) (kb + 11504) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10031)) (size_plain _ _ (by decide) (by omega)) (kb + 10010 + 1) S mem rds 0
    _ _ 0 C.draw (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10031))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10010 + 1 + 7 = kb + 10018 by omega] at s6
  have s7 := reach3_step (st3_jumpi_yes E (kb + 10018) (kb + 10031) 1 S mem rds 0 C.drawJ (by decide) C.recD)
  have s8 := reach3_step (st3_jumpdest E (kb + 10031) S mem rds 0 C.recJ)
  obtain ⟨mem', m1, hrun, hinv⟩ := draw87_run E js ss hrec S mem 0 hmem
  have s9 := reach3_seg E drawSeg87 (seg3OK_sound drawSeg87 L5g.draw87_plain) (kb + 10031 + 1) S mem rds 0 _ _ m1
    (by rw [hbytes, show kb + 10031 + 1 = kb + 10032 by omega]; exact C.path) hrun
  rw [hlen, show kb + 10031 + 1 + 1132 = kb + 11164 by omega] at s9
  obtain ⟨B, m', s10, hok⟩ := liftX87_ret E kb hkb C
    (cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S) mem' rds m1
    (drawC87 js ss) (fun k _ => drawC87_lt js ss k) (draw87_words mem' js ss hinv)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7
    (reach3_trans s8 (reach3_trans s9 s10)))))), hok⟩

/-- From the first byte of the kernel to the first byte of the hint decoder (size 115). -/
theorem to_hintsX87 (E : Env3) (kb : Nat) (hkb : kb + 11504 < 65536) (C : G2Code87 E kb)
    (hdD : E.toEnv.jd (kb + 11504) = true) (hsz : E.cdsize = 115) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.run ⟨kb + 11504, S, mem, rds⟩, 0) := by
  have s0 := to_otherX87 E kb hkb C (by rw [hsz]; decide) S mem rds
  have s4 := reach3_seg E (sizeOps 115 (kb + 11504)) (size_plain _ _ (by decide) (by omega)) (kb + 10003) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 115 (kb + 11504))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10003 + 7 = kb + 10010 by omega] at s4
  have s5 := reach3_step (st3_jumpi_yes E (kb + 10010) (kb + 11504) 1 S mem rds 0 C.hintJ (by decide) hdD)
  exact reach3_trans s0 (reach3_trans s4 s5)

end MLDSA.KS.L18a
