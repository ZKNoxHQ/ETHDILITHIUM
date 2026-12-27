/- SPDX-License-Identifier: MIT
   L14c: `verify(bytes,bytes32,bytes)` of DFQ87X2 against FIPS 204 ML-DSA.Verify, in both directions and with
   no hypothesis on SampleInBall (port of L5h/Full44.lean on top of Verify87N.lean). The hint decoder is
   L14b's `hint87Spec`; the code of the refill regions is the hypothesis `HostCode87X E` (discharged on the
   deployed runtime in L14c/Headline87.lean), the helper permutation `PermEnv E helper keccakF`.

   dfq87x2_verify_verdict_gen, dfq87x2_verify_iff_gen: for a helper function H whose XOF is FIPS 202 at every
     budget (`XofN87`).
   dfq87x2_verify_verdict, dfq87x2_verify_nist_full, dfq87x2_verify_iff_full: with the helper `shakeK`.
   dfq87x2_verify_verdictH, dfq87x2_verify_nist_fullH, dfq87x2_verify_iff_fullH: with `shakeH`. -/
import L14c.Verify87N
import L14b.Bridge87

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Host (Abi3 SigAt verdict xofN signs_of draws_of PermEnv tapeN tapeN_lt tapeN_len8 shakeK keccakF
  verify_lift key_at)
open MLDSA.KS.Helper (shakeH)
open MLDSA.KS.L14b (hint87Spec)

/-- **A verdict of FIPS 204 is the word that `verify(bytes,bytes32,bytes)` of DFQ87X2 returns**, for a helper
    function whose XOF is FIPS 202 at every budget, with no hypothesis on SampleInBall. -/
theorem dfq87x2_verify_verdict_gen (H : List Nat → List Nat) (hx : ∀ a n, XofN87 (fips a (n + 1)) H keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l87 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l87 a c pk msg sig [] key b hk hpk hb
  exact dfq87x2_verify_n hint87Spec key H E xs impl helper hash fw T callee addr dir X XC keccakF Y po so msg sig A hml hm hs n b
    (by rw [← core_xofN87 (fips A0 (n + 1)) H keccakF n (hx A0 n)]; exact verify_core87 _ pk msg sig [] key hk' b hv)

/-- **`verify(bytes,bytes32,bytes)` of DFQ87X2 returns the success word if and only if FIPS 204 accepts** the
    message and the signature of the calldata (ML-DSA.Verify, Algorithm 3, empty context, at some budget of
    SHAKE), for a helper function whose XOF is FIPS 202 at every budget. -/
theorem dfq87x2_verify_iff_gen (H : List Nat → List Nat) (hx : ∀ a n, XofN87 (fips a (n + 1)) H keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true := by
  constructor
  · intro hok
    obtain ⟨a, c0, hk⟩ := hkey
    by_cases hex : ∃ n b, coreNoble .l87 (xofN H keccakF n) key msg sig [] = some b
    · obtain ⟨n, b, hb⟩ := hex
      have Rb := ends5_of E xs _ (dfq87x2_verify_n hint87Spec key H E xs impl helper hash fw T callee addr dir X XC keccakF Y po so
        msg sig A hml hm hs n b hb)
      have e := ends5_unique E xs _ _ hok Rb trivial trivial
      have hbt : b = true := by
        cases b with
        | true => rfl
        | false => exact absurd (Res.ret.inj e) verdict_ne
      subst hbt
      have hk' := key_at .l87 a c0 pk key hk a (n + 1) (Nat.le_refl _)
      have hc := hb
      rw [← core_xofN87 (fips a (n + 1)) H keccakF n (hx a n)] at hc
      have hv := verify_of_core87 _ pk msg sig [] key hk' hpk (Nat.zero_le _) true hc
      refine ⟨a, n + 1, ?_⟩
      rw [← fips_standard]
      exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv
    · exfalso
      have hnone : ∀ n, coreNoble .l87 (xofN H keccakF n) key msg sig [] = none := by
        intro n
        cases h : coreNoble .l87 (xofN H keccakF n) key msg sig [] with
        | none => rfl
        | some b => exact absurd ⟨n, b, h⟩ hex
      obtain ⟨hl, hr, hn, hg, -⟩ := core_none87 _ key msg sig [] (hnone 0)
      have hnv : ∀ n c, sampleNoble .l87 (sgnOf (tapeN H keccakF n ((sig.take 64).map UInt8.toNat)))
          ((tapeN H keccakF n ((sig.take 64).map UInt8.toNat)).drop 8) ≠ some c := by
        intro n c hc
        obtain ⟨-, -, -, -, hs0⟩ := core_none87 _ key msg sig [] (hnone n)
        have hc' : sampleNoble .l87 (signs ((xofN H keccakF n).ball (sig.take 64)))
            (draws ((xofN H keccakF n).ball (sig.take 64))) = some c := by
          show sampleNoble .l87 (signs ((tapeN H keccakF n ((sig.take 64).map UInt8.toNat)).map UInt8.ofNat))
            (draws ((tapeN H keccakF n ((sig.take 64).map UInt8.toNat)).map UInt8.ofNat)) = some c
          rw [signs_of _ (tapeN_lt H keccakF n _ (X.shakeBytes _)) (tapeN_len8 H keccakF n _ (X.shakeLen _)),
            draws_of _ (tapeN_lt H keccakF n _ (X.shakeBytes _))]
          exact hc
        rw [hs0] at hc'
        cases hc'
      have D := verify3_div87 hint87Spec key H E xs impl helper hash fw T callee addr dir X XC keccakF Y po so msg sig A hml hm hs
        hl hr hn hg hnv
      obtain ⟨m', b', hR⟩ := hok
      exact D 0 (.ret (verdict true)) m' b' trivial hR
  · intro hb
    exact ends5_of E xs _ (dfq87x2_verify_verdict_gen H hx pk key hkey hpk E xs impl helper hash fw T callee addr dir
      X XC Y po so msg sig A hml hm hs true hb)

/-! The helper `shakeK`. -/

theorem dfq87x2_verify_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeK impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l87 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq87x2_verify_verdict_gen shakeK xofN87_fips pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC Y po so
    msg sig A hml hm hs b hb

/-- **`verify(bytes,bytes32,bytes)` of DFQ87X2 returns the verdict of FIPS 204 ML-DSA.Verify** (Algorithm 3,
    empty context) on SHAKE128/SHAKE256 of FIPS 202 at any budget (blocksA, blocksC): L5f's
    `dfq87x2_verify_nist` without the hypothesis that SampleInBall ends within the first block. -/
theorem dfq87x2_verify_nist_full (blocksA blocksC : Nat) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeK impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verify .l87 (FIPS204.shake blocksA blocksC) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq87x2_verify_verdict pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC Y po so msg sig A hml hm hs b
    ⟨blocksA, blocksC, hb⟩

/-- **`verify(bytes,bytes32,bytes)` of DFQ87X2 returns the success word if and only if FIPS 204 accepts**
    (`FIPS204.Verdict .l87 pk msg sig [] true`), for any number of blocks of the challenge stream. -/
theorem dfq87x2_verify_iff_full (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeK impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true :=
  dfq87x2_verify_iff_gen shakeK xofN87_fips pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC Y po so msg
    sig A hml hm hs

/-! The helper `shakeH` (the function of the helper code). -/

theorem dfq87x2_verify_verdictH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeH impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l87 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq87x2_verify_verdict_gen shakeH xofN87_shakeH pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC Y po so
    msg sig A hml hm hs b hb

theorem dfq87x2_verify_nist_fullH (blocksA blocksC : Nat) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeH impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verify .l87 (FIPS204.shake blocksA blocksC) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq87x2_verify_verdictH pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC Y po so msg sig A hml hm hs b
    ⟨blocksA, blocksC, hb⟩

theorem dfq87x2_verify_iff_fullH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeH impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true :=
  dfq87x2_verify_iff_gen shakeH xofN87_shakeH pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC Y po so msg
    sig A hml hm hs

end MLDSA.KS.H87
