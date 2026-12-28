/- SPDX-License-Identifier: MIT
   L19f: the algorithm of `ZKNOX_ethdilithium.verifyInternal` (calldata form) as a function on bytes, and its
   equality with the ETH specification. This is the functional target of the accept path: what remains to be
   proved on the bytecode is that the runtime computes `contractCore` on the key blob that the pointer holds.

   `contractCore kec nH key m' sig` follows the Solidity code line by line:
   * `dilithiumCore1DotCalldata(signature)`: the hint encoding is valid and z is in range (`hintsNoble`, `goodN`),
     else `false`;
   * `sampleInBallKeccakPacked(c~, TAU)`: SampleInBall on the Keccak stream of c~ (here cut after nH blocks:
     `none` past it; the contract's stream is unbounded, `contract_unbounded`);
   * `dilithiumCore2DotPacked(pk, z, cNtt, hintMasks)`: w1 = `wN .l44 key x h c` (the Noble rows: NTT(z),
     Â·ẑ − ĉ·t̂, NTT⁻¹, UseHint, w1Encode);
   * `state = keccak256(tr ‖ m')`, `finalHash = prngBlock(keccak256(prngBlock(state, 0) ‖ prngBlock(state, 1) ‖ w1), 0)`;
   * `finalHash == bytes32(signature[0:32])`.

   `contractCore_eq`: for m' = 0 ‖ |ctx| ‖ ctx ‖ M this is `coreNoble .l44 (xof kec nG nH) key M sig ctx` (any nG);
   `contract_spec`: with `key` = `pk_for_eth(pk)` (= `expandNoble .l44 (xof kec nG nH) pk`), and streams long enough
   for the two loops, the ETH verdict `EthMLDSA.Verify` is `contractCore` (`verify(bytes,bytes,bytes,bytes)`;
   `verify(bytes,bytes32,bytes)` is ctx = []). -/
import L19f.Spec
set_option autoImplicit false

namespace L19f.EthMLDSA
open MLDSA

/-- `verifyInternal(pk, mPrime, signature)` of ZKNOX_ethdilithium, the SampleInBall stream cut after `nH` blocks. -/
def contractCore (kec : List Nat → Nat) (nH : Nat) (key : Key) (mPrime sig : Bytes) : Option Bool := do
  if sig.length != 2420 then return false
  let some h := hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) | return false
  let x := fields .l44 sig
  if !goodN .l44 x then return false
  let ct := sig.take 32
  let t := stream kec nH ct
  let c ← sampleNoble .l44 (signs t) (draws t)
  let w := wN .l44 key x h c
  let st := keccak kec (key.tr ++ mPrime)
  let fin := block kec (keccak kec (block kec st 0 ++ block kec st 1 ++ w)) 0
  return decide (ct = fin)

/-- `mPrime = abi.encodePacked(bytes1(0), bytes1(uint8(ctx.length)), ctx, m)`. -/
def mPrime (ctx M : Bytes) : Bytes := 0 :: UInt8.ofNat ctx.length :: (ctx ++ M)

theorem contractCore_eq (kec : List Nat → Nat) (nG nH : Nat) (key : Key) (M sig ctx : Bytes) :
    contractCore kec nH key (mPrime ctx M) sig = coreNoble .l44 (xof kec nG nH) key M sig ctx := by
  have hmu : ∀ w : Bytes, (xof kec nG nH).hash (msgN key.tr ctx M) 64 ++ w =
      block kec (keccak kec (key.tr ++ mPrime ctx M)) 0 ++ block kec (keccak kec (key.tr ++ mPrime ctx M)) 1 ++ w := by
    intro w
    show read kec _ 64 ++ w = _
    rw [read64]
    rfl
  have hfin : ∀ y : Bytes, (xof kec nG nH).hash y 32 = block kec (keccak kec y) 0 := by
    intro y
    show read kec y 32 = _
    rw [read32]
    rfl
  simp only [contractCore, coreNoble, hmu, hfin, show Level.ct .l44 = 32 from rfl,
    show Level.sigBytes .l44 = 2420 from rfl]
  rfl

/-- **The ETH verdict is the contract's algorithm on the expanded key.** -/
theorem contract_spec (kec : List Nat → Nat) (nG nH : Nat) (pk M sig ctx : Bytes) (key : Key)
    (hpk : pk.length = 1312) (hctx : ctx.length ≤ 255)
    (hkey : expandNoble .l44 (xof kec nG nH) pk = some key)
    (enough : FIPS204.Enough .l44 (xof kec nG nH) pk sig) :
    Verify .l44 kec nG nH pk M sig ctx = contractCore kec nH key (mPrime ctx M) sig := by
  rw [eth_eq_noble .l44 kec nG nH pk M sig ctx hpk enough, FIPS204.verifyNoble_def,
    if_neg (by rw [hpk]; intro h; rcases h with h | h; exact absurd h (by decide); omega), hkey, contractCore_eq kec nG nH key M sig ctx]
  rfl

theorem coreNoble_mono (p : Level) (H H' : Xof) (ext : FIPS204.Extends H H') (key : Key) (M sig ctx : Bytes)
    (b : Bool) (h : coreNoble p H key M sig ctx = some b) : coreNoble p H' key M sig ctx = some b := by
  rw [FIPS204.coreNoble_def] at h ⊢
  by_cases hs : sig.length ≠ p.sigBytes
  · rw [if_pos hs] at h ⊢
    exact h
  · rw [if_neg hs] at h ⊢
    cases hh : hintsNoble p (indices p sig) (counts p sig) with
    | none =>
      rw [hh] at h
      exact h
    | some hint =>
      rw [hh] at h
      dsimp only at h ⊢
      by_cases hg : goodN p (fields p sig) = false
      · rw [if_pos hg] at h ⊢
        exact h
      · rw [if_neg hg, FIPS204.sampleInBall_eq] at h ⊢
        cases hc : FIPS204.SampleInBall p H (sig.take p.ct) with
        | none => rw [hc] at h; simp at h
        | some c =>
          rw [hc] at h
          rw [FIPS204.SampleInBall_mono p H H' ext _ c hc, ← ext.hash]
          exact h

/-- The contract reads an unbounded stream: its answer does not depend on the cut once SampleInBall ends. -/
theorem contract_unbounded (kec : List Nat → Nat) (nH nH' : Nat) (h : nH ≤ nH') (key : Key) (M sig ctx : Bytes)
    (b : Bool) (hb : contractCore kec nH key (mPrime ctx M) sig = some b) :
    contractCore kec nH' key (mPrime ctx M) sig = some b := by
  rw [contractCore_eq kec 0 nH] at hb
  rw [contractCore_eq kec 0 nH']
  exact coreNoble_mono .l44 _ _ (xof_extends kec 0 nH 0 nH' (Nat.le_refl _) h) key M sig ctx b hb

end L19f.EthMLDSA
