/- SPDX-License-Identifier: MIT
   The tail glue of DFQ44X2 (runtime bytes [13267, 13636), glueB44, checked
   against the artifact by tools/l5b_gen.py --check) and the inlined 44
   inverse kernel at 13636, executed in the pc-based model.

   glue44_run: from the JUMPDEST at 13267, if the terminal returns 8704
   bytes, each key contract its olen44 c bytes and the SHAKE helper 136
   bytes, the contract returns the 32 bytes at 2272 when the first 32 bytes
   of the helper output equal c̃ (held at 2208), and the 32 bytes at 2304
   otherwise. The helper is called on µ followed by the w1 bytes of the four
   rows, each being w1Bytes44 of the row lanes y and of the hint mask. -/
import L5c.Rows44

set_option autoImplicit false

namespace MLDSA.KS.L5c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.L5b

/-! ## Setup of rows 1 to 3 -/

def rs1_44 (r : Nat) : List Op := [.push 1 192, .push 0 0, .push 2 (2560 + 192 * (r - 1))]
def rs2_44 (r : Nat) : List Op :=
  [.push 2 (3200 + 32 * r), .mload, .push 2 2072, .mstore, .push 2 704, .push 2 (3360 + 736 * r), .push 2 3360]
def rsC44 (r c : Nat) : List Op := [.push 2 672, .push 2 (slot44 c + 704 * r), .push 2 (slot44 c)]

theorem row44_block (E : Env) (r ret iv pc : Nat)
    (ok1 : segOK (rs1_44 r) = true) (ok2 : segOK (rs2_44 r) = true) (ok3 : segOK (rsC44 r 1) = true)
    (ok4 : segOK (rsC44 r 2) = true) (ok6 : segOK (rsJ ret iv) = true)
    (c0 : E.code pc = 0x5b) (c1 : CodeAt E.code (pc + 1) ((assemble (rs1_44 r)).map UInt8.toNat))
    (m1 : E.code (pc + 7) = 0x5e) (c2 : CodeAt E.code (pc + 8) ((assemble (rs2_44 r)).map UInt8.toNat))
    (m2 : E.code (pc + 25) = 0x5e) (c3 : CodeAt E.code (pc + 26) ((assemble (rsC44 r 1)).map UInt8.toNat))
    (m3 : E.code (pc + 35) = 0x5e) (c4 : CodeAt E.code (pc + 36) ((assemble (rsC44 r 2)).map UInt8.toNat))
    (m4 : E.code (pc + 45) = 0x5e) (c6 : CodeAt E.code (pc + 46) ((assemble (rsJ ret iv)).map UInt8.toNat))
    (cj : E.code (pc + 52) = 0x56) (hiv : E.jd iv = true) (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨pc, T, N, rds⟩) (.run ⟨iv, ret :: T, rowMem44 r N, rds⟩) := by
  have l1 : (assemble (rs1_44 r)).length = 6 := by simp [rs1_44, assemble, enc, be_length]
  have l2 : (assemble (rs2_44 r)).length = 17 := by simp [rs2_44, assemble, enc, be_length]
  have lc (c : Nat) : (assemble (rsC44 r c)).length = 9 := by simp [rsC44, assemble, enc, be_length]
  have lj : (assemble (rsJ ret iv)).length = 6 := by simp [rsJ, assemble, enc, be_length]
  have s0 := reach_step (st_jumpdest E pc T N rds c0)
  have s1 := reach_seg E _ (segOK_sound _ ok1) (pc + 1) T N rds ((2560 + 192 * (r - 1)) :: 0 :: 192 :: T) N c1 rfl
  rw [l1, show pc + 1 + 6 = pc + 7 by omega] at s1
  have s2 := reach_step (st_mcopy E (pc + 7) (2560 + 192 * (r - 1)) 0 192 T N rds m1)
  generalize hN1 : writeMem N (2560 + 192 * (r - 1)) (readMem N 0 192) = N1 at s2
  have s3 := reach_seg E _ (segOK_sound _ ok2) (pc + 7 + 1) T N1 rds
    (3360 :: (3360 + 736 * r) :: 704 :: T) (mstore N1 2072 (wordAt N1 (3200 + 32 * r))) c2 rfl
  rw [l2, show pc + 7 + 1 + 17 = pc + 25 by omega] at s3
  generalize hN2 : mstore N1 2072 (wordAt N1 (3200 + 32 * r)) = N2 at s3
  have s4 := reach_step (st_mcopy E (pc + 25) 3360 (3360 + 736 * r) 704 T N2 rds m2)
  generalize hN3 : writeMem N2 3360 (readMem N2 (3360 + 736 * r) 704) = N3 at s4
  have s5 := reach_seg E _ (segOK_sound _ ok3) (pc + 25 + 1) T N3 rds
    (slot44 1 :: (slot44 1 + 704 * r) :: 672 :: T) N3 c3 rfl
  rw [lc, show pc + 25 + 1 + 9 = pc + 35 by omega] at s5
  have s6 := reach_step (st_mcopy E (pc + 35) (slot44 1) (slot44 1 + 704 * r) 672 T N3 rds m3)
  generalize hN4 : writeMem N3 (slot44 1) (readMem N3 (slot44 1 + 704 * r) 672) = N4 at s6
  have s7 := reach_seg E _ (segOK_sound _ ok4) (pc + 35 + 1) T N4 rds
    (slot44 2 :: (slot44 2 + 704 * r) :: 672 :: T) N4 c4 rfl
  rw [lc, show pc + 35 + 1 + 9 = pc + 45 by omega] at s7
  have s8 := reach_step (st_mcopy E (pc + 45) (slot44 2) (slot44 2 + 704 * r) 672 T N4 rds m4)
  have hN5 : writeMem N4 (slot44 2) (readMem N4 (slot44 2 + 704 * r) 672) = rowMem44 r N := by
    rw [← hN4, ← hN3, ← hN2, ← hN1]; rfl
  rw [hN5] at s8
  have s9 := reach_seg E _ (segOK_sound _ ok6) (pc + 45 + 1) T (rowMem44 r N) rds (iv :: ret :: T) (rowMem44 r N) c6 rfl
  rw [lj, show pc + 45 + 1 + 6 = pc + 52 by omega] at s9
  have s10 := reach_step (st_jump E (pc + 52) iv (ret :: T) (rowMem44 r N) rds cj hiv)
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5
    (reach_trans s6 (reach_trans s7 (reach_trans s8 (reach_trans s9 s10)))))))))

def row44OK (r ret iv : Nat) (G : List Nat) (off : Nat) : Bool :=
  segOK (rs1_44 r) && segOK (rs2_44 r) && segOK (rsC44 r 1) && segOK (rsC44 r 2) &&
  segOK (rsJ ret iv) && decide (off + 53 ≤ G.length) &&
  G.getD off 0 == 0x5b && sliceOK G (off + 1) (asmN (rs1_44 r)) && G.getD (off + 7) 0 == 0x5e &&
  sliceOK G (off + 8) (asmN (rs2_44 r)) && G.getD (off + 25) 0 == 0x5e &&
  sliceOK G (off + 26) (asmN (rsC44 r 1)) && G.getD (off + 35) 0 == 0x5e &&
  sliceOK G (off + 36) (asmN (rsC44 r 2)) && G.getD (off + 45) 0 == 0x5e &&
  sliceOK G (off + 46) (asmN (rsJ ret iv)) && G.getD (off + 52) 0 == 0x56

theorem row44_ok (E : Env) (r ret iv : Nat) (g0 : Nat) (G : List Nat) (hg : CodeAt E.code g0 G) (off : Nat)
    (h : row44OK r ret iv G off = true) (hiv : E.jd iv = true) (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨g0 + off, T, N, rds⟩) (.run ⟨iv, ret :: T, rowMem44 r N, rds⟩) := by
  unfold row44OK at h
  simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq, and_assoc] at h
  obtain ⟨ok1, ok2, ok3, ok4, ok6, hlen, b0, s1, b7, s2, b25, s3, b35, s4, b45, s6, b52⟩ := h
  have cs (k : Nat) (P : List Op) (hs : sliceOK G (off + k) (asmN P) = true) :
      CodeAt E.code (g0 + off + k) ((assemble P).map UInt8.toNat) := by
    have := codeAt_of_slice _ _ _ hg _ _ hs; rwa [← Nat.add_assoc] at this
  have cb (k b : Nat) (hk : k < 53) (hb : G.getD (off + k) 0 = b) : E.code (g0 + off + k) = b := by
    rw [Nat.add_assoc]; exact byte_of _ _ _ hg _ _ (by omega) hb
  exact row44_block E r ret iv (g0 + off) ok1 ok2 ok3 ok4 ok6
    (by have := cb 0 _ (by decide) b0; simpa using this) (cs 1 _ s1) (cb 7 _ (by decide) b7) (cs 8 _ s2)
    (cb 25 _ (by decide) b25) (cs 26 _ s3) (cb 35 _ (by decide) b35) (cs 36 _ s4) (cb 45 _ (by decide) b45)
    (cs 46 _ s6) (cb 52 _ (by decide) b52) hiv T N rds

/-! ## One-word comparison with c̃ and return -/

def cmp1Seg (lelse : Nat) : List Op := [.push 2 2208, .mload, .push 0 0, .mload, .xor, .push 2 lelse]

theorem cmp1_block (E : Env) (pc lelse : Nat) (ok : segOK (cmp1Seg lelse) = true) (okA : segOK (retSeg 2272) = true)
    (okB : segOK (retSeg 2304) = true)
    (c1 : CodeAt E.code pc ((assemble (cmp1Seg lelse)).map UInt8.toNat)) (cj : E.code (pc + 10) = 0x57)
    (cA : CodeAt E.code (pc + 11) ((assemble (retSeg 2272)).map UInt8.toNat)) (crA : E.code (pc + 20) = 0xf3)
    (cd : E.code lelse = 0x5b) (cB : CodeAt E.code (lelse + 1) ((assemble (retSeg 2304)).map UInt8.toNat))
    (crB : E.code (lelse + 10) = 0xf3) (hj : E.jd lelse = true)
    (T : List Nat) (M : Nat → Nat) (rds : Nat) (hM : ∀ x, M x < 256) :
    Reach E (.run ⟨pc, T, M, rds⟩)
      (.ret (if wordAt M 2208 = wordAt M 0 then readMem M 2272 32 else readMem M 2304 32)) := by
  have l : (assemble (cmp1Seg lelse)).length = 10 := by simp [cmp1Seg, assemble, enc, be_length]
  have s1 := reach_seg E _ (segOK_sound _ ok) pc T M rds
    (lelse :: wxor (wordAt M 0) (wordAt M 2208) :: T) M c1 rfl
  rw [l] at s1
  generalize hc : wxor (wordAt M 0) (wordAt M 2208) = cnd at s1
  by_cases h0 : cnd = 0
  · subst h0
    unfold wxor at hc
    have e1 := xor_zero_eq _ _ hc
    rw [if_pos e1.symm]
    have s2 := reach_step (st_jumpi_no E (pc + 10) lelse T M rds cj)
    have s3 := retSeg_ok E 2272 (pc + 10 + 1) okA (by rw [show pc + 10 + 1 = pc + 11 by omega]; exact cA)
      (by rw [show pc + 10 + 1 + 9 = pc + 20 by omega]; exact crA) T M rds hM
    exact reach_trans s1 (reach_trans s2 s3)
  · have hne : ¬ (wordAt M 2208 = wordAt M 0) := by
      intro h; apply h0; rw [← hc, h]; unfold wxor; simp
    rw [if_neg hne]
    have s2 := reach_step (st_jumpi_yes E (pc + 10) lelse cnd T M rds cj h0 hj)
    have s3 := reach_step (st_jumpdest E lelse T M rds cd)
    have s4 := retSeg_ok E 2304 (lelse + 1) okB cB (by rw [show lelse + 1 + 9 = lelse + 10 by omega]; exact crB) T M rds hM
    exact reach_trans s1 (reach_trans s2 (reach_trans s3 s4))

/-! ## Memory after the four calls -/

def memCalls44 (M0 : Nat → Nat) (outT : List Nat) (outS : Nat → List Nat) : Nat → Nat :=
  writeMem (writeMem (writeMem (writeMem M0 3328 outT) 3360 (outS 0)) 6352 (outS 1)) 9208 (outS 2)

theorem memCalls44_low (M0 : Nat → Nat) (outT : List Nat) (outS : Nat → List Nat) (x : Nat) (hx : x < 3328) :
    memCalls44 M0 outT outS x = M0 x := by
  unfold memCalls44
  rw [wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)]

theorem memCalls44_slab (M0 : Nat → Nat) (outT : List Nat) (outS : Nat → List Nat)
    (hSl : ∀ c, c < 3 → (outS c).length = olen44 c) (c k : Nat) (hc : c < 3) (hk : k < olen44 c) :
    memCalls44 M0 outT outS (slot44 c + k) = (outS c).getD k 0 := by
  unfold memCalls44
  have l0 := hSl 0 (by decide); have l1 := hSl 1 (by decide); have l2 := hSl 2 (by decide)
  simp only [olen44, st44, nq44] at l0 l1 l2
  rcases cases3 c hc with rfl | rfl | rfl <;> simp only [olen44, st44, nq44, slot44, first44] at hk ⊢
  · rw [wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => (outS 0).getD i 0) (by omega)
  · rw [wm_out _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => (outS 1).getD i 0) (by omega)
  · rw [wm_in _ _ _ _ (by omega) (by omega)]
    exact congrArg (fun i => (outS 2).getD i 0) (by omega)

theorem memCalls44_bytes (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (outT : List Nat) (hTb : ∀ v ∈ outT, v < 256)
    (outS : Nat → List Nat) (hSb : ∀ c, c < 3 → ∀ v ∈ outS c, v < 256) : ∀ x, memCalls44 M0 outT outS x < 256 := by
  unfold memCalls44
  exact wm_bytes _ (wm_bytes _ (wm_bytes _ (wm_bytes _ hM0 _ _ hTb) _ _ (hSb 0 (by decide))) _ _
    (hSb 1 (by decide))) _ _ (hSb 2 (by decide))

/-! ## The four calls -/

set_option maxRecDepth 100000 in
theorem calls44_ok : callOK glueB44 1 8704 3328 10240 3328 2144 8704 13623 = true ∧
    (List.range 3).all (fun c => callOK glueB44 (30 + 29 * c) (olen44 c) (slot44 c) (136 * nq44 c) (inA44 c)
      (2336 + 32 * c) (olen44 c) 13623) = true := by decide +kernel

theorem calls_44 (E : Env) (hg : CodeAt E.code 13267 glueB44) (M0 : Nat → Nat) (S : List Nat) (rds : Nat)
    (outT : List Nat) (hT : E.call (wordAt M0 2144) (readMem M0 3328 10240) = some outT) (hTl : outT.length = 8704)
    (outS : Nat → List Nat)
    (hS : ∀ c, c < 3 → E.call (wordAt M0 (2336 + 32 * c)) ((outT.drop (136 * first44 c)).take (136 * nq44 c)) =
      some (outS c))
    (hSl : ∀ c, c < 3 → (outS c).length = olen44 c) :
    Reach E (.run ⟨13268, S, M0, rds⟩) (.run ⟨13384, S, memCalls44 M0 outT outS, olen44 2⟩) := by
  obtain ⟨hct, hcs⟩ := calls44_ok
  have cs (c : Nat) (hc : c < 3) := List.all_eq_true.mp hcs c (List.mem_range.mpr hc)
  have tk (l : List Nat) (n : Nat) (h : l.length = n) : l.take n = l := List.take_of_length_le (by omega)
  have l0 := hSl 0 (by decide); have l1 := hSl 1 (by decide); have l2 := hSl 2 (by decide)
  simp only [olen44, st44, nq44] at l0 l1 l2
  -- terminal
  have s0 := call_ok E 13267 glueB44 hg 1 8704 3328 10240 3328 2144 8704 13623 hct S M0 rds outT hT hTl (by decide)
  rw [tk outT 8704 hTl] at s0
  generalize hM1 : writeMem M0 3328 outT = M1 at s0
  have wslot (M : Nat → Nat) (hM : ∀ x, x < 3328 → M x = M0 x) (c : Nat) (hc : c < 3) :
      wordAt M (2336 + 32 * c) = wordAt M0 (2336 + 32 * c) := by
    apply word_congr; intro j hj; exact hM _ (by omega)
  -- slab c, given its input bytes
  have slab (c : Nat) (hc : c < 3) (M : Nat → Nat) (hlow : ∀ x, x < 3328 → M x = M0 x) (r0 : Nat)
      (hin : readMem M (inA44 c) (136 * nq44 c) = (outT.drop (136 * first44 c)).take (136 * nq44 c)) :
      Reach E (.run ⟨13267 + (30 + 29 * c), S, M, r0⟩)
        (.run ⟨13267 + (30 + 29 * c) + 29, S, writeMem M (slot44 c) (outS c), olen44 c⟩) := by
    have h := call_ok E 13267 glueB44 hg (30 + 29 * c) (olen44 c) (slot44 c) (136 * nq44 c) (inA44 c)
      (2336 + 32 * c) (olen44 c) 13623 (cs c hc) S M r0 (outS c)
      (by rw [wslot M hlow c hc, hin]; exact hS c hc) (hSl c hc) (by rcases cases3 c hc with rfl | rfl | rfl <;> decide)
    rwa [tk _ _ (hSl c hc)] at h
  have inT (M : Nat → Nat) (c : Nat) (hc : c < 3)
      (hM : ∀ j, j < 136 * nq44 c → M (inA44 c + j) = M1 (inA44 c + j)) :
      readMem M (inA44 c) (136 * nq44 c) = (outT.drop (136 * first44 c)).take (136 * nq44 c) := by
    have hlen : 136 * first44 c + 136 * nq44 c ≤ 8704 := by rcases cases3 c hc with rfl | rfl | rfl <;> decide
    apply (rm_eq_iff _ _ _ _ (by simp [hTl]; omega)).mpr
    intro j hj
    rw [hM j hj, drop_take_getD _ _ _ _ hj, ← hM1, wm_in _ _ _ _ (by unfold inA44; omega) (by unfold inA44; omega)]
    exact congrArg (fun i => outT.getD i 0) (by unfold inA44; omega)
  have low1 : ∀ x, x < 3328 → M1 x = M0 x := by intro x hx; rw [← hM1, wm_out _ _ _ _ (by omega)]
  have s1 := slab 0 (by decide) M1 low1 8704 (inT M1 0 (by decide) (fun _ _ => rfl))
  generalize hM2 : writeMem M1 (slot44 0) (outS 0) = M2 at s1
  have low2 : ∀ x, x < 3328 → M2 x = M0 x := by
    intro x hx; rw [← hM2, wm_out _ _ _ _ (by unfold slot44; omega), low1 x hx]
  have s2 := slab 1 (by decide) M2 low2 (olen44 0) (inT M2 1 (by decide) (fun j hj => by
    rw [← hM2, wm_out _ _ _ _ (by simp only [slot44, inA44, first44, l0]; omega)]))
  generalize hM3 : writeMem M2 (slot44 1) (outS 1) = M3 at s2
  have low3 : ∀ x, x < 3328 → M3 x = M0 x := by
    intro x hx; rw [← hM3, wm_out _ _ _ _ (by unfold slot44; omega), low2 x hx]
  have s3 := slab 2 (by decide) M3 low3 (olen44 1) (inT M3 2 (by decide) (fun j hj => by
    rw [← hM3, wm_out _ _ _ _ (by simp only [slot44, inA44, first44, l1]; omega), ← hM2,
      wm_out _ _ _ _ (by simp only [slot44, inA44, first44, l0]; omega)]))
  have e : writeMem M3 (slot44 2) (outS 2) = memCalls44 M0 outT outS := by
    rw [← hM3, ← hM2, ← hM1]; rfl
  rw [e] at s3
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 s3))

/-! ## The final block: w1 of row 3, the SHAKE helper, the comparison -/

def finSeg44 : List Op := [.push 1 192, .push 0 0, .push 2 3136]
def helperPre44 : List Op := [.push 1 32, .push 0 0, .push 2 832, .push 2 2496, .push 2 2176, .mload]

set_option maxRecDepth 100000 in
theorem glue44_ok : glueB44.length = 369 ∧ glueB44.getD 0 0 = 0x5b ∧ glueB44.getD 291 0 = 0x5b ∧
    sliceOK glueB44 292 (asmN finSeg44) = true ∧ glueB44.getD 298 0 = 0x5e ∧
    sliceOK glueB44 299 (asmN helperPre44) = true ∧ sliceOK glueB44 312 [0x5a, 0xfa, 0x15, 0x3d] = true ∧
    sliceOK glueB44 316 (asmN (postQ 1 136 2 13623)) = true ∧ glueB44.getD 323 0 = 0x57 ∧
    segOK finSeg44 = true ∧ segOK helperPre44 = true ∧ segOK (postQ 1 136 2 13623) = true ∧
    segOK (cmp1Seg 13612) = true ∧ segOK (retSeg 2272) = true ∧ segOK (retSeg 2304) = true ∧
    sliceOK glueB44 324 (asmN (cmp1Seg 13612)) = true ∧ glueB44.getD 334 0 = 0x57 ∧
    sliceOK glueB44 335 (asmN (retSeg 2272)) = true ∧ glueB44.getD 344 0 = 0xf3 ∧
    glueB44.getD 345 0 = 0x5b ∧ sliceOK glueB44 346 (asmN (retSeg 2304)) = true ∧ glueB44.getD 355 0 = 0xf3 ∧
    row0OK 3200 13399 13636 glueB44 117 = true ∧
    row44OK 1 13452 13636 glueB44 132 = true ∧ row44OK 2 13505 13636 glueB44 185 = true ∧
    row44OK 3 13558 13636 glueB44 238 = true := by
  decide +kernel

theorem final_44 (E : Env) (hg : CodeAt E.code 13267 glueB44) (hj : E.jd 13612 = true) (N : Nat → Nat)
    (hN : ∀ a, N a < 256) (T : List Nat) (rds : Nat) (M0 : Nat → Nat)
    (hlow : ∀ x, 2104 ≤ x → x < 2560 → writeMem N 3136 (readMem N 0 192) x = M0 x)
    (outH : List Nat) (hH : E.call (wordAt M0 2176) (readMem (writeMem N 3136 (readMem N 0 192)) 2496 832) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    Reach E (.run ⟨13558, T, N, rds⟩)
      (.ret (if readMem M0 2208 32 = outH.take 32 then readMem M0 2272 32 else readMem M0 2304 32)) := by
  obtain ⟨hlen, -, b291, s292, b298, s299, s312, s316, b323, okF, okH, okQ, okC, okA, okB, s324, b334, s335, b344,
    b345, s346, b355, -, -, -, -⟩ := glue44_ok
  have byte (o b : Nat) (ho : o < 369) (hb : glueB44.getD o 0 = b) : E.code (13267 + o) = b :=
    byte_of _ _ _ hg o b (by rw [hlen]; exact ho) hb
  have cs (o : Nat) (P : List Nat) (hs : sliceOK glueB44 o P = true) : CodeAt E.code (13267 + o) P :=
    codeAt_of_slice _ _ _ hg o _ hs
  have s0 := reach_step (st_jumpdest E 13558 T N rds (byte 291 _ (by decide) b291))
  have s1 := reach_seg E finSeg44 (segOK_sound _ okF) 13559 T N rds (3136 :: 0 :: 192 :: T) N (cs 292 _ s292) rfl
  have s2 := reach_step (st_mcopy E 13565 3136 0 192 T N rds (byte 298 _ (by decide) b298))
  generalize hMF : writeMem N 3136 (readMem N 0 192) = MF at s2 hlow hH
  have hMFb : ∀ x, MF x < 256 := by rw [← hMF]; exact wm_bytes _ hN _ _ (rm_bytes _ hN _ _)
  have w2176 : wordAt MF 2176 = wordAt M0 2176 := by
    apply word_congr; intro j hj; exact hlow _ (by omega) (by omega)
  have s3 := call_gen E 13566 helperPre44 1 136 2 13623 okH okQ (cs 299 _ s299) (cs 312 _ s312) (cs 316 _ s316)
    (byte 323 _ (by decide) b323) T MF rds (wordAt MF 2176) 2496 832 0 32 MF rfl outH (by rw [w2176]; exact hH) hHl
  generalize hMH : writeMem MF 0 (outH.take 32) = MH at s3
  have hMHb : ∀ x, MH x < 256 := by
    rw [← hMH]; exact wm_bytes _ hMFb _ _ (fun v hv => hHb v (List.mem_of_mem_take hv))
  have s4 := cmp1_block E 13591 13612 okC okA okB (cs 324 _ s324) (byte 334 _ (by decide) b334) (cs 335 _ s335)
    (byte 344 _ (by decide) b344) (byte 345 _ (by decide) b345) (cs 346 _ s346) (byte 355 _ (by decide) b355) hj
    T MH 136 hMHb
  have hi (a : Nat) (ha1 : 2104 ≤ a) (ha2 : a + 32 ≤ 2560) : readMem MH a 32 = readMem M0 a 32 := by
    apply rm_ext; intro j hj
    rw [← hMH, wm_out _ _ _ _ (by right; simp; omega), hlow _ (by omega) (by omega)]
  have ho : readMem MH 0 32 = outH.take 32 := by
    apply (rm_eq_iff _ _ _ _ (by simp; omega)).mpr
    intro j hj
    rw [← hMH, wm_in _ _ _ _ (by omega) (by simp; omega), Nat.sub_zero, Nat.zero_add]
  have c1 : wordAt MH 2208 = wordAt MH 0 ↔ readMem M0 2208 32 = outH.take 32 := by
    rw [word_bytes_iff _ _ hMHb hMHb, hi 2208 (by decide) (by decide), ho]
  have e : (if wordAt MH 2208 = wordAt MH 0 then readMem MH 2272 32 else readMem MH 2304 32) =
      (if readMem M0 2208 32 = outH.take 32 then readMem M0 2272 32 else readMem M0 2304 32) := by
    rw [hi 2272 (by decide) (by decide), hi 2304 (by decide) (by decide)]
    by_cases h : readMem M0 2208 32 = outH.take 32
    · rw [if_pos h, if_pos (c1.mpr h)]
    · rw [if_neg h, if_neg (fun h' => h (c1.mp h'))]
  rw [e] at s4
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 s4)))

end MLDSA.KS.L5c
