/- SPDX-License-Identifier: MIT
   The tail of DFQ87G3H, from 50906 to RETURN.

   The tail of DFQ87G3 is proved for any function that the helper may compute (`L18f.T.tailGS`), and
   its simulation covers it up to the last call of the helper. We take for this function the one that gives c̃
   on mu || w1 and another word on every other input: DFQ87G3 then returns the success word, so the memory that
   it gives to the helper holds mu || w1, and the memory of DFQ87G3H holds the same w1. -/
import H4.L87G3
import H4.Rt87G
import H4.T87G
import H4.V87G3Tl
import H4.H87
set_option autoImplicit false

namespace MLDSA.KS.H4.V87G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (OKW FAILW shakeP keccakF)
open MLDSA.KS.Dec (bt)
open L18b (uOf87 slabG)
open MLDSA.KS.L5d (zOf87 cOf87)

/-- The frame E with the code of DFQ87G3 and the calls `call`. -/
abbrev oldE (F : Nat → Nat) (E : Env3) (call : Nat → List Nat → Option (List Nat)) : Env3 := withCode E (mkCode I0 F) call

theorem old_ok (F : Nat → Nat) (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) (call : Nat → List Nat → Option (List Nat)) :
    I0.Ok F (oldE F E call) :=
  mkCode_ok I0 F (by decide +kernel) (fun e he => by
    have : ∀ e ∈ I0.im, e.2 < 5 := by decide
    exact hF _ (this e he)) _ rfl fun _ _ => rfl

theorem wb_len (v : Nat) : (wordBytes v).length = 32 := by simp [wordBytes]

theorem wb_lt (v : Nat) : ∀ x ∈ wordBytes v, x < 256 := by
  intro x hx
  obtain ⟨j, _, rfl⟩ := List.mem_map.mp hx
  exact Nat.mod_lt _ (by decide)

theorem wb_word (v : Nat) (hv : v < 2^256) (t : List Nat) : wordAt (fun x => (wordBytes v ++ t).getD x 0) 0 = v := by
  apply Rec.wordAt_bytes _ _ _ hv
  intro j hj
  show (wordBytes v ++ t).getD (0 + j) 0 = _
  rw [Nat.zero_add, List.getD_eq_getElem?_getD, List.getElem?_append_left (by rw [wb_len]; exact hj), wordBytes, List.getElem?_map,
    List.getElem?_range hj, bt, if_pos hj]
  rfl

theorem rm_lst0 (o : List Nat) (n : Nat) (h : n ≤ o.length) : readMem (fun x => o.getD x 0) 0 n = o.take n := by
  apply Host.rm_of_getD _ _ _ _ (by rw [List.length_take]; omega)
  intro i hi
  rw [Nat.zero_add, Host.getD_take' _ _ _ _ hi]

theorem wb_inj (a b : Nat) (ha : a < 2^256) (hb : b < 2^256) (h : wordBytes a = wordBytes b) : a = b := by
  have := congrArg (fun l : List Nat => wordAt (fun x => (l ++ []).getD x 0) 0) h
  rwa [wb_word _ ha, wb_word _ hb] at this

/-- The function given to the helper: the 64 bytes B on J, and another first word elsewhere. -/
def orc (J B : List Nat) (I : List Nat) : List Nat :=
  if I = J then B ++ List.replicate 72 0 else
    wordBytes (if wordAt (fun x => B.getD x 0) 0 = 0 then 1 else 0) ++ List.replicate 104 0

theorem orc_len (J B : List Nat) (hB : B.length = 64) (I : List Nat) : (orc J B I).length = 136 := by
  unfold orc; split <;> simp [wb_len, hB]

theorem orc_lt (J B : List Nat) (hB : ∀ x ∈ B, x < 256) (I : List Nat) : ∀ x ∈ orc J B I, x < 256 := by
  intro x hx
  unfold orc at hx
  split at hx
  · rcases List.mem_append.mp hx with h | h
    · exact hB x h
    · rw [List.eq_of_mem_replicate h]; decide
  · rcases List.mem_append.mp hx with h | h
    · exact wb_lt _ x h
    · rw [List.eq_of_mem_replicate h]; decide

/-- The calls of E, with this function at the helper for 1120 bytes. -/
def orcCall (E : Env3) (helper : Nat) (H : List Nat → List Nat) (a : Nat) (I : List Nat) : Option (List Nat) :=
  if a = helper ∧ I.length = 1120 then some (H I) else E.toEnv.call a I

/-- The memory at 50815 in DFQ87G3 and at 50906 in DFQ87G3H. -/
structure Tl0 (E : Env3) (F : Nat → Nat) (key : Key) (z : Nat → Poly) (h : Rows) (dir : Nat → List UInt8) (c : Nat → Nat)
    (M0 : Nat → Nat) (ow bw : Nat) : Prop where
  lt : ∀ a, M0 a < 256
  term : wordAt M0 2144 = F 4
  helper : wordAt M0 2176 = F 1
  block : BlockOK c (readMem M0 17920 2048)
  z : ∀ j, j < 7 → BlockOK (z j) (readMem M0 (3584 + 2048 * j) 2048)
  mask : ∀ r, r < 8 → ∀ k, k < 256 → (wordAt M0 (3328 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k
  slab : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt M0 (2336 + 32 * cc)) I = runCode (slabG key cc dir) I
  slabNe : ∀ cc, cc < 3 → wordAt M0 (2336 + 32 * cc) ≠ F 1
  ct : ∃ B : List Nat, B.length = 64 ∧ (∀ x ∈ B, x < 256) ∧ readMem M0 2208 32 = B.take 32 ∧ readMem M0 2240 32 = (B.drop 32).take 32
  ok : wordAt M0 2272 = ow
  bad : wordAt M0 2304 = bw

/-- w1 in bytes. -/
def w1B (key : Key) (z : Nat → Poly) (h : Rows) (c : Nat → Nat) : List Nat :=
  let u := uOf87 z c
  (List.range 8).flatMap fun r => (nobleRow .l87 key (zOf87 u) (cOf87 u) h r).map UInt8.toNat

/-- DFQ87G3H reaches 51478 with w1 at 2560. -/
theorem tail_w1 {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (hT : F 4 ≠ F 1)
    (term : ∀ I, I.length = 8192 → Dec.selector (cdOfL I) < 256 → E.toEnv.call (F 4) I = runCode QT87.termImage I)
    {key : Key} {z : Nat → Poly} {h : Rows} {dir : Nat → List UInt8} {c : Nat → Nat} {M0 : Nat → Nat} {ow bw : Nat} (X : Tl0 E F key z h dir c M0 ow bw)
    (okbad : wordBytes ow ≠ wordBytes bw)
    (hw : (w1B key z h c).length = 1024)
    (R1 : List Nat) (g1 : Nat) (b1 : List Nat) :
    ∃ S m r g b, Reach4 E ((.run ⟨50906, R1, M0, 2048⟩, g1), b1) ((.run ⟨51478, S, m, r⟩, g), b) ∧
      readMem m 2560 1024 = w1B key z h c ∧ wordAt m 2432 = wordAt M0 2432 ∧ wordAt m 2176 = F 1 ∧ wordAt m 2208 = wordAt M0 2208 ∧ wordAt m 2240 = wordAt M0 2240 ∧
      wordAt m 2272 = ow ∧ wordAt m 2304 = bw ∧ ∀ a, 25792 ≤ a → a < 2^64 → m a = M0 a := by
  let J0 : List Nat := readMem M0 2496 64 ++ w1B key z h c
  let J : List Nat := wordBytes MARK ++ J0
  obtain ⟨B, hBl, hBb, hB1, hB2⟩ := X.ct
  let E0 := oldE F E (orcCall E (F 1) (orc J B))
  have h0 : I0.Ok F E0 := old_ok F hF E _
  have hb0 : ∀ p, E0.toEnv.code p < 256 := mkCode_lt I0 F
  have hJl : J0.length = 1088 := by rw [List.length_append, rm_length, hw]
  have hMk : ∀ I : List Nat, I.length = 1088 → (wordBytes MARK ++ I).length = 1120 := fun I h => by rw [List.length_append, wb_len, h]
  have ne : ∀ a, a ≠ F 1 → ∀ I, E0.toEnv.call a I = E.toEnv.call a I := fun a h I => if_neg fun e => h e.1
  -- the old code returns the success word
  have hF' : ∀ g, g < 2 → L5.ForwardOutN 4 (cdOfL (readMem M0 (3584 + 8192 * g) 8192)) (uOf87 z c g) := by
    intro g hg
    refine L5.forwardOutN_of_blocks 4 M0 X.lt (3584 + 8192 * g) (uOf87 z c g) (fun j hj => ?_)
    show BlockOK (uOf87 z c g j) _
    unfold uOf87
    by_cases hlt : 4 * g + j < 7
    · rw [if_pos hlt, show 3584 + 8192 * g + 2048 * j = 3584 + 2048 * (4 * g + j) by omega]
      exact X.z _ hlt
    · rw [if_neg hlt, show 3584 + 8192 * g + 2048 * j = 17920 by omega]
      exact X.block
  have old := H87G.tailGSL 50815 (by decide) L18d.glueG3 L18d.glueOK_G3 E0 (glue h0) (inv h0) (gjd h0) key (orc J B) (uOf87 z c) h M0 X.lt [] 2048 0 hF'
    (by rw [X.term]; intro I hI hs; rw [ne _ hT]; exact term I hI hs) dir
    (fun cc hcc I => by rw [ne _ (X.slabNe cc hcc)]; exact X.slab cc hcc I) X.mask
    (by rw [X.helper]; exact fun I hI => if_pos ⟨rfl, hMk I hI⟩) (fun _ => orc_len J B hBl _) (fun _ => orc_lt J B hBb _)
  have e1 : readMem M0 2208 32 = (orc J B J).take 32 ∧ readMem M0 2240 32 = ((orc J B J).drop 32).take 32 := by
    rw [orc, if_pos rfl]
    refine ⟨?_, ?_⟩
    · rw [List.take_append_of_le_length (by omega)]; exact hB1
    · rw [List.drop_append_of_le_length (by omega), List.take_append_of_le_length (by rw [List.length_drop]; omega)]; exact hB2
  have e2 : (if readMem M0 2208 32 = (orc J B J).take 32 ∧ readMem M0 2240 32 = ((orc J B J).drop 32).take 32 then readMem M0 2272 32
      else readMem M0 2304 32) = wordBytes ow := by rw [if_pos e1, rm_wb M0 X.lt 2272, X.ok]
  obtain ⟨m2, R2⟩ : ∃ m', Reach3 E0 (.run ⟨50815, [], M0, 2048⟩, 0) (.ret (wordBytes ow), m') := by
    obtain ⟨m', o⟩ := old
    exact ⟨m', Eq.mp (congrArg (fun x => Reach3 E0 (.run ⟨50815, [], M0, 2048⟩, 0) (.ret x, m')) e2) o⟩
  obtain ⟨b2, R4⟩ := reach4_of_reach3 E0 _ _ b1 R2 (by intro e; cases e)
  -- the simulation
  have V : Env2 Tl.G F E0 E :=
    { same := same_withCode E _ _
      i0 := h0
      i1 := h1
      n0 := by decide
      n1 := by decide
      call := fun a I hI => if_neg fun e => hI 1120 rfl e.2 }
  have r : RelC Tl.G.D Tl.G.W Tl.G.nf F [] R1 Tl.st ⟨50815, [], M0, 2048⟩ b1 ⟨50906, R1, M0, 2048⟩ b1 := by
    refine ⟨F, fun _ _ => rfl, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, ⟨fun _ _ => rfl, nofun⟩, nofun⟩
  rcases sim_end1 V Tl.ok Tl.okst rfl r ⟨_, Or.inl rfl⟩ R4 g1 with ⟨hn, -⟩ | ⟨c', hc', hex, S0, S1, g0, g1', b0, b1', q1, q2, q3, q4, q5⟩
  · exact absurd rfl (hn rfl _)
  have hcc : c'.p0 = 51387 ∧ c'.p1 = 51478 ∧ c'.x = some [(2104, .c 51470)] := by
    have : ((Tl.G.Cs.filter Cut.ex).all fun c => Nat.beq c.p0 51387 && Nat.beq c.p1 51478 && decide (c.x = some [(2104, .c 51470)])) = true := by decide +kernel
    have := List.all_eq_true.mp this c' (List.mem_filter.mpr ⟨hc', hex⟩)
    simp only [Bool.and_eq_true, decide_eq_true_eq, Nat.beq_eq] at this
    exact ⟨this.1.1, this.1.2, this.2⟩
  obtain ⟨p0, s0, m0, r0⟩ := S0
  obtain ⟨p1, s1, m1, r1⟩ := S1
  obtain ⟨ρ, hρ, a0, a1, -, -, -, hm, -⟩ := q4
  dsimp only at a0 a1 hm q5
  rw [hcc.1] at a0
  rw [hcc.2.1] at a1
  rw [hcc.2.2] at hm
  subst a0 a1
  have pr : ∀ a n, a + 32 ≤ n → (∀ x, a ≤ x → x < n → inP Tl.G.prot x) → wordAt m0 a = wordAt M0 a := fun a n h1 h2 =>
    Rec.wordAt_congr _ _ _ fun j hj => q5 _ (h2 _ (by omega) (by omega))
  have ip : ∀ x, (2176 ≤ x ∧ x < 2272) ∨ (2272 ≤ x ∧ x < 2336) ∨ (25792 ≤ x ∧ x < 2^64) ∨ (2432 ≤ x ∧ x < 2464) → inP Tl.G.prot x := by
    intro x hx
    rcases hx with hx | hx | hx | hx
    · exact ⟨(2144, 320), by decide, by omega, by omega⟩
    · exact ⟨(2144, 320), by decide, by omega, by omega⟩
    · exact ⟨(25792, 2^64 - 25792), by decide, by omega, by omega⟩
    · exact ⟨(2144, 320), by decide, by omega, by omega⟩
  have w0 := pr 2176 2208 (by omega) fun x h1 h2 => ip x (by omega)
  have w1 := pr 2208 2240 (by omega) fun x h1 h2 => ip x (by omega)
  have w4 := pr 2240 2272 (by omega) fun x h1 h2 => ip x (by omega)
  have w2 := pr 2272 2304 (by omega) fun x h1 h2 => ip x (by omega)
  have w3 := pr 2304 2336 (by omega) fun x h1 h2 => ip x (by omega)
  -- the last call of the old code
  have hcall : E0.toEnv.call (wordAt m0 2176) (wordBytes MARK ++ readMem m0 2496 1088) = some (orc J B (wordBytes MARK ++ readMem m0 2496 1088)) := by
    rw [w0, X.helper]; exact if_pos ⟨rfl, hMk _ (rm_length _ _ _)⟩
  obtain ⟨g3, b3, q6⟩ := lastO h0 s0 m0 r0 b0 _ (orc_len _ _ hBl _) hcall g0
  have q7 := reach4_end_unique E0 _ _ _ _ _ _ _ q1 q6 trivial trivial
  have hI : wordBytes MARK ++ readMem m0 2496 1088 = J := by
    refine Classical.byContradiction fun hne => ?_
    rw [orc, if_neg hne, wb_word _ (by split <;> decide), if_neg, w3, X.bad] at q7
    · exact okbad (Res.ret.inj q7)
    · rw [w1]
      have ev : wordAt M0 2208 = wordAt (fun x => B.getD x 0) 0 := by
        have e := hB1
        rw [rm_wb M0 X.lt, ← rm_lst0 B 32 (by omega), rm_wb _ (fun a => by
          show B.getD a 0 < 256
          rw [List.getD_eq_getElem?_getD]
          cases h : B[a]? with
          | none => decide
          | some x => exact hBb x (List.mem_of_getElem? h))] at e
        exact wb_inj _ _ (Rec.wordAt_lt _ _ X.lt) (Rec.wordAt_lt _ _ (fun a => by
          show B.getD a 0 < 256
          rw [List.getD_eq_getElem?_getD]
          cases h : B[a]? with
          | none => decide
          | some x => exact hBb x (List.mem_of_getElem? h))) e
      rw [ev]
      by_cases hv0 : wordAt (fun x => B.getD x 0) 0 = 0
      · rw [if_pos hv0, hv0]; exact fun e => absurd e.1 (by decide)
      · rw [if_neg hv0]; exact fun e => hv0 e.1.symm
  have hw1 : readMem m0 2560 1024 = w1B key z h c := by
    have : readMem m0 2496 64 ++ readMem m0 2560 1024 = J0 := by rw [← rm_split m0 2496 64 1024]; exact List.append_cancel_left hI
    exact (List.append_inj this (by rw [rm_length, rm_length])).2
  have kp : ∀ a, 2136 ≤ a → wordAt m1 a = wordAt m0 a := fun a ha =>
    Rec.wordAt_congr _ _ _ fun j hj => hm.1 _ (Or.inr (show 2104 + 32 ≤ a + j by omega))
  refine ⟨s1, m1, r1, g1', b1', q3, ?_, ?_, (kp _ (by omega)).trans (w0.trans X.helper), (kp _ (by omega)).trans w1, (kp _ (by omega)).trans w4,
    (kp _ (by omega)).trans (w2.trans X.ok), (kp _ (by omega)).trans (w3.trans X.bad), fun a h1 h2 => (hm.1 a (Or.inr (show 2104 + 32 ≤ a by omega))).trans (q5 a (ip a (by omega)))⟩
  · rw [← hw1]
    exact rm_ext _ _ _ _ _ fun j hj => hm.1 _ (Or.inr (show 2104 + 32 ≤ 2560 + j by omega))
  · exact (kp _ (by omega)).trans (pr 2432 2464 (by omega) fun x h1 h2 => ip x (by omega))

end MLDSA.KS.H4.V87G3
