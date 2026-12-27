/- SPDX-License-Identifier: MIT
   Straight-line EVM bytecode: decoding, assembly and execution.

   The model covers the opcodes of the key-specific row programs. Code
   without JUMP or JUMPI executes its instructions in decoding order, so a
   decoded list is run left to right. Any other opcode, a stack underflow
   or a DUP deeper than the stack stops execution with `failed`. Gas, the
   1024-item stack limit and memory expansion costs are not modeled: the
   row programs use at most 13 stack items and 2,072 bytes of memory. -/
import MLDSA.KS.Arith

namespace MLDSA.KS.Evm
open MLDSA.KS

inductive Op where
  | push (w v : Nat)
  | dup (k : Nat)
  | swap (k : Nat)
  | add | mul | sub | and | or | xor | shl | shr | mod | mulmod | cdl | mload | mstore | pop | ret
  | other (b : Nat)
deriving DecidableEq, Repr

/-- Big-endian encoding on w bytes. -/
def be : Nat → Nat → List UInt8
  | 0, _ => []
  | w+1, v => be w (v / 256) ++ [UInt8.ofNat (v % 256)]

def big (l : List UInt8) : Nat := l.foldl (fun acc b => acc * 256 + b.toNat) 0

theorem u8 (n : Nat) : (UInt8.ofNat n).toNat = n % 256 := rfl

def enc : Op → List UInt8
  | .push w v => UInt8.ofNat (0x5f + w) :: be w v
  | .dup k => [UInt8.ofNat (0x7f + k)]
  | .swap k => [UInt8.ofNat (0x8f + k)]
  | .add => [0x01] | .mul => [0x02] | .sub => [0x03] | .mod => [0x06] | .mulmod => [0x09]
  | .and => [0x16] | .or => [0x17] | .xor => [0x18] | .shl => [0x1b] | .shr => [0x1c] | .cdl => [0x35]
  | .mload => [0x51] | .mstore => [0x52] | .pop => [0x50] | .ret => [0xf3]
  | .other b => [UInt8.ofNat b]

def assemble (prog : List Op) : List UInt8 := prog.flatMap enc

def decodeByte (o : Nat) : Op :=
  if 0x80 ≤ o ∧ o ≤ 0x8f then .dup (o - 0x7f)
  else if 0x90 ≤ o ∧ o ≤ 0x9f then .swap (o - 0x8f)
  else match o with
  | 0x01 => .add | 0x02 => .mul | 0x03 => .sub | 0x06 => .mod | 0x09 => .mulmod
  | 0x16 => .and | 0x17 => .or | 0x18 => .xor | 0x1b => .shl | 0x1c => .shr | 0x35 => .cdl
  | 0x51 => .mload | 0x52 => .mstore | 0x50 => .pop | 0xf3 => .ret
  | b => .other b

/-- Decoding with explicit fuel. Immediates past the end read as zero. -/
def decode : Nat → List UInt8 → List Op
  | 0, _ => []
  | _, [] => []
  | f+1, b :: rest =>
    let o := b.toNat
    if 0x5f ≤ o ∧ o ≤ 0x7f then
      let w := o - 0x5f
      .push w (big (rest.take w ++ List.replicate (w - (rest.take w).length) 0)) ::
        decode f (rest.drop w)
    else decodeByte o :: decode f rest

/-! Execution. -/

/-- 32-byte big-endian read. -/
def wordAt (f : Nat → Nat) (off : Nat) : Nat :=
  (List.range 32).foldl (fun acc i => acc * 256 + f (off + i)) 0

def cdword (cd : Nat → UInt8) (off : Nat) : Nat := wordAt (fun a => (cd a).toNat) off

def mstore (m : Nat → Nat) (off v : Nat) : Nat → Nat :=
  fun a => if off ≤ a ∧ a < off + 32 then (v / 256 ^ (off + 31 - a)) % 256 else m a

structure State where
  stack : List Nat
  mem : Nat → Nat

inductive Result where
  | running (s : State)
  | returned (out : List Nat)
  | failed

def step (cd : Nat → UInt8) : Result → Op → Result
  | .running s, op =>
    match op, s.stack with
    | .push _ v, st => .running ⟨v :: st, s.mem⟩
    | .dup k, st => if 1 ≤ k ∧ k ≤ 16 then
                      match st[k-1]? with
                      | some v => .running ⟨v :: st, s.mem⟩
                      | none => .failed
                    else .failed
    | .swap k, st => if 1 ≤ k ∧ k ≤ 16 then
                       match st, st[k]? with
                       | a :: rest, some b => .running ⟨b :: rest.set (k-1) a, s.mem⟩
                       | _, _ => .failed
                     else .failed
    | .pop, _ :: st => .running ⟨st, s.mem⟩
    | .add, a :: b :: st => .running ⟨wadd a b :: st, s.mem⟩
    | .mul, a :: b :: st => .running ⟨wmul a b :: st, s.mem⟩
    | .sub, a :: b :: st => .running ⟨wsub a b :: st, s.mem⟩
    | .and, a :: b :: st => .running ⟨wand a b :: st, s.mem⟩
    | .or, a :: b :: st => .running ⟨wor a b :: st, s.mem⟩
    | .xor, a :: b :: st => .running ⟨wxor a b :: st, s.mem⟩
    | .mulmod, a :: b :: n :: st => .running ⟨wmulmod a b n :: st, s.mem⟩
    | .mload, a :: st => .running ⟨wordAt s.mem a :: st, s.mem⟩
    | .shl, a :: b :: st => .running ⟨wshl a b :: st, s.mem⟩
    | .shr, a :: b :: st => .running ⟨wshr a b :: st, s.mem⟩
    | .mod, a :: b :: st => .running ⟨wmod a b :: st, s.mem⟩
    | .cdl, a :: st => .running ⟨cdword cd a :: st, s.mem⟩
    | .mstore, a :: b :: st => .running ⟨st, mstore s.mem a b⟩
    | .ret, a :: b :: _ => .returned ((List.range b).map fun i => s.mem (a + i))
    | _, _ => .failed
  | r, _ => r

def run (cd : Nat → UInt8) (prog : List Op) (r : Result) : Result := prog.foldl (step cd) r

/-- Execute deployed code on zero memory and an empty stack. -/
def exec (code : List UInt8) (cd : Nat → UInt8) : Result :=
  run cd (decode code.length code) (.running ⟨[], fun _ => 0⟩)

/-! Decoding inverts assembly. -/

theorem be_length (w v : Nat) : (be w v).length = w := by
  induction w generalizing v with
  | zero => rfl
  | succ w ih => simp [be, ih]

theorem big_append (l : List UInt8) (b : UInt8) : big (l ++ [b]) = big l * 256 + b.toNat := by
  simp [big, List.foldl_append]

theorem big_be (w v : Nat) : big (be w v) = v % 256 ^ w := by
  induction w generalizing v with
  | zero => simp [be, big, Nat.mod_one]
  | succ w ih =>
    rw [be, big_append, ih, u8, Nat.pow_succ, Nat.mul_comm (256^w) 256, Nat.mod_mul]
    omega

/-- Opcode bytes of non-push instructions do not start a PUSH. -/
def Plain : Op → Prop
  | .push w v => w ≤ 32 ∧ v < 256 ^ w
  | .dup k => 1 ≤ k ∧ k ≤ 16
  | .swap k => 1 ≤ k ∧ k ≤ 16
  | .other b => b < 256 ∧ ¬ (0x5f ≤ b ∧ b ≤ 0x7f) ∧ decodeByte b = .other b
  | _ => True

private theorem decode_plain (op : Op) (hop : Plain op) (h : ∀ w v, op ≠ .push w v)
    (f : Nat) (rest : List UInt8) :
    decode (f+1) (enc op ++ rest) = op :: decode f rest := by
  cases op with
  | push w v => exact absurd rfl (h w v)
  | dup k =>
    obtain ⟨h1, h2⟩ := hop
    have hk : (UInt8.ofNat (0x7f + k)).toNat = 0x7f + k := by
      rw [u8]; exact Nat.mod_eq_of_lt (by omega)
    simp only [enc, List.cons_append, List.nil_append, decode, hk]
    rw [if_neg (by omega)]
    rw [decodeByte, if_pos (show 0x80 ≤ 0x7f + k ∧ 0x7f + k ≤ 0x8f by omega),
      show 0x7f + k - 0x7f = k by omega]
    all_goals omega
  | swap k =>
    obtain ⟨h1, h2⟩ := hop
    have hk : (UInt8.ofNat (0x8f + k)).toNat = 0x8f + k := by
      rw [u8]; exact Nat.mod_eq_of_lt (by omega)
    simp only [enc, List.cons_append, List.nil_append, decode, hk]
    rw [if_neg (by omega)]
    rw [decodeByte, if_neg (show ¬(0x80 ≤ 0x8f + k ∧ 0x8f + k ≤ 0x8f) by omega),
      if_pos (show 0x90 ≤ 0x8f + k ∧ 0x8f + k ≤ 0x9f by omega), show 0x8f + k - 0x8f = k by omega]
    all_goals omega
  | other b =>
    obtain ⟨h1, h2, h3⟩ := hop
    have hb : (UInt8.ofNat b).toNat = b := by rw [u8]; exact Nat.mod_eq_of_lt h1
    simp only [enc, List.cons_append, List.nil_append, decode, hb, if_neg h2, h3]
  | add => simp [enc, decode, decodeByte]
  | mul => simp [enc, decode, decodeByte]
  | sub => simp [enc, decode, decodeByte]
  | and => simp [enc, decode, decodeByte]
  | or => simp [enc, decode, decodeByte]
  | pop => simp [enc, decode, decodeByte]
  | mload => simp [enc, decode, decodeByte]
  | mulmod => simp [enc, decode, decodeByte]
  | xor => simp [enc, decode, decodeByte]
  | shl => simp [enc, decode, decodeByte]
  | shr => simp [enc, decode, decodeByte]
  | mod => simp [enc, decode, decodeByte]
  | cdl => simp [enc, decode, decodeByte]
  | mstore => simp [enc, decode, decodeByte]
  | ret => simp [enc, decode, decodeByte]

theorem decode_append (prog : List Op) (rest : List UInt8) (f : Nat)
    (hp : ∀ op ∈ prog, Plain op) (hf : prog.length ≤ f) :
    ∃ g, decode f (assemble prog ++ rest) = prog ++ decode g rest := by
  induction prog generalizing f with
  | nil => exact ⟨f, rfl⟩
  | cons op prog ih =>
    obtain ⟨f, rfl⟩ : ∃ g, f = g + 1 := ⟨f - 1, by simp at hf; omega⟩
    have hop := hp op (by simp)
    have hp' : ∀ o ∈ prog, Plain o := fun o ho => hp o (by simp [ho])
    have hf' : prog.length ≤ f := by simp at hf; omega
    simp only [assemble, List.flatMap_cons, List.append_assoc] at ih ⊢
    by_cases hpush : ∃ w v, op = .push w v
    · obtain ⟨w, v, rfl⟩ := hpush
      obtain ⟨hw, hv⟩ := hop
      have hb : (UInt8.ofNat (0x5f + w)).toNat = 0x5f + w := by
        rw [u8]; exact Nat.mod_eq_of_lt (by omega)
      have hl := be_length w v
      obtain ⟨g, hg⟩ := ih f hp' hf'
      refine ⟨g, ?_⟩
      simp only [enc, List.cons_append, decode, hb]
      rw [if_pos (by omega)]
      simp only [Nat.add_sub_cancel_left, List.take_left' hl, List.drop_left' hl, hl, Nat.sub_self,
        List.replicate_zero, List.append_nil, big_be, Nat.mod_eq_of_lt hv, hg, List.cons_append]
    · have hne : ∀ w v, op ≠ .push w v := fun w v e => hpush ⟨w, v, e⟩
      obtain ⟨g, hg⟩ := ih f hp' hf'
      refine ⟨g, ?_⟩
      rw [decode_plain op hop hne f _, hg]; rfl

theorem run_append (cd : Nat → UInt8) (a b : List Op) (r : Result) :
    run cd (a ++ b) r = run cd b (run cd a r) := List.foldl_append

theorem run_returned (cd : Nat → UInt8) (p : List Op) (out : List Nat) :
    run cd p (.returned out) = .returned out := by
  induction p with
  | nil => rfl
  | cons op p ih => exact ih

theorem assemble_length (prog : List Op) : prog.length ≤ (assemble prog).length := by
  induction prog with
  | nil => simp [assemble]
  | cons op prog ih =>
    simp only [assemble, List.flatMap_cons, List.length_append, List.length_cons] at *
    have : 1 ≤ (enc op).length := by cases op <;> simp [enc]
    omega

/-- Bytes after the program, such as the key directory, are never executed. -/
theorem exec_assemble (prog : List Op) (rest : List UInt8) (cd : Nat → UInt8) (out : List Nat)
    (hp : ∀ op ∈ prog, Plain op)
    (hr : run cd prog (.running ⟨[], fun _ => 0⟩) = .returned out) :
    exec (assemble prog ++ rest) cd = .returned out := by
  unfold exec
  obtain ⟨g, hg⟩ := decode_append prog rest (assemble prog ++ rest).length hp
    (by rw [List.length_append]; have := assemble_length prog; omega)
  rw [hg, run_append, hr, run_returned]

end MLDSA.KS.Evm
