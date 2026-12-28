/- SPDX-License-Identifier: MIT
   L21e: **one frame of the wire front end in which every world hypothesis holds together.**

   `wworld wire digest sig : Env5` is a frame of the front end `ZKNOX_mldsa_wire`:
   * code: the pinned runtime `wireByte` with the nine immutables written by the constructor: verifiers 4, 5, 6
     (ML-DSA-44/65/87) and, for every level, the helper 1 (the constructor reads `verifierL.f1600Helper()`; the three
     generic verifiers of the witness share the helper at 1);
   * calldata: the canonical ABI encoding of `verify(wire, digest, sig)` (`cdV`), of size
     164 + ceil32 |wire| + ceil32 |sig|, callvalue 0;
   * calls: to 4, 5, 6 the witness worlds of the generic verifiers (L17e `callS44`, L12g `callS`, L17f `callS87`:
     their frames run the pinned runtimes, whose own calls run the kernels and the helper image); to 1 a frame
     running the helper image `f1600_170.hex` (`L12g.helpW`);
   * keccak: the constant 0 (below 2^256; the model leaves KECCAK256 abstract).

   Proved here, for every `wire digest sig`: `WireCode … 4 5 6 1 1 1` (`wireCode_w`), `VerifyCall` (`verifyCall_w`),
   the calldata zero past its end (`hz_w`), `VerifierModel44S/65S/87S` at 4/5/6 with helper image `img170`
   (`vm44_w`, `vm65_w`, `vm87_w`), and `FrontHelper` at 1 with `img170` (`frontHelper_w`). -/
import L21e.Helper
import L17e.Final
import L17f.Witness
import L12j.Final
import L17g.Final
import L6d.Witness

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L21e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire

/-! ### Calldata -/

/-- The selector of `verify(bytes,bytes32,bytes)`. -/
def selB : List Nat := [0x02, 0x4a, 0xd3, 0x18]

/-- Byte i of the calldata of `verify(wire, digest, sig)` (canonical ABI; 0 past the end). -/
def cdV (wire : Bytes) (digest : Digest) (sig : Bytes) (i : Nat) : UInt8 :=
  if i < 4 then UInt8.ofNat (selB.getD i 0)
  else if i < 36 then UInt8.ofNat ((wbytes 96).getD (i - 4) 0)
  else if i < 68 then digest.val.getD (i - 36) 0
  else if i < 100 then UInt8.ofNat ((wbytes (128 + ceil32 wire.length)).getD (i - 68) 0)
  else if i < 132 then UInt8.ofNat ((wbytes wire.length).getD (i - 100) 0)
  else if i < 132 + ceil32 wire.length then wire.getD (i - 132) 0
  else if i < 164 + ceil32 wire.length then UInt8.ofNat ((wbytes sig.length).getD (i - 132 - ceil32 wire.length) 0)
  else sig.getD (i - 164 - ceil32 wire.length) 0

/-! ### Code -/

/-- The runtime of the front end with verifiers `v44 v65 v87` and helpers `h44 h65 h87` in the nine immutables. -/
def wcodeP (v44 v65 v87 h44 h65 h87 : Nat) (p : Nat) : Nat :=
  if 165 ≤ p ∧ p < 197 then L12g.immB v87 (p - 164)
  else if 457 ≤ p ∧ p < 489 then L12g.immB v65 (p - 456)
  else if 567 ≤ p ∧ p < 599 then L12g.immB v44 (p - 566)
  else if 4660 ≤ p ∧ p < 4692 then L12g.immB v44 (p - 4659)
  else if 4717 ≤ p ∧ p < 4749 then L12g.immB v65 (p - 4716)
  else if 4777 ≤ p ∧ p < 4809 then L12g.immB v87 (p - 4776)
  else if 4846 ≤ p ∧ p < 4878 then L12g.immB h44 (p - 4845)
  else if 4903 ≤ p ∧ p < 4935 then L12g.immB h65 (p - 4902)
  else if 4963 ≤ p ∧ p < 4995 then L12g.immB h87 (p - 4962)
  else wireByte p

/-- The runtime of the front end with verifiers 4, 5, 6 and helpers 1, 1, 1. -/
def wcode : Nat → Nat := wcodeP 4 5 6 1 1 1

/-! ### Calls -/

/-- The accounts of the witness: the three generic verifiers at 4, 5, 6 and the helper image at 1. -/
noncomputable def callW (a : Nat) (I : List Nat) : Option (List Nat) :=
  if a = 4 then L17e.callS44 L12f.img170 I
  else if a = 5 then L12g.callS L12f.img170 I
  else if a = 6 then L17f.callS87 L12f.img170 I
  else if a = 1 then L12g.ansOf (L12g.helpW L12f.img170 I) else none

/-- The frame of the front end on `verify(wire, digest, sig)`. -/
noncomputable def wenv (wire : Bytes) (digest : Digest) (sig : Bytes) : Env3 :=
  { toEnv := ⟨wcode, fun _ => true, cdV wire digest sig, 0, callW⟩,
    cdsize := 164 + ceil32 wire.length + ceil32 sig.length, self := 0 }

/-- The frame with the hash function of the EVM (here the constant 0). -/
noncomputable def wworld (wire : Bytes) (digest : Digest) (sig : Bytes) : Env5 :=
  ⟨wenv wire digest sig, fun _ => 0⟩

/-! ### `WireCode` -/

theorem immWire (c : Nat → Nat) (pc v : Nat) (hl : ((assemble [Op.push 32 v]).map UInt8.toNat).length = 33)
    (h : (List.range 33).all (fun i => c (pc + i) == ((assemble [Op.push 32 v]).map UInt8.toNat).getD i 0) = true) :
    CodeAt c pc ((assemble [Op.push 32 v]).map UInt8.toNat) := by
  intro i hi
  have := List.all_eq_true.mp h i (List.mem_range.mpr (by omega))
  simpa using this

theorem wcodeP_free (v44 v65 v87 h44 h65 h87 p : Nat) (h : wireFree p = true) :
    wcodeP v44 v65 v87 h44 h65 h87 p = wireByte p := by
  simp only [wireFree, wireImm, Bool.and_eq_true, decide_eq_true_eq, List.all_cons, List.all_nil, Bool.and_true]
    at h
  obtain ⟨-, h1, h2, h3, h4, h5, h6, h7, h8, h9⟩ := h
  unfold wcodeP
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
    if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

theorem wireCode_w (wire : Bytes) (digest : Digest) (sig : Bytes) : WireCode (wenv wire digest sig) 4 5 6 1 1 1 where
  v44Lt := by decide
  v65Lt := by decide
  v87Lt := by decide
  h44Lt := by decide
  h65Lt := by decide
  h87Lt := by decide
  code := fun p h => wcodeP_free 4 5 6 1 1 1 p h
  i566 := immWire wcode 566 4 (by decide) (by decide +kernel)
  i4659 := immWire wcode 4659 4 (by decide) (by decide +kernel)
  i456 := immWire wcode 456 5 (by decide) (by decide +kernel)
  i4716 := immWire wcode 4716 5 (by decide) (by decide +kernel)
  i164 := immWire wcode 164 6 (by decide) (by decide +kernel)
  i4776 := immWire wcode 4776 6 (by decide) (by decide +kernel)
  i4845 := immWire wcode 4845 1 (by decide) (by decide +kernel)
  i4902 := immWire wcode 4902 1 (by decide) (by decide +kernel)
  i4962 := immWire wcode 4962 1 (by decide) (by decide +kernel)
  jd := fun _ _ => rfl

/-! ### `VerifyCall` -/

theorem le_ceil32 (n : Nat) : n ≤ ceil32 n := by unfold ceil32; omega

theorem getD_none_of_le (l : Bytes) (i : Nat) (h : l.length ≤ i) : l.getD i 0 = 0 := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none h]
  rfl

theorem verifyCall_w (wire : Bytes) (digest : Digest) (sig : Bytes) :
    VerifyCall (wenv wire digest sig) wire digest sig := by
  have hc := le_ceil32 wire.length
  refine ⟨fun i hi => ?_, fun i hi => ?_, fun i hi => ?_, fun i hi => ?_, fun i hi => ?_, fun i hi => ?_,
    fun i hi => ?_, fun i hi => ?_, rfl, rfl⟩
  · show (cdV wire digest sig i).toNat = _
    unfold cdV
    rw [if_pos hi]
    match i, hi with
    | 0, _ => rfl
    | 1, _ => rfl
    | 2, _ => rfl
    | 3, _ => rfl
  · show (cdV wire digest sig (4 + i)).toNat = _
    unfold cdV
    rw [if_neg (by omega), if_pos (by omega), show 4 + i - 4 = i by omega]
    exact L6d.ofNat_lt _ (L6d.wbytes_getD_lt _ _)
  · show cdV wire digest sig (36 + i) = _
    unfold cdV
    rw [if_neg (by omega), if_neg (by omega), if_pos (by omega), show 36 + i - 36 = i by omega]
  · show (cdV wire digest sig (68 + i)).toNat = _
    unfold cdV
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega), show 68 + i - 68 = i by omega]
    exact L6d.ofNat_lt _ (L6d.wbytes_getD_lt _ _)
  · show (cdV wire digest sig (100 + i)).toNat = _
    unfold cdV
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega),
      show 100 + i - 100 = i by omega]
    exact L6d.ofNat_lt _ (L6d.wbytes_getD_lt _ _)
  · show cdV wire digest sig (132 + i) = _
    unfold cdV
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_pos (by omega), show 132 + i - 132 = i by omega]
  · show (cdV wire digest sig (132 + ceil32 wire.length + i)).toNat = _
    unfold cdV
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_pos (by omega), show 132 + ceil32 wire.length + i - 132 - ceil32 wire.length = i by omega]
    exact L6d.ofNat_lt _ (L6d.wbytes_getD_lt _ _)
  · show cdV wire digest sig (164 + ceil32 wire.length + i) = _
    unfold cdV
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_neg (by omega), if_neg (by omega), show 164 + ceil32 wire.length + i - 164 - ceil32 wire.length = i by omega]

/-- The calldata reads 0 past its end. -/
theorem hz_w (wire : Bytes) (digest : Digest) (sig : Bytes) (i : Nat) :
    (wenv wire digest sig).toEnv.cd ((wenv wire digest sig).cdsize + i) = 0 := by
  have hc := le_ceil32 wire.length
  have hs := le_ceil32 sig.length
  show cdV wire digest sig (164 + ceil32 wire.length + ceil32 sig.length + i) = 0
  unfold cdV
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
    if_neg (by omega), if_neg (by omega)]
  exact getD_none_of_le _ _ (by omega)

/-! ### The verifiers and the helper -/

theorem vm44_congr {E E' : Env3} {v hp hh fw mx : Nat} {hc : List UInt8} (M : L17e.VerifierModel44S E v hp hh fw mx hc)
    (h : ∀ I, E'.toEnv.call v I = E.toEnv.call v I) : L17e.VerifierModel44S E' v hp hh fw mx hc :=
  ⟨fun I hI => by
    obtain ⟨F, Fr, S, hF⟩ := M.frame I hI
    exact ⟨F, Fr, S, fun r m bb hr hre => (h I).trans (hF r m bb hr hre)⟩⟩

theorem vm65_congr {E E' : Env3} {v hp hh fw mx : Nat} {hc : List UInt8} (M : L12g.VerifierModel65S E v hp hh fw mx hc)
    (h : ∀ I, E'.toEnv.call v I = E.toEnv.call v I) : L12g.VerifierModel65S E' v hp hh fw mx hc :=
  ⟨fun I hI => by
    obtain ⟨F, Fr, S, hF⟩ := M.frame I hI
    exact ⟨F, Fr, S, fun r m bb hr hre => (h I).trans (hF r m bb hr hre)⟩⟩

theorem vm87_congr {E E' : Env3} {v hp hh fw mx : Nat} {hc : List UInt8} (M : L17f.VerifierModel87S E v hp hh fw mx hc)
    (h : ∀ I, E'.toEnv.call v I = E.toEnv.call v I) : L17f.VerifierModel87S E' v hp hh fw mx hc :=
  ⟨fun I hI => by
    obtain ⟨F, Fr, S, hF⟩ := M.frame I hI
    exact ⟨F, Fr, S, fun r m bb hr hre => (h I).trans (hF r m bb hr hre)⟩⟩

theorem vm44_w (wire : Bytes) (digest : Digest) (sig : Bytes) :
    L17e.VerifierModel44S (wenv wire digest sig) 4 1 0 2 3 L12f.img170 :=
  vm44_congr (L17e.verifierModel44S_nonvacuous L12f.img170 4) (fun I => by
    show callW 4 I = (if (4 : Nat) = 4 then L17e.callS44 L12f.img170 I else none)
    unfold callW
    rw [if_pos rfl, if_pos rfl])

theorem vm65_w (wire : Bytes) (digest : Digest) (sig : Bytes) :
    L12g.VerifierModel65S (wenv wire digest sig) 5 1 0 2 3 L12f.img170 :=
  vm65_congr (L12g.verifierModel65S_nonvacuous L12f.img170 5) (fun I => by
    show callW 5 I = (if (5 : Nat) = 5 then L12g.callS L12f.img170 I else none)
    unfold callW
    rw [if_pos rfl, if_neg (by decide), if_pos rfl])

theorem vm87_w (wire : Bytes) (digest : Digest) (sig : Bytes) :
    L17f.VerifierModel87S (wenv wire digest sig) 6 1 0 2 3 L12f.img170 :=
  vm87_congr (L17f.verifierModel87S_nonvacuous L12f.img170 6) (fun I => by
    show callW 6 I = (if (6 : Nat) = 6 then L17f.callS87 L12f.img170 I else none)
    unfold callW
    rw [if_pos rfl, if_neg (by decide), if_neg (by decide), if_pos rfl])

theorem frontHelper_w (wire : Bytes) (digest : Digest) (sig : Bytes) :
    FrontHelper (wenv wire digest sig) 1 L12f.img170 :=
  frontHelper_helpW _ 1 _ (fun I => by
    show callW 1 I = _
    unfold callW
    rw [if_neg (by decide), if_neg (by decide), if_neg (by decide), if_pos rfl])

theorem hk256_w (wire : Bytes) (digest : Digest) (sig : Bytes) : ∀ l, (wworld wire digest sig).keccak l < 2^256 :=
  fun _ => by show (0 : Nat) < 2^256; decide

/-- **All the world hypotheses of the wire headlines hold together** in the frame `wworld wire digest sig`, for every
    wire key, digest and signature. -/
theorem world_hyps (wire : Bytes) (digest : Digest) (sig : Bytes) :
    WireCode (wworld wire digest sig).E 4 5 6 1 1 1 ∧
    L17e.VerifierModel44S (wworld wire digest sig).E 4 1 0 2 3 L12f.img170 ∧
    L12g.VerifierModel65S (wworld wire digest sig).E 5 1 0 2 3 L12f.img170 ∧
    L17f.VerifierModel87S (wworld wire digest sig).E 6 1 0 2 3 L12f.img170 ∧
    FrontHelper (wworld wire digest sig).E 1 L12f.img170 ∧
    VerifyCall (wworld wire digest sig).E wire digest sig ∧
    (∀ l, (wworld wire digest sig).keccak l < 2^256) ∧
    (∀ i, i < 800 → (wworld wire digest sig).E.toEnv.cd ((wworld wire digest sig).E.cdsize + i) = 0) :=
  ⟨wireCode_w wire digest sig, vm44_w wire digest sig, vm65_w wire digest sig, vm87_w wire digest sig,
    frontHelper_w wire digest sig, verifyCall_w wire digest sig, hk256_w wire digest sig,
    fun i _ => hz_w wire digest sig i⟩

/-! ### Frames for the deployment witnesses (L19c's witness worlds: verifier at 1, helper at 5) -/

/-- The runtime of the front end with verifier 1 and helper 5 at every level. -/
def wcodeD : Nat → Nat := wcodeP 1 1 1 5 5 5

theorem wireCode_codeD (E : Env3) (hc : E.toEnv.code = wcodeD) (hj : E.toEnv.jd = fun _ => true) :
    WireCode E 1 1 1 5 5 5 where
  v44Lt := by decide
  v65Lt := by decide
  v87Lt := by decide
  h44Lt := by decide
  h65Lt := by decide
  h87Lt := by decide
  code := fun p h => by rw [hc]; exact wcodeP_free 1 1 1 5 5 5 p h
  i566 := by rw [hc]; exact immWire wcodeD 566 1 (by decide) (by decide +kernel)
  i4659 := by rw [hc]; exact immWire wcodeD 4659 1 (by decide) (by decide +kernel)
  i456 := by rw [hc]; exact immWire wcodeD 456 1 (by decide) (by decide +kernel)
  i4716 := by rw [hc]; exact immWire wcodeD 4716 1 (by decide) (by decide +kernel)
  i164 := by rw [hc]; exact immWire wcodeD 164 1 (by decide) (by decide +kernel)
  i4776 := by rw [hc]; exact immWire wcodeD 4776 1 (by decide) (by decide +kernel)
  i4845 := by rw [hc]; exact immWire wcodeD 4845 5 (by decide) (by decide +kernel)
  i4902 := by rw [hc]; exact immWire wcodeD 4902 5 (by decide) (by decide +kernel)
  i4962 := by rw [hc]; exact immWire wcodeD 4962 5 (by decide) (by decide +kernel)
  jd := fun _ _ => by rw [hj]

/-- `VerifyCall` depends only on the calldata, its size and the call value. -/
theorem verifyCall_congr {E E' : Env3} {wire : Bytes} {digest : Digest} {sig : Bytes} (V : VerifyCall E wire digest sig)
    (h1 : E'.toEnv.cd = E.toEnv.cd) (h2 : E'.cdsize = E.cdsize) (h3 : E'.callvalue = E.callvalue) :
    VerifyCall E' wire digest sig :=
  ⟨fun i hi => by rw [h1]; exact V.sel i hi, fun i hi => by rw [h1]; exact V.off i hi,
    fun i hi => by rw [h1]; exact V.dig i hi, fun i hi => by rw [h1]; exact V.soff i hi,
    fun i hi => by rw [h1]; exact V.len i hi, fun i hi => by rw [h1]; exact V.body i hi,
    fun i hi => by rw [h1]; exact V.slen i hi, fun i hi => by rw [h1]; exact V.sbody i hi,
    by rw [h2]; exact V.size, by rw [h3]; exact V.value⟩

/-- The front end's frame in a world of L15: code `wcodeD`, calldata `verify(wire, digest, sig)`, the ideal calls of
    the world with k frames left. -/
noncomputable def wenvD (Xw : L15.Ext) (w : L15.World) (k : Nat) (wire : Bytes) (digest : Digest) (sig : Bytes) : Env3 :=
  { toEnv := ⟨wcodeD, fun _ => true, cdV wire digest sig, 0, L15.callI Xw w k⟩,
    cdsize := 164 + ceil32 wire.length + ceil32 sig.length, self := 0 }

/-- The frame with the world's keccak as KECCAK256. -/
noncomputable def wworldD (Xw : L15.Ext) (w : L15.World) (k : Nat) (wire : Bytes) (digest : Digest) (sig : Bytes) : Env5 :=
  ⟨wenvD Xw w k wire digest sig, Xw.kec⟩

theorem wireCode_d (Xw : L15.Ext) (w : L15.World) (k : Nat) (wire : Bytes) (digest : Digest) (sig : Bytes) :
    WireCode (wenvD Xw w k wire digest sig) 1 1 1 5 5 5 := wireCode_codeD _ rfl rfl

/-- `VerifyCall` for every frame with the calldata `cdV`, its size and no value. -/
theorem verifyCall_of (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (h1 : E.toEnv.cd = cdV wire digest sig)
    (h2 : E.cdsize = 164 + ceil32 wire.length + ceil32 sig.length) (h3 : E.callvalue = 0) :
    VerifyCall E wire digest sig :=
  verifyCall_congr (verifyCall_w wire digest sig) (h1.trans (show cdV wire digest sig = (wenv wire digest sig).toEnv.cd from rfl))
    (h2.trans (show 164 + ceil32 wire.length + ceil32 sig.length = (wenv wire digest sig).cdsize from rfl))
    (h3.trans (show (0 : Nat) = (wenv wire digest sig).callvalue from rfl))

theorem hz_of (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (h1 : E.toEnv.cd = cdV wire digest sig)
    (h2 : E.cdsize = 164 + ceil32 wire.length + ceil32 sig.length) (i : Nat) : E.toEnv.cd (E.cdsize + i) = 0 := by
  rw [h1, h2]
  exact hz_w wire digest sig i

theorem verifyCall_d (Xw : L15.Ext) (w : L15.World) (k : Nat) (wire : Bytes) (digest : Digest) (sig : Bytes) :
    VerifyCall (wenvD Xw w k wire digest sig) wire digest sig :=
  verifyCall_of _ wire digest sig rfl rfl rfl

theorem hz_d (Xw : L15.Ext) (w : L15.World) (k : Nat) (wire : Bytes) (digest : Digest) (sig : Bytes) (i : Nat) :
    (wenvD Xw w k wire digest sig).toEnv.cd ((wenvD Xw w k wire digest sig).cdsize + i) = 0 :=
  hz_of _ wire digest sig rfl rfl i

end L21e
