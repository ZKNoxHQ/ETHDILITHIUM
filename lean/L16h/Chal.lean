/- SPDX-License-Identifier: MIT
   L16h: the challenge of the tail of DFS44G3 / DFS44G3C. From the record that the challenge stage leaves (L16d
   `AtTail.draws`: slot words `recW`, sign words `sgn1`/`sgn2`), the 39 slot copies of the tail (L16g `chMem`)
   replay Noble's SampleInBall (`foldN44`, L5f `draw44_sample`): the 64 words that the tail loads are the forward
   kernel's input words `xword` of minus the challenge c that `sampleNoble .l44` draws. -/
import L16h.Load
import L5f.Challenge44
import MLDSA.KS.Rec.Words

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (bt accepted)
open L16d.H (recW sgn1 sgn2)
open L16g.T (mcopyM mcopyM_out)

abbrev K0 : Nat := 0x7fe0000000000000000001000000000000000000000000000000000000000000

/-- The slot read by draw a from the record. -/
def Dof (m0 : Nat → Nat) (a : Nat) : Nat :=
  if a < 24 then L16d.H.bS a (wordAt m0 0x34c0) else L16d.H.bS (a - 24) (wordAt m0 0x3500)
/-- The address of the sign constant of draw a. -/
def Sof (m0 : Nat → Nat) (a : Nat) : Nat :=
  if a < 24 then L16d.H.bS a (wordAt m0 0x34e0) else L16d.H.bS (a - 24) (wordAt m0 0x3520)

/-- The 39 slot copies of the tail (L16g `chMem`) are `chIt` from the memory with the sign constants. -/
theorem chMem_eq (mem : Nat → Nat) :
    L16g.T.chMem mem = chIt (Dof (mstore mem 0 K0)) (Sof (mstore mem 0 K0)) 0 39 (mstore mem 0 K0) := rfl

theorem chStep_low (m : Nat → Nat) (dst d s x : Nat) (hd : d < 256) (hdst : 256 ≤ dst) (hx : x < 256) :
    chStep m dst d s x = m x := by
  unfold chStep
  rw [slot_addr _ hd, mcopyM_out _ _ _ _ _ (Or.inl (by omega)), mcopyM_out _ _ _ _ _ (Or.inl (by omega))]

theorem chIt_low (D S : Nat → Nat) (hD : ∀ a, D a < 256) (n : Nat) :
    ∀ (a : Nat) (m : Nat → Nat) (x : Nat), x < 256 → chIt D S a n m x = m x := by
  induction n with
  | zero => intro a m x _; rfl
  | succ n ih =>
    intro a m x hx
    show chIt D S (a + 1) n _ x = _
    rw [ih _ _ _ hx, chStep_low _ _ _ _ _ (hD a) (by omega) hx]

theorem chStep_hi (m : Nat → Nat) (dst d s x : Nat) (hd : d < 256) (hdst : dst + 7 ≤ 2048) (hx : 2048 ≤ x) :
    chStep m dst d s x = m x := by
  unfold chStep
  rw [slot_addr _ hd, mcopyM_out _ _ _ _ _ (Or.inr (by omega)), mcopyM_out _ _ _ _ _ (Or.inr (by omega))]

theorem chIt_hi (D S : Nat → Nat) (hD : ∀ a, D a < 256) (n : Nat) :
    ∀ (a : Nat) (m : Nat → Nat) (x : Nat), a + n ≤ 39 → 2048 ≤ x → chIt D S a n m x = m x := by
  induction n with
  | zero => intro a m x _ _; rfl
  | succ n ih =>
    intro a m x ha hx
    show chIt D S (a + 1) n _ x = _
    rw [ih _ _ _ (by omega) hx, chStep_hi _ _ _ _ _ (hD a) (by omega) hx]

theorem chStep_lt (m : Nat → Nat) (hm : ∀ x, m x < 256) (dst d s : Nat) : ∀ x, chStep m dst d s x < 256 :=
  fun x => L16g.T.mcopyM_lt _ (L16g.T.mcopyM_lt _ hm _ _ _) _ _ _ x

theorem chIt_lt (D S : Nat → Nat) (n : Nat) :
    ∀ (a : Nat) (m : Nat → Nat), (∀ x, m x < 256) → ∀ x, chIt D S a n m x < 256 := by
  induction n with
  | zero => intro a m hm; exact hm
  | succ n ih => intro a m hm; exact ih _ _ (chStep_lt m hm _ _ _)

theorem bS_lt (k w : Nat) : L16d.H.bS k w < 256 := by
  unfold L16d.H.bS; split
  · exact Nat.mod_lt _ (by decide)
  · decide

theorem K0_sgn : ∀ t, t < 7 → bt t K0 = encB 8380416 t ∧ bt (8 + t) K0 = encB 1 t := by decide

theorem Dof_lt (m0 : Nat → Nat) (a : Nat) : Dof m0 a < 256 := by unfold Dof; split <;> exact bS_lt _ _

/-- The slot copies change no byte at or above 2048. -/
theorem chMem_hi (M : Nat → Nat) (x : Nat) (hx : 2048 ≤ x) : L16g.T.chMem M x = M x := by
  rw [chMem_eq, chIt_hi _ _ (Dof_lt _) _ _ _ _ (by omega) hx, Rec.mstore_out _ _ _ _ (Or.inr (by omega))]

theorem chMem_lt (M : Nat → Nat) (hM : ∀ x, M x < 256) (x : Nat) : L16g.T.chMem M x < 256 := by
  rw [chMem_eq]; exact chIt_lt _ _ _ _ _ (Rec.mstore_lt _ _ _ hM) x

/-- The slots before the draws: the zero polynomial, the sign constants. -/
theorem init_rep (M : Nat → Nat) (hz : ∀ a, 252 ≤ a → a < 2048 → M a = 0) :
    SlotRep (mstore M 0 K0) Ball.zero ∧ SgnOK (mstore M 0 K0) := by
  constructor
  · intro k hk t ht
    have := sidx_lt k hk
    rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega)), hz _ (by omega) (by omega)]
    show 0 = encB (negrep 0) t
    rw [show negrep 0 = 0 from rfl]; unfold encB
    split <;> (try split) <;> (try split) <;> rfl
  · intro t ht
    have h1 := Rec.mstore_in M 0 K0 t (by omega)
    have h2 := Rec.mstore_in M 0 K0 (8 + t) (by omega)
    rw [Nat.zero_add] at h1 h2
    rw [h1, h2]
    exact K0_sgn t ht

/-- **The challenge words of the tail.** With the record of the stage in the memory M (the window words w1, w2
    of the 39 accepted draws, the sign words of the candidates `out`, the slot area zero), when `sampleNoble .l44`
    draws c from `out`, the 64 words loaded after the slot copies are `xword` of minus c. -/
theorem chal_words (M : Nat → Nat) (out : List Nat) (w1 w2 : Nat)
    (hz : ∀ a, 252 ≤ a → a < 2048 → M a = 0) (hl : out.length = 136) (hb : ∀ v ∈ out, v < 256)
    (hd1 : ∀ i, i < 24 → (accepted 39 217 (out.drop 8)).getD i 0 = bt i w1)
    (hd2 : ∀ i, i < 15 → (accepted 39 217 (out.drop 8)).getD (24 + i) 0 = bt i w2)
    (e1 : wordAt M 0x34c0 = recW w1) (e2 : wordAt M 0x34e0 = sgn1 out)
    (e3 : wordAt M 0x3500 = recW w2) (e4 : wordAt M 0x3520 = sgn2 out)
    (c : Nat → Nat) (hc : sampleNoble .l44 (Rec.sgnOf out) (out.drop 8) = some c) :
    (∀ k, c k < q) ∧
    ∀ v, v < 64 → L16g.T.ldW (L16g.T.chMem M) v = L16a.xword (fun k => (q - c k) % q) v := by
  -- the scalar reference
  have hds : ∀ v ∈ out.drop 8, v < 256 := fun v hv => hb v (List.mem_of_mem_drop hv)
  have hs := MLDSA.KS.R44.draw44_sample (Rec.sgnOf out) (out.drop 8) c hc
  rw [Rec.map_mod _ hds] at hs
  generalize hjs : (fun i => (accepted 39 217 (out.drop 8)).getD i 0) = js at hs
  generalize hss : (fun i => Rec.sgnOf out / 2 ^ i % 2) = ss at hs
  have hck : ∀ k, c k = Ball.repr (L5e.foldN44 js ss 0 39 (fun _ => 0) k) := fun k => by
    rw [← hs k, L5e.draw44_noble]
  have hcq : ∀ k, c k < q := fun k => by
    rw [hck k]; unfold Ball.repr
    rw [show ((q : Nat) : Int) = 8380417 from rfl, show q = 8380417 from rfl]
    omega
  refine ⟨hcq, ?_⟩
  -- the record words
  have r1 : wordAt (mstore M 0 K0) 0x34c0 = recW w1 := by rw [L16d.H.wa_out _ _ _ _ (Or.inr (by decide)), e1]
  have r2 : wordAt (mstore M 0 K0) 0x34e0 = sgn1 out := by rw [L16d.H.wa_out _ _ _ _ (Or.inr (by decide)), e2]
  have r3 : wordAt (mstore M 0 K0) 0x3500 = recW w2 := by rw [L16d.H.wa_out _ _ _ _ (Or.inr (by decide)), e3]
  have r4 : wordAt (mstore M 0 K0) 0x3520 = sgn2 out := by rw [L16d.H.wa_out _ _ _ _ (Or.inr (by decide)), e4]
  have ob : ∀ i, out.getD i 0 < 256 := fun i => Rec.getD_lt out hb i
  have hsgn : ∀ a, a < 39 → Sof (mstore M 0 K0) a = 8 * (ss a % 2) := by
    intro a ha
    rw [← hss]
    show Sof (mstore M 0 K0) a = 8 * (Rec.sgnOf out / 2 ^ a % 2 % 2)
    rw [Nat.mod_mod]
    unfold Sof
    have sb : Rec.sgnOf out / 2 ^ a % 2 = out.getD (a / 8) 0 / 2 ^ (a % 8) % 2 := by
      unfold Rec.sgnOf
      have := Rec.sgn_bit _ (fun i _ => ob i) (a / 8) (a % 8) (by omega) (Nat.mod_lt _ (by decide))
      rw [show 8 * (a / 8) + a % 8 = a by omega] at this
      exact this
    rw [sb]
    by_cases h : a < 24
    · rw [if_pos h, r2]
      show bt a (sgn1 out) = _
      rw [show sgn1 out = wand (wor (wor (wmul (out.getD 0 0) Rec.C0) (wmul (out.getD 1 0) Rec.C1))
        (wmul (out.getD 2 0) Rec.C2)) Rec.M8 from rfl, Rec.sign_word _ _ _ (ob 0) (ob 1) (ob 2) a h]
      congr 2
      by_cases h8 : a < 8
      · rw [if_pos h8, show a / 8 = 0 by omega]
      · by_cases h16 : a < 16
        · rw [if_neg h8, if_pos h16, show a / 8 = 1 by omega]
        · rw [if_neg h8, if_neg h16, show a / 8 = 2 by omega]
    · rw [if_neg h, r4]
      show bt (a - 24) (sgn2 out) = _
      rw [show sgn2 out = wand (wor (wmul (out.getD 3 0) Rec.C0) (wmul (out.getD 4 0) Rec.C1)) R44.M8b from rfl,
        R44.sign_word44 _ _ (ob 3) (ob 4) (a - 24) (by omega)]
      rw [show (a - 24) % 8 = a % 8 by omega]
      by_cases h8 : a - 24 < 8
      · rw [if_pos h8, show a / 8 = 3 by omega]
      · rw [if_neg h8, show a / 8 = 4 by omega]
  have hdraw : ∀ a, a < 39 → Dof (mstore M 0 K0) a = sidx (js a) := by
    intro a ha
    rw [← hjs]
    unfold Dof
    by_cases h : a < 24
    · rw [if_pos h, r1]
      show bt a (recW w1) = _
      rw [bt_recW _ _ (by omega)]
      show _ = sidx ((accepted 39 217 (out.drop 8)).getD a 0)
      rw [hd1 a h]
    · rw [if_neg h, r3]
      show bt (a - 24) (recW w2) = _
      rw [bt_recW _ _ (by omega)]
      show _ = sidx ((accepted 39 217 (out.drop 8)).getD a 0)
      rw [show a = 24 + (a - 24) from by omega, hd2 (a - 24) (by omega), show 24 + (a - 24) - 24 = a - 24 from by omega]
  have hjl : ∀ a, a < 39 → js a < 256 := by
    intro a ha
    rw [← hjs]
    by_cases h : a < 24
    · show (accepted 39 217 (out.drop 8)).getD a 0 < 256
      rw [hd1 a h]; unfold bt; split
      · exact Nat.mod_lt _ (by decide)
      · decide
    · show (accepted 39 217 (out.drop 8)).getD a 0 < 256
      rw [show a = 24 + (a - 24) from by omega, hd2 _ (by omega)]; unfold bt; split
      · exact Nat.mod_lt _ (by decide)
      · decide
  have init := init_rep M hz
  have R := chIt_rep js ss (Dof (mstore M 0 K0)) (Sof (mstore M 0 K0)) 39 0 (mstore M 0 K0) Ball.zero (by omega)
    (fun i _ hi => ⟨hjl i (by omega), hdraw i (by omega), hsgn i (by omega)⟩) init.1 init.2
  have hD : ∀ a, Dof (mstore M 0 K0) a < 256 := Dof_lt _
  have h0 : ∀ i, i < 4 → chIt (Dof (mstore M 0 K0)) (Sof (mstore M 0 K0)) 0 39 (mstore M 0 K0) (252 + i) = 0 := by
    intro i hi
    rw [chIt_low _ _ hD _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (Or.inr (by omega)), hz _ (by omega) (by omega)]
  intro v hv
  rw [chMem_eq, ldW_xword _ _ R.1 h0 v hv]
  congr 1
  funext k
  unfold negrep
  rw [hck k]
  rfl

end L16h
