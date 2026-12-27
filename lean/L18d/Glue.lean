/- SPDX-License-Identifier: MIT
   L18d: the tail glue of DFQ87G3 / DFQ87G2 (688 bytes at t0 = 50815 / 50276, tail/tailgen.py with the G slab
   layout of ML-DSA-87), in the pc-based model (Evm2), for any base t0 and any glue bytes G with `glueOK t0 G`.

   * `callsG`: the two terminal calls on the groups at 11776 and 3584 (8192 bytes each), then key contracts
     2, 1, 0 (slots 2336 + 32 c), contract c on [argAK c, + argNK c), answering retNK c bytes at retAK c.
   * `row0G`: the mask of row 0 (3328) to 2072, the return label t0 + 165 to 2104, jump to the inverse at t0 + 688.
   * `rowG r` (r < 7): at the label of row r, the w1 bytes of row r to 2560 + 128 r, the mask of row r + 1 to 2072,
     three inline MCOPYs (the words of row r + 1 of each key-contract output over its row 0), the next return label
     to 2104, jump to the inverse.
   * `finalG`: the w1 bytes of row 7 to 3456, the marker word at 2464, the helper on [2464, 3584), the comparison
     of its first 64 bytes with c̃ (2208, 2240) and the reply word 2272 or 2304.
   Every byte is decided on the deployed glue (`glueOK`, decide +kernel in L18d/Code.lean). -/
import L18d.Kernel
import L18b.Tail
import MLDSA.KS.Q.GlueOK

set_option autoImplicit false
set_option linter.deprecated false

namespace L18d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q

/-! ## The G slab layout of the tail (offsets in host memory) -/

/-- Quartets and first quartet of key contract c: L18b's `nqG` / `firstG` (22, 21, 21 / 0, 22, 43). -/
abbrev nqK (c : Nat) : Nat := L18b.nqG c
abbrev firstK (c : Nat) : Nat := L18b.firstG c
/-- Distance of the rows of key contract c (736, 704, 704). -/
def stK (c : Nat) : Nat := 32 * nqK c + 32
/-- Input window of key contract c: from its first record of group 0 to its last record of group 1. -/
def argAK (c : Nat) : Nat := 3584 + 128 * firstK c
def argNK (c : Nat) : Nat := 8192 + 128 * nqK c
/-- Output window of key contract c (its eight rows, 7 stK c + 32 nqK c bytes). -/
def retAK (c : Nat) : Nat := if c = 0 then 3584 else if c = 1 then 14592 else 20192
def retNK (c : Nat) : Nat := 7 * stK c + 32 * nqK c

theorem three (c : Nat) (hc : c < 3) : c = 0 ∨ c = 1 ∨ c = 2 := by omega

theorem nqK_le (c : Nat) : 21 ≤ nqK c ∧ nqK c ≤ 22 := by
  unfold nqK L18b.nqG; split <;> omega

theorem retAK_lt (c : Nat) (hc : c < 3) : retAK c + retNK c ≤ 25792 ∧ 3584 ≤ retAK c := by
  rcases three c hc with rfl|rfl|rfl <;> decide

/-! ## Memories left by the calls -/

/-- Memory after the two terminal calls (group 1 at 11776, then group 0 at 3584). -/
def memT (Ft : List Nat → List Nat) (M0 : Nat → Nat) : Nat → Nat :=
  writeMem (writeMem M0 11776 (Ft (readMem M0 11776 8192))) 3584 (Ft (readMem M0 3584 8192))

/-- Memory after k key-contract calls (contracts 2, 1, 0). -/
def memK (Fs : Nat → List Nat → List Nat) (MT : Nat → Nat) : Nat → Nat → Nat
  | 0 => MT
  | k + 1 => writeMem (memK Fs MT k) (retAK (2 - k)) (Fs (2 - k) (readMem (memK Fs MT k) (argAK (2 - k)) (argNK (2 - k))))

theorem memT_low (Ft : List Nat → List Nat) (M0 : Nat → Nat) (x : Nat)
    (hx : x < 3584) : memT Ft M0 x = M0 x := by
  unfold memT
  rw [wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)]

theorem memK_low (Fs : Nat → List Nat → List Nat) (MT : Nat → Nat) (x : Nat) (hx : x < 3584) :
    ∀ k, memK Fs MT k x = MT x := by
  intro k
  induction k with
  | zero => rfl
  | succ k ih =>
    simp only [memK]
    rw [wm_out _ _ _ _ (Or.inl (by have := (retAK_lt (2 - k) (by omega)).2; omega)), ih]

/-! ## The bytes of the glue -/

def fail (t0 : Nat) : Nat := t0 + 675
def invL (t0 : Nat) : Nat := t0 + 688
/-- The return label of row r (the block that follows its kernel call). -/
def retL (t0 r : Nat) : Nat := t0 + 165 + 57 * r

def r0s (t0 : Nat) : List Op :=
  [.push 2 3328, .mload, .push 2 2072, .mstore, .push 2 (retL t0 0), .push 2 2104, .mstore, .push 2 (invL t0)]
def rs1 (r : Nat) : List Op := [.push 1 128, .push 0 0, .push 2 (2560 + 128 * r)]
def rsA (r : Nat) : List Op := [.push 2 (3360 + 32 * r), .mload, .push 2 2072, .mstore]
def cpS (r c : Nat) : List Op := [.push 2 (32 * nqK c), .push 2 (retAK c + stK c * (r + 1)), .push 2 (retAK c)]
def rsB (t0 r : Nat) : List Op := [.push 2 (retL t0 (r + 1)), .push 2 2104, .mstore, .push 2 (invL t0)]
def fS : List Op := [.push 1 128, .push 0 0, .push 2 3456]
def hP : List Op := [.push 32 L18b.MARK, .push 2 2464, .mstore, .push 1 64, .push 0 0, .push 2 1120, .push 2 2464,
  .push 2 2176, .mload]
def cmpS (t0 : Nat) : List Op :=
  [.push 2 2208, .mload, .push 0 0, .mload, .xor, .push 2 2240, .mload, .push 1 32, .mload, .xor, .or,
    .push 2 (t0 + 664)]

def rowOKG (t0 : Nat) (G : List Nat) (r : Nat) : Bool :=
  let off := 165 + 57 * r
  segOK (rs1 r) && segOK (rsA r) && segOK (cpS r 0) && segOK (cpS r 1) && segOK (cpS r 2) && segOK (rsB t0 r) &&
  (G.getD off 0 == 0x5b) && sliceOK G (off + 1) (asmN (rs1 r)) && (G.getD (off + 7) 0 == 0x5e) &&
  sliceOK G (off + 8) (asmN (rsA r)) &&
  sliceOK G (off + 16) (asmN (cpS r 0)) && (G.getD (off + 25) 0 == 0x5e) &&
  sliceOK G (off + 26) (asmN (cpS r 1)) && (G.getD (off + 35) 0 == 0x5e) &&
  sliceOK G (off + 36) (asmN (cpS r 2)) && (G.getD (off + 45) 0 == 0x5e) &&
  sliceOK G (off + 46) (asmN (rsB t0 r)) && (G.getD (off + 56) 0 == 0x56)

def finalOKG (t0 : Nat) (G : List Nat) : Bool :=
  (G.getD 564 0 == 0x5b) && segOK fS && sliceOK G 565 (asmN fS) && (G.getD 571 0 == 0x5e) &&
  segOK hP && sliceOK G 572 (asmN hP) && sliceOK G 622 [0x5a, 0xfa, 0x15, 0x3d] &&
  segOK (postQ 1 136 2 (fail t0)) && sliceOK G 626 (asmN (postQ 1 136 2 (fail t0))) &&
  (G.getD 633 0 == 0x57) &&
  segOK (cmpS t0) && sliceOK G 634 (asmN (cmpS t0)) && (G.getD 653 0 == 0x57) &&
  segOK (Q.retSeg 2272) && sliceOK G 654 (asmN (Q.retSeg 2272)) && (G.getD 663 0 == 0xf3) &&
  (G.getD 664 0 == 0x5b) &&
  segOK (Q.retSeg 2304) && sliceOK G 665 (asmN (Q.retSeg 2304)) && (G.getD 674 0 == 0xf3)

/-- **The glue at t0, decided on its bytes G.** -/
def glueOK (t0 : Nat) (G : List Nat) : Bool :=
  callOK G 1 8192 11776 8192 11776 2144 8192 (fail t0) &&
  callOK G 30 8192 3584 8192 3584 2144 8192 (fail t0) &&
  (List.range 3).all (fun k => callOK G (59 + 29 * k) (retNK (2 - k)) (retAK (2 - k)) (argNK (2 - k))
      (argAK (2 - k)) (2336 + 32 * (2 - k)) (retNK (2 - k)) (fail t0)) &&
  segOK (r0s t0) && sliceOK G 146 (asmN (r0s t0)) && (G.getD 164 0 == 0x56) &&
  (List.range 7).all (rowOKG t0 G) &&
  finalOKG t0 G &&
  (G.length == 688) && (G.getD 0 0 == 0x5b)

/-- The facts that `glueOK` packs, one per block. -/
theorem glueOK_parts (t0 : Nat) (G : List Nat) (h : glueOK t0 G = true) :
    callOK G 1 8192 11776 8192 11776 2144 8192 (fail t0) = true ∧
    callOK G 30 8192 3584 8192 3584 2144 8192 (fail t0) = true ∧
    (List.range 3).all (fun k => callOK G (59 + 29 * k) (retNK (2 - k)) (retAK (2 - k)) (argNK (2 - k))
      (argAK (2 - k)) (2336 + 32 * (2 - k)) (retNK (2 - k)) (fail t0)) = true ∧
    (segOK (r0s t0) && sliceOK G 146 (asmN (r0s t0)) && (G.getD 164 0 == 0x56)) = true ∧
    (List.range 7).all (rowOKG t0 G) = true ∧ finalOKG t0 G = true ∧ G.length = 688 ∧ G.getD 0 0 = 0x5b := by
  unfold glueOK at h
  simp only [Bool.and_eq_true, beq_iff_eq] at h
  obtain ⟨⟨⟨⟨⟨⟨⟨⟨⟨h1, h2⟩, h3⟩, h4⟩, h5⟩, h6⟩, h7⟩, h8⟩, h9⟩, h10⟩ := h
  refine ⟨h1, h2, h3, ?_, h7, h8, h9, h10⟩
  simp only [Bool.and_eq_true, beq_iff_eq]; exact ⟨⟨h4, h5⟩, h6⟩

theorem byteNZ (code : Nat → Nat) (g0 : Nat) (G : List Nat) (hg : CodeAt code g0 G) (off b : Nat)
    (hb : (G.getD off 0 == b) = true) (hb0 : b ≠ 0) : code (g0 + off) = b :=
  L5d.byteNZ code g0 G hg off b hb hb0

theorem codeNZ (code : Nat → Nat) (g0 : Nat) (G : List Nat) (hg : CodeAt code g0 G) (off : Nat) (P : List Op)
    (hs : sliceOK G off (asmN P) = true) : CodeAt code (g0 + off) ((assemble P).map UInt8.toNat) :=
  codeAt_of_slice _ _ _ hg _ _ hs

/-! ## The eight calls -/

theorem callsG (E : Env) (t0 : Nat) (G : List Nat) (hok : glueOK t0 G = true) (hg : CodeAt E.code t0 G)
    (M0 : Nat → Nat) (S : List Nat) (rds : Nat)
    (Ft : List Nat → List Nat) (hT : ∀ I, I.length = 8192 → E.call (wordAt M0 2144) I = some (Ft I))
    (hTl : ∀ I, (Ft I).length = 8192)
    (Fs : Nat → List Nat → List Nat)
    (hS : ∀ c, c < 3 → ∀ I, I.length = argNK c → E.call (wordAt M0 (2336 + 32 * c)) I = some (Fs c I))
    (hSl : ∀ c I, c < 3 → (Fs c I).length = retNK c) :
    ∃ rd, Reach E (.run ⟨t0 + 1, S, M0, rds⟩) (.run ⟨t0 + 146, S, memK Fs (memT Ft M0) 3, rd⟩) := by
  obtain ⟨h1, h2, h3, -⟩ := glueOK_parts t0 G hok
  have tk (l : List Nat) (n : Nat) (h : l.length = n) : l.take n = l := List.take_of_length_le (by omega)
  -- terminal, group 1
  have s1 := call_ok E t0 G hg 1 8192 11776 8192 11776 2144 8192 (fail t0) h1 S M0 rds
    (Ft (readMem M0 11776 8192)) (hT _ (rm_length _ _ _)) (hTl _) (by decide)
  rw [tk _ _ (hTl _)] at s1
  generalize hM1 : writeMem M0 11776 (Ft (readMem M0 11776 8192)) = M1 at s1
  have w1 : wordAt M1 2144 = wordAt M0 2144 := by
    apply word_congr; intro j hj; rw [← hM1, wm_out _ _ _ _ (by omega)]
  have i2 : readMem M1 3584 8192 = readMem M0 3584 8192 := by
    apply rm_ext; intro j hj; rw [← hM1, wm_out _ _ _ _ (by omega)]
  -- terminal, group 0
  have s2 := call_ok E t0 G hg 30 8192 3584 8192 3584 2144 8192 (fail t0) h2 S M1 8192
    (Ft (readMem M0 3584 8192)) (by rw [w1, i2]; exact hT _ (rm_length _ _ _)) (hTl _) (by decide)
  rw [tk _ _ (hTl _)] at s2
  have eT : writeMem M1 3584 (Ft (readMem M0 3584 8192)) = memT Ft M0 := by rw [← hM1]; rfl
  rw [eT] at s2
  -- key contracts
  have slots (k c : Nat) (hc : c < 3) : wordAt (memK Fs (memT Ft M0) k) (2336 + 32 * c) = wordAt M0 (2336 + 32 * c) := by
    apply word_congr; intro j hj
    rw [memK_low _ _ _ (by omega), memT_low _ _ _ (by omega)]
  have ind : ∀ k, k ≤ 3 → ∃ rd, Reach E (.run ⟨t0 + 59, S, memT Ft M0, 8192⟩)
      (.run ⟨t0 + 59 + 29 * k, S, memK Fs (memT Ft M0) k, rd⟩) := by
    intro k
    induction k with
    | zero => exact fun _ => ⟨8192, reach_refl _ _⟩
    | succ k ih =>
      intro hk
      obtain ⟨rd, hr⟩ := ih (by omega)
      have hk' := List.all_eq_true.mp h3 k (List.mem_range.mpr (by omega))
      have s := call_ok E t0 G hg (59 + 29 * k) _ _ _ _ _ _ _ hk' S (memK Fs (memT Ft M0) k) rd
        (Fs (2 - k) (readMem (memK Fs (memT Ft M0) k) (argAK (2 - k)) (argNK (2 - k))))
        (by rw [slots k (2 - k) (by omega)]; exact hS _ (by omega) _ (rm_length _ _ _))
        (hSl _ _ (by omega)) (by unfold retNK stK nqK L18b.nqG; split <;> decide)
      rw [tk _ _ (hSl _ _ (by omega)), show t0 + (59 + 29 * k) = t0 + 59 + 29 * k by omega,
        show t0 + 59 + 29 * k + 29 = t0 + 59 + 29 * (k + 1) by omega] at s
      exact ⟨_, reach_trans hr s⟩
  obtain ⟨rd, s3⟩ := ind 3 (by decide)
  rw [show t0 + 1 + 29 = t0 + 30 by omega] at s1
  rw [show t0 + 30 + 29 = t0 + 59 by omega] at s2
  rw [show t0 + 59 + 29 * 3 = t0 + 146 by omega] at s3
  exact ⟨rd, reach_trans s1 (reach_trans s2 s3)⟩

/-! ## Row 0 -/

theorem row0G (E : Env) (t0 : Nat) (G : List Nat) (hok : glueOK t0 G = true) (hg : CodeAt E.code t0 G)
    (hji : E.jd (invL t0) = true) (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨t0 + 146, T, N, rds⟩)
      (.run ⟨invL t0, T, mstore (mstore N 2072 (wordAt N 3328)) 2104 (retL t0 0), rds⟩) := by
  have h := (glueOK_parts t0 G hok).2.2.2.1
  simp only [Bool.and_eq_true, and_assoc] at h
  obtain ⟨ok, sl, b⟩ := h
  have l : (assemble (r0s t0)).length = 18 := by simp [r0s, assemble, enc, be_length]
  have s1 := reach_seg E (r0s t0) (segOK_sound _ ok) (t0 + 146) T N rds (invL t0 :: T)
    (mstore (mstore N 2072 (wordAt N 3328)) 2104 (retL t0 0)) (codeNZ _ _ _ hg 146 _ sl) rfl
  rw [l] at s1
  exact reach_trans s1 (reach_step (st_jump E _ (invL t0) T _ rds
    (by have := byteNZ _ _ _ hg 164 _ b (by decide); rwa [show t0 + 164 = t0 + 146 + 18 by omega] at this) hji))

/-! ## Rows 1 to 7 -/

/-- The three inline copies of row r + 1 over row 0 (contracts 0, 1, 2 in this order). -/
def cpyK (r : Nat) (M : Nat → Nat) : Nat → Nat → Nat
  | 0 => M
  | c + 1 => writeMem (cpyK r M c) (retAK c) (readMem (cpyK r M c) (retAK c + stK c * (r + 1)) (32 * nqK c))

/-- Memory at the next kernel call, from the memory N left by the kernel on row r. -/
def rowNext (t0 r : Nat) (N : Nat → Nat) : Nat → Nat :=
  let N1 := writeMem N (2560 + 128 * r) (readMem N 0 128)
  mstore (cpyK r (mstore N1 2072 (wordAt N1 (3360 + 32 * r))) 3) 2104 (retL t0 (r + 1))

theorem rowG (E : Env) (t0 : Nat) (G : List Nat) (hok : glueOK t0 G = true) (hg : CodeAt E.code t0 G)
    (r : Nat) (hr : r < 7) (hji : E.jd (invL t0) = true)
    (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨retL t0 r, T, N, rds⟩) (.run ⟨invL t0, T, rowNext t0 r N, rds⟩) := by
  have hrw := (glueOK_parts t0 G hok).2.2.2.2.1
  have h := List.all_eq_true.mp hrw r (List.mem_range.mpr hr)
  simp only [rowOKG, Bool.and_eq_true, and_assoc] at h
  obtain ⟨ok1, okA, ok0, okc1, okc2, okB, b0, sl1, bm, slA, sc0, bm0, sc1, bm1, sc2, bm2, slB, bj⟩ := h
  have pc (k : Nat) : t0 + (165 + 57 * r + k) = retL t0 r + k := by unfold retL; omega
  have cs (k : Nat) (P : List Op) (hs : sliceOK G (165 + 57 * r + k) (asmN P) = true) :
      CodeAt E.code (retL t0 r + k) ((assemble P).map UInt8.toNat) := by
    have := codeNZ _ _ _ hg _ _ hs; rwa [pc] at this
  have cb (k b : Nat) (hb : (G.getD (165 + 57 * r + k) 0 == b) = true) (hb0 : b ≠ 0) :
      E.code (retL t0 r + k) = b := by
    have := byteNZ _ _ _ hg _ _ hb hb0; rwa [pc] at this
  have l1 : (assemble (rs1 r)).length = 6 := by simp [rs1, assemble, enc, be_length]
  have lA : (assemble (rsA r)).length = 8 := by simp [rsA, assemble, enc, be_length]
  have lc (c : Nat) : (assemble (cpS r c)).length = 9 := by simp [cpS, assemble, enc, be_length]
  have lB : (assemble (rsB t0 r)).length = 10 := by simp [rsB, assemble, enc, be_length]
  have s0 := reach_step (st_jumpdest E (retL t0 r) T N rds (by have := cb 0 _ b0 (by decide); simpa using this))
  have s1 := reach_seg E (rs1 r) (segOK_sound _ ok1) (retL t0 r + 1) T N rds ((2560 + 128 * r) :: 0 :: 128 :: T) N
    (cs 1 _ sl1) rfl
  rw [l1] at s1
  have s2 := reach_step (st_mcopy E (retL t0 r + 1 + 6) (2560 + 128 * r) 0 128 T N rds
    (by rw [show retL t0 r + 1 + 6 = retL t0 r + 7 by omega]; exact cb 7 _ bm (by decide)))
  generalize hN1 : writeMem N (2560 + 128 * r) (readMem N 0 128) = N1 at s2
  have s3 := reach_seg E (rsA r) (segOK_sound _ okA) (retL t0 r + 1 + 6 + 1) T N1 rds
    T (mstore N1 2072 (wordAt N1 (3360 + 32 * r)))
    (by rw [show retL t0 r + 1 + 6 + 1 = retL t0 r + 8 by omega]; exact cs 8 _ slA) rfl
  rw [lA] at s3
  generalize hN2 : mstore N1 2072 (wordAt N1 (3360 + 32 * r)) = N2 at s3
  -- the three copies
  have cp (c : Nat) (hc : c < 3) (k : Nat) (hokc : segOK (cpS r c) = true)
      (hsl : sliceOK G (165 + 57 * r + k) (asmN (cpS r c)) = true)
      (hbm : (G.getD (165 + 57 * r + (k + 9)) 0 == 0x5e) = true) :
      Reach E (.run ⟨retL t0 r + k, T, cpyK r N2 c, rds⟩) (.run ⟨retL t0 r + k + 10, T, cpyK r N2 (c + 1), rds⟩) := by
    have sa := reach_seg E (cpS r c) (segOK_sound _ hokc) (retL t0 r + k) T (cpyK r N2 c) rds
      (retAK c :: (retAK c + stK c * (r + 1)) :: (32 * nqK c) :: T) (cpyK r N2 c) (cs k _ hsl) rfl
    rw [lc] at sa
    have sb := reach_step (st_mcopy E (retL t0 r + k + 9) (retAK c) (retAK c + stK c * (r + 1)) (32 * nqK c) T
      (cpyK r N2 c) rds (by have := cb (k + 9) _ hbm (by decide); rwa [show retL t0 r + (k + 9) = retL t0 r + k + 9 by omega] at this))
    exact reach_trans sa sb
  have s4 := reach_trans (cp 0 (by decide) 16 ok0 sc0 bm0) (reach_trans (cp 1 (by decide) 26 okc1 sc1 bm1)
    (cp 2 (by decide) 36 okc2 sc2 bm2))
  generalize hN3 : cpyK r N2 3 = N3 at s4
  have s5 := reach_seg E (rsB t0 r) (segOK_sound _ okB) (retL t0 r + 36 + 10) T N3 rds (invL t0 :: T)
    (mstore N3 2104 (retL t0 (r + 1)))
    (by have := cs 46 _ slB; rwa [show retL t0 r + 46 = retL t0 r + 36 + 10 by omega] at this) rfl
  rw [lB] at s5
  have s6 := reach_step (st_jump E (retL t0 r + 36 + 10 + 10) (invL t0) T (mstore N3 2104 (retL t0 (r + 1))) rds
    (by have := cb 56 _ bj (by decide); rwa [show retL t0 r + 56 = retL t0 r + 36 + 10 + 10 by omega] at this) hji)
  have e : mstore N3 2104 (retL t0 (r + 1)) = rowNext t0 r N := by
    rw [← hN3, ← hN2, ← hN1]; rfl
  rw [e] at s5 s6
  have e2 : cpyK r N2 0 = N2 := rfl
  rw [e2, show retL t0 r + 1 + 6 + 1 + 8 = retL t0 r + 16 by omega] at s4
  rw [show retL t0 r + 1 + 6 + 1 = retL t0 r + 1 + 6 + 1 by rfl] at s3
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5 s6)))))

/-! ## The final block -/

/-- Memory of the helper call: row 7 at 3456, the marker word at 2464. -/
def memF (N : Nat → Nat) : Nat → Nat := mstore (writeMem N 3456 (readMem N 0 128)) 2464 L18b.MARK

set_option maxRecDepth 100000 in
theorem finalG (E : Env) (t0 : Nat) (G : List Nat) (hok : glueOK t0 G = true) (hg : CodeAt E.code t0 G)
    (hj : E.jd (t0 + 664) = true) (T : List Nat) (N : Nat → Nat)
    (rds : Nat) (hN : ∀ a, N a < 256) (outH : List Nat)
    (hH : E.call (wordAt N 2176) (readMem (memF N) 2464 1120) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    Reach E (.run ⟨retL t0 7, T, N, rds⟩)
      (.ret (if wordAt (writeMem (memF N) 0 (outH.take 64)) 2208 = wordAt (writeMem (memF N) 0 (outH.take 64)) 0 ∧
          wordAt (writeMem (memF N) 0 (outH.take 64)) 2240 = wordAt (writeMem (memF N) 0 (outH.take 64)) 32
        then readMem (writeMem (memF N) 0 (outH.take 64)) 2272 32
        else readMem (writeMem (memF N) 0 (outH.take 64)) 2304 32)) := by
  have h := (glueOK_parts t0 G hok).2.2.2.2.2.1
  simp only [finalOKG, Bool.and_eq_true, and_assoc] at h
  obtain ⟨b0, okF, slF, bm, okH, slH, slC, okQ, slQ, bq, okC, slC2, bc, okA, slA, brA, bl, okB, slB, brB⟩ := h
  have e7 : retL t0 7 = t0 + 564 := by unfold retL; omega
  rw [e7]
  have s0 := reach_step (st_jumpdest E (t0 + 564) T N rds (byteNZ _ _ _ hg 564 _ b0 (by decide)))
  have s1 := reach_seg E fS (segOK_sound _ okF) (t0 + 564 + 1) T N rds (3456 :: 0 :: 128 :: T) N
    (by have := codeNZ _ _ _ hg 565 _ slF; rwa [show t0 + 565 = t0 + 564 + 1 by omega] at this) rfl
  have lF : (assemble fS).length = 6 := by simp [fS, assemble, enc, be_length]
  rw [lF] at s1
  have s2 := reach_step (st_mcopy E (t0 + 564 + 1 + 6) 3456 0 128 T N rds
    (by have := byteNZ _ _ _ hg 571 _ bm (by decide); rwa [show t0 + 571 = t0 + 564 + 1 + 6 by omega] at this))
  generalize hMF : writeMem N 3456 (readMem N 0 128) = MF at s2
  have hMFb : ∀ x, MF x < 256 := by rw [← hMF]; exact wm_bytes _ hN _ _ (rm_bytes _ hN _ _)
  have eF : memF N = mstore MF 2464 L18b.MARK := by rw [← hMF]; rfl
  rw [eF] at hH ⊢
  have w2176 : wordAt (mstore MF 2464 L18b.MARK) 2176 = wordAt N 2176 := by
    apply word_congr; intro j hj
    rw [mstore_out _ _ _ _ (by omega), ← hMF, wm_out _ _ _ _ (by left; omega)]
  have lP : (assemble hP).length = 50 := by simp [hP, assemble, enc, be_length]
  have lQ : (assemble (postQ 1 136 2 (fail t0))).length = 7 := by simp [postQ, assemble, enc, be_length]
  have s3 := call_gen E (t0 + 572) hP 1 136 2 (fail t0) okH okQ (codeNZ _ _ _ hg 572 _ slH)
    (by have := codeAt_of_slice _ _ _ hg 622 _ slC; rwa [lP, show t0 + 572 + 50 = t0 + 622 by omega])
    (by have := codeNZ _ _ _ hg 626 _ slQ; rwa [lP, show t0 + 572 + 50 + 4 = t0 + 626 by omega])
    (by have := byteNZ _ _ _ hg 633 _ bq (by decide); rwa [lP, lQ, show t0 + 572 + 50 + 4 + 7 = t0 + 633 by omega])
    T MF rds (wordAt (mstore MF 2464 L18b.MARK) 2176) 2464 1120 0 64 (mstore MF 2464 L18b.MARK) rfl outH
    (by rw [w2176]; exact hH) hHl
  rw [lP, lQ, show t0 + 572 + 50 + 4 + 7 + 1 = t0 + 634 by omega] at s3
  rw [show t0 + 564 + 1 + 6 + 1 = t0 + 572 by omega] at s2
  generalize hMH : writeMem (mstore MF 2464 L18b.MARK) 0 (outH.take 64) = MH at s3 ⊢
  have hMHb : ∀ x, MH x < 256 := by
    rw [← hMH]; exact wm_bytes _ (mstore_bytes _ hMFb _ _) _ _ (fun v hv => hHb v (List.mem_of_mem_take hv))
  -- comparison
  have lC : (assemble (cmpS t0)).length = 19 := by simp [cmpS, assemble, enc, be_length]
  have s4 := reach_seg E (cmpS t0) (segOK_sound _ okC) (t0 + 634) T MH 136
    ((t0 + 664) :: wor (wxor (wordAt MH 32) (wordAt MH 2240)) (wxor (wordAt MH 0) (wordAt MH 2208)) :: T) MH
    (codeNZ _ _ _ hg 634 _ slC2) rfl
  rw [lC] at s4
  generalize hc : wor (wxor (wordAt MH 32) (wordAt MH 2240)) (wxor (wordAt MH 0) (wordAt MH 2208)) = cnd at s4
  have pre := reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans s3 s4)))
  by_cases h0 : cnd = 0
  · subst h0
    have e := or_zero _ _ hc
    unfold wxor at e
    have e1 := xor_zero_eq _ _ e.1; have e2 := xor_zero_eq _ _ e.2
    rw [if_pos ⟨e2.symm, e1.symm⟩]
    have s5 := reach_step (st_jumpi_no E (t0 + 634 + 19) (t0 + 664) T MH 136
      (by have := byteNZ _ _ _ hg 653 _ bc (by decide); rwa [show t0 + 653 = t0 + 634 + 19 by omega] at this))
    have s6 := Q.retSeg_ok E 2272 (t0 + 654) okA (codeNZ _ _ _ hg 654 _ slA)
      (by have := byteNZ _ _ _ hg 663 _ brA (by decide); rwa [show t0 + 663 = t0 + 654 + 9 by omega] at this) T MH 136 hMHb
    rw [show t0 + 634 + 19 + 1 = t0 + 654 by omega] at s5
    exact reach_trans pre (reach_trans s5 s6)
  · have hne : ¬ (wordAt MH 2208 = wordAt MH 0 ∧ wordAt MH 2240 = wordAt MH 32) := by
      intro h; apply h0; rw [← hc, h.1, h.2]; unfold wor wxor; simp
    rw [if_neg hne]
    have s5 := reach_step (st_jumpi_yes E (t0 + 634 + 19) (t0 + 664) cnd T MH 136
      (by have := byteNZ _ _ _ hg 653 _ bc (by decide); rwa [show t0 + 653 = t0 + 634 + 19 by omega] at this) h0 hj)
    have s6 := reach_step (st_jumpdest E (t0 + 664) T MH 136 (byteNZ _ _ _ hg 664 _ bl (by decide)))
    have s7 := Q.retSeg_ok E 2304 (t0 + 664 + 1) okB
      (by have := codeNZ _ _ _ hg 665 _ slB; rwa [show t0 + 665 = t0 + 664 + 1 by omega] at this)
      (by have := byteNZ _ _ _ hg 674 _ brB (by decide); rwa [show t0 + 674 = t0 + 664 + 1 + 9 by omega] at this)
      T MH 136 hMHb
    exact reach_trans pre (reach_trans s5 (reach_trans s6 s7))

end L18d
