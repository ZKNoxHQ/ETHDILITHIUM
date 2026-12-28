/- SPDX-License-Identifier: MIT
   The forward kernel of DFQ44X2 (runtime [1009, 13267): kern44A, bodyB, kern44B, checked
   against the artifact by tools/l5c_gen.py --check): its layout, the
   dispatch of a self-call with the selector 0xface6501, and the raw
   challenge path.

   Layout (offsets from kb = 1009): entry test CALLDATASIZE = 582 at 0, the
   response decoder at 9, the NTT body at 4217 (JUMPDEST, the 6171 bytes of
   bodyB shared with DFQ65X2, RETURN at 10389), the rejection at 10390, the
   route of the other sizes at 10399 (116: hint decoder at 12531, 160: draw
   at 11437, else: raw challenge), the lift at 11182 (liftB shared with
   DFQ65X2, then PUSH2 5226 JUMP).

   fwd44_raw / dfq44x2_raw: with a calldata size other than 582, 116 and
   160, the kernel copies 2048 bytes of calldata from offset 32 and lifts
   them: when these 64 words hold canonical coefficients c, it returns a
   block that satisfies BlockOK c (the input of the slab terminal). -/
import L5c.Fwd44Data
import MLDSA.KS.Dec.Call

set_option autoImplicit false

namespace MLDSA.KS.L5c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.KS.Dec (selector sizeOps size_plain size_run rawMem rawMem_word xor_ne)

/-! ## Byte checks on kern44 -/

def entryOps44 : List Op := [.other 0x36, .push 2 582, .xor, .push 2 11408]
def rawOps44 : List Op := [.push 2 2048, .push 1 32, .push 1 32, .other 0x37, .push 2 12191]

set_option maxRecDepth 200000 in
theorem kern44A_ok : kern44A.length = 4218 ∧ kern44A.getD 0 0 = 0x5b ∧
    sliceOK kern44A 1 ((assemble entryOps44).map UInt8.toNat) = true ∧ kern44A.getD 9 0 = 0x57 ∧
    kern44A.getD 4217 0 = 0x5b := by
  decide +kernel

set_option maxRecDepth 200000 in
theorem kern44B_ok : kern44B.length = 1869 ∧ kern44B.getD 0 0 = 0xf3 ∧ kern44B.getD 10 0 = 0x5b ∧
    sliceOK kern44B 11 ((assemble (sizeOps 116 12531)).map UInt8.toNat) = true ∧ kern44B.getD 18 0 = 0x57 ∧
    sliceOK kern44B 19 ((assemble (sizeOps 160 11437)).map UInt8.toNat) = true ∧ kern44B.getD 26 0 = 0x57 ∧
    sliceOK kern44B 27 ((assemble rawOps44).map UInt8.toNat) = true ∧ kern44B.getD 38 0 = 0x56 ∧
    kern44B.getD 793 0 = 0x5b ∧ sliceOK kern44B 794 liftB = true ∧
    sliceOK kern44B 1129 [0x61, 5226 / 256, 5226 % 256, 0x56] = true := by
  decide +kernel

/-- The code of the kernel (runtime [1009, 13267): kern44A, the NTT body bodyB, kern44B) and the jump
    destinations it uses. -/
structure Kern44 (E : Env) : Prop where
  kernA : CodeAt E.code 1009 kern44A
  body : CodeAt E.code 5227 bodyB
  kernB : CodeAt E.code 11398 kern44B
  jdOther : E.jd 11408 = true
  jdLift : E.jd 12191 = true
  jdBody : E.jd 5226 = true

theorem kA_byte (E : Env) (K : Kern44 E) (o b : Nat) (ho : o < 4218) (hb : kern44A.getD o 0 = b) :
    E.code (1009 + o) = b :=
  byte_of _ _ _ K.kernA o b (by rw [kern44A_ok.1]; exact ho) hb

theorem kA_slice (E : Env) (K : Kern44 E) (o : Nat) (P : List Nat) (h : sliceOK kern44A o P = true) :
    CodeAt E.code (1009 + o) P :=
  codeAt_of_slice _ _ _ K.kernA o P h

theorem kB_byte (E : Env) (K : Kern44 E) (o b : Nat) (ho : o < 1869) (hb : kern44B.getD o 0 = b) :
    E.code (11398 + o) = b :=
  byte_of _ _ _ K.kernB o b (by rw [kern44B_ok.1]; exact ho) hb

theorem kB_slice (E : Env) (K : Kern44 E) (o : Nat) (P : List Nat) (h : sliceOK kern44B o P = true) :
    CodeAt E.code (11398 + o) P :=
  codeAt_of_slice _ _ _ K.kernB o P h

/-! ## The lift of DFQ44X2 -/

/-- The kernel entered at the challenge lift (runtime 12191). -/
theorem fwd44_lift_ret (E : Env) (K : Kern44 E)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    ∃ B, Reach E (.run ⟨12191, S, mem, rds⟩) (.ret B) ∧ BlockOK c B := by
  obtain ⟨-, -, -, -, b4217⟩ := kern44A_ok
  obtain ⟨-, b10389, -, -, -, -, -, -, -, b11182, slift, sjp⟩ := kern44B_ok
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have hj0 : E.code 12191 = 0x5b := kB_byte E K 793 _ (by decide) b11182
  have hl : CodeAt E.code 12192 liftB := kB_slice E K 794 _ slift
  have hjp : CodeAt E.code 12527 [0x61, 5226 / 256, 5226 % 256, 0x56] := kB_slice E K 1129 _ sjp
  have s0 := reach_step (st_jumpdest E 12191 S mem rds hj0)
  have s1 := reach_seg E liftOps (segOK_sound _ hseg) (12191 + 1) S mem rds S (liftMem mem)
    (by rw [hbytes]; exact hl) (lift_run E.cd S mem)
  rw [hlen'] at s1
  have b0 : E.code 12527 = 0x61 := hjp 0 (by decide)
  have b1 : E.code (12527 + 1) = 5226 / 256 := hjp 1 (by decide)
  have b2 : E.code (12527 + 2) = 5226 % 256 := hjp 2 (by decide)
  have b3 : E.code (12527 + 3) = 0x56 := hjp 3 (by decide)
  have s2 := reach_step (st_push2 E 12527 S (liftMem mem) rds b0)
  rw [b1, b2] at s2
  have s3 := reach_step (st_jump E (12527 + 3) 5226 S (liftMem mem) rds b3 K.jdBody)
  obtain ⟨B, s4, hB⟩ := fwd_body_ret E 5226 (kA_byte E K 4217 _ (by decide) b4217)
    K.body (kB_byte E K 0 _ (by decide) b10389) S (liftMem mem) rds c (liftV c)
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
  exact ⟨B, reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 s4))), hB⟩

/-! ## The raw challenge path -/

theorem entry44_run (E : Env3) (S : List Nat) (mem : Nat → Nat) :
    run1 E entryOps44 (.running ⟨S, mem⟩, 0) = (.running ⟨11408 :: wxor 582 E.cdsize :: S, mem⟩, 0) := rfl

theorem raw44_run (E : Env3) (S : List Nat) (mem : Nat → Nat) :
    run1 E rawOps44 (.running ⟨S, mem⟩, 0) = (.running ⟨12191 :: S, rawMem E.toEnv.cd mem⟩, 2080) := rfl

theorem fwd44_raw (E : Env3) (K : Kern44 E.toEnv)
    (h582 : E.cdsize ≠ 582) (h116 : E.cdsize ≠ 116) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨-, b0, sE, b9, -⟩ := kern44A_ok
  obtain ⟨-, -, b10399, sH, b10407, sD, b10415, sR, b10427, -, -, -⟩ := kern44B_ok
  have s0 := reach3_step (st3_jumpdest E 1009 S mem rds 0 (kA_byte E.toEnv K 0 _ (by decide) b0))
  have s1 := reach3_seg E entryOps44 (seg3OK_sound _ (by decide)) (1009 + 1) S mem rds 0 _ _ 0
    (kA_slice E.toEnv K 1 _ sE) (entry44_run E S mem)
  rw [show (assemble entryOps44).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (1009 + 1 + 8) 11408 _ S mem rds 0 (kA_byte E.toEnv K 9 _ (by decide) b9)
    (xor_ne 582 E.cdsize (fun h => h582 h.symm)) K.jdOther)
  have s3 := reach3_step (st3_jumpdest E 11408 S mem rds 0 (kB_byte E.toEnv K 10 _ (by decide) b10399))
  have s4 := reach3_seg E (sizeOps 116 12531) (size_plain _ _ (by decide) (by decide)) (11408 + 1) S mem rds 0
    _ _ 0 (kB_slice E.toEnv K 11 _ sH) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 12531)).length = 7 from rfl, if_neg (fun h => h116 h.symm)] at s4
  have s5 := reach3_step (st3_jumpi_no E (11408 + 1 + 7) 12531 S mem rds 0 (kB_byte E.toEnv K 18 _ (by decide) b10407))
  have s6 := reach3_seg E (sizeOps 160 11437) (size_plain _ _ (by decide) (by decide)) (11408 + 1 + 7 + 1) S mem rds 0
    _ _ 0 (kB_slice E.toEnv K 19 _ sD) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 11437)).length = 7 from rfl, if_neg (fun h => h160 h.symm)] at s6
  have s7 := reach3_step (st3_jumpi_no E (11408 + 1 + 7 + 1 + 7) 11437 S mem rds 0
    (kB_byte E.toEnv K 26 _ (by decide) b10415))
  have s8 := reach3_seg E rawOps44 (seg3OK_sound _ (by decide)) (11408 + 1 + 7 + 1 + 7 + 1) S mem rds 0 _ _ 2080
    (kB_slice E.toEnv K 27 _ sR) (raw44_run E S mem)
  rw [show (assemble rawOps44).length = 11 from rfl] at s8
  have s9 := reach3_step (st3_jump E (11408 + 1 + 7 + 1 + 7 + 1 + 11) 12191 S (rawMem E.toEnv.cd mem) rds 2080
    (kB_byte E.toEnv K 38 _ (by decide) b10427) K.jdLift)
  obtain ⟨B, hB, hok⟩ := fwd44_lift_ret E.toEnv K S (rawMem E.toEnv.cd mem) rds c hcq
    (fun n hn => by rw [rawMem_word _ _ n hn, hraw n hn])
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ 2080 (.ret B) hB (fun h => by cases h)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 hm'))))))))), hok⟩

/-! ## The dispatch of a self-call -/

/-- DFQ44X2: PUSH32 of the address of the contract, ADDRESS, EQ, PUSH2 989, then JUMPI. -/
def dispX44 (a : Nat) : List Op := [.push 32 a, .other 0x30, .other 0x14, .push 2 989]

/-- DFQ44X2, at 990: the selector against 0xface6501, PUSH2 1009, then JUMPI. -/
def selX44 : List Op := [.push 0 0, .cdl, .push 1 224, .shr, .push 4 0xface6501, .other 0x14, .push 2 1009]

/-- The dispatch code of DFQ44X2 in a call frame at address `E.self`: the PUSH32 holds the address
    (the immutable of the constructor), the rest is the runtime bytes head44 and sel44. -/
structure Disp44 (E : Env3) : Prop where
  self : E.self < 2^256
  head : CodeAt E.toEnv.code 0 ((assemble (dispX44 E.self)).map UInt8.toNat)
  headJ : E.toEnv.code 38 = 0x57
  sel : CodeAt E.toEnv.code 989 sel44
  selD : E.toEnv.jd 989 = true
  kerD : E.toEnv.jd 1009 = true

theorem dispX44_len (a : Nat) : (assemble (dispX44 a)).length = 38 := by
  simp [dispX44, assemble, enc, be_length]

/-- The bytes 33 to 38 of the head of the deployed runtime are those of dispX44. -/
theorem head44_eq (a : Nat) : ((assemble (dispX44 a)).map UInt8.toNat).drop 33 ++ [0x57] = head44 := by
  simp [dispX44, assemble, enc, be_length, head44, head44c0]
  rfl

set_option maxRecDepth 100000 in
theorem sel44_ok : sel44 = 0x5b :: ((assemble selX44).map UInt8.toNat ++ [0x57, 0x61, 21381 / 256, 21381 % 256, 0x56]) := by
  decide +kernel

theorem x44_dispatch (E : Env3) (D : Disp44 E) (hsel : selector E.toEnv.cd = 0xface6501)
    (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨1009, [], mem, rds⟩, 0) := by
  have cs := D.sel
  rw [sel44_ok] at cs
  have s1 := reach3_seg E (dispX44 E.self) (Dec.dispX_ok _ D.self |> fun h => by
      intro op hop
      simp only [dispX44, List.mem_cons, List.mem_nil_iff, or_false] at hop
      rcases hop with rfl | rfl | rfl | rfl
      · exact Or.inl ⟨⟨by decide, by rw [show (256 : Nat)^32 = 2^256 by decide]; exact D.self⟩, rfl⟩
      · exact Or.inr ⟨0x30, rfl, by decide⟩
      · exact Or.inr ⟨0x14, rfl, by decide⟩
      · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩) 0 [] mem rds 0 _ _ 0 D.head (by rfl)
  rw [dispX44_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 38) 989 1 [] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 989 [] mem rds 0 (codeAt_head _ _ _ _ cs))
  have cs' := codeAt_left _ _ _ _ (codeAt_tail _ _ _ _ cs)
  have s4 := reach3_seg E selX44 (seg3OK_sound selX44 (by decide)) (989 + 1) [] mem rds 0 _ _ 0 cs'
    (show run1 E selX44 (.running ⟨[], mem⟩, 0) =
      (.running ⟨[1009, if 0xface6501 = selector E.toEnv.cd then 1 else 0], mem⟩, 0) from rfl)
  rw [show 989 + 1 + (assemble selX44).length = 1004 from rfl, if_pos hsel.symm] at s4
  have cj := codeAt_right _ _ _ _ (codeAt_tail _ _ _ _ cs)
  have s5 := reach3_step (st3_jumpi_yes E 1004 1009 1 [] mem rds 0 (codeAt_head _ _ _ _ cj) (by decide) D.kerD)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))

/-- DFQ44X2 called with the selector 0xface6501 and a raw challenge. -/
theorem dfq44x2_raw (E : Env3) (D : Disp44 E) (K : Kern44 E.toEnv) (hsel : selector E.toEnv.cd = 0xface6501)
    (h582 : E.cdsize ≠ 582) (h116 : E.cdsize ≠ 116) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨B, m', hB, hok⟩ := fwd44_raw E K h582 h116 h160 c hcq hraw [] mem rds
  exact ⟨B, m', reach3_trans (x44_dispatch E D hsel mem rds) hB, hok⟩

end MLDSA.KS.L5c
