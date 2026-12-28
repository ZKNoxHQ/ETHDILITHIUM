/- SPDX-License-Identifier: MIT
   L17f: non-vacuity of the hypothesis structures introduced by L17f.

   `subCalls87_nonvacuous`, `verifierModel87S_nonvacuous`: a world whose verifier frames run the pinned ML-DSA-87
   runtime with the immutables helper = 1, codehash = 0, forward kernel = 2, matrix kernel = 3 patched in, and whose
   sub-calls answer the end of a frame running the installed code (L17d's forward kernel frame `fwdW87`, the matrix
   kernel `matrix87Code`, any helper code `hc`), when it returns. -/
import L17f.Accept
import L12g.Witness

set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L17b
open L12 (resOut start0)
open L12g (ansOf ansOf_ret helpW immB)

/-- A frame of the ML-DSA-87 matrix kernel on input I. -/
def matW87 (I : List Nat) : Env3 :=
  { toEnv := ⟨fun p => (matrix87Code.getD p 0).toNat, fun _ => true, cdOfL I, 0, fun _ _ => none⟩,
    cdsize := I.length, self := 0 }

/-- The sub-calls of the witness: helper at 1, forward kernel at 2, matrix kernel at 3. -/
noncomputable def subW87 (hc : List UInt8) (a : Nat) (I : List Nat) : Option (List Nat) :=
  if a = 2 then ansOf (L17d.fwdW87 (cdOfL I) I.length)
  else if a = 3 then ansOf (matW87 I)
  else if a = 1 then ansOf (helpW hc I) else none

/-- The runtime with helper 1 (at 142, 903, 3342), forward kernel 2 (at 3386) and matrix kernel 3 (at 3515,
    4194); the codehash slot (870) stays 0. -/
def codeW87 (p : Nat) : Nat :=
  if 143 ≤ p ∧ p < 175 then immB 1 (p - 142)
  else if 904 ≤ p ∧ p < 936 then immB 1 (p - 903)
  else if 3343 ≤ p ∧ p < 3375 then immB 1 (p - 3342)
  else if 3387 ≤ p ∧ p < 3419 then immB 2 (p - 3386)
  else if 3516 ≤ p ∧ p < 3548 then immB 3 (p - 3515)
  else if 4195 ≤ p ∧ p < 4227 then immB 3 (p - 4194)
  else v87Byte p

theorem immW87 (pc v : Nat) (hl : ((assemble [Op.push 32 v]).map UInt8.toNat).length = 33)
    (h : (List.range 33).all (fun i => codeW87 (pc + i) == ((assemble [Op.push 32 v]).map UInt8.toNat).getD i 0) = true) :
    CodeAt codeW87 pc ((assemble [Op.push 32 v]).map UInt8.toNat) := by
  intro i hi
  have := List.all_eq_true.mp h i (List.mem_range.mpr (by omega))
  simpa using this

/-- A verifier frame of the witness world on input I. -/
noncomputable def frameS87 (hc : List UInt8) (I : List Nat) : Env3 :=
  { toEnv := { code := codeW87, jd := (fun _ => true), cd := cdOfL I, gas := 0, call := subW87 hc },
    cdsize := I.length, self := 0 }

theorem codeW87_free (p : Nat) (h : v87Free p = true) : codeW87 p = v87Byte p := by
  simp only [v87Free, v87Imm, Bool.and_eq_true, decide_eq_true_eq, List.all_cons, List.all_nil, Bool.and_true]
    at h
  obtain ⟨-, h1, h2, h3, h4, h5, h6, h7⟩ := h
  unfold codeW87
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
    if_neg (by omega)]

theorem vcodeS87 (hc : List UInt8) (I : List Nat) : VCode87 (frameS87 hc I) 1 0 2 3 where
  hpLt := by decide
  hhLt := by decide
  fwLt := by decide
  mxLt := by decide
  code := fun p h => codeW87_free p h
  i142 := immW87 142 1 (by decide) (by decide +kernel)
  i870 := immW87 870 0 (by decide) (by decide +kernel)
  i903 := immW87 903 1 (by decide) (by decide +kernel)
  i3342 := immW87 3342 1 (by decide) (by decide +kernel)
  i3386 := immW87 3386 2 (by decide) (by decide +kernel)
  i3515 := immW87 3515 3 (by decide) (by decide +kernel)
  i4194 := immW87 4194 3 (by decide) (by decide +kernel)
  jd := fun _ _ => rfl

theorem subW87_fw (hc : List UInt8) (J : List Nat) : subW87 hc 2 J = ansOf (L17d.fwdW87 (cdOfL J) J.length) := by
  unfold subW87; rw [if_pos rfl]

theorem subW87_mx (hc : List UInt8) (J : List Nat) : subW87 hc 3 J = ansOf (matW87 J) := by
  unfold subW87; rw [if_neg (by decide), if_pos rfl]

theorem subW87_hp (hc : List UInt8) (J : List Nat) : subW87 hc 1 J = ansOf (helpW hc J) := by
  unfold subW87; rw [if_neg (by decide), if_neg (by decide), if_pos rfl]

/-- **`SubCalls87` is satisfiable**, for every helper code. -/
theorem subCalls87_nonvacuous (hc : List UInt8) (I : List Nat) : SubCalls87 (frameS87 hc I) 1 2 3 hc where
  fwd J _ := ⟨L17d.fwdW87 (cdOfL J) J.length, L17d.fwdCode87_nonvacuous _ _, ⟨rfl, rfl⟩,
    fun B m bb h => (subW87_fw hc J).trans (ansOf_ret _ B m bb h)⟩
  mat J _ := ⟨matW87 J, fun _ => rfl, ⟨rfl, rfl⟩, fun B m bb h => (subW87_mx hc J).trans (ansOf_ret _ B m bb h)⟩
  helper J _ := ⟨helpW hc J, ⟨fun _ => rfl, fun _ _ => rfl⟩, ⟨rfl, rfl⟩,
    fun B m bb h => (subW87_hp hc J).trans (ansOf_ret _ B m bb h)⟩

open Classical in
/-- The answer of the witness world's verifier: the end of its frame, if it ends. -/
noncomputable def callS87 (hc : List UInt8) (I : List Nat) : Option (List Nat) :=
  if h : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameS87 hc I) start0 ((r, m), bb) then resOut (Classical.choose h)
  else none

/-- The world: calls to `v` run the ML-DSA-87 verifier frames. -/
noncomputable def worldS87 (hc : List UInt8) (v : Nat) : Env3 :=
  { toEnv := { code := (fun _ => 0), jd := (fun _ => false), cd := (fun _ => 0), gas := 0, call := (fun a I => if a = v then callS87 hc I else none) },
    cdsize := 0, self := 0 }

/-- **`VerifierModel87S` is satisfiable**, for every helper code. -/
theorem verifierModel87S_nonvacuous (hc : List UInt8) (v : Nat) : VerifierModel87S (worldS87 hc v) v 1 0 2 3 hc := by
  refine ⟨fun I _ => ⟨frameS87 hc I, ⟨vcodeS87 hc I, rfl, rfl, rfl, rfl⟩, subCalls87_nonvacuous hc I,
    fun r m bb hr hreach => ?_⟩⟩
  show (if v = v then callS87 hc I else none) = resOut r
  rw [if_pos rfl]
  have hx : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameS87 hc I) start0 ((r, m), bb) := ⟨r, m, bb, hr, hreach⟩
  unfold callS87
  rw [dif_pos hx]
  obtain ⟨m', bb', hr', hreach'⟩ := Classical.choose_spec hx
  rw [reach4_end_unique _ _ _ _ _ _ _ _ hreach' hreach hr' hr]

end L17f
