/- SPDX-License-Identifier: MIT
   L20b: the calls of `verify(bytes,bytes32,bytes)` that the host of DFQ44G3 refuses (port of the verify3 part of
   L14c/Reject87.lean on the generated path pieces of L20b/HRev.lean).

   * `head_run44G`: from byte 0 to the dispatcher (pc 40, the immutable `impl` pushed), for the selector of verify3.
   * `verify3_dec44G`: the ABI decoder accepts the calldata (`Host.Dec3`) or the call reverts without data.
   * `entry_run3_44G`, `verify3_length44G` (failure word), `verify3_key44G` (revert, non-empty key argument).
   * **`abi3_of_ok44G`**: a frame (Evm5) with the selector of verify3 that returns the success word has the calldata
     of `Abi3 E po so 2420`. -/
import L20b.HRev
import L20b.Entry
import L14c.Reject87
import L5f.Nist44

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Dec3 abi_arg abi_arg_or head_ok head_bad ge4 rm_zero verdict FAILW wslt_small)
open MLDSA.KS.Dec (selector)

/-- From the first byte to the dispatcher (pc 40), for the selector of `verify(bytes,bytes32,bytes)`. -/
theorem head_run44G (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (hsel : selector E.toEnv.cd = 0x24ad318) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf ⟨40, impl :: S, mem, rds⟩ buf := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  by_cases h : E.self = impl
  · exact pHeadSelf E impl helper fw T C S mem rds buf (by rw [if_pos h]; decide) (by rw [hs]; decide)
      (by rw [hs]; decide) (by rw [hs]; decide)
  · exact pHeadOther E impl helper fw T C S mem rds buf (by rw [if_neg h])

/-- The decoder of `verify(bytes,bytes32,bytes)` of DFQ44G3: it accepts the calldata or the call reverts without
    data. -/
theorem verify3_dec44G (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∃ po so pl sl, Dec3 E po so pl sl) ∨ RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  have r0 := head_run44G E impl helper fw T C hsel S mem rds buf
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
        · exact Or.inr (fin (pAbi3_6 E impl helper fw T C impl S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 f1))
        · exact Or.inr (fin (pAbi3_7 E impl helper fw T C impl S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 f2))
        · exact Or.inr (fin (pAbi3_8 E impl helper fw T C impl S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 s2 f3))
        · exact Or.inr (fin (pAbi3_9 E impl helper fw T C impl S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 s2 s3 f4))
      · exact Or.inr (fin (pAbi3_2 E impl helper fw T C impl S mem rds buf g1 g2 hv g3 f1))
      · exact Or.inr (fin (pAbi3_3 E impl helper fw T C impl S mem rds buf g1 g2 hv g3 p1 f2))
      · exact Or.inr (fin (pAbi3_4 E impl helper fw T C impl S mem rds buf g1 g2 hv g3 p1 p2 f3))
      · exact Or.inr (fin (pAbi3_5 E impl helper fw T C impl S mem rds buf g1 g2 hv g3 p1 p2 p3 f4))
    · exact Or.inr (fin (pAbi3_1 E impl helper fw T C impl S mem rds buf g1 g2 hv
        (head_bad E h4 hsz 96 (by decide) hh)))
  · exact Or.inr (fin (pAbi3_0 E impl helper fw T C impl S mem rds buf g1 g2 hv))

/-- From the first byte of the runtime to the test of the signature length, for any key argument. -/
theorem entry_run3_44G (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (po so pl sl : Nat) (D : Dec3 E po so pl sl) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨650, 785 :: wxor 0x974 sl :: pl :: (4 + so + 32) :: 0x24ad318 :: impl :: S, mstore mem 64 128, rds⟩ buf := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  have h2 := D.head
  have h3 := D.pob
  have h4 := D.sob
  have r0 := head_run44G E impl helper fw T C hsel S mem rds buf
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl D.hpo D.hpl hsz h3
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl D.hso D.hsl hsz h4
  have r := pEnter E impl helper fw T C (impl :: S) mem rds buf (ge4 E (by omega)) (by rw [hs]; decide) D.value
    (head_ok E (by omega) hsz 96 (by decide) (by omega)) p1 p2 p3 p4 s1 s2 s3 s4
  rw [D.hso, Rec.wadd_small 4 so (by omega), D.hsl, D.hpo, Rec.wadd_small 4 po (by omega), D.hpl,
    Rec.wadd_small (4 + so) 32 (by omega), hs] at r
  exact run_trans r0 r

/-- A signature whose length is not 2420: the failure word, whatever the key argument. -/
theorem verify3_length44G (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (po so pl sl : Nat) (D : Dec3 E po so pl sl) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64)
    (hsl : sl ≠ 2420) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (verdict false)) := by
  have r1 := entry_run3_44G E impl helper fw T C po so pl sl D hsel hsz S mem rds buf
  have r2 := pLength E impl helper fw T C (wxor 0x974 sl) pl (4 + so + 32) 0x24ad318 (impl :: S) (mstore mem 64 128)
    rds buf (fun h => hsl (Host.xor_zero_eq _ _ h).symm)
  rw [Host.len_ret] at r2
  exact run_end r1 r2

/-- Length 2420 and a key argument that is not empty: revert (BadPubKeyBlob()). -/
theorem verify3_key44G (E : Env3) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (po so pl : Nat) (D : Dec3 E po so pl 2420) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64)
    (hpl : pl ≠ 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d) := by
  have r1 := entry_run3_44G E impl helper fw T C po so pl 2420 D hsel hsz S mem rds buf
  have r2 := pBadKey3 E impl helper fw T C (wxor 0x974 2420) pl (4 + so + 32) 0x24ad318 (impl :: S)
    (mstore mem 64 128) rds buf (by decide) hpl
  exact ⟨_, run_end r1 r2⟩

/-- **A frame of DFQ44G3 with the selector of `verify(bytes,bytes32,bytes)` that returns the success word has the
    calldata of `Abi3` with a signature of 2420 bytes** (only the host code is used). -/
theorem abi3_of_ok44G (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (C : HostCode44G E impl helper fw T)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends5 E xs (.ret (verdict true))) :
    ∃ po so, Abi3 E po so 2420 := by
  rcases verify3_dec44G E impl helper fw T C hsel h4 hsz [] (fun _ => 0) 0 [] with ⟨po, so, pl, sl, D⟩ | hr
  · by_cases hsl : sl = 2420
    · subst hsl
      by_cases hpl : pl = 0
      · subst hpl
        exact ⟨po, so, Host.abi3_of_dec E po so 2420 D hsel hsz⟩
      · obtain ⟨d, hr⟩ := verify3_key44G E impl helper fw T C po so pl D hsel hsz hpl [] _ 0 []
        exact absurd hok (L14c.not_ok_of_end E xs _ _ hr (by intro h; cases h) (by intro h; cases h) trivial)
    · have hr := verify3_length44G E impl helper fw T C po so pl sl D hsel hsz hsl [] (fun _ => 0) 0 []
      exact absurd hok (L14c.not_ok_of_end E xs _ _ hr (by intro h; cases h)
        (fun h => MLDSA.KS.H44.verdict_ne (Res.ret.inj h).symm) trivial)
  · exact absurd hok (L14c.not_ok_of_end E xs _ _ hr (by intro h; cases h) (by intro h; cases h) trivial)

end L20b
