/- SPDX-License-Identifier: MIT
   Blocks of the tail glue: a STATICCALL with any prologue, the setup of
   rows 1 to 5 and of row 0, and the final comparison with c̃ and return. -/
import MLDSA.KS.Q.GlueRows

namespace MLDSA.KS.Q
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv

theorem xor_zero_eq (a b : Nat) (h : a ^^^ b = 0) : a = b := by
  apply Nat.eq_of_testBit_eq
  intro i
  have := congrArg (fun x => Nat.testBit x i) h
  simp [Nat.testBit_xor] at this
  exact this

theorem or_zero (a b : Nat) (h : a ||| b = 0) : a = 0 ∧ b = 0 := by
  constructor <;> apply Nat.eq_of_testBit_eq <;> intro i <;>
  have := congrArg (fun x => Nat.testBit x i) h <;> simp [Nat.testBit_or] at this <;> simp [this]

/-! ## STATICCALL with a prologue P and the check RETURNDATASIZE = ex -/

def postQ (wq ex wf fail : Nat) : List Op := [.push wq ex, .xor, .or, .push wf fail]

theorem call_gen (E : Env) (pc : Nat) (P : List Op) (wq ex wf fail : Nat)
    (hP : segOK P = true) (hQ : segOK (postQ wq ex wf fail) = true)
    (hcP : CodeAt E.code pc ((assemble P).map UInt8.toNat))
    (hcC : CodeAt E.code (pc + (assemble P).length) [0x5a, 0xfa, 0x15, 0x3d])
    (hcQ : CodeAt E.code (pc + (assemble P).length + 4) ((assemble (postQ wq ex wf fail)).map UInt8.toNat))
    (hcJ : E.code (pc + (assemble P).length + 4 + (assemble (postQ wq ex wf fail)).length) = 0x57)
    (S : List Nat) (M : Nat → Nat) (rds : Nat) (a ao an ro rn : Nat) (M' : Nat → Nat)
    (hrun : run E.cd P (.running ⟨S, M⟩) = .running ⟨a :: ao :: an :: ro :: rn :: S, M'⟩)
    (out : List Nat) (hcall : E.call a (readMem M' ao an) = some out) (hl : out.length = ex) :
    Reach E (.run ⟨pc, S, M, rds⟩)
      (.run ⟨pc + (assemble P).length + 4 + (assemble (postQ wq ex wf fail)).length + 1, S,
        writeMem M' ro (out.take rn), ex⟩) := by
  generalize hlp : (assemble P).length = lp at *
  generalize hlq : (assemble (postQ wq ex wf fail)).length = lq at *
  have c16 := codeAt_head _ _ _ _ hcC
  have c17 := codeAt_head _ _ _ _ (codeAt_tail _ _ _ _ hcC)
  have c18 := codeAt_head _ _ _ _ (codeAt_tail _ _ _ _ (codeAt_tail _ _ _ _ hcC))
  have c19 := codeAt_head _ _ _ _ (codeAt_tail _ _ _ _ (codeAt_tail _ _ _ _ (codeAt_tail _ _ _ _ hcC)))
  have s1 := reach_seg E P (segOK_sound _ hP) pc S M rds _ _ hcP hrun
  rw [hlp] at s1
  have s2 := reach_step (st_gas E (pc + lp) (a :: ao :: an :: ro :: rn :: S) M' rds c16)
  have s3 := reach_step (st_call E (pc + lp + 1) E.gas a ao an ro rn S M' rds c17 out hcall)
  have s4 := reach_step (st_iszero E (pc + lp + 1 + 1) 1 S (writeMem M' ro (out.take rn)) out.length c18)
  have s5 := reach_step (st_rdsize E (pc + lp + 1 + 1 + 1) ((if 1 = 0 then 1 else 0) :: S) (writeMem M' ro (out.take rn))
    out.length c19)
  rw [hl] at s3 s4 s5
  have hx : wxor ex ex = 0 := by unfold wxor; simp
  have s6 := reach_seg E _ (segOK_sound _ hQ) (pc + lp + 1 + 1 + 1 + 1) (ex :: (if 1 = 0 then 1 else 0) :: S)
    (writeMem M' ro (out.take rn)) ex (fail :: 0 :: S) (writeMem M' ro (out.take rn)) (by
      rw [show pc + lp + 1 + 1 + 1 + 1 = pc + lp + 4 by omega]; exact hcQ) (by
      show Result.running ⟨fail :: wor (wxor ex ex) (if 1 = 0 then 1 else 0) :: S, _⟩ = _
      rw [hx]; rfl)
  rw [hlq] at s6
  have s7 := reach_step (st_jumpi_no E (pc + lp + 1 + 1 + 1 + 1 + lq) fail S (writeMem M' ro (out.take rn)) ex
    (by rw [show pc + lp + 1 + 1 + 1 + 1 + lq = pc + lp + 4 + lq by omega]; exact hcJ))
  rw [show pc + lp + 1 + 1 + 1 + 1 + lq + 1 = pc + lp + 4 + lq + 1 by omega] at s7
  exact reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5 (reach_trans s6 s7)))))

/-! ## Setup of rows 1 to 5 -/

def rs1 (L : Lay) (r : Nat) : List Op := [.push 1 128, .push 0 0, .push 2 (L.w1 + 128 * (r - 1))]
def rs2 (L : Lay) (r : Nat) : List Op :=
  [.push 2 (L.msk + 32 * r), .mload, .push 2 2072, .mstore, .push 2 512, .push 2 (L.slot 0 + 544 * r), .push 2 (L.slot 0)]
def rsC (L : Lay) (r c : Nat) : List Op := [.push 2 512, .push 2 (L.slot c + 544 * r), .push 2 (L.slot c)]
def rsJ (ret iv : Nat) : List Op := [.push 2 ret, .push 2 iv]

theorem row_block (E : Env) (L : Lay) (r ret iv pc : Nat)
    (ok1 : segOK (rs1 L r) = true) (ok2 : segOK (rs2 L r) = true) (ok3 : segOK (rsC L r 1) = true)
    (ok4 : segOK (rsC L r 2) = true) (ok5 : segOK (rsC L r 3) = true) (ok6 : segOK (rsJ ret iv) = true)
    (c0 : E.code pc = 0x5b) (c1 : CodeAt E.code (pc + 1) ((assemble (rs1 L r)).map UInt8.toNat))
    (m1 : E.code (pc + 7) = 0x5e) (c2 : CodeAt E.code (pc + 8) ((assemble (rs2 L r)).map UInt8.toNat))
    (m2 : E.code (pc + 25) = 0x5e) (c3 : CodeAt E.code (pc + 26) ((assemble (rsC L r 1)).map UInt8.toNat))
    (m3 : E.code (pc + 35) = 0x5e) (c4 : CodeAt E.code (pc + 36) ((assemble (rsC L r 2)).map UInt8.toNat))
    (m4 : E.code (pc + 45) = 0x5e) (c5 : CodeAt E.code (pc + 46) ((assemble (rsC L r 3)).map UInt8.toNat))
    (m5 : E.code (pc + 55) = 0x5e) (c6 : CodeAt E.code (pc + 56) ((assemble (rsJ ret iv)).map UInt8.toNat))
    (cj : E.code (pc + 62) = 0x56) (hiv : E.jd iv = true) (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨pc, T, N, rds⟩) (.run ⟨iv, ret :: T, rowMem L r N, rds⟩) := by
  have l1 : (assemble (rs1 L r)).length = 6 := by simp [rs1, assemble, enc, be_length]
  have l2 : (assemble (rs2 L r)).length = 17 := by simp [rs2, assemble, enc, be_length]
  have lc (c : Nat) : (assemble (rsC L r c)).length = 9 := by simp [rsC, assemble, enc, be_length]
  have lj : (assemble (rsJ ret iv)).length = 6 := by simp [rsJ, assemble, enc, be_length]
  have s0 := reach_step (st_jumpdest E pc T N rds c0)
  have s1 := reach_seg E _ (segOK_sound _ ok1) (pc + 1) T N rds ((L.w1 + 128 * (r - 1)) :: 0 :: 128 :: T) N c1 rfl
  rw [l1, show pc + 1 + 6 = pc + 7 by omega] at s1
  have s2 := reach_step (st_mcopy E (pc + 7) (L.w1 + 128 * (r - 1)) 0 128 T N rds m1)
  generalize hN1 : writeMem N (L.w1 + 128 * (r - 1)) (readMem N 0 128) = N1 at s2
  have s3 := reach_seg E _ (segOK_sound _ ok2) (pc + 7 + 1) T N1 rds
    (L.slot 0 :: (L.slot 0 + 544 * r) :: 512 :: T) (mstore N1 2072 (wordAt N1 (L.msk + 32 * r))) c2 rfl
  rw [l2, show pc + 7 + 1 + 17 = pc + 25 by omega] at s3
  generalize hN2 : mstore N1 2072 (wordAt N1 (L.msk + 32 * r)) = N2 at s3
  have s4 := reach_step (st_mcopy E (pc + 25) (L.slot 0) (L.slot 0 + 544 * r) 512 T N2 rds m2)
  generalize hN3 : writeMem N2 (L.slot 0) (readMem N2 (L.slot 0 + 544 * r) 512) = N3 at s4
  have s5 := reach_seg E _ (segOK_sound _ ok3) (pc + 25 + 1) T N3 rds
    (L.slot 1 :: (L.slot 1 + 544 * r) :: 512 :: T) N3 c3 rfl
  rw [lc, show pc + 25 + 1 + 9 = pc + 35 by omega] at s5
  have s6 := reach_step (st_mcopy E (pc + 35) (L.slot 1) (L.slot 1 + 544 * r) 512 T N3 rds m3)
  generalize hN4 : writeMem N3 (L.slot 1) (readMem N3 (L.slot 1 + 544 * r) 512) = N4 at s6
  have s7 := reach_seg E _ (segOK_sound _ ok4) (pc + 35 + 1) T N4 rds
    (L.slot 2 :: (L.slot 2 + 544 * r) :: 512 :: T) N4 c4 rfl
  rw [lc, show pc + 35 + 1 + 9 = pc + 45 by omega] at s7
  have s8 := reach_step (st_mcopy E (pc + 45) (L.slot 2) (L.slot 2 + 544 * r) 512 T N4 rds m4)
  generalize hN5 : writeMem N4 (L.slot 2) (readMem N4 (L.slot 2 + 544 * r) 512) = N5 at s8
  have s9 := reach_seg E _ (segOK_sound _ ok5) (pc + 45 + 1) T N5 rds
    (L.slot 3 :: (L.slot 3 + 544 * r) :: 512 :: T) N5 c5 rfl
  rw [lc, show pc + 45 + 1 + 9 = pc + 55 by omega] at s9
  have s10 := reach_step (st_mcopy E (pc + 55) (L.slot 3) (L.slot 3 + 544 * r) 512 T N5 rds m5)
  have hN6 : writeMem N5 (L.slot 3) (readMem N5 (L.slot 3 + 544 * r) 512) = rowMem L r N := by
    rw [← hN5, ← hN4, ← hN3, ← hN2, ← hN1]; rfl
  rw [hN6] at s10
  have s11 := reach_seg E _ (segOK_sound _ ok6) (pc + 55 + 1) T (rowMem L r N) rds (iv :: ret :: T) (rowMem L r N) c6 rfl
  rw [lj, show pc + 55 + 1 + 6 = pc + 62 by omega] at s11
  have s12 := reach_step (st_jump E (pc + 62) iv (ret :: T) (rowMem L r N) rds cj hiv)
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5
    (reach_trans s6 (reach_trans s7 (reach_trans s8 (reach_trans s9 (reach_trans s10 (reach_trans s11 s12)))))))))))

/-! ## Setup of row 0 -/

def r0seg (msk ret iv : Nat) : List Op := [.push 2 msk, .mload, .push 2 2072, .mstore, .push 2 ret, .push 2 iv]

theorem row0_block (E : Env) (msk ret iv pc : Nat) (ok : segOK (r0seg msk ret iv) = true)
    (c1 : CodeAt E.code pc ((assemble (r0seg msk ret iv)).map UInt8.toNat)) (cj : E.code (pc + 14) = 0x56)
    (hiv : E.jd iv = true) (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨pc, T, N, rds⟩) (.run ⟨iv, ret :: T, mstore N 2072 (wordAt N msk), rds⟩) := by
  have l : (assemble (r0seg msk ret iv)).length = 14 := by simp [r0seg, assemble, enc, be_length]
  have s1 := reach_seg E _ (segOK_sound _ ok) pc T N rds (iv :: ret :: T) (mstore N 2072 (wordAt N msk)) c1 rfl
  rw [l] at s1
  exact reach_trans s1 (reach_step (st_jump E (pc + 14) iv (ret :: T) _ rds cj hiv))

/-! ## Comparison with c̃ and return -/

def cmpSeg (lelse : Nat) : List Op :=
  [.push 2 2208, .mload, .push 0 0, .mload, .xor, .push 2 2240, .mload, .push 1 16, .mload, .xor, .or, .push 2 lelse]
def retSeg (a : Nat) : List Op := [.push 2 a, .mload, .push 0 0, .mstore, .push 1 32, .push 0 0]

theorem retSeg_ok (E : Env) (a pc : Nat) (ok : segOK (retSeg a) = true)
    (c : CodeAt E.code pc ((assemble (retSeg a)).map UInt8.toNat)) (cr : E.code (pc + 9) = 0xf3)
    (T : List Nat) (M : Nat → Nat) (rds : Nat) (hM : ∀ x, M x < 256) :
    Reach E (.run ⟨pc, T, M, rds⟩) (.ret (readMem M a 32)) := by
  have l : (assemble (retSeg a)).length = 9 := by simp [retSeg, assemble, enc, be_length]
  have s1 := reach_seg E _ (segOK_sound _ ok) pc T M rds (0 :: 32 :: T) (mstore M 0 (wordAt M a)) c rfl
  rw [l] at s1
  have s2 := reach_step (st_return E (pc + 9) 0 32 T (mstore M 0 (wordAt M a)) rds cr)
  have e : readMem (mstore M 0 (wordAt M a)) 0 32 = readMem M a 32 := by
    apply rm_ext; intro j hj; rw [Nat.zero_add, show j = 0 + j by omega, mstore_word M M 0 a hM j hj]; simp
  rw [e] at s2
  exact reach_trans s1 s2

theorem cmp_block (E : Env) (pc lelse : Nat) (ok : segOK (cmpSeg lelse) = true) (okA : segOK (retSeg 2272) = true)
    (okB : segOK (retSeg 2304) = true)
    (c1 : CodeAt E.code pc ((assemble (cmpSeg lelse)).map UInt8.toNat)) (cj : E.code (pc + 19) = 0x57)
    (cA : CodeAt E.code (pc + 20) ((assemble (retSeg 2272)).map UInt8.toNat)) (crA : E.code (pc + 29) = 0xf3)
    (cd : E.code lelse = 0x5b) (cB : CodeAt E.code (lelse + 1) ((assemble (retSeg 2304)).map UInt8.toNat))
    (crB : E.code (lelse + 10) = 0xf3) (hj : E.jd lelse = true)
    (T : List Nat) (M : Nat → Nat) (rds : Nat) (hM : ∀ x, M x < 256) :
    Reach E (.run ⟨pc, T, M, rds⟩)
      (.ret (if wordAt M 2208 = wordAt M 0 ∧ wordAt M 2240 = wordAt M 16 then readMem M 2272 32
        else readMem M 2304 32)) := by
  have l : (assemble (cmpSeg lelse)).length = 19 := by simp [cmpSeg, assemble, enc, be_length]
  have s1 := reach_seg E _ (segOK_sound _ ok) pc T M rds
    (lelse :: wor (wxor (wordAt M 16) (wordAt M 2240)) (wxor (wordAt M 0) (wordAt M 2208)) :: T) M c1 rfl
  rw [l] at s1
  generalize hc : wor (wxor (wordAt M 16) (wordAt M 2240)) (wxor (wordAt M 0) (wordAt M 2208)) = cnd at s1
  by_cases h0 : cnd = 0
  · subst h0
    have e := or_zero _ _ hc
    unfold wxor at e
    have e1 := xor_zero_eq _ _ e.1; have e2 := xor_zero_eq _ _ e.2
    rw [if_pos ⟨e2.symm, e1.symm⟩]
    have s2 := reach_step (st_jumpi_no E (pc + 19) lelse T M rds cj)
    have s3 := retSeg_ok E 2272 (pc + 19 + 1) okA (by rw [show pc + 19 + 1 = pc + 20 by omega]; exact cA)
      (by rw [show pc + 19 + 1 + 9 = pc + 29 by omega]; exact crA) T M rds hM
    exact reach_trans s1 (reach_trans s2 s3)
  · have hne : ¬ (wordAt M 2208 = wordAt M 0 ∧ wordAt M 2240 = wordAt M 16) := by
      intro h; apply h0; rw [← hc, h.1, h.2]; unfold wor wxor; simp
    rw [if_neg hne]
    have s2 := reach_step (st_jumpi_yes E (pc + 19) lelse cnd T M rds cj h0 hj)
    have s3 := reach_step (st_jumpdest E lelse T M rds cd)
    have s4 := retSeg_ok E 2304 (lelse + 1) okB cB (by rw [show lelse + 1 + 9 = lelse + 10 by omega]; exact crB) T M rds hM
    exact reach_trans s1 (reach_trans s2 (reach_trans s3 s4))

end MLDSA.KS.Q
