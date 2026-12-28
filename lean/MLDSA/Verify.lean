/- SPDX-License-Identifier: MIT -/
import MLDSA.Key
import MLDSA.Hint
import MLDSA.HintRows
import MLDSA.Response
import MLDSA.Sample

/-!
Byte-input refinement for the external pure mode. Noble receives the compact
key. The contract receives the corresponding expanded key, abstracted by
the values loaded from its polynomial words. `none` denotes exhausted
finite XOF tapes or an out-of-domain key/context, never a valid signature.
Wrong signature lengths normalize to false. The ABI tests check the separate
revert and failure-selector rules.
-/
namespace MLDSA

abbrev Rows := List (Nat → Bool)
abbrev Vec := Array (Array Nat)
abbrev PhaseError := Nat → Nat → {e : Int // -1073741824 ≤ e ∧ e ≤ 1073741825}
def ideal : PhaseError := fun _ _ => ⟨0, by decide⟩

def goodN (p : Level) (x : Nat) : Bool :=
  (List.range (p.l*256)).all fun i => zGoodNoble p (fieldN p.zBits x i)
def goodE (p : Level) (x : Nat) : Bool :=
  (List.range (p.l*256)).all fun i => zGoodEvm p (fieldE p.zBits x i)

theorem good_eq (p : Level) (x : Nat) : goodE p x = goodN p x := by
  have hh (i : Nat) := zGood_eq p _ (field_bound p x i)
  simp only [goodE, goodN, field_eq, hh]

def responseN (p : Level) (x : Nat) : Vec :=
  ((List.range p.l).map fun j => transformN false (fun k =>
    (zNoble p (fieldN p.zBits x (256*j+k)) % (q : Int)).toNat)).toArray
def responseE (p : Level) (x : Nat) : Vec :=
  ((List.range p.l).map fun j => transformE false (fun k =>
    zLane p (fieldE p.zBits x (256*j+k)))).toArray

theorem response_eq (p : Level) (x : Nat) : responseE p x = responseN p x := by
  unfold responseE responseN
  apply congrArg List.toArray
  apply List.map_congr_left
  intro j _
  apply congrArg toCoeffs
  apply ntt_residue_eq
  intro k
  rw [field_eq, ← z_eq p _ (field_bound p x _)]
  rw [← Int.natCast_emod]
  exact (Nat.mod_mod _ _).symm

def matrixInput (p : Level) (key : Key) (z : Vec) (i k : Nat) : List (Nat × Nat) :=
  (List.range p.l).map fun j =>
    (((key.a.getD i #[]).getD j #[]).getD k 0, (z.getD j #[]).getD k 0)

def invScaled (v : Array Nat) (k : Nat) := (v.getD k 0 * 8347681) % q

def nobleRow (p : Level) (key : Key) (z : Vec) (c : Array Nat) (h : Rows) (i : Nat) : Bytes :=
  let v := transformN true (fun k => dotNoble (matrixInput p key z i k)
    (c.getD k 0) ((key.t.getD i #[]).getD k 0))
  let bits := h[i]?.getD (fun _ => false)
  let a := (List.range 256).map fun k => hintNoble p (invScaled v k) (bits k)
  emitLE (32 * p.wBits) (packN p.wBits a)

def evmRow (p : Level) (key : Key) (z : Vec) (c : Array Nat) (h : Rows)
    (err : PhaseError) (i : Nat) : Bytes :=
  let v := transformE true (fun k => dotEvm (matrixInput p key z i k)
    (c.getD k 0) ((key.t.getD i #[]).getD k 0))
  let bits := h[i]?.getD (fun _ => false)
  let a := (List.range 256).map fun k =>
    hintPhaseWithError p (invScaled v k) (bits k) (err i k).val
  emitLE (32 * p.wBits) (packE p.wBits a)

theorem row_eq (p : Level) (key : Key) (z : Vec) (c : Array Nat) (h : Rows)
    (err : PhaseError) (i : Nat) :
    evmRow p key z c h err i = nobleRow p key z c h i := by
  have cell (v : Array Nat) (k : Nat) (b : Bool) :=
    hint_eq_with_error p (invScaled v k) b _ (Nat.mod_lt _ (by decide : 0 < q))
      (err i k).property.1 (err i k).property.2
  simp only [evmRow, nobleRow, dot_eq, transform_eq, cell, pack_eq]

def wN (p : Level) (key : Key) (x : Nat) (h : Rows) (c : Poly) : Bytes :=
  let z := responseN p x
  let cHat := transformN false c
  (List.range p.k).flatMap (nobleRow p key z cHat h)
def wE (p : Level) (key : Key) (x : Nat) (h : Rows) (c : Poly) (err : PhaseError) : Bytes :=
  let z := responseE p x
  let cHat := transformE false c
  (List.range p.k).flatMap (evmRow p key z cHat h err)

theorem w_eq (p : Level) (key : Key) (x : Nat) (h : Rows) (c : Poly) (err : PhaseError) :
    wE p key x h c err = wN p key x h c := by
  have rows (z : Vec) (c' : Array Nat) :
      evmRow p key z c' h err = nobleRow p key z c' h := by
    funext i
    exact row_eq p key z c' h err i
  simp only [wE, wN, response_eq, transform_eq, rows]

def msgN (tr ctx msg : Bytes) : Bytes := tr ++ (0 :: UInt8.ofNat ctx.length :: (ctx ++ msg))
def msgE (tr ctx msg : Bytes) : Bytes := ((tr ++ [0, UInt8.ofNat ctx.length]) ++ ctx) ++ msg

theorem transcript_eq (tr ctx msg : Bytes) : msgE tr ctx msg = msgN tr ctx msg := by
  simp [msgE, msgN]

def zBytes (p : Level) := 32 * p.l * p.zBits
def fields (p : Level) (sig : Bytes) := little ((sig.drop p.ct).take (zBytes p))
def indices (p : Level) (sig : Bytes) := (sig.drop (p.ct + zBytes p)).take p.omega
def counts (p : Level) (sig : Bytes) := sig.drop (p.ct + zBytes p + p.omega)
def signs (t : Bytes) := little (t.take 8)
def draws (t : Bytes) := (t.drop 8).map UInt8.toNat

def coreNoble (p : Level) (H : Xof) (key : Key) (msg sig ctx : Bytes) : Option Bool := do
  if sig.length != p.sigBytes then return false
  let some h := hintsNoble p (indices p sig) (counts p sig) | return false
  let x := fields p sig
  if !goodN p x then return false
  let mu := H.hash (msgN key.tr ctx msg) 64
  let ct := sig.take p.ct
  let t := H.ball ct
  let c ← sampleNoble p (signs t) (draws t)
  let w := wN p key x h c
  return decide (ct = H.hash (mu ++ w) p.ct)

def exactCheck (p : Level) (a b : Bytes) (padA padB : Nat) :=
  if a.length = b.length then compareWords p a b padA padB else false

theorem exactCheck_eq (p : Level) (a b : Bytes) (padA padB : Nat) :
    exactCheck p a b padA padB = decide (a = b) := by
  unfold exactCheck
  split
  · exact compareWords_eq _ _ _ _ _ (by assumption)
  · rename_i h
    have ne : a ≠ b := fun he => h (congrArg List.length he)
    simp [ne]

/-- The arithmetic path is evaluated before the message hash. The two
unused tails for the 48-byte comparison are universally quantified. -/
def coreWith (norm : Level → Nat → Bool) (p : Level) (H : Xof) (key : Key) (msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) : Option Bool := do
  if sig.length != p.sigBytes then return false
  let some h := hintsEvm p (indices p sig) (counts p sig) | return false
  let x := fields p sig
  if !norm p x then return false
  let ct := sig.take p.ct
  let t := H.ball ct
  let c ← sampleEvm p (signs t) (draws t)
  let w := wE p key x h c err
  let mu := H.hash (msgE key.tr ctx msg) 64
  return exactCheck p ct (H.hash (mu ++ w) p.ct) padA padB

def coreEvm := coreWith goodE

theorem core_eq (p : Level) (H : Xof) (key : Key) (msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) :
    coreEvm p H key msg sig ctx err padA padB = coreNoble p H key msg sig ctx := by
  simp only [coreEvm, coreWith, coreNoble, hints_eq, good_eq, sample_eq, w_eq, transcript_eq, exactCheck_eq]

def verifyNoble (p : Level) (H : Xof) (pk msg sig ctx : Bytes) : Option Bool := do
  if pk.length != p.pkBytes || ctx.length > 255 then none
  let key ← expandNoble p H pk
  coreNoble p H key msg sig ctx

def verifyAdapted (p : Level) (H : Xof) (pk msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) : Option Bool := do
  if pk.length != p.pkBytes || ctx.length > 255 then none
  let blob ← expandFront p H pk
  coreEvm p H blob msg sig ctx err padA padB

/-- All input bytes, all three levels, any shared XOFs, bounded phase
errors and arbitrary padding. No digest injectivity assumption. -/
theorem verify_eq (p : Level) (H : Xof) (pk msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) :
    verifyAdapted p H pk msg sig ctx err padA padB = verifyNoble p H pk msg sig ctx := by
  simp only [verifyAdapted, verifyNoble, expand_eq, core_eq]

end MLDSA
