/- SPDX-License-Identifier: MIT
   L19b: the context entry of the generic ML-DSA-87 verifier, from |ctx| ≤ 255 to the end of `decode`'s
   forward calls, with the free pointer P = 226 + |ctx| + |m| symbolic.

   ZKNOX_dilithium87's `decode` has two clones after the hint call: a generic one (pc 2850 .. 3036, addresses
   P + constant) and one specialised to P = 258 (`PUSH2 0x0542 EQ` at 2816: pc 3117 .. 3279, constant addresses),
   which the context entry takes exactly when |ctx| + |m| = 32. Both are covered:
   * `to_hint4`: pc 0 → the answer of the hint call (pc 2804);
   * `zG_run` / `zK_run`: the chains of the seven forward calls in the two clones;
   * `frame_early4`: malformed hints or an out-of-range response ⇒ the frame returns the word 0. -/
import L19b.Entry87
import L17f.Chain
set_option autoImplicit false

namespace L19b.C87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12g L19b
open MLDSA.KS.Host (SigAt bytes_ext slice_getD ofNat_toNat getD_take' getD_drop' getD_range_map)
open MLDSA.KS.L17dH (idxOf87 cntOf87)
open MLDSA.KS.L5g (ZRange87)
open L17b (Frame87 VCode87)
open L17f (hintIn87 polyIn87 hintIn87_len polyIn87_len SubCalls87 fwd_hints_none87 fwd_hints_some87 fwd_dec_bad87
  fwd_dec_good87 first_bad)

attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword
  writeMem readMem grow

/-! ### The signature at a symbolic calldata offset -/

theorem hint_idx4 (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd sg sig) :
    idxOf87 (cdOfL (hintIn87 cd sg)) = indices .l87 sig := by
  rw [MLDSA.KS.H87.indices87]
  apply bytes_ext _ _ 75 (Hint.slice_length _ _ _) (by rw [List.length_take, List.length_drop, hl]; rfl)
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((hintIn87 cd sg).getD (32 + i) 0) = _
  unfold hintIn87
  rw [getD_range_map 115 _ (32 + i) (by omega), ofNat_toNat, getD_take' _ _ _ _ hi, getD_drop',
    show sg + 4512 + (32 + i) = sg + (4544 + i) by omega, hs _ (by rw [hl]; omega)]

theorem hint_cnt4 (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd sg sig) :
    cntOf87 (cdOfL (hintIn87 cd sg)) = counts .l87 sig := by
  rw [MLDSA.KS.H87.counts87]
  apply bytes_ext _ _ 8 (Hint.slice_length _ _ _) (by rw [List.length_drop, hl])
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((hintIn87 cd sg).getD (107 + i) 0) = _
  unfold hintIn87
  rw [getD_range_map 115 _ (107 + i) (by omega), ofNat_toNat, getD_drop',
    show sg + 4512 + (107 + i) = sg + (4619 + i) by omega, hs _ (by rw [hl]; omega)]

theorem poly_of4 (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd sg sig)
    (j : Nat) (hj : j < 7) : MLDSA.KS.Dec.PolyOf (cdOfL (polyIn87 cd sg j)) ((sig.drop 64).take 4480) j := by
  intro i hi
  show UInt8.ofNat ((polyIn87 cd sg j).getD (4 + i) 0) = _
  unfold polyIn87
  rw [getD_range_map 644 _ (4 + i) (by omega), ofNat_toNat, getD_take' _ _ _ _ (by omega),
    getD_drop', show sg + 60 + 640 * j + (4 + i) = sg + (64 + (640 * j + i)) by omega, hs _ (by rw [hl]; omega)]

theorem good_iff4 (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 4627) (hs : SigAt cd sg sig) :
    goodN .l87 (fields .l87 sig) = true ↔ ∀ j, j < 7 → ZRange87 (cdOfL (polyIn87 cd sg j)) := by
  have zr := fun j (hj : j < 7) => MLDSA.KS.L5g.zrange87_noble _ _ j (poly_of4 cd sg sig hl hs j hj)
  rw [MLDSA.KS.H87.fields87]
  unfold goodN
  rw [List.all_eq_true]
  constructor
  · intro h j hj
    apply (zr j hj).mpr
    intro k hk
    exact h (256 * j + k) (List.mem_range.mpr (by show 256 * j + k < 7 * 256; omega))
  · intro h i hi
    have hi' : i < 7 * 256 := List.mem_range.mp hi
    have := (zr (i / 256) (by omega)).mp (h _ (by omega)) (i % 256) (Nat.mod_lt _ (by decide))
    rw [show 256 * (i / 256) + i % 256 = i from Nat.div_add_mod i 256] at this
    exact this

theorem sigAt_vc (blob msg : List Nat) (sig : Bytes) (ctx : List Nat) :
    SigAt (cdOfL (verifyCtxInput blob msg (sig.map UInt8.toNat) ctx)) (dS blob msg) sig := by
  intro i hi
  have h := vc_sig blob msg sig ctx i hi
  exact UInt8.toNat_inj.mp h

/-! ### Memory -/

/-- The bytes `cd a`, …, `cd (a + n - 1)`. -/
def cdB (cd : Nat → UInt8) (a n : Nat) : List Nat := (List.range n).map fun i => (cd (a + i)).toNat

/-- The memory after the transcript setup of `verify` (free pointer P = 226 + cl + ml) and `decode`'s copy of the
    hint section of the signature (at sg) to P + 832. -/
def memT4 (cd : Nat → UInt8) (dC dM cl ml sg P : Nat) : Nat → Nat :=
  writeMem (mstore (mstore (writeMem (writeMem (mstore M0 224 (wshl 240 cl)) 226 (cdB cd dC cl)) (226 + cl)
    (cdB cd dM ml)) 128 (66 + (cl + ml))) 64 P) (P + 832) (hintIn87 cd sg)

/-- The stack of `decode` at the hint call's answer. -/
def stH (fw hp P sg : Nat) : List Nat :=
  [1, sg, fw, P + 1088, 0xd66, 0, fw, P + 1088, P + 832, 164, hp, P, sg, 576, 128, 0x67874cf]

set_option maxRecDepth 200000 in
/-- **From pc 0 to the answer of the hint call.** -/
theorem to_hint4 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (msg sig ctx : List Nat)
    (Fr : Frame87 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg sig ctx))
    (hB : B.length = 67680) (hm : msg.length < 2^32) (hc : ctx.length ≤ 255) (hsig : sig.length = 4627)
    (hsh : shape .l87 B = true) (out : List Nat)
    (hcall : F.toEnv.call fw (hintIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg)) = some out) :
    Run F ⟨0, [], fun _ => 0, 0⟩ []
      ⟨2804, stH fw hp (226 + ctx.length + msg.length) (dS (B.map UInt8.toNat) msg),
        writeMem (memT4 F.toEnv.cd (dC (B.map UInt8.toNat) msg sig) (dM (B.map UInt8.toNat)) ctx.length msg.length
          (dS (B.map UInt8.toNat) msg) (226 + ctx.length + msg.length)) (226 + ctx.length + msg.length + 832)
          (out.take 256), out.length⟩ out := by
  have r := to518 F hp hh fw mx B msg sig ctx Fr hB hm (by omega) hsig hsh [] (fun _ => 0) 0 []
  have kM : dS (B.map UInt8.toNat) msg < 2^64 := by
    have := (ceil32_le msg.length).2
    have c67 : ceil32 67680 = 67680 := by decide
    simp only [dS, offS, offM, List.length_map, hB, c67]; omega
  have e1 : wadd ctx.length msg.length = ctx.length + msg.length := wadd_of_lt _ _ (by omega)
  have e2 : wadd 128 (ctx.length + msg.length) = 128 + (ctx.length + msg.length) := wadd_of_lt _ _ (by omega)
  have e3 : wadd (128 + (ctx.length + msg.length)) 98 = 226 + ctx.length + msg.length := by
    rw [wadd_of_lt _ _ (by omega)]; omega
  have e4 : (226 + ctx.length + msg.length) % 2^256 = 226 + ctx.length + msg.length := Nat.mod_eq_of_lt (by omega)
  have e5 : wadd (226 + ctx.length + msg.length) 832 = 226 + ctx.length + msg.length + 832 := wadd_of_lt _ _ (by omega)
  have e6 : wadd (226 + ctx.length + msg.length) 0x440 = 226 + ctx.length + msg.length + 1088 :=
    wadd_of_lt _ _ (by omega)
  have e7 : wadd (dS (B.map UInt8.toNat) msg) 0x11a0 = dS (B.map UInt8.toNat) msg + 4512 := wadd_of_lt _ _ (by omega)
  have e8 : wadd (wadd 128 ctx.length) 98 = 226 + ctx.length := by
    rw [wadd_of_lt 128 _ (by omega), wadd_of_lt _ _ (by omega)]; omega
  have e9 : wadd 66 (ctx.length + msg.length) = 66 + (ctx.length + msg.length) := wadd_of_lt _ _ (by omega)
  have r2 := run_trans r (cHint F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ out [] _ 0 []
    (by rw [if_neg (by omega)]) ?hc)
  case hc =>
    rw [w64, e1, e2, e3, e4, e5, e7, e8, e9, show wadd 128 96 = 224 by decide +kernel,
      show wadd 128 98 = 226 by decide +kernel, rm_wm_same _ _ _ _ (by simp)]
    exact hcall
  rw [w64, e1, e2, e3, e4, e5, e6, e7, e8, e9, show wadd 128 96 = 224 by decide +kernel,
    show wadd 128 98 = 226 by decide +kernel] at r2
  exact r2

/-! ### The hint section rejected -/

theorem ret0 (M : Nat → Nat) : readMem (mstore M 0 0) 0 32 = wordBytes 0 := MLDSA.KS.Host.rm_mstore M 0 0

/-- **Invalid hints: the frame returns the word 0.** -/
theorem hint_bad4 (F : Env3) (hp hh fw mx : Nat) (hc' : List UInt8) (B : List UInt8) (msg sig ctx : List Nat)
    (Fr : Frame87 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg sig ctx)) (SC : SubCalls87 F hp fw mx hc')
    (hB : B.length = 67680) (hm : msg.length < 2^32) (hc : ctx.length ≤ 255) (hsig : sig.length = 4627)
    (hsh : shape .l87 B = true)
    (hn : hintsNoble .l87 (idxOf87 (cdOfL (hintIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg))))
      (cntOf87 (cdOfL (hintIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg)))) = none) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wordBytes 0)) := by
  have hcall := fwd_hints_none87 SC _ (hintIn87_len _ _) hn
  have r := to_hint4 F hp hh fw mx B msg sig ctx Fr hB hm hc hsig hsh _ hcall
  rw [← ret0 (writeMem (writeMem (memT4 F.toEnv.cd _ _ _ _ _ _) _ ((wordBytes 1).take 256)) 0
    (((wordBytes 1).drop 0).take 32))]
  exact run_end r (cHintBad F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _
    (by rw [wb1_len]; decide +kernel) (by rw [wb1_len]; decide +kernel) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide +kernel))

/-! ### The response polynomials -/

/-- The memory after the hint call (answer Bh) and the copy of c~ ‖ z ‖ h (4544 bytes) to P + 22680. -/
def memZ4 (cd : Nat → UInt8) (dC dM cl ml sg P : Nat) (Bh : List Nat) : Nat → Nat :=
  writeMem (writeMem (memT4 cd dC dM cl ml sg P) (P + 832) (Bh.take 256)) (P + 22680) (cdB cd sg 4544)

/-- The seven response-polynomial inputs sit at P + 22740 + 640 j. -/
def ZRead4 (cd : Nat → UInt8) (P sg : Nat) (M : Nat → Nat) : Prop :=
  ∀ j, j < 7 → readMem M (P + 22740 + 640 * j) 644 = polyIn87 cd sg j

theorem memZ4_read (cd : Nat → UInt8) (dC dM cl ml sg P : Nat) (Bh : List Nat) :
    ZRead4 cd P sg (memZ4 cd dC dM cl ml sg P Bh) := by
  intro j hj
  unfold memZ4
  rw [rm_wm_in _ _ _ _ _ (by omega) (by simp [cdB]; omega)]
  apply List.ext_getElem
  · simp [cdB, polyIn87]; omega
  · intro i h1 h2
    simp only [cdB, polyIn87, List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
    congr 2
    omega

theorem zread4_keep (cd : Nat → UInt8) (P sg : Nat) (M : Nat → Nat) (h : ZRead4 cd P sg M) (a : Nat)
    (ha : a + 3080 ≤ P + 22680) (L : List Nat) : ZRead4 cd P sg (writeMem M a (L.take 3080)) := by
  intro j hj
  rw [rm_wm_out _ _ _ _ _ (Or.inr (by have := List.length_take_le 3080 L; omega))]
  exact h j hj

/-- The memory after the hint call (answer B) and the first k forward answers (at P + 1088 + 3080 j). -/
def memK4 (cd : Nat → UInt8) (dC dM cl ml sg P : Nat) (B : List Nat) (Z : Nat → List Nat) : Nat → (Nat → Nat)
  | 0 => memZ4 cd dC dM cl ml sg P B
  | k + 1 => writeMem (memK4 cd dC dM cl ml sg P B Z k) (P + 1088 + 3080 * k) ((Z k).take 3080)

theorem memK4_read (cd : Nat → UInt8) (dC dM cl ml sg P : Nat) (B : List Nat) (Z : Nat → List Nat) :
    ∀ k, k ≤ 7 → ZRead4 cd P sg (memK4 cd dC dM cl ml sg P B Z k)
  | 0, _ => memZ4_read cd dC dM cl ml sg P B
  | k + 1, h => zread4_keep cd P sg _ (memK4_read cd dC dM cl ml sg P B Z k (by omega)) _ (by omega) _

/-! #### The generic clone (P ≠ 258) -/

/-- The pc after the answer of forward call j in the generic clone. -/
def pcG (j : Nat) : Nat := [2850, 2879, 2910, 2941, 2972, 3003, 3036].getD j 0

def stZ4 (fw hp P sg : Nat) : List Nat :=
  [1, fw, P + 1088, 0xd66, 0, fw, P + 1088, P + 832, 164, hp, P, sg, 576, 128, 0x67874cf]

def stZ74 (fw hp P sg : Nat) : List Nat :=
  [1, P + 1088, 0xd66, 0, fw, P + 1088, P + 832, 164, hp, P, sg, 576, 128, 0x67874cf]

def stG (fw hp P sg j : Nat) : List Nat := if j = 6 then stZ74 fw hp P sg else stZ4 fw hp P sg

theorem hint_to_zG (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (dC dM cl ml sg P : Nat)
    (hP : P < 2^64) (hP2 : P ≠ 258) (Bh Z : List Nat) (hB : Bh.length = 256)
    (hc : F.toEnv.call fw (polyIn87 F.toEnv.cd sg 0) = some Z) :
    Run F ⟨2804, stH fw hp P sg, writeMem (memT4 F.toEnv.cd dC dM cl ml sg P) (P + 832) (Bh.take 256), Bh.length⟩ Bh
      ⟨pcG 0, stG fw hp P sg 0, writeMem (memK4 F.toEnv.cd dC dM cl ml sg P Bh (fun _ => []) 0) (P + 1088 + 3080 * 0)
        (Z.take 3080), Z.length⟩ Z := by
  have e1 : wadd (P + 1088) 0x5458 = P + 22680 := by rw [wadd_of_lt _ _ (by omega)]
  have e2 : wadd (P + 1088) 0x5494 = P + 22740 + 640 * 0 := by rw [wadd_of_lt _ _ (by omega)]
  have r := cZ1 F hp hh fw mx C sg fw (P + 1088) fw (P + 1088) (P + 832) 164 hp P sg 128 0x67874cf Z []
    (writeMem (memT4 F.toEnv.cd dC dM cl ml sg P) (P + 832) (Bh.take 256)) Bh.length Bh
    (by rw [hB]; decide +kernel) (by rw [if_neg (by omega)]) ?_
  · rw [e1] at r; exact r
  · rw [e1, e2]
    have := memZ4_read F.toEnv.cd dC dM cl ml sg P Bh 0 (by decide)
    unfold memZ4 cdB at this
    rw [this]; exact hc

theorem z_stepG (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (P sg : Nat) (hP : P < 2^64)
    (M : Nat → Nat) (hM : ZRead4 F.toEnv.cd P sg M) (Z Z' : List Nat) (hZ : Z.length = 3080) (j : Nat)
    (hj : 1 ≤ j ∧ j < 7) (hc : F.toEnv.call fw (polyIn87 F.toEnv.cd sg j) = some Z') :
    Run F ⟨pcG (j - 1), stZ4 fw hp P sg, M, Z.length⟩ Z
      ⟨pcG j, stG fw hp P sg j, writeMem M (P + 1088 + 3080 * j) (Z'.take 3080), Z'.length⟩ Z' := by
  obtain ⟨h1, h2⟩ := hj
  have hr : (wxor (wmul Z.length 1) 0xc08) = 0 := by rw [hZ]; decide +kernel
  have hR := hM j (by omega)
  match j, h1, h2 with
  | 1, _, _ =>
    have r := cZ2 F hp hh fw mx C fw (P + 1088) fw (P + 1088) (P + 832) 164 hp P sg 128 0x67874cf Z' [] M Z.length Z hr
      (by rw [show wadd (P + 1088) 0x5714 = P + 22740 + 640 * 1 by rw [wadd_of_lt _ _ (by omega)], hR]; exact hc)
    rw [wadd_of_lt _ 0xc08 (by omega)] at r
    exact r
  | 2, _, _ =>
    have r := cZ3 F hp hh fw mx C fw (P + 1088) fw (P + 1088) (P + 832) 164 hp P sg 128 0x67874cf Z' [] M Z.length Z hr
      (by rw [show wadd (P + 1088) 0x5994 = P + 22740 + 640 * 2 by rw [wadd_of_lt _ _ (by omega)], hR]; exact hc)
    rw [wadd_of_lt _ 0x1810 (by omega)] at r
    exact r
  | 3, _, _ =>
    have r := cZ4 F hp hh fw mx C fw (P + 1088) fw (P + 1088) (P + 832) 164 hp P sg 128 0x67874cf Z' [] M Z.length Z hr
      (by rw [show wadd (P + 1088) 0x5c14 = P + 22740 + 640 * 3 by rw [wadd_of_lt _ _ (by omega)], hR]; exact hc)
    rw [wadd_of_lt _ 0x2418 (by omega)] at r
    exact r
  | 4, _, _ =>
    have r := cZ5 F hp hh fw mx C fw (P + 1088) fw (P + 1088) (P + 832) 164 hp P sg 128 0x67874cf Z' [] M Z.length Z hr
      (by rw [show wadd (P + 1088) 0x5e94 = P + 22740 + 640 * 4 by rw [wadd_of_lt _ _ (by omega)], hR]; exact hc)
    rw [wadd_of_lt _ 0x3020 (by omega)] at r
    exact r
  | 5, _, _ =>
    have r := cZ6 F hp hh fw mx C fw (P + 1088) fw (P + 1088) (P + 832) 164 hp P sg 128 0x67874cf Z' [] M Z.length Z hr
      (by rw [show wadd (P + 1088) 0x6114 = P + 22740 + 640 * 5 by rw [wadd_of_lt _ _ (by omega)], hR]; exact hc)
    rw [wadd_of_lt _ 0x3c28 (by omega)] at r
    exact r
  | 6, _, _ =>
    have r := cZ7 F hp hh fw mx C fw (P + 1088) fw (P + 1088) (P + 832) 164 hp P sg 128 0x67874cf Z' [] M Z.length Z hr
      (by rw [show wadd (P + 1088) 0x6394 = P + 22740 + 640 * 6 by rw [wadd_of_lt _ _ (by omega)], hR]; exact hc)
    rw [wadd_of_lt _ 0x4830 (by omega)] at r
    exact r

/-- The reject word of forward call j ends the frame with the word 0 (generic clone). -/
theorem z_badG (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (P sg : Nat) (M : Nat → Nat) (j : Nat)
    (hj : j < 7) :
    RunEnd F ⟨pcG j, stG fw hp P sg j, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret (wordBytes 0)) := by
  rw [← ret0 (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  have a1 : (wxor (wmul (wordBytes 1).length 1) 0xc08) ≠ 0 := by rw [wb1_len]; decide +kernel
  have a2 : (if 32 = (wmul (wordBytes 1).length 1) then 1 else 0) ≠ 0 := by rw [wb1_len]; decide +kernel
  have a4 : 0 + 32 ≤ (wordBytes 1).length := by rw [wb1_len]; decide
  match j, hj with
  | 0, _ => exact cZBad1 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 1, _ => exact cZBad2 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 2, _ => exact cZBad3 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 3, _ => exact cZBad4 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 4, _ => exact cZBad5 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 5, _ => exact cZBad6 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 6, _ => exact cZBad7 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4

/-- **The chain of forward calls (generic clone)**: from the hint call's answer to the answer W of call k, the
    calls 0 .. k-1 answering Z j (3080 bytes). -/
theorem zG_run (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (dC dM cl ml sg P : Nat)
    (hP : P < 2^64) (hP2 : P ≠ 258) (Bh : List Nat) (hBh : Bh.length = 256) (Z : Nat → List Nat) : ∀ k, k < 7 →
    (∀ j, j < k → F.toEnv.call fw (polyIn87 F.toEnv.cd sg j) = some (Z j) ∧ (Z j).length = 3080) →
    ∀ W, F.toEnv.call fw (polyIn87 F.toEnv.cd sg k) = some W →
    Run F ⟨2804, stH fw hp P sg, writeMem (memT4 F.toEnv.cd dC dM cl ml sg P) (P + 832) (Bh.take 256), Bh.length⟩ Bh
      ⟨pcG k, stG fw hp P sg k, writeMem (memK4 F.toEnv.cd dC dM cl ml sg P Bh Z k) (P + 1088 + 3080 * k) (W.take 3080),
        W.length⟩ W
  | 0, _, _, W, hW => hint_to_zG F hp hh fw mx C dC dM cl ml sg P hP hP2 Bh W hBh hW
  | k + 1, hk, hZ, W, hW => by
    have r := zG_run F hp hh fw mx C dC dM cl ml sg P hP hP2 Bh hBh Z k (by omega) (fun j hj => hZ j (by omega))
      (Z k) (hZ k (by omega)).1
    have e : stG fw hp P sg k = stZ4 fw hp P sg := by unfold stG; rw [if_neg (by omega)]
    rw [e] at r
    have s := z_stepG F hp hh fw mx C P sg hP (memK4 F.toEnv.cd dC dM cl ml sg P Bh Z (k + 1))
      (memK4_read _ _ _ _ _ _ _ _ _ _ (by omega)) (Z k) W (hZ k (by omega)).2 (k + 1) ⟨by omega, hk⟩ hW
    rw [Nat.add_sub_cancel] at s
    exact run_trans r s

/-! #### The clone specialised to P = 258 (|ctx| + |m| = 32) -/

def stK (fw hp sg : Nat) : List Nat := [1, fw, 0xd66, 0, fw, 1346, 1090, 164, hp, 258, sg, 576, 128, 0x67874cf]

def stK7 (fw hp sg : Nat) : List Nat := [1, 0xd66, 0, fw, 1346, 1090, 164, hp, 258, sg, 576, 128, 0x67874cf]

def stKj (fw hp sg j : Nat) : List Nat := if j = 6 then stK7 fw hp sg else stK fw hp sg

theorem hint_to_zK (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (dC dM cl ml sg : Nat)
    (Bh Z : List Nat) (hB : Bh.length = 256) (hc : F.toEnv.call fw (polyIn87 F.toEnv.cd sg 0) = some Z) :
    Run F ⟨2804, stH fw hp 258 sg, writeMem (memT4 F.toEnv.cd dC dM cl ml sg 258) (258 + 832) (Bh.take 256), Bh.length⟩ Bh
      ⟨3117 + 27 * 0, stKj fw hp sg 0, writeMem (memK4 F.toEnv.cd dC dM cl ml sg 258 Bh (fun _ => []) 0)
        (258 + 1088 + 3080 * 0) (Z.take 3080), Z.length⟩ Z := by
  have r := cKZ1 F hp hh fw mx C sg fw 1346 fw 1346 1090 164 hp 258 sg 128 0x67874cf Z []
    (writeMem (memT4 F.toEnv.cd dC dM cl ml sg 258) (258 + 832) (Bh.take 256)) Bh.length Bh
    (by rw [hB]; decide +kernel) (by decide) ?_
  · exact r
  · have := memZ4_read F.toEnv.cd dC dM cl ml sg 258 Bh 0 (by decide)
    unfold memZ4 cdB at this
    exact this ▸ hc

theorem z_stepK (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (sg : Nat)
    (M : Nat → Nat) (hM : ZRead4 F.toEnv.cd 258 sg M) (Z Z' : List Nat) (hZ : Z.length = 3080) (j : Nat)
    (hj : 1 ≤ j ∧ j < 7) (hc : F.toEnv.call fw (polyIn87 F.toEnv.cd sg j) = some Z') :
    Run F ⟨3117 + 27 * (j - 1), stK fw hp sg, M, Z.length⟩ Z
      ⟨3117 + 27 * j, stKj fw hp sg j, writeMem M (258 + 1088 + 3080 * j) (Z'.take 3080), Z'.length⟩ Z' := by
  obtain ⟨h1, h2⟩ := hj
  have hr : (wxor (wmul Z.length 1) 0xc08) = 0 := by rw [hZ]; decide +kernel
  have hR := hM j (by omega)
  match j, h1, h2 with
  | 1, _, _ =>
    exact cKZ2 F hp hh fw mx C fw fw 1346 1090 164 hp 258 sg 128 0x67874cf Z' [] M _ _ hr
      (by rw [show (0x5c56 : Nat) = 258 + 22740 + 640 * 1 by decide, hR]; exact hc)
  | 2, _, _ =>
    exact cKZ3 F hp hh fw mx C fw fw 1346 1090 164 hp 258 sg 128 0x67874cf Z' [] M _ _ hr
      (by rw [show (0x5ed6 : Nat) = 258 + 22740 + 640 * 2 by decide, hR]; exact hc)
  | 3, _, _ =>
    exact cKZ4 F hp hh fw mx C fw fw 1346 1090 164 hp 258 sg 128 0x67874cf Z' [] M _ _ hr
      (by rw [show (0x6156 : Nat) = 258 + 22740 + 640 * 3 by decide, hR]; exact hc)
  | 4, _, _ =>
    exact cKZ5 F hp hh fw mx C fw fw 1346 1090 164 hp 258 sg 128 0x67874cf Z' [] M _ _ hr
      (by rw [show (0x63d6 : Nat) = 258 + 22740 + 640 * 4 by decide, hR]; exact hc)
  | 5, _, _ =>
    exact cKZ6 F hp hh fw mx C fw fw 1346 1090 164 hp 258 sg 128 0x67874cf Z' [] M _ _ hr
      (by rw [show (0x6656 : Nat) = 258 + 22740 + 640 * 5 by decide, hR]; exact hc)
  | 6, _, _ =>
    exact cKZ7 F hp hh fw mx C fw fw 1346 1090 164 hp 258 sg 128 0x67874cf Z' [] M _ _ hr
      (by rw [show (0x68d6 : Nat) = 258 + 22740 + 640 * 6 by decide, hR]; exact hc)

theorem z_badK (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (sg : Nat) (M : Nat → Nat) (j : Nat)
    (hj : j < 7) :
    RunEnd F ⟨3117 + 27 * j, stKj fw hp sg j, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret (wordBytes 0)) := by
  rw [← ret0 (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  have a1 : (wxor (wmul (wordBytes 1).length 1) 0xc08) ≠ 0 := by rw [wb1_len]; decide +kernel
  have a2 : (if 32 = (wmul (wordBytes 1).length 1) then 1 else 0) ≠ 0 := by rw [wb1_len]; decide +kernel
  have a4 : 0 + 32 ≤ (wordBytes 1).length := by rw [wb1_len]; decide
  match j, hj with
  | 0, _ => exact cKZBad1 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 1, _ => exact cKZBad2 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 2, _ => exact cKZBad3 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 3, _ => exact cKZBad4 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 4, _ => exact cKZBad5 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 5, _ => exact cKZBad6 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4
  | 6, _ => exact cKZBad7 F hp hh fw mx C _ _ _ _ _ _ _ _ _ [] M _ _ a1 a2 (MLDSA.KS.Host.marker _) a4

theorem zK_run (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (dC dM cl ml sg : Nat)
    (Bh : List Nat) (hBh : Bh.length = 256) (Z : Nat → List Nat) : ∀ k, k < 7 →
    (∀ j, j < k → F.toEnv.call fw (polyIn87 F.toEnv.cd sg j) = some (Z j) ∧ (Z j).length = 3080) →
    ∀ W, F.toEnv.call fw (polyIn87 F.toEnv.cd sg k) = some W →
    Run F ⟨2804, stH fw hp 258 sg, writeMem (memT4 F.toEnv.cd dC dM cl ml sg 258) (258 + 832) (Bh.take 256), Bh.length⟩ Bh
      ⟨3117 + 27 * k, stKj fw hp sg k, writeMem (memK4 F.toEnv.cd dC dM cl ml sg 258 Bh Z k) (258 + 1088 + 3080 * k)
        (W.take 3080), W.length⟩ W
  | 0, _, _, W, hW => hint_to_zK F hp hh fw mx C dC dM cl ml sg Bh W hBh hW
  | k + 1, hk, hZ, W, hW => by
    have r := zK_run F hp hh fw mx C dC dM cl ml sg Bh hBh Z k (by omega) (fun j hj => hZ j (by omega))
      (Z k) (hZ k (by omega)).1
    have e : stKj fw hp sg k = stK fw hp sg := by unfold stKj; rw [if_neg (by omega)]
    rw [e] at r
    have s := z_stepK F hp hh fw mx C sg (memK4 F.toEnv.cd dC dM cl ml sg 258 Bh Z (k + 1))
      (memK4_read _ _ _ _ _ _ _ _ _ _ (by omega)) (Z k) W (hZ k (by omega)).2 (k + 1) ⟨by omega, hk⟩ hW
    rw [Nat.add_sub_cancel] at s
    exact run_trans r s

/-! ### The frame on early rejections -/

/-- **The frame on malformed hints or an out-of-range response returns the word 0** (both clones). -/
theorem frame_early4 (F : Env3) (hp hh fw mx : Nat) (hc' : List UInt8) (B : List UInt8) (msg : List Nat) (sig : Bytes)
    (ctx : List Nat) (Fr : Frame87 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg (sig.map UInt8.toNat) ctx))
    (SC : SubCalls87 F hp fw mx hc')
    (hB : B.length = 67680) (hm : msg.length < 2^32) (hc : ctx.length ≤ 255) (hs : sig.length = 4627)
    (hsh : shape .l87 B = true)
    (hbad : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = none ∨ goodN .l87 (fields .l87 sig) = false) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wordBytes 0)) := by
  have hsl : (sig.map UInt8.toNat).length = 4627 := by rw [List.length_map, hs]
  have SA : SigAt F.toEnv.cd (dS (B.map UInt8.toNat) msg) sig := by rw [Fr.cd]; exact sigAt_vc _ msg sig ctx
  have C := Fr.code
  have hP : 226 + ctx.length + msg.length < 2^64 := by omega
  rw [← hint_idx4 _ _ sig hs SA, ← hint_cnt4 _ _ sig hs SA] at hbad
  cases hn : hintsNoble .l87 (idxOf87 (cdOfL (hintIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg))))
      (cntOf87 (cdOfL (hintIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg)))) with
  | none => exact hint_bad4 F hp hh fw mx hc' B msg _ ctx Fr SC hB hm hc hsl hsh hn
  | some hR =>
    have hg : ¬ ∀ j, j < 7 → ZRange87 (cdOfL (polyIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg) j)) := by
      rw [← good_iff4 _ _ sig hs SA]
      rcases hbad with h | h
      · rw [hn] at h; exact absurd h (by simp)
      · rw [h]; decide
    obtain ⟨Bh, hcB, hBl, -⟩ := fwd_hints_some87 SC _ (hintIn87_len _ _) hR hn
    have r0 := to_hint4 F hp hh fw mx B msg _ ctx Fr hB hm hc hsl hsh Bh hcB
    have hex : ∃ j, j < 7 ∧ ¬ ZRange87 (cdOfL (polyIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg) j)) := by
      apply Classical.byContradiction
      intro hne
      exact hg (fun j hj => Classical.byContradiction fun h => hne ⟨j, hj, h⟩)
    obtain ⟨k, hk1, hk2, hlow⟩ := first_bad
      (fun j => ZRange87 (cdOfL (polyIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg) j))) 7 hex
    have hZ : ∀ j, ∃ Z : List Nat, j < k →
        F.toEnv.call fw (polyIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg) j) = some Z ∧ Z.length = 3080 := by
      intro j
      by_cases h : j < k
      · obtain ⟨Z, h1, h2⟩ := fwd_dec_good87 SC _ (polyIn87_len _ _ _) (hlow j h)
        exact ⟨Z, fun _ => ⟨h1, h2.1⟩⟩
      · exact ⟨[], fun h' => absurd h' h⟩
    obtain ⟨Z, hZ⟩ : ∃ Z : Nat → List Nat, ∀ j, j < k →
        F.toEnv.call fw (polyIn87 F.toEnv.cd (dS (B.map UInt8.toNat) msg) j) = some (Z j) ∧ (Z j).length = 3080 :=
      ⟨fun j => Classical.choose (hZ j), fun j => Classical.choose_spec (hZ j)⟩
    have hW := fwd_dec_bad87 SC _ (polyIn87_len _ _ _) hk2
    by_cases h258 : 226 + ctx.length + msg.length = 258
    · rw [h258] at r0
      have r1 := zK_run F hp hh fw mx C (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat))
        ctx.length msg.length (dS (B.map UInt8.toNat) msg) Bh hBl Z k hk1 hZ _ hW
      exact run_end (run_trans r0 r1) (z_badK F hp hh fw mx C _ _ k hk1)
    · have r1 := zG_run F hp hh fw mx C (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat))
        ctx.length msg.length (dS (B.map UInt8.toNat) msg) _ hP h258 Bh hBl Z k hk1 hZ _ hW
      exact run_end (run_trans r0 r1) (z_badG F hp hh fw mx C _ _ _ k hk1)

end L19b.C87
