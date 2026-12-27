/- SPDX-License-Identifier: MIT
   The forward kernel of DFQ65G3 (EIP-8024) from the first byte of the runtime: the statements of
   `dfq65g2_response`, `dfq65g2_draw`, `dfq65g2_raw` and `dfq65g2_hints_noble` for DFQ65G3.

   The kernel of DFQ65G3 (deep/generated/forward65.hex of keyspecific2, at 40162 in the runtime) is
   the kernel of DFQ65G2 with its response path (decoder, range check, transform) rewritten to keep
   its temporaries on the stack with DUPN, SWAPN and EXCHANGE, and an adapter of 64 MLOAD in the
   challenge path that pushes the 64 words of the challenge before it jumps to the transform. Every
   other part is the code of DFQ65G2, moved: the reject block, the size tests, the raw and draw-record
   paths and the challenge lift by 283 bytes, the hint decoder by 539 bytes.

   `G3Code E kb` lists the bytes that the paths run (the generator ks_deep_gen.py compares them with
   the runtime of artifacts/DFQ65G3.bin). The proofs reuse those of DFQ65G2 for the moved parts and
   `deep_dec_run`, `deep_body_ret` for the rewritten ones. -/
import MLDSA.KS.Deep.Dec
import MLDSA.KS.Dec.Call
import MLDSA.KS.Dec.Draw
import MLDSA.KS.Hint.Spec

namespace MLDSA.KS.Deep
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd MLDSA.KS.Dec MLDSA.KS.Q
open MLDSA.KS.Inv (pk eqNL eqNL_eq)

/-- CALLDATASIZE, PUSH2 644, XOR, PUSH2 (kb + 10285), before the JUMPI at kb + 8. -/
def entryOps3 (kb : Nat) : List Op := [.other 0x36, .push 2 644, .xor, .push 2 (kb + 10285)]

/-- CALLDATACOPY(32, 32, 2048), then PUSH2 of the lift, before its JUMP. -/
def rawOps3 (kb : Nat) : List Op := [.push 2 2048, .push 1 32, .push 1 32, .other 0x37, .push 2 (kb + 11248)]

/-- The adapter: PUSH2 a, MLOAD for each address a of `adapterA`. -/
def adapterOps : List Op := adapterA.flatMap fun a => [.push 2 a, .mload]

/-- The bytes of the kernel of DFQ65G3 at kb that its four paths run (the hint decoder apart). -/
structure G3Code (E : Env3) (kb : Nat) : Prop where
  entry : CodeAt E.toEnv.code kb ((assemble (entryOps3 kb)).map UInt8.toNat)
  entryJ : E.toEnv.code (kb + 8) = 0x57
  dec : CodeAt E.toEnv.code (kb + 9) deepDecB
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
  hint : CodeAt E.toEnv.code (kb + 10286) ((assemble (sizeOps 93 (kb + 11844))).map UInt8.toNat)
  hintJ : E.toEnv.code (kb + 10293) = 0x57
  draw : CodeAt E.toEnv.code (kb + 10294) ((assemble (sizeOps 160 (kb + 10314))).map UInt8.toNat)
  drawJ : E.toEnv.code (kb + 10301) = 0x57
  raw : CodeAt E.toEnv.code (kb + 10302) ((assemble (rawOps3 kb)).map UInt8.toNat)
  rawJ : E.toEnv.code (kb + 10313) = 0x56
  recD : E.toEnv.jd (kb + 10314) = true
  recJ : E.toEnv.code (kb + 10314) = 0x5b
  path : CodeAt E.toEnv.code (kb + 10315) drawB
  liftD : E.toEnv.jd (kb + 11248) = true
  liftJ : E.toEnv.code (kb + 11248) = 0x5b
  lift : CodeAt E.toEnv.code (kb + 11249) liftB
  adapt : CodeAt E.toEnv.code (kb + 11584) ((assemble adapterOps).map UInt8.toNat)
  back : CodeAt E.toEnv.code (kb + 11840) ((assemble [Op.push 2 (kb + 4149)]).map UInt8.toNat)
  backJ : E.toEnv.code (kb + 11843) = 0x56

/-! Op lists as segments with DUPN. -/

theorem runP_ops (cd : Nat → UInt8) (P : List Op) (r : Result) : runP cd (P.map .op) r = run cd P r := by
  induction P generalizing r with
  | nil => rfl
  | cons o P ih =>
    show runP cd (P.map .op) (stepP cd r (.op o)) = run cd P (step cd r o)
    rw [ih]
    cases r <;> rfl

theorem asmD_ops (P : List Op) : asmD (P.map .op) = (assemble P).map UInt8.toNat := by
  induction P with
  | nil => rfl
  | cons o P ih =>
    show encD (.op o) ++ asmD (P.map .op) = ((enc o) ++ assemble P).map UInt8.toNat
    rw [ih, List.map_append]
    rfl

theorem reach3_ops (E : Env3) (P : List Op) (hP : P.all (fun o => Inv.plainB o && evm1B o) = true) (pc : Nat)
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat)
    (hc : CodeAt E.toEnv.code pc ((assemble P).map UInt8.toNat))
    (h : run E.toEnv.cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩) :
    ∃ m', Reach3 E (.run ⟨pc, st, mem, rds⟩, m) (.run ⟨pc + (assemble P).length, st', mem', rds⟩, m') := by
  have hok : (P.map DOp.op).all okD = true := by
    rw [List.all_map]
    exact hP
  obtain ⟨m', r⟩ := reach3_segP E (P.map .op) hok pc st mem rds m st' mem' (by rw [asmD_ops]; exact hc)
    (by rw [runP_ops]; exact h)
  rw [asmD_ops, List.length_map] at r
  exact ⟨m', r⟩

/-! The adapter. -/

theorem adapter_run (cd : Nat → UInt8) (M : Nat → Nat) : ∀ (L : List Nat) (S : List Nat),
    run cd (L.flatMap fun a => [Op.push 2 a, .mload]) (.running ⟨S, M⟩) = .running ⟨L.reverse.map (wordAt M) ++ S, M⟩
  | [], S => rfl
  | a :: L, S => by
    rw [List.flatMap_cons, run_append]
    show run cd (L.flatMap fun a => [Op.push 2 a, .mload]) (.running ⟨wordAt M a :: S, M⟩) = _
    rw [adapter_run cd M L, List.reverse_cons, List.map_append, List.append_assoc]
    rfl

theorem adapterA_spec : ∀ a ∈ adapterA, a = 32 * (a / 32 - 1 + 1) ∧ a / 32 - 1 < 64 := by decide

theorem adapter_words (M : Nat → Nat) (f : Nat → Nat) (h : ∀ n, n < 64 → wordAt M (32 * (n + 1)) = f n) :
    adapterA.reverse.map (wordAt M) = inOrder.map f := by
  unfold inOrder
  rw [List.map_map]
  apply List.map_congr_left
  intro a ha
  have := adapterA_spec a (List.mem_reverse.mp ha)
  show wordAt M a = f (a / 32 - 1)
  rw [← h _ this.2, ← this.1]

theorem inOrder_map (f g : Nat → Nat) (h : ∀ n, n < 64 → f n = g n) : inOrder.map f = inOrder.map g :=
  List.map_congr_left (fun n hn => h n (inOrder_lt n hn))

set_option maxRecDepth 100000 in
theorem adapter_code : adapterOps.all (fun o => Inv.plainB o && evm1B o) = true ∧
    (assemble adapterOps).length = 256 := by decide +kernel

/-! The challenge lift, the adapter and the transform. -/

theorem deep_lift_ret (E : Env3) (kb : Nat) (hkb : kb + 11844 < 65536) (C : G3Code E kb) (S : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    ∃ B m', Reach3 E (.run ⟨kb + 11248, S, mem, rds⟩, m) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have s0 := reach3_step (st3_jumpdest E (kb + 11248) S mem rds m C.liftJ)
  obtain ⟨m1, s1⟩ := reach3_ops E liftOps hseg (kb + 11248 + 1) S mem rds m S (liftMem mem)
    (by rw [hbytes]; exact C.lift) (lift_run E.toEnv.cd S mem)
  rw [hlen', show kb + 11248 + 1 + 335 = kb + 11584 by omega] at s1
  obtain ⟨ha, halen⟩ := adapter_code
  obtain ⟨m2, s2⟩ := reach3_ops E adapterOps ha (kb + 11584) S (liftMem mem) rds m1 _ _ C.adapt
    (adapter_run E.toEnv.cd (liftMem mem) adapterA S)
  rw [halen, show kb + 11584 + 256 = kb + 11840 by omega] at s2
  obtain ⟨m3, s3⟩ := reach3_ops E [Op.push 2 (kb + 4149)] (by simp [Inv.plainB, evm1B]; omega) (kb + 11840)
    (adapterA.reverse.map (wordAt (liftMem mem)) ++ S) (liftMem mem) rds m2
    ((kb + 4149) :: (adapterA.reverse.map (wordAt (liftMem mem)) ++ S)) (liftMem mem) C.back rfl
  rw [show kb + 11840 + (assemble [Op.push 2 (kb + 4149)]).length = kb + 11843 from rfl] at s3
  have s4 := reach3_step (st3_jump E (kb + 11843) (kb + 4149) (adapterA.reverse.map (wordAt (liftMem mem)) ++ S)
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

/-! The four paths from the first byte of the kernel. -/

theorem entry3_plain (kb : Nat) (hkb : kb + 10285 < 65536) : ∀ op ∈ entryOps3 kb, Plain3 op := by
  intro op hop
  simp only [entryOps3, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl
  · exact Or.inr ⟨0x36, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨trivial, rfl⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem entry3_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) :
    run1 E (entryOps3 kb) (.running ⟨S, mem⟩, 0) =
      (.running ⟨(kb + 10285) :: wxor 644 E.cdsize :: S, mem⟩, 0) := rfl

theorem raw3_plain (kb : Nat) (hkb : kb + 11248 < 65536) : ∀ op ∈ rawOps3 kb, Plain3 op := by
  intro op hop
  simp only [rawOps3, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x37, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem raw3_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) :
    run1 E (rawOps3 kb) (.running ⟨S, mem⟩, 0) = (.running ⟨(kb + 11248) :: S, rawMem E.toEnv.cd mem⟩, 2080) := rfl

/-- From the first byte of the kernel to the size tests of the challenge paths, for a size other than 644. -/
theorem to_other (E : Env3) (kb : Nat) (hkb : kb + 11844 < 65536) (C : G3Code E kb) (h644 : E.cdsize ≠ 644)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.run ⟨kb + 10286, S, mem, rds⟩, 0) := by
  have s1 := reach3_seg E (entryOps3 kb) (entry3_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry
    (entry3_run E kb S mem)
  rw [show (assemble (entryOps3 kb)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (kb + 8) (kb + 10285) _ S mem rds 0 C.entryJ
    (xor_ne 644 E.cdsize (fun h => h644 h.symm)) C.otherD)
  have s3 := reach3_step (st3_jumpdest E (kb + 10285) S mem rds 0 C.otherJ)
  exact reach3_trans s1 (reach3_trans s2 s3)

/-- The forward kernel of DFQ65G3 on one polynomial of the response. -/
theorem deep_response (E : Env3) (kb : Nat) (hkb : kb + 11844 < 65536) (C : G3Code E kb)
    (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hcode, hplain, hlen⟩ := deep_dec_code
  have hasm := eqNL_eq _ _ hcode
  have s1 := reach3_seg E (entryOps3 kb) (entry3_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry
    (entry3_run E kb S mem)
  rw [show (assemble (entryOps3 kb)).length = 8 from rfl, hsz, show wxor 644 644 = 0 from by decide] at s1
  have s2 := reach3_step (st3_jumpi_no E (kb + 8) (kb + 10285) S mem rds 0 C.entryJ)
  have hdec : CodeAt E.toEnv.code (kb + 8 + 1) (asmD deepDecOps) := by
    rw [hasm, show kb + 8 + 1 = kb + 9 by omega]; exact C.dec
  obtain ⟨m3, s3⟩ := reach3_segP E deepDecOps hplain (kb + 8 + 1) S mem rds 0
    (wand MASKF (accE E.toEnv.cd) :: (inOrder.map (sval E.toEnv.cd) ++ decStk S)) mem hdec
    (deep_dec_run E.toEnv.cd S mem)
  rw [hasm, hlen, show kb + 8 + 1 + 4136 = kb + 4145 by omega] at s3
  have s4 := reach3_seg E [Op.push 2 (kb + 10276)] (push_plain _ (by omega)) (kb + 4145)
    (wand MASKF (accE E.toEnv.cd) :: (inOrder.map (sval E.toEnv.cd) ++ decStk S)) mem rds m3
    ((kb + 10276) :: wand MASKF (accE E.toEnv.cd) :: (inOrder.map (sval E.toEnv.cd) ++ decStk S)) mem m3 C.push
    (push_run E _ _ _ m3)
  rw [show (assemble [Op.push 2 (kb + 10276)]).length = 3 from rfl, show kb + 4145 + 3 = kb + 4148 by omega] at s4
  have pre := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  have hflag := flag_zero E.toEnv.cd hz
  have hw : inOrder.map (sval E.toEnv.cd) = inOrder.map (inWordOf (vOf E.toEnv.cd)) :=
    inOrder_map _ _ (fun n hn => store_in _ hz n hn)
  constructor
  · intro hrange
    rw [show wand MASKF (accE E.toEnv.cd) = 0 from hflag.mpr hrange] at pre
    have s5 := reach3_step (st3_jumpi_no E (kb + 4148) (kb + 10276) (inOrder.map (sval E.toEnv.cd) ++ decStk S)
      mem rds m3 C.pushJ)
    rw [hw] at s5 pre
    obtain ⟨B, m', s6, hok⟩ := deep_body_ret E (kb + 4149) C.bodyJ
      (by rw [show kb + 4149 + 1 = kb + 4150 by omega]; exact C.body)
      (by rw [show kb + 4149 + 6126 = kb + 10275 by omega]; exact C.bodyR) (decStk S) mem rds m3
      (zcoef E.toEnv.cd) (vOf E.toEnv.cd) (fun n hn i _ => vOf_bounds _ n hn i) (fun n _ i _ => vOf_cong _ n i)
    rw [show kb + 4148 + 1 = kb + 4149 by omega] at s5
    exact ⟨B, m', reach3_trans pre (reach3_trans s5 s6), hok⟩
  · intro hrange
    have hne : wand MASKF (accE E.toEnv.cd) ≠ 0 := fun h => hrange (hflag.mp h)
    have s5 := reach3_step (st3_jumpi_yes E (kb + 4148) (kb + 10276) _ (inOrder.map (sval E.toEnv.cd) ++ decStk S)
      mem rds m3 C.pushJ hne C.rejD)
    have s6 := reach3_step (st3_jumpdest E (kb + 10276) (inOrder.map (sval E.toEnv.cd) ++ decStk S) mem rds m3 C.rejJ)
    obtain ⟨m7, s7⟩ := reach3_ops E rejectOps (by decide) (kb + 10276 + 1) (inOrder.map (sval E.toEnv.cd) ++ decStk S)
      mem rds m3 _ _ C.rej rfl
    rw [show kb + 10276 + 1 + (assemble rejectOps).length = kb + 10284 from rfl] at s7
    have s8 := reach3_step (st3_return E (kb + 10284) 0 32 (inOrder.map (sval E.toEnv.cd) ++ decStk S)
      (mstore mem 0 1) rds m7 C.rejR)
    rw [reject_bytes] at s8
    exact ⟨_, reach3_trans pre (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 s8)))⟩

/-- The forward kernel of DFQ65G3 on a raw challenge. -/
theorem deep_raw (E : Env3) (kb : Nat) (hkb : kb + 11844 < 65536) (C : G3Code E kb)
    (h644 : E.cdsize ≠ 644) (h93 : E.cdsize ≠ 93) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  have s0 := to_other E kb hkb C h644 S mem rds
  have s4 := reach3_seg E (sizeOps 93 (kb + 11844)) (size_plain _ _ (by decide) (by omega)) (kb + 10286) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 93 (kb + 11844))).length = 7 from rfl, if_neg (fun h => h93 h.symm),
    show kb + 10286 + 7 = kb + 10293 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10293) (kb + 11844) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10314)) (size_plain _ _ (by decide) (by omega)) (kb + 10293 + 1) S mem rds 0
    _ _ 0 C.draw (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10314))).length = 7 from rfl, if_neg (fun h => h160 h.symm),
    show kb + 10293 + 1 + 7 = kb + 10301 by omega] at s6
  have s7 := reach3_step (st3_jumpi_no E (kb + 10301) (kb + 10314) S mem rds 0 C.drawJ)
  have s8 := reach3_seg E (rawOps3 kb) (raw3_plain kb (by omega)) (kb + 10301 + 1) S mem rds 0 _ _ 2080 C.raw
    (raw3_run E kb S mem)
  rw [show (assemble (rawOps3 kb)).length = 11 from rfl, show kb + 10301 + 1 + 11 = kb + 10313 by omega] at s8
  have s9 := reach3_step (st3_jump E (kb + 10313) (kb + 11248) S (rawMem E.toEnv.cd mem) rds 2080 C.rawJ C.liftD)
  obtain ⟨B, m', s10, hok⟩ := deep_lift_ret E kb hkb C S (rawMem E.toEnv.cd mem) rds 2080 c hcq
    (fun n hn => by rw [rawMem_word _ _ n hn, hraw n hn])
  exact ⟨B, m', reach3_trans s0 (reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7
    (reach3_trans s8 (reach3_trans s9 s10)))))), hok⟩

/-- The forward kernel of DFQ65G3 on a draw record. -/
theorem deep_draw (E : Env3) (kb : Nat) (hkb : kb + 11844 < 65536) (C : G3Code E kb) (hsz : E.cdsize = 160)
    (js ss : Nat → Nat) (hrec : ∀ i, i < 49 → DrawOK E.toEnv.cd i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC js ss) B := by
  obtain ⟨hcode, hplain, hlen⟩ := draw_code
  have hbytes := eqNL_eq _ _ hcode
  have hlen' : (assemble drawSeg).length = 933 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have s0 := to_other E kb hkb C (by rw [hsz]; decide) S mem rds
  have s4 := reach3_seg E (sizeOps 93 (kb + 11844)) (size_plain _ _ (by decide) (by omega)) (kb + 10286) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 93 (kb + 11844))).length = 7 from rfl, if_neg (by rw [hsz]; decide),
    show kb + 10286 + 7 = kb + 10293 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10293) (kb + 11844) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10314)) (size_plain _ _ (by decide) (by omega)) (kb + 10293 + 1) S mem rds 0
    _ _ 0 C.draw (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10314))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10293 + 1 + 7 = kb + 10301 by omega] at s6
  have s7 := reach3_step (st3_jumpi_yes E (kb + 10301) (kb + 10314) 1 S mem rds 0 C.drawJ (by decide) C.recD)
  have s8 := reach3_step (st3_jumpdest E (kb + 10314) S mem rds 0 C.recJ)
  obtain ⟨mem', m1, hrun, hinv⟩ := draw_run E js ss hrec S mem 0 hmem
  have s9 := reach3_seg E drawSeg (seg3OK_sound drawSeg hplain) (kb + 10314 + 1) S mem rds 0 _ _ m1
    (by rw [hbytes]; exact C.path) hrun
  rw [hlen', show kb + 10314 + 1 + 933 = kb + 11248 by omega] at s9
  obtain ⟨B, m', s10, hok⟩ := deep_lift_ret E kb hkb C
    (cdword E.toEnv.cd 128 :: cdword E.toEnv.cd 64 :: 5 :: 8 :: 2040 :: S) mem' rds m1 (drawC js ss)
    (fun k _ => drawC_lt js ss k) (draw_words mem' js ss hinv)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7
    (reach3_trans s8 (reach3_trans s9 s10)))))), hok⟩

/-- The hint decoder of DFQ65G3 (the decoder of DFQ65G2 moved by 539 bytes: `HintCode E (kb + 539)`). -/
theorem deep_hints (E : Env3) (kb : Nat) (hkb : kb + 539 + 12145 < 65536) (C : G3Code E kb)
    (H : Hint.HintCode E (kb + 539)) (hsz : E.cdsize = 93) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (Hint.HintAcc E.toEnv.cd →
      ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ Hint.HintOut E.toEnv.cd B) ∧
    (¬ Hint.HintAcc E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have s0 := to_other E kb (by omega) C (by rw [hsz]; decide) S mem rds
  have s4 := reach3_seg E (sizeOps 93 (kb + 11844)) (size_plain _ _ (by decide) (by omega)) (kb + 10286) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 93 (kb + 11844))).length = 7 from rfl, if_pos hsz.symm,
    show kb + 10286 + 7 = kb + 10293 by omega] at s4
  have s5 := reach3_step (st3_jumpi_yes E (kb + 10293) (kb + 11844) 1 S mem rds 0 C.hintJ (by decide)
    (by have := H.dest 11305 (by decide); rwa [show kb + 539 + 11305 = kb + 11844 by omega] at this))
  have h := reach3_trans s0 (reach3_trans s4 s5)
  rw [show kb + 11844 = kb + 539 + 11305 by omega] at h
  obtain ⟨r1, r2⟩ := Hint.hints_from E (kb + 539) H hkb hsz S mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans h hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans h hB⟩⟩

/-! DFQ65G3 called with the selector 0xface6501 (the dispatch of DFQ65G2, `Dec.DispG`, kernel at 40162). -/

/-- DFQ65G3 called with the selector 0xface6501 and one polynomial of the response. -/
theorem dfq65g3_response (E : Env3) (D : DispG E) (C : G3Code E 40162)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := g2_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := deep_response E 40162 (by decide) C hsz hz _ mem rds
  exact ⟨fun h => by obtain ⟨B, m', hB, hok⟩ := r1 h; exact ⟨B, m', reach3_trans d hB, hok⟩,
    fun h => by obtain ⟨m', hB⟩ := r2 h; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ65G3 called with the selector 0xface6501 and a draw record. -/
theorem dfq65g3_draw (E : Env3) (D : DispG E) (C : G3Code E 40162) (hsel : selector E.toEnv.cd = 0xface6501)
    (hsz : E.cdsize = 160) (js ss : Nat → Nat) (hrec : ∀ i, i < 49 → DrawOK E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC js ss) B := by
  obtain ⟨B, m', hB, hok⟩ := deep_draw E 40162 (by decide) C hsz js ss hrec _ mem rds hmem
  exact ⟨B, m', reach3_trans (g2_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ65G3 called with the selector 0xface6501 and a raw challenge. -/
theorem dfq65g3_raw (E : Env3) (D : DispG E) (C : G3Code E 40162) (hsel : selector E.toEnv.cd = 0xface6501)
    (h644 : E.cdsize ≠ 644) (h93 : E.cdsize ≠ 93) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨B, m', hB, hok⟩ := deep_raw E 40162 (by decide) C h644 h93 h160 c hcq hraw _ mem rds
  exact ⟨B, m', reach3_trans (g2_dispatch E D hsel mem rds) hB, hok⟩

set_option maxRecDepth 1000000 in
/-- The instructions of the hint decoder of DFQ65G2 placed for a kernel at 40701 assemble to the bytes
    of the hint decoder of DFQ65G3. -/
theorem hint3_code : eqNL (Hint.asmN (Hint.pieces 40701).flatten) hintBG3 = true ∧ hintBG3.length = 840 := by
  decide +kernel

/-- The hint decoder of DFQ65G3 from its bytes in the runtime: `HintCode` at 40701. -/
theorem code_g3 (E : Env3) (h : CodeAt E.toEnv.code (40701 + 11305) hintBG3)
    (hd : ∀ p, p ∈ Hint.hintDests → E.toEnv.jd (40701 + p) = true) : Hint.HintCode E 40701 := by
  refine ⟨?_, hd⟩
  have e := eqNL_eq _ _ hint3_code.1
  rw [e]; exact h

/-- DFQ65G3 called with the selector 0xface6501 and a hint section: the rows of Noble's decoder. -/
theorem dfq65g3_hints_noble (E : Env3) (D : DispG E) (C : G3Code E 40162)
    (hcode : CodeAt E.toEnv.code (40701 + 11305) hintBG3)
    (hd : ∀ p, p ∈ Hint.hintDests → E.toEnv.jd (40701 + p) = true)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 93) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l65 (Hint.idxOf E.toEnv.cd) (Hint.cntOf E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 192 ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (Hint.idxOf E.toEnv.cd) (Hint.cntOf E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := g2_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := deep_hints E 40162 (by decide) C (code_g3 E hcode hd) hsz _ mem rds
  exact Hint.noble_of_acc E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', reach3_trans d hB⟩, ho⟩)
    (fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩)

end MLDSA.KS.Deep
