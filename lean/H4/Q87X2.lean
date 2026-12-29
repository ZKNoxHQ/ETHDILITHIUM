/- SPDX-License-Identifier: MIT
   DFQ87X2H from the decode stage, against the base model and FIPS 204: the three cases of a signature of 4,627 bytes
   followed by 600 bytes (rejected by the decode stage, challenge drawn, challenge never drawn). -/
import H4.N87X2
import H4.Honest
import L14c.Verify87N
import L14b.Bridge87
set_option autoImplicit false

namespace MLDSA.KS.H4.V87X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_bytes tapeN_shakeM)
open MLDSA.KS.H44 (reach5_det div5_of_run5)
open MLDSA.KS.Dec (zcoef)
open MLDSA.KS.L5g (ZRange87)
open MLDSA.KS.H87 (kHint87 kPoly87 kHint87_idx kHint87_cnt kPoly87_poly good_iff87 fields87 zN87 uOf87 XofN87 xofN87_fips)
open MLDSA.KS.L5d (zOf87 cOf87)
open MLDSA.KS.Host (OKW FAILW shakeP shakeK squeeze absorb keccakF PermEnv tapeN tapeN_lt tapeN_len8 rm_of_getD SigAt getD_map_toNat getD_take'
  blockOK_congr signs_of draws_of map_toNat_ofNat xofN shakeK_lt shakeK_length shake256_shakeP fips_hash map_ofNat_toNat)
open MLDSA.KS.Rec (sgnOf)

set_option maxRecDepth 100000

/-- The memory at the decode stage: the transcript T from 20224 (tr is not there yet), its length, the two return words,
    and the free pointer. -/
structure EntM (mem : Nat → Nat) (T : List Nat) (ow bw : Nat) : Prop where
  lt : ∀ a, mem a < 256
  len : wordAt mem 20192 = T.length
  body : ∀ i, 64 ≤ i → i < T.length → mem (20224 + i) = T.getD i 0
  ok : wordAt mem 2272 = ow
  bad : wordAt mem 2304 = bw

/-- The hashes of FIPS 202 are those of the helper. -/
theorem hash_toNat (a n : Nat) (I : Bytes) (l : Nat) (hl : l ≤ 136) :
    ((fips a n).hash I l).map UInt8.toNat = shakeP keccakF (I.map UInt8.toNat) l := by
  rw [fips_hash, shake256_shakeP I l hl]

theorem w1B_eq (key : Key) (x : Nat) (hr : Rows) (c : Nat → Nat) :
    w1B key (zN87 x) hr c = (wN .l87 key x hr c).map UInt8.toNat := by
  have ez : zOf87 (uOf87 (zN87 x) c) = responseN .l87 x := by
    unfold zOf87 responseN
    apply congrArg List.toArray
    apply List.map_congr_left
    intro j hj
    have hj7 : j < 7 := List.mem_range.mp hj
    show transformE false (uOf87 (zN87 x) c (j / 4) (j % 4)) = _
    unfold uOf87
    rw [if_pos (by omega), show 4 * (j / 4) + j % 4 = j by omega, transform_eq]
    rfl
  have ec : cOf87 (uOf87 (zN87 x) c) = transformN false c := by
    show transformE false (uOf87 (zN87 x) c 1 3) = _
    unfold uOf87
    rw [if_neg (by decide), transform_eq]
  unfold w1B wN
  dsimp only
  rw [ez, ec, List.map_flatMap]
  rfl

theorem w1B_len (key : Key) (z : Nat → Poly) (hr : Rows) (c : Nat → Nat) : (w1B key z hr c).length = 1024 := by
  have h : ∀ r, ((nobleRow .l87 key (zOf87 (uOf87 z c)) (cOf87 (uOf87 z c)) hr r).map UInt8.toNat).length = 128 := by
    intro r
    rw [List.length_map]
    unfold nobleRow emitLE
    rw [List.length_map, List.length_range]
    rfl
  unfold w1B
  dsimp only
  rw [List.length_flatMap, List.map_congr_left (fun r _ => h r)]
  rfl

theorem cdB_sig (E : Env3) (sg : Nat) (sig : Bytes) (hs : SigAt E.toEnv.cd sg sig) (a n : Nat) (h : a + n ≤ sig.length) :
    cdB E (sg + a) n = ((sig.drop a).take n).map UInt8.toNat := by
  apply List.ext_getElem?
  intro i
  by_cases hi : i < n
  · simp only [cdB, List.getElem?_map, List.getElem?_range hi, Option.map_some, List.getElem?_take_of_lt hi, List.getElem?_drop]
    rw [show sg + a + i = sg + (a + i) by omega, hs (a + i) (by omega), List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    rfl
  · rw [List.getElem?_eq_none (by rw [cdB_len]; omega), List.getElem?_eq_none (by simp; omega)]

theorem ok_congr {I : Img} {F F' : Nat → Nat} {E : Env3} (h : I.Ok F E) (hi : ∀ e ∈ I.im, F e.2 = F' e.2) : I.Ok F' E :=
  ⟨h.code, h.jd, fun e he => ⟨(h.imm e he).1, (h.imm e he).2.trans (hi e he)⟩⟩

theorem set5_ok {F : Nat → Nat} {E : Env3} (h : I1.Ok F E) (v : Nat) : I1.Ok (fun i => if i = 5 then v else F i) E :=
  ok_congr h (by
    intro e he
    have : (I1.im.all fun e => !Nat.beq e.2 5) = true := by decide
    have := List.all_eq_true.mp this e he
    simp only [Bool.not_eq_true'] at this
    exact (if_neg fun h => by rw [h] at this; cases this).symm)

theorem set5_lt {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) (v : Nat) : ∀ i, i < 5 → (if i = 5 then v else F i) < 2^256 :=
  fun i hi => by rw [if_neg (by omega)]; exact hF i hi

theorem set5_self {F : Nat → Nat} {E : Env3} {cal : List Nat → Env3} (SC : SelfH F E cal) (v : Nat) :
    SelfH (fun i => if i = 5 then v else F i) E cal :=
  { SC with ok := fun K => set5_ok (SC.ok K) v }

section
variable {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8}

theorem set5_env (X : HEnv87 E xs key F cal addr dir) (v : Nat) : HEnv87 E xs key (fun i => if i = 5 then v else F i) cal addr dir :=
  { X with code := set5_ok X.code v, lt := set5_lt X.lt v, self := set5_self X.self v }

/-- The transcript of FIPS 204 starts with tr. -/
theorem tr_facts (X : HEnv87 E xs key F cal addr dir) (ctx msg : Bytes) (T : List Nat) (hT : T = (msgN key.tr ctx msg).map UInt8.toNat) :
    64 ≤ T.length ∧ (∀ i, i < 64 → T.getD i 0 = (key.tr.getD i 0).toNat) ∧ ∀ v ∈ T, v < 256 := by
  have trl : 64 ≤ T.length := by rw [hT, List.length_map]; unfold msgN; rw [List.length_append, X.trLen]; omega
  have trb : ∀ i, i < 64 → T.getD i 0 = (key.tr.getD i 0).toNat := by
    intro i hi
    rw [hT, getD_map_toNat]
    unfold msgN
    rw [Host.getD_append_l _ _ _ _ (by rw [X.trLen]; exact hi)]
  have tb : ∀ v ∈ T, v < 256 := by
    intro v hv
    rw [hT] at hv
    obtain ⟨u, -, rfl⟩ := List.mem_map.mp hv
    exact u.toNat_lt
  exact ⟨trl, trb, tb⟩

/-- The decode stage rejects. -/
theorem core_rej (X : HEnv87 E xs key F cal addr dir) (sg : Nat) (hsg : sg < 2^64) (sig : Bytes) (hl : sig.length = 4627)
    (hs : SigAt E.toEnv.cd sg sig)
    (hb : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = none ∨ goodN .l87 (fields .l87 sig) = false)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨21703, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  refine dec_rej L14b.hint87Spec X.lt X.code X.self sg hsg ?_ R mem rds buf
  rcases hb with h | h
  · exact Or.inl (by rw [kHint87_idx _ _ sig hl hs, kHint87_cnt _ _ sig hl hs]; exact h)
  · have nz : ¬ ∀ j, j < 7 → ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j)) := by
      intro g
      have := (good_iff87 _ _ sig hl hs).mpr g
      rw [h] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj4, hnz⟩ := Classical.not_imp.mp hj
    exact Or.inr ⟨j, hj4, hnz⟩

/-- From the decode stage to the challenge stage, with the first call of the helper. -/
theorem core_dec (X : HEnv87 E xs key F cal addr dir) (sg : Nat) (hsg : sg < 2^64) (sig : Bytes) (hl : sig.length = 4627)
    (hs : SigAt E.toEnv.cd sg sig) (hr : Rows) (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hr)
    (hg : goodN .l87 (fields .l87 sig) = true) (R : List Nat) (mem : Nat → Nat) (T : List Nat) (hT2 : T.length < 128)
    (hTb : ∀ v ∈ T, v < 256) (hTr : ∀ i, i < 64 → T.getD i 0 = (key.tr.getD i 0).toNat) (ow bw : Nat) (N : EntM mem T ow bw)
    (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ M out r1 g1 b1, Reach5 E xs ((.run ⟨21703, hstk F sg R, mem, rds⟩, g), buf)
        ((.run ⟨22315, 19864 :: F 3 :: 18016 :: 2048 :: sg :: F 1 :: 0xfdb52ce7 :: R, k4 E sg M out, r1⟩, g1), b1) ∧
      Out87a (absorb keccakF T) (cdB E (sg + 4627) 600) (cdB E sg 64) out ∧ EntM M T ow bw ∧ wordAt M 64 = 0x8fa0 ∧
      (∀ r, r < 8 → ∀ k, (wordAt M (3424 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 7 → BlockOK (zN87 (fields .l87 sig) j) (readMem M (3680 + 2048 * j) 2048)) ∧
      (∀ i, i < 64 → M (18048 + i) = (E.toEnv.cd (sg + i)).toNat) ∧ wordAt M 18016 = 64 := by
  obtain ⟨M, r', g', b', h, m1, m2, m3, m4, m5, m6, m7⟩ := dec_acc L14b.hint87Spec X.lt X.code X.self sg hsg hr
    (by rw [kHint87_idx _ _ sig hl hs, kHint87_cnt _ _ sig hl hs]; exact hn) ((good_iff87 _ _ sig hl hs).mp hg) R mem N.lt rds buf g
  have w : ∀ a, 96 ≤ a → a + 32 ≤ 3424 ∨ 18112 ≤ a → wordAt M a = wordAt mem a := fun a h0 h => Rec.wordAt_congr _ _ a fun j hj => m5 _ (by omega) (by omega)
  obtain ⟨hK, kroot, kdir, ktr, kfr⟩ := k2_read E M m4 (by rw [X.root]; exact X.codeBytes)
  have mT : readMem (k2 E M) 20224 T.length = T := by
    apply rm_of_getD _ _ _ _ rfl
    intro i hi
    rcases Nat.lt_or_ge i 64 with h | h
    · rw [ktr i h, X.root, X.dirTr i h, hTr i h]
    · rw [kfr _ (by omega) (by omega), m5 _ (by omega) (by omega)]; exact N.body i h hi
  have tl : wordAt (k2 E M) 20192 = T.length := by
    rw [Rec.wordAt_congr _ M 20192 (fun j hj => kfr _ (by omega) (by omega)), w _ (by omega) (by omega)]; exact N.len
  obtain ⟨out, call, O1⟩ := X.hint1 (cdB E sg 64) (cdB E (sg + 4627) 600) T (cdB_len _ _ _) (cdB_len _ _ _) hT2 (cdB_lt _ _ _) (cdB_lt _ _ _) hTb
  obtain ⟨r1, b1, k⟩ := key_run (F := fun i => if i = 5 then sg else F i) (set5_ok X.code sg) xs (by rw [X.root]; exact X.rootSize) sg 0xfdb52ce7 rfl hsg R M r' b' T hT2 mT tl
    out O1.len call
  obtain ⟨g1, k⟩ := k g'
  refine ⟨M, out, r1, g1, b1, reach5_trans (reach5_of_reach4 E xs _ _ h (by intro e; cases e)) k, O1,
    ⟨m4, (w _ (by omega) (by omega)).trans N.len, fun i h1 h2 => (m5 _ (by omega) (by omega)).trans (N.body i h1 h2),
      (w _ (by omega) (by omega)).trans N.ok, (w _ (by omega) (by omega)).trans N.bad⟩, m6, m1, ?_, m3, m7⟩
  intro j hj
  apply blockOK_congr _ _ _ _ (m2 j hj)
  intro k hk
  rw [fields87]
  exact L5g.zcoef87_noble _ _ j (kPoly87_poly _ _ sig hl hs j hj) k hk

theorem toNat_inj {a b : Bytes} (h : a.map UInt8.toNat = b.map UInt8.toNat) : a = b := by
  rw [← map_ofNat_toNat a, ← map_ofNat_toNat b, h]

theorem ret_unique {x : (Res × Nat) × List Nat} {o o' : List Nat} {g g' : Nat} {b b' : List Nat}
    (h : Reach5 E xs x ((.ret o, g), b)) (h' : Reach5 E xs x ((.ret o', g'), b')) : o = o' := by
  obtain ⟨k, hk⟩ := reach5_det E xs _ _ _ _ _ h h' trivial
  rw [runN5_halted E xs (.ret o) g b trivial k] at hk
  cases hk
  rfl

/-- The challenge is drawn: the return word tells if the 600 bytes are the hint of `lastMsg` and c̃ its hash. -/
theorem core_acc (X : HEnv87 E xs key F cal addr dir) (sg : Nat) (hsg : sg < 2^64) (msg sig ctx : Bytes) (hl : sig.length = 4627)
    (hs : SigAt E.toEnv.cd sg sig) (a n : Nat) (M : Bytes) (hM : lastMsg .l87 (fips a (n + 1)) key msg sig ctx = some M)
    (R : List Nat) (mem : Nat → Nat) (T : List Nat) (hT : T = (msgN key.tr ctx msg).map UInt8.toNat) (hT2 : T.length < 128)
    (ow bw : Nat) (okbad : wordBytes ow ≠ wordBytes bw) (N : EntM mem T ow bw) (rds : Nat) (buf : List Nat) :
    RunEnd5 E xs ⟨21703, hstk F sg R, mem, rds⟩ buf
      (.ret (if cdB E (sg + 4627) 600 = hint87 (M.map UInt8.toNat) ∧ sig.take 64 = (fips a (n + 1)).hash M 64
        then wordBytes ow else wordBytes bw)) := by
  unfold lastMsg at hM
  cases hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) with
  | none => rw [hn] at hM; cases hM
  | some hr =>
    rw [hn] at hM
    dsimp only at hM
    by_cases hg : goodN .l87 (fields .l87 sig) = true
    case neg => rw [if_neg hg] at hM; cases hM
    rw [if_pos hg, show Level.l87.ct = 64 from rfl, (xofN87_fips a n).tape, signs_of _ (tapeN_lt _ _ _ _ (shakeK_lt _)) (tapeN_len8 _ _ _ _ (shakeK_length _)),
      draws_of _ (tapeN_lt _ _ _ _ (shakeK_lt _))] at hM
    cases hc : sampleNoble .l87 (sgnOf (tapeN shakeK keccakF n ((sig.take 64).map UInt8.toNat)))
        ((tapeN shakeK keccakF n ((sig.take 64).map UInt8.toNat)).drop 8) with
    | none => rw [hc] at hM; cases hM
    | some c =>
      rw [hc] at hM
      have hM : (fips a (n + 1)).hash (msgN key.tr ctx msg) 64 ++ wN .l87 key (fields .l87 sig) hr c = M := Option.some.inj hM
      have ect : cdB E sg 64 = (sig.take 64).map UInt8.toNat := by
        have := cdB_sig E sg sig hs 0 64 (by omega)
        rw [List.drop_zero] at this
        exact this
      obtain ⟨trl, trb, tb⟩ := tr_facts X ctx msg T hT
      intro g
      obtain ⟨M1, out1, r1, g1, b1, h, O1, N1, m0, m1, m2, m3, m4⟩ := core_dec X sg hsg sig hl hs hr hn hg R mem T hT2 tb trb ow bw N rds buf g
      have S := stage87 (F := fun i => if i = 5 then sg else F i) (set5_env X sg) sg rfl hsg T okbad (z := zN87 (fields .l87 sig)) (h := hr) (c := c) n
        (by rw [ect, tapeN_shakeM]; exact hc) (w1B_len _ _ _ _) R M1 N1.lt m1 m2 m3 m4 (by rw [m0]; decide) (by rw [m0]; decide) N1.ok N1.bad 0xfdb52ce7 O1 r1 b1
      obtain ⟨g2, b2, S⟩ := S g1
      have em : shakeP keccakF T 64 ++ w1B key (zN87 (fields .l87 sig)) hr c = M.map UInt8.toNat := by
        rw [← hM, List.map_append, hash_toNat _ _ _ _ (by decide), hT, w1B_eq]
      rw [em, ect, ← hash_toNat a (n + 1) M 64 (by decide)] at S
      refine ⟨g2, b2, reach5_trans h (reach5_of_reach4 E xs _ _ ?_ (by intro e; cases e))⟩
      have e : (cdB E (sg + 4627) 600 = hint87 (M.map UInt8.toNat) ∧ sig.take 64 = (fips a (n + 1)).hash M 64) ↔
          (cdB E (sg + 4627) 600 = hint87 (M.map UInt8.toNat) ∧ (sig.take 64).map UInt8.toNat = ((fips a (n + 1)).hash M 64).map UInt8.toNat) :=
        ⟨fun h => ⟨h.1, by rw [h.2]⟩, fun h => ⟨h.1, toNat_inj h.2⟩⟩
      simp only [e]
      exact S

/-- The challenge is never drawn: DFQ87X2H does not return and does not revert. -/
theorem core_div (X : HEnv87 E xs key F cal addr dir) (sg : Nat) (hsg : sg < 2^64) (msg sig ctx : Bytes) (hl : sig.length = 4627)
    (hs : SigAt E.toEnv.cd sg sig) (hr : Rows) (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hr)
    (hg : goodN .l87 (fields .l87 sig) = true) (hd : ∀ n, lastMsg .l87 (fips 0 (n + 1)) key msg sig ctx = none)
    (R : List Nat) (mem : Nat → Nat) (T : List Nat) (hT : T = (msgN key.tr ctx msg).map UInt8.toNat) (hT2 : T.length < 128) (ow bw : Nat) (N : EntM mem T ow bw) (rds : Nat) (buf : List Nat)
    (g : Nat) (r : Res) (hh : Sim.Halted r) (g' : Nat) (b' : List Nat) :
    ¬ Reach5 E xs ((.run ⟨21703, hstk F sg R, mem, rds⟩, g), buf) ((r, g'), b') := by
  intro hreach
  obtain ⟨trl, trb, tb⟩ := tr_facts X ctx msg T hT
  obtain ⟨M1, out1, r1, g1, b1, h, O1, N1, m0, m1, m2, m3, m4⟩ := core_dec X sg hsg sig hl hs hr hn hg R mem T hT2 tb trb ow bw N rds buf g
  have hreach := reach5_det E xs _ _ r g' b' h hreach (by obtain ⟨o, rfl | rfl⟩ := hh <;> trivial)
  obtain ⟨hK, -, -, -, kfr0⟩ := k2_read E M1 N1.lt (by rw [X.root]; exact X.codeBytes)
  obtain ⟨hM, kbl, -, kfr1⟩ := k4_read E sg M1 out1 O1.len O1.lt hK
  have kfr : ∀ a, (a < 2336 ∨ 2592 ≤ a) → a < 19528 → k4 E sg M1 out1 a = M1 a := fun a h1 h2 =>
    (kfr1 a (by omega)).trans (kfr0 a h1 (by omega))
  have kw : ∀ a, a + 32 ≤ 2336 ∨ 2592 ≤ a → a + 32 ≤ 19528 → wordAt (k4 E sg M1 out1) a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a fun j hj => kfr _ (by omega) (by omega)
  have e64 := kw 64 (by omega) (by omega)
  have ect : cdB E sg 64 = (sig.take 64).map UInt8.toNat := by
    have := cdB_sig E sg sig hs 0 64 (by omega)
    rw [List.drop_zero] at this
    exact this
  have rct : readMem (k4 E sg M1 out1) 18048 64 = (sig.take 64).map UInt8.toNat := by
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [kfr _ (by omega) (by omega), m3 i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  refine no_end87 (F := fun i => if i = 5 then sg else F i) (set5_lt X.lt sg) (set5_ok X.code sg) X.codeEnd (set5_self X.self sg) X.shake X.perm xs sg 0xfdb52ce7 rfl
    ((sig.take 64).map UInt8.toNat) ?_ R (k4 E sg M1 out1) r1 b1 hM rct ((kw _ (by omega) (by omega)).trans m4) (by rw [e64, m0]; decide) (by rw [e64, m0]; decide)
    (fun i hi => by rw [kbl i hi, rct, shakeM_bytes _ (MLDSA.KS.Helper.toNat_bytes _), ← ect]; exact (O1.ball i (by omega)).trans (if_pos hi)) g1 r hh g' b' hreach
  intro n c hc
  rw [tapeN_shakeM] at hc
  have := hd n
  unfold lastMsg at this
  rw [hn] at this
  dsimp only at this
  rw [if_pos hg, show Level.l87.ct = 64 from rfl, (xofN87_fips 0 n).tape, signs_of _ (tapeN_lt _ _ _ _ (shakeK_lt _)) (tapeN_len8 _ _ _ _ (shakeK_length _)),
    draws_of _ (tapeN_lt _ _ _ _ (shakeK_lt _)), hc] at this
  cases this

/-- DFQ87X2H returns its success word exactly when the base model accepts and the 600 bytes are the hint. -/
theorem core_iff (X : HEnv87 E xs key F cal addr dir) (sg : Nat) (hsg : sg < 2^64) (msg sig ctx : Bytes) (hl : sig.length = 4627)
    (hs : SigAt E.toEnv.cd sg sig) (R : List Nat) (mem : Nat → Nat) (T : List Nat) (hT : T = (msgN key.tr ctx msg).map UInt8.toNat)
    (hT2 : T.length < 128) (ow : Nat) (okbad : wordBytes ow ≠ wordBytes FAILW) (N : EntM mem T ow FAILW) (rds : Nat) (buf : List Nat) (g : Nat) :
    (∃ g' b', Reach5 E xs ((.run ⟨21703, hstk F sg R, mem, rds⟩, g), buf) ((.ret (wordBytes ow), g'), b')) ↔
      (∃ n, coreNoble .l87 (fips 0 (n + 1)) key msg sig ctx = some true) ∧ HintFor hint87 .l87 key msg sig ctx (cdB E (sg + 4627) 600) := by
  constructor
  · rintro ⟨g', b', h⟩
    by_cases hr : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = none ∨ goodN .l87 (fields .l87 sig) = false
    · obtain ⟨g2, b2, h2⟩ := core_rej X sg hsg sig hl hs hr R mem rds buf g
      exact absurd (ret_unique h (reach5_of_reach4 E xs _ _ h2 (by intro e; cases e))) okbad
    · have hg : goodN .l87 (fields .l87 sig) = true := by
        cases e : goodN .l87 (fields .l87 sig) with
        | true => rfl
        | false => exact absurd (Or.inr e) hr
      cases e : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) with
      | none => exact absurd (Or.inl e) hr
      | some hr =>
        by_cases hd : ∀ n, lastMsg .l87 (fips 0 (n + 1)) key msg sig ctx = none
        · exact absurd h (core_div X sg hsg msg sig ctx hl hs hr e hg hd R mem T hT hT2 ow FAILW N rds buf g _ ⟨_, Or.inl rfl⟩ g' b')
        · obtain ⟨n, hn⟩ := Classical.not_forall.mp hd
          cases eM : lastMsg .l87 (fips 0 (n + 1)) key msg sig ctx with
          | none => exact absurd eM hn
          | some M =>
            obtain ⟨g2, b2, h2⟩ := core_acc X sg hsg msg sig ctx hl hs 0 n M eM R mem T hT hT2 ow FAILW okbad N rds buf g
            have e := ret_unique h h2
            split at e
            case isTrue hh => exact ⟨⟨n, (core_split .l87 _ key msg sig ctx hl).mpr ⟨M, eM, hh.2⟩⟩, ⟨n, M, eM, hh.1⟩⟩
            case isFalse => exact absurd e okbad
  · rintro ⟨⟨n, hn⟩, H⟩
    obtain ⟨M, eM, hc⟩ := (core_split .l87 _ key msg sig ctx hl).mp hn
    have hh := hintFor_unique H ⟨n, M, eM, rfl⟩
    have := core_acc X sg hsg msg sig ctx hl hs 0 n M eM R mem T hT hT2 ow FAILW okbad N rds buf g
    rw [if_pos ⟨hh, hc⟩] at this
    exact this

end

end MLDSA.KS.H4.V87X2
