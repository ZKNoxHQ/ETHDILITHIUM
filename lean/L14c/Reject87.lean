/- SPDX-License-Identifier: MIT
   L14c: the calls that the host of DFQ87X2 refuses on its two `verify` functions (port of L14a/Reject.lean to
   ML-DSA-87, on the generated path pieces of L14c/H87XRev.lean), and the soundness of both entries from the
   selector alone, without `Abi3`/`Abi4`.

   * `verify3_dec87`, `verify4_dec87`: the ABI decoder accepts the calldata (`Host.Dec3`/`Host.Dec4`) or the
     call reverts without data.
   * `entry_run3_87`, `entry_run4_87`: from byte 0 to the test of the signature length, for any key argument.
   * `verify3_length87` (failure word), `verify3_key87`, `verify4_length87`, `verify4_key87`,
     `verify4_ctx87` (reverts): the tests after the decoder, for the helper of the constructor.
   * **`abi3_of_ok87`**, **`abi4_of_ok87`**: a frame (Evm5) whose selector is the one of the entry and that
     returns the success word has calldata `Abi3 E po so 4627` (resp. `Abi4 E po mo so co ml 4627 cl` with
     cl ≤ 255). -/
import L14c.H87XRev
import L14c.H87XCtx
import L5k.Nist87
import MLDSA.KS.Host.Total
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L14c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 Dec3 Dec4 abi_arg abi_arg_or head_ok head_bad ge4 rm_zero verdict verdictC FAILW
  wslt_small)
open MLDSA.KS.H87 (HostCode87 HostEnv87 HostCode87X)
open MLDSA.KS.Dec (selector)

/-- From the first byte to the dispatcher (pc 39), for a selector other than the kernel's. -/
theorem head_run87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (XC : HostCode87X E)
    (hk : selector E.toEnv.cd ≠ 0xface6501) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf ⟨39, S, mem, rds⟩ buf := by
  by_cases hs : E.self = impl
  · exact H87.pHeadSelf E impl helper hash fw T C S mem rds buf (by rw [if_pos hs]; decide)
      (if_neg (fun h => hk h.symm))
  · exact H87.pHeadOther E impl helper hash fw T C S mem rds buf (by rw [if_neg hs])

/-! `verify(bytes,bytes32,bytes)`. -/

/-- The decoder of `verify(bytes,bytes32,bytes)` of DFQ87X2: it accepts the calldata or the call reverts
    without data. -/
theorem verify3_dec87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (XC : HostCode87X E)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∃ po so pl sl, Dec3 E po so pl sl) ∨ RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  have r0 := head_run87 E impl helper hash fw T C XC (by rw [hsel]; decide) S mem rds buf
  have g1 := ge4 E h4
  have g2 : (if 0x24ad318 = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) ≠ 0 := by rw [hs]; decide
  have fin : ∀ r : RunEnd E ⟨39, S, mem, rds⟩ buf (.rev (readMem (mstore mem 64 128) 0 0)),
      RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := fun r => run_end r0 (by rw [rm_zero] at r; exact r)
  by_cases hv : E.callvalue = 0
  · by_cases hh : 4 + 96 ≤ E.cdsize
    · have g3 := head_ok E h4 hsz 96 (by decide) hh
      rcases abi_arg_or E 4 hsz with ⟨po, pl, hpo, hpl, pb⟩ | f1 | ⟨p1, f2⟩ | ⟨p1, p2, f3⟩ | ⟨p1, p2, p3, f4⟩
      · obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl hpo hpl hsz pb
        rcases abi_arg_or E 68 hsz with ⟨so, sl, hso, hsl, sb⟩ | f1 | ⟨s1, f2⟩ | ⟨s1, s2, f3⟩ | ⟨s1, s2, s3, f4⟩
        · exact Or.inl ⟨po, so, pl, sl, hv, by omega, hpo, hso, hpl, hsl, pb, sb⟩
        · exact Or.inr (fin (H87.pAbi3_6 E impl helper hash fw T C XC S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 f1))
        · exact Or.inr (fin (H87.pAbi3_7 E impl helper hash fw T C XC S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 f2))
        · exact Or.inr (fin (H87.pAbi3_8 E impl helper hash fw T C XC S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 s2 f3))
        · exact Or.inr (fin (H87.pAbi3_9 E impl helper hash fw T C XC S mem rds buf g1 g2 hv g3 p1 p2 p3 p4 s1 s2 s3 f4))
      · exact Or.inr (fin (H87.pAbi3_2 E impl helper hash fw T C XC S mem rds buf g1 g2 hv g3 f1))
      · exact Or.inr (fin (H87.pAbi3_3 E impl helper hash fw T C XC S mem rds buf g1 g2 hv g3 p1 f2))
      · exact Or.inr (fin (H87.pAbi3_4 E impl helper hash fw T C XC S mem rds buf g1 g2 hv g3 p1 p2 f3))
      · exact Or.inr (fin (H87.pAbi3_5 E impl helper hash fw T C XC S mem rds buf g1 g2 hv g3 p1 p2 p3 f4))
    · exact Or.inr (fin (H87.pAbi3_1 E impl helper hash fw T C XC S mem rds buf g1 g2 hv
        (head_bad E h4 hsz 96 (by decide) hh)))
  · exact Or.inr (fin (H87.pAbi3_0 E impl helper hash fw T C XC S mem rds buf g1 g2 hv))

/-- From the first byte of the runtime to the test of the signature length, for any key argument. -/
theorem entry_run3_87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (XC : HostCode87X E)
    (po so pl sl : Nat) (D : Dec3 E po so pl sl) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨765, 972 :: wxor 0x1213 sl :: pl :: (4 + so + 32) :: 0x24ad318 :: S, mstore mem 64 128, rds⟩ buf := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  have h2 := D.head
  have h3 := D.pob
  have h4 := D.sob
  have r0 := head_run87 E impl helper hash fw T C XC (by rw [hsel]; decide) S mem rds buf
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl D.hpo D.hpl hsz h3
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl D.hso D.hsl hsz h4
  have r := H87.pEnter E impl helper hash fw T C S mem rds buf (ge4 E (by omega)) (by rw [hs]; decide) D.value
    (head_ok E (by omega) hsz 96 (by decide) (by omega)) p1 p2 p3 p4 s1 s2 s3 s4
  rw [D.hso, Rec.wadd_small 4 so (by omega), D.hsl, D.hpo, Rec.wadd_small 4 po (by omega), D.hpl,
    Rec.wadd_small (4 + so) 32 (by omega), hs] at r
  exact run_trans r0 r

/-- A signature whose length is not 4627: the failure word, whatever the key argument. -/
theorem verify3_length87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (XC : HostCode87X E)
    (po so pl sl : Nat) (D : Dec3 E po so pl sl) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64)
    (hsl : sl ≠ 4627) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (verdict false)) := by
  have r1 := entry_run3_87 E impl helper hash fw T C XC po so pl sl D hsel hsz S mem rds buf
  have r2 := H87.pLength E impl helper hash fw T C (wxor 0x1213 sl) pl (4 + so + 32) 0x24ad318 S (mstore mem 64 128)
    rds buf (fun h => hsl (Host.xor_zero_eq _ _ h).symm)
  rw [Host.len_ret] at r2
  exact run_end r1 r2

/-- Length 4627, the helper of the constructor, a key argument that is not empty: revert (BadPubKeyBlob()). -/
theorem verify3_key87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (XC : HostCode87X E)
    (po so pl : Nat) (D : Dec3 E po so pl 4627) (hsel : selector E.toEnv.cd = 0x24ad318) (hsz : E.cdsize < 2^64)
    (hcode : E.codehash helper = hash) (hpl : pl ≠ 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    ∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d) := by
  have r1 := entry_run3_87 E impl helper hash fw T C XC po so pl 4627 D hsel hsz S mem rds buf
  have r2 := H87.pBadKey3 E impl helper hash fw T C XC (wxor 0x1213 4627) pl (4 + so + 32) 0x24ad318 S (mstore mem 64 128)
    rds buf (by decide) (by rw [hcode]; exact Nat.xor_self _) hpl
  exact ⟨_, run_end r1 r2⟩

/-! `verify(bytes,bytes,bytes,bytes)`. -/

/-- The decoder of `verify(bytes,bytes,bytes,bytes)` of DFQ87X2: it accepts the calldata or the call reverts
    without data. -/
theorem verify4_dec87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (XC : HostCode87X E)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∃ po mo so co pl ml sl cl, Dec4 E po mo so co pl ml sl cl) ∨ RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x67874cf := hsel
  have r0 := head_run87 E impl helper hash fw T C XC (by rw [hsel]; decide) S mem rds buf
  have g1 := ge4 E h4
  have g2 : (if 0x24ad318 = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) = 0 := by rw [hs]; decide
  have g2' : (if 0x67874cf = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) ≠ 0 := by rw [hs]; decide
  have fin : ∀ r : RunEnd E ⟨39, S, mem, rds⟩ buf (.rev (readMem (mstore mem 64 128) 0 0)),
      RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := fun r => run_end r0 (by rw [rm_zero] at r; exact r)
  by_cases hv : E.callvalue = 0
  · by_cases hh : 4 + 128 ≤ E.cdsize
    · have g3 := head_ok E h4 hsz 128 (by decide) hh
      rcases abi_arg_or E 4 hsz with ⟨po, pl, hpo, hpl, pb⟩ | f1 | ⟨p1, f2⟩ | ⟨p1, p2, f3⟩ | ⟨p1, p2, p3, f4⟩
      · obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl hpo hpl hsz pb
        rcases abi_arg_or E 36 hsz with ⟨mo, ml, hmo, hml, mb⟩ | f1 | ⟨m1, f2⟩ | ⟨m1, m2, f3⟩ | ⟨m1, m2, m3, f4⟩
        · obtain ⟨m1, m2, m3, m4⟩ := abi_arg E 36 mo ml hmo hml hsz mb
          rcases abi_arg_or E 68 hsz with ⟨so, sl, hso, hsl, sb⟩ | f1 | ⟨s1, f2⟩ | ⟨s1, s2, f3⟩ | ⟨s1, s2, s3, f4⟩
          · obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl hso hsl hsz sb
            rcases abi_arg_or E 100 hsz with ⟨co, cl, hco, hcl, cb⟩ | f1 | ⟨c1, f2⟩ | ⟨c1, c2, f3⟩ | ⟨c1, c2, c3, f4⟩
            · exact Or.inl ⟨po, mo, so, co, pl, ml, sl, cl, hv, by omega, hpo, hmo, hso, hco, hpl, hml, hsl, hcl, pb,
                mb, sb, cb⟩
            · exact Or.inr (fin (H87.pAbi4_14 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3
                m4 s1 s2 s3 s4 f1))
            · exact Or.inr (fin (H87.pAbi4_15 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3
                m4 s1 s2 s3 s4 c1 f2))
            · exact Or.inr (fin (H87.pAbi4_16 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3
                m4 s1 s2 s3 s4 c1 c2 f3))
            · exact Or.inr (fin (H87.pAbi4_17 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3
                m4 s1 s2 s3 s4 c1 c2 c3 f4))
          · exact Or.inr (fin (H87.pAbi4_10 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4
              f1))
          · exact Or.inr (fin (H87.pAbi4_11 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4
              s1 f2))
          · exact Or.inr (fin (H87.pAbi4_12 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4
              s1 s2 f3))
          · exact Or.inr (fin (H87.pAbi4_13 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4
              s1 s2 s3 f4))
        · exact Or.inr (fin (H87.pAbi4_6 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 f1))
        · exact Or.inr (fin (H87.pAbi4_7 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 f2))
        · exact Or.inr (fin (H87.pAbi4_8 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 f3))
        · exact Or.inr (fin (H87.pAbi4_9 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 f4))
      · exact Or.inr (fin (H87.pAbi4_2 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 f1))
      · exact Or.inr (fin (H87.pAbi4_3 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 f2))
      · exact Or.inr (fin (H87.pAbi4_4 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 f3))
      · exact Or.inr (fin (H87.pAbi4_5 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 f4))
    · exact Or.inr (fin (H87.pAbi4_1 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv
        (head_bad E h4 hsz 128 (by decide) hh)))
  · exact Or.inr (fin (H87.pAbi4_0 E impl helper hash fw T C XC S mem rds buf g1 g2 g2' hv))

/-- From the first byte of the runtime to the test of the signature length, for any key argument. -/
theorem entry_run4_87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (XC : HostCode87X E)
    (po mo so co pl ml sl cl : Nat) (D : Dec4 E po mo so co pl ml sl cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨447, 659 :: wxor sl 0x1213 :: pl :: cl :: ml :: (4 + mo + 32) :: (4 + so + 32) :: (4 + co + 32) :: 0x67874cf :: S,
        mstore mem 64 128, rds⟩ buf := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x67874cf := hsel
  have h2 := D.head
  have h3 := D.pob
  have h4 := D.mob
  have h5 := D.sob
  have h6 := D.cob
  have r0 := head_run87 E impl helper hash fw T C XC (by rw [hsel]; decide) S mem rds buf
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl D.hpo D.hpl hsz h3
  obtain ⟨m1, m2, m3, m4⟩ := abi_arg E 36 mo ml D.hmo D.hml hsz h4
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl D.hso D.hsl hsz h5
  obtain ⟨c1, c2, c3, c4⟩ := abi_arg E 100 co cl D.hco D.hcl hsz h6
  have r := H87.pEnterC E impl helper hash fw T C XC S mem rds buf (ge4 E (by omega)) (by rw [hs]; decide)
    (by rw [hs]; decide) D.value (head_ok E (by omega) hsz 128 (by decide) (by omega)) p1 p2 p3 p4 m1 m2 m3 m4 s1 s2
    s3 s4 c1 c2 c3 c4
  rw [D.hso, D.hpo, D.hco, D.hmo, Rec.wadd_small 4 so (by omega), Rec.wadd_small 4 po (by omega),
    Rec.wadd_small 4 co (by omega), Rec.wadd_small 4 mo (by omega), D.hsl, D.hpl, D.hcl, D.hml,
    Rec.wadd_small (4 + mo) 32 (by omega), Rec.wadd_small (4 + so) 32 (by omega),
    Rec.wadd_small (4 + co) 32 (by omega), hs] at r
  exact run_trans r0 r

/-- A signature whose length is not 4627: revert (InvalidSignatureLength()). -/
theorem verify4_length87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (XC : HostCode87X E)
    (po mo so co pl ml sl cl : Nat) (D : Dec4 E po mo so co pl ml sl cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (hsl : sl ≠ 4627) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d) := by
  have r1 := entry_run4_87 E impl helper hash fw T C XC po mo so co pl ml sl cl D hsel hsz S mem rds buf
  have r2 := H87.pLen4 E impl helper hash fw T C XC (wxor sl 0x1213) pl cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf S (mstore mem 64 128) rds buf (fun h => hsl (Host.xor_zero_eq _ _ h))
  exact ⟨_, run_end r1 r2⟩

/-- Length 4627, the helper of the constructor, a key argument that is not empty: revert (BadPubKeyBlob()). -/
theorem verify4_key87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (XC : HostCode87X E)
    (po mo so co pl ml cl : Nat) (D : Dec4 E po mo so co pl ml 4627 cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (hcode : E.codehash helper = hash) (hpl : pl ≠ 0) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) :
    ∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d) := by
  have r1 := entry_run4_87 E impl helper hash fw T C XC po mo so co pl ml 4627 cl D hsel hsz S mem rds buf
  have r2 := H87.pBadKey4 E impl helper hash fw T C XC (wxor 4627 0x1213) pl cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf S (mstore mem 64 128) rds buf (by decide) (by rw [hcode]; exact Nat.xor_self _) hpl
  exact ⟨_, run_end r1 r2⟩

/-- Length 4627, the helper of the constructor, an empty key argument and a context of more than 255 bytes:
    revert (ContextTooLong()). -/
theorem verify4_ctx87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)
    (XC : HostCode87X E)
    (po mo so co ml cl : Nat) (D : Dec4 E po mo so co 0 ml 4627 cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (hcode : E.codehash helper = hash) (hcl : 255 < cl) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) :
    ∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d) := by
  have r1 := entry_run4_87 E impl helper hash fw T C XC po mo so co 0 ml 4627 cl D hsel hsz S mem rds buf
  have r2 := H87.pCtx4 E impl helper hash fw T C XC (wxor 4627 0x1213) 0 cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf S (mstore mem 64 128) rds buf (by decide) (by rw [hcode]; exact Nat.xor_self _) rfl
    (by rw [if_pos hcl]; decide)
  exact ⟨_, run_end r1 r2⟩

/-! Soundness from the selector (Evm5). -/

theorem not_ok_of_end (E : Env3) (xs : Nat → Nat) (w : List Nat) (r : Res) (h : RunEnd E ⟨0, [], fun _ => 0, 0⟩ [] r)
    (hr : r ≠ .fail) (hrw : r ≠ .ret w) (hh : Halted5 r) : ¬ Ends5 E xs (.ret w) := by
  intro hok
  have e := ends5_unique E xs _ _ hok (ends5_of E xs _ (end5_of_end E xs hr h)) trivial hh
  exact hrw e.symm

/-- **A frame of DFQ87X2 with the selector of `verify(bytes,bytes32,bytes)` that returns the success word has
    the calldata of `Abi3` with a signature of 4627 bytes.** -/
theorem abi3_of_ok87 (E : Env3) (xs : Nat → Nat) (key : Key) (H : List Nat → List Nat) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir) (XC : HostCode87X E)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends5 E xs (.ret (verdict true))) :
    ∃ po so, Abi3 E po so 4627 := by
  rcases verify3_dec87 E impl helper hash fw T X.host XC hsel h4 hsz [] (fun _ => 0) 0 [] with
    ⟨po, so, pl, sl, D⟩ | hr
  · by_cases hsl : sl = 4627
    · subst hsl
      by_cases hpl : pl = 0
      · subst hpl
        exact ⟨po, so, Host.abi3_of_dec E po so 4627 D hsel hsz⟩
      · obtain ⟨d, hr⟩ := verify3_key87 E impl helper hash fw T X.host XC po so pl D hsel hsz X.helperHash hpl [] _ 0 []
        exact absurd hok (not_ok_of_end E xs _ _ hr (by intro h; cases h) (by intro h; cases h) trivial)
    · have hr := verify3_length87 E impl helper hash fw T X.host XC po so pl sl D hsel hsz hsl [] (fun _ => 0) 0 []
      exact absurd hok (not_ok_of_end E xs _ _ hr (by intro h; cases h)
        (fun h => H87.verdict_ne (Res.ret.inj h).symm) trivial)
  · exact absurd hok (not_ok_of_end E xs _ _ hr (by intro h; cases h) (by intro h; cases h) trivial)

/-- **A frame of DFQ87X2 with the selector of `verify(bytes,bytes,bytes,bytes)` that returns the word 1 has the
    calldata of `Abi4` with a signature of 4627 bytes and a context of at most 255 bytes.** -/
theorem abi4_of_ok87 (E : Env3) (xs : Nat → Nat) (key : Key) (H : List Nat → List Nat) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir) (XC : HostCode87X E)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (w : List Nat)
    (hok : Ends5 E xs (.ret w)) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 4627 cl ∧ cl ≤ 255 := by
  have nr : ∀ d, RunEnd E ⟨0, [], fun _ => 0, 0⟩ [] (.rev d) → False := fun d hr =>
    not_ok_of_end E xs _ _ hr (by intro h; cases h) (by intro h; cases h) trivial hok
  rcases verify4_dec87 E impl helper hash fw T X.host XC hsel h4 hsz [] (fun _ => 0) 0 [] with
    ⟨po, mo, so, co, pl, ml, sl, cl, D⟩ | hr
  · by_cases hsl : sl = 4627
    · subst hsl
      by_cases hpl : pl = 0
      · subst hpl
        by_cases hcl : cl ≤ 255
        · exact ⟨po, mo, so, co, ml, cl, Host.abi4_of_dec E po mo so co ml 4627 cl D hsel hsz, hcl⟩
        · obtain ⟨d, hr⟩ := verify4_ctx87 E impl helper hash fw T X.host XC po mo so co ml cl D hsel hsz X.helperHash
            (by omega) [] (fun _ => 0) 0 []
          exact (nr d hr).elim
      · obtain ⟨d, hr⟩ := verify4_key87 E impl helper hash fw T X.host XC po mo so co pl ml cl D hsel hsz X.helperHash hpl
          [] (fun _ => 0) 0 []
        exact (nr d hr).elim
    · obtain ⟨d, hr⟩ := verify4_length87 E impl helper hash fw T X.host XC po mo so co pl ml sl cl D hsel hsz hsl []
        (fun _ => 0) 0 []
      exact (nr d hr).elim
  · exact (nr [] hr).elim

end L14c
