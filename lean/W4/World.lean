/- SPDX-License-Identifier: MIT
   W4: **one frame of the front end with the 4-way helper in which every hypothesis of W4/Final.lean holds together**,
   as L21e/World.lean for the first front end: the pinned runtime with the verifiers 4, 5, 6 (L17e, L12g, L17f), the
   Keccak helper at 1 (f1600_170.hex) and the 4-way helper at 7 (test/f1600x4.hex or test/f1600x4_8024.hex), the
   canonical calldata of `verify(wire, digest, sig)`. Also the 4-way helper in the worlds of L15 (`runs4_world`). -/
import W4.Final
import L21e.World

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (X4Perm Runs4 codeOsaka codeBogota)
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host
open L21e (cdV FrontHelper)

/-! ### Code -/

/-- The runtime with the immutables K. -/
def codeK (K : Imms) (p : Nat) : Nat :=
  if 177 ≤ p ∧ p < 209 then L12g.immB K.v87 (p - 176)
  else if 476 ≤ p ∧ p < 508 then L12g.immB K.k4 (p - 475)
  else if 586 ≤ p ∧ p < 618 then L12g.immB K.v65 (p - 585)
  else if 696 ≤ p ∧ p < 728 then L12g.immB K.v44 (p - 695)
  else if 6918 ≤ p ∧ p < 6950 then L12g.immB K.v44 (p - 6917)
  else if 6975 ≤ p ∧ p < 7007 then L12g.immB K.v65 (p - 6974)
  else if 7035 ≤ p ∧ p < 7067 then L12g.immB K.v87 (p - 7034)
  else if 7104 ≤ p ∧ p < 7136 then L12g.immB K.h44 (p - 7103)
  else if 7161 ≤ p ∧ p < 7193 then L12g.immB K.h65 (p - 7160)
  else if 7221 ≤ p ∧ p < 7253 then L12g.immB K.h87 (p - 7220)
  else if 13021 ≤ p ∧ p < 13053 then L12g.immB K.k4 (p - 13020)
  else if 13244 ≤ p ∧ p < 13276 then L12g.immB K.k4 (p - 13243)
  else w4Byte p

theorem codeK_free (K : Imms) (p : Nat) (h : w4Free p = true) : codeK K p = w4Byte p := by
  simp only [w4Free, w4Imm, Bool.and_eq_true, decide_eq_true_eq, List.all_cons, List.all_nil, Bool.and_true] at h
  obtain ⟨-, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12⟩ := h
  unfold codeK
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
    if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

/-- The immutables of the witnesses: 4, 5, 6 for the verifiers, 1 for the Keccak helper, 7 for the 4-way helper. -/
def KW : Imms := ⟨4, 5, 6, 1, 1, 1, 7⟩

theorem w4Code_KW (E : Env3) (hc : E.toEnv.code = codeK KW) (hj : E.toEnv.jd = fun _ => true) : W4Code E KW where
  lt := by decide
  code := fun p h => by rw [hc]; exact codeK_free KW p h
  i695 := by rw [hc]; exact L21e.immWire (codeK KW) 695 _ (by decide) (by decide +kernel)
  i6917 := by rw [hc]; exact L21e.immWire (codeK KW) 6917 _ (by decide) (by decide +kernel)
  i585 := by rw [hc]; exact L21e.immWire (codeK KW) 585 _ (by decide) (by decide +kernel)
  i6974 := by rw [hc]; exact L21e.immWire (codeK KW) 6974 _ (by decide) (by decide +kernel)
  i176 := by rw [hc]; exact L21e.immWire (codeK KW) 176 _ (by decide) (by decide +kernel)
  i7034 := by rw [hc]; exact L21e.immWire (codeK KW) 7034 _ (by decide) (by decide +kernel)
  i7103 := by rw [hc]; exact L21e.immWire (codeK KW) 7103 _ (by decide) (by decide +kernel)
  i7160 := by rw [hc]; exact L21e.immWire (codeK KW) 7160 _ (by decide) (by decide +kernel)
  i7220 := by rw [hc]; exact L21e.immWire (codeK KW) 7220 _ (by decide) (by decide +kernel)
  i475 := by rw [hc]; exact L21e.immWire (codeK KW) 475 _ (by decide) (by decide +kernel)
  i13020 := by rw [hc]; exact L21e.immWire (codeK KW) 13020 _ (by decide) (by decide +kernel)
  i13243 := by rw [hc]; exact L21e.immWire (codeK KW) 13243 _ (by decide) (by decide +kernel)
  jd := fun _ _ => by rw [hj]

/-! ### Calls -/

/-- The accounts of the witness; c is the code of the 4-way helper. -/
noncomputable def callK (c : List UInt8) (a : Nat) (I : List Nat) : Option (List Nat) :=
  if a = 7 then L12g.ansOf (L12g.helpW c I) else L21e.callW a I

/-- The frame of the front end on `verify(wire, digest, sig)`, with KECCAK256 the constant 0. -/
noncomputable def world4 (c : List UInt8) (wire : Bytes) (digest : Digest) (sig : Bytes) : Env5 :=
  ⟨{ toEnv := ⟨codeK KW, fun _ => true, cdV wire digest sig, 0, callK c⟩,
     cdsize := 164 + ceil32 wire.length + ceil32 sig.length, self := 0 }, fun _ => 0⟩

theorem callK_eq (c : List UInt8) (wire : Bytes) (digest : Digest) (sig : Bytes) (a : Nat) (ha : a ≠ 7) (I : List Nat) :
    (world4 c wire digest sig).E.toEnv.call a I = (L21e.wenv wire digest sig).toEnv.call a I := by
  show (if a = 7 then _ else _) = _
  rw [if_neg ha]; rfl

theorem x4Helper_w (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (wire : Bytes) (digest : Digest) (sig : Bytes) :
    X4Helper (world4 c wire digest sig).E KW.k4 := by
  have R : Runs4 (world4 c wire digest sig).E 7 c :=
    ⟨fun I _ => ⟨L12g.helpW c I, ⟨fun _ => rfl, fun _ _ => rfl⟩, ⟨rfl, rfl⟩, fun B m bb hr => by
      show (if (7 : Nat) = 7 then L12g.ansOf (L12g.helpW c I) else L21e.callW 7 I) = _
      rw [if_pos rfl]; exact L12g.ansOf_ret _ B m bb hr⟩⟩
  rcases hc with rfl | rfl
  · exact Or.inr (Or.inl R)
  · exact Or.inr (Or.inr R)

/-- **All the world hypotheses of W4/Final.lean hold together**, for every wire key, digest and signature, with each
    of the two 4-way helpers. -/
theorem world4_hyps (c : List UInt8) (hc : c = codeOsaka ∨ c = codeBogota) (wire : Bytes) (digest : Digest) (sig : Bytes) :
    W4Code (world4 c wire digest sig).E KW ∧
    L17e.VerifierModel44S (world4 c wire digest sig).E KW.v44 1 0 2 3 L12f.img170 ∧
    L12g.VerifierModel65S (world4 c wire digest sig).E KW.v65 1 0 2 3 L12f.img170 ∧
    L17f.VerifierModel87S (world4 c wire digest sig).E KW.v87 1 0 2 3 L12f.img170 ∧
    FrontHelper (world4 c wire digest sig).E 1 L12f.img170 ∧
    X4Helper (world4 c wire digest sig).E KW.k4 ∧
    VerifyCall (world4 c wire digest sig).E wire digest sig ∧
    (∀ l, (world4 c wire digest sig).keccak l < 2^256) ∧
    (∀ i, (world4 c wire digest sig).E.toEnv.cd ((world4 c wire digest sig).E.cdsize + i) = 0) := by
  refine ⟨w4Code_KW _ rfl rfl, ?_, ?_, ?_, ?_, x4Helper_w c hc _ _ _, L21e.verifyCall_of _ _ _ _ rfl rfl rfl,
    fun _ => (by decide : (0:Nat) < 2^256), fun i => L21e.hz_of _ wire digest sig rfl rfl i⟩
  · exact L21e.vm44_congr (L21e.vm44_w wire digest sig) (callK_eq c wire digest sig 4 (by decide))
  · exact L21e.vm65_congr (L21e.vm65_w wire digest sig) (callK_eq c wire digest sig 5 (by decide))
  · exact L21e.vm87_congr (L21e.vm87_w wire digest sig) (callK_eq c wire digest sig 6 (by decide))
  · refine L21e.frontHelper_helpW _ 1 _ (fun I => ?_)
    rw [callK_eq c wire digest sig 1 (by decide)]
    show L21e.callW 1 I = _
    unfold L21e.callW
    rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_pos rfl]

/-! ### The 4-way helper in the worlds of L15 -/

/-- In a world whose account h holds the code c, the ideal calls with k + 1 frames left run c. -/
theorem runs4_world (E : Env3) (X : L15.Ext) (w : L15.World) (h k : Nat) (c : List UInt8) (hc : (w h).code = c)
    (hE : E.toEnv.call = L15.callI X w (k + 1)) : Runs4 E h c :=
  ⟨fun I _ => ⟨L15.frame X w (L15.callI X w k) h I 0,
    ⟨fun p => by show L15.codeFn (w h).code p = _; rw [hc]; rfl, fun _ hd => hd⟩, ⟨rfl, rfl⟩,
    fun B m bb hr => by rw [hE]; exact L12f.callI_of_reach4' X w k h I B m bb hr⟩⟩

theorem x4Helper_world (E : Env3) (X : L15.Ext) (w : L15.World) (h k : Nat)
    (hc : h = 0 ∨ (w h).code = codeOsaka ∨ (w h).code = codeBogota) (hE : E.toEnv.call = L15.callI X w (k + 1)) :
    X4Helper E h := by
  rcases hc with hc | hc | hc
  · exact Or.inl hc
  · exact Or.inr (Or.inl (runs4_world E X w h k _ hc hE))
  · exact Or.inr (Or.inr (runs4_world E X w h k _ hc hE))

end W4
