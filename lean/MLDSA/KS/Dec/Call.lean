/- SPDX-License-Identifier: MIT
   Calls of the forward kernel through the runtime.

   fwd_raw: with a calldata size other than 644, 93 and 160, the kernel
   copies 2048 bytes of calldata from offset 32 to memory and lifts them:
   when these 64 words hold canonical coefficients c, it returns a block
   that satisfies BlockOK c.
   x2_dispatch, g2_dispatch: from the first byte of the runtime of DFQ65X2
   or DFQ65G2, when the address pushed by the code is the executing address
   and the calldata starts with the selector 0xface6501, execution reaches
   the first byte of the kernel without touching memory.
   dfq65x2_response, dfq65g2_response, dfq65x2_raw, dfq65g2_raw: the two
   kernel theorems from the first byte of the runtime, on an empty stack
   and a memory of size 0, that is for a call of the contract. -/
import MLDSA.KS.Dec.Kernel
import MLDSA.KS.Fwd.Lift

namespace MLDSA.KS.Dec
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Inv (pk)

/-- The code of the response path of the kernel at kb: the hypotheses of fwd_response. -/
structure RespCode (E : Env3) (kb : Nat) : Prop where
  entry : CodeAt E.toEnv.code kb ((assemble (entryOps kb)).map UInt8.toNat)
  entryJ : E.toEnv.code (kb + 8) = 0x57
  dec : CodeAt E.toEnv.code (kb + 9) decB
  push : CodeAt E.toEnv.code (kb + 3816) ((assemble [Op.push 2 (kb + 9993)]).map UInt8.toNat)
  pushJ : E.toEnv.code (kb + 3819) = 0x57
  bodyJ : E.toEnv.code (kb + 3820) = 0x5b
  body : CodeAt E.toEnv.code (kb + 3821) bodyB
  bodyR : E.toEnv.code (kb + 9992) = 0xf3
  rejJ : E.toEnv.code (kb + 9993) = 0x5b
  rejD : E.toEnv.jd (kb + 9993) = true
  rej : CodeAt E.toEnv.code (kb + 9994) ((assemble rejectOps).map UInt8.toNat)
  rejR : E.toEnv.code (kb + 10001) = 0xf3

/-- CALLDATASIZE, PUSH1 n, EQ, PUSH2 t: the test of a calldata size, before its JUMPI. -/
def sizeOps (n t : Nat) : List Op := [.other 0x36, .push 1 n, .other 0x14, .push 2 t]

/-- CALLDATACOPY(32, 32, 2048), then PUSH2 of the lift, before its JUMP. -/
def rawOps (kb : Nat) : List Op := [.push 2 2048, .push 1 32, .push 1 32, .other 0x37, .push 2 (kb + 10965)]

/-- The code of the raw challenge path of the kernel at kb. -/
structure RawCode (E : Env3) (kb : Nat) : Prop where
  entry : CodeAt E.toEnv.code kb ((assemble (entryOps kb)).map UInt8.toNat)
  entryJ : E.toEnv.code (kb + 8) = 0x57
  otherD : E.toEnv.jd (kb + 10002) = true
  otherJ : E.toEnv.code (kb + 10002) = 0x5b
  hint : CodeAt E.toEnv.code (kb + 10003) ((assemble (sizeOps 93 (kb + 11305))).map UInt8.toNat)
  hintJ : E.toEnv.code (kb + 10010) = 0x57
  draw : CodeAt E.toEnv.code (kb + 10011) ((assemble (sizeOps 160 (kb + 10031))).map UInt8.toNat)
  drawJ : E.toEnv.code (kb + 10018) = 0x57
  raw : CodeAt E.toEnv.code (kb + 10019) ((assemble (rawOps kb)).map UInt8.toNat)
  rawJ : E.toEnv.code (kb + 10030) = 0x56
  liftD : E.toEnv.jd (kb + 10965) = true
  liftJ : E.toEnv.code (kb + 10965) = 0x5b
  lift : CodeAt E.toEnv.code (kb + 10966) liftB
  liftP : CodeAt E.toEnv.code (kb + 11301) [0x61, (kb + 3820) / 256, (kb + 3820) % 256, 0x56]
  bodyD : E.toEnv.jd (kb + 3820) = true
  bodyJ : E.toEnv.code (kb + 3820) = 0x5b
  body : CodeAt E.toEnv.code (kb + 3821) bodyB
  bodyR : E.toEnv.code (kb + 9992) = 0xf3

theorem fwd_response' (E : Env3) (kb : Nat) (hkb : kb + 10002 < 65536) (C : RespCode E kb)
    (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) :=
  fwd_response E kb hkb C.entry C.entryJ C.dec C.push C.pushJ C.bodyJ C.body C.bodyR C.rejJ C.rejD C.rej C.rejR
    hsz hz S mem rds

theorem xor_ne (a b : Nat) (h : a ≠ b) : wxor a b ≠ 0 := by
  intro h0
  apply h
  apply Nat.eq_of_testBit_eq
  intro i
  have := congrArg (fun x => x.testBit i) h0
  simp only [wxor, Nat.testBit_xor, Nat.zero_testBit] at this
  revert this
  cases a.testBit i <;> cases b.testBit i <;> simp

theorem size_plain (n t : Nat) (hn : n < 256) (ht : t < 65536) : ∀ op ∈ sizeOps n t, Plain3 op := by
  intro op hop
  simp only [sizeOps, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl
  · exact Or.inr ⟨0x36, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩
  · exact Or.inr ⟨0x14, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem size_run (E : Env3) (n t : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E (sizeOps n t) (.running ⟨S, mem⟩, m) =
      (.running ⟨t :: (if n = E.cdsize then 1 else 0) :: S, mem⟩, m) := rfl

theorem raw_plain (kb : Nat) (hkb : kb + 10965 < 65536) : ∀ op ∈ rawOps kb, Plain3 op := by
  intro op hop
  simp only [rawOps, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x37, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

/-- Memory after the copy of the raw challenge. -/
def rawMem (cd : Nat → UInt8) (mem : Nat → Nat) : Nat → Nat :=
  writeMem mem 32 ((List.range 2048).map fun i => (cd (32 + i)).toNat)

theorem raw_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) :
    run1 E (rawOps kb) (.running ⟨S, mem⟩, 0) = (.running ⟨(kb + 10965) :: S, rawMem E.toEnv.cd mem⟩, 2080) := rfl

theorem rawMem_word (cd : Nat → UInt8) (mem : Nat → Nat) (n : Nat) (hn : n < 64) :
    wordAt (rawMem cd mem) (32 * (n + 1)) = cdword cd (32 * (n + 1)) := by
  rw [wordAt_eq, cdword_eq]
  apply wordN_shift
  intro j hj
  unfold rawMem
  rw [wm_in _ _ _ _ (by omega) (by simp; omega)]
  simp only [List.getD_eq_getElem?_getD, List.getElem?_map,
    List.getElem?_range (show 32 * (n + 1) + j - 32 < 2048 by omega), Option.map_some, Option.getD_some]
  congr 2
  omega

/-- The forward kernel on a raw challenge. -/
theorem fwd_raw (E : Env3) (kb : Nat) (hkb : kb + 11305 < 65536) (C : RawCode E kb)
    (h644 : E.cdsize ≠ 644) (h93 : E.cdsize ≠ 93) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  have s1 := reach3_seg E (entryOps kb) (entry_plain kb (by omega)) kb S mem rds 0 _ _ 0 C.entry (entry_run E kb S mem)
  rw [show (assemble (entryOps kb)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (kb + 8) (kb + 10002) _ S mem rds 0 C.entryJ
    (xor_ne 644 E.cdsize (fun h => h644 h.symm)) C.otherD)
  have s3 := reach3_step (st3_jumpdest E (kb + 10002) S mem rds 0 C.otherJ)
  have s4 := reach3_seg E (sizeOps 93 (kb + 11305)) (size_plain _ _ (by decide) (by omega)) (kb + 10002 + 1) S mem rds 0
    _ _ 0 C.hint (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 93 (kb + 11305))).length = 7 from rfl, if_neg (fun h => h93 h.symm),
    show kb + 10002 + 1 + 7 = kb + 10010 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E (kb + 10010) (kb + 11305) S mem rds 0 C.hintJ)
  have s6 := reach3_seg E (sizeOps 160 (kb + 10031)) (size_plain _ _ (by decide) (by omega)) (kb + 10010 + 1) S mem rds 0
    _ _ 0 C.draw (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 (kb + 10031))).length = 7 from rfl, if_neg (fun h => h160 h.symm),
    show kb + 10010 + 1 + 7 = kb + 10018 by omega] at s6
  have s7 := reach3_step (st3_jumpi_no E (kb + 10018) (kb + 10031) S mem rds 0 C.drawJ)
  have s8 := reach3_seg E (rawOps kb) (raw_plain kb (by omega)) (kb + 10018 + 1) S mem rds 0 _ _ 2080 C.raw
    (raw_run E kb S mem)
  rw [show (assemble (rawOps kb)).length = 11 from rfl, show kb + 10018 + 1 + 11 = kb + 10030 by omega] at s8
  have s9 := reach3_step (st3_jump E (kb + 10030) (kb + 10965) S (rawMem E.toEnv.cd mem) rds 2080 C.rawJ C.liftD)
  obtain ⟨B, hB, hok⟩ := fwd_lift_ret E.toEnv kb C.liftJ C.lift C.liftP C.bodyD C.bodyJ C.body C.bodyR S
    (rawMem E.toEnv.cd mem) rds c hcq (fun n hn => by rw [rawMem_word _ _ n hn, hraw n hn])
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ 2080 (.ret B) hB (fun h => by cases h)
  exact ⟨B, m', reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 hm')))))))), hok⟩

/-! The dispatch of the runtimes. -/

/-- DFQ65X2: PUSH32 of the address of the contract, ADDRESS, EQ, PUSH2 1016, then JUMPI. -/
def dispX (a : Nat) : List Op := [.push 32 a, .other 0x30, .other 0x14, .push 2 1016]

/-- DFQ65X2, at 1017: the selector against 0xface6501, PUSH2 1036, then JUMPI. -/
def selX : List Op := [.push 0 0, .cdl, .push 1 224, .shr, .push 4 0xface6501, .other 0x14, .push 2 1036]

/-- DFQ65G2: the same with a copy of the address kept on the stack. -/
def dispG (a : Nat) : List Op := [.push 32 a, .dup 1, .other 0x30, .other 0x14, .push 2 802]

/-- DFQ65G2, at 803: the selector, kept on the stack, against 0xface6501, PUSH2 40161, then JUMPI. -/
def selG : List Op :=
  [.push 0 0, .cdl, .push 1 224, .shr, .dup 1, .push 4 0xface6501, .other 0x14, .push 2 40161]

/-- The selector of a calldata. -/
def selector (cd : Nat → UInt8) : Nat := wshr 224 (cdword cd 0)

theorem dispX_run (E : Env3) (a : Nat) (mem : Nat → Nat) :
    run1 E (dispX a) (.running ⟨[], mem⟩, 0) = (.running ⟨[1016, if E.self = a then 1 else 0], mem⟩, 0) := rfl

theorem selX_run (E : Env3) (mem : Nat → Nat) :
    run1 E selX (.running ⟨[], mem⟩, 0) =
      (.running ⟨[1036, if 0xface6501 = selector E.toEnv.cd then 1 else 0], mem⟩, 0) := rfl

theorem dispG_run (E : Env3) (a : Nat) (mem : Nat → Nat) :
    run1 E (dispG a) (.running ⟨[], mem⟩, 0) = (.running ⟨[802, if E.self = a then 1 else 0, a], mem⟩, 0) := rfl

theorem selG_run (E : Env3) (a : Nat) (mem : Nat → Nat) :
    run1 E selG (.running ⟨[a], mem⟩, 0) =
      (.running ⟨[40161, if 0xface6501 = selector E.toEnv.cd then 1 else 0, selector E.toEnv.cd, a], mem⟩, 0) := rfl

theorem dispX_len (a : Nat) : (assemble (dispX a)).length = 38 := by
  simp [dispX, assemble, enc, be_length]

theorem dispG_len (a : Nat) : (assemble (dispG a)).length = 39 := by
  simp [dispG, assemble, enc, be_length]

theorem dispX_ok (a : Nat) (ha : a < 2^256) : ∀ op ∈ dispX a, Plain3 op := by
  intro op hop
  simp only [dispX, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by rw [show (256 : Nat)^32 = 2^256 by decide]; exact ha⟩, rfl⟩
  · exact Or.inr ⟨0x30, rfl, by decide⟩
  · exact Or.inr ⟨0x14, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩

theorem dispG_ok (a : Nat) (ha : a < 2^256) : ∀ op ∈ dispG a, Plain3 op := by
  intro op hop
  simp only [dispG, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by rw [show (256 : Nat)^32 = 2^256 by decide]; exact ha⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x30, rfl, by decide⟩
  · exact Or.inr ⟨0x14, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩

/-- The dispatch code of DFQ65X2 in a call frame at address `E.self`. -/
structure DispX (E : Env3) : Prop where
  self : E.self < 2^256
  head : CodeAt E.toEnv.code 0 ((assemble (dispX E.self)).map UInt8.toNat)
  headJ : E.toEnv.code 38 = 0x57
  selD : E.toEnv.jd 1016 = true
  selJ : E.toEnv.code 1016 = 0x5b
  sel : CodeAt E.toEnv.code 1017 ((assemble selX).map UInt8.toNat)
  selI : E.toEnv.code 1031 = 0x57
  kerD : E.toEnv.jd 1036 = true
  kerJ : E.toEnv.code 1036 = 0x5b

/-- The dispatch code of DFQ65G2 in a call frame at address `E.self`. -/
structure DispG (E : Env3) : Prop where
  self : E.self < 2^256
  head : CodeAt E.toEnv.code 0 ((assemble (dispG E.self)).map UInt8.toNat)
  headJ : E.toEnv.code 39 = 0x57
  selD : E.toEnv.jd 802 = true
  selJ : E.toEnv.code 802 = 0x5b
  sel : CodeAt E.toEnv.code 803 ((assemble selG).map UInt8.toNat)
  selI : E.toEnv.code 818 = 0x57
  kerD : E.toEnv.jd 40161 = true
  kerJ : E.toEnv.code 40161 = 0x5b

theorem x2_dispatch (E : Env3) (D : DispX E) (hsel : selector E.toEnv.cd = 0xface6501) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨1037, [], mem, rds⟩, 0) := by
  have s1 := reach3_seg E (dispX E.self) (dispX_ok _ D.self) 0 [] mem rds 0 _ _ 0 D.head (dispX_run E _ mem)
  rw [dispX_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 38) 1016 1 [] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 1016 [] mem rds 0 D.selJ)
  have s4 := reach3_seg E selX (seg3OK_sound selX (by decide)) (1016 + 1) [] mem rds 0 _ _ 0 D.sel (selX_run E mem)
  rw [show 1016 + 1 + (assemble selX).length = 1031 from rfl, if_pos hsel.symm] at s4
  have s5 := reach3_step (st3_jumpi_yes E 1031 1036 1 [] mem rds 0 D.selI (by decide) D.kerD)
  have s6 := reach3_step (st3_jumpdest E 1036 [] mem rds 0 D.kerJ)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5 s6))))

theorem g2_dispatch (E : Env3) (D : DispG E) (hsel : selector E.toEnv.cd = 0xface6501) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨40162, [selector E.toEnv.cd, E.self], mem, rds⟩, 0) := by
  have s1 := reach3_seg E (dispG E.self) (dispG_ok _ D.self) 0 [] mem rds 0 _ _ 0 D.head (dispG_run E _ mem)
  rw [dispG_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 39) 802 1 [E.self] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 802 [E.self] mem rds 0 D.selJ)
  have s4 := reach3_seg E selG (seg3OK_sound selG (by decide)) (802 + 1) [E.self] mem rds 0 _ _ 0 D.sel
    (selG_run E _ mem)
  rw [show 802 + 1 + (assemble selG).length = 818 from rfl, if_pos hsel.symm] at s4
  have s5 := reach3_step (st3_jumpi_yes E 818 40161 1 [selector E.toEnv.cd, E.self] mem rds 0 D.selI (by decide)
    D.kerD)
  have s6 := reach3_step (st3_jumpdest E 40161 [selector E.toEnv.cd, E.self] mem rds 0 D.kerJ)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5 s6))))

/-! Calls of the contracts. -/

/-- DFQ65X2 called with the selector 0xface6501 and one polynomial of the response. -/
theorem dfq65x2_response (E : Env3) (D : DispX E) (C : RespCode E 1037)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := x2_dispatch E D hsel mem rds
  obtain ⟨h1, h2⟩ := fwd_response' E 1037 (by decide) C hsz hz [] mem rds
  exact ⟨fun hr => by obtain ⟨B, m', hB, hok⟩ := h1 hr; exact ⟨B, m', reach3_trans d hB, hok⟩,
    fun hr => by obtain ⟨m', hB⟩ := h2 hr; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ65G2 called with the selector 0xface6501 and one polynomial of the response. -/
theorem dfq65g2_response (E : Env3) (D : DispG E) (C : RespCode E 40162)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := g2_dispatch E D hsel mem rds
  obtain ⟨h1, h2⟩ := fwd_response' E 40162 (by decide) C hsz hz _ mem rds
  exact ⟨fun hr => by obtain ⟨B, m', hB, hok⟩ := h1 hr; exact ⟨B, m', reach3_trans d hB, hok⟩,
    fun hr => by obtain ⟨m', hB⟩ := h2 hr; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ65X2 called with the selector 0xface6501 and a raw challenge. -/
theorem dfq65x2_raw (E : Env3) (D : DispX E) (C : RawCode E 1037) (hsel : selector E.toEnv.cd = 0xface6501)
    (h644 : E.cdsize ≠ 644) (h93 : E.cdsize ≠ 93) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨B, m', hB, hok⟩ := fwd_raw E 1037 (by decide) C h644 h93 h160 c hcq hraw [] mem rds
  exact ⟨B, m', reach3_trans (x2_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ65G2 called with the selector 0xface6501 and a raw challenge. -/
theorem dfq65g2_raw (E : Env3) (D : DispG E) (C : RawCode E 40162) (hsel : selector E.toEnv.cd = 0xface6501)
    (h644 : E.cdsize ≠ 644) (h93 : E.cdsize ≠ 93) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨B, m', hB, hok⟩ := fwd_raw E 40162 (by decide) C h644 h93 h160 c hcq hraw _ mem rds
  exact ⟨B, m', reach3_trans (g2_dispatch E D hsel mem rds) hB, hok⟩

end MLDSA.KS.Dec
