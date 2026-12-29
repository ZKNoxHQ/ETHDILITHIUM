/- SPDX-License-Identifier: MIT
   L20a: the forward kernel of DFQ44X2 (L5c/L5e, proved at runtime 1009) **at any base**, for DFQ44G2, whose
   kernel is DFQ44X2's moved by +36336 (runtime [37345, 49603); every jump target of the kernel moved by the same
   amount, checked by tools/l20a_gen.py and, on the runtime image, by L20a/Code2.lean).

   `X2Code44 E kb` lists, with kb the byte after the kernel's JUMPDEST (1010 in DFQ44X2, 37346 in DFQ44G2), the
   bytes that the response, draw and raw paths run (offsets from kb; DFQ44X2 address − 1010):
   - the size test [0, 9) (CALLDATASIZE = 582, else jump to the route at 10398);
   - the response decoder `L5e.dec44B` at 9 (4203 bytes, position independent), PUSH2 10389 JUMPI at 4212;
   - the NTT body: JUMPDEST at 4216, `bodyB` at 4217, RETURN at 10388 (`Fwd.fwd_body_ret`);
   - the rejection at 10389 (JUMPDEST, `rejectOps`, RETURN);
   - the route at 10398 (116: hint decoder at 11521; 160: draw record at 10427; else the raw challenge);
   - the draw path `L5e.draw44B` at 10428, the lift `liftB` at 11182, then PUSH2 4216 JUMP at 11517.
   The theorems are L5c's `fwd44_raw` / `fwd44_lift_ret`, L5e's `fwd44_response` / `fwd44_draw`, with every address
   kb + offset (the proofs are theirs). -/
import L5e.Draw44
import L5e.Kernel44
import MLDSA.KS.Deep.Kernel

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.KS.Dec (selector sizeOps size_plain size_run rawMem rawMem_word xor_ne rejectOps reject_run reject_bytes
  push_plain push_run asm_length)
open MLDSA.KS.L5e (ZRange44 DrawOK44 drawC44 drawC44_lt draw44_run draw44_words drawSeg44 draw44B flag44_zero
  accE44 dec44Stk sval44 MASK44 store_in44 vOf44 vOf44_bounds vOf44_cong zcoef44 dec44Ops dec44B dec44_code dec44_run
  dec44_read sval44_lt decStores44)

/-- The head of the kernel: CALLDATASIZE, PUSH2 582, XOR, PUSH2 of the route (then JUMPI). -/
def entryOpsX (kb : Nat) : List Op := [.other 0x36, .push 2 582, .xor, .push 2 (kb + 10398)]

/-- CALLDATACOPY(32, 32, 2048), then PUSH2 of the lift, before its JUMP. -/
def rawOpsX (kb : Nat) : List Op := [.push 2 2048, .push 1 32, .push 1 32, .other 0x37, .push 2 (kb + 11181)]

/-- **The bytes of DFQ44X2's forward kernel at kb** that its response, draw and raw paths run. -/
structure X2Code44 (E : Env3) (kb : Nat) : Prop where
  entry : CodeAt E.toEnv.code kb ((assemble (entryOpsX kb)).map UInt8.toNat)
  entryJ : E.toEnv.code (kb + 8) = 0x57
  dec : CodeAt E.toEnv.code (kb + 9) dec44B
  push : CodeAt E.toEnv.code (kb + 4212) ((assemble [Op.push 2 (kb + 10389)]).map UInt8.toNat)
  pushJ : E.toEnv.code (kb + 4215) = 0x57
  bodyD : E.toEnv.jd (kb + 4216) = true
  bodyJ : E.toEnv.code (kb + 4216) = 0x5b
  body : CodeAt E.toEnv.code (kb + 4217) bodyB
  bodyR : E.toEnv.code (kb + 10388) = 0xf3
  rejD : E.toEnv.jd (kb + 10389) = true
  rejJ : E.toEnv.code (kb + 10389) = 0x5b
  rej : CodeAt E.toEnv.code (kb + 10390) ((assemble rejectOps).map UInt8.toNat)
  rejR : E.toEnv.code (kb + 10397) = 0xf3
  otherD : E.toEnv.jd (kb + 10398) = true
  otherJ : E.toEnv.code (kb + 10398) = 0x5b
  hint : CodeAt E.toEnv.code (kb + 10399) ((assemble (sizeOps 116 (kb + 11521))).map UInt8.toNat)
  hintJ : E.toEnv.code (kb + 10406) = 0x57
  draw : CodeAt E.toEnv.code (kb + 10407) ((assemble (sizeOps 160 (kb + 10427))).map UInt8.toNat)
  drawJ : E.toEnv.code (kb + 10414) = 0x57
  raw : CodeAt E.toEnv.code (kb + 10415) ((assemble (rawOpsX kb)).map UInt8.toNat)
  rawJ : E.toEnv.code (kb + 10426) = 0x56
  recD : E.toEnv.jd (kb + 10427) = true
  recJ : E.toEnv.code (kb + 10427) = 0x5b
  path : CodeAt E.toEnv.code (kb + 10428) draw44B
  liftD : E.toEnv.jd (kb + 11181) = true
  liftJ : E.toEnv.code (kb + 11181) = 0x5b
  lift : CodeAt E.toEnv.code (kb + 11182) liftB
  back : CodeAt E.toEnv.code (kb + 11517) ((assemble [Op.push 2 (kb + 4216)]).map UInt8.toNat)
  backJ : E.toEnv.code (kb + 11520) = 0x56

theorem entryX_plain (kb : Nat) (hkb : kb + 10398 < 65536) : ∀ op ∈ entryOpsX kb, Plain3 op := by
  intro op hop
  simp only [entryOpsX, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl
  · exact Or.inr ⟨0x36, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨trivial, rfl⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem entryX_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) :
    run1 E (entryOpsX kb) (.running ⟨S, mem⟩, 0) =
      (.running ⟨(kb + 10398) :: wxor 582 E.cdsize :: S, mem⟩, 0) := rfl

theorem rawX_plain (kb : Nat) (hkb : kb + 11181 < 65536) : ∀ op ∈ rawOpsX kb, Plain3 op := by
  intro op hop
  simp only [rawOpsX, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x37, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem rawX_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) :
    run1 E (rawOpsX kb) (.running ⟨S, mem⟩, 0) = (.running ⟨(kb + 11181) :: S, rawMem E.toEnv.cd mem⟩, 2080) := rfl

/-! The challenge lift and the transform (L5c's `fwd44_lift_ret` at kb). -/

theorem liftX_ret (E : Env3) (kb : Nat) (hkb : kb + 11521 < 65536) (C : X2Code44 E kb) (S : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    ∃ B m', Reach3 E (.run ⟨kb + 11181, S, mem, rds⟩, m) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have s0 := reach3_step (st3_jumpdest E (kb + 11181) S mem rds m C.liftJ)
  obtain ⟨m1, s1⟩ := Deep.reach3_ops E liftOps hseg (kb + 11181 + 1) S mem rds m S (liftMem mem)
    (by rw [hbytes, show kb + 11181 + 1 = kb + 11182 by omega]; exact C.lift) (lift_run E.toEnv.cd S mem)
  rw [hlen', show kb + 11181 + 1 + 335 = kb + 11517 by omega] at s1
  obtain ⟨m2, s2⟩ := Deep.reach3_ops E [Op.push 2 (kb + 4216)] (by simp [Inv.plainB, evm1B]; omega) (kb + 11517)
    S (liftMem mem) rds m1 ((kb + 4216) :: S) (liftMem mem) C.back rfl
  rw [show kb + 11517 + (assemble [Op.push 2 (kb + 4216)]).length = kb + 11520 from rfl] at s2
  have s3 := reach3_step (st3_jump E (kb + 11520) (kb + 4216) S (liftMem mem) rds m2 C.backJ C.bodyD)
  obtain ⟨B, s4, hB⟩ := fwd_body_ret E.toEnv (kb + 4216) C.bodyJ
    (by rw [show kb + 4216 + 1 = kb + 4217 by omega]; exact C.body)
    (by rw [show kb + 4216 + 6172 = kb + 10388 by omega]; exact C.bodyR) S (liftMem mem) rds c (liftV c)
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
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ m2 (.ret B) s4 (fun h => by cases h)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 hm'))), hB⟩

/-! The paths from the byte after the kernel's JUMPDEST. -/

/-- From kb to the size tests of the challenge paths, for a size other than 582. -/
theorem to_otherX (E : Env3) (kb : Nat) (hkb : kb + 11521 < 65536) (C : X2Code44 E kb) (h582 : E.cdsize ≠ 582)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.run ⟨kb + 10399, S, mem, rds⟩, 0) := by
  have s1 := reach3_seg E (entryOpsX kb) (entryX_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry
    (entryX_run E kb S mem)
  rw [show (assemble (entryOpsX kb)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (kb + 8) (kb + 10398) _ S mem rds 0 C.entryJ
    (xor_ne 582 E.cdsize (fun h => h582 h.symm)) C.otherD)
  have s3 := reach3_step (st3_jumpdest E (kb + 10398) S mem rds 0 C.otherJ)
  exact reach3_trans s1 (reach3_trans s2 s3)

/-- **The response path** (L5e's `fwd44_response` at kb). -/
theorem x2_response (E : Env3) (kb : Nat) (hkb : kb + 11521 < 65536) (C : X2Code44 E kb)
    (hsz : E.cdsize = 582) (hz : ∀ i, 582 ≤ i → E.toEnv.cd i = 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange44 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef44 E.toEnv.cd) B) ∧
    (¬ ZRange44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hcode, hplain, hlen⟩ := dec44_code
  have hasm := eqNL_eq _ _ hcode
  have s1 := reach3_seg E (entryOpsX kb) (entryX_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry
    (entryX_run E kb S mem)
  rw [show (assemble (entryOpsX kb)).length = 8 from rfl, hsz, show wxor 582 582 = 0 from by decide] at s1
  have s2 := reach3_step (st3_jumpi_no E (kb + 8) (kb + 10398) S mem rds 0 C.entryJ)
  have s3 := reach3_seg E dec44Ops (seg3OK_sound dec44Ops hplain) (kb + 8 + 1) S mem rds 0 _ _ 2080
    (by rw [hasm, show kb + 8 + 1 = kb + 9 by omega]; exact C.dec) (dec44_run E S mem)
  rw [asm_length _ _ hasm, hlen, show kb + 8 + 1 + 4203 = kb + 4212 by omega] at s3
  have s4 := reach3_seg E [Op.push 2 (kb + 10389)] (push_plain _ (by omega)) (kb + 4212)
    (wand MASK44 (accE44 E.toEnv.cd) :: dec44Stk S) (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 _ _ 2080
    C.push (push_run E _ _ _ 2080)
  rw [show (assemble [Op.push 2 (kb + 10389)]).length = 3 from rfl, show kb + 4212 + 3 = kb + 4215 by omega] at s4
  have pre := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  have hflag := flag44_zero E.toEnv.cd hz
  constructor
  · intro hrange
    have s5 := reach3_step (st3_jumpi_no E (kb + 4215) (kb + 10389) (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 C.pushJ)
    rw [show wand MASK44 (accE44 E.toEnv.cd) = 0 from hflag.mpr hrange] at pre
    obtain ⟨B, hB, hok⟩ := fwd_body_ret E.toEnv (kb + 4216) C.bodyJ
      (by rw [show kb + 4216 + 1 = kb + 4217 by omega]; exact C.body)
      (by rw [show kb + 4216 + 6172 = kb + 10388 by omega]; exact C.bodyR) (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds (zcoef44 E.toEnv.cd) (vOf44 E.toEnv.cd)
      (fun n hn => by
        rw [dec44_read _ _ n hn (sval44_lt _ hz n hn), store_in44 _ hz n hn])
      (fun n hn i _ => vOf44_bounds _ n hn i) (fun n _ i _ => vOf44_cong _ n i)
    obtain ⟨m', hm'⟩ := reach3_of_reach E _ 2080 (.ret B) hB (fun h => by cases h)
    rw [show kb + 4215 + 1 = kb + 4216 by omega] at s5
    exact ⟨B, m', reach3_trans pre (reach3_trans s5 hm'), hok⟩
  · intro hrange
    have hne : wand MASK44 (accE44 E.toEnv.cd) ≠ 0 := fun h => hrange (hflag.mp h)
    have s5 := reach3_step (st3_jumpi_yes E (kb + 4215) (kb + 10389) _ (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 C.pushJ hne C.rejD)
    have s6 := reach3_step (st3_jumpdest E (kb + 10389) (dec44Stk S) (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080
      C.rejJ)
    have s7 := reach3_seg E rejectOps (seg3OK_sound rejectOps (by decide)) (kb + 10389 + 1) (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 _ _ 2080
      (by rw [show kb + 10389 + 1 = kb + 10390 by omega]; exact C.rej) (reject_run E _ _ 2080 rfl)
    rw [show (assemble rejectOps).length = 7 from rfl, show kb + 10389 + 1 + 7 = kb + 10397 by omega] at s7
    have s8 := reach3_step (st3_return E (kb + 10397) 0 32 (dec44Stk S)
      (mstore (mstoreAll mem (decStores44 E.toEnv.cd)) 0 1) rds 2080 C.rejR)
    rw [reject_bytes] at s8
    exact ⟨_, reach3_trans pre (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 s8)))⟩

/-- **The raw challenge path** (L5c's `fwd44_raw` at kb). -/
theorem x2_raw (E : Env3) (kb : Nat) (hkb : kb + 11521 < 65536) (C : X2Code44 E kb)
    (h582 : E.cdsize ≠ 582) (h116 : E.cdsize ≠ 116) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  have s0 := to_otherX E kb hkb C h582 S mem rds
  have s4 := reach3_seg E (sizeOps 116 (kb + 11521)) (size_plain _ _ (by decide) (by omega)) (kb + 10399) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 (kb + 11521))).length = 7 from rfl, if_neg (fun h => h116 h.symm),
    show kb + 10399 + 7 = kb + 10406 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10406) (kb + 11521) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10427)) (size_plain _ _ (by decide) (by omega)) (kb + 10406 + 1) S mem rds 0
    _ _ 0 (by rw [show kb + 10406 + 1 = kb + 10407 by omega]; exact C.draw) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10427))).length = 7 from rfl, if_neg (fun h => h160 h.symm),
    show kb + 10406 + 1 + 7 = kb + 10414 by omega] at s6
  have s7 := reach3_step (st3_jumpi_no E (kb + 10414) (kb + 10427) S mem rds 0 C.drawJ)
  have s8 := reach3_seg E (rawOpsX kb) (rawX_plain kb (by omega)) (kb + 10414 + 1) S mem rds 0 _ _ 2080
    (by rw [show kb + 10414 + 1 = kb + 10415 by omega]; exact C.raw) (rawX_run E kb S mem)
  rw [show (assemble (rawOpsX kb)).length = 11 from rfl, show kb + 10414 + 1 + 11 = kb + 10426 by omega] at s8
  have s9 := reach3_step (st3_jump E (kb + 10426) (kb + 11181) S (rawMem E.toEnv.cd mem) rds 2080 C.rawJ C.liftD)
  obtain ⟨B, m', s10, hok⟩ := liftX_ret E kb hkb C S (rawMem E.toEnv.cd mem) rds 2080 c hcq
    (fun n hn => by rw [rawMem_word _ _ n hn, hraw n hn])
  exact ⟨B, m', reach3_trans s0 (reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7
    (reach3_trans s8 (reach3_trans s9 s10)))))), hok⟩

/-- **The draw-record path** (L5e's `fwd44_draw` at kb). -/
theorem x2_draw (E : Env3) (kb : Nat) (hkb : kb + 11521 < 65536) (C : X2Code44 E kb) (hsz : E.cdsize = 160)
    (js ss : Nat → Nat) (hrec : ∀ i, i < 39 → DrawOK44 E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC44 js ss) B := by
  have hbytes := eqNL_eq _ _ L5e.draw44_bytes
  have hlen := L5e.draw44_len
  have s0 := to_otherX E kb hkb C (by rw [hsz]; decide) S mem rds
  have s4 := reach3_seg E (sizeOps 116 (kb + 11521)) (size_plain _ _ (by decide) (by omega)) (kb + 10399) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 (kb + 11521))).length = 7 from rfl, if_neg (by rw [hsz]; decide),
    show kb + 10399 + 7 = kb + 10406 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10406) (kb + 11521) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10427)) (size_plain _ _ (by decide) (by omega)) (kb + 10406 + 1) S mem rds 0
    _ _ 0 (by rw [show kb + 10406 + 1 = kb + 10407 by omega]; exact C.draw) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10427))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10406 + 1 + 7 = kb + 10414 by omega] at s6
  have s7 := reach3_step (st3_jumpi_yes E (kb + 10414) (kb + 10427) 1 S mem rds 0 C.drawJ (by decide) C.recD)
  have s8 := reach3_step (st3_jumpdest E (kb + 10427) S mem rds 0 C.recJ)
  obtain ⟨mem', m1, hrun, hinv⟩ := draw44_run E js ss hrec S mem 0 hmem
  have s9 := reach3_seg E drawSeg44 (seg3OK_sound drawSeg44 L5e.draw44_plain) (kb + 10427 + 1) S mem rds 0 _ _ m1
    (by rw [hbytes, show kb + 10427 + 1 = kb + 10428 by omega]; exact C.path) hrun
  rw [hlen, show kb + 10427 + 1 + 753 = kb + 11181 by omega] at s9
  obtain ⟨B, m', s10, hok⟩ := liftX_ret E kb hkb C
    (cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S) mem' rds m1
    (drawC44 js ss) (fun k _ => drawC44_lt js ss k) (draw44_words mem' js ss hinv)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7
    (reach3_trans s8 (reach3_trans s9 s10)))))), hok⟩

/-- From kb to the first byte of the hint decoder (size 116). -/
theorem to_hintsX (E : Env3) (kb : Nat) (hkb : kb + 11521 < 65536) (C : X2Code44 E kb)
    (hdD : E.toEnv.jd (kb + 11521) = true) (hsz : E.cdsize = 116) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.run ⟨kb + 11521, S, mem, rds⟩, 0) := by
  have s0 := to_otherX E kb hkb C (by rw [hsz]; decide) S mem rds
  have s4 := reach3_seg E (sizeOps 116 (kb + 11521)) (size_plain _ _ (by decide) (by omega)) (kb + 10399) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 (kb + 11521))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10399 + 7 = kb + 10406 by omega] at s4
  have s5 := reach3_step (st3_jumpi_yes E (kb + 10406) (kb + 11521) 1 S mem rds 0 C.hintJ (by decide) hdD)
  exact reach3_trans s0 (reach3_trans s4 s5)

end L20a
