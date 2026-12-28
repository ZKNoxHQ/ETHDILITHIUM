/- SPDX-License-Identifier: MIT
   L19e: the four self-call paths of the forward kernel of DFQ44G3 (deep/generated/forward44.hex of
   keyspecific2), from the first byte of the kernel at kb (the form of L18a/G3Paths.lean for 44).

   The kernel is the one of DFQ65G3 (MLDSA/KS/Deep) with the parts of ML-DSA-44:
   - the head tests the size 582 (a response of 44);
   - the deep response decoder [9, 4555) keeps the range constants of 44 (L19e/FDec: d44_dec_run);
   - the transform [4559, 10685] is byte for byte the one of DFQ65G3 (`Deep.deep_body_ret`);
   - the route [10695, 10724) tests the sizes 116 (hint decoder at kb + 12074) and 160 (draw record);
   - the draw path [10724, 11478) is the 39-draw path of DFQ44X2 (`L5e.drawSeg44`, `L5e.draw44_run`);
   - the lift [11478, 11814) is `liftB`, the adapter [11814, 12070) the one of DFQ65G3, then
     PUSH2 kb + 4559, JUMP at 12070;
   - the hint decoder from kb + 12074 is L5e's, relocated (L19e/H3*).
   `G3Code44 E kb` lists the bytes that the response, draw and raw paths run. -/
import L19e.FDec
import MLDSA.KS.Deep.Kernel
import L5e.Draw44
import L5e.Spec44

set_option autoImplicit false

namespace L19e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd MLDSA.KS.Dec MLDSA.KS.Q MLDSA.KS.Deep
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.KS.L5e (ZRange44 DrawOK44 drawC44 drawC44_lt draw44_run draw44_words drawSeg44 draw44B flag44_zero
  accE44 dec44Stk sval44 MASK44 store_in44 vOf44 vOf44_bounds vOf44_cong zcoef44)

/-- The head of the kernel of DFQ44G3: CALLDATASIZE, PUSH2 582, XOR, PUSH2 of the route (then JUMPI). -/
def entryOps44G (kb : Nat) : List Op := [.other 0x36, .push 2 582, .xor, .push 2 (kb + 10695)]

theorem entry44G_plain (kb : Nat) (hkb : kb + 10695 < 65536) : ∀ op ∈ entryOps44G kb, Plain3 op := by
  intro op hop
  simp only [entryOps44G, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl
  · exact Or.inr ⟨0x36, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨trivial, rfl⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem entry44G_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) :
    run1 E (entryOps44G kb) (.running ⟨S, mem⟩, 0) =
      (.running ⟨(kb + 10695) :: wxor 582 E.cdsize :: S, mem⟩, 0) := rfl

/-- CALLDATACOPY(32, 32, 2048), then PUSH2 of the lift, before its JUMP. -/
def rawOps44G (kb : Nat) : List Op := [.push 2 2048, .push 1 32, .push 1 32, .other 0x37, .push 2 (kb + 11478)]

/-- The bytes of the forward kernel of DFQ44G3 at kb that its response, draw and raw paths run. -/
structure G3Code44 (E : Env3) (kb : Nat) : Prop where
  entry : CodeAt E.toEnv.code kb ((assemble (entryOps44G kb)).map UInt8.toNat)
  entryJ : E.toEnv.code (kb + 8) = 0x57
  dec : CodeAt E.toEnv.code (kb + 9) d44DecB
  push : CodeAt E.toEnv.code (kb + 4555) ((assemble [Op.push 2 (kb + 10686)]).map UInt8.toNat)
  pushJ : E.toEnv.code (kb + 4558) = 0x57
  bodyD : E.toEnv.jd (kb + 4559) = true
  bodyJ : E.toEnv.code (kb + 4559) = 0x5b
  body : CodeAt E.toEnv.code (kb + 4560) deepBodyB
  bodyR : E.toEnv.code (kb + 10685) = 0xf3
  rejD : E.toEnv.jd (kb + 10686) = true
  rejJ : E.toEnv.code (kb + 10686) = 0x5b
  rej : CodeAt E.toEnv.code (kb + 10687) ((assemble rejectOps).map UInt8.toNat)
  rejR : E.toEnv.code (kb + 10694) = 0xf3
  otherD : E.toEnv.jd (kb + 10695) = true
  otherJ : E.toEnv.code (kb + 10695) = 0x5b
  hint : CodeAt E.toEnv.code (kb + 10696) ((assemble (sizeOps 116 (kb + 12074))).map UInt8.toNat)
  hintJ : E.toEnv.code (kb + 10703) = 0x57
  draw : CodeAt E.toEnv.code (kb + 10704) ((assemble (sizeOps 160 (kb + 10724))).map UInt8.toNat)
  drawJ : E.toEnv.code (kb + 10711) = 0x57
  raw : CodeAt E.toEnv.code (kb + 10712) ((assemble (rawOps44G kb)).map UInt8.toNat)
  rawJ : E.toEnv.code (kb + 10723) = 0x56
  recD : E.toEnv.jd (kb + 10724) = true
  recJ : E.toEnv.code (kb + 10724) = 0x5b
  path : CodeAt E.toEnv.code (kb + 10725) draw44B
  liftD : E.toEnv.jd (kb + 11478) = true
  liftJ : E.toEnv.code (kb + 11478) = 0x5b
  lift : CodeAt E.toEnv.code (kb + 11479) liftB
  adapt : CodeAt E.toEnv.code (kb + 11814) ((assemble adapterOps).map UInt8.toNat)
  back : CodeAt E.toEnv.code (kb + 12070) ((assemble [Op.push 2 (kb + 4559)]).map UInt8.toNat)
  backJ : E.toEnv.code (kb + 12073) = 0x56

/-! The challenge lift, the adapter and the transform. -/

theorem lift44G_ret (E : Env3) (kb : Nat) (hkb : kb + 12074 < 65536) (C : G3Code44 E kb) (S : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    ∃ B m', Reach3 E (.run ⟨kb + 11478, S, mem, rds⟩, m) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have s0 := reach3_step (st3_jumpdest E (kb + 11478) S mem rds m C.liftJ)
  obtain ⟨m1, s1⟩ := reach3_ops E liftOps hseg (kb + 11478 + 1) S mem rds m S (liftMem mem)
    (by rw [hbytes]; exact C.lift) (lift_run E.toEnv.cd S mem)
  rw [hlen', show kb + 11478 + 1 + 335 = kb + 11814 by omega] at s1
  obtain ⟨ha, halen⟩ := adapter_code
  obtain ⟨m2, s2⟩ := reach3_ops E adapterOps ha (kb + 11814) S (liftMem mem) rds m1 _ _ C.adapt
    (adapter_run E.toEnv.cd (liftMem mem) adapterA S)
  rw [halen, show kb + 11814 + 256 = kb + 12070 by omega] at s2
  obtain ⟨m3, s3⟩ := reach3_ops E [Op.push 2 (kb + 4559)] (by simp [Inv.plainB, evm1B]; omega) (kb + 12070)
    (adapterA.reverse.map (wordAt (liftMem mem)) ++ S) (liftMem mem) rds m2
    ((kb + 4559) :: (adapterA.reverse.map (wordAt (liftMem mem)) ++ S)) (liftMem mem) C.back rfl
  rw [show kb + 12070 + (assemble [Op.push 2 (kb + 4559)]).length = kb + 12073 from rfl] at s3
  have s4 := reach3_step (st3_jump E (kb + 12073) (kb + 4559) (adapterA.reverse.map (wordAt (liftMem mem)) ++ S)
    (liftMem mem) rds m3 C.backJ C.bodyD)
  rw [adapter_words (liftMem mem) (inWordOf (liftV c)) (liftMem_word mem c hcq hraw)] at s2 s3 s4
  have hbody : CodeAt E.toEnv.code (kb + 4559 + 1) deepBodyB := by
    rw [show kb + 4559 + 1 = kb + 4560 by omega]; exact C.body
  have hret : E.toEnv.code (kb + 4559 + 6126) = 0xf3 := by
    rw [show kb + 4559 + 6126 = kb + 10685 by omega]; exact C.bodyR
  obtain ⟨B, m', s5, hok⟩ := deep_body_ret E (kb + 4559) C.bodyJ hbody hret S (liftMem mem) rds m3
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

theorem raw44G_plain (kb : Nat) (hkb : kb + 11478 < 65536) : ∀ op ∈ rawOps44G kb, Plain3 op := by
  intro op hop
  simp only [rawOps44G, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x37, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem raw44G_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) :
    run1 E (rawOps44G kb) (.running ⟨S, mem⟩, 0) = (.running ⟨(kb + 11478) :: S, rawMem E.toEnv.cd mem⟩, 2080) := rfl

/-- From the first byte of the kernel to the size tests of the challenge paths, for a size other than 644. -/
theorem to_other44G (E : Env3) (kb : Nat) (hkb : kb + 12074 < 65536) (C : G3Code44 E kb) (h644 : E.cdsize ≠ 582)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.run ⟨kb + 10696, S, mem, rds⟩, 0) := by
  have s1 := reach3_seg E (entryOps44G kb) (entry44G_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry
    (entry44G_run E kb S mem)
  rw [show (assemble (entryOps44G kb)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (kb + 8) (kb + 10695) _ S mem rds 0 C.entryJ
    (xor_ne 582 E.cdsize (fun h => h644 h.symm)) C.otherD)
  have s3 := reach3_step (st3_jumpdest E (kb + 10695) S mem rds 0 C.otherJ)
  exact reach3_trans s1 (reach3_trans s2 s3)

/-- The forward kernel of DFQ44G3 on one polynomial of the response. -/
theorem deep44_response (E : Env3) (kb : Nat) (hkb : kb + 12074 < 65536) (C : G3Code44 E kb)
    (hsz : E.cdsize = 582) (hz : ∀ i, 582 ≤ i → E.toEnv.cd i = 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange44 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef44 E.toEnv.cd) B) ∧
    (¬ ZRange44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hcode, hplain, hlen⟩ := d44_dec_code
  have hasm := eqNL_eq _ _ hcode
  have s1 := reach3_seg E (entryOps44G kb) (entry44G_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry
    (entry44G_run E kb S mem)
  rw [show (assemble (entryOps44G kb)).length = 8 from rfl, hsz, show wxor 582 582 = 0 from by decide] at s1
  have s2 := reach3_step (st3_jumpi_no E (kb + 8) (kb + 10695) S mem rds 0 C.entryJ)
  have hdec : CodeAt E.toEnv.code (kb + 8 + 1) (asmD d44DecOps) := by
    rw [hasm, show kb + 8 + 1 = kb + 9 by omega]; exact C.dec
  obtain ⟨m3, s3⟩ := reach3_segP E d44DecOps hplain (kb + 8 + 1) S mem rds 0
    (wand MASK44 (accE44 E.toEnv.cd) :: (inOrder.map (sval44 E.toEnv.cd) ++ dec44Stk S)) mem hdec
    (d44_dec_run E.toEnv.cd S mem)
  rw [hasm, hlen, show kb + 8 + 1 + 4546 = kb + 4555 by omega] at s3
  have s4 := reach3_seg E [Op.push 2 (kb + 10686)] (push_plain _ (by omega)) (kb + 4555)
    (wand MASK44 (accE44 E.toEnv.cd) :: (inOrder.map (sval44 E.toEnv.cd) ++ dec44Stk S)) mem rds m3
    ((kb + 10686) :: wand MASK44 (accE44 E.toEnv.cd) :: (inOrder.map (sval44 E.toEnv.cd) ++ dec44Stk S)) mem m3 C.push
    (push_run E _ _ _ m3)
  rw [show (assemble [Op.push 2 (kb + 10686)]).length = 3 from rfl, show kb + 4555 + 3 = kb + 4558 by omega] at s4
  have pre := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  have hflag := flag44_zero E.toEnv.cd hz
  have hw : inOrder.map (sval44 E.toEnv.cd) = inOrder.map (inWordOf (vOf44 E.toEnv.cd)) :=
    inOrder_map _ _ (fun n hn => store_in44 _ hz n hn)
  constructor
  · intro hrange
    rw [show wand MASK44 (accE44 E.toEnv.cd) = 0 from hflag.mpr hrange] at pre
    have s5 := reach3_step (st3_jumpi_no E (kb + 4558) (kb + 10686) (inOrder.map (sval44 E.toEnv.cd) ++ dec44Stk S)
      mem rds m3 C.pushJ)
    rw [hw] at s5 pre
    obtain ⟨B, m', s6, hok⟩ := deep_body_ret E (kb + 4559) C.bodyJ
      (by rw [show kb + 4559 + 1 = kb + 4560 by omega]; exact C.body)
      (by rw [show kb + 4559 + 6126 = kb + 10685 by omega]; exact C.bodyR) (dec44Stk S) mem rds m3
      (zcoef44 E.toEnv.cd) (vOf44 E.toEnv.cd) (fun n hn i _ => vOf44_bounds _ n hn i) (fun n _ i _ => vOf44_cong _ n i)
    rw [show kb + 4558 + 1 = kb + 4559 by omega] at s5
    exact ⟨B, m', reach3_trans pre (reach3_trans s5 s6), hok⟩
  · intro hrange
    have hne : wand MASK44 (accE44 E.toEnv.cd) ≠ 0 := fun h => hrange (hflag.mp h)
    have s5 := reach3_step (st3_jumpi_yes E (kb + 4558) (kb + 10686) _ (inOrder.map (sval44 E.toEnv.cd) ++ dec44Stk S)
      mem rds m3 C.pushJ hne C.rejD)
    have s6 := reach3_step (st3_jumpdest E (kb + 10686) (inOrder.map (sval44 E.toEnv.cd) ++ dec44Stk S) mem rds m3
      C.rejJ)
    obtain ⟨m7, s7⟩ := reach3_ops E rejectOps (by decide) (kb + 10686 + 1) (inOrder.map (sval44 E.toEnv.cd) ++ dec44Stk S)
      mem rds m3 _ _ C.rej rfl
    rw [show kb + 10686 + 1 + (assemble rejectOps).length = kb + 10694 from rfl] at s7
    have s8 := reach3_step (st3_return E (kb + 10694) 0 32 (inOrder.map (sval44 E.toEnv.cd) ++ dec44Stk S)
      (mstore mem 0 1) rds m7 C.rejR)
    rw [reject_bytes] at s8
    exact ⟨_, reach3_trans pre (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 s8)))⟩

/-- The forward kernel of DFQ44G3 on a raw challenge. -/
theorem deep44_raw (E : Env3) (kb : Nat) (hkb : kb + 12074 < 65536) (C : G3Code44 E kb)
    (h644 : E.cdsize ≠ 582) (h116 : E.cdsize ≠ 116) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  have s0 := to_other44G E kb hkb C h644 S mem rds
  have s4 := reach3_seg E (sizeOps 116 (kb + 12074)) (size_plain _ _ (by decide) (by omega)) (kb + 10696) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 (kb + 12074))).length = 7 from rfl, if_neg (fun h => h116 h.symm),
    show kb + 10696 + 7 = kb + 10703 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10703) (kb + 12074) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10724)) (size_plain _ _ (by decide) (by omega)) (kb + 10703 + 1) S mem rds 0
    _ _ 0 C.draw (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10724))).length = 7 from rfl, if_neg (fun h => h160 h.symm),
    show kb + 10703 + 1 + 7 = kb + 10711 by omega] at s6
  have s7 := reach3_step (st3_jumpi_no E (kb + 10711) (kb + 10724) S mem rds 0 C.drawJ)
  have s8 := reach3_seg E (rawOps44G kb) (raw44G_plain kb (by omega)) (kb + 10711 + 1) S mem rds 0 _ _ 2080 C.raw
    (raw44G_run E kb S mem)
  rw [show (assemble (rawOps44G kb)).length = 11 from rfl, show kb + 10711 + 1 + 11 = kb + 10723 by omega] at s8
  have s9 := reach3_step (st3_jump E (kb + 10723) (kb + 11478) S (rawMem E.toEnv.cd mem) rds 2080 C.rawJ C.liftD)
  obtain ⟨B, m', s10, hok⟩ := lift44G_ret E kb hkb C S (rawMem E.toEnv.cd mem) rds 2080 c hcq
    (fun n hn => by rw [rawMem_word _ _ n hn, hraw n hn])
  exact ⟨B, m', reach3_trans s0 (reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7
    (reach3_trans s8 (reach3_trans s9 s10)))))), hok⟩

/-- The forward kernel of DFQ44G3 on a draw record of 39 draws. -/
theorem deep44_draw (E : Env3) (kb : Nat) (hkb : kb + 12074 < 65536) (C : G3Code44 E kb) (hsz : E.cdsize = 160)
    (js ss : Nat → Nat) (hrec : ∀ i, i < 39 → DrawOK44 E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC44 js ss) B := by
  have hbytes := eqNL_eq _ _ L5e.draw44_bytes
  have hlen := L5e.draw44_len
  have s0 := to_other44G E kb hkb C (by rw [hsz]; decide) S mem rds
  have s4 := reach3_seg E (sizeOps 116 (kb + 12074)) (size_plain _ _ (by decide) (by omega)) (kb + 10696) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 (kb + 12074))).length = 7 from rfl, if_neg (by rw [hsz]; decide),
    show kb + 10696 + 7 = kb + 10703 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10703) (kb + 12074) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10724)) (size_plain _ _ (by decide) (by omega)) (kb + 10703 + 1) S mem rds 0
    _ _ 0 C.draw (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10724))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10703 + 1 + 7 = kb + 10711 by omega] at s6
  have s7 := reach3_step (st3_jumpi_yes E (kb + 10711) (kb + 10724) 1 S mem rds 0 C.drawJ (by decide) C.recD)
  have s8 := reach3_step (st3_jumpdest E (kb + 10724) S mem rds 0 C.recJ)
  obtain ⟨mem', m1, hrun, hinv⟩ := draw44_run E js ss hrec S mem 0 hmem
  have s9 := reach3_seg E drawSeg44 (seg3OK_sound drawSeg44 L5e.draw44_plain) (kb + 10724 + 1) S mem rds 0 _ _ m1
    (by rw [hbytes, show kb + 10724 + 1 = kb + 10725 by omega]; exact C.path) hrun
  rw [hlen, show kb + 10724 + 1 + 753 = kb + 11478 by omega] at s9
  obtain ⟨B, m', s10, hok⟩ := lift44G_ret E kb hkb C
    (cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S) mem' rds m1
    (drawC44 js ss) (fun k _ => drawC44_lt js ss k) (draw44_words mem' js ss hinv)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7
    (reach3_trans s8 (reach3_trans s9 s10)))))), hok⟩

/-- From the first byte of the kernel to the first byte of the hint decoder (size 116). -/
theorem to_hints44G (E : Env3) (kb : Nat) (hkb : kb + 12074 < 65536) (C : G3Code44 E kb)
    (hdD : E.toEnv.jd (kb + 12074) = true) (hsz : E.cdsize = 116) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.run ⟨kb + 12074, S, mem, rds⟩, 0) := by
  have s0 := to_other44G E kb hkb C (by rw [hsz]; decide) S mem rds
  have s4 := reach3_seg E (sizeOps 116 (kb + 12074)) (size_plain _ _ (by decide) (by omega)) (kb + 10696) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 (kb + 12074))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10696 + 7 = kb + 10703 by omega] at s4
  have s5 := reach3_step (st3_jumpi_yes E (kb + 10703) (kb + 12074) 1 S mem rds 0 C.hintJ (by decide) hdD)
  exact reach3_trans s0 (reach3_trans s4 s5)

end L19e
