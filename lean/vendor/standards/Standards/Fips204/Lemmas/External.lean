import Standards.Basic.Lsb
import Standards.Fips204.Lemmas.Bits

/-! What the external functions of FIPS 204 refuse, and what they pass to the internal ones. Without Mathlib. -/
namespace Standards.Fips204

/-- `M'`: a domain separator, the length of the context string, the context string and the content. -/
def formatted (domain : Nat) (ctx : Bytes) (content : Bits) : Bits :=
  BytesToBits (IntegerToBytes domain 1 ++ IntegerToBytes ctx.length 1 ++ ctx) ++ content

/-- `M'` determines the domain, the context string and the content. -/
theorem formatted_eq_iff {a b : Nat} {ctx ctx' : Bytes} {M M' : Bits} (h : a < 256 ∧ b < 256)
    (hc : ctx.length ≤ 255 ∧ ctx'.length ≤ 255) :
    formatted a ctx M = formatted b ctx' M' ↔ a = b ∧ ctx = ctx' ∧ M = M' := by
  refine ⟨fun e => ?_, fun ⟨h₁, h₂, h₃⟩ => h₁ ▸ h₂ ▸ h₃ ▸ rfl⟩
  have byte {x y : Nat} {u v : Bits} (hx : x < 256) (hy : y < 256)
      (e : bitsOfBytesLsb (IntegerToBytes x 1) ++ u = bitsOfBytesLsb (IntegerToBytes y 1) ++ v) : x = y ∧ u = v := by
    obtain ⟨e₁, e₂⟩ := List.append_inj e (by simp)
    have := congrArg (·[0].toNat) (Vector.toList_inj.1 (bitsOfBytesLsb_inj e₁))
    simp only [toNat_IntegerToBytes] at this
    exact ⟨by omega, e₂⟩
  simp only [formatted, BytesToBits_eq, bitsOfBytesLsb_append, List.append_assoc] at e
  obtain ⟨h₁, e⟩ := byte h.1 h.2 e
  obtain ⟨h₂, e⟩ := byte (by omega) (by omega) e
  obtain ⟨h₃, e⟩ := List.append_inj e (by simp [h₂])
  exact ⟨h₁, bitsOfBytesLsb_inj h₃, e⟩

variable [F : Fips202.Functions]

/-- The content that HashML-DSA signs, `OID || PH_M`. -/
def PreHash.content (PH : PreHash) (M : Bits) (h : PH.Accepts M) : Bits :=
  BytesToBits ((PH.switch M h).1 ++ (PH.switch M h).2)

/-- The content determines the OID and the digest, among OIDs of one length. -/
theorem PreHash.content_inj {PH PH' : PreHash} {M M' h h'} (e : PH.content M h = PH'.content M' h')
    (len : (PH.switch M h).1.length = (PH'.switch M' h').1.length) : PH.switch M h = PH'.switch M' h' :=
  have := List.append_inj (BytesToBits_inj e) len
  Prod.ext this.1 this.2

/-- The digests of the three functions that are shown have 256, 512 and 256 bits. -/
theorem PreHash.digest_length (M : Bits) : (∀ h, 8 * (SHA_256.switch M h).2.length = 256) ∧
    (∀ h, 8 * (SHA_512.switch M h).2.length = 512) ∧ ∀ h, 8 * (PreHash.SHAKE128.switch M h).2.length = 256 := by
  simp [switch]

variable [P : ParameterSet]

theorem KeyGen_eq (ξ) : ML_DSA.KeyGen ξ = ξ.elim (some none) fun ξ => some <$> ML_DSA.KeyGen_internal ξ := by
  cases ξ <;> simp [ML_DSA.KeyGen, Option.map_eq_bind, Function.comp_def]

theorem Sign_eq (sk M ctx rnd) : ML_DSA.Sign sk M ctx rnd = if ctx.length > 255 then some none else
    rnd.elim (some none) fun rnd => some <$> ML_DSA.Sign_internal sk (formatted 0 ctx M) rnd := by
  cases rnd <;> simp [ML_DSA.Sign, formatted, Option.map_eq_bind, Function.comp_def]

theorem Verify_eq (pk M σ ctx) : ML_DSA.Verify pk M σ ctx = if ctx.length > 255 then some false else
    ML_DSA.Verify_internal pk (formatted 0 ctx M) σ := by
  simp [ML_DSA.Verify, formatted]

theorem HashSign_eq (sk M ctx PH rnd h) : HashML_DSA.Sign sk M ctx PH rnd h = if ctx.length > 255 then some none else
    rnd.elim (some none) fun rnd => some <$> ML_DSA.Sign_internal sk (formatted 1 ctx (PH.content M h)) rnd := by
  cases rnd <;>
    simp [HashML_DSA.Sign, formatted, PreHash.content, BytesToBits_eq, Option.map_eq_bind, Function.comp_def]

theorem HashVerify_eq (pk M σ ctx PH h) : HashML_DSA.Verify pk M σ ctx PH h = if ctx.length > 255 then some false else
    ML_DSA.Verify_internal pk (formatted 1 ctx (PH.content M h)) σ := by
  simp [HashML_DSA.Verify, formatted, PreHash.content, BytesToBits_eq]

end Standards.Fips204
