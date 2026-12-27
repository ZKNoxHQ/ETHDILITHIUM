/- SPDX-License-Identifier: MIT
   Soundness of the two `verify` functions of DFQ65X2 on any calldata.

   `dfq65x2_verify` and `dfq65x2_verify_ctx` give the answer for calldata that the ABI decoder
   accepts. `Revert.lean` gives the end of every other call. A run has one end
   (`reach4_end_unique`), so the two together bound what an accepting run can be.

   dfq65x2_verify_sound: if a call of `verify(bytes,bytes32,bytes)` returns the success word, then
   the calldata is well formed, the key argument is empty, the signature has 3,309 bytes and the
   verification of the base model on the message and signature read from the calldata does not
   answer false: it answers true, or it has no answer because the first 128 candidates of the tape
   do not supply the 49 draws of the challenge (the refill, which the statements do not cover).

   dfq65x2_verify_ctx_sound: the same for `verify(bytes,bytes,bytes,bytes)` and the word 1, with
   one more open case, a transcript of exactly 800 bytes.

   The `_noble` forms state the conclusion with `verifyNoble` on a public key. -/
import MLDSA.KS.Host.Revert

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt selector)

/-- `n` bytes of the calldata from byte `off`. -/
def cdBytes (E : Env3) (off n : Nat) : Bytes := (List.range n).map fun i => E.toEnv.cd (off + i)

theorem cdBytes_length (E : Env3) (off n : Nat) : (cdBytes E off n).length = n := by simp [cdBytes]

theorem cdBytes_at (E : Env3) (off n : Nat) : SigAt E.toEnv.cd off (cdBytes E off n) := by
  intro i hi
  rw [cdBytes_length] at hi
  simp [cdBytes, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]

/-- The run of the frame from its first instruction, with an empty stack, memory and return data,
    ends with `r`. -/
def Ends (E : Env3) (r : Res) : Prop :=
  ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((r, m'), buf')

theorem ends_of (E : Env3) (r : Res) (h : RunEnd E ⟨0, [], fun _ => 0, 0⟩ [] r) : Ends E r := h 0

theorem ends_unique (E : Env3) (r1 r2 : Res) (h1 : Ends E r1) (h2 : Ends E r2) (e1 : Halted r1) (e2 : Halted r2) :
    r1 = r2 := by
  obtain ⟨m1, b1, f1⟩ := h1
  obtain ⟨m2, b2, f2⟩ := h2
  exact reach4_end_unique E _ r1 r2 m1 m2 b1 b2 f1 f2 e1 e2

theorem okw_ne : wordBytes OKW ≠ wordBytes FAILW := by decide +kernel

theorem one_ne : wordBytes 1 ≠ wordBytes 0 := by decide +kernel

/-- An accepting run of `verify(bytes,bytes32,bytes)`: well-formed calldata, an empty key argument,
    3,309 signature bytes, and no rejection by the base model. -/
theorem dfq65x2_verify_sound (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      coreNoble .l65 (xofOf H) key (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false := by
  have C := X.host
  rcases verify3_dec E impl helper hash fw C hsel h4 hsz [] (fun _ => 0) 0 [] with ⟨po, so, pl, sl, D⟩ | r
  · by_cases hl : sl = 3309
    · subst hl
      by_cases hp : pl = 0
      · subst hp
        have A := abi3_of_dec E po so 3309 D hsel hsz
        refine ⟨po, so, A, fun hf => ?_⟩
        have e : Ends E (.ret (verdict false)) :=
          dfq65x2_verify key H E impl helper hash fw T callee addr dir X po so (cdBytes E 36 32)
            (cdBytes E (4 + so + 32) 3309) (by rw [cdBytes_length]; exact A) (cdBytes_length _ _ _)
            (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (cdBytes_at _ _ _) false hf
        exact okw_ne (Res.ret.inj (ends_unique E _ _ hok e trivial trivial))
      · have e := ends_of E _ (verify3_key E impl helper hash fw C po so pl D hsel hsz X.helperHash hp []
          (fun _ => 0) 0 [])
        exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
    · have e := ends_of E _ (verify3_length E impl helper hash fw C po so pl sl D hsel hsz hl [] (fun _ => 0) 0 [])
      exact absurd (Res.ret.inj (ends_unique E _ _ hok e trivial trivial)) okw_ne
  · exact Res.noConfusion (ends_unique E _ _ hok (ends_of E _ r) trivial trivial)

/-- The same with `verifyNoble` on a public key whose expansion is `key`. -/
theorem dfq65x2_verify_sound_noble (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf X0 H) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 X0 pk = some key) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      verifyNoble .l65 X0 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false := by
  obtain ⟨po, so, A, hne⟩ := dfq65x2_verify_sound key H E impl helper hash fw T callee addr dir X hsel h4 hsz hok
  refine ⟨po, so, A, fun hf => hne ?_⟩
  rw [← core_xof X0 H hx]
  exact verify_core X0 pk _ _ [] key hkey false hf

/-- An accepting run of `verify(bytes,bytes,bytes,bytes)`: well-formed calldata, an empty key
    argument, 3,309 signature bytes, a context of at most 255 bytes, and no rejection by the base
    model unless the transcript has exactly 800 bytes. -/
theorem dfq65x2_verify_ctx_sound (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      (66 + cl + ml = 800 ∨
        coreNoble .l65 (xofOf H) key (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
          (cdBytes E (4 + co + 32) cl) ≠ some false) := by
  have C := X.host
  rcases verify4_dec E impl helper hash fw C hsel h4 hsz [] (fun _ => 0) 0 []
    with ⟨po, mo, so, co, pl, ml, sl, cl, D⟩ | r
  · by_cases hl : sl = 3309
    · subst hl
      by_cases hp : pl = 0
      · subst hp
        by_cases hc : cl ≤ 255
        · have A := abi4_of_dec E po mo so co ml 3309 cl D hsel hsz
          refine ⟨po, mo, so, co, ml, cl, A, hc, ?_⟩
          by_cases h8 : 66 + cl + ml = 800
          · exact Or.inl h8
          · refine Or.inr (fun hf => ?_)
            have e : Ends E (.ret (verdictC false)) :=
              dfq65x2_verify_ctx key H E impl helper hash fw T callee addr dir X po mo so co
                (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl)
                (by rw [cdBytes_length, cdBytes_length, cdBytes_length]; exact A) (cdBytes_length _ _ _)
                (by rw [cdBytes_length]; exact hc) (by rw [cdBytes_length, cdBytes_length]; exact h8)
                (cdBytes_at _ _ _) (cdBytes_at _ _ _) (cdBytes_at _ _ _) false hf
            exact one_ne (Res.ret.inj (ends_unique E _ _ hok e trivial trivial))
        · have e := ends_of E _ (verify4_ctx E impl helper hash fw C po mo so co ml cl D hsel hsz X.helperHash
            (by omega) [] (fun _ => 0) 0 [])
          exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
      · have e := ends_of E _ (verify4_key E impl helper hash fw C po mo so co pl ml cl D hsel hsz X.helperHash hp []
          (fun _ => 0) 0 [])
        exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
    · have e := ends_of E _ (verify4_length E impl helper hash fw C po mo so co pl ml sl cl D hsel hsz hl []
        (fun _ => 0) 0 [])
      exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
  · exact Res.noConfusion (ends_unique E _ _ hok (ends_of E _ r) trivial trivial)

/-- The same with `verifyNoble` on a public key whose expansion is `key`. -/
theorem dfq65x2_verify_ctx_sound_noble (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf X0 H) (pk : Bytes)
    (key : Key) (hkey : expandNoble .l65 X0 pk = some key) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      (66 + cl + ml = 800 ∨
        verifyNoble .l65 X0 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
          (cdBytes E (4 + co + 32) cl) ≠ some false) := by
  obtain ⟨po, mo, so, co, ml, cl, A, hc, h⟩ :=
    dfq65x2_verify_ctx_sound key H E impl helper hash fw T callee addr dir X hsel h4 hsz hok
  refine ⟨po, mo, so, co, ml, cl, A, hc, ?_⟩
  rcases h with h | h
  · exact Or.inl h
  · refine Or.inr (fun hf => h ?_)
    rw [← core_xof X0 H hx]
    exact verify_core X0 pk _ _ _ key hkey false hf

end MLDSA.KS.Host
