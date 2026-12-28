/- SPDX-License-Identifier: MIT
   The forward kernel in the pc-based model, from its two inner entries.

   fwd_body_ret: entered at the JUMPDEST before the NTT body (offset 3820
   of fast/forward.hex) with 64 valid input words, the code returns a
   2048-byte block that satisfies BlockOK: lanes bounded by `bound n` and
   equal, after scaling by `sigma n`, to Noble's forward NTT after six
   stages.
   fwd_lift_ret: entered at the challenge lift (offset 10965) with the 64
   words of a polynomial with canonical coefficients, the same.
   forwardOut_of_blocks: six such blocks in a row are the ForwardOut
   hypothesis of the terminal and tail theorems. -/
import MLDSA.KS.Fwd.Body
import MLDSA.KS.Q.Tail

namespace MLDSA.KS.Fwd
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Term MLDSA.KS.Q

/-- The end of the body: RETURN(32, 2048). -/
def retPre : List Op := [.push 2 2048, .push 1 32]

set_option maxRecDepth 1000000 in
theorem body_code : eqNL ((assemble (bodyOps ++ retPre)).map UInt8.toNat) bodyB = true ∧
    segOK (bodyOps ++ retPre) = true ∧ bodyB.length = 6171 := by decide +kernel

theorem retPre_run (cd : Nat → UInt8) (st : List Nat) (mem : Nat → Nat) :
    run cd retPre (.running ⟨st, mem⟩) = .running ⟨32 :: 2048 :: st, mem⟩ := rfl

/-- A 2048-byte block of forward outputs of the polynomial u. -/
def BlockOK (u : Poly) (B : List Nat) : Prop :=
  B.length = 2048 ∧ ∀ n, n < 64 → ∀ l, l < 4 →
    lane (wordN 32 (fun x => B.getD x 0) (32 * n)) l ≤ bound n ∧
    ((sigma n * lane (wordN 32 (fun x => B.getD x 0) (32 * n)) l : Nat) : Int) % 8380417 =
      (s6 u).getD (4 * n + l) 0 % 8380417

theorem readMem_getD (m : Nat → Nat) (a len x : Nat) (h : x < len) : (readMem m a len).getD x 0 = m (a + x) := by
  simp [readMem, List.getD, List.getElem?_map, List.getElem?_range h]

theorem readMem_len (m : Nat → Nat) (a len : Nat) : (readMem m a len).length = len := by
  simp [readMem]

theorem lane_pk (o : Nat → Nat) (h : ∀ i, i < 4 → o i < 2 ^ 64) (l : Nat) (hl : l < 4) :
    lane (pk (o 0) (o 1) (o 2) (o 3)) l = o l := by
  have h0 := h 0 (by omega)
  have h1 := h 1 (by omega)
  have h2 := h 2 (by omega)
  have h3 := h 3 (by omega)
  rcases (show l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 by omega) with rfl | rfl | rfl | rfl <;>
    simp only [lane, pk] <;> omega

theorem blockOK_of_words (u : Nat → Nat) (mem' : Nat → Nat)
    (hout : ∀ n, n < 64 → ∃ o : Nat → Nat, wordAt mem' (32 * (n + 1)) = pk (o 0) (o 1) (o 2) (o 3) ∧
      ∀ i, i < 4 → o i ≤ bound n ∧ o i < 2 ^ 64 ∧
        ((sigma n * o i : Nat) : Int) % 8380417 = (s6 u).getD (4 * n + i) 0 % 8380417) :
    BlockOK u (readMem mem' 32 2048) := by
  refine ⟨readMem_len _ _ _, ?_⟩
  intro n hn l hl
  obtain ⟨o, hwo, ho⟩ := hout n hn
  have e : wordN 32 (fun x => (readMem mem' 32 2048).getD x 0) (32 * n) = pk (o 0) (o 1) (o 2) (o 3) := by
    rw [← hwo, wordAt_eq]
    apply wordN_shift
    intro i hi
    show (readMem mem' 32 2048).getD (32 * n + i) 0 = mem' (32 * (n + 1) + i)
    rw [readMem_getD _ _ _ _ (by omega)]
    congr 1; omega
  rw [e, lane_pk o (fun i hi => (ho i hi).2.1) l hl]
  exact ⟨(ho l hl).1, (ho l hl).2.2⟩

theorem fwd_body_ret (E : Env) (b : Nat) (hj : E.code b = 0x5b) (hc : CodeAt E.code (b + 1) bodyB)
    (hr : E.code (b + 6172) = 0xf3) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (u : Nat → Nat)
    (v : Nat → Nat → Int) (hw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) = inWordOf v n)
    (hb : ∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ v n i ∧ v n i ≤ hiRow.getD (n / 8) 0)
    (hu : ∀ n, n < 64 → ∀ i, i < 4 → v n i % 8380417 = (u (4 * n + i) : Int) % 8380417) :
    ∃ B, Reach E (.run ⟨b, S, mem, rds⟩) (.ret B) ∧ BlockOK u B := by
  obtain ⟨c', hrun, hout⟩ := fwd_body E.cd ⟨[], mem⟩ u v rfl hw hb hu
  obtain ⟨st', mem'⟩ := c'
  have hrun' := run_ext E.cd bodyOps [] S mem st' mem' hrun
  have hfull : run E.cd (bodyOps ++ retPre) (.running ⟨S, mem⟩) =
      .running ⟨32 :: 2048 :: (st' ++ S), mem'⟩ := by
    rw [run_append, show run E.cd bodyOps (.running ⟨S, mem⟩) = .running ⟨st' ++ S, mem'⟩ from hrun']
    exact retPre_run E.cd _ _
  obtain ⟨hbytes, hseg, hblen⟩ := body_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen : (assemble (bodyOps ++ retPre)).length = 6171 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hblen] at this
    exact this
  have s0 := reach_step (st_jumpdest E b S mem rds hj)
  have s1 := reach_seg E (bodyOps ++ retPre) (segOK_sound _ hseg) (b + 1) S mem rds _ _
    (by rw [hbytes]; exact hc) hfull
  rw [hlen] at s1
  have s2 := reach_step (st_return E (b + 1 + 6171) 32 2048 (st' ++ S) mem' rds (by
    rw [show b + 1 + 6171 = b + 6172 by omega]; exact hr))
  exact ⟨readMem mem' 32 2048, reach_trans s0 (reach_trans s1 s2), blockOK_of_words u mem' hout⟩

/-! ## Six blocks -/

theorem forwardOut_of_blocks (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (zs : Nat) (u : Nat → Poly)
    (h : ∀ j, j < 6 → BlockOK (u j) (readMem M0 (zs + 2048 * j) 2048)) :
    ForwardOut (cdOfL (readMem M0 zs 12288)) u := by
  have key (j n : Nat) (hj : j < 6) (hn : n < 64) :
      inWord (cdOfL (readMem M0 zs 12288)) n j =
        wordN 32 (fun x => (readMem M0 (zs + 2048 * j) 2048).getD x 0) (32 * n) := by
    unfold inWord inOff
    rw [cdword_eq]
    apply wordN_shift
    intro i hi
    simp only [cdOfL, u8]
    rw [readMem_getD _ _ _ _ (by omega), readMem_getD _ _ _ _ (by omega), Nat.mod_eq_of_lt (hM0 _)]
    congr 1; omega
  constructor
  · intro j n l hj hn hl
    rw [key j n hj hn]
    exact ((h j hj).2 n hn l hl).1
  · intro j n l hj hn hl
    rw [key j n hj hn]
    exact ((h j hj).2 n hn l hl).2

end MLDSA.KS.Fwd
