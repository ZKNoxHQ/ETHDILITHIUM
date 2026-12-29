/- SPDX-License-Identifier: MIT
   DFQ87G3H from the challenge stage to the return, for a signature that the decode stage accepts and a challenge that
   the sampler draws. -/
import L4e.ShakeM
import H4.M87G3
set_option autoImplicit false

namespace MLDSA.KS.H4.V87G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.H87G (AtTail87 Pre87 pretail87)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb keccakF PermEnv tapeN rm_of_getD)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt)

set_option maxRecDepth 100000
attribute [local irreducible] mstore writeMem readMem

theorem ws (f g : Nat → Nat) (a b : Nat) (h : ∀ j, j < 32 → f (a + j) = g (b + j)) : wordAt f a = wordAt g b := by
  have key : ∀ n, (∀ j, j < n → f (a + j) = g (b + j)) → wordN n f a = wordN n g b := by
    intro n
    induction n with
    | zero => intro _; rfl
    | succ n ih => intro h; rw [wordN_succ, wordN_succ, ih fun j hj => h j (by omega), h n (by omega)]
  exact key 32 h

/-- What DFQ87G3H does from the challenge stage, for a challenge c that the sampler draws. -/
theorem stage87 {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8}
    (X : HEnv87 E xs key F cal addr dir) (sg : Nat) (h5 : F 5 = sg) (hsg : sg < 2^64) (T : List Nat) 
    {ow bw : Nat} (okbad : wordBytes ow ≠ wordBytes bw)
    {z : Nat → Poly} {h : Rows} {c : Nat → Nat} (n : Nat)
    (hc : sampleNoble .l87 (sgnOf (tapeN shakeM keccakF n (cdB E sg 64))) ((tapeN shakeM keccakF n (cdB E sg 64)).drop 8) = some c)
    (hw : (w1B key z h c).length = 1024) (R : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256)
    (hmask : ∀ r, r < 8 → ∀ k, (wordAt mem (3328 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hblk : ∀ j, j < 7 → BlockOK (z j) (readMem mem (3584 + 2048 * j) 2048))
    (hct : ∀ i, i < 64 → mem (17952 + i) = (E.toEnv.cd (sg + i)).toNat) (h64 : wordAt mem 17920 = 64)
    (hfp : 26592 ≤ wordAt mem 64) (hfp2 : wordAt mem 64 < 2^32)
    (hok : wordAt mem 2272 = ow) (hbad : wordAt mem 2304 = bw)
    (y : Nat) {out1 : List Nat} (O1 : Out87a (absorb keccakF T) (cdB E (sg + 4627) 600) (cdB E sg 64) out1) (r1 : Nat) (b1 : List Nat) :
    RunEnd E ⟨57684, 19768 :: F 3 :: 17920 :: 2048 :: sg :: F 1 :: y :: R, k4 E sg mem out1, r1⟩ b1
      (.ret (if cdB E (sg + 4627) 600 = hint87 (shakeP keccakF T 64 ++ w1B key z h c) ∧
          cdB E sg 64 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 64
        then wordBytes ow else wordBytes bw)) := by
  have hF := X.lt
  have h1 := X.code
  obtain ⟨hK, kroot, kdir, ktr, kfr0⟩ := k2_read E mem hmem (by rw [X.root]; exact X.codeBytes)
  obtain ⟨hM, kbl, kst, kfr1⟩ := k4_read E sg mem out1 O1.len O1.lt hK
  have kfr : ∀ a, (a < 2336 ∨ 2496 ≤ a) → a < 19432 ∨ 26592 ≤ a → k4 E sg mem out1 a = mem a := fun a h1 h2 =>
    (kfr1 a (by omega)).trans (kfr0 a h1 (by omega))
  generalize hM2 : k4 E sg mem out1 = M2 at *
  have kw : ∀ a, a + 32 ≤ 2336 ∨ 2496 ≤ a → a + 32 ≤ 19432 → wordAt M2 a = wordAt mem a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a fun j hj => kfr _ (by omega) (Or.inl (by omega))
  intro g
  have h0 := olds_ok F hF E
  have hb0 := mkCode_lt I0s F
  -- the challenge stage of the old code
  have P : Pre87 (E0 F E) shakeM (F 0) (F 2) (F 3) (F 4) KC cal :=
    { host := hostCode h0 hb0 (hF 0 (by decide)) (hF 2 (by decide)) (hF 3 (by decide)) (hF 4 (by decide))
      self := { selfCall X.self (hF 0 (by decide)) with }
      spec := fwdSpec
      raw := fwdRaw
      shake := X.shake
      shakeLen := Host.M.shakeM_length
      shakeBytes := Host.M.shakeM_lt }
  have Y : PermEnv (E0 F E) (F 2) keccakF := ⟨X.perm.perm, X.perm.lanes, X.perm.cdz⟩
  have ct2 : readMem M2 17952 64 = cdB E sg 64 := by
    apply rm_of_getD _ _ _ _ (cdB_len _ _ _)
    intro i hi
    rw [kfr _ (by omega) (by omega), hct i hi]
    simp [cdB, List.getD_eq_getElem?_getD, hi]
  have e64 : wordAt M2 64 = wordAt mem 64 := kw _ (by omega) (by omega)
  have l64 : wordAt M2 17920 = 64 := (kw _ (by omega) (by omega)).trans h64
  obtain ⟨MC, g1, b2, old1, AT⟩ := pretail87 shakeM (E0 F E) (F 0) (F 2) (F 3) (F 4) KC cal P keccakF Y sg 0 (by omega) _ n c hc
    [] M2 r1 b1 hM ct2 l64 (by rw [e64]; omega) (by rw [e64]; exact hfp2) 0
  obtain ⟨ro, go, bo, old2⟩ := old_first hF E sg 0 h5 [] M2 r1 0 b1 X.shake l64 hM (by
    intro i hi
    rw [kbl i hi, ct2, MLDSA.KS.Host.M.shakeM_bytes _ (cdB_lt _ _ _)]
    exact (O1.ball i (by omega)).trans (if_pos hi))
  have old := reach_cut old2 old1 (noBack (envN hF E NbT.G rfl rfl (by decide)) NbT.ok NbT.okst rfl
        (fun _ => ⟨F, fun _ _ => rfl, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩)
        (show stopT NbT.G.stops 57856 ≠ none by decide) (by rfl))
  -- the challenge stage of DFQ87G3H
  have rel : RelC St.G.D St.G.W St.G.nf F [0] (y :: R) St.st ⟨57856, 19768 :: 1 :: 128 :: F 3 :: 17920 :: 0 :: sg :: F 2 :: 0 :: [], M2, ro⟩ bo
      ⟨57684, 19768 :: F 3 :: 17920 :: 2048 :: sg :: F 1 :: y :: R, M2, r1⟩ b1 := by
    refine ⟨F, fun _ _ => rfl, rfl, rfl, ?_, ?_, fun h => absurd h (by decide), rfl, ?_⟩
    · subst h5; rfl
    · subst h5; rfl
    · intro e he
      obtain rfl := List.mem_singleton.mp he
      exact l64
  obtain ⟨N, hN⟩ := old
  have N0 : 0 < N := by
    rcases Nat.eq_zero_or_pos N with rfl | h
    · cases hN
    · exact h
  -- both codes come to the same point just before the words that they leave for the tail
  have cut : ∃ (m : Nat → Nat) (r go' g1' : Nat) (bo' : List Nat), runN4 (E0 F E) go' ((.run ⟨57772, F 2 :: sg :: 32 :: 0 :: [], m, r⟩, g1'), bo') =
      ((.run ⟨50815, 0 :: [], MC, 2048⟩, g1), b2) ∧ ∃ g2 b3, Reach4 E ((.run ⟨57684, 19768 :: F 3 :: 17920 :: 2048 :: sg :: F 1 :: y :: R, M2, r1⟩, g), b1)
        ((.run ⟨58177, F 1 :: sg :: 32 :: y :: R, m, r⟩, g2), b3) := by
    rcases sim_run (envD hF h1 St.G rfl rfl (by decide)) St.ok _ (Or.inr ⟨⟨50815, 0 :: [], MC, 2048⟩, rfl, show stopT St.G.stops 50815 ≠ none by decide⟩)
        N N0 St.st _ _ go g bo b1 St.okst rfl rel (fun _ _ => rfl) hN with
      ⟨⟨⟨o, h | h⟩, -⟩, -⟩ | ⟨c', hc', S0', S1', g0', g1', b0', b1', k, q0, q1, -, q2, q3, -⟩
    · cases h
    · cases h
    · have hex : c'.ex = true := by
        rcases q1 with h | rfl
        · exact h
        · have h : (St.G.Cs.all fun c => !Nat.beq c.p0 50815) = true := by decide +kernel
          have h := List.all_eq_true.mp h c' hc'
          obtain ⟨-, -, p0, -⟩ := q3
          cases q0
          have p0 : 50815 = c'.p0 := p0
          rw [← p0] at h
          exact absurd h (by decide)
      obtain rfl := List.mem_singleton.mp (exits St.ex_ok hc' hex)
      obtain ⟨σ, hF6, p0, p1, a0, a1, a2, a3, -⟩ := q3
      obtain ⟨pp, ss, mm, rr⟩ := S0'
      obtain ⟨pp', ss', mm', rr'⟩ := S1'
      dsimp only at p0 p1 a0 a1 a2 a3
      obtain ⟨rfl, rfl⟩ := a2 rfl
      have a3 : mm' = mm := a3
      have e : σ 5 = sg := (hF6 5 (by decide)).trans h5
      have a0 : ss = [σ 2, σ 5, 32] ++ [0] := a0
      have a1 : ss' = [σ 1, σ 5, 32] ++ (y :: R) := a1
      rw [e, hF6 2 (by decide)] at a0
      rw [e, hF6 1 (by decide)] at a1
      subst p0 p1 a0 a1 a3
      exact ⟨_, _, k, _, _, q0, _, _, q2⟩
  obtain ⟨mq, rq, k, gq, bq, oq, g2, b3, q1⟩ := cut
  obtain ⟨rfl, M1, wn, a3, a5, aH, a6⟩ := last_words hF h1 sg y h5 hsg R mq rq (by
    rintro ⟨pp, ss, mm, rr⟩ p0 a0
    dsimp only at p0 a0
    subst p0 a0
    exact noBack (envN hF E NbS.G rfl rfl (by decide)) NbS.ok NbS.okst rfl
        (fun _ => ⟨F, fun _ _ => rfl, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩)
        (show stopT NbS.G.stops 50815 ≠ none by decide) (by rfl)) oq
  obtain ⟨b4', wn⟩ := wn b3
  obtain ⟨g2', wn⟩ := wn g2
  have q1 := reach4_trans q1 wn
  have M1lt := a6 AT.lt
  have ar : ∀ a n, (a + n ≤ 2176 ∨ 2208 ≤ a) ∧ (a + n ≤ 2432 ∨ 2464 ≤ a) → readMem M1 a n = readMem MC a n := fun a n h => rm_ext _ _ _ _ _ fun j hj => a3 _ (by omega) (by omega)
  have aw : ∀ a, (a + 32 ≤ 2176 ∨ 2208 ≤ a) ∧ (a + 32 ≤ 2432 ∨ 2464 ≤ a) → wordAt M1 a = wordAt MC a := fun a h => Rec.wordAt_congr _ _ a fun j hj => a3 _ (by omega) (by omega)
  -- the memory at the tail
  have fr : ∀ a, 2272 ≤ a → a < 17920 ∨ 22016 ≤ a ∧ a < wordAt mem 64 → MC a = M2 a := fun a h1 h2 => AT.frame a h1 (by rw [e64]; exact h2)
  have frw : ∀ a, 2272 ≤ a → a + 32 ≤ 17920 ∨ 22016 ≤ a ∧ a + 32 ≤ wordAt mem 64 → wordAt MC a = wordAt M2 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a fun j hj => fr _ (by omega) (by omega)
  have hS : ∀ cc, cc < 3 → wordAt MC (2336 + 32 * cc) = addr cc := by
    intro cc hcc
    rw [frw _ (by omega) (by omega)]
    apply Rec.wordAt_bytes _ _ _ (X.addrLt cc)
    intro i hi
    cases cc with
    | zero => rw [show 2336 + 32 * 0 + i = 2336 + i by omega, kfr1 _ (by omega), kroot i hi, X.root]
    | succ n =>
      rw [show 2336 + 32 * (n + 1) + i = 2368 + (32 * n + i) by omega, kfr1 _ (by omega), kdir _ (by omega), X.root, ← Nat.add_assoc]
      exact X.dirAddr n (by omega) i hi
  have TL : Tl0 E F key z h dir c M1 ow bw :=
    { lt := M1lt
      term := (aw _ (by omega)).trans AT.term
      helper := aH
      block := by rw [ar _ _ (by omega)]; exact AT.block
      ct := ⟨cdB E sg 64, cdB_len _ _ _, cdB_lt _ _ _, by rw [ar _ _ (by omega), rm_wb _ AT.lt, AT.ct]; exact cdB_w E sg 64 0 (by decide),
        by rw [ar _ _ (by omega), rm_wb _ AT.lt, AT.ct2]; exact cdB_w E sg 64 32 (by decide)⟩
      z := fun j hj => by
        rw [ar _ _ (by omega), rm_ext MC mem _ (3584 + 2048 * j) _ (fun i _ => (fr _ (by omega) (by omega)).trans (kfr _ (by omega) (by omega)))]
        exact hblk j hj
      mask := fun r hr k _ => by rw [aw _ (by omega), frw _ (by omega) (by omega), kw _ (by omega) (by omega)]; exact hmask r hr k
      slab := fun cc hcc I => by rw [aw _ (by omega), hS cc hcc]; exact X.slab cc hcc I
      slabNe := fun cc hcc => by rw [aw _ (by omega), hS cc hcc]; exact X.addrNe cc hcc
      ok := by rw [aw _ (by omega), frw _ (by omega) (by omega), kw _ (by omega) (by omega)]; exact hok
      bad := by rw [aw _ (by omega), frw _ (by omega) (by omega), kw _ (by omega) (by omega)]; exact hbad }
  obtain ⟨S, m, r, g3, b4, q3, m1, m2, m3, m4, m8, m5, m6, m7⟩ := tail_w1 hF h1 X.termNe X.term TL okbad hw (y :: R) g2' b4'
  -- the last hash
  have mS : ∀ i, i < 800 → m (25792 + i) = out1.getD (160 + i) 0 := fun i hi =>
    (m7 _ (by omega) (by omega)).trans ((a3 _ (by omega) (by omega)).trans <| (fr _ (by omega) (Or.inr ⟨by omega, by omega⟩)).trans (kst i hi))
  have mX : ∀ i, i < 800 → (readMem m 25792 800).getD i 0 = out1.getD (160 + i) 0 := fun i hi => by
    rw [rm_getD _ _ _ _ hi]; exact mS i hi
  have S4 : St4 (fun x => (readMem m 25792 800).getD x 0) 0 (mid87 (absorb keccakF T) (cdB E (sg + 4627) 600) (cdB E sg 64)) := by
    intro i hi k hk
    rw [← O1.st i hi k hk]
    refine congrArg (fun w => _root_.X4.lane4 w k) (ws _ _ _ _ fun j hj => ?_)
    exact (mX _ (by omega)).trans (congrArg (fun a => out1.getD a 0) (by omega))
  have hwb : ∀ v ∈ w1B key z h c, v < 256 := by
    intro v hv
    obtain ⟨r, -, hv⟩ := List.mem_flatMap.mp hv
    obtain ⟨u, -, rfl⟩ := List.mem_map.mp hv
    exact u.toNat_lt
  have hXb : ∀ v ∈ readMem m 25792 800, v < 256 := by
    intro v hv
    unfold readMem at hv
    obtain ⟨i, hi, rfl⟩ := List.mem_map.mp hv
    rw [mS i (List.mem_range.mp hi), List.getD_eq_getElem?_getD]
    cases h : out1[160 + i]? with
    | none => decide
    | some v => exact O1.lt v (List.mem_of_getElem? h)
  obtain ⟨out, call, OUT⟩ := X.hint2 _ (cdB E (sg + 4627) 600) (readMem m 25792 800) T (cdB E sg 64) hw (cdB_len _ _ _) (rm_length _ _ _) hwb (cdB_lt _ _ _) hXb S4
  obtain ⟨g4, b5, q4⟩ := lastH h1 S m r b4 sg (m2.trans a5) (by omega) out OUT.len (by rw [m3, m1]; exact call) g3
  refine ⟨g4, b5, reach4_trans q1 (reach4_trans q3 ?_)⟩
  rw [m4, aw _ (by omega), AT.ct, m8, aw _ (by omega), AT.ct2, m5, m6] at q4
  have tk : cdB E (sg + 4627) 600 = hint87 (shakeP keccakF T 64 ++ w1B key z h c) →
      out.take 64 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 64 := by
    intro hh
    have l : (shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 64).length = 64 := Host.squeeze_length _ _
    apply List.ext_getElem?
    intro i
    by_cases hi : i < 64
    · have := OUT.digest hh i (by omega)
      rw [List.getElem?_take_of_lt hi]
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by rw [OUT.len]; omega)] at this
      rw [List.getElem?_eq_getElem (by rw [OUT.len]; omega), List.getElem?_eq_getElem (by omega)]
      refine congrArg some (this.trans ?_)
      show ((shakeP _ _ 64)[i]?).getD 0 = _
      rw [List.getElem?_eq_getElem (by omega)]
      rfl
    · rw [List.getElem?_eq_none (by rw [List.length_take]; omega), List.getElem?_eq_none (by rw [show (shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 64).length = 64 from l]; omega)]
  have e : (wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = cdword (E0 F E).toEnv.cd sg ∧
        wordAt (fun x => out.getD x 0) 32 = cdword (E0 F E).toEnv.cd (sg + 32)) ↔
      (cdB E (sg + 4627) 600 = hint87 (shakeP keccakF T 64 ++ w1B key z h c) ∧
          cdB E sg 64 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 64) := by
    rw [OUT.differ]
    constructor
    · rintro ⟨a, b⟩
      exact ⟨a, ((word_ct E sg out OUT.len OUT.lt).mp b).trans (tk a)⟩
    · rintro ⟨a, b⟩
      exact ⟨a, (word_ct E sg out OUT.len OUT.lt).mpr (b.trans (tk a).symm)⟩
  by_cases hh : cdB E (sg + 4627) 600 = hint87 (shakeP keccakF T 64 ++ w1B key z h c) ∧
          cdB E sg 64 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 64
  · rw [if_pos hh]; rw [if_pos (e.mpr hh)] at q4; exact q4
  · rw [if_neg hh]; rw [if_neg (fun x => hh (e.mp x))] at q4; exact q4

end MLDSA.KS.H4.V87G3
