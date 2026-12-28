/- SPDX-License-Identifier: MIT
   L14b: the DFQ87X2 verify theorems of L5k without the hypothesis `Hint87Spec` (discharged by
   `L14b.hint87Spec`, from L5i), and their forms for the helper function of the code (`shakeH`),
   as L5j/Nist.lean for DFQ44X2.

   * `dfq87x2_verify_u`, `_noble_u`, `_fips_u`, `_nist_u`, `_accept_nist_u`, `_iff_u`: L5k's theorems,
     unconditional (one-block challenge path, `shakeK`).
   * `xof87_fipsH`, `dfq87x2_verify_nistH`, `dfq87x2_verify_iffH`: the same for `shakeH`.
   * `dfq87x2_verdict_iffH`: the frame returns the success word iff `FIPS204.Verdict .l87` true, for a key
     expanded at some budget and SampleInBall ending within one SHAKE256 block (`hc`). -/
import L14b.Bridge87
import MLDSA.KS.Helper.S.Main2
import L1b.Nist
import L7.Verify

set_option autoImplicit false
set_option linter.deprecated false

namespace MLDSA.KS.L14b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5
open MLDSA.KS.Host (Abi3 SigAt verdict shakeK)
open MLDSA.KS.Helper (shakeH shakeH_bytes toNat_bytes)
open MLDSA.KS.H87 (HostEnv87 XofOf87 xof87_fips verdict_ne)

/-- L5k's `dfq87x2_verify` (against `coreNoble .l87`), unconditional. -/
theorem dfq87x2_verify_u (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : coreNoble .l87 (Host.xofOf H) key msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  H87.dfq87x2_verify hint87Spec key H E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs b hb

/-- L5k's `dfq87x2_verify_noble`, unconditional. -/
theorem dfq87x2_verify_noble_u (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf87 X0 H)
    (pk : Bytes) (key : Key)
    (hkey : expandNoble .l87 X0 pk = some key) (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l87 X0 pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  H87.dfq87x2_verify_noble hint87Spec X0 H hx pk key hkey E xs impl helper hash fw T callee addr dir X po so msg sig
    A hml hm hs b hb

/-- L5k's `dfq87x2_verify_nist`, unconditional. -/
theorem dfq87x2_verify_nist_u (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l87 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key shakeK impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hpk : pk.length = 2592)
    (hc : (FIPS204.SampleInBall .l87 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l87 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l87 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  H87.dfq87x2_verify_nist hint87Spec blocksA pk key hkey E xs impl helper hash fw T callee addr dir X po so msg sig A
    hml hm hs hpk hc b hb

/-- L5k's `dfq87x2_verify_accept_nist`, unconditional. -/
theorem dfq87x2_verify_accept_nist_u (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l87 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key shakeK impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hb : FIPS204.Verify .l87 (FIPS204.shake blocksA 1) pk msg sig [] = some true) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict true)) :=
  H87.dfq87x2_verify_accept_nist hint87Spec blocksA pk key hkey E xs impl helper hash fw T callee addr dir X po so msg
    sig A hml hm hs hb

/-- **L5k's `dfq87x2_verify_iff`, unconditional**: the frame returns the success word iff FIPS 204 accepts
    (one-block challenge path). -/
theorem dfq87x2_verify_iff_u (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l87 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key shakeK impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hpk : pk.length = 2592)
    (hc : (FIPS204.SampleInBall .l87 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l87 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l87 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    Ends5 E xs (.ret (verdict true)) ↔ b = true :=
  H87.dfq87x2_verify_iff hint87Spec blocksA pk key hkey E xs impl helper hash fw T callee addr dir X po so msg sig A
    hml hm hs hpk hc b hb

/-- The XOF `fips blocksA 1` of the base model is the XOF of the helper of the code (`shakeH`). -/
theorem xof87_fipsH (blocksA : Nat) : XofOf87 (fips blocksA 1) shakeH where
  h64 I := by rw [shakeH_bytes _ (toNat_bytes I)]; exact (xof87_fips blocksA).h64 I
  tape ct := by rw [shakeH_bytes _ (toNat_bytes ct)]; exact (xof87_fips blocksA).tape ct

/-- `dfq87x2_verify_nist` for the helper function of the code. -/
theorem dfq87x2_verify_nistH (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l87 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key shakeH impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hpk : pk.length = 2592)
    (hc : (FIPS204.SampleInBall .l87 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l87 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l87 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq87x2_verify_noble_u (fips blocksA 1) shakeH (xof87_fipsH blocksA) pk key hkey E xs impl helper hash fw T callee
    addr dir X po so msg sig A hml hm hs b
    ((H87.fips_eq_noble87 blocksA 1 pk msg sig [] key hkey hpk hc).symm.trans hb)

/-- `dfq87x2_verify_iff` for the helper function of the code. -/
theorem dfq87x2_verify_iffH (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l87 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key shakeH impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hpk : pk.length = 2592)
    (hc : (FIPS204.SampleInBall .l87 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l87 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l87 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    Ends5 E xs (.ret (verdict true)) ↔ b = true := by
  have Rb : Ends5 E xs (.ret (verdict b)) := ends5_of E xs _
    (dfq87x2_verify_nistH blocksA pk key hkey E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs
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
theorem sample_budget87 (a a' c : Nat) (s : Bytes) :
    FIPS204.SampleInBall .l87 (FIPS204.shake a c) s = FIPS204.SampleInBall .l87 (FIPS204.shake a' c) s := rfl

/-- With the key expanded at some budget and SampleInBall ending within one block, FIPS 204 gives a
    verdict at the budget (a, 1). -/
theorem verify_some87 (a : Nat) (pk msg sig : Bytes) (key : Key)
    (hkey : expandNoble .l87 (fips a 1) pk = some key)
    (hc : (FIPS204.SampleInBall .l87 (FIPS204.shake a 1) (FIPS204.sigDecode .l87 sig).1).isSome) :
    ∃ b, FIPS204.Verify .l87 (FIPS204.shake a 1) pk msg sig [] = some b := by
  have en : FIPS204.Enough .l87 (fips a 1) pk sig := by
    rw [fips_standard]
    refine ⟨?_, hc⟩
    rw [FIPS204.pkDecode_rho, ← fips_standard]
    rw [FIPS204.expandNoble_eq] at hkey
    cases hA : FIPS204.ExpandA .l87 (fips a 1) (pk.take 32) with
    | none => rw [hA] at hkey; exact absurd hkey (by simp)
    | some A => rfl
  have := FIPS204.verify_isSome .l87 (fips a 1) pk msg sig [] (by simp) en
  rw [fips_standard] at this
  exact Option.isSome_iff_exists.mp this

/-- **`verify(bytes,bytes32,bytes)` of DFQ87X2 returns the success word iff FIPS 204 gives the verdict
    true**, for a frame whose environment is `HostEnv87 … shakeH …` (one-block form: `hc`). -/
theorem dfq87x2_verdict_iffH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key shakeH impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l87 (FIPS204.shake 0 1) (FIPS204.sigDecode .l87 sig).1).isSome) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true := by
  obtain ⟨a, c, hk⟩ := hkey
  have hk1 : expandNoble .l87 (fips a 1) pk = some key := by
    rw [MLDSA.KS.Host.expandNoble_ball .l87 a 1 c]; exact hk
  have hc1 : (FIPS204.SampleInBall .l87 (FIPS204.shake a 1) (FIPS204.sigDecode .l87 sig).1).isSome := by
    rw [sample_budget87 a 0 1]; exact hc
  obtain ⟨b, hb⟩ := verify_some87 a pk msg sig key hk1 hc1
  rw [dfq87x2_verify_iffH a pk key hk1 E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs hpk hc1 b
    hb]
  constructor
  · intro h; subst h; exact ⟨a, 1, hb⟩
  · intro ⟨a', c', h'⟩
    have e1 := FIPS204.verify_stable .l87 (Nat.le_max_left a a') (Nat.le_max_left 1 c') pk msg sig [] b hb
    have e2 := FIPS204.verify_stable .l87 (Nat.le_max_right a a') (Nat.le_max_right 1 c') pk msg sig [] true h'
    rw [e1] at e2
    exact Option.some.inj e2

end MLDSA.KS.L14b
