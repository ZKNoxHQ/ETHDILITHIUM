/- SPDX-License-Identifier: MIT
   L16d: `verify(bytes,bytes32,bytes)` of DFS44G3 / DFS44G3C from the first byte of the runtime to the jump into
   the tail at 19049 (Evm5: EXTCODESIZE of the root key contract), and the three rejections of the host.

   host_length: a signature whose length is not 2,420 bytes: the failure word.
   host_hints: the hint section rejected by the hint parser: the failure word.
   host_badsize: a root key contract whose code size is not `ksz`: revert.
   host_run: otherwise, when the first block of the helper on c̃ supplies the 39 draws, the run reaches 19049
     with the stack [0xfdb52ce7, 0x24ad318, impl] and a memory `AtTail` over `hostMem` (entry, hint words, z
     and c̃ copied, tr, µ). -/
import L16d.Stage
import L16d.Mu

set_option autoImplicit false

namespace L16d.H
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 FAILW)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44)
open MLDSA.KS.L5e (idxOf44 cntOf44)

/-- The memory of the host at the challenge stage, for the hint words B. -/
abbrev hostMem (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (sg : Nat) (B : List Nat) : Nat → Nat :=
  mmu E kof (dd E sg (e6 E fun _ => 0) B) (Hm (muIn E kof (dd E sg (e6 E fun _ => 0) B)))

/-- The input of the helper call on c̃: the marker word and the 32 bytes of c̃. -/
abbrev ctIn (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (sg : Nat) (B : List Nat) : List Nat :=
  readMem (sm1 (hostMem E kof Hm sg B)) 0xcc0 64

theorem host_length (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (po so sl : Nat) (A : Abi3 E po so sl) (hsl : sl ≠ 2420) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wordBytes FAILW)) :=
  end5_of_end E xs (by intro e; cases e) (entry_length E impl helper fw ksz kof C po so sl A hsl [] _ 0 [])

theorem host_hints (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (po so : Nat) (A : Abi3 E po so 2420) (HC : HintCall E fw (4 + so + 32))
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = none) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wordBytes FAILW)) := by
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have r1 := entry_setup E impl helper fw ksz kof C po so A [] (fun _ => 0) 0 []
  have r2 := decode_reject E impl helper fw ksz kof C (4 + so + 32) hsg HC [] (e6 E fun _ => 0) 0 [] hn
  exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)

theorem dd_bytes (E : Env3) (sg : Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (B : List Nat)
    (hB : ∀ v ∈ B, v < 256) : ∀ a, dd E sg mem B a < 256 := by
  have hc : ∀ n off, ∀ v ∈ cdc E n off, v < 256 := fun n off => Host.map_lt _ _ (fun i => UInt8.toNat_lt _)
  have h1 : ∀ a, dh E sg mem a < 256 := Rec.mstore_lt _ _ _ (Rec.wm_lt _ _ _ hmem (hc _ _))
  exact Rec.mstore_lt _ _ _ (Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.wm_lt _ _ _ (Rec.wm_lt _ _ _ h1
    (Host.take_lt _ _ hB)) (hc _ _))) (hc _ _))

theorem mmu_bytes (E : Env3) (kof : Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (o : List Nat)
    (ho : ∀ v ∈ o, v < 256) (hx : ∀ i, E.extcode (E.sload 0) i < 256) : ∀ a, mmu E kof mem o a < 256 := by
  have h0 : ∀ a, writeMem (mstore mem 0x920 (E.sload 0)) 0x940
      ((List.range 64).map fun i => E.extcode (E.sload 0) (kof + i)) a < 256 :=
    Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hmem) (Host.map_lt _ _ (fun i => hx _))
  have h1 : ∀ a, mv0 E kof mem a < 256 := Rec.wm_lt _ _ _ h0 (Rec.rm_lt _ _ _ h0)
  exact Rec.mstore_lt _ _ _ (Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ h1) (Host.take_lt _ _ ho))

theorem host_badsize (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (po so : Nat) (A : Abi3 E po so 2420) (HC : HintCall E fw (4 + so + 32)) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr)
    (hsz : xs (E.sload 0) ≠ ksz) (hx : xs (E.sload 0) < 2^256) :
    ∃ b, RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.rev b) := by
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have r1 := entry_setup E impl helper fw ksz kof C po so A [] (fun _ => 0) 0 []
  obtain ⟨B, -, -, -, r2⟩ := decode_accept E impl helper fw ksz kof C (4 + so + 32) hsg HC [] (e6 E fun _ => 0) 0 [] hr hn
  obtain ⟨b, r3⟩ := mu_badsize E xs impl helper fw ksz kof C (4 + so + 32) 0x24ad318 impl [] _ 128 B hsz hx
  exact ⟨b, run5_end (run5_of_run E xs (run_trans r1 r2)) r3⟩

/-- **The host of DFS44G3 to the tail.** -/
theorem host_run (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (Hm : List Nat → List Nat) (HM : HelperCall E helper Hm)
    (po so : Nat) (A : Abi3 E po so 2420) (HC : HintCall E fw (4 + so + 32)) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr)
    (hsz : xs (E.sload 0) = ksz) (hx : ∀ i, E.extcode (E.sload 0) i < 256)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E kof Hm (4 + so + 32) B)).drop 8)).length = 39) :
    ∃ B M, B.length = 128 ∧ (∀ v ∈ B, v < 256) ∧
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      AtTail E helper (4 + so + 32) (hostMem E kof Hm (4 + so + 32) B) (Hm (ctIn E kof Hm (4 + so + 32) B)) M ∧
      Run5 E xs ⟨0, [], fun _ => 0, 0⟩ [] ⟨19049, [0xfdb52ce7, 0x24ad318, impl], M, 136⟩ (Hm (ctIn E kof Hm (4 + so + 32) B)) := by
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hso : cdword E.toEnv.cd 68 = so := A.hso
  have r1 := entry_setup E impl helper fw ksz kof C po so A [] (fun _ => 0) 0 []
  obtain ⟨B, hBl, hBb, hBw, r2⟩ := decode_accept E impl helper fw ksz kof C (4 + so + 32) hsg HC [] (e6 E fun _ => 0) 0 []
    hr hn
  obtain ⟨eb, e98, -, -, -⟩ := e6_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _)
  have h98 : wordAt (dd E (4 + so + 32) (e6 E fun _ => 0) B) 0x3540 = 98 := by
    rw [← e98]
    exact Rec.wordAt_congr _ _ _ (fun j hj => by simp only [dd, dh, cdc]; memr)
  have r3 := mu_run E xs impl helper fw ksz kof C Hm HM (4 + so + 32) 0x24ad318 impl [] _ 128 B hsz h98
  have hM0 := mmu_bytes E kof (dd E (4 + so + 32) (e6 E fun _ => 0) B) (dd_bytes E _ _ eb B hBb)
    (Hm (muIn E kof (dd E (4 + so + 32) (e6 E fun _ => 0) B))) (HM.bytes _) hx
  obtain ⟨M, hT, r4⟩ := stage_run E impl helper fw ksz kof C (4 + so + 32) 0x24ad318 impl [] _ hM0 136 _
    (Hm (ctIn E kof Hm (4 + so + 32) B)) (HM.call _) (HM.len _) (HM.bytes _) (hno B)
  exact ⟨B, M, hBl, hBb, hBw, hT, run5_trans (run5_of_run E xs (run_trans r1 r2)) (run5_trans r3 (run5_of_run E xs r4))⟩

end L16d.H
