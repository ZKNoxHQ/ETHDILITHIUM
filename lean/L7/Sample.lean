/- SPDX-License-Identifier: MIT -/
import L7.Bytes

/-!
# L7.3: RejNTTPoly and ExpandA (Algorithms 30 and 32)

ZKNOX reads a finite prefix of the SHAKE128 stream (`FIPS204.shake a c`, 168·a bytes) and answers `none`
when it ends; Anthropic reads the unbounded stream and its loop may never end (`IfEnds`). Here: an answer
of ZKNOX is the answer of Anthropic, and an answer of Anthropic is the answer of ZKNOX from some budget on.
-/

namespace L7

open Standards Standards.Fips204

/-! ### The streams -/

theorem stream_G (seed : MLDSA.Bytes) (n : Nat) :
    bvs (MLDSA.FIPS204.G seed n) = (List.range n).map (stream G (bvs seed)) := by
  rw [G_eq]
  exact List.ext_getElem (by simp) (by simp [Extendable.getElem])

theorem stream_H (seed : MLDSA.Bytes) (n : Nat) :
    bvs (MLDSA.FIPS204.H seed n) = (List.range n).map (stream H (bvs seed)) := by
  rw [H_eq]
  exact List.ext_getElem (by simp) (by simp [Extendable.getElem])

theorem length_G (seed : MLDSA.Bytes) (n : Nat) : (MLDSA.FIPS204.G seed n).length = n := by
  rw [← bvs_length, stream_G]; simp

theorem length_H (seed : MLDSA.Bytes) (n : Nat) : (MLDSA.FIPS204.H seed n).length = n := by
  rw [← bvs_length, stream_H]; simp

theorem getD_stream {s : MLDSA.Bytes} {f : Nat → Byte} {n : Nat} (h : bvs s = (List.range n).map f) (i : Nat)
    (hi : i < n) : bv (s.getD i 0) = f i := by
  have hl : s.length = n := by rw [← bvs_length, h]; simp
  have := congrArg (fun l => l[i]?) h
  simp only [bvs, List.getElem?_map, List.getElem?_range hi] at this
  rw [List.getElem?_eq_getElem (by omega)] at this
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
  simpa using this

/-! ### Algorithm 14 -/

theorem dite_lt_q (z : Nat) :
    Option.map Fin.val (if h : z < q then (some ⟨z, h⟩ : Option (Z q)) else none) =
      if z < MLDSA.q then some z else none := by
  by_cases h : z < q
  · rw [dif_pos h, if_pos (show z < MLDSA.q from h)]; rfl
  · rw [dif_neg h, if_neg (show ¬z < MLDSA.q from h)]; rfl

theorem CoeffFromThreeBytes_eq (a b c : UInt8) :
    (Fips204.CoeffFromThreeBytes (bv a) (bv b) (bv c)).map Fin.val =
      MLDSA.FIPS204.CoeffFromThreeBytes a b c := by
  unfold Fips204.CoeffFromThreeBytes MLDSA.FIPS204.CoeffFromThreeBytes
  dsimp only
  rw [toNat_bv, toNat_bv, toNat_bv]
  split
  · exact dite_lt_q _
  · exact dite_lt_q _

/-! ### Algorithm 30 on a finite stream -/

/-- The candidate of pass `t` of Algorithm 30 in the ZKNOX stream `s`. -/
def candZ (s : MLDSA.Bytes) (t : Nat) : List (Option Nat) :=
  [MLDSA.FIPS204.CoeffFromThreeBytes (s.getD (3 * t) 0) (s.getD (3 * t + 1) 0) (s.getD (3 * t + 2) 0)]

theorem accepted_succ {α : Type} (c : Nat → List (Option α)) (t : Nat) :
    accepted c (t + 1) = (c 0).filterMap id ++ accepted (fun i => c (i + 1)) t := by
  simp only [accepted, List.range_succ_eq_map, List.flatMap_cons, List.flatMap_map, List.filterMap_append]

theorem candZ_cons (s0 s1 s2 : UInt8) (s : MLDSA.Bytes) (t : Nat) :
    candZ (s0 :: s1 :: s2 :: s) (t + 1) = candZ s t := by
  simp only [candZ, show 3 * (t + 1) = 3 * t + 2 + 1 by omega, show 3 * (t + 1) + 1 = 3 * t + 2 + 1 + 1 by omega,
    show 3 * (t + 1) + 2 = 3 * t + 2 + 1 + 1 + 1 by omega]
  simp only [List.getD_cons_succ, show 3 * t + 2 = 3 * t + 1 + 1 by omega, show 3 * t + 1 = 3 * t + 0 + 1 by omega]

theorem candZ_zero (s0 s1 s2 : UInt8) (s : MLDSA.Bytes) :
    candZ (s0 :: s1 :: s2 :: s) 0 = [MLDSA.FIPS204.CoeffFromThreeBytes s0 s1 s2] := rfl

/-- What ZKNOX's loop returns is a prefix of the accepted candidates of some passes within the stream. -/
theorem rejWhile_sound (m : Nat) : ∀ (n : Nat) (s : MLDSA.Bytes) (v : List Nat), s.length ≤ m →
    MLDSA.FIPS204.rejWhile n s = some v →
      ∃ t, 3 * t ≤ s.length ∧ v.length = n ∧ v <+: accepted (candZ s) t := by
  induction m with
  | zero =>
    intro n s v hs h
    have hnil : s = [] := List.eq_nil_of_length_eq_zero (by omega)
    subst hnil
    cases n with
    | zero => simp only [MLDSA.FIPS204.rejWhile, Option.some.injEq] at h; subst h; exact ⟨0, by simp, rfl, by simp⟩
    | succ n => simp [MLDSA.FIPS204.rejWhile] at h
  | succ m ih =>
    intro n s v hs h
    cases n with
    | zero => simp only [MLDSA.FIPS204.rejWhile, Option.some.injEq] at h; subst h; exact ⟨0, by simp, rfl, by simp⟩
    | succ n =>
      match s, hs, h with
      | [], _, h => simp [MLDSA.FIPS204.rejWhile] at h
      | [_], _, h => simp [MLDSA.FIPS204.rejWhile] at h
      | [_, _], _, h => simp [MLDSA.FIPS204.rejWhile] at h
      | s0 :: s1 :: s2 :: ctx, hs, h =>
        simp only [MLDSA.FIPS204.rejWhile] at h
        have hl : ctx.length ≤ m := by simp only [List.length_cons] at hs; omega
        cases hc : MLDSA.FIPS204.CoeffFromThreeBytes s0 s1 s2 with
        | none =>
          rw [hc] at h
          obtain ⟨t, h1, h2, h3⟩ := ih (n + 1) ctx v hl h
          refine ⟨t + 1, by simp; omega, h2, ?_⟩
          rw [accepted_succ, candZ_zero, hc]
          simp only [candZ_cons]
          simpa using h3
        | some a =>
          rw [hc] at h
          cases hr : MLDSA.FIPS204.rejWhile n ctx with
          | none => rw [hr] at h; simp at h
          | some r =>
            rw [hr] at h
            simp only [Option.map_some, Option.some.injEq] at h
            subst h
            obtain ⟨t, h1, h2, h3⟩ := ih n ctx r hl hr
            refine ⟨t + 1, by simp; omega, by simp [h2], ?_⟩
            rw [accepted_succ, candZ_zero, hc]
            simp only [candZ_cons]
            simpa using h3

/-- Enough accepted candidates within the stream: ZKNOX's loop returns the first of them. -/
theorem rejWhile_complete : ∀ (t n : Nat) (s : MLDSA.Bytes), 3 * t ≤ s.length →
    n ≤ (accepted (candZ s) t).length →
      MLDSA.FIPS204.rejWhile n s = some ((accepted (candZ s) t).take n)
  | 0, n, s, _, hn => by
    have : n = 0 := by simpa [accepted] using hn
    subst this; cases s <;> rfl
  | t + 1, n, s, hs, hn => by
    match s, hs with
    | s0 :: s1 :: s2 :: ctx, hs =>
      have hl : 3 * t ≤ ctx.length := by simp at hs; omega
      rw [accepted_succ, candZ_zero] at hn ⊢
      simp only [candZ_cons] at hn ⊢
      cases n with
      | zero => rfl
      | succ n =>
        simp only [MLDSA.FIPS204.rejWhile]
        cases hc : MLDSA.FIPS204.CoeffFromThreeBytes s0 s1 s2 with
        | none =>
          rw [hc] at hn
          simp only [List.filterMap_cons_none, List.filterMap_nil, List.nil_append] at hn ⊢
          exact rejWhile_complete t (n + 1) ctx hl hn
        | some a =>
          rw [hc] at hn
          have e : List.filterMap id [some a] ++ accepted (candZ ctx) t = a :: accepted (candZ ctx) t := rfl
          rw [e] at hn ⊢
          simp only [List.length_cons] at hn
          rw [rejWhile_complete t n ctx hl (by omega)]
          rfl
    | [], hs => simp at hs
    | [_], hs => simp at hs; omega
    | [_, _], hs => simp at hs; omega

theorem accepted_map {α β : Type} (c : Nat → List (Option α)) (f : α → β) (t : Nat) :
    (accepted c t).map f = accepted (fun i => (c i).map (Option.map f)) t := by
  unfold accepted
  rw [List.map_filterMap, List.filterMap_flatMap, List.filterMap_flatMap]
  congr 1
  funext i
  rw [List.filterMap_map]
  rfl

theorem accepted_congr {α : Type} (c c' : Nat → List (Option α)) (t : Nat) (h : ∀ i < t, c i = c' i) :
    accepted c t = accepted c' t := by
  unfold accepted
  congr 1
  apply MLDSA.FIPS204.flatMap_congr
  intro i hi
  exact h i (List.mem_range.mp hi)

/-- The accepted candidates of Anthropic's Algorithm 30 are those of the ZKNOX stream, as long as it lasts. -/
theorem accepted_candZ (ρ : Bytes) (s : MLDSA.Bytes) (N : Nat) (hs : bvs s = (List.range N).map (stream G ρ))
    (t : Nat) (ht : 3 * t ≤ N) :
    (accepted (RejNTTPoly.candidates ρ) t).map Fin.val = accepted (candZ s) t := by
  rw [accepted_map]
  apply accepted_congr
  intro i hi
  simp only [RejNTTPoly.candidates, candZ, List.map_cons, List.map_nil]
  rw [← getD_stream hs _ (by omega), ← getD_stream hs _ (by omega), ← getD_stream hs _ (by omega),
    CoeffFromThreeBytes_eq]

/-! ### Algorithm 30 -/

/-- **RejNTTPoly, ZKNOX ⇒ Anthropic.** -/
theorem rejNTTPoly_fwd (a c : Nat) (seed : MLDSA.Bytes) (ρ : 𝔹 34) (hρ : ρ.toList = bvs seed) (v : List Nat)
    (h : MLDSA.FIPS204.RejNTTPoly (MLDSA.FIPS204.shake a c) seed = some v) :
    ∃ â, Fips204.RejNTTPoly ρ = some â ∧ v = â.toList.map Fin.val := by
  unfold MLDSA.FIPS204.RejNTTPoly at h
  change MLDSA.FIPS204.rejWhile 256 (MLDSA.FIPS204.G seed (168 * a)) = some v at h
  have hs := stream_G seed (168 * a)
  have hl := length_G seed (168 * a)
  obtain ⟨t, h1, h2, h3⟩ := rejWhile_sound _ 256 _ v (Nat.le_refl _) h
  rw [hl] at h1
  rw [← accepted_candZ (bvs seed) _ _ hs t h1] at h3
  generalize hL : accepted (RejNTTPoly.candidates (bvs seed)) t = L at h3
  have hlen : 256 ≤ L.length := by have := h3.length_le; simp at this; omega
  refine ⟨⟨(L.take 256).toArray, by simp; omega⟩, ?_, ?_⟩
  · rw [RejNTTPoly_eq_some]
    refine ⟨t, ?_⟩
    rw [hρ, hL]
    exact List.take_prefix _ _
  · rw [List.prefix_iff_eq_take, h2] at h3
    rw [h3, ← List.map_take]
    rfl

/-- **RejNTTPoly, Anthropic ⇒ ZKNOX**, from some budget on. -/
theorem rejNTTPoly_bwd (seed : MLDSA.Bytes) (ρ : 𝔹 34) (hρ : ρ.toList = bvs seed) (â : Tq)
    (h : Fips204.RejNTTPoly ρ = some â) :
    ∃ t, ∀ a ≥ t, ∀ c, MLDSA.FIPS204.RejNTTPoly (MLDSA.FIPS204.shake a c) seed = some (â.toList.map Fin.val) := by
  rw [RejNTTPoly_eq_some, hρ] at h
  obtain ⟨t, ht⟩ := h
  refine ⟨t, fun a ha c => ?_⟩
  unfold MLDSA.FIPS204.RejNTTPoly
  change MLDSA.FIPS204.rejWhile 256 (MLDSA.FIPS204.G seed (168 * a)) = _
  have hs := stream_G seed (168 * a)
  have hl := length_G seed (168 * a)
  have h1 : 3 * t ≤ 168 * a := by omega
  have hacc := accepted_candZ (bvs seed) _ _ hs t h1
  have hlen : 256 ≤ (accepted (candZ (MLDSA.FIPS204.G seed (168 * a))) t).length := by
    rw [← hacc, List.length_map]; have := ht.length_le; simpa using this
  rw [rejWhile_complete t 256 _ (by omega) hlen, ← hacc, ← List.map_take]
  congr 2
  rw [List.prefix_iff_eq_take] at ht
  rw [ht]
  simp

/-! ### Algorithm 32 -/

theorem mapM_some {α β : Type} (f : α → Option β) : ∀ (l : List α) (r : List β), l.mapM f = some r →
    r.length = l.length ∧ ∀ (i : Nat) (hi : i < l.length) (hr : i < r.length), f l[i] = some r[i]
  | [], r, h => by simp at h; subst h; simp
  | a :: l, r, h => by
    rw [List.mapM_cons] at h
    cases ha : f a with
    | none => rw [ha] at h; simp at h
    | some b =>
      rw [ha] at h
      cases hl : l.mapM f with
      | none => rw [hl] at h; simp at h
      | some bs =>
        rw [hl] at h
        have h' : b :: bs = r := Option.some.inj h
        subst h'
        have := mapM_some f l bs hl
        refine ⟨by simp [this.1], fun i hi hr => ?_⟩
        cases i with
        | zero => simpa using ha
        | succ i => simpa using this.2 i (by simpa using hi) (by simpa using hr)

theorem mapM_of_forall {α β : Type} (f : α → Option β) (g : α → β) : ∀ (l : List α),
    (∀ x ∈ l, f x = some (g x)) → l.mapM f = some (l.map g)
  | [], _ => rfl
  | a :: l, h => by
    rw [List.mapM_cons, h a (List.mem_cons_self ..),
      mapM_of_forall f g l (fun x hx => h x (List.mem_cons_of_mem _ hx))]
    rfl

theorem exists_bound {α : Type} (Q : α → Nat → Prop) : ∀ (L : List α),
    (∀ x ∈ L, ∃ t, ∀ a ≥ t, Q x a) → ∃ t, ∀ a ≥ t, ∀ x ∈ L, Q x a
  | [], _ => ⟨0, fun _ _ x hx => by simp at hx⟩
  | y :: L, h => by
    obtain ⟨t1, h1⟩ := h y (List.mem_cons_self ..)
    obtain ⟨t2, h2⟩ := exists_bound Q L (fun x hx => h x (List.mem_cons_of_mem _ hx))
    refine ⟨max t1 t2, fun a ha x hx => ?_⟩
    rcases List.mem_cons.mp hx with rfl | hx
    · exact h1 a (by omega)
    · exact h2 a (by omega) x hx

/-- The parameter set of Anthropic for a level of ZKNOX. -/
@[reducible] def PS : MLDSA.Level → ParameterSet
  | .l44 => ML_DSA_44
  | .l65 => ML_DSA_65
  | .l87 => ML_DSA_87

theorem PS_k (p : MLDSA.Level) : @ParameterSet.k (PS p) = p.k := by cases p <;> rfl
theorem PS_l (p : MLDSA.Level) : @ParameterSet.ℓ (PS p) = p.l := by cases p <;> rfl

theorem IntegerToBytes_one (x : Nat) : bvs (MLDSA.FIPS204.IntegerToBytes x 1) = (Fips204.IntegerToBytes x 1).toList := by
  rw [MLDSA.FIPS204.IntegerToBytes_one]
  apply List.ext_getElem (by simp)
  intro i h1 h2
  have hi : i = 0 := by simpa using h1
  subst hi
  simp only [bvs, List.map_cons, List.map_nil, List.getElem_cons_zero, Vector.getElem_toList]
  apply BitVec.eq_of_toNat_eq
  rw [toNat_IntegerToBytes x 1 0 (by omega)]
  simp [bv]

/-- The seed ρ' of line 3 of Algorithm 32. -/
theorem seed_eq (rho : MLDSA.Bytes) (ρ : 𝔹 32) (hρ : ρ.toList = bvs rho) (r s : Nat) :
    (ρ ++ Fips204.IntegerToBytes s 1 ++ Fips204.IntegerToBytes r 1).toList =
      bvs (rho ++ MLDSA.FIPS204.IntegerToBytes s 1 ++ MLDSA.FIPS204.IntegerToBytes r 1) := by
  simp only [Vector.toList_append, bvs_append, IntegerToBytes_one, hρ]

/-- **ExpandA, ZKNOX ⇒ Anthropic.** -/
theorem expandA_fwd (p : MLDSA.Level) (a c : Nat) (rho : MLDSA.Bytes) (ρ : 𝔹 32) (hρ : ρ.toList = bvs rho)
    (A : List (List (List Nat))) (h : MLDSA.FIPS204.ExpandA p (MLDSA.FIPS204.shake a c) rho = some A) :
    ∃ Â, Fips204.ExpandA (P := PS p) ρ = some Â ∧
      ∀ (r : Fin (PS p).k) (s : Fin (PS p).ℓ), (A.getD r []).getD s [] = Â[r][s].toList.map Fin.val := by
  unfold MLDSA.FIPS204.ExpandA at h
  have hrow := mapM_some _ _ _ h
  have hent : ∀ (r : Fin (PS p).k) (s : Fin (PS p).ℓ),
      MLDSA.FIPS204.RejNTTPoly (MLDSA.FIPS204.shake a c)
        (rho ++ MLDSA.FIPS204.IntegerToBytes s 1 ++ MLDSA.FIPS204.IntegerToBytes r 1) = some ((A.getD r []).getD s []) := by
    intro r s
    have hr : r.val < p.k := PS_k p ▸ r.isLt
    have hs : s.val < p.l := PS_l p ▸ s.isLt
    have h1 := hrow.2 r (by simpa using hr) (by rw [hrow.1]; simpa using hr)
    simp only [List.getElem_range] at h1
    have h2 := (mapM_some _ _ _ h1).2 s (by simpa using hs) (by rw [(mapM_some _ _ _ h1).1]; simpa using hs)
    simp only [List.getElem_range] at h2
    have hA : r.val < A.length := by rw [hrow.1]; simpa using hr
    have hB : s.val < A[r.val].length := by rw [(mapM_some _ _ _ h1).1]; simpa using hs
    rw [h2]
    simp only [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hA, Option.getD_some,
      List.getElem?_eq_getElem hB]
  refine ⟨(Vector.ofFn fun (r : Fin (PS p).k) => Vector.ofFn fun (s : Fin (PS p).ℓ) =>
    (Fips204.RejNTTPoly (ρ ++ Fips204.IntegerToBytes s 1 ++ Fips204.IntegerToBytes r 1)).getD 0 :
      Vector (Vector Tq (PS p).ℓ) (PS p).k), ?_, ?_⟩
  · rw [ExpandA_eq_some (P := PS p)]
    intro r s
    have hs := seed_eq rho ρ hρ r s
    have he := hent r s
    obtain ⟨â, h1, _⟩ := rejNTTPoly_fwd a c _ (ρ ++ Fips204.IntegerToBytes s 1 ++ Fips204.IntegerToBytes r 1) hs _ he
    simp only [Fin.getElem_fin, Vector.getElem_ofFn, h1, Option.getD_some]
  · intro r s
    have hs := seed_eq rho ρ hρ r s
    have he := hent r s
    obtain ⟨â, h1, h2⟩ := rejNTTPoly_fwd a c _ (ρ ++ Fips204.IntegerToBytes s 1 ++ Fips204.IntegerToBytes r 1) hs _ he
    simp only [Fin.getElem_fin, Vector.getElem_ofFn, h1, Option.getD_some, h2]

/-- **ExpandA, Anthropic ⇒ ZKNOX**: from some budget on, ZKNOX's ExpandA has an answer. -/
theorem expandA_bwd (p : MLDSA.Level) (rho : MLDSA.Bytes) (ρ : 𝔹 32) (hρ : ρ.toList = bvs rho)
    (Â : Vector (Vector Tq (PS p).ℓ) (PS p).k) (h : Fips204.ExpandA (P := PS p) ρ = some Â) :
    ∃ t, ∀ a ≥ t, ∀ c, (MLDSA.FIPS204.ExpandA p (MLDSA.FIPS204.shake a c) rho).isSome := by
  rw [ExpandA_eq_some (P := PS p)] at h
  let g : Nat → Nat → List Nat := fun r s =>
    if hrs : r < (PS p).k ∧ s < (PS p).ℓ then (Â[r][s]).toList.map Fin.val else []
  let seed : Nat → Nat → MLDSA.Bytes := fun r s =>
    rho ++ MLDSA.FIPS204.IntegerToBytes s 1 ++ MLDSA.FIPS204.IntegerToBytes r 1
  obtain ⟨t, ht⟩ := exists_bound (fun (x : Nat × Nat) a => ∀ c,
      MLDSA.FIPS204.RejNTTPoly (MLDSA.FIPS204.shake a c) (seed x.1 x.2) = some (g x.1 x.2))
    ((List.range p.k).flatMap fun r => (List.range p.l).map fun s => (r, s)) (by
      intro x hx
      simp only [List.mem_flatMap, List.mem_map, List.mem_range] at hx
      obtain ⟨r, hr, s, hs, rfl⟩ := hx
      have hr' : r < (PS p).k := by rw [PS_k]; exact hr
      have hs' : s < (PS p).ℓ := by rw [PS_l]; exact hs
      obtain ⟨t, ht⟩ := rejNTTPoly_bwd (seed r s) _ (seed_eq rho ρ hρ r s) _ (h ⟨r, hr'⟩ ⟨s, hs'⟩)
      refine ⟨t, fun a ha c => ?_⟩
      rw [ht a ha c]
      simp only [g, dif_pos (And.intro hr' hs')]
      rfl)
  refine ⟨t, fun a ha c => ?_⟩
  unfold MLDSA.FIPS204.ExpandA
  rw [mapM_of_forall _ (fun r => (List.range p.l).map (g r)) _ (fun r hr => mapM_of_forall _ _ _ (fun s hs =>
    ht a ha (r, s) (by
      simp only [List.mem_flatMap, List.mem_map]
      exact ⟨r, hr, s, hs, rfl⟩) c))]
  rfl

end L7
