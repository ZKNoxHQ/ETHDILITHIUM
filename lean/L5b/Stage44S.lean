/- SPDX-License-Identifier: MIT
   Soundness of the abstract checks of the ML-DSA-44 stage (Post44Defs):
   pre_sound turns preOK44 into a statement on the concrete run of the mask
   permutation, post_sound turns postOK t into one on the fold and pack
   segment of octet t, and stOK_run bounds the bytes a segment writes. -/
import L5b.Pre44Eq
import L5b.Post44C0
import L5b.Bytes
import MLDSA.KS.Inv.InlineInv

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits MLDSA.KS.Inv

/-! Truth tables over seven variables. -/

theorem evalTT7_sound (σ : Nat → Bool) (vs : List Nat) (hl : vs.length = 7) (e : BE) (T : Nat)
    (h : evalTT7 vs e = some T) : e.eval σ = T.testBit (idx σ vs) := by
  have hidx : idx σ vs < 128 := by have := idx_lt σ vs; rw [hl] at this; exact this
  induction e generalizing T with
  | lit b =>
    simp only [evalTT7, Option.some.injEq] at h; subst h
    cases b
    · simp [BE.eval]
    · simp only [BE.eval, if_true]
      rw [Nat.testBit_two_pow_sub_one]; simp; omega
  | var n =>
    simp only [evalTT7] at h
    cases hp : pos vs n with
    | none => simp [hp] at h
    | some i =>
      simp [hp] at h; subst h
      obtain ⟨hi, hv⟩ := pos_spec vs n i hp
      rw [pat7_bit i (by omega) _ hidx, idx_testBit σ vs i hi, hv]; rfl
  | xor a b iha ihb =>
    simp only [evalTT7] at h
    split at h
    · rename_i x y hx hy; simp at h; subst h
      simp only [BE.eval]; rw [iha x hx, ihb y hy, Nat.testBit_xor]
    · simp at h
  | and a b iha ihb =>
    simp only [evalTT7] at h
    split at h
    · rename_i x y hx hy; simp at h; subst h
      simp only [BE.eval]; rw [iha x hx, ihb y hy, Nat.testBit_and]
    · simp at h
  | or a b iha ihb =>
    simp only [evalTT7] at h
    split at h
    · rename_i x y hx hy; simp at h; subst h
      simp only [BE.eval]; rw [iha x hx, ihb y hy, Nat.testBit_or]
    · simp at h

/-! Stacks. -/

theorem SAg_append (σ : Nat → Bool) : ∀ (as bs : List AW) (xs ys : List Nat), SAg σ as xs → SAg σ bs ys →
    SAg σ (as ++ bs) (xs ++ ys)
  | [], _, [], _, _, h => h
  | _ :: as, bs, _ :: xs, ys, h, h' => ⟨h.1, SAg_append σ as bs xs ys h.2 h'⟩
  | [], _, _ :: _, _, h, _ => h.elim
  | _ :: _, _, [], _, h, _ => h.elim

theorem SAg_append_inv (σ : Nat → Bool) : ∀ (as bs : List AW) (zs : List Nat), SAg σ (as ++ bs) zs →
    ∃ xs ys, zs = xs ++ ys ∧ SAg σ as xs ∧ SAg σ bs ys
  | [], _, zs, h => ⟨[], zs, rfl, trivial, h⟩
  | _ :: as, bs, z :: zs, h => by
    obtain ⟨xs, ys, e, h1, h2⟩ := SAg_append_inv σ as bs zs h.2
    exact ⟨z :: xs, ys, by rw [e]; rfl, ⟨h.1, h1⟩, h2⟩
  | _ :: _, _, [], h => h.elim

theorem SAg_unique (σ : Nat → Bool) : ∀ (ws : List AW) (xs ys : List Nat), SAg σ ws xs → SAg σ ws ys → xs = ys
  | [], [], [], _, _ => rfl
  | _ :: ws, x :: xs, y :: ys, h, h' => by
    rw [h.1.2, h'.1.2, SAg_unique σ ws xs ys h.2 h'.2]
  | [], _ :: _, _, h, _ => h.elim
  | [], [], _ :: _, _, h => h.elim
  | _ :: _, [], _, h, _ => h.elim
  | _ :: _, _ :: _, [], _, h => h.elim

theorem SAg_single (σ : Nat → Bool) (w : AW) : ∀ (ys : List Nat), SAg σ [w] ys → ∃ y, ys = [y] ∧ WAg σ w y
  | [y], h => ⟨y, rfl, h.1⟩
  | [], h => h.elim
  | _ :: _ :: _, h => h.2.elim

theorem consts_ag (σ : Nat → Bool) : ∀ (L : List Nat), (∀ c ∈ L, c < 2^256) → SAg σ (L.map ofNatW) L
  | [], _ => trivial
  | c :: L, h => ⟨⟨ofNatW_length c, (bv_ofNatW σ c (h c (by simp))).symm⟩,
      consts_ag σ L (fun d hd => h d (by simp [hd]))⟩

theorem regsV_lt : ∀ c ∈ regsV, c < 2^256 := by decide

theorem regs_ag (σ : Nat → Bool) : SAg σ regsA regsV := consts_ag σ regsV regsV_lt

/-! Memory. -/

/-- Bits of the abstract unknown memory. -/
def memBit (M : Nat → Nat) (n : Nat) : Bool := (M ((n - 2^20) / 8)).testBit ((n - 2^20) % 8)

theorem amem0_ag (σ : Nat → Bool) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (hσ : ∀ n, 2^20 ≤ n → σ n = memBit M n) : MAg σ amem0 M := by
  intro x
  refine ⟨by simp [amem0, unknownByte], ?_⟩
  unfold amem0 unknownByte
  rw [bv8 _ _ (M x) (hM x)]
  intro t ht
  simp only [BE.eval]
  rw [hσ _ (by omega)]
  unfold memBit
  rw [show (2^20 + 8 * x + t - 2^20) / 8 = x by omega, show (2^20 + 8 * x + t - 2^20) % 8 = t by omega]

theorem amem0_unique (σ : Nat → Bool) (M M' : Nat → Nat) (h : MAg σ amem0 M) (h' : MAg σ amem0 M') : M' = M := by
  funext x; rw [(h x).2, (h' x).2]

/-! The mask permutation. -/

def sigPre (mask : Nat) (M : Nat → Nat) (n : Nat) : Bool :=
  if n / 256 = 64 then mask.testBit (n % 256) else if 2^20 ≤ n then memBit M n else false

theorem pre_sound0 (cd : Nat → UInt8) (M : Nat → Nat) (hM : ∀ a, M a < 256) :
    ∃ Hm, run cd stPre (.running ⟨[], M⟩) = .running ⟨regsV ++ [Hm], M⟩ ∧ Hm < 2^256 ∧
      ∀ c, c < 256 → Hm.testBit (hpos c) = (cdword cd 2072).testBit c := by
  have hmask := cdword_lt' cd 2072
  generalize hMk : cdword cd 2072 = mask at hmask
  let σ := sigPre mask M
  have hcd : ∀ n w, cdA0 n = some w → WAg σ w (cdword cd n) := by
    intro n w h
    unfold cdA0 at h
    split at h
    · rename_i hn; subst hn; simp at h; subst h
      rw [hMk]
      exact varW_ag σ 64 mask hmask (fun i hi => by
        show sigPre mask M (256 * 64 + i) = _
        unfold sigPre; rw [if_pos (by omega), show (256 * 64 + i) % 256 = i by omega])
    · simp at h
  have hmem : MAg σ amem0 M := amem0_ag σ M hM (fun n hn => by
    show sigPre mask M n = _
    unfold sigPre; rw [if_neg (by omega), if_pos hn])
  have r := arun_sound σ cd cdA0 hcd stPre (.run ⟨[], amem0⟩) (.running ⟨[], M⟩) ⟨trivial, hmem⟩
  have e1 : arun cdA0 stPre (.run ⟨[], amem0⟩) = preA44 := rfl
  rw [e1, preA44_eq] at r
  have hok := preOK44_true
  unfold preOK44 at hok
  rw [preA44_eq] at hok
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at hok
  generalize preStk44 = PS at hok r
  obtain ⟨⟨⟨hlen, htake⟩, hl256⟩, hbits⟩ := hok
  cases hr : run cd stPre (.running ⟨[], M⟩) with
  | returned o => rw [hr] at r; exact r.elim
  | failed => rw [hr] at r; exact r.elim
  | running c =>
    rw [hr] at r
    obtain ⟨hs, hm⟩ := r
    have hsplit : PS = regsA ++ [PS.getD 12 []] := by
      have e := (List.take_append_drop 12 PS).symm
      rw [htake] at e
      have hd : PS.drop 12 = [PS.getD 12 []] := by
        match PS, hlen with
        | a0 :: a1 :: a2 :: a3 :: a4 :: a5 :: a6 :: a7 :: a8 :: a9 :: a10 :: a11 :: a12 :: [], _ => rfl
      rw [hd] at e; exact e
    rw [hsplit] at hs
    obtain ⟨xs, ys, hxy, hxs, hys⟩ := SAg_append_inv σ _ _ _ hs
    rw [SAg_unique σ _ _ _ hxs (regs_ag σ)] at hxy
    obtain ⟨Hm, rfl, hw⟩ := SAg_single σ _ _ hys
    · refine ⟨Hm, ?_, ?_, ?_⟩
      · have hm' : MAg σ amem0 c.mem := hm
        obtain ⟨st, mem⟩ := c
        simp only at hxy hm' ⊢
        rw [hxy, amem0_unique σ M mem hmem hm']
      · rw [hw.2, ← hw.1]; exact bv_lt σ _
      · intro k hk
        rw [hw.2, bv_testBit, xorMask_sound σ _ _ (hbits k hk), xorPar_pow σ _ hk]
        show sigPre mask M (16384 + k) = _
        unfold sigPre; rw [if_pos (by omega), show (16384 + k) % 256 = k by omega]

theorem pre_sound (cd : Nat → UInt8) (M : Nat → Nat) (hM : ∀ a, M a < 256) (S : List Nat) :
    ∃ Hm, run cd stPre (.running ⟨S, M⟩) = .running ⟨regsV ++ Hm :: S, M⟩ ∧ Hm < 2^256 ∧
      ∀ c, c < 256 → Hm.testBit (hpos c) = (cdword cd 2072).testBit c := by
  obtain ⟨Hm, h, h1, h2⟩ := pre_sound0 cd M hM
  refine ⟨Hm, ?_, h1, h2⟩
  have := run_ext cd stPre [] S M _ M h
  simpa using this

/-! The fold and pack segment of an octet. -/

def sigPost (g : Nat → Nat) (H : Nat) (M : Nat → Nat) (n : Nat) : Bool :=
  if n < 224 then (g (n / 7)).testBit (n % 7)
  else if n / 256 = 65 then H.testBit (n % 256)
  else if 2^20 ≤ n then memBit M n else false

theorem slotT_lt (k : Nat) : slotT k < 64 := by
  unfold slotT
  match k with
  | 0 => decide | 1 => decide | 2 => decide | 3 => decide | 4 => decide | 5 => decide | 6 => decide | 7 => decide
  | _ + 8 => simp

theorem byteOf_lt (c : Nat) : byteOf c < 32 := by
  unfold byteOf; have := rho_lt (c % 4); have := slotT_lt (c / 4 % 8); omega

theorem x1_ag (g : Nat → Nat) (hg : ∀ b, b < 32 → g b < 128) (H : Nat) (M : Nat → Nat) :
    WAg (sigPost g H M) X1A (bsum g 32) := by
  refine ⟨by simp [X1A], ?_⟩
  have hg' : ∀ b, b < 32 → g b < 256 := fun b hb => by have := hg b hb; omega
  apply Nat.eq_of_testBit_eq
  intro i
  rw [bv_testBit, testBit_bsum g 32 hg']
  by_cases hi : i < 256
  · rw [getD_eq _ _ (by simp [X1A, hi])]
    simp only [X1A, List.getElem_map, List.getElem_range]
    have hb := hg (i / 8) (by omega)
    split
    · rename_i h7
      simp only [ff, BE.eval]
      rw [h7, Nat.testBit_lt_two_pow (show g (i / 8) < 2^7 from hb)]; simp
    · rename_i h7
      simp only [BE.eval]
      unfold sigPost
      rw [if_pos (by omega), show (7 * (i / 8) + i % 8) / 7 = i / 8 by omega,
        show (7 * (i / 8) + i % 8) % 7 = i % 8 by omega]
      simp [hi]
  · rw [getD_out _ _ (by simp [X1A]; omega)]
    simp [ff, BE.eval]; omega

theorem idx_vars7 (g : Nat → Nat) (hg : ∀ b, b < 32 → g b < 128) (H : Nat) (M : Nat → Nat) (b : Nat) (hb : b < 32) :
    idx (sigPost g H M) (vars7 b) = g b := by
  apply Nat.eq_of_testBit_eq
  intro i
  by_cases hi : i < 7
  · rw [idx_testBit _ _ i (by simp [vars7]; omega)]
    simp only [vars7, List.getElem_map, List.getElem_range]
    unfold sigPost
    rw [if_pos (by omega), show (7 * b + i) / 7 = b by omega, show (7 * b + i) % 7 = i by omega]
  · have h1 : idx (sigPost g H M) (vars7 b) < 2^7 := by
      have := idx_lt (sigPost g H M) (vars7 b); simpa [vars7] using this
    rw [Nat.testBit_lt_two_pow (lt_two_pow_of _ 7 i h1 (by omega)),
      Nat.testBit_lt_two_pow (lt_two_pow_of _ 7 i (hg b hb) (by omega))]

theorem post_sound0 (t : Nat) (P : List Op) (hok : postOK t P = true) (cd : Nat → UInt8) (g : Nat → Nat)
    (hg : ∀ b, b < 32 → g b < 128) (H : Nat) (hH : H < 2^256) (M : Nat → Nat) (hM : ∀ a, M a < 256) :
    ∃ M', run cd P (.running ⟨bsum g 32 :: regsV ++ [H], M⟩) = .running ⟨regsV ++ [H], M'⟩ ∧
      ∀ d, d < 24 → ∀ j, j < 8 →
        (M' (24 * t + d)).testBit j = (fold44 (g (byteOf (32 * t + (8 * d + j) / 6)))).testBit ((8 * d + j) % 6) := by
  let σ := sigPost g H M
  have hcd : ∀ n w, cdNone n = some w → WAg σ w (cdword cd n) := by intro n w h; simp [cdNone] at h
  have hmem : MAg σ amem0 M := amem0_ag σ M hM (fun n hn => by
    show sigPost g H M n = _
    unfold sigPost; rw [if_neg (by omega), if_neg (by omega), if_pos hn])
  have hHa : WAg σ HA H := varW_ag σ 65 H hH (fun i hi => by
    show sigPost g H M (256 * 65 + i) = _
    unfold sigPost; rw [if_neg (by omega), if_pos (by omega), show (256 * 65 + i) % 256 = i by omega])
  have a0 : RAg σ (.run ⟨X1A :: regsA ++ [HA], amem0⟩) (.running ⟨bsum g 32 :: regsV ++ [H], M⟩) :=
    ⟨⟨x1_ag g hg H M, SAg_append σ _ _ _ _ (regs_ag σ) ⟨hHa, trivial⟩⟩, hmem⟩
  have r := arun_sound σ cd cdNone hcd P _ _ a0
  have e1 : arun cdNone P (.run ⟨X1A :: regsA ++ [HA], amem0⟩) = postA P := rfl
  rw [e1] at r
  unfold postOK at hok
  cases hpa : postA P with
  | ret o => rw [hpa] at hok; simp at hok
  | fail => rw [hpa] at hok; simp at hok
  | run s =>
    rw [hpa] at hok r
    simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at hok
    obtain ⟨hst, hbytes⟩ := hok
    cases hr : run cd P (.running ⟨bsum g 32 :: regsV ++ [H], M⟩) with
    | returned o => rw [hr] at r; exact r.elim
    | failed => rw [hr] at r; exact r.elim
    | running c =>
      rw [hr] at r
      obtain ⟨hs, hm⟩ := r
      rw [hst] at hs
      have hstk : c.stack = regsV ++ [H] :=
        SAg_unique σ _ _ _ hs (SAg_append σ _ _ _ _ (regs_ag σ) ⟨hHa, trivial⟩)
      refine ⟨c.mem, by rw [← hstk], ?_⟩
      intro d hd j hj
      obtain ⟨_, hbit⟩ := hbytes d hd
      have hb := hbit j hj
      unfold bitOK at hb
      simp only [beq_iff_eq] at hb
      have hbo := byteOf_lt (32 * t + (8 * d + j) / 6)
      rw [(hm _).2, bv_testBit, evalTT7_sound σ _ (by simp [vars7]) _ _ hb, idx_vars7 g hg H M _ hbo,
        expTT44_bit _ (by omega) _ (hg _ hbo)]

theorem post_sound (t : Nat) (P : List Op) (hok : postOK t P = true) (cd : Nat → UInt8) (g : Nat → Nat)
    (hg : ∀ b, b < 32 → g b < 128) (H : Nat) (hH : H < 2^256) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (S : List Nat) :
    ∃ M', run cd P (.running ⟨bsum g 32 :: regsV ++ H :: S, M⟩) = .running ⟨regsV ++ H :: S, M'⟩ ∧
      ∀ d, d < 24 → ∀ j, j < 8 →
        (M' (24 * t + d)).testBit j = (fold44 (g (byteOf (32 * t + (8 * d + j) / 6)))).testBit ((8 * d + j) % 6) := by
  obtain ⟨M', h, h2⟩ := post_sound0 t P hok cd g hg H hH M hM
  refine ⟨M', ?_, h2⟩
  have := run_ext cd P _ S M _ M' h
  simpa using this

/-! Where a segment writes. -/

/-- Every MSTORE of the segment is a PUSH of an address in [lo, hi - 32] followed by MSTORE. -/
def stOK (lo hi : Nat) : List Op → Bool
  | [] => true
  | .push _ a :: .mstore :: rest => decide (lo ≤ a) && decide (a + 32 ≤ hi) && stOK lo hi rest
  | .mstore :: _ => false
  | .ret :: _ => false
  | _ :: rest => stOK lo hi rest

theorem stOK_cases (lo hi : Nat) (op : Op) (rest : List Op) (h : stOK lo hi (op :: rest) = true) :
    (∃ w a r, op = .push w a ∧ rest = .mstore :: r ∧ lo ≤ a ∧ a + 32 ≤ hi ∧ stOK lo hi r = true) ∨
    (op ≠ .mstore ∧ op ≠ .ret ∧ stOK lo hi rest = true) := by
  cases op with
  | push w a =>
    cases rest with
    | nil => right; exact ⟨by simp, by simp, rfl⟩
    | cons o r =>
      cases o with
      | mstore =>
        left; simp only [stOK, Bool.and_eq_true, decide_eq_true_eq] at h
        exact ⟨w, a, r, rfl, rfl, h.1.1, h.1.2, h.2⟩
      | _ => right; refine ⟨by simp, by simp, ?_⟩; simpa [stOK] using h
  | mstore => simp [stOK] at h
  | ret => simp [stOK] at h
  | _ => right; refine ⟨by simp, by simp, ?_⟩; simpa [stOK] using h

theorem stOK_run (cd : Nat → UInt8) (lo hi : Nat) : ∀ (n : Nat) (P : List Op), P.length ≤ n → stOK lo hi P = true →
    ∀ (st : List Nat) (m : Nat → Nat) (s' : State), run cd P (.running ⟨st, m⟩) = .running s' →
      ∀ x, (x < lo ∨ hi ≤ x) → s'.mem x = m x := by
  intro n
  induction n with
  | zero =>
    intro P hP _ st m s' h x _
    match P, hP with
    | [], _ => simp only [run, List.foldl] at h; cases h; rfl
  | succ n ih =>
    intro P hP hok st m s' h x hx
    match P, hP, hok with
    | [], _, _ => simp only [run, List.foldl] at h; cases h; rfl
    | op :: rest, hP, hok =>
      rcases stOK_cases lo hi op rest hok with ⟨w, a, r, rfl, rfl, h1, h2, h3⟩ | ⟨hne1, hne2, hrest⟩
      · match st with
        | [] =>
          have e : run cd (.push w a :: .mstore :: r) (.running ⟨[], m⟩) = run cd r .failed := rfl
          rw [e, run_failed] at h; cases h
        | b :: st =>
          have e : run cd (.push w a :: .mstore :: r) (.running ⟨b :: st, m⟩) =
              run cd r (.running ⟨st, mstore m a b⟩) := rfl
          rw [e] at h
          rw [ih r (by simp at hP; omega) h3 st _ s' h x hx]
          unfold mstore; rw [if_neg (by omega)]
      · have e : run cd (op :: rest) (.running ⟨st, m⟩) = run cd rest (step cd (.running ⟨st, m⟩) op) := rfl
        rw [e] at h
        rcases step_mem cd op ⟨st, m⟩ hne1 hne2 with hs | ⟨st2, hs⟩
        · rw [hs, run_failed] at h; cases h
        · rw [hs] at h
          exact ih rest (by simp at hP; omega) hrest st2 m s' h x hx

end MLDSA.KS.L5b
