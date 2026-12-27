/- SPDX-License-Identifier: MIT
   Key-specific ML-DSA-65 verification (bench/key-specific, DFX).

   Each matrix row is a contract compiled from one public key. Its program
   computes, for every quartet, the five-column dot product through the
   Kronecker packing, the challenge term through the precomposed negative
   t1, and the first two inverse layers through the precomposed scales.
   The shared inverse kernel applies the six remaining layers, the hint and
   the w1 encoding. This file replaces the matrix stage of `coreEvm` by that
   pipeline and proves equality with Noble for all inputs. -/
import MLDSA.Interface
import MLDSA.KS.Layers

namespace MLDSA.KS
open MLDSA

/-! Inputs of quartet n of row i. -/
def keyA (key : Key) (i n r col : Nat) : Nat := ((key.a.getD i #[]).getD col #[]).getD (4*n+r) 0
def keyT (key : Key) (i n r : Nat) : Nat := (key.t.getD i #[]).getD (4*n+r) 0
def respZ (z : Vec) (n r col : Nat) : Nat := (z.getD col #[]).getD (4*n+r) 0
def chalC (c : Array Nat) (n r : Nat) : Nat := c.getD (4*n+r) 0
/-- The challenge word loaded at offset 48n + 24·odd, with zero high lanes. -/
def chalW (c : Array Nat) (n odd : Nat) : Nat := chalC c n odd + 2^64 * chalC c n (odd+2)

/-- Precomposed constants of quartet n of row i: the four 28-byte matrix
    words and the two 11-byte challenge words. -/
def rowA (key : Key) (i n r : Nat) : Nat := compA n (keyA key i n) r
def rowT (key : Key) (i n odd : Nat) : Nat := compT n (keyT key i n) odd

def quartetOut (key : Key) (z : Vec) (c : Array Nat) (i n : Nat) : Nat × Nat × Nat × Nat :=
  quartetW (rowA key i n) (rowT key i n) (fun r => kronZ (respZ z n r)) (chalW c n) (kk n)

def pick (o : Nat × Nat × Nat × Nat) (r : Nat) : Nat :=
  match r with
  | 0 => o.1
  | 1 => o.2.1
  | 2 => o.2.2.1
  | _ => o.2.2.2

/-- Row output at position j, before the shared inverse kernel. -/
def rowOut (key : Key) (z : Vec) (c : Array Nat) (i j : Nat) : Nat :=
  pick (quartetOut key z c i (j / 4)) (j % 4)

/-- One row of w1: specialized row, then the shared inverse, hint and packing. -/
def dfxRow (key : Key) (z : Vec) (c : Array Nat) (h : Rows) (err : PhaseError) (i : Nat) : Bytes :=
  let v := toCoeffs (nttRead (restList.foldl lazyStep (start (rowOut key z c i))))
  let bits := h[i]?.getD (fun _ => false)
  let a := (List.range 256).map fun k =>
    hintPhaseWithError .l65 (invScaled v k) (bits k) (err i k).val
  emitLE (32 * Level.l65.wBits) (packE Level.l65.wBits a)

def Canonical (a : Array Nat) : Prop := ∀ k, a.getD k 0 < q

theorem transform_canonical (inv : Bool) (f : Poly) : Canonical (transformE inv f) := by
  intro k
  unfold transformE toCoeffs
  simp only [Array.getD_eq_getD_getElem?, Array.getElem?_ofFn]
  split
  · exact nttRead_lt _ _
  · simp [q]

theorem response_canonical (x : Nat) (j k : Nat) :
    ((responseE .l65 x).getD j #[]).getD k 0 < q := by
  unfold responseE
  simp only [Array.getD_eq_getD_getElem?, List.getElem?_toArray, List.getElem?_map]
  cases (List.range Level.l65.l)[j]? with
  | none => simp [q]
  | some m =>
    have := transform_canonical false (fun k => zLane .l65 (fieldE Level.l65.zBits x (256*m+k))) k
    simpa [Array.getD_eq_getD_getElem?] using this

theorem row_spec (key : Key) (z : Vec) (c : Array Nat) (i : Nat)
    (hz : ∀ j k, (z.getD j #[]).getD k 0 < q) (hc : Canonical c) :
    RowSpec (fun k => dotEvm (matrixInput .l65 key z i k) (c.getD k 0) ((key.t.getD i #[]).getD k 0))
      (rowOut key z c i) := by
  constructor
  intro n hn
  have hin : Inputs (respZ z n) (chalC c n) (chalW c n) := by
    have h1 (r) : chalC c n r < q := hc _
    refine ⟨fun r col _ _ => hz _ _, fun r _ => hc _, fun odd _ => ?_, fun odd _ => ?_⟩
    · have := h1 odd; have := h1 (odd+2); unfold chalW W q at *; omega
    · have := h1 odd; have := h1 (odd+2); unfold chalW q at *; omega
  have hv : ∀ r, r < 4 →
      ((dotEvm (matrixInput .l65 key z i (4*n+r)) (c.getD (4*n+r) 0)
        ((key.t.getD i #[]).getD (4*n+r) 0) : Nat) : Int) % (q : Int) =
      ((dot5 (keyA key i n r) (respZ z n r) : Nat) - (keyT key i n r : Int) * chalC c n r) % (q : Int) := by
    intro r _
    exact dotEvm_cong _ _ _ _
  have hq := quartet_eq n hn (keyA key i n) (keyT key i n) (respZ z n) (chalC c n) (chalW c n)
    (fun r => (dotEvm (matrixInput .l65 key z i (4*n+r)) (c.getD (4*n+r) 0)
      ((key.t.getD i #[]).getD (4*n+r) 0) : Int)) hin hv
  have hr (r : Nat) (hr : r < 4) : rowOut key z c i (4*n+r) = pick (quartetOut key z c i n) r := by
    unfold rowOut
    rw [show (4*n+r)/4 = n by omega, show (4*n+r)%4 = r by omega]
  have h0 := hr 0 (by decide)
  simp only [Nat.add_zero] at h0
  simp only []
  rw [h0, hr 1 (by decide), hr 2 (by decide), hr 3 (by decide)]
  unfold quartetOut rowA rowT
  rw [hq]
  exact ⟨rfl, rfl, rfl, rfl⟩

theorem dfxRow_eq (key : Key) (z : Vec) (c : Array Nat) (h : Rows) (err : PhaseError) (i : Nat)
    (hz : ∀ j k, (z.getD j #[]).getD k 0 < q) (hc : Canonical c) :
    dfxRow key z c h err i = evmRow .l65 key z c h err i := by
  unfold dfxRow evmRow
  rw [inverse_split _ _ (row_spec key z c i hz hc)]

def wDFX (key : Key) (x : Nat) (h : Rows) (c : Poly) (err : PhaseError) : Bytes :=
  let z := responseE .l65 x
  let cHat := transformE false c
  (List.range Level.l65.k).flatMap (dfxRow key z cHat h err)

theorem wDFX_eq (key : Key) (x : Nat) (h : Rows) (c : Poly) (err : PhaseError) :
    wDFX key x h c err = wE .l65 key x h c err := by
  unfold wDFX wE
  have rows : dfxRow key (responseE .l65 x) (transformE false c) h err =
      evmRow .l65 key (responseE .l65 x) (transformE false c) h err := by
    funext i
    exact dfxRow_eq _ _ _ _ _ _ (response_canonical x) (transform_canonical false c)
  simp only [rows]

/-- The verification core with key-specific rows. -/
def coreDFX (H : Xof) (key : Key) (msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat) :
    Option Bool := do
  let p := Level.l65
  if sig.length != p.sigBytes then return false
  let some h := hintsEvm p (indices p sig) (counts p sig) | return false
  let x := fields p sig
  if !goodE p x then return false
  let ct := sig.take p.ct
  let t := H.ball ct
  let c ← sampleEvm p (signs t) (draws t)
  let w := wDFX key x h c err
  let mu := H.hash (msgE key.tr ctx msg) 64
  return exactCheck p ct (H.hash (mu ++ w) p.ct) padA padB

theorem coreDFX_eq (H : Xof) (key : Key) (msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat) :
    coreDFX H key msg sig ctx err padA padB = coreNoble .l65 H key msg sig ctx := by
  rw [← core_eq .l65 H key msg sig ctx err padA padB]
  have hw : wDFX key = wE .l65 key := by
    funext x h c e; exact wDFX_eq key x h c e
  unfold coreDFX
  rw [hw]
  rfl

/-- ML-DSA-65 with the key-specific verifier, from the compact public key. -/
def verifyDFX (H : Xof) (pk msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat) :
    Option Bool := do
  if pk.length != Level.l65.pkBytes || ctx.length > 255 then none
  let key ← expandFront .l65 H pk
  coreDFX H key msg sig ctx err padA padB

/-- Main theorem. For all byte inputs, all XOF functions, all phase errors
    in the stated interval and all padding values, the key-specific
    ML-DSA-65 verifier and Noble's pure verification agree. -/
theorem dfx_verify_eq (H : Xof) (pk msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat) :
    verifyDFX H pk msg sig ctx err padA padB = verifyNoble .l65 H pk msg sig ctx := by
  unfold verifyDFX verifyNoble
  simp only [coreDFX_eq, expand_eq]

theorem dfx_verify_fips (blocksA blocksC : Nat) (pk msg sig ctx : Bytes) (err : PhaseError)
    (padA padB : Nat) :
    verifyDFX (fips blocksA blocksC) pk msg sig ctx err padA padB =
      verifyNoble .l65 (fips blocksA blocksC) pk msg sig ctx :=
  dfx_verify_eq _ _ _ _ _ _ _ _

/-! The two entry points of DFX. The key is registered: `reg` is the
    logical key behind the six row contracts and the root's tr, and the key
    argument of both calls must be empty. -/

def dfxFipsCall (H : Xof) (reg : Key) (pkArg msg sig ctx : Bytes) (err : PhaseError)
    (padA padB : Nat) : Option Reply :=
  if sig.length ≠ Level.l65.sigBytes then some .invalidSignatureLength
  else if pkArg.length ≠ 0 then some .badPubKeyBlob
  else if ctx.length > 255 then some .contextTooLong
  else (coreDFX H reg msg sig ctx err padA padB).map Reply.verdict

def dfxWalletCall (H : Xof) (reg : Key) (pkArg : Bytes) (digest : Digest) (sig : Bytes)
    (err : PhaseError) (padA padB : Nat) : Option Reply :=
  if sig.length ≠ Level.l65.sigBytes then some (walletCode false)
  else if pkArg.length ≠ 0 then some .badPubKeyBlob
  else (coreDFX H reg digest.val sig [] err padA padB).map walletCode

theorem dfx_fips_call_eq (x y : Nat) (pk msg sig ctx : Bytes) (reg : Key) (err : PhaseError)
    (a b : Nat) (hp : pk.length = Level.l65.pkBytes)
    (he : expandFront .l65 (fips x y) pk = some reg) :
    dfxFipsCall (fips x y) reg [] msg sig ctx err a b =
    if sig.length ≠ Level.l65.sigBytes then some .invalidSignatureLength
    else if ctx.length > 255 then some .contextTooLong
    else (verifyNoble .l65 (fips x y) pk msg sig ctx).map Reply.verdict := by
  unfold dfxFipsCall
  by_cases hs : sig.length ≠ Level.l65.sigBytes
  · simp [hs]
  · by_cases hc : ctx.length > 255
    · simp [hs, hc]
    · simp only [hs, hc, if_false, List.length_nil, ne_eq, not_true_eq_false, coreDFX_eq]
      have hc' : ¬ 255 < ctx.length := hc
      simp [verifyNoble, hp, hc', ← expand_eq, he]

theorem dfx_wallet_call_eq (x y : Nat) (pk : Bytes) (digest : Digest) (sig : Bytes) (reg : Key)
    (err : PhaseError) (a b : Nat) (hp : pk.length = Level.l65.pkBytes)
    (he : expandFront .l65 (fips x y) pk = some reg) :
    dfxWalletCall (fips x y) reg [] digest sig err a b =
    (verifyNoble .l65 (fips x y) pk digest.val sig []).map walletCode := by
  unfold dfxWalletCall
  by_cases hs : sig.length ≠ Level.l65.sigBytes
  · simp [hs, verifyNoble, hp, ← expand_eq, he, coreNoble]
  · simp only [hs, if_false, List.length_nil, ne_eq, not_true_eq_false, coreDFX_eq]
    simp [verifyNoble, hp, ← expand_eq, he]

end MLDSA.KS
