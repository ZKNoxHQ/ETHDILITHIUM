/- SPDX-License-Identifier: MIT
   W4: a group taken one polynomial at a time (13439), when it has one or two polynomials or when there is no 4-way
   helper; and the loop over the groups (12968 → 7887). -/
import W4.GroupX4

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (weave weave_lt X4Perm)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The first q polynomials of the group, one at a time. -/
theorem singleLoop (E : Env3) (K : Imms) (C : W4Code E K) (P : Par) (H : ParOK P E.toEnv.cd) (mt m0 mem : Nat → Nat)
    (f0 f g mx : Nat) (fs : Nat → Nat) (helper n : Nat) (S : List Nat)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call helper (encState T) = some (encState (keccakF T)))
    (G : GInv P E.toEnv.cd mt f0 m0) (I : CInv P E.toEnv.cd f0 f g mx fs mem)
    (h01 : ∀ x, ((192 ≤ x ∧ x < 224) ∨ P.B + 2528 ≤ x) → mem x = m0 x) (N : Nat) :
    ∀ (u : Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat), u + N = g → (∀ x, m x < 256) → FrameG P u fs mem m →
      (∀ x, x < P.B + 2528 → m x = mem x) → (∀ i, i < u → Words m (P.dst (fs i)) (P.acc E.toEnv.cd (fs i))) →
      (∀ i, i < u → m (P.B + 2528 + fs i) = (P.acc E.toEnv.cd (fs i)).length / 8) →
      ∃ mem' rds' buf', Run E ⟨13439, u :: (P.B + 2720) :: stGr P helper n f S, m, rds⟩ buf
          ⟨12968, stGr P helper n f S, mem', rds'⟩ buf' ∧
        (∀ x, mem' x < 256) ∧ FrameG P g fs mem mem' ∧
        (∀ i, i < g → Words mem' (P.dst (fs i)) (P.acc E.toEnv.cd (fs i))) ∧
        (∀ i, i < g → mem' (P.B + 2528 + fs i) = (P.acc E.toEnv.cd (fs i)).length / 8) := by
  have hB0 := H.B0
  have hB1 := H.B1
  have hn := H.nA
  have hg := I.hg
  induction N with
  | zero =>
    intro u m rds buf hu hb F Fl W L
    have hug : u = g := by omega
    subst hug
    refine ⟨m, rds, buf, wQ1Out E K C u (P.B + 2720) u (stGr P helper n f S) m rds buf ?_ (by rw [if_neg (Nat.lt_irrefl _)]),
      hb, F, W, L⟩
    rw [Rec.wordAt_congr m mem _ (fun j hj => Fl _ (by omega))]; exact I.sg
  | succ N ih =>
    intro u m rds buf hu hb F Fl W L
    have hug : u < g := by omega
    have hR := I.rng u hug
    have hfl : fs u < P.nA := by have := I.hf; omega
    have hd := par_div P _ H (fs u) hfl
    have hw : ∀ a, a + 32 ≤ P.B + 2528 → wordAt m a = wordAt mem a := fun a ha =>
      Rec.wordAt_congr _ _ _ (fun j hj => Fl _ (by omega))
    have er : wadd P.B (wshl 8 u) = P.B + 256 * u := by rw [wshl8 u (by omega), wadd_small _ _ (by omega)]
    have a4 : wadd (wadd P.B (wshl 8 u)) 0x660 = recA P.B u + 128 := by rw [er, wadd_small _ _ (by omega)]; unfold recA; omega
    have a5 : wadd (wadd P.B (wshl 8 u)) 0x680 = recA P.B u + 160 := by rw [er, wadd_small _ _ (by omega)]; unfold recA; omega
    have a6 : wadd (wadd P.B (wshl 8 u)) 0x6a0 = recA P.B u + 192 := by rw [er, wadd_small _ _ (by omega)]; unfold recA; omega
    have hsB : wordAt m 320 = P.B := by rw [hw _ (by omega)]; exact I.sB
    have hcnt := H.cnt (fs u) hfl hR.2.2
    have hcl : P.cnt E.toEnv.cd (fs u) < 256 := UInt8.toNat_lt _
    have hdst : P.B + 4512 ≤ P.dst (fs u) ∧ P.dst (fs u) + 2048 < 2^65 := by unfold Par.dst; omega
    have s1 := wQ1 E K C u (P.B + 2720) helper (P.nA + 7) P.l g P.B (P.k :: P.w :: n :: (P.cs + rk P.mb f) :: S) m rds buf
      (by rw [hw _ (by omega)]; exact I.sg) hsB (by rw [if_pos hug]; decide)
    rw [a4, a5, a6, hw _ (by unfold recA; omega), hw _ (by unfold recA; omega), hw _ (by unfold recA; omega), I.rf u hug,
      I.rb u hug, I.rd u hug, lane4_eq _ _ H.l0 hd.1 hd.2, wadd_small P.B 0xdc0 (by omega)] at s1
    have hT : StAt m (P.B + 3520) P.T := by
      refine stAt_frame m0 m _ _ G.tpl (fun x h1 h2 => ?_)
      rw [F x (by omega) (fun i hi => by have := (I.rng i (by omega)).2.1; have := I.hf; omega)
        (fun i hi => by unfold Par.dst; omega), h01 x (by omega)]
    obtain ⟨m1, rd1, b1, r1, W1, B1, F1⟩ := deriveRun E K C (P.B + 2720) (P.B + 3520) helper (lane4 (fs u) P.l)
      (P.dst (fs u)) (P.cnt E.toEnv.cd (fs u))
      (P.dst (fs u) :: 0x9e0 :: fs u :: u :: 1 :: (P.B + 2720) :: stGr P helper n f S) keccakF hperm
      (fun T _ i => keccakF_lt T i) P.T m rds buf hb hT H.T (lane4_lt _ _ hd.1 hd.2) (by omega) (by omega) (by omega)
      (by omega)
    have hAcc : ((blocksF keccakF (lane4St P.T (lane4 (fs u) P.l)) (P.cnt E.toEnv.cd (fs u))).filter (· < q)).take 256 =
        P.acc E.toEnv.cd (fs u) := rfl
    rw [hAcc] at r1 W1
    have hAl : (P.acc E.toEnv.cd (fs u)).length ≤ 256 := accOf_length _ _
    have s2 := wQ1Fill E K C (P.dst (fs u) + 32 * ((P.acc E.toEnv.cd (fs u)).length / 8)) (P.dst (fs u)) 0x9e0 (fs u) u 1 P.B
      ((P.B + 2720) :: stGr P helper n f S) m1 rd1 b1
      (by rw [Rec.wordAt_congr m1 m _ (fun j hj => F1 _ (by omega) (by omega))]; exact hsB)
    unfold wQ1Fill_mem at s2
    rw [wadd_small P.B _ (by omega), wadd_small _ 0x9e0 (by omega), wadd_small u 1 (by omega),
      fill_val _ _ (by omega) (by omega), show P.B + fs u + 0x9e0 = P.B + 2528 + fs u by omega] at s2
    have hfu : fs u < 56 := by omega
    have sep : ∀ i, i < u → fs i < fs u := fun i hi => I.mono i u hi hug
    obtain ⟨m2, rd2, b2, r2, X1, X2, X3, X4⟩ := ih (u + 1)
      (writeMem m1 (P.B + 2528 + fs u) [(P.acc E.toEnv.cd (fs u)).length / 8]) rd1 b1 (by omega) (fun x => by
        rw [byte_write]; split
        · omega
        · exact B1 x) (fun x hx h1 h2 => by
        rw [byte_write, if_neg (h1 u (by omega)), F1 x (by omega) (h2 u (by omega))]
        exact F x hx (fun i hi => h1 i (by omega)) (fun i hi => h2 i (by omega))) (fun x hx => by
        rw [byte_write, if_neg (by omega), F1 x (by omega) (by omega)]; exact Fl x hx) (fun i hi => by
        by_cases h : i = u
        · subst h
          exact words_frame2 m1 _ _ _ W1 (fun x h1 h2 => by rw [byte_write, if_neg (by omega)])
        · have hs := sep i (by omega)
          have hl : (P.acc E.toEnv.cd (fs i)).length ≤ 256 := accOf_length _ _
          exact words_frame2 m _ _ _ (W i (by omega)) (fun x h1 h2 => by
            rw [byte_write, if_neg (by unfold Par.dst at h1; omega)]
            exact F1 x (by unfold Par.dst at h1; omega) (by unfold Par.dst at h1 h2 ⊢; omega))) (fun i hi => by
        rw [byte_write]
        by_cases h : i = u
        · subst h; rw [if_pos rfl]
        · have hs := sep i (by omega)
          rw [if_neg (by omega), F1 _ (by omega) (by omega)]
          exact L i (by omega))
    exact ⟨m2, rd2, b2, run_trans s1 (run_trans r1 (run_trans s2 r2)), X1, X2, X3, X4⟩

/-- A group on the single path (12992 → 12968). -/
theorem groupSingle (E : Env3) (K : Imms) (C : W4Code E K) (P : Par) (H : ParOK P E.toEnv.cd) (mt m0 mem : Nat → Nat)
    (f0 f g mx : Nat) (fs : Nat → Nat) (helper n : Nat) (S : List Nat)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call helper (encState T) = some (encState (keccakF T)))
    (rds : Nat) (buf : List Nat) (G : GInv P E.toEnv.cd mt f0 m0) (I : CInv P E.toEnv.cd f0 f g mx fs mem)
    (h01 : ∀ x, ((192 ≤ x ∧ x < 224) ∨ P.B + 2528 ≤ x) → mem x = m0 x) (hex : f = P.nA ∨ g = 4) (hg0 : 0 < g) (hs : g < 3 ∨ K.k4 = 0) :
    ∃ mem' rds' buf', Run E ⟨12992, stCo P helper n f g fs S, mem, rds⟩ buf ⟨12968, stGr P helper n f S, mem', rds'⟩ buf' ∧
      GInv P E.toEnv.cd mt f mem' := by
  have hB1 := H.B1
  have h1 : wand (if f < wmul P.k P.l then 1 else 0) (if g < 4 then 1 else 0) = 0 := by
    rw [nA_wmul P _ H]
    rcases hex with h | h
    · rw [if_neg (show ¬ f < P.nA by omega)]; split <;> rfl
    · rw [if_neg (show ¬ g < 4 by omega)]; split <;> rfl
  have s1 := wG1 E K C (w4At P g fs) helper (P.nA + 7) P.l P.k g f P.B (P.w :: n :: (P.cs + rk P.mb f) :: S) mem rds buf
    I.sg I.sf I.sB h1 (by rw [if_neg (by omega)])
    (by
      have : wor (if g < 3 then 1 else 0) (if K.k4 = 0 then 1 else 0) = 1 := by
        rcases hs with h | h
        · rw [if_pos h]; split <;> rfl
        · rw [if_pos h]; split <;> rfl
      rw [this, if_pos rfl]; decide)
  rw [wadd_small 0xaa0 P.B (by omega), Nat.add_comm 0xaa0] at s1
  obtain ⟨m2, rd2, b2, r2, X1, X2, X3, X4⟩ := singleLoop E K C P H mt m0 mem f0 f g mx fs helper n S hperm G I h01 g 0 mem
    rds buf (by omega) I.bytes (fun _ _ _ _ => rfl) (fun _ _ => rfl) (fun i hi => absurd hi (Nat.not_lt_zero _))
    (fun i hi => absurd hi (Nat.not_lt_zero _))
  exact ⟨m2, rd2, b2, run_trans s1 r2, ginv_group P _ H mt m0 mem m2 f0 f g mx fs G I h01 X1 X2 X3 X4⟩

/-- **All the groups** (12968 → 7887). With a zero address in `keccak4x` nothing is asked of the 4-way helper. -/
theorem groups (E : Env3) (K : Imms) (C : W4Code E K) (hx : K.k4 ≠ 0 → X4Perm E K.k4)
    (hcz : ∀ i, E.toEnv.cd (E.cdsize + i) = 0) (P : Par) (H : ParOK P E.toEnv.cd) (mt : Nat → Nat) (helper n a b : Nat)
    (S : List Nat)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call helper (encState T) = some (encState (keccakF T))) (N : Nat) :
    ∀ (f0 : Nat) (m0 : Nat → Nat) (rds : Nat) (buf : List Nat), P.nA - f0 ≤ N → f0 ≤ P.nA → GInv P E.toEnv.cd mt f0 m0 →
      ∃ mem' rds' buf', Run E ⟨12968, stGr P helper n f0 (a :: b :: S), m0, rds⟩ buf
          ⟨7887, P.l :: (P.nA + 7) :: P.pk :: P.k :: 0 :: P.w :: n :: (P.cs + rk P.mb P.nA) :: a :: b :: S, mem', rds'⟩ buf' ∧
        GInv P E.toEnv.cd mt P.nA mem' := by
  have hB0 := H.B0
  have hn := H.nA
  induction N with
  | zero =>
    intro f0 m0 rds buf h0 hle G
    have hf : f0 = P.nA := by omega
    subst hf
    exact ⟨m0, rds, buf, wGOut E K C helper (P.nA + 7) P.l P.k P.nA P.pk _ m0 rds buf G.sf G.spk
      (by rw [nA_wmul P _ H, if_neg (Nat.lt_irrefl _)]; decide), G⟩
  | succ N ih =>
    intro f0 m0 rds buf h0 hle G
    by_cases hf : f0 = P.nA
    · subst hf
      exact ⟨m0, rds, buf, wGOut E K C helper (P.nA + 7) P.l P.k P.nA P.pk _ m0 rds buf G.sf G.spk
        (by rw [nA_wmul P _ H, if_neg (Nat.lt_irrefl _)]; decide), G⟩
    have s1 := wGIn E K C helper (P.nA + 7) P.l P.k f0 (P.w :: n :: (P.cs + rk P.mb f0) :: a :: b :: S) m0 rds buf G.sf
      (by rw [nA_wmul P _ H, if_pos (show f0 < P.nA by omega)]; decide)
    unfold wGIn_mem at s1
    have hw : ∀ c, 160 ≤ c → (c + 32 ≤ 256 ∨ 288 ≤ c) → wordAt (mstore (mstore m0 128 0) 256 0) c = wordAt m0 c := fun c h1 h2 => by
      rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega)]
    have I0 : CInv P E.toEnv.cd f0 f0 0 0 (fun _ => 0) (mstore (mstore m0 128 0) 256 0) :=
      ⟨Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ G.bytes),
        by rw [wordAt_mstore_ne _ _ _ _ (by omega)]; exact Rec.wordAt_mstore _ _ _ (by decide),
        by rw [hw _ (by omega) (by omega)]; exact G.spk, Rec.wordAt_mstore _ _ _ (by decide),
        by rw [hw _ (by omega) (by omega)]; exact G.sf, by rw [hw _ (by omega) (by omega)]; exact G.sB, by omega,
        ⟨Nat.le_refl _, hle⟩, by decide, fun i hi => absurd hi (Nat.not_lt_zero _), fun i hi => absurd hi (Nat.not_lt_zero _),
        fun i hi => absurd hi (Nat.not_lt_zero _), fun i hi => absurd hi (Nat.not_lt_zero _),
        fun i hi => absurd hi (Nat.not_lt_zero _), fun i j _ hj => absurd hj (Nat.not_lt_zero _),
        fun i hi => absurd hi (Nat.not_lt_zero _), fun i h1 h2 => by omega⟩
    have hw0 : w4At P 0 (fun _ => 0) = 0 := by
      rw [z_weave]; unfold w4At; congr 1
    have h01 : ∀ x, ((192 ≤ x ∧ x < 224) ∨ P.B + 2528 ≤ x) → mstore (mstore m0 128 0) 256 0 x = m0 x := fun x hx => by
      rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
    generalize mstore (mstore m0 128 0) 256 0 = m1 at *
    obtain ⟨f, g, mx, fs, m2, r2, I2, hex, hle2, h12⟩ := collectLoop E K C P H f0 helper n a b S rds buf (P.nA - f0) f0 0 0
      _ m1 (by omega) I0
    have r12 : Run E ⟨12968, stGr P helper n f0 (a :: b :: S), m0, rds⟩ buf
        ⟨12992, stCo P helper n f g fs (a :: b :: S), m2, rds⟩ buf := by
      refine run_trans ?_ r2
      unfold stCo
      rw [hw0]; exact s1
    have h02 : ∀ x, ((192 ≤ x ∧ x < 224) ∨ P.B + 2528 ≤ x) → m2 x = m0 x := fun x hx => by rw [h12 x hx, h01 x hx]
    by_cases hg0 : g = 0
    · -- no derived polynomial left
      subst hg0
      have hfn : f = P.nA := by omega
      have G2 : GInv P E.toEnv.cd mt f m2 := ginv_group P _ H mt m0 m2 m2 f0 f 0 mx fs G I2 h02 I2.bytes (fun _ _ _ _ => rfl)
        (fun i hi => absurd hi (Nat.not_lt_zero _)) (fun i hi => absurd hi (Nat.not_lt_zero _))
      subst hfn
      have s := wGNone E K C (w4At P 0 fs) helper (P.nA + 7) P.l P.k 0 P.nA P.pk
        (P.w :: n :: (P.cs + rk P.mb P.nA) :: a :: b :: S) m2 rds buf I2.sg I2.sf I2.spk
        (by rw [nA_wmul P _ H, if_neg (Nat.lt_irrefl _)]; rfl) (by decide)
      exact ⟨m2, rds, buf, run_trans r12 s, G2⟩
    · -- a group
      have hgr : ∃ mem' rds' buf', Run E ⟨12992, stCo P helper n f g fs (a :: b :: S), m2, rds⟩ buf
          ⟨12968, stGr P helper n f (a :: b :: S), mem', rds'⟩ buf' ∧ GInv P E.toEnv.cd mt f mem' := by
        by_cases h4 : 3 ≤ g ∧ K.k4 ≠ 0
        · exact groupX4 E K C h4.2 (hx h4.2) hcz P H mt m0 m2 f0 f g mx fs helper n _ rds buf G I2 h02 hex h4.1
        · refine groupSingle E K C P H mt m0 m2 f0 f g mx fs helper n _ hperm rds buf G I2 h02 hex (by omega) ?_
          by_cases h : g < 3
          · exact Or.inl h
          · exact Or.inr (Classical.byContradiction fun hk => h4 ⟨by omega, hk⟩)
      obtain ⟨m3, rd3, b3, r3, G3⟩ := hgr
      have hlt : f0 < f := by
        have h := I2.rng 0 (by omega)
        omega
      obtain ⟨m4, rd4, b4, r4, G4⟩ := ih f m3 rd3 b3 (by omega) I2.hf.2 G3
      exact ⟨m4, rd4, b4, run_trans r12 (run_trans r3 r4), G4⟩

end W4
