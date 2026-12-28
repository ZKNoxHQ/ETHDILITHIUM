/- SPDX-License-Identifier: MIT
   L19b: the context entry of the generic ML-DSA-65 verifier, from |ctx| ≤ 255 to the end of `decode`.

   The transcript tr-scratch ‖ 0 ‖ |ctx| ‖ ctx ‖ m sits at 160 (its length word at 128) and the free pointer is
   P = 226 + |ctx| + |m|; every address of the shared routine `_verifyTranscript` is P + constant (L12g's
   addresses are the case P = 258 of the digest entry). Here, with P symbolic:
   * `to_hint4`: pc 0 → the answer of the hint call (pc 2063);
   * `hint_bad4`, `z_bad4_*`: the kernel's rejection word makes the frame return the word 0 (false);
   * `z_step4_*`, `z_dec4`: the five forward calls and the helper call on c~ (pc 2417);
   * `frame_early4`: malformed hints or an out-of-range response ⇒ the frame returns the word 0. -/
import L19b.Entry65
set_option autoImplicit false

namespace L19b.C65
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12g L12d L19b
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Host (SigAt bytes_ext slice_getD ofNat_toNat getD_take' getD_drop' getD_range_map indices65 counts65
  fields65)

attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword
  writeMem readMem grow

/-! ### The signature at a symbolic calldata offset -/

theorem hint_idx4 (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd sg sig) :
    idxOf (cdOfL (hintIn cd sg)) = indices .l65 sig := by
  rw [indices65]
  apply bytes_ext _ _ 55 (Hint.slice_length _ _ _) (by rw [List.length_take, List.length_drop, hl]; rfl)
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((hintIn cd sg).getD (32 + i) 0) = _
  unfold hintIn
  rw [getD_range_map 93 _ (32 + i) (by omega), ofNat_toNat, getD_take' _ _ _ _ hi, getD_drop',
    show sg + 3216 + (32 + i) = sg + (3248 + i) by omega, hs _ (by rw [hl]; omega)]

theorem hint_cnt4 (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd sg sig) :
    cntOf (cdOfL (hintIn cd sg)) = counts .l65 sig := by
  rw [counts65]
  apply bytes_ext _ _ 6 (Hint.slice_length _ _ _) (by rw [List.length_drop, hl])
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((hintIn cd sg).getD (87 + i) 0) = _
  unfold hintIn
  rw [getD_range_map 93 _ (87 + i) (by omega), ofNat_toNat, getD_drop',
    show sg + 3216 + (87 + i) = sg + (3303 + i) by omega, hs _ (by rw [hl]; omega)]

theorem poly_of4 (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd sg sig)
    (j : Nat) (hj : j < 5) : MLDSA.KS.Dec.PolyOf (cdOfL (polyIn cd sg j)) ((sig.drop 48).take 3200) j := by
  intro i hi
  show UInt8.ofNat ((polyIn cd sg j).getD (4 + i) 0) = _
  unfold polyIn
  rw [getD_range_map 644 _ (4 + i) (by omega), ofNat_toNat, getD_take' _ _ _ _ (by omega),
    getD_drop', show sg + 44 + 640 * j + (4 + i) = sg + (48 + (640 * j + i)) by omega, hs _ (by rw [hl]; omega)]

theorem good_iff4 (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd sg sig) :
    goodN .l65 (fields .l65 sig) = true ↔ ∀ j, j < 5 → MLDSA.KS.Dec.ZRange (cdOfL (polyIn cd sg j)) := by
  have zr := fun j (hj : j < 5) => MLDSA.KS.Dec.zrange_noble _ _ j (poly_of4 cd sg sig hl hs j hj)
  rw [fields65]
  unfold goodN
  rw [List.all_eq_true]
  constructor
  · intro h j hj
    apply (zr j hj).mpr
    intro k hk
    exact h (256 * j + k) (List.mem_range.mpr (by show 256 * j + k < 5 * 256; omega))
  · intro h i hi
    have hi' : i < 5 * 256 := List.mem_range.mp hi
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
    hint section of the signature (at sg) to P + 640. -/
def memT4 (cd : Nat → UInt8) (dC dM cl ml sg : Nat) : Nat → Nat :=
  writeMem (mstore (mstore (writeMem (writeMem (mstore M0 224 (wshl 240 cl)) 226 (cdB cd dC cl)) (226 + cl)
    (cdB cd dM ml)) 128 (66 + (cl + ml))) 64 (226 + cl + ml)) (226 + cl + ml + 640) (hintIn cd sg)

/-- The stack of `decode` at the hint call's answer (P = the free pointer, sg = the signature's offset). -/
def stH (fw hp P sg : Nat) : List Nat :=
  [1, sg, fw, P + 832, 0x955, 0, fw, P + 832, P + 640, 164, hp, P, sg, 573, 128, 0x67874cf]

/-- **From pc 0 to the answer of the hint call.** -/
theorem to_hint4 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (msg sig ctx : List Nat)
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg sig ctx))
    (hB : B.length = 38112) (hm : msg.length < 2^32) (hc : ctx.length ≤ 255) (hsig : sig.length = 3309)
    (hsh : shape .l65 B = true) (out : List Nat)
    (hcall : F.toEnv.call fw (hintIn F.toEnv.cd (dS (B.map UInt8.toNat) msg)) = some out) :
    Run F ⟨0, [], fun _ => 0, 0⟩ []
      ⟨2063, stH fw hp (226 + ctx.length + msg.length) (dS (B.map UInt8.toNat) msg),
        writeMem (memT4 F.toEnv.cd (dC (B.map UInt8.toNat) msg sig) (dM (B.map UInt8.toNat)) ctx.length msg.length
          (dS (B.map UInt8.toNat) msg)) (226 + ctx.length + msg.length + 640) (out.take 192), out.length⟩ out := by
  have r := to515 F hp hh fw mx B msg sig ctx Fr hB hm (by omega) hsig hsh [] (fun _ => 0) 0 []
  have kM : dS (B.map UInt8.toNat) msg < 2^64 := by
    have := (ceil32_le msg.length).2
    have c38 : ceil32 38112 = 38112 := by decide
    simp only [dS, offS, offM, List.length_map, hB, c38]; omega
  have e1 : wadd ctx.length msg.length = ctx.length + msg.length := wadd_of_lt _ _ (by omega)
  have e2 : wadd 128 (ctx.length + msg.length) = 128 + (ctx.length + msg.length) := wadd_of_lt _ _ (by omega)
  have e3 : wadd (128 + (ctx.length + msg.length)) 98 = 226 + ctx.length + msg.length := by
    rw [wadd_of_lt _ _ (by omega)]; omega
  have e4 : (226 + ctx.length + msg.length) % 2^256 = 226 + ctx.length + msg.length := Nat.mod_eq_of_lt (by omega)
  have e5 : wadd (226 + ctx.length + msg.length) 640 = 226 + ctx.length + msg.length + 640 := wadd_of_lt _ _ (by omega)
  have e6 : wadd (226 + ctx.length + msg.length) 832 = 226 + ctx.length + msg.length + 832 := wadd_of_lt _ _ (by omega)
  have e7 : wadd (dS (B.map UInt8.toNat) msg) 0xc90 = dS (B.map UInt8.toNat) msg + 3216 := wadd_of_lt _ _ (by omega)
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
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg sig ctx)) (SC : SubCalls65 F hp fw mx hc')
    (hB : B.length = 38112) (hm : msg.length < 2^32) (hc : ctx.length ≤ 255) (hsig : sig.length = 3309)
    (hsh : shape .l65 B = true)
    (hn : hintsNoble .l65 (idxOf (cdOfL (hintIn F.toEnv.cd (dS (B.map UInt8.toNat) msg))))
      (cntOf (cdOfL (hintIn F.toEnv.cd (dS (B.map UInt8.toNat) msg)))) = none) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wordBytes 0)) := by
  have hcall := fwd_hints_none SC _ (hintIn_len _ _) hn
  have r := to_hint4 F hp hh fw mx B msg sig ctx Fr hB hm hc hsig hsh _ hcall
  rw [← ret0 (writeMem (writeMem (memT4 F.toEnv.cd _ _ _ _ _) _ ((wordBytes 1).take 192)) 0
    (((wordBytes 1).drop 0).take 32))]
  exact run_end r (cHintBad F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _
    (by rw [wb1_len]; decide +kernel) (by rw [wb1_len]; decide +kernel) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide +kernel))

/-! ### The response polynomials -/

/-- The memory after the hint call (answer Bh) and the copy of c~ ‖ z (3248 bytes) to P + 16264. -/
def memZ4 (cd : Nat → UInt8) (dC dM cl ml sg : Nat) (Bh : List Nat) : Nat → Nat :=
  writeMem (writeMem (memT4 cd dC dM cl ml sg) (226 + cl + ml + 640) (Bh.take 192)) (226 + cl + ml + 16264)
    (cdB cd sg 3248)

/-- The five response-polynomial inputs sit at P + 16308 + 640 j. -/
def ZRead4 (cd : Nat → UInt8) (P sg : Nat) (M : Nat → Nat) : Prop :=
  ∀ j, j < 5 → readMem M (P + 16308 + 640 * j) 644 = polyIn cd sg j

theorem memZ4_read (cd : Nat → UInt8) (dC dM cl ml sg : Nat) (Bh : List Nat) :
    ZRead4 cd (226 + cl + ml) sg (memZ4 cd dC dM cl ml sg Bh) := by
  intro j hj
  unfold memZ4
  rw [rm_wm_in _ _ _ _ _ (by omega) (by simp [cdB]; omega)]
  apply List.ext_getElem
  · simp [cdB, polyIn]; omega
  · intro i h1 h2
    simp only [cdB, polyIn, List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
    congr 2
    omega

theorem zread4_keep (cd : Nat → UInt8) (P sg : Nat) (M : Nat → Nat) (h : ZRead4 cd P sg M) (a : Nat)
    (ha : a + 3080 ≤ P + 16264) (L : List Nat) : ZRead4 cd P sg (writeMem M a (L.take 3080)) := by
  intro j hj
  rw [rm_wm_out _ _ _ _ _ (Or.inr (by have := List.length_take_le 3080 L; omega))]
  exact h j hj

/-- The stack of `decode` between the forward calls. -/
def stZ4 (fw hp P sg : Nat) : List Nat :=
  [1, fw, P + 832, 0x955, 0, fw, P + 832, P + 640, 164, hp, P, sg, 573, 128, 0x67874cf]

def stZ54 (fw hp P sg : Nat) : List Nat :=
  [1, P + 832, 0x955, 0, fw, P + 832, P + 640, 164, hp, P, sg, 573, 128, 0x67874cf]

theorem hint_to_z14 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (cd : Nat → UInt8)
    (hcd : F.toEnv.cd = cd) (dC dM cl ml sg : Nat) (hP : 226 + cl + ml < 2^64) (Bh Z : List Nat) (hB : Bh.length = 192)
    (hc : F.toEnv.call fw (polyIn cd sg 0) = some Z) :
    Run F ⟨2063, stH fw hp (226 + cl + ml) sg, writeMem (memT4 cd dC dM cl ml sg) (226 + cl + ml + 640) (Bh.take 192),
        Bh.length⟩ Bh
      ⟨2099, stZ4 fw hp (226 + cl + ml) sg, writeMem (memZ4 cd dC dM cl ml sg Bh) (226 + cl + ml + 832) (Z.take 3080),
        Z.length⟩ Z := by
  subst hcd
  have e1 : wadd (226 + cl + ml + 832) 0x3c48 = 226 + cl + ml + 16264 := by rw [wadd_of_lt _ _ (by omega)]
  have e2 : wadd (226 + cl + ml + 832) 0x3c74 = 226 + cl + ml + 16308 + 640 * 0 := by rw [wadd_of_lt _ _ (by omega)]
  have r := cZ1 F hp hh fw mx C sg fw (226 + cl + ml + 832) fw (226 + cl + ml + 832) (226 + cl + ml + 640) 164 hp
    (226 + cl + ml) sg 128 0x67874cf Z [] (writeMem (memT4 F.toEnv.cd dC dM cl ml sg) (226 + cl + ml + 640) (Bh.take 192))
    Bh.length Bh (by rw [hB]; decide +kernel) ?_
  · rw [e1] at r; exact r
  · rw [e1, e2]
    have := memZ4_read F.toEnv.cd dC dM cl ml sg Bh 0 (by decide)
    unfold memZ4 cdB at this
    rw [this]; exact hc

theorem z_step4_1 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (P sg : Nat) (hP : P < 2^64)
    (M : Nat → Nat) (hM : ZRead4 F.toEnv.cd P sg M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn F.toEnv.cd sg 1) = some Z') :
    Run F ⟨2099, stZ4 fw hp P sg, M, Z.length⟩ Z
      ⟨2128, stZ4 fw hp P sg, writeMem M (P + 832 + 3080 * 1) (Z'.take 3080), Z'.length⟩ Z' := by
  have e : wadd (P + 832) 0x3ef4 = P + 16308 + 640 * 1 := by rw [wadd_of_lt _ _ (by omega)]
  have r := cZ2 F hp hh fw mx C fw (P + 832) fw (P + 832) (P + 640) 164 hp P sg 128 0x67874cf Z' [] M Z.length Z
    (by rw [hZ]; decide +kernel) (by rw [e, hM 1 (by decide)]; exact hc)
  rw [wadd_of_lt _ 0xc08 (by omega)] at r
  exact r

theorem z_step4_2 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (P sg : Nat) (hP : P < 2^64)
    (M : Nat → Nat) (hM : ZRead4 F.toEnv.cd P sg M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn F.toEnv.cd sg 2) = some Z') :
    Run F ⟨2128, stZ4 fw hp P sg, M, Z.length⟩ Z
      ⟨2159, stZ4 fw hp P sg, writeMem M (P + 832 + 3080 * 2) (Z'.take 3080), Z'.length⟩ Z' := by
  have e : wadd (P + 832) 0x4174 = P + 16308 + 640 * 2 := by rw [wadd_of_lt _ _ (by omega)]
  have r := cZ3 F hp hh fw mx C fw (P + 832) fw (P + 832) (P + 640) 164 hp P sg 128 0x67874cf Z' [] M Z.length Z
    (by rw [hZ]; decide +kernel) (by rw [e, hM 2 (by decide)]; exact hc)
  rw [wadd_of_lt _ 0x1810 (by omega)] at r
  exact r

theorem z_step4_3 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (P sg : Nat) (hP : P < 2^64)
    (M : Nat → Nat) (hM : ZRead4 F.toEnv.cd P sg M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn F.toEnv.cd sg 3) = some Z') :
    Run F ⟨2159, stZ4 fw hp P sg, M, Z.length⟩ Z
      ⟨2190, stZ4 fw hp P sg, writeMem M (P + 832 + 3080 * 3) (Z'.take 3080), Z'.length⟩ Z' := by
  have e : wadd (P + 832) 0x43f4 = P + 16308 + 640 * 3 := by rw [wadd_of_lt _ _ (by omega)]
  have r := cZ4 F hp hh fw mx C fw (P + 832) fw (P + 832) (P + 640) 164 hp P sg 128 0x67874cf Z' [] M Z.length Z
    (by rw [hZ]; decide +kernel) (by rw [e, hM 3 (by decide)]; exact hc)
  rw [wadd_of_lt _ 0x2418 (by omega)] at r
  exact r

theorem z_step54 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (P sg : Nat) (hP : P < 2^64)
    (M : Nat → Nat) (hM : ZRead4 F.toEnv.cd P sg M)
    (Z Z' : List Nat) (hZ : Z.length = 3080) (hc : F.toEnv.call fw (polyIn F.toEnv.cd sg 4) = some Z') :
    Run F ⟨2190, stZ4 fw hp P sg, M, Z.length⟩ Z
      ⟨2223, stZ54 fw hp P sg, writeMem M (P + 832 + 3080 * 4) (Z'.take 3080), Z'.length⟩ Z' := by
  have e : wadd (P + 832) 0x4674 = P + 16308 + 640 * 4 := by rw [wadd_of_lt _ _ (by omega)]
  have r := cZ5 F hp hh fw mx C fw (P + 832) fw (P + 832) (P + 640) 164 hp P sg 128 0x67874cf Z' [] M Z.length Z
    (by rw [hZ]; decide +kernel) (by rw [e, hM 4 (by decide)]; exact hc)
  rw [wadd_of_lt _ 0x3020 (by omega)] at r
  exact r

/-- The reject word of the forward kernel ends the frame with the word 0. -/
theorem z_bad4 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (P sg : Nat) (M : Nat → Nat) (pc : Nat)
    (hpc : pc = 2099 ∨ pc = 2128 ∨ pc = 2159 ∨ pc = 2190) :
    RunEnd F ⟨pc, stZ4 fw hp P sg, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret (wordBytes 0)) := by
  rw [← ret0 (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  rcases hpc with rfl | rfl | rfl | rfl
  · exact cZBad1 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
      (by rw [wb1_len]; decide +kernel) (by rw [wb1_len]; decide +kernel) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide +kernel)
  · exact cZBad2 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
      (by rw [wb1_len]; decide +kernel) (by rw [wb1_len]; decide +kernel) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide +kernel)
  · exact cZBad3 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
      (by rw [wb1_len]; decide +kernel) (by rw [wb1_len]; decide +kernel) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide +kernel)
  · exact cZBad4 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ _ [] M _ _
      (by rw [wb1_len]; decide +kernel) (by rw [wb1_len]; decide +kernel) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide +kernel)

theorem z_bad54 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (P sg : Nat) (M : Nat → Nat) :
    RunEnd F ⟨2223, stZ54 fw hp P sg, M, (wordBytes 1).length⟩ (wordBytes 1) (.ret (wordBytes 0)) := by
  rw [← ret0 (writeMem M 0 (((wordBytes 1).drop 0).take 32))]
  exact cZBad5 F hp hh fw mx C _ _ _ _ _ _ _ _ _ _ [] M _ _
    (by rw [wb1_len]; decide +kernel) (by rw [wb1_len]; decide +kernel) (MLDSA.KS.Host.marker _) (by rw [wb1_len]; decide +kernel)

/-! ### The frame on early rejections -/

/-- **The frame on malformed hints or an out-of-range response returns the word 0.** -/
theorem frame_early4 (F : Env3) (hp hh fw mx : Nat) (hc' : List UInt8) (B : List UInt8) (msg : List Nat) (sig : Bytes)
    (ctx : List Nat) (Fr : Frame65 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg (sig.map UInt8.toNat) ctx))
    (SC : SubCalls65 F hp fw mx hc') (FS : FwdSpec65)
    (hB : B.length = 38112) (hm : msg.length < 2^32) (hc : ctx.length ≤ 255) (hs : sig.length = 3309)
    (hsh : shape .l65 B = true)
    (hbad : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = none ∨ goodN .l65 (fields .l65 sig) = false) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wordBytes 0)) := by
  have hsl : (sig.map UInt8.toNat).length = 3309 := by rw [List.length_map, hs]
  have SA : SigAt F.toEnv.cd (dS (B.map UInt8.toNat) msg) sig := by rw [Fr.cd]; exact sigAt_vc _ msg sig ctx
  have C := Fr.code
  have hP : 226 + ctx.length + msg.length < 2^64 := by omega
  rw [← hint_idx4 _ _ sig hs SA, ← hint_cnt4 _ _ sig hs SA] at hbad
  cases hn : hintsNoble .l65 (idxOf (cdOfL (hintIn F.toEnv.cd (dS (B.map UInt8.toNat) msg)))) (cntOf (cdOfL (hintIn F.toEnv.cd (dS (B.map UInt8.toNat) msg)))) with
  | none => exact hint_bad4 F hp hh fw mx hc' B msg _ ctx Fr SC hB hm hc hsl hsh hn
  | some hR =>
    have hg : ¬ ∀ j, j < 5 → MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd (dS (B.map UInt8.toNat) msg) j)) := by
      rw [← good_iff4 _ _ sig hs SA]
      rcases hbad with h | h
      · rw [hn] at h; exact absurd h (by simp)
      · rw [h]; decide
    obtain ⟨Bh, hcB, hBl, -⟩ := fwd_hints_some SC _ (hintIn_len _ _) hR hn
    have r0 := to_hint4 F hp hh fw mx B msg _ ctx Fr hB hm hc hsl hsh Bh hcB
    have pl : ∀ j, (polyIn F.toEnv.cd (dS (B.map UInt8.toNat) msg) j).length = 644 := fun j => by simp [polyIn]
    have zread := memZ4_read F.toEnv.cd (dC (B.map UInt8.toNat) msg (sig.map UInt8.toNat))
      (dM (B.map UInt8.toNat)) ctx.length msg.length (dS (B.map UInt8.toNat) msg) Bh
    rcases (Classical.em (MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd (dS (B.map UInt8.toNat) msg) 0)))).symm with g0 | g0
    · have r1 := run_trans r0 (hint_to_z14 F hp hh fw mx C _ rfl _ _ _ _ _ hP Bh _ hBl (fwd_dec_bad SC _ (pl 0) g0))
      exact run_end r1 (z_bad4 F hp hh fw mx C _ _ _ 2099 (.inl rfl))
    obtain ⟨Z0, hc0, hZ0, -⟩ := fwd_dec_good SC FS _ (pl 0) g0
    have r1 := run_trans r0 (hint_to_z14 F hp hh fw mx C _ rfl _ _ _ _ _ hP Bh _ hBl hc0)
    have zr1 := zread4_keep _ _ _ _ zread (226 + ctx.length + msg.length + 832) (by omega) Z0
    rcases (Classical.em (MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd (dS (B.map UInt8.toNat) msg) 1)))).symm with g1 | g1
    · have r2 := run_trans r1 (z_step4_1 F hp hh fw mx C _ _ hP _ zr1 Z0 _ hZ0
        (fwd_dec_bad SC _ (pl 1) g1))
      exact run_end r2 (z_bad4 F hp hh fw mx C _ _ _ 2128 (.inr (.inl rfl)))
    obtain ⟨Z1, hc1, hZ1, -⟩ := fwd_dec_good SC FS _ (pl 1) g1
    have r2 := run_trans r1 (z_step4_1 F hp hh fw mx C _ _ hP _ zr1 Z0 _ hZ0 hc1)
    have zr2 := zread4_keep _ _ _ _ zr1 (226 + ctx.length + msg.length + 832 + 3080 * 1) (by omega) Z1
    rcases (Classical.em (MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd (dS (B.map UInt8.toNat) msg) 2)))).symm with g2 | g2
    · have r3 := run_trans r2 (z_step4_2 F hp hh fw mx C _ _ hP _ zr2 Z1 _ hZ1
        (fwd_dec_bad SC _ (pl 2) g2))
      exact run_end r3 (z_bad4 F hp hh fw mx C _ _ _ 2159 (.inr (.inr (.inl rfl))))
    obtain ⟨Z2, hc2, hZ2, -⟩ := fwd_dec_good SC FS _ (pl 2) g2
    have r3 := run_trans r2 (z_step4_2 F hp hh fw mx C _ _ hP _ zr2 Z1 _ hZ1 hc2)
    have zr3 := zread4_keep _ _ _ _ zr2 (226 + ctx.length + msg.length + 832 + 3080 * 2) (by omega) Z2
    rcases (Classical.em (MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd (dS (B.map UInt8.toNat) msg) 3)))).symm with g3 | g3
    · have r4 := run_trans r3 (z_step4_3 F hp hh fw mx C _ _ hP _ zr3 Z2 _ hZ2
        (fwd_dec_bad SC _ (pl 3) g3))
      exact run_end r4 (z_bad4 F hp hh fw mx C _ _ _ 2190 (.inr (.inr (.inr rfl))))
    obtain ⟨Z3, hc3, hZ3, -⟩ := fwd_dec_good SC FS _ (pl 3) g3
    have r4 := run_trans r3 (z_step4_3 F hp hh fw mx C _ _ hP _ zr3 Z2 _ hZ2 hc3)
    have zr4 := zread4_keep _ _ _ _ zr3 (226 + ctx.length + msg.length + 832 + 3080 * 3) (by omega) Z3
    rcases (Classical.em (MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd (dS (B.map UInt8.toNat) msg) 4)))).symm with g4 | g4
    · have r5 := run_trans r4 (z_step54 F hp hh fw mx C _ _ hP _ zr4 Z3 _ hZ3 (fwd_dec_bad SC _ (pl 4) g4))
      exact run_end r5 (z_bad54 F hp hh fw mx C _ _ _)
    exfalso
    apply hg
    intro j hj
    rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 by omega) with e | e | e | e | e <;> subst e <;> assumption

end L19b.C65
