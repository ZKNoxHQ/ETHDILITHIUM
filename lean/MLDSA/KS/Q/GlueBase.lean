/- SPDX-License-Identifier: MIT
   Building blocks for the tail glue of DFQ65X2 and DFQ65G2 in the pc-based
   model (Evm2): reachability, memory facts, the inlined inverse kernel as
   a subroutine (inv_call) and the checked STATICCALL block (call_block). -/
import MLDSA.KS.Evm2
import MLDSA.KS.Inv.Row
import MLDSA.KS.Q.GlueData

namespace MLDSA.KS.Q
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv

/-! ## Reachability -/

def Reach (E : Env) (r r' : Res) : Prop := ∃ n, runN E n r = r'

theorem reach_refl (E : Env) (r : Res) : Reach E r r := ⟨0, rfl⟩

theorem reach_trans {E : Env} {r1 r2 r3 : Res} (h1 : Reach E r1 r2) (h2 : Reach E r2 r3) : Reach E r1 r3 := by
  obtain ⟨a, ha⟩ := h1; obtain ⟨b, hb⟩ := h2
  exact ⟨a + b, by rw [runN_add, ha, hb]⟩

theorem reach_step {E : Env} {r r' : Res} (h : step2 E r = r') : Reach E r r' := ⟨1, h⟩

theorem reach_seg (E : Env) (P : List Op) (hP : ∀ op ∈ P, Plain op ∧ evm1B op = true) (pc : Nat)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (st' : List Nat) (mem' : Nat → Nat)
    (hc : CodeAt E.code pc ((assemble P).map UInt8.toNat))
    (h : run E.cd P (.running ⟨st, mem⟩) = .running ⟨st', mem'⟩) :
    Reach E (.run ⟨pc, st, mem, rds⟩) (.run ⟨pc + (assemble P).length, st', mem', rds⟩) :=
  ⟨P.length, seg_run E P hP pc st mem rds st' mem' hc h⟩

/-- A checked Bool for the segments of the glue. -/
def segOK (P : List Op) : Bool := P.all fun op => plainB op && evm1B op

theorem segOK_sound (P : List Op) (h : segOK P = true) : ∀ op ∈ P, Plain op ∧ evm1B op = true := by
  intro op ho
  have := List.all_eq_true.mp h op ho
  simp only [Bool.and_eq_true] at this
  exact ⟨plain_of op this.1, this.2⟩

theorem codeAt_left (code : Nat → Nat) (pc : Nat) (A B : List Nat) (h : CodeAt code pc (A ++ B)) :
    CodeAt code pc A := by
  intro i hi
  rw [h i (by simp; omega), List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hi]

theorem codeAt_right (code : Nat → Nat) (pc : Nat) (A B : List Nat) (h : CodeAt code pc (A ++ B)) :
    CodeAt code (pc + A.length) B := by
  intro i hi
  rw [Nat.add_assoc, h _ (by simp; omega), List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD,
    List.getElem?_append_right (by omega), Nat.add_sub_cancel_left]

theorem codeAt_head (code : Nat → Nat) (pc b : Nat) (B : List Nat) (h : CodeAt code pc (b :: B)) : code pc = b := by
  have := h 0 (by simp); simpa using this

theorem codeAt_tail (code : Nat → Nat) (pc b : Nat) (B : List Nat) (h : CodeAt code pc (b :: B)) :
    CodeAt code (pc + 1) B := by
  have := codeAt_right code pc [b] B h; simpa using this

/-! ## Memory -/

theorem wm_in (M : Nat → Nat) (a : Nat) (o : List Nat) (x : Nat) (h1 : a ≤ x) (h2 : x < a + o.length) :
    writeMem M a o x = o.getD (x - a) 0 := by
  unfold writeMem; rw [if_pos ⟨h1, h2⟩]

theorem wm_out (M : Nat → Nat) (a : Nat) (o : List Nat) (x : Nat) (h : x < a ∨ a + o.length ≤ x) :
    writeMem M a o x = M x := by
  unfold writeMem; rw [if_neg (by omega)]

theorem rm_length (M : Nat → Nat) (a n : Nat) : (readMem M a n).length = n := by simp [readMem]

theorem rm_getD (M : Nat → Nat) (a n j : Nat) (h : j < n) : (readMem M a n).getD j 0 = M (a + j) := by
  simp [readMem, List.getD_eq_getElem?_getD, List.getElem?_range h]

theorem rm_ext (M M' : Nat → Nat) (a a' n : Nat) (h : ∀ j, j < n → M (a + j) = M' (a' + j)) :
    readMem M a n = readMem M' a' n := by
  unfold readMem
  apply List.map_congr_left
  intro j hj; exact h j (List.mem_range.mp hj)

theorem rm_eq_iff (M : Nat → Nat) (a n : Nat) (L : List Nat) (hl : L.length = n) :
    readMem M a n = L ↔ ∀ j, j < n → M (a + j) = L.getD j 0 := by
  constructor
  · intro h j hj; rw [← h, rm_getD M a n j hj]
  · intro h
    apply List.ext_getElem
    · simp [readMem, hl]
    · intro j h1 h2
      simp only [readMem, List.getElem_map, List.getElem_range]
      rw [h j (by simp [readMem] at h1; omega), List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
      rfl

/-- Byte j of a word read from memory of bytes. -/
theorem wordN_byte (f : Nat → Nat) (s : Nat) (hf : ∀ x, f x < 256) :
    ∀ (k j : Nat), j < k → wordN k f s / 256 ^ (k - 1 - j) % 256 = f (s + j) := by
  intro k
  induction k with
  | zero => intro j h; omega
  | succ k ih =>
    intro j hj
    rw [wordN_succ]
    by_cases hjk : j = k
    · subst hjk
      rw [show j + 1 - 1 - j = 0 by omega, Nat.pow_zero, Nat.div_one]
      have := hf (s + j); omega
    · rw [show k + 1 - 1 - j = (k - 1 - j) + 1 by omega, Nat.pow_succ', ← Nat.div_div_eq_div_mul,
        show (wordN k f s * 256 + f (s + k)) / 256 = wordN k f s by have := hf (s + k); omega]
      exact ih j (by omega)

/-- Storing a word read from bytes writes back the same bytes. -/
theorem mstore_word (M M' : Nat → Nat) (a s : Nat) (hM' : ∀ x, M' x < 256) (j : Nat) (hj : j < 32) :
    mstore M a (wordAt M' s) (a + j) = M' (s + j) := by
  unfold mstore
  rw [if_pos (by omega), wordAt_eq, show a + 31 - (a + j) = 32 - 1 - j by omega]
  exact wordN_byte M' s hM' 32 j hj

theorem mstore_out (M : Nat → Nat) (a v x : Nat) (h : x < a ∨ a + 32 ≤ x) : mstore M a v x = M x := by
  unfold mstore; rw [if_neg (by omega)]

theorem word_congr (M M' : Nat → Nat) (a a' : Nat) (h : ∀ j, j < 32 → M (a + j) = M' (a' + j)) :
    wordAt M a = wordAt M' a' := by
  rw [wordAt_eq, wordAt_eq]; exact wordN_shift 32 M M' a a' h

theorem word_lt (M : Nat → Nat) (hM : ∀ x, M x < 256) (a : Nat) : wordAt M a < 2 ^ 256 := by
  rw [wordAt_eq]
  have := wordN_lt 32 M a (fun i _ => hM _)
  simpa using this

/-! ## The inlined inverse as a subroutine -/

def dead7 (st : List Nat) : List Nat := st.tail ++ [st.headD 0]

theorem swap7_jump (E : Env) (pc ret : Nat) (st T : List Nat) (hl : st.length = 7) (mem : Nat → Nat)
    (rds : Nat) (h0 : E.code pc = 0x96) (h1 : E.code (pc + 1) = 0x56) (hj : E.jd ret = true) :
    Reach E (.run ⟨pc, st ++ ret :: T, mem, rds⟩) (.run ⟨ret, dead7 st ++ T, mem, rds⟩) := by
  match st, hl with
  | [a0, a1, a2, a3, a4, a5, a6], _ =>
    have e1 : step2 E (.run ⟨pc, [a0, a1, a2, a3, a4, a5, a6] ++ ret :: T, mem, rds⟩) =
        .run ⟨pc + 1, ret :: a1 :: a2 :: a3 :: a4 :: a5 :: a6 :: a0 :: T, mem, rds⟩ := by
      have := step2_evm1 E pc ([a0, a1, a2, a3, a4, a5, a6] ++ ret :: T) mem rds (.swap 7) 0x96 h0 (by decide)
        rfl rfl ⟨ret :: a1 :: a2 :: a3 :: a4 :: a5 :: a6 :: a0 :: T, mem⟩ rfl
      exact this
    have e2 := st_jump E (pc + 1) ret (a1 :: a2 :: a3 :: a4 :: a5 :: a6 :: a0 :: T) mem rds h1 hj
    exact reach_trans (reach_step e1) (reach_step e2)

/-- Code of the inverse subroutine: JUMPDEST, the inlined body, SWAP7 JUMP. -/
def invCode (zs : Nat) : List Nat := 0x5b :: ((assemble (inlZ zs)).map UInt8.toNat ++ [0x96, 0x56])

theorem inv_call (E : Env) (zs iv : Nat) (hz : 2040 ≤ zs) (hc : CodeAt E.code iv (invCode zs))
    (hp : ∀ op ∈ inlZ zs, Plain op ∧ evm1B op = true) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rowsZ zs n) = pk (y n 0) (y n 1) (y n 2) (y n 3))
    (ret : Nat) (hret : E.jd ret = true) (T : List Nat) (rds : Nat) :
    ∃ N dead, Reach E (.run ⟨iv, ret :: T, M, rds⟩) (.run ⟨ret, dead ++ T, N, rds⟩) ∧ Fixed M N ∧
      (∀ a, N a < 256) ∧ readMem N 0 128 = w1Bytes y (wordAt M 2072) := by
  obtain ⟨st, N, hl, hr, hf, hb, hw⟩ := inl_row zs hz E.cd M hM y hy hrow (ret :: T)
  refine ⟨N, dead7 st, ?_, hf, hb, ?_⟩
  · have c0 : E.code iv = 0x5b := codeAt_head _ _ _ _ hc
    have hc1 := codeAt_tail _ _ _ _ hc
    have cb : CodeAt E.code (iv + 1) ((assemble (inlZ zs)).map UInt8.toNat) := codeAt_left _ _ _ _ hc1
    have cs := codeAt_right _ _ _ _ hc1
    rw [List.length_map] at cs
    have s1 := reach_step (st_jumpdest E iv (ret :: T) M rds c0)
    have s2 := reach_seg E (inlZ zs) hp (iv + 1) (ret :: T) M rds (st ++ ret :: T) N cb hr
    have s3 := swap7_jump E (iv + 1 + (assemble (inlZ zs)).length) ret st T hl N rds
      (codeAt_head _ _ _ _ cs) (codeAt_head _ _ _ _ (codeAt_tail _ _ _ _ cs)) hret
    exact reach_trans s1 (reach_trans s2 s3)
  · rw [← hw]; unfold readMem; simp only [Nat.zero_add]

/-! ## A checked STATICCALL -/

/-- PUSH2 rn, PUSH2 ro, PUSH2 an, PUSH2 ao, PUSH2 slot, MLOAD, GAS, STATICCALL,
    ISZERO, RETURNDATASIZE, PUSH2 ex, XOR, OR, PUSH2 fail, JUMPI. -/
def callPre (rn ro an ao slot : Nat) : List Op := [.push 2 rn, .push 2 ro, .push 2 an, .push 2 ao, .push 2 slot, .mload]
def callPost (ex fail : Nat) : List Op := [.push 2 ex, .xor, .or, .push 2 fail]

def callCode (rn ro an ao slot ex fail : Nat) : List Nat :=
  (assemble (callPre rn ro an ao slot)).map UInt8.toNat ++ [0x5a, 0xfa, 0x15, 0x3d] ++
    (assemble (callPost ex fail)).map UInt8.toNat ++ [0x57]

theorem callCode_length (rn ro an ao slot ex fail : Nat) : (callCode rn ro an ao slot ex fail).length = 29 := by
  simp [callCode, callPre, callPost, assemble, enc, be_length]

theorem call_block (E : Env) (pc rn ro an ao slot ex fail : Nat) (hc : CodeAt E.code pc (callCode rn ro an ao slot ex fail))
    (hP : segOK (callPre rn ro an ao slot) = true) (hQ : segOK (callPost ex fail) = true)
    (S : List Nat) (M : Nat → Nat) (rds : Nat) (out : List Nat)
    (hcall : E.call (wordAt M slot) (readMem M ao an) = some out) (hl : out.length = ex) (hex : ex < 2 ^ 256) :
    Reach E (.run ⟨pc, S, M, rds⟩) (.run ⟨pc + 29, S, writeMem M ro (out.take rn), ex⟩) := by
  have l1 : (assemble (callPre rn ro an ao slot)).length = 16 := by simp [callPre, assemble, enc, be_length]
  have l2 : (assemble (callPost ex fail)).length = 8 := by simp [callPost, assemble, enc, be_length]
  unfold callCode at hc
  have cP := codeAt_left _ _ _ _ (codeAt_left _ _ _ _ (codeAt_left _ _ _ _ hc))
  have h2 := codeAt_right _ _ _ _ (codeAt_left _ _ _ _ (codeAt_left _ _ _ _ hc))
  have cQ := codeAt_right _ _ _ _ (codeAt_left _ _ _ _ hc)
  have c28 := codeAt_head _ _ _ _ (codeAt_right _ _ _ _ hc)
  simp only [List.length_append, List.length_map, l1, l2, List.length_cons, List.length_nil] at h2 cQ c28
  have c16 := codeAt_head _ _ _ _ h2
  have c17 := codeAt_head _ _ _ _ (codeAt_tail _ _ _ _ h2)
  have c18 := codeAt_head _ _ _ _ (codeAt_tail _ _ _ _ (codeAt_tail _ _ _ _ h2))
  have c19 := codeAt_head _ _ _ _ (codeAt_tail _ _ _ _ (codeAt_tail _ _ _ _ (codeAt_tail _ _ _ _ h2)))
  rw [show pc + 16 + 1 = pc + 17 by omega] at c17
  rw [show pc + 17 + 1 = pc + 18 by omega] at c18
  rw [show pc + 18 + 1 = pc + 19 by omega] at c19
  have s1 := reach_seg E _ (segOK_sound _ hP) pc S M rds (wordAt M slot :: ao :: an :: ro :: rn :: S) M cP rfl
  rw [l1] at s1
  have s2 := reach_step (st_gas E (pc + 16) (wordAt M slot :: ao :: an :: ro :: rn :: S) M rds c16)
  have s3 := reach_step (st_call E (pc + 16 + 1) E.gas (wordAt M slot) ao an ro rn S M rds c17 out hcall)
  have s4 := reach_step (st_iszero E (pc + 16 + 1 + 1) 1 S (writeMem M ro (out.take rn)) out.length c18)
  have s5 := reach_step (st_rdsize E (pc + 16 + 1 + 1 + 1) ((if 1 = 0 then 1 else 0) :: S) (writeMem M ro (out.take rn))
    out.length c19)
  rw [hl] at s3 s4 s5
  have hx : wxor ex ex = 0 := by unfold wxor; simp
  have s6 := reach_seg E _ (segOK_sound _ hQ) (pc + 16 + 1 + 1 + 1 + 1) (ex :: (if 1 = 0 then 1 else 0) :: S)
    (writeMem M ro (out.take rn)) ex (fail :: 0 :: S) (writeMem M ro (out.take rn)) (by
      rw [show pc + 16 + 1 + 1 + 1 + 1 = pc + (16 + 4) by omega]; exact cQ) (by
      show Result.running ⟨fail :: wor (wxor ex ex) (if 1 = 0 then 1 else 0) :: S, _⟩ = _
      rw [hx]; rfl)
  rw [l2] at s6
  have s7 := reach_step (st_jumpi_no E (pc + 16 + 1 + 1 + 1 + 1 + 8) fail S (writeMem M ro (out.take rn)) ex
    (by rw [show pc + 16 + 1 + 1 + 1 + 1 + 8 = pc + (16 + 4 + 8) by omega]; exact c28))
  rw [show pc + 16 + 1 + 1 + 1 + 1 + 8 + 1 = pc + 29 by omega] at s7
  exact reach_trans s1 (reach_trans s2 (reach_trans s3 (reach_trans s4 (reach_trans s5 (reach_trans s6 s7)))))

end MLDSA.KS.Q
