/- SPDX-License-Identifier: MIT
   L14b: **joint non-vacuity of the hypotheses of `dfq87x2_correct`**, part B (part A: L14b/Witness87A.lean).

   `abi3_87`: a calldata of `verify(bytes,bytes32,bytes)` (empty key, zero message, zero signature of 4627
   bytes) satisfying `Abi3`, `hml`, `hm`, `hs`; the one-block condition `hc` holds for the zero signature
   (`K.oneBlock_zero87`).

   **`dfq87x2_correct_nonvacuous_closed`**: every hypothesis of `dfq87x2_correct` holds together, `hkey`, `hpk`
   and `hc` included (`pk` = ACVP ML-DSA-87 sigVer tgId 5 tcId 63, ExpandA in the kernel: L14b/Key87.lean), and
   `dfq87x2_correct_fires`: the headline theorem applied to this witness. -/
import L14b.Witness87A
import L14b.Key87
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L14b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns helperImg Reach FI start reach_trans reach_step
  Res codeOf CreateOK HelperHash AsmOK)
open MLDSA.KS.Host (Abi3 SigAt verdict)
open MLDSA.KS.Helper (shakeH)
open L10 (CallModelD selfOf helperImg_length exec_push32_other)
open L5j (ExtSizeOf)

/-! A calldata of `verify(bytes,bytes32,bytes)`: empty key, zero message, zero signature of 4627 bytes. -/

/-- Selector 0x024ad318, key offset 96, message 0, signature offset 128, key length 0 at 100, signature
    length 4627 (0x1213) at 132, signature at 164. -/
def cdA87 (i : Nat) : UInt8 :=
  if i = 0 then 0x02 else if i = 1 then 0x4a else if i = 2 then 0xd3 else if i = 3 then 0x18
  else if i = 35 then 96 else if i = 99 then 128 else if i = 162 then 0x12 else if i = 163 then 0x13 else 0

theorem cdA87_zero (i : Nat) (h : 164 ≤ i ∨ (36 ≤ i ∧ i < 68)) : cdA87 i = 0 := by
  unfold cdA87
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
    if_neg (by omega), if_neg (by omega), if_neg (by omega)]

def msgA : Bytes := List.replicate 32 0

theorem abi3_87 (E : Env3) (hcd : E.toEnv.cd = cdA87) (hn : E.cdsize = 4791) (hv : E.callvalue = 0) :
    Abi3 E 96 128 K.sig0.length ∧ msgA.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msgA.getD i 0) ∧
      SigAt E.toEnv.cd (4 + 128 + 32) K.sig0 ∧ (∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) := by
  have hz : ∀ (k i : Nat), (List.replicate k (0 : UInt8)).getD i 0 = 0 := by
    intro k i
    rw [List.getD_eq_getElem?_getD, List.getElem?_replicate]
    split <;> rfl
  refine ⟨⟨?_, hv, by rw [hn]; decide, by rw [hn]; decide, ?_, ?_, ?_, ?_, by rw [hn]; decide, ?_⟩, rfl, ?_, ?_, ?_⟩
  · rw [hcd]; decide
  · rw [hcd]; decide
  · rw [hcd]; decide
  · rw [hcd]; decide
  · rw [hcd]; decide
  · rw [hn]; decide
  · intro i hi; rw [hcd, cdA87_zero _ (Or.inr ⟨by omega, by omega⟩), msgA, hz]
  · intro i _; rw [hcd, cdA87_zero _ (Or.inl (by omega)), K.sig0, hz]
  · intro i hi; rw [hn] at hi; rw [hcd, cdA87_zero _ (Or.inl (by omega))]

/-- The hypotheses of `dfq87x2_correct` after the key ones, for `pk`/`key`. -/
def Correct87Hyps (key : Key) : Prop :=
  ∃ (C : Ctx) (helper : Nat) (out : List Nat) (T : Nat) (W : Codes) (E : Env3) (xs : Nat → Nat)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (po so : Nat) (msg sig : Bytes),
    CtorCtx C helper ∧ Returns C out [(T, imgLit)] ∧ Installed W C out [(T, imgLit)] ∧
    RunsCode E (W C.self) ∧ CallModelD E W C.self helper ∧ ExtCodeOf E W ∧ ExtSizeOf xs W ∧
    E.codehash helper = C.codehash helper ∧ W helper = helperImg ∧
    (∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256)))) ∧
    KeyReg87 E W key addr dir ∧
    Abi3 E po so sig.length ∧ msg.length = 32 ∧ (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) ∧
    SigAt E.toEnv.cd (4 + so + 32) sig ∧
    (FIPS204.SampleInBall .l87 (FIPS204.shake 0 1) (FIPS204.sigDecode .l87 sig).1).isSome

/-- **Non-vacuity of `dfq87x2_correct`** for every key with a 64-byte `tr`: all its hypotheses other than
    `hkey`/`hpk` hold together. -/
theorem dfq87x2_correct_nonvacuous (key : Key) (htr : key.tr.length = 64) : Correct87Hyps key := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, hcd, hn, hv, D, hret, hW, hE, CM, hX, hXS, hhash, hH, hhuge, Kr⟩ :=
    correct87_hyps_nonvacuous key htr cdA87 4791 0
  obtain ⟨A, hml, hm, hs, -⟩ := abi3_87 E hcd hn hv
  exact ⟨C, helper, out, T, W, E, xs, addr, dir, 96, 128, msgA, K.sig0, D, hret, hW, hE, CM, hX, hXS, hhash, hH,
    hhuge, Kr, A, hml, hm, hs, K.oneBlock_zero87⟩

theorem trLit_length : K.keyLit.tr.length = 64 := by
  obtain ⟨a, c, hk⟩ := K.hkey_pkLit87.1
  rw [L10.tr_of_expandWith (expandBatched 56) transformN .l87 (fips a c) _ _ hk, Host.fips_hash]
  exact shake256_length _ 64

/-- **Every hypothesis of `dfq87x2_correct` holds together**, `hkey`, `hpk` and `hc` included (the ACVP
    ML-DSA-87 public key `K.pkLit`, expanded in the kernel). -/
theorem dfq87x2_correct_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      Correct87Hyps key :=
  ⟨K.pkLit, K.keyLit, K.hkey_pkLit87.1, K.hkey_pkLit87.2, dfq87x2_correct_nonvacuous K.keyLit trLit_length⟩

/-- **The headline theorem fires on the witness**: in the witness world of the ACVP key, the deployed DFQ87X2
    returns its success word on the zero signature iff FIPS 204 accepts, iff Anthropic's ML_DSA.Verify
    accepts. -/
theorem dfq87x2_correct_fires :
    ∃ (E : Env3) (xs : Nat → Nat) (msg sig : Bytes),
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 K.pkLit msg sig [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 K.pkLit msg sig [] = some true) := by
  obtain ⟨C, helper, out, T, W, E, xs, addr, dir, po, so, msg, sig, D, hret, hW, hE, CM, hX, hXS, hhash, hH, hhuge,
    Kr, A, hml, hm, hs, hc⟩ := dfq87x2_correct_nonvacuous K.keyLit trLit_length
  exact ⟨E, xs, msg, sig, dfq87x2_correct K.pkLit K.keyLit K.hkey_pkLit87.1 K.hkey_pkLit87.2 C helper D out T hret W
    hW E xs hE CM hX hXS hhash hH hhuge addr dir Kr po so msg sig A hml hm hs hc⟩

/-! Non-vacuity of the new Prop definitions on their own. -/

/-- `VerifyIff87` (the verify-theorem parameter of `dfq87x2_correct_of`) holds for the ACVP key with L5k's
    one-block side condition. -/
theorem verifyIff87_nonvacuous : VerifyIff87 K.pkLit K.keyLit OneBlock87 :=
  verifyIff87_oneBlock K.pkLit K.keyLit K.hkey_pkLit87.1 K.hkey_pkLit87.2

/-- `OneBlock87` holds for the zero signature. -/
theorem oneBlock87_nonvacuous : OneBlock87 K.sig0 := K.oneBlock_zero87

/-- `ExtSizeOf` and `KeyReg87` hold together in the witness world. -/
theorem keyReg87_nonvacuous : ExtSizeOf (xs0 K.keyLit) (W0 K.keyLit) ∧
    KeyReg87 (envW0 K.keyLit cdA87 4791 0) (W0 K.keyLit) K.keyLit addr0 (dir0 K.keyLit) :=
  ⟨fun _ => rfl, keyReg87_0 K.keyLit trLit_length cdA87 4791 0⟩

end L14b
