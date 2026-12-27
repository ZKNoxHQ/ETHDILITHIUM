/- SPDX-License-Identifier: MIT
   L17e: the first-block case of the challenge stage of the generic ML-DSA-44 verifier (L12i/Tape.lean and
   L12i/First.lean for ML-DSA-44).

   `tape_link44`: if `sampleEvm .l44` on the 136 y bytes of SHAKE256(c~) gives c, then y = n + 1 and KS's sampler
   on the first block followed by n more blocks gives c. `tape_first44`: when the first block alone supplies the 39
   draws, it gives c (L5h `sample_first44`). `memC_hi` / `memC_str` / `memC_lo` / `memC_facts`: the memory at pc 1969.
   `chal_first`: from 1969, the first-block stage (`stage1`), the forward kernel's answer on the draw record and the
   call at 2003 reach 2004 with the forward NTT of nist-lean's challenge c at 13410. -/
import L17e.Stage
import L17e.Accept
import L5h.Refill44
import L5f.Challenge44
import MLDSA.KS.Host.ShakeLink
import MLDSA.KS.Host.Refill
import L12i.Tape

set_option autoImplicit false

namespace L17e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L17a
open L12g (FwdOut65 M0)
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.Q (wm_in wm_out rm_ext)
open L12i (wm_hi map_bytes take_len_le mstore_lt_hi)

theorem ctIn_bytes (cd : Nat → UInt8) : ∀ v ∈ ctIn cd, v < 256 := by
  intro v hv
  unfold ctIn at hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
  exact UInt8.toNat_lt _

theorem ctIn_map (cd : Nat → UInt8) : ((ctIn cd).map UInt8.ofNat).map UInt8.toNat = ctIn cd :=
  map_toNat_ofNat _ (ctIn_bytes cd)

/-- **nist-lean's challenge on y blocks is the challenge of the verifier's tape** (ML-DSA-44). -/
theorem tape_link44 (cd : Nat → UInt8) (y : Nat) (c : Nat → Nat)
    (hc : sampleEvm .l44 (signs (shake256 ((ctIn cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn cd).map UInt8.ofNat) (136 * y))) = some c) :
    ∃ n, y = n + 1 ∧ sampleNoble .l44 (Rec.sgnOf (shakeK (ctIn cd)))
      ((shakeK (ctIn cd)).drop 8 ++ blocks keccakF n (absorb keccakF (ctIn cd))) = some c := by
  rw [sample_eq] at hc
  cases y with
  | zero =>
    exfalso
    have e : shake256 ((ctIn cd).map UInt8.ofNat) (136 * 0) = [] :=
      List.eq_nil_of_length_eq_zero (by rw [shake256_length])
    rw [e] at hc
    unfold sampleNoble Ball.runN at hc
    cases hn : Ball.noble Level.l44.tau (256 - Level.l44.tau) (signs []) Ball.zero ((draws []).map (· % 256)) with
    | none => rw [hn] at hc; cases hc
    | some r =>
      have := MLDSA.KS.Rec.noble_len _ _ _ _ _ r hn
      have e0 : (accepted Level.l44.tau (256 - Level.l44.tau) []).length = 0 := by
        cases h : Level.l44.tau with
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

/-- When the first block supplies the 39 draws, the challenge is the one of the first block. -/
theorem tape_first44 (cd : Nat → UInt8) (y : Nat) (c : Nat → Nat)
    (hc : sampleEvm .l44 (signs (shake256 ((ctIn cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn cd).map UInt8.ofNat) (136 * y))) = some c)
    (hno : (accepted 39 217 ((shakeK (ctIn cd)).drop 8)).length = 39) :
    sampleNoble .l44 (Rec.sgnOf (shakeK (ctIn cd))) ((shakeK (ctIn cd)).drop 8) = some c := by
  obtain ⟨n, _, h⟩ := tape_link44 cd y c hc
  exact MLDSA.KS.H44.sample_first44 _ _ _ (fun v hv => shakeK_lt _ v (List.mem_of_mem_drop hv)) c hno h

/-! ### The memory at pc 1969 -/

theorem M0_byte (x : Nat) : M0 x < 256 :=
  MLDSA.KS.Rec.mstore_lt (fun _ => 0) 64 128 (fun _ => show (0 : Nat) < 256 by decide) x

/-- The memory at 1969 holds bytes from 13410 on. -/
theorem memC_hi (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 : List Nat) :
    ∀ a, 13410 ≤ a → memC cd Bh Z0 Z1 Z2 Z3 a < 256 := by
  have h0 : ∀ x, 13410 ≤ x → M0 x < 256 := fun x _ => M0_byte x
  have hT : ∀ x, 13410 ≤ x → memT cd x < 256 := by
    unfold memT
    refine wm_hi _ _ _ _ ?_ (Or.inl (by simp [hintIn44]))
    exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ h0)))
  have hZ : ∀ x, 13410 ≤ x → memZ cd Bh x < 256 := by
    unfold memZ
    exact wm_hi _ _ _ _ (wm_hi _ _ _ _ hT (Or.inl (by have := take_len_le Bh 128; omega))) (Or.inr (map_bytes _ _))
  have hD : ∀ x, 13410 ≤ x → memD cd Bh Z0 Z1 Z2 Z3 x < 256 := by
    unfold memD
    have t0 := take_len_le Z0 3080
    have t1 := take_len_le Z1 3080
    have t2 := take_len_le Z2 3080
    have t3 := take_len_le Z3 3080
    refine wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _ hZ ?_) ?_) ?_) ?_ <;>
      exact Or.inl (by omega)
  unfold memC
  refine wm_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hD)) (Or.inr ?_)
  intro v hv
  exact shakeK_lt _ v (List.mem_of_mem_take hv)

theorem memC_str (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 : List Nat) (j : Nat) (hj : j < 136) :
    memC cd Bh Z0 Z1 Z2 Z3 (15258 + j) = (shakeK (ctIn cd)).getD j 0 := by
  have hl := shakeK_length (ctIn cd)
  unfold memC
  rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take]; omega), show 15258 + j - 15258 = j by omega,
    List.take_of_length_le (by omega)]

theorem mstore_byte (M : Nat → Nat) (c v a : Nat) (h : M a < 256) : mstore M c v a < 256 := by
  unfold mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · exact h

theorem memC_lo (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 : List Nat) (a : Nat) (h : a < 96) :
    memC cd Bh Z0 Z1 Z2 Z3 a < 256 := by
  unfold memC
  rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte
  apply mstore_byte
  rw [memD_lo _ _ _ _ _ _ _ (by omega), memZ_T _ _ _ (by omega)]
  unfold memT
  rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte; apply mstore_byte; apply mstore_byte; apply mstore_byte
  exact M0_byte a

theorem memC_facts (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 : List Nat) :
    wordAt (memC cd Bh Z0 Z1 Z2 Z3) 64 = 21794 ∧ wordAt (memC cd Bh Z0 Z1 Z2 Z3) 13410 = 32 ∧
      readMem (memC cd Bh Z0 Z1 Z2 Z3) 13442 32 = ctIn cd := by
  have e : ∀ a, a < 15258 → memC cd Bh Z0 Z1 Z2 Z3 a =
      mstore (mstore (memD cd Bh Z0 Z1 Z2 Z3) 64 21794) 13410 32 a := by
    intro a ha
    unfold memC
    rw [writeMem_out _ _ _ _ (Or.inl ha)]
  refine ⟨?_, ?_, ?_⟩
  · rw [Rec.wordAt_congr _ (mstore (memD cd Bh Z0 Z1 Z2 Z3) 64 21794) 64 (fun j hj => by
      rw [e _ (by omega), Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ (by decide)
  · rw [Rec.wordAt_congr _ (mstore (mstore (memD cd Bh Z0 Z1 Z2 Z3) 64 21794) 13410 32) 13410
      (fun j hj => e _ (by omega))]
    exact Rec.wordAt_mstore _ _ _ (by decide)
  · rw [rm_ext _ (mstore (mstore (memD cd Bh Z0 Z1 Z2 Z3) 64 21794) 13410 32) 13442 13442 32
      (fun j hj => e _ (by omega)), memD_ct]

/-- The stack at 1969 (`stC`) with its last ten entries apart. -/
def R44 (hp : Nat) : List Nat := [1090, 962, 132, hp, 258, 21380, 783, 128, 0xfdb52ce7, 0x24ad318]

theorem stC_eq (fw hp : Nat) : stC fw hp = 1 :: 15258 :: fw :: 128 :: 13410 :: 0 :: R44 hp := rfl

/-- **The challenge stage when the first block supplies the draws** (the conclusion of `ChalStage44`). -/
theorem chal_first (F : Env3) (hp hh fw mx : Nat) (I : List Nat) (Fr : Frame44 F hp hh fw mx I)
    (SC : SubCalls44 F hp fw mx L12f.img170) (Bh Z0 Z1 Z2 Z3 : List Nat) (y : Nat) (c : Poly)
    (hc : sampleEvm .l44 (signs (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y))) = some c)
    (hno : (accepted 39 217 ((shakeK (ctIn F.toEnv.cd)).drop 8)).length = 39) :
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run F ⟨1969, stC fw hp, memC F.toEnv.cd Bh Z0 Z1 Z2 Z3, (shakeK (ctIn F.toEnv.cd)).length⟩
        (shakeK (ctIn F.toEnv.cd))
        ⟨2004, [1, 0x442, 962, 132, hp, 258, 0x5384, 783, 128, 0xfdb52ce7, 0x24ad318], M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (13410 + x) = Bc.getD x 0) ∧
      ∀ a, 96 ≤ a → a < 13410 → M' a = memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 a := by
  have hl := shakeK_length (ctIn F.toEnv.cd)
  have hb := shakeK_lt (ctIn F.toEnv.cd)
  obtain ⟨M7, ⟨hKl, _, hrec⟩, hlow, _, s⟩ := stage1 Fr.code (R44 hp) (memC F.toEnv.cd Bh Z0 Z1 Z2 Z3)
    (shakeK (ctIn F.toEnv.cd)) hl hb (memC_hi _ _ _ _ _ _) (memC_str _ _ _ _ _ _) hno
  have hcall := fwd_draw_call SC _ hKl _ _ hrec
  have s2 := run_call F 2003 2004 rfl F.toEnv.gas fw 15458 128 13410 0xc08 (R44 hp) M7 136
    (shakeK (ctIn F.toEnv.cd)) (Fr.code.byte 2003 250 (by decide +kernel)) _ hcall
  have hs := tape_first44 F.toEnv.cd y c hc hno
  have eC : MLDSA.KS.L5e.drawC44 (fun i => (accepted 39 217 ((shakeK (ctIn F.toEnv.cd)).drop 8)).getD i 0)
      (fun i => Rec.sgnOf (shakeK (ctIn F.toEnv.cd)) / 2 ^ i % 2) = c := by
    funext k
    have := MLDSA.KS.R44.draw44_sample _ _ c hs k
    rw [MLDSA.KS.Rec.map_mod _ (fun v hv => hb v (List.mem_of_mem_drop hv))] at this
    exact this
  rw [eC] at s2
  have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
  rw [hBl] at s2
  refine ⟨writeMem M7 13410 ((L12e.fwdOut fun k => (transformE false c).getD k 0).take 3080),
    L12e.fwdOut fun k => (transformE false c).getD k 0, ?_, L12h.fwdOut65_ntt c, ?_, ?_⟩
  · rw [stC_eq, hl]
    exact run_trans s s2
  · intro x hx
    rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hBl]; omega), show 13410 + x - 13410 = x by omega,
      List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)]
  · intro a _ ha
    rw [wm_out _ _ _ _ (Or.inl ha), hlow a (by omega)]

end L17e
