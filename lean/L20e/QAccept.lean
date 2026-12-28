/- SPDX-License-Identifier: MIT
   L20e: the accepting run of the context entry of the generic ML-DSA-87 verifier (free pointer
   P = 226 + |ctx| + |m|, both decode clones), from pc 0 to RETURN, on the inputs whose transcript is not 800 bytes
   long (|ctx| + |m| ≠ 734): `frameP` (L20e/QFrame), the challenge stage `chalP` (L20e/QChal) and the tail
   `tailP` (L20e/QFin). `ctx_call87`: the call's answer is `(fipsCall …).bind replyCtx` on these inputs. -/
import L20e.QFrame
import L20e.QFin
import L19b.Early87

set_option autoImplicit false

namespace L20e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L17b L17f
open L19b (verifyCtxInput replyCtx vc_ctx vc_msg vc_blob)
open L19b.C87 (memT4 memZ4 memK4 cdB sigAt_vc dC dM dS)
open L12b (KeyBound)
open L12h (getD_map_toNat)
open MLDSA.KS.Host (SigAt shakeK shakeK_length shakeK_lt)

/-- The 64 bytes of c~ read by the helper are the first 64 bytes of the signature. -/
theorem ctS_sig (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : 64 ≤ sig.length) (SA : SigAt cd sg sig) :
    (cdB cd sg 64).map UInt8.ofNat = sig.take 64 := by
  apply List.ext_getElem
  · simp [cdB]; omega
  · intro i h1 h2
    simp only [cdB, List.getElem_map, List.getElem_range, List.getElem_take]
    rw [MLDSA.KS.Host.ofNat_toNat, SA i (by simp [cdB] at h1; omega), List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem (by simp [cdB] at h1; omega)]
    rfl

/-- The transcript bytes after tr: 0 ‖ |ctx| ‖ ctx ‖ m, as written by `verify` at 224. -/
theorem tx_list (cd : Nat → UInt8) (blob : List Nat) (msg sig ctx : Bytes)
    (hcd : cd = cdOfL (verifyCtxInput blob (msg.map UInt8.toNat) (sig.map UInt8.toNat) (ctx.map UInt8.toNat)))
    (hc : ctx.length ≤ 255) :
    (0 :: ctx.length :: (cdB cd (dC blob (msg.map UInt8.toNat) (sig.map UInt8.toNat)) ctx.length ++
      cdB cd (dM blob) msg.length)) = (msgE [] ctx msg).map UInt8.toNat := by
  subst hcd
  have e1 : cdB (cdOfL (verifyCtxInput blob (msg.map UInt8.toNat) (sig.map UInt8.toNat) (ctx.map UInt8.toNat)))
      (dC blob (msg.map UInt8.toNat) (sig.map UInt8.toNat)) ctx.length = ctx.map UInt8.toNat := by
    apply List.ext_getElem
    · simp [cdB]
    · intro i h1 h2
      simp only [cdB, List.getElem_map, List.getElem_range]
      rw [show dC blob (msg.map UInt8.toNat) (sig.map UInt8.toNat) + i =
        4 + L19b.offC blob (msg.map UInt8.toNat) (sig.map UInt8.toNat) + 32 + i from rfl,
        vc_ctx _ _ _ ctx i (by simpa [cdB] using h1), List.getD_eq_getElem?_getD,
        List.getElem?_eq_getElem (by simpa [cdB] using h1)]
      rfl
  have e2 : cdB (cdOfL (verifyCtxInput blob (msg.map UInt8.toNat) (sig.map UInt8.toNat) (ctx.map UInt8.toNat)))
      (dM blob) msg.length = msg.map UInt8.toNat := by
    apply List.ext_getElem
    · simp [cdB]
    · intro i h1 h2
      simp only [cdB, List.getElem_map, List.getElem_range]
      rw [show dM blob + i = 4 + L19b.offM blob + 32 + i from rfl,
        vc_msg _ msg _ _ i (by simpa [cdB] using h1), List.getD_eq_getElem?_getD,
        List.getElem?_eq_getElem (by simpa [cdB] using h1)]
      rfl
  rw [e1, e2]
  simp only [msgE, List.nil_append, List.map_append, List.map_cons, List.map_nil, List.cons_append]
  congr 1
  congr 1
  show ctx.length = ctx.length % 256
  rw [Nat.mod_eq_of_lt (by omega)]

set_option maxRecDepth 200000 in
/-- **The accepting run of the frame of the context entry**, when |ctx| + |m| ≠ 734. -/
theorem frame_acceptP (F : Env3) (hp hh fw mx : Nat) (B : List UInt8) (msg ctx sig : Bytes)
    (Fr : Frame87 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat)))
    (SC : SubCalls87 F hp fw mx L12f.img170) (hB : B.length = 67680) (hm : msg.length < 2^31)
    (hc : ctx.length ≤ 255) (hs : sig.length = 4627) (hsh : shape .l87 B = true) (hk : KeyBound .l87 B)
    (hR : Rows) (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hR)
    (hg : goodN .l87 (fields .l87 sig) = true) (y : Nat) (c : Poly)
    (hcs : sampleEvm .l87 (signs (shake256 (sig.take 64) (136 * y))) (draws (shake256 (sig.take 64) (136 * y))) = some c)
    (err : PhaseError) (h800 : ctx.length + msg.length ≠ 734) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ []
      (.ret (wordBytes (if sig.take 64 = shake256 (shake256 (msgE (decodeBlob .l87 B).tr ctx msg) 64 ++
          wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err) 64 then 1 else 0))) := by
  obtain ⟨P, hP⟩ : ∃ P, P = 226 + (ctx.map UInt8.toNat).length + (msg.map UInt8.toNat).length := ⟨_, rfl⟩
  have hcl : (ctx.map UInt8.toNat).length = ctx.length := List.length_map _
  have hml : (msg.map UInt8.toNat).length = msg.length := List.length_map _
  haveI hQ : PB P := ⟨by omega, by omega⟩
  obtain ⟨Bh, Z, hBl, hBr, hZ, r⟩ := frameP F hp hh fw mx B (msg.map UInt8.toNat) (ctx.map UInt8.toNat) sig Fr SC hB
    (by omega) (by omega) hs hsh hR hn hg P hP
  let cd := F.toEnv.cd
  let sg := dS (B.map UInt8.toNat) (msg.map UInt8.toNat)
  let ct := cdB cd sg 64
  have SA : SigAt cd sg sig := by
    show SigAt F.toEnv.cd _ sig
    rw [Fr.cd]; exact sigAt_vc _ _ sig _
  have hct := ctS_sig cd sg sig (by omega) SA
  have hctl : ct.length = 64 := by simp [ct, cdB]
  have hctb : ∀ v ∈ ct, v < 256 := L12i.map_bytes _ _
  have CM := memC4_chal cd (dC (B.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat))
    (dM (B.map UInt8.toNat)) (ctx.map UInt8.toNat).length (msg.map UInt8.toNat).length sg P Bh Z (by omega)
    (by omega) (shakeK ct) (shakeK_length _) (shakeK_lt _) ct rfl rfl
  have cdz : ∀ i, F.cdsize ≤ i → F.toEnv.cd i = 0 := by
    intro i hi
    rw [Fr.cd]
    show UInt8.ofNat (List.getD _ i 0) = 0
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [← Fr.size]; exact hi)]
    rfl
  obtain ⟨M', Bc, rs, hC, hcs', hag⟩ := chalP (P := P) Fr.code SC cdz (P :: sg :: 576 :: 128 :: 0x67874cf :: [])
    ct hctl hctb _ CM y c (by rw [hct]; exact hcs)
  have A := at3493_ofP cd _ _ _ _ sg P Bh Z (shakeK ct) Bc M' hBl (fun j hj => (hZ j hj).1) hag hcs'
  -- the transcript fields at 3493
  have toT : ∀ a, 96 ≤ a → a < P + 832 → M' a = memT4 cd (dC (B.map UInt8.toNat) (msg.map UInt8.toNat)
      (sig.map UInt8.toNat)) (dM (B.map UInt8.toNat)) (ctx.map UInt8.toNat).length (msg.map UInt8.toNat).length sg P a := by
    intro a h1 h2
    rw [hag a h1 (by omega)]
    unfold memC4
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl (by omega)),
      MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)), memK4_mid _ _ _ _ _ _ _ _ _ 7 a (by omega)]
    unfold memZ4
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega))]
  have T : TxMem P (msgE [] ctx msg) M' := {
    len := by
      rw [MLDSA.KS.Rec.wordAt_congr _ _ 128 (fun j hj => toT _ (by omega) (by omega))]
      exact memT4_len _ _ _ _ _ _ _ (by omega) (by omega)
    ulen := by simp [msgE]; omega
    tx := fun i hi => by
      rw [toT _ (by omega) (by omega), memT4_tx _ _ _ _ _ _ _ (by omega) (by omega) i hi, hcl, hml,
        tx_list cd (B.map UInt8.toNat) msg sig ctx Fr.cd hc, getD_map_toNat] }
  have hsg : sg < 2^64 := by
    have := (MLDSA.KS.Wire.ceil32_le msg.length).2
    have c67 : ceil32 67680 = 67680 := by decide
    simp only [sg, dS, L19b.offS, L19b.offM, List.length_map, hB, c67]; omega
  have htr : (decodeBlob .l87 B).tr.length = 64 := by rw [tr87, List.length_drop, hB]
  have hblob : ∀ k, k < 67680 → (F.toEnv.cd (164 + k)).toNat = (B.getD k 0).toNat := fun k hk => by
    rw [Fr.cd]; exact vc_blob B _ _ _ k (by omega)
  have Y : TailCtx F P sg sig (decodeBlob .l87 B).tr (msgE [] ctx msg) M' := {
    hsg := hsg
    htr := htr
    hcd := fun j hj => by
      rw [show 0x108c4 + j = 164 + (67616 + j) by omega, hblob _ (by omega), tr87, MLDSA.KS.Host.getD_drop']
    T := T
    h800 := by omega }
  have X : RowCtx F hp fw mx L12f.img170 B sig P sg Bh Z Bc c M' hR :=
    ⟨SC, hB, hs, hblob, SA, hk, A, hZ, hC, hBr⟩
  have TL := tailP (P := P) Fr.code X Y err [] Bc
  have e : (decodeBlob .l87 B).tr ++ msgE [] ctx msg = msgE (decodeBlob .l87 B).tr ctx msg := by
    simp [msgE]
  rw [e] at TL
  exact run_end (run_trans r rs) TL

/-- nist-lean's `fipsCall` on the inputs that reach the challenge. -/
theorem fips_core87 (x y : Nat) (err : PhaseError) (a b : Nat) (blob msg sig ctx : Bytes)
    (hs : sig.length = 4627) (hsh : shape .l87 blob = true) (hc : ctx.length ≤ 255) (hR : Rows)
    (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hR) (hg : goodN .l87 (fields .l87 sig) = true) :
    fipsCall .l87 (fips x y) blob msg sig ctx err a b =
      ((sampleEvm .l87 (signs (shake256 (sig.take 64) (136 * y))) (draws (shake256 (sig.take 64) (136 * y)))).map
        fun c => Reply.verdict (decide (sig.take 64 = shake256 (shake256 (msgE (decodeBlob .l87 blob).tr ctx msg) 64 ++
          wE .l87 (decodeBlob .l87 blob) (fields .l87 sig) hR c err) 64))) := by
  rw [L19b.fips_verdict _ _ _ _ _ _ _ _ _ (by rw [hs]; rfl) hsh hc]
  unfold publicCore
  rw [if_pos hsh]
  unfold coreWith
  rw [← hints_eq] at hn
  have hct : Level.l87.ct = 64 := rfl
  have hsb : Level.l87.sigBytes = 4627 := rfl
  have hn' : goodPacked .l87 (fields .l87 sig) = true := by rw [packed_evm_eq, good_eq]; exact hg
  cases hc : sampleEvm .l87 (signs (shake256 (sig.take 64) (136 * y))) (draws (shake256 (sig.take 64) (136 * y))) with
  | none => simp [hs, hn, hn', fips, hct, hsb, hc]
  | some c => simp [hs, hn, hn', fips, hct, hsb, hc, exactCheck_eq]

/-- **The context entry on the inputs that reach the challenge, when |ctx| + |m| ≠ 734.** -/
theorem ctx_call87 (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel87S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) (blob msg sig ctx : Bytes) (hb : blob.length < 2^32)
    (hm : msg.length < 2^31) (hs : sig.length = 4627) (hc : ctx.length ≤ 255) (hsh : shape .l87 blob = true)
    (hk : KeyBound .l87 blob) (hw : (fipsCall .l87 (fips x y) blob msg sig ctx err a b).isSome = true)
    (hn0 : (hintsNoble .l87 (indices .l87 sig) (counts .l87 sig)).isSome = true)
    (hg : goodN .l87 (fields .l87 sig) = true) (h800 : ctx.length + msg.length ≠ 734) :
    E.toEnv.call v (verifyCtxInput (blob.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat)) = (fipsCall .l87 (fips x y) blob msg sig ctx err a b).bind replyCtx := by
  obtain ⟨hR, hn⟩ : ∃ hR, hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hR := by
    cases h : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) with
    | none => rw [h] at hn0; cases hn0
    | some hR => exact ⟨hR, rfl⟩
  rw [fips_core87 x y err a b blob msg sig ctx hs hsh hc hR hn hg] at hw ⊢
  cases hcs : sampleEvm .l87 (signs (shake256 (sig.take 64) (136 * y))) (draws (shake256 (sig.take 64) (136 * y))) with
  | none => rw [hcs] at hw; simp at hw
  | some c =>
    simp only [Option.map_some, Option.bind_some, replyCtx]
    have hI := L19b.C87.vc_short (blob.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat) (by simpa using hb) (by simp; omega) (by simp; omega) (by simp; omega)
    have hB : blob.length = 67680 := shape_len87 blob hsh
    rw [call_of_endS87 M _ hI (.ret _) trivial (fun F Fr SC => frame_acceptP F hp hh fw mx blob msg ctx sig Fr SC
      hB hm hc hs hsh hk hR hn hg y c hcs err h800)]
    simp only [L12.resOut, decide_eq_true_eq]

end L20e
