/- SPDX-License-Identifier: MIT
   L16i: the host of DFS44G3 / DFS44G3C (L16d) with the helper's answers on marked inputs only.

   L16d states the host with `HelperCall E helper Hm`: the helper answers 136 bytes on *every* input. The helper is
   the contract itself, so a call on a non-marked input runs the other routes of the runtime (the hint parser, the
   raw permutation, the verifier), whose answers are not 136 bytes: `HelperCall` cannot be derived from the code.
   The host calls the helper twice, both times on the marker word followed by bytes of memory (µ: 98 bytes after
   the marker; c̃: 32 bytes). `HelperCallM` asks only for the answers on marked inputs, below the bound of L13
   (|J| + 168 < 2^256); `muIn_eq`/`ctIn_eq` give the two inputs that form, and `mu_runM`/`host_runM` are L16d's
   `mu_run`/`host_run` restated with it. `ct_eq`: the input on c̃ is the marker word followed by the first 32
   bytes of the signature. -/
import L16d.Host
import MLDSA.KS.Wire.Region
import MLDSA.KS.Host.Model
import MLDSA.KS.Q.GlueG2

set_option autoImplicit false

namespace L16i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt FAILW)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (HCode HintCall MARK muIn mv0 mmu hostMem ctIn sm1 dd dh cdc e6 AtTail)

/-- The marker word of the host is the selector word of L4e's helper. -/
theorem mark_eq : L16d.H.MARK = markG := by decide

/-- The helper's answers on marked inputs (the marker word 0xface6504 followed by J, |J| + 168 < 2^256): 136
    bytes. -/
structure HelperCallM (E : Env3) (helper : Nat) (Hm : List Nat → List Nat) : Prop where
  call : ∀ J, J.length + 168 < 2 ^ 256 → E.toEnv.call helper (wordBytes MARK ++ J) = some (Hm (wordBytes MARK ++ J))
  len : ∀ J, (Hm (wordBytes MARK ++ J)).length = 136
  bytes : ∀ J, ∀ v ∈ Hm (wordBytes MARK ++ J), v < 256

theorem rm_mark (M : Nat → Nat) (a n : Nat) :
    readMem (mstore M a MARK) a (32 + n) = wordBytes MARK ++ readMem (mstore M a MARK) (a + 32) n := by
  rw [Wire.readMem_add, Host.rm_mstore]

/-- The input of the call for µ. -/
theorem muIn_eq (E : Env3) (kof : Nat) (mem : Nat → Nat) (h98 : wordAt mem 0x3540 = 98) :
    muIn E kof mem = wordBytes MARK ++ readMem (mstore (mv0 E kof mem) 0x3540 MARK) 0x3560 98 := by
  unfold muIn
  rw [L16d.H.mv0_len, h98, show wadd 98 32 = 32 + 98 by decide]
  exact rm_mark _ 0x3540 98

/-- The input of the call on c̃. -/
theorem ctIn_eq (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (sg : Nat) (B : List Nat) :
    ctIn E kof Hm sg B = wordBytes MARK ++ readMem (sm1 (hostMem E kof Hm sg B)) 0xce0 32 :=
  rm_mark _ 0xcc0 32

/-- The 32 bytes after the marker on c̃ are the first 32 bytes of the calldata signature. -/
theorem ct_read (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (sg : Nat) (B : List Nat) :
    readMem (sm1 (hostMem E kof Hm sg B)) 0xce0 32 = cdc E 32 sg := by
  apply Host.rm_of_getD _ _ _ _ (by simp)
  intro i hi
  simp only [sm1, hostMem, mmu, mv0, dd]
  memr
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
  rfl

theorem cdc_sig (E : Env3) (sg : Nat) (sig : Bytes) (hs : SigAt E.toEnv.cd sg sig) (hl : 32 ≤ sig.length) :
    cdc E 32 sg = (sig.take 32).map UInt8.toNat := by
  apply List.ext_getElem
  · simp; omega
  · intro i h1 h2
    simp only [List.getElem_map, List.getElem_range, List.getElem_take]
    rw [hs i (by simp at h1; omega)]
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by simp at h1; omega)]
    rfl

/-- **The input of the call on c̃** is the marker word and the first 32 bytes of the signature. -/
theorem ct_eq (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (sg : Nat) (B : List Nat) (sig : Bytes)
    (hs : SigAt E.toEnv.cd sg sig) (hl : 32 ≤ sig.length) :
    ctIn E kof Hm sg B = wordBytes MARK ++ (sig.take 32).map UInt8.toNat := by
  rw [ctIn_eq, ct_read, cdc_sig E sg sig hs hl]

/-- L16d's `mu_run` with `HelperCallM`. -/
theorem mu_runM (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (Hm : List Nat → List Nat) (HC : HelperCallM E helper Hm) (sg y2 y3 : Nat) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (hsz : xs (E.sload 0) = ksz) (h98 : wordAt mem 0x3540 = 98) :
    Run5 E xs ⟨48701, 0x2cc0 :: sg :: helper :: 766 :: 0xfdb52ce7 :: y2 :: y3 :: S, mem, rds⟩ buf
      ⟨48910, 0x2cc0 :: helper :: sg :: 0xfdb52ce7 :: y2 :: y3 :: S, mmu E kof mem (Hm (muIn E kof mem)), 136⟩
        (Hm (muIn E kof mem)) := by
  have hcall : E.toEnv.call helper (muIn E kof mem) = some (Hm (muIn E kof mem)) := by
    rw [muIn_eq E kof mem h98]; exact HC.call _ (by rw [rm_length]; decide)
  have hlen : (Hm (muIn E kof mem)).length = 136 := by rw [muIn_eq E kof mem h98]; exact HC.len _
  have r1 := run5_of_run E xs (L16d.H.pMu0 E impl helper fw ksz kof C sg helper y2 y3 S mem rds buf)
  have r2 := run5_extsize E xs 48716 48717 rfl (E.sload 0)
    (ksz :: E.sload 0 :: sg :: helper :: 0x2cc0 :: 0xfdb52ce7 :: y2 :: y3 :: S) mem rds buf
    (byteAt E 48715 L16d.H.hH C.h 1 0x3b 48716 ⟨by decide, by decide⟩ rfl)
  have r3 := L16d.H.pMu1 E impl helper fw ksz kof C (xs (E.sload 0)) ksz (E.sload 0) sg helper y2 y3 S mem rds buf
    (Hm (muIn E kof mem)) (by rw [hsz]; exact L16d.H.wsub_self ksz (by have := C.kszLt; omega))
    (by show wsub (wordAt (mv0 E kof mem) 0x3540) 800 ≠ 0; rw [L16d.H.mv0_len, h98]; decide)
    hcall (by rw [hlen]; decide)
  rw [hlen] at r3
  exact run5_trans r1 (run5_trans r2 (run5_of_run E xs r3))

/-- **L16d's `host_run` with `HelperCallM`** (the host of DFS44G3 to the tail, when the first block of the helper
    on c̃ supplies the 39 draws). -/
theorem host_runM (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (Hm : List Nat → List Nat) (HM : HelperCallM E helper Hm)
    (po so : Nat) (A : Abi3 E po so 2420) (HC : HintCall E fw (4 + so + 32)) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr)
    (hsz : xs (E.sload 0) = ksz) (hx : ∀ i, E.extcode (E.sload 0) i < 256)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E kof Hm (4 + so + 32) B)).drop 8)).length = 39) :
    ∃ B M, B.length = 128 ∧ (∀ v ∈ B, v < 256) ∧
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      AtTail E helper (4 + so + 32) (hostMem E kof Hm (4 + so + 32) B) (Hm (ctIn E kof Hm (4 + so + 32) B)) M ∧
      Run5 E xs ⟨0, [], fun _ => 0, 0⟩ [] ⟨19049, [0xfdb52ce7, 0x24ad318, impl], M, 136⟩
        (Hm (ctIn E kof Hm (4 + so + 32) B)) := by
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have r1 := L16d.H.entry_setup E impl helper fw ksz kof C po so A [] (fun _ => 0) 0 []
  obtain ⟨B, hBl, hBb, hBw, r2⟩ := L16d.H.decode_accept E impl helper fw ksz kof C (4 + so + 32) hsg HC []
    (e6 E fun _ => 0) 0 [] hr hn
  obtain ⟨eb, e98, -, -, -⟩ := L16d.H.e6_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _)
  have h98 : wordAt (dd E (4 + so + 32) (e6 E fun _ => 0) B) 0x3540 = 98 := by
    rw [← e98]
    exact Rec.wordAt_congr _ _ _ (fun j hj => by simp only [dd, dh, cdc]; memr)
  have r3 := mu_runM E xs impl helper fw ksz kof C Hm HM (4 + so + 32) 0x24ad318 impl [] _ 128 B hsz h98
  have hmb : ∀ v ∈ Hm (muIn E kof (dd E (4 + so + 32) (e6 E fun _ => 0) B)), v < 256 := by
    rw [muIn_eq E kof _ h98]; exact HM.bytes _
  have hM0 := L16d.H.mmu_bytes E kof (dd E (4 + so + 32) (e6 E fun _ => 0) B) (L16d.H.dd_bytes E _ _ eb B hBb)
    (Hm (muIn E kof (dd E (4 + so + 32) (e6 E fun _ => 0) B))) hmb hx
  have hct := ctIn_eq E kof Hm (4 + so + 32) B
  have hc0 : E.toEnv.call helper (ctIn E kof Hm (4 + so + 32) B) = some (Hm (ctIn E kof Hm (4 + so + 32) B)) := by
    rw [hct]; exact HM.call _ (by rw [rm_length]; decide)
  have hl0 : (Hm (ctIn E kof Hm (4 + so + 32) B)).length = 136 := by rw [hct]; exact HM.len _
  have hb0 : ∀ v ∈ Hm (ctIn E kof Hm (4 + so + 32) B), v < 256 := by rw [hct]; exact HM.bytes _
  obtain ⟨M, hT, r4⟩ := L16d.H.stage_run E impl helper fw ksz kof C (4 + so + 32) 0x24ad318 impl [] _ hM0 136 _
    (Hm (ctIn E kof Hm (4 + so + 32) B)) hc0 hl0 hb0 (hno B)
  exact ⟨B, M, hBl, hBb, hBw, hT, run5_trans (run5_of_run E xs (run_trans r1 r2)) (run5_trans r3 (run5_of_run E xs r4))⟩

end L16i
