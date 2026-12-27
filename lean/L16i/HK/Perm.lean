/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/Perm.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the raw route of the helper inlined in DFQ65G2/G3. Entered at the JUMPDEST 861 with any two words below
   2^256 on the stack (the code puts 800 and the address there) in fresh memory, in a frame whose calldata is the
   encoding of a state of 25 lanes, the code returns the encoding of `keccakF` of the state (L2's
   `Helper/Perm.lean`, `helper_raw`). -/
import L16i.HK.Chain
import L16i.HK.PathChecks
import MLDSA.KS.Helper.Perm

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

theorem fin_ok (ρ : Nat → Bool) (st : List Nat) (mem : Nat → Nat)
    (h : StOK ρ st mem ⟨stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6] ++ lowStack, memRaw⟩) : StOK ρ st mem finState :=
  ⟨h.1, h.2.1, (segsOK_append _ _ _ _ 0).2 ⟨h.2.2, fun _ _ => trivial, trivial⟩⟩

theorem exit_run (ρ : Nat → Bool) (E : Env3) (hE : HCode E rawJds) (hsz : E.cdsize = 800) (st : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem finState) :
    ∃ mem', MemOK ρ mem' outMem ∧ RunEnd E ⟨13532, st, mem, rds⟩ buf (.ret (readMem mem' 0 800)) := by
  have h := exit_ok
  unfold exitOK at h
  split at h
  · next pc a b rest m hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨⟨hpc, ha⟩, hb⟩, hm⟩ := h
    subst hpc
    have hC : CtxOK ρ E C1 := ⟨fun n hn => by simp [C1] at hn; omega, fun _ _ hw => by simp [C1] at hw⟩
    obtain ⟨st', mem', ⟨hw, hmo⟩, hrun⟩ := pRun_ok ρ E C1 rawJds hE hC exitPieces 13532 exitRet finState _ st mem rds
      buf hs hr
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st' a _ hw
    obtain ⟨y, ys, rfl, hyb, _⟩ := wordsOK_cons ρ xs b _ hxs
    rw [val_eq ρ x 0 a hxa ha, val_eq ρ y 800 b hyb hb] at hrun
    refine ⟨mem', ⟨hmo.1, leS_ok ρ _ 8192 m outMem 0 hm hmo.2⟩, run_end hrun ?_⟩
    exact end_return E exitRet 0 800 ys mem' rds buf (codeOK_byte E rawJds hE exitRet 0xf3 (by decide +kernel))
  · cases h

theorem botW_ok (ρ : Nat → Bool) (x y : Nat) (hx : x < 2 ^ 256) (hy : y < 2 ^ 256) : WordsOK ρ [x, y] botW :=
  ⟨⟨hx, rfl, fun _ _ => trivial, trivial⟩, ⟨hy, rfl, fun _ _ => trivial, trivial⟩, trivial⟩

/-- **The raw route of the inlined helper.** In a frame whose code holds the runtime bytes [861, 18312) (with the
    jump destinations 2161, 13534, 1477) and whose calldata is the encoding of a state of 25 lanes, the run
    from the JUMPDEST 861 with two words below 2^256 on the stack returns the encoding of `keccakF` of the state. -/
theorem helper_raw (E : Env3) (hE : HCode E rawJds) (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64)
    (hcd : E.toEnv.cd = cdOfL (encState S)) (hsz : E.cdsize = 800) (x y : Nat) (hx : x < 2 ^ 256) (hy : y < 2 ^ 256)
    (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨861, [x, y], fun _ => 0, rds⟩ buf (.ret (encState (keccakF S))) := by
  have hl : ∀ l, l < 25 → lanesOf (a0Of S) l = S l := lanes_a0 S hS
  have hcd' : E.toEnv.cd = cdOfL (encState (lanesOf (a0Of S))) := by
    rw [hcd, encState_congr _ _ (fun l h => (hl l h).symm)]
  have hC := craw_ok (lanesOf (a0Of S)) (fun i _ => UInt64.toNat_lt _) E hcd' hsz
  obtain ⟨st1, mem1, h1, r1⟩ := stepCheck_ok _ E Craw rawJds hE hC entryPieces 861 2161 ⟨botW, mem0⟩
    (inState 0).stack memRaw entry_ok [x, y] (fun _ => 0) rds buf ⟨botW_ok _ x y hx hy, mem0_ok _⟩
  obtain ⟨st2, mem2, h2, r2⟩ := rounds_run (a0Of S) E hE rds buf st1 mem1 h1
  obtain ⟨mem3, h3, r3⟩ := exit_run _ E hE hsz st2 mem2 rds buf (fin_ok _ _ _ h2)
  have e : readMem mem3 0 800 = encState (keccakF S) := by
    rw [readMem_out _ (fun l _ => UInt64.toNat_lt _) mem3 h3]
    exact encState_congr _ _ (fun l _ => lanes_fin S l)
  rw [← e]
  exact run_end (run_trans r1 r2) r3

end MLDSA.KS.Helper.GS
