/- SPDX-License-Identifier: MIT
   Derived from MLDSA/KS/Deep/Kernel.lean and MLDSA/KS/HostG3/Decode.lean.
   The kernels of DFQ65G3H: those of DFQ65G3, 91 bytes further in the code (from 40253), reached by a call of the
   contract by itself; and the decode stage of DFQ65G3 when its calls run these kernels. -/
import MLDSA.KS.HostG3.StageF
import H4.K87G3Fwd

set_option autoImplicit false

namespace MLDSA.KS.H4.G65
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd MLDSA.KS.Dec MLDSA.KS.Q MLDSA.KS.Deep
open MLDSA.KS.Inv (pk eqNL eqNL_eq)

/-- DFQ65G3H, at 894: the selector, kept on the stack, against 0xface6501, PUSH2 40252, then JUMPI. -/
def selH65 : List Op :=
  [.push 0 0, .cdl, .push 1 224, .shr, .dup 1, .push 4 0xface6501, .other 0x14, .push 2 40252]

theorem selH65_run (E : Env3) (a : Nat) (mem : Nat → Nat) :
    run1 E selH65 (.running ⟨[a], mem⟩, 0) =
      (.running ⟨[40252, if 0xface6501 = selector E.toEnv.cd then 1 else 0, selector E.toEnv.cd, a], mem⟩, 0) := rfl

/-- The dispatch code of DFQ65G3H in a call frame at address `E.self`. -/
structure DispH65 (E : Env3) : Prop where
  self : E.self < 2^256
  head : CodeAt E.toEnv.code 0 ((assemble (G87.dispH E.self)).map UInt8.toNat)
  headJ : E.toEnv.code 39 = 0x57
  selD : E.toEnv.jd 893 = true
  selJ : E.toEnv.code 893 = 0x5b
  sel : CodeAt E.toEnv.code 894 ((assemble selH65).map UInt8.toNat)
  selI : E.toEnv.code 909 = 0x57
  kerD : E.toEnv.jd 40252 = true
  kerJ : E.toEnv.code 40252 = 0x5b

theorem h65_dispatch (E : Env3) (D : DispH65 E) (hsel : selector E.toEnv.cd = 0xface6501) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨40253, [selector E.toEnv.cd, E.self], mem, rds⟩, 0) := by
  have s1 := reach3_seg E (G87.dispH E.self) (G87.dispH_ok _ D.self) 0 [] mem rds 0 _ _ 0 D.head (G87.dispH_run E _ mem)
  rw [G87.dispH_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 39) 893 1 [E.self] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 893 [E.self] mem rds 0 D.selJ)
  have s4 := reach3_seg E selH65 (seg3OK_sound selH65 (by decide)) (893 + 1) [E.self] mem rds 0 _ _ 0 D.sel
    (selH65_run E _ mem)
  rw [show 893 + 1 + (assemble selH65).length = 909 from rfl, if_pos hsel.symm] at s4
  have s5 := reach3_step (st3_jumpi_yes E 909 40252 1 [selector E.toEnv.cd, E.self] mem rds 0 D.selI (by decide)
    D.kerD)
  have s6 := reach3_step (st3_jumpdest E 40252 [selector E.toEnv.cd, E.self] mem rds 0 D.kerJ)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5 s6))))


/-- The bytes of the hint decoder of DFQ65G3H. -/
def hintBH65 : List Nat := [91, 96, 1, 96, 87, 53, 96, 208, 28, 128, 96, 8, 28, 129, 3, 129, 96, 31, 26, 129, 131, 23, 101, 128, 128, 128, 128, 128, 128, 22, 96, 55, 130, 17, 23, 144, 96, 3, 27, 96, 32, 53, 129, 27, 144, 97, 1, 184, 3, 95, 25, 144, 27, 25, 96, 55, 53, 22, 23, 23, 97, 206, 192, 87, 128, 101, 32, 32, 32, 32, 32, 32, 22, 97, 204, 228, 87, 96, 3, 27, 97, 206, 116, 96, 255, 54, 25, 4, 97, 204, 1, 132, 96, 26, 26, 53, 95, 133, 96, 26, 26, 130, 128, 96, 8, 28, 129, 129, 3, 135, 1, 24, 24, 133, 22, 129, 97, 1, 0, 3, 27, 97, 206, 192, 87, 133, 3, 86, 91, 80, 89, 82, 97, 204, 45, 132, 96, 27, 26, 53, 95, 133, 96, 27, 26, 130, 128, 96, 8, 28, 129, 129, 3, 135, 1, 24, 24, 133, 22, 129, 97, 1, 0, 3, 27, 97, 206, 192, 87, 133, 3, 86, 91, 80, 89, 82, 97, 204, 89, 132, 96, 28, 26, 53, 95, 133, 96, 28, 26, 130, 128, 96, 8, 28, 129, 129, 3, 135, 1, 24, 24, 133, 22, 129, 97, 1, 0, 3, 27, 97, 206, 192, 87, 133, 3, 86, 91, 80, 89, 82, 97, 204, 133, 132, 96, 29, 26, 53, 95, 133, 96, 29, 26, 130, 128, 96, 8, 28, 129, 129, 3, 135, 1, 24, 24, 133, 22, 129, 97, 1, 0, 3, 27, 97, 206, 192, 87, 133, 3, 86, 91, 80, 89, 82, 97, 204, 177, 132, 96, 30, 26, 53, 95, 133, 96, 30, 26, 130, 128, 96, 8, 28, 129, 129, 3, 135, 1, 24, 24, 133, 22, 129, 97, 1, 0, 3, 27, 97, 206, 192, 87, 133, 3, 86, 91, 80, 89, 82, 97, 204, 221, 132, 96, 31, 26, 53, 95, 133, 96, 31, 26, 130, 128, 96, 8, 28, 129, 129, 3, 135, 1, 24, 24, 133, 22, 129, 97, 1, 0, 3, 27, 97, 206, 192, 87, 133, 3, 86, 91, 80, 89, 82, 89, 95, 243, 91, 97, 206, 119, 96, 255, 54, 25, 4, 97, 204, 251, 131, 96, 26, 26, 95, 134, 96, 26, 26, 133, 86, 91, 80, 89, 82, 97, 205, 13, 131, 96, 27, 26, 95, 134, 96, 27, 26, 133, 86, 91, 80, 89, 82, 97, 205, 31, 131, 96, 28, 26, 95, 134, 96, 28, 26, 133, 86, 91, 80, 89, 82, 97, 205, 49, 131, 96, 29, 26, 95, 134, 96, 29, 26, 133, 86, 91, 80, 89, 82, 97, 205, 67, 131, 96, 30, 26, 95, 134, 96, 30, 26, 133, 86, 91, 80, 89, 82, 97, 205, 85, 131, 96, 31, 26, 95, 134, 96, 31, 26, 133, 86, 91, 80, 89, 82, 89, 95, 243, 91, 53, 145, 130, 128, 96, 8, 28, 129, 129, 3, 135, 1, 24, 24, 133, 22, 129, 97, 1, 0, 3, 27, 97, 206, 192, 87, 97, 206, 116, 3, 86, 91, 135, 130, 96, 1, 26, 27, 23, 91, 135, 130, 96, 2, 26, 27, 23, 91, 135, 130, 96, 3, 26, 27, 23, 91, 135, 130, 96, 4, 26, 27, 23, 91, 135, 130, 96, 5, 26, 27, 23, 91, 135, 130, 96, 6, 26, 27, 23, 91, 135, 130, 96, 7, 26, 27, 23, 91, 135, 130, 96, 8, 26, 27, 23, 91, 135, 130, 96, 9, 26, 27, 23, 91, 135, 130, 96, 10, 26, 27, 23, 91, 135, 130, 96, 11, 26, 27, 23, 91, 135, 130, 96, 12, 26, 27, 23, 91, 135, 130, 96, 13, 26, 27, 23, 91, 135, 130, 96, 14, 26, 27, 23, 91, 135, 130, 96, 15, 26, 27, 23, 91, 135, 130, 96, 16, 26, 27, 23, 91, 135, 130, 96, 17, 26, 27, 23, 91, 135, 130, 96, 18, 26, 27, 23, 91, 135, 130, 96, 19, 26, 27, 23, 91, 135, 130, 96, 20, 26, 27, 23, 91, 135, 130, 96, 21, 26, 27, 23, 91, 135, 130, 96, 22, 26, 27, 23, 91, 135, 130, 96, 23, 26, 27, 23, 91, 135, 130, 96, 24, 26, 27, 23, 91, 135, 130, 96, 25, 26, 27, 23, 91, 135, 130, 96, 26, 26, 27, 23, 91, 135, 130, 96, 27, 26, 27, 23, 91, 135, 130, 96, 28, 26, 27, 23, 91, 135, 130, 96, 29, 26, 27, 23, 91, 135, 130, 96, 30, 26, 27, 23, 91, 135, 130, 96, 31, 26, 27, 23, 91, 145, 86, 91, 96, 32, 131, 16, 97, 206, 182, 87, 136, 146, 144, 145, 133, 97, 206, 144, 96, 248, 95, 134, 97, 205, 92, 86, 91, 80, 144, 80, 23, 145, 96, 30, 144, 3, 144, 96, 30, 144, 3, 133, 97, 206, 173, 130, 96, 3, 27, 95, 133, 97, 205, 92, 86, 91, 80, 146, 80, 80, 80, 23, 145, 86, 91, 145, 96, 3, 27, 145, 97, 205, 92, 86, 91, 96, 1, 95, 82, 96, 32, 95, 243]

/-- DFQ65G3H called with the selector 0xface6501 and one polynomial of the response. -/
theorem dfq65g3h_response (E : Env3) (D : DispH65 E) (C : G3Code E 40253)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := h65_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := deep_response E 40253 (by decide) C hsz hz _ mem rds
  exact ⟨fun h => by obtain ⟨B, m', hB, hok⟩ := r1 h; exact ⟨B, m', reach3_trans d hB, hok⟩,
    fun h => by obtain ⟨m', hB⟩ := r2 h; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ65G3H called with the selector 0xface6501 and a draw record. -/
theorem dfq65g3h_draw (E : Env3) (D : DispH65 E) (C : G3Code E 40253) (hsel : selector E.toEnv.cd = 0xface6501)
    (hsz : E.cdsize = 160) (js ss : Nat → Nat) (hrec : ∀ i, i < 49 → DrawOK E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC js ss) B := by
  obtain ⟨B, m', hB, hok⟩ := deep_draw E 40253 (by decide) C hsz js ss hrec _ mem rds hmem
  exact ⟨B, m', reach3_trans (h65_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ65G3H called with the selector 0xface6501 and a raw challenge. -/
theorem dfq65g3h_raw (E : Env3) (D : DispH65 E) (C : G3Code E 40253) (hsel : selector E.toEnv.cd = 0xface6501)
    (h644 : E.cdsize ≠ 644) (h93 : E.cdsize ≠ 93) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨B, m', hB, hok⟩ := deep_raw E 40253 (by decide) C h644 h93 h160 c hcq hraw _ mem rds
  exact ⟨B, m', reach3_trans (h65_dispatch E D hsel mem rds) hB, hok⟩

set_option maxRecDepth 1000000 in
/-- The instructions of the hint decoder of DFQ65G2 placed for a kernel at 40792 assemble to the bytes
    of the hint decoder of DFQ65G3H. -/
theorem hintH_code : eqNL (Hint.asmN (Hint.pieces 40792).flatten) hintBH65 = true ∧ hintBH65.length = 840 := by
  decide +kernel

/-- The hint decoder of DFQ65G3H from its bytes in the runtime: `HintCode` at 40792. -/
theorem code_h65 (E : Env3) (h : CodeAt E.toEnv.code (40792 + 11305) hintBH65)
    (hd : ∀ p, p ∈ Hint.hintDests → E.toEnv.jd (40792 + p) = true) : Hint.HintCode E 40792 := by
  refine ⟨?_, hd⟩
  have e := eqNL_eq _ _ hintH_code.1
  rw [e]; exact h

/-- DFQ65G3H called with the selector 0xface6501 and a hint section: the rows of Noble's decoder. -/
theorem dfq65g3h_hints_noble (E : Env3) (D : DispH65 E) (C : G3Code E 40253)
    (hcode : CodeAt E.toEnv.code (40792 + 11305) hintBH65)
    (hd : ∀ p, p ∈ Hint.hintDests → E.toEnv.jd (40792 + p) = true)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 93) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l65 (Hint.idxOf E.toEnv.cd) (Hint.cntOf E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 192 ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (Hint.idxOf E.toEnv.cd) (Hint.cntOf E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := h65_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := deep_hints E 40253 (by decide) C (code_h65 E hcode hd) hsz _ mem rds
  exact Hint.noble_of_acc E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', reach3_trans d hB⟩, ho⟩)
    (fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩)

end MLDSA.KS.H4.G65

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef selector)
open MLDSA.KS.Hint (idxOf cntOf)

/-- The code of the forward kernel of DFQ65G3H in a call frame: the self-dispatch, response decoder,
    record replay and hint decoder, at their places in the runtime of DFQ65G3H. -/
structure KernelCodeH65 (E : Env3) : Prop where
  disp : H4.G65.DispH65 E
  code : Deep.G3Code E 40253
  hint : CodeAt E.toEnv.code (40792 + 11305) H4.G65.hintBH65
  dests : ∀ p, p ∈ Hint.hintDests → E.toEnv.jd (40792 + p) = true

/-- The calls of the contract by itself (selector 0xface6501): `callee K` runs the code of the
    kernel, and a call of `helper` (the contract's own address) returns what this frame returns. -/
structure SelfCallH65 (E : Env3) (helper : Nat) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, KernelCodeH65 (callee K)
  ret : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call helper K = some B ∧ ∀ v ∈ B, v < 256

/-- The call of the kernel on the hint section. -/
theorem call_hintH65 (E : Env3) (helper : Nat) (callee : List Nat → Env3) (SC : SelfCallH65 E helper callee) (sg : Nat) :
    (∀ h, hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some h →
      ∃ B, E.toEnv.call helper (kHint E.toEnv.cd sg) = some B ∧ B.length = 192 ∧ (∀ v ∈ B, v < 256) ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none →
      E.toEnv.call helper (kHint E.toEnv.cd sg) = some (wordBytes 1)) := by
  have K := SC.code (kHint E.toEnv.cd sg)
  obtain ⟨r1, r2⟩ := H4.G65.dfq65g3h_hints_noble (callee (kHint E.toEnv.cd sg)) K.disp K.code K.hint K.dests
    (by rw [SC.cd]; exact kHint_sel _ _) (by rw [SC.size]; exact kHint_len _ _) (fun _ => 0) 0
  rw [SC.cd] at r1 r2
  constructor
  · intro h hh
    obtain ⟨B, ⟨m', hB⟩, hl, hbits⟩ := r1 h hh
    obtain ⟨c, hb⟩ := SC.ret _ B m' hB
    exact ⟨B, c, hl, hb, hbits⟩
  · intro hn
    obtain ⟨m', hB⟩ := r2 hn
    exact (SC.ret _ _ m' hB).1

/-- The call of the kernel on polynomial j of the response. -/
theorem call_polyH65 (E : Env3) (helper : Nat) (callee : List Nat → Env3) (SC : SelfCallH65 E helper callee) (sg j : Nat) :
    (ZRange (cdOfL (kPoly E.toEnv.cd sg j)) →
      ∃ B, E.toEnv.call helper (kPoly E.toEnv.cd sg j) = some B ∧ BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) B ∧
        ∀ v ∈ B, v < 256) ∧
    (¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j)) → E.toEnv.call helper (kPoly E.toEnv.cd sg j) = some (wordBytes 1)) := by
  have K := SC.code (kPoly E.toEnv.cd sg j)
  obtain ⟨r1, r2⟩ := H4.G65.dfq65g3h_response (callee (kPoly E.toEnv.cd sg j)) K.disp K.code
    (by rw [SC.cd]; exact kPoly_sel _ _ _) (by rw [SC.size]; exact kPoly_len _ _ _)
    (fun i hi => by rw [SC.cd]; exact cdOfL_out _ i (by rw [kPoly_len]; exact hi)) (fun _ => 0) 0
  rw [SC.cd] at r1 r2
  constructor
  · intro hz
    obtain ⟨B, m', hB, hok⟩ := r1 hz
    obtain ⟨c, hb⟩ := SC.ret _ B m' hB
    exact ⟨B, c, hok, hb⟩
  · intro hz
    obtain ⟨m', hB⟩ := r2 hz
    exact (SC.ret _ _ m' hB).1

/-- What the calls of the kernels by the decode stage answer. -/
structure CallsG3 (E : Env3) (helper sg : Nat) : Prop where
  hint : (∀ h, hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some h →
      ∃ B, E.toEnv.call helper (kHint E.toEnv.cd sg) = some B ∧ B.length = 192 ∧ (∀ v ∈ B, v < 256) ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none →
      E.toEnv.call helper (kHint E.toEnv.cd sg) = some (wordBytes 1))
  poly : ∀ j, (ZRange (cdOfL (kPoly E.toEnv.cd sg j)) →
      ∃ B, E.toEnv.call helper (kPoly E.toEnv.cd sg j) = some B ∧ BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) B ∧
        ∀ v ∈ B, v < 256) ∧
    (¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j)) → E.toEnv.call helper (kPoly E.toEnv.cd sg j) = some (wordBytes 1))

theorem callsH65 (E : Env3) (helper : Nat) (callee : List Nat → Env3) (SC : SelfCallH65 E helper callee) (sg : Nat) : CallsG3 E helper sg :=
  ⟨call_hintH65 E helper callee SC sg, call_polyH65 E helper callee SC sg⟩

/-- `decode_rejectG3` from the answers of the calls. -/
theorem decode_rejectG3c (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat)
    (SC : CallsG3 E helper sg) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat)
    (h : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none ∨
      ∃ j, j < 5 ∧ ¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j))) :
    RunEnd E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf
      (.ret (wordBytes FAILW)) := by
  obtain ⟨hh1, hh2⟩ := SC.hint
  have P := SC.poly
  cases hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) with
  | none => exact rej0G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)
  | some hr =>
    obtain ⟨B0, c0, l0, -, -⟩ := hh1 hr hn
    by_cases z0 : ZRange (cdOfL (kPoly E.toEnv.cd sg 0))
    · obtain ⟨B1, c1, ok1, -⟩ := (P 0).1 z0
      by_cases z1 : ZRange (cdOfL (kPoly E.toEnv.cd sg 1))
      · obtain ⟨B2, c2, ok2, -⟩ := (P 1).1 z1
        by_cases z2 : ZRange (cdOfL (kPoly E.toEnv.cd sg 2))
        · obtain ⟨B3, c3, ok3, -⟩ := (P 2).1 z2
          by_cases z3 : ZRange (cdOfL (kPoly E.toEnv.cd sg 3))
          · obtain ⟨B4, c4, ok4, -⟩ := (P 3).1 z3
            by_cases z4 : ZRange (cdOfL (kPoly E.toEnv.cd sg 4))
            · exfalso
              rcases h with h | ⟨j, hj, hz⟩
              · rw [hn] at h; cases h
              · have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 := by omega
                rcases this with rfl | rfl | rfl | rfl | rfl
                · exact hz z0
                · exact hz z1
                · exact hz z2
                · exact hz z3
                · exact hz z4
            · exact rej5G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 c0 l0 c1 ok1.1 c2 ok2.1
                c3 ok3.1 c4 ok4.1 ((P 4).2 z4)
          · exact rej4G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 c0 l0 c1 ok1.1 c2 ok2.1
              c3 ok3.1 ((P 3).2 z3)
        · exact rej3G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 c0 l0 c1 ok1.1 c2 ok2.1
            ((P 2).2 z2)
      · exact rej2G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 c0 l0 c1 ok1.1 ((P 1).2 z1)
    · exact rej1G3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 c0 l0 ((P 0).2 z0)

/-- `decode_acceptG3` from the answers of the calls. -/
theorem decode_acceptG3c (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (sg : Nat)
    (SC : CallsG3 E helper sg) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat)
    (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)
    (hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd sg j))) :
    ∃ M o, Run E ⟨61295, sg :: helper :: 0xf0d0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, mem, rds⟩ buf
        ⟨61648, 0x34e0 :: y2 :: y3 :: 766 :: 0xfdb52ce7 :: y4 :: y5 :: S, M, 2048⟩ o ∧
      (∀ a, M a < 256) ∧
      (∀ r, r < 6 → ∀ k, (wordAt M (3104 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 5 → BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) (readMem M (3296 + 2048 * j) 2048)) ∧
      (∀ i, i < 48 → M (13568 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3104 ∨ 13616 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x5610 ∧
      wordAt M 13536 = 48 := by
  obtain ⟨B0, c0, l0, b0, hbits⟩ := (SC.hint).1 hr hn
  obtain ⟨B1, c1, ok1, b1⟩ := (SC.poly 0).1 (hz 0 (by omega))
  obtain ⟨B2, c2, ok2, b2⟩ := (SC.poly 1).1 (hz 1 (by omega))
  obtain ⟨B3, c3, ok3, b3⟩ := (SC.poly 2).1 (hz 2 (by omega))
  obtain ⟨B4, c4, ok4, b4⟩ := (SC.poly 3).1 (hz 3 (by omega))
  obtain ⟨B5, c5, ok5, b5⟩ := (SC.poly 4).1 (hz 4 (by omega))
  obtain ⟨m0, r1, r2, r3, r4, r5, mc, fr⟩ := d6G3_read E sg mem B0 B1 B2 B3 B4 B5 l0 ok1.1 ok2.1 ok3.1 ok4.1 ok5.1
  refine ⟨d6G3 E sg mem B0 B1 B2 B3 B4 B5, B5,
    decode_pathG3 E impl helper C sg hsg y2 y3 y4 y5 S mem rds buf B0 B1 B2 B3 B4 B5 c0 l0 c1 ok1.1 c2 ok2.1 c3 ok3.1
      c4 ok4.1 c5 ok5.1,
    d6G3_lt E sg mem hmem B0 B1 B2 B3 B4 B5 b0 b1 b2 b3 b4 b5, ?_, ?_, mc, fr, d6G3_fp E sg mem B0 B1 B2 B3 B4 B5,
    d6G3_len E sg mem B0 B1 B2 B3 B4 B5⟩
  · intro r hr6 k
    have e : wordAt (d6G3 E sg mem B0 B1 B2 B3 B4 B5) (3104 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      rw [show 3104 + 32 * r + i = 3104 + (32 * r + i) by omega]
      exact m0 _ (by omega)
    rw [e]
    exact hbits r hr6 k
  · intro j hj
    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 := by omega
    rcases this with rfl | rfl | rfl | rfl | rfl
    · rw [show 3296 + 2048 * 0 = 3296 from rfl, r1]; exact ok1
    · rw [show 3296 + 2048 * 1 = 5344 from rfl, r2]; exact ok2
    · rw [show 3296 + 2048 * 2 = 7392 from rfl, r3]; exact ok3
    · rw [show 3296 + 2048 * 3 = 9440 from rfl, r4]; exact ok4
    · rw [show 3296 + 2048 * 4 = 11488 from rfl, r5]; exact ok5


end MLDSA.KS.Host
