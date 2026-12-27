/- SPDX-License-Identifier: MIT
   L6c: the block loop of derive (2742): call the helper on the state, then take the fields of the
   permuted state, by the fast path or group by group, until 256 coefficients or the last block. -/
import L6c.Fast
import MLDSA.KS.Q.GlueBase

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The fields of the blocks squeezed after each of n permutations of T. -/
def blocksF (P : (Nat → Nat) → Nat → Nat) (T : Nat → Nat) : Nat → List Nat
  | 0 => []
  | n + 1 => groupsF (P T) 0 7 ++ blocksF P (P T) n

/-- The stack of the block loop at 2742. -/
def stB (nb st d helper : Nat) (A R : List Nat) : List Nat :=
  nb :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: (st + 128) :: helper ::
    (d + 32 * (A.length / 8)) :: 0x162c :: R

/-- What derive changes: the state, and the words of the polynomial from those of A on. -/
structure PostB (mem mem' : Nat → Nat) (st d : Nat) (A A' : List Nat) : Prop where
  words : Words mem' d A'
  bytes : ∀ x, mem' x < 256
  frame : ∀ x, (x < st ∨ st + 800 ≤ x) → (x < d + 32 * (A.length / 8) ∨ d + 1024 ≤ x) → mem' x = mem x

theorem postB_of_post (mem mem' : Nat → Nat) (st d : Nat) (A A' : List Nat) (h : Post mem mem' d A A') :
    PostB mem mem' st d A A' := ⟨h.words, h.bytes, fun x _ hx => h.frame x hx⟩

theorem words_frame2 (mem mem' : Nat → Nat) (d : Nat) (A : List Nat) (h : Words mem d A)
    (hf : ∀ x, d ≤ x → x < d + 32 * (A.length / 8) → mem' x = mem x) : Words mem' d A := by
  intro w hw
  rw [← h w hw]
  exact Rec.wordAt_congr _ _ _ (fun j hj => hf _ (by omega) (by omega))

theorem room (d k : Nat) (hk : k ≤ 32) (hd : d + 2048 < 2^256) :
    wadd 0x400 (wsub d (d + 32 * k)) = 1024 - 32 * k := by
  unfold wadd wsub W
  rw [Nat.mod_eq_of_lt (show d + 32 * k < 2^256 by omega)]
  by_cases h0 : k = 0
  · subst h0
    rw [show d + 32 * 0 = d by omega, show d + (2^256 - d) = 2^256 by omega, Nat.mod_self, Nat.add_zero,
      Nat.mod_eq_of_lt (by decide)]
  · rw [Nat.mod_eq_of_lt (show d + (2^256 - (d + 32 * k)) < 2^256 by omega),
      show 0x400 + (d + (2^256 - (d + 32 * k))) = (1024 - 32 * k) + 2^256 by omega, Nat.add_mod_right,
      Nat.mod_eq_of_lt (by omega)]

theorem wdec (n : Nat) (h : n + 1 < 2^256) :
    wadd 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff (n + 1) = n := by
  unfold wadd W
  rw [show 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff + (n + 1) = n + 2^256 by
    simp only [Nat.reducePow]; omega, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

theorem take_mono (A X : List Nat) (h : 256 ≤ A.length) : (A ++ X).take 256 = A.take 256 :=
  List.take_append_of_le_length h

theorem postB_trans (m0 m1 m2 : Nat → Nat) (st d : Nat) (A A1 A2 : List Nat) (h1 : PostB m0 m1 st d A A1)
    (h2 : PostB m1 m2 st d A1 A2) (hl : A.length ≤ A1.length) : PostB m0 m2 st d A A2 :=
  ⟨h2.words, h2.bytes, fun x hx hx' => by
    rw [h2.frame x hx (by
      rcases hx' with hx' | hx'
      · left; have : A.length / 8 ≤ A1.length / 8 := Nat.div_le_div_right hl; omega
      · right; exact hx'), h1.frame x hx hx']⟩

/-- One block: the call of the helper, then the fields of the permuted state. -/
theorem oneBlock (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (st d helper : Nat) (R : List Nat) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call helper (encState S) = some (encState (P S)))
    (hlanes : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (hst : st + 800 ≤ d) (hd : d + 2048 < 2^256) (nb : Nat)
    (T : Nat → Nat) (A : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hT : ∀ i, T i < 2^64) (hA : A.length < 256) (hW : Words mem d A) (hb : ∀ x, mem x < 256) (hSt : StAt mem st T) :
    ((A ++ (groupsF (P T) 0 7).filter (· < q)).length < 256 → ∃ mem1 buf1,
      Run E ⟨2742, stB nb st d helper A R, mem, rds⟩ buf
        ⟨2786, stG (st + 672) (st + 672) nb st d (st + 128) helper (A ++ (groupsF (P T) 0 7).filter (· < q)) R,
          mem1, 800⟩ buf1 ∧
      PostB mem mem1 st d A (A ++ (groupsF (P T) 0 7).filter (· < q)) ∧ StAt mem1 st (P T)) ∧
    (256 ≤ (A ++ (groupsF (P T) 0 7).filter (· < q)).length → ∃ mem1 buf1,
      Run E ⟨2742, stB nb st d helper A R, mem, rds⟩ buf ⟨5676, (d + 1024) :: R, mem1, 800⟩ buf1 ∧
      PostB mem mem1 st d A ((A ++ (groupsF (P T) 0 7).filter (· < q)).take 256)) := by
  -- the call
  have s1 := dCall E v44 v65 v87 h44 h65 h87 C nb st d (32 * (A.length % 8)) (d + 1024) (packN 32 (pend A))
    (st + 128) helper ((d + 32 * (A.length / 8)) :: 0x162c :: R) mem rds buf
  have hc : E.toEnv.call helper (readMem mem st 800) = some (encState (P T)) := by
    rw [stAt_read mem hb st T hSt]; exact hperm T hT
  have s2 := run_call E 2751 2752 rfl E.toEnv.gas helper st 800 st 800
    (nb :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: (st + 128) :: helper ::
      (d + 32 * (A.length / 8)) :: 0x162c :: R) mem rds buf (C.byte 2751 0xfa (by decide +kernel)) _ hc
  rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length] at s2
  have s12 := run_trans s1 s2
  generalize hm1 : writeMem mem st (encState (P T)) = mem1 at s12
  have hPT := hlanes T hT
  have hSt1 : StAt mem1 st (P T) := by
    rw [← hm1]; exact stAt_write mem st (P T) (fun i => Nat.lt_trans (hPT i) (by decide))
  have hb1 : ∀ x, mem1 x < 256 := by rw [← hm1]; exact Rec.wm_lt mem st _ hb (encState_lt _)
  have hout : ∀ x, (x < st ∨ st + 800 ≤ x) → mem1 x = mem x := fun x hx => by
    rw [← hm1]; exact Q.wm_out mem st _ x (by rw [encState_length]; omega)
  have hW1 : Words mem1 d A := words_frame2 mem mem1 d A hW (fun x hx _ => hout x (by omega))
  have P0 : PostB mem mem1 st d A A := ⟨hW1, hb1, fun x hx _ => hout x hx⟩
  have hb2762 : (if (wand (if 800 = 800 then 1 else 0) 1) = 0 then 1 else 0) = 0 := by
    rw [if_pos rfl, show wand 1 1 = 1 from rfl, if_neg (by decide)]
  have hroom := room d (A.length / 8) (by omega) hd
  have hS : stG st (st + 672) nb st d (st + 128) helper A R = st :: wadd st 672 :: nb :: st :: d ::
      32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: (st + 128) :: helper ::
      (d + 32 * (A.length / 8)) :: 0x162c :: R := by
    unfold stG; rw [wadd_small _ _ (by omega)]
  -- after the call: the group loop from group 0
  have slow : ∀ (m : Nat → Nat) (b1 : List Nat), Run E ⟨2742, stB nb st d helper A R, mem, rds⟩ buf
      ⟨2786, stG st (st + 672) nb st d (st + 128) helper A R, m, 800⟩ b1 → PostB mem m st d A A → Words m d A →
      (∀ x, m x < 256) → StAt m st (P T) →
      ((A ++ (groupsF (P T) 0 7).filter (· < q)).length < 256 → ∃ mem1 buf1,
        Run E ⟨2742, stB nb st d helper A R, mem, rds⟩ buf
          ⟨2786, stG (st + 672) (st + 672) nb st d (st + 128) helper (A ++ (groupsF (P T) 0 7).filter (· < q)) R,
            mem1, 800⟩ buf1 ∧
        PostB mem mem1 st d A (A ++ (groupsF (P T) 0 7).filter (· < q)) ∧ StAt mem1 st (P T)) ∧
      (256 ≤ (A ++ (groupsF (P T) 0 7).filter (· < q)).length → ∃ mem1 buf1,
        Run E ⟨2742, stB nb st d helper A R, mem, rds⟩ buf ⟨5676, (d + 1024) :: R, mem1, 800⟩ buf1 ∧
        PostB mem mem1 st d A ((A ++ (groupsF (P T) 0 7).filter (· < q)).take 256)) := by
    intro m b1 r0 Q0 hWm hbm hStm
    obtain ⟨g1, g2⟩ := groupLoop E v44 v65 v87 h44 h65 h87 C nb st d (st + 128) helper R 800 b1 (P T) hPT hst hd 7 0 A m
      rfl hA hWm hbm hStm
    refine ⟨fun h => ?_, fun h => ?_⟩
    · obtain ⟨m2, r2, Q2⟩ := g1 h
      exact ⟨m2, b1, run_trans r0 r2, postB_trans _ _ _ st d A A _ Q0 (postB_of_post _ _ st d _ _ Q2) (Nat.le_refl _),
        stAt_frame _ _ st _ hStm (fun x _ hx => Q2.frame x (by omega))⟩
    · obtain ⟨m2, r2, Q2⟩ := g2 h
      exact ⟨m2, b1, run_trans r0 r2, postB_trans _ _ _ st d A A _ Q0 (postB_of_post _ _ st d _ _ Q2) (Nat.le_refl _)⟩
  by_cases hfast : A.length % 8 = 0 ∧ A.length / 8 < 25
  · have s3 := dPostFast E v44 v65 v87 h44 h65 h87 C 1 nb st d (32 * (A.length % 8)) (d + 1024) (packN 32 (pend A))
      (st + 128) helper (d + 32 * (A.length / 8)) (0x162c :: R) mem1 800 (encState (P T)) hb2762
      (by rw [hroom, if_pos (by omega), if_pos (by omega)]; decide)
    rw [← hS] at s3
    have r0 := run_trans s12 s3
    obtain ⟨f1, f2⟩ := fastPath E v44 v65 v87 h44 h65 h87 C nb st d helper R 800 (encState (P T)) (P T) hPT hst hd A mem1
      hfast.1 hfast.2 hW1 hb1 hSt1
    by_cases hall : ∀ k, k < 7 → ∀ t, t < 8 → cf (grp (P T) k) t < q
    · obtain ⟨m2, r2, Q2⟩ := f1 hall
      have hl : (A ++ (groupsF (P T) 0 7).filter (· < q)).length < 256 := by
        rw [groupsF_filter_all _ 0 7 (fun k hk t ht => by rw [Nat.zero_add]; exact hall k hk t ht),
          List.length_append, groupsF_length]; omega
      refine ⟨fun _ => ⟨m2, _, run_trans r0 r2, postB_trans _ _ _ st d A A _ P0 (postB_of_post _ _ st d _ _ Q2)
        (Nat.le_refl _), stAt_frame _ _ st _ hSt1 (fun x _ hx => Q2.frame x (by omega))⟩, fun h => absurd h (by omega)⟩
    · obtain ⟨m2, r2, Q2⟩ := f2 hall
      exact slow m2 _ (run_trans r0 r2) (postB_trans _ _ _ st d A A _ P0 (postB_of_post _ _ st d _ _ Q2) (Nat.le_refl _))
        Q2.words Q2.bytes (stAt_frame _ _ st _ hSt1 (fun x _ hx => Q2.frame x (by omega)))
  · have s3 := dPostSlow E v44 v65 v87 h44 h65 h87 C 1 nb st d (32 * (A.length % 8)) (d + 1024) (packN 32 (pend A))
      (st + 128) helper (d + 32 * (A.length / 8)) (0x162c :: R) mem1 800 (encState (P T)) hb2762
      (by
        rw [hroom]
        by_cases h0 : A.length % 8 = 0
        · rw [if_neg (by omega), if_pos (by omega)]; rfl
        · rw [if_neg (show ¬(32 * (A.length % 8) = 0) by omega)]
          split <;> rfl)
    rw [← hS] at s3
    exact slow mem1 _ (run_trans s12 s3) P0 hW1 hb1 hSt1

/-- The block loop, for nb ≥ 1 blocks to go, from the state T before the permutation. -/
theorem blockLoop (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (st d helper : Nat) (R : List Nat) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call helper (encState S) = some (encState (P S)))
    (hlanes : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (hst : st + 800 ≤ d) (hd : d + 2048 < 2^256) (nb : Nat) :
    ∀ (T : Nat → Nat) (A : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
      nb + 1 < 2^256 → (∀ i, T i < 2^64) → A.length < 256 → Words mem d A → (∀ x, mem x < 256) → StAt mem st T →
      ∃ mem' rds' buf',
        Run E ⟨2742, stB (nb + 1) st d helper A R, mem, rds⟩ buf
          ⟨5676, (d + 32 * (((A ++ (blocksF P T (nb + 1)).filter (· < q)).take 256).length / 8)) :: R, mem', rds'⟩ buf' ∧
        PostB mem mem' st d A ((A ++ (blocksF P T (nb + 1)).filter (· < q)).take 256) := by
  have hsplit : ∀ (T : Nat → Nat) (n : Nat) (A : List Nat), A ++ (blocksF P T (n + 1)).filter (· < q) =
      (A ++ (groupsF (P T) 0 7).filter (· < q)) ++ (blocksF P (P T) n).filter (· < q) := by
    intro T n A; simp only [blocksF, List.filter_append, List.append_assoc]
  have hfull : ∀ (A1 X : List Nat), 256 ≤ A1.length → d + 32 * (((A1 ++ X).take 256).length / 8) = d + 1024 := by
    intro A1 X h; rw [List.length_take, List.length_append, Nat.min_eq_left (by omega)]
  have hpe : (if st + 672 < st + 672 then 1 else 0) = 0 := by rw [if_neg (Nat.lt_irrefl _)]
  induction nb with
  | zero =>
    intro T A mem rds buf _ hT hA hW hb hSt
    obtain ⟨o1, o2⟩ := oneBlock E v44 v65 v87 h44 h65 h87 C st d helper R P hperm hlanes hst hd 1 T A mem rds buf
      hT hA hW hb hSt
    rw [hsplit T 0 A]
    by_cases h1 : (A ++ (groupsF (P T) 0 7).filter (· < q)).length < 256
    · obtain ⟨m1, b1, r1, Q1, _⟩ := o1 h1
      have s := dLastBlock E v44 v65 v87 h44 h65 h87 C (st + 672) (st + 672) 1 st d
        (32 * ((A ++ (groupsF (P T) 0 7).filter (· < q)).length % 8)) (d + 1024)
        (packN 32 (pend (A ++ (groupsF (P T) 0 7).filter (· < q)))) (st + 128) helper
        (d + 32 * ((A ++ (groupsF (P T) 0 7).filter (· < q)).length / 8)) R m1 800 b1 hpe
        (by rw [wdec 0 (by decide), if_pos rfl]; decide)
      simp only [blocksF, List.filter_nil, List.append_nil]
      rw [List.take_of_length_le (by omega)]
      exact ⟨m1, 800, b1, run_trans r1 s, Q1⟩
    · obtain ⟨m1, b1, r1, Q1⟩ := o2 (by omega)
      rw [hfull _ _ (by omega), take_mono _ _ (by omega)]
      exact ⟨m1, 800, b1, r1, Q1⟩
  | succ nb ih =>
    intro T A mem rds buf hnb hT hA hW hb hSt
    obtain ⟨o1, o2⟩ := oneBlock E v44 v65 v87 h44 h65 h87 C st d helper R P hperm hlanes hst hd (nb + 2) T A mem rds buf
      hT hA hW hb hSt
    rw [hsplit T (nb + 1) A]
    by_cases h1 : (A ++ (groupsF (P T) 0 7).filter (· < q)).length < 256
    · obtain ⟨m1, b1, r1, Q1, hSt1⟩ := o1 h1
      have s := dNextBlock E v44 v65 v87 h44 h65 h87 C (st + 672) (st + 672) (nb + 2) st d
        (32 * ((A ++ (groupsF (P T) 0 7).filter (· < q)).length % 8)) (d + 1024)
        (packN 32 (pend (A ++ (groupsF (P T) 0 7).filter (· < q)))) (st + 128) helper
        ((d + 32 * ((A ++ (groupsF (P T) 0 7).filter (· < q)).length / 8)) :: 0x162c :: R) m1 800 b1 hpe
        (by rw [wdec (nb + 1) (by omega), if_neg (by omega)])
      rw [wdec (nb + 1) (by omega)] at s
      obtain ⟨m2, rd2, b2, r2, Q2⟩ := ih (P T) _ m1 800 b1 (by omega) (hlanes T hT) h1 Q1.words Q1.bytes hSt1
      exact ⟨m2, rd2, b2, run_trans r1 (run_trans s r2), postB_trans _ _ _ st d A _ _ Q1 Q2 (by simp)⟩
    · obtain ⟨m1, b1, r1, Q1⟩ := o2 (by omega)
      rw [hfull _ _ (by omega), take_mono _ _ (by omega)]
      exact ⟨m1, 800, b1, r1, Q1⟩

/-- The state after the copy of the template and lane 4. -/
def lane4St (Ttpl : Nat → Nat) (l4 : Nat) : Nat → Nat := fun i => if i = 4 then l4 else Ttpl i

theorem entry_state (mem : Nat → Nat) (hb : ∀ x, mem x < 256) (st tpl l4 : Nat) (Ttpl : Nat → Nat)
    (hT : StAt mem tpl Ttpl) (hTl : ∀ i, Ttpl i < 2^64) (hl4 : l4 < 2^64) :
    StAt (mstore (writeMem mem st (readMem mem tpl 800)) (st + 128) l4) st (lane4St Ttpl l4) := by
  rw [stAt_read mem hb tpl Ttpl hT]
  have h1 := stAt_write mem st Ttpl (fun i => Nat.lt_trans (hTl i) (by decide))
  intro i hi
  unfold lane4St
  by_cases h4 : i = 4
  · subst h4
    rw [if_pos rfl, show st + 32 * 4 = st + 128 by omega]
    exact Rec.wordAt_mstore _ _ _ (Nat.lt_trans hl4 (by decide))
  · rw [if_neg h4, ← h1 i hi]
    exact Rec.wordAt_congr _ _ _ (fun j hj => Rec.mstore_out _ _ _ _ (by
      rcases Nat.lt_or_gt_of_ne h4 with h | h
      · left; have : i ≤ 3 := by omega
        omega
      · right; omega))

/-- **derive** (2714 → 5676): the polynomial words of the first 256 coefficients that the b blocks of
    the sponge accept, the state being the template with lane 4 set, and the pointer after the full words. -/
theorem deriveRun (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (st tpl helper l4 d b : Nat) (R : List Nat) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call helper (encState S) = some (encState (P S)))
    (hlanes : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (Ttpl : Nat → Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hb : ∀ x, mem x < 256) (hT : StAt mem tpl Ttpl) (hTl : ∀ i, Ttpl i < 2^64) (hl4 : l4 < 2^64)
    (hst : st + 800 ≤ d) (hd : d + 2048 < 2^256) (hb1 : 1 ≤ b) (hb2 : b < 2^256) :
    ∃ mem' rds' buf',
      Run E ⟨2714, st :: tpl :: helper :: l4 :: d :: b :: 0x162c :: R, mem, rds⟩ buf
        ⟨5676, (d + 32 * ((((blocksF P (lane4St Ttpl l4) b).filter (· < q)).take 256).length / 8)) :: R, mem', rds'⟩
          buf' ∧
      Words mem' d (((blocksF P (lane4St Ttpl l4) b).filter (· < q)).take 256) ∧ (∀ x, mem' x < 256) ∧
      (∀ x, (x < st ∨ st + 800 ≤ x) → (x < d ∨ d + 1024 ≤ x) → mem' x = mem x) := by
  have s := dEntry E v44 v65 v87 h44 h65 h87 C st tpl helper l4 d b (0x162c :: R) mem rds buf
  unfold dEntry_mem at s
  rw [wadd_small st 128 (by omega), wadd_small d 0x400 (by omega)] at s
  have hSt := entry_state mem hb st tpl l4 Ttpl hT hTl hl4
  generalize hm1 : mstore (writeMem mem st (readMem mem tpl 800)) (st + 128) l4 = m1 at s hSt
  have hb1' : ∀ x, m1 x < 256 := by
    rw [← hm1]
    exact Rec.mstore_lt _ _ _ (Rec.wm_lt _ _ _ hb (fun v hv => by
      rw [stAt_read mem hb tpl Ttpl hT] at hv; exact encState_lt _ v hv))
  have hout : ∀ x, (x < st ∨ st + 800 ≤ x) → m1 x = mem x := fun x hx => by
    rw [← hm1, Rec.mstore_out _ _ _ _ (by omega), Q.wm_out _ _ _ _ (by
      unfold readMem; rw [List.length_map, List.length_range]; omega)]
  have hl4' : ∀ i, lane4St Ttpl l4 i < 2^64 := fun i => by unfold lane4St; split; exact hl4; exact hTl i
  obtain ⟨m2, rd2, b2, r2, Q2⟩ := blockLoop E v44 v65 v87 h44 h65 h87 C st d helper R P hperm hlanes hst hd (b - 1)
    (lane4St Ttpl l4) [] m1 rds buf (by omega) hl4' (by decide) (words_nil m1 d) hb1' hSt
  rw [show b - 1 + 1 = b by omega, List.nil_append] at r2 Q2
  refine ⟨m2, rd2, b2, run_trans s r2, Q2.words, Q2.bytes, fun x hx hx' => ?_⟩
  rw [Q2.frame x hx (by simpa using hx'), hout x hx]

end L6c
