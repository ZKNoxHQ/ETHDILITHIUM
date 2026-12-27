/- SPDX-License-Identifier: MIT
   The tail glue of DFQ87X2, part B: the blocks between the calls of the
   inverse kernel, in the pc-based model.

   row0B87: the hint mask of row 0 to 2072, the return label to 2104, jump
   to the kernel. rowB87 r (r < 7): at the return label of row r, the w1
   bytes of row r to 2656 + 128 r, the mask of row r + 1 to 2072, the copy
   subroutine (copy87: the words of row r + 1 of each key-contract output
   onto those of row 0), the next return label to 2104, jump to the kernel.
   finalB87: the w1 bytes of row 7, the SHAKE helper on [2592, 3680), the
   comparison of its first 64 bytes with c̃ (2208, 2240) and the return. -/
import L5d.GlueA87

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q

theorem byteNZ (code : Nat → Nat) (g0 : Nat) (G : List Nat) (hg : CodeAt code g0 G) (off b : Nat)
    (hb : (G.getD off 0 == b) = true) (hb0 : b ≠ 0) : code (g0 + off) = b := by
  have hb' : G.getD off 0 = b := by simpa using hb
  have hl : off < G.length := by
    rcases Nat.lt_or_ge off G.length with h | h
    · exact h
    · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none h] at hb'
      exact absurd hb'.symm hb0
  exact byte_of _ _ _ hg off b hl hb'

theorem codeNZ (code : Nat → Nat) (g0 : Nat) (G : List Nat) (hg : CodeAt code g0 G) (off : Nat) (P : List Op)
    (hs : sliceOK G off (asmN P) = true) : CodeAt code (g0 + off) ((assemble P).map UInt8.toNat) :=
  codeAt_of_slice _ _ _ hg _ _ hs

/-! ## Segments -/

def r0s : List Op := [.push 2 3424, .mload, .push 2 2072, .mstore, .push 2 15759, .push 2 2104, .mstore, .push 2 16187]
def rs1 (r : Nat) : List Op := [.push 1 128, .push 0 0, .push 2 (2656 + 128 * r)]
def rsA (r : Nat) : List Op :=
  [.push 2 (3456 + 32 * r), .mload, .push 2 2072, .mstore, .push 2 (15785 + 38 * r), .push 2 (384 * (r + 1)), .push 2 16112]
def rsB (r : Nat) : List Op := [.push 2 (15797 + 38 * r), .push 2 2104, .mstore, .push 2 16187]
def cpS (c : Nat) : List Op := [.push 2 (32 * nqC c), .dup 2, .push 2 (retA c), .add, .push 2 (retA c)]
def fS : List Op := [.push 1 128, .push 0 0, .push 2 3552]
def hP : List Op := [.push 1 64, .push 0 0, .push 2 1088, .push 2 2592, .push 2 2176, .mload]
def cmpS : List Op :=
  [.push 2 2208, .mload, .push 0 0, .mload, .xor, .push 2 2240, .mload, .push 1 32, .mload, .xor, .or, .push 2 16088]

def rowOK87 (G : List Nat) (r : Nat) : Bool :=
  let off := 252 + 38 * r
  segOK (rs1 r) && segOK (rsA r) && segOK (rsB r) &&
  (G.getD off 0 == 0x5b) && sliceOK G (off + 1) (asmN (rs1 r)) && (G.getD (off + 7) 0 == 0x5e) &&
  sliceOK G (off + 8) (asmN (rsA r)) && (G.getD (off + 25) 0 == 0x56) && (G.getD (off + 26) 0 == 0x5b) &&
  sliceOK G (off + 27) (asmN (rsB r)) && (G.getD (off + 37) 0 == 0x56)

def cpOK87 (G : List Nat) (c : Nat) : Bool :=
  segOK (cpS c) && sliceOK G (606 + 12 * c) (asmN (cpS c)) && (G.getD (606 + 12 * c + 11) 0 == 0x5e)

set_option maxRecDepth 100000 in
theorem glueB87_ok :
    (segOK r0s && sliceOK glueB87 233 (asmN r0s) && (glueB87.getD 251 0 == 0x56)) = true ∧
    (List.range 7).all (rowOK87 glueB87) = true ∧
    (List.range 6).all (cpOK87 glueB87) = true ∧
    ((glueB87.getD 605 0 == 0x5b) && segOK [.pop] && sliceOK glueB87 678 (asmN [.pop]) &&
      (glueB87.getD 679 0 == 0x56)) = true ∧
    ((glueB87.getD 518 0 == 0x5b) && segOK fS && sliceOK glueB87 519 (asmN fS) && (glueB87.getD 525 0 == 0x5e) &&
      segOK hP && sliceOK glueB87 526 (asmN hP) && sliceOK glueB87 539 [0x5a, 0xfa, 0x15, 0x3d] &&
      segOK (postQ 1 136 2 16099) && sliceOK glueB87 543 (asmN (postQ 1 136 2 16099)) &&
      (glueB87.getD 550 0 == 0x57) &&
      segOK cmpS && sliceOK glueB87 551 (asmN cmpS) && (glueB87.getD 570 0 == 0x57) &&
      segOK (Q.retSeg 2272) && sliceOK glueB87 571 (asmN (Q.retSeg 2272)) && (glueB87.getD 580 0 == 0xf3) &&
      (glueB87.getD 581 0 == 0x5b) &&
      segOK (Q.retSeg 2304) && sliceOK glueB87 582 (asmN (Q.retSeg 2304)) && (glueB87.getD 591 0 == 0xf3)) = true ∧
    glueB87.length = 680 ∧ glueB87.getD 0 0 = 0x5b := by
  decide +kernel

/-! ## Row 0 -/

theorem row0B87 (E : Env) (hg : CodeAt E.code 15507 glueB87) (hji : E.jd 16187 = true) (T : List Nat) (N : Nat → Nat)
    (rds : Nat) :
    Reach E (.run ⟨15740, T, N, rds⟩) (.run ⟨16187, T, mstore (mstore N 2072 (wordAt N 3424)) 2104 15759, rds⟩) := by
  have h := glueB87_ok.1
  simp only [Bool.and_eq_true, and_assoc] at h
  obtain ⟨ok, sl, b⟩ := h
  have l : (assemble r0s).length = 18 := by simp [r0s, assemble, enc, be_length]
  have s1 := reach_seg E r0s (segOK_sound _ ok) 15740 T N rds (16187 :: T)
    (mstore (mstore N 2072 (wordAt N 3424)) 2104 15759) (codeNZ _ _ _ hg 233 _ sl) rfl
  rw [l] at s1
  exact reach_trans s1 (reach_step (st_jump E _ 16187 T _ rds (byteNZ _ _ _ hg 251 _ b (by decide)) hji))

/-! ## The copy subroutine -/

/-- Memory after the first c blocks of the copy subroutine with stride s. -/
def copyK (s : Nat) (M : Nat → Nat) : Nat → Nat → Nat
  | 0 => M
  | c + 1 => writeMem (copyK s M c) (retA c) (readMem (copyK s M c) (retA c + s) (32 * nqC c))

theorem copy87 (E : Env) (hg : CodeAt E.code 15507 glueB87) (s ret : Nat) (hs : s < 2 ^ 16) (hj : E.jd ret = true)
    (T : List Nat) (M : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨16112, s :: ret :: T, M, rds⟩) (.run ⟨ret, T, copyK s M 6, rds⟩) := by
  obtain ⟨-, -, hc, hpj, -⟩ := glueB87_ok
  simp only [Bool.and_eq_true, and_assoc] at hpj
  obtain ⟨b0, okp, slp, bj⟩ := hpj
  have s0 := reach_step (st_jumpdest E 16112 (s :: ret :: T) M rds (byteNZ _ _ _ hg 605 _ b0 (by decide)))
  have blk : ∀ c, c ≤ 6 → Reach E (.run ⟨16113, s :: ret :: T, M, rds⟩)
      (.run ⟨16113 + 12 * c, s :: ret :: T, copyK s M c, rds⟩) := by
    intro c
    induction c with
    | zero => exact fun _ => reach_refl _ _
    | succ c ih =>
      intro hc6
      have h := List.all_eq_true.mp hc c (List.mem_range.mpr (by omega))
      simp only [cpOK87, Bool.and_eq_true, and_assoc] at h
      obtain ⟨ok, sl, bm⟩ := h
      have l : (assemble (cpS c)).length = 11 := by simp [cpS, assemble, enc, be_length]
      have hra : retA c + s < 2 ^ 256 := by
        have : retA c < 2 ^ 16 := by
          rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 ∨ c = 4 ∨ c = 5 by omega) with rfl|rfl|rfl|rfl|rfl|rfl <;> decide
        omega
      have s1 := reach_seg E (cpS c) (segOK_sound _ ok) (16113 + 12 * c) (s :: ret :: T) (copyK s M c) rds
        (retA c :: (retA c + s) :: (32 * nqC c) :: s :: ret :: T) (copyK s M c)
        (by have := codeNZ _ _ _ hg _ _ sl; rwa [show 15507 + (606 + 12 * c) = 16113 + 12 * c by omega] at this)
        (by
          show Result.running ⟨retA c :: wadd (retA c) s :: (32 * nqC c) :: s :: ret :: T, _⟩ = _
          unfold wadd W; rw [Nat.mod_eq_of_lt hra])
      rw [l] at s1
      have s2 := reach_step (st_mcopy E (16113 + 12 * c + 11) (retA c) (retA c + s) (32 * nqC c) (s :: ret :: T)
        (copyK s M c) rds (by
          have := byteNZ _ _ _ hg _ _ bm (by decide)
          rwa [show 15507 + (606 + 12 * c + 11) = 16113 + 12 * c + 11 by omega] at this))
      rw [show 16113 + 12 * c + 11 + 1 = 16113 + 12 * (c + 1) by omega] at s2
      exact reach_trans (ih (by omega)) (reach_trans s1 s2)
  have s1 := blk 6 (by decide)
  have s2 := reach_seg E [.pop] (segOK_sound _ okp) 16185 (s :: ret :: T) (copyK s M 6) rds (ret :: T) (copyK s M 6)
    (codeNZ _ _ _ hg 678 _ slp) rfl
  have s3 := reach_step (st_jump E 16186 ret T (copyK s M 6) rds (byteNZ _ _ _ hg 679 _ bj (by decide)) hj)
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 s3))

/-! ## Rows 1 to 7 -/

/-- Memory at the next kernel call, from the memory N left by the kernel on row r. -/
def rowNext (r : Nat) (N : Nat → Nat) : Nat → Nat :=
  let N1 := writeMem N (2656 + 128 * r) (readMem N 0 128)
  mstore (copyK (384 * (r + 1)) (mstore N1 2072 (wordAt N1 (3456 + 32 * r))) 6) 2104 (15797 + 38 * r)

theorem rowB87 (E : Env) (hg : CodeAt E.code 15507 glueB87) (r : Nat) (hr : r < 7)
    (hjc : E.jd 16112 = true) (hjr : E.jd (15785 + 38 * r) = true) (hji : E.jd 16187 = true)
    (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨15759 + 38 * r, T, N, rds⟩) (.run ⟨16187, T, rowNext r N, rds⟩) := by
  obtain ⟨-, hrw, -⟩ := glueB87_ok
  have h := List.all_eq_true.mp hrw r (List.mem_range.mpr hr)
  simp only [rowOK87, Bool.and_eq_true, and_assoc] at h
  obtain ⟨ok1, okA, okB, b0, sl1, bm, slA, bj1, b26, slB, bj2⟩ := h
  have pc (k : Nat) : 15507 + (252 + 38 * r + k) = 15759 + 38 * r + k := by omega
  have cs (k : Nat) (P : List Op) (hs : sliceOK glueB87 (252 + 38 * r + k) (asmN P) = true) :
      CodeAt E.code (15759 + 38 * r + k) ((assemble P).map UInt8.toNat) := by
    have := codeNZ _ _ _ hg _ _ hs; rwa [pc] at this
  have cb (k b : Nat) (hb : (glueB87.getD (252 + 38 * r + k) 0 == b) = true) (hb0 : b ≠ 0) :
      E.code (15759 + 38 * r + k) = b := by
    have := byteNZ _ _ _ hg _ _ hb hb0; rwa [pc] at this
  have l1 : (assemble (rs1 r)).length = 6 := by simp [rs1, assemble, enc, be_length]
  have lA : (assemble (rsA r)).length = 17 := by simp [rsA, assemble, enc, be_length]
  have lB : (assemble (rsB r)).length = 10 := by simp [rsB, assemble, enc, be_length]
  have s0 := reach_step (st_jumpdest E (15759 + 38 * r) T N rds (by have := cb 0 _ b0 (by decide); simpa using this))
  have s1 := reach_seg E (rs1 r) (segOK_sound _ ok1) (15759 + 38 * r + 1) T N rds ((2656 + 128 * r) :: 0 :: 128 :: T) N
    (cs 1 _ sl1) rfl
  rw [l1] at s1
  have s2 := reach_step (st_mcopy E (15759 + 38 * r + 1 + 6) (2656 + 128 * r) 0 128 T N rds
    (by rw [show 15759 + 38 * r + 1 + 6 = 15759 + 38 * r + 7 by omega]; exact cb 7 _ bm (by decide)))
  generalize hN1 : writeMem N (2656 + 128 * r) (readMem N 0 128) = N1 at s2
  have s3 := reach_seg E (rsA r) (segOK_sound _ okA) (15759 + 38 * r + 1 + 6 + 1) T N1 rds
    (16112 :: (384 * (r + 1)) :: (15785 + 38 * r) :: T) (mstore N1 2072 (wordAt N1 (3456 + 32 * r)))
    (by rw [show 15759 + 38 * r + 1 + 6 + 1 = 15759 + 38 * r + 8 by omega]; exact cs 8 _ slA) rfl
  rw [lA] at s3
  have s4 := reach_step (st_jump E (15759 + 38 * r + 1 + 6 + 1 + 17) 16112 ((384 * (r + 1)) :: (15785 + 38 * r) :: T)
    (mstore N1 2072 (wordAt N1 (3456 + 32 * r))) rds
    (by rw [show 15759 + 38 * r + 1 + 6 + 1 + 17 = 15759 + 38 * r + 25 by omega]; exact cb 25 _ bj1 (by decide)) hjc)
  have s5 := copy87 E hg (384 * (r + 1)) (15785 + 38 * r) (by omega) hjr T (mstore N1 2072 (wordAt N1 (3456 + 32 * r))) rds
  generalize hN3 : copyK (384 * (r + 1)) (mstore N1 2072 (wordAt N1 (3456 + 32 * r))) 6 = N3 at s5
  have s6 := reach_step (st_jumpdest E (15785 + 38 * r) T N3 rds
    (by have := cb 26 _ b26 (by decide); rwa [show 15759 + 38 * r + 26 = 15785 + 38 * r by omega] at this))
  have s7 := reach_seg E (rsB r) (segOK_sound _ okB) (15785 + 38 * r + 1) T N3 rds (16187 :: T)
    (mstore N3 2104 (15797 + 38 * r))
    (by have := cs 27 _ slB; rwa [show 15759 + 38 * r + 27 = 15785 + 38 * r + 1 by omega] at this) rfl
  rw [lB] at s7
  have s8 := reach_step (st_jump E (15785 + 38 * r + 1 + 10) 16187 T (mstore N3 2104 (15797 + 38 * r)) rds
    (by have := cb 37 _ bj2 (by decide); rwa [show 15759 + 38 * r + 37 = 15785 + 38 * r + 1 + 10 by omega] at this) hji)
  have e : mstore N3 2104 (15797 + 38 * r) = rowNext r N := by rw [← hN3, ← hN1]; rfl
  rw [e] at s7 s8
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5
    (reach_trans s6 (reach_trans s7 s8)))))))

/-! ## The final block -/

set_option maxRecDepth 100000 in
theorem finalB87 (E : Env) (hg : CodeAt E.code 15507 glueB87) (hj : E.jd 16088 = true) (T : List Nat) (N : Nat → Nat)
    (rds : Nat) (hN : ∀ a, N a < 256) (outH : List Nat)
    (hH : E.call (wordAt N 2176) (readMem (writeMem N 3552 (readMem N 0 128)) 2592 1088) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    Reach E (.run ⟨16025, T, N, rds⟩)
      (.ret (if wordAt (writeMem (writeMem N 3552 (readMem N 0 128)) 0 (outH.take 64)) 2208 =
          wordAt (writeMem (writeMem N 3552 (readMem N 0 128)) 0 (outH.take 64)) 0 ∧
          wordAt (writeMem (writeMem N 3552 (readMem N 0 128)) 0 (outH.take 64)) 2240 =
          wordAt (writeMem (writeMem N 3552 (readMem N 0 128)) 0 (outH.take 64)) 32
        then readMem (writeMem (writeMem N 3552 (readMem N 0 128)) 0 (outH.take 64)) 2272 32
        else readMem (writeMem (writeMem N 3552 (readMem N 0 128)) 0 (outH.take 64)) 2304 32)) := by
  obtain ⟨-, -, -, -, h, -⟩ := glueB87_ok
  simp only [Bool.and_eq_true, and_assoc] at h
  obtain ⟨b0, okF, slF, bm, okH, slH, slC, okQ, slQ, bq, okC, slC2, bc, okA, slA, brA, bl, okB, slB, brB⟩ := h
  have s0 := reach_step (st_jumpdest E 16025 T N rds (byteNZ _ _ _ hg 518 _ b0 (by decide)))
  have s1 := reach_seg E fS (segOK_sound _ okF) 16026 T N rds (3552 :: 0 :: 128 :: T) N (codeNZ _ _ _ hg 519 _ slF) rfl
  have s2 := reach_step (st_mcopy E 16032 3552 0 128 T N rds (byteNZ _ _ _ hg 525 _ bm (by decide)))
  generalize hMF : writeMem N 3552 (readMem N 0 128) = MF at s2 hH ⊢
  have hMFb : ∀ x, MF x < 256 := by rw [← hMF]; exact wm_bytes _ hN _ _ (rm_bytes _ hN _ _)
  have w2176 : wordAt MF 2176 = wordAt N 2176 := by
    apply word_congr; intro j hj; rw [← hMF, wm_out _ _ _ _ (by left; omega)]
  have s3 := call_gen E 16033 hP 1 136 2 16099 okH okQ (codeNZ _ _ _ hg 526 _ slH)
    (codeAt_of_slice _ _ _ hg 539 _ slC)
    (codeNZ _ _ _ hg 543 _ slQ) (byteNZ _ _ _ hg 550 _ bq (by decide))
    T MF rds (wordAt MF 2176) 2592 1088 0 64 MF rfl outH (by rw [w2176]; exact hH) hHl
  have lP : (assemble hP).length = 13 := by simp [hP, assemble, enc, be_length]
  have lQ : (assemble (postQ 1 136 2 16099)).length = 7 := by simp [postQ, assemble, enc, be_length]
  rw [lP, lQ] at s3
  generalize hMH : writeMem MF 0 (outH.take 64) = MH at s3 ⊢
  have hMHb : ∀ x, MH x < 256 := by rw [← hMH]; exact wm_bytes _ hMFb _ _ (fun v hv => hHb v (List.mem_of_mem_take hv))
  -- comparison
  have lC : (assemble cmpS).length = 19 := by simp [cmpS, assemble, enc, be_length]
  have s4 := reach_seg E cmpS (segOK_sound _ okC) 16058 T MH 136
    (16088 :: wor (wxor (wordAt MH 32) (wordAt MH 2240)) (wxor (wordAt MH 0) (wordAt MH 2208)) :: T) MH
    (codeNZ _ _ _ hg 551 _ slC2) rfl
  rw [lC] at s4
  generalize hc : wor (wxor (wordAt MH 32) (wordAt MH 2240)) (wxor (wordAt MH 0) (wordAt MH 2208)) = cnd at s4
  have pre := reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 s4)))
  by_cases h0 : cnd = 0
  · subst h0
    have e := or_zero _ _ hc
    unfold wxor at e
    have e1 := xor_zero_eq _ _ e.1; have e2 := xor_zero_eq _ _ e.2
    rw [if_pos ⟨e2.symm, e1.symm⟩]
    have s5 := reach_step (st_jumpi_no E 16077 16088 T MH 136 (byteNZ _ _ _ hg 570 _ bc (by decide)))
    have s6 := Q.retSeg_ok E 2272 16078 okA (codeNZ _ _ _ hg 571 _ slA) (byteNZ _ _ _ hg 580 _ brA (by decide)) T MH 136 hMHb
    exact reach_trans pre (reach_trans s5 s6)
  · have hne : ¬ (wordAt MH 2208 = wordAt MH 0 ∧ wordAt MH 2240 = wordAt MH 32) := by
      intro h; apply h0; rw [← hc, h.1, h.2]; unfold wor wxor; simp
    rw [if_neg hne]
    have s5 := reach_step (st_jumpi_yes E 16077 16088 cnd T MH 136 (byteNZ _ _ _ hg 570 _ bc (by decide)) h0 hj)
    have s6 := reach_step (st_jumpdest E 16088 T MH 136 (byteNZ _ _ _ hg 581 _ bl (by decide)))
    have s7 := Q.retSeg_ok E 2304 16089 okB (codeNZ _ _ _ hg 582 _ slB) (byteNZ _ _ _ hg 591 _ brB (by decide)) T MH 136 hMHb
    exact reach_trans pre (reach_trans s5 (reach_trans s6 s7))

end MLDSA.KS.L5d
