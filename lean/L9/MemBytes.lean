/- SPDX-License-Identifier: MIT
   L9: two facts about the frame model Evm3 used by the non-vacuity witnesses.
   * `reach3_ret_unique`: a run returns at most one output (step3 is a function and `.ret` is final).
   * `reach3_ret_bytes`: in a frame whose calls answer bytes and whose EXTCODECOPY reads bytes, memory
     holds bytes at every step, so a returned output is a list of bytes. -/
import MLDSA.KS.Evm3
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L9
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

theorem runN3_ret (E : Env3) (B : List Nat) (m : Nat) : ∀ n, runN3 E n (.ret B, m) = (.ret B, m)
  | 0 => rfl
  | n + 1 => runN3_ret E B m n

theorem reach3_ret_unique (E : Env3) (r : Res × Nat) (B B' : List Nat) (m m' : Nat)
    (h1 : Reach3 E r (.ret B, m)) (h2 : Reach3 E r (.ret B', m')) : B = B' := by
  obtain ⟨a, ha⟩ := h1
  obtain ⟨b, hb⟩ := h2
  rcases Nat.le_total a b with hab | hab
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le hab
    rw [runN3_add, ha, runN3_ret] at hb
    exact (Prod.mk.inj hb).1 |> fun h => by cases h; rfl
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le hab
    rw [runN3_add, hb, runN3_ret] at ha
    exact (Prod.mk.inj ha).1 |> fun h => by cases h; rfl

/-- Memory of bytes; a returned output of bytes. -/
def MemB : Res × Nat → Prop
  | (.run s, _) => ∀ a, s.mem a < 256
  | (.ret B, _) => ∀ v ∈ B, v < 256
  | _ => True

theorem writeMem_b (m : Nat → Nat) (d : Nat) (o : List Nat) (hm : ∀ a, m a < 256) (ho : ∀ v ∈ o, v < 256) :
    ∀ a, writeMem m d o a < 256 := by
  intro a
  unfold writeMem
  split
  · rename_i h
    have hl : a - d < o.length := by omega
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hl, Option.getD_some]
    exact ho _ (List.getElem_mem _)
  · exact hm a

theorem readMem_b (m : Nat → Nat) (a n : Nat) (hm : ∀ a, m a < 256) : ∀ v ∈ readMem m a n, v < 256 := by
  intro v hv
  unfold readMem at hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.1 hv
  exact hm _

theorem take_b (o : List Nat) (k : Nat) (ho : ∀ v ∈ o, v < 256) : ∀ v ∈ o.take k, v < 256 :=
  fun v hv => ho v (List.mem_of_mem_take hv)

theorem mstore_b (m : Nat → Nat) (off v : Nat) (hm : ∀ a, m a < 256) : ∀ a, mstore m off v a < 256 := by
  intro a
  unfold mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · exact hm a

theorem step_b (cd : Nat → UInt8) (st : List Nat) (mem : Nat → Nat) (op : Op) (s' : State)
    (hm : ∀ a, mem a < 256) (h : step cd (.running ⟨st, mem⟩) op = .running s') : ∀ a, s'.mem a < 256 := by
  cases op <;> simp only [step] at h <;> (repeat' split at h) <;> (try simp only [Result.running.injEq] at h) <;>
    (try subst h) <;> (try simp at h) <;> (try exact hm) <;> (try exact mstore_b _ _ _ hm)

/-- The calls of a frame answer bytes, and EXTCODECOPY reads bytes. -/
structure ByteEnv (E : Env3) : Prop where
  call : ∀ a I o, E.toEnv.call a I = some o → ∀ v ∈ o, v < 256
  extcode : ∀ a i, E.extcode a i < 256

theorem ctl_b (E : Env3) (hE : ByteEnv E) (s : St) (b : Nat) (hm : ∀ a, s.mem a < 256) :
    MemB (ctl E.toEnv s b, 0) := by
  unfold ctl
  repeat' split
  all_goals first
    | trivial
    | exact hm
    | exact readMem_b _ _ _ hm
    | exact writeMem_b _ _ _ hm (readMem_b _ _ _ hm)
    | skip
  rename_i heq
  exact writeMem_b _ _ _ hm (take_b _ _ (hE.call _ _ _ heq))

set_option hygiene false in
/-- Closes a case of `ext` (h : <case> = some r). -/
local macro "extfin" : tactic => `(tactic| (
  (try split at h) <;> (try simp only [Option.some.injEq] at h) <;> (try subst h) <;> (try simp at h) <;>
  first
    | exact hm
    | trivial
    | (split <;> first | exact hm | trivial)
    | exact writeMem_b _ _ _ hm (fun v hv => by
        obtain ⟨i, _, rfl⟩ := List.mem_map.1 hv; exact UInt8.toNat_lt _)
    | exact writeMem_b _ _ _ hm (fun v hv => by
        obtain ⟨i, _, rfl⟩ := List.mem_map.1 hv; exact hE.extcode _ _)))

theorem ext_b (E : Env3) (hE : ByteEnv E) (s : St) (m o : Nat) (r : Res × Nat) (hm : ∀ a, s.mem a < 256)
    (h : ext E s m o = some r) : MemB r := by
  unfold ext at h
  by_cases h0 : o = 0x59
  · rw [if_pos h0] at h; extfin
  rw [if_neg h0] at h
  by_cases h1 : o = 0x36
  · rw [if_pos h1] at h; extfin
  rw [if_neg h1] at h
  by_cases h2 : o = 0x30
  · rw [if_pos h2] at h; extfin
  rw [if_neg h2] at h
  by_cases h3 : o = 0x14
  · rw [if_pos h3] at h; extfin
  rw [if_neg h3] at h
  by_cases h4 : o = 0x10
  · rw [if_pos h4] at h; extfin
  rw [if_neg h4] at h
  by_cases h5 : o = 0x11
  · rw [if_pos h5] at h; extfin
  rw [if_neg h5] at h
  by_cases h6 : o = 0x19
  · rw [if_pos h6] at h; extfin
  rw [if_neg h6] at h
  by_cases h7 : o = 0x1a
  · rw [if_pos h7] at h; extfin
  rw [if_neg h7] at h
  by_cases h8 : o = 0x04
  · rw [if_pos h8] at h; extfin
  rw [if_neg h8] at h
  by_cases h9 : o = 0x37
  · rw [if_pos h9] at h; extfin
  rw [if_neg h9] at h
  by_cases h10 : o = 0x34
  · rw [if_pos h10] at h; extfin
  rw [if_neg h10] at h
  by_cases h11 : o = 0x12
  · rw [if_pos h11] at h; extfin
  rw [if_neg h11] at h
  by_cases h12 : o = 0x3f
  · rw [if_pos h12] at h; extfin
  rw [if_neg h12] at h
  by_cases h13 : o = 0x54
  · rw [if_pos h13] at h; extfin
  rw [if_neg h13] at h
  by_cases h14 : o = 0x3c
  · rw [if_pos h14] at h; extfin
  rw [if_neg h14] at h
  by_cases h15 : o = 0xe6
  · rw [if_pos h15] at h; extfin
  rw [if_neg h15] at h
  by_cases h16 : o = 0xe7
  · rw [if_pos h16] at h; extfin
  rw [if_neg h16] at h
  by_cases h17 : o = 0xe8
  · rw [if_pos h17] at h; extfin
  rw [if_neg h17] at h
  cases h

theorem step2_b (E : Env3) (hE : ByteEnv E) (s : St) (hm : ∀ a, s.mem a < 256) :
    MemB (step2 E.toEnv (.run s), 0) := by
  unfold step2
  simp only
  split
  · exact hm
  · split
    · exact ctl_b E hE s _ hm
    · split
      · exact readMem_b _ _ _ hm
      · trivial
    · split
      · rename_i s' h
        exact step_b _ _ _ _ _ hm h
      · trivial

theorem step3_b (E : Env3) (hE : ByteEnv E) (r : Res × Nat) (hr : MemB r) : MemB (step3 E r) := by
  obtain ⟨r, m⟩ := r
  cases r with
  | run s =>
    unfold step3
    simp only
    split
    · rename_i r h
      exact ext_b E hE s m _ r hr h
    · have := step2_b E hE s hr
      revert this
      generalize step2 E.toEnv (.run s) = x
      cases x <;> simp [MemB]
  | _ => exact hr

theorem runN3_b (E : Env3) (hE : ByteEnv E) : ∀ n (r : Res × Nat), MemB r → MemB (runN3 E n r)
  | 0, _, h => h
  | n + 1, r, h => runN3_b E hE n _ (step3_b E hE r h)

/-- **A returned output is a list of bytes** in a frame whose calls answer bytes. -/
theorem reach3_ret_bytes (E : Env3) (hE : ByteEnv E) (s : St) (m : Nat) (hm : ∀ a, s.mem a < 256)
    (B : List Nat) (m' : Nat) (h : Reach3 E (.run s, m) (.ret B, m')) : ∀ v ∈ B, v < 256 := by
  obtain ⟨n, hn⟩ := h
  have := runN3_b E hE n (.run s, m) hm
  rw [hn] at this
  exact this

end L9
