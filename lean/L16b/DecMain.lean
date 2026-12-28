/- SPDX-License-Identifier: MIT
   L16b: the decoder's abstract run, chained over the kernel-checked chunks (DecC*.lean). -/
import L16b.DecC0
import L16b.DecC1
import L16b.DecC2
import L16b.DecC3
import L16b.DecC4
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits

theorem stepOK_sound (σ : Nat → Bool) (A : Nat → Nat) (c : CS) (s : AState) (l : List PI) (t : AState)
    (h : SRep σ A c s) (hs : stepOK s l t = true) : SRep σ A (evalL c l) t := by
  unfold stepOK at hs
  have hs' := of_decide_eq_true hs
  cases ha : aexec s l with
  | none => rw [ha] at hs'; cases hs'
  | some s' =>
    rw [ha] at hs'
    have e : weaken (keepOf t) s' = t := Option.some.inj hs'
    rw [← e]
    exact weaken_sound σ A _ s' _ (aexec_sound σ A l c s s' h ha)

theorem take_split (P : List PI) (a b c : Nat) (hab : a ≤ b) (hbc : b ≤ c) :
    (P.drop a).take (c - a) = (P.drop a).take (b - a) ++ (P.drop b).take (c - b) := by
  rw [show c - a = (b - a) + (c - b) by omega, List.take_add, List.drop_drop, show a + (b - a) = b by omega]

theorem ext_step (σ : Nat → Bool) (A : Nat → Nat) (P : List PI) (a b c : Nat) (hab : a ≤ b) (hbc : b ≤ c)
    (x : CS) (s t : AState) (h : SRep σ A (evalL x ((P.drop a).take (b - a))) s)
    (hs : stepOK s ((P.drop b).take (c - b)) t = true) : SRep σ A (evalL x ((P.drop a).take (c - a))) t := by
  rw [take_split P a b c hab hbc, evalL_append]
  exact stepOK_sound σ A _ s _ t h hs

theorem decP_length : decP.length = 696 := by decide

/-- The chained abstract run of the decoder. -/
theorem dec_chain (σ : Nat → Bool) (A : Nat → Nat) (c : CS) (h : SRep σ A c ast0) :
    SRep σ A (evalL c decP) dst18 := by
  have h0 : SRep σ A (evalL c ((decP.drop 0).take (0 - 0))) dst0 := h
  have h1 := ext_step σ A decP 0 0 40 (by omega) (by omega) c _ _ h0 dstep0
  have h2 := ext_step σ A decP 0 40 80 (by omega) (by omega) c _ _ h1 dstep1
  have h3 := ext_step σ A decP 0 80 120 (by omega) (by omega) c _ _ h2 dstep2
  have h4 := ext_step σ A decP 0 120 160 (by omega) (by omega) c _ _ h3 dstep3
  have h5 := ext_step σ A decP 0 160 200 (by omega) (by omega) c _ _ h4 dstep4
  have h6 := ext_step σ A decP 0 200 240 (by omega) (by omega) c _ _ h5 dstep5
  have h7 := ext_step σ A decP 0 240 280 (by omega) (by omega) c _ _ h6 dstep6
  have h8 := ext_step σ A decP 0 280 320 (by omega) (by omega) c _ _ h7 dstep7
  have h9 := ext_step σ A decP 0 320 360 (by omega) (by omega) c _ _ h8 dstep8
  have h10 := ext_step σ A decP 0 360 400 (by omega) (by omega) c _ _ h9 dstep9
  have h11 := ext_step σ A decP 0 400 440 (by omega) (by omega) c _ _ h10 dstep10
  have h12 := ext_step σ A decP 0 440 480 (by omega) (by omega) c _ _ h11 dstep11
  have h13 := ext_step σ A decP 0 480 520 (by omega) (by omega) c _ _ h12 dstep12
  have h14 := ext_step σ A decP 0 520 560 (by omega) (by omega) c _ _ h13 dstep13
  have h15 := ext_step σ A decP 0 560 600 (by omega) (by omega) c _ _ h14 dstep14
  have h16 := ext_step σ A decP 0 600 640 (by omega) (by omega) c _ _ h15 dstep15
  have h17 := ext_step σ A decP 0 640 680 (by omega) (by omega) c _ _ h16 dstep16
  have h18 := ext_step σ A decP 0 680 696 (by omega) (by omega) c _ _ h17 dstep17
  have e : (decP.drop 0).take (696 - 0) = decP := by
    rw [List.drop_zero]; exact List.take_of_length_le (by rw [decP_length]; omega)
  rw [e] at h18
  exact h18

end L16b
