/- SPDX-License-Identifier: MIT
   The forward kernel of DFQ87X2 (runtime [1009, 15507): kern87A, bodyB, kern87B, checked
   against the artifact by tools/l5g_gen.py --check): its layout, the
   dispatch of a self-call with the selector 0xface6501, and the raw
   challenge path.

   Layout (offsets from kb = 1009): entry test CALLDATASIZE = 644 at 1 (the
   kernel of the 65 verifier moved to kb + 1 = 1010), the response decoder
   at 10, the NTT body at 3821 (JUMPDEST, the 6171 bytes of bodyB shared
   with DFQ65X2, RETURN at 9993), the rejection at 9994, the route of the
   other sizes at 10003 (115: hint decoder at 12514, 160: draw at 11041,
   else: raw challenge), the lift at 11155 (liftB shared with DFQ65X2, then
   PUSH2 4830 JUMP).

   fwd87_raw / dfq87x2_raw: with a calldata size other than 644, 115 and
   160, the kernel copies 2048 bytes of calldata from offset 32 and lifts
   them: when these 64 words hold canonical coefficients c, it returns a
   block that satisfies BlockOK c (the input of the slab terminal). -/
import L5g.Fwd87Data
import MLDSA.KS.Dec.Call

set_option autoImplicit false

namespace MLDSA.KS.L5g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.KS.Dec (selector sizeOps size_plain size_run rawMem rawMem_word xor_ne)

/-! ## Byte checks on kern44 -/

def entryOps87 : List Op := [.other 0x36, .push 2 644, .xor, .push 2 11012]
def rawOps87 : List Op := [.push 2 2048, .push 1 32, .push 1 32, .other 0x37, .push 2 12174]

set_option maxRecDepth 200000 in
theorem kern87A_ok : kern87A.length = 3822 ∧ kern87A.getD 0 0 = 0x5b ∧
    sliceOK kern87A 1 ((assemble entryOps87).map UInt8.toNat) = true ∧ kern87A.getD 9 0 = 0x57 ∧
    kern87A.getD 3821 0 = 0x5b := by
  decide +kernel

set_option maxRecDepth 200000 in
theorem kern87B_ok : kern87B.length = 4505 ∧ kern87B.getD 0 0 = 0xf3 ∧ kern87B.getD 10 0 = 0x5b ∧
    sliceOK kern87B 11 ((assemble (sizeOps 115 12514)).map UInt8.toNat) = true ∧ kern87B.getD 18 0 = 0x57 ∧
    sliceOK kern87B 19 ((assemble (sizeOps 160 11041)).map UInt8.toNat) = true ∧ kern87B.getD 26 0 = 0x57 ∧
    sliceOK kern87B 27 ((assemble rawOps87).map UInt8.toNat) = true ∧ kern87B.getD 38 0 = 0x56 ∧
    kern87B.getD 1172 0 = 0x5b ∧ sliceOK kern87B 1173 liftB = true ∧
    sliceOK kern87B 1508 [0x61, 4830 / 256, 4830 % 256, 0x56] = true := by
  decide +kernel

/-- The code of the kernel (runtime [1009, 15507): kern87A, the NTT body bodyB, kern87B) and the jump
    destinations it uses. -/
structure Kern87 (E : Env) : Prop where
  kernA : CodeAt E.code 1009 kern87A
  body : CodeAt E.code 4831 bodyB
  kernB : CodeAt E.code 11002 kern87B
  jdOther : E.jd 11012 = true
  jdLift : E.jd 12174 = true
  jdBody : E.jd 4830 = true

theorem kA87_byte (E : Env) (K : Kern87 E) (o b : Nat) (ho : o < 3822) (hb : kern87A.getD o 0 = b) :
    E.code (1009 + o) = b :=
  byte_of _ _ _ K.kernA o b (by rw [kern87A_ok.1]; exact ho) hb

theorem kA87_slice (E : Env) (K : Kern87 E) (o : Nat) (P : List Nat) (h : sliceOK kern87A o P = true) :
    CodeAt E.code (1009 + o) P :=
  codeAt_of_slice _ _ _ K.kernA o P h

theorem kB87_byte (E : Env) (K : Kern87 E) (o b : Nat) (ho : o < 4505) (hb : kern87B.getD o 0 = b) :
    E.code (11002 + o) = b :=
  byte_of _ _ _ K.kernB o b (by rw [kern87B_ok.1]; exact ho) hb

theorem kB87_slice (E : Env) (K : Kern87 E) (o : Nat) (P : List Nat) (h : sliceOK kern87B o P = true) :
    CodeAt E.code (11002 + o) P :=
  codeAt_of_slice _ _ _ K.kernB o P h

/-! ## The lift of DFQ87X2 -/

/-- The kernel entered at the challenge lift (runtime 12174). -/
theorem fwd87_lift_ret (E : Env) (K : Kern87 E)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    ∃ B, Reach E (.run ⟨12174, S, mem, rds⟩) (.ret B) ∧ BlockOK c B := by
  obtain ⟨-, -, -, -, b3821⟩ := kern87A_ok
  obtain ⟨-, b10389, -, -, -, -, -, -, -, b1172, slift, sjp⟩ := kern87B_ok
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have hj0 : E.code 12174 = 0x5b := kB87_byte E K 1172 _ (by decide) b1172
  have hl : CodeAt E.code 12175 liftB := kB87_slice E K 1173 _ slift
  have hjp : CodeAt E.code 12510 [0x61, 4830 / 256, 4830 % 256, 0x56] := kB87_slice E K 1508 _ sjp
  have s0 := reach_step (st_jumpdest E 12174 S mem rds hj0)
  have s1 := reach_seg E liftOps (segOK_sound _ hseg) (12174 + 1) S mem rds S (liftMem mem)
    (by rw [hbytes]; exact hl) (lift_run E.cd S mem)
  rw [hlen'] at s1
  have b0 : E.code 12510 = 0x61 := hjp 0 (by decide)
  have b1 : E.code (12510 + 1) = 4830 / 256 := hjp 1 (by decide)
  have b2 : E.code (12510 + 2) = 4830 % 256 := hjp 2 (by decide)
  have b3 : E.code (12510 + 3) = 0x56 := hjp 3 (by decide)
  have s2 := reach_step (st_push2 E 12510 S (liftMem mem) rds b0)
  rw [b1, b2] at s2
  have s3 := reach_step (st_jump E (12510 + 3) 4830 S (liftMem mem) rds b3 K.jdBody)
  obtain ⟨B, s4, hB⟩ := fwd_body_ret E 4830 (kA87_byte E K 3821 _ (by decide) b3821)
    K.body (kB87_byte E K 0 _ (by decide) b10389) S (liftMem mem) rds c (liftV c)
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

theorem entry87_run (E : Env3) (S : List Nat) (mem : Nat → Nat) :
    run1 E entryOps87 (.running ⟨S, mem⟩, 0) = (.running ⟨11012 :: wxor 644 E.cdsize :: S, mem⟩, 0) := rfl

theorem raw87_run (E : Env3) (S : List Nat) (mem : Nat → Nat) :
    run1 E rawOps87 (.running ⟨S, mem⟩, 0) = (.running ⟨12174 :: S, rawMem E.toEnv.cd mem⟩, 2080) := rfl

theorem fwd87_raw (E : Env3) (K : Kern87 E.toEnv)
    (h644 : E.cdsize ≠ 644) (h115 : E.cdsize ≠ 115) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨-, b0, sE, b9, -⟩ := kern87A_ok
  obtain ⟨-, -, b10399, sH, b10407, sD, b10415, sR, b10427, -, -, -⟩ := kern87B_ok
  have s0 := reach3_step (st3_jumpdest E 1009 S mem rds 0 (kA87_byte E.toEnv K 0 _ (by decide) b0))
  have s1 := reach3_seg E entryOps87 (seg3OK_sound _ (by decide)) (1009 + 1) S mem rds 0 _ _ 0
    (kA87_slice E.toEnv K 1 _ sE) (entry87_run E S mem)
  rw [show (assemble entryOps87).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (1009 + 1 + 8) 11012 _ S mem rds 0 (kA87_byte E.toEnv K 9 _ (by decide) b9)
    (xor_ne 644 E.cdsize (fun h => h644 h.symm)) K.jdOther)
  have s3 := reach3_step (st3_jumpdest E 11012 S mem rds 0 (kB87_byte E.toEnv K 10 _ (by decide) b10399))
  have s4 := reach3_seg E (sizeOps 115 12514) (size_plain _ _ (by decide) (by decide)) (11012 + 1) S mem rds 0
    _ _ 0 (kB87_slice E.toEnv K 11 _ sH) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 115 12514)).length = 7 from rfl, if_neg (fun h => h115 h.symm)] at s4
  have s5 := reach3_step (st3_jumpi_no E (11012 + 1 + 7) 12514 S mem rds 0 (kB87_byte E.toEnv K 18 _ (by decide) b10407))
  have s6 := reach3_seg E (sizeOps 160 11041) (size_plain _ _ (by decide) (by decide)) (11012 + 1 + 7 + 1) S mem rds 0
    _ _ 0 (kB87_slice E.toEnv K 19 _ sD) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 160 11041)).length = 7 from rfl, if_neg (fun h => h160 h.symm)] at s6
  have s7 := reach3_step (st3_jumpi_no E (11012 + 1 + 7 + 1 + 7) 11041 S mem rds 0
    (kB87_byte E.toEnv K 26 _ (by decide) b10415))
  have s8 := reach3_seg E rawOps87 (seg3OK_sound _ (by decide)) (11012 + 1 + 7 + 1 + 7 + 1) S mem rds 0 _ _ 2080
    (kB87_slice E.toEnv K 27 _ sR) (raw87_run E S mem)
  rw [show (assemble rawOps87).length = 11 from rfl] at s8
  have s9 := reach3_step (st3_jump E (11012 + 1 + 7 + 1 + 7 + 1 + 11) 12174 S (rawMem E.toEnv.cd mem) rds 2080
    (kB87_byte E.toEnv K 38 _ (by decide) b10427) K.jdLift)
  obtain ⟨B, hB, hok⟩ := fwd87_lift_ret E.toEnv K S (rawMem E.toEnv.cd mem) rds c hcq
    (fun n hn => by rw [rawMem_word _ _ n hn, hraw n hn])
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ 2080 (.ret B) hB (fun h => by cases h)
  exact ⟨B, m', reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 hm'))))))))), hok⟩

/-! ## The dispatch of a self-call -/

/-- DFQ87X2: PUSH32 of the address of the contract, ADDRESS, EQ, PUSH2 989, then JUMPI. -/
def dispX87 (a : Nat) : List Op := [.push 32 a, .other 0x30, .other 0x14, .push 2 989]

/-- DFQ87X2, at 990: the selector against 0xface6501, PUSH2 1009, then JUMPI. -/
def selX87 : List Op := [.push 0 0, .cdl, .push 1 224, .shr, .push 4 0xface6501, .other 0x14, .push 2 1009]

/-- The dispatch code of DFQ87X2 in a call frame at address `E.self`: the PUSH32 holds the address
    (the immutable of the constructor), the rest is the runtime bytes head87 and sel87. -/
structure Disp87 (E : Env3) : Prop where
  self : E.self < 2^256
  head : CodeAt E.toEnv.code 0 ((assemble (dispX87 E.self)).map UInt8.toNat)
  headJ : E.toEnv.code 38 = 0x57
  sel : CodeAt E.toEnv.code 989 sel87
  selD : E.toEnv.jd 989 = true
  kerD : E.toEnv.jd 1009 = true

theorem dispX87_len (a : Nat) : (assemble (dispX87 a)).length = 38 := by
  simp [dispX87, assemble, enc, be_length]

/-- The bytes 33 to 38 of the head of the deployed runtime are those of dispX87. -/
theorem head87_eq (a : Nat) : ((assemble (dispX87 a)).map UInt8.toNat).drop 33 ++ [0x57] = head87 := by
  simp [dispX87, assemble, enc, be_length, head87, head87c0]
  rfl

set_option maxRecDepth 100000 in
theorem sel87_ok : sel87 = 0x5b :: ((assemble selX87).map UInt8.toNat ++ [0x57, 0x61, 21542 / 256, 21542 % 256, 0x56]) := by
  decide +kernel

theorem x87_dispatch (E : Env3) (D : Disp87 E) (hsel : selector E.toEnv.cd = 0xface6501)
    (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨1009, [], mem, rds⟩, 0) := by
  have cs := D.sel
  rw [sel87_ok] at cs
  have s1 := reach3_seg E (dispX87 E.self) (Dec.dispX_ok _ D.self |> fun h => by
      intro op hop
      simp only [dispX87, List.mem_cons, List.mem_nil_iff, or_false] at hop
      rcases hop with rfl | rfl | rfl | rfl
      · exact Or.inl ⟨⟨by decide, by rw [show (256 : Nat)^32 = 2^256 by decide]; exact D.self⟩, rfl⟩
      · exact Or.inr ⟨0x30, rfl, by decide⟩
      · exact Or.inr ⟨0x14, rfl, by decide⟩
      · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩) 0 [] mem rds 0 _ _ 0 D.head (by rfl)
  rw [dispX87_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 38) 989 1 [] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 989 [] mem rds 0 (codeAt_head _ _ _ _ cs))
  have cs' := codeAt_left _ _ _ _ (codeAt_tail _ _ _ _ cs)
  have s4 := reach3_seg E selX87 (seg3OK_sound selX87 (by decide)) (989 + 1) [] mem rds 0 _ _ 0 cs'
    (show run1 E selX87 (.running ⟨[], mem⟩, 0) =
      (.running ⟨[1009, if 0xface6501 = selector E.toEnv.cd then 1 else 0], mem⟩, 0) from rfl)
  rw [show 989 + 1 + (assemble selX87).length = 1004 from rfl, if_pos hsel.symm] at s4
  have cj := codeAt_right _ _ _ _ (codeAt_tail _ _ _ _ cs)
  have s5 := reach3_step (st3_jumpi_yes E 1004 1009 1 [] mem rds 0 (codeAt_head _ _ _ _ cj) (by decide) D.kerD)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))

/-- DFQ87X2 called with the selector 0xface6501 and a raw challenge. -/
theorem dfq87x2_raw (E : Env3) (D : Disp87 E) (K : Kern87 E.toEnv) (hsel : selector E.toEnv.cd = 0xface6501)
    (h644 : E.cdsize ≠ 644) (h115 : E.cdsize ≠ 115) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨B, m', hB, hok⟩ := fwd87_raw E K h644 h115 h160 c hcq hraw [] mem rds
  exact ⟨B, m', reach3_trans (x87_dispatch E D hsel mem rds) hB, hok⟩

end MLDSA.KS.L5g
