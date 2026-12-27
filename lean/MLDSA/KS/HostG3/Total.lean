/- SPDX-License-Identifier: MIT
   The refusals of `verify(bytes,bytes32,bytes)` in DFQ65G3 and the soundness of its answer on any
   calldata with its selector (Host/Revert.lean and Host/Total.lean for DFQ65X2).

   verify3_decG3: the ABI decoder accepts the calldata (`Dec3`) or the call reverts without data
   (one generated piece per failing test, `PathsRev.lean`).
   verify3_lengthG3: a signature whose length is not 3,309 returns the failure word.
   verify3_keyG3: length 3,309 and a key argument that is not empty: revert with BadPubKeyBlob().
   (DFQ65G3 has no helper code-hash test: the helper is the contract itself.)
   dfq65g3_verify_sound: if a call with the selector of `verify(bytes,bytes32,bytes)` returns the
   success word, the calldata is well formed, the key argument is empty, the signature has 3,309 bytes,
   and the base model on the message and signature read from the calldata does not answer false. -/
import MLDSA.KS.HostG3.Verify
import MLDSA.KS.HostG3.PathsRev
import MLDSA.KS.Host.Total

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt selector)

/-- From the first byte of the runtime to the dispatcher, for the selector of `verify`. -/
theorem head_runG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (hsel : selector E.toEnv.cd = 0x24ad318) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf ⟨40, impl :: S, mem, rds⟩ buf := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  by_cases h : E.self = impl
  · exact tHeadSelf E impl helper C S mem rds buf (by rw [if_pos h]; decide) (by rw [hs]; decide)
      (by rw [hs]; decide) (by rw [hs]; decide)
  · exact tHeadOther E impl helper C S mem rds buf (by rw [if_neg h])

/-- The decoder of `verify(bytes,bytes32,bytes)`: it accepts the calldata or the call reverts
    without data. -/
theorem verify3_decG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∃ po so pl sl, Dec3 E po so pl sl) ∨ RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  have r0 := head_runG3 E impl helper C hsel S mem rds buf
  have g1 := ge4 E h4
  have g2 : (if 0x24ad318 = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) ≠ 0 := by rw [hs]; decide
  have fin : ∀ r : RunEnd E ⟨40, impl :: S, mem, rds⟩ buf (.rev (readMem (mstore mem 64 128) 0 0)),
      RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := fun r => run_end r0 (by rw [rm_zero] at r; exact r)
  by_cases hv : E.callvalue = 0
  · by_cases hh : 4 + 96 ≤ E.cdsize
    · have g3 := head_ok E h4 hsz 96 (by decide) hh
      rcases abi_arg_or E 4 hsz with ⟨po, pl, hpo, hpl, pb⟩ | f1 | ⟨p1, f2⟩ | ⟨p1, p2, f3⟩ | ⟨p1, p2, p3, f4⟩
      · obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl hpo hpl hsz pb
        rcases abi_arg_or E 68 hsz with ⟨so, sl, hso, hsl, sb⟩ | f1 | ⟨s1, f2⟩ | ⟨s1, s2, f3⟩ | ⟨s1, s2, s3, f4⟩
        · exact Or.inl ⟨po, so, pl, sl, hv, by omega, hpo, hso, hpl, hsl, pb, sb⟩
        · exact Or.inr (fin (tAbi3_6 E impl helper C impl S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 f1))
        · exact Or.inr (fin (tAbi3_7 E impl helper C impl S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 f2))
        · exact Or.inr (fin (tAbi3_8 E impl helper C impl S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 s2 f3))
        · exact Or.inr (fin (tAbi3_9 E impl helper C impl S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 s2 s3 f4))
      · exact Or.inr (fin (tAbi3_2 E impl helper C impl S mem rds buf g1 g2 hv g3 f1))
      · exact Or.inr (fin (tAbi3_3 E impl helper C impl S mem rds buf g1 g2 hv g3 p1 f2))
      · exact Or.inr (fin (tAbi3_4 E impl helper C impl S mem rds buf g1 g2 hv g3 p1 p2 f3))
      · exact Or.inr (fin (tAbi3_5 E impl helper C impl S mem rds buf g1 g2 hv g3 p1 p2 p3 f4))
    · exact Or.inr (fin (tAbi3_1 E impl helper C impl S mem rds buf g1 g2 hv (head_bad E h4 hsz 96 (by decide) hh)))
  · exact Or.inr (fin (tAbi3_0 E impl helper C impl S mem rds buf g1 g2 hv))

/-- From the first byte of the runtime to the test of the signature length, for any key argument. -/
theorem entry_run3G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (po so pl sl : Nat)
    (D : Dec3 E po so pl sl) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨650, 785 :: wxor 0xced sl :: pl :: (4 + so + 32) :: 0x24ad318 :: impl :: S, mstore mem 64 128, rds⟩ buf := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  have h2 := D.head
  have h3 := D.pob
  have h4 := D.sob
  have r0 := head_runG3 E impl helper C hsel S mem rds buf
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl D.hpo D.hpl hsz h3
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl D.hso D.hsl hsz h4
  have r := tEnter E impl helper C impl S mem rds buf (ge4 E (by omega)) (by rw [hs]; decide) D.value
    (head_ok E (by omega) hsz 96 (by decide) (by omega)) p1 p2 p3 p4 s1 s2 s3 s4
  rw [D.hso, Rec.wadd_small 4 so (by omega), D.hsl, D.hpo, Rec.wadd_small 4 po (by omega), D.hpl,
    Rec.wadd_small (4 + so) 32 (by omega), hs] at r
  exact run_trans r0 r

/-- A signature whose length is not 3,309: the failure word, whatever the key argument is. -/
theorem verify3_lengthG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (po so pl sl : Nat)
    (D : Dec3 E po so pl sl) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64) (hsl : sl ≠ 3309)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  have r1 := entry_run3G3 E impl helper C po so pl sl D hsel hsz S mem rds buf
  have r2 := tLength E impl helper C (wxor 0xced sl) pl (4 + so + 32) 0x24ad318 impl S (mstore mem 64 128) rds buf
    (fun h => hsl (xor_zero_eq _ _ h).symm)
  rw [len_ret] at r2
  exact run_end r1 r2

/-- Length 3,309 and a key argument that is not empty: revert with BadPubKeyBlob(). -/
theorem verify3_keyG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (po so pl : Nat)
    (D : Dec3 E po so pl 3309) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64)
    (hpl : pl ≠ 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0x222dc003)) := by
  have r1 := entry_run3G3 E impl helper C po so pl 3309 D hsel hsz S mem rds buf
  have r2 := tBadKey3 E impl helper C (wxor 0xced 3309) pl (4 + so + 32) 0x24ad318 impl S (mstore mem 64 128)
    rds buf (by decide) hpl
  rw [err_blob] at r2
  exact run_end r1 r2

/-- An accepting run of `verify(bytes,bytes32,bytes)` of DFQ65G3: well-formed calldata, an empty key
    argument, 3,309 signature bytes, and no rejection by the base model. -/
theorem dfq65g3_verify_sound (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      coreNoble .l65 (xofOf H) key (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false := by
  have C := X.host
  rcases verify3_decG3 E impl helper C hsel h4 hsz [] (fun _ => 0) 0 [] with ⟨po, so, pl, sl, D⟩ | r
  · by_cases hl : sl = 3309
    · subst hl
      by_cases hp : pl = 0
      · subst hp
        have A := abi3_of_dec E po so 3309 D hsel hsz
        refine ⟨po, so, A, fun hf => ?_⟩
        have e : Ends E (.ret (verdict false)) :=
          dfq65g3_verify key H E impl helper callee addr dir X po so (cdBytes E 36 32)
            (cdBytes E (4 + so + 32) 3309) (by rw [cdBytes_length]; exact A) (cdBytes_length _ _ _)
            (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (cdBytes_at _ _ _) false hf
        exact okw_ne (Res.ret.inj (ends_unique E _ _ hok e trivial trivial))
      · have e := ends_of E _ (verify3_keyG3 E impl helper C po so pl D hsel hsz hp [] (fun _ => 0) 0 [])
        exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
    · have e := ends_of E _ (verify3_lengthG3 E impl helper C po so pl sl D hsel hsz hl [] (fun _ => 0) 0 [])
      exact absurd (Res.ret.inj (ends_unique E _ _ hok e trivial trivial)) okw_ne
  · exact Res.noConfusion (ends_unique E _ _ hok (ends_of E _ r) trivial trivial)

/-- The same with `verifyNoble` on a public key whose expansion is `key`. -/
theorem dfq65g3_verify_sound_noble (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf X0 H) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 X0 pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      verifyNoble .l65 X0 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false := by
  obtain ⟨po, so, A, hne⟩ := dfq65g3_verify_sound key H E impl helper callee addr dir X hsel h4 hsz hok
  refine ⟨po, so, A, fun hf => hne ?_⟩
  rw [← core_xof X0 H hx]
  exact verify_core X0 pk _ _ [] key hkey false hf

end MLDSA.KS.Host
