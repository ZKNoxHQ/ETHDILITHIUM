/- SPDX-License-Identifier: MIT -/
import MLDSA.Concrete
import MLDSA.Blob
import MLDSA.PackedNorm

/-!
Verification at the serialized extended-key interface. Shape errors are
outside the compact-key relation. The comparison never assumes an injective
hash and is independent of the two unused tails of the final partial word.
-/
namespace MLDSA

def shape (p : Level) (blob : Bytes) : Bool :=
  let slots := p.k * (p.l + 1)
  decide (blob.length = p.blobBytes) &&
    (List.range slots).all (fun i => decide (blobWord blob (1056*i) = 32)) &&
    decide (blobWord blob (1056*slots) = 64)

theorem shape_ok (p : Level) (key : Key) (h : KeyLayout p key) :
    shape p (serialize key) = true := by
  simp only [shape, ← blob_slots p key h, blob_size p key h, (blob_tr key).1,
    decide_true, Bool.true_and, Bool.and_true, List.all_eq_true, List.mem_range, decide_eq_true_eq]
  exact blob_header key

def publicCore (p : Level) (H : Xof) (blob msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) : Option Bool :=
  if shape p blob then
    coreWith goodPacked p H (decodeBlob p blob) msg sig ctx err padA padB
  else none

theorem public_core_eq (p : Level) (H : Xof) (key : Key) (msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) (h : KeyLayout p key) :
    publicCore p H (serialize key) msg sig ctx err padA padB =
    coreEvm p H key msg sig ctx err padA padB := by
  have hn : goodPacked = goodE := funext fun l => funext (packed_evm_eq l)
  simp only [publicCore, shape_ok p key h, if_true, hn, blob_decode p key h, coreEvm]

def verifySerialized (p : Level) (H : Xof) (pk msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) : Option Bool := do
  if pk.length != p.pkBytes || ctx.length > 255 then none
  let key ← expandFront p H pk
  publicCore p H (serialize key) msg sig ctx err padA padB

theorem public_eq (p : Level) (H : Xof) (pk msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) (hh : (H.hash pk 64).length = 64) :
    verifySerialized p H pk msg sig ctx err padA padB = verifyNoble p H pk msg sig ctx := by
  rw [← verify_eq p H pk msg sig ctx err padA padB]
  unfold verifySerialized verifyAdapted
  split
  · rfl
  · cases he : expandFront p H pk with
    | none => rfl
    | some key =>
      exact public_core_eq p H key msg sig ctx err padA padB (expanded_layout p H pk key hh he)

theorem fips_length (a c n : Nat) (pk : Bytes) : ((fips a c).hash pk n).length = n :=
  shake256_length pk n

/-- Pure ML-DSA for all levels, inputs and finite XOF budgets.
The only phase restriction is carried by the type of err. -/
theorem serialized_fips (p : Level) (blocksA blocksC : Nat)
    (pk msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat) :
    verifySerialized p (fips blocksA blocksC) pk msg sig ctx err padA padB =
    verifyNoble p (fips blocksA blocksC) pk msg sig ctx :=
  public_eq p (fips blocksA blocksC) pk msg sig ctx err padA padB (fips_length blocksA blocksC 64 pk)

end MLDSA
