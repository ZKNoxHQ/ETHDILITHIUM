/- SPDX-License-Identifier: MIT
   L6f: facts for mode-1 keys with a full mask (all of Â explicit): the loop over A of the explicit path
   (`a_loop`, its memory `polysMem`) as words, bytes and frame (`polysMem_props`), and the length of a mode-1
   key with a full mask that the model decodes (`decode_m1full_length`). -/
import L6f.T1
import L6c.Mixed
import MLDSA.KS.Wire.RejModel

set_option autoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 200000
set_option linter.unusedSimpArgs false

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L6c

theorem polysMem_props (cd : Nat → UInt8) : ∀ (m d p : Nat) (mem : Nat → Nat), (∀ x, mem x < 256) →
    (∀ x, polysMem cd mem d p m x < 256) ∧
    (∀ x, (x < d ∨ d + 1056 * m ≤ x) → polysMem cd mem d p m x = mem x) ∧
    (∀ j, j < m → WordsAt (polysMem cd mem d p m) (d + 1056 * j) (polyWords cd (p + 736 * j))) := by
  intro m
  induction m with
  | zero => intro d p mem hm; exact ⟨hm, fun _ _ => rfl, fun j hj => absurd hj (Nat.not_lt_zero j)⟩
  | succ m ih =>
    intro d p mem hm
    obtain ⟨B, F, W⟩ := ih (d + 1056) (p + 736) (wordsMem mem d (polyWords cd p)) (wordsMem_lt _ _ _ hm)
    refine ⟨B, fun x hx => ?_, fun j hj => ?_⟩
    · show polysMem cd (wordsMem mem d (polyWords cd p)) (d + 1056) (p + 736) m x = mem x
      rw [F x (by omega)]
      exact wordsMem_out _ _ _ _ (by rw [polyWords_length]; omega)
    · cases j with
      | zero =>
        simp only [Nat.mul_zero, Nat.add_zero]
        intro i hi
        rw [polyWords_length] at hi
        show wordAt (polysMem cd (wordsMem mem d (polyWords cd p)) (d + 1056) (p + 736) m) (d + 32 * i) = _
        rw [L6e.wordAt_frame (wordsMem mem d (polyWords cd p)) _ _ (fun y h1 h2 => F y (by omega))]
        exact wordsMem_at _ _ _ _ (by rw [polyWords_length]; exact hi) (polyWords_lt _ _)
      | succ j =>
        have := W j (by omega)
        rw [show d + 1056 + 1056 * j = d + 1056 * (j + 1) by omega,
          show p + 736 + 736 * j = p + 736 * (j + 1) by omega] at this
        exact this

theorem polyT1_len {bs r : Bytes} {x : List Nat} (h : Wire.polyT1 bs = .ok (x, r)) : bs.length = 320 + r.length := by
  unfold Wire.polyT1 at h
  obtain ⟨c, r', h1, h2⟩ := Wire.andThen_ok h
  injection h2 with h2
  obtain ⟨_, h3⟩ := Prod.mk.inj h2
  rw [Wire.take_len h1, h3]

/-- The bytes of a mode-1 wire key with a full mask: header, tr, t1 in 10-bit form and Â in 23-bit fields. -/
def m1FullLen (p : Level) : Nat := 1 + (p.k * p.l + 7) / 8 + 64 + 320 * p.k + 736 * (p.k * p.l)

theorem decode_m1full_length (H : Xof) (p : Level) (wire : Bytes)
    (hh : wire.take (1 + (p.k * p.l + 7) / 8) = Wire.headerBytes p true (2 ^ (p.k * p.l) - 1))
    (v : Level × Key) (hd : Wire.decode H wire = .ok v) : wire.length = m1FullLen p := by
  have hlen : (Wire.headerBytes p true (2 ^ (p.k * p.l) - 1)).length = 1 + (p.k * p.l + 7) / 8 := by
    unfold Wire.headerBytes; rw [List.length_append, Wire.emitBE_length]; rfl
  have hw : wire = Wire.headerBytes p true (2 ^ (p.k * p.l) - 1) ++ wire.drop (1 + (p.k * p.l + 7) / 8) := by
    rw [← hh, List.take_append_drop]
  have hwl : wire.length = 1 + (p.k * p.l + 7) / 8 + (wire.drop (1 + (p.k * p.l + 7) / 8)).length := by
    rw [List.length_drop]
    have := congrArg List.length hh
    rw [List.length_take, hlen] at this
    omega
  generalize hr : wire.drop (1 + (p.k * p.l + 7) / 8) = rest at hw hwl
  unfold Wire.decode at hd
  rw [hw, Wire.header_bytes _ _ _ _ (by have := Nat.one_le_two_pow (n := p.k * p.l); omega)] at hd
  simp only [Wire.andThen] at hd
  unfold Wire.seed at hd
  rw [if_pos rfl] at hd
  simp only [Wire.andThen] at hd
  obtain ⟨tr, r1, h1, h2⟩ := Wire.andThen_ok hd
  obtain ⟨t, r2, h3, h4⟩ := Wire.andThen_ok h2
  obtain ⟨a, r3, h5, h6⟩ := Wire.andThen_ok h4
  have e1 := Wire.take_len h1
  have e2 := Wire.many_len _ 320 p.k 0 r1 t r2 (fun g bs' x r' _ _ hg => by
    simp only [if_true] at hg; exact polyT1_len hg) h3
  have e3 := Wire.many_len _ 736 (p.k * p.l) 0 r2 a r3 (fun g bs' x r' _ hg2 hg => by
    unfold Wire.polyA at hg
    rw [if_pos (by have := Wire.full_bit (p.k * p.l) g (by omega); simpa using this)] at hg
    exact Wire.poly23_len hg) h5
  split at h6
  · rename_i h0
    rw [hwl, e1, e2, e3, h0]
    unfold m1FullLen
    omega
  · cases h6

end L6f
