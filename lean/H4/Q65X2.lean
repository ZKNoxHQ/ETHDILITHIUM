/- SPDX-License-Identifier: MIT
   DFQ65X2H from the decode stage, against the base model and FIPS 204: the three cases of a signature of 2,420 bytes
   followed by 600 bytes (rejected by the decode stage, challenge drawn, challenge never drawn). -/
import H4.N65X2
import H4.Honest
set_option autoImplicit false

namespace MLDSA.KS.H4.V65X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_bytes tapeN_shakeM)
open MLDSA.KS.H44 (reach5_det div5_of_run5)
open MLDSA.KS.Dec (ZRange zcoef)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Host (kHint kPoly kHint_idx kHint_cnt kPoly_poly good_iff fields65 zN XofN xofN_fips OKW FAILW shakeP shakeK squeeze absorb keccakF PermEnv tapeN tapeN_lt tapeN_len8 rm_of_getD SigAt getD_map_toNat getD_take'
  blockOK_congr signs_of draws_of map_toNat_ofNat xofN shakeK_lt shakeK_length shake256_shakeP fips_hash map_ofNat_toNat)
open MLDSA.KS.Rec (sgnOf)

set_option maxRecDepth 100000

/-- The memory at the decode stage: the transcript T from 17760 (tr is not there yet), its length, the two return words,
    and the free pointer. -/
structure EntM (mem : Nat → Nat) (T : List Nat) (ow bw : Nat) : Prop where
  lt : ∀ a, mem a < 256
  fp : 17760 + T.length ≤ wordAt mem 64
  fp2 : wordAt mem 64 < 2^32
  len : wordAt mem 17728 = T.length
  body : ∀ i, 64 ≤ i → i < T.length → mem (17760 + i) = T.getD i 0
  ok : wordAt mem 2272 = ow
  bad : wordAt mem 2304 = bw
  zero : wordAt mem 15776 = 0

/-- The hashes of FIPS 202 are those of the helper. -/
theorem hash_toNat (a n : Nat) (I : Bytes) (l : Nat) (hl : l ≤ 136) :
    ((fips a n).hash I l).map UInt8.toNat = shakeP keccakF (I.map UInt8.toNat) l := by
  rw [fips_hash, shake256_shakeP I l hl]

theorem w1B_eq (key : Key) (x : Nat) (hr : Rows) (c : Nat → Nat) :
    w1B key (zN x) hr c = (wN .l65 key x hr c).map UInt8.toNat := by
  have ez : zOf (fun j => if j < 5 then zN x j else c) = responseN .l65 x := by
    unfold zOf responseN
    apply congrArg List.toArray
    apply List.map_congr_left
    intro j hj
    show transformE false (if j < 5 then zN x j else c) = _
    rw [if_pos (List.mem_range.mp hj), transform_eq]
    rfl
  have ec : cOf (fun j => if j < 5 then zN x j else c) = transformN false c := by
    show transformE false (if (5 : Nat) < 5 then zN x 5 else c) = _
    rw [if_neg (by decide), transform_eq]
  unfold w1B wN
  dsimp only
  rw [ez, ec, List.map_flatMap]
  rfl

theorem w1B_len (key : Key) (z : Nat → Poly) (hr : Rows) (c : Nat → Nat) : (w1B key z hr c).length = 768 := by
  have h : ∀ r, ((nobleRow .l65 key (zOf fun j => if j < 5 then z j else c) (cOf fun j => if j < 5 then z j else c) hr r).map
      UInt8.toNat).length = 128 := by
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

section
variable {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8}

theorem set5_env (X : HEnv65 E xs key F cal addr dir) (v : Nat) : HEnv65 E xs key (fun i => if i = 5 then v else F i) cal addr dir :=
  { X with code := set5_ok X.code v, lt := set5_lt X.lt v, self := set5_self X.self v }

/-- The decode stage rejects. -/
theorem core_rej (X : HEnv65 E xs key F cal addr dir) (sg : Nat) (hsg : sg < 2^64) (sig : Bytes) (hl : sig.length = 3309)
    (hs : SigAt E.toEnv.cd sg sig)
    (hb : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = none ∨ goodN .l65 (fields .l65 sig) = false)
    (R : List Nat) (mem : Nat → Nat) (hz0 : wordAt mem 15776 = 0) (h64 : wordAt mem 64 < 2^32) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨21684, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  refine dec_rej X.lt X.code X.self X.fwNe sg hsg ?_ R mem hz0 (by omega) rds buf
  rcases hb with h | h
  · exact Or.inl (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact h)
  · have nz : ¬ ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd sg j)) := by
      intro g
      have := (good_iff _ _ sig hl hs).mpr g
      rw [h] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj4, hnz⟩ := Classical.not_imp.mp hj
    exact Or.inr ⟨j, hj4, hnz⟩

/-- From the decode stage to the challenge stage. -/
theorem core_dec (X : HEnv65 E xs key F cal addr dir) (sg : Nat) (hsg : sg < 2^64) (sig : Bytes) (hl : sig.length = 3309)
    (hs : SigAt E.toEnv.cd sg sig) (hr : Rows) (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr)
    (hg : goodN .l65 (fields .l65 sig) = true) (R : List Nat) (mem : Nat → Nat) (T : List Nat) (ow bw : Nat) (N : EntM mem T ow bw)
    (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ M r1 g1 b1, Reach5 E xs ((.run ⟨21684, hstk F sg R, mem, rds⟩, g), buf)
        ((.run ⟨22100, 13600 :: F 3 :: sg :: F 1 :: 0xfdb52ce7 :: R, k2 E M, r1⟩, g1), b1) ∧ EntM M T ow bw ∧
      (∀ r, r < 6 → ∀ k, (wordAt M (3168 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 5 → BlockOK (zN (fields .l65 sig) j) (readMem M (3360 + 2048 * j) 2048)) ∧
      (∀ i, i < 48 → M (13632 + i) = (E.toEnv.cd (sg + i)).toNat) ∧ wordAt M 13600 = 48 := by
  obtain ⟨M, r', g', b', h, m1, m2, m3, m4, m5, m6⟩ := dec_acc X.lt X.code X.self sg hsg hr
    (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn) ((good_iff _ _ sig hl hs).mp hg) R mem N.lt
    (Nat.lt_trans N.fp2 (by decide)) rds buf g
  obtain ⟨r1, b1, k⟩ := key_run (F := fun i => if i = 5 then sg else F i) (set5_ok X.code sg) xs sg 0xfdb52ce7 rfl R M r' b'
  obtain ⟨g1, k⟩ := k g'
  have w : ∀ a, a + 32 ≤ 3168 ∨ 13680 ≤ a → wordAt M a = wordAt mem a := fun a h => Rec.wordAt_congr _ _ a fun j hj => m5 _ (by omega)
  have e64 := w 64 (by omega)
  refine ⟨M, r1, g1, b1, reach5_trans (reach5_of_reach4 E xs _ _ h (by intro e; cases e)) k,
    ⟨m4, by rw [e64]; exact N.fp, by rw [e64]; exact N.fp2, (w _ (by omega)).trans N.len, fun i h1 h2 => (m5 _ (by omega)).trans (N.body i h1 h2),
      (w _ (by omega)).trans N.ok, (w _ (by omega)).trans N.bad, (w _ (by omega)).trans N.zero⟩, m1, ?_, m3, m6⟩
  intro j hj
  apply blockOK_congr _ _ _ _ (m2 j hj)
  intro k hk
  rw [fields65]
  exact Dec.zcoef_noble _ _ j (kPoly_poly _ _ sig hl hs j hj) k hk

theorem toNat_inj {a b : Bytes} (h : a.map UInt8.toNat = b.map UInt8.toNat) : a = b := by
  rw [← map_ofNat_toNat a, ← map_ofNat_toNat b, h]

theorem ret_unique {x : (Res × Nat) × List Nat} {o o' : List Nat} {g g' : Nat} {b b' : List Nat}
    (h : Reach5 E xs x ((.ret o, g), b)) (h' : Reach5 E xs x ((.ret o', g'), b')) : o = o' := by
  obtain ⟨k, hk⟩ := reach5_det E xs _ _ _ _ _ h h' trivial
  rw [runN5_halted E xs (.ret o) g b trivial k] at hk
  cases hk
  rfl

/-- The challenge is drawn: the return word tells if the 600 bytes are the hint of `lastMsg` and c̃ its hash. -/
theorem core_acc (X : HEnv65 E xs key F cal addr dir) (sg : Nat) (hsg : sg < 2^64) (msg sig ctx : Bytes) (hl : sig.length = 3309)
    (hs : SigAt E.toEnv.cd sg sig) (a n : Nat) (M : Bytes) (hM : lastMsg .l65 (fips a (n + 1)) key msg sig ctx = some M)
    (R : List Nat) (mem : Nat → Nat) (T : List Nat) (hT : T = (msgN key.tr ctx msg).map UInt8.toNat) (hT2 : T.length < 128)
    (ow bw : Nat) (okbad : wordBytes ow ≠ wordBytes bw) (N : EntM mem T ow bw) (rds : Nat) (buf : List Nat) :
    RunEnd5 E xs ⟨21684, hstk F sg R, mem, rds⟩ buf
      (.ret (if cdB E (sg + 3309) 600 = hint65 (M.map UInt8.toNat) ∧ sig.take 48 = (fips a (n + 1)).hash M 48
        then wordBytes ow else wordBytes bw)) := by
  unfold lastMsg at hM
  cases hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) with
  | none => rw [hn] at hM; cases hM
  | some hr =>
    rw [hn] at hM
    dsimp only at hM
    by_cases hg : goodN .l65 (fields .l65 sig) = true
    case neg => rw [if_neg hg] at hM; cases hM
    rw [if_pos hg, show Level.l65.ct = 48 from rfl, (xofN_fips a n).tape, signs_of _ (tapeN_lt _ _ _ _ (shakeK_lt _)) (tapeN_len8 _ _ _ _ (shakeK_length _)),
      draws_of _ (tapeN_lt _ _ _ _ (shakeK_lt _))] at hM
    cases hc : sampleNoble .l65 (sgnOf (tapeN shakeK keccakF n ((sig.take 48).map UInt8.toNat)))
        ((tapeN shakeK keccakF n ((sig.take 48).map UInt8.toNat)).drop 8) with
    | none => rw [hc] at hM; cases hM
    | some c =>
      rw [hc] at hM
      have hM : (fips a (n + 1)).hash (msgN key.tr ctx msg) 64 ++ wN .l65 key (fields .l65 sig) hr c = M := Option.some.inj hM
      have ect : cdB E sg 48 = (sig.take 48).map UInt8.toNat := by
        have := cdB_sig E sg sig hs 0 48 (by omega)
        rw [List.drop_zero] at this
        exact this
      have trl : 66 ≤ T.length := by rw [hT, List.length_map]; unfold msgN; rw [List.length_append, List.length_cons, List.length_cons, X.trLen]; omega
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
      intro g
      obtain ⟨M1, r1, g1, b1, h, N1, m1, m2, m3, m4⟩ := core_dec X sg hsg sig hl hs hr hn hg R mem T ow bw N rds buf g
      have S := stage65 (F := fun i => if i = 5 then sg else F i) (set5_env X sg) sg rfl hsg T trl hT2 tb trb okbad (z := zN (fields .l65 sig)) (h := hr) (c := c) n
        (by rw [ect, tapeN_shakeM]; exact hc) (w1B_len _ _ _ _) (0xfdb52ce7 :: R) M1 N1.lt m1 m2 m3 m4 N1.fp N1.fp2 N1.len N1.body N1.ok N1.bad r1 b1
      obtain ⟨g2, b2, S⟩ := S g1
      have em : shakeP keccakF T 64 ++ w1B key (zN (fields .l65 sig)) hr c = M.map UInt8.toNat := by
        rw [← hM, List.map_append, hash_toNat _ _ _ _ (by decide), hT, w1B_eq]
      rw [em, ect, ← hash_toNat a (n + 1) M 48 (by decide)] at S
      refine ⟨g2, b2, reach5_trans h (reach5_of_reach4 E xs _ _ ?_ (by intro e; cases e))⟩
      have e : (cdB E (sg + 3309) 600 = hint65 (M.map UInt8.toNat) ∧ sig.take 48 = (fips a (n + 1)).hash M 48) ↔
          (cdB E (sg + 3309) 600 = hint65 (M.map UInt8.toNat) ∧ (sig.take 48).map UInt8.toNat = ((fips a (n + 1)).hash M 48).map UInt8.toNat) :=
        ⟨fun h => ⟨h.1, by rw [h.2]⟩, fun h => ⟨h.1, toNat_inj h.2⟩⟩
      simp only [e]
      exact S

/-- The challenge is never drawn: DFQ65X2H does not return and does not revert. -/
theorem core_div (X : HEnv65 E xs key F cal addr dir) (sg : Nat) (hsg : sg < 2^64) (msg sig ctx : Bytes) (hl : sig.length = 3309)
    (hs : SigAt E.toEnv.cd sg sig) (hr : Rows) (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr)
    (hg : goodN .l65 (fields .l65 sig) = true) (hd : ∀ n, lastMsg .l65 (fips 0 (n + 1)) key msg sig ctx = none)
    (R : List Nat) (mem : Nat → Nat) (T : List Nat) (ow bw : Nat) (N : EntM mem T ow bw) (rds : Nat) (buf : List Nat)
    (g : Nat) (r : Res) (hh : Sim.Halted r) (g' : Nat) (b' : List Nat) :
    ¬ Reach5 E xs ((.run ⟨21684, hstk F sg R, mem, rds⟩, g), buf) ((r, g'), b') := by
  intro hreach
  obtain ⟨M1, r1, g1, b1, h, N1, m1, m2, m3, m4⟩ := core_dec X sg hsg sig hl hs hr hn hg R mem T ow bw N rds buf g
  have hreach := reach5_det E xs _ _ r g' b' h hreach (by obtain ⟨o, rfl | rfl⟩ := hh <;> trivial)
  obtain ⟨hM, -, -, -, kfr⟩ := k2_read E M1 N1.lt (by rw [X.root]; exact X.codeBytes)
  have kw : ∀ a, a + 32 ≤ 2336 ∨ 2528 ≤ a → a + 32 ≤ 17760 → wordAt (k2 E M1) a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a fun j hj => kfr _ (by omega) (Or.inl (by omega))
  have e64 := kw 64 (by omega) (by omega)
  have f1 := N1.fp
  refine no_end65 (F := fun i => if i = 5 then sg else F i) (set5_lt X.lt sg) (set5_ok X.code sg) X.codeEnd X.shake X.perm xs sg rfl
    ((sig.take 48).map UInt8.toNat) ?_ (0xfdb52ce7 :: R) (k2 E M1) r1 b1 hM ?_ ((kw _ (by omega) (by omega)).trans m4) (by rw [e64]; omega) (by rw [e64]; exact N1.fp2) g1 r hh g' b' hreach
  · intro n c hc
    rw [tapeN_shakeM] at hc
    have := hd n
    unfold lastMsg at this
    rw [hn] at this
    dsimp only at this
    rw [if_pos hg, show Level.l65.ct = 48 from rfl, (xofN_fips 0 n).tape, signs_of _ (tapeN_lt _ _ _ _ (shakeK_lt _)) (tapeN_len8 _ _ _ _ (shakeK_length _)),
      draws_of _ (tapeN_lt _ _ _ _ (shakeK_lt _)), hc] at this
    cases this
  · apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [kfr _ (by omega) (by omega), m3 i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]

/-- DFQ65X2H returns its success word exactly when the base model accepts and the 600 bytes are the hint. -/
theorem core_iff (X : HEnv65 E xs key F cal addr dir) (sg : Nat) (hsg : sg < 2^64) (msg sig ctx : Bytes) (hl : sig.length = 3309)
    (hs : SigAt E.toEnv.cd sg sig) (R : List Nat) (mem : Nat → Nat) (T : List Nat) (hT : T = (msgN key.tr ctx msg).map UInt8.toNat)
    (hT2 : T.length < 128) (ow : Nat) (okbad : wordBytes ow ≠ wordBytes FAILW) (N : EntM mem T ow FAILW) (rds : Nat) (buf : List Nat) (g : Nat) :
    (∃ g' b', Reach5 E xs ((.run ⟨21684, hstk F sg R, mem, rds⟩, g), buf) ((.ret (wordBytes ow), g'), b')) ↔
      (∃ n, coreNoble .l65 (fips 0 (n + 1)) key msg sig ctx = some true) ∧ HintFor hint65 .l65 key msg sig ctx (cdB E (sg + 3309) 600) := by
  constructor
  · rintro ⟨g', b', h⟩
    by_cases hr : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = none ∨ goodN .l65 (fields .l65 sig) = false
    · obtain ⟨g2, b2, h2⟩ := core_rej X sg hsg sig hl hs hr R mem N.zero N.fp2 rds buf g
      exact absurd (ret_unique h (reach5_of_reach4 E xs _ _ h2 (by intro e; cases e))) okbad
    · have hg : goodN .l65 (fields .l65 sig) = true := by
        cases e : goodN .l65 (fields .l65 sig) with
        | true => rfl
        | false => exact absurd (Or.inr e) hr
      cases e : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) with
      | none => exact absurd (Or.inl e) hr
      | some hr =>
        by_cases hd : ∀ n, lastMsg .l65 (fips 0 (n + 1)) key msg sig ctx = none
        · exact absurd h (core_div X sg hsg msg sig ctx hl hs hr e hg hd R mem T ow FAILW N rds buf g _ ⟨_, Or.inl rfl⟩ g' b')
        · obtain ⟨n, hn⟩ := Classical.not_forall.mp hd
          cases eM : lastMsg .l65 (fips 0 (n + 1)) key msg sig ctx with
          | none => exact absurd eM hn
          | some M =>
            obtain ⟨g2, b2, h2⟩ := core_acc X sg hsg msg sig ctx hl hs 0 n M eM R mem T hT hT2 ow FAILW okbad N rds buf g
            have e := ret_unique h h2
            split at e
            case isTrue hh => exact ⟨⟨n, (core_split .l65 _ key msg sig ctx hl).mpr ⟨M, eM, hh.2⟩⟩, ⟨n, M, eM, hh.1⟩⟩
            case isFalse => exact absurd e okbad
  · rintro ⟨⟨n, hn⟩, H⟩
    obtain ⟨M, eM, hc⟩ := (core_split .l65 _ key msg sig ctx hl).mp hn
    have hh := hintFor_unique H ⟨n, M, eM, rfl⟩
    have := core_acc X sg hsg msg sig ctx hl hs 0 n M eM R mem T hT hT2 ow FAILW okbad N rds buf g
    rw [if_pos ⟨hh, hc⟩] at this
    exact this

end

end MLDSA.KS.H4.V65X2
