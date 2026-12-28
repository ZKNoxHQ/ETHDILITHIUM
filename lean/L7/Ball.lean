/- SPDX-License-Identifier: MIT -/
import L7.Sample

/-!
# L7.4: SampleInBall (Algorithm 29)

ZKNOX reads 136·c bytes of the SHAKE256 stream; Anthropic reads the unbounded stream. A polynomial of
ZKNOX (`Array Int`) is the array of the Anthropic vector (`R = Vector Int 256`).
-/

namespace L7

open Standards Standards.Fips204

/-- Line 7 to 10 of Algorithm 29 in ZKNOX: the bytes skipped, then the byte taken. -/
theorem squeezeIndex_some (i : Nat) : ∀ (ctx : MLDSA.Bytes) (j : Nat) (rest : MLDSA.Bytes),
    MLDSA.FIPS204.squeezeIndex i ctx = some (j, rest) →
      ∃ pre b, ctx = pre ++ b :: rest ∧ j = b.toNat ∧ b.toNat ≤ i ∧ ∀ x ∈ pre, i < x.toNat
  | [], _, _, h => by simp [MLDSA.FIPS204.squeezeIndex] at h
  | x :: ctx, j, rest, h => by
    simp only [MLDSA.FIPS204.squeezeIndex] at h
    split at h
    · obtain ⟨pre, b, h1, h2, h3, h4⟩ := squeezeIndex_some i ctx j rest h
      refine ⟨x :: pre, b, by simp [h1], h2, h3, ?_⟩
      intro y hy
      rcases List.mem_cons.mp hy with rfl | hy
      · omega
      · exact h4 y hy
    · simp only [Option.some.injEq, Prod.mk.injEq] at h
      obtain ⟨rfl, rfl⟩ := h
      exact ⟨[], x, rfl, rfl, by omega, by simp⟩

theorem sign_eq (b : Bool) : ((if b then -1 else 1 : Int)) = (-1) ^ b.toNat := by cases b <;> rfl

section
variable (p : MLDSA.Level) (h : Bits)

theorem place_skip (cA : R) (i : Nat) (x : UInt8) (hx : i < x.toNat) :
    place (P := PS p) h (cA, i) (bv x) = (cA, i) := by
  unfold place
  rw [dif_neg]
  simp only [toNat_bv]
  omega

theorem place_done : ∀ (L : Standards.Bytes) (cA : R), L.foldl (place (P := PS p) h) (cA, 256) = (cA, 256)
  | [], _ => rfl
  | x :: L, cA => by
    rw [List.foldl_cons]
    unfold place
    rw [dif_neg (by omega)]
    exact place_done L cA

theorem skips : ∀ (pre : MLDSA.Bytes) (cA : R) (i : Nat), (∀ x ∈ pre, i < x.toNat) →
    (pre.map bv).foldl (place (P := PS p) h) (cA, i) = (cA, i)
  | [], _, _, _ => rfl
  | x :: pre, cA, i, hp => by
    rw [List.map_cons, List.foldl_cons, place_skip p h cA i x (hp x (List.mem_cons_self ..))]
    exact skips pre cA i (fun y hy => hp y (List.mem_cons_of_mem _ hy))

theorem set_toArray (cA : R) (i : Nat) (hi : i < 256) (v : Int) :
    cA.toArray.setIfInBounds i v = (cA.set i v hi).toArray := by
  simp [Vector.set, Array.setIfInBounds, hi]

theorem coeff_toArray (cA : R) (j : Nat) (hj : j < 256) : MLDSA.FIPS204.coeff cA.toArray j = cA[j] := by
  simp [MLDSA.FIPS204.coeff, Array.getD_eq_getD_getElem?, hj]

/-- One byte taken: the step of ZKNOX is `place`. -/
theorem place_take (cA : R) (i : Nat) (hi : i < 256) (b : UInt8) (hb : b.toNat ≤ i) :
    place (P := PS p) h (cA, i) (bv b) =
      ((cA.set i cA[b.toNat] hi).set b.toNat ((-1) ^ (h.getD (i + (PS p).τ - 256) false).toNat) (by omega), i + 1) := by
  unfold place
  rw [dif_pos (by simp only [toNat_bv]; omega)]
  rfl

theorem tau_eq : (PS p).τ = p.tau := by cases p <;> rfl

/-- **ZKNOX's loop ⇒ Anthropic's fold.** -/
theorem ballFor_sound : ∀ (n i : Nat) (ctx : MLDSA.Bytes) (cA : R) (c' : Array Int), i + n = 256 →
    MLDSA.FIPS204.ballFor h p.tau n i ctx cA.toArray = some c' →
      ∃ m ≤ ctx.length, ∃ cA' : R, c' = cA'.toArray ∧
        ((ctx.take m).map bv).foldl (place (P := PS p) h) (cA, i) = (cA', 256)
  | 0, i, ctx, cA, c', hn, hb => by
    simp only [MLDSA.FIPS204.ballFor, Option.some.injEq] at hb
    subst hb
    exact ⟨0, by omega, cA, rfl, by simp; omega⟩
  | n + 1, i, ctx, cA, c', hn, hb => by
    simp only [MLDSA.FIPS204.ballFor] at hb
    split at hb
    · simp at hb
    · next j rest hs =>
      obtain ⟨pre, b, rfl, rfl, hbi, hpre⟩ := squeezeIndex_some i ctx _ _ hs
      have hi : i < 256 := by omega
      rw [coeff_toArray _ _ (by omega), set_toArray _ _ hi, set_toArray _ _ (by omega), sign_eq] at hb
      obtain ⟨m, hm, cA', h1, h2⟩ := ballFor_sound n (i + 1) rest _ c' (by omega) hb
      refine ⟨pre.length + 1 + m, by simp; omega, cA', h1, ?_⟩
      rw [show pre.length + 1 + m = pre.length + (m + 1) by omega, List.take_length_add_append,
        List.take_succ_cons, List.map_append, List.foldl_append, skips p h pre cA i hpre, List.map_cons,
        List.foldl_cons, place_take p h cA i hi b hbi, tau_eq]
      exact h2
/-- **Anthropic's fold ⇒ ZKNOX's loop**, on any stream that starts with the bytes of the fold. -/
theorem ballFor_complete : ∀ (L : Standards.Bytes) (n i : Nat) (ctx : MLDSA.Bytes) (cA cA' : R), i + n = 256 →
    (ctx.take L.length).map bv = L → L.foldl (place (P := PS p) h) (cA, i) = (cA', 256) →
      MLDSA.FIPS204.ballFor h p.tau n i ctx cA.toArray = some cA'.toArray
  | L, 0, i, ctx, cA, cA', hn, _, hf => by
    have hi : i = 256 := by omega
    subst hi
    rw [place_done] at hf
    cases hf
    rfl
  | [], n + 1, i, ctx, cA, cA', hn, _, hf => by
    simp only [List.foldl_nil, Prod.mk.injEq] at hf
    omega
  | b :: L, n + 1, i, ctx, cA, cA', hn, hc, hf => by
    match ctx, hc with
    | [], hc => simp at hc
    | x :: ctx, hc0 =>
      simp only [List.length_cons, List.take_succ_cons, List.map_cons, List.cons.injEq] at hc0
      obtain ⟨rfl, hc1⟩ := hc0
      rw [List.foldl_cons] at hf
      by_cases hx : i < x.toNat
      · rw [place_skip p h cA i x hx] at hf
        have e : MLDSA.FIPS204.ballFor h p.tau (n + 1) i (x :: ctx) cA.toArray =
            MLDSA.FIPS204.ballFor h p.tau (n + 1) i ctx cA.toArray := by
          simp only [MLDSA.FIPS204.ballFor, MLDSA.FIPS204.squeezeIndex, if_pos hx]
        rw [e]
        exact ballFor_complete L (n + 1) i ctx cA cA' hn hc1 hf
      · have hi : i < 256 := by omega
        rw [place_take p h cA i hi x (by omega), tau_eq] at hf
        simp only [MLDSA.FIPS204.ballFor, MLDSA.FIPS204.squeezeIndex, if_neg hx]
        rw [coeff_toArray _ _ (by omega), set_toArray _ _ hi, set_toArray _ _ (by omega), sign_eq]
        exact ballFor_complete L n (i + 1) ctx _ cA' (by omega) hc1 hf

end

theorem poly_zero : MLDSA.FIPS204.poly (fun _ => 0) = (0 : R).toArray := by
  apply Array.ext (by simp [MLDSA.FIPS204.poly])
  intro i h1 h2
  simp [MLDSA.FIPS204.poly]

theorem tau_le (p : MLDSA.Level) : p.tau ≤ 256 := by cases p <;> decide

/-- The ZKNOX ball stream, as bytes of Anthropic's H. -/
theorem ball_stream (a c : Nat) (rho : MLDSA.Bytes) :
    bvs ((MLDSA.FIPS204.shake a c).ball rho) = (List.range (136 * c)).map (stream H (bvs rho)) :=
  stream_H rho (136 * c)

theorem drop_take_stream (f : Nat → Byte) (N m : Nat) (hm : 8 + m ≤ N) :
    (((List.range N).map f).drop 8).take m = (List.range m).map fun t => f (8 + t) := by
  apply List.ext_getElem (by simp; omega)
  intro i h1 h2
  simp

theorem take_stream (f : Nat → Byte) (N : Nat) (hm : 8 ≤ N) :
    ((List.range N).map f).take 8 = (List.range 8).map f := by
  apply List.ext_getElem (by simp; omega)
  intro i h1 h2
  simp

theorem H8 (ρ : Standards.Bytes) : (H ρ 8).toList = (List.range 8).map (stream H ρ) :=
  List.ext_getElem (by simp) (by simp [Extendable.getElem])

/-- **SampleInBall, ZKNOX ⇒ Anthropic.** -/
theorem sampleInBall_fwd (p : MLDSA.Level) (a c : Nat) (rho : MLDSA.Bytes) (ρ : 𝔹 ((PS p).lam / 4))
    (hρ : ρ.toList = bvs rho) (cz : Array Int)
    (h : MLDSA.FIPS204.SampleInBall p (MLDSA.FIPS204.shake a c) rho = some cz) :
    ∃ cA, Fips204.SampleInBall (P := PS p) ρ = some cA ∧ cz = cA.toArray := by
  unfold MLDSA.FIPS204.SampleInBall at h
  have hs := ball_stream a c rho
  have hl : ((MLDSA.FIPS204.shake a c).ball rho).length = 136 * c := by
    rw [← bvs_length, hs]; simp
  generalize (MLDSA.FIPS204.shake a c).ball rho = ctx at h hs hl
  dsimp only at h
  split at h
  · simp at h
  · next h8 =>
    rw [poly_zero] at h
    obtain ⟨m, hm, cA', h1, h2⟩ := ballFor_sound p _ p.tau (256 - p.tau) _ _ _ (by have := tau_le p; omega) h
    refine ⟨cA', ?_, h1⟩
    rw [SampleInBall_eq_some (P := PS p)]
    refine ⟨m, ?_⟩
    rw [List.length_drop] at hm
    have e1 : List.map bv ((ctx.drop 8).take m) = (List.range m).map fun t => stream H ρ (8 + t) := by
      rw [List.map_take, List.map_drop, show ctx.map bv = bvs ctx from rfl, hs, hρ,
        drop_take_stream _ _ _ (by omega)]
    have e2 : MLDSA.FIPS204.BytesToBits (ctx.take 8) = (Fips204.BytesToBits (H ρ 8)).toList := by
      rw [L7.BytesToBits_eq, Fips204.BytesToBits_eq, bvs_take, hs, take_stream _ _ (by omega), H8, hρ]
    rw [e1, e2] at h2
    rw [tau_eq]
    exact h2

/-- **SampleInBall, Anthropic ⇒ ZKNOX**, from some budget on. -/
theorem sampleInBall_bwd (p : MLDSA.Level) (rho : MLDSA.Bytes) (ρ : 𝔹 ((PS p).lam / 4))
    (hρ : ρ.toList = bvs rho) (cA : R) (h : Fips204.SampleInBall (P := PS p) ρ = some cA) :
    ∃ t, ∀ c ≥ t, ∀ a, MLDSA.FIPS204.SampleInBall p (MLDSA.FIPS204.shake a c) rho = some cA.toArray := by
  rw [SampleInBall_eq_some (P := PS p)] at h
  obtain ⟨n, hn⟩ := h
  refine ⟨n + 8, fun c hc a => ?_⟩
  unfold MLDSA.FIPS204.SampleInBall
  have hs := ball_stream a c rho
  have hl : ((MLDSA.FIPS204.shake a c).ball rho).length = 136 * c := by
    rw [← bvs_length, hs]; simp
  generalize (MLDSA.FIPS204.shake a c).ball rho = ctx at hs hl
  dsimp only
  rw [if_neg (by omega), poly_zero]
  have e2 : MLDSA.FIPS204.BytesToBits (ctx.take 8) = (Fips204.BytesToBits (H ρ 8)).toList := by
    rw [L7.BytesToBits_eq, Fips204.BytesToBits_eq, bvs_take, hs, take_stream _ _ (by omega), H8, hρ]
  rw [e2]
  refine ballFor_complete p _ _ p.tau (256 - p.tau) _ _ _ (by have := tau_le p; omega) ?_ (by rw [← tau_eq]; exact hn)
  rw [List.length_map, List.length_range, List.map_take, List.map_drop, show ctx.map bv = bvs ctx from rfl, hs, hρ,
    drop_take_stream _ _ _ (by omega)]

end L7
