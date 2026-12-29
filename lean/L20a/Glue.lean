/- SPDX-License-Identifier: MIT
   L20a: the tail glue of DFQ44G3 / DFQ44G2 (288 bytes at t0 = 50156 / 49603, tail/tailgen.py with the G slab layout
   of ML-DSA-44: one key contract), in the pc-based model (Evm2), for any base t0 and any glue bytes G with
   `glueOK44 t0 G`.

   * `calls44`: the terminal call on the five forward outputs at ZS = 3264 (10240 bytes, 8704 bytes back at 3264),
     then the key contract (slot 2336) on the 8704 terminal bytes at 3264, answering its four rows (8288 bytes,
     rows 2080 bytes apart) at 3296.
   * `row0_44`: the mask of row 0 (3136) to 2072, the return label t0 + 74 on the stack, jump to the inverse at
     t0 + 288.
   * `row44 r` (r < 3): at the label of row r, the w1 bytes of row r to 2496 + 192 r, the mask of row r + 1 to 2072,
     one MCOPY of row r + 1 of the key-contract output over its row 0, the next return label, jump to the inverse.
   * `final44`: the w1 bytes of row 3 to 3072, the marker word at 2400, the helper on [2400, 3264), the comparison
     of its first 32 bytes with c̃ (2208) and the reply word 2272 or 2304.
   Every byte is decided on the deployed glue (`glueOK44`, decide +kernel in L20a/Tail.lean). -/
import L20a.Kernel
import L18d.Glue

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q

/-! ## The bytes of the glue -/

def fail44 (t0 : Nat) : Nat := t0 + 275
def invL44 (t0 : Nat) : Nat := t0 + 288
/-- The return label of row r (the block that follows its kernel call). -/
def retL44 (t0 r : Nat) : Nat := t0 + 74 + 33 * r

def r0s44 (t0 : Nat) : List Op :=
  [.push 2 3136, .mload, .push 2 2072, .mstore, .push 2 (retL44 t0 0), .push 2 (invL44 t0)]
def rs1 (r : Nat) : List Op := [.push 1 192, .push 0 0, .push 2 (2496 + 192 * r)]
def rsA (r : Nat) : List Op := [.push 2 (3168 + 32 * r), .mload, .push 2 2072, .mstore]
def cpS (r : Nat) : List Op := [.push 2 2048, .push 2 (3296 + 2080 * (r + 1)), .push 2 3296]
def rsB (t0 r : Nat) : List Op := [.push 2 (retL44 t0 (r + 1)), .push 2 (invL44 t0)]
def fS : List Op := [.push 1 192, .push 0 0, .push 2 3072]
def hP : List Op := [.push 32 L18b.MARK, .push 2 2400, .mstore, .push 1 32, .push 0 0, .push 2 864, .push 2 2400,
  .push 2 2176, .mload]
def cmpS (t0 : Nat) : List Op := [.push 2 2208, .mload, .push 0 0, .mload, .xor, .push 2 (t0 + 264)]

def rowOK44 (t0 : Nat) (G : List Nat) (r : Nat) : Bool :=
  let off := 74 + 33 * r
  segOK (rs1 r) && segOK (rsA r) && segOK (cpS r) && segOK (rsB t0 r) &&
  (G.getD off 0 == 0x5b) && sliceOK G (off + 1) (asmN (rs1 r)) && (G.getD (off + 7) 0 == 0x5e) &&
  sliceOK G (off + 8) (asmN (rsA r)) &&
  sliceOK G (off + 16) (asmN (cpS r)) && (G.getD (off + 25) 0 == 0x5e) &&
  sliceOK G (off + 26) (asmN (rsB t0 r)) && (G.getD (off + 32) 0 == 0x56)

def finalOK44 (t0 : Nat) (G : List Nat) : Bool :=
  (G.getD 173 0 == 0x5b) && segOK fS && sliceOK G 174 (asmN fS) && (G.getD 180 0 == 0x5e) &&
  segOK hP && sliceOK G 181 (asmN hP) && sliceOK G 231 [0x5a, 0xfa, 0x15, 0x3d] &&
  segOK (postQ 1 136 2 (fail44 t0)) && sliceOK G 235 (asmN (postQ 1 136 2 (fail44 t0))) &&
  (G.getD 242 0 == 0x57) &&
  segOK (cmpS t0) && sliceOK G 243 (asmN (cmpS t0)) && (G.getD 253 0 == 0x57) &&
  segOK (Q.retSeg 2272) && sliceOK G 254 (asmN (Q.retSeg 2272)) && (G.getD 263 0 == 0xf3) &&
  (G.getD 264 0 == 0x5b) &&
  segOK (Q.retSeg 2304) && sliceOK G 265 (asmN (Q.retSeg 2304)) && (G.getD 274 0 == 0xf3)

/-- **The glue at t0, decided on its bytes G.** -/
def glueOK44 (t0 : Nat) (G : List Nat) : Bool :=
  callOK G 1 8704 3264 10240 3264 2144 8704 (fail44 t0) &&
  callOK G 30 8288 3296 8704 3264 2336 8288 (fail44 t0) &&
  segOK (r0s44 t0) && sliceOK G 59 (asmN (r0s44 t0)) && (G.getD 73 0 == 0x56) &&
  (List.range 3).all (rowOK44 t0 G) &&
  finalOK44 t0 G &&
  (G.length == 288) && (G.getD 0 0 == 0x5b)

/-- The facts that `glueOK44` packs, one per block. -/
theorem glueOK44_parts (t0 : Nat) (G : List Nat) (h : glueOK44 t0 G = true) :
    callOK G 1 8704 3264 10240 3264 2144 8704 (fail44 t0) = true ∧
    callOK G 30 8288 3296 8704 3264 2336 8288 (fail44 t0) = true ∧
    (segOK (r0s44 t0) && sliceOK G 59 (asmN (r0s44 t0)) && (G.getD 73 0 == 0x56)) = true ∧
    (List.range 3).all (rowOK44 t0 G) = true ∧ finalOK44 t0 G = true ∧ G.length = 288 ∧ G.getD 0 0 = 0x5b := by
  unfold glueOK44 at h
  simp only [Bool.and_eq_true, beq_iff_eq] at h
  obtain ⟨⟨⟨⟨⟨⟨⟨⟨h1, h2⟩, h3⟩, h4⟩, h5⟩, h6⟩, h7⟩, h8⟩, h9⟩ := h
  refine ⟨h1, h2, ?_, h6, h7, h8, h9⟩
  simp only [Bool.and_eq_true, beq_iff_eq]; exact ⟨⟨h3, h4⟩, h5⟩

open L18d (byteNZ codeNZ)

/-! ## The two calls -/

/-- Memory after the terminal call (8704 bytes back at 3264) and the key-contract call (8288 bytes at 3296). -/
def memC (Ft Fs : List Nat → List Nat) (M0 : Nat → Nat) : Nat → Nat :=
  writeMem (writeMem M0 3264 (Ft (readMem M0 3264 10240))) 3296
    (Fs (readMem (writeMem M0 3264 (Ft (readMem M0 3264 10240))) 3264 8704))

theorem calls44 (E : Env) (t0 : Nat) (G : List Nat) (hok : glueOK44 t0 G = true) (hg : CodeAt E.code t0 G)
    (M0 : Nat → Nat) (S : List Nat) (rds : Nat)
    (Ft : List Nat → List Nat)
    (hT0 : E.call (wordAt M0 2144) (readMem M0 3264 10240) = some (Ft (readMem M0 3264 10240)))
    (hTl : ∀ I, (Ft I).length = 8704)
    (Fs : List Nat → List Nat)
    (hS : ∀ I, I.length = 8704 → E.call (wordAt M0 2336) I = some (Fs I))
    (hSl : ∀ I, (Fs I).length = 8288) :
    ∃ rd, Reach E (.run ⟨t0 + 1, S, M0, rds⟩) (.run ⟨t0 + 59, S, memC Ft Fs M0, rd⟩) := by
  obtain ⟨h1, h2, -⟩ := glueOK44_parts t0 G hok
  have tk (l : List Nat) (n : Nat) (h : l.length = n) : l.take n = l := List.take_of_length_le (by omega)
  have s1 := call_ok E t0 G hg 1 8704 3264 10240 3264 2144 8704 (fail44 t0) h1 S M0 rds
    (Ft (readMem M0 3264 10240)) hT0 (hTl _) (by decide)
  rw [tk _ _ (hTl _)] at s1
  generalize hM1 : writeMem M0 3264 (Ft (readMem M0 3264 10240)) = M1 at s1
  have w1 : wordAt M1 2336 = wordAt M0 2336 := by
    apply word_congr; intro j hj; rw [← hM1, wm_out _ _ _ _ (by omega)]
  have s2 := call_ok E t0 G hg 30 8288 3296 8704 3264 2336 8288 (fail44 t0) h2 S M1 8704
    (Fs (readMem M1 3264 8704)) (by rw [w1]; exact hS _ (rm_length _ _ _)) (hSl _) (by decide)
  rw [tk _ _ (hSl _)] at s2
  have eC : writeMem M1 3296 (Fs (readMem M1 3264 8704)) = memC Ft Fs M0 := by rw [← hM1]; rfl
  rw [eC] at s2
  rw [show t0 + 1 + 29 = t0 + 30 by omega] at s1
  rw [show t0 + 30 + 29 = t0 + 59 by omega] at s2
  exact ⟨8288, reach_trans s1 s2⟩

/-! ## Row 0 -/

theorem row0_44 (E : Env) (t0 : Nat) (G : List Nat) (hok : glueOK44 t0 G = true) (hg : CodeAt E.code t0 G)
    (hji : E.jd (invL44 t0) = true) (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨t0 + 59, T, N, rds⟩)
      (.run ⟨invL44 t0, retL44 t0 0 :: T, mstore N 2072 (wordAt N 3136), rds⟩) := by
  have h := (glueOK44_parts t0 G hok).2.2.1
  simp only [Bool.and_eq_true, and_assoc] at h
  obtain ⟨ok, sl, b⟩ := h
  have l : (assemble (r0s44 t0)).length = 14 := by simp [r0s44, assemble, enc, be_length]
  have s1 := reach_seg E (r0s44 t0) (segOK_sound _ ok) (t0 + 59) T N rds (invL44 t0 :: retL44 t0 0 :: T)
    (mstore N 2072 (wordAt N 3136)) (codeNZ _ _ _ hg 59 _ sl) rfl
  rw [l] at s1
  exact reach_trans s1 (reach_step (st_jump E _ (invL44 t0) _ _ rds
    (by have := byteNZ _ _ _ hg 73 _ b (by decide); rwa [show t0 + 73 = t0 + 59 + 14 by omega] at this) hji))

/-! ## Rows 1 to 3 -/

/-- Memory at the next kernel call, from the memory N left by the kernel on row r. -/
def rowNext44 (r : Nat) (N : Nat → Nat) : Nat → Nat :=
  let N1 := writeMem N (2496 + 192 * r) (readMem N 0 192)
  let N2 := mstore N1 2072 (wordAt N1 (3168 + 32 * r))
  writeMem N2 3296 (readMem N2 (3296 + 2080 * (r + 1)) 2048)

theorem row44 (E : Env) (t0 : Nat) (G : List Nat) (hok : glueOK44 t0 G = true) (hg : CodeAt E.code t0 G)
    (r : Nat) (hr : r < 3) (hji : E.jd (invL44 t0) = true)
    (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨retL44 t0 r, T, N, rds⟩) (.run ⟨invL44 t0, retL44 t0 (r + 1) :: T, rowNext44 r N, rds⟩) := by
  have hrw := (glueOK44_parts t0 G hok).2.2.2.1
  have h := List.all_eq_true.mp hrw r (List.mem_range.mpr hr)
  simp only [rowOK44, Bool.and_eq_true, and_assoc] at h
  obtain ⟨ok1, okA, okC, okB, b0, sl1, bm, slA, sc, bmc, slB, bj⟩ := h
  have pc (k : Nat) : t0 + (74 + 33 * r + k) = retL44 t0 r + k := by unfold retL44; omega
  have cs (k : Nat) (P : List Op) (hs : sliceOK G (74 + 33 * r + k) (asmN P) = true) :
      CodeAt E.code (retL44 t0 r + k) ((assemble P).map UInt8.toNat) := by
    have := codeNZ _ _ _ hg _ _ hs; rwa [pc] at this
  have cb (k b : Nat) (hb : (G.getD (74 + 33 * r + k) 0 == b) = true) (hb0 : b ≠ 0) :
      E.code (retL44 t0 r + k) = b := by
    have := byteNZ _ _ _ hg _ _ hb hb0; rwa [pc] at this
  have l1 : (assemble (rs1 r)).length = 6 := by simp [rs1, assemble, enc, be_length]
  have lA : (assemble (rsA r)).length = 8 := by simp [rsA, assemble, enc, be_length]
  have lc : (assemble (cpS r)).length = 9 := by simp [cpS, assemble, enc, be_length]
  have lB : (assemble (rsB t0 r)).length = 6 := by simp [rsB, assemble, enc, be_length]
  have s0 := reach_step (st_jumpdest E (retL44 t0 r) T N rds (by have := cb 0 _ b0 (by decide); simpa using this))
  have s1 := reach_seg E (rs1 r) (segOK_sound _ ok1) (retL44 t0 r + 1) T N rds ((2496 + 192 * r) :: 0 :: 192 :: T) N
    (cs 1 _ sl1) rfl
  rw [l1] at s1
  have s2 := reach_step (st_mcopy E (retL44 t0 r + 1 + 6) (2496 + 192 * r) 0 192 T N rds
    (by rw [show retL44 t0 r + 1 + 6 = retL44 t0 r + 7 by omega]; exact cb 7 _ bm (by decide)))
  generalize hN1 : writeMem N (2496 + 192 * r) (readMem N 0 192) = N1 at s2
  have s3 := reach_seg E (rsA r) (segOK_sound _ okA) (retL44 t0 r + 1 + 6 + 1) T N1 rds
    T (mstore N1 2072 (wordAt N1 (3168 + 32 * r)))
    (by rw [show retL44 t0 r + 1 + 6 + 1 = retL44 t0 r + 8 by omega]; exact cs 8 _ slA) rfl
  rw [lA] at s3
  generalize hN2 : mstore N1 2072 (wordAt N1 (3168 + 32 * r)) = N2 at s3
  have s4 := reach_seg E (cpS r) (segOK_sound _ okC) (retL44 t0 r + 16) T N2 rds
    (3296 :: (3296 + 2080 * (r + 1)) :: 2048 :: T) N2 (cs 16 _ sc) rfl
  rw [lc] at s4
  have s5 := reach_step (st_mcopy E (retL44 t0 r + 16 + 9) 3296 (3296 + 2080 * (r + 1)) 2048 T N2 rds
    (by rw [show retL44 t0 r + 16 + 9 = retL44 t0 r + 25 by omega]; exact cb 25 _ bmc (by decide)))
  generalize hN3 : writeMem N2 3296 (readMem N2 (3296 + 2080 * (r + 1)) 2048) = N3 at s5
  have s6 := reach_seg E (rsB t0 r) (segOK_sound _ okB) (retL44 t0 r + 26) T N3 rds
    (invL44 t0 :: retL44 t0 (r + 1) :: T) N3 (cs 26 _ slB) rfl
  rw [lB] at s6
  have s7 := reach_step (st_jump E (retL44 t0 r + 26 + 6) (invL44 t0) (retL44 t0 (r + 1) :: T) N3 rds
    (by rw [show retL44 t0 r + 26 + 6 = retL44 t0 r + 32 by omega]; exact cb 32 _ bj (by decide)) hji)
  have e : N3 = rowNext44 r N := by rw [← hN3, ← hN2, ← hN1]; rfl
  rw [e] at s5 s6 s7
  rw [show retL44 t0 r + 1 + 6 + 1 + 8 = retL44 t0 r + 16 by omega] at s3
  rw [show retL44 t0 r + 16 + 9 + 1 = retL44 t0 r + 26 by omega] at s5
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5
    (reach_trans s6 s7))))))

/-! ## The final block -/

/-- Memory of the helper call: row 3 at 3072, the marker word at 2400. -/
def memF44 (N : Nat → Nat) : Nat → Nat := mstore (writeMem N 3072 (readMem N 0 192)) 2400 L18b.MARK

set_option maxRecDepth 100000 in
theorem final44 (E : Env) (t0 : Nat) (G : List Nat) (hok : glueOK44 t0 G = true) (hg : CodeAt E.code t0 G)
    (hj : E.jd (t0 + 264) = true) (T : List Nat) (N : Nat → Nat)
    (rds : Nat) (hN : ∀ a, N a < 256) (outH : List Nat)
    (hH : E.call (wordAt N 2176) (readMem (memF44 N) 2400 864) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    Reach E (.run ⟨retL44 t0 3, T, N, rds⟩)
      (.ret (if wordAt (writeMem (memF44 N) 0 (outH.take 32)) 2208 = wordAt (writeMem (memF44 N) 0 (outH.take 32)) 0
        then readMem (writeMem (memF44 N) 0 (outH.take 32)) 2272 32
        else readMem (writeMem (memF44 N) 0 (outH.take 32)) 2304 32)) := by
  have h := (glueOK44_parts t0 G hok).2.2.2.2.1
  simp only [finalOK44, Bool.and_eq_true, and_assoc] at h
  obtain ⟨b0, okF, slF, bm, okH, slH, slC, okQ, slQ, bq, okC, slC2, bc, okA, slA, brA, bl, okB, slB, brB⟩ := h
  have e3 : retL44 t0 3 = t0 + 173 := by unfold retL44; omega
  rw [e3]
  have s0 := reach_step (st_jumpdest E (t0 + 173) T N rds (byteNZ _ _ _ hg 173 _ b0 (by decide)))
  have s1 := reach_seg E fS (segOK_sound _ okF) (t0 + 173 + 1) T N rds (3072 :: 0 :: 192 :: T) N
    (by have := codeNZ _ _ _ hg 174 _ slF; rwa [show t0 + 174 = t0 + 173 + 1 by omega] at this) rfl
  have lF : (assemble fS).length = 6 := by simp [fS, assemble, enc, be_length]
  rw [lF] at s1
  have s2 := reach_step (st_mcopy E (t0 + 173 + 1 + 6) 3072 0 192 T N rds
    (by have := byteNZ _ _ _ hg 180 _ bm (by decide); rwa [show t0 + 180 = t0 + 173 + 1 + 6 by omega] at this))
  generalize hMF : writeMem N 3072 (readMem N 0 192) = MF at s2
  have hMFb : ∀ x, MF x < 256 := by rw [← hMF]; exact wm_bytes _ hN _ _ (rm_bytes _ hN _ _)
  have eF : memF44 N = mstore MF 2400 L18b.MARK := by rw [← hMF]; rfl
  rw [eF] at hH ⊢
  have w2176 : wordAt (mstore MF 2400 L18b.MARK) 2176 = wordAt N 2176 := by
    apply word_congr; intro j hj
    rw [mstore_out _ _ _ _ (by omega), ← hMF, wm_out _ _ _ _ (by left; omega)]
  have lP : (assemble hP).length = 50 := by simp [hP, assemble, enc, be_length]
  have lQ : (assemble (postQ 1 136 2 (fail44 t0))).length = 7 := by simp [postQ, assemble, enc, be_length]
  have s3 := call_gen E (t0 + 181) hP 1 136 2 (fail44 t0) okH okQ (codeNZ _ _ _ hg 181 _ slH)
    (by have := codeAt_of_slice _ _ _ hg 231 _ slC; rwa [lP, show t0 + 181 + 50 = t0 + 231 by omega])
    (by have := codeNZ _ _ _ hg 235 _ slQ; rwa [lP, show t0 + 181 + 50 + 4 = t0 + 235 by omega])
    (by have := byteNZ _ _ _ hg 242 _ bq (by decide); rwa [lP, lQ, show t0 + 181 + 50 + 4 + 7 = t0 + 242 by omega])
    T MF rds (wordAt (mstore MF 2400 L18b.MARK) 2176) 2400 864 0 32 (mstore MF 2400 L18b.MARK) rfl outH
    (by rw [w2176]; exact hH) hHl
  rw [lP, lQ, show t0 + 181 + 50 + 4 + 7 + 1 = t0 + 243 by omega] at s3
  rw [show t0 + 173 + 1 + 6 + 1 = t0 + 181 by omega] at s2
  generalize hMH : writeMem (mstore MF 2400 L18b.MARK) 0 (outH.take 32) = MH at s3 ⊢
  have hMHb : ∀ x, MH x < 256 := by
    rw [← hMH]; exact wm_bytes _ (mstore_bytes _ hMFb _ _) _ _ (fun v hv => hHb v (List.mem_of_mem_take hv))
  -- comparison
  have lC : (assemble (cmpS t0)).length = 10 := by simp [cmpS, assemble, enc, be_length]
  have s4 := reach_seg E (cmpS t0) (segOK_sound _ okC) (t0 + 243) T MH 136
    ((t0 + 264) :: wxor (wordAt MH 0) (wordAt MH 2208) :: T) MH (codeNZ _ _ _ hg 243 _ slC2) rfl
  rw [lC] at s4
  generalize hc : wxor (wordAt MH 0) (wordAt MH 2208) = cnd at s4
  have pre := reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 s4)))
  by_cases h0 : cnd = 0
  · subst h0
    unfold wxor at hc
    have e1 := xor_zero_eq _ _ hc
    rw [if_pos e1.symm]
    have s5 := reach_step (st_jumpi_no E (t0 + 243 + 10) (t0 + 264) T MH 136
      (by have := byteNZ _ _ _ hg 253 _ bc (by decide); rwa [show t0 + 253 = t0 + 243 + 10 by omega] at this))
    have s6 := Q.retSeg_ok E 2272 (t0 + 254) okA (codeNZ _ _ _ hg 254 _ slA)
      (by have := byteNZ _ _ _ hg 263 _ brA (by decide); rwa [show t0 + 263 = t0 + 254 + 9 by omega] at this) T MH 136 hMHb
    rw [show t0 + 243 + 10 + 1 = t0 + 254 by omega] at s5
    exact reach_trans pre (reach_trans s5 s6)
  · have hne : ¬ (wordAt MH 2208 = wordAt MH 0) := by
      intro h; apply h0; rw [← hc, h]; unfold wxor; simp
    rw [if_neg hne]
    have s5 := reach_step (st_jumpi_yes E (t0 + 243 + 10) (t0 + 264) cnd T MH 136
      (by have := byteNZ _ _ _ hg 253 _ bc (by decide); rwa [show t0 + 253 = t0 + 243 + 10 by omega] at this) h0 hj)
    have s6 := reach_step (st_jumpdest E (t0 + 264) T MH 136 (byteNZ _ _ _ hg 264 _ bl (by decide)))
    have s7 := Q.retSeg_ok E 2304 (t0 + 264 + 1) okB
      (by have := codeNZ _ _ _ hg 265 _ slB; rwa [show t0 + 265 = t0 + 264 + 1 by omega] at this)
      (by have := byteNZ _ _ _ hg 274 _ brB (by decide); rwa [show t0 + 274 = t0 + 264 + 1 + 9 by omega] at this)
      T MH 136 hMHb
    exact reach_trans pre (reach_trans s5 (reach_trans s6 s7))

end L20a
