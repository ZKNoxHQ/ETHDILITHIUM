/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/Ctx.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: calldata contexts behind the marker word. On the SHAKE route of DFQ65G2/G3 the input J of the helper sits
   behind the 32-byte marker word: the frame's calldata is `wordBytes markG ++ J` and its size |J| + 32. The
   contexts are L2c's `relCtx` with the window moved up by 32 bytes (`relG`): the bytes of J are atoms, the bytes of
   the marker word are known where the code needs them: it reads words that straddle the marker (CALLDATALOAD at
   31) and relies on byte 31 of the marker being zero (`markG = 0xface6504 << 224`). `ρL_mark`: the valuation of the moved window on the frame's calldata
   is the valuation of the window on `cdOfL J`, so the descriptions of L2b/L2c/L2d (`ρI J`, `ρL … (cdOfL J) base`)
   are kept. -/
import MLDSA.KS.Helper.S.Fresh
import MLDSA.KS.Helper.T.Rel
import MLDSA.KS.Q.GlueG2

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q

theorem markG_len : (wordBytes markG).length = 32 := by simp [wordBytes]

theorem cd_mark (J : List Nat) (a : Nat) : cdOfL (wordBytes markG ++ J) (a + 32) = cdOfL J a := by
  unfold cdOfL
  have h : (wordBytes markG).length ≤ a + 32 := by rw [markG_len]; omega
  simp only [List.getD_eq_getElem?_getD, List.getElem?_append_right h, markG_len, Nat.add_sub_cancel]

theorem cdOfL_zero (I : List Nat) (j : Nat) (hj : I.length ≤ j) : cdOfL I j = 0 := by
  unfold cdOfL
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none hj]
  rfl

/-- Byte a + k of the calldata at byte k of a word, behind the marker: bytes 4 to 31 of the marker word are zero
    (`markG = 0xface6504 << 224`), bytes 0 to 3 unknown, the rest as in L2c's `relRun` with the window at 32. -/
def relRunG (o w : Nat) (zero : Option Nat) (base a k : Nat) : Seg :=
  if a + k < 32 then (if 4 ≤ a + k then (8, c0) else (8, none))
  else relRun o w (zero.map (· + 32)) (base + 32) a k

/-- L2c's window `relCtx` moved behind the marker word. -/
def relG (o w : Nat) (zero : Option Nat) (base : Nat) : SCtx :=
  ⟨fun a => some (mergeS ((List.range 32).map (relRunG o w zero base a))), zero.map (· + 32)⟩

theorem ρL_mark (o : Nat) (A : Nat → Nat) (J : List Nat) (base : Nat) :
    ρL o A (cdOfL (wordBytes markG ++ J)) (base + 32) = ρL o A (cdOfL J) base := by
  funext α
  unfold ρL
  split
  · rfl
  · rw [show base + 32 + (α - o) / 8 = (base + (α - o) / 8) + 32 by omega, cd_mark]

theorem markG_byte (J : List Nat) (j : Nat) (h1 : 4 ≤ j) (h2 : j < 32) : cdOfL (wordBytes markG ++ J) j = 0 := by
  unfold cdOfL
  rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by rw [markG_len]; exact h2)]
  have : ∀ i, i < 28 → ((wordBytes markG)[i + 4]?).getD 0 = 0 := by decide
  rw [show j = (j - 4) + 4 by omega, this (j - 4) (by omega)]
  rfl

theorem relG_ok (o w : Nat) (ho : o % 64 = 0) (hw : o + 8 * w ≤ 4096) (A : Nat → Nat) (E : Env3) (J : List Nat)
    (hcd : E.toEnv.cd = cdOfL (wordBytes markG ++ J)) (hsz : E.cdsize = J.length + 32) (zero : Option Nat)
    (base : Nat) (hz : ∀ m, zero = some m → J.length = m) :
    CtxOK (ρL o A (cdOfL J) base) E (relG o w zero base) := by
  have hz' : ∀ m, zero.map (· + 32) = some m → E.cdsize = m ∧ ∀ j, m ≤ j → E.toEnv.cd j = 0 := by
    intro m h
    obtain ⟨m0, h0, rfl⟩ := Option.map_eq_some_iff.1 h
    have e := hz m0 h0
    refine ⟨by rw [hsz, e], fun j hj => ?_⟩
    rw [hcd]
    exact cdOfL_zero _ j (by simp only [List.length_append, markG_len]; omega)
  rw [← ρL_mark, ← hcd]
  refine ⟨fun n h => (hz' n h).1, fun a wd h => ?_⟩
  simp only [relG, Option.some.injEq] at h
  subst h
  have hL : ∀ s ∈ (List.range 32).map (relRunG o w zero base a), s.1 = 8 := by
    intro s hs
    obtain ⟨k, _, rfl⟩ := List.mem_map.1 hs
    unfold relRunG relRun relAtom; split <;> (try split) <;> (try split) <;> (try split) <;> rfl
  have hw1 : wlen ((List.range 32).map (relRunG o w zero base a)) = 256 := by rw [wlen_eight _ hL]; simp
  have hs : SegsOK (ρL o A E.toEnv.cd (base + 32)) (wbit (cdword E.toEnv.cd a)) 0
      ((List.range 32).map (relRunG o w zero base a)) := by
    rw [segsOK_iff]
    intro p hp
    rw [hw1] at hp
    rw [Nat.zero_add, cellAt_eight _ p hL (by simp; omega), List.getD_eq_getElem?_getD, List.getElem?_map,
      List.getElem?_range (by omega)]
    simp only [Option.map_some, Option.getD_some]
    rw [wbit_cdw _ _ _ hp]
    have hatom : cellOK (posV (ρL o A E.toEnv.cd (base + 32)) p) ((E.toEnv.cd (a + p / 8)).toNat.testBit (7 - p % 8))
        (relAtom o w (base + 32) a (p / 8)).2 := by
      unfold relAtom
      split
      · next hin =>
        simp only [cellOK]
        rw [atomAt_eval _ _ _ (by unfold NB; omega)]
        have e : atomAt p (o + 64 * ((a + p / 8 - (base + 32)) / 8) +
            (8 * ((a + p / 8 - (base + 32)) % 8) + 8 * (p / 8) + 7) % 64) =
            o + 8 * (a + p / 8 - (base + 32)) + (7 - p % 8) := by unfold atomAt; omega
        rw [e]
        unfold ρL
        rw [if_neg (by omega), show (o + 8 * (a + p / 8 - (base + 32)) + (7 - p % 8) - o) / 8 = a + p / 8 - (base + 32) by omega,
          show (o + 8 * (a + p / 8 - (base + 32)) + (7 - p % 8) - o) % 8 = 7 - p % 8 by omega,
          show base + 32 + (a + p / 8 - (base + 32)) = a + p / 8 by omega]
      · trivial
    unfold relRunG
    split
    · next hlt =>
      split
      · next hge =>
        rw [cellOK_c0, hcd, markG_byte J _ hge hlt]
        exact Nat.zero_testBit _
      · trivial
    · unfold relRun
      cases zero with
      | none => exact hatom
      | some m =>
        simp only [Option.map_some]
        split
        · next hle =>
          rw [cellOK_c0, (hz' (m + 32) rfl).2 _ hle]
          simp
        · exact hatom
  obtain ⟨m1, m2⟩ := mergeS_ok _ _ _ 0 hs
  exact ⟨Row.cdword_lt _ _, by rw [m2, hw1], m1⟩

/-- The input of L2b (`cdCtx`), behind the marker: the window of n bytes at 32, zero from 32 + n on. -/
def cdCtxG (n : Nat) : SCtx := relG 0 136 (some n) 0

theorem ρL_bytes (A : Nat → Nat) (J : List Nat) (hJ : ∀ v ∈ J, v < 256) : ρL 0 A (cdOfL J) 0 = ρI J := by
  funext α
  unfold ρL ρI
  rw [if_neg (by omega), Nat.zero_add, Nat.sub_zero, cdOfL_byte J hJ]

theorem cdCtxG_ok (J : List Nat) (hJ : ∀ v ∈ J, v < 256) (hn : J.length < 136) (E : Env3)
    (hcd : E.toEnv.cd = cdOfL (wordBytes markG ++ J)) (hsz : E.cdsize = J.length + 32) :
    CtxOK (ρI J) E (cdCtxG J.length) := by
  have := relG_ok 0 136 (by decide) (by decide) (fun _ => 0) E J hcd hsz (some J.length) 0
    (fun m h => by simp only [Option.some.injEq] at h; exact h)
  rwa [ρL_bytes _ J hJ] at this

end MLDSA.KS.Helper.GS
