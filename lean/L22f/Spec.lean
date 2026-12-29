/- SPDX-License-Identifier: MIT
   L22f: what the legacy ZKNOX_dilithium_sstore2 verifies, and the agreement of its reject paths with it.

   **The target is FIPS 204 ML-DSA-44 with SHAKE** (not the ETH variant): `verifyInternal` hashes with
   `ZKNOX_shake.sol` (SHAKE256 in Solidity: `shakeUpdate`/`shakeDigest`, a Keccak-f[1600] written in Solidity, no
   KECCAK256 opcode in the runtime), samples the challenge with `sampleInBallNist` (SHAKE256 stream of c̃),
   computes μ = SHAKE256(tr ‖ M', 64) and c̃' = SHAKE256(μ ‖ w1, 32). Its arithmetic is the unpacked core
   `dilithiumCore1`/`dilithiumCore2` of src/ZKNOX_dilithium_core.sol (Montgomery NTT of ZKNOX_NTT_dilithium_mont.sol
   for z and the matrix product, the plain `nttFw` of ZKNOX_NTT_dilithium.sol for c, `useHintDilithium` of
   ZKNOX_hint.sol), on the expanded key that `setKey` stored with SSTORE2: `abi.encode(abi.encode(Â), tr,
   abi.encode(NTT(t1·2^d)))`, the same blob layout as ZKNOX_ethdilithium (`L19f.EthMLDSA.keyBlob`), with Â and tr
   computed with SHAKE (pythonref `pk_for_eth(pk, _xof=shake256, _xof2=shake128)`, js/utils_mldsa.js
   `expandPublicKey`). tools/l22f_deploy.py checks this on 15 KAT vectors of noble and 31 pythonref calls.

   So the specification is nist-lean's `FIPS204.Verify .l44 (FIPS204.shake nG nH)` (`FIPS204.Verdict`) itself:
   `legVerify pk M sig ctx` = the FIPS 204 verdict accepts. `legacy_spec`: on the expanded key the verdict is
   `coreNoble .l44 (FIPS204.shake nG nH) key M sig ctx`, the functional target of the accept path (the analogue
   of L19f's `contract_spec`, with SHAKE in place of the Keccak PRNG). `KeyReg` is the key registration:
   the SSTORE2 pointer holds `0x00 ‖ keyBlob key` for the SHAKE expansion `key` of pk.

   The reject paths (L22f/Reject.lean) answer as the specification: `verify3_badsig_spec`, `verify4_badsig_spec`. -/
import L22f.Reject
import L19f.Key
import L19f.Contract
import L20f.KeyRead
set_option autoImplicit false

namespace L22f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire
open L19f (EAbi3 EAbi4)

/-- **The specification of ZKNOX_dilithium_sstore2**: FIPS 204 ML-DSA-44 (SHAKE128/SHAKE256, nist-lean) accepts
    the signature `sig` of `M` under `pk` with context `ctx`. -/
def legVerify (pk M sig ctx : Bytes) : Prop := FIPS204.Verdict .l44 pk M sig ctx true

/-- The expanded key of `pk` that `setKey` must receive: Â = ExpandA(ρ) (SHAKE128), tr = SHAKE256(pk, 64),
    t̂ = NTT(t1·2^d). -/
def legKey (nG nH : Nat) (pk : Bytes) : Option Key := expandNoble .l44 (FIPS204.shake nG nH) pk

/-- The core algorithm on the expanded key, with SHAKE (budgets nG for ExpandA, unused here, and nH for
    SampleInBall). -/
def legCore (nG nH : Nat) (key : Key) (M sig ctx : Bytes) : Option Bool :=
  coreNoble .l44 (FIPS204.shake nG nH) key M sig ctx

/-- **FIPS 204 is the contract's core on the expanded key** (the analogue of L19f's `contract_spec` at SHAKE). -/
theorem legacy_spec (nG nH : Nat) (pk M sig ctx : Bytes) (key : Key) (hpk : pk.length = 1312)
    (hctx : ctx.length ≤ 255) (hkey : expandNoble .l44 (FIPS204.shake nG nH) pk = some key)
    (enough : FIPS204.Enough .l44 (FIPS204.shake nG nH) pk sig) :
    FIPS204.Verify .l44 (FIPS204.shake nG nH) pk M sig ctx = legCore nG nH key M sig ctx := by
  rw [FIPS204.verify_eq_noble .l44 _ pk M sig ctx hpk enough, FIPS204.verifyNoble_def,
    if_neg (by rw [hpk]; intro h; rcases h with h | h; exact absurd h (by decide); omega), hkey]
  rfl

/-- The core reads no matrix stream: the key expansion and the core may use different budgets. -/
theorem legCore_budget (nG nG' nH : Nat) (key : Key) (M sig ctx : Bytes) :
    legCore nG nH key M sig ctx = legCore nG' nH key M sig ctx :=
  L19f.EthMLDSA.core_matrix_free .l44 _ _ rfl rfl key M sig ctx

/-- **Key registration**: the account `ptr` holds the SSTORE2 code of the key blob of the SHAKE expansion of
    `pk` (what `setKey(keyBlob key)` creates, `L22f.setKey_world`). -/
def KeyReg (X : L20f.Env6) (ptr : Nat) (pk : Bytes) (nG nH : Nat) : Prop :=
  ∃ key, legKey nG nH pk = some key ∧ L20f.KeyCode X ptr key

/-! ### The reject paths against the specification -/

variable (E : Env3) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)

/-- verify(bytes,bytes32,bytes) on a signature of the wrong length returns the failure word, and FIPS 204 rejects
    (the entry is the context-free one: ctx = []). -/
theorem verify3_badsig_spec (po so pl sl : Nat) (C : LCode E) (A : EAbi3 E po so pl sl) (hs : sl ≠ 2420)
    (pk M sig : Bytes) (hsig : sig.length = sl) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes (0xffffffff * 2^224))) ∧ FIPS204.Verdict .l44 pk M sig [] false ∧
      ¬ legVerify pk M sig [] := by
  have hf := (L19f.EthMLDSA.same_reject_len .l44 (fun _ => 0) pk M sig [] (by decide)
    (Or.inr (by rw [hsig]; exact hs))).2
  refine ⟨verify3_badsig E S mem rds buf po so pl sl C A hs, hf, ?_⟩
  rintro ⟨a, b, h⟩
  have e : ∀ X : Xof, FIPS204.Verify .l44 X pk M sig [] = some false := by
    intro X
    unfold FIPS204.Verify
    rw [if_neg (by decide)]
    unfold FIPS204.Verify_internal
    rw [if_pos (Or.inr (by rw [hsig]; exact hs))]
  rw [e] at h
  cases h

/-- verify(bytes,bytes,bytes,bytes) on a signature of the wrong length reverts (it never returns the success
    word), and FIPS 204 rejects. -/
theorem verify4_badsig_spec (po mo so co pl ml sl cl : Nat) (C : LCode E) (A : EAbi4 E po mo so co pl ml sl cl)
    (hsz : E.cdsize < 2^32) (hs : sl ≠ 2420) (pk M sig ctx : Bytes) (hsig : sig.length = sl)
    (hctx : ctx.length ≤ 255) :
    (∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d)) ∧ FIPS204.Verdict .l44 pk M sig ctx false :=
  ⟨verify4_badsig E S mem rds buf po mo so co pl ml sl cl C A hsz hs,
    (L19f.EthMLDSA.same_reject_len .l44 (fun _ => 0) pk M sig ctx hctx (Or.inr (by rw [hsig]; exact hs))).2⟩

/-- On a context longer than 255 bytes FIPS 204 has no verdict (the contract reverts there too, after the key read:
    not yet proved on the bytecode, see the report). -/
theorem ctx_spec (pk M sig ctx : Bytes) (hc : 255 < ctx.length) (b : Bool) : ¬ FIPS204.Verdict .l44 pk M sig ctx b :=
  (L19f.EthMLDSA.same_reject_ctx .l44 (fun _ => 0) pk M sig ctx hc b).2

end L22f
