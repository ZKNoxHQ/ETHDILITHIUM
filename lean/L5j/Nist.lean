/- SPDX-License-Identifier: MIT
   L5j: `verify(bytes,bytes32,bytes)` of DFQ44X2 against FIPS 204 for the helper function of the code,
   `shakeH` (L2b: `shakeK (I.map (· % 256))` on every length but 800), on the one-block path of L5f.

   L5f states its frame theorems with `HostEnv44 … shakeK …`. The SHAKE helper given by its code (L2's
   image) answers `shakeH`, which differs from `shakeK` on inputs with entries ≥ 256 (CALLDATACOPY reads
   bytes): `HostEnv44 … shakeK …` cannot be derived from the code, `HostEnv44 … shakeH …` can
   (World.lean). `dfq44x2_verify` (L5f) is generic in the helper function H; only the XOF link
   (`xof44_fips`) is about `shakeK`, and the XOF is read on bytes only, where `shakeH = shakeK`
   (`xof44_fipsH`).

   * `dfq44x2_verify_nistH`, `dfq44x2_verify_iffH`: L5f's `dfq44x2_verify_nist`/`_iff` for `shakeH`.
   * `dfq44x2_verdict_iffH`: the frame returns the success word iff FIPS 204 gives the verdict true
     (`FIPS204.Verdict`, any budget), when the key is expanded at some budget (`hkey`), |pk| = 1312 and
     SampleInBall of FIPS 204 ends within the first SHAKE256 block of c̃ (`hc`, L5f's one-block
     hypothesis; lot L5h removes it with the refill path). -/
import L5j.Image
import L5f.Nist44
import MLDSA.KS.Helper.S.Main2
import L1b.Nist
import L7.Verify

set_option autoImplicit false
set_option linter.deprecated false

namespace L5j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5
open MLDSA.KS.Host (Abi3 SigAt verdict shakeK)
open MLDSA.KS.Helper (shakeH shakeH_bytes toNat_bytes)
open MLDSA.KS.H44 (HostEnv44 XofOf44 xof44_fips dfq44x2_verify_noble verdict_ne)

/-- The XOF `fips blocksA 1` of the base model is the XOF of the helper of the code (`shakeH`). -/
theorem xof44_fipsH (blocksA : Nat) : XofOf44 (fips blocksA 1) shakeH where
  h64 I := by rw [shakeH_bytes _ (toNat_bytes I)]; exact (xof44_fips blocksA).h64 I
  h32 I := by rw [shakeH_bytes _ (toNat_bytes I)]; exact (xof44_fips blocksA).h32 I
  tape ct := by rw [shakeH_bytes _ (toNat_bytes ct)]; exact (xof44_fips blocksA).tape ct

/-- `dfq44x2_verify_nist` (L5f) for the helper function of the code. -/
theorem dfq44x2_verify_nistH (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l44 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hpk : pk.length = 1312)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l44 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l44 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44x2_verify_noble (fips blocksA 1) shakeH (xof44_fipsH blocksA) pk key hkey E xs impl helper hash fw T callee
    addr dir X po so msg sig A hml hm hs b
    ((MLDSA.KS.H44.fips_eq_noble44 blocksA 1 pk msg sig [] key hkey hpk hc).symm.trans hb)

/-- `dfq44x2_verify_iff` (L5f) for the helper function of the code. -/
theorem dfq44x2_verify_iffH (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l44 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hpk : pk.length = 1312)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l44 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l44 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    Ends5 E xs (.ret (verdict true)) ↔ b = true := by
  have Rb : Ends5 E xs (.ret (verdict b)) := ends5_of E xs _
    (dfq44x2_verify_nistH blocksA pk key hkey E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs
      hpk hc b hb)
  constructor
  · intro h
    have e := ends5_unique E xs _ _ h Rb trivial trivial
    cases b with
    | true => rfl
    | false => exact absurd (Res.ret.inj e) verdict_ne
  · intro h
    subst h
    exact Rb

/-- SampleInBall reads only the stream of the challenge: the budget of the matrix does not matter. -/
theorem sample_budget (a a' c : Nat) (s : Bytes) :
    FIPS204.SampleInBall .l44 (FIPS204.shake a c) s = FIPS204.SampleInBall .l44 (FIPS204.shake a' c) s := rfl

/-- With the key expanded at some budget and SampleInBall ending within one block, FIPS 204 gives a
    verdict at the budget (a, 1). -/
theorem verify_some44 (a : Nat) (pk msg sig : Bytes) (key : Key)
    (hkey : expandNoble .l44 (fips a 1) pk = some key)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake a 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    ∃ b, FIPS204.Verify .l44 (FIPS204.shake a 1) pk msg sig [] = some b := by
  have en : FIPS204.Enough .l44 (fips a 1) pk sig := by
    rw [fips_standard]
    refine ⟨?_, hc⟩
    rw [FIPS204.pkDecode_rho, ← fips_standard]
    rw [FIPS204.expandNoble_eq] at hkey
    cases hA : FIPS204.ExpandA .l44 (fips a 1) (pk.take 32) with
    | none => rw [hA] at hkey; exact absurd hkey (by simp)
    | some A => rfl
  have := FIPS204.verify_isSome .l44 (fips a 1) pk msg sig [] (by simp) en
  rw [fips_standard] at this
  exact Option.isSome_iff_exists.mp this

/-- **`verify(bytes,bytes32,bytes)` of DFQ44X2 returns the success word iff FIPS 204 gives the verdict
    true**, for a frame whose environment is `HostEnv44 … shakeH …` (one-block form: `hc`). -/
theorem dfq44x2_verdict_iffH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true := by
  obtain ⟨a, c, hk⟩ := hkey
  have hk1 : expandNoble .l44 (fips a 1) pk = some key := by rw [MLDSA.KS.Host.expandNoble_ball .l44 a 1 c]; exact hk
  have hc1 : (FIPS204.SampleInBall .l44 (FIPS204.shake a 1) (FIPS204.sigDecode .l44 sig).1).isSome := by
    rw [sample_budget a 0 1]; exact hc
  obtain ⟨b, hb⟩ := verify_some44 a pk msg sig key hk1 hc1
  rw [dfq44x2_verify_iffH a pk key hk1 E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs hpk hc1 b
    hb]
  constructor
  · intro h; subst h; exact ⟨a, 1, hb⟩
  · intro ⟨a', c', h'⟩
    have e1 := FIPS204.verify_stable .l44 (Nat.le_max_left a a') (Nat.le_max_left 1 c') pk msg sig [] b hb
    have e2 := FIPS204.verify_stable .l44 (Nat.le_max_right a a') (Nat.le_max_right 1 c') pk msg sig [] true h'
    rw [e1] at e2
    exact Option.some.inj e2

end L5j
