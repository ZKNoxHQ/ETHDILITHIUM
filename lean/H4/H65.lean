/- SPDX-License-Identifier: MIT
   The helper of ML-DSA-44 and 65 on w1 || hint || transcript, for a transcript shorter than 128 bytes.

   mu is SHAKE256(transcript, 64). The helper returns 48 bytes, 16 zeros and the word `differ`, which is
   zero if and only if the hint is `hint65 (mu || w1)`; the 48 bytes are then SHAKE256(mu || w1, 48). -/
import H4.Spec
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-- The hint of a message of seven blocks: the states that enter permutations 2, 4 and 6. -/
def hint65 (M : List Nat) : List Nat := encHint fun k => stI keccakF M (2 * k)

/-- What the helper of 44 and 65 returns. -/
structure Out65 (M H out : List Nat) : Prop where
  len : out.length = 96
  lt : ∀ v ∈ out, v < 256
  differ : wordAt (fun x => out.getD x 0) 64 = 0 ↔ H = hint65 M
  zeros : ∀ j, 48 ≤ j → j < 64 → out.getD j 0 = 0
  digest : H = hint65 M → ∀ j, j < 48 → out.getD j 0 = (shakeP keccakF M 48).getD j 0

theorem short_absorb (T : List Nat) (h : T.length < 128) : absorb keccakF T = keccakF (blkS (padBlock T)) := by
  rw [absorb_stI, show T.length / 136 = 0 by omega]
  show keccakF (xorBlock (fun _ => 0) (blk T 1)) = _
  rw [xorBlock_zero]
  unfold blk
  rw [if_neg (by omega)]
  rfl

theorem laneOf_append (a b : List Nat) (i : Nat) (h : 8 * i + 8 ≤ a.length) : laneOf (a ++ b) i = laneOf a i := by
  apply le64_congr
  intro t ht
  show (a ++ b).getD _ 0 = a.getD _ 0
  rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by omega), List.getD_eq_getElem?_getD]

theorem laneOf_take (a : List Nat) (n i : Nat) (h : 8 * i + 8 ≤ n) : laneOf (a.take n) i = laneOf a i := by
  apply le64_congr
  intro t ht
  show (a.take n).getD _ 0 = a.getD _ 0
  rw [List.getD_eq_getElem?_getD, List.getElem?_take_of_lt (by omega), List.getD_eq_getElem?_getD]

/-- The eight lanes of mu in the first block. -/
theorem blk1_mu (S : State) (hS : ∀ i, S i < 2^64) (w : List Nat) (hw : 72 ≤ w.length) (i : Nat) (hi : i < 8) :
    blkS (blk (squeeze S 64 ++ w) 1) i = S i := by
  unfold blkS blk
  rw [if_pos (by omega), if_pos (by rw [List.length_append, squeeze_length]; omega)]
  show laneOf ((List.drop 0 _).take 136) i = _
  rw [List.drop_zero, laneOf_take _ _ _ (by omega), laneOf_append _ _ _ (by rw [squeeze_length]; omega),
    laneOf_squeeze S hS 64 i (by omega)]

/-- The state after the first block, as pass 2 receives it: lanes of mu from pass 1, the rest from the message. -/
theorem first_state (S : State) (hS : ∀ i, S i < 2^64) (w : List Nat) (hw : 72 ≤ w.length) (i : Nat) :
    (if i < 8 then S i else blkS (blk (squeeze S 64 ++ w) 1) i) = stI keccakF (squeeze S 64 ++ w) 1 i := by
  show _ = xorBlock (fun _ => 0) _ i
  rw [xorBlock_zero]
  split
  · rename_i h; exact (blk1_mu S hS w hw i h).symm
  · rfl

/-- The 96 bytes returned, from the memory. -/
theorem out65_of (M H : List Nat) (S : State) (m : Nat → Nat) (hm : ∀ x, m x < 256)
    (D1 : ∀ y, y < 32 → m (800 + y) = if 0 + y / 8 < 6 then (squeeze S 136).getD (8 * 0 + y) 0 else 0)
    (D2 : ∀ y, y < 32 → m (832 + y) = if 4 + y / 8 < 6 then (squeeze S 136).getD (8 * 4 + y) 0 else 0)
    (hd : wordAt m 864 = 0 ↔ H = hint65 M) (hS : H = hint65 M → S = absorb keccakF M) :
    Out65 M H (readMem m 800 96) := by
  constructor
  · exact rm_length _ _ _
  · intro v hv
    obtain ⟨x, _, rfl⟩ := List.mem_map.mp hv
    exact hm _
  · have e : wordAt (fun x => (readMem m 800 96).getD x 0) 64 = wordAt m 864 := by
        rw [wordAt_eq, wordAt_eq]
        apply wordN_shift
        intro i hi
        show (readMem m 800 96).getD (64 + i) 0 = _
        rw [rm_getD _ _ _ _ (by omega), show 800 + (64 + i) = 864 + i by omega]
    rw [e]; exact hd
  · intro j h1 h2
    rw [rm_getD _ _ _ _ (by omega), show 800 + j = 832 + (j - 32) by omega, D2 _ (by omega), if_neg (by omega)]
  · intro h j hj
    have e := hS h
    subst e
    unfold shakeP
    rw [rm_getD _ _ _ _ (by omega), squeeze_getD _ _ _ hj]
    by_cases h32 : j < 32
    · rw [D1 j h32, if_pos (by omega), squeeze_getD _ _ _ (by omega), Nat.mul_zero, Nat.zero_add]
    · rw [show 800 + j = 832 + (j - 32) by omega, D2 _ (by omega), if_pos (by omega), squeeze_getD _ _ _ (by omega),
        show 8 * 4 + (j - 32) = j by omega]

/-- One helper of 44 and 65: its code, its constants, the places of its segments and the checks. -/
structure V65 (E : Env3) (B : List Blk) (J K : List Nat) (pb pe r1 r2 re : Nat) : Prop where
  has : Has E B J
  ke : segOK B J (s65e pb K) = true
  kb0 : (⟨pb, 21, 0x5b, bufOps 1368 1600 ++ [.other 83]⟩ : Blk) ∈ B
  ka : segOK B J (s65a (pb + 22) pe r1 K) = true
  kb : segOK B J (s65b (r1 + 1) pe r2 K) = true
  kc : segOK B J (s65c (r2 + 1) re K) = true
  p1 : PermCall E 0 800 pe r1
  p2 : PermCall E 0 800 pe r2
  ret : E.toEnv.code re = 0xf3

theorem run65 (E : Env3) (B : List Blk) (J K : List Nat) (pb pe r1 r2 re : Nat) (V : V65 E B J K pb pe r1 r2 re)
    (w H T : List Nat) (hw : w.length = 768) (hH : H.length = 600) (hT : 66 ≤ T.length ∧ T.length < 128)
    (hwb : ∀ v ∈ w, v < 256) (hHb : ∀ v ∈ H, v < 256) (hTb : ∀ v ∈ T, v < 256) (hD : Cd E (w ++ H ++ T))
    (rds : Nat) (buf : List Nat) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256) :
    ∃ out, RunEnd E ⟨0, [], m0, rds⟩ buf (.ret out) ∧ Out65 (shakeP keccakF T 64 ++ w) H out := by
  have hz : E.cdsize = 1368 + T.length := by rw [hD.size, List.length_append, List.length_append, hw, hH]
  have cw : ∀ x, x < w.length → (E.toEnv.cd (0 + x)).toNat = w.getD x 0 := by
    intro x hx
    rw [hD.byte, Nat.zero_add, List.append_assoc, List.getD_eq_getElem?_getD, List.getElem?_append_left hx, List.getD_eq_getElem?_getD]
  have cH : ∀ x, x < 600 → (E.toEnv.cd (768 + x)).toNat = H.getD x 0 := by
    intro x hx
    rw [hD.byte, List.append_assoc, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega),
      List.getElem?_append_left (by omega), List.getD_eq_getElem?_getD, show 768 + x - w.length = x by omega]
  -- entry
  obtain ⟨m1, R1, hm1, _, _, _⟩ := seg_sound E B J V.has _ V.ke (by
    intro p hp
    simp only [s65e, List.mem_cons, List.not_mem_nil, or_false] at hp
    rcases hp with rfl | rfl
    · show decide (1495 < E.cdsize) = false; rw [decide_eq_false]; omega
    · show decide (E.cdsize < 1434) = false; rw [decide_eq_false]; omega) m0 hm0 [] rds buf
  -- the transcript
  obtain ⟨m2, R2, hm2, hB, _⟩ := buf_run E B J V.has pb 1368 1600 V.kb0 (w ++ H) T hD (by simp [hw, hH]) hT.2 (by decide)
    (K ++ []) m1 hm1 rds buf
  -- pass 1
  obtain ⟨m3, R3, hm3, G3, _, _⟩ := seg_sound E B J V.has _ V.ka (by
    intro p hp
    simp only [s65a, List.mem_cons, List.not_mem_nil, or_false] at hp
    subst hp
    show decide (1495 < E.cdsize) = false; rw [decide_eq_false]; omega) m2 hm2 [] rds buf
  let F1 : Nat → State := fun k => if k = 0 then blkS (padBlock T) else hintLane H k
  have S3 : St4 m3 0 F1 := by
    refine st4_of E.toEnv.cd m2 m3 L65 g65a F1 (fun g hg => G3 g (List.mem_append_left _ hg)) ?_ ?_
    · intro i _ k _
      show (if k = 0 then _ else _ : State) i < _
      split
      · exact blkS_lt _ (padBlock_lt T hTb) i
      · exact hintLane_lt _ _ _
    · intro i hi k hk z hzz
      show xorS _ _ (if k = 0 then _ else _) = ((if k = 0 then _ else _ : State) i).testBit z
      split
      · exact trB_bit _ _ L65 T hTb hT.2 hB i z hzz
      · exact hCd_bit _ _ L65 H cH i k z hi (by omega) hzz
  have K3 : KeptAt m3 L65 H := kept_of E.toEnv.cd m2 m3 L65 H (fun g hg => G3 g (List.mem_append_right _ hg)) cH
  obtain ⟨m4, R4, hm4, S4, O4⟩ := V.p1 (K ++ []) m3 rds buf F1 hm3 S3
  have K4 : KeptAt m4 L65 H := kept_frame m3 m4 L65 H K3 fun x h1 h2 => by
    have h1 : 1760 ≤ x := h1
    exact O4 x (by omega) (by omega)
  -- pass 2
  obtain ⟨m5, R5, hm5, G5, _, O5⟩ := seg_sound E B J V.has _ V.kb (by intro p hp; cases hp) m4 hm4 [] rds buf
  let S0 : State := keccakF (blkS (padBlock T))
  have hS0 : ∀ i, S0 i < 2^64 := fun i => keccakF_lt _ i
  have emu : shakeP keccakF T 64 = squeeze S0 64 := by unfold shakeP; rw [short_absorb T hT.2]
  rw [emu]
  let M := squeeze S0 64 ++ w
  have hMl : M.length = 832 := by show (squeeze S0 64 ++ w).length = 832; rw [List.length_append, squeeze_length, hw]
  have hMb : ∀ v ∈ M, v < 256 := by
    intro v hv
    rcases List.mem_append.mp hv with h | h
    · exact squeeze_lt _ _ v h
    · exact hwb v h
  have mb := fun b i z hb hz h1 => msg_bit E.toEnv.cd m4 L65 (squeeze S0 64) w (squeeze_length _ _) (by rw [hw]; rfl) rfl hMb cw b i z hb hz h1
  let F2 : Nat → State := fun k => if k = 0 then stI keccakF M 1 else xorBlock (keccakF (hintLane H k)) (blk M (2 * k + 1))
  have F2lt : ∀ k i, F2 k i < 2^64 := by
    intro k i
    show (if k = 0 then _ else _ : State) i < _
    split
    · exact stI_lt M hMb 1 i
    · rw [xorBlock_eq]; exact xor_lt64 _ _ (keccakF_lt _ _) (blkS_lt _ (blk_lt M hMb _) i)
  have S5 : St4 m5 0 F2 := by
    refine st4_of E.toEnv.cd m4 m5 L65 g65b F2 G5 (fun i _ k _ => F2lt k i) ?_
    intro i hi k hk z hzz
    show xorS _ _ ((if k = 0 ∧ 8 ≤ i then _ else _) ++ _) = ((if k = 0 then _ else _ : State) i).testBit z
    rw [xorS_append]
    by_cases h0 : k = 0
    · subst h0
      rw [if_pos rfl, ← first_state S0 hS0 w (by omega) i]
      by_cases h8 : i < 8
      · rw [if_neg (by omega), if_pos h8, sA_bit _ _ hm4 L65 _ S4 i 0 z hi (by decide) hzz]
        have : msg L65 1 i z = [] := by
          unfold msg
          rw [if_pos (by omega)]
          show (if 17 * (1 - 1) + i < 8 then [] else _) = []
          rw [if_pos (by omega)]
        show Bool.xor _ (xorS _ _ (msg L65 1 i z)) = _
        rw [this, xorS_nil, Bool.xor_false]
        rfl
      · rw [if_pos ⟨rfl, by omega⟩, if_neg h8, xorS_nil, Bool.false_xor]
        exact mb 1 i z (by decide) hzz (by omega)
    · rw [if_neg (by omega), if_neg h0, sA_bit _ _ hm4 L65 _ S4 i k z hi hk hzz,
        mb (2 * k + 1) i z ⟨by omega, by show _ ≤ 7; omega⟩ hzz (by omega), xorBlock_eq, Nat.testBit_xor]
      show Bool.xor ((keccakF (if k = 0 then _ else _) i).testBit z) _ = _
      rw [if_neg h0]
  have K5 : KeptAt m5 L65 H := kept_frame m4 m5 L65 H K4 fun x h1 h2 => by
    have h1 : 1760 ≤ x := h1
    exact O5 x (fun r hr => by simp only [s65b, List.mem_singleton] at hr; subst hr; right; show 800 ≤ x; omega)
  obtain ⟨m6, R6, hm6, S6, O6⟩ := V.p2 (K ++ []) m5 rds buf F2 hm5 S5
  have K6 : KeptAt m6 L65 H := kept_frame m5 m6 L65 H K5 fun x h1 h2 => by
    have h1 : 1760 ≤ x := h1
    exact O6 x (by omega) (by omega)
  -- comparison and digest
  obtain ⟨m7, R7, hm7, G7, Q7, _⟩ := seg_sound E B J V.has _ V.kc (by intro p hp; cases hp) m6 hm6 [] rds buf
  have mb6 := fun b i z hb hz h1 => msg_bit E.toEnv.cd m6 L65 (squeeze S0 64) w (squeeze_length _ _) (by rw [hw]; rfl) rfl hMb cw b i z hb hz h1
  have D1 := out_of E.toEnv.cd m6 m7 hm6 hm7 L65 _ S6 800 0 6 (by decide) (G7 _ (by exact List.mem_cons_self))
  have D2 := out_of E.toEnv.cd m6 m7 hm6 hm7 L65 _ S6 832 4 6 (by decide)
    (G7 _ (by exact List.mem_cons_of_mem _ List.mem_cons_self))
  have DD := Q7 _ (by exact List.mem_cons_self)
  have hd : wordAt m7 864 = 0 ↔ H = hint65 M := by
    unfold hint65
    rw [← hint_iff H hH hHb (fun k => stI keccakF M (2 * k)) (fun k i _ => stI_lt M hMb _ i)]
    refine Iff.trans ?_ (hintStatesK65 M (hintLane H 1) (hintLane H 2) (hintLane H 3) (F2 0) (F2 1) (F2 2) (if_pos rfl)
      (if_neg (by decide)) (if_neg (by decide)))
    have hlt : ∀ k i, xorBlock (keccakF (F2 k)) (blk M (2 * k + 2)) i < 2^64 := by
      intro k i
      rw [xorBlock_eq]; exact xor_lt64 _ _ (keccakF_lt _ _) (blkS_lt _ (blk_lt M hMb _) i)
    have key : wordAt m7 864 = 0 ↔ ∀ k, k < 3 → SEq (hintLane H (k + 1)) (xorBlock (keccakF (F2 k)) (blk M (2 * k + 2))) := by
      refine Iff.trans DD ?_
      have bit : ∀ i, i < 25 → ∀ k, k < 3 → ∀ z, z < 64 → xorS E.toEnv.cd m6 (g65d i k z) =
          Bool.xor ((hintLane H (k + 1) i).testBit z) ((xorBlock (keccakF (F2 k)) (blk M (2 * k + 2)) i).testBit z) := by
        intro i hi k hk z hzz
        unfold g65d
        rw [if_neg (by omega), xorS_append, xorS_append, hKept_bit _ _ hm6 L65 H cH K6 i (k + 1) z hi (by omega) hzz,
          sA_bit _ _ hm6 L65 _ S6 i k z hi (by omega) hzz, mb6 (2 * k + 2) i z ⟨by omega, by show _ ≤ 7; omega⟩ hzz (by omega),
          xorBlock_eq, Nat.testBit_xor, Bool.xor_assoc]
      constructor
      · intro h k hk
        rw [← seq_iff _ _ (fun i _ => hintLane_lt _ _ i) (fun i _ => hlt k i)]
        intro i hi z hzz
        rw [← bit i hi k hk z hzz]
        have := h i hi (4 * z + k) (by omega)
        simp only [wordE] at this
        rwa [show (4 * z + k) % 4 = k by omega, show (4 * z + k) / 4 = z by omega] at this
      · intro h i hi p hp
        show xorS _ _ (g65d i (p % 4) (p / 4)) = false
        by_cases h3 : p % 4 = 3
        · unfold g65d; rw [if_pos h3, xorS_nil]
        · rw [bit i hi (p % 4) (by omega) (p / 4) (by omega)]
          exact (seq_iff _ _ (fun i _ => hintLane_lt _ _ i) (fun i _ => hlt _ i)).mpr (h (p % 4) (by omega)) i hi _ (by omega)
    rw [key]
    constructor
    · intro h; exact ⟨h 0 (by decide), h 1 (by decide), h 2 (by decide)⟩
    · rintro ⟨a, b, c⟩ k hk
      have : k = 0 ∨ k = 1 ∨ k = 2 := by omega
      rcases this with rfl | rfl | rfl
      · exact a
      · exact b
      · exact c
  have RE := end_return E re 800 96 (K ++ []) m7 rds buf V.ret
  refine ⟨readMem m7 800 96, run_end R1 (run_end R2 (run_end R3 (run_end R4 (run_end R5 (run_end R6 (run_end R7 RE)))))), ?_⟩
  exact out65_of M H (keccakF (F2 3)) m7 hm7 D1 D2 hd fun h => by
    have h3 := (hint_iff H hH hHb (fun k => stI keccakF M (2 * k)) (fun k i _ => stI_lt M hMb _ i)).mpr h
    exact hintStatesK65_out M (by rw [hMl]) _ _ h3.2.2 (if_neg (by decide))

end MLDSA.KS.H4
