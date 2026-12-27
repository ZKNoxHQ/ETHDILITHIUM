import L7.Arith
import L7.Hint
/-! Algorithms 3 and 8 of FIPS 204: ZKNOX's `Verify` against Anthropic's `ML_DSA.Verify`. -/
namespace L7
open Standards Standards.Fips204

theorem PS_beta (p : MLDSA.Level) : β (P := PS p) = p.beta := by cases p <;> rfl

theorem pkLength_eq (p : MLDSA.Level) :
    MLDSA.FIPS204.pkLength p = 32 + 32 * @ParameterSet.k (PS p) * (bitlen (q - 1) - d) := by cases p <;> decide
theorem sigLength_eq (p : MLDSA.Level) :
    MLDSA.FIPS204.sigLength p = @ParameterSet.lam (PS p) / 4 + @ParameterSet.ℓ (PS p) * 32 *
      (1 + bitlen (@ParameterSet.γ₁ (PS p) - 1)) + @ParameterSet.ω (PS p) + @ParameterSet.k (PS p) := by
  cases p <;> decide

theorem mod_val_int (w : Int) : (((w mod q).val : Nat) : Int) = w % (MLDSA.q : Int) := by
  rw [val_mod]
  have : (0 : Int) ≤ w % (q : Int) := Int.emod_nonneg _ (by decide)
  rw [Int.toNat_of_nonneg this]; rfl

/-- μ of line 7 of Algorithm 8, with tr of line 6. -/
theorem mu_eq {n : Nat} (pk M' : MLDSA.Bytes) (pkA : 𝔹 n) (hpk : pkA.toList = bvs pk) :
    bvs (MLDSA.FIPS204.H (MLDSA.FIPS204.H pk 64 ++ M') 64) =
      (H.bits ((Fips204.BytesToBits (H pkA.toList 64).toList).toList ++ (Fips204.BytesToBits (bvs M')).toList) 64).toList := by
  rw [MLDSA.FIPS204.H, H_bits_eq, BytesToBits_eq, bvs_append, Fips204.BytesToBits_eq, Fips204.BytesToBits_eq,
    bitsOfBytesLsb, bitsOfBytesLsb, bitsOfBytesLsb, List.flatMap_append, H_eq, hpk]

/-- The norm check of line 13 of Algorithm 8. -/
theorem normBelow_eq (p : MLDSA.Level) (z : List (Array Int)) (zA : Vector R (PS p).ℓ)
    (hz : ∀ (i : Fin (PS p).ℓ) (x : Nat) (hx : x < 256), MLDSA.FIPS204.coeff (z.getD i.val #[]) x = zA[i][x])
    (hr : ∀ i : Fin (PS p).ℓ, Within (-((PS p).γ₁ - 1 : Nat)) (PS p).γ₁ zA[i]) :
    (MLDSA.FIPS204.normBelow p z (p.gamma1 - p.beta) = true) ↔ ‖zA‖∞ < (PS p).γ₁ - β (P := PS p) := by
  have pos : 0 < (PS p).γ₁ - β (P := PS p) := by cases p <;> decide
  have hg : (PS p).γ₁ ≤ 2 ^ 19 := by cases p <;> decide
  rw [norm_lt_iff _ pos, PS_gamma1, PS_beta]
  unfold MLDSA.FIPS204.normBelow
  simp only [List.all_eq_true, List.mem_range, decide_eq_true_eq]
  constructor
  · intro h i
    rw [norm_lt_iff _ (by rw [← PS_gamma1, ← PS_beta]; exact pos)]
    intro j
    have := h i.val (PS_l p ▸ i.isLt) j.val j.isLt
    rw [hz i j.val j.isLt] at this
    have hb := hr i j
    rw [norm_int]
    unfold MLDSA.FIPS204.normZq MLDSA.FIPS204.modpm at this
    simp only [Fin.getElem_fin] at this hb ⊢
    unfold MLDSA.q at this
    rw [PS_gamma1] at hb hg
    split at this <;> omega
  · intro h i hi j hj
    have := (norm_lt_iff _ (by rw [← PS_gamma1, ← PS_beta]; exact pos)).1 (h ⟨i, PS_l p ▸ hi⟩) ⟨j, hj⟩
    rw [norm_int] at this
    have hb := hr ⟨i, PS_l p ▸ hi⟩ ⟨j, hj⟩
    rw [hz ⟨i, PS_l p ▸ hi⟩ j hj]
    unfold MLDSA.FIPS204.normZq MLDSA.FIPS204.modpm
    simp only [Fin.getElem_fin] at this hb ⊢
    unfold MLDSA.q
    rw [PS_gamma1] at hb hg
    split <;> omega

theorem useHint_bool (p : MLDSA.Level) (b : Bool) (r : Z q) :
    MLDSA.FIPS204.UseHint p b (r.val : Int) = UseHint (P := PS p) b r := by
  rw [useHint_eq]; cases b <;> rfl

/-- Lines 10 to 13 of Algorithm 8. -/
theorem final_eq (p : MLDSA.Level) (a c : Nat) (pk M' : MLDSA.Bytes) (pkA : PublicKey (P := PS p))
    (hpk : pkA.toList = bvs pk) (cT : MLDSA.Bytes) (ctA : 𝔹 ((PS p).lam / 4)) (hc : ctA.toList = bvs cT)
    (z : List (Array Int)) (zA : Vector R (PS p).ℓ)
    (hz : ∀ (i : Fin (PS p).ℓ) (x : Nat) (hx : x < 256), MLDSA.FIPS204.coeff (z.getD i.val #[]) x = zA[i][x])
    (hr : ∀ i : Fin (PS p).ℓ, Within (-((PS p).γ₁ - 1 : Nat)) (PS p).γ₁ zA[i])
    (rows : List (Nat → Bool)) (hA : Vector R₂ (PS p).k)
    (hrows : ∀ (i : Fin (PS p).k) (j : Fin 256), rows.getD i.val (fun _ => false) j.val = hA[i][j])
    (W : Vector Rq (PS p).k) (wZ : List (Array Int)) (hW : ∀ i : Fin (PS p).k, Rel (wZ.getD i.val #[]) W[i])
    (prf : ∀ i : Fin (PS p).k, Within 0 ((q - 1) / (2 * (PS p).γ₂) - 1 : Nat) (UseHint.vec (P := PS p) hA W)[i]) :
    decide (‖zA‖∞ < (PS p).γ₁ - β (P := PS p) ∧
      ctA = H ((H.bits ((Fips204.BytesToBits (H pkA.toList 64).toList).toList ++
              (Fips204.BytesToBits (bvs M')).toList) 64).toList ++
              (w1Encode (P := PS p) (UseHint.vec (P := PS p) hA W) prf).toList) ((PS p).lam / 4)) =
    (MLDSA.FIPS204.normBelow p z (p.gamma1 - p.beta) &&
      decide (cT = (MLDSA.FIPS204.shake a c).hash ((MLDSA.FIPS204.shake a c).hash
        ((MLDSA.FIPS204.shake a c).hash pk 64 ++ M') 64 ++
          MLDSA.FIPS204.w1Encode p ((List.range p.k).map fun i => MLDSA.FIPS204.poly fun n =>
            MLDSA.FIPS204.UseHint p (rows.getD i (fun _ => false) n) (MLDSA.FIPS204.coeff (wZ.getD i #[]) n)))
        (MLDSA.FIPS204.lambda p / 4))) := by
  -- lines 10 and 11: w1'
  have hw1 : ∀ (i : Fin (PS p).k) (x : Nat) (hx : x < 256), MLDSA.FIPS204.coeff
      (((List.range p.k).map fun i => MLDSA.FIPS204.poly fun n =>
        MLDSA.FIPS204.UseHint p (rows.getD i (fun _ => false) n) (MLDSA.FIPS204.coeff (wZ.getD i #[]) n)).getD
          i.val #[]) x = (UseHint.vec (P := PS p) hA W)[i][x] := by
    intro i x hx
    have hi : i.val < p.k := PS_k p ▸ i.isLt
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi, Option.map_some,
      Option.getD_some, coeff_poly _ x hx, rel_getD (hW i) x hx, hrows i ⟨x, hx⟩, useHint_bool]
    simp [UseHint.vec]
  -- line 12: c̃'
  have hcT : bvs (MLDSA.FIPS204.H (MLDSA.FIPS204.H (MLDSA.FIPS204.H pk 64 ++ M') 64 ++
      MLDSA.FIPS204.w1Encode p ((List.range p.k).map fun i => MLDSA.FIPS204.poly fun n =>
        MLDSA.FIPS204.UseHint p (rows.getD i (fun _ => false) n) (MLDSA.FIPS204.coeff (wZ.getD i #[]) n)))
      (MLDSA.FIPS204.lambda p / 4)) =
      (H ((H.bits ((Fips204.BytesToBits (H pkA.toList 64).toList).toList ++
        (Fips204.BytesToBits (bvs M')).toList) 64).toList ++
        (w1Encode (P := PS p) (UseHint.vec (P := PS p) hA W) prf).toList) ((PS p).lam / 4)).toList := by
    rw [H_eq, bvs_append, mu_eq pk M' pkA hpk, w1Encode_eq p _ _ hw1, PS_lam]
  rw [Bool.eq_iff_iff]
  simp only [decide_eq_true_eq, Bool.and_eq_true]
  refine and_congr (normBelow_eq p z _ hz hr).symm ?_
  show _ ↔ cT = MLDSA.FIPS204.H (MLDSA.FIPS204.H (MLDSA.FIPS204.H pk 64 ++ M') 64 ++ _) _
  rw [← Vector.toList_inj, hc]
  constructor
  · intro e; exact bvs_inj (e.trans hcT.symm)
  · intro e; rw [e]; exact hcT

theorem internal_fwd (p : MLDSA.Level) (a c : Nat) (pk M' sig : MLDSA.Bytes) (pkA : PublicKey (P := PS p))
    (sigA : Signature (P := PS p)) (hpk : pkA.toList = bvs pk) (hsig : sigA.toList = bvs sig) (b : Bool)
    (h : MLDSA.FIPS204.Verify_internal p (MLDSA.FIPS204.shake a c) pk M' sig = some b) :
    ML_DSA.Verify_internal (P := PS p) pkA (Fips204.BytesToBits (bvs M')).toList sigA = some b := by
  have lpk : pk.length = MLDSA.FIPS204.pkLength p := by rw [length_of_bvs pk pkA hpk, pkLength_eq]
  have lsig : sig.length = MLDSA.FIPS204.sigLength p := by rw [length_of_bvs sig sigA hsig, sigLength_eq]
  unfold MLDSA.FIPS204.Verify_internal at h
  rw [if_neg (by omega)] at h
  simp only [ML_DSA.Verify_internal, ML_DSA.Verify_μ]
  obtain ⟨hρ, ht⟩ := pkDecode_eq p pk pkA hpk
  have hc := sigDecode_c p sig sigA hsig
  have hz := sigDecode_z p sig sigA hsig
  obtain ⟨hn, hh⟩ := sigDecode_h p sig sigA hsig
  generalize hdz : MLDSA.FIPS204.sigDecode p sig = dz at h hc hz hn hh
  generalize hdp : MLDSA.FIPS204.pkDecode p pk = dp at h hρ ht
  obtain ⟨cT, z, hz'⟩ := dz
  obtain ⟨rho, t1⟩ := dp
  simp only at h hc hz hn hh hρ ht
  cases hz' with
  | none =>
    rw [hn.1 rfl]
    simp only [Option.some.injEq] at h
    subst h; rfl
  | some rows =>
    obtain ⟨hA, ehA⟩ := Option.ne_none_iff_exists'.1 (fun e => absurd (hn.2 e) (by simp))
    have hrows := hh rows hA rfl ehA
    rw [ehA]
    simp only at h
    cases hE : MLDSA.FIPS204.ExpandA p (MLDSA.FIPS204.shake a c) rho with
    | none => rw [hE] at h; cases h
    | some AHat =>
      rw [hE] at h
      obtain ⟨Â, hÂ, hAr⟩ := expandA_fwd p a c rho _ hρ AHat hE
      cases hS : MLDSA.FIPS204.SampleInBall p (MLDSA.FIPS204.shake a c) cT with
      | none => rw [hS] at h; simp only at h; cases h
      | some cz =>
        rw [hS] at h
        obtain ⟨cA, hcA, rfl⟩ := sampleInBall_fwd p a c cT _ hc cz hS
        simp only [Option.some.injEq] at h
        subst h
        simp only [hÂ, hcA, Option.bind_eq_bind, Option.bind_some, Option.pure_def, Option.some.injEq]
        -- lengths of the lists of ZKNOX
        have hzl : z.length = p.l := by
          have := congrArg (fun d => d.2.1.length) hdz
          simpa [MLDSA.FIPS204.sigDecode] using this.symm
        have htl : t1.length = p.k := by
          have := congrArg (fun d => d.2.length) hdp
          simpa [MLDSA.FIPS204.pkDecode] using this.symm
        -- line 9: the NTTs
        have hv : ∀ j : Fin (PS p).ℓ, Rel ((z.map MLDSA.FIPS204.NTT).getD j.val #[])
            ((Fips204.cast (sigDecode (P := PS p) sigA).2.1).map NTT)[j] := by
          intro j
          have hj : j.val < z.length := hzl ▸ PS_l p ▸ j.isLt
          rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_eq_getElem hj, Option.map_some,
            Option.getD_some, Fin.getElem_fin, Vector.getElem_map]
          refine ntt_eq _ _ fun x hx => ?_
          have := hz j x hx
          rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hj, Option.getD_some] at this
          rw [this]
          simp only [Fips204.cast, R.cast, Vector.getElem_map, Fin.getElem_fin]
          rw [mod_val_int]
        have hcH : Rel (MLDSA.FIPS204.NTT cA.toArray) (NTT cA.cast) := by
          refine ntt_eq _ _ fun x hx => ?_
          simp only [R.cast, Vector.getElem_map]
          rw [mod_val_int]
          unfold MLDSA.FIPS204.coeff
          simp [Array.getD_eq_getD_getElem?, hx]
        have htH : ∀ i : Fin (PS p).k, Rel ((t1.map fun t => MLDSA.FIPS204.NTT (MLDSA.FIPS204.poly fun n =>
            MLDSA.FIPS204.coeff t n * 2 ^ MLDSA.FIPS204.d)).getD i.val #[])
            ((Fips204.cast ((pkDecode (P := PS p) pkA).2.map (·.map (· * 2 ^ d)))).map NTT)[i] := by
          intro i
          have hi : i.val < t1.length := htl ▸ PS_k p ▸ i.isLt
          rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_eq_getElem hi, Option.map_some,
            Option.getD_some, Fin.getElem_fin, Vector.getElem_map]
          refine ntt_eq _ _ fun x hx => ?_
          have := ht i x hx
          rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi, Option.getD_some] at this
          rw [coeff_poly _ x hx, this]
          simp only [Fips204.cast, R.cast, Vector.getElem_map, Fin.getElem_fin]
          rw [mod_val_int]; rfl
        have hM : ∀ (i : Fin (PS p).k) (j : Fin (PS p).ℓ), Rel (MLDSA.FIPS204.entry AHat i j) Â[i][j] :=
          fun i j => rel_entry AHat i j _ (hAr i j)
        -- line 9: w'Approx
        have hW : ∀ i : Fin (PS p).k, Rel (((List.range p.k).map fun i => MLDSA.FIPS204.NTTinv
            (MLDSA.FIPS204.SubNTT ((MLDSA.FIPS204.MatrixVectorNTT p (MLDSA.FIPS204.entry AHat)
              (z.map MLDSA.FIPS204.NTT)).getD i #[]) (MLDSA.FIPS204.MultiplyNTT (MLDSA.FIPS204.NTT cA.toArray)
                ((t1.map fun t => MLDSA.FIPS204.NTT (MLDSA.FIPS204.poly fun n =>
                  MLDSA.FIPS204.coeff t n * 2 ^ MLDSA.FIPS204.d)).getD i #[])))).getD i.val #[])
            ((MatrixVectorNTT Â ((Fips204.cast (sigDecode (P := PS p) sigA).2.1).map NTT) -
              ScalarVectorNTT (NTT cA.cast) ((Fips204.cast ((pkDecode (P := PS p) pkA).2.map (·.map (· * 2 ^ d)))).map NTT)).map
                NTTinv)[i] := by
          intro i
          have hi : i.val < p.k := PS_k p ▸ i.isLt
          rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi, Option.map_some,
            Option.getD_some, Fin.getElem_fin, Vector.getElem_map, Vector.getElem_sub, getElem_ScalarVectorNTT]
          exact nttInv_eq _ _ (rel_sub (rel_matrixVector p _ _ Â _ hM hv i) (rel_mul hcH (htH i)))
        exact final_eq p a c pk M' pkA hpk cT _ hc z _ hz (sigDecode_range (P := PS p) sigA) rows hA hrows _ _ hW _
end L7

namespace L7
open Standards Standards.Fips204

theorem first_toList {α : Type} (s : Nat) (X : List α) (h : s ≤ X.length) (e : X.length = s) :
    (first s X h).toList = X := by
  simp [first, List.take_of_length_le (Nat.le_of_eq e)]

/-- M' of line 5 of Algorithm 3. -/
theorem formatted_eq (ctx M : MLDSA.Bytes) :
    formatted 0 (bvs ctx) (Fips204.BytesToBits (bvs M)).toList =
      (Fips204.BytesToBits (bvs (MLDSA.FIPS204.IntegerToBytes 0 1 ++ MLDSA.FIPS204.IntegerToBytes ctx.length 1 ++
        ctx ++ M))).toList := by
  simp only [formatted, Fips204.BytesToBits_eq, bvs_append, IntegerToBytes_one, bvs_length, bitsOfBytesLsb,
    List.flatMap_append]

/-- Anthropic's verification of byte strings: Algorithm 3 behind the length check of 3.6.2, with the
message `M` given as the bits of its bytes. -/
def AVerify (p : MLDSA.Level) (pk M sig ctx : MLDSA.Bytes) : IfEnds Bool :=
  LengthChecked (P := PS p) (fun pkA σA => ML_DSA.Verify (P := PS p) pkA (Fips204.BytesToBits (bvs M)).toList σA (bvs ctx))
    (bvs pk) (bvs sig)

/-- **Forward direction.** When ZKNOX's Algorithm 3 ends with the budgets `a` (SHAKE128 blocks per ExpandA seed)
and `c` (SHAKE256 blocks for SampleInBall), Anthropic's ends with the same verdict. -/
theorem verify_fwd (p : MLDSA.Level) (a c : Nat) (pk M sig ctx : MLDSA.Bytes) (b : Bool)
    (h : MLDSA.FIPS204.Verify p (MLDSA.FIPS204.shake a c) pk M sig ctx = some b) :
    AVerify p pk M sig ctx = some b := by
  unfold MLDSA.FIPS204.Verify at h
  split at h
  · cases h
  next hctx =>
  unfold AVerify LengthChecked
  split
  next hl =>
    dsimp only
    rw [Verify_eq (P := PS p), if_neg (by simpa using hctx), formatted_eq]
    exact internal_fwd p a c pk _ sig _ _ (first_toList _ _ _ (by simpa using hl.1))
      (first_toList _ _ _ (by simpa using hl.2)) b h
  next hl =>
    dsimp only at h
    unfold MLDSA.FIPS204.Verify_internal at h
    rw [if_pos (by rw [pkLength_eq, sigLength_eq]; simp only [bvs_length] at hl; omega)] at h
    exact h

theorem verify_some (p : MLDSA.Level) (pk M sig ctx : MLDSA.Bytes) (hctx : ctx.length ≤ 255) (b : Bool)
    (h : AVerify p pk M sig ctx = some b) :
    ∃ a c, (MLDSA.FIPS204.Verify p (MLDSA.FIPS204.shake a c) pk M sig ctx).isSome := by
  unfold MLDSA.FIPS204.Verify
  simp only [show ¬ ctx.length > 255 by omega, if_false]
  unfold MLDSA.FIPS204.Verify_internal
  by_cases hl : pk.length ≠ MLDSA.FIPS204.pkLength p ∨ sig.length ≠ MLDSA.FIPS204.sigLength p
  · exact ⟨0, 0, by rw [if_pos hl]; rfl⟩
  simp only [if_neg hl]
  unfold AVerify LengthChecked at h
  rw [dif_pos (by rw [pkLength_eq, sigLength_eq] at hl; simp only [bvs_length]; omega)] at h
  dsimp only at h
  rw [Verify_eq (P := PS p), if_neg (by simp; omega)] at h
  simp only [ML_DSA.Verify_internal, ML_DSA.Verify_μ] at h
  rw [pkLength_eq, sigLength_eq] at hl
  have e1 : (bvs pk).length = 32 + 32 * (PS p).k * (bitlen (q - 1) - d) := by simp only [bvs_length]; omega
  have e2 : (bvs sig).length = (PS p).lam / 4 + (PS p).ℓ * 32 * (1 + bitlen ((PS p).γ₁ - 1)) + (PS p).ω + (PS p).k := by
    simp only [bvs_length]; omega
  have hpk := first_toList _ (bvs pk) (Nat.le_of_eq e1.symm) e1
  have hsig := first_toList _ (bvs sig) (Nat.le_of_eq e2.symm) e2
  generalize first _ (bvs pk) _ = pkA at h hpk
  generalize first _ (bvs sig) _ = sigA at h hsig
  obtain ⟨hρ, -⟩ := pkDecode_eq p pk pkA hpk
  have hc := sigDecode_c p sig sigA hsig
  obtain ⟨hn, -⟩ := sigDecode_h p sig sigA hsig
  generalize hdz : MLDSA.FIPS204.sigDecode p sig = dz at hc hn
  generalize hdp : MLDSA.FIPS204.pkDecode p pk = dp at hρ
  obtain ⟨cT, z, hz'⟩ := dz
  obtain ⟨rho, t1⟩ := dp
  simp only at hc hn hρ ⊢
  cases hz' with
  | none => exact ⟨0, 0, rfl⟩
  | some rows =>
    obtain ⟨hA, ehA⟩ := Option.ne_none_iff_exists'.1 (fun e => absurd (hn.2 e) (by simp))
    rw [ehA] at h
    simp only [Option.bind_eq_bind, Option.pure_def, Option.bind_eq_some_iff] at h
    obtain ⟨Â, hÂ, cA, hcA, -⟩ := h
    obtain ⟨t1', ht1⟩ := expandA_bwd p rho _ hρ Â hÂ
    obtain ⟨t2, ht2⟩ := sampleInBall_bwd p cT _ hc cA hcA
    refine ⟨t1', t2, ?_⟩
    obtain ⟨AHat, hE⟩ := Option.isSome_iff_exists.1 (ht1 t1' (Nat.le_refl _) t2)
    simp only [hE, ht2 t2 (Nat.le_refl _) t1', Option.isSome_some]

/-- **Backward direction.** When Anthropic's Algorithm 3 ends with `b` and `ctx` has at most 255 bytes,
ZKNOX's ends with `b` for some budgets. -/
theorem verify_bwd (p : MLDSA.Level) (pk M sig ctx : MLDSA.Bytes) (hctx : ctx.length ≤ 255) (b : Bool)
    (h : AVerify p pk M sig ctx = some b) :
    ∃ a c, MLDSA.FIPS204.Verify p (MLDSA.FIPS204.shake a c) pk M sig ctx = some b := by
  obtain ⟨a, c, hs⟩ := verify_some p pk M sig ctx hctx b h
  obtain ⟨b', hb'⟩ := Option.isSome_iff_exists.1 hs
  have := verify_fwd p a c pk M sig ctx b' hb'
  rw [h] at this
  cases this
  exact ⟨a, c, hb'⟩

/-- **The two transcriptions agree** for every parameter set and every input with `|ctx| ≤ 255`:
ZKNOX's verdict (Algorithm 3 ends with `b` for some XOF budgets) is Anthropic's verdict. -/
theorem verdict_iff (p : MLDSA.Level) (pk M sig ctx : MLDSA.Bytes) (hctx : ctx.length ≤ 255) (b : Bool) :
    MLDSA.FIPS204.Verdict p pk M sig ctx b ↔ AVerify p pk M sig ctx = some b :=
  ⟨fun ⟨a, c, h⟩ => verify_fwd p a c pk M sig ctx b h, verify_bwd p pk M sig ctx hctx b⟩

/-- **The one difference**, for `|ctx| > 255` (Algorithm 3, lines 1 to 3, "return ⊥"): ZKNOX returns ⊥
(`none`) whatever the budgets, Anthropic returns `false`. -/
theorem ctx_long (p : MLDSA.Level) (pk M sig ctx : MLDSA.Bytes) (hctx : ctx.length > 255) :
    (∀ a c, MLDSA.FIPS204.Verify p (MLDSA.FIPS204.shake a c) pk M sig ctx = none) ∧
      AVerify p pk M sig ctx = some false := by
  refine ⟨fun a c => by unfold MLDSA.FIPS204.Verify; rw [if_pos hctx], ?_⟩
  unfold AVerify LengthChecked
  split
  · dsimp only
    rw [Verify_eq (P := PS p), if_pos (by simpa using hctx)]
  · rfl

end L7