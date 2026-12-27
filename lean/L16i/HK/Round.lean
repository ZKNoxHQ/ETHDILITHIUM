/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/Round.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the round templates of L2 (`Helper/Round.lean`) for the helper inlined in DFQ65G2/G3. Two changes: the
   return label of the raw route is RAW_RETURN = 13534 (12404 + 1135), and below the nine cached constants
   the stack holds two more words (`botW`, any values below 2^256: the marker and the address on the SHAKE
   route, 800 and the address on the raw route), which no instruction of the helper reads. The round pieces
   are L2's `roundPieces k` (the rounds are identical up to relocation, compared by tools/l4e_gen.py); their
   bounds are `roundStart`/`roundEnd` of L4e/RoundOps.lean, and they are checked against `gByte`. -/
import L16i.HK.Prog
import L16i.HK.RoundOps
import MLDSA.KS.Helper.Trans

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- A word of which nothing is known (below 2^256). -/
def anyW : Word := [(256, none)]

/-- The two words below the helper's stack. -/
def botW : List Word := [anyW, anyW]

/-- The return label of the raw route. -/
def RAWRET : Nat := 13534

def lowStack : List Word := constW RAWRET :: (cvals.reverse.map constW ++ botW)

def inState (k : Nat) : SState := ⟨stateK atomF 0 (rotK k) ordIn ++ lowStack, memRaw⟩
def outStack (k : Nat) : List Word := stateK chiF (RCs.getD k 0) (rotK (k + 1)) (ordOut k) ++ lowStack

/-- Run the pieces from `pc` on `s0` and compare with the expected state. -/
def stepCheck (C : SCtx) (jds : List Nat) (ps : List Piece) (pc pc' : Nat) (s0 : SState) (es : List Word)
    (em : List Seg) : Bool :=
  match pRun C jds ps pc s0 with
  | some (q, s) => q == pc' && wordsLe s.stack es && leS 8192 s.mem em
  | none => false

theorem stepCheck_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (jds : List Nat) (hE : HCode E jds) (hC : CtxOK ρ E C)
    (ps : List Piece) (pc pc' : Nat) (s0 : SState) (es : List Word) (em : List Seg)
    (h : stepCheck C jds ps pc pc' s0 es em = true)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem s0) :
    ∃ st' mem', StOK ρ st' mem' ⟨es, em⟩ ∧ Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', st', mem', rds⟩ buf := by
  unfold stepCheck at h
  split at h
  · next q s hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨hq, hw⟩, hm⟩ := h
    subst hq
    obtain ⟨st', mem', ⟨h1, h2⟩, hrun⟩ := pRun_ok ρ E C jds hE hC ps pc q s0 s st mem rds buf hs hr
    exact ⟨st', mem', ⟨wordsLe_ok ρ st' _ _ h1 hw, h2.1, leS_ok ρ _ 8192 _ _ 0 hm h2.2⟩, hrun⟩
  · cases h

/-- The jump destinations of the raw route: R0, RAW_RETURN, RAW. -/
def rawJds : List Nat := [2161, RAWRET, 1477]

def roundOK (k : Nat) : Bool :=
  stepCheck C0 rawJds (roundPieces k) (roundStart k) (roundEnd k) (inState k) (outStack k) memRaw

theorem roundOK_run (k : Nat) (hk : roundOK k = true) (ρ : Nat → Bool) (E : Env3) (hE : HCode E rawJds)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem (inState k)) :
    ∃ st' mem', StOK ρ st' mem' ⟨outStack k, memRaw⟩ ∧
      Run E ⟨roundStart k, st, mem, rds⟩ buf ⟨roundEnd k, st', mem', rds⟩ buf :=
  stepCheck_ok ρ E C0 rawJds hE (C0_ok ρ E) _ _ _ _ _ _ hk st mem rds buf hs

theorem lowStack_free : lowStack.all (fun w => w.all fun s => cst3 s.2) = true := by decide

/-- The state after round k, read as the state before round k + 1. -/
theorem state_trans (a : Array UInt64) (c : UInt64) (r : Nat) (hr : r < 64) (ord : List Nat) (hord : ∀ t ∈ ord, t < 7)
    (st : List Nat) (mem : Nat → Nat)
    (h : StOK (ρA fun s => (a[s]!).toNat) st mem ⟨stateK chiF c.toNat r ord ++ lowStack, memRaw⟩) :
    StOK (ρA fun s => ((kRound a c)[s]!).toNat) st mem ⟨stateK atomF 0 r ord ++ lowStack, memRaw⟩ := by
  obtain ⟨h1, h2⟩ := h
  refine ⟨?_, h2.1, segs_free _ _ _ memRaw 0 memRaw_free h2.2⟩
  exact words_map _ _ _ _ lowStack (fun t ht x hx => word_trans a c r t x hr (List.mem_range.1 ht) hx)
    (fun xs hx => words_free _ _ xs lowStack lowStack_free hx) ord.reverse st (fun t ht => hord t (List.mem_reverse.1 ht)) h1

end MLDSA.KS.Helper.GS
