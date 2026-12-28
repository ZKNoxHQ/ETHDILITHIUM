/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/Out.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the output leg of the inlined helper (L2b's `Helper/S/Out.lean`, relocated): from the end of the rounds
   (pc 13532) with the label OUTPUT (13877), the code jumps to OUTPUT, writes the first 17 lanes into memory
   [0, 136) and returns them. -/
import L16i.HK.R0
import L16i.HK.Ctx
import L16i.HK.LegOps
import MLDSA.KS.Helper.S.Out

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The jump destinations of the SHAKE route (the labels of build(32), moved by +1135), and RAW. -/
def sJds : List Nat := [1477, 1803, 1825, 1858, 1890, 2161, 2205, 13534, 13877, 14095, 14139, 14166, 14252, 14331,
  14605, 14759, 14865, 15132, 15140, 15407, 15668, 15937, 16258, 16548, 16816, 16876, 16927, 17072, 17341, 17662,
  17819, 18037]

def OUTPUT : Nat := 13877

theorem hcode_raw (E : Env3) (hE : HCode E sJds) : HCode E rawJds :=
  ⟨hE.code, fun d hd => hE.jd d (by simp [rawJds, RAWRET] at hd; rcases hd with rfl | rfl | rfl <;> decide)⟩

theorem hcodeRaw (E : Env3) (hE : HCode E sJds) : HCode E rawJds := hcode_raw E hE

def outCheck : Bool :=
  match pRunS C1S sJds legOut 13532 (finStateL OUTPUT) with
  | some (pc, ⟨a :: b :: _, m⟩) => pc == 14094 && a.val? == some 0 && b.val? == some 136 && leS 8192 m sqMem
  | _ => false

/-- **The output leg**: after the rounds with the label OUTPUT, the frame returns the first 136 bytes
    of the lanes. -/
theorem out_run (E : Env3) (hE : HCode E sJds) (hout : outCheck = true) (A : Nat → Nat)
    (hA : ∀ i, i < 4 → A (57 + i) = OUTPUT / 2 ^ (64 * (3 - i)) % 2 ^ 64) (st : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : StOK (ρA A) st mem finStateS) :
    RunEnd E ⟨13532, st, mem, rds⟩ buf (.ret (squeeze A 136)) := by
  have hs : StOK (ρA A) st mem (finStateL OUTPUT) :=
    ⟨wordsOK_replace _ labelW (constW OUTPUT) (fun x hx => by
        rw [label_val A OUTPUT x (by decide) hA hx]; exact constW_ok _ _ (by decide)) st _ _ h.1, h.2⟩
  unfold outCheck at hout
  split at hout
  · next pc a b rest m hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hout
    obtain ⟨⟨⟨hpc, ha⟩, hb⟩, hm⟩ := hout
    subst hpc
    obtain ⟨st', mem', ⟨hw, hmo⟩, hrun⟩ := pRunS_ok _ E C1S sJds hE (C1S_ok _ E) legOut 13532 14094 _ _ st mem rds buf hs hr
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons _ st' a _ hw
    obtain ⟨y, ys, rfl, hyb, _⟩ := wordsOK_cons _ xs b _ hxs
    rw [val_eq _ x 0 a hxa ha, val_eq _ y 136 b hyb hb] at hrun
    rw [← sq_read A mem' ⟨hmo.1, leS_ok _ _ 8192 m sqMem 0 hm hmo.2⟩]
    exact run_end hrun (end_return E 14094 0 136 ys mem' rds buf (codeOK_byte E sJds hE 14094 0xf3 (by decide +kernel)))
  · cases hout

end MLDSA.KS.Helper.GS
