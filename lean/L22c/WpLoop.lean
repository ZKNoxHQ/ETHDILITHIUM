/- SPDX-License-Identifier: MIT
   L22c: the loop of `writePhaseHint44` (32 iterations of `wp_iter`, entry 21654 and exit to 4241) and
   `wpRun : ECode E → WpRun E`: the 192 bytes written are `rowBytes r bits` (emitLE of packN 6 of the UseHint
   values), memory changes only in [out + 32 + 192 i, + 218). -/
import L22c.WpIter
import L22c.Spec
import L21d.PWp
import L21d.Loop
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f L21d

/-- The 256 UseHint values of a row. -/
def L256 (r : Nat → Nat) (bits : Nat → Bool) : List Nat :=
  (List.range 256).map fun k => hintNoble .l44 (r k) (bits k)

theorem packN_append (w : Nat) (l1 l2 : List Nat) :
    packN w (l1 ++ l2) = packN w l1 + 2 ^ (w * l1.length) * packN w l2 := by
  induction l1 with
  | nil => simp [packN]
  | cons x xs ih =>
    unfold packN at *
    have e : 2 ^ (w * (xs.length + 1)) = 2 ^ w * 2 ^ (w * xs.length) := by
      rw [Nat.mul_succ, Nat.pow_add, Nat.mul_comm]
    rw [List.cons_append, List.foldr_cons, List.foldr_cons, ih, List.length_cons, e, Nat.mul_add, Nat.mul_assoc,
      Nat.add_assoc]

theorem packN_lt (w : Nat) (l : List Nat) : packN w l < 2 ^ (w * l.length) := by
  induction l with
  | nil => simp [packN]
  | cons x xs ih =>
    unfold packN at *
    rw [List.foldr_cons, List.length_cons, Nat.mul_add, Nat.mul_one, Nat.pow_add]
    have h1 : x % 2 ^ w < 2 ^ w := Nat.mod_lt _ (Nat.pow_pos (by decide))
    have h2 : 2 ^ w * (xs.foldr (fun a rest => a % 2 ^ w + 2 ^ w * rest) 0) + 2 ^ w ≤ 2 ^ w * 2 ^ (w * xs.length) := by
      rw [← Nat.mul_succ]; exact Nat.mul_le_mul_left _ ih
    rw [Nat.mul_comm (2 ^ (w * xs.length))]; omega

/-- Byte `6g + j` of the packed row is byte j of the packed window g. -/
theorem byte_window (l1 l2 l3 : List Nat) (g j : Nat) (h1 : l1.length = 8 * g) (h2 : l2.length = 8) (hj : j < 6) :
    packN 6 (l1 ++ (l2 ++ l3)) / 2 ^ (8 * (6 * g + j)) % 256 = packN 6 l2 / 2 ^ (8 * j) % 256 := by
  rw [packN_append, packN_append, h1, h2]
  have hA := packN_lt 6 l1
  rw [h1] at hA
  rw [show 8 * (6 * g + j) = 6 * (8 * g) + 8 * j by omega, Nat.pow_add, ← Nat.div_div_eq_div_mul,
    Nat.add_mul_div_left _ _ (Nat.pow_pos (by decide)), Nat.div_eq_of_lt hA, Nat.zero_add]
  rw [show 6 * 8 = 8 * j + 8 * (5 - j) + 8 by omega, Nat.pow_add, Nat.pow_add, Nat.mul_assoc, Nat.mul_assoc,
    Nat.add_mul_div_left _ _ (Nat.pow_pos (by decide))]
  rw [show (256 : Nat) = 2 ^ 8 from rfl, Nat.mul_comm (2 ^ (8 * (5 - j))), Nat.mul_assoc, Nat.add_mul_mod_self_left]

theorem L256_split (r : Nat → Nat) (bits : Nat → Bool) (g : Nat) (hg : g < 32) :
    L256 r bits = (L256 r bits).take (8 * g) ++
      (((List.range 8).map fun m => hintNoble .l44 (r (8 * g + m)) (bits (8 * g + m))) ++
        (L256 r bits).drop (8 * g + 8)) := by
  have hl : (L256 r bits).length = 256 := by unfold L256; simp
  have hw : ((L256 r bits).drop (8 * g)).take 8 =
      (List.range 8).map fun m => hintNoble .l44 (r (8 * g + m)) (bits (8 * g + m)) := by
    apply List.ext_getElem
    · simp [hl]; omega
    · intro n h1 h2
      simp only [List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
      unfold L256; simp only [List.getElem_map, List.getElem_range]
  have hd : (L256 r bits).drop (8 * g + 8) = ((L256 r bits).drop (8 * g)).drop 8 := by
    rw [List.drop_drop]
  rw [← hw, hd, List.take_append_drop, List.take_append_drop]


theorem hw8_window (r : Nat → Nat) (hmw g : Nat) :
    hw8 r (8 * g) (hmw / 2 ^ (8 * g)) =
      (List.range 8).map fun m => hintNoble .l44 (r (8 * g + m)) (hmw.testBit (8 * g + m)) := by
  unfold hw8
  apply List.map_congr_left
  intro m _
  rw [Nat.testBit_div_two_pow, Nat.add_comm m]

theorem wp_loop (E : Env3) (C : ECode E) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmw row base : Nat) (r : Nat → Nat)
    (hin : ∀ k, k < 256 → r k < q ∧ L21c.PhaseLane (L21c.lane (wordAt mem (row + 32 + 32 * (k / 4))) (k % 4)) (r k))
    (hrow : row + 2080 < 2 ^ 32) (hbase : base + 224 < 2 ^ 32) (hd : base + 224 ≤ row + 32 ∨ row + 32 + 2048 ≤ base) :
    ∀ g, g ≤ 32 → ∃ mg, Run E ⟨21686, base :: hmw :: (row + 32) :: (row + 0x820) :: 4241 :: S, mem, rds⟩ buf
      ⟨21686, (base + 6 * g) :: (hmw / 2 ^ (8 * g)) :: (row + 32 + 64 * g) :: (row + 0x820) :: 4241 :: S, mg, rds⟩ buf ∧
      (∀ a, (a < base ∨ base + 218 ≤ a) → mg a = mem a) ∧
      (∀ t, t < 6 * g → mg (base + t) = packN 6 (L256 r (fun k => hmw.testBit k)) / 2 ^ (8 * t) % 256) := by
  intro g
  induction g with
  | zero =>
    intro _
    refine ⟨mem, ?_, fun _ _ => rfl, fun t ht => absurd ht (by omega)⟩
    simp only [Nat.mul_zero, Nat.add_zero, Nat.pow_zero, Nat.div_one]
    exact L21d.run_refl E _ buf
  | succ g ih =>
    intro hg
    obtain ⟨mg, hr, hf, hb⟩ := ih (by omega)
    have hagree : ∀ y, row + 32 ≤ y → y + 32 ≤ row + 32 + 2048 → wordAt mg y = wordAt mem y :=
      fun y h1 h2 => L21d.wordAt_ext mg mem y (fun x hx1 hx2 => hf x (by omega))
    have hin' : ∀ i, i < 4 → r (8 * g + i) < q ∧ L21c.PhaseLane (ln (wordAt mg (row + 32 + 64 * g)) i) (r (8 * g + i)) ∧
        r (8 * g + 4 + i) < q ∧ L21c.PhaseLane (ln (wordAt mg (row + 32 + 64 * g + 32)) i) (r (8 * g + 4 + i)) := by
      intro i hi
      have h1 := hin (8 * g + i) (by omega)
      have h2 := hin (8 * g + 4 + i) (by omega)
      rw [show row + 32 + 32 * ((8 * g + i) / 4) = row + 32 + 64 * g by omega, show (8 * g + i) % 4 = i by omega] at h1
      rw [show row + 32 + 32 * ((8 * g + 4 + i) / 4) = row + 32 + 64 * g + 32 by omega,
        show (8 * g + 4 + i) % 4 = i by omega] at h2
      rw [hagree _ (by omega) (by omega), hagree _ (by omega) (by omega)]
      exact ⟨h1.1, h1.2, h2.1, h2.2⟩
    obtain ⟨m', hr', hf', hb'⟩ := wp_iter E C (base + 6 * g) (hmw / 2 ^ (8 * g)) (row + 32 + 64 * g) (row + 0x820) 4241 S
      mg rds buf r (8 * g) (by omega) (by omega) hin'
    refine ⟨m', ?_, ?_, ?_⟩
    · have e1 : wadd (base + 6 * g) 6 = base + 6 * (g + 1) := by rw [wadd_s _ _ (by omega)]; omega
      have e2 : wshr 8 (hmw / 2 ^ (8 * g)) = hmw / 2 ^ (8 * (g + 1)) := by
        unfold wshr; rw [if_pos (by decide), Nat.div_div_eq_div_mul, ← Nat.pow_add, Nat.mul_succ]
      have e3 : wadd (row + 32 + 64 * g) 64 = row + 32 + 64 * (g + 1) := by rw [wadd_s _ _ (by omega)]; omega
      rw [e1, e2, e3] at hr'
      exact run_trans hr hr'
    · intro a ha
      rw [hf' a (by omega), hf a ha]
    · intro t ht
      by_cases ht' : t < 6 * g
      · rw [hf' (base + t) (by omega), hb t ht']
      · have h := hb' (t - 6 * g) (by omega)
        rw [show base + 6 * g + (t - 6 * g) = base + t by omega, hw8_window] at h
        have ht2 : 8 * t = 8 * (6 * g + (t - 6 * g)) := by omega
        rw [h, L256_split r (fun k => hmw.testBit k) g (by omega), ht2,
          byte_window _ _ _ g (t - 6 * g) (by simp [L256]; omega) (by simp) (by omega)]


/-- **`writePhaseHint44` from the bytecode**: the `WpRun` interface of `L22c.Spec` holds for every
    environment carrying the ZKNOX_ethdilithium runtime. -/
theorem wpRun (E : Env3) (C : ECode E) : WpRun E := by
  intro S mem rds buf hmw row out i r hlen hin hrow0 hrow hi hout hdisj
  have hb : wsub (wordAt mem row) 64 = 0 := by rw [hlen]; decide
  have entry := wpEntry E C hmw row out i 4241 S mem rds buf hb
  have e1 : wadd (wadd (wmul i 192) out) 32 = out + 32 + 192 * i := by
    unfold wmul; rw [Nat.mod_eq_of_lt (show i * 192 < W by unfold W; omega), wadd_s (i * 192) out (by omega),
      wadd_s (i * 192 + out) 32 (by omega)]; omega
  have e2 : wadd row 32 = row + 32 := wadd_s _ _ (by omega)
  have e3 : wadd row 0x820 = row + 0x820 := wadd_s _ _ (by omega)
  rw [e1, e2, e3] at entry
  have hd : out + 32 + 192 * i + 224 ≤ row + 32 ∨ row + 32 + 2048 ≤ out + 32 + 192 * i := hdisj
  obtain ⟨m32, hr32, hf32, hb32⟩ := wp_loop E C S mem rds buf hmw row (out + 32 + 192 * i) r hin (by omega)
    (by omega) hd 32 (Nat.le_refl _)
  have hx := wpX E C (out + 32 + 192 * i + 6 * 32) (hmw / 2 ^ (8 * 32)) (row + 32 + 64 * 32) (row + 0x820) 4241 S m32
    rds buf (by rw [if_neg (by omega)])
  have hj := run_jump E 21698 4241 S m32 rds buf (C.byte 21698 86 (by decide +kernel)) (C.jd 4241 (by decide))
  refine ⟨m32, run_trans entry (run_trans hr32 (run_trans hx hj)), ?_, ?_⟩
  · unfold readMem rowBytes emitLE
    rw [List.map_map]
    apply List.map_congr_left
    intro t ht
    have ht' := List.mem_range.1 ht
    rw [hb32 t (by omega)]
    simp only [Function.comp, UInt8.toNat_ofNat', Nat.shiftRight_eq_div_pow]
    rfl
  · intro x _ hx
    exact hf32 x (hx _ (List.mem_singleton_self _))

end L22c
