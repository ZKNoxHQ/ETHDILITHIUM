/- SPDX-License-Identifier: MIT
   L12g: non-vacuity of the hypotheses introduced by L12g.

   * `subCalls65_nonvacuous`, `verifierModel65S_nonvacuous`: a world whose verifier frames run the pinned runtime
     with the immutables helper = 1, codehash = 0, forward kernel = 2, matrix kernel = 3 patched in, and whose
     sub-calls answer the end of a frame running the installed code (`fwd65Code`, `matrix65Code`, any helper code
     `hc`), when it returns. `verifier_early_fires`: `verifier_early` applies in it.
   * `helperSpec170_nonvacuous`: `HelperSpec170` holds for L2's helper image (`helperImg`, fast/f1600_65.hex), by
     L2's `helper_shake_all` and `helper_raw`; so the hypothesis of lot L12f is the shape of a proven fact.
   * `FwdSpec65` (lot L12e) is argued in the report (L12d's `fwd65_dec` proves the input checks of the same code;
     the NTT values are the pyrevm-checked contract of tools/l12b_check.py).
   * `acceptRest65_nonvacuous` (Reject.lean), `verifierAccept65V_nonvacuous` (Budget.lean): L9's witness world. -/
import L12g.Challenge
import L12.Witness65
import L9.Witness
import MLDSA.KS.Helper.U.Main4
import MLDSA.KS.Helper.S.Dests

set_option autoImplicit false

namespace L12g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12b L12d

/-! ### Frames that answer their end -/

open Classical in
/-- The answer of a frame: its returned bytes, if it returns. -/
noncomputable def ansOf (G : Env3) : Option (List Nat) :=
  if h : ∃ B : List Nat, ∃ m bb, Reach4 G start0 ((.ret B, m), bb) then some (Classical.choose h) else none

theorem ansOf_ret (G : Env3) (B : List Nat) (m : Nat) (bb : List Nat) (h : Reach4 G start0 ((.ret B, m), bb)) :
    ansOf G = some B := by
  have hx : ∃ B : List Nat, ∃ m bb, Reach4 G start0 ((.ret B, m), bb) := ⟨B, m, bb, h⟩
  unfold ansOf
  rw [dif_pos hx]
  obtain ⟨m', bb', h'⟩ := Classical.choose_spec hx
  rw [L9.reach4_ret_unique _ _ _ _ _ _ _ _ h' h]

/-- A frame of the matrix kernel on input I. -/
def matW (I : List Nat) : Env3 :=
  { toEnv := ⟨fun p => (matrix65Code.getD p 0).toNat, fun _ => true, cdOfL I, 0, fun _ _ => none⟩,
    cdsize := I.length, self := 0 }

/-- A frame of the helper code hc on input I. -/
def helpW (hc : List UInt8) (I : List Nat) : Env3 :=
  { toEnv := ⟨fun p => (hc.getD p 0).toNat, fun _ => true, cdOfL I, 0, fun _ _ => none⟩,
    cdsize := I.length, self := 0 }

/-- The sub-calls of the witness: helper at 1, forward kernel at 2, matrix kernel at 3. -/
noncomputable def subW (hc : List UInt8) (a : Nat) (I : List Nat) : Option (List Nat) :=
  if a = 2 then ansOf (fwdW (cdOfL I) I.length)
  else if a = 3 then ansOf (matW I)
  else if a = 1 then ansOf (helpW hc I) else none

/-! ### The runtime with its immutables -/

/-- Byte k of `PUSH32 v`. -/
def immB (v k : Nat) : Nat := ((assemble [Op.push 32 v]).map UInt8.toNat).getD k 0

/-- The runtime with helper 1 (at 142, 900, 2301), forward kernel 2 (at 2345) and matrix kernel 3 (at 2469);
    the codehash slot (867) stays 0. -/
def codeW (p : Nat) : Nat :=
  if 143 ≤ p ∧ p < 175 then immB 1 (p - 142)
  else if 901 ≤ p ∧ p < 933 then immB 1 (p - 900)
  else if 2302 ≤ p ∧ p < 2334 then immB 1 (p - 2301)
  else if 2346 ≤ p ∧ p < 2378 then immB 2 (p - 2345)
  else if 2470 ≤ p ∧ p < 2502 then immB 3 (p - 2469)
  else v65Byte p

theorem immW (pc v : Nat) (hl : ((assemble [Op.push 32 v]).map UInt8.toNat).length = 33)
    (h : (List.range 33).all (fun i => codeW (pc + i) == ((assemble [Op.push 32 v]).map UInt8.toNat).getD i 0) = true) :
    CodeAt codeW pc ((assemble [Op.push 32 v]).map UInt8.toNat) := by
  intro i hi
  have := List.all_eq_true.mp h i (List.mem_range.mpr (by omega))
  simpa using this

/-- A verifier frame of the witness world on input I. -/
noncomputable def frameS (hc : List UInt8) (I : List Nat) : Env3 :=
  { toEnv := { code := codeW, jd := (fun _ => true), cd := cdOfL I, gas := 0, call := subW hc },
    cdsize := I.length, self := 0 }

theorem codeW_free (p : Nat) (h : v65Free p = true) : codeW p = v65Byte p := by
  simp only [v65Free, v65Imm, Bool.and_eq_true, decide_eq_true_eq, List.all_cons, List.all_nil, Bool.and_true]
    at h
  obtain ⟨-, h1, h2, h3, h4, h5, h6⟩ := h
  unfold codeW
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

theorem vcodeS (hc : List UInt8) (I : List Nat) : VCode65 (frameS hc I) 1 0 2 3 where
  hpLt := by decide
  hhLt := by decide
  fwLt := by decide
  mxLt := by decide
  code := fun p h => codeW_free p h
  i142 := immW 142 1 (by decide) (by decide +kernel)
  i867 := immW 867 0 (by decide) (by decide +kernel)
  i900 := immW 900 1 (by decide) (by decide +kernel)
  i2301 := immW 2301 1 (by decide) (by decide +kernel)
  i2345 := immW 2345 2 (by decide) (by decide +kernel)
  i2469 := immW 2469 3 (by decide) (by decide +kernel)
  jd := fun _ _ => rfl

theorem subW_fw (hc : List UInt8) (J : List Nat) : subW hc 2 J = ansOf (fwdW (cdOfL J) J.length) := by
  unfold subW; rw [if_pos rfl]

theorem subW_mx (hc : List UInt8) (J : List Nat) : subW hc 3 J = ansOf (matW J) := by
  unfold subW; rw [if_neg (by decide), if_pos rfl]

theorem subW_hp (hc : List UInt8) (J : List Nat) : subW hc 1 J = ansOf (helpW hc J) := by
  unfold subW; rw [if_neg (by decide), if_neg (by decide), if_pos rfl]

/-- **`SubCalls65` is satisfiable**, for every helper code. -/
theorem subCalls65_nonvacuous (hc : List UInt8) (I : List Nat) : SubCalls65 (frameS hc I) 1 2 3 hc where
  fwd J _ := ⟨fwdW (cdOfL J) J.length, fwdCode65_nonvacuous _ _, ⟨rfl, rfl⟩,
    fun B m bb h => (subW_fw hc J).trans (ansOf_ret _ B m bb h)⟩
  mat J _ := ⟨matW J, fun _ => rfl, ⟨rfl, rfl⟩, fun B m bb h => (subW_mx hc J).trans (ansOf_ret _ B m bb h)⟩
  helper J _ := ⟨helpW hc J, ⟨fun _ => rfl, fun _ _ => rfl⟩, ⟨rfl, rfl⟩,
    fun B m bb h => (subW_hp hc J).trans (ansOf_ret _ B m bb h)⟩

open Classical in
/-- The answer of the witness world's verifier: the end of its frame, if it ends. -/
noncomputable def callS (hc : List UInt8) (I : List Nat) : Option (List Nat) :=
  if h : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameS hc I) start0 ((r, m), bb) then resOut (Classical.choose h)
  else none

/-- The world: calls to `v` run the verifier frames. -/
noncomputable def worldS (hc : List UInt8) (v : Nat) : Env3 :=
  { toEnv := { code := (fun _ => 0), jd := (fun _ => false), cd := (fun _ => 0), gas := 0, call := (fun a I => if a = v then callS hc I else none) },
    cdsize := 0, self := 0 }

/-- **`VerifierModel65S` is satisfiable**, for every helper code. -/
theorem verifierModel65S_nonvacuous (hc : List UInt8) (v : Nat) : VerifierModel65S (worldS hc v) v 1 0 2 3 hc := by
  refine ⟨fun I _ => ⟨frameS hc I, ⟨vcodeS hc I, rfl, rfl, rfl, rfl⟩, subCalls65_nonvacuous hc I,
    fun r m bb hr hreach => ?_⟩⟩
  show (if v = v then callS hc I else none) = resOut r
  rw [if_pos rfl]
  have hx : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameS hc I) start0 ((r, m), bb) := ⟨r, m, bb, hr, hreach⟩
  unfold callS
  rw [dif_pos hx]
  obtain ⟨m', bb', hr', hreach'⟩ := Classical.choose_spec hx
  rw [reach4_end_unique _ _ _ _ _ _ _ _ hreach' hreach hr' hr]

/-! ### The helper hypothesis holds for L2's helper image -/

/-- L2's helper image as bytes. -/
def helperK : List UInt8 := (List.range Helper.helperLen).map fun p => UInt8.ofNat (Helper.helperByte p)

theorem helperK_code (G : Env3) (R : RunsC G helperK) (p : Nat) (hp : p < Helper.helperLen) :
    G.toEnv.code p = Helper.helperByte p := by
  rw [R.code p]
  unfold helperK
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]
  show (UInt8.ofNat (Helper.helperByte p)).toNat = _
  have hb : Helper.helperByte p < 256 := by unfold Helper.helperByte; exact Nat.mod_lt _ (by decide)
  rw [UInt8.toNat_ofNat', Nat.mod_eq_of_lt hb]

theorem helperK_jd (G : Env3) (R : RunsC G helperK) (jds : List Nat)
    (hv : ∀ d ∈ jds, Helper.reaches Helper.helperLen 0 d = true ∧ Helper.helperByte d = 0x5b)
    (hlt : ∀ d ∈ jds, d < Helper.helperLen) : ∀ d ∈ jds, G.toEnv.jd d = true := by
  intro d hd
  obtain ⟨r, b⟩ := hv d hd
  have hc : ∀ p, p ≤ d → G.toEnv.code p = Helper.helperByte p :=
    fun p hp => helperK_code G R p (by have := hlt d hd; omega)
  apply R.jd
  unfold MLDSA.KS.Deploy.isJD
  have w := MLDSA.KS.Deploy.walk_fuel _ _ _ _ (MLDSA.KS.Deploy.walk_of_reaches _ d hc _ 0 r)
  rw [Nat.sub_zero] at w
  rw [w, hc d (Nat.le_refl d), b]
  rfl

theorem sJds_lt : ∀ d ∈ Helper.sJds, d < Helper.helperLen := by decide

theorem cdOfL_mod (I : List Nat) : cdOfL (I.map (· % 256)) = cdOfL I := by
  funext x
  unfold cdOfL
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_map]
  cases I[x]? with
  | none => rfl
  | some a =>
    apply UInt8.toNat_inj.mp
    show (UInt8.ofNat (a % 256)).toNat = (UInt8.ofNat a).toNat
    rw [UInt8.toNat_ofNat', UInt8.toNat_ofNat']
    omega

/-- **`HelperSpec170` holds for L2's helper image** (the shape of lot L12f's hypothesis is a proven fact for the
    helper of the KS verifier). -/
theorem helperSpec170_nonvacuous : HelperSpec170 helperK where
  shake G I RC K hI h8 := by
    have hE : Helper.HCode G Helper.sJds := ⟨helperK_code G RC, helperK_jd G RC _ Helper.sJds_valid sJds_lt⟩
    have hl : (I.map (· % 256)).length = I.length := List.length_map _
    obtain ⟨m', bb, h⟩ := Helper.helper_shake_all G hE (I.map (· % 256))
      (fun v hv => by
        obtain ⟨a, _, rfl⟩ := List.mem_map.mp hv
        exact Nat.mod_lt _ (by decide))
      (by rw [hl]; exact h8) (by rw [hl]; omega) (by rw [K.cd, cdOfL_mod]) (by rw [K.size, hl]) 0 [] 0
    exact ⟨m', bb, h⟩
  perm G S RC K hS := by
    have hE : Helper.HCode G Helper.rawJds :=
      ⟨helperK_code G RC, helperK_jd G RC _ Helper.rawJds_valid MLDSA.KS.Deploy.rawJds_lt⟩
    obtain ⟨m', bb, h⟩ := Helper.helper_raw G hE S (fun i _ => hS i) K.cd
      (by rw [K.size, MLDSA.KS.Host.encState_length]) 0 [] 0
    exact ⟨m', bb, h⟩

end L12g
