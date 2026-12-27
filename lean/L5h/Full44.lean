/- SPDX-License-Identifier: MIT
   L5h: `verify(bytes,bytes32,bytes)` of DFQ44X2 against FIPS 204 ML-DSA.Verify, in both directions and
   with no hypothesis on SampleInBall (port of L1b/Frame.lean, L1c/Complete.lean and Headline/IffH.lean
   to ML-DSA-44, on top of Verify44N.lean).

   dfq44x2_verify_verdict_gen: for a helper function H whose XOF is FIPS 202 at every budget (`XofN44`),
     a verdict b of FIPS 204 (`FIPS204.Verdict .l44 pk msg sig [] b`, at some budget of SHAKE) is the
     word that the frame returns.
   dfq44x2_verify_iff_gen: the frame returns the success word iff FIPS 204 accepts.
   dfq44x2_verify_verdict, dfq44x2_verify_nist_full, dfq44x2_verify_iff_full: the same with the helper
     `shakeK` (the function of L5f's `dfq44x2_verify_nist`), for any budget (blocksA, blocksC) of FIPS 204.
   dfq44x2_verify_verdictH, dfq44x2_verify_nist_fullH, dfq44x2_verify_iff_fullH: with `shakeH`, the
     function that the code of the SHAKE helper computes. -/
import L5h.Verify44N

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Host (Abi3 SigAt verdict xofN signs_of draws_of PermEnv tapeN tapeN_lt tapeN_len8 shakeK keccakF
  verify_lift key_at)
open MLDSA.KS.Helper (shakeH)

/-- **A verdict of FIPS 204 is the word that `verify(bytes,bytes32,bytes)` of DFQ44X2 returns**, for a helper
    function whose XOF is FIPS 202 at every budget, with no hypothesis on SampleInBall. -/
theorem dfq44x2_verify_verdict_gen (H : List Nat → List Nat) (hx : ∀ a n, XofN44 (fips a (n + 1)) H keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l44 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l44 a c pk msg sig [] key b hk hpk hb
  exact dfq44x2_verify_n key H E xs impl helper hash fw T callee addr dir X keccakF Y po so msg sig A hml hm hs n b
    (by rw [← core_xofN44 (fips A0 (n + 1)) H keccakF n (hx A0 n)]; exact verify_core44 _ pk msg sig [] key hk' b hv)

/-- **`verify(bytes,bytes32,bytes)` of DFQ44X2 returns the success word if and only if FIPS 204 accepts** the
    message and the signature of the calldata (ML-DSA.Verify, Algorithm 3, empty context, at some budget of
    SHAKE), for a helper function whose XOF is FIPS 202 at every budget. -/
theorem dfq44x2_verify_iff_gen (H : List Nat → List Nat) (hx : ∀ a n, XofN44 (fips a (n + 1)) H keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true := by
  constructor
  · intro hok
    obtain ⟨a, c0, hk⟩ := hkey
    by_cases hex : ∃ n b, coreNoble .l44 (xofN H keccakF n) key msg sig [] = some b
    · obtain ⟨n, b, hb⟩ := hex
      have Rb := ends5_of E xs _ (dfq44x2_verify_n key H E xs impl helper hash fw T callee addr dir X keccakF Y po so
        msg sig A hml hm hs n b hb)
      have e := ends5_unique E xs _ _ hok Rb trivial trivial
      have hbt : b = true := by
        cases b with
        | true => rfl
        | false => exact absurd (Res.ret.inj e) verdict_ne
      subst hbt
      have hk' := key_at .l44 a c0 pk key hk a (n + 1) (Nat.le_refl _)
      have hc := hb
      rw [← core_xofN44 (fips a (n + 1)) H keccakF n (hx a n)] at hc
      have hv := verify_of_core44 _ pk msg sig [] key hk' hpk (Nat.zero_le _) true hc
      refine ⟨a, n + 1, ?_⟩
      rw [← fips_standard]
      exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv
    · exfalso
      have hnone : ∀ n, coreNoble .l44 (xofN H keccakF n) key msg sig [] = none := by
        intro n
        cases h : coreNoble .l44 (xofN H keccakF n) key msg sig [] with
        | none => rfl
        | some b => exact absurd ⟨n, b, h⟩ hex
      obtain ⟨hl, hr, hn, hg, -⟩ := core_none44 _ key msg sig [] (hnone 0)
      have hnv : ∀ n c, sampleNoble .l44 (sgnOf (tapeN H keccakF n ((sig.take 32).map UInt8.toNat)))
          ((tapeN H keccakF n ((sig.take 32).map UInt8.toNat)).drop 8) ≠ some c := by
        intro n c hc
        obtain ⟨-, -, -, -, hs0⟩ := core_none44 _ key msg sig [] (hnone n)
        have hc' : sampleNoble .l44 (signs ((xofN H keccakF n).ball (sig.take 32)))
            (draws ((xofN H keccakF n).ball (sig.take 32))) = some c := by
          show sampleNoble .l44 (signs ((tapeN H keccakF n ((sig.take 32).map UInt8.toNat)).map UInt8.ofNat))
            (draws ((tapeN H keccakF n ((sig.take 32).map UInt8.toNat)).map UInt8.ofNat)) = some c
          rw [signs_of _ (tapeN_lt H keccakF n _ (X.shakeBytes _)) (tapeN_len8 H keccakF n _ (X.shakeLen _)),
            draws_of _ (tapeN_lt H keccakF n _ (X.shakeBytes _))]
          exact hc
        rw [hs0] at hc'
        cases hc'
      have D := verify3_div44 key H E xs impl helper hash fw T callee addr dir X keccakF Y po so msg sig A hml hm hs
        hl hr hn hg hnv
      obtain ⟨m', b', hR⟩ := hok
      exact D 0 (.ret (verdict true)) m' b' trivial hR
  · intro hb
    exact ends5_of E xs _ (dfq44x2_verify_verdict_gen H hx pk key hkey hpk E xs impl helper hash fw T callee addr dir
      X Y po so msg sig A hml hm hs true hb)

/-! The helper `shakeK`. -/

theorem dfq44x2_verify_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key shakeK impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l44 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44x2_verify_verdict_gen shakeK xofN44_fips pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po so
    msg sig A hml hm hs b hb

/-- **`verify(bytes,bytes32,bytes)` of DFQ44X2 returns the verdict of FIPS 204 ML-DSA.Verify** (Algorithm 3,
    empty context) on SHAKE128/SHAKE256 of FIPS 202 at any budget (blocksA, blocksC): L5f's
    `dfq44x2_verify_nist` without the hypothesis that SampleInBall ends within the first block. -/
theorem dfq44x2_verify_nist_full (blocksA blocksC : Nat) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key shakeK impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verify .l44 (FIPS204.shake blocksA blocksC) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44x2_verify_verdict pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po so msg sig A hml hm hs b
    ⟨blocksA, blocksC, hb⟩

/-- **`verify(bytes,bytes32,bytes)` of DFQ44X2 returns the success word if and only if FIPS 204 accepts**
    (`FIPS204.Verdict .l44 pk msg sig [] true`), for any number of blocks of the challenge stream. -/
theorem dfq44x2_verify_iff_full (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key shakeK impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true :=
  dfq44x2_verify_iff_gen shakeK xofN44_fips pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po so msg
    sig A hml hm hs

/-! The helper `shakeH` (the function of the helper code). -/

theorem dfq44x2_verify_verdictH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l44 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44x2_verify_verdict_gen shakeH xofN44_shakeH pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po so
    msg sig A hml hm hs b hb

theorem dfq44x2_verify_nist_fullH (blocksA blocksC : Nat) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verify .l44 (FIPS204.shake blocksA blocksC) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44x2_verify_verdictH pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po so msg sig A hml hm hs b
    ⟨blocksA, blocksC, hb⟩

theorem dfq44x2_verify_iff_fullH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true :=
  dfq44x2_verify_iff_gen shakeH xofN44_shakeH pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po so msg
    sig A hml hm hs

end MLDSA.KS.H44
