/- SPDX-License-Identifier: MIT
   Two frames that differ only by their code: the instructions, one side at a time.

   The verifiers with a hint contain the host code of the proved verifiers at other positions and with
   another arrangement of the stack. `H4/Sim.lean` checks that two codes run in step. This file gives
   what one instruction does, in the form that the check uses: a class for every opcode (`kind`), the
   value that a pure instruction pushes (`pv`), the memory after a writing instruction (`mv`).

   same_*: these do not depend on the code of the frame. -/
import MLDSA.KS.Evm4
import H4.Exec
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- A frame with another code and other contracts behind STATICCALL. Every jump is allowed: the frame
    is only used to state what the old code does. -/
def withCode (E : Env3) (code : Nat → Nat) (call : Nat → List Nat → Option (List Nat)) : Env3 :=
  { E with toEnv := { E.toEnv with code := code, jd := fun _ => true, call := call } }

/-- The fields that an instruction reads are the same in the two frames. -/
structure Same (E0 E : Env3) : Prop where
  cd : E0.toEnv.cd = E.toEnv.cd
  gas : E0.toEnv.gas = E.toEnv.gas
  cdsize : E0.cdsize = E.cdsize
  self : E0.self = E.self
  callvalue : E0.callvalue = E.callvalue
  sload : E0.sload = E.sload
  codehash : E0.codehash = E.codehash
  extcode : E0.extcode = E.extcode

theorem same_withCode (E : Env3) (code : Nat → Nat) (call : Nat → List Nat → Option (List Nat)) :
    Same (withCode E code call) E := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

/-- The value pushed by the pure instruction o on the arguments l. -/
def pv (E : Env3) (o : Nat) (l : List Nat) (mem : Nat → Nat) (rds : Nat) : Nat :=
  match l with
  | [] => if o = 0x36 then E.cdsize else if o = 0x30 then E.self else if o = 0x34 then E.callvalue
      else if o = 0x5a then E.toEnv.gas else rds
  | [a] => if o = 0x19 then 2^256 - 1 - a else if o = 0x15 then (if a = 0 then 1 else 0)
      else if o = 0x35 then cdword E.toEnv.cd a else if o = 0x54 then E.sload a
      else if o = 0x3f then E.codehash a else wordAt mem a
  | [a, b] => if o = 0x01 then wadd a b else if o = 0x02 then wmul a b else if o = 0x03 then wsub a b
      else if o = 0x16 then wand a b else if o = 0x17 then wor a b else if o = 0x18 then wxor a b
      else if o = 0x1b then wshl a b else if o = 0x1c then wshr a b else if o = 0x06 then wmod a b
      else if o = 0x14 then (if a = b then 1 else 0) else if o = 0x10 then (if a < b then 1 else 0)
      else if o = 0x11 then (if b < a then 1 else 0)
      else if o = 0x1a then (if a < 32 then b / 256 ^ (31 - a) % 256 else 0)
      else if o = 0x04 then (if b = 0 then 0 else a / b) else wslt a b
  | [a, b, n] => wmulmod a b n
  | _ => 0

/-- The pure instructions with the number of their arguments. -/
def pures : List (Nat × Nat) :=
  [(0x36, 0), (0x30, 0), (0x34, 0), (0x5a, 0), (0x3d, 0),
   (0x19, 1), (0x15, 1), (0x35, 1), (0x54, 1), (0x3f, 1), (0x51, 1),
   (0x01, 2), (0x02, 2), (0x03, 2), (0x16, 2), (0x17, 2), (0x18, 2), (0x1b, 2), (0x1c, 2), (0x06, 2),
   (0x14, 2), (0x10, 2), (0x11, 2), (0x1a, 2), (0x04, 2), (0x12, 2), (0x09, 3)]

theorem pv_same {E0 E : Env3} (S : Same E0 E) (o : Nat) (l : List Nat) (mem : Nat → Nat) (rds : Nat) :
    pv E0 o l mem rds = pv E o l mem rds := by
  unfold pv
  rw [S.cd, S.gas, S.cdsize, S.self, S.callvalue, S.sload, S.codehash]

/-- What a pure instruction reads of the memory: MLOAD only. -/
theorem pv_mem (E : Env3) (o : Nat) (l : List Nat) (m0 m1 : Nat → Nat) (rds : Nat)
    (h : o = 0x51 → ∀ a, l = [a] → wordAt m1 a = wordAt m0 a) (hp : (o, l.length) ∈ pures) :
    pv E o l m1 rds = pv E o l m0 rds := by
  match l with
  | [] | [_, _] | [_, _, _] | _ :: _ :: _ :: _ :: _ => rfl
  | [a] =>
    simp only [pures, List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false, List.length_cons, List.length_nil] at hp
    have hp' : o = 0x19 ∨ o = 0x15 ∨ o = 0x35 ∨ o = 0x54 ∨ o = 0x3f ∨ o = 0x51 := by omega
    rcases hp' with rfl | rfl | rfl | rfl | rfl | rfl
    all_goals first | rfl | exact h rfl a rfl

theorem len1 (l : List Nat) (h : l.length = 1) : ∃ a, l = [a] := by
  match l, h with
  | [a], _ => exact ⟨a, rfl⟩

theorem len2 (l : List Nat) (h : l.length = 2) : ∃ a b, l = [a, b] := by
  match l, h with
  | [a, b], _ => exact ⟨a, b, rfl⟩

theorem len3 (l : List Nat) (h : l.length = 3) : ∃ a b c, l = [a, b, c] := by
  match l, h with
  | [a, b, c], _ => exact ⟨a, b, c, rfl⟩

/-- A pure instruction. -/
theorem step_pure (E : Env3) (pc o n : Nat) (h : E.toEnv.code pc = o) (hp : (o, n) ∈ pures) (l T : List Nat)
    (hl : l.length = n) (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, l ++ T, mem, rds⟩, m), buf) =
      ((.run ⟨pc + 1, pv E o l mem rds :: T, mem, rds⟩, m'), buf) := by
  simp only [pures, List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at hp
  rcases hp with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ |
    ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ |
    ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ |
    ⟨rfl, rfl⟩
  iterate 5
    obtain rfl := List.length_eq_zero_iff.mp hl
    exact ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩
  iterate 6
    obtain ⟨a, rfl⟩ := len1 l hl
    exact ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩
  iterate 15
    obtain ⟨a, b, rfl⟩ := len2 l hl
    exact ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩
  obtain ⟨a, b, c, rfl⟩ := len3 l hl
  exact ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩

/-! The instructions that write the memory. -/

/-- The writing instructions with the number of their arguments. -/
def writes : List (Nat × Nat) := [(0x52, 2), (0x53, 2), (0x5e, 3), (0x37, 3), (0x3c, 4), (0x3e, 3)]

/-- The bytes that a writing instruction puts at its destination; none when it fails. -/
def wv (E : Env3) (o : Nat) (l : List Nat) (mem : Nat → Nat) (buf : List Nat) : Option (List Nat) :=
  match l with
  | [_, v] => if o = 0x53 then some [v % 256] else some ((List.range 32).map fun i => (v / 256 ^ (31 - i)) % 256)
  | [_, s, n] => if o = 0x5e then some (readMem mem s n)
      else if o = 0x37 then some ((List.range n).map fun i => (E.toEnv.cd (s + i)).toNat)
      else if s + n ≤ buf.length then some ((buf.drop s).take n) else none
  | [a, _, s, n] => some ((List.range n).map fun i => E.extcode a (s + i))
  | _ => none

theorem pv_rds (E : Env3) (o : Nat) (l : List Nat) (m : Nat → Nat) (r0 r1 : Nat) (h : o ≠ 0x3d)
    (hp : (o, l.length) ∈ pures) : pv E o l m r1 = pv E o l m r0 := by
  match l with
  | [_] | [_, _] | [_, _, _] | _ :: _ :: _ :: _ :: _ => rfl
  | [] =>
    simp only [pures, List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false, List.length_nil] at hp
    have hp' : o = 0x36 ∨ o = 0x30 ∨ o = 0x34 ∨ o = 0x5a := by omega
    rcases hp' with rfl | rfl | rfl | rfl <;> rfl

theorem wv_buf (E : Env3) (o : Nat) (l : List Nat) (m : Nat → Nat) (b0 b1 : List Nat) (h : o ≠ 0x3e)
    (hp : (o, l.length) ∈ writes) : wv E o l m b1 = wv E o l m b0 := by
  match l with
  | [] | [_] | [_, _] | [_, _, _, _] | _ :: _ :: _ :: _ :: _ :: _ => rfl
  | [d, s, n] =>
    simp only [writes, List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false, List.length_cons, List.length_nil] at hp
    have hp' : o = 0x5e ∨ o = 0x37 := by omega
    rcases hp' with rfl | rfl <;> rfl

/-- The destination of a writing instruction. -/
def wa (l : List Nat) : Nat := match l with
  | [_, d, _, _] => d
  | d :: _ => d
  | _ => 0

/-- The length written. -/
def wn (o : Nat) (l : List Nat) : Nat := match l with
  | [_, _] => if o = 0x53 then 1 else 32
  | [_, _, n] => n
  | [_, _, _, n] => n
  | _ => 0

theorem mstore_write (mem : Nat → Nat) (a v : Nat) :
    mstore mem a v = writeMem mem a ((List.range 32).map fun i => (v / 256 ^ (31 - i)) % 256) := by
  funext x
  simp only [mstore, writeMem, List.length_map, List.length_range]
  by_cases h : a ≤ x ∧ x < a + 32
  · rw [if_pos h, if_pos h, List.getD_eq_getElem?_getD, List.getElem?_map,
      List.getElem?_range (show x - a < 32 by omega)]
    show _ = v / 256 ^ (31 - (x - a)) % 256
    rw [show a + 31 - x = 31 - (x - a) by omega]
  · rw [if_neg h, if_neg h]

theorem wv_length (E : Env3) (o : Nat) (l : List Nat) (mem : Nat → Nat) (buf w : List Nat)
    (h : wv E o l mem buf = some w) (hp : (o, l.length) ∈ writes) : w.length = wn o l := by
  simp only [writes, List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at hp
  match l with
  | [] | [_] | _ :: _ :: _ :: _ :: _ :: _ => simp [wv] at h
  | [a, v] =>
    simp only [wv] at h
    simp only [wn]
    split at h <;> cases h <;> simp [*]
  | [d, s, n] =>
    simp only [wv] at h
    simp only [wn]
    split at h
    · cases h; simp [readMem]
    · split at h
      · cases h; simp
      · split at h
        · cases h; rw [List.length_take, List.length_drop]; omega
        · cases h
  | [a, d, s, n] => simp only [wv] at h; cases h; simp [wn]

theorem wv_same {E0 E : Env3} (S : Same E0 E) (o : Nat) (l : List Nat) (mem : Nat → Nat) (buf : List Nat) :
    wv E0 o l mem buf = wv E o l mem buf := by
  unfold wv
  rw [S.cd, S.extcode]

/-- What a writing instruction reads of the memory: MCOPY only. -/
theorem wv_mem (E : Env3) (o : Nat) (l : List Nat) (m0 m1 : Nat → Nat) (buf : List Nat)
    (h : o = 0x5e → ∀ d s n, l = [d, s, n] → readMem m1 s n = readMem m0 s n) :
    wv E o l m1 buf = wv E o l m0 buf := by
  match l with
  | [] | [_] | [_, _] | [_, _, _, _] | _ :: _ :: _ :: _ :: _ :: _ => rfl
  | [d, s, n] =>
    by_cases e : o = 0x5e
    · simp only [wv, e, if_true, h e d s n rfl]
    · simp only [wv, e, if_false]

/-- A writing instruction. -/
theorem step_write (E : Env3) (pc o n : Nat) (h : E.toEnv.code pc = o) (hp : (o, n) ∈ writes) (l T : List Nat)
    (hl : l.length = n) (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    match wv E o l mem buf with
    | some w => ∃ m', step4 E ((.run ⟨pc, l ++ T, mem, rds⟩, m), buf) =
        ((.run ⟨pc + 1, T, writeMem mem (wa l) w, rds⟩, m'), buf)
    | none => (step4 E ((.run ⟨pc, l ++ T, mem, rds⟩, m), buf)).1.1 = .fail := by
  simp only [writes, List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at hp
  rcases hp with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
  · obtain ⟨a, b, rfl⟩ := len2 l hl
    refine ⟨grow m a 32, ?_⟩
    show _ = ((Res.run ⟨pc + 1, T, writeMem mem a _, rds⟩, _), buf)
    rw [← mstore_write]
    simp only [step4, step3, rdNext, step2, h]; rfl
  · obtain ⟨a, b, rfl⟩ := len2 l hl
    refine ⟨grow m a 1, ?_⟩
    simp only [step4, h]; rfl
  · obtain ⟨a, b, c, rfl⟩ := len3 l hl
    exact ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩
  · obtain ⟨a, b, c, rfl⟩ := len3 l hl
    exact ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩
  · obtain ⟨a, b, c, d, rfl⟩ : ∃ a b c d, l = [a, b, c, d] := by
      match l, hl with
      | [a, b, c, d], _ => exact ⟨a, b, c, d, rfl⟩
    exact ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩
  · obtain ⟨a, b, c, rfl⟩ := len3 l hl
    simp only [wv]
    rw [if_neg (by decide), if_neg (by decide)]
    by_cases hb : b + c ≤ buf.length
    · rw [if_pos hb]
      refine ⟨grow m a c, ?_⟩
      simp only [step4, h, if_true, List.cons_append, List.nil_append, if_pos hb]; rfl
    · rw [if_neg hb]
      simp only [step4, h, if_true, List.cons_append, List.nil_append, if_neg hb]

/-! The instructions that move the stack. -/

theorem step_push (E : Env3) (pc o w : Nat) (h : E.toEnv.code pc = o) (ho : o = 0x5f + w) (hw : w ≤ 32) (T : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, T, mem, rds⟩, m), buf) =
      ((.run ⟨pc + 1 + w, wordN w E.toEnv.code (pc + 1) :: T, mem, rds⟩, m'), buf) := by
  have e : ∀ x, E.toEnv.code pc ≠ x ∨ (0x5f ≤ x ∧ x ≤ 0x7f) := by intro x; omega
  have n1 : E.toEnv.code pc ≠ 0x3e := by omega
  have n2 : E.toEnv.code pc ≠ 0xfa := by omega
  have n3 : E.toEnv.code pc ≠ 0x53 := by omega
  rw [step4_plain E _ m buf n1 n2 n3]
  have ex : ext E ⟨pc, T, mem, rds⟩ m (E.toEnv.code pc) = none := by
    unfold ext
    repeat rw [if_neg (by omega)]
  refine ⟨msizeAfter (E.toEnv.code pc) T m, ?_⟩
  simp only [step3, ex, step2]
  rw [if_pos (by omega), show E.toEnv.code pc - 0x5f = w by omega]

theorem ext_ge (E : Env3) (s : St) (m o : Nat) (h : 0x80 ≤ o) (h2 : o ≤ 0x9f) : ext E s m o = none := by
  unfold ext
  repeat rw [if_neg (by omega)]

theorem step_dup (E : Env3) (pc k : Nat) (h : E.toEnv.code pc = 0x80 + k) (hk : k < 16) (T : List Nat) (a : Nat)
    (ha : T[k]? = some a) (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, T, mem, rds⟩, m), buf) = ((.run ⟨pc + 1, a :: T, mem, rds⟩, m'), buf) := by
  have n1 : E.toEnv.code pc ≠ 0x3e := by omega
  have n2 : E.toEnv.code pc ≠ 0xfa := by omega
  have n3 : E.toEnv.code pc ≠ 0x53 := by omega
  rw [step4_plain E _ m buf n1 n2 n3]
  refine ⟨msizeAfter (E.toEnv.code pc) T m, ?_⟩
  simp only [step3, ext_ge E _ m _ (show 0x80 ≤ E.toEnv.code pc by omega) (by omega), step2]
  rw [if_neg (by omega), h]
  have e : decodeByte (0x80 + k) = .dup (k + 1) := by
    unfold decodeByte
    rw [if_pos (show 0x80 ≤ 0x80 + k ∧ 0x80 + k ≤ 0x8f by omega), show 0x80 + k - 0x7f = k + 1 by omega]
  simp only [e, step]
  rw [if_pos (by omega), Nat.add_sub_cancel, ha]

theorem step_swap (E : Env3) (pc k : Nat) (h : E.toEnv.code pc = 0x90 + k) (hk : k < 16) (a : Nat) (T : List Nat) (b : Nat)
    (hb : T[k]? = some b) (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, a :: T, mem, rds⟩, m), buf) =
      ((.run ⟨pc + 1, b :: T.set k a, mem, rds⟩, m'), buf) := by
  have n1 : E.toEnv.code pc ≠ 0x3e := by omega
  have n2 : E.toEnv.code pc ≠ 0xfa := by omega
  have n3 : E.toEnv.code pc ≠ 0x53 := by omega
  rw [step4_plain E _ m buf n1 n2 n3]
  refine ⟨msizeAfter (E.toEnv.code pc) (a :: T) m, ?_⟩
  simp only [step3, ext_ge E _ m _ (show 0x80 ≤ E.toEnv.code pc by omega) (by omega), step2]
  rw [if_neg (by omega), h]
  have e : decodeByte (0x90 + k) = .swap (k + 1) := by
    unfold decodeByte
    rw [if_neg (show ¬(0x80 ≤ 0x90 + k ∧ 0x90 + k ≤ 0x8f) by omega),
      if_pos (show 0x90 ≤ 0x90 + k ∧ 0x90 + k ≤ 0x9f by omega), show 0x90 + k - 0x8f = k + 1 by omega]
  simp only [e, step]
  rw [if_pos (by omega), List.getElem?_cons_succ, hb]
  rfl

theorem step_pop (E : Env3) (pc : Nat) (h : E.toEnv.code pc = 0x50) (a : Nat) (T : List Nat) (mem : Nat → Nat)
    (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, a :: T, mem, rds⟩, m), buf) = ((.run ⟨pc + 1, T, mem, rds⟩, m'), buf) :=
  ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩

theorem step_jd (E : Env3) (pc : Nat) (h : E.toEnv.code pc = 0x5b) (T : List Nat) (mem : Nat → Nat)
    (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, T, mem, rds⟩, m), buf) = ((.run ⟨pc + 1, T, mem, rds⟩, m'), buf) :=
  ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩

theorem step4_ctl (E : Env3) (s s' : St) (o m : Nat) (buf : List Nat) (h : E.toEnv.code s.pc = o)
    (ho : o = 0x56 ∨ o = 0x57) (e : ctl E.toEnv s o = .run s') :
    ∃ m', step4 E ((.run s, m), buf) = ((.run s', m'), buf) := by
  refine ⟨msizeAfter o s.stack m, ?_⟩
  have h2 : step2 E.toEnv (.run s) = .run s' := by
    rw [← e]
    simp only [step2, h]
    rcases ho with rfl | rfl <;> rfl
  have h3 : ext E s m o = none := by rcases ho with rfl | rfl <;> rfl
  rw [step4_plain E s m buf (by rw [h]; omega) (by rw [h]; omega) (by rw [h]; omega)]
  simp only [step3, h, h3, h2]

theorem step_jump (E : Env3) (pc : Nat) (h : E.toEnv.code pc = 0x56) (d : Nat) (hd : E.toEnv.jd d = true) (T : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, d :: T, mem, rds⟩, m), buf) = ((.run ⟨d, T, mem, rds⟩, m'), buf) := by
  apply step4_ctl E _ _ 0x56 m buf h (Or.inl rfl)
  show (if E.toEnv.jd d = true then Res.run ⟨d, T, mem, rds⟩ else .fail) = _
  rw [if_pos hd]

theorem step_jumpi (E : Env3) (pc : Nat) (h : E.toEnv.code pc = 0x57) (d c : Nat) (hd : E.toEnv.jd d = true)
    (T : List Nat) (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, d :: c :: T, mem, rds⟩, m), buf) =
      ((.run ⟨if c = 0 then pc + 1 else d, T, mem, rds⟩, m'), buf) := by
  apply step4_ctl E _ _ 0x57 m buf h (Or.inr rfl)
  show (if c = 0 then Res.run ⟨pc + 1, T, mem, rds⟩ else if E.toEnv.jd d = true then Res.run ⟨d, T, mem, rds⟩
    else .fail) = _
  rw [if_pos hd]
  split <;> rfl

theorem step_jumpi0 (E : Env3) (pc : Nat) (h : E.toEnv.code pc = 0x57) (d : Nat)
    (T : List Nat) (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, d :: 0 :: T, mem, rds⟩, m), buf) = ((.run ⟨pc + 1, T, mem, rds⟩, m'), buf) :=
  step4_ctl E _ _ 0x57 m buf h (Or.inr rfl) rfl

theorem step_ret (E : Env3) (pc : Nat) (h : E.toEnv.code pc = 0xf3) (a n : Nat) (T : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, a :: n :: T, mem, rds⟩, m), buf) = ((.ret (readMem mem a n), m'), buf) :=
  ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩

theorem step_rev (E : Env3) (pc : Nat) (h : E.toEnv.code pc = 0xfd) (a n : Nat) (T : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, a :: n :: T, mem, rds⟩, m), buf) = ((.rev (readMem mem a n), m'), buf) :=
  ⟨_, by simp only [step4, step3, rdNext, step2, h]; rfl⟩

theorem step_call (E : Env3) (pc : Nat) (h : E.toEnv.code pc = 0xfa) (g a ao an ro rn : Nat) (T : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: T, mem, rds⟩, m), buf) =
      match E.toEnv.call a (readMem mem ao an) with
      | some out => ((.run ⟨pc + 1, 1 :: T, writeMem mem ro (out.take rn), out.length⟩, m'), out)
      | none => ((.run ⟨pc + 1, 0 :: T, mem, 0⟩, m'), []) := by
  have h2 : step2 E.toEnv (.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: T, mem, rds⟩) =
      match E.toEnv.call a (readMem mem ao an) with
      | some out => .run ⟨pc + 1, 1 :: T, writeMem mem ro (out.take rn), out.length⟩
      | none => .run ⟨pc + 1, 0 :: T, mem, 0⟩ := by
    simp only [step2, h]; rfl
  refine ⟨grow (grow m ao an) ro rn, ?_⟩
  have h3 : step4 E ((.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: T, mem, rds⟩, m), buf) =
      ((step2 E.toEnv (.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: T, mem, rds⟩), grow (grow m ao an) ro rn),
        (E.toEnv.call a (readMem mem ao an)).getD []) := by
    simp only [step4, step3, rdNext, h]; rfl
  rw [h3, h2]
  cases E.toEnv.call a (readMem mem ao an) <;> rfl

/-- The opcodes on which this model fails, whatever the stack: a run of the old code that is known not
    to fail does not meet them. -/
theorem step_bad (E : Env3) (pc o : Nat) (h : E.toEnv.code pc = o) (ho : o = 0xfe ∨ o = 0x3b ∨ o = 0x00) (T : List Nat)
    (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    (step4 E ((.run ⟨pc, T, mem, rds⟩, m), buf)).1.1 = .fail := by
  rcases ho with rfl | rfl | rfl <;> simp only [step4, step3, rdNext, step2, h] <;> rfl

/-! The stack instructions of EIP-8024. -/

theorem step_dupn (E : Env3) (pc x : Nat) (h : E.toEnv.code pc = 0xe6) (hx : E.toEnv.code (pc + 1) = x) (ok : singleOK x)
    (T : List Nat) (a : Nat) (ha : T[decodeSingle x - 1]? = some a) (hp : 0 < decodeSingle x)
    (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, T, mem, rds⟩, m), buf) = ((.run ⟨pc + 2, a :: T, mem, rds⟩, m'), buf) := by
  have hl : decodeSingle x - 1 < T.length := by
    rcases Nat.lt_or_ge (decodeSingle x - 1) T.length with h1 | h1
    · exact h1
    · rw [List.getElem?_eq_none h1] at ha; cases ha
  refine ⟨m, ?_⟩
  simp only [step4, step3, rdNext, h, ext, hx]
  show ((if singleOK x ∧ decodeSingle x ≤ T.length then
    Res.run ⟨pc + 2, T.getD (decodeSingle x - 1) 0 :: T, mem, rds⟩ else .fail, m), buf) = _
  rw [if_pos ⟨ok, by omega⟩, List.getD_eq_getElem?_getD, ha]
  rfl

theorem step_swapn (E : Env3) (pc x : Nat) (h : E.toEnv.code pc = 0xe7) (hx : E.toEnv.code (pc + 1) = x) (ok : singleOK x)
    (T : List Nat) (hl : decodeSingle x + 1 ≤ T.length)
    (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, T, mem, rds⟩, m), buf) =
      ((.run ⟨pc + 2, swapAt T 0 (decodeSingle x), mem, rds⟩, m'), buf) := by
  refine ⟨m, ?_⟩
  simp only [step4, step3, rdNext, h, ext, hx]
  show ((if singleOK x ∧ decodeSingle x + 1 ≤ T.length then
    Res.run ⟨pc + 2, swapAt T 0 (decodeSingle x), mem, rds⟩ else .fail, m), buf) = _
  rw [if_pos ⟨ok, hl⟩]

theorem step_exch (E : Env3) (pc x : Nat) (h : E.toEnv.code pc = 0xe8) (hx : E.toEnv.code (pc + 1) = x) (ok : pairOK x)
    (T : List Nat) (hl : (decodePair x).2 + 1 ≤ T.length)
    (mem : Nat → Nat) (rds m : Nat) (buf : List Nat) :
    ∃ m', step4 E ((.run ⟨pc, T, mem, rds⟩, m), buf) =
      ((.run ⟨pc + 2, swapAt T (decodePair x).1 (decodePair x).2, mem, rds⟩, m'), buf) := by
  refine ⟨m, ?_⟩
  simp only [step4, step3, rdNext, h, ext, hx]
  show ((if pairOK x ∧ (decodePair x).2 + 1 ≤ T.length then
    Res.run ⟨pc + 2, swapAt T (decodePair x).1 (decodePair x).2, mem, rds⟩ else .fail, m), buf) = _
  rw [if_pos ⟨ok, hl⟩]

end MLDSA.KS.H4.Sim
