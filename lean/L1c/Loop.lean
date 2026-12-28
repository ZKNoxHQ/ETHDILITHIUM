/- SPDX-License-Identifier: MIT
   L1c: a run of the challenge stage of DFQ65X2 whose SampleInBall never ends does not end either.

   The KS soundness (`dfq65x2_verify_sound_n`) is stated at a fixed tape of n + 1 blocks; it says nothing
   when the sampler does not end within these blocks. This file analyses the refill loop of the host
   (`_refillBall`, Host/RfRun.lean) backwards: when the fold `fy` over the rest of the current block and
   k more blocks of the sponge of P never reaches the index 256, for every k, the loop never leaves its
   head 23756. The run of the EVM is deterministic (`runN4`) and a halted state does not move, so a
   run that reaches a halted state in K steps and passes through a state x reaches it from x in at most
   K steps (`reach4_det`); each turn of the loop takes at least one step (the cursor moves), so by
   induction on K the loop has no halted state in reach.

   NoHalt: no halted state is reachable from a state, whatever the memory size.
   reach4_det, div_of_run: determinism.
   rf_loop_div: the loop over the blocks, when the draws never complete.
   rf_run_div: the same from the entry of the refill at 22409.
   stage_div: the same from the challenge stage at 22241, when SampleInBall of the base model on the tape
   `tapeN H P n` fails for every n. -/
import MLDSA.KS.Host.Full

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (RecCode sgnOf)
open MLDSA.Ball (Signed Packed Result noble insertN insertE insert_eq lane)

/-! Determinism. -/

/-- No halted state is reachable from `a` with the return data `buf`, whatever the memory size. -/
def NoHalt (E : Env3) (a : St) (buf : List Nat) : Prop :=
  ∀ (m : Nat) (r : Res) (m' : Nat) (b' : List Nat), Halted r → ¬Reach4 E ((.run a, m), buf) ((r, m'), b')

/-- A run that reaches a halted state reaches it from every state it passes through. -/
theorem reach4_det (E : Env3) (x y : (Res × Nat) × List Nat) (r : Res) (m' : Nat) (b' : List Nat)
    (h1 : Reach4 E x y) (h2 : Reach4 E x ((r, m'), b')) (hr : Halted r) : Reach4 E y ((r, m'), b') := by
  obtain ⟨j, hj⟩ := h1
  obtain ⟨K, hK⟩ := h2
  by_cases hle : j ≤ K
  · refine ⟨K - j, ?_⟩
    rw [← hj, ← runN4_add, Nat.add_sub_cancel' hle]
    exact hK
  · have e : runN4 E j x = ((r, m'), b') := by
      rw [show j = K + (j - K) by omega, runN4_add, hK, runN4_halted E _ r m' b' hr]
    rw [← hj, e]
    exact reach4_refl _ _

theorem div_of_run {E : Env3} {a b : St} {ba bb : List Nat} (h1 : Run E a ba b bb) (h2 : NoHalt E b bb) : NoHalt E a ba := by
  intro m r m' b' hr h
  obtain ⟨m1, r1⟩ := h1 m
  exact h2 m1 r m' b' hr (reach4_det E _ _ r m' b' r1 h hr)

/-- The stack of a running state. -/
def stackOf4 : (Res × Nat) × List Nat → List Nat
  | ((.run s, _), _) => s.stack
  | _ => []

/-! The fold and the sampler. -/

/-- A fold that reaches the index 256 is a sampler of the base model that succeeds. -/
theorem noble_of_fy : ∀ (xs : List Nat) (n i s : Nat) (p : Signed) (e : Packed), i + n = 256 →
    (xs.foldl fy (i, s, e)).1 = 256 → ∃ r, noble n i s p xs = some r := by
  intro xs
  induction xs with
  | nil =>
    intro n i s p e hin h
    cases n with
    | zero => exact ⟨_, rfl⟩
    | succ n =>
      have : i = 256 := h
      omega
  | cons x xs ih =>
    intro n i s p e hin h
    cases n with
    | zero => exact ⟨_, rfl⟩
    | succ n =>
      have hi : i ≠ 256 := by omega
      rw [List.foldl_cons] at h
      show ∃ r, (if x ≤ i then noble n (i + 1) (s / 2) (insertN i x s p) xs else noble (n + 1) i s p xs) = some r
      by_cases hx : x ≤ i
      · rw [if_pos hx]
        rw [fy_acc i s e x hi hx] at h
        exact ih n (i + 1) (s / 2) _ _ (by omega) h
      · rw [if_neg hx]
        rw [fy_rej i s e x hi hx] at h
        exact ih (n + 1) i s p e hin h

/-- The challenge of the base model from a tape on which the fold reaches the index 256. -/
theorem sample_of_fy (sg : Nat) (T : List Nat) (hT : ∀ v ∈ T, v < 256) (e : Packed)
    (h : (T.foldl fy (207, sg, e)).1 = 256) : ∃ c, sampleNoble .l65 sg T = some c := by
  obtain ⟨r, hr⟩ := noble_of_fy T 49 207 sg Ball.zero e rfl h
  unfold sampleNoble Ball.runN
  rw [Rec.map_mod T hT]
  show ∃ c, (noble 49 207 sg Ball.zero T).map _ = some c
  rw [hr]
  exact ⟨_, rfl⟩

/-! The loop over the blocks. -/

set_option maxHeartbeats 1000000 in
/-- The loop on the candidates, from its head 23756 with the cursor `pos` inside the current block: when
    the fold over the rest of the block and k more blocks of the sponge of P stays below the index 256
    for every k, no halted state is reachable in K steps, for every K. -/
theorem rf_loop_div (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (st poly b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat)
    (hd : poly + 2080 ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32) :
    ∀ (K pos i sr : Nat) (e : Packed) (S : Nat → Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (m : Nat),
      poly - 168 ≤ pos → pos < poly - 32 → i < 256 → (∀ x, M x < 256) → PolyAt M (poly + 32) e → ScrAt M →
      StAt M st S → (∀ k, S k < 2^64) →
      (∀ k, ((readMem M pos (poly - 32 - pos) ++ blocks P k S).foldl fy (i, sr / 8, e)).1 ≠ 256) →
      ∀ (r : Res) (m' : Nat) (b' : List Nat), Halted r →
        runN4 E K ((.run ⟨23756, pos :: (poly - 32) :: i :: 0x579e :: hp :: sr :: st :: poly :: (poly - 168) :: b1 ::
          b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩, m), buf) ≠ ((r, m'), b') := by
  intro K
  induction K using Nat.strongRecOn with
  | _ K ih =>
  intro pos i sr e S M rds buf m h1 h2 hi hM hP hSc hSt hS hnv r m' b' hr hK
  obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_inner E impl helper hash fw C (poly - 32) 0x579e hp st
    poly (poly - 168) b1 b2 b3 b4 b5 b6 T rds buf (by omega) (by omega) (poly - 32 - pos) pos i sr e M (by omega) hi
    hM hP hSc
  have hle := fy_le (readMem M pos (poly - 32 - pos)) i (sr / 8) e (by omega)
  have hnv' := hnv
  generalize hF : (readMem M pos (poly - 32 - pos)).foldl fy (i, sr / 8, e) = F at r1 g3 g4 hle
  obtain ⟨i1, s1, e1⟩ := F
  have hdone : i1 ≠ 256 := by
    have := hnv 0
    rw [show blocks P 0 S = [] from rfl, List.append_nil, hF] at this
    exact this
  have hi1 : i1 < 256 := by
    have : i1 ≤ 256 := hle
    omega
  have hSt1 : StAt M1 st S := stAt_frame M M1 st S hSt (fun x a1 a2 => g7 x (Or.inr (by omega)))
  obtain ⟨M2, r2, t1, t2, t3, t4, t5⟩ := rf_squeeze E impl helper hash fw C P hp hperm hPl pos' i1 0x579e sr' st poly
    b1 b2 b3 b4 b5 b6 T M1 rds buf S g6 hSt1 hS g1 hdone hd hpl hst
  have p2 : PolyAt M2 (poly + 32) e1 :=
    poly_frame M1 M2 (poly + 32) e1 g4 (fun x a1 a2 => t5 x (by omega) (Or.inr (by omega)) (Or.inl (by omega)))
  have hnv2 : ∀ k, ((readMem M2 (poly - 168) (poly - 32 - (poly - 168)) ++ blocks P k (P S)).foldl fy
      (i1, sr' / 8, e1)).1 ≠ 256 := by
    intro k
    rw [show poly - 32 - (poly - 168) = 136 by omega, t4, show sr' / 8 = s1 from g3]
    have := hnv' (k + 1)
    rw [List.foldl_append, hF] at this
    exact this
  -- the two runs, with their numbers of steps
  obtain ⟨m1, j1, hj1⟩ := r1 m
  obtain ⟨m2, j2, hj2⟩ := r2 m1
  have hj1p : j1 ≠ 0 := by
    intro h0
    subst h0
    have := congrArg stackOf4 hj1
    simp only [stackOf4, runN4] at this
    have := (List.cons.inj this).1
    omega
  by_cases hlt : K < j1 + j2
  · -- the halted state comes first: then the state after the turn is halted, which it is not
    have e : runN4 E (j1 + j2) ((.run ⟨23756, pos :: (poly - 32) :: i :: 0x579e :: hp :: sr :: st :: poly :: (poly - 168) ::
        b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩, m), buf) = ((r, m'), b') := by
      rw [show j1 + j2 = K + (j1 + j2 - K) by omega, runN4_add, hK, runN4_halted E _ r m' b' hr]
    rw [runN4_add, hj1, hj2] at e
    have := congrArg (fun x => x.1.1) e
    simp only at this
    rw [← this] at hr
    exact hr
  · have e : runN4 E (K - (j1 + j2)) ((.run ⟨23756, (poly - 168) :: (poly - 32) :: i1 :: 0x579e :: hp :: sr' :: st ::
        poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M2, 800⟩, m2), encState (P S)) = ((r, m'), b') := by
      rw [← hj2, ← runN4_add, ← hj1, ← runN4_add, show j1 + (j2 + (K - (j1 + j2))) = K by omega]
      exact hK
    exact ih (K - (j1 + j2)) (by omega) (poly - 168) i1 sr' e1 (P S) M2 800 (encState (P S)) m2 (Nat.le_refl _)
      (by omega) hi1 t2 p2 t3 t1 (hPl S hS) hnv2 r m' b' hr e

/-- The same as a `NoHalt`. -/
theorem rf_loop_div' (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (st poly b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat)
    (hd : poly + 2080 ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32)
    (pos i sr : Nat) (e : Packed) (S : Nat → Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h1 : poly - 168 ≤ pos) (h2 : pos < poly - 32) (hi : i < 256) (hM : ∀ x, M x < 256) (hP : PolyAt M (poly + 32) e)
    (hSc : ScrAt M) (hSt : StAt M st S) (hS : ∀ k, S k < 2^64)
    (hnv : ∀ k, ((readMem M pos (poly - 32 - pos) ++ blocks P k S).foldl fy (i, sr / 8, e)).1 ≠ 256) :
    NoHalt E ⟨23756, pos :: (poly - 32) :: i :: 0x579e :: hp :: sr :: st :: poly :: (poly - 168) :: b1 ::
          b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩ buf := by
  intro m r m' b' hr ⟨K, hK⟩
  exact rf_loop_div E impl helper hash fw C P hp hperm hPl st poly b1 b2 b3 b4 b5 b6 T hd hpl hst K pos i sr e S M rds
    buf m h1 h2 hi hM hP hSc hSt hS hnv r m' b' hr hK

/-! The whole refill. -/

/-- The refill of the challenge from its entry at 22409, when the sampler of the base model fails on the
    candidates of `out` followed by k blocks of the sponge of P on c̃, for every k: no halted state is in
    reach. -/
theorem rf_run_div (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (a0 fwv slot sz sigoff fp : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : ∀ x, M x < 256) (hs1 : 96 ≤ slot) (hfp : wordAt M 64 = fp) (hf1 : slot + 4096 ≤ fp) (hf2 : fp < 2^32)
    (hlen : wordAt M slot = 48) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M (slot + 32) 48) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256)
    (hnv : ∀ k c, sampleNoble .l65 (Rec.sgnOf out) (out.drop 8 ++ blocks P k (absorb P (readMem M (slot + 32) 48))) ≠
      some c) :
    NoHalt E ⟨22409, a0 :: fwv :: slot :: sz :: sigoff :: hp :: R, M, rds⟩ buf := by
  obtain ⟨M1, r1, hSt, hSl, hb1, hrate, hzero, hfr1⟩ := rf_absorb E impl helper hash fw C P hp hperm hPl cdz a0 fwv slot
    sz sigoff fp R M rds buf hM hs1 hfp hf1 hf2 hlen out hout hol hob
  generalize hS : absorb P (readMem M (slot + 32) 48) = S at hSt hSl hnv
  -- the sign register
  have r2 := rev_d E impl helper hash fw C (wordAt M1 (slot + 1824)) (0x7fffffffffffffff8 :: 207 :: 0x579e :: hp ::
    (slot + 1856) :: fp :: (slot + 2016) :: (slot + 1848) :: sz :: fwv :: slot :: sz :: sigoff :: hp :: R) M1 136 out
  have r3 := pRf2 E impl helper hash fw C (swar (wordAt M1 (slot + 1824))) 207 0x579e hp (slot + 1856) fp (slot + 2016)
    (slot + 1848) sz fwv slot sz sigoff hp R M1 136 out
  have esr : wand (wshl 3 (swar (wordAt M1 (slot + 1824)))) 0x7fffffffffffffff8 = 8 * Rec.sgnOf out := by
    rw [sr_val, ← Nat.and_two_pow_sub_one_eq_mod]
    have := (swar_lanes M1 hb1 (slot + 1824)).2.2.2
    rw [show (2^64 - 1 : Nat) = 0xffffffffffffffff from rfl]
    rw [← wand]
    rw [this]
    show 8 * le64 M1 (slot + 1824 + 24) = 8 * Rec.sgn8 (fun a => out.getD a 0)
    rw [← le64_sgn, le64_congr M1 (fun a => out.getD a 0) (slot + 1824 + 24) 0 (fun t ht => by
      rw [show slot + 1824 + 24 + t = slot + 1848 + t by omega, hrate t (by omega), Nat.zero_add])]
  rw [esr] at r3
  have r4 := pOuter E impl helper hash fw C (slot + 1856) 207 0x579e hp (8 * Rec.sgnOf out) fp (slot + 2016)
    (slot + 1848) sz fwv slot sz sigoff hp R M1 136 out
  rw [sub32 (slot + 2016) (by omega) (by omega)] at r4
  generalize hM2 : mstore M1 0 0x100000000007fe00000000000000000000000000000000000 = M2 at r4
  have f2 : ∀ x, 32 ≤ x → M2 x = M1 x := fun x hx => by rw [← hM2]; exact Rec.mstore_out _ _ _ _ (Or.inr (by omega))
  have b2 : ∀ x, M2 x < 256 := by rw [← hM2]; exact Rec.mstore_lt _ _ _ hb1
  have p2 : PolyAt M2 (slot + 2016 + 32) (fun _ => 0) := by
    intro k hk
    apply (Hint.wordN_zero_iff 8 _ _).mpr
    intro t ht
    rw [f2 _ (by omega), show slot + 2016 + 32 + 8 * k + t = slot + 2048 + (8 * k + t) by omega, hzero _ (by omega)]
  have s2 : ScrAt M2 := by rw [← hM2]; exact scr_mstore M1
  have t2 : StAt M2 fp S := stAt_frame M1 M2 fp S hSt (fun x a1 a2 => f2 x (by omega))
  have erd : readMem M2 (slot + 1856) (slot + 2016 - 32 - (slot + 1856)) = out.drop 8 := by
    rw [show slot + 2016 - 32 - (slot + 1856) = 128 by omega]
    apply rm_of_getD _ _ _ _ (by rw [List.length_drop, hol])
    intro t ht
    rw [f2 _ (by omega), show slot + 1856 + t = slot + 1848 + (8 + t) by omega, hrate _ (by omega), getD_drop']
  have hnv2 : ∀ k, ((readMem M2 (slot + 1856) (slot + 2016 - 32 - (slot + 1856)) ++ blocks P k S).foldl fy
      (207, 8 * Rec.sgnOf out / 8, fun _ => 0)).1 ≠ 256 := by
    intro k hk
    rw [erd, Nat.mul_div_cancel_left _ (by decide : 0 < 8)] at hk
    have hT : ∀ v ∈ out.drop 8 ++ blocks P k S, v < 256 := by
      intro v hv
      rcases List.mem_append.mp hv with h | h
      · exact hob v (List.mem_of_mem_drop h)
      · exact blocks_lt P k S v h
    obtain ⟨c, hc⟩ := sample_of_fy (Rec.sgnOf out) _ hT _ hk
    exact hnv k c hc
  have D := rf_loop_div' E impl helper hash fw C P hp hperm hPl fp (slot + 2016) sz fwv slot sz sigoff hp R (by omega)
    (by omega) hf2 (slot + 1856) 207 (8 * Rec.sgnOf out) (fun _ => 0) S M2 136 out (by omega) (by omega) (by decide)
    b2 p2 s2 t2 hSl hnv2
  rw [show slot + 2016 - 168 = slot + 1848 by omega] at D
  exact div_of_run r1 (div_of_run r2 (div_of_run r3 (div_of_run r4 D)))

/-! The challenge stage. -/

/-- No halted state is in reach of the challenge stage at 22241 for c̃ = ct, with the memory that the
    earlier stages leave (the part of the preconditions of `StageTail` that the stage reads up to the
    refill). -/
def StageNoHalt (E : Env3) (fw helper sigoff : Nat) (ct : List Nat) : Prop :=
  ∀ (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (∀ a, mem a < 256) → readMem mem 13632 48 = ct → wordAt mem 13600 = 48 →
    17696 ≤ wordAt mem 64 → wordAt mem 64 < 2^32 →
    NoHalt E ⟨22241, 13600 :: fw :: sigoff :: helper :: R, mem, rds⟩ buf

/-- When the sampler of the base model fails on the tape `tapeN H P n ct` for every n, the challenge
    stage does not end. -/
theorem stage_div (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (ct : List Nat)
    (hnv : ∀ n c, sampleNoble .l65 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) ≠ some c) :
    StageNoHalt E fw helper sigoff ct := by
  intro R mem rds buf hmem hct h48 hfa hfb m r m' b' hr hreach
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem mem (13600 + 32) 48) = some (H ct) := by
    rw [show 13600 + 32 = 13632 from rfl, hct]
    exact X.shake _ (by rw [hctl]; decide)
  have e1 : ∀ n, sgnOf (tapeN H P n ct) = sgnOf (H ct) := fun n =>
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : ∀ n, (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) := fun n =>
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  -- the first block does not supply the draws
  have hno : (accepted 49 207 ((H ct).drop 8)).length ≠ 49 := by
    intro hno
    have hx : ∀ v ∈ (H ct).drop 8, v < 256 := fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)
    obtain ⟨rr, hrr⟩ := noble_some ((H ct).drop 8) 49 207 (sgnOf (H ct)) Ball.zero hno
    have h1 : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8) = some fun k => Ball.repr (rr.2.1 k) := by
      unfold sampleNoble Ball.runN
      rw [Rec.map_mod _ hx]
      show (noble 49 207 (sgnOf (H ct)) Ball.zero ((H ct).drop 8)).map _ = _
      rw [hrr]
      rfl
    apply hnv 0 _
    rw [e1 0, tapeN_zero]
    exact h1
  -- to the refill
  obtain ⟨MA, mA, RA, hbA, hfA⟩ := Rec.stage_pre E T X.stage (X.host.jd 22409 (by decide)) Y.cdz 13600 fw sigoff helper
    R mem rds m (by decide) (by decide) hmem (H ct) hcall (X.shakeLen _) (X.shakeBytes _) hno
  obtain ⟨bufA, RA4⟩ := reach4_of_reach3 E _ _ buf RA (by intro e; cases e)
  have e48 : wordAt MA 13600 = 48 := by
    rw [← h48]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (13600 + 32) 48 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have D := rf_run_div E impl helper hash fw X.host P helper Y.perm Y.lanes Y.cdz 128 fw 13600 0x800 sigoff
    (wordAt mem 64) R MA 136 bufA hbA (by decide) efp (by omega) hfb e48 (H ct)
    (by rw [ect]; exact X.shake _ (by rw [hctl]; decide)) (X.shakeLen _) (X.shakeBytes _)
    (fun k c hc => by
      apply hnv k c
      rw [e1 k, e2 k]
      rw [ect] at hc
      exact hc)
  exact D mA r m' b' hr (reach4_det E _ _ r m' b' RA4 hreach hr)

end MLDSA.KS.Host
