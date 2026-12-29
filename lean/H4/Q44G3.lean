/- SPDX-License-Identifier: MIT
   DFS44G3H from the decode stage, against the base model and FIPS 204: the three cases of a signature of 2,420 bytes
   followed by 600 bytes (hint section rejected by the decode stage, challenge drawn, challenge never drawn). The range
   of the coefficients of z is tested after the challenge is drawn. -/
import H4.N44G3
import H4.Q65G3
set_option autoImplicit false

namespace MLDSA.KS.H4.V44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q
open MLDSA.KS.Host.M (shakeM shakeM_bytes tapeN_shakeM)
open MLDSA.KS.H44 (reach5_det kHint44 kHint44_idx kHint44_cnt XofN44 xofN44_fips)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Host (OKW FAILW shakeP shakeK keccakF PermEnv tapeN tapeN_lt tapeN_len8 rm_of_getD SigAt getD_map_toNat getD_take'
  signs_of draws_of shakeK_lt shakeK_length)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.H4.V65G3 (cdB cdB_len cdB_lt cdB_sig hash_toNat toNat_inj ret_unique ok_congr)

set_option maxRecDepth 100000

/-- The memory at the decode stage: the transcript T from 15616 (tr is not there yet), its length, the two return words,
    and the free pointer. -/
structure EntM (mem : Nat → Nat) (T : List Nat) (ow bw : Nat) : Prop where
  lt : ∀ a, mem a < 256
  fp : 15616 + T.length ≤ wordAt mem 64
  fp2 : wordAt mem 64 < 2^32
  len : wordAt mem 15584 = T.length
  body : ∀ i, 64 ≤ i → i < T.length → mem (15616 + i) = T.getD i 0
  ok : wordAt mem 2272 = ow
  bad : wordAt mem 2304 = bw
  zero : ∀ a, 96 ≤ a → a < 2048 → mem a = 0

/-- The memory at the challenge stage. -/
structure ChM (E : Env3) (sg : Nat) (B : List Nat) (T : List Nat) (ow bw : Nat) (M : Nat → Nat) : Prop where
  host : L16m.HMemG E sg B M
  ct : readMem M 0xce0 32 = cdB E sg 32
  body : readMem M 15616 T.length = T
  fp : 15616 + T.length ≤ wordAt M 64
  fp2 : wordAt M 64 < 2^32
  len : wordAt M 15584 = T.length
  ok : wordAt M 2272 = ow
  bad : wordAt M 2304 = bw

section
variable {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3}

theorem set5_ok (h : I1.Ok F E) (v : Nat) : I1.Ok (fun i => if i = 5 then v else F i) E :=
  ok_congr h (by
    intro e he
    have : (I1.im.all fun e => !Nat.beq e.2 5) = true := by decide
    have := List.all_eq_true.mp this e he
    simp only [Bool.not_eq_true'] at this
    exact (if_neg fun h => by rw [h] at this; cases this).symm)

theorem set5_env (X : HEnv44 E xs key F cal) (v : Nat) : HEnv44 E xs key (fun i => if i = 5 then v else F i) cal :=
  { X with
    code := set5_ok X.code v
    lt := fun i hi => by rw [if_neg (by omega)]; exact X.lt i hi
    self := { X.self with ok := fun K => set5_ok (X.self.ok K) v } }

/-- The decode stage rejects the hint section of the signature. -/
theorem core_rej (X : HEnv44 E xs key F cal) (sg : Nat) (hsg : sg < 2^64) (sig : Bytes) (hl : sig.length = 2420)
    (hs : SigAt E.toEnv.cd sg sig) (hb : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = none)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨48597, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) :=
  dec_rej X.code sg hsg (hintCall X.self (X.lt 0 (by decide)) sg)
    (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hb) R mem rds buf

/-- From the decode stage to the challenge stage. -/
theorem core_dec (X : HEnv44 E xs key F cal) (sg : Nat) (hsg : sg < 2^64) (sig : Bytes) (hl : sig.length = 2420)
    (hs : SigAt E.toEnv.cd sg sig) (hr : Rows) (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr)
    (R : List Nat) (mem : Nat → Nat) (T : List Nat) (ow bw : Nat) (N : EntM mem T ow bw)
    (hTr : ∀ i, i < 64 → T.getD i 0 = (key.tr.getD i 0).toNat) (rds : Nat) (buf : List Nat) :
    ∃ B M r b, Run5 E xs ⟨48597, hstk F sg R, mem, rds⟩ buf ⟨48827, 0x2cc0 :: F 2 :: sg :: 0xfdb52ce7 :: R, M, r⟩ b ∧
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      ChM E sg B T ow bw M := by
  obtain ⟨B, r, b, lB, bB, hB, w⟩ := dec_acc X.code xs sg hsg (hintCall X.self (X.lt 0 (by decide)) sg) hr
    (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn) X.rootSize R mem rds buf
  obtain ⟨m0, m1, m2, m3, -, m5, m6, m7⟩ := kn_read E sg hsg mem N.lt B lB bB X.codeBytes
  have hw : ∀ a, a + 32 ≤ 2336 ∨ (13216 ≤ a ∧ a + 32 ≤ 15616) → wordAt (kn E (dn E sg mem B)) a = wordAt mem a := fun a h =>
    Rec.wordAt_congr _ _ a fun j hj => m7 _ (by omega) (by omega) (by omega) (by omega)
  have e64 := hw 64 (by omega)
  refine ⟨B, _, r, b, w, hB, ⟨m0, ?_, m2, m1, ?_⟩, ?_, ?_, by rw [e64]; exact N.fp, by rw [e64]; exact N.fp2, (hw _ (by omega)).trans N.len,
    (hw _ (by omega)).trans N.ok, (hw _ (by omega)).trans N.bad⟩
  · intro a h1 h2
    rw [m7 a (by omega) (by omega) (by omega) (by omega)]
    exact N.zero a h1 h2
  · exact Rec.wordAt_bytes _ _ _ X.keyCall.lt m5
  · apply rm_of_getD _ _ _ _ (cdB_len _ _ _)
    intro i hi
    rw [m3 i hi]
    simp [cdB, List.getD_eq_getElem?_getD, hi]
  · apply rm_of_getD _ _ _ _ rfl
    intro i hi
    rcases Nat.lt_or_ge i 64 with h | h
    · rw [m6 i h, X.dirTr i h, hTr i h]
    · rw [m7 _ (by omega) (by omega) (by omega) (by omega)]
      exact N.body i h hi

/-- The challenge is drawn, by the budget n: the return word tells if the coefficients of z are in range, the 600 bytes
    are the hint, and c̃ is the hash. -/
theorem core_run (X : HEnv44 E xs key F cal) (sg : Nat) (hsg : sg < 2^64) (msg sig ctx : Bytes) (hl : sig.length = 2420)
    (hs : SigAt E.toEnv.cd sg sig) (hr : Rows) (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr)
    (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l44 (signs ((fips 0 (n + 1)).ball (sig.take 32))) (draws ((fips 0 (n + 1)).ball (sig.take 32))) = some c)
    (R : List Nat) (mem : Nat → Nat) (T : List Nat) (hT : T = (msgN key.tr ctx msg).map UInt8.toNat) (hT2 : T.length < 128)
    (ow bw : Nat) (N : EntM mem T ow bw) (rds : Nat) (buf : List Nat) (M : Bytes)
    (hM : M = (fips 0 (n + 1)).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c) :
    RunEnd5 E xs ⟨48597, hstk F sg R, mem, rds⟩ buf
      (.ret (if goodN .l44 (fields .l44 sig) = true ∧ cdB E (sg + 2420) 600 = hint65 (M.map UInt8.toNat) ∧
          sig.take 32 = (fips 0 (n + 1)).hash M 32
        then wordBytes ow else wordBytes bw)) := by
  rw [(xofN44_fips 0 n).tape, signs_of _ (tapeN_lt _ _ _ _ (shakeK_lt _)) (tapeN_len8 _ _ _ _ (shakeK_length _)),
    draws_of _ (tapeN_lt _ _ _ _ (shakeK_lt _))] at hc
  have ect : cdB E sg 32 = (sig.take 32).map UInt8.toNat := by
    have := cdB_sig E sg sig hs 0 32 (by omega)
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
  obtain ⟨B, M1, r1, b1, h, hB, C⟩ := core_dec X sg hsg sig hl hs hr hn R mem T ow bw N trb rds buf
  have S := stage44 (F := fun i => if i = 5 then sg else F i) (set5_env X sg) sg rfl hsg sig hs hl hr B hB M1 C.host C.ct T trl hT2 tb C.body
    C.fp C.fp2 C.len C.ok C.bad n c (by rw [ect, tapeN_shakeM]; exact hc) _ rfl R 0xfdb52ce7 r1 b1
  have em : shakeP keccakF T 64 ++ (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat = M.map UInt8.toNat := by
    rw [hM, List.map_append, hash_toNat _ _ _ _ (by decide), hT]
  rw [em, ect, ← hash_toNat 0 (n + 1) M 32 (by decide)] at S
  have e : (goodN .l44 (fields .l44 sig) = true ∧ cdB E (sg + 2420) 600 = hint65 (M.map UInt8.toNat) ∧ sig.take 32 = (fips 0 (n + 1)).hash M 32) ↔
      (goodN .l44 (fields .l44 sig) = true ∧ cdB E (sg + 2420) 600 = hint65 (M.map UInt8.toNat) ∧
        (sig.take 32).map UInt8.toNat = ((fips 0 (n + 1)).hash M 32).map UInt8.toNat) :=
    ⟨fun h => ⟨h.1, h.2.1, by rw [h.2.2]⟩, fun h => ⟨h.1, h.2.1, toNat_inj h.2.2⟩⟩
  simp only [e]
  exact run5_end h (end5_of_end E xs (by intro e; cases e) S)

/-- The challenge is never drawn: DFS44G3H does not return and does not revert. -/
theorem core_div (X : HEnv44 E xs key F cal) (sg : Nat) (hsg : sg < 2^64) (sig : Bytes) (hl : sig.length = 2420)
    (hs : SigAt E.toEnv.cd sg sig) (hr : Rows) (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr)
    (hd : ∀ n, sampleNoble .l44 (signs ((fips 0 (n + 1)).ball (sig.take 32))) (draws ((fips 0 (n + 1)).ball (sig.take 32))) = none)
    (R : List Nat) (mem : Nat → Nat) (T : List Nat) (ow bw : Nat) (N : EntM mem T ow bw)
    (hTr : ∀ i, i < 64 → T.getD i 0 = (key.tr.getD i 0).toNat) (rds : Nat) (buf : List Nat)
    (g : Nat) (r : Res) (hh : Sim.Halted r) (g' : Nat) (b' : List Nat) :
    ¬ Reach5 E xs ((.run ⟨48597, hstk F sg R, mem, rds⟩, g), buf) ((r, g'), b') := by
  intro hreach
  obtain ⟨B, M1, r1, b1, h, hB, C⟩ := core_dec X sg hsg sig hl hs hr hn R mem T ow bw N hTr rds buf
  obtain ⟨g1, h⟩ := h g
  have hreach := reach5_det E xs _ _ r g' b' h hreach (by obtain ⟨o, rfl | rfl⟩ := hh <;> trivial)
  have X5 := set5_env X sg
  have hfp := C.fp
  refine no_end44 (F := fun i => if i = 5 then sg else F i) X5.lt X5.code X.codeEnd X.shake X.perm xs sg rfl
    ((sig.take 32).map UInt8.toNat) (by rw [List.length_map, List.length_take, hl]; rfl) ?_ (0xfdb52ce7 :: R) M1 r1 b1 C.host.bytes ?_ (by omega) C.fp2
    g1 r hh g' b' hreach
  · intro n c hc
    rw [tapeN_shakeM] at hc
    have := hd n
    rw [(xofN44_fips 0 n).tape, signs_of _ (tapeN_lt _ _ _ _ (shakeK_lt _)) (tapeN_len8 _ _ _ _ (shakeK_length _)),
      draws_of _ (tapeN_lt _ _ _ _ (shakeK_lt _)), hc] at this
    cases this
  · rw [C.ct]
    have := cdB_sig E sg sig hs 0 32 (by omega)
    rw [List.drop_zero] at this
    exact this

/-- DFS44G3H returns its success word exactly when the base model accepts and the 600 bytes are the hint. -/
theorem core_iff (X : HEnv44 E xs key F cal) (sg : Nat) (hsg : sg < 2^64) (msg sig ctx : Bytes) (hl : sig.length = 2420)
    (hs : SigAt E.toEnv.cd sg sig) (R : List Nat) (mem : Nat → Nat) (T : List Nat) (hT : T = (msgN key.tr ctx msg).map UInt8.toNat)
    (hT2 : T.length < 128) (ow : Nat) (okbad : wordBytes ow ≠ wordBytes FAILW) (N : EntM mem T ow FAILW) (rds : Nat) (buf : List Nat) (g : Nat) :
    (∃ g' b', Reach5 E xs ((.run ⟨48597, hstk F sg R, mem, rds⟩, g), buf) ((.ret (wordBytes ow), g'), b')) ↔
      (∃ n, coreNoble .l44 (fips 0 (n + 1)) key msg sig ctx = some true) ∧ HintFor hint65 .l44 key msg sig ctx (cdB E (sg + 2420) 600) := by
  have trl : 66 ≤ T.length := by rw [hT, List.length_map]; unfold msgN; rw [List.length_append, List.length_cons, List.length_cons, X.trLen]; omega
  have trb : ∀ i, i < 64 → T.getD i 0 = (key.tr.getD i 0).toNat := by
    intro i hi
    rw [hT, getD_map_toNat]
    unfold msgN
    rw [Host.getD_append_l _ _ _ _ (by rw [X.trLen]; exact hi)]
  cases hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) with
  | none =>
    constructor
    · rintro ⟨g', b', h⟩
      obtain ⟨g2, b2, h2⟩ := core_rej X sg hsg sig hl hs hn R mem rds buf g
      exact absurd (ret_unique h (reach5_of_reach4 E xs _ _ h2 (by intro e; cases e))) okbad
    · rintro ⟨-, n, M, eM, -⟩
      unfold lastMsg at eM
      rw [hn] at eM
      cases eM
  | some hr =>
    have last : ∀ n, lastMsg .l44 (fips 0 (n + 1)) key msg sig ctx = if goodN .l44 (fields .l44 sig) = true then
        (match sampleNoble .l44 (signs ((fips 0 (n + 1)).ball (sig.take 32))) (draws ((fips 0 (n + 1)).ball (sig.take 32))) with
          | none => none
          | some c => some ((fips 0 (n + 1)).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c)) else none := by
      intro n
      unfold lastMsg
      rw [hn]
      rfl
    constructor
    · rintro ⟨g', b', h⟩
      by_cases hd : ∀ n, sampleNoble .l44 (signs ((fips 0 (n + 1)).ball (sig.take 32))) (draws ((fips 0 (n + 1)).ball (sig.take 32))) = none
      · exact absurd h (core_div X sg hsg sig hl hs hr hn hd R mem T ow FAILW N trb rds buf g _ ⟨_, Or.inl rfl⟩ g' b')
      · obtain ⟨n, hd⟩ := Classical.not_forall.mp hd
        cases hc : sampleNoble .l44 (signs ((fips 0 (n + 1)).ball (sig.take 32))) (draws ((fips 0 (n + 1)).ball (sig.take 32))) with
        | none => exact absurd hc hd
        | some c =>
          obtain ⟨g2, b2, h2⟩ := core_run X sg hsg msg sig ctx hl hs hr hn n c hc R mem T hT hT2 ow FAILW N rds buf _ rfl g
          have e := ret_unique h h2
          split at e
          case isTrue hh =>
            have eM := last n
            rw [if_pos hh.1, hc] at eM
            exact ⟨⟨n, (core_split .l44 _ key msg sig ctx hl).mpr ⟨_, eM, hh.2.2⟩⟩, ⟨n, _, eM, hh.2.1⟩⟩
          case isFalse => exact absurd e okbad
    · rintro ⟨⟨n, hc1⟩, H⟩
      obtain ⟨M, eM, hct⟩ := (core_split .l44 _ key msg sig ctx hl).mp hc1
      have hh := hintFor_unique H ⟨n, M, eM, rfl⟩
      rw [last n] at eM
      by_cases hg : goodN .l44 (fields .l44 sig) = true
      case neg => rw [if_neg hg] at eM; cases eM
      rw [if_pos hg] at eM
      cases hc : sampleNoble .l44 (signs ((fips 0 (n + 1)).ball (sig.take 32))) (draws ((fips 0 (n + 1)).ball (sig.take 32))) with
      | none => rw [hc] at eM; cases eM
      | some c =>
        rw [hc] at eM
        have := core_run X sg hsg msg sig ctx hl hs hr hn n c hc R mem T hT hT2 ow FAILW N rds buf M (Option.some.inj eM).symm
        rw [if_pos ⟨hg, hh, hct⟩] at this
        exact this g

end

end MLDSA.KS.H4.V44G3
