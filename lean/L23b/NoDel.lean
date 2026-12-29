/- SPDX-License-Identifier: MIT
   L23b: **no DELEGATECALL in DFQ65G3**: no instruction start of its runtime (whatever the immutables) holds 0xf4.
   The delegated frame of `World7` runs Evm5, which has no DELEGATECALL; this check shows that the
   implementation never needs it (adequacy of the model). The proxy is run in Evm7. -/
import L15.G3
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 100000

namespace L23b
open L15 (Start wcheck)
open L3c (rtO imgB inP)

theorem rtG3_checkF4 :
    wcheck (imgB L3c.G3.TOP L3c.G3.N) L3c.G3.TOP
      (fun p => !inP L3c.G3.ps p && imgB L3c.G3.TOP L3c.G3.N p != 0xf4) L3c.G3.TOP 0 = true := by
  decide +kernel

/-- `noExt_of_check` for any opcode. -/
theorem noOp_of_check (code code0 : Nat → Nat) (N o : Nat) (ho : o ≠ 0) (win : Nat → Bool)
    (hck : wcheck code0 N (fun p => !win p && code0 p != o) N 0 = true)
    (he : ∀ p, win p = false → code p = code0 p) (hwN : ∀ p, N ≤ p → win p = false)
    (hz : ∀ p, N ≤ p → code0 p = 0) : ∀ p, Start code p → code p ≠ o := by
  have S := L15.wcheck_sound code0 N _ N 0 hck
  have hw : ∀ t, Start code0 t → ¬ (win t = true) := by
    intro t ht hwt
    by_cases htN : t < N
    · have := S t ht htN
      simp only [Bool.and_eq_true, Bool.not_eq_true', bne_iff_ne, ne_eq] at this
      rw [this.1] at hwt
      cases hwt
    · rw [hwN t (by omega)] at hwt; cases hwt
  intro p hp
  have hp0 := L15.start_transfer code code0 (fun t => win t = true) hw (fun q hq => he q (by simpa using hq)) p hp
  have hwp : win p = false := by simpa using hw p hp0
  rw [he p hwp]
  by_cases hpN : p < N
  · have := S p hp0 hpN
    simp only [Bool.and_eq_true, Bool.not_eq_true', bne_iff_ne, ne_eq] at this
    exact this.2
  · rw [hz p (by omega)]; exact fun h => ho h.symm

/-- **No instruction start of the DFQ65G3 runtime deployed at s holds DELEGATECALL.** -/
theorem rtG3_noDelegate (s : Nat) :
    ∀ p, Start (fun q => (rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps s).getD q 0) p →
      (rtO L3c.G3.TOP L3c.G3.N L3c.G3.ps s).getD p 0 ≠ 0xf4 :=
  noOp_of_check _ _ L3c.G3.TOP 0xf4 (by decide) (inP L3c.G3.ps) rtG3_checkF4
    (fun p hp => L3c.rtO_off _ _ _ s p hp)
    (fun p hp => by
      rw [Bool.eq_false_iff]; intro h
      simp [inP, L3c.inW, L3c.G3.ps] at h
      unfold L3c.G3.TOP at hp; omega)
    (fun p hp => by unfold imgB; rw [if_neg (by omega)])

end L23b
