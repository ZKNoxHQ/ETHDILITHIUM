/- SPDX-License-Identifier: MIT
   L16k: `HintCall` of DFS44G3 / DFS44G3C from the deployed code.

   L16d leaves the answer of the hint parser as the hypothesis `HintCall E fw sg`: the host calls its own address
   (fw = the address of deployment) with the 116-byte input `kHint44 cd sg` (the selector word 0xface6501, then the
   84 hint bytes of the signature). In that frame the dispatch (pc 0: PUSH32 self, ADDRESS EQ, JUMPI 802; 803: the
   selector is 0xface6501, JUMPI 1120; 1120: CALLDATASIZE = 116, JUMPI 18312; JUMPDEST 18312) reaches 18313, where
   the runtime holds DFQ44X2's hint decoder relocated by +5782 (L16k/HFrame, HRows, HKern: L5e's proof shifted by
   tools/l16k_hint_reloc.py, as L17c did for forward44). L5e's `hints44_from` and `noble_of_acc44` then give the
   answer of `hintsNoble .l44`.

   * `hint_dispatch`: pc 0 to 18313 (Evm3, the memory size unchanged).
   * `hint_run`: the frame returns the four hint words, or the word 1 when Noble's decoder rejects.
   * `RtS/RtC.hintCode_of_rt`, `dispCode_of_rt`: the bytes and jump destinations from the runtime that the
     constructor returns (one kernel check per segment, the JUMPDEST analysis of L16d).
   * `CallModelH`: a self-call on a 116-byte input runs one frame of the deployed runtime; an Evm3 result of the
     frame is the call's answer (with its bytes below 256). It is the restriction of L3c's `CallModelG.self`
     (`CallModelH.of_G`).
   * `hintCall_S/C`: `∀ sg, HintCall E C.self sg` for the deployed contract under `CallModelH`. -/
import L16k.HKern
import L16d.CodeS
import L16d.CodeC
import L16d.Headline
import L3c.World
import L5e.Hint44Spec
import L5f.H44Decode

set_option autoImplicit false

namespace L16k
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy L3c
open MLDSA.KS.Dec (sizeOps size_plain size_run)
open MLDSA.KS.L5e (HintAcc44 HintOut44 idxOf44 cntOf44 noble_of_acc44)
open MLDSA.KS.H44 (kHint44 kHint44_len kHint44_sel)
open L16d.H (HCode hA bA s33 k33 s803 k803 HintCall)

/-! The dispatch of a hint call. -/

set_option maxRecDepth 100000 in
theorem r33m (E : Env3) (x0 : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E s33 (.running ⟨x0 :: S, mem⟩, m) =
      (.running ⟨802 :: (if E.self = x0 then 1 else 0) :: x0 :: S, mem⟩, m) := rfl

set_option maxRecDepth 100000 in
theorem r803m (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E s803 (.running ⟨S, mem⟩, m) =
      (.running ⟨0x460 :: (if 0xface6501 = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) ::
        (wshr 224 (cdword E.toEnv.cd 0)) :: S, mem⟩, m) := rfl

/-- A straight segment inside a checked region, in the pc-based model. -/
theorem r3_seg (E : Env3) (base : Nat) (L : List Nat) (hL : CodeAt E.toEnv.code base L) (off : Nat) (P : List Op)
    (n : Nat) (hk : sliceOK L off ((assemble P).map UInt8.toNat) = true ∧ seg3OK P = true ∧ (assemble P).length = n)
    (pc pc' : Nat) (hpc : base + off = pc) (hpc' : pc + n = pc')
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat) (m' : Nat)
    (h : run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Reach3 E (.run ⟨pc, st, mem, rds⟩, m) (.run ⟨pc', st', mem', rds⟩, m') := by
  subst hpc hpc'
  have := reach3_seg E P (seg3OK_sound _ hk.2.1) (base + off) st mem rds m st' mem' m'
    (codeAt_of_slice _ base L hL off _ hk.1) h
  rw [hk.2.2] at this
  exact this

/-- The bytes of the hint route outside L16d's host regions. -/
structure DispCode (E : Env3) : Prop where
  b1120 : E.toEnv.code 1120 = 0x5b
  c1121 : CodeAt E.toEnv.code 1121 ((assemble (sizeOps 116 18312)).map UInt8.toNat)
  b1128 : E.toEnv.code 1128 = 0x57
  b18312 : E.toEnv.code 18312 = 0x5b
  j1120 : E.toEnv.jd 1120 = true
  j18312 : E.toEnv.jd 18312 = true

/-- **From pc 0 to the hint decoder (18313)**, for a frame of the contract at its own address whose selector is
    0xface6501 and whose calldata has 116 bytes. -/
theorem hint_dispatch (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (D : DispCode E) (hself : E.self = impl) (hsel : wshr 224 (cdword E.toEnv.cd 0) = 0xface6501)
    (hsz : E.cdsize = 116) (mem : Nat → Nat) (rds m : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, m) (.run ⟨18313, [0xface6501, impl], mem, rds⟩, m) := by
  have hP : ∀ op ∈ [Op.push 32 impl], Plain3 op := by
    intro op ho
    simp only [List.mem_singleton] at ho
    subst ho
    exact Or.inl ⟨⟨Nat.le_refl _, C.implLt⟩, rfl⟩
  have s := reach3_seg E [Op.push 32 impl] hP 0 [] mem rds m [impl] mem m C.i0 rfl
  rw [show (0 : Nat) + (assemble [Op.push 32 impl]).length = 33 by simp [assemble, enc, Evm.be_length]] at s
  replace s := reach3_trans s (r3_seg E 33 hA C.a 0 s33 6 k33 33 39 rfl rfl _ _ _ _ _ _ _ (r33m E impl [] mem m))
  replace s := reach3_trans s (reach3_step (st3_jumpi_yes E 39 802 _ _ _ _ _
    (byteAt E 33 hA C.a 6 87 39 (bA (6, 87) (by decide)) rfl) (by rw [hself, if_pos rfl]; decide) (C.jd 802 (by decide))))
  replace s := reach3_trans s (reach3_step (st3_jumpdest E 802 _ _ _ _
    (byteAt E 33 hA C.a 769 91 802 (bA (769, 91) (by decide)) rfl)))
  replace s := reach3_trans s (r3_seg E 33 hA C.a 770 s803 15 k803 803 818 rfl rfl _ _ _ _ _ _ _ (r803m E _ mem m))
  replace s := reach3_trans s (reach3_step (st3_jumpi_yes E 818 0x460 _ _ _ _ _
    (byteAt E 33 hA C.a 785 87 818 (bA (785, 87) (by decide)) rfl) (by rw [hsel]; decide) D.j1120))
  replace s := reach3_trans s (reach3_step (st3_jumpdest E 0x460 _ _ _ _ D.b1120))
  have s4 := reach3_seg E (sizeOps 116 18312) (size_plain _ _ (by decide) (by decide)) (0x460 + 1)
    [wshr 224 (cdword E.toEnv.cd 0), impl] mem rds m _ _ m D.c1121 (size_run E _ _ _ mem m)
  rw [show (assemble (sizeOps 116 18312)).length = 7 from rfl, if_pos hsz.symm] at s4
  replace s := reach3_trans s s4
  replace s := reach3_trans s (reach3_step (st3_jumpi_yes E (0x460 + 1 + 7) 18312 1 _ mem rds m D.b1128 (by decide)
    D.j18312))
  replace s := reach3_trans s (reach3_step (st3_jumpdest E 18312 _ _ _ _ D.b18312))
  rw [hsel] at s
  exact s

/-- **The hint route of the runtime from pc 0**, on nist-lean/Noble's hint decoder: the four rows of
    `hintsNoble .l44` as masks, or the word 1 when Noble's decoder rejects the section. -/
theorem hint_run (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (H : H44.HintCode44 E) (D : DispCode E) (hself : E.self = impl)
    (hsel : wshr 224 (cdword E.toEnv.cd 0) = 0xface6501) (hsz : E.cdsize = 116) :
    (∀ h, hintsNoble .l44 (idxOf44 E.toEnv.cd) (cntOf44 E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m')) ∧ B.length = 128 ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (idxOf44 E.toEnv.cd) (cntOf44 E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := hint_dispatch E impl helper fw ksz kof C D hself hsel hsz (fun _ => 0) 0 0
  obtain ⟨r1, r2⟩ := H44.hints44_from E H hsz [0xface6501, impl] (fun _ => 0) 0
  exact noble_of_acc44 E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', reach3_trans d hB⟩, ho⟩)
    (fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩)

/-! The self-call model for hint inputs. -/

/-- The self-calls of the contract on 116-byte inputs run the deployed runtime: there is a frame of the code
    `W s` at address s with calldata I, and an Evm3 result of that frame is the answer of the call (bytes below
    256). -/
def CallModelH (E : Env3) (W : Codes) (s : Nat) : Prop :=
  ∀ I : List Nat, I.length = 116 → ∃ F : Env3, FrameOf F (W s) s I ∧
    ∀ B m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') → E.toEnv.call s I = some B ∧ ∀ v ∈ B, v < 256

/-- L3c's self-call model gives `CallModelH`. -/
theorem CallModelH.of_G {E : Env3} {W : Codes} {s : Nat} (CM : CallModelG E W s) : CallModelH E W s := by
  intro I _
  obtain ⟨hF, h3, -⟩ := selfOfG_spec CM I
  exact ⟨_, hF, h3⟩

/-- `HintCall` from a frame that returns what the hint route returns. -/
theorem hintCall_of_frame (E F : Env3) (s sg : Nat) (hcd : F.toEnv.cd = cdOfL (kHint44 E.toEnv.cd sg))
    (hR : ∀ B m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call s (kHint44 E.toEnv.cd sg) = some B ∧ ∀ v ∈ B, v < 256)
    (r1 : ∀ h, hintsNoble .l44 (idxOf44 F.toEnv.cd) (cntOf44 F.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m')) ∧ B.length = 128 ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (r2 : hintsNoble .l44 (idxOf44 F.toEnv.cd) (cntOf44 F.toEnv.cd) = none →
      ∃ m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (wordBytes 1), m')) :
    HintCall E s sg := by
  rw [hcd] at r1 r2
  refine ⟨fun h hh => ?_, fun hn => ?_⟩
  · obtain ⟨B, ⟨m', hB⟩, hl, hbits⟩ := r1 h hh
    obtain ⟨c, hb⟩ := hR B m' hB
    exact ⟨B, c, hl, hb, hbits⟩
  · obtain ⟨m', hB⟩ := r2 hn
    exact (hR _ m' hB).1

/-! The deployed DFS44G3. -/

namespace RtS
open L16d (ps)

theorem r_hint : segOK L16d.TOP L16d.S.N ps 18313 (Hint.asmN H44.pieces44.flatten) = true := by decide +kernel
theorem r_disp : segOK L16d.TOP L16d.S.N ps 1120 [0x5b] = true ∧
    segOK L16d.TOP L16d.S.N ps 1121 ((assemble (sizeOps 116 18312)).map UInt8.toNat) = true ∧
    segOK L16d.TOP L16d.S.N ps 1128 [0x57] = true ∧ segOK L16d.TOP L16d.S.N ps 18312 [0x5b] = true := by
  decide +kernel
theorem jd_hint : (1120 :: 18312 :: H44.hint44Dests).all (L16d.S.jds.contains ·) = true := by decide

theorem hintCode_of_rt (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.S.N ps s).getD p 0)
    (hj : JdOK F) : H44.HintCode44 F :=
  ⟨codeAt_seg _ _ _ s _ hc _ _ r_hint, fun d hd => jd_of_chain_all L16d.TOP L16d.S.N ps s F hc hj L16d.S.jds
    L16d.S.chain_all _ jd_hint d (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ hd))⟩

theorem dispCode_of_rt (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.S.N ps s).getD p 0)
    (hj : JdOK F) : DispCode F where
  b1120 := code_seg _ _ _ s _ hc _ _ r_disp.1
  c1121 := codeAt_seg _ _ _ s _ hc _ _ r_disp.2.1
  b1128 := code_seg _ _ _ s _ hc _ _ r_disp.2.2.1
  b18312 := code_seg _ _ _ s _ hc _ _ r_disp.2.2.2
  j1120 := jd_of_chain_all L16d.TOP L16d.S.N ps s F hc hj L16d.S.jds L16d.S.chain_all _ jd_hint 1120 (by simp)
  j18312 := jd_of_chain_all L16d.TOP L16d.S.N ps s F hc hj L16d.S.jds L16d.S.chain_all _ jd_hint 18312 (by simp)

end RtS

/-- **The hint parser of the deployed DFS44G3 from the code**: under `CallModelH`, `HintCall E C.self sg` for
    every calldata offset sg. -/
theorem hintCall_S (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3) (CH : CallModelH E W C.self)
    (sg : Nat) : HintCall E C.self sg := by
  obtain ⟨-, -, hout⟩ := L16d.deployS_returns C D out made hret
  have hs : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨F, hF, hR⟩ := CH (kHint44 E.toEnv.cd sg) (kHint44_len _ _)
  have hcF : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.S.N L16d.ps C.self).getD p 0 :=
    fun p => by rw [hF.code, hW.self, hout]
  obtain ⟨r1, r2⟩ := hint_run F C.self C.self C.self _ _ (L16d.S.hcode_of_rt F C.self hcF hF.jd hs)
    (RtS.hintCode_of_rt F C.self hcF hF.jd) (RtS.dispCode_of_rt F C.self hcF hF.jd) hF.self
    (by rw [hF.cd]; exact kHint44_sel _ _) (by rw [hF.size, kHint44_len])
  exact hintCall_of_frame E F C.self sg hF.cd hR r1 r2

/-! The deployed DFS44G3C. -/

namespace RtC
open L16d (ps)

theorem r_hint : segOK L16d.TOP L16d.C.N ps 18313 (Hint.asmN H44.pieces44.flatten) = true := by decide +kernel
theorem r_disp : segOK L16d.TOP L16d.C.N ps 1120 [0x5b] = true ∧
    segOK L16d.TOP L16d.C.N ps 1121 ((assemble (sizeOps 116 18312)).map UInt8.toNat) = true ∧
    segOK L16d.TOP L16d.C.N ps 1128 [0x57] = true ∧ segOK L16d.TOP L16d.C.N ps 18312 [0x5b] = true := by
  decide +kernel
theorem jd_hint : (1120 :: 18312 :: H44.hint44Dests).all (L16d.C.jds.contains ·) = true := by decide

theorem hintCode_of_rt (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.C.N ps s).getD p 0)
    (hj : JdOK F) : H44.HintCode44 F :=
  ⟨codeAt_seg _ _ _ s _ hc _ _ r_hint, fun d hd => jd_of_chain_all L16d.TOP L16d.C.N ps s F hc hj L16d.C.jds
    L16d.C.chain_all _ jd_hint d (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ hd))⟩

theorem dispCode_of_rt (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.C.N ps s).getD p 0)
    (hj : JdOK F) : DispCode F where
  b1120 := code_seg _ _ _ s _ hc _ _ r_disp.1
  c1121 := codeAt_seg _ _ _ s _ hc _ _ r_disp.2.1
  b1128 := code_seg _ _ _ s _ hc _ _ r_disp.2.2.1
  b18312 := code_seg _ _ _ s _ hc _ _ r_disp.2.2.2
  j1120 := jd_of_chain_all L16d.TOP L16d.C.N ps s F hc hj L16d.C.jds L16d.C.chain_all _ jd_hint 1120 (by simp)
  j18312 := jd_of_chain_all L16d.TOP L16d.C.N ps s F hc hj L16d.C.jds L16d.C.chain_all _ jd_hint 18312 (by simp)

end RtC

/-- **The hint parser of the deployed DFS44G3C from the code**, same statement. -/
theorem hintCall_C (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3) (CH : CallModelH E W C.self)
    (sg : Nat) : HintCall E C.self sg := by
  obtain ⟨-, -, hout⟩ := L16d.deployC_returns C D out made hret
  have hs : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨F, hF, hR⟩ := CH (kHint44 E.toEnv.cd sg) (kHint44_len _ _)
  have hcF : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.C.N L16d.ps C.self).getD p 0 :=
    fun p => by rw [hF.code, hW.self, hout]
  obtain ⟨r1, r2⟩ := hint_run F C.self C.self C.self _ _ (L16d.C.hcode_of_rt F C.self hcF hF.jd hs)
    (RtC.hintCode_of_rt F C.self hcF hF.jd) (RtC.dispCode_of_rt F C.self hcF hF.jd) hF.self
    (by rw [hF.cd]; exact kHint44_sel _ _) (by rw [hF.size, kHint44_len])
  exact hintCall_of_frame E F C.self sg hF.cd hR r1 r2

end L16k
