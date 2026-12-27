/- SPDX-License-Identifier: MIT
   L6b: the reject side of the model `Wire.lean`: which wire keys `Wire.decode` refuses.

   * `decode_level`: an empty key, or a key whose level bits are 0, is refused (`.badKey`).
   * `decode_mode`: a key of a level whose mode is above 1 is refused (`.badKey`).
   * `decode_explicit_length`: a key with the header of an explicit key (mode 0, full mask) of level p
     that the model decodes has the length of an explicit key of that level. -/
import MLDSA.WireKey

namespace MLDSA.Wire
open MLDSA

theorem take_len {n : Nat} {bs x r : Bytes} (h : take n bs = .ok (x, r)) : bs.length = n + r.length := by
  unfold take at h
  split at h
  · injection h with h
    obtain ⟨_, h2⟩ := Prod.mk.inj h
    rw [← h2, List.length_drop]; omega
  · cases h

theorem andThen_ok {α β : Type} {x : Except Fault (α × Bytes)} {f : α → Bytes → Except Fault β} {v : β}
    (h : andThen x f = .ok v) : ∃ a r, x = .ok (a, r) ∧ f a r = .ok v := by
  unfold andThen at h
  split at h
  · cases h
  · exact ⟨_, _, rfl, h⟩

theorem poly23_len {bs r : Bytes} {x : List Nat} (h : poly23 bs = .ok (x, r)) : bs.length = 736 + r.length := by
  unfold poly23 at h
  obtain ⟨c, r', h1, h2⟩ := andThen_ok h
  injection h2 with h2
  obtain ⟨_, h3⟩ := Prod.mk.inj h2
  rw [take_len h1, h3]

theorem many_len {α : Type} (parse : Nat → Parser α) (w : Nat) :
    ∀ (n f : Nat) (bs : Bytes) (xs : List α) (r : Bytes),
      (∀ g bs' x r', f ≤ g → g < f + n → parse g bs' = .ok (x, r') → bs'.length = w + r'.length) →
      many parse f n bs = .ok (xs, r) → bs.length = w * n + r.length := by
  intro n
  induction n with
  | zero =>
    intro f bs xs r _ h
    simp only [many] at h
    injection h with h
    obtain ⟨_, h2⟩ := Prod.mk.inj h
    rw [h2]; simp
  | succ n ih =>
    intro f bs xs r hp h
    simp only [many] at h
    obtain ⟨x, r1, h1, h2⟩ := andThen_ok h
    obtain ⟨xs', r2, h3, h4⟩ := andThen_ok h2
    injection h4 with h4
    obtain ⟨_, h5⟩ := Prod.mk.inj h4
    have e1 := hp f bs x r1 (Nat.le_refl _) (by omega) h1
    have e2 := ih (f + 1) r1 xs' r2 (fun g bs' x r' hg1 hg2 hg => hp g bs' x r' (by omega) (by omega) hg) h3
    rw [e1, e2, h5, Nat.mul_succ]; omega

/-- The model refuses an empty key and a key whose level bits are 0. -/
theorem decode_level (H : Xof) (wire : Bytes) (hl : ∀ b, wire.head? = some b → b.toNat / 64 = 0) :
    decode H wire = .error .badKey := by
  unfold decode header
  cases wire with
  | nil => rfl
  | cons b rest =>
    have h := hl b rfl
    unfold andThen take
    simp only [List.length_cons, show 1 ≤ rest.length + 1 by omega, if_true, List.take_succ_cons, List.take_zero,
      List.drop_succ_cons, List.drop_zero, List.getD_cons_zero, h, levelOf]

/-- The model refuses a key of a level whose mode (bits 0 to 5) is above 1. -/
theorem decode_mode (H : Xof) (b : UInt8) (rest : Bytes) (hl : levelOf (b.toNat / 64) ≠ none)
    (hm : b.toNat % 64 > 1) : decode H (b :: rest) = .error .badKey := by
  unfold decode header
  unfold andThen take
  simp only [List.length_cons, show 1 ≤ rest.length + 1 by omega, if_true, List.take_succ_cons, List.take_zero,
    List.drop_succ_cons, List.drop_zero, List.getD_cons_zero]
  cases hp : levelOf (b.toNat / 64) with
  | none => exact absurd hp hl
  | some p => simp only [hm, if_true]

/-- The bytes of an explicit wire key of level p: header, tr, t1 and Â in 23-bit fields. -/
def explicitLen (p : Level) : Nat := 1 + (p.k * p.l + 7) / 8 + 64 + 736 * p.k + 736 * (p.k * p.l)

/-- A key that starts with the header of an explicit key and that the model decodes has the length of
    an explicit key. -/
theorem decode_explicit_length (H : Xof) (p : Level) (wire : Bytes)
    (hh : wire.take (1 + (p.k * p.l + 7) / 8) = headerBytes p false (2 ^ (p.k * p.l) - 1))
    (v : Level × Key) (hd : decode H wire = .ok v) : wire.length = explicitLen p := by
  have hlen : (headerBytes p false (2 ^ (p.k * p.l) - 1)).length = 1 + (p.k * p.l + 7) / 8 := by
    unfold headerBytes; rw [List.length_append, emitBE_length]; rfl
  have hw : wire = headerBytes p false (2 ^ (p.k * p.l) - 1) ++ wire.drop (1 + (p.k * p.l + 7) / 8) := by
    rw [← hh, List.take_append_drop]
  have hwl : wire.length = 1 + (p.k * p.l + 7) / 8 + (wire.drop (1 + (p.k * p.l + 7) / 8)).length := by
    rw [List.length_drop]
    have := congrArg List.length hh
    rw [List.length_take, hlen] at this
    omega
  generalize hr : wire.drop (1 + (p.k * p.l + 7) / 8) = rest at hw hwl
  unfold decode at hd
  rw [hw, header_bytes _ _ _ _ (by have := Nat.one_le_two_pow (n := p.k * p.l); omega)] at hd
  simp only [andThen] at hd
  unfold seed at hd
  rw [if_pos rfl] at hd
  simp only [andThen] at hd
  obtain ⟨tr, r1, h1, h2⟩ := andThen_ok hd
  obtain ⟨t, r2, h3, h4⟩ := andThen_ok h2
  obtain ⟨a, r3, h5, h6⟩ := andThen_ok h4
  have e1 := take_len h1
  have e2 := many_len _ 736 p.k 0 r1 t r2 (fun g bs' x r' _ _ hg => by
    simp only [Bool.false_eq_true, if_false] at hg; exact poly23_len hg) h3
  have e3 := many_len _ 736 (p.k * p.l) 0 r2 a r3 (fun g bs' x r' _ hg2 hg => by
    unfold polyA at hg
    rw [if_pos (by have := full_bit (p.k * p.l) g (by omega); simpa using this)] at hg
    exact poly23_len hg) h5
  split at h6
  · rename_i h0
    rw [hwl, e1, e2, e3, h0]
    unfold explicitLen
    omega
  · cases h6

end MLDSA.Wire
