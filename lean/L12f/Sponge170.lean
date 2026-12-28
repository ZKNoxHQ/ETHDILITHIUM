/- SPDX-License-Identifier: MIT
   L12f: the sponge path of the generic helper. For an input `I` of bytes whose length is not 800 (and below
   2^32), the run from pc 0 returns `shakeK I` (SHAKE256 with 136 output bytes, the host specification of L2).

   The loop invariant at LOOP (22252, empty stack) after `j` full blocks: the memory holds bytes, the clean lanes
   0..24 are `chainS keccakF I j` (L2c), and the offset word at 1024 is `136 j`. -/
import L12f.Step170
import MLDSA.KS.Helper.T.Absorb

set_option autoImplicit false

namespace L12f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Helper MLDSA.KS.Host MLDSA.KS.Q

set_option maxRecDepth 20000 in
theorem wordAt_zero170 (a : Nat) : wordAt (fun _ => 0) a = 0 := by
  unfold wordAt
  generalize List.range 32 = l
  induction l with
  | nil => rfl
  | cons x l ih => simp only [List.foldl_cons, Nat.zero_mul, Nat.add_zero]; exact ih

theorem wsub_eq (a b : Nat) (hb : b ≤ a) (ha : a < 2 ^ 256) : wsub a b = a - b := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show b < 2 ^ 256 by omega), show a + (2 ^ 256 - b) = (a - b) + 2 ^ 256 by omega,
    Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

theorem wadd136 (x : Nat) (hx : x + 136 < 2 ^ 256) : wadd 136 x = x + 136 := by
  unfold wadd W
  rw [Nat.mod_eq_of_lt (by omega)]
  omega

theorem lanes_keep (M M' : Nat → Nat) (h : ∀ x, x < 800 → M' x = M x) (l : Nat) (hl : l < 25) :
    wordAt M' (32 * l) = wordAt M (32 * l) :=
  word_congr M' M _ _ (fun j hj => h _ (by omega))

theorem off_keep (M M' : Nat → Nat) (h : ∀ x, 1024 ≤ x → x < 1056 → M' x = M x) :
    wordAt M' 1024 = wordAt M 1024 :=
  word_congr M' M _ _ (fun j hj => h _ (by omega) (by omega))

theorem rm_wm (M : Nat → Nat) (a : Nat) (L : List Nat) : readMem (writeMem M a L) a L.length = L :=
  rm_of_getD _ _ _ _ rfl (fun i hi => by rw [wm_in _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left])

theorem cdBytes_full (E : Env3) (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hcd : E.toEnv.cd = cdOfL I) (off : Nat)
    (h : off + 136 ≤ I.length) : cdBytes E off 136 = (I.drop off).take 136 := by
  apply List.ext_getElem (by simp [cdBytes]; omega)
  intro i h1 h2
  simp only [cdBytes, List.getElem_map, List.getElem_range, List.getElem_take, List.getElem_drop, hcd, cdOfL]
  rw [UInt8.toNat_ofNat', List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by simp [cdBytes] at h1; omega),
    Option.getD_some]
  exact Nat.mod_eq_of_lt (hI _ (List.getElem_mem _))

theorem chainS_lt (I : List Nat) : ∀ (j l : Nat), chainS keccakF I j l < 2 ^ 64
  | 0, _ => by show 0 < 2 ^ 64; decide
  | _ + 1, l => keccakF_lt _ l

/-- The loop invariant after `j` blocks. -/
def Inv170 (I : List Nat) (j : Nat) (M : Nat → Nat) : Prop :=
  (∀ a, M a < 256) ∧ (∀ l, l < 25 → wordAt M (32 * l) = chainS keccakF I j l) ∧ wordAt M 1024 = 136 * j

/-- **The loop**: from LOOP with the invariant after `j` blocks, `j + d` the number of full blocks, the frame
    returns `shakeK I`. -/
theorem loop170 (E : Env3) (hE : HCode E jds170) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (hn : I.length < 2 ^ 32) (h800 : I.length ≠ 800)
    (rds : Nat) (buf : List Nat) :
    ∀ (d j : Nat) (M : Nat → Nat), j + d = I.length / 136 → Inv170 I j M →
      RunEnd E ⟨22252, [], M, rds⟩ buf (.ret (shakeK I)) := by
  have hz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0 := by
    intro i hi
    rw [hcd]
    unfold cdOfL
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by omega)]
    rfl
  have hsz' : E.cdsize < 2 ^ 256 := by rw [hsz]; omega
  have h800' : E.cdsize ≠ 800 := by rw [hsz]; exact h800
  intro d
  induction d with
  | zero =>
    intro j M hj ⟨hM, hl, ho⟩
    rw [Nat.add_zero] at hj
    subst hj
    have hw : wsub E.cdsize (wordAt M 1024) = I.length - 136 * (I.length / 136) := by
      rw [ho, hsz, wsub_eq _ _ (Nat.mul_div_le _ _) (by omega)]
    have hlt : I.length - 136 * (I.length / 136) < 136 := by omega
    have s := loop_last E hE M rds buf (by rw [hw]; exact hlt)
    rw [hw, ho] at s
    obtain ⟨hP1, hP2, hP3⟩ := pad170 E I hI hcd M hM (136 * (I.length / 136)) hlt
    generalize padM (writeMem M 864 (cdBytes E (136 * (I.length / 136)) 136)) (I.length - 136 * (I.length / 136))
      = P at s hP1 hP2 hP3
    obtain ⟨M2, hM2, hl2, ho2, r2⟩ := absorb_step E hE hz rds buf P hP2 (chainS keccakF I (I.length / 136))
      (fun l hl' => ⟨by rw [lanes_keep M P (fun x hx => hP3 x (Or.inl (by omega))) l hl', hl l hl'],
        chainS_lt I _ l⟩)
    rw [hP1, ← absorb_chain keccakF I] at hl2
    have ho2' : wordAt M2 1024 = 136 * (I.length / 136) := by
      rw [off_keep P M2 ho2, ← ho]
      exact off_keep M P (fun x h1 _ => hP3 x (Or.inr (by omega)))
    have s3 := cont_squeeze E hE h800' hsz' M2 rds buf (by rw [ho2', hsz, wsub_eq _ _ (Nat.mul_div_le _ _) (by omega)]; exact hlt)
    exact run_end (run_trans s (run_trans r2 s3))
      (squeeze_run E hE M2 hM2 (absorb keccakF I) (fun l hl' => ⟨hl2 l hl', by rw [absorb_chain]; exact keccakF_lt _ l⟩) _
        (Rec.wordAt_lt _ _ hM2) rds buf)
  | succ d ih =>
    intro j M hj ⟨hM, hl, ho⟩
    have hk : 136 * j + 136 ≤ I.length := by
      have := Nat.mul_div_le I.length 136
      omega
    have hw : wsub E.cdsize (wordAt M 1024) = I.length - 136 * j := by
      rw [ho, hsz, wsub_eq _ _ (by omega) (by omega)]
    have s := loop_full E hE M rds buf (by rw [hw]; omega)
    rw [ho, cdBytes_full E I hI hcd _ hk] at s
    have hcv : ∀ v ∈ (I.drop (136 * j)).take 136, v < 256 :=
      fun v hv => hI v (List.mem_of_mem_drop (List.mem_of_mem_take hv))
    have hlen : ((I.drop (136 * j)).take 136).length = 136 := by simp; omega
    generalize hB : (I.drop (136 * j)).take 136 = B at s hcv hlen
    have hM0 : ∀ a, writeMem M 864 B a < 256 := writeMem_lt M hM 864 B hcv
    have hout : ∀ x, x < 864 ∨ 1000 ≤ x → writeMem M 864 B x = M x := fun x hx => wm_out _ _ _ _ (by omega)
    obtain ⟨M2, hM2, hl2, ho2, r2⟩ := absorb_step E hE hz rds buf (writeMem M 864 B) hM0 (chainS keccakF I j)
      (fun l hl' => ⟨by rw [lanes_keep M _ (fun x hx => hout x (Or.inl (by omega))) l hl', hl l hl'],
        chainS_lt I _ l⟩)
    have hrB : readMem (writeMem M 864 B) 864 136 = B := by rw [← hlen]; exact rm_wm M 864 B
    rw [hrB, ← hB] at hl2
    have ho2' : wordAt M2 1024 = 136 * j := by
      rw [off_keep _ M2 ho2, ← ho]
      exact off_keep M _ (fun x h1 _ => hout x (Or.inr (by omega)))
    have s3 := cont_next E hE h800' hsz' M2 rds buf
      (by rw [ho2', hsz, wsub_eq _ _ (by omega) (by omega)]; omega)
    rw [ho2', wadd136 _ (by omega)] at s3
    refine run_end (run_trans s (run_trans r2 s3)) (ih (j + 1) _ (by omega) ⟨Rec.mstore_lt _ _ _ hM2, ?_, ?_⟩)
    · intro l hl'
      rw [lanes_keep M2 _ (fun x hx => Rec.mstore_out _ _ _ _ (by omega)) l hl', hl2 l hl']
      rfl
    · rw [Rec.wordAt_mstore _ _ _ (by omega)]
      omega

/-- **The generic helper on any input of length other than 800**: the run from pc 0 returns `shakeK I`. -/
theorem helper170_shake (E : Env3) (hE : HCode E jds170) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (hn : I.length < 2 ^ 32) (h800 : I.length ≠ 800)
    (rds : Nat) (buf : List Nat) : RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  have s := to_sponge E hE (by rw [hsz]; omega) (by rw [hsz]; exact h800) (fun _ => 0) rds buf
  refine run_end s (loop170 E hE I hI hcd hsz hn h800 rds buf (I.length / 136) 0 _ (by omega)
    ⟨Rec.mstore_lt _ _ _ (fun _ => by decide), fun l hl => ?_, ?_⟩)
  · rw [lanes_keep (fun _ => 0) _ (fun x hx => Rec.mstore_out _ _ _ _ (by omega)) l hl, wordAt_zero170]
    rfl
  · rw [Rec.wordAt_mstore _ _ _ (by decide)]

end L12f
