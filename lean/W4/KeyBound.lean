/- SPDX-License-Identifier: MIT
   W4: every key that the model of the front end decodes satisfies `KeyBound` (as L19a's `decode_keyBound`). -/
import W4.Model
import L19a.KeyBound

set_option autoImplicit false

namespace W4
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.Wire L19a L12b

theorem polyA4_lt (H : Xof) (rho : Bytes) (p : Level) (mask : Nat) (cs : Bytes) (f : Nat) {bs r : Bytes} {v : List Nat}
    (h : Wire4x.polyA H rho p mask cs f bs = .ok (v, r)) : Lt23 v := by
  unfold Wire4x.polyA at h
  split at h
  · exact poly23_lt h
  · refine polyA_lt H rho p 0 f (bs := cs.getD (Wire4x.rank mask f) 0 :: bs) (r := r) ?_
    unfold Wire.polyA
    rw [if_neg (by rw [Nat.zero_div]; decide)]
    exact h

theorem decode4_keyBound (H : Xof) (wire : Bytes) (p : Level) (key : Key)
    (h : Wire4x.decode H wire = .ok (p, key)) : KeyBound p (serialize key) := by
  unfold Wire4x.decode at h
  obtain ⟨head, r1, _, h2⟩ := andThen_ok h
  obtain ⟨rho, r2, _, h4⟩ := andThen_ok h2
  obtain ⟨tr, r3, _, h6⟩ := andThen_ok h4
  obtain ⟨t, r4, h7, h8⟩ := andThen_ok h6
  obtain ⟨cs, r5, _, h10⟩ := andThen_ok h8
  obtain ⟨a, r6, h11, h12⟩ := andThen_ok h10
  have ht := many_lt _ (fun f bs v r hv => by
    split at hv
    · exact polyT1_lt hv
    · exact poly23_lt hv) head.p.k 0 r3 t r4 h7
  have ha := many_lt _ (fun f bs v r hv => polyA4_lt H rho head.p head.mask cs f hv) _ 0 r5 a r6 h11
  split at h12
  · injection h12 with h12
    obtain ⟨hp, hk⟩ := Prod.mk.inj h12
    subst hp hk
    exact keyBound_of head.p _ (by rw [keySlots_length _ _ _ _ ht.1]; exact Nat.le_refl _)
      (keySlots_lt _ _ _ _ ha.2 ht.2)
  · cases h12

end W4
