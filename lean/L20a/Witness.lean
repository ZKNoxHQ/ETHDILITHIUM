/- SPDX-License-Identifier: MIT
   L20a: non-vacuity of the tail.

   * `rowInv44_nonvacuous`: a memory satisfying `RowInv44` (the only new Prop structure, the state of the glue before
     a kernel call).
   * `glueOK44_G3` / `glueOK44_G2` (L20a/Tail.lean) decide `glueOK44` on the deployed glues.
   * `tailSpec44G3S_fires` / `tailSpec44G2S_fires`: in L19e's deployed environment of DFQ44G3 / DFQ44G2 with the ACVP
     ML-DSA-44 key (closed, `L19e.W.env44g3_nonvacuous`), every code hypothesis of `tailSpec44G3S_of` holds and
     `TailSpec44G3S` (resp. `TailSpec44G2S`) holds, for every helper function.
   * `tail44_premises_nonvacuous`: in that environment, a memory whose stash words name the contract itself (terminal
     and helper, as the host stores them) and the key contract satisfies the three environment premises of
     `TailSpec44G3S` together (the terminal on selectors below 256, the key contract's code, the marked helper with
     `L16i.hS`). -/
import L20a.Code
import L19e.Witness
import L19e.Calls

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Q

theorem wordAt_zero44 (a : Nat) : wordAt (fun _ => 0) a = 0 := by
  rw [wordAt_eq]; exact S87.wordN_zero 32 _ a (fun _ _ => rfl)

theorem rowInv44_nonvacuous :
    RowInv44 (fun _ => 0) (fun _ => 0) (fun _ _ _ => 0) 0 (fun _ => 0) := by
  refine ⟨fun _ => by decide, ?_, fun _ _ _ _ => rfl, fun k hk => absurd hk (by omega), rfl⟩
  intro m _
  rw [wordAt_zero44]; rfl

/-- **DFQ44G3: the code hypotheses of `tailSpec44G3S_of` hold in the deployed environment, and the tail holds.** -/
theorem tailSpec44G3S_fires (Hm : List Nat → List Nat) :
    ∃ (E : Env3) (xs : Nat → Nat) (W : Deploy.Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
      L19e.Env44G L19e.G3.TOP L19e.G3.N L19e.G3.ps E xs W s L5j.K.keyLit addr dir ∧
      CodeAt E.toEnv.code 50156 glue44G3 ∧ CodeAt E.toEnv.code 50444 invCode44G ∧
      (∀ t ∈ jd44 50156, E.toEnv.jd t = true) ∧ TailSpec44G3S E L5j.K.keyLit Hm := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L19e.W.env44g3_nonvacuous
  exact ⟨E, xs, W, s, addr, dir, V, V.seg _ _ seg3_glue, V.seg _ _ seg3_inv,
    jd_of_sub _ _ jd3_sub _ (L19e.env3_jd V), tailSpec44G3S_env V _ Hm⟩

/-- **DFQ44G2: the same at 49603.** -/
theorem tailSpec44G2S_fires (Hm : List Nat → List Nat) :
    ∃ (E : Env3) (xs : Nat → Nat) (W : Deploy.Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
      L19e.Env44G L19e.G2.TOP L19e.G2.N L19e.G2.ps E xs W s L5j.K.keyLit addr dir ∧
      CodeAt E.toEnv.code 49603 glue44G2 ∧ CodeAt E.toEnv.code 49891 invCode44G ∧
      (∀ t ∈ jd44 49603, E.toEnv.jd t = true) ∧ TailSpec44G2S E L5j.K.keyLit Hm := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L19e.W.env44g2_nonvacuous
  exact ⟨E, xs, W, s, addr, dir, V, V.seg _ _ seg2_glue, V.seg _ _ seg2_inv,
    jd_of_sub _ _ jd2_sub _ (L19e.env2_jd V), tailSpec44G2S_env V _ Hm⟩

/-- The stash of the host as the tail reads it: the contract itself at 2144 (terminal) and 2176 (helper), the key
    contract at 2336. -/
def stash44 (s a : Nat) : Nat → Nat := mstore (mstore (mstore (fun _ => 0) 2144 s) 2176 s) 2336 a

theorem stash44_words (s a : Nat) (hs : s < 2 ^ 256) (ha : a < 2 ^ 256) :
    wordAt (stash44 s a) 2144 = s ∧ wordAt (stash44 s a) 2176 = s ∧ wordAt (stash44 s a) 2336 = a := by
  unfold stash44
  refine ⟨?_, ?_, ?_⟩
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_same,
      Nat.mod_eq_of_lt hs]
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_same, Nat.mod_eq_of_lt hs]
  · rw [wordAt_mstore_same, Nat.mod_eq_of_lt ha]

/-- **The environment premises of `TailSpec44G3S` hold together** in the deployed DFQ44G3 with the ACVP key, for the
    memory `stash44 s (addr 0)` and the helper function of the code `L16i.hS`. -/
theorem tail44_premises_nonvacuous :
    ∃ (E : Env3) (s : Nat) (a : Nat) (dir : Nat → List UInt8),
      (∀ x, stash44 s a x < 256) ∧
      (∀ I, I.length = 10240 → Dec.selector (cdOfL I) < 256 →
        E.toEnv.call (wordAt (stash44 s a) 2144) I = runCode QT44.termImage I) ∧
      (∀ I, E.toEnv.call (wordAt (stash44 s a) 2336) I = runCode (L19e.slabG L5j.K.keyLit ++ dir 0) I) ∧
      (∀ J, J.length + 168 < 2 ^ 256 → E.toEnv.call (wordAt (stash44 s a) 2176) (wordBytes L18b.MARK ++ J) =
        some (L16i.hS (wordBytes L18b.MARK ++ J))) ∧
      (∀ J, (L16i.hS (wordBytes L18b.MARK ++ J)).length = 136) ∧
      (∀ J, ∀ v ∈ L16i.hS (wordBytes L18b.MARK ++ J), v < 256) ∧
      TailSpec44G3S E L5j.K.keyLit L16i.hS := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L19e.W.env44g3_nonvacuous
  have hs := V.selfLt256
  obtain ⟨w1, w2, w3⟩ := stash44_words s (addr 0) hs (V.key.addrLt 0)
  have H := L19e.helperCallM_env V
  refine ⟨E, s, addr 0, dir, ?_, ?_, ?_, ?_, H.len, H.bytes, tailSpec44G3S_env V _ _⟩
  · unfold stash44
    exact mstore_bytes _ (mstore_bytes _ (mstore_bytes _ (fun _ => by decide) _ _) _ _) _ _
  · rw [w1]; exact L19e.term_env V
  · rw [w3]; exact V.slabCall
  · rw [w2]; exact H.call

end L20a
