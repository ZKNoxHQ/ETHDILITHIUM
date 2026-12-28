/- SPDX-License-Identifier: MIT
   L12i: the conclusion of L12h's `ChalStage65` when the first SHAKE256 block of c~ supplies the 49 draws.

   `memC_hi`: the memory at pc 2417 holds bytes from 16490 on (the answers of the hint and z calls, which may be
   any numbers in this model, sit below). `chal_first`: from 2417, the first-block stage (`stage1`), the forward
   kernel's answer on the draw record (`fwd_draw_call`) and the call at 2451 reach 2452 with the forward NTT of the
   challenge c of nist-lean (`tape_first`, KS `draw_sample`) at 16490, the memory below 16490 unchanged. -/
import L12i.Stage
import L12i.Tape
import L12h.Accept

set_option autoImplicit false

namespace L12i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L12 L12b L12g L12h
open MLDSA.KS.Dec (accepted drawC draw_sample)
open MLDSA.KS.Q (wm_in wm_out)

theorem wm_hi (M : Nat → Nat) (lo a : Nat) (o : List Nat) (hM : ∀ x, lo ≤ x → M x < 256)
    (ho : a + o.length ≤ lo ∨ ∀ v ∈ o, v < 256) : ∀ x, lo ≤ x → writeMem M a o x < 256 := by
  intro x hx
  by_cases h : a ≤ x ∧ x < a + o.length
  · rw [wm_in _ _ _ _ h.1 h.2]
    rcases ho with ho | ho
    · omega
    · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
      exact ho _ (List.getElem_mem _)
  · rw [wm_out _ _ _ _ (by omega)]; exact hM x hx

theorem map_bytes (f : Nat → UInt8) (n : Nat) : ∀ v ∈ (List.range n).map (fun i => (f i).toNat), v < 256 := by
  intro v hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
  exact UInt8.toNat_lt _

theorem take_len_le (L : List Nat) (n : Nat) : (L.take n).length ≤ n := by
  rw [List.length_take]; exact Nat.min_le_left _ _

/-- The memory at 2417 holds bytes from 16490 on. -/
theorem memC_hi (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) :
    ∀ a, 16490 ≤ a → memC cd Bh Z0 Z1 Z2 Z3 Z4 a < 256 := by
  have h0 : ∀ x, 16490 ≤ x → M0 x < 256 := fun x _ =>
    MLDSA.KS.Rec.mstore_lt (fun _ => 0) 64 128 (fun _ => show (0 : Nat) < 256 by decide) x
  have hT : ∀ x, 16490 ≤ x → memT cd x < 256 := by
    unfold memT
    refine wm_hi _ _ _ _ ?_ (Or.inr (map_bytes _ _))
    exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ h0)))
  have hZ : ∀ x, 16490 ≤ x → memZ cd Bh x < 256 := by
    unfold memZ
    exact wm_hi _ _ _ _ (wm_hi _ _ _ _ hT (Or.inl (by have := take_len_le Bh 192; omega))) (Or.inr (map_bytes _ _))
  have hD : ∀ x, 16490 ≤ x → memD cd Bh Z0 Z1 Z2 Z3 Z4 x < 256 := by
    unfold memD
    have t0 := take_len_le Z0 3080
    have t1 := take_len_le Z1 3080
    have t2 := take_len_le Z2 3080
    have t3 := take_len_le Z3 3080
    have t4 := take_len_le Z4 3080
    refine wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _ hZ ?_) ?_) ?_) ?_) ?_ <;>
      exact Or.inl (by omega)
  unfold memC
  refine wm_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hD)) (Or.inr ?_)
  intro v hv
  exact MLDSA.KS.Host.shakeK_lt _ v (List.mem_of_mem_take hv)

theorem memC_str (cd : Nat → UInt8) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) (j : Nat) (hj : j < 136) :
    memC cd Bh Z0 Z1 Z2 Z3 Z4 (18338 + j) = (MLDSA.KS.Host.shakeK (ctIn cd)).getD j 0 := by
  have hl := MLDSA.KS.Host.shakeK_length (ctIn cd)
  unfold memC
  rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take]; omega), show 18338 + j - 18338 = j by omega,
    List.take_of_length_le (by omega)]

/-- The stack at 2417 (`stC`) with its last ten entries apart. -/
def R65 (hp : Nat) : List Nat := [1090, 898, 132, hp, 258, 38276, 783, 128, 0xfdb52ce7, 0x24ad318]

theorem stC_eq (fw hp : Nat) : stC fw hp = 1 :: 18338 :: fw :: 128 :: 16490 :: 0 :: R65 hp := rfl

/-- **The challenge stage when the first block supplies the draws** (the conclusion of `ChalStage65`). -/
theorem chal_first (F : Env3) (hp hh fw mx : Nat) (I : List Nat) (Fr : Frame65 F hp hh fw mx I)
    (SC : SubCalls65 F hp fw mx L12f.img170) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) (y : Nat) (c : Poly)
    (hc : sampleEvm .l65 (signs (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y))) = some c)
    (hno : (accepted 49 207 ((MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).drop 8)).length = 49) :
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run F ⟨2417, stC fw hp, memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4, (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).length⟩
        (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd))
        ⟨2452, [1, 0x442, 898, 132, hp, 258, 0x9584, 783, 128, 0xfdb52ce7, 0x24ad318], M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (16490 + x) = Bc.getD x 0) ∧
      ∀ a, 96 ≤ a → a < 16490 → M' a = memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4 a := by
  have hl := MLDSA.KS.Host.shakeK_length (ctIn F.toEnv.cd)
  have hb := MLDSA.KS.Host.shakeK_lt (ctIn F.toEnv.cd)
  obtain ⟨M7, ⟨hKl, _, hrec⟩, hlow, _, s⟩ := stage1 Fr.code (R65 hp) (memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 Z4)
    (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)) hl hb (memC_hi _ _ _ _ _ _ _) (memC_str _ _ _ _ _ _ _) hno
  have hcall := fwd_draw_call SC _ hKl _ _ hrec
  have s2 := run_call F 2451 2452 rfl F.toEnv.gas fw 18538 128 16490 0xc08 (R65 hp) M7 136
    (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)) (Fr.code.byte 2451 250 (by decide +kernel)) _ hcall
  have hs := tape_first F.toEnv.cd y c hc hno
  have eC : drawC (fun i => (accepted 49 207 ((MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).drop 8)).getD i 0)
      (fun i => MLDSA.KS.Rec.sgnOf (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)) / 2 ^ i % 2) = c := by
    funext k
    have := draw_sample _ _ c hs k
    rw [MLDSA.KS.Rec.map_mod _ (fun v hv => hb v (List.mem_of_mem_drop hv))] at this
    exact this
  rw [eC] at s2
  have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
  rw [hBl] at s2
  refine ⟨writeMem M7 16490 ((L12e.fwdOut fun k => (transformE false c).getD k 0).take 3080),
    L12e.fwdOut fun k => (transformE false c).getD k 0, ?_, fwdOut65_ntt c, ?_, ?_⟩
  · rw [stC_eq, hl]
    exact run_trans s s2
  · intro x hx
    rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hBl]; omega), show 16490 + x - 16490 = x by omega,
      List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)]
  · intro a _ ha
    rw [wm_out _ _ _ _ (Or.inl ha), hlow a (by omega)]

end L12i
