/- SPDX-License-Identifier: MIT
   The blocks of the glue read from the glue bytes: Bool checks that the
   kernel decides on the deployed bytes, and their consequences. -/
import MLDSA.KS.Q.GlueBlocks

namespace MLDSA.KS.Q
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv

def asmN (P : List Op) : List Nat := (assemble P).map UInt8.toNat

theorem byte_of (code : Nat → Nat) (g0 : Nat) (G : List Nat) (hg : CodeAt code g0 G) (off b : Nat)
    (hl : off < G.length) (hb : G.getD off 0 = b) : code (g0 + off) = b := by
  rw [hg off hl, hb]

/-! Calls with PUSH2 operands. -/

def callOK (G : List Nat) (off rn ro an ao slot ex fail : Nat) : Bool :=
  segOK (callPre rn ro an ao slot) && segOK (callPost ex fail) &&
    sliceOK G off (callCode rn ro an ao slot ex fail)

theorem call_ok (E : Env) (g0 : Nat) (G : List Nat) (hg : CodeAt E.code g0 G) (off rn ro an ao slot ex fail : Nat)
    (h : callOK G off rn ro an ao slot ex fail = true) (S : List Nat) (M : Nat → Nat) (rds : Nat) (out : List Nat)
    (hcall : E.call (wordAt M slot) (readMem M ao an) = some out) (hl : out.length = ex) (hex : ex < 2 ^ 256) :
    Reach E (.run ⟨g0 + off, S, M, rds⟩) (.run ⟨g0 + off + 29, S, writeMem M ro (out.take rn), ex⟩) := by
  unfold callOK at h
  simp only [Bool.and_eq_true] at h
  exact call_block E (g0 + off) rn ro an ao slot ex fail (codeAt_of_slice _ _ _ hg _ _ h.2) h.1.1 h.1.2
    S M rds out hcall hl hex

/-! Rows 1 to 5. -/

def rowOK (L : Lay) (r ret iv : Nat) (G : List Nat) (off : Nat) : Bool :=
  segOK (rs1 L r) && segOK (rs2 L r) && segOK (rsC L r 1) && segOK (rsC L r 2) && segOK (rsC L r 3) &&
  segOK (rsJ ret iv) && decide (off + 63 ≤ G.length) &&
  G.getD off 0 == 0x5b && sliceOK G (off + 1) (asmN (rs1 L r)) && G.getD (off + 7) 0 == 0x5e &&
  sliceOK G (off + 8) (asmN (rs2 L r)) && G.getD (off + 25) 0 == 0x5e &&
  sliceOK G (off + 26) (asmN (rsC L r 1)) && G.getD (off + 35) 0 == 0x5e &&
  sliceOK G (off + 36) (asmN (rsC L r 2)) && G.getD (off + 45) 0 == 0x5e &&
  sliceOK G (off + 46) (asmN (rsC L r 3)) && G.getD (off + 55) 0 == 0x5e &&
  sliceOK G (off + 56) (asmN (rsJ ret iv)) && G.getD (off + 62) 0 == 0x56

theorem row_ok (E : Env) (L : Lay) (r ret iv : Nat) (g0 : Nat) (G : List Nat) (hg : CodeAt E.code g0 G) (off : Nat)
    (h : rowOK L r ret iv G off = true) (hiv : E.jd iv = true) (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨g0 + off, T, N, rds⟩) (.run ⟨iv, ret :: T, rowMem L r N, rds⟩) := by
  unfold rowOK at h
  simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq, and_assoc] at h
  obtain ⟨ok1, ok2, ok3, ok4, ok5, ok6, hlen, b0, s1, b7, s2, b25, s3, b35, s4, b45, s5, b55, s6, b62⟩ := h
  have cs (k : Nat) (P : List Op) (hs : sliceOK G (off + k) (asmN P) = true) :
      CodeAt E.code (g0 + off + k) ((assemble P).map UInt8.toNat) := by
    have := codeAt_of_slice _ _ _ hg _ _ hs; rwa [← Nat.add_assoc] at this
  have cb (k b : Nat) (hk : k < 63) (hb : G.getD (off + k) 0 = b) : E.code (g0 + off + k) = b := by
    rw [Nat.add_assoc]; exact byte_of _ _ _ hg _ _ (by omega) hb
  exact row_block E L r ret iv (g0 + off) ok1 ok2 ok3 ok4 ok5 ok6
    (by have := cb 0 _ (by decide) b0; simpa using this) (cs 1 _ s1) (cb 7 _ (by decide) b7) (cs 8 _ s2)
    (cb 25 _ (by decide) b25) (cs 26 _ s3) (cb 35 _ (by decide) b35) (cs 36 _ s4) (cb 45 _ (by decide) b45)
    (cs 46 _ s5) (cb 55 _ (by decide) b55) (cs 56 _ s6) (cb 62 _ (by decide) b62) hiv T N rds

/-! Row 0. -/

def row0OK (msk ret iv : Nat) (G : List Nat) (off : Nat) : Bool :=
  segOK (r0seg msk ret iv) && decide (off + 15 ≤ G.length) && sliceOK G off (asmN (r0seg msk ret iv)) &&
    G.getD (off + 14) 0 == 0x56

theorem row0_ok (E : Env) (msk ret iv : Nat) (g0 : Nat) (G : List Nat) (hg : CodeAt E.code g0 G) (off : Nat)
    (h : row0OK msk ret iv G off = true) (hiv : E.jd iv = true) (T : List Nat) (N : Nat → Nat) (rds : Nat) :
    Reach E (.run ⟨g0 + off, T, N, rds⟩) (.run ⟨iv, ret :: T, mstore N 2072 (wordAt N msk), rds⟩) := by
  unfold row0OK at h
  simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq, and_assoc] at h
  obtain ⟨ok, hlen, s, b⟩ := h
  exact row0_block E msk ret iv (g0 + off) ok (codeAt_of_slice _ _ _ hg _ _ s)
    (by rw [Nat.add_assoc]; exact byte_of _ _ _ hg _ _ (by omega) b) hiv T N rds

/-! Comparison and return. -/

def cmpOK (lelse : Nat) (G : List Nat) (off loff : Nat) : Bool :=
  segOK (cmpSeg lelse) && segOK (retSeg 2272) && segOK (retSeg 2304) && decide (off + 30 ≤ G.length) &&
  decide (loff + 11 ≤ G.length) &&
  sliceOK G off (asmN (cmpSeg lelse)) && G.getD (off + 19) 0 == 0x57 &&
  sliceOK G (off + 20) (asmN (retSeg 2272)) && G.getD (off + 29) 0 == 0xf3 &&
  G.getD loff 0 == 0x5b && sliceOK G (loff + 1) (asmN (retSeg 2304)) && G.getD (loff + 10) 0 == 0xf3

theorem cmp_ok (E : Env) (lelse : Nat) (g0 : Nat) (G : List Nat) (hg : CodeAt E.code g0 G) (off loff : Nat)
    (hl : lelse = g0 + loff) (h : cmpOK lelse G off loff = true) (hj : E.jd lelse = true)
    (T : List Nat) (M : Nat → Nat) (rds : Nat) (hM : ∀ x, M x < 256) :
    Reach E (.run ⟨g0 + off, T, M, rds⟩)
      (.ret (if wordAt M 2208 = wordAt M 0 ∧ wordAt M 2240 = wordAt M 16 then readMem M 2272 32
        else readMem M 2304 32)) := by
  unfold cmpOK at h
  simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq, and_assoc] at h
  obtain ⟨ok, okA, okB, hl1, hl2, s1, b19, s2, b29, b0, s3, b10⟩ := h
  have cs (k : Nat) (P : List Op) (hs : sliceOK G (off + k) (asmN P) = true) :
      CodeAt E.code (g0 + off + k) ((assemble P).map UInt8.toNat) := by
    have := codeAt_of_slice _ _ _ hg _ _ hs; rwa [← Nat.add_assoc] at this
  subst hl
  exact cmp_block E (g0 + off) (g0 + loff) ok okA okB (codeAt_of_slice _ _ _ hg _ _ s1)
    (by rw [Nat.add_assoc]; exact byte_of _ _ _ hg _ _ (by omega) b19) (cs 20 _ s2)
    (by rw [Nat.add_assoc]; exact byte_of _ _ _ hg _ _ (by omega) b29) (byte_of _ _ _ hg _ _ (by omega) b0)
    (by have := codeAt_of_slice _ _ _ hg _ _ s3; rwa [← Nat.add_assoc] at this)
    (by rw [Nat.add_assoc]; exact byte_of _ _ _ hg _ _ (by omega) b10) hj T M rds hM

end MLDSA.KS.Q
