/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/Out.lean to the helper V20.
   L2b: the output leg. From the end of the rounds (pc 12370) with the label OUTPUT, the helper jumps
   to OUTPUT, writes the first 17 lanes into memory [0, 136) as bytes, lowest byte first, and returns
   them: `readMem mem 0 136 = squeeze A 136` for the lanes A after the rounds. -/
import L23a.H.S.Fresh
import L23a.H.S.LegOps
import MLDSA.KS.Host.Sponge

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The jump destinations of the sponge path. -/
def sJds : List Nat := [646, 668, 697, 729, 1000, 12372, 12715, 12935, 12979, 13006, 13092, 13168, 13438, 13592,
  13698, 13953, 13960, 14227, 14479, 14748, 15067, 15354, 15622, 15881, 16150, 16469, 16520, 16580, 16677, 16841, 17004]

def OUTPUT : Nat := 12715

/-- Byte j of memory: byte j % 8 of lane j / 8, the highest bit first. -/
def sqMem : List Seg := (List.range 136).map fun j => (8, some (.lin (2 ^ (64 * (j / 8) + (16 * (j % 8) + 7) % 64)) false))

def C1S : SCtx := ⟨fun _ => none, none⟩

def outCheck : Bool :=
  match pRunS C1S sJds legOut 12370 (finStateL OUTPUT) with
  | some (pc, ⟨a :: b :: _, m⟩) => pc == 12934 && a.val? == some 0 && b.val? == some 136 && leS 8192 m sqMem
  | _ => false

/-- Memory [0, 136) after the output leg. -/
theorem sq_read (A : Nat → Nat) (mem : Nat → Nat) (h : MemOK (ρA A) mem sqMem) : readMem mem 0 136 = squeeze A 136 := by
  unfold readMem squeeze
  apply List.map_congr_left
  intro j hj
  rw [List.mem_range] at hj
  rw [Nat.zero_add]
  have hL : ∀ s ∈ sqMem, s.1 = 8 := by
    intro s hs; unfold sqMem at hs; obtain ⟨k, _, rfl⟩ := List.mem_map.1 hs; rfl
  have hlen : sqMem.length = 136 := by simp [sqMem]
  apply Nat.eq_of_testBit_eq
  intro b
  by_cases hb : b < 8
  · have hP := (segsOK_iff _ _ _ 0).1 h.2 (8 * j + (7 - b)) (by rw [wlen_eight _ hL, hlen]; omega)
    rw [Nat.zero_add, cellAt_eight _ _ hL (by rw [hlen]; omega), show (8 * j + (7 - b)) / 8 = j by omega] at hP
    unfold sqMem at hP
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hj] at hP
    simp only [Option.map_some, Option.getD_some, cellOK] at hP
    rw [atomAt_eval _ _ _ (by unfold NB; omega)] at hP
    have e : atomAt (8 * j + (7 - b)) (64 * (j / 8) + (16 * (j % 8) + 7) % 64) = 64 * (j / 8) + (8 * (j % 8) + b) := by
      unfold atomAt; omega
    rw [e] at hP
    unfold ρA bitM at hP
    rw [show (8 * j + (7 - b)) / 8 = j by omega, show 7 - (8 * j + (7 - b)) % 8 = b by omega,
      show (64 * (j / 8) + (8 * (j % 8) + b)) / 64 = j / 8 by omega,
      show (64 * (j / 8) + (8 * (j % 8) + b)) % 64 = 8 * (j % 8) + b by omega] at hP
    rw [← hP, show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
    simp only [hb, decide_true, Bool.true_and]
    congr 1; omega
  · rw [testBit_hi _ 8 _ (h.1 j) (by omega), testBit_hi _ 8 _ (Nat.mod_lt _ (by decide)) (by omega)]

theorem wordsOK_replace (ρ : Nat → Bool) (v v' : Word) (hv : ∀ x, WordOK ρ x v → WordOK ρ x v') :
    ∀ (xs : List Nat) (ws vs : List Word), WordsOK ρ xs (ws ++ v :: vs) → WordsOK ρ xs (ws ++ v' :: vs)
  | x :: xs, [], vs, ⟨h1, h2⟩ => ⟨hv x h1, h2⟩
  | x :: xs, w :: ws, vs, ⟨h1, h2⟩ => ⟨h1, wordsOK_replace ρ v v' hv xs ws vs h2⟩
  | [], [], _, h | [], _ :: _, _, h => by simp [WordsOK] at h

theorem C1S_ok (ρ : Nat → Bool) (E : Env3) : CtxOK ρ E C1S := by
  refine ⟨fun n h => ?_, fun a w h => ?_⟩ <;> simp [C1S] at h

/-- **The output leg**: after the rounds with the label OUTPUT, the frame returns the first 136 bytes
    of the lanes. -/
theorem out_run (E : Env3) (hE : HCode E sJds) (hout : outCheck = true) (A : Nat → Nat)
    (hA : ∀ i, i < 4 → A (57 + i) = OUTPUT / 2 ^ (64 * (3 - i)) % 2 ^ 64) (st : List Nat) (mem : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h : StOK (ρA A) st mem finStateS) :
    RunEnd E ⟨12370, st, mem, rds⟩ buf (.ret (squeeze A 136)) := by
  have hs : StOK (ρA A) st mem (finStateL OUTPUT) :=
    ⟨wordsOK_replace _ labelW (constW OUTPUT) (fun x hx => by
        rw [label_val A OUTPUT x (by decide) hA hx]; exact constW_ok _ _ (by decide)) st _ _ h.1, h.2⟩
  unfold outCheck at hout
  split at hout
  · next pc a b rest m hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hout
    obtain ⟨⟨⟨hpc, ha⟩, hb⟩, hm⟩ := hout
    subst hpc
    obtain ⟨st', mem', ⟨hw, hmo⟩, hrun⟩ := pRunS_ok _ E C1S sJds hE (C1S_ok _ E) legOut 12370 12934 _ _ st mem rds buf hs hr
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons _ st' a _ hw
    obtain ⟨y, ys, rfl, hyb, _⟩ := wordsOK_cons _ xs b _ hxs
    rw [val_eq _ x 0 a hxa ha, val_eq _ y 136 b hyb hb] at hrun
    rw [← sq_read A mem' ⟨hmo.1, leS_ok _ _ 8192 m sqMem 0 hm hmo.2⟩]
    exact run_end hrun (end_return E 12934 0 136 ys mem' rds buf (codeOK_byte E sJds hE 12934 0xf3 (by decide +kernel)))
  · cases hout

end MLDSA.KS.Helper.V
