/- SPDX-License-Identifier: MIT
   L19f: the specification of ZKNOX_ethdilithium, the "ETH" variant of ML-DSA.

   Reference: pythonref/dilithium_py of ZKNoxHQ main 9ddb195, `Dilithium.verify(pk, m, sig, ctx,
   _xof=Keccak256PRNG, _xof2=Keccak256PRNG)` (dilithium/dilithium.py, `verify` and `_verify_internal`), with the
   XOF `Keccak256PRNG` of keccak_prng/keccak_prng_wrapper.py. The algorithm is Algorithm 3 / Algorithm 8 of FIPS 204
   line for line (the Python code is the FIPS 204 code of the same file with `_xof` and `_xof2` passed through);
   only the three hash functions change:

   * H(str, ℓ) (`_h`): `Keccak256PRNG(); inject(str); flip(); read(ℓ)`;
   * the stream of SampleInBall (`sample_in_ball`, `_xof(seed); flip(); read(8); read(1)…`);
   * the stream of RejNTTPoly (`rejection_sample_ntt_poly`, seed ρ ‖ j ‖ i, `read(3)…`).

   All three read the same PRNG: after `flip`, the state is st = Keccak-256(input), and the output is the
   concatenation of the blocks Keccak-256(st ‖ uint64_be(i)), i = 0, 1, 2, … (`extract`). L19f/Py.lean proves that
   the stateful `extract` of the Python class reads this stream in order, whatever the lengths requested.

   nist-lean's FIPS 204 transcription (`MLDSA.FIPS204.Verify`) already takes its XOF as a parameter (`Xof`: `hash`,
   `ball`, `matrix`); FIPS 204 is its instance at SHAKE (`FIPS204.shake`, `FIPS204.Verdict`). The ETH variant is
   its instance at the Keccak PRNG (`xof`, `EthMLDSA.Verify`, `EthMLDSA.Verdict`): no line of the algorithm is
   copied. Keccak-256 is a parameter `kec : List Nat → Nat`, the type of KECCAK256 in the EVM model
   (`MLDSA.KS.Wire.Env5.keccak`: the bytes of memory to the big-endian word), so the specification and the
   contract are stated over the same abstract function. L19f/Keccak.lean gives the concrete Keccak-256 of
   FIPS 202 (`Keccak[512]` with pad10*1) for the replay of test vectors. -/
import MLDSA.Nist
set_option autoImplicit false

namespace L19f.EthMLDSA
open MLDSA

/-! ## The Keccak PRNG (keccak_prng_wrapper.py) -/

/-- The 32 bytes of a word, big-endian: the digest of KECCAK256 as it appears in memory. -/
def wordBytes (w : Nat) : Bytes := (List.range 32).map fun i => UInt8.ofNat (w / 256 ^ (31 - i) % 256)

/-- Keccak-256 of a byte string, from the EVM's KECCAK256 `kec` (bytes as numbers < 256 ↦ word). -/
def keccak (kec : List Nat → Nat) (x : Bytes) : Bytes := wordBytes (kec (x.map UInt8.toNat))

/-- `struct.pack(">Q", i)`: the counter as 8 bytes, big-endian (Python raises for i ≥ 2^64; the contract's
    `shl(192, counter)` keeps the low 64 bits, as this does). -/
def be64 (i : Nat) : Bytes := (List.range 8).map fun k => UInt8.ofNat (i / 256 ^ (7 - k) % 256)

/-- `flip`: the state, Keccak-256 of everything injected. -/
def state (kec : List Nat → Nat) (input : Bytes) : Bytes := keccak kec input

/-- Block i of the output: Keccak-256(state ‖ uint64_be(i)) (`extract`; the contract's `prngBlock`). -/
def block (kec : List Nat → Nat) (st : Bytes) (i : Nat) : Bytes := keccak kec (st ++ be64 i)

/-- The first `n` blocks of the output stream of the PRNG on `input`. -/
def stream (kec : List Nat → Nat) (n : Nat) (input : Bytes) : Bytes :=
  (List.range n).flatMap fun i => block kec (state kec input) i

/-- `_h(input, ℓ)`: the first ℓ bytes of the stream. -/
def read (kec : List Nat → Nat) (input : Bytes) (len : Nat) : Bytes :=
  (stream kec ((len + 31) / 32) input).take len

/-- The XOFs of the ETH variant, with the streams of RejNTTPoly and SampleInBall cut after `nG` and `nH` blocks
    (as `FIPS204.shake blocksG blocksH`). -/
def xof (kec : List Nat → Nat) (nG nH : Nat) : Xof where
  matrix seed := stream kec nG seed
  ball seed := stream kec nH seed
  hash := read kec

/-! ## The ETH variant of ML-DSA.Verify -/

/-- `Dilithium.verify(pk, M, σ, ctx, _xof=Keccak256PRNG, _xof2=Keccak256PRNG)`: FIPS 204 Algorithm 3 with the
    XOFs of the Keccak PRNG (streams cut after `nG`, `nH` blocks; `none` when a cut is hit or |ctx| > 255, where
    Python raises). -/
def Verify (p : Level) (kec : List Nat → Nat) (nG nH : Nat) (pk M sigma ctx : Bytes) : Option Bool :=
  FIPS204.Verify p (xof kec nG nH) pk M sigma ctx

/-- The verdict of the ETH variant with unbounded streams (as `FIPS204.Verdict`). -/
def Verdict (p : Level) (kec : List Nat → Nat) (pk M sigma ctx : Bytes) (b : Bool) : Prop :=
  ∃ nG nH, Verify p kec nG nH pk M sigma ctx = some b

/-- **`EthMLDSA.verify`**: the ETH ML-DSA-44 verdict accepts (the parameter set of ZKNOX_ethdilithium: 2420-byte
    signatures, 1312-byte keys). -/
def verify (kec : List Nat → Nat) (pk M sigma ctx : Bytes) : Prop :=
  Verdict .l44 kec pk M sigma ctx true

/-! ## Relation to FIPS 204: the same algorithm, another XOF -/

/-- FIPS 204 is the algorithm `FIPS204.Verify` at the XOFs `FIPS204.shake`. -/
theorem fips_verdict_iff (p : Level) (pk M sigma ctx : Bytes) (b : Bool) :
    FIPS204.Verdict p pk M sigma ctx b ↔ ∃ nG nH, FIPS204.Verify p (FIPS204.shake nG nH) pk M sigma ctx = some b :=
  Iff.rfl

/-- The ETH variant is the same algorithm `FIPS204.Verify` at the XOFs `xof kec`. -/
theorem eth_verdict_iff (p : Level) (kec : List Nat → Nat) (pk M sigma ctx : Bytes) (b : Bool) :
    Verdict p kec pk M sigma ctx b ↔ ∃ nG nH, FIPS204.Verify p (xof kec nG nH) pk M sigma ctx = some b :=
  Iff.rfl

/-- **Identical except the XOF.** Both verdicts are `Verdict` of one generic algorithm, `FIPS204.Verify` applied to
    a family of XOFs: SHAKE128/SHAKE256 for FIPS 204, the Keccak PRNG for the ETH variant. -/
def GenVerdict (X : Nat → Nat → Xof) (p : Level) (pk M sigma ctx : Bytes) (b : Bool) : Prop :=
  ∃ nG nH, FIPS204.Verify p (X nG nH) pk M sigma ctx = some b

theorem fips_gen (p : Level) (pk M sigma ctx : Bytes) (b : Bool) :
    FIPS204.Verdict p pk M sigma ctx b ↔ GenVerdict FIPS204.shake p pk M sigma ctx b := Iff.rfl

theorem eth_gen (p : Level) (kec : List Nat → Nat) (pk M sigma ctx : Bytes) (b : Bool) :
    Verdict p kec pk M sigma ctx b ↔ GenVerdict (xof kec) p pk M sigma ctx b := Iff.rfl

/-- On the inputs where the algorithm reads no XOF (wrong lengths, malformed hint), the two verdicts agree. -/
theorem same_reject_len (p : Level) (kec : List Nat → Nat) (pk M sigma ctx : Bytes) (hctx : ctx.length ≤ 255)
    (h : pk.length ≠ FIPS204.pkLength p ∨ sigma.length ≠ FIPS204.sigLength p) :
    Verdict p kec pk M sigma ctx false ∧ FIPS204.Verdict p pk M sigma ctx false := by
  have e : ∀ X : Xof, FIPS204.Verify p X pk M sigma ctx = some false := by
    intro X
    unfold FIPS204.Verify
    rw [if_neg (by omega)]
    unfold FIPS204.Verify_internal
    rw [if_pos h]
  exact ⟨⟨0, 0, e _⟩, ⟨0, 0, e _⟩⟩

theorem same_reject_ctx (p : Level) (kec : List Nat → Nat) (pk M sigma ctx : Bytes) (hctx : 255 < ctx.length)
    (b : Bool) : ¬ Verdict p kec pk M sigma ctx b ∧ ¬ FIPS204.Verdict p pk M sigma ctx b := by
  have e : ∀ X : Xof, FIPS204.Verify p X pk M sigma ctx = none := by
    intro X
    unfold FIPS204.Verify
    rw [if_pos hctx]
  refine ⟨fun ⟨a, c, h⟩ => ?_, fun ⟨a, c, h⟩ => ?_⟩
  · unfold Verify at h; rw [e] at h; cases h
  · rw [e] at h; cases h

/-! ## Longer streams keep the verdict: the verdict is a function -/

theorem stream_prefix (kec : List Nat → Nat) (input : Bytes) (n n' : Nat) (h : n ≤ n') :
    stream kec n input <+: stream kec n' input := by
  unfold stream
  obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
  rw [List.range_add, List.flatMap_append]
  exact List.prefix_append _ _

theorem xof_extends (kec : List Nat → Nat) (nG nH nG' nH' : Nat) (hG : nG ≤ nG') (hH : nH ≤ nH') :
    FIPS204.Extends (xof kec nG nH) (xof kec nG' nH') :=
  ⟨rfl, fun s => stream_prefix kec s nG nG' hG, fun s => stream_prefix kec s nH nH' hH⟩

theorem verify_mono (p : Level) (kec : List Nat → Nat) (nG nH nG' nH' : Nat) (hG : nG ≤ nG') (hH : nH ≤ nH')
    (pk M sigma ctx : Bytes) (b : Bool) (h : Verify p kec nG nH pk M sigma ctx = some b) :
    Verify p kec nG' nH' pk M sigma ctx = some b :=
  FIPS204.Verify_mono p _ _ (xof_extends kec nG nH nG' nH' hG hH) pk M sigma ctx b h

/-- The ETH verdict is unique (as FIPS 204's). -/
theorem verdict_unique (p : Level) (kec : List Nat → Nat) (pk M sigma ctx : Bytes) (b b' : Bool)
    (h : Verdict p kec pk M sigma ctx b) (h' : Verdict p kec pk M sigma ctx b') : b = b' := by
  obtain ⟨g, k, hb⟩ := h
  obtain ⟨g', k', hb'⟩ := h'
  have e1 := verify_mono p kec g k (max g g') (max k k') (Nat.le_max_left _ _) (Nat.le_max_left _ _) _ _ _ _ _ hb
  have e2 := verify_mono p kec g' k' (max g g') (max k k') (Nat.le_max_right _ _) (Nat.le_max_right _ _) _ _ _ _ _ hb'
  rw [e1] at e2
  exact Option.some.inj e2

/-! ## The hashes of the contract: `prngBlock(state, 0) ‖ prngBlock(state, 1)` and `prngBlock(state, 0)` -/

theorem wordBytes_length (w : Nat) : (wordBytes w).length = 32 := by simp [wordBytes]

theorem block_length (kec : List Nat → Nat) (st : Bytes) (i : Nat) : (block kec st i).length = 32 :=
  wordBytes_length _

/-- µ = H(tr ‖ M', 64): the first two blocks (`prngBlock(state, 0)`, `prngBlock(state, 1)` of the contract). -/
theorem read64 (kec : List Nat → Nat) (input : Bytes) :
    read kec input 64 = block kec (state kec input) 0 ++ block kec (state kec input) 1 := by
  have h0 := block_length kec (state kec input) 0
  have h1 := block_length kec (state kec input) 1
  simp only [read, stream, show (64 + 31) / 32 = 2 by rfl, List.range_succ, List.range_zero, List.nil_append,
    List.flatMap_append, List.flatMap_singleton, List.nil_append]
  rw [List.take_of_length_le (by simp [h0, h1])]

/-- c̃' = H(µ ‖ w1, 32): the first block (`prngBlock(keccak256(µ ‖ w1), 0)` of the contract). -/
theorem read32 (kec : List Nat → Nat) (input : Bytes) :
    read kec input 32 = block kec (state kec input) 0 := by
  have h0 := block_length kec (state kec input) 0
  simp only [read, stream, show (32 + 31) / 32 = 1 by rfl, List.range_succ, List.range_zero, List.nil_append,
    List.flatMap_singleton]
  rw [List.take_of_length_le (by simp [h0])]

/-! ## The Noble model and the expanded key (`pk_for_eth`) -/

/-- On a key of the right length, with streams long enough for the two sampling loops, the ETH verdict is the
    one of the Noble model `verifyNoble` (expandNoble, then `coreNoble` on the expanded key Â, NTT(t1·2^d), tr:
    the form `pk_for_eth` of the Python reference and the key blob that `setKey` stores), at the same XOF. -/
theorem eth_eq_noble (p : Level) (kec : List Nat → Nat) (nG nH : Nat) (pk M sigma ctx : Bytes)
    (hpk : pk.length = p.pkBytes) (enough : FIPS204.Enough p (xof kec nG nH) pk sigma) :
    Verify p kec nG nH pk M sigma ctx = verifyNoble p (xof kec nG nH) pk M sigma ctx :=
  FIPS204.verify_eq_noble p _ pk M sigma ctx hpk enough

/-- The core of the Noble model reads the XOF only through `hash` and `ball` (never `matrix`): the contract, which
    receives the expanded key, needs no matrix stream. -/
theorem core_matrix_free (p : Level) (X Y : Xof) (hh : X.hash = Y.hash) (hb : X.ball = Y.ball) (key : Key)
    (msg sig ctx : Bytes) : coreNoble p X key msg sig ctx = coreNoble p Y key msg sig ctx := by
  simp only [coreNoble, hh, hb]

end L19f.EthMLDSA
