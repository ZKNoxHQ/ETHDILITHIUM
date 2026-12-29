/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/U/Loop.lean to the helper V20.
   L2d: the generic absorb loop of the helper, from the checks of U/Checks*.lean and the hand runs of
   U/Hand.lean. The state at the end of the rounds (pc 12370) after k full blocks: the lanes are
   `chainS keccakF I k`, the label is 697 (CONTINUE), the word at 288 is 136 k (`LoopAt`). A full block
   (`full_step`) gives the state after k + 1 blocks; the last block (`tail_step`) ends the run with
   `shakeK I`. Leg 0 (`leg0_run`) gives the state after one block. `helper_long`: induction on the
   blocks. -/
import L23a.H.U.Defs
import L23a.H.U.Hand
import MLDSA.KS.Helper.T.Absorb
import L23a.H.S.ShortChecks0

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-! Virtual tapes. -/

/-- A frame whose calldata is `cd` and whose size is `sz`, the rest as in E. -/
def envV (E : Env3) (cd : Nat → UInt8) (sz : Nat) : Env3 := { E with toEnv := { E.toEnv with cd := cd }, cdsize := sz }

/-- The tape of the loop at `off` (see U/Defs.lean): the block, the 32 bytes of `off + 136`, memory [216, 288)
    and memory [72, 80) of `mem`. -/
def tapeL (I : List Nat) (off : Nat) (mem : Nat → Nat) : Nat → UInt8 := fun j =>
  if j < 136 then cdOfL I (off + j)
  else if j < 168 then UInt8.ofNat ((off + 136) / 256 ^ (167 - j) % 256)
  else if j < 240 then UInt8.ofNat (mem (j + 48))
  else if j < 248 then UInt8.ofNat (mem (j - 168))
  else 0

theorem relCtxZ_ok (o w : Nat) (ho : o % 64 = 0) (hw : o + 8 * w ≤ 4096) (A : Nat → Nat) (E : Env3)
    (lo hi base : Nat) (hz : ∀ j, lo ≤ j → j < hi → E.toEnv.cd j = 0) :
    CtxOK (ρL o A E.toEnv.cd base) E (relCtxZ o w lo hi base) := by
  refine ⟨fun n h => (by simp [relCtxZ] at h), fun a w h => ?_⟩
  simp only [relCtxZ, Option.some.injEq] at h
  subst h
  have hL : ∀ s ∈ (List.range 32).map (relRunZ o w lo hi base a), s.1 = 8 := by
    intro s hs
    obtain ⟨k, _, rfl⟩ := List.mem_map.1 hs
    unfold relRunZ relAtom; split <;> (try split) <;> rfl
  have hw : wlen ((List.range 32).map (relRunZ o w lo hi base a)) = 256 := by rw [wlen_eight _ hL]; simp
  have hs : SegsOK (ρL o A E.toEnv.cd base) (wbit (cdword E.toEnv.cd a)) 0
      ((List.range 32).map (relRunZ o w lo hi base a)) := by
    rw [segsOK_iff]
    intro p hp
    rw [hw] at hp
    rw [Nat.zero_add, cellAt_eight _ p hL (by simp; omega), List.getD_eq_getElem?_getD, List.getElem?_map,
      List.getElem?_range (by omega)]
    simp only [Option.map_some, Option.getD_some]
    rw [wbit_cdw _ _ _ hp]
    unfold relRunZ
    split
    · next hin =>
      rw [cellOK_c0, hz _ hin.1 hin.2]
      simp
    · unfold relAtom
      split
      · next hin =>
        simp only [cellOK]
        rw [atomAt_eval _ _ _ (by unfold NB; omega)]
        have e : atomAt p (o + 64 * ((a + p / 8 - base) / 8) + (8 * ((a + p / 8 - base) % 8) + 8 * (p / 8) + 7) % 64) =
            o + 8 * (a + p / 8 - base) + (7 - p % 8) := by unfold atomAt; omega
        rw [e]
        unfold ρL
        rw [if_neg (by omega), show (o + 8 * (a + p / 8 - base) + (7 - p % 8) - o) / 8 = a + p / 8 - base by omega,
          show (o + 8 * (a + p / 8 - base) + (7 - p % 8) - o) % 8 = 7 - p % 8 by omega,
          show base + (a + p / 8 - base) = a + p / 8 by omega]
      · trivial
  obtain ⟨m1, m2⟩ := mergeS_ok _ _ _ 0 hs
  exact ⟨Row.cdword_lt _ _, by unfold relWZ; rw [m2, hw], m1⟩

theorem cdOfL_zero' (I : List Nat) (j : Nat) (hj : I.length ≤ j) : cdOfL I j = 0 := by
  unfold cdOfL
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none hj]
  rfl

theorem blkAt_eq (E : Env3) (I : List Nat) (hcd : E.toEnv.cd = cdOfL I) (off : Nat) (t : Nat → UInt8)
    (ht : ∀ i, i < 136 → t (0 + i) = cdOfL I (off + i)) :
    (List.range 136).map (fun i => (t (0 + i)).toNat) = blkAt E off := by
  unfold blkAt
  apply List.map_congr_left
  intro i hi
  rw [ht i (List.mem_range.1 hi), hcd]

/-! Words of memory from templates. -/

theorem word_of_segs (ρ : Nat → Bool) (mem : Nat → Nat) (hm : ∀ x, mem x < 256) (a : Nat) (ha : (8 * a) % 64 = 0)
    (w : List Seg) (hw : wlen w = 256) (h : SegsOK ρ (bitM mem) (8 * a) w) : WordOK ρ (wordAt mem a) w := by
  refine ⟨word_lt mem hm a, hw, ?_⟩
  have := (rotW_ok ρ (bitM mem) (wbit (wordAt mem a)) 0 w (8 * a) 0 (by omega) (fun i hi => by
    rw [hw] at hi; rw [Nat.zero_add, wbit_wordAt mem hm a i hi]) h).1
  unfold rotW at this
  simpa using this

theorem segs_tail (ρ : Nat → Bool) (bit : Nat → Bool) (n : Nat) (w : List Seg) (h : SegsOK ρ bit 0 ((n, none) :: w)) :
    SegsOK ρ bit n w := by
  have := h.2; simpa using this

theorem segs_ctr (ρ : Nat → Bool) (bit : Nat → Bool) (M : List Seg) (hM : SegsOK ρ bit 0 M) (hl : 2304 ≤ wlen M) :
    SegsOK ρ bit 2304 (ctrCells M) := by
  obtain ⟨d1, _⟩ := dropS_ok ρ bit M 2304 0 hM hl
  exact (takeS_ok ρ bit _ 256 _ d1).1

/-! The start of the checks. -/

theorem wordsOK_length (ρ : Nat → Bool) : ∀ (xs : List Nat) (ws : List Word), WordsOK ρ xs ws → xs.length = ws.length
  | [], [], _ => rfl
  | _ :: xs, _ :: ws, h => congrArg (· + 1) (wordsOK_length ρ xs ws h.2)
  | [], _ :: _, h | _ :: _, [], h => by simp [WordsOK] at h

theorem finW_length : finW.length = 7 := by decide +kernel

theorem split7 (ρ : Nat → Bool) (st : List Nat) (L : List Word) (h : WordsOK ρ st (finW ++ L)) :
    ∃ w0 w1 w2 w3 w4 w5 w6 ys, st = w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: ys ∧ WordsOK ρ ys L := by
  obtain ⟨xs, ys, rfl, h1, h2⟩ := wordsOK_split ρ st finW L h
  have hl := wordsOK_length ρ xs finW h1
  rw [finW_length] at hl
  match xs, hl with
  | [w0, w1, w2, w3, w4, w5, w6], _ => exact ⟨w0, w1, w2, w3, w4, w5, w6, ys, rfl, h2⟩

theorem stack_split (A : Nat → Nat) (L : Nat) (hL : L < 2 ^ 256)
    (hA : ∀ i, i < 4 → A (57 + i) = L / 2 ^ (64 * (3 - i)) % 2 ^ 64) (st : List Nat) (mem : Nat → Nat)
    (h : StOK (ρA A) st mem finStateS) :
    ∃ w0 w1 w2 w3 w4 w5 w6 cs, st = w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: L :: cs := by
  obtain ⟨w0, w1, w2, w3, w4, w5, w6, ys, rfl, h2⟩ := split7 _ st lowStackS h.1
  obtain ⟨y, cs, rfl, k1, _⟩ := wordsOK_cons _ ys _ _ h2
  exact ⟨w0, w1, w2, w3, w4, w5, w6, cs, by rw [label_val A L y hL hA k1]⟩

theorem writeMem_same (m : Nat → Nat) (a : Nat) (L : List Nat) (h : ∀ i, i < L.length → L.getD i 0 = m (a + i)) :
    writeMem m a L = m := by
  funext x
  unfold writeMem
  split
  · next hx => rw [h _ (by omega), show a + (x - a) = x by omega]
  · rfl

theorem tape_hi (m : Nat → Nat) (hm : ∀ x, m x < 256) (I : List Nat) (off : Nat) (mem : Nat → Nat)
    (hmem : ∀ x, (x < 80 ∨ 216 ≤ x) → x < 288 → m x = mem x) :
    writeMem (writeMem m 216 ((List.range 72).map fun i => (tapeL I off mem (168 + i)).toNat)) 72
      ((List.range 8).map fun i => (tapeL I off mem (240 + i)).toNat) = m := by
  rw [writeMem_same m 216 _ (fun i hi => by
      simp only [List.length_map, List.length_range] at hi
      rw [getD_range_map 72 _ _ hi]
      unfold tapeL
      rw [if_neg (by omega), if_neg (by omega), if_pos (by omega), UInt8.toNat_ofNat', show 168 + i + 48 = 216 + i by omega,
        hmem _ (by omega) (by omega), Nat.mod_eq_of_lt]
      rw [← hmem _ (by omega) (by omega)]; exact hm _)]
  apply writeMem_same m 72 _ (fun i hi => by
      simp only [List.length_map, List.length_range] at hi
      rw [getD_range_map 8 _ _ hi]
      unfold tapeL
      rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega), UInt8.toNat_ofNat',
        show 240 + i - 168 = 72 + i by omega, hmem _ (by omega) (by omega), Nat.mod_eq_of_lt]
      rw [← hmem _ (by omega) (by omega)]; exact hm _)

theorem mstore_tapeL (m : Nat → Nat) (I : List Nat) (off : Nat) (mem : Nat → Nat) :
    writeMem m 288 ((List.range 32).map fun i => (tapeL I off mem (136 + i)).toNat) = mstore m 288 (off + 136) := by
  funext x
  unfold writeMem mstore
  simp only [List.length_map, List.length_range]
  by_cases h : 288 ≤ x ∧ x < 288 + 32
  · rw [if_pos h, if_pos (by omega), getD_range_map 32 _ _ (by omega)]
    unfold tapeL
    rw [if_neg (by omega), if_pos (by omega), UInt8.toNat_ofNat', Nat.mod_mod,
      show 167 - (136 + (x - 288)) = 288 + 31 - x by omega]
  · rw [if_neg h, if_neg (by omega)]

/-- The start of `chkFull`. -/
theorem start_full (E : Env3) (I : List Nat) (hcd : E.toEnv.cd = cdOfL I) (off : Nat) (a : Array UInt64)
    (G : Nat → Nat) (hG : ∀ i, i < 4 → extL a G (57 + i) = 697 / 2 ^ (64 * (3 - i)) % 2 ^ 64)
    (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (extL a G)) st mem finStateS) (M : List Seg)
    (hM : memFull = some M) :
    StOK (ρL 1600 (extL a G) (tapeL I off mem) 0) st (mstore (writeMem mem 80 (blkAt E off)) 288 (off + 136))
      ⟨stackK 697, M⟩ := by
  have h0 := start_ok a G 697 (by decide) hG (tapeL I off mem) 0 [(2048, none)] st mem hs
    ⟨fun _ _ => trivial, trivial⟩
  unfold memFull at hM
  obtain ⟨M1, h1, hM⟩ := Option.bind_eq_some_iff.1 hM
  obtain ⟨M2, h2, hM⟩ := Option.bind_eq_some_iff.1 hM
  obtain ⟨M3, h3, h4⟩ := Option.bind_eq_some_iff.1 hM
  have hC := relCtxZ_ok 1600 248 (by decide) (by decide) (extL a G) (envV E (tapeL I off mem) 0) 136 136 0
    (fun j h1 h2 => absurd h2 (by omega))
  have m1 := storeCD_ok _ _ _ hC mem memIn h0.2 80 0 136 M1 h1
  have m2 := storeCD_ok _ _ _ hC _ M1 m1 288 136 32 M2 h2
  have m3 := storeCD_ok _ _ _ hC _ M2 m2 216 168 72 M3 h3
  have m4 := storeCD_ok _ _ _ hC _ M3 m3 72 240 8 M h4
  have e1 := blkAt_eq E I hcd off (envV E (tapeL I off mem) 0).toEnv.cd (fun i hi => by
    show tapeL I off mem (0 + i) = _
    unfold tapeL; rw [if_pos (by omega), Nat.zero_add])
  rw [e1] at m4
  change MemOK _ (writeMem (writeMem (writeMem (writeMem mem 80 (blkAt E off)) 288
    ((List.range 32).map fun i => (tapeL I off mem (136 + i)).toNat)) 216
    ((List.range 72).map fun i => (tapeL I off mem (168 + i)).toNat)) 72
    ((List.range 8).map fun i => (tapeL I off mem (240 + i)).toNat)) M at m4
  rw [mstore_tapeL] at m4
  have hm : ∀ x, mstore (writeMem mem 80 (blkAt E off)) 288 (off + 136) x < 256 := by
    have h2 : ∀ x, writeMem (writeMem mem 80 (blkAt E off)) 288
        ((List.range 32).map fun i => (tapeL I off mem (136 + i)).toNat) x < 256 := by rw [← e1]; exact m2.1
    rw [mstore_tapeL] at h2; exact h2
  rw [tape_hi _ hm I off mem (fun x hx hx2 => by
    rw [Rec.mstore_out _ _ _ _ (by omega)]; unfold writeMem; rw [if_neg (by unfold blkAt; simp; omega)])] at m4
  exact ⟨h0.1, m4⟩

/-- The start of `chkTail r`. -/
theorem start_tail (E : Env3) (I : List Nat) (hcd : E.toEnv.cd = cdOfL I) (off r : Nat) (hr : off + r = I.length)
    (a : Array UInt64) (G : Nat → Nat) (hG : ∀ i, i < 4 → extL a G (57 + i) = 697 / 2 ^ (64 * (3 - i)) % 2 ^ 64)
    (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (extL a G)) st mem finStateS) (M : List Seg)
    (hM : memTail r = some M) (hr' : r < 2 ^ 256) :
    StOK (ρL 1600 (extL a G) (tapeL I off mem) 0) (r :: st) (writeMem mem 80 (blkAt E off))
      ⟨constW r :: stackK 697, M⟩ := by
  have h0 := start_ok a G 697 (by decide) hG (tapeL I off mem) 0 [(2048, none)] st mem hs
    ⟨fun _ _ => trivial, trivial⟩
  unfold memTail at hM
  obtain ⟨M1, h1, hM⟩ := Option.bind_eq_some_iff.1 hM
  obtain ⟨M3, h3, h4⟩ := Option.bind_eq_some_iff.1 hM
  have hC := relCtxZ_ok 1600 248 (by decide) (by decide) (extL a G) (envV E (tapeL I off mem) 0) r 136 0
    (fun j h1 h2 => by
      show tapeL I off mem j = 0
      unfold tapeL; rw [if_pos h2]; exact cdOfL_zero' I _ (by omega))
  have m1 := storeCD_ok _ _ _ hC mem memIn h0.2 80 0 136 M1 h1
  have m3 := storeCD_ok _ _ _ hC _ M1 m1 216 168 72 M3 h3
  have m4 := storeCD_ok _ _ _ hC _ M3 m3 72 240 8 M h4
  have e1 := blkAt_eq E I hcd off (envV E (tapeL I off mem) 0).toEnv.cd (fun i hi => by
    show tapeL I off mem (0 + i) = _
    unfold tapeL; rw [if_pos (by omega), Nat.zero_add])
  rw [e1] at m4
  change MemOK _ (writeMem (writeMem (writeMem mem 80 (blkAt E off)) 216
    ((List.range 72).map fun i => (tapeL I off mem (168 + i)).toNat)) 72
    ((List.range 8).map fun i => (tapeL I off mem (240 + i)).toNat)) M at m4
  have hm1 : ∀ x, writeMem mem 80 (blkAt E off) x < 256 := by rw [← e1]; exact m1.1
  rw [tape_hi _ hm1 I off mem (fun x hx hx2 => by
    unfold writeMem; rw [if_neg (by unfold blkAt; simp; omega)])] at m4
  exact ⟨⟨constW_ok _ r hr', h0.1⟩, m4⟩

/-! After a leg: the rounds. -/

theorem chainS_lt (I : List Nat) : ∀ k i, chainS keccakF I k i < 2 ^ 64
  | 0, _ => by show 0 < 2 ^ 64; decide
  | _ + 1, i => keccakF_lt _ i

/-- From the end of a leg at 1000 (checked by `r0Check`) through the rounds to 12370. -/
theorem fin_round (E : Env3) (hE : HCode E sJds) (ρ : Nat → Bool) (σ : Nat → Option (Nat × Bool)) (S' : Nat → Nat)
    (hS' : ∀ i, S' i < 2 ^ 64) (hσ : ∀ α p, σ α = some p → α < 1600 ∧ ρA S' α = (par ρ p.1 ^^ p.2)) (L : Nat)
    (hL : L < 2 ^ 256) (st1 : List Nat) (mem1 : Nat → Nat) (s : SState) (hs1 : StOK ρ st1 mem1 s)
    (h0 : r0Check σ L s = true) (rds : Nat) (buf : List Nat) :
    ∃ st2 mem2 G', Run E ⟨1000, st1, mem1, rds⟩ buf ⟨12370, st2, mem2, rds⟩ buf ∧
      StOK (ρA (extL (kRC.foldl kRound (a0Of S')) G')) st2 mem2 finStateS ∧
      (∀ i, i < 4 → extL (kRC.foldl kRound (a0Of S')) G' (57 + i) = L / 2 ^ (64 * (3 - i)) % 2 ^ 64) ∧
      (∀ a, 288 ≤ a → a < 544 → mem2 a = mem1 a) := by
  have h2 := r0_entry ρ σ S' (fun i _ => hS' i) hσ L hL st1 mem1 s hs1 h0
  obtain ⟨st2, mem2, h3, r2⟩ := rounds_runS (a0Of S') (gOf L mem1) E (hcodeRaw E hE) rds buf st1 mem1 h2
  exact ⟨st2, mem2, gOf L mem1, r2, h3, fun i hi => gOf_label L mem1 _ i hi,
    frame_same _ mem1 mem2 hs1.2.1 (fun c hc => gOf_frame L mem1 _ c hc) h3.2⟩

/-- From the end of the last leg at 1000 through the rounds and the output leg. -/
theorem fin_out (E : Env3) (hE : HCode E sJds) (I : List Nat) (k : Nat) (hk : I.length / 136 = k)
    (hI : ∀ v ∈ I, v < 256) (ρ : Nat → Bool) (σ : Nat → Option (Nat × Bool))
    (hσ : ∀ α p, σ α = some p → α < 1600 ∧
      ρA (xorBlock (chainS keccakF I k) (padBlock (I.drop (136 * k)))) α = (par ρ p.1 ^^ p.2))
    (st1 : List Nat) (mem1 : Nat → Nat) (s : SState) (hs1 : StOK ρ st1 mem1 s) (h0 : r0Check σ OUTPUT s = true)
    (rds : Nat) (buf : List Nat) : RunEnd E ⟨1000, st1, mem1, rds⟩ buf (.ret (shakeK I)) := by
  have hD : ∀ v ∈ I.drop (136 * k), v < 256 := fun v hv => hI v (List.mem_of_mem_drop hv)
  obtain ⟨st2, mem2, G', r2, h3, g3, _⟩ := fin_round E hE ρ σ _
    (xorBlock_lt _ (chainS_lt I k) _ (fun x => getD_byte _ (padBlock_lt _ hD) x)) hσ OUTPUT (by decide)
    st1 mem1 s hs1 h0 rds buf
  have hout := out_run E hE out_ok _ g3 st2 mem2 rds buf h3
  have e : squeeze (extL (kRC.foldl kRound (a0Of (xorBlock (chainS keccakF I k) (padBlock (I.drop (136 * k)))))) G')
      136 = shakeK I := by
    unfold shakeK shakeP
    rw [absorb_chain, hk]
    apply squeeze_eq17 _ _ 136 (by decide)
    intro l hl
    rw [extL_lo _ _ _ (by omega)]
    exact lanes_fin _ l
  rw [← e]
  exact run_end r2 hout

theorem counter_same (ρ : Nat → Bool) (m1 m2 : Nat → Nat) (h1 : ∀ x, m1 x < 256) (h2 : ∀ x, m2 x < 256)
    (w : List Seg) (hk : known w = true) (hw : wlen w = 256) (s1 : SegsOK ρ (bitM m1) 2304 w)
    (s2 : SegsOK ρ (bitM m2) 2304 w) : wordAt m1 288 = wordAt m2 288 :=
  word_same ρ _ _ w hk (word_of_segs ρ m1 h1 288 (by decide) w hw s1) (word_of_segs ρ m2 h2 288 (by decide) w hw s2)

/-! A full block. -/

theorem full_step (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (hb : I.length + 136 < 2 ^ 256) (hchk : chkFull = true)
    (k : Nat) (hk : 136 * k + 136 ≤ I.length) (a : Array UInt64) (G : Nat → Nat)
    (hG : ∀ i, i < 4 → extL a G (57 + i) = 697 / 2 ^ (64 * (3 - i)) % 2 ^ 64)
    (hSA : ∀ l, l < 25 → chainS keccakF I k l = extL a G l)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK (ρA (extL a G)) st mem finStateS)
    (hctr : wordAt mem 288 = 136 * k) :
    ∃ st' mem' a' G', Run E ⟨12370, st, mem, rds⟩ buf ⟨12370, st', mem', rds⟩ buf ∧
      StOK (ρA (extL a' G')) st' mem' finStateS ∧
      (∀ i, i < 4 → extL a' G' (57 + i) = 697 / 2 ^ (64 * (3 - i)) % 2 ^ 64) ∧
      (∀ l, l < 25 → chainS keccakF I (k + 1) l = extL a' G' l) ∧ wordAt mem' 288 = 136 * (k + 1) := by
  obtain ⟨w0, w1, w2, w3, w4, w5, w6, cs, rfl⟩ := stack_split (extL a G) 697 (by decide) hG st mem hs
  have hw : wadd 136 (wordAt mem 288) = 136 * k + 136 := by
    rw [hctr]; unfold wadd W; rw [Nat.mod_eq_of_lt (by omega)]; omega
  have r1 := cont_full E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf (by rw [hw, hsz]; omega)
  rw [hw, hctr] at r1
  unfold chkFull at hchk
  split at hchk
  · next M hM =>
    simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at hchk
    obtain ⟨⟨⟨hkn, hwl⟩, hlM⟩, hchk⟩ := hchk
    split at hchk
    · next pc s hr =>
      simp only [Bool.and_eq_true, beq_iff_eq] at hchk
      obtain ⟨⟨hpc, h0⟩, hle⟩ := hchk
      subst hpc
      have hst := start_full E I hcd (136 * k) a G hG _ mem hs M hM
      obtain ⟨st1, mem1, hs1, r2⟩ := pRunS_ok _ E C0 sJds hE (C0_ok _ E) legFull 729 1000 _ s _ _ rds buf hst hr
      have hσ := σB_ok 1600 (by decide) (extL a G) (chainS keccakF I k) hSA (tapeL I (136 * k) mem) 0 0 1600 136 true
        false (by omega) (by omega) (by decide) ((I.drop (136 * k)).take 136)
        (fun v hv => hI v (List.mem_of_mem_drop (List.mem_of_mem_take hv))) (by simp; omega)
        (fun j hj => by
          rw [blk_getD I hI _ j, if_pos hj]
          show _ = (tapeL I (136 * k) mem (0 + j)).toNat
          unfold tapeL; rw [if_pos (by omega), Nat.zero_add])
        (fun _ => rfl)
      simp only [↓reduceIte, Bool.false_eq_true] at hσ
      have hB : ∀ x, ((I.drop (136 * k)).take 136).getD x 0 < 256 :=
        fun x => getD_byte _ (fun v hv => hI v (List.mem_of_mem_drop (List.mem_of_mem_take hv))) x
      obtain ⟨st2, mem2, G', r3, h3, g3, hfr⟩ := fin_round E hE _ _ _ (xorBlock_lt _ (chainS_lt I k) _ hB) hσ 697
        (by decide) st1 mem1 s hs1 h0 rds buf
      refine ⟨st2, mem2, _, G', run_trans r1 (run_trans r2 r3), h3, g3, fun l hl => ?_, ?_⟩
      · show keccakF _ l = _
        rw [extL_lo _ _ _ hl]; exact (lanes_fin _ l).symm
      · have hm0 := hst.2
        have e1 : wordAt mem2 288 = wordAt mem1 288 :=
          Rec.wordAt_congr _ _ 288 (fun j hj => hfr _ (by omega) (by omega))
        have hc1 : SegsOK _ (bitM mem1) 2304 (ctrCells M) :=
          segs_tail _ _ 2304 _ (leS_ok _ _ 8192 _ _ 0 hle hs1.2.2)
        have hc0 : SegsOK _ (bitM _) 2304 (ctrCells M) := segs_ctr _ _ M hm0.2 hlM
        rw [e1, counter_same _ mem1 _ hs1.2.1 hm0.1 _ hkn hwl hc1 hc0, Rec.wordAt_mstore _ _ _ (by omega)]
        omega
    · cases hchk
  · cases hchk

/-! The last block. -/

theorem wsub_off (n off : Nat) (h1 : off ≤ n) (h2 : n < 2 ^ 256) : wsub n off = n - off := by
  unfold wsub W
  have e : off % 2 ^ 256 = off := Nat.mod_eq_of_lt (by omega)
  rw [e, show n + (2 ^ 256 - off) = (n - off) + 2 ^ 256 by omega, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

theorem tail_step (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (hb : I.length + 136 < 2 ^ 256)
    (hchk : ∀ r, r < 136 → chkTail r = true)
    (k : Nat) (hk1 : 136 * k ≤ I.length) (hk2 : I.length < 136 * k + 136) (a : Array UInt64) (G : Nat → Nat)
    (hG : ∀ i, i < 4 → extL a G (57 + i) = 697 / 2 ^ (64 * (3 - i)) % 2 ^ 64)
    (hSA : ∀ l, l < 25 → chainS keccakF I k l = extL a G l)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK (ρA (extL a G)) st mem finStateS)
    (hctr : wordAt mem 288 = 136 * k) : RunEnd E ⟨12370, st, mem, rds⟩ buf (.ret (shakeK I)) := by
  obtain ⟨w0, w1, w2, w3, w4, w5, w6, cs, rfl⟩ := stack_split (extL a G) 697 (by decide) hG st mem hs
  have hw : wadd 136 (wordAt mem 288) = 136 * k + 136 := by
    rw [hctr]; unfold wadd W; rw [Nat.mod_eq_of_lt (by omega)]; omega
  have r1 := cont_short E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf (by rw [hw, hsz]; omega)
  rw [hsz, hctr, wsub_off _ _ hk1 (by omega)] at r1
  generalize hr : I.length - 136 * k = r at r1
  have hr136 : r < 136 := by omega
  have hdiv : I.length / 136 = k := by omega
  have hD : ∀ v ∈ I.drop (136 * k), v < 256 := fun v hv => hI v (List.mem_of_mem_drop hv)
  have hσ := σB_ok 1600 (by decide) (extL a G) (chainS keccakF I k) hSA (tapeL I (136 * k) mem) 0 0 1600 r true true
    (by omega) (by omega) (by decide) (I.drop (136 * k)) hD (by simp; omega)
    (fun j hj => by
      rw [drop_getD I hI]; show _ = (tapeL I (136 * k) mem (0 + j)).toNat
      unfold tapeL; rw [if_pos (by omega), Nat.zero_add])
    (fun h => by cases h)
  simp only [↓reduceIte] at hσ
  have hfin := fun st1 mem1 s hs1 h0 => fin_out E hE I k hdiv hI _ _ hσ st1 mem1 s hs1 h0 rds buf
  have hc := hchk r hr136
  unfold chkTail at hc
  split at hc
  · next M hM =>
    split at hc
    · next pc s hrun =>
      have hst := start_tail E I hcd (136 * k) r (by omega) a G hG _ mem hs M hM (by omega)
      obtain ⟨st1, mem1, hs1, r2⟩ := pRunS_ok _ E C0 sJds hE (C0_ok _ E) (legTail r) 12938 pc _ s _ _ rds buf hst hrun
      split at hc
      · next hpc =>
        subst hpc
        exact run_end (run_trans r1 r2) (hfin st1 mem1 s hs1 hc)
      · simp only [Bool.and_eq_true, beq_iff_eq] at hc
        obtain ⟨hpc, ht⟩ := hc
        subst hpc
        unfold tailEnd at ht
        obtain ⟨S, Mm⟩ := s
        obtain ⟨hst1, hmem1⟩ := hs1
        simp only at ht hst1 hmem1
        split at ht
        · next x y st0 =>
          simp only [Bool.and_eq_true, beq_iff_eq] at ht
          obtain ⟨⟨hx, hy⟩, ht⟩ := ht
          obtain ⟨u, us, rfl, hu, hus⟩ := wordsOK_cons _ st1 _ _ hst1
          obtain ⟨v, vs, rfl, hv, hvs⟩ := wordsOK_cons _ us _ _ hus
          rw [val_eq _ u 136 x hu hx, val_eq _ v 56 y hv hy] at r2
          have hmod : E.cdsize % 136 = r := by rw [hsz]; omega
          split at ht
          · next hlt =>
            exact run_end (run_trans r1 (run_trans r2 (bridge_lo E hE vs mem1 rds buf (by omega))))
              (hfin vs mem1 ⟨st0, Mm⟩ ⟨hvs, hmem1⟩ ht)
          · next hge =>
            split at ht
            · next pc' s' hrun' =>
              simp only [Bool.and_eq_true, beq_iff_eq] at ht
              obtain ⟨hpc', h0⟩ := ht
              subst hpc'
              obtain ⟨st2, mem2, hs2, r3⟩ := pRunS_ok _ E C0 sJds hE (C0_ok _ E) legTailB 13164 1000 _ s' vs mem1 rds buf
                ⟨hvs, hmem1⟩ hrun'
              exact run_end (run_trans r1 (run_trans r2 (run_trans (bridge_hi E hE vs mem1 rds buf (by omega)) r3)))
                (hfin st2 mem2 s' hs2 h0)
            · cases ht
        · cases ht
    · cases hc
  · cases hc

/-! Leg 0. -/

theorem leg0_run (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (hn : 136 ≤ I.length) (hb : I.length + 136 < 2 ^ 256)
    (h800 : I.length ≠ 800) (h832 : I.length ≠ 832) (h1088 : I.length ≠ 1088) (hchk : chkG0 = true)
    (rds : Nat) (buf : List Nat) :
    ∃ st mem a G, Run E ⟨0, [], fun _ => 0, rds⟩ buf ⟨12370, st, mem, rds⟩ buf ∧
      StOK (ρA (extL a G)) st mem finStateS ∧
      (∀ i, i < 4 → extL a G (57 + i) = 697 / 2 ^ (64 * (3 - i)) % 2 ^ 64) ∧
      (∀ l, l < 25 → chainS keccakF I 1 l = extL a G l) ∧ wordAt mem 288 = 136 * 1 := by
  have hC := relCtx_ok 1600 136 (by decide) (by decide) (fun _ => 0) E none 0 (fun m h => by cases h)
  unfold chkG0 at hchk
  split at hchk
  · next pc s hr1 =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hchk
    obtain ⟨hpc, hchk⟩ := hchk
    subst hpc
    obtain ⟨st1, mem1, hs1, r1⟩ := pRunS_ok _ E ctx0 sJds hE hC legG0a 0 254 ⟨[], memZ⟩ s [] (fun _ => 0) rds buf
      ⟨trivial, memZ_ok _⟩ hr1
    have r2 := dispatch_long E hE (by omega) (by omega) (by omega) (by omega) (by omega) st1 mem1 rds buf
    split at hchk
    · next pc' s' hr2 =>
      simp only [Bool.and_eq_true, beq_iff_eq] at hchk
      obtain ⟨⟨hpc', h0⟩, hle⟩ := hchk
      subst hpc'
      obtain ⟨st2, mem2, hs2, r3⟩ := pRunS_ok _ E ctx0 sJds hE hC legG0b 655 1000 s s' st1 mem1 rds buf hs1 hr2
      have hσ := σB_ok 1600 (by decide) (fun _ => 0) (fun _ => 0) (fun _ _ => rfl) E.toEnv.cd 0 0 1600 136 false
        false (by omega) (by omega) (by decide) ((I.drop 0).take 136)
        (fun v hv => hI v (List.mem_of_mem_drop (List.mem_of_mem_take hv))) (by simp; omega)
        (fun j hj => by rw [blk_getD I hI _ j, if_pos hj, hcd])
        (fun _ => rfl)
      simp only [Bool.false_eq_true, ↓reduceIte] at hσ
      have hB : ∀ x, ((I.drop 0).take 136).getD x 0 < 256 :=
        fun x => getD_byte _ (fun v hv => hI v (List.mem_of_mem_drop (List.mem_of_mem_take hv))) x
      obtain ⟨st3, mem3, G', r4, h3, g3, hfr⟩ := fin_round E hE _ _ _
        (xorBlock_lt _ (fun _ => by decide) _ hB) hσ 697 (by decide) st2 mem2 s' hs2 h0 rds buf
      refine ⟨st3, mem3, _, G', run_trans r1 (run_trans r2 (run_trans r3 r4)), h3, g3, fun l hl => ?_, ?_⟩
      · show keccakF _ l = _
        rw [extL_lo _ _ _ hl]; exact (lanes_fin _ l).symm
      · have e1 : wordAt mem3 288 = wordAt mem2 288 :=
          Rec.wordAt_congr _ _ 288 (fun j hj => hfr _ (by omega) (by omega))
        have hc1 : SegsOK _ (bitM mem2) 2304 (constW 136) :=
          segs_tail _ _ 2304 _ (leS_ok _ _ 8192 _ _ 0 hle hs2.2.2)
        have hw := word_of_segs _ mem2 hs2.2.1 288 (by decide) _ (by decide) hc1
        rw [e1, val_eq _ _ 136 _ hw (by decide +kernel)]
    · cases hchk
  · cases hchk

/-! The loop. -/

theorem loop_run (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (hb : I.length + 136 < 2 ^ 256)
    (hF : chkFull = true) (hT : ∀ r, r < 136 → chkTail r = true) :
    ∀ m k, I.length < 136 * k + 136 * (m + 1) → 136 * k ≤ I.length → ∀ (a : Array UInt64) (G : Nat → Nat)
      (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
      (∀ i, i < 4 → extL a G (57 + i) = 697 / 2 ^ (64 * (3 - i)) % 2 ^ 64) →
      (∀ l, l < 25 → chainS keccakF I k l = extL a G l) → StOK (ρA (extL a G)) st mem finStateS →
      wordAt mem 288 = 136 * k → RunEnd E ⟨12370, st, mem, rds⟩ buf (.ret (shakeK I)) := by
  intro m
  induction m with
  | zero =>
    intro k hm hk a G st mem rds buf hG hSA hs hctr
    exact tail_step E hE I hI hcd hsz hb hT k hk (by omega) a G hG hSA st mem rds buf hs hctr
  | succ m ih =>
    intro k hm hk a G st mem rds buf hG hSA hs hctr
    by_cases hlt : I.length < 136 * k + 136
    · exact tail_step E hE I hI hcd hsz hb hT k hk hlt a G hG hSA st mem rds buf hs hctr
    · obtain ⟨st', mem', a', G', r1, s1, g1, l1, c1⟩ := full_step E hE I hI hcd hsz hb hF k (by omega) a G hG hSA
        st mem rds buf hs hctr
      exact run_end r1 (ih (k + 1) (by omega) (by omega) a' G' st' mem' rds buf g1 l1 s1 c1)

/-- **The helper on an input of at least 136 bytes other than 800, 832 and 1088**, from the checks. -/
theorem helper_long_of (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hn : 136 ≤ I.length) (hb : I.length + 136 < 2 ^ 256)
    (h800 : I.length ≠ 800) (h832 : I.length ≠ 832) (h1088 : I.length ≠ 1088)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (rds : Nat) (buf : List Nat)
    (h0 : chkG0 = true) (hF : chkFull = true) (hT : ∀ r, r < 136 → chkTail r = true) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  obtain ⟨st, mem, a, G, r1, hs, hG, hSA, hctr⟩ := leg0_run E hE I hI hcd hsz hn hb h800 h832 h1088 h0 rds buf
  exact run_end r1 (loop_run E hE I hI hcd hsz hb hF hT I.length 1 (by omega) (by omega) a G st mem rds buf hG hSA hs hctr)

end MLDSA.KS.Helper.V
