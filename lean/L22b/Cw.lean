/- SPDX-License-Identifier: MIT
   L22b: the packed challenge in memory (`CW mem cp f`: 64 words at cp + 32, lane l of word w = f (4w + l)) and the
   two memory updates of an accepted draw of `sampleInBallKeccakPacked` (the generated `dAcc0_mem`, `dAcc1_mem`):
   both give `CW` of `ins i j s f` (c[i] := c[j], c[j] := ±1), the packed image of Noble's `insertN`. -/
import L22b.Lanes
import L22b.Paths
import MLDSA.Sample
set_option autoImplicit false

namespace L22b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L19f

/-- Word `w` of the packed polynomial `f`. -/
def cword (f : Nat → Nat) (w : Nat) : Nat := pk4 (f (4*w)) (f (4*w+1)) (f (4*w+2)) (f (4*w+3))

/-- The 64 words at cp + 32 hold the packed `f`. -/
def CW (mem : Nat → Nat) (cp : Nat) (f : Nat → Nat) : Prop :=
  ∀ w, w < 64 → wordAt mem (cp + 32 + 32 * w) = cword f w

/-- Every lane value fits in 64 bits. -/
def Lt64 (f : Nat → Nat) : Prop := ∀ k, f k < 2^64

def setF (f : Nat → Nat) (j t : Nat) : Nat → Nat := fun k => if k = j then t else f k

/-- The sign value of the bytecode: 1, or q − 1 when the low bit of the sign word is set. -/
def sg (s : Nat) : Nat := if s % 2 = 0 then 1 else q - 1

/-- c[i] := c[j], then c[j] := ±1 (Noble's `insertN` on the packed form). -/
def ins (i j s : Nat) (f : Nat → Nat) : Nat → Nat := fun k =>
  if k = j then sg s else if k = i then f j else f k

theorem sel4_cword (f : Nat → Nat) (j : Nat) :
    sel4 (f (4*(j/4))) (f (4*(j/4)+1)) (f (4*(j/4)+2)) (f (4*(j/4)+3)) (j%4) = f j := by
  unfold sel4
  have : j % 4 = 0 ∨ j % 4 = 1 ∨ j % 4 = 2 ∨ j % 4 = 3 := by omega
  rcases this with h | h | h | h <;> simp only [h] <;> simp <;> congr 1 <;> omega

theorem upd4_cword (f : Nat → Nat) (j t : Nat) :
    upd4 (f (4*(j/4))) (f (4*(j/4)+1)) (f (4*(j/4)+2)) (f (4*(j/4)+3)) (j%4) t = cword (setF f j t) (j/4) := by
  unfold upd4 cword setF
  have : j % 4 = 0 ∨ j % 4 = 1 ∨ j % 4 = 2 ∨ j % 4 = 3 := by omega
  rcases this with h | h | h | h <;> simp only [h] <;> congr 1 <;> (split <;> split) <;> simp_all <;> omega


theorem cw_lane (mem : Nat → Nat) (cp : Nat) (f : Nat → Nat) (hc : CW mem cp f) (hf : Lt64 f) (j : Nat)
    (hj : j < 256) : wand (wshr (64 * (j % 4)) (wordAt mem (cp + 32 + 32 * (j / 4)))) 0xffffffffffffffff = f j := by
  rw [hc _ (by omega), cword, lane_get _ _ _ _ _ (by omega) (hf _) (hf _) (hf _) (hf _), sel4_cword]

theorem cword_congr (f g : Nat → Nat) (w : Nat) (h : ∀ k, k / 4 = w → f k = g k) : cword f w = cword g w := by
  unfold cword
  rw [h (4*w) (by omega), h (4*w+1) (by omega), h (4*w+2) (by omega), h (4*w+3) (by omega)]

theorem cw_store (mem : Nat → Nat) (cp : Nat) (f g : Nat → Nat) (hc : CW mem cp f) (w0 V : Nat) (hw0 : w0 < 64)
    (hg : ∀ k, k / 4 ≠ w0 → g k = f k) (hV : V % 2^256 = cword g w0) :
    CW (mstore mem (cp + 32 + 32 * w0) V) cp g := by
  intro w hw
  by_cases h : w = w0
  · subst h; rw [rd_same, hV]
  · rw [rd_ne _ _ _ _ (by omega), hc w hw]
    exact cword_congr _ _ _ (fun k hk => (hg k (by omega)).symm)

theorem lt64_setF (f : Nat → Nat) (hf : Lt64 f) (j t : Nat) (ht : t < 2^64) : Lt64 (setF f j t) := by
  intro k; unfold setF; split
  · exact ht
  · exact hf k

theorem sg_lt (s : Nat) : sg s < 2^64 := by unfold sg; split <;> decide

theorem sign_val (s : Nat) : wadd 1 (wmul (wand s 1) 0x7fdfff) = sg s := by
  unfold wadd wmul wand sg W
  rw [show (1 : Nat) = 2^1 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]
  have : s % 2 = 0 ∨ s % 2 = 1 := by omega
  rcases this with h | h <;> rw [h] <;> decide

/-- The word address of draw j. -/
def accA (cp J : Nat) : Nat := wadd (wadd cp (wand (wshl 3 J) 0x7e0)) 32

/-- The lane value c[j] that the bytecode reads. -/
def accL (mem : Nat → Nat) (cp J : Nat) : Nat :=
  wand (wshr (wand (wshl 6 J) 192) (wordAt mem (accA cp J))) 0xffffffffffffffff

/-- The new word of draw j: c[j] := ±1. -/
def accV (mem : Nat → Nat) (cp J s : Nat) : Nat :=
  wadd (wsub (wordAt mem (accA cp J)) (wshl (wand (wshl 6 J) 192) (accL mem cp J)))
    (wshl (wand (wshl 6 J) 192) (wadd 1 (wmul (wand s 1) 0x7fdfff)))

/-- The memory after an accepted draw with c[j] = 0. -/
def accM0 (mem : Nat → Nat) (cp J s : Nat) : Nat → Nat := mstore mem (accA cp J) (accV mem cp J s)

/-- The memory after an accepted draw with c[j] ≠ 0: then c[i] := c[j]. -/
def accM1 (mem : Nat → Nat) (cp J s i : Nat) : Nat → Nat :=
  mstore (accM0 mem cp J s) (accA cp i) (wadd (wordAt (accM0 mem cp J s) (accA cp i))
    (wshl (wand (wshl 6 i) 192) (accL mem cp J)))

/-- The byte of the pool at pos. -/
def byteAt (pool pos : Nat) : Nat := if pos < 32 then pool / 256 ^ (31 - pos) % 256 else 0

theorem dAcc0_mem_eq (E : Env3) (mem : Nat → Nat) (y0 y1 y2 y6 : Nat) :
    dAcc0_mem E mem y0 y1 y2 y6 = accM0 mem y6 (byteAt y1 y2) y0 := rfl

theorem dAcc1_mem_eq (E : Env3) (mem : Nat → Nat) (y0 y1 y2 y3 y6 : Nat) :
    dAcc1_mem E mem y0 y1 y2 y3 y6 = accM1 mem y6 (byteAt y1 y2) y0 y3 := rfl

theorem accA_eq (cp J : Nat) (hJ : J < 256) (hcp : cp + 2080 < 2^256) : accA cp J = cp + 32 + 32 * (J / 4) := by
  unfold accA
  rw [addr_j J hJ, wadd, wadd, W, Nat.mod_eq_of_lt (by omega), Nat.mod_eq_of_lt (by omega)]
  omega

theorem accL_eq (mem : Nat → Nat) (cp : Nat) (f : Nat → Nat) (hc : CW mem cp f) (hf : Lt64 f) (J : Nat)
    (hJ : J < 256) (hcp : cp + 2080 < 2^256) : accL mem cp J = f J := by
  unfold accL
  rw [shift_j J hJ, accA_eq cp J hJ hcp]
  exact cw_lane mem cp f hc hf J hJ

theorem acc0_cw (mem : Nat → Nat) (cp : Nat) (f : Nat → Nat) (hc : CW mem cp f) (hf : Lt64 f) (J s : Nat)
    (hJ : J < 256) (hcp : cp + 2080 < 2^256) :
    CW (accM0 mem cp J s) cp (setF f J (sg s)) := by
  unfold accM0
  rw [accA_eq cp J hJ hcp]
  apply cw_store mem cp f _ hc (J / 4) _ (by omega)
  · intro k hk; unfold setF; rw [if_neg (by omega)]
  · unfold accV
    rw [accL_eq mem cp f hc hf J hJ hcp, accA_eq cp J hJ hcp, shift_j J hJ, sign_val, hc _ (by omega), cword,
      ← sel4_cword f J, lane_set _ _ _ _ _ _ (by omega) (hf _) (hf _) (hf _) (hf _) (sg_lt s), upd4_cword,
      Nat.mod_eq_of_lt]
    rw [cword]; exact pk4_lt _ _ _ _ (lt64_setF f hf _ _ (sg_lt s) _) (lt64_setF f hf _ _ (sg_lt s) _)
      (lt64_setF f hf _ _ (sg_lt s) _) (lt64_setF f hf _ _ (sg_lt s) _)

theorem lt64_ins (f : Nat → Nat) (hf : Lt64 f) (i j s : Nat) : Lt64 (ins i j s f) := by
  intro k; unfold ins; split
  · exact sg_lt s
  · split
    · exact hf j
    · exact hf k

/-- An accepted draw with c[j] = 0 (then c[i] = 0 too: nothing to copy). -/
theorem acc0_ins (mem : Nat → Nat) (cp : Nat) (f : Nat → Nat) (hc : CW mem cp f) (hf : Lt64 f) (J s i : Nat)
    (hJ : J < 256) (hcp : cp + 2080 < 2^256) (hfj : f J = 0) (hfi : f i = 0) :
    CW (accM0 mem cp J s) cp (ins i J s f) := by
  have e : ins i J s f = setF f J (sg s) := by
    funext k; unfold ins setF
    by_cases h1 : k = J
    · rw [if_pos h1, if_pos h1]
    · rw [if_neg h1, if_neg h1]
      by_cases h2 : k = i
      · rw [if_pos h2, hfj, h2, hfi]
      · rw [if_neg h2]
  rw [e]; exact acc0_cw mem cp f hc hf J s hJ hcp

/-- An accepted draw with c[j] ≠ 0 (so j ≠ i): c[j] := ±1, then c[i] := c[j]. -/
theorem acc1_ins (mem : Nat → Nat) (cp : Nat) (f : Nat → Nat) (hc : CW mem cp f) (hf : Lt64 f) (J s i : Nat)
    (hJ : J < 256) (hi : i < 256) (hcp : cp + 2080 < 2^256) (hfj : f J ≠ 0) (hfi : f i = 0) :
    CW (accM1 mem cp J s i) cp (ins i J s f) := by
  have hne : i ≠ J := fun h => hfj (h ▸ hfi)
  have c1 := acc0_cw mem cp f hc hf J s hJ hcp
  have l1 := lt64_setF f hf J (sg s) (sg_lt s)
  have e : ins i J s f = setF (setF f J (sg s)) i (f J) := by
    funext k; unfold ins setF
    by_cases h1 : k = J
    · rw [if_pos h1, if_neg (by omega), if_pos h1]
    · rw [if_neg h1, if_neg h1]
  rw [e]
  unfold accM1
  rw [accA_eq cp i hi hcp, accL_eq mem cp f hc hf J hJ hcp, shift_j i hi]
  apply cw_store _ cp _ _ c1 (i / 4) _ (by omega)
  · intro k hk; unfold setF; rw [if_neg (by omega)]
  · rw [c1 _ (by omega), cword]
    have h0 : sel4 (setF f J (sg s) (4 * (i / 4))) (setF f J (sg s) (4 * (i / 4) + 1)) (setF f J (sg s) (4 * (i / 4) + 2))
        (setF f J (sg s) (4 * (i / 4) + 3)) (i % 4) = 0 := by
      rw [sel4_cword]; unfold setF; rw [if_neg hne, hfi]
    rw [lane_add _ _ _ _ _ _ (by omega) (l1 _) (l1 _) (l1 _) (l1 _) (hf J) h0, upd4_cword, Nat.mod_eq_of_lt]
    rw [cword]
    have l2 := lt64_setF _ l1 i (f J) (hf J)
    exact pk4_lt _ _ _ _ (l2 _) (l2 _) (l2 _) (l2 _)

end L22b
