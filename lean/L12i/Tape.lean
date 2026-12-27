/- SPDX-License-Identifier: MIT
   L12i: nist-lean's challenge on y blocks of SHAKE256(c~) as the challenge of the tape that the generic verifier
   reads: the helper's answer on c~ (136 bytes, `shakeK`), then the blocks of the sponge (`blocks keccakF`).

   `tape_link`: if `sampleEvm` on the 136 y bytes of SHAKE256(c~) gives c, then y = n + 1 and KS's scalar sampler
   on the first block followed by n more blocks gives c (KS `shake256_tape`, `signs_of`, `draws_of`).
   `tape_first`: when the first block alone supplies the 49 draws, it gives c (KS `sample_first`). -/
import MLDSA.KS.Host.ShakeLink
import MLDSA.KS.Host.Refill
import L12g.Challenge

set_option autoImplicit false

namespace L12i
open MLDSA MLDSA.KS MLDSA.KS.Host L12g
open MLDSA.KS.Dec (accepted)

theorem ctIn_bytes (cd : Nat → UInt8) : ∀ v ∈ ctIn cd, v < 256 := by
  intro v hv
  unfold ctIn at hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
  exact UInt8.toNat_lt _

theorem ctIn_map (cd : Nat → UInt8) : ((ctIn cd).map UInt8.ofNat).map UInt8.toNat = ctIn cd :=
  map_toNat_ofNat _ (ctIn_bytes cd)

/-- **nist-lean's challenge on y blocks is the challenge of the verifier's tape.** -/
theorem tape_link (cd : Nat → UInt8) (y : Nat) (c : Nat → Nat)
    (hc : sampleEvm .l65 (signs (shake256 ((ctIn cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn cd).map UInt8.ofNat) (136 * y))) = some c) :
    ∃ n, y = n + 1 ∧ sampleNoble .l65 (Rec.sgnOf (shakeK (ctIn cd)))
      ((shakeK (ctIn cd)).drop 8 ++ blocks keccakF n (absorb keccakF (ctIn cd))) = some c := by
  rw [sample_eq] at hc
  cases y with
  | zero =>
    exfalso
    have e : shake256 ((ctIn cd).map UInt8.ofNat) (136 * 0) = [] :=
      List.eq_nil_of_length_eq_zero (by rw [shake256_length])
    rw [e] at hc
    unfold sampleNoble Ball.runN at hc
    cases hn : Ball.noble Level.l65.tau (256 - Level.l65.tau) (signs []) Ball.zero ((draws []).map (· % 256)) with
    | none => rw [hn] at hc; cases hc
    | some r =>
      have := MLDSA.KS.Rec.noble_len _ _ _ _ _ r hn
      have e0 : (accepted Level.l65.tau (256 - Level.l65.tau) []).length = 0 := by
        cases h : Level.l65.tau with
        | zero => simp [Level.tau] at h
        | succ k => rfl
      rw [show (List.map (fun x => x % 256) (draws [])) = ([] : List Nat) from rfl, e0] at this
      exact absurd this (by decide)
  | succ n =>
    refine ⟨n, rfl, ?_⟩
    have ht := shake256_tape ((ctIn cd).map UInt8.ofNat) n
    rw [ctIn_map] at ht
    have ht' : shake256 ((ctIn cd).map UInt8.ofNat) (136 * (n + 1)) =
        (tapeN shakeK keccakF n (ctIn cd)).map UInt8.ofNat := by
      rw [← ht, map_ofNat_toNat]
    have hb : ∀ v ∈ tapeN shakeK keccakF n (ctIn cd), v < 256 := tapeN_lt _ _ n _ (shakeK_lt _)
    rw [ht', signs_of _ hb (by unfold tapeN; rw [List.length_append, shakeK_length]; omega), draws_of _ hb] at hc
    have e1 : Rec.sgnOf (tapeN shakeK keccakF n (ctIn cd)) = Rec.sgnOf (shakeK (ctIn cd)) :=
      sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [shakeK_length]; omega))
    have e2 : (tapeN shakeK keccakF n (ctIn cd)).drop 8 =
        (shakeK (ctIn cd)).drop 8 ++ blocks keccakF n (absorb keccakF (ctIn cd)) :=
      List.drop_append_of_le_length (by rw [shakeK_length]; decide)
    rw [e1, e2] at hc
    exact hc

/-- When the first block supplies the 49 draws, the challenge is the one of the first block. -/
theorem tape_first (cd : Nat → UInt8) (y : Nat) (c : Nat → Nat)
    (hc : sampleEvm .l65 (signs (shake256 ((ctIn cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn cd).map UInt8.ofNat) (136 * y))) = some c)
    (hno : (accepted 49 207 ((shakeK (ctIn cd)).drop 8)).length = 49) :
    sampleNoble .l65 (Rec.sgnOf (shakeK (ctIn cd))) ((shakeK (ctIn cd)).drop 8) = some c := by
  obtain ⟨n, _, h⟩ := tape_link cd y c hc
  exact sample_first _ _ _ (fun v hv => shakeK_lt _ v (List.mem_of_mem_drop hv)) c hno h

end L12i
