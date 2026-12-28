import Standards.Fips204.Lemmas.Hints
import Standards.Fips204.Lemmas.Packing

/-! Algorithms 22 to 28 of FIPS 204 undo each other, and formatted messages are unambiguous. Without Mathlib. -/
namespace Standards.Fips204
variable [P : ParameterSet]

omit P in
private theorem ofFn_eq {α : Type} {m : Nat} {x : Vector α m} {f : Fin m → α} (h : ∀ i, f i = x[i]) :
    Vector.ofFn f = x := by ext1 i hi; simpa using h ⟨i, hi⟩

private theorem pkDecode_append (ρ : 𝔹 32) (z : Vector (𝔹 (32 * (bitlen (q - 1) - d))) k) (h) :
    pkDecode ((ρ ++ z.flatten).cast h) = (ρ, .ofFn fun i => SimpleBitUnpack (2 ^ (bitlen (q - 1) - d) - 1) z[i]) := by
  simp only [pkDecode, split_append, parts_flatten]

private theorem skDecode_append (ρ K : 𝔹 32) (tr : 𝔹 64) (y : Vector (𝔹 (32 * bitlen (η + η))) ℓ)
    (z : Vector (𝔹 (32 * bitlen (η + η))) k) (w : Vector (𝔹 (32 * d)) k) (h) :
    skDecode ((ρ ++ K ++ tr ++ y.flatten ++ z.flatten ++ w.flatten).cast h) = (ρ, K, tr,
      .ofFn fun i => BitUnpack η η y[i], .ofFn fun i => BitUnpack η η z[i],
      .ofFn fun i => BitUnpack (2 ^ (d - 1) - 1) (2 ^ (d - 1)) w[i]) := by
  simp only [skDecode, split_append, split_append', parts_flatten]

private theorem sigDecode_append (ctilde : 𝔹 (lam / 4)) (x : Vector (𝔹 (32 * bitlen (γ₁ - 1 + γ₁))) ℓ) (y : 𝔹 (ω + k))
    (h) : sigDecode ((ctilde ++ x.flatten ++ y).cast h) =
      (ctilde, .ofFn fun i => BitUnpack (γ₁ - 1) γ₁ x[i], HintBitUnpack y) := by
  simp only [sigDecode, split_append, split_append', parts_flatten]

omit P in
private theorem unpack_ofFn {α β : Type} {m : Nat} (g : α → β) {f : Fin m → α} {x : Vector β m}
    (h : ∀ i, g (f i) = x[i]) : (Vector.ofFn fun i => g (Vector.ofFn f)[i]) = x :=
  ofFn_eq fun i => by simpa using h i

theorem pkDecode_pkEncode (ρ t₁ h) : pkDecode (pkEncode ρ t₁ h) = (ρ, t₁) :=
  (pkDecode_append ρ _ _).trans (congrArg _ (unpack_ofFn _ fun _ => SimpleBitUnpack_SimpleBitPack ..))

theorem skDecode_skEncode (ρ K tr s₁ s₂ t₀ h) : skDecode (skEncode ρ K tr s₁ s₂ t₀ h) = (ρ, K, tr, s₁, s₂, t₀) :=
  (skDecode_append ρ K tr _ _ _ sk_length.symm).trans (congrArg (ρ, K, tr, ·)
    (Prod.ext (unpack_ofFn _ fun _ => BitUnpack_BitPack ..)
    (Prod.ext (unpack_ofFn _ fun _ => BitUnpack_BitPack ..) (unpack_ofFn _ fun _ => BitUnpack_BitPack ..))))

theorem sigDecode_sigEncode (ctilde z h hz) : sigDecode (sigEncode ctilde z h hz) = (ctilde, z, some h) :=
  (sigDecode_append ctilde _ _ σ_length.symm).trans (congrArg (ctilde, ·)
    (Prod.ext (unpack_ofFn _ fun _ => BitUnpack_BitPack ..) (HintBitUnpack_HintBitPack ..)))

/-- The range that Algorithm 23 states. -/
theorem pkDecode_range (pk) (i : Fin k) : Within 0 (2 ^ (bitlen (q - 1) - d) - 1 : Nat) (pkDecode pk).2[i] := by
  simp only [pkDecode, Fin.getElem_fin, Vector.getElem_ofFn]
  exact SimpleBitUnpack_range_of_pow (e := 10) (by decide +kernel) (by decide +kernel) _

/-- The range that Algorithm 25 states for `t₀`. -/
theorem skDecode_range (sk) (i : Fin k) : Within (-2 ^ (d - 1) + 1) (2 ^ (d - 1)) (skDecode sk).2.2.2.2.2[i] := by
  simp only [skDecode, Fin.getElem_fin, Vector.getElem_ofFn]
  exact BitUnpack_range_of_pow (e := 13) (by decide) (by decide) _

private theorem mask_range (v) : Within (-(γ₁ - 1 : Nat)) γ₁ (BitUnpack (γ₁ - 1) γ₁ v) := by
  rcases P.range.2.2.1 with h | h
  · exact BitUnpack_range_of_pow (e := 18) (by omega) (by omega) v
  · exact BitUnpack_range_of_pow (e := 20) (by omega) (by omega) v

/-- The range that Algorithm 27 states. -/
theorem sigDecode_range (σ) (i : Fin ℓ) : Within (-(γ₁ - 1 : Nat)) γ₁ (sigDecode σ).2.1[i] := by
  simp only [sigDecode, Fin.getElem_fin, Vector.getElem_ofFn]; exact mask_range _

/-- The range that Algorithm 34 states. -/
theorem ExpandMask_range [Fips202.Functions] (ρ μ) (r : Fin ℓ) : Within (-(γ₁ - 1 : Nat)) γ₁ (ExpandMask ρ μ)[r] := by
  simp only [ExpandMask, Fin.getElem_fin, Vector.getElem_ofFn]; exact mask_range _

section
omit P
variable {α β : Type}

private theorem exists_append {n : Nat} (a b : Nat) (y : Vector α n) (h : a + b = n) :
    ∃ x : Vector α a, ∃ x' : Vector α b, y = (x ++ x').cast h :=
  ⟨_, _, by rw [append_split a b y h.symm]; rfl⟩

private theorem exists_parts (a m r : Nat) (y : Vector α (a + m * r)) :
    ∃ x : Vector α a, ∃ z : Vector (Vector α r) m, y = x ++ z.flatten :=
  ⟨_, _, by rw [flatten_parts, append_split a _ y rfl]; rfl⟩

private theorem ofFn_inj {m : Nat} {g : α → β} (inj : ∀ {a b}, g a = g b → a = b) {z z' : Vector α m}
    (e : (Vector.ofFn fun i : Fin m => g z[i]) = .ofFn fun i => g z'[i]) : z = z' :=
  Vector.ext fun i hi => inj (by simpa using congrArg (·[i]) e)
end

theorem pkDecode_inj {pk pk'} (e : pkDecode pk = pkDecode pk') : pk = pk' := by
  have parts (pk : PublicKey) : ∃ (ρ : 𝔹 32) (z : Vector (𝔹 (32 * (bitlen (q - 1) - d))) k),
      pk = (ρ ++ z.flatten).cast (by grind) := by
    obtain ⟨ρ, z, e⟩ := exists_parts 32 k _ (pk.cast (show _ = 32 + k * (32 * (bitlen (q - 1) - d)) by grind))
    exact ⟨ρ, z, e ▸ rfl⟩
  obtain ⟨_, _, rfl⟩ := parts pk
  obtain ⟨_, _, rfl⟩ := parts pk'
  simp only [pkDecode_append, Prod.mk.injEq] at e
  obtain ⟨rfl, e⟩ := e
  obtain rfl := ofFn_inj (g := SimpleBitUnpack _) SimpleBitUnpack_inj e
  rfl

theorem skDecode_inj {sk sk'} (e : skDecode sk = skDecode sk') : sk = sk' := by
  have parts (sk : PrivateKey) : ∃ (ρ K : 𝔹 32) (tr : 𝔹 64) (y : Vector (𝔹 (32 * bitlen (η + η))) ℓ)
      (z : Vector (𝔹 (32 * bitlen (η + η))) k) (w : Vector (𝔹 (32 * d)) k),
      sk = (ρ ++ K ++ tr ++ y.flatten ++ z.flatten ++ w.flatten).cast sk_length.symm := by
    obtain ⟨x, w, e⟩ := exists_parts _ _ _ (sk.cast sk_length)
    obtain ⟨x, z, rfl⟩ := exists_parts _ _ _ x
    obtain ⟨x, y, rfl⟩ := exists_parts _ _ _ x
    obtain ⟨x, tr, rfl⟩ := exists_append (32 + 32) 64 x rfl
    obtain ⟨ρ, K, rfl⟩ := exists_append 32 32 x rfl
    exact ⟨ρ, K, tr, y, z, w, (congrArg (Vector.cast sk_length.symm) e :)⟩
  obtain ⟨_, _, _, _, _, _, rfl⟩ := parts sk
  obtain ⟨_, _, _, _, _, _, rfl⟩ := parts sk'
  simp only [skDecode_append, Prod.mk.injEq] at e
  obtain ⟨rfl, rfl, rfl, e₁, e₂, e₃⟩ := e
  obtain rfl := ofFn_inj (g := BitUnpack _ _) BitUnpack_inj e₃
  rw [ofFn_inj BitUnpack_inj e₁, ofFn_inj BitUnpack_inj e₂]

/-- Two signatures that decode to the same values, with a hint that is accepted, are equal. -/
theorem sigDecode_inj {σ σ' ctilde z h} (e : sigDecode σ = (ctilde, z, some h))
    (e' : sigDecode σ' = (ctilde, z, some h)) : σ = σ' := by
  obtain ⟨σ, y, rfl⟩ := exists_append _ _ σ σ_length.symm
  obtain ⟨σ', y', rfl⟩ := exists_append _ _ σ' σ_length.symm
  obtain ⟨_, _, rfl⟩ := exists_parts _ _ _ σ
  obtain ⟨_, _, rfl⟩ := exists_parts _ _ _ σ'
  simp only [sigDecode_append, Prod.mk.injEq, HintBitUnpack_eq_some] at e e'
  rw [e.1, e'.1, ofFn_inj BitUnpack_inj (e.2.1.trans e'.2.1.symm), e.2.2.unique e'.2.2]

/-- Every string of the right length is the encoding of the key that it decodes to. -/
theorem pkEncode_pkDecode {pk ρ t₁} (e : pkDecode pk = (ρ, t₁)) (h) : pkEncode ρ t₁ h = pk :=
  pkDecode_inj ((pkDecode_pkEncode ..).trans e.symm)

/-- The same holds for private keys whose `s₁` and `s₂` are in range. -/
theorem skEncode_skDecode {sk ρ K tr s₁ s₂ t₀} (e : skDecode sk = (ρ, K, tr, s₁, s₂, t₀)) (h) :
    skEncode ρ K tr s₁ s₂ t₀ h = sk :=
  skDecode_inj ((skDecode_skEncode ..).trans e.symm)

/-- A signature whose hint is accepted is the encoding of what it decodes to. -/
theorem sigEncode_sigDecode {σ ctilde z h} (e : sigDecode σ = (ctilde, z, some h)) :
    ∃ hz, sigEncode ctilde z h hz = σ := by
  have range := sigDecode_range σ
  have ⟨hh, _⟩ := HintBitPack_HintBitUnpack (congrArg (·.2.2) e :)
  rw [e] at range
  exact ⟨⟨range, hh⟩, sigDecode_inj (sigDecode_sigEncode ..) e⟩

theorem w1Encode_inj {w w' h h'} (e : w1Encode w h = w1Encode w' h') : w = w' := by
  have e := congrArg (fun v => parts k _ (v.cast (show _ = k * (32 * bitlen ((q - 1) / (2 * γ₂) - 1)) by grind))) e
  simp only [w1Encode, Vector.cast_cast, Vector.cast_rfl, parts_flatten] at e
  ext1 i hi
  have := congrArg (fun v => SimpleBitUnpack _ v[i]) e
  simpa only [Vector.getElem_ofFn, SimpleBitUnpack_SimpleBitPack, Fin.getElem_fin] using this

omit P in
/-- `M'` in Algorithms 2 and 3 determines the context string and the message. -/
theorem formatted_inj {ctx ctx' : Bytes} {M M' : Bits} (h : ctx.length ≤ 255) (h' : ctx'.length ≤ 255)
    (e : (BytesToBits (IntegerToBytes 0 1 ++ IntegerToBytes ctx.length 1 ++ ctx) ++ M : Bits) =
      BytesToBits (IntegerToBytes 0 1 ++ IntegerToBytes ctx'.length 1 ++ ctx') ++ M') : ctx = ctx' ∧ M = M' := by
  simp only [BytesToBits_eq, bitsOfBytesLsb, List.flatMap_append, List.append_assoc, List.append_cancel_left_eq] at e
  have inj {x y : Bytes} (e : bitsOfBytesLsb x = bitsOfBytesLsb y) : x = y :=
    BytesToBits_inj (by rwa [BytesToBits_eq, BytesToBits_eq])
  obtain ⟨e₁, e₂⟩ := List.append_inj e ((length_bitsOfBytesLsb _).trans (by simp; rfl))
  have := congrArg (·[0].toNat) (Vector.toList_inj.1 (inj e₁))
  simp only [toNat_IntegerToBytes] at this
  obtain ⟨e₃, e₄⟩ := List.append_inj e₂
    ((length_bitsOfBytesLsb _).trans (.trans (by omega) (length_bitsOfBytesLsb _).symm))
  exact ⟨inj e₃, e₄⟩

omit P in
/-- `M'` in Algorithms 2 and 3 differs from every `M'` in Algorithms 4 and 5. -/
theorem formatted_ne (ctx ctx' OID PH_M : Bytes) (M : Bits) :
    (BytesToBits (IntegerToBytes 0 1 ++ IntegerToBytes ctx.length 1 ++ ctx) ++ M : Bits) ≠
      BytesToBits (IntegerToBytes 1 1 ++ IntegerToBytes ctx'.length 1 ++ ctx' ++ OID ++ PH_M) := fun e => by
  have zero : (IntegerToBytes 0 1).toList = [0] := by decide
  have one : (IntegerToBytes 1 1).toList = [1] := by decide
  have := congrArg List.head? e
  simp [BytesToBits_eq, zero, one, bitsOfBytesLsb, show (bitsLsb 0#8).toList.head? = some false by decide,
    show (bitsLsb 1#8).toList.head? = some true by decide] at this

end Standards.Fips204
