/- SPDX-License-Identifier: MIT
   The tail of DFQ65X2H, from 13182 to RETURN.

   The tail of DFQ65X2 is proved for any function that the helper may compute (`Q.dfq65x2_tail`), and
   its simulation covers it up to the last call of the helper. We take for this function the one that gives c̃
   on mu || w1 and another word on every other input: DFQ65X2 then returns the success word, so the memory that
   it gives to the helper holds mu || w1, and the memory of DFQ65X2H holds the same w1. -/
import H4.L65X2
import H4.Rt65
import H4.V65X2Tl
import H4.H65
set_option autoImplicit false

namespace MLDSA.KS.H4.V65X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (OKW FAILW shakeP keccakF)
open MLDSA.KS.Dec (bt)

/-- The frame E with the code of DFQ65X2 and the calls `call`. -/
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

theorem rm_wb (m : Nat → Nat) (hm : ∀ a, m a < 256) (a : Nat) : readMem m a 32 = wordBytes (wordAt m a) := by
  unfold readMem wordBytes
  apply List.map_congr_left
  intro j hj
  have hj := List.mem_range.mp hj
  have := Rec.bt_wordAt m a j hm hj
  rw [bt, if_pos hj] at this
  exact this.symm

theorem rm_lst0 (o : List Nat) (n : Nat) (h : n ≤ o.length) : readMem (fun x => o.getD x 0) 0 n = o.take n := by
  apply Host.rm_of_getD _ _ _ _ (by rw [List.length_take]; omega)
  intro i hi
  rw [Nat.zero_add, Host.getD_take' _ _ _ _ hi]

theorem wb_inj (a b : Nat) (ha : a < 2^256) (hb : b < 2^256) (h : wordBytes a = wordBytes b) : a = b := by
  have := congrArg (fun l : List Nat => wordAt (fun x => (l ++ []).getD x 0) 0) h
  rwa [wb_word _ ha, wb_word _ hb] at this

/-- The function given to the helper: the 48 bytes B on J, and another first word elsewhere. -/
def orc (J B : List Nat) (I : List Nat) : List Nat :=
  if I = J then B ++ List.replicate 88 0 else
    wordBytes (if wordAt (fun x => B.getD x 0) 0 = 0 then 1 else 0) ++ List.replicate 104 0

theorem orc_len (J B : List Nat) (hB : B.length = 48) (I : List Nat) : (orc J B I).length = 136 := by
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

/-- The calls of E, with this function at the helper for 832 bytes. -/
def orcCall (E : Env3) (helper : Nat) (H : List Nat → List Nat) (a : Nat) (I : List Nat) : Option (List Nat) :=
  if a = helper ∧ I.length = 832 then some (H I) else E.toEnv.call a I

/-- The memory at 13182. -/
structure Tl0 (E : Env3) (F : Nat → Nat) (key : Key) (z : Nat → Poly) (h : Rows) (dir : Nat → List UInt8) (c : Nat → Nat)
    (M0 : Nat → Nat) (ow bw : Nat) : Prop where
  lt : ∀ a, M0 a < 256
  term : wordAt M0 2144 = F 4
  helper : wordAt M0 2176 = F 1
  block : BlockOK c (readMem M0 13600 2048)
  z : ∀ j, j < 5 → BlockOK (z j) (readMem M0 (3360 + 2048 * j) 2048)
  mask : ∀ r, r < 6 → ∀ k, k < 256 → (wordAt M0 (3168 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k
  slab : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (wordAt M0 (2336 + 32 * cc)) I =
      runCode (Slab.slabCode key 1 cc ++ dir cc) I
  slabNe : ∀ cc, cc < 4 → wordAt M0 (2336 + 32 * cc) ≠ F 1
  ct : ∃ B : List Nat, B.length = 48 ∧ (∀ x ∈ B, x < 256) ∧ readMem M0 2208 32 = B.take 32 ∧ readMem M0 2240 32 = (B.drop 16).take 32
  ok : wordAt M0 2272 = ow
  bad : wordAt M0 2304 = bw

/-- w1 in bytes. -/
def w1B (key : Key) (z : Nat → Poly) (h : Rows) (c : Nat → Nat) : List Nat :=
  let u : Nat → Poly := fun j => if j < 5 then z j else c
  (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat

/-- DFQ65X2H reaches 13666 with w1 at 2592. -/
theorem tail_w1 {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (hT : F 4 ≠ F 1)
    (term : ∀ I, I.length = 12288 → E.toEnv.call (F 4) I = runCode QTerm.termImage I)
    {key : Key} {z : Nat → Poly} {h : Rows} {dir : Nat → List UInt8} {c : Nat → Nat} {M0 M1 : Nat → Nat} {ow bw : Nat} (X : Tl0 E F key z h dir c M0 ow bw)
    (okbad : wordBytes ow ≠ wordBytes bw)
    (hw : (w1B key z h c).length = 768)
    (hM : ∀ a, (a < 2464 ∨ 2496 ≤ a) → M1 a = M0 a) (hsg : wordAt M1 2464 = F 5) (h5 : F 5 < 2^256) (R1 : List Nat) (g1 : Nat) (b1 : List Nat) :
    ∃ S m r g b, Reach4 E ((.run ⟨13182, R1, M1, 2048⟩, g1), b1) ((.run ⟨13666, S, m, r⟩, g), b) ∧
      readMem m 2592 768 = w1B key z h c ∧ wordAt m 2464 = F 5 ∧ wordAt m 2176 = F 1 ∧ wordAt m 2208 = wordAt M0 2208 ∧ wordAt m 2240 = wordAt M0 2240 ∧
      wordAt m 2272 = ow ∧ wordAt m 2304 = bw ∧ ∀ a, 17728 ≤ a → a < 2^64 → m a = M0 a := by
  let J : List Nat := readMem M0 2528 64 ++ w1B key z h c
  obtain ⟨B, hBl, hBb, hB1, hB2⟩ := X.ct
  let E0 := oldE F E (orcCall E (F 1) (orc J B))
  have h0 : I0.Ok F E0 := old_ok F hF E _
  have hb0 : ∀ p, E0.toEnv.code p < 256 := mkCode_lt I0 F
  have hJl : J.length = 832 := by rw [List.length_append, rm_length, hw]
  have ne : ∀ a, a ≠ F 1 → ∀ I, E0.toEnv.call a I = E.toEnv.call a I := fun a h I => if_neg fun e => h e.1
  -- the old code returns the success word
  let u : Nat → Poly := fun j => if j < 5 then z j else c
  have hF' : Term.ForwardOut (cdOfL (readMem M0 3360 12288)) u := by
    apply forwardOut_of_blocks M0 X.lt 3360 u
    intro j hj
    by_cases h5 : j < 5
    · show BlockOK (if j < 5 then z j else c) _
      rw [if_pos h5]
      exact X.z j h5
    · obtain rfl : j = 5 := by omega
      exact X.block
  have old := Q.dfq65x2_tail key u h (orc J B) E0.toEnv (glue h0) (inv h0) (gjd h0) M0 X.lt [] 2048 hF'
    (by rw [X.term]; intro I hI; rw [ne _ hT]; exact term I hI) dir
    (fun cc hcc I => by rw [ne _ (X.slabNe cc hcc)]; exact X.slab cc hcc I) X.mask
    (by rw [X.helper]; exact fun I hI => if_pos ⟨rfl, hI⟩) (orc_len J B hBl) (orc_lt J B hBb)
  have e1 : readMem M0 2208 32 = (orc J B J).take 32 ∧ readMem M0 2240 32 = ((orc J B J).drop 16).take 32 := by
    rw [orc, if_pos rfl]
    refine ⟨?_, ?_⟩
    · rw [List.take_append_of_le_length (by omega)]; exact hB1
    · rw [List.drop_append_of_le_length (by omega), List.take_append_of_le_length (by rw [List.length_drop]; omega)]; exact hB2
  have old : Reach E0.toEnv (.run ⟨13182, [], M0, 2048⟩) (.ret (wordBytes ow)) := by
    have e2 : (if readMem M0 2208 32 = (orc J B J).take 32 ∧ readMem M0 2240 32 = ((orc J B J).drop 16).take 32 then readMem M0 2272 32
        else readMem M0 2304 32) = wordBytes ow := by rw [if_pos e1, rm_wb M0 X.lt 2272, X.ok]
    exact Eq.mp (congrArg (fun x => Reach E0.toEnv (.run ⟨13182, [], M0, 2048⟩) (.ret x)) e2) old
  obtain ⟨m2, R2⟩ := reach3_of_reach E0 ⟨13182, [], M0, 2048⟩ 0 _ old (by intro e; cases e)
  obtain ⟨b2, R4⟩ := reach4_of_reach3 E0 _ _ b1 R2 (by intro e; cases e)
  -- the simulation
  have V : Env2 Tl.G F E0 E :=
    { same := same_withCode E _ _
      i0 := h0
      i1 := h1
      n0 := by decide
      n1 := by decide
      call := fun a I hI => if_neg fun e => hI 832 rfl e.2 }
  have r : RelC Tl.G.D Tl.G.W Tl.G.nf F [] R1 Tl.st ⟨13182, [], M0, 2048⟩ b1 ⟨13182, R1, M1, 2048⟩ b1 := by
    refine ⟨F, fun _ _ => rfl, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, ⟨hM, ?_⟩, nofun⟩
    intro e he
    obtain rfl := List.mem_singleton.mp he
    show wordAt M1 2464 = F 5 % 2^256
    rw [hsg, Nat.mod_eq_of_lt h5]
  rcases sim_end1 V Tl.ok Tl.okst rfl r ⟨_, Or.inl rfl⟩ R4 g1 with ⟨hn, -⟩ | ⟨c', hc', hex, S0, S1, g0, g1', b0, b1', q1, q2, q3, q4, q5⟩
  · exact absurd rfl (hn rfl _)
  have hcc : c'.p0 = 13666 ∧ c'.p1 = 13666 ∧ c'.x = some [(2464, .v 5)] := by
    have : ((Tl.G.Cs.filter Cut.ex).all fun c => Nat.beq c.p0 13666 && Nat.beq c.p1 13666 && decide (c.x = some [(2464, .v 5)])) = true := by decide +kernel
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
  have ip : ∀ x, (2176 ≤ x ∧ x < 2272) ∨ (2272 ≤ x ∧ x < 2336) ∨ (17728 ≤ x ∧ x < 2^64) → inP Tl.G.prot x := by
    intro x hx
    rcases hx with hx | hx | hx
    · exact ⟨(2176, 160), by decide, by omega, by omega⟩
    · exact ⟨(2176, 160), by decide, by omega, by omega⟩
    · exact ⟨(17728, 2^64 - 17728), by decide, by omega, by omega⟩
  have w0 := pr 2176 2208 (by omega) fun x h1 h2 => ip x (by omega)
  have w1 := pr 2208 2240 (by omega) fun x h1 h2 => ip x (by omega)
  have w4 := pr 2240 2272 (by omega) fun x h1 h2 => ip x (by omega)
  have w2 := pr 2272 2304 (by omega) fun x h1 h2 => ip x (by omega)
  have w3 := pr 2304 2336 (by omega) fun x h1 h2 => ip x (by omega)
  -- the last call of the old code
  have hcall : E0.toEnv.call (wordAt m0 2176) (readMem m0 2528 832) = some (orc J B (readMem m0 2528 832)) := by
    rw [w0, X.helper]; exact if_pos ⟨rfl, rm_length _ _ _⟩
  obtain ⟨g3, b3, q6⟩ := lastO h0 s0 m0 r0 b0 _ (orc_len _ _ hBl _) hcall g0
  have q7 := reach4_end_unique E0 _ _ _ _ _ _ _ q1 q6 trivial trivial
  have hI : readMem m0 2528 832 = J := by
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
  have hw1 : readMem m0 2592 768 = w1B key z h c := by
    have : readMem m0 2528 64 ++ readMem m0 2592 768 = J := by rw [← hI]; exact (rm_split m0 2528 64 768).symm
    exact (List.append_inj this (by rw [rm_length, rm_length])).2
  have kp : ∀ a, a + 32 ≤ 2464 → wordAt m1 a = wordAt m0 a := fun a ha =>
    Rec.wordAt_congr _ _ _ fun j hj => hm.1 _ (Or.inl (show a + j < 2464 by omega))
  refine ⟨s1, m1, r1, g1', b1', q3, ?_, ?_, (kp _ (by omega)).trans (w0.trans X.helper), (kp _ (by omega)).trans w1, (kp _ (by omega)).trans w4,
    (kp _ (by omega)).trans (w2.trans X.ok), (kp _ (by omega)).trans (w3.trans X.bad), fun a h1 h2 => (hm.1 a (Or.inr (show 2464 + 32 ≤ a by omega))).trans (q5 a (ip a (by omega)))⟩
  · rw [← hw1]
    exact rm_ext _ _ _ _ _ fun j hj => hm.1 _ (Or.inr (show 2464 + 32 ≤ 2592 + j by omega))
  · have := hm.2 _ (List.mem_singleton.mpr rfl)
    dsimp only at this
    rw [this]
    show ρ 5 % 2^256 = _
    rw [hρ 5 (by decide), Nat.mod_eq_of_lt h5]

end MLDSA.KS.H4.V65X2
