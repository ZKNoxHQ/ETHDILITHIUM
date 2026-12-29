/- SPDX-License-Identifier: MIT
   DFQ65G3H from the decode stage to the return, for a signature that the decode stage accepts and a challenge
   that the sampler draws. The contract returns the success word exactly when the 600 bytes after the signature
   are the hint and c̃ is the hash of FIPS 204. -/
import L4e.ShakeM
import H4.D65G3
import H4.H65
import H4.W65G
import H4.T65G3
import H4.V65G3St
import H4.V65G3NbS
import MLDSA.KS.Host.ShakeLink
set_option autoImplicit false

namespace MLDSA.KS.H4.V65G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.Host (kHint kPoly)
open MLDSA.KS.Host (AtTail65G Pre65G pretail65G)
open MLDSA.KS.Dec (ZRange zcoef)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb keccakF PermEnv tapeN rm_of_getD)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt)

set_option maxRecDepth 100000

def wS : List Ev := [.pu 84 [.c 0], .wr 82 [.c 2336, .v 7], .wr 60 [.v 7, .c 2368, .c 44026, .c 96], .wr 94 [.c 17696, .c 2400, .c 64]]

theorem wS_ok : walk I1 61763 2000 61729 [.c 13536, .c 857, .v 5, .v 2, .v 6] 7 [] =
    some (wS, 61763, [.c 13536, .v 5, .v 2, .v 6]) := by decide +kernel

/-- The frame of a call of `verify` of DFQ65G3H and what it finds around it. `F 0`: the contract itself, `F 1`: the helper
    of the hinted hash, `F 2`: the sponge of SampleInBall, the kernels and the terminal kernel (the contract itself).
    `F 3` and `F 4` are not used.

    A call of `F 2` on MARK and 48 bytes answers 136 bytes of SHAKE256, and its raw mode is the Keccak permutation; the
    helper answers w1 ‖ hint ‖ transcript as `Out65` says. The two key contracts are those of DFQ65G3. -/
structure HEnv65 (E : Env3) (xs : Nat → Nat) (key : Key) (F : Nat → Nat) (cal : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) : Prop where
  code : I1.Ok F E
  codeEnd : ∀ p, 63981 ≤ p → E.toEnv.code p ≠ 0x3b
  lt : ∀ i, i < 5 → F i < 2^256
  self : SelfH F E cal
  shake : ∀ I, I.length = 48 → E.toEnv.call (F 2) (wordBytes MARK ++ I) = some (shakeM I)
  perm : PermEnv E (F 2) keccakF
  hint : ∀ w H T : List Nat, w.length = 768 → H.length = 600 → 66 ≤ T.length → T.length < 128 → (∀ v ∈ w, v < 256) → (∀ v ∈ H, v < 256) →
    (∀ v ∈ T, v < 256) → ∃ out, E.toEnv.call (F 1) (w ++ H ++ T) = some out ∧ Out65 (shakeP keccakF T 64 ++ w) H out
  term : ∀ I, I.length = 12288 → MLDSA.KS.Dec.selector (cdOfL I) < 256 → E.toEnv.call (F 2) I = runCode QTerm.termImage I
  termNe : F 2 ≠ F 1
  root : E.sload 0 = addr 0
  addrLt : ∀ cc, addr cc < 2^256
  addrNe : ∀ cc, cc < 2 → addr cc ≠ F 1
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 1 → ∀ i, i < 32 → E.extcode (addr 0) (44026 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (44026 + 32 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 2 → ∀ I, E.toEnv.call (addr cc) I =
    runCode (Slab.slabCode key 2 cc ++ dir cc) I

/-- The memory after the copy of the addresses and of tr. -/
def k2 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  let m := writeMem (mstore mem 2336 (E.sload 0)) 2368 ((List.range 96).map fun i => E.extcode (E.sload 0) (44026 + i))
  writeMem m 17696 (readMem m 2400 64)

/-- The copy of the key: from 61729 to 61763. -/
theorem key_run {F : Nat → Nat} {E : Env3} (h : I1.Ok F E) (xs : Nat → Nat) (sg y : Nat) (h5 : F 5 = sg)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ r' b', Run5 E xs ⟨61729, 13536 :: 857 :: sg :: F 2 :: y :: R, mem, rds⟩ buf
      ⟨61763, 13536 :: sg :: F 2 :: y :: R, k2 E mem, r'⟩ b' := by
  let ρ0 : Nat → Nat := fun i => if i = 6 then y else F i
  have e0 : ∀ i, i < I1.nf → ρ0 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega)]
  obtain ⟨ρ, m', r', b1, ⟨e1, rfl⟩, w1⟩ := walk_run (T := R)
    (Q := fun ρ m _ _ => vals ρ [.c 13536, .v 5, .v 2, .v 6] = [13536, sg, F 2, y] ∧ m = k2 E mem)
    h _ _ _ _ _ _ _ _ wS_ok (by decide) (bdB_iff (by decide)) ρ0 mem rds buf e0 (by play [wS, ρ0, h5, k2])
  have e5 : vals ρ0 [.c 13536, .c 857, .v 5, .v 2, .v 6] = [13536, 857, sg, F 2, y] := by
    simp only [vals, List.map_cons, List.map_nil, Sl.val, ρ0, if_true, Nat.reduceEqDiff, if_false, h5]
  rw [e1, e5] at w1
  exact ⟨r', b1, run5_of_run E xs w1⟩

attribute [local irreducible] mstore writeMem readMem

theorem k2_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    (∀ a, k2 E mem a < 256) ∧
    (∀ i, i < 32 → k2 E mem (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 96 → k2 E mem (2368 + i) = E.extcode (E.sload 0) (44026 + i)) ∧
    (∀ i, i < 64 → k2 E mem (17696 + i) = E.extcode (E.sload 0) (44026 + 32 + i)) ∧
    ∀ a, (a < 2336 ∨ 2464 ≤ a) → (a < 17696 ∨ 17760 ≤ a) → k2 E mem a = mem a := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · simp only [k2]
    apply Rec.wm_lt _ _ _ _ (Rec.rm_lt _ _ _ ?_)
    · apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
    · apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
  · intro i hi
    simp only [k2]
    memr
  · intro i hi
    simp only [k2]
    memr
  · intro i hi
    simp only [k2]
    memr
    exact congrArg _ (by omega)
  · intro a h1 h2
    simp only [k2]
    memr

theorem cdB_len (E : Env3) (a n : Nat) : (cdB E a n).length = n := by simp [cdB]

theorem cdB_lt (E : Env3) (a n : Nat) : ∀ v ∈ cdB E a n, v < 256 := by
  intro v h
  obtain ⟨i, -, rfl⟩ := List.mem_map.mp h
  exact (E.toEnv.cd _).toNat_lt

theorem rm_lst (o : List Nat) (n : Nat) (h : n ≤ o.length) : readMem (fun x => o.getD x 0) 0 n = o.take n := by
  apply rm_of_getD _ _ _ _ (by rw [List.length_take]; omega)
  intro i hi
  rw [Nat.zero_add, Host.getD_take' _ _ _ _ hi]

theorem cdB_w (E : Env3) (sg n a : Nat) (h : a + 32 ≤ n) :
    wordBytes (cdword E.toEnv.cd (sg + a)) = ((cdB E sg n).drop a).take 32 := by
  have e : wordBytes (cdword E.toEnv.cd (sg + a)) = readMem (fun a => (E.toEnv.cd a).toNat) (sg + a) 32 :=
    (rm_wb _ (fun a => (E.toEnv.cd a).toNat_lt) (sg + a)).symm
  rw [e]
  apply rm_of_getD _ _ _ _ (by rw [List.length_take, List.length_drop, cdB_len]; omega)
  intro i hi
  rw [Host.getD_take' _ _ _ _ hi, List.getD_eq_getElem?_getD, List.getElem?_drop, cdB, List.getElem?_map, List.getElem?_range (by omega)]
  show _ = (E.toEnv.cd (sg + (a + i))).toNat
  rw [Nat.add_assoc]

/-- The two words of the answer of the helper that are compared are the words of c̃. -/
theorem word_ct (E : Env3) (sg : Nat) (out : List Nat) (hl : out.length = 96) (hb : ∀ v ∈ out, v < 256) :
    (wordAt (fun x => out.getD x 0) 0 = cdword E.toEnv.cd sg ∧ wordAt (fun x => out.getD x 0) 16 = cdword E.toEnv.cd (sg + 16)) ↔
      cdB E sg 48 = out.take 48 := by
  have b1 : ∀ x, (fun x => out.getD x 0) x < 256 := fun x => by
    show out.getD x 0 < 256
    rw [List.getD_eq_getElem?_getD]
    cases h : out[x]? with
    | none => decide
    | some v => exact hb v (List.mem_of_getElem? h)
  have b2 : ∀ a, (fun a => (E.toEnv.cd a).toNat) a < 256 := fun a => (E.toEnv.cd a).toNat_lt
  have e1 : ∀ a, a + 32 ≤ 48 → wordBytes (wordAt (fun x => out.getD x 0) a) = ((out.take 48).drop a).take 32 := fun a ha => by
    rw [← rm_wb _ b1]
    apply rm_of_getD _ _ _ _ (by rw [List.length_take, List.length_drop, List.length_take]; omega)
    intro i hi
    rw [Host.getD_take' _ _ _ _ hi, List.getD_eq_getElem?_getD (l := List.drop _ _), List.getElem?_drop, List.getElem?_take_of_lt (by omega),
      List.getD_eq_getElem?_getD]
  have inj : ∀ a b, wordBytes (wordAt (fun x => out.getD x 0) a) = wordBytes (cdword E.toEnv.cd b) →
      wordAt (fun x => out.getD x 0) a = cdword E.toEnv.cd b := fun a b h =>
    wb_inj _ _ (Rec.wordAt_lt _ _ b1) (Rec.wordAt_lt _ _ b2) h
  constructor
  · rintro ⟨h0, h1⟩
    have k0 := cdB_w E sg 48 0 (by decide)
    have k1 := cdB_w E sg 48 16 (by decide)
    rw [Nat.add_zero, ← h0, e1 0 (by decide)] at k0
    rw [← h1, e1 16 (by decide)] at k1
    apply List.ext_getElem?
    intro i
    by_cases h : i < 32
    · have := congrArg (fun l : List Nat => l[i]?) k0
      simp only [List.drop_zero, List.getElem?_take_of_lt h] at this
      exact this.symm
    · by_cases h2 : i < 48
      · have := congrArg (fun l : List Nat => l[i - 16]?) k1
        simp only [List.getElem?_take_of_lt (show i - 16 < 32 by omega), List.getElem?_drop, show 16 + (i - 16) = i by omega] at this
        exact this.symm
      · rw [List.getElem?_eq_none (by rw [cdB_len]; omega), List.getElem?_eq_none (by rw [List.length_take]; omega)]
  · intro h
    refine ⟨inj 0 sg ?_, inj 16 (sg + 16) ?_⟩
    · rw [e1 0 (by decide), ← h]; exact (cdB_w E sg 48 0 (by decide)).symm
    · rw [e1 16 (by decide), ← h]; exact (cdB_w E sg 48 16 (by decide)).symm

def wQ0 : List Ev := [.wr 82 [.c 2144, .v 2], .wr 82 [.c 2176, .v 2], .pu 53 [.v 5], .wr 82 [.c 2208, .v 6], .pu 1 [.v 5, .c 16], .pu 53 [.v 7], .wr 82 [.c 2240, .v 8]]

theorem wQ0_ok : walk I0s 52846 2000 61990 [.v 5, .v 2] 6 [] =
    some (wQ0, 52846, []) := by decide +kernel

def wQ1 : List Ev := [.wr 82 [.c 2144, .v 2], .wr 82 [.c 2176, .v 1], .wr 82 [.c 2400, .v 5], .pu 53 [.v 5], .wr 82 [.c 2208, .v 6], .pu 1 [.v 5, .c 16], .pu 53 [.v 7], .wr 82 [.c 2240, .v 8]]

theorem wQ1_ok : walk I1 52937 2000 61906 [.v 5, .v 2] 6 [] =
    some (wQ1, 52937, []) := by decide +kernel

/-- The five words that DFQ65G3H writes before its tail. -/
abbrev lastH5 (F : Nat → Nat) (E : Env3) (sg : Nat) (m : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore m 2144 (F 2)) 2176 (F 1)) 2400 sg) 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 16))

/-- The four words that DFQ65G3 writes before its tail. -/
abbrev lastO4 (F : Nat → Nat) (E : Env3) (sg : Nat) (m : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore m 2144 (F 2)) 2176 (F 2)) 2208 (cdword E.toEnv.cd sg)) 2240 (cdword E.toEnv.cd (wadd sg 16))

/-- The last words that the challenge stage leaves for the tail: DFQ65G3H puts the address of its helper at 2176, and keeps
    the position of the signature at 2400. -/
theorem last_words {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (sg y : Nat) (h5 : F 5 = sg) (hsg : sg < 2^64)
    (R : List Nat) (m : Nat → Nat) (r : Nat) (hn : ∀ S, S.pc = 52846 → S.stack = [0] → NoBack (E0 F E) 52846 S) {k g g' : Nat} {b b' : List Nat}
    {MC : Nat → Nat} (h : runN4 (E0 F E) k ((.run ⟨61990, sg :: F 2 :: 0 :: [], m, r⟩, g), b) = ((.run ⟨52846, 0 :: [], MC, 2048⟩, g'), b')) :
    r = 2048 ∧ ∃ M1, (∀ b, ∃ b', Run E ⟨61906, sg :: F 2 :: y :: R, m, r⟩ b ⟨52937, y :: R, M1, 2048⟩ b') ∧
      (∀ a, a < 2176 ∨ 2208 ≤ a → a < 2400 ∨ 2432 ≤ a → M1 a = MC a) ∧ wordAt M1 2400 = sg ∧ wordAt M1 2176 = F 1 ∧
      ((∀ a, MC a < 256) → ∀ a, M1 a < 256) := by
  have ho := olds_ok F hF E
  obtain ⟨ρ, m0, r0, b0, ⟨e1, e2⟩, w⟩ := walk_run (T := [0]) (Q := fun _ m' r' _ => m' = lastO4 F E sg m ∧ r' = r)
    ho _ _ _ _ _ _ _ _ wQ0_ok (by decide) (bdB_iff (by decide)) F m r b (fun _ _ => rfl) (by play [wQ0, h5]; rfl)
  subst e1
  have w : Run (E0 F E) ⟨61990, sg :: F 2 :: 0 :: [], m, r⟩ b ⟨52846, 0 :: [], lastO4 F E sg m, r0⟩ b0 := by
    have w : Run (E0 F E) ⟨61990, F 5 :: F 2 :: 0 :: [], m, r⟩ b _ b0 := w
    rw [h5] at w; exact w
  obtain ⟨g2, n, w⟩ := w g
  have key : MC = lastO4 F E sg m ∧ 2048 = r0 := by
    rcases Nat.lt_trichotomy n k with q | rfl | q
    · obtain ⟨j, rfl⟩ : ∃ j, k = n + j := ⟨k - n, by omega⟩
      rw [runN4_add, w] at h
      exact absurd rfl (hn _ rfl rfl j (by omega) _ _ _ _ _ h)
    · rw [w] at h; cases h; exact ⟨rfl, rfl⟩
    · obtain ⟨j, rfl⟩ : ∃ j, n = k + j := ⟨n - k, by omega⟩
      rw [runN4_add, h] at w
      exact absurd rfl (hn _ rfl rfl j (by omega) _ _ _ _ _ w)
  obtain ⟨rfl, q⟩ := key
  have hr : r = 2048 := e2.symm.trans q.symm
  subst hr
  have same : ∀ a, a < 2176 ∨ 2208 ≤ a → a < 2400 ∨ 2432 ≤ a → lastH5 F E sg m a = lastO4 F E sg m a := by
    intro a h1 h2
    simp only [mstore]
    rw [if_neg (show ¬(2400 ≤ a ∧ a < 2400 + 32) by omega), if_neg (show ¬(2176 ≤ a ∧ a < 2176 + 32) by omega),
      if_neg (show ¬(2176 ≤ a ∧ a < 2176 + 32) by omega)]
  have w1 : ∀ i, i < 32 → lastH5 F E sg m (2400 + i) = bt i sg := fun i hi => by
    unfold lastH5
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hi]
  have w2 : ∀ i, i < 32 → lastH5 F E sg m (2176 + i) = bt i (F 1) := fun i hi => by
    unfold lastH5
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hi]
  refine ⟨rfl, lastH5 F E sg m, ?_, same, Rec.wordAt_bytes _ _ _ (by omega) w1, Rec.wordAt_bytes _ _ _ (hF 1 (by decide)) w2, ?_⟩
  · intro b
    obtain ⟨ρ, m0, r0, b0, ⟨e1, e2⟩, w⟩ := walk_run (T := y :: R) (Q := fun _ m' r' _ => m' = lastH5 F E sg m ∧ r' = 2048)
      h1 _ _ _ _ _ _ _ _ wQ1_ok (by decide) (bdB_iff (by decide)) F m 2048 b (fun _ _ => rfl) (by play [wQ1, h5])
    subst e1 e2
    refine ⟨b0, ?_⟩
    have w : Run E ⟨61906, F 5 :: F 2 :: y :: R, m, 2048⟩ b _ b0 := w
    rw [h5] at w
    exact w
  · intro hb a
    by_cases ha : 2400 ≤ a ∧ a < 2432
    · obtain ⟨i, rfl⟩ : ∃ i, a = 2400 + i := ⟨a - 2400, by omega⟩
      rw [w1 _ (by omega)]
      exact Dec.bt_lt _ _
    · by_cases ha2 : 2176 ≤ a ∧ a < 2208
      · obtain ⟨i, rfl⟩ : ∃ i, a = 2176 + i := ⟨a - 2176, by omega⟩
        rw [w2 _ (by omega)]
        exact Dec.bt_lt _ _
      · rw [same a (by omega) (by omega)]; exact hb a

/-- What DFQ65G3H does from the challenge stage, for a challenge c that the sampler draws. -/
theorem stage65 {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8}
    (X : HEnv65 E xs key F cal addr dir) (sg : Nat) (h5 : F 5 = sg) (hsg : sg < 2^64) (T : List Nat) (hT1 : 66 ≤ T.length) (hT2 : T.length < 128)
    (hTb : ∀ v ∈ T, v < 256) (hTr : ∀ i, i < 64 → T.getD i 0 = (key.tr.getD i 0).toNat)
    {ow bw : Nat} (okbad : wordBytes ow ≠ wordBytes bw)
    {z : Nat → Poly} {h : Rows} {c : Nat → Nat} (n : Nat)
    (hc : sampleNoble .l65 (sgnOf (tapeN shakeM keccakF n (cdB E sg 48))) ((tapeN shakeM keccakF n (cdB E sg 48)).drop 8) = some c)
    (hw : (w1B key z h c).length = 768) (R : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256)
    (hmask : ∀ r, r < 6 → ∀ k, (wordAt mem (3104 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hblk : ∀ j, j < 5 → BlockOK (z j) (readMem mem (3296 + 2048 * j) 2048))
    (hct : ∀ i, i < 48 → mem (13568 + i) = (E.toEnv.cd (sg + i)).toNat) (h48 : wordAt mem 13536 = 48)
    (hfp : 17696 + T.length ≤ wordAt mem 64) (hfp2 : wordAt mem 64 < 2^32) (htl : wordAt mem 17664 = T.length)
    (hTm : ∀ i, 64 ≤ i → i < T.length → mem (17696 + i) = T.getD i 0) (hok : wordAt mem 2272 = ow) (hbad : wordAt mem 2304 = bw)
    (y r1 : Nat) (b1 : List Nat) :
    RunEnd E ⟨61763, 13536 :: sg :: F 2 :: y :: R, k2 E mem, r1⟩ b1
      (.ret (if cdB E (sg + 3309) 600 = hint65 (shakeP keccakF T 64 ++ w1B key z h c) ∧
          cdB E sg 48 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 48
        then wordBytes ow else wordBytes bw)) := by
  have hF := X.lt
  have h1 := X.code
  obtain ⟨hM, kroot, kdir, ktr, kfr⟩ := k2_read E mem hmem (by rw [X.root]; exact X.codeBytes)
  generalize hM2 : k2 E mem = M2 at *
  have kw : ∀ a, a + 32 ≤ 2336 ∨ 2464 ≤ a → a + 32 ≤ 17696 → wordAt M2 a = wordAt mem a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a fun j hj => kfr _ (by omega) (Or.inl (by omega))
  intro g
  have h0 := olds_ok F hF E
  have hb0 := mkCode_lt I0s F
  -- the challenge stage of the old code
  have P : Pre65G (E0 F E) shakeM (F 0) (F 2) cal :=
    { host := hostCode h0 hb0 (hF 0 (by decide)) (hF 2 (by decide))
      jt := jtail h0
      self := { selfCall X.self (hF 0 (by decide)) with }
      shake := X.shake
      shakeLen := Host.M.shakeM_length
      shakeBytes := Host.M.shakeM_lt }
  have Y : PermEnv (E0 F E) (F 2) keccakF := ⟨X.perm.perm, X.perm.lanes, X.perm.cdz⟩
  have ct2 : readMem M2 13568 48 = cdB E sg 48 := by
    apply rm_of_getD _ _ _ _ (cdB_len _ _ _)
    intro i hi
    rw [kfr _ (by omega) (by omega), hct i hi]
    simp [cdB, List.getD_eq_getElem?_getD, hi]
  have e64 : wordAt M2 64 = wordAt mem 64 := kw _ (by omega) (by omega)
  have l48 : wordAt M2 13536 = 48 := (kw _ (by omega) (by omega)).trans h48
  obtain ⟨MC, g1, b2, old, AT⟩ := pretail65G shakeM (E0 F E) (F 0) (F 2) cal P keccakF Y sg hsg _ n c hc 0
    [] M2 r1 b1 hM ct2 l48 (by rw [e64]; omega) (by rw [e64]; exact hfp2) 0
  -- the challenge stage of DFQ65G3H
  have rel : RelC St.G.D St.G.W St.G.nf F [0] (y :: R) St.st ⟨61846, 13536 :: sg :: F 2 :: 0 :: [], M2, r1⟩ b1
      ⟨61763, 13536 :: sg :: F 2 :: y :: R, M2, r1⟩ b1 := by
    refine ⟨F, fun _ _ => rfl, rfl, rfl, ?_, ?_, fun _ => ⟨rfl, rfl⟩, rfl, ?_⟩
    · subst h5; rfl
    · subst h5; rfl
    · intro e he
      obtain rfl := List.mem_singleton.mp he
      exact l48
  obtain ⟨N, hN⟩ := old
  have N0 : 0 < N := by
    rcases Nat.eq_zero_or_pos N with rfl | h
    · cases hN
    · exact h
  -- both codes come to the same point just before the words that they leave for the tail
  have cut : ∃ (m : Nat → Nat) (r go' g1' : Nat) (bo' : List Nat), runN4 (E0 F E) go' ((.run ⟨61990, sg :: F 2 :: 0 :: [], m, r⟩, g1'), bo') =
      ((.run ⟨52846, 0 :: [], MC, 2048⟩, g1), b2) ∧ ∃ g2 b3, Reach4 E ((.run ⟨61763, 13536 :: sg :: F 2 :: y :: R, M2, r1⟩, g), b1)
        ((.run ⟨61906, sg :: F 2 :: y :: R, m, r⟩, g2), b3) := by
    rcases sim_run (envD hF h1 St.G rfl rfl (by decide)) St.ok _ (Or.inr ⟨⟨52846, 0 :: [], MC, 2048⟩, rfl, show stopT St.G.stops 52846 ≠ none by decide⟩)
        N N0 St.st _ _ 0 g b1 b1 St.okst rfl rel (fun _ _ => rfl) hN with
      ⟨⟨⟨o, h | h⟩, -⟩, -⟩ | ⟨c', hc', S0', S1', g0', g1', b0', b1', k, q0, q1, -, q2, q3, -⟩
    · cases h
    · cases h
    · have hex : c'.ex = true := by
        rcases q1 with h | rfl
        · exact h
        · have h : (St.G.Cs.all fun c => !Nat.beq c.p0 52846) = true := by decide +kernel
          have h := List.all_eq_true.mp h c' hc'
          obtain ⟨-, -, p0, -⟩ := q3
          cases q0
          have p0 : 52846 = c'.p0 := p0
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
      have a0 : ss = [σ 5, σ 2] ++ [0] := a0
      have a1 : ss' = [σ 5, σ 2] ++ (y :: R) := a1
      rw [e, hF6 2 (by decide)] at a0
      rw [e, hF6 2 (by decide)] at a1
      subst p0 p1 a0 a1 a3
      exact ⟨_, _, k, _, _, q0, _, _, q2⟩
  obtain ⟨mq, rq, k, gq, bq, oq, g2, b3, q1⟩ := cut
  obtain ⟨rfl, M1, wn, a3, a5, aH, a6⟩ := last_words hF h1 sg y h5 hsg R mq rq (by
    rintro ⟨pp, ss, mm, rr⟩ p0 a0
    dsimp only at p0 a0
    subst p0 a0
    exact noBack (envN hF E NbS.G rfl rfl (by decide)) NbS.ok NbS.okst rfl
        (fun _ => ⟨F, fun _ _ => rfl, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩)
        (show stopT NbS.G.stops 52846 ≠ none by decide) (by rfl)) oq
  obtain ⟨b4', wn⟩ := wn b3
  obtain ⟨g2', wn⟩ := wn g2
  have q1 := reach4_trans q1 wn
  have M1lt := a6 AT.lt
  have ar : ∀ a n, (a + n ≤ 2176 ∨ 2208 ≤ a) ∧ (a + n ≤ 2400 ∨ 2432 ≤ a) → readMem M1 a n = readMem MC a n := fun a n h => rm_ext _ _ _ _ _ fun j hj => a3 _ (by omega) (by omega)
  have aw : ∀ a, (a + 32 ≤ 2176 ∨ 2208 ≤ a) ∧ (a + 32 ≤ 2400 ∨ 2432 ≤ a) → wordAt M1 a = wordAt MC a := fun a h => Rec.wordAt_congr _ _ a fun j hj => a3 _ (by omega) (by omega)
  -- the memory at the tail
  have fr : ∀ a, 2272 ≤ a → a < 13536 ∨ 17632 ≤ a ∧ a < wordAt mem 64 → MC a = M2 a := fun a h1 h2 => AT.frame a h1 (by rw [e64]; exact h2)
  have frw : ∀ a, 2272 ≤ a → a + 32 ≤ 13536 ∨ 17632 ≤ a ∧ a + 32 ≤ wordAt mem 64 → wordAt MC a = wordAt M2 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a fun j hj => fr _ (by omega) (by omega)
  have hS : ∀ cc, cc < 2 → wordAt MC (2336 + 32 * cc) = addr cc := by
    intro cc hcc
    rw [frw _ (by omega) (by omega)]
    apply Rec.wordAt_bytes _ _ _ (X.addrLt cc)
    intro i hi
    cases cc with
    | zero => rw [kroot i hi, X.root]
    | succ n =>
      rw [show 2336 + 32 * (n + 1) + i = 2368 + (32 * n + i) by omega, kdir _ (by omega), X.root, ← Nat.add_assoc]
      exact X.dirAddr n (by omega) i hi
  have TL : Tl0 E F key z h dir c M1 ow bw :=
    { lt := M1lt
      term := (aw _ (by omega)).trans AT.term
      helper := aH
      block := by rw [ar _ _ (by omega)]; exact AT.block
      ct := ⟨cdB E sg 48, cdB_len _ _ _, cdB_lt _ _ _, by rw [ar _ _ (by omega), rm_wb _ AT.lt, AT.ct]; exact cdB_w E sg 48 0 (by decide),
        by rw [ar _ _ (by omega), rm_wb _ AT.lt, AT.ct2]; exact cdB_w E sg 48 16 (by decide)⟩
      z := fun j hj => by
        rw [ar _ _ (by omega), rm_ext MC mem _ (3296 + 2048 * j) _ (fun i _ => (fr _ (by omega) (by omega)).trans (kfr _ (by omega) (by omega)))]
        exact hblk j hj
      mask := fun r hr k _ => by rw [aw _ (by omega), frw _ (by omega) (by omega), kw _ (by omega) (by omega)]; exact hmask r hr k
      slab := fun cc hcc I => by rw [aw _ (by omega), hS cc hcc]; exact X.slab cc hcc I
      slabNe := fun cc hcc => by rw [aw _ (by omega), hS cc hcc]; exact X.addrNe cc hcc
      ok := by rw [aw _ (by omega), frw _ (by omega) (by omega), kw _ (by omega) (by omega)]; exact hok
      bad := by rw [aw _ (by omega), frw _ (by omega) (by omega), kw _ (by omega) (by omega)]; exact hbad }
  obtain ⟨S, m, r, g3, b4, q3, m1, m2, m3, m4, m8, m5, m6, m7⟩ := tail_w1 hF h1 X.termNe X.term TL okbad hw (y :: R) g2' b4'
  -- the last hash
  have m7' : ∀ a, 17664 ≤ a → a < 17696 + T.length → m a = M2 a := fun a h1 h2 =>
    (m7 a h1 (by omega)).trans ((a3 _ (by omega) (by omega)).trans (fr a (by omega) (Or.inr ⟨by omega, by omega⟩)))
  have mT : readMem m 17696 T.length = T := by
    apply rm_of_getD _ _ _ _ rfl
    intro i hi
    rw [m7' _ (by omega) (by omega)]
    rcases Nat.lt_or_ge i 64 with h | h
    · rw [ktr i h, X.root, X.dirTr i h, hTr i h]
    · rw [kfr _ (by omega) (by omega)]; exact hTm i h hi
  have hwb : ∀ v ∈ w1B key z h c, v < 256 := by
    intro v hv
    obtain ⟨r, -, hv⟩ := List.mem_flatMap.mp hv
    obtain ⟨u, -, rfl⟩ := List.mem_map.mp hv
    exact u.toNat_lt
  obtain ⟨out, call, OUT⟩ := X.hint _ (cdB E (sg + 3309) 600) T hw (cdB_len _ _ _) hT1 hT2 hwb (cdB_lt _ _ _) hTb
  obtain ⟨g4, b5, q4⟩ := lastH h1 S m r b4 sg T.length (m2.trans a5) (by omega)
    (by rw [Rec.wordAt_congr m M2 17664 (fun j hj => m7' _ (by omega) (by omega)), kw _ (by omega) (by omega)]; exact htl) (by omega)
    out OUT.len (by rw [m3, m1, mT]; exact call) g3
  refine ⟨g4, b5, reach4_trans q1 (reach4_trans q3 ?_)⟩
  rw [m4, aw _ (by omega), AT.ct, m8, aw _ (by omega), AT.ct2, m5, m6] at q4
  have tk : cdB E (sg + 3309) 600 = hint65 (shakeP keccakF T 64 ++ w1B key z h c) →
      out.take 48 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 48 := by
    intro hh
    have l : (shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 48).length = 48 := Host.squeeze_length _ _
    apply List.ext_getElem?
    intro i
    by_cases hi : i < 48
    · have := OUT.digest hh i (by omega)
      rw [List.getElem?_take_of_lt hi]
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by rw [OUT.len]; omega)] at this
      rw [List.getElem?_eq_getElem (by rw [OUT.len]; omega), List.getElem?_eq_getElem (by omega)]
      refine congrArg some (this.trans ?_)
      show ((shakeP _ _ 48)[i]?).getD 0 = _
      rw [List.getElem?_eq_getElem (by omega)]
      rfl
    · rw [List.getElem?_eq_none (by rw [List.length_take]; omega), List.getElem?_eq_none (by rw [show (shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 48).length = 48 from l]; omega)]
  have e : (wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = cdword (E0 F E).toEnv.cd sg ∧
        wordAt (fun x => out.getD x 0) 16 = cdword (E0 F E).toEnv.cd (sg + 16)) ↔
      (cdB E (sg + 3309) 600 = hint65 (shakeP keccakF T 64 ++ w1B key z h c) ∧
          cdB E sg 48 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 48) := by
    rw [OUT.differ]
    constructor
    · rintro ⟨a, b⟩
      exact ⟨a, ((word_ct E sg out OUT.len OUT.lt).mp b).trans (tk a)⟩
    · rintro ⟨a, b⟩
      exact ⟨a, (word_ct E sg out OUT.len OUT.lt).mpr (b.trans (tk a).symm)⟩
  by_cases hh : cdB E (sg + 3309) 600 = hint65 (shakeP keccakF T 64 ++ w1B key z h c) ∧
          cdB E sg 48 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 48
  · rw [if_pos hh]; rw [if_pos (e.mpr hh)] at q4; exact q4
  · rw [if_neg hh]; rw [if_neg (fun x => hh (e.mp x))] at q4; exact q4

end MLDSA.KS.H4.V65G3
