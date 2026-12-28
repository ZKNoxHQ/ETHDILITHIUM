/- SPDX-License-Identifier: MIT
   W4: a group of three or four polynomials on the 4-way helper: the four states, the steps, the fill counts
   (12992 → 13147 → 13163 → 12968). -/
import W4.Group

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (weave weave_lt X4Perm stW)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The states of the four lanes of a group. A lane without a polynomial has lane 4 equal to 0. -/
def T4 (P : Par) (g : Nat) (fs : Nat → Nat) (k : Nat) : Nat → Nat :=
  lane4St P.T (if k < g then lane4 (fs k) P.l else 0)

/-- The memory in front of the first step. -/
def preMem (z : List Nat) (mem : Nat → Nat) (B w4 : Nat) : Nat → Nat :=
  mstore (mstore (mstore (writeMem (writeMem mem B z) B (readMem (writeMem mem B z) (B + 2592) 128)) (B + 128) w4) (B + 640)
    0xf000000000000000000000000000000000000000000000000000000000000000) 160 1

theorem preMem_out (z : List Nat) (hz : z.length = 800) (mem : Nat → Nat) (B w4 x : Nat) (h : x < B ∨ B + 800 ≤ x)
    (h1 : x < 160 ∨ 192 ≤ x) : preMem z mem B w4 x = mem x := by
  unfold preMem
  rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Q.wm_out _ _ _ _ (by rw [Q.rm_length]; omega), Q.wm_out _ _ _ _ (by rw [hz]; exact h)]

theorem preMem_lt (z : List Nat) (hz : ∀ v ∈ z, v < 256) (mem : Nat → Nat) (B w4 : Nat) (hb : ∀ x, mem x < 256) :
    ∀ x, preMem z mem B w4 x < 256 := by
  have h1 := Rec.wm_lt mem B z hb hz
  unfold preMem
  refine Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.wm_lt _ _ _ h1 (fun v hv => ?_))))
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
  exact h1 _

theorem f0_weave : 0xf000000000000000000000000000000000000000000000000000000000000000 = weave (fun _ => 2^63) := by
  decide +kernel

theorem z_weave : 0 = weave (fun _ => 0) := by decide +kernel

theorem wordAt_move (M M' : Nat → Nat) (a a' : Nat) (h : ∀ j, j < 32 → M (a + j) = M' (a' + j)) :
    wordAt M a = wordAt M' a' := by
  have e : wordAt M' a' = wordAt (fun x => M' (x - a + a')) a := by
    unfold wordAt; congr 1; funext acc i
    show acc * 256 + M' (a' + i) = acc * 256 + M' (a + i - a + a')
    rw [show a + i - a + a' = a' + i by omega]
  rw [e]
  exact Rec.wordAt_congr _ _ _ (fun j hj => by
    rw [h j hj]; show _ = M' (a + j - a + a'); rw [show a + j - a + a' = a' + j by omega])

theorem wordAt_zero (M : Nat → Nat) (a : Nat) (h : ∀ j, j < 32 → M (a + j) = 0) : wordAt M a = 0 := by
  rw [wordAt_move M (fun _ => 0) a 0 h]
  decide +kernel

theorem preMem_st (P : Par) (cd : Nat → UInt8) (H : ParOK P cd) (g : Nat) (fs : Nat → Nat) (z : List Nat)
    (hzl : z.length = 800) (hz : ∀ j, z.getD j 0 = 0) (mem : Nat → Nat)
    (hrho : ∀ i, i < 4 → wordAt mem (P.B + 2592 + 32 * i) = weave (fun _ => P.T i)) :
    St4 (preMem z mem P.B (w4At P g fs)) P.B (T4 P g fs) := by
  have hB0 := H.B0
  intro i hi
  unfold preMem
  rw [wordAt_mstore_ne _ _ _ _ (by omega)]
  have hin : ∀ (x : Nat), P.B ≤ x → x < P.B + 800 → writeMem mem P.B z x = 0 := fun x h1 h2 => by
    rw [Q.wm_in _ _ _ _ h1 (by rw [hzl]; exact h2)]; exact hz _
  by_cases h20 : i = 20
  · subst h20
    rw [show P.B + 32 * 20 = P.B + 640 by omega, Rec.wordAt_mstore _ _ _ (by decide +kernel), f0_weave]
    unfold X4.stW; congr 1; funext k
    unfold T4 lane4St; rw [if_neg (by decide), H.T4 20 (by decide), if_pos rfl]
  rw [wordAt_mstore_ne _ _ _ _ (by omega)]
  by_cases h4 : i = 4
  · subst h4
    rw [show P.B + 32 * 4 = P.B + 128 by omega, Rec.wordAt_mstore _ _ _ (show w4At P g fs < 2^256 from weave_lt _)]
    rfl
  rw [wordAt_mstore_ne _ _ _ _ (by omega)]
  have e : (fun k => T4 P g fs k i) = fun _ => P.T i := by
    funext k; unfold T4 lane4St; rw [if_neg h4]
  unfold X4.stW
  rw [e]
  by_cases h3 : i < 4
  · rw [← hrho i h3]
    apply wordAt_move
    intro j hj
    rw [Q.wm_in _ _ _ _ (by omega) (by rw [Q.rm_length]; omega), Q.rm_getD _ _ _ _ (by omega),
      Q.wm_out _ _ _ _ (by rw [hzl]; omega)]
    congr 1 <;> omega
  · rw [H.T4 i (by omega), if_neg h20, ← z_weave]
    apply wordAt_zero
    intro j hj
    rw [Q.wm_out _ _ _ _ (by rw [Q.rm_length]; omega)]
    exact hin _ (by omega) (by omega)

/-- The loop that writes the fill counts of a group (13163). -/
theorem fillLoop (E : Env3) (K : Imms) (C : W4Code E K) (B g : Nat) (fs d len : Nat → Nat) (hB : 352 ≤ B) (hB1 : B < 2^64)
    (hg : g ≤ 4) (R : List Nat) (rds : Nat) (buf : List Nat) (m2 : Nat → Nat) (h128 : wordAt m2 128 = g)
    (h320 : wordAt m2 320 = B) (hd : ∀ i, i < g → d i + 2048 < 2^256) (hfs : ∀ i, i < g → fs i < 56)
    (hinj : ∀ i j, i < j → j < g → fs i < fs j) (hlen : ∀ i, i < g → len i ≤ 32)
    (rf : ∀ i, i < g → wordAt m2 (recA B i + 128) = fs i) (re : ∀ i, i < g → wordAt m2 (recA B i) = d i + 32 * len i)
    (rd : ∀ i, i < g → wordAt m2 (recA B i + 192) = d i) (hb : ∀ x, m2 x < 256) (n : Nat) :
    ∀ (q : Nat) (mem : Nat → Nat), q + n = g → (∀ x, mem x < 256) → (∀ x, (∀ i, i < q → x ≠ B + 2528 + fs i) → mem x = m2 x) →
      (∀ i, i < q → mem (B + 2528 + fs i) = len i) →
      ∃ mem', Run E ⟨13163, q :: R, mem, rds⟩ buf ⟨12968, R, mem', rds⟩ buf ∧ (∀ x, mem' x < 256) ∧
        (∀ x, (∀ i, i < g → x ≠ B + 2528 + fs i) → mem' x = m2 x) ∧ (∀ i, i < g → mem' (B + 2528 + fs i) = len i) := by
  have hw : ∀ (q : Nat) (mem : Nat → Nat), (∀ x, (∀ i, i < q → x ≠ B + 2528 + fs i) → mem x = m2 x) → ∀ a, a + 32 ≤ B + 2528 →
      wordAt mem a = wordAt m2 a := fun q mem h a ha => Rec.wordAt_congr _ _ _ (fun j hj => h _ (fun i _ => by omega))
  induction n with
  | zero =>
    intro q mem hq hbm h1 h2
    have hqg : q = g := by omega
    subst hqg
    exact ⟨mem, wFOut E K C q q R mem rds buf (by rw [hw q mem h1 _ (by omega)]; exact h128) (by rw [if_neg (Nat.lt_irrefl _)]),
      hbm, h1, h2⟩
  | succ n ih =>
    intro q mem hq hbm h1 h2
    have hq' : q < g := by omega
    have er : wadd B (wshl 8 q) = B + 256 * q := by rw [wshl8 q (by omega), wadd_small _ _ (by omega)]
    have a0 : wadd (wadd B (wshl 8 q)) 0x5e0 = recA B q := by rw [er, wadd_small _ _ (by omega)]; unfold recA; omega
    have a4 : wadd (wadd B (wshl 8 q)) 0x660 = recA B q + 128 := by rw [er, wadd_small _ _ (by omega)]; unfold recA; omega
    have a6 : wadd (wadd B (wshl 8 q)) 0x6a0 = recA B q + 192 := by rw [er, wadd_small _ _ (by omega)]; unfold recA; omega
    have hfq := hfs q hq'
    have s := wF E K C q g B R mem rds buf (by rw [hw q mem h1 _ (by omega)]; exact h128)
      (by rw [hw q mem h1 _ (by omega)]; exact h320) (by rw [if_pos hq']; decide)
    unfold wF_mem at s
    rw [a0, a4, a6, hw q mem h1 _ (by unfold recA; omega), hw q mem h1 _ (by unfold recA; omega),
      hw q mem h1 _ (by unfold recA; omega), rf q hq', re q hq', rd q hq', wadd_small B _ (by omega),
      wadd_small _ 0x9e0 (by omega), fill_val _ _ (by have := hd q hq'; omega) (hlen q hq'), wadd_small q 1 (by omega),
      show B + fs q + 0x9e0 = B + 2528 + fs q by omega] at s
    obtain ⟨m', r, b1, b2, b3⟩ := ih (q + 1) (writeMem mem (B + 2528 + fs q) [len q]) (by omega)
      (fun x => by
        rw [byte_write]; split
        · have := hlen q hq'; omega
        · exact hbm x)
      (fun x hx => by
        rw [byte_write, if_neg (hx q (by omega))]; exact h1 x (fun i hi => hx i (by omega)))
      (fun i hi => by
        rw [byte_write]
        by_cases h : i = q
        · subst h; rw [if_pos rfl]
        · have := hinj i q (by omega) hq'
          rw [if_neg (by omega)]; exact h2 i (by omega))
    exact ⟨m', run_trans s r, b1, b2, b3⟩

/-- **A group on the 4-way helper** (12992 → 12968). -/
theorem groupX4 (E : Env3) (K : Imms) (C : W4Code E K) (hk0 : K.k4 ≠ 0) (hx : X4Perm E K.k4)
    (hcz : ∀ i, E.toEnv.cd (E.cdsize + i) = 0) (P : Par)
    (H : ParOK P E.toEnv.cd) (mt m0 mem : Nat → Nat) (f0 f g mx : Nat) (fs : Nat → Nat) (helper n : Nat) (S : List Nat)
    (rds : Nat) (buf : List Nat) (G : GInv P E.toEnv.cd mt f0 m0) (I : CInv P E.toEnv.cd f0 f g mx fs mem)
    (h01 : ∀ x, ((192 ≤ x ∧ x < 224) ∨ P.B + 2528 ≤ x) → mem x = m0 x) (hex : f = P.nA ∨ g = 4) (hg3 : 3 ≤ g) :
    ∃ mem' rds' buf', Run E ⟨12992, stCo P helper n f g fs S, mem, rds⟩ buf ⟨12968, stGr P helper n f S, mem', rds'⟩ buf' ∧
      GInv P E.toEnv.cd mt f mem' := by
  have hB0 := H.B0
  have hB1 := H.B1
  have hn := H.nA
  have hf := I.hf
  have hg := I.hg
  have h1 : wand (if f < wmul P.k P.l then 1 else 0) (if g < 4 then 1 else 0) = 0 := by
    rw [nA_wmul P _ H]
    rcases hex with h | h
    · rw [if_neg (show ¬ f < P.nA by omega)]; split <;> rfl
    · rw [if_neg (show ¬ g < 4 by omega)]; split <;> rfl
  have s1 := wG4 E K C (w4At P g fs) helper (P.nA + 7) P.l P.k g f P.B (P.w :: n :: (P.cs + rk P.mb f) :: S) mem rds buf
    I.sg I.sf I.sB (by omega) (by hdisj) h1 (by rw [if_neg (by omega)])
    (by rw [if_neg (show ¬ g < 3 by omega), if_neg hk0]; decide)
  unfold wG4_mem at s1
  rw [wadd_small P.B 0xa20 (by omega), wadd_small P.B 128 (by omega), wadd_small P.B 640 (by omega)] at s1
  have hzl : ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).length = 800 := by simp
  have hz0 : ∀ v ∈ ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), v = 0 := fun v hv => by
    obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
    rw [hcz i]; rfl
  generalize ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = z at s1 hzl hz0
  have hzg : ∀ j, z.getD j 0 = 0 := fun j => by
    rw [List.getD_eq_getElem?_getD]
    cases h : z[j]? with
    | none => rfl
    | some v => exact hz0 v (List.mem_of_getElem? h)
  change Run E _ buf ⟨13147, stGr P helper n f S, preMem z mem P.B (w4At P g fs), rds⟩ buf at s1
  have hrho : ∀ i, i < 4 → wordAt mem (P.B + 2592 + 32 * i) = weave (fun _ => P.T i) := fun i hi => by
    rw [Rec.wordAt_congr mem m0 _ (fun j hj => h01 _ (by omega))]; exact G.rho i hi
  have hSt := preMem_st P _ H g fs z hzl hzg mem hrho
  have hbp := preMem_lt z (fun v hv => by rw [hz0 v hv]; decide) mem P.B (w4At P g fs) I.bytes
  have hpo := preMem_out z hzl mem P.B (w4At P g fs)
  have h160 : wordAt (preMem z mem P.B (w4At P g fs)) 160 = 1 := by unfold preMem; exact Rec.wordAt_mstore _ _ _ (by decide)
  generalize preMem z mem P.B (w4At P g fs) = m1 at *
  have pw : ∀ a, (a + 32 ≤ P.B ∨ P.B + 800 ≤ a) → (a + 32 ≤ 160 ∨ 192 ≤ a) → wordAt m1 a = wordAt mem a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ _ (fun j hj => hpo _ (by omega) (by omega))
  have hfs : ∀ i, i < g → fs i < P.nA := fun i hi => by have := (I.rng i hi).2.1; omega
  have hdd : ∀ i, i < g → P.B + 4512 ≤ P.dst (fs i) ∧ P.dst (fs i) + 2048 < 2^65 := fun i hi => by
    have := hfs i hi; unfold Par.dst; omega
  have HG : Grp4 P.B g (fun i => P.cnt E.toEnv.cd (fs i)) (fun i => P.dst (fs i)) :=
    ⟨hg, hB0, fun i hi => by have := hdd i hi; omega, fun i hi => by have := hdd i hi; omega, fun i j hi hj hij => by
      rcases Nat.lt_or_gt_of_ne hij with h | h
      · have := I.mono i j h hj; unfold Par.dst; omega
      · have := I.mono j i h hi; unfold Par.dst; omega⟩
  have hTl : ∀ k i, k < 4 → T4 P g fs k i < 2^64 := fun k i _ => by
    unfold T4 lane4St
    split
    · split
      · rename_i hkg
        have hd := par_div P _ H (fs k) (hfs k hkg)
        exact lane4_lt _ _ hd.1 hd.2
      · decide
    · exact H.T i
  have L0 : LInv P.B g (0 + 1) (fun i => P.cnt E.toEnv.cd (fs i)) (fun i => P.dst (fs i))
      (fun i => accOf (T4 P g fs i) (min 0 (P.cnt E.toEnv.cd (fs i)))) m1 := by
    have e : ∀ i, accOf (T4 P g fs i) (min 0 (P.cnt E.toEnv.cd (fs i))) = [] := fun i => by rw [Nat.zero_min]; rfl
    refine ⟨hbp, by rw [pw _ (by omega) (by omega)]; exact I.sg, h160, by rw [pw _ (by omega) (by omega)]; exact I.sB,
      fun i hi => ?_, fun i hi => ?_, fun i hi => ?_, fun i hi => ?_⟩
    · rw [e]; exact recAt_frame _ _ _ _ _ (I.recs i hi) (fun x hx _ => hpo x (by unfold recA at hx; omega) (by unfold recA at hx; omega))
    · rw [e]; exact words_nil _ _
    · rw [pw _ (by unfold recA; omega) (by unfold recA; omega)]; exact I.rb i hi
    · rw [e]; exact Nat.zero_le _
  have hmx1 : 1 ≤ mx := by
    have h := I.cmx 0 (by omega)
    have h' := H.cnt (fs 0) (hfs 0 (by omega)) (I.rng 0 (by omega)).2.2
    omega
  obtain ⟨m2, rd2, bf2, r2, ⟨t', I2⟩, F2⟩ := stepLoop E K C hx P.B g mx _ _ HG I.cmx I.hmx (T4 P g fs) hTl helper
    ((P.nA + 7) :: P.l :: P.k :: P.w :: n :: (P.cs + rk P.mb f) :: S) (mx - 1) 0 m1 rds buf (by omega) L0
    (by rw [pw _ (by omega) (by omega)]; exact I.smx) hSt
  have hacc : ∀ i, i < g → accOf (T4 P g fs i) (P.cnt E.toEnv.cd (fs i)) = P.acc E.toEnv.cd (fs i) := fun i hi => by
    unfold T4 Par.acc Par.st; rw [if_pos hi]
  have fw2 : ∀ i o, i < g → 128 ≤ o → o + 32 ≤ 256 → wordAt m2 (recA P.B i + o) = wordAt mem (recA P.B i + o) := by
    intro i o hi h1 h2
    rw [Rec.wordAt_congr m2 m1 _ (fun j hj => F2 _ (by unfold recA; omega) (by unfold recA; omega)
      (fun u hu => Or.inl (by have := hdd u hu; show _ < P.dst (fs u); unfold recA; omega)) (fun u hu => by unfold recA; omega)),
      pw _ (by unfold recA; omega) (by unfold recA; omega)]
  obtain ⟨m3, r3, b1, b2, b3⟩ := fillLoop E K C P.B g fs (fun i => P.dst (fs i)) (fun i => (P.acc E.toEnv.cd (fs i)).length / 8)
    hB0 hB1 hg (stGr P helper n f S) rd2 bf2 m2 I2.sg I2.sB (fun i hi => by have := hdd i hi; show P.dst (fs i) + 2048 < _; omega)
    (fun i hi => by have := hfs i hi; omega) I.mono (fun i _ => by
      have : (P.acc E.toEnv.cd (fs i)).length ≤ 256 := accOf_length _ _
      show (P.acc E.toEnv.cd (fs i)).length / 8 ≤ 32; omega)
    (fun i hi => by rw [fw2 i 128 hi (by decide) (by decide)]; exact I.rf i hi)
    (fun i hi => by have := (I2.recs i hi).dst; rw [hacc i hi] at this; exact this)
    (fun i hi => by rw [fw2 i 192 hi (by decide) (by decide)]; exact I.rd i hi) I2.bytes g 0 m2 (by omega) I2.bytes
    (fun _ _ => rfl) (fun i hi => absurd hi (Nat.not_lt_zero _))
  refine ⟨m3, rd2, bf2, run_trans s1 (run_trans r2 r3), ?_⟩
  refine ginv_group P _ H mt m0 mem m3 f0 f g mx fs G I h01 b1 ?_ ?_ b3
  · intro x hx h1 h2
    rw [b2 x h1, F2 x (by omega) (by omega) h2 (fun i hi => by unfold recA; omega), hpo x (by omega) (by omega)]
  · intro i hi
    have hw := I2.words i hi
    rw [hacc i hi] at hw
    have := hdd i hi
    exact words_frame2 m2 m3 _ _ hw (fun x h1 _ => b2 x (fun j hj => by have := hfs j hj; omega))

end W4
