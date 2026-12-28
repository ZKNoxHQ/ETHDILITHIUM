/- SPDX-License-Identifier: MIT
   The four self-call paths of the forward kernel of DFQ87G3 (deep/generated/forward87.hex of
   keyspecific2), from the first byte of the kernel at kb.

   The kernel is the one of DFQ65G3 (MLDSA/KS/Deep) with the parts of ML-DSA-87:
   - the deep response decoder [9, 4145) keeps the range constants of 87 (L18a/Dec87: d87_dec_run);
   - the transform [4149, 10275] is byte for byte the one of DFQ65G3 (`Deep.deep_body_ret`);
   - the route [10285, 10314) tests the sizes 115 (hint decoder at kb + 12043) and 160 (draw record);
   - the draw path [10314, 11447) is the 60-draw path of DFQ87X2 (`L5g.drawSeg87`, `L5g.draw87_run`);
   - the lift [11447, 11783) is `liftB`, the adapter [11783, 12039) the one of DFQ65G3, then
     PUSH2 kb + 4149, JUMP at 12039;
   - the hint decoder from kb + 12043 is L5i's, relocated (L18a/H3*).
   `G3Code87 E kb` lists the bytes that the response, draw and raw paths run. -/
import L18a.Dec87
import MLDSA.KS.Deep.Kernel
import L5g.Draw87
import L5g.Spec87

set_option autoImplicit false

namespace MLDSA.KS.L18a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd MLDSA.KS.Dec MLDSA.KS.Q MLDSA.KS.Deep
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.KS.L5g (ZRange87 DrawOK87 drawC87 drawC87_lt draw87_run draw87_words drawSeg87 draw87B flag_zero87
  accE87 decStk87)

/-- CALLDATACOPY(32, 32, 2048), then PUSH2 of the lift, before its JUMP. -/
def rawOps87 (kb : Nat) : List Op := [.push 2 2048, .push 1 32, .push 1 32, .other 0x37, .push 2 (kb + 11447)]

/-- The bytes of the forward kernel of DFQ87G3 at kb that its response, draw and raw paths run. -/
structure G3Code87 (E : Env3) (kb : Nat) : Prop where
  entry : CodeAt E.toEnv.code kb ((assemble (entryOps3 kb)).map UInt8.toNat)
  entryJ : E.toEnv.code (kb + 8) = 0x57
  dec : CodeAt E.toEnv.code (kb + 9) d87DecB
  push : CodeAt E.toEnv.code (kb + 4145) ((assemble [Op.push 2 (kb + 10276)]).map UInt8.toNat)
  pushJ : E.toEnv.code (kb + 4148) = 0x57
  bodyD : E.toEnv.jd (kb + 4149) = true
  bodyJ : E.toEnv.code (kb + 4149) = 0x5b
  body : CodeAt E.toEnv.code (kb + 4150) deepBodyB
  bodyR : E.toEnv.code (kb + 10275) = 0xf3
  rejD : E.toEnv.jd (kb + 10276) = true
  rejJ : E.toEnv.code (kb + 10276) = 0x5b
  rej : CodeAt E.toEnv.code (kb + 10277) ((assemble rejectOps).map UInt8.toNat)
  rejR : E.toEnv.code (kb + 10284) = 0xf3
  otherD : E.toEnv.jd (kb + 10285) = true
  otherJ : E.toEnv.code (kb + 10285) = 0x5b
  hint : CodeAt E.toEnv.code (kb + 10286) ((assemble (sizeOps 115 (kb + 12043))).map UInt8.toNat)
  hintJ : E.toEnv.code (kb + 10293) = 0x57
  draw : CodeAt E.toEnv.code (kb + 10294) ((assemble (sizeOps 160 (kb + 10314))).map UInt8.toNat)
  drawJ : E.toEnv.code (kb + 10301) = 0x57
  raw : CodeAt E.toEnv.code (kb + 10302) ((assemble (rawOps87 kb)).map UInt8.toNat)
  rawJ : E.toEnv.code (kb + 10313) = 0x56
  recD : E.toEnv.jd (kb + 10314) = true
  recJ : E.toEnv.code (kb + 10314) = 0x5b
  path : CodeAt E.toEnv.code (kb + 10315) draw87B
  liftD : E.toEnv.jd (kb + 11447) = true
  liftJ : E.toEnv.code (kb + 11447) = 0x5b
  lift : CodeAt E.toEnv.code (kb + 11448) liftB
  adapt : CodeAt E.toEnv.code (kb + 11783) ((assemble adapterOps).map UInt8.toNat)
  back : CodeAt E.toEnv.code (kb + 12039) ((assemble [Op.push 2 (kb + 4149)]).map UInt8.toNat)
  backJ : E.toEnv.code (kb + 12042) = 0x56

/-! The challenge lift, the adapter and the transform. -/

theorem lift87_ret (E : Env3) (kb : Nat) (hkb : kb + 12043 < 65536) (C : G3Code87 E kb) (S : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    ∃ B m', Reach3 E (.run ⟨kb + 11447, S, mem, rds⟩, m) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have s0 := reach3_step (st3_jumpdest E (kb + 11447) S mem rds m C.liftJ)
  obtain ⟨m1, s1⟩ := reach3_ops E liftOps hseg (kb + 11447 + 1) S mem rds m S (liftMem mem)
    (by rw [hbytes]; exact C.lift) (lift_run E.toEnv.cd S mem)
  rw [hlen', show kb + 11447 + 1 + 335 = kb + 11783 by omega] at s1
  obtain ⟨ha, halen⟩ := adapter_code
  obtain ⟨m2, s2⟩ := reach3_ops E adapterOps ha (kb + 11783) S (liftMem mem) rds m1 _ _ C.adapt
    (adapter_run E.toEnv.cd (liftMem mem) adapterA S)
  rw [halen, show kb + 11783 + 256 = kb + 12039 by omega] at s2
  obtain ⟨m3, s3⟩ := reach3_ops E [Op.push 2 (kb + 4149)] (by simp [Inv.plainB, evm1B]; omega) (kb + 12039)
    (adapterA.reverse.map (wordAt (liftMem mem)) ++ S) (liftMem mem) rds m2
    ((kb + 4149) :: (adapterA.reverse.map (wordAt (liftMem mem)) ++ S)) (liftMem mem) C.back rfl
  rw [show kb + 12039 + (assemble [Op.push 2 (kb + 4149)]).length = kb + 12042 from rfl] at s3
  have s4 := reach3_step (st3_jump E (kb + 12042) (kb + 4149) (adapterA.reverse.map (wordAt (liftMem mem)) ++ S)
    (liftMem mem) rds m3 C.backJ C.bodyD)
  rw [adapter_words (liftMem mem) (inWordOf (liftV c)) (liftMem_word mem c hcq hraw)] at s2 s3 s4
  have hbody : CodeAt E.toEnv.code (kb + 4149 + 1) deepBodyB := by
    rw [show kb + 4149 + 1 = kb + 4150 by omega]; exact C.body
  have hret : E.toEnv.code (kb + 4149 + 6126) = 0xf3 := by
    rw [show kb + 4149 + 6126 = kb + 10275 by omega]; exact C.bodyR
  obtain ⟨B, m', s5, hok⟩ := deep_body_ret E (kb + 4149) C.bodyJ hbody hret S (liftMem mem) rds m3
    c (liftV c)
    (by
      intro n hn i hi
      have hci := hcq (4 * n + i) (by omega)
      unfold liftV
      rcases rows n hn with ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ <;> rw [h1, h2] <;> omega)
    (by
      intro n hn i hi
      unfold liftV
      rcases rows n hn with ⟨h1, _, _⟩ | ⟨h1, _, _⟩ | ⟨h1, _, _⟩ <;> rw [h1] <;> omega)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))), hok⟩

/-! The paths from the first byte of the kernel. -/

theorem raw87_plain (kb : Nat) (hkb : kb + 11447 < 65536) : ∀ op ∈ rawOps87 kb, Plain3 op := by
  intro op hop
  simp only [rawOps87, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x37, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem raw87_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) :
    run1 E (rawOps87 kb) (.running ⟨S, mem⟩, 0) = (.running ⟨(kb + 11447) :: S, rawMem E.toEnv.cd mem⟩, 2080) := rfl

/-- From the first byte of the kernel to the size tests of the challenge paths, for a size other than 644. -/
theorem to_other87 (E : Env3) (kb : Nat) (hkb : kb + 12043 < 65536) (C : G3Code87 E kb) (h644 : E.cdsize ≠ 644)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.run ⟨kb + 10286, S, mem, rds⟩, 0) := by
  have s1 := reach3_seg E (entryOps3 kb) (entry3_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry
    (entry3_run E kb S mem)
  rw [show (assemble (entryOps3 kb)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (kb + 8) (kb + 10285) _ S mem rds 0 C.entryJ
    (xor_ne 644 E.cdsize (fun h => h644 h.symm)) C.otherD)
  have s3 := reach3_step (st3_jumpdest E (kb + 10285) S mem rds 0 C.otherJ)
  exact reach3_trans s1 (reach3_trans s2 s3)

/-- The forward kernel of DFQ87G3 on one polynomial of the response. -/
theorem deep87_response (E : Env3) (kb : Nat) (hkb : kb + 12043 < 65536) (C : G3Code87 E kb)
    (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hcode, hplain, hlen⟩ := d87_dec_code
  have hasm := eqNL_eq _ _ hcode
  have s1 := reach3_seg E (entryOps3 kb) (entry3_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry
    (entry3_run E kb S mem)
  rw [show (assemble (entryOps3 kb)).length = 8 from rfl, hsz, show wxor 644 644 = 0 from by decide] at s1
  have s2 := reach3_step (st3_jumpi_no E (kb + 8) (kb + 10285) S mem rds 0 C.entryJ)
  have hdec : CodeAt E.toEnv.code (kb + 8 + 1) (asmD d87DecOps) := by
    rw [hasm, show kb + 8 + 1 = kb + 9 by omega]; exact C.dec
  obtain ⟨m3, s3⟩ := reach3_segP E d87DecOps hplain (kb + 8 + 1) S mem rds 0
    (wand MASKF (accE87 E.toEnv.cd) :: (inOrder.map (sval E.toEnv.cd) ++ decStk87 S)) mem hdec
    (d87_dec_run E.toEnv.cd S mem)
  rw [hasm, hlen, show kb + 8 + 1 + 4136 = kb + 4145 by omega] at s3
  have s4 := reach3_seg E [Op.push 2 (kb + 10276)] (push_plain _ (by omega)) (kb + 4145)
    (wand MASKF (accE87 E.toEnv.cd) :: (inOrder.map (sval E.toEnv.cd) ++ decStk87 S)) mem rds m3
    ((kb + 10276) :: wand MASKF (accE87 E.toEnv.cd) :: (inOrder.map (sval E.toEnv.cd) ++ decStk87 S)) mem m3 C.push
    (push_run E _ _ _ m3)
  rw [show (assemble [Op.push 2 (kb + 10276)]).length = 3 from rfl, show kb + 4145 + 3 = kb + 4148 by omega] at s4
  have pre := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  have hflag := flag_zero87 E.toEnv.cd hz
  have hw : inOrder.map (sval E.toEnv.cd) = inOrder.map (inWordOf (vOf E.toEnv.cd)) :=
    inOrder_map _ _ (fun n hn => store_in _ hz n hn)
  constructor
  · intro hrange
    rw [show wand MASKF (accE87 E.toEnv.cd) = 0 from hflag.mpr hrange] at pre
    have s5 := reach3_step (st3_jumpi_no E (kb + 4148) (kb + 10276) (inOrder.map (sval E.toEnv.cd) ++ decStk87 S)
      mem rds m3 C.pushJ)
    rw [hw] at s5 pre
    obtain ⟨B, m', s6, hok⟩ := deep_body_ret E (kb + 4149) C.bodyJ
      (by rw [show kb + 4149 + 1 = kb + 4150 by omega]; exact C.body)
      (by rw [show kb + 4149 + 6126 = kb + 10275 by omega]; exact C.bodyR) (decStk87 S) mem rds m3
      (zcoef E.toEnv.cd) (vOf E.toEnv.cd) (fun n hn i _ => vOf_bounds _ n hn i) (fun n _ i _ => vOf_cong _ n i)
    rw [show kb + 4148 + 1 = kb + 4149 by omega] at s5
    exact ⟨B, m', reach3_trans pre (reach3_trans s5 s6), hok⟩
  · intro hrange
    have hne : wand MASKF (accE87 E.toEnv.cd) ≠ 0 := fun h => hrange (hflag.mp h)
    have s5 := reach3_step (st3_jumpi_yes E (kb + 4148) (kb + 10276) _ (inOrder.map (sval E.toEnv.cd) ++ decStk87 S)
      mem rds m3 C.pushJ hne C.rejD)
    have s6 := reach3_step (st3_jumpdest E (kb + 10276) (inOrder.map (sval E.toEnv.cd) ++ decStk87 S) mem rds m3
      C.rejJ)
    obtain ⟨m7, s7⟩ := reach3_ops E rejectOps (by decide) (kb + 10276 + 1) (inOrder.map (sval E.toEnv.cd) ++ decStk87 S)
      mem rds m3 _ _ C.rej rfl
    rw [show kb + 10276 + 1 + (assemble rejectOps).length = kb + 10284 from rfl] at s7
    have s8 := reach3_step (st3_return E (kb + 10284) 0 32 (inOrder.map (sval E.toEnv.cd) ++ decStk87 S)
      (mstore mem 0 1) rds m7 C.rejR)
    rw [reject_bytes] at s8
    exact ⟨_, reach3_trans pre (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 s8)))⟩

/-- The forward kernel of DFQ87G3 on a raw challenge. -/
theorem deep87_raw (E : Env3) (kb : Nat) (hkb : kb + 12043 < 65536) (C : G3Code87 E kb)
    (h644 : E.cdsize ≠ 644) (h115 : E.cdsize ≠ 115) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  have s0 := to_other87 E kb hkb C h644 S mem rds
  have s4 := reach3_seg E (sizeOps 115 (kb + 12043)) (size_plain _ _ (by decide) (by omega)) (kb + 10286) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 115 (kb + 12043))).length = 7 from rfl, if_neg (fun h => h115 h.symm),
    show kb + 10286 + 7 = kb + 10293 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10293) (kb + 12043) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10314)) (size_plain _ _ (by decide) (by omega)) (kb + 10293 + 1) S mem rds 0
    _ _ 0 C.draw (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10314))).length = 7 from rfl, if_neg (fun h => h160 h.symm),
    show kb + 10293 + 1 + 7 = kb + 10301 by omega] at s6
  have s7 := reach3_step (st3_jumpi_no E (kb + 10301) (kb + 10314) S mem rds 0 C.drawJ)
  have s8 := reach3_seg E (rawOps87 kb) (raw87_plain kb (by omega)) (kb + 10301 + 1) S mem rds 0 _ _ 2080 C.raw
    (raw87_run E kb S mem)
  rw [show (assemble (rawOps87 kb)).length = 11 from rfl, show kb + 10301 + 1 + 11 = kb + 10313 by omega] at s8
  have s9 := reach3_step (st3_jump E (kb + 10313) (kb + 11447) S (rawMem E.toEnv.cd mem) rds 2080 C.rawJ C.liftD)
  obtain ⟨B, m', s10, hok⟩ := lift87_ret E kb hkb C S (rawMem E.toEnv.cd mem) rds 2080 c hcq
    (fun n hn => by rw [rawMem_word _ _ n hn, hraw n hn])
  exact ⟨B, m', reach3_trans s0 (reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7
    (reach3_trans s8 (reach3_trans s9 s10)))))), hok⟩

/-- The forward kernel of DFQ87G3 on a draw record of 60 draws. -/
theorem deep87_draw (E : Env3) (kb : Nat) (hkb : kb + 12043 < 65536) (C : G3Code87 E kb) (hsz : E.cdsize = 160)
    (js ss : Nat → Nat) (hrec : ∀ i, i < 60 → DrawOK87 E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC87 js ss) B := by
  have hbytes := eqNL_eq _ _ L5g.draw87_bytes
  have hlen := L5g.draw87_len
  have s0 := to_other87 E kb hkb C (by rw [hsz]; decide) S mem rds
  have s4 := reach3_seg E (sizeOps 115 (kb + 12043)) (size_plain _ _ (by decide) (by omega)) (kb + 10286) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 115 (kb + 12043))).length = 7 from rfl, if_neg (by rw [hsz]; decide),
    show kb + 10286 + 7 = kb + 10293 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10293) (kb + 12043) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10314)) (size_plain _ _ (by decide) (by omega)) (kb + 10293 + 1) S mem rds 0
    _ _ 0 C.draw (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10314))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10293 + 1 + 7 = kb + 10301 by omega] at s6
  have s7 := reach3_step (st3_jumpi_yes E (kb + 10301) (kb + 10314) 1 S mem rds 0 C.drawJ (by decide) C.recD)
  have s8 := reach3_step (st3_jumpdest E (kb + 10314) S mem rds 0 C.recJ)
  obtain ⟨mem', m1, hrun, hinv⟩ := draw87_run E js ss hrec S mem 0 hmem
  have s9 := reach3_seg E drawSeg87 (seg3OK_sound drawSeg87 L5g.draw87_plain) (kb + 10314 + 1) S mem rds 0 _ _ m1
    (by rw [hbytes, show kb + 10314 + 1 = kb + 10315 by omega]; exact C.path) hrun
  rw [hlen, show kb + 10314 + 1 + 1132 = kb + 11447 by omega] at s9
  obtain ⟨B, m', s10, hok⟩ := lift87_ret E kb hkb C
    (cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: cdword E.toEnv.cd 32 :: 8 :: 3 :: 2040 :: S) mem' rds m1
    (drawC87 js ss) (fun k _ => drawC87_lt js ss k) (draw87_words mem' js ss hinv)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7
    (reach3_trans s8 (reach3_trans s9 s10)))))), hok⟩

/-- From the first byte of the kernel to the first byte of the hint decoder (size 115). -/
theorem to_hints87 (E : Env3) (kb : Nat) (hkb : kb + 12043 < 65536) (C : G3Code87 E kb)
    (hdD : E.toEnv.jd (kb + 12043) = true) (hsz : E.cdsize = 115) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.run ⟨kb + 12043, S, mem, rds⟩, 0) := by
  have s0 := to_other87 E kb hkb C (by rw [hsz]; decide) S mem rds
  have s4 := reach3_seg E (sizeOps 115 (kb + 12043)) (size_plain _ _ (by decide) (by omega)) (kb + 10286) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 115 (kb + 12043))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10286 + 7 = kb + 10293 by omega] at s4
  have s5 := reach3_step (st3_jumpi_yes E (kb + 10293) (kb + 12043) 1 S mem rds 0 C.hintJ (by decide) hdD)
  exact reach3_trans s0 (reach3_trans s4 s5)

end MLDSA.KS.L18a
