import Standards.Fips202.Fast

namespace Standards.Fips202

/-- The functions of FIPS 202 that FIPS 203 and 204 call. They are a parameter of those documents, so that an
analysis can put other functions in their place. Where none are named, they are those of the text. -/
class Functions where
  SHA3_256 : Bits → Vector Bool 256
  SHA3_512 : Bits → Vector Bool 512
  SHAKE128 : Bits → (d : Nat) → Vector Bool d
  SHAKE256 : Bits → (d : Nat) → Vector Bool d
  /-- A bit of an output does not depend on the length of the output. -/
  extend : ∀ M d e i (_ : i < d) (_ : i < e),
    (SHAKE128 M d)[i] = (SHAKE128 M e)[i] ∧ (SHAKE256 M d)[i] = (SHAKE256 M e)[i]

instance Functions.text : Functions where
  SHA3_256 := Fips202.SHA3_256
  SHA3_512 := Fips202.SHA3_512
  SHAKE128 := Fips202.SHAKE128
  SHAKE256 := Fips202.SHAKE256
  extend _ _ _ _ _ _ := by simp only [Fips202.SHAKE128, Fips202.SHAKE256, KECCAK, getElem_SPONGE, and_self]

@[simp] theorem Functions.text_SHA3_256 : text.SHA3_256 = Fips202.SHA3_256 := rfl
@[simp] theorem Functions.text_SHA3_512 : text.SHA3_512 = Fips202.SHA3_512 := rfl
@[simp] theorem Functions.text_SHAKE128 : text.SHAKE128 = Fips202.SHAKE128 := rfl
@[simp] theorem Functions.text_SHAKE256 : text.SHAKE256 = Fips202.SHAKE256 := rfl

end Standards.Fips202
