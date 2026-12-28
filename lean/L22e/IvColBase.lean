/- SPDX-License-Identifier: MIT
   L22e: words modulo 2^256 as integer expressions (`Wd`), the column inputs of the second loop of
   `nttInvPhaseTailTb` as MLDSA.Phase streams, and the lane theorem of a column word: every lane of the word
   `factored o (pack (lifted streams)) mod 2^256` is a phase of the residue of Phase's exact inverse weights on the
   unlifted operands. -/
import L22e.IvDig
import L22e.IvLane
import MLDSA.KS.Inv.ColBase
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv
open L21d.K (lane PhaseLane)

/-- `n` is the word of the integer A. -/
def Wd (n : Nat) (A : Int) : Prop := (n : Int) = A % 2 ^ 256

theorem wd_add (a b : Nat) (A B : Int) (ha : Wd a A) (hb : Wd b B) : Wd (wadd a b) (A + B) :=
  cast_wadd a b A B ha hb
theorem wd_sub (a b : Nat) (A B : Int) (ha : Wd a A) (hb : Wd b B) : Wd (wsub a b) (A - B) :=
  cast_wsub a b A B ha hb
theorem wd_mul (c b : Nat) (B : Int) (hb : Wd b B) : Wd (wmul c b) (c * B) := cast_wmul c b B hb

/-- Integer value of a word of four lanes. -/
def P4I (f : Nat → Nat) : Int := (f 0 : Int) + 2 ^ 64 * (f 1 : Int) + 2 ^ 128 * (f 2 : Int) + 2 ^ 192 * (f 3 : Int)

theorem wd_P4 (f : Nat → Nat) (h : L4 f) : Wd (P4 f) (P4I f) := by
  have h0 := h 0 (by decide); have h1 := h 1 (by decide); have h2 := h 2 (by decide); have h3 := h 3 (by decide)
  unfold Wd P4 P4I pk
  generalize f 0 = a at *; generalize f 1 = b at *; generalize f 2 = c at *; generalize f 3 = d at *
  omega

theorem wd_congr (n : Nat) (A B : Int) (h : Wd n A) (e : A = B) : Wd n B := e ▸ h

theorem wd_val (n : Nat) (A : Int) (h : Wd n A) : n = (A % 2 ^ 256).toNat := by
  unfold Wd at h; omega

theorem wd_lt (n : Nat) (A : Int) (h : Wd n A) : n < 2 ^ 256 := by
  unfold Wd at h
  have := Int.emod_lt_of_pos A (show (0 : Int) < 2 ^ 256 by decide)
  omega

/-- Lane l of the eight column words: block j ↦ value. -/
def colOct (v : Nat → Nat → Nat) (l : Nat) : Phase.Octet := fun jj => (v jj.val l : Int)

/-- The four lifted streams of output o. -/
def lift4 (o : Phase.Out) (v : Nat → Nat → Nat) : List Phase.Four :=
  [Phase.lifted o (colOct v 0), Phase.lifted o (colOct v 1), Phase.lifted o (colOct v 2), Phase.lifted o (colOct v 3)]

/-- The word of output o of a column. -/
def colW (o : Phase.Out) (v : Nat → Nat → Nat) : Nat :=
  (Phase.factored o (Phase.pack (lift4 o v)) % 2 ^ 256).toNat

/-- **Lane theorem of a column word**: lane l is a phase of the residue of the exact inverse weights on the
    unlifted operands of lane l. -/
theorem colW_lane (o : Phase.Out) (v : Nat → Nat → Nat) (hv : ∀ j l, j < 8 → l < 4 → v j l ≤ 8 * 8380417)
    (l : Nat) (hl : l < 4) :
    PhaseLane (lane (colW o v) l) (Phase.residue (Phase.dot (Phase.inverse o) (Phase.operands o (colOct v l) 0))) := by
  have hb (l' : Nat) (hl' : l' < 4) : Phase.Bounded (colOct v l') := by
    intro jj
    have := hv jj.val l' jj.isLt hl'
    unfold colOct q
    omega
  have hx : ∀ x ∈ lift4 o v, Phase.Inputs o x := by
    intro x hx
    simp only [lift4, List.mem_cons, List.not_mem_nil, or_false] at hx
    rcases hx with rfl | rfl | rfl | rfl
    · exact Phase.inputs_of_bounded o _ (hb 0 (by decide))
    · exact Phase.inputs_of_bounded o _ (hb 1 (by decide))
    · exact Phase.inputs_of_bounded o _ (hb 2 (by decide))
    · exact Phase.inputs_of_bounded o _ (hb 3 (by decide))
  unfold colW
  rw [Phase.factored_eq]
  obtain ⟨k, hk, hlane⟩ := lane_packed o (lift4 o v) rfl hx l hl
  have hxl : Phase.Inputs o ((lift4 o v)[l]'(by simp [lift4]; omega)) := hx _ (List.getElem_mem _)
  have hp := phase_raw o _ k hxl hk _ hlane
  rw [residue_weights] at hp
  have he : (lift4 o v)[l]'(by simp [lift4]; omega) = Phase.lifted o (colOct v l) := by
    rcases (show l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 by omega) with rfl | rfl | rfl | rfl <;> rfl
  rw [he, Phase.lift_eq] at hp
  exact hp

end L22e
