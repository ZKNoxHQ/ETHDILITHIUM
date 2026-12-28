/- SPDX-License-Identifier: MIT
   L4c: the refusals of `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 (port of the ctx part of
   Host/Revert.lean): the ABI decoder accepts the calldata or reverts without data (`verify4_decG3`), a
   signature length other than 3,309 reverts with InvalidSignatureLength(), a key argument that is not
   empty with BadPubKeyBlob(), a context of more than 255 bytes with ContextTooLong(). DFQ65G3 has no
   check of the code hash of a helper. -/
import MLDSA.KS.HostG3.Total
import MLDSA.KS.HostG3.PathsRev
import MLDSA.KS.Host.Revert

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt selector)

/-- From the first byte of the runtime to the dispatcher, for the selector of `verify` with a context. -/
theorem head_run4G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (hsel : selector E.toEnv.cd = 0x67874cf) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf ⟨40, impl :: S, mem, rds⟩ buf := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x67874cf := hsel
  by_cases h : E.self = impl
  · exact tHeadSelf E impl helper C S mem rds buf (by rw [if_pos h]; decide) (by rw [hs]; decide)
      (by rw [hs]; decide) (by rw [hs]; decide)
  · exact tHeadOther E impl helper C S mem rds buf (by rw [if_neg h])

/-- The decoder of `verify(bytes,bytes,bytes,bytes)`: it accepts the calldata or the call reverts
    without data. -/
theorem verify4_decG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∃ po mo so co pl ml sl cl, Dec4 E po mo so co pl ml sl cl) ∨ RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x67874cf := hsel
  have r0 := head_run4G3 E impl helper C hsel S mem rds buf
  have g1 := ge4 E h4
  have g2 : (if 0x24ad318 = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) = 0 := by rw [hs]; decide
  have g2' : (if 0x67874cf = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) ≠ 0 := by rw [hs]; decide
  have fin : ∀ r : RunEnd E ⟨40, impl :: S, mem, rds⟩ buf (.rev (readMem (mstore mem 64 128) 0 0)),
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
            · obtain ⟨c1, c2, c3, c4⟩ := abi_arg E 100 co cl hco hcl hsz cb
              exact Or.inl ⟨po, mo, so, co, pl, ml, sl, cl, hv, by omega, hpo, hmo, hso, hco, hpl, hml, hsl, hcl, pb, mb, sb, cb⟩
            · exact Or.inr (fin (tAbi4_14 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 f1))
            · exact Or.inr (fin (tAbi4_15 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 c1 f2))
            · exact Or.inr (fin (tAbi4_16 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 c1 c2 f3))
            · exact Or.inr (fin (tAbi4_17 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 c1 c2 c3 f4))
          · exact Or.inr (fin (tAbi4_10 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 f1))
          · exact Or.inr (fin (tAbi4_11 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 f2))
          · exact Or.inr (fin (tAbi4_12 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 f3))
          · exact Or.inr (fin (tAbi4_13 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 f4))
        · exact Or.inr (fin (tAbi4_6 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 f1))
        · exact Or.inr (fin (tAbi4_7 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 f2))
        · exact Or.inr (fin (tAbi4_8 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 f3))
        · exact Or.inr (fin (tAbi4_9 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 p4 m1 m2 m3 f4))
      · exact Or.inr (fin (tAbi4_2 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 f1))
      · exact Or.inr (fin (tAbi4_3 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 f2))
      · exact Or.inr (fin (tAbi4_4 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 f3))
      · exact Or.inr (fin (tAbi4_5 E impl helper C impl S mem rds buf g1 g2 g2' hv g3 p1 p2 p3 f4))
    · exact Or.inr (fin (tAbi4_1 E impl helper C impl S mem rds buf g1 g2 g2' hv (head_bad E h4 hsz 128 (by decide) hh)))
  · exact Or.inr (fin (tAbi4_0 E impl helper C impl S mem rds buf g1 g2 g2' hv))

/-- From the first byte of the runtime to the test of the signature length, for any key argument. -/
theorem entry_run4G3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (po mo so co pl ml sl cl : Nat) (D : Dec4 E po mo so co pl ml sl cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨417, 544 :: wxor sl 0xced :: pl :: cl :: ml :: (4 + mo + 32) :: (4 + so + 32) :: (4 + co + 32) :: 0x67874cf ::
        impl :: S,
        mstore mem 64 128, rds⟩ buf := by
  have hs : wshr 224 (cdword E.toEnv.cd 0) = 0x67874cf := hsel
  have h2 := D.head
  have h3 := D.pob
  have h4 := D.mob
  have h5 := D.sob
  have h6 := D.cob
  have r0 := head_run4G3 E impl helper C hsel S mem rds buf
  obtain ⟨p1, p2, p3, p4⟩ := abi_arg E 4 po pl D.hpo D.hpl hsz h3
  obtain ⟨m1, m2, m3, m4⟩ := abi_arg E 36 mo ml D.hmo D.hml hsz h4
  obtain ⟨s1, s2, s3, s4⟩ := abi_arg E 68 so sl D.hso D.hsl hsz h5
  obtain ⟨c1, c2, c3, c4⟩ := abi_arg E 100 co cl D.hco D.hcl hsz h6
  have r := tEnterC E impl helper C impl S mem rds buf (ge4 E (by omega)) (by rw [hs]; decide) (by rw [hs]; decide)
    D.value (head_ok E (by omega) hsz 128 (by decide) (by omega)) p1 p2 p3 p4 m1 m2 m3 m4 s1 s2 s3 s4 c1 c2 c3 c4
  rw [D.hso, D.hpo, D.hco, D.hmo, Rec.wadd_small 4 so (by omega), Rec.wadd_small 4 po (by omega),
    Rec.wadd_small 4 co (by omega), Rec.wadd_small 4 mo (by omega), D.hsl, D.hpl, D.hcl, D.hml,
    Rec.wadd_small (4 + mo) 32 (by omega), Rec.wadd_small (4 + so) 32 (by omega),
    Rec.wadd_small (4 + co) 32 (by omega), hs] at r
  exact run_trans r0 r

/-- A signature whose length is not 3,309: revert with InvalidSignatureLength(). -/
theorem verify4_lengthG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (po mo so co pl ml sl cl : Nat) (D : Dec4 E po mo so co pl ml sl cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (hsl : sl ≠ 3309) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0x4be6321b)) := by
  have r1 := entry_run4G3 E impl helper C po mo so co pl ml sl cl D hsel hsz S mem rds buf
  have r2 := tLen4 E impl helper C (wxor sl 0xced) pl cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32) 0x67874cf
    impl S (mstore mem 64 128) rds buf (fun h => hsl (xor_zero_eq _ _ h))
  rw [err_siglen] at r2
  exact run_end r1 r2

/-- Length 3,309 and a key argument that is not empty: revert with
    BadPubKeyBlob(). -/
theorem verify4_keyG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (po mo so co pl ml cl : Nat) (D : Dec4 E po mo so co pl ml 3309 cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (hpl : pl ≠ 0) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) : RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0x222dc003)) := by
  have r1 := entry_run4G3 E impl helper C po mo so co pl ml 3309 cl D hsel hsz S mem rds buf
  have r2 := tBadKey4 E impl helper C (wxor 3309 0xced) pl cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf impl S (mstore mem 64 128) rds buf (by decide) hpl
  rw [err_blob] at r2
  exact run_end r1 r2

/-- Length 3,309, an empty key argument and a context of more than
    255 bytes: revert with ContextTooLong(). -/
theorem verify4_ctxG3 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper)
    (po mo so co ml cl : Nat) (D : Dec4 E po mo so co 0 ml 3309 cl) (hsel : selector E.toEnv.cd = 0x67874cf)
    (hsz : E.cdsize < 2^64) (hcl : 255 < cl) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) : RunEnd E ⟨0, S, mem, rds⟩ buf (.rev (errData 0xccd79ec5)) := by
  have r1 := entry_run4G3 E impl helper C po mo so co 0 ml 3309 cl D hsel hsz S mem rds buf
  have r2 := tCtx4 E impl helper C (wxor 3309 0xced) 0 cl ml (4 + mo + 32) (4 + so + 32) (4 + co + 32)
    0x67874cf impl S (mstore mem 64 128) rds buf (by decide) rfl
    (by rw [if_pos hcl]; decide)
  rw [err_ctx] at r2
  exact run_end r1 r2

end MLDSA.KS.Host
