/- SPDX-License-Identifier: MIT
   L4e: the output leg of the inlined helper (L2b's `Helper/S/Out.lean`, relocated): from the end of the rounds
   (pc 13527) with the label OUTPUT (13872), the code jumps to OUTPUT, writes the first 17 lanes into memory
   [0, 136) and returns them. -/
import L4e.R0
import L4e.Ctx
import L4e.LegOps
import MLDSA.KS.Helper.S.Out

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The jump destinations of the SHAKE route (the labels of build(32), moved by +1130), and RAW. -/
def sJds : List Nat := [1472, 1798, 1820, 1853, 1885, 2156, 2200, 13529, 13872, 14090, 14134, 14161, 14247, 14326,
  14600, 14754, 14860, 15127, 15135, 15402, 15663, 15932, 16253, 16543, 16811, 16871, 16922, 17067, 17336, 17657,
  17814, 18032]

def OUTPUT : Nat := 13872

theorem hcode_raw (E : Env3) (hE : HCode E sJds) : HCode E rawJds :=
  ⟨hE.code, fun d hd => hE.jd d (by simp [rawJds, RAWRET] at hd; rcases hd with rfl | rfl | rfl <;> decide)⟩

theorem hcodeRaw (E : Env3) (hE : HCode E sJds) : HCode E rawJds := hcode_raw E hE

def outCheck : Bool :=
  match pRunS C1S sJds legOut 13527 (finStateL OUTPUT) with
  | some (pc, ⟨a :: b :: _, m⟩) => pc == 14089 && a.val? == some 0 && b.val? == some 136 && leS 8192 m sqMem
  | _ => false

/-- **The output leg**: after the rounds with the label OUTPUT, the frame returns the first 136 bytes
    of the lanes. -/
theorem out_run (E : Env3) (hE : HCode E sJds) (hout : outCheck = true) (A : Nat → Nat)
    (hA : ∀ i, i < 4 → A (57 + i) = OUTPUT / 2 ^ (64 * (3 - i)) % 2 ^ 64) (st : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : StOK (ρA A) st mem finStateS) :
    RunEnd E ⟨13527, st, mem, rds⟩ buf (.ret (squeeze A 136)) := by
  have hs : StOK (ρA A) st mem (finStateL OUTPUT) :=
    ⟨wordsOK_replace _ labelW (constW OUTPUT) (fun x hx => by
        rw [label_val A OUTPUT x (by decide) hA hx]; exact constW_ok _ _ (by decide)) st _ _ h.1, h.2⟩
  unfold outCheck at hout
  split at hout
  · next pc a b rest m hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hout
    obtain ⟨⟨⟨hpc, ha⟩, hb⟩, hm⟩ := hout
    subst hpc
    obtain ⟨st', mem', ⟨hw, hmo⟩, hrun⟩ := pRunS_ok _ E C1S sJds hE (C1S_ok _ E) legOut 13527 14089 _ _ st mem rds buf hs hr
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons _ st' a _ hw
    obtain ⟨y, ys, rfl, hyb, _⟩ := wordsOK_cons _ xs b _ hxs
    rw [val_eq _ x 0 a hxa ha, val_eq _ y 136 b hyb hb] at hrun
    rw [← sq_read A mem' ⟨hmo.1, leS_ok _ _ 8192 m sqMem 0 hm hmo.2⟩]
    exact run_end hrun (end_return E 14089 0 136 ys mem' rds buf (codeOK_byte E sJds hE 14089 0xf3 (by decide +kernel)))
  · cases hout

end MLDSA.KS.Helper.G
