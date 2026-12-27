/- SPDX-License-Identifier: MIT -/
import MLDSA.Public

/-!
Semantic return conventions for the two overloads. These functions model a
completed call with the expected deployed helper and sufficient gas. At the
ABI boundary invalid lengths have priority over key and context failures.
Option.none is reserved for exhausted finite tapes.
-/
namespace MLDSA
inductive Reply where
  | verdict (b : Bool)
  | code (value : UInt32)
  | invalidSignatureLength
  | contextTooLong
  | badPubKeyBlob
deriving DecidableEq, Repr

def walletCode (b : Bool) : Reply :=
  .code (if b then 0x024ad318 else 0xffffffff)

def fipsCall (p : Level) (H : Xof) (blob msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) : Option Reply :=
  if sig.length ≠ p.sigBytes then some .invalidSignatureLength
  else if shape p blob = false then some .badPubKeyBlob
  else if ctx.length > 255 then some .contextTooLong
  else (publicCore p H blob msg sig ctx err padA padB).map Reply.verdict

abbrev Digest := { b : Bytes // b.length = 32 }

def walletCall (p : Level) (H : Xof) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (err : PhaseError) (padA padB : Nat) : Option Reply :=
  if sig.length ≠ p.sigBytes then some (walletCode false)
  else if shape p blob = false then some .badPubKeyBlob
  else (publicCore p H blob digest.val sig [] err padA padB).map walletCode

theorem decoded_result (p : Level) (H : Xof) (pk msg sig ctx : Bytes) (key : Key)
    (err : PhaseError) (a b : Nat) (hp : pk.length = p.pkBytes) (hc : ctx.length ≤ 255)
    (he : expandFront p H pk = some key) (hl : KeyLayout p key) :
    publicCore p H (serialize key) msg sig ctx err a b = verifyNoble p H pk msg sig ctx := by
  rw [public_core_eq _ _ _ _ _ _ _ _ _ hl, core_eq]
  simp [verifyNoble, hp, Nat.not_lt_of_ge hc, ← expand_eq, he]

/-- The expected FIPS reply translates the two documented exceptional lengths. -/
theorem fips_call_eq (p : Level) (x y : Nat) (pk msg sig ctx : Bytes) (key : Key)
    (err : PhaseError) (a b : Nat) (hp : pk.length = p.pkBytes)
    (he : expandFront p (fips x y) pk = some key) :
    fipsCall p (fips x y) (serialize key) msg sig ctx err a b =
    if sig.length ≠ p.sigBytes then some .invalidSignatureLength
    else if ctx.length > 255 then some .contextTooLong
    else (verifyNoble p (fips x y) pk msg sig ctx).map Reply.verdict := by
  have hl := expanded_layout p (fips x y) pk key (fips_length x y 64 pk) he
  unfold fipsCall
  rw [shape_ok _ _ hl]
  by_cases hc : ctx.length > 255
  · simp [hc]
  · simp only [decoded_result _ _ _ _ _ _ _ _ _ _ hp (Nat.le_of_not_gt hc) he hl,
      Bool.true_eq_false, if_false]

/-- Wrong signature lengths map to 0xffffffff, also on the compact side. -/
theorem wallet_call_eq (p : Level) (x y : Nat) (pk : Bytes) (digest : Digest) (sig : Bytes)
    (key : Key) (err : PhaseError) (a b : Nat) (hp : pk.length = p.pkBytes)
    (he : expandFront p (fips x y) pk = some key) :
    walletCall p (fips x y) (serialize key) digest sig err a b =
    (verifyNoble p (fips x y) pk digest.val sig []).map walletCode := by
  have hl := expanded_layout p (fips x y) pk key (fips_length x y 64 pk) he
  unfold walletCall
  rw [shape_ok _ _ hl]
  by_cases hs : sig.length ≠ p.sigBytes
  · simp [hs, verifyNoble, hp, ← expand_eq, he, coreNoble]
  · simp only [hs, if_false, Bool.true_eq_false,
      decoded_result p _ pk digest.val sig [] key err a b hp (by simp) he hl]

end MLDSA
