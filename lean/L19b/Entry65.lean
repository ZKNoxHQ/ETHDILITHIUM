/- SPDX-License-Identifier: MIT
   L19b: the context entry `verify(bytes pk, bytes m, bytes signature, bytes ctx)` of the generic ML-DSA-65
   verifier ZKNOX_dilithium65, from pc 0, on the canonical calldata `verifyCtxInput`:
   * `abi4_65`: the ABI decoding of the four arguments, up to the length test of the signature (pc 497);
   * the reject paths: a signature of the wrong length (`sig4_65`), a key of the wrong length (`len4_65`) or of the
     wrong shape (`hdr4_65`), a context of more than 255 bytes (`ctx4_65`): the frame reverts;
   * `to_hint4`: the transcript tr-scratch ‖ 0 ‖ |ctx| ‖ ctx ‖ m at 128 (length word) / 160 (bytes), the free
     pointer P = 226 + |ctx| + |m| (unaligned in general), the entry into `_verifyTranscript` with return address
     573 and the hint call of `decode` (pc 2063). Every later address of the shared routine is P + constant. -/
import L19b.Input
import L19b.Paths65
import L12g.Reject
set_option autoImplicit false

namespace L19b.C65
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12g L19b

attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword
  writeMem readMem grow

theorem wslt_lt' (a b : Nat) (ha : a < 2^255) (hb : b < 2^255) : wslt a b = if a < b then 1 else 0 :=
  wslt_small' a b ha hb

/-! ### The ABI decoding -/

section
variable (blob msg sig ctx : List Nat)

/-- The calldata positions of the data of m, the signature and ctx. -/
def dM : Nat := 4 + offM blob + 32
def dS : Nat := 4 + offS blob msg + 32
def dC : Nat := 4 + offC blob msg sig + 32

/-- The stack at the length test of the signature (pc 497). -/
def st497 : List Nat :=
  [ctx.length, dC blob msg sig, msg.length, dM blob, 164, blob.length, sig.length, dS blob msg, 0xced, 0x67874cf]

end

/-- **From pc 0 to the length test of the signature (497)** on `verifyCtxInput`. -/
theorem abi4_65 (F : Env3) (hp hh fw mx : Nat) (blob msg sig ctx : List Nat)
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput blob msg sig ctx))
    (hb : blob.length < 2^32) (hm : msg.length < 2^32) (hs : sig.length < 2^32) (hc : ctx.length < 2^32)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run F ⟨0, S, mem, rds⟩ buf ⟨497, st497 blob msg sig ctx ++ S, mstore mem 64 128, rds⟩ buf := by
  have kb := ceil32_le blob.length
  have km := ceil32_le msg.length
  have ks := ceil32_le sig.length
  have kc := ceil32_le ctx.length
  have oM : offM blob = 160 + ceil32 blob.length := rfl
  have oS : offS blob msg = offM blob + 32 + ceil32 msg.length := rfl
  have oC : offC blob msg sig = offS blob msg + 32 + ceil32 sig.length := rfl
  have c0 : wshr 224 (cdword F.toEnv.cd 0) = 0x67874cf := by rw [Fr.cd]; exact cd_selC _ (vc_sel blob msg sig ctx)
  have c4 : cdword F.toEnv.cd 4 = 128 := by rw [Fr.cd]; exact vc_w4 blob msg sig ctx
  have c36 : cdword F.toEnv.cd 36 = offM blob := by rw [Fr.cd]; exact vc_w36 blob msg sig ctx (by omega)
  have c68 : cdword F.toEnv.cd 68 = offS blob msg := by rw [Fr.cd]; exact vc_w68 blob msg sig ctx (by omega)
  have c100 : cdword F.toEnv.cd 100 = offC blob msg sig := by rw [Fr.cd]; exact vc_w100 blob msg sig ctx (by omega)
  have w4 : wadd 4 128 = 132 := by decide +kernel
  have wM : wadd 4 (offM blob) = 4 + offM blob := wadd_of_lt _ _ (by omega)
  have wS : wadd 4 (offS blob msg) = 4 + offS blob msg := wadd_of_lt _ _ (by omega)
  have wC : wadd 4 (offC blob msg sig) = 4 + offC blob msg sig := wadd_of_lt _ _ (by omega)
  have lB : cdword F.toEnv.cd 132 = blob.length := by rw [Fr.cd]; exact vc_lB blob msg sig ctx (by omega)
  have lM : cdword F.toEnv.cd (4 + offM blob) = msg.length := by rw [Fr.cd]; exact vc_lM blob msg sig ctx (by omega)
  have lS : cdword F.toEnv.cd (4 + offS blob msg) = sig.length := by rw [Fr.cd]; exact vc_lS blob msg sig ctx (by omega)
  have lC : cdword F.toEnv.cd (4 + offC blob msg sig) = ctx.length := by
    rw [Fr.cd]; exact vc_lC blob msg sig ctx (by omega)
  have csz : F.cdsize = 4 + offC blob msg sig + 32 + ceil32 ctx.length := by
    rw [Fr.size]; exact vc_length blob msg sig ctx
  have a31 : ∀ x, x < 2^200 → wadd x 31 = x + 31 := fun x hx => wadd_of_lt _ _ (by omega)
  have a32 : ∀ x, x < 2^200 → wadd x 32 = x + 32 := fun x hx => wadd_of_lt _ _ (by omega)
  have aL : ∀ x y, x < 2^200 → y < 2^200 → wadd x y = x + y := fun x y hx hy => wadd_of_lt _ _ (by omega)
  have s0 := cAbi F hp hh fw mx Fr.code S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide) (by rw [c0]; decide) Fr.value
    (by rw [csz, wadd_neg (4 + offC blob msg sig + 32 + ceil32 ctx.length) 4 _ (by decide) (by omega) (by omega),
      wslt_lt' _ 128 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w4, a31 _ (by omega), csz, wslt_lt' _ _ (by omega) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w4, lB]; (repeat' split) <;> omega)
    (by rw [c4, w4, lB, csz, aL 132 blob.length (by omega) (by omega), a32 _ (by omega)]; (repeat' split) <;> omega)
    (by rw [c36]; (repeat' split) <;> omega)
    (by rw [c36, wM, a31 _ (by omega), csz, wslt_lt' _ _ (by omega) (by omega)]; (repeat' split) <;> omega)
    (by rw [c36, wM, lM]; (repeat' split) <;> omega)
    (by rw [c36, wM, lM, csz, aL (4 + offM blob) msg.length (by omega) (by omega), a32 _ (by omega)]; (repeat' split) <;> omega)
    (by rw [c68]; (repeat' split) <;> omega)
    (by rw [c68, wS, a31 _ (by omega), csz, wslt_lt' _ _ (by omega) (by omega)]; (repeat' split) <;> omega)
    (by rw [c68, wS, lS]; (repeat' split) <;> omega)
    (by rw [c68, wS, lS, csz, aL (4 + offS blob msg) sig.length (by omega) (by omega), a32 _ (by omega)]; (repeat' split) <;> omega)
    (by rw [c100]; (repeat' split) <;> omega)
    (by rw [c100, wC, a31 _ (by omega), csz, wslt_lt' _ _ (by omega) (by omega)]; (repeat' split) <;> omega)
    (by rw [c100, wC, lC]; (repeat' split) <;> omega)
    (by rw [c100, wC, lC, csz, aL (4 + offC blob msg sig) ctx.length (by omega) (by omega), a32 _ (by omega)]; (repeat' split) <;> omega)
  rw [c4, w4, lB, c36, wM, lM, c68, wS, lS, c100, wC, lC, c0, a32 (4 + offM blob) (by omega),
    a32 (4 + offS blob msg) (by omega), a32 (4 + offC blob msg sig) (by omega), show wadd 132 32 = 164 by decide +kernel] at s0
  exact s0

/-! ### The reject paths -/

/-- **A signature whose length is not 3309 bytes**: the frame reverts (InvalidSignatureLength). -/
theorem sig4_65 (F : Env3) (hp hh fw mx : Nat) (blob msg sig ctx : List Nat)
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput blob msg sig ctx))
    (hb : blob.length < 2^32) (hm : msg.length < 2^32) (hs : sig.length < 2^32) (hc : ctx.length < 2^32)
    (hsig : sig.length ≠ 3309) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ out, RunEnd F ⟨0, S, mem, rds⟩ buf (.rev out) :=
  ⟨_, run_end (abi4_65 F hp hh fw mx blob msg sig ctx Fr hb hm hs hc S mem rds buf)
    (cSig F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ (fun h => hsig ((wxor_eq_zero _ _).1 h)))⟩

theorem to865 (F : Env3) (hp hh fw mx : Nat) (blob msg sig ctx : List Nat)
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput blob msg sig ctx))
    (hb : blob.length < 2^32) (hm : msg.length < 2^32) (hc : ctx.length < 2^32) (hsig : sig.length = 3309)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run F ⟨0, S, mem, rds⟩ buf ⟨865, 164 :: blob.length :: 515 :: msg.length :: dM blob :: 164 :: blob.length ::
      dC blob msg sig :: dS blob msg :: ctx.length :: 0x67874cf :: S, mstore mem 64 128, rds⟩ buf :=
  run_trans (abi4_65 F hp hh fw mx blob msg sig ctx Fr hb hm (by omega) hc S mem rds buf)
    (cGo F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ ((wxor_eq_zero _ _).2 hsig))

/-- **A 3309-byte signature and a key of length ≠ 38112**: the frame reverts (BadPubKeyBlob). -/
theorem len4_65 (F : Env3) (hp hh fw mx : Nat) (blob msg sig ctx : List Nat)
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput blob msg sig ctx))
    (hb : blob.length < 2^32) (hm : msg.length < 2^32) (hc : ctx.length < 2^32) (hsig : sig.length = 3309)
    (hlen : blob.length ≠ 38112) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ out, RunEnd F ⟨0, S, mem, rds⟩ buf (.rev out) :=
  ⟨_, run_end (to865 F hp hh fw mx blob msg sig ctx Fr hb hm hc hsig S mem rds buf)
    (cLen F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ _
      (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl) (wsub_ne _ hb hlen))⟩

/-- A header word of the key (at its canonical offset 164) is a word of the calldata. -/
theorem vc_word (msg sig ctx : List Nat) (B : List UInt8) (k : Nat) (hk : k + 32 ≤ B.length) :
    cdword (cdOfL (verifyCtxInput (B.map UInt8.toNat) msg sig ctx)) (164 + k) = blobWord B k := by
  unfold blobWord
  have e : (B.drop k).take 32 = (List.range 32).map fun i =>
      cdOfL (verifyCtxInput (B.map UInt8.toNat) msg sig ctx) (164 + k + i) := by
    apply List.ext_getElem
    · simp only [List.length_take, List.length_drop, List.length_map, List.length_range]; omega
    · intro i h1 h2
      simp only [List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
      apply UInt8.toNat_inj.mp
      have hi : i < 32 := by simpa using h2
      rw [show 164 + k + i = 164 + (k + i) by omega, vc_blob B msg sig ctx (k + i) (by omega)]
      simp only [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (show k + i < B.length by omega), Option.getD_some]
  rw [e, big_bytes, cdword_eq]

/-- The header test of `_validate` on a key at 164 is `shape`. -/
theorem hdr_iff (cd : Nat → UInt8) (B : List UInt8) (hlen : B.length = 38112)
    (hw : ∀ k, k + 32 ≤ 38112 → cdword cd (164 + k) = blobWord B k) :
    (wor (wor (wor (wor (wor (wxor (cdword cd 164) 32) (wxor (cdword cd 0x4c4) 32)) (wor (wxor (cdword cd 0x8e4) 32) (wxor (cdword cd 0xd04) 32))) (wor (wor (wxor (cdword cd 0x1124) 32) (wxor (cdword cd 0x1544) 32)) (wor (wxor (cdword cd 0x1964) 32) (wor (wxor (cdword cd 0x1d84) 32) (wxor (cdword cd 0x21a4) 32))))) (wor (wor (wor (wxor (cdword cd 0x25c4) 32) (wxor (cdword cd 0x29e4) 32)) (wor (wxor (cdword cd 0x2e04) 32) (wxor (cdword cd 0x3224) 32))) (wor (wor (wxor (cdword cd 0x3644) 32) (wxor (cdword cd 0x3a64) 32)) (wor (wxor (cdword cd 0x3e84) 32) (wor (wxor (cdword cd 0x42a4) 32) (wxor (cdword cd 0x46c4) 32)))))) (wor (wor (wor (wor (wxor (cdword cd 0x4ae4) 32) (wxor (cdword cd 0x4f04) 32)) (wor (wxor (cdword cd 0x5324) 32) (wxor (cdword cd 0x5744) 32))) (wor (wor (wxor (cdword cd 0x5b64) 32) (wxor (cdword cd 0x5f84) 32)) (wor (wxor (cdword cd 0x63a4) 32) (wor (wxor (cdword cd 0x67c4) 32) (wxor (cdword cd 0x6be4) 32))))) (wor (wor (wor (wxor (cdword cd 0x7004) 32) (wxor (cdword cd 0x7424) 32)) (wor (wxor (cdword cd 0x7844) 32) (wor (wxor (cdword cd 0x7c64) 32) (wxor (cdword cd 0x8084) 32)))) (wor (wor (wxor (cdword cd 0x84a4) 32) (wxor (cdword cd 0x88c4) 32)) (wor (wxor (cdword cd 0x8ce4) 32) (wor (wxor (cdword cd 0x9104) 32) (wxor (cdword cd 0x9524) 64))))))) = 0
      ↔ shape .l65 B = true := by
  simp only [wor_eq_zero, wxor_eq_zero]
  have e : ∀ i, i < 36 → cdword cd (164 + 1056 * i) = blobWord B (1056 * i) := fun i hi => hw _ (by omega)
  have etr : cdword cd (164 + 1056 * 36) = blobWord B (1056 * 36) := hw _ (by omega)
  unfold shape
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range]
  constructor
  · intro h0
    have k36 : Level.l65.k * (Level.l65.l + 1) = 36 := rfl
    refine ⟨⟨by rw [hlen]; rfl, fun i hi => ?_⟩, ?_⟩
    · rw [k36] at hi
      rw [← e i (by omega)]
      have : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 ∨ i = 6 ∨ i = 7 ∨ i = 8 ∨ i = 9 ∨ i = 10 ∨ i = 11 ∨ i = 12 ∨ i = 13 ∨ i = 14 ∨ i = 15 ∨ i = 16 ∨ i = 17 ∨ i = 18 ∨ i = 19 ∨ i = 20 ∨ i = 21 ∨ i = 22 ∨ i = 23 ∨ i = 24 ∨ i = 25 ∨ i = 26 ∨ i = 27 ∨ i = 28 ∨ i = 29 ∨ i = 30 ∨ i = 31 ∨ i = 32 ∨ i = 33 ∨ i = 34 ∨ i = 35 := by
        have : i < 36 := hi
        omega
      rcases this with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> simp only [Nat.reduceMul, Nat.reduceAdd] <;> simp only [h0]
    · rw [k36, ← etr]; simp only [Nat.reduceMul, Nat.reduceAdd]; simp only [h0]
  · rintro ⟨⟨-, hall⟩, htr⟩
    have k36 : Level.l65.k * (Level.l65.l + 1) = 36 := rfl
    rw [k36] at htr
    have g : ∀ i, i < 36 → cdword cd (164 + 1056 * i) = 32 := fun i hi => by
      rw [e i hi]; exact hall i (by rw [k36]; omega)
    have htr' : cdword cd 0x9524 = 64 := by rw [show (0x9524 : Nat) = 164 + 1056 * 36 from rfl, etr]; exact htr
    rw [g 0 (by decide), g 1 (by decide), g 2 (by decide), g 3 (by decide), g 4 (by decide), g 5 (by decide),
      g 6 (by decide), g 7 (by decide), g 8 (by decide), g 9 (by decide), g 10 (by decide), g 11 (by decide),
      g 12 (by decide), g 13 (by decide), g 14 (by decide), g 15 (by decide), g 16 (by decide), g 17 (by decide),
      g 18 (by decide), g 19 (by decide), g 20 (by decide), g 21 (by decide), g 22 (by decide), g 23 (by decide),
      g 24 (by decide), g 25 (by decide), g 26 (by decide), g 27 (by decide), g 28 (by decide), g 29 (by decide),
      g 30 (by decide), g 31 (by decide), g 32 (by decide), g 33 (by decide), g 34 (by decide), g 35 (by decide),
      htr']
    simp

theorem to947 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (msg sig ctx : List Nat)
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg sig ctx))
    (hB : B.length = 38112) (hm : msg.length < 2^32) (hc : ctx.length < 2^32) (hsig : sig.length = 3309)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run F ⟨0, S, mem, rds⟩ buf ⟨947, 164 :: 515 :: msg.length :: dM (B.map UInt8.toNat) :: 164 :: 38112 ::
      dC (B.map UInt8.toNat) msg sig :: dS (B.map UInt8.toNat) msg :: ctx.length :: 0x67874cf :: S,
      mstore mem 64 128, rds⟩ buf := by
  have hbl : (B.map UInt8.toNat).length = 38112 := by rw [List.length_map, hB]
  have r := to865 F hp hh fw mx _ msg sig ctx Fr (by omega) hm hc hsig S mem rds buf
  rw [hbl] at r
  exact run_trans r (cVal F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ _
    (by rw [Fr.hash]; exact (wxor_eq_zero _ _).2 rfl) (wsub_eq _ rfl))

/-- **A 3309-byte signature and a 38112-byte key whose `shape` is false**: the frame reverts (BadPubKeyBlob). -/
theorem hdr4_65 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (msg sig ctx : List Nat)
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg sig ctx))
    (hB : B.length = 38112) (hm : msg.length < 2^32) (hc : ctx.length < 2^32) (hsig : sig.length = 3309)
    (hsh : shape .l65 B = false) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ out, RunEnd F ⟨0, S, mem, rds⟩ buf (.rev out) := by
  refine ⟨_, run_end (to947 F hp hh fw mx B msg sig ctx Fr hB hm hc hsig S mem rds buf)
    (cHdr F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ (by decide) (by decide) ?_)⟩
  intro h0
  have := (hdr_iff F.toEnv.cd B hB (fun k hk => by rw [Fr.cd]; exact vc_word msg sig ctx B k (by omega))).1 h0
  rw [this] at hsh
  exact Bool.noConfusion hsh

theorem to515 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (msg sig ctx : List Nat)
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg sig ctx))
    (hB : B.length = 38112) (hm : msg.length < 2^32) (hc : ctx.length < 2^32) (hsig : sig.length = 3309)
    (hsh : shape .l65 B = true) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run F ⟨0, S, mem, rds⟩ buf ⟨515, msg.length :: dM (B.map UInt8.toNat) :: 164 :: 38112 ::
      dC (B.map UInt8.toNat) msg sig :: dS (B.map UInt8.toNat) msg :: ctx.length :: 0x67874cf :: S,
      mstore mem 64 128, rds⟩ buf :=
  run_trans (to947 F hp hh fw mx B msg sig ctx Fr hB hm hc hsig S mem rds buf)
    (cHdrOk F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ _ (by decide) (by decide)
      ((hdr_iff F.toEnv.cd B hB (fun k hk => by rw [Fr.cd]; exact vc_word msg sig ctx B k (by omega))).2 hsh))

/-- **A context of more than 255 bytes**: the frame reverts (ContextTooLong). -/
theorem ctx4_65 (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (msg sig ctx : List Nat)
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) msg sig ctx))
    (hB : B.length = 38112) (hm : msg.length < 2^32) (hc : ctx.length < 2^32) (hsig : sig.length = 3309)
    (hsh : shape .l65 B = true) (hlong : 255 < ctx.length) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ out, RunEnd F ⟨0, S, mem, rds⟩ buf (.rev out) :=
  ⟨_, run_end (to515 F hp hh fw mx B msg sig ctx Fr hB hm hc hsig hsh S mem rds buf)
    (cCtx F hp hh fw mx Fr.code _ _ _ _ _ _ _ _ _ _ _ _ (by rw [if_pos hlong]; decide))⟩

end L19b.C65
