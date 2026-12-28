/- SPDX-License-Identifier: MIT
   W4: the loop over the steps of a 4-way group (13147 → 13163): after it every polynomial of the group holds the
   fields that its own count of blocks accepts. -/
import W4.Lanes

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- n permutations. -/
def itP (T : Nat → Nat) : Nat → Nat → Nat
  | 0 => T
  | n + 1 => keccakF (itP T n)

theorem itP_front (T : Nat → Nat) (n : Nat) : itP (keccakF T) n = keccakF (itP T n) := by
  induction n with
  | zero => rfl
  | succ n ih => show keccakF (itP (keccakF T) n) = _; rw [ih]; rfl

theorem blocksF_snoc (n : Nat) : ∀ T : Nat → Nat,
    blocksF keccakF T (n + 1) = blocksF keccakF T n ++ groupsF (keccakF (itP T n)) 0 7 := by
  induction n with
  | zero => intro T; simp only [blocksF, List.append_nil, List.nil_append]; rfl
  | succ n ih =>
    intro T
    have h := ih (keccakF T)
    rw [itP_front] at h
    show groupsF (keccakF T) 0 7 ++ blocksF keccakF (keccakF T) (n + 1) = (groupsF (keccakF T) 0 7 ++ _) ++ _
    rw [h, List.append_assoc]; rfl

theorem take_take_app (X Y : List Nat) : (X.take 256 ++ Y).take 256 = (X ++ Y).take 256 := by
  by_cases h : X.length ≤ 256
  · rw [List.take_of_length_le h]
  · rw [List.take_append_of_le_length (by rw [List.length_take]; omega), List.take_take, Nat.min_self,
      List.take_append_of_le_length (by omega)]

theorem accOf_succ (T : Nat → Nat) (n : Nat) :
    accOf T (n + 1) = (accOf T n ++ (groupsF (keccakF (itP T n)) 0 7).filter (· < q)).take 256 := by
  unfold accOf
  rw [take_take_app, blocksF_snoc, List.filter_append]

theorem accOf_full (T : Nat → Nat) (n m : Nat) (h : (accOf T n).length = 256) (hm : n ≤ m) : accOf T m = accOf T n := by
  induction m with
  | zero => rw [show n = 0 by omega]
  | succ m ih =>
    by_cases hn : n = m + 1
    · rw [hn]
    · have e := ih (by omega)
      rw [accOf_succ, e, List.take_append_of_le_length (by omega), List.take_of_length_le (by omega)]

theorem accOf_zero (T : Nat → Nat) : accOf T 0 = [] := rfl

/-- One step of the fields of a lane. -/
theorem step_acc (T : Nat → Nat) (t b : Nat) :
    stepA (t + 1) b (accOf T (min t b)) (keccakF (itP T t)) = accOf T (min (t + 1) b) := by
  unfold stepA
  by_cases h : t + 1 ≤ b
  · rw [if_pos h, show min t b = t by omega, show min (t + 1) b = t + 1 by omega, accOf_succ]
  · rw [if_neg h, show min t b = b by omega, show min (t + 1) b = b by omega]

theorem itP_lt (T : Nat → Nat) (hT : ∀ i, T i < 2^64) (n : Nat) : ∀ i, itP T n i < 2^64 := by
  cases n with
  | zero => exact hT
  | succ n => exact fun i => keccakF_lt _ _

/-- The four states in memory. -/
def St4 (mem : Nat → Nat) (B : Nat) (S : Nat → Nat → Nat) : Prop := ∀ i, i < 25 → wordAt mem (B + 32 * i) = stW S i

theorem st4_read (mem : Nat → Nat) (hb : ∀ x, mem x < 256) (B : Nat) (S : Nat → Nat → Nat) (h : St4 mem B S) :
    readMem mem B 800 = x4In S := encW_read mem hb B 25 (stW S) h

theorem x4Ans_length (S : Nat → Nat → Nat) : (x4Ans S).length = 1472 := by unfold x4Ans; rw [encW_length]

theorem x4Ans_st (mem : Nat → Nat) (B : Nat) (S : Nat → Nat → Nat) : St4 (writeMem mem B (x4Ans S)) B S := by
  intro i hi
  unfold x4Ans
  rw [encW_write mem B 46 _ (fun i => by split; exact weave_lt _; exact fieldsW_lt _) i (by omega), if_pos hi]

theorem x4Ans_lane (mem : Nat → Nat) (B : Nat) (S : Nat → Nat → Nat) (k : Nat) (hk : k < 4) (hS : ∀ i, S k i < 2^64) :
    LaneAt (writeMem mem B (x4Ans S)) (B + 800) k (S k) := by
  intro j hj
  unfold x4Ans
  rw [show B + 800 + 32 * j = B + 32 * (25 + j) by omega,
    encW_write mem B 46 _ (fun i => by split; exact weave_lt _; exact fieldsW_lt _) (25 + j) (by omega), if_neg (by omega),
    show 25 + j - 25 = j by omega]
  exact fieldsW_get _ k hk (hS j)

/-- What the 4-way steps leave alone: all but the state and the rate, the polynomials, the first 128 bytes of the
    records, and the slot of the step. -/
def Frame5 (B g : Nat) (dd : Nat → Nat) (mem mem' : Nat → Nat) : Prop :=
  ∀ x, (x < B ∨ B + 1472 ≤ x) → (x < 160 ∨ 192 ≤ x) → (∀ i, i < g → x < dd i ∨ dd i + 1024 ≤ x) →
    (∀ i, i < g → x < recA B i ∨ recA B i + 128 ≤ x) → mem' x = mem x

theorem frame5_trans (B g : Nat) (dd m0 m1 m2 : Nat → Nat) (h1 : Frame5 B g dd m0 m1) (h2 : Frame5 B g dd m1 m2) :
    Frame5 B g dd m0 m2 := fun x a b c d => by rw [h2 x a b c d, h1 x a b c d]

theorem linv_frame (B g t t' : Nat) (b dd : Nat → Nat) (H : Grp4 B g b dd) (A : Nat → List Nat) (m m' : Nat → Nat)
    (I : LInv B g t b dd A m) (hb : ∀ x, m' x < 256) (ht : wordAt m' 160 = t')
    (hf : ∀ x, (x < B ∨ B + 1472 ≤ x) → (x < 160 ∨ 192 ≤ x) → m' x = m x) : LInv B g t' b dd A m' := by
  have hg := H.hg
  have hB := H.hB
  have fw : ∀ a, (a + 32 ≤ B ∨ B + 1472 ≤ a) → (a + 32 ≤ 160 ∨ 192 ≤ a) → wordAt m' a = wordAt m a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ _ (fun j hj => hf _ (by omega) (by omega))
  refine ⟨hb, by rw [fw _ (by omega) (by omega)]; exact I.sg, ht, by rw [fw _ (by omega) (by omega)]; exact I.sB,
    fun i hi => recAt_frame m m' _ _ _ (I.recs i hi) (fun x h1 h2 => hf x (by unfold recA at h1; omega) (by unfold recA at h1; omega)),
    fun i hi => ?_, fun i hi => ?_, I.len⟩
  · have := H.lo i hi
    exact words_frame2 m m' _ _ (I.words i hi) (fun x h1 h2 => hf x (by omega) (by omega))
  · rw [fw _ (by unfold recA; omega) (by unfold recA; omega)]; exact I.cnt i hi

theorem stepLoop (E : Env3) (K : Imms) (C : W4Code E K) (hx : X4Perm E K.k4) (B g mx : Nat) (b dd : Nat → Nat)
    (H : Grp4 B g b dd) (hmx : ∀ i, i < g → b i ≤ mx) (hmx2 : mx < 256) (T : Nat → Nat → Nat)
    (hT : ∀ k i, k < 4 → T k i < 2^64) (r0 : Nat) (R : List Nat) (n : Nat) :
    ∀ (t : Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat), t + 1 + n = mx →
      LInv B g (t + 1) b dd (fun i => accOf (T i) (min t (b i))) mem → wordAt mem 256 = mx →
      St4 mem B (fun k => itP (T k) t) →
      ∃ mem' rds' buf', Run E ⟨13147, r0 :: R, mem, rds⟩ buf ⟨13163, 0 :: r0 :: R, mem', rds'⟩ buf' ∧
        (∃ t', LInv B g t' b dd (fun i => accOf (T i) (b i)) mem') ∧ Frame5 B g dd mem mem' := by
  induction n with
  | zero | succ n ih =>
    intro t mem rds buf hn I hm hSt
    have hB := H.hB
    have hg := H.hg
    have hLt : ∀ n k, k < 4 → ∀ i, itP (T k) n i < 2^64 := fun n k hk => itP_lt _ (fun i => hT k i hk) n
    have s1 := wS E K C r0 mx (t + 1) B R mem rds buf hm I.st I.sB
      (by rw [if_neg (show ¬ mx < t + 1 by omega)]; decide)
    have hc : E.toEnv.call K.k4 (readMem mem B 800) = some (x4Ans fun k => itP (T k) (t + 1)) := by
      rw [st4_read mem I.bytes B _ hSt]; exact hx _ (fun k i hk => hLt t k hk i)
    have s2 := run_call E 13277 13278 rfl E.toEnv.gas K.k4 B 800 B 0x5c0 (r0 :: R) mem rds buf
      (C.byte 13277 0xfa (by decide +kernel)) _ hc
    rw [List.take_of_length_le (by rw [x4Ans_length]; exact Nat.le_refl _), x4Ans_length] at s2
    have s3 := wSRet E K C 1 (r0 :: R) (writeMem mem B (x4Ans fun k => itP (T k) (t + 1))) 1472
      (x4Ans fun k => itP (T k) (t + 1)) (by rw [if_pos rfl, show wand 1 1 = 1 from rfl, if_neg (by decide)])
    have hF := x4Ans_st mem B (fun k => itP (T k) (t + 1))
    have hLn : ∀ i, i < g → LaneAt (writeMem mem B (x4Ans fun k => itP (T k) (t + 1))) (B + 800) i (itP (T i) (t + 1)) :=
      fun i hi => x4Ans_lane mem B (fun k => itP (T k) (t + 1)) i (by omega) (hLt (t + 1) i (by omega))
    have hout : ∀ x, (x < B ∨ B + 1472 ≤ x) → writeMem mem B (x4Ans fun k => itP (T k) (t + 1)) x = mem x := fun x h =>
      Q.wm_out _ _ _ _ (by rw [x4Ans_length]; exact h)
    have hbm : ∀ x, writeMem mem B (x4Ans fun k => itP (T k) (t + 1)) x < 256 :=
      Rec.wm_lt _ _ _ I.bytes (encW_lt _ _)
    generalize writeMem mem B (x4Ans fun k => itP (T k) (t + 1)) = m1 at *
    have hst1 : wordAt m1 160 = t + 1 := by
      rw [Rec.wordAt_congr m1 mem _ (fun j hj => hout _ (by omega))]; exact I.st
    have I1 := linv_frame B g (t + 1) (t + 1) b dd H _ mem m1 I hbm hst1 (fun x h _ => hout x h)
    have eM : mixA 0 (fun i => accOf (T i) (min t (b i)))
        (fun i => stepA (t + 1) (b i) (accOf (T i) (min t (b i))) (itP (T i) (t + 1))) =
          fun i => accOf (T i) (min t (b i)) := by funext i; exact if_neg (Nat.not_lt_zero _)
    obtain ⟨m2, more, r4, I2, F2, hm1, hiff⟩ := laneLoop E K C B g (t + 1) b dd H (fun i => itP (T i) (t + 1))
      (fun i => accOf (T i) (min t (b i))) (r0 :: R) 1472
      (x4Ans fun k => itP (T k) (t + 1)) g 0 0 m1 (by omega) (by decide) (eM ▸ I1) hLn
    have eS : (fun i => stepA (t + 1) (b i) (accOf (T i) (min t (b i))) (itP (T i) (t + 1))) =
        fun i => accOf (T i) (min (t + 1) (b i)) := by funext i; exact step_acc (T i) t (b i)
    rw [eS] at I2
    simp only [step_acc, show ∀ i, itP (T i) (t + 1) = keccakF (itP (T i) t) from fun _ => rfl] at hiff
    have r := run_trans s1 (run_trans s2 (run_trans s3 r4))
    have F : Frame5 B g dd mem m2 := fun x h1 h2 h3 h4 => by rw [F2 x h3 h4, hout x h1]
    have hgg : (if g < g then 1 else 0) = 0 := by rw [if_neg (Nat.lt_irrefl _)]
    by_cases hz : more = 0
    · subst hz
      have s5 := wSStop E K C g 0 g (r0 :: R) m2 1472 (x4Ans fun k => itP (T k) (t + 1)) I2.sg hgg (by decide)
      refine ⟨m2, 1472, _, run_trans r s5, ⟨t + 1, ?_⟩, F⟩
      have hd := (hiff.1 rfl).2
      have e : ∀ i, i < g → accOf (T i) (min (t + 1) (b i)) = accOf (T i) (b i) := fun i hi => by
        by_cases h1 : t + 1 < b i
        · have h2 : ¬ (accOf (T i) (min (t + 1) (b i))).length < 256 := fun h => hd i (Nat.zero_le _) hi ⟨h1, h⟩
          have h3 := accOf_length (T i) (min (t + 1) (b i))
          exact (accOf_full _ _ _ (by omega) (by omega)).symm
        · rw [show min (t + 1) (b i) = b i by omega]
      exact ⟨I2.bytes, I2.sg, I2.st, I2.sB, fun i hi => e i hi ▸ I2.recs i hi, fun i hi => e i hi ▸ I2.words i hi, I2.cnt,
        fun i hi => accOf_length _ _⟩
    · -- another step
      first
      | (exfalso
         apply hz
         rw [hiff]
         exact ⟨trivial, fun i _ hi h => by have := hmx i hi; omega⟩)
      | (have s5 := wSNext E K C g more g (t + 1) (r0 :: R) m2 1472 (x4Ans fun k => itP (T k) (t + 1)) I2.sg I2.st hgg (by rw [if_neg hz])
         unfold wSNext_mem at s5
         rw [wadd_small _ _ (by omega)] at s5
         have hbs := Rec.mstore_lt m2 160 (t + 1 + 1) I2.bytes
         have hst2 : wordAt (mstore m2 160 (t + 1 + 1)) 160 = t + 1 + 1 := Rec.wordAt_mstore _ _ _ (by omega)
         have hso : ∀ x, (x < 160 ∨ 192 ≤ x) → mstore m2 160 (t + 1 + 1) x = m2 x := fun x h =>
           Rec.mstore_out _ _ _ _ (by omega)
         generalize mstore m2 160 (t + 1 + 1) = m3 at *
         have I3 := linv_frame B g (t + 1) (t + 1 + 1) b dd H _ m2 m3 I2 hbs hst2 (fun x _ h => hso x h)
         have F3 : Frame5 B g dd mem m3 := fun x h1 h2 h3 h4 => by rw [hso x h2, F x h1 h2 h3 h4]
         have hm3 : wordAt m3 256 = mx := by
           rw [Rec.wordAt_congr m3 mem _ (fun j hj => F3 _ (by omega) (by omega)
             (fun i hi => by have := H.lo i hi; omega) (fun i hi => by unfold recA; omega))]; exact hm
         have hSt3 : St4 m3 B (fun k => itP (T k) (t + 1)) := fun i hi => by
           rw [Rec.wordAt_congr m3 m1 _ (fun j hj => by
             rw [hso _ (by omega), F2 _ (fun i hi => by have := H.lo i hi; omega) (fun i hi => by unfold recA; omega)])]
           exact hF i hi
         obtain ⟨m4, rd4, bf4, r6, I6, F6⟩ := ih (t + 1) m3 1472 (x4Ans fun k => itP (T k) (t + 1)) (by omega) I3 hm3 hSt3
         exact ⟨m4, rd4, bf4, run_trans r (run_trans s5 r6), I6, frame5_trans _ _ _ _ _ _ F3 F6⟩)

end W4
