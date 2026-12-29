/- SPDX-License-Identifier: MIT
   The helper of ML-DSA-87, for a transcript shorter than 128 bytes.

   Tag 1: c~ || hint || transcript gives the first block of SHAKE256(c~) and the four states after pass 1.
   Tag 2: w1 || hint || these states give 64 bytes and the word `differ`, which is zero if and only if the
   hint is `hint87 (mu || w1)`; the 64 bytes are then SHAKE256(mu || w1, 64).
   64 bytes alone: the first block of their SHAKE256. -/
import H4.H65
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-- The hint of a message of nine blocks: the states that enter permutations 3, 6 and 9. -/
def hint87 (M : List Nat) : List Nat := encHint fun k => stI keccakF M (3 * k)

/-- The states that pass 1 leaves in its output: transcript, two pieces of the hint, stream of c~. -/
def mid87 (S0 : State) (H s : List Nat) : Nat → State := fun k =>
  if k = 0 then S0 else if k = 3 then keccakF (blkS (padBlock s)) else keccakF (hintLane H k)

/-- What tag 1 returns. -/
structure Out87a (S0 : State) (H s out : List Nat) : Prop where
  len : out.length = 960
  lt : ∀ v ∈ out, v < 256
  ball : ∀ j, j < 160 → out.getD j 0 = if j < 136 then (shakeP keccakF s 136).getD j 0 else 0
  st : St4 (fun x => out.getD x 0) 160 (mid87 S0 H s)

/-- What tag 2 returns. -/
structure Out87b (M H out : List Nat) : Prop where
  len : out.length = 96
  lt : ∀ v ∈ out, v < 256
  differ : wordAt (fun x => out.getD x 0) 64 = 0 ↔ H = hint87 M
  digest : H = hint87 M → ∀ j, j < 64 → out.getD j 0 = (shakeP keccakF M 64).getD j 0

/-- A piece of the calldata. -/
theorem cd_piece (E : Env3) (X Y Z : List Nat) (h : Cd E (X ++ Y ++ Z)) (n : Nat) (hn : X.length = n) :
    ∀ x, x < Y.length → (E.toEnv.cd (n + x)).toNat = Y.getD x 0 := by
  intro x hx
  rw [h.byte, List.append_assoc, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega),
    List.getElem?_append_left (by omega), List.getD_eq_getElem?_getD, show n + x - X.length = x by omega]

def d8 : List Op := [.push 0 0, .cdl, .push 1 0xf8, .shr, .dup 1, .push 1 0x2, .other 20, .push 2 0x2307]
def d21 : List Op := [.push 1 0x1, .other 20, .push 2 0xcd8]

/-- One helper of 87: its code, its constants, the places of its segments and the checks. -/
structure V87 (E : Env3) (B : List Blk) (J K : List Nat) : Prop where
  has : Has E B J
  b8 : (⟨8, 12, 0x57, d8⟩ : Blk) ∈ B
  b21 : (⟨21, 6, 0x57, d21⟩ : Blk) ∈ B
  j1 : 3288 ∈ J
  j2 : 8967 ∈ J
  kh : segOK B J (s87g 8) = true
  ke : segOK B J (s87e 16974 1713 K) = true
  kf : segOK B J (s87s 1714 3287 136 K) = true
  kg : segOK B J (s87f 3289 3597 K) = true
  kb0 : (⟨3597, 21, 0x5b, bufOps 696 1760 ++ [.other 83]⟩ : Blk) ∈ B
  ka : segOK B J (s87a 3619 16974 5888 K) = true
  ks : segOK B J (s87s 5889 7463 960 K) = true
  kb : segOK B J (s87b 8968 16974 10930 K) = true
  kc : segOK B J (s87c 10931 16974 14573 K) = true
  kd : segOK B J (s87d 14574 16973 K) = true
  p : ∀ d ∈ J, PermCall E 160 960 16974 d
  q1 : 1713 ∈ J
  q2 : 5888 ∈ J
  q3 : 10930 ∈ J
  q4 : 14573 ∈ J
  r1 : E.toEnv.code 3287 = 0xf3
  r2 : E.toEnv.code 7463 = 0xf3
  r3 : E.toEnv.code 16973 = 0xf3

theorem wordAt_top (f : Nat → Nat) (a t : Nat) (h : wordAt f a / 2^248 = t) : wshr 0xf8 (wordAt f a) = t := by
  unfold wshr; rw [if_pos (by decide)]; exact h

/-- The first byte of a word. -/
theorem top_byte (f : Nat → Nat) (hf : ∀ x, f x < 256) (a : Nat) : wordAt f a / 2^248 = f a := by
  have h := Rec.bt_wordAt f a 0 hf (by decide)
  unfold Dec.bt at h
  rw [if_pos (by decide)] at h
  have hl := Rec.wordAt_lt f a hf
  rw [show (256 : Nat)^(31 - 0) = 2^248 by decide] at h
  rw [Nat.add_zero] at h
  rw [← h, Nat.mod_eq_of_lt]
  omega

theorem tag_read (E : Env3) (D : List Nat) (hD : Cd E D) (t : Nat) (h : D.getD 0 0 = t) :
    wshr 0xf8 (cdword E.toEnv.cd 0) = t := by
  apply wordAt_top
  show wordAt (fun x => (E.toEnv.cd x).toNat) 0 / 2^248 = t
  rw [top_byte _ (fun x => UInt8.toNat_lt _), hD.byte, h]

/-- The dispatch of tag 2. -/
theorem disp2 (E : Env3) (B : List Blk) (J K : List Nat) (V : V87 E B J K) (D : List Nat) (hD : Cd E D) (h64 : D.length ≠ 64)
    (ht : D.getD 0 0 = 2) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256) (rds : Nat) (buf : List Nat) :
    ∃ m, Run E ⟨0, [], m0, rds⟩ buf ⟨8968, [2], m, rds⟩ buf ∧ ∀ x, m x < 256 := by
  obtain ⟨m1, R1, hm1, _, _, _⟩ := seg_sound E B J V.has _ V.kh (by
    intro p hp
    simp only [s87g, List.mem_cons, List.not_mem_nil, or_false] at hp
    subst hp
    show decide (64 = E.cdsize) = false; rw [decide_eq_false]; rw [hD.size]; omega) m0 hm0 [] rds buf
  obtain ⟨c1, c2, c3, c4⟩ := V.has.blk _ V.b8
  have R2 := seg_run4 E d8 c4 8 c1 [] [0x2307, (if (2 : Nat) = wshr 0xf8 (cdword E.toEnv.cd 0) then 1 else 0),
    wshr 0xf8 (cdword E.toEnv.cd 0)] m1 m1 rds buf (fun ms => ⟨_, rfl⟩)
  rw [tag_read E D hD 2 ht, if_pos rfl] at R2
  rw [show (assemble d8).length = 12 from c3] at R2
  have j := V.has.jd _ V.j2
  exact ⟨m1, run_trans R1 (run_trans R2 (run_trans (run_jumpi_yes E 20 0x2307 1 [2] m1 rds buf c2 (by decide) j.1)
    (run_jumpdest E 0x2307 8968 rfl [2] m1 rds buf j.2))), hm1⟩

/-- The dispatch of tag 1. -/
theorem disp1 (E : Env3) (B : List Blk) (J K : List Nat) (V : V87 E B J K) (D : List Nat) (hD : Cd E D) (h64 : D.length ≠ 64)
    (ht : D.getD 0 0 = 1) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256) (rds : Nat) (buf : List Nat) :
    ∃ m, Run E ⟨0, [], m0, rds⟩ buf ⟨3289, [], m, rds⟩ buf ∧ ∀ x, m x < 256 := by
  obtain ⟨m1, R1, hm1, _, _, _⟩ := seg_sound E B J V.has _ V.kh (by
    intro p hp
    simp only [s87g, List.mem_cons, List.not_mem_nil, or_false] at hp
    subst hp
    show decide (64 = E.cdsize) = false; rw [decide_eq_false]; rw [hD.size]; omega) m0 hm0 [] rds buf
  obtain ⟨c1, c2, c3, c4⟩ := V.has.blk _ V.b8
  have R2 := seg_run4 E d8 c4 8 c1 [] [0x2307, (if (2 : Nat) = wshr 0xf8 (cdword E.toEnv.cd 0) then 1 else 0),
    wshr 0xf8 (cdword E.toEnv.cd 0)] m1 m1 rds buf (fun ms => ⟨_, rfl⟩)
  rw [tag_read E D hD 1 ht, if_neg (by decide)] at R2
  rw [show (assemble d8).length = 12 from c3] at R2
  obtain ⟨e1, e2, e3, e4⟩ := V.has.blk _ V.b21
  have R3 := seg_run4 E d21 e4 21 e1 [1] [0xcd8, 1] m1 m1 rds buf (fun ms => ⟨_, rfl⟩)
  rw [show (assemble d21).length = 6 from e3] at R3
  have j := V.has.jd _ V.j1
  exact ⟨m1, run_trans R1 (run_trans R2 (run_trans (run_jumpi_no E 20 21 rfl 0x2307 0 [1] m1 rds buf c2 rfl)
    (run_trans R3 (run_trans (run_jumpi_yes E 27 0xcd8 1 [] m1 rds buf e2 (by decide) j.1)
    (run_jumpdest E 0xcd8 3289 rfl [] m1 rds buf j.2))))), hm1⟩

/-- The first block squeezed from state 3, zeros to 160 bytes. -/
theorem ball_of (cd : Nat → UInt8) (m0 m' : Nat → Nat) (hm0 : ∀ x, m0 x < 256) (hm : ∀ x, m' x < 256) (F : Nat → State)
    (hF : St4 m0 160 F) (pc stop size : Nat) (K : List Nat)
    (hg : ∀ g ∈ (s87s pc stop size K).goals, ∀ p, p < 256 → (wordAt m' g.a).testBit p = xorS cd m0 (g.e p)) :
    ∀ j, j < 160 → m' j = if j < 136 then (squeeze (F 3) 136).getD j 0 else 0 := by
  intro j hj
  have h := out_of cd m0 m' hm0 hm L87a F hF (32 * (j / 32)) (4 * (j / 32)) 17 (by decide)
    (hg _ (List.mem_map.mpr ⟨j / 32, List.mem_range.mpr (by omega), rfl⟩)) (j % 32) (by omega)
  rw [show 32 * (j / 32) + j % 32 = j by omega, show 8 * (4 * (j / 32)) + j % 32 = j by omega] at h
  rw [h]
  by_cases h1 : j < 136
  · rw [if_pos h1, if_pos (by omega)]
  · rw [if_neg h1, if_neg (by omega)]

theorem seed_absorb (s : List Nat) (hs : s.length = 64) : absorb keccakF s = keccakF (blkS (padBlock s)) :=
  short_absorb s (by omega)

theorem wordN_zero (n a : Nat) : wordN n (fun _ => 0) a = 0 := by
  induction n with
  | zero => rfl
  | succ n ih => rw [wordN_succ, ih]

/-- **64 bytes alone.** -/
theorem run87e (E : Env3) (B : List Blk) (J K : List Nat) (V : V87 E B J K) (s : List Nat) (hs : s.length = 64)
    (hsb : ∀ v ∈ s, v < 256) (hD : Cd E s) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeP keccakF s 136)) := by
  obtain ⟨m1, R1, hm1, G1, _, O1⟩ := seg_sound E B J V.has _ V.ke (by
    intro p hp
    simp only [s87e, List.mem_cons, List.not_mem_nil, or_false] at hp
    subst hp
    show decide (64 = E.cdsize) = true; rw [decide_eq_true]; rw [hD.size, hs]) (fun _ => 0) (fun _ => by decide) [] rds buf
  let F : Nat → State := fun k => if k = 3 then blkS (padBlock s) else fun _ => 0
  have hF : ∀ i, i < 25 → ∀ k, k < 4 → F k i < 2^64 := by
    intro i _ k _
    show (if k = 3 then _ else _ : State) i < _
    split
    · exact blkS_lt _ (padBlock_lt s hsb) i
    · exact Nat.two_pow_pos 64
  have bits : ∀ i, i < 25 → ∀ k, k < 4 → ∀ z, z < 64 →
      xorS E.toEnv.cd (fun _ => 0) (if k = 3 then seedB { L87a with seed := 0 } i z else []) = (F k i).testBit z := by
    intro i _ k _ z hz
    show _ = ((if k = 3 then _ else _ : State) i).testBit z
    split
    · exact seedB_bit _ _ { L87a with seed := 0 } s hsb hs (fun x hx => by
        show (E.toEnv.cd (0 + x)).toNat = _
        rw [hD.byte, Nat.zero_add]) i z hz
    · rw [xorS_nil, Nat.zero_testBit]
  have S1 : St4 m1 160 F := by
    intro i hi k hk
    apply lane_ext _ _ (X4.lane4_lt _ _) (hF i hi k hk)
    intro z hz
    rw [X4.lane4_bit _ _ _ hz, ← bits i hi k hk z hz]
    by_cases hw : i ∈ [0, 1, 2, 3, 4, 5, 6, 7, 8, 16]
    · have := G1 _ (List.mem_map.mpr ⟨i, hw, rfl⟩) (4 * z + k) (by omega)
      refine Eq.trans this ?_
      show xorS _ _ (if (4 * z + k) % 4 = 3 then _ else _) = _
      rw [show (4 * z + k) % 4 = k by omega, show (4 * z + k) / 4 = z by omega]
    · have h9 : 9 ≤ i ∧ i ≠ 16 := by
        have : ∀ i, i < 25 → i ∉ [0, 1, 2, 3, 4, 5, 6, 7, 8, 16] → 9 ≤ i ∧ i ≠ 16 := by decide
        exact this i hi hw
      have z0 : wordAt m1 (160 + 32 * i) = 0 := by
        rw [wordAt_eq, wordN_congr 32 m1 (fun _ => 0) _ ?_]
        · exact wordN_zero 32 _
        · intro t ht
          apply O1
          intro r hr
          simp only [s87e, List.mem_cons, List.not_mem_nil, or_false] at hr
          rcases hr with rfl | rfl
          · right; show 448 ≤ _; omega
          · show _ < 672 ∨ 704 ≤ _; omega
      rw [z0, Nat.zero_testBit, bits i hi k hk z hz]
      show _ = ((if k = 3 then _ else _ : State) i).testBit z
      split
      · unfold blkS
        split
        · rw [laneOf_testBit _ (padBlock_lt s hsb) i z hz, padBlock_getD s _ (by omega), if_neg (by omega), if_neg (by omega),
            if_neg (by omega), Nat.zero_xor, Nat.zero_testBit]
        · rw [Nat.zero_testBit]
      · rw [Nat.zero_testBit]
  obtain ⟨m2, R2, hm2, S2, _⟩ := V.p _ V.q1 (K ++ []) m1 rds buf F hm1 S1
  obtain ⟨m3, R3, hm3, G3, _, _⟩ := seg_sound E B J V.has _ V.kf (by intro p hp; cases hp) m2 hm2 [] rds buf
  have hb := ball_of E.toEnv.cd m2 m3 hm2 hm3 _ S2 1714 3287 136 K G3
  have RE := end_return E 3287 0 136 (K ++ []) m3 rds buf V.r1
  have e : readMem m3 0 136 = shakeP keccakF s 136 := by
    apply rm_of_getD _ _ _ _ (squeeze_length _ _)
    intro j hj
    rw [Nat.zero_add, hb j (by omega), if_pos hj]
    rw [seed_absorb s hs]
    show (squeeze (keccakF (F 3)) 136).getD j 0 = _
    rw [show F 3 = blkS (padBlock s) from if_pos rfl]
  rw [← e]
  exact run_end R1 (run_end R2 (run_end R3 RE))

/-- **Tag 1**: pass 1. -/
theorem run87a (E : Env3) (B : List Blk) (J K : List Nat) (V : V87 E B J K) (tg s H T : List Nat) (hg : tg.length = 32)
    (ht : tg.getD 0 0 = 1) (hs : s.length = 64) (hH : H.length = 600) (hT : T.length < 128)
    (hsb : ∀ v ∈ s, v < 256) (hTb : ∀ v ∈ T, v < 256) (hD : Cd E (tg ++ s ++ H ++ T))
    (rds : Nat) (buf : List Nat) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256) :
    ∃ out, RunEnd E ⟨0, [], m0, rds⟩ buf (.ret out) ∧ Out87a (absorb keccakF T) H s out := by
  have hz : E.cdsize = 696 + T.length := by
    rw [hD.size, List.length_append, List.length_append, List.length_append, hg, hs, hH]
  have cs : ∀ x, x < 64 → (E.toEnv.cd (32 + x)).toNat = s.getD x 0 := by
    have := cd_piece E tg s (H ++ T) (by rw [← List.append_assoc]; exact hD) 32 hg
    rwa [hs] at this
  have cH : ∀ x, x < 600 → (E.toEnv.cd (96 + x)).toNat = H.getD x 0 := by
    have := cd_piece E (tg ++ s) H T hD 96 (by rw [List.length_append, hg, hs])
    rwa [hH] at this
  obtain ⟨m0', R0, hm0'⟩ := disp1 E B J K V _ hD (by rw [← hD.size]; omega) (by
    rw [List.append_assoc, List.append_assoc, List.getD_eq_getElem?_getD, List.getElem?_append_left (by omega),
      ← List.getD_eq_getElem?_getD, ht]) m0 hm0 rds buf
  obtain ⟨m1, R1, hm1, _, _, _⟩ := seg_sound E B J V.has _ V.kg (by
    intro p hp
    simp only [s87f, List.mem_cons, List.not_mem_nil, or_false] at hp
    subst hp
    show decide (823 < E.cdsize) = false; rw [decide_eq_false]; omega) m0' hm0' [] rds buf
  obtain ⟨m2, R2, hm2, hB, _⟩ := buf_run E B J V.has 3597 696 1760 V.kb0 (tg ++ s ++ H) T hD
    (by rw [List.length_append, List.length_append, hg, hs, hH]) hT (by decide) (K ++ []) m1 hm1 rds buf
  obtain ⟨m3, R3, hm3, G3, _, _⟩ := seg_sound E B J V.has _ V.ka (by
    intro p hp
    simp only [s87a, List.mem_cons, List.not_mem_nil, or_false] at hp
    subst hp
    show decide (823 < E.cdsize) = false; rw [decide_eq_false]; omega) m2 hm2 [] rds buf
  let F1 : Nat → State := fun k => if k = 0 then blkS (padBlock T) else if k = 3 then blkS (padBlock s) else hintLane H k
  have S3 : St4 m3 160 F1 := by
    refine st4_of E.toEnv.cd m2 m3 L87a g87a F1 (fun g hg => G3 g (List.mem_append_left _ hg)) ?_ ?_
    · intro i _ k _
      show (if k = 0 then _ else if k = 3 then _ else _ : State) i < _
      split
      · exact blkS_lt _ (padBlock_lt T hTb) i
      · split
        · exact blkS_lt _ (padBlock_lt s hsb) i
        · exact hintLane_lt _ _ _
    · intro i hi k hk z hzz
      show xorS _ _ (if k = 0 then _ else if k = 3 then _ else _) = ((if k = 0 then _ else if k = 3 then _ else _ : State) i).testBit z
      split
      · exact trB_bit _ _ L87a T hTb hT hB i z hzz
      · split
        · exact seedB_bit _ _ L87a s hsb hs cs i z hzz
        · exact hCd_bit _ _ L87a H cH i k z hi (by omega) hzz
  obtain ⟨m4, R4, hm4, S4, _⟩ := V.p _ V.q2 (K ++ []) m3 rds buf F1 hm3 S3
  obtain ⟨m5, R5, hm5, G5, _, O5⟩ := seg_sound E B J V.has _ V.ks (by intro p hp; cases hp) m4 hm4 [] rds buf
  have hb := ball_of E.toEnv.cd m4 m5 hm4 hm5 _ S4 5889 7463 960 K G5
  have RE := end_return E 7463 0 960 (K ++ []) m5 rds buf V.r2
  refine ⟨readMem m5 0 960, run_end R0 (run_end R1 (run_end R2 (run_end R3 (run_end R4 (run_end R5 RE))))), ?_⟩
  constructor
  · exact rm_length _ _ _
  · intro v hv
    obtain ⟨x, _, rfl⟩ := List.mem_map.mp hv
    exact hm5 _
  · intro j hj
    rw [rm_getD _ _ _ _ (by omega), Nat.zero_add, hb j hj]
    unfold shakeP
    rw [seed_absorb s hs]
    show (if j < 136 then (squeeze (keccakF (F1 3)) 136).getD j 0 else 0) = _
    rw [show F1 3 = blkS (padBlock s) from (if_neg (by decide)).trans (if_pos rfl)]
  · intro i hi k hk
    have e : wordAt (fun x => (readMem m5 0 960).getD x 0) (160 + 32 * i) = wordAt m4 (160 + 32 * i) := by
      rw [wordAt_eq, wordAt_eq]
      apply wordN_congr
      intro t ht
      show (readMem m5 0 960).getD (160 + 32 * i + t) 0 = _
      rw [rm_getD _ _ _ _ (by omega), Nat.zero_add]
      apply O5
      intro r hr
      simp only [s87s, List.mem_singleton] at hr
      subst hr
      right; show 160 ≤ _; omega
    rw [e, S4 i hi k hk, short_absorb T hT]
    show keccakF (F1 k) i = mid87 _ H s k i
    unfold mid87
    by_cases h0 : k = 0
    · rw [if_pos h0, show F1 k = blkS (padBlock T) from if_pos h0]
    · rw [if_neg h0]
      by_cases h3 : k = 3
      · rw [if_pos h3, show F1 k = blkS (padBlock s) from (if_neg h0).trans (if_pos h3)]
      · rw [if_neg h3, show F1 k = hintLane H k from (if_neg h0).trans (if_neg h3)]

/-- The 96 bytes returned, from the memory. -/
theorem out87_of (M H : List Nat) (S : State) (m : Nat → Nat) (hm : ∀ x, m x < 256)
    (D1 : ∀ y, y < 32 → m (0 + y) = if 0 + y / 8 < 8 then (squeeze S 136).getD (8 * 0 + y) 0 else 0)
    (D2 : ∀ y, y < 32 → m (32 + y) = if 4 + y / 8 < 8 then (squeeze S 136).getD (8 * 4 + y) 0 else 0)
    (hd : wordAt m 64 = 0 ↔ H = hint87 M) (hS : H = hint87 M → S = absorb keccakF M) :
    Out87b M H (readMem m 0 96) := by
  constructor
  · exact rm_length _ _ _
  · intro v hv
    obtain ⟨x, _, rfl⟩ := List.mem_map.mp hv
    exact hm _
  · have e : wordAt (fun x => (readMem m 0 96).getD x 0) 64 = wordAt m 64 := by
      rw [wordAt_eq, wordAt_eq]
      apply wordN_congr
      intro i hi
      show (readMem m 0 96).getD (64 + i) 0 = _
      rw [rm_getD _ _ _ _ (by omega), Nat.zero_add]
    rw [e]; exact hd
  · intro h j hj
    have e := hS h
    subst e
    unfold shakeP
    rw [rm_getD _ _ _ _ (by omega), squeeze_getD _ _ _ hj]
    by_cases h32 : j < 32
    · rw [D1 j h32, if_pos (by omega), squeeze_getD _ _ _ (by omega), Nat.mul_zero, Nat.zero_add]
    · rw [show 0 + j = 32 + (j - 32) by omega, D2 _ (by omega), if_pos (by omega), squeeze_getD _ _ _ (by omega),
        show 8 * 4 + (j - 32) = j by omega]

/-- **Tag 2**: passes 2 and 3 and the comparison, on the states of pass 1. -/
theorem run87b (E : Env3) (B : List Blk) (J K : List Nat) (V : V87 E B J K) (tg w H X : List Nat) (hg : tg.length = 32)
    (ht : tg.getD 0 0 = 2) (hw : w.length = 1024) (hH : H.length = 600) (hX : X.length = 800)
    (hwb : ∀ v ∈ w, v < 256) (hHb : ∀ v ∈ H, v < 256) (S0 : State) (hS0 : ∀ i, S0 i < 2^64) (s : List Nat)
    (hS : St4 (fun x => X.getD x 0) 0 (mid87 S0 H s)) (hD : Cd E (tg ++ w ++ H ++ X))
    (rds : Nat) (buf : List Nat) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256) :
    ∃ out, RunEnd E ⟨0, [], m0, rds⟩ buf (.ret out) ∧ Out87b (squeeze S0 64 ++ w) H out := by
  have cw : ∀ x, x < w.length → (E.toEnv.cd (32 + x)).toNat = w.getD x 0 :=
    cd_piece E tg w (H ++ X) (by rw [← List.append_assoc]; exact hD) 32 hg
  have cH : ∀ x, x < 600 → (E.toEnv.cd (1056 + x)).toNat = H.getD x 0 := by
    have := cd_piece E (tg ++ w) H X hD 1056 (by rw [List.length_append, hg, hw])
    rwa [hH] at this
  have cX : ∀ x, x < 800 → (E.toEnv.cd (1656 + x)).toNat = X.getD x 0 := by
    have := cd_piece E (tg ++ w ++ H) X [] (by rw [List.append_nil]; exact hD) 1656 (by rw [List.length_append, List.length_append, hg, hw, hH])
    rwa [hX] at this
  have cS : ∀ i, i < 25 → ∀ k, k < 4 → ∀ z, z < 64 →
      (cdword E.toEnv.cd (1656 + 32 * i)).testBit (4 * z + k) = (mid87 S0 H s k i).testBit z := by
    intro i hi k hk z hz
    rw [← hS i hi k hk, X4.lane4_bit _ _ _ hz]
    congr 1
    show wordAt (fun x => (E.toEnv.cd x).toNat) _ = _
    rw [wordAt_eq, wordAt_eq]
    apply wordN_shift
    intro t ht
    show (E.toEnv.cd _).toNat = X.getD _ 0
    rw [Nat.add_assoc, cX _ (by omega), Nat.zero_add]
  obtain ⟨m1, R1, hm1⟩ := disp2 E B J K V _ hD (by
      rw [List.length_append, List.length_append, List.length_append, hg, hw, hH, hX]; decide) (by
    rw [List.append_assoc, List.append_assoc, List.getD_eq_getElem?_getD, List.getElem?_append_left (by omega),
      ← List.getD_eq_getElem?_getD, ht]) m0 hm0 rds buf
  let M := squeeze S0 64 ++ w
  have hMl : M.length = 1088 := by show (squeeze S0 64 ++ w).length = 1088; rw [List.length_append, squeeze_length, hw]
  have hMb : ∀ v ∈ M, v < 256 := by
    intro v hv
    rcases List.mem_append.mp hv with h | h
    · exact squeeze_lt _ _ v h
    · exact hwb v h
  have mb := fun m b i z hb hz h1 => msg_bit E.toEnv.cd m L87b (squeeze S0 64) w (squeeze_length _ _) (by rw [hw]; rfl) rfl hMb cw b i z hb hz h1
  -- pass 2
  obtain ⟨m2, R2, hm2, G2, _, _⟩ := seg_sound E B J V.has _ V.kb (by intro p hp; cases hp) m1 hm1 [] rds buf
  let F2 : Nat → State := fun k => if k = 0 then stI keccakF M 1 else if k = 3 then keccakF (blkS (padBlock s))
    else xorBlock (keccakF (hintLane H k)) (blk M (3 * k + 1))
  have F20 : F2 0 = stI keccakF M 1 := if_pos rfl
  have F2k : ∀ k, k ≠ 0 → k ≠ 3 → F2 k = xorBlock (keccakF (hintLane H k)) (blk M (3 * k + 1)) :=
    fun k a b => (if_neg a).trans (if_neg b)
  have S2 : St4 m2 160 F2 := by
    refine st4_of E.toEnv.cd m1 m2 L87b g87b F2 G2 ?_ ?_
    · intro i _ k _
      show (if k = 0 then _ else if k = 3 then _ else _ : State) i < _
      split
      · exact stI_lt M hMb 1 i
      · split
        · exact keccakF_lt _ _
        · rw [xorBlock_eq]; exact xor_lt64 _ _ (keccakF_lt _ _) (blkS_lt _ (blk_lt M hMb _) i)
    · intro i hi k hk z hzz
      have cs := cS i hi k hk z hzz
      show xorS _ _ ((if k = 0 ∧ 8 ≤ i then _ else _) ++ _) = _
      rw [xorS_append]
      by_cases h0 : k = 0
      · subst h0
        rw [F20, ← first_state S0 hS0 w (by omega) i]
        by_cases h8 : i < 8
        · rw [if_neg (by omega), if_pos h8, xorS_one, srcV_cdW _ _ _ _ (by omega), cs]
          have : msg L87b 1 i z = [] := by
            unfold msg
            rw [if_pos (by omega)]
            show (if 17 * (1 - 1) + i < 8 then [] else _) = []
            rw [if_pos (by omega)]
          show Bool.xor _ (xorS _ _ (msg L87b 1 i z)) = _
          rw [this, xorS_nil, Bool.xor_false]
          rfl
        · rw [if_pos ⟨rfl, by omega⟩, if_neg h8, xorS_nil, Bool.false_xor]
          exact mb m1 1 i z (by decide) hzz (by omega)
      · rw [if_neg (by omega), xorS_one, srcV_cdW _ _ _ _ (by omega), cs]
        by_cases h3 : k = 3
        · subst h3
          show Bool.xor ((keccakF (blkS (padBlock s)) i).testBit z) (xorS _ _ []) = _
          rw [xorS_nil, Bool.xor_false]
          rfl
        · rw [if_neg h3, F2k k h0 h3, mb m1 (3 * k + 1) i z ⟨by omega, by show _ ≤ 9; omega⟩ hzz (by omega), xorBlock_eq,
            Nat.testBit_xor]
          unfold mid87
          rw [if_neg h0, if_neg h3]
  obtain ⟨m3, R3, hm3, S3, _⟩ := V.p _ V.q3 (K ++ []) m2 rds buf F2 hm2 S2
  -- pass 3
  obtain ⟨m4, R4, hm4, G4, _, _⟩ := seg_sound E B J V.has _ V.kc (by intro p hp; cases hp) m3 hm3 [] rds buf
  let F3 : Nat → State := fun k => if k = 3 then hintLane H 3 else xorBlock (keccakF (F2 k)) (blk M (3 * k + 2))
  have F33 : F3 3 = hintLane H 3 := if_pos rfl
  have F3k : ∀ k, k ≠ 3 → F3 k = xorBlock (keccakF (F2 k)) (blk M (3 * k + 2)) := fun k a => if_neg a
  have S4 : St4 m4 160 F3 := by
    refine st4_of E.toEnv.cd m3 m4 L87b g87c F3 (fun g hg => G4 g (List.mem_append_left _ hg)) ?_ ?_
    · intro i _ k _
      show (if k = 3 then _ else _ : State) i < _
      split
      · exact hintLane_lt _ _ _
      · rw [xorBlock_eq]; exact xor_lt64 _ _ (keccakF_lt _ _) (blkS_lt _ (blk_lt M hMb _) i)
    · intro i hi k hk z hzz
      show xorS _ _ (if k = 3 then _ else _) = _
      by_cases h3 : k = 3
      · subst h3
        rw [if_pos rfl, F33]
        exact hCd_bit _ _ L87b H cH i 3 z hi (by omega) hzz
      · rw [if_neg h3, F3k k h3, xorS_append, sA_bit _ _ hm3 L87b _ S3 i k z hi hk hzz,
          mb m3 (3 * k + 2) i z ⟨by omega, by show _ ≤ 9; omega⟩ hzz (by omega), xorBlock_eq, Nat.testBit_xor]
  have K4 : KeptAt m4 L87b H := kept_of E.toEnv.cd m3 m4 L87b H (fun g hg => G4 g (List.mem_append_right _ hg)) cH
  obtain ⟨m5, R5, hm5, S5, O5⟩ := V.p _ V.q4 (K ++ []) m4 rds buf F3 hm4 S4
  have K5 : KeptAt m5 L87b H := kept_frame m4 m5 L87b H K4 fun x h1 h2 => by
    have h1 : 1920 ≤ x := h1
    exact O5 x (by omega) (by omega)
  -- comparison and digest
  obtain ⟨m6, R6, hm6, G6, Q6, _⟩ := seg_sound E B J V.has _ V.kd (by intro p hp; cases hp) m5 hm5 [] rds buf
  have D1 := out_of E.toEnv.cd m5 m6 hm5 hm6 L87b _ S5 0 0 8 (by decide) (G6 _ (by exact List.mem_cons_self))
  have D2 := out_of E.toEnv.cd m5 m6 hm5 hm6 L87b _ S5 32 4 8 (by decide)
    (G6 _ (by exact List.mem_cons_of_mem _ List.mem_cons_self))
  have DD := Q6 _ (by exact List.mem_cons_self)
  have hd : wordAt m6 64 = 0 ↔ H = hint87 M := by
    unfold hint87
    rw [← hint_iff H hH hHb (fun k => stI keccakF M (3 * k)) (fun k i _ => stI_lt M hMb _ i)]
    refine Iff.trans ?_ (hintStatesK87 M (hintLane H 1) (hintLane H 2) (hintLane H 3) (F2 0) (F2 1) (F2 2) (F3 0) (F3 1) (F3 2)
      F20 (F2k 1 (by decide) (by decide)) (F2k 2 (by decide) (by decide)) (F3k 0 (by decide)) (F3k 1 (by decide)) (F3k 2 (by decide)))
    have hlt : ∀ k i, xorBlock (keccakF (F3 k)) (blk M (3 * k + 3)) i < 2^64 := by
      intro k i
      rw [xorBlock_eq]; exact xor_lt64 _ _ (keccakF_lt _ _) (blkS_lt _ (blk_lt M hMb _) i)
    have key : wordAt m6 64 = 0 ↔ ∀ k, k < 3 → SEq (hintLane H (k + 1)) (xorBlock (keccakF (F3 k)) (blk M (3 * k + 3))) := by
      refine Iff.trans DD ?_
      have bit : ∀ i, i < 25 → ∀ k, k < 3 → ∀ z, z < 64 → xorS E.toEnv.cd m5 (g87d i k z) =
          Bool.xor ((hintLane H (k + 1) i).testBit z) ((xorBlock (keccakF (F3 k)) (blk M (3 * k + 3)) i).testBit z) := by
        intro i hi k hk z hzz
        unfold g87d
        rw [if_neg (by omega), xorS_append, xorS_append, hKept_bit _ _ hm5 L87b H cH K5 i (k + 1) z hi (by omega) hzz,
          sA_bit _ _ hm5 L87b _ S5 i k z hi (by omega) hzz, mb m5 (3 * k + 3) i z ⟨by omega, by show _ ≤ 9; omega⟩ hzz (by omega),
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
        show xorS _ _ (g87d i (p % 4) (p / 4)) = false
        by_cases h3 : p % 4 = 3
        · unfold g87d; rw [if_pos h3, xorS_nil]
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
  have RE := end_return E 16973 0 96 (K ++ []) m6 rds buf V.r3
  refine ⟨readMem m6 0 96, run_end R1 (run_end R2 (run_end R3 (run_end R4 (run_end R5 (run_end R6 RE))))), ?_⟩
  exact out87_of M H (keccakF (F3 3)) m6 hm6 D1 D2 hd fun h => by
    have h3 := (hint_iff H hH hHb (fun k => stI keccakF M (3 * k)) (fun k i _ => stI_lt M hMb _ i)).mpr h
    exact hintStatesK87_out M (by rw [hMl]) _ _ h3.2.2 F33

end MLDSA.KS.H4
