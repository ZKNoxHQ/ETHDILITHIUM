/- SPDX-License-Identifier: MIT
   L19c: a runtime image with immutables, and the bytes of the init codes of the kernels.

   `immOut len N ws vals`: the image of `len` bytes held big-endian in N, with the 32-byte words starting at the
   positions of `ws` (the operands of the PUSH32 instructions of the immutables) set to the values `vals` (the
   second component of a window is the index of its value). `immOutE`: the same with terms (the output of the
   symbolic machine); `ev_immOutE` evaluates it.

   `stubN n`: the 10-byte initializer `PUSH2 n DUP1 PUSH1 10 PUSH0 CODECOPY PUSH0 RETURN` that the constructors
   write in front of each kernel image (`_createKernel65`: `or(0x61000080600a5f395ff3, shl(56, size))`);
   `kinit n N`: that stub followed by the n bytes of N, as one number of n + 10 bytes; `crCode_kinit`: the code that
   it returns is the image. -/
import L19c.SymSound
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (E Val ev getB segN nthB)

/-- p lies in the word starting at q. -/
def inWin (p q : Nat) : Bool := decide (q ≤ p) && decide (p < q + 32)

/-- The window of p, if any. -/
def winOf (ws : List (Nat × Nat)) (p : Nat) : Option (Nat × Nat) := ws.find? fun w => inWin p w.1

/-- The runtime image with its immutables. -/
def immOut (len N : Nat) (ws : List (Nat × Nat)) (vals : List Nat) : List Nat :=
  (List.range len).map fun p =>
    match winOf ws p with
    | some w => vals.getD w.2 0 / 256 ^ (31 - (p - w.1)) % 256
    | none => getB len N p

/-- Byte k of the word of a term. -/
def termByte (e : E) (k : Nat) : E :=
  match e with
  | .lit v => .lit (v / 256 ^ (31 - k) % 256)
  | e => .byte k e

/-- The runtime image with its immutables, as terms. -/
def immOutE (len N : Nat) (ws : List (Nat × Nat)) (ts : List E) : List E :=
  (List.range len).map fun p =>
    match winOf ws p with
    | some w => termByte (ts.getD w.2 (.lit 0)) (p - w.1)
    | none => .lit (getB len N p)

theorem ev_termByte (V : Val) (e : E) (k : Nat) : ev V (termByte e k) = ev V e / 256 ^ (31 - k) % 256 := by
  unfold termByte
  split <;> rfl

theorem ev_immOutE (V : Val) (len N : Nat) (ws : List (Nat × Nat)) (ts : List E) :
    (immOutE len N ws ts).map (ev V) = immOut len N ws (ts.map (ev V)) := by
  unfold immOutE immOut
  rw [List.map_map]
  apply List.map_congr_left
  intro p _
  simp only [Function.comp]
  split
  · next w _ =>
    rw [ev_termByte]
    congr 2
    rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_map]
    cases ts[w.2]? <;> rfl
  · rfl

theorem immOut_length (len N : Nat) (ws : List (Nat × Nat)) (vals : List Nat) : (immOut len N ws vals).length = len := by
  simp [immOut]

theorem immOut_bytes (len N : Nat) (ws : List (Nat × Nat)) (vals : List Nat) : ∀ v ∈ immOut len N ws vals, v < 256 := by
  intro v hv
  unfold immOut at hv
  obtain ⟨p, _, rfl⟩ := List.mem_map.1 hv
  split
  · exact Nat.mod_lt _ (by decide)
  · exact Nat.mod_lt _ (by decide)

theorem immOut_getD (len N : Nat) (ws : List (Nat × Nat)) (vals : List Nat) (p : Nat) (hp : p < len) :
    (immOut len N ws vals).getD p 0 =
      match winOf ws p with
      | some w => vals.getD w.2 0 / 256 ^ (31 - (p - w.1)) % 256
      | none => getB len N p := by
  unfold immOut
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]
  rfl

theorem immOut_getD_past (len N : Nat) (ws : List (Nat × Nat)) (vals : List Nat) (p : Nat) (hp : len ≤ p) :
    (immOut len N ws vals).getD p 0 = 0 := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [immOut_length]; exact hp)]
  rfl

/-! The kernels' init codes. -/

/-- The 10-byte initializer of a kernel of n bytes. -/
def stubN (n : Nat) : Nat := (0x61 * 2 ^ 16 + n) * 2 ^ 56 + 0x80600a5f395ff3

/-- The init code of a kernel: the stub, then the n bytes of N. -/
def kinit (n N : Nat) : Nat := stubN n * 2 ^ (8 * n) + N

theorem crCode_kinit (n N : Nat) (hN : N < 2 ^ (8 * n)) : crCode (n + 10, kinit n N) = (n, N) := by
  unfold crCode kinit
  simp only [Nat.add_sub_cancel]
  rw [Nat.mul_comm, Nat.mul_add_mod, Nat.mod_eq_of_lt hN]

/-- n bytes of a big-endian number below 2^(8n), byte by byte. -/
theorem bytesOf_getD (n v i : Nat) (hi : i < n) : (bytesOf n v).getD i 0 = v / 256 ^ (n - 1 - i) % 256 := by
  unfold bytesOf
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
  show v / 2 ^ (8 * (n - 1 - i)) % 256 = _
  rw [Nat.pow_mul]

theorem bytesOf_length (n v : Nat) : (bytesOf n v).length = n := by simp [bytesOf]

theorem bytesOf_bytes (n v : Nat) : ∀ b ∈ bytesOf n v, b < 256 := by
  intro b hb
  unfold bytesOf at hb
  obtain ⟨i, _, rfl⟩ := List.mem_map.1 hb
  exact Nat.mod_lt _ (by decide)

end L19c
