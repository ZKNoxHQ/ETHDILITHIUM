/- SPDX-License-Identifier: MIT
   L19b: the calldata of the context entry `verify(bytes pk, bytes m, bytes signature, bytes ctx)` (selector
   0x067874cf) of the generic verifiers ZKNOX_dilithium{,65,87}, in canonical ABI form (`verifyCtxInput`): the
   selector, the four head offsets, then each argument as its length word, its bytes and the zeros of its last
   word, in argument order. The words and bytes that the code reads from it. Level independent. -/
import L12.Reject65
set_option autoImplicit false

namespace L19b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire MLDSA.KS.Q L12

/-- The zeros that complete the last word of `b`. -/
def pad (b : List Nat) : List Nat := List.replicate (ceil32 b.length - b.length) 0

/-- One dynamic argument: its length word, its bytes, the zeros of its last word. -/
def enc (b : List Nat) : List Nat := wbytes b.length ++ (b ++ pad b)

/-- The head offsets of m, the signature and ctx (pk is at 128). -/
def offM (blob : List Nat) : Nat := 160 + ceil32 blob.length
def offS (blob msg : List Nat) : Nat := offM blob + 32 + ceil32 msg.length
def offC (blob msg sig : List Nat) : Nat := offS blob msg + 32 + ceil32 sig.length

def selC : List Nat := [0x06, 0x78, 0x74, 0xcf]

/-- **The calldata of `verify(pk, m, signature, ctx)`** in canonical ABI form. -/
def verifyCtxInput (blob msg sig ctx : List Nat) : List Nat :=
  selC ++ (wbytes 128 ++ (wbytes (offM blob) ++ (wbytes (offS blob msg) ++ (wbytes (offC blob msg sig) ++
    (enc blob ++ (enc msg ++ (enc sig ++ enc ctx)))))))

theorem pad_len (b : List Nat) : (pad b).length = ceil32 b.length - b.length := by simp [pad]

theorem enc_len (b : List Nat) : (enc b).length = 32 + ceil32 b.length := by
  have := (ceil32_le b.length).1
  simp only [enc, List.length_append, wbytes_length, pad_len]; omega

section
variable (blob msg sig ctx : List Nat)

/-- The head: selector and the four offsets (132 bytes). -/
def headC : List Nat :=
  selC ++ (wbytes 128 ++ (wbytes (offM blob) ++ (wbytes (offS blob msg) ++ wbytes (offC blob msg sig))))

theorem headC_len : (headC blob msg sig).length = 132 := by
  simp [headC, selC, wbytes_length]

theorem vc_eq : verifyCtxInput blob msg sig ctx = headC blob msg sig ++ (enc blob ++ (enc msg ++ (enc sig ++ enc ctx))) := by
  simp [verifyCtxInput, headC, List.append_assoc]

theorem vc_length : (verifyCtxInput blob msg sig ctx).length =
    4 + offC blob msg sig + 32 + ceil32 ctx.length := by
  rw [vc_eq]
  simp only [List.length_append, headC_len, enc_len, offC, offS, offM]; omega

/-- The prefixes in front of the arguments m, sig, ctx: lengths 4 + offM, 4 + offS, 4 + offC. -/
theorem preM_len : (headC blob msg sig ++ enc blob).length = 4 + offM blob := by
  simp only [List.length_append, headC_len, enc_len, offM]; omega

theorem preS_len : (headC blob msg sig ++ (enc blob ++ enc msg)).length = 4 + offS blob msg := by
  simp only [List.length_append, headC_len, enc_len, offS, offM]; omega

theorem preC_len : (headC blob msg sig ++ (enc blob ++ (enc msg ++ enc sig))).length = 4 + offC blob msg sig := by
  simp only [List.length_append, headC_len, enc_len, offC, offS, offM]; omega

theorem vc_atB : verifyCtxInput blob msg sig ctx =
    headC blob msg sig ++ (wbytes blob.length ++ ((blob ++ pad blob) ++ (enc msg ++ (enc sig ++ enc ctx)))) := by
  rw [vc_eq]; simp [enc, List.append_assoc]

theorem vc_atM : verifyCtxInput blob msg sig ctx =
    (headC blob msg sig ++ enc blob) ++ (wbytes msg.length ++ ((msg ++ pad msg) ++ (enc sig ++ enc ctx))) := by
  rw [vc_eq]; simp [enc, List.append_assoc]

theorem vc_atS : verifyCtxInput blob msg sig ctx =
    (headC blob msg sig ++ (enc blob ++ enc msg)) ++ (wbytes sig.length ++ ((sig ++ pad sig) ++ enc ctx)) := by
  rw [vc_eq]; simp [enc, List.append_assoc]

theorem vc_atC : verifyCtxInput blob msg sig ctx =
    (headC blob msg sig ++ (enc blob ++ (enc msg ++ enc sig))) ++ (wbytes ctx.length ++ (ctx ++ pad ctx)) := by
  rw [vc_eq]; simp [enc, List.append_assoc]

/-- The words of the head. -/
theorem vc_sel : ∀ i, i < 4 → (cdOfL (verifyCtxInput blob msg sig ctx) i).toNat = selC.getD i 0 := by
  intro i hi
  rw [cdOfL_toNat, verifyCtxInput, getD_app_l _ _ _ (by simpa [selC] using hi)]
  have : ∀ j, j < 4 → selC.getD j 0 < 256 := by decide
  exact Nat.mod_eq_of_lt (this i hi)

theorem vc_w4 : cdword (cdOfL (verifyCtxInput blob msg sig ctx)) 4 = 128 := by
  rw [verifyCtxInput]; exact cdword_mid selC _ 128 (by decide)

theorem vc_w36 (h : offM blob < 2^256) : cdword (cdOfL (verifyCtxInput blob msg sig ctx)) 36 = offM blob := by
  rw [verifyCtxInput]
  have := cdword_mid (selC ++ wbytes 128) (wbytes (offS blob msg) ++ (wbytes (offC blob msg sig) ++
    (enc blob ++ (enc msg ++ (enc sig ++ enc ctx))))) (offM blob) h
  simpa [selC, wbytes_length, List.append_assoc] using this

theorem vc_w68 (h : offS blob msg < 2^256) : cdword (cdOfL (verifyCtxInput blob msg sig ctx)) 68 = offS blob msg := by
  rw [verifyCtxInput]
  have := cdword_mid (selC ++ (wbytes 128 ++ wbytes (offM blob))) (wbytes (offC blob msg sig) ++
    (enc blob ++ (enc msg ++ (enc sig ++ enc ctx)))) (offS blob msg) h
  simpa [selC, wbytes_length, List.append_assoc] using this

theorem vc_w100 (h : offC blob msg sig < 2^256) :
    cdword (cdOfL (verifyCtxInput blob msg sig ctx)) 100 = offC blob msg sig := by
  rw [verifyCtxInput]
  have := cdword_mid (selC ++ (wbytes 128 ++ (wbytes (offM blob) ++ wbytes (offS blob msg))))
    (enc blob ++ (enc msg ++ (enc sig ++ enc ctx))) (offC blob msg sig) h
  simpa [selC, wbytes_length, List.append_assoc] using this

/-- The length words of the arguments. -/
theorem vc_lB (h : blob.length < 2^256) : cdword (cdOfL (verifyCtxInput blob msg sig ctx)) 132 = blob.length := by
  rw [vc_atB]
  have := cdword_mid (headC blob msg sig) ((blob ++ pad blob) ++ (enc msg ++ (enc sig ++ enc ctx))) blob.length h
  rwa [headC_len] at this

theorem vc_lM (h : msg.length < 2^256) :
    cdword (cdOfL (verifyCtxInput blob msg sig ctx)) (4 + offM blob) = msg.length := by
  rw [vc_atM]
  have := cdword_mid (headC blob msg sig ++ enc blob) ((msg ++ pad msg) ++ (enc sig ++ enc ctx)) msg.length h
  rwa [preM_len] at this

theorem vc_lS (h : sig.length < 2^256) :
    cdword (cdOfL (verifyCtxInput blob msg sig ctx)) (4 + offS blob msg) = sig.length := by
  rw [vc_atS]
  have := cdword_mid (headC blob msg sig ++ (enc blob ++ enc msg)) ((sig ++ pad sig) ++ enc ctx) sig.length h
  rwa [preS_len] at this

theorem vc_lC (h : ctx.length < 2^256) :
    cdword (cdOfL (verifyCtxInput blob msg sig ctx)) (4 + offC blob msg sig) = ctx.length := by
  rw [vc_atC]
  have := cdword_mid (headC blob msg sig ++ (enc blob ++ (enc msg ++ enc sig))) (ctx ++ pad ctx) ctx.length h
  rwa [preC_len] at this

end

/-- The bytes of the arguments. -/
theorem vc_blob (B : List UInt8) (msg sig ctx : List Nat) (i : Nat) (hi : i < B.length) :
    (cdOfL (verifyCtxInput (B.map UInt8.toNat) msg sig ctx) (164 + i)).toNat = (B.getD i 0).toNat := by
  rw [vc_atB]
  have := cd_mid (headC (B.map UInt8.toNat) msg sig ++ wbytes (B.map UInt8.toNat).length)
    (pad (B.map UInt8.toNat) ++ (enc msg ++ (enc sig ++ enc ctx))) B i hi
  rw [List.length_append, headC_len, wbytes_length] at this
  simpa only [List.append_assoc] using this

theorem vc_msg (blob : List Nat) (M : List UInt8) (sig ctx : List Nat) (i : Nat) (hi : i < M.length) :
    (cdOfL (verifyCtxInput blob (M.map UInt8.toNat) sig ctx) (4 + offM blob + 32 + i)).toNat = (M.getD i 0).toNat := by
  rw [vc_atM]
  have := cd_mid ((headC blob (M.map UInt8.toNat) sig ++ enc blob) ++ wbytes (M.map UInt8.toNat).length)
    (pad (M.map UInt8.toNat) ++ (enc sig ++ enc ctx)) M i hi
  rw [List.length_append, preM_len, wbytes_length] at this
  simpa only [List.append_assoc] using this

theorem vc_sig (blob msg : List Nat) (Sg : List UInt8) (ctx : List Nat) (i : Nat) (hi : i < Sg.length) :
    (cdOfL (verifyCtxInput blob msg (Sg.map UInt8.toNat) ctx) (4 + offS blob msg + 32 + i)).toNat =
      (Sg.getD i 0).toNat := by
  rw [vc_atS]
  have := cd_mid ((headC blob msg (Sg.map UInt8.toNat) ++ (enc blob ++ enc msg)) ++ wbytes (Sg.map UInt8.toNat).length)
    (pad (Sg.map UInt8.toNat) ++ enc ctx) Sg i hi
  rw [List.length_append, preS_len, wbytes_length] at this
  simpa only [List.append_assoc] using this

theorem vc_ctx (blob msg sig : List Nat) (Cx : List UInt8) (i : Nat) (hi : i < Cx.length) :
    (cdOfL (verifyCtxInput blob msg sig (Cx.map UInt8.toNat)) (4 + offC blob msg sig + 32 + i)).toNat =
      (Cx.getD i 0).toNat := by
  rw [vc_atC]
  have := cd_mid ((headC blob msg sig ++ (enc blob ++ (enc msg ++ enc sig))) ++ wbytes (Cx.map UInt8.toNat).length)
    (pad (Cx.map UInt8.toNat)) Cx i hi
  rw [List.length_append, preC_len, wbytes_length] at this
  simpa only [List.append_assoc] using this

/-- The selector word. -/
theorem cd_selC (cd : Nat → UInt8) (h : ∀ i, i < 4 → (cd i).toNat = selC.getD i 0) :
    wshr 224 (cdword cd 0) = 0x67874cf := by
  have hl := wordN_lt 28 (fun x => (cd x).toNat) 4 (fun i _ => (cd _).toNat_lt)
  have e4 : wordN 4 (fun x => (cd x).toNat) 0 = 0x67874cf := by
    rw [wordN_succ, wordN_succ, wordN_succ, wordN_succ]
    simp only [wordN, List.range_zero, List.foldl_nil, Nat.zero_add]
    rw [h 0 (by decide), h 1 (by decide), h 2 (by decide), h 3 (by decide)]
    decide
  unfold wshr
  rw [if_pos (by decide), cdword_eq, show (32:Nat) = 4 + 28 from rfl, wordN_add, e4]
  simp only [Nat.zero_add, Nat.reducePow] at *
  omega

end L19b
