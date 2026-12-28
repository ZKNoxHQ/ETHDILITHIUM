/- SPDX-License-Identifier: MIT
   L6b: `verify(bytes,bytes32,bytes)` of the wire front end on its bytecode, explicit ML-DSA-44 wire keys.
   The run from pc 0 to KECCAK256 (`vrun44`), the expanded key that it hashes (`vkey44`), then the
   whole call in Evm5 (`verify44_run`): KECCAK256, the STATICCALL of the verifier and the return
   conventions. -/
import MLDSA.KS.Wire.VFrame

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The calldata seen from the wire key of `verify`: the key is at 132 in the calldata of `verify`, at 68 in
    the calldata of `expandKey` (the offsets of Expand44.lean and its siblings). -/
def shift64 (cd : Nat → UInt8) : Nat → UInt8 := fun i => cd (i + 64)

theorem cdBytes_shift (cd : Nat → UInt8) (a n : Nat) : cdBytes (shift64 cd) a n = cdBytes cd (a + 64) n := by
  unfold cdBytes shift64
  apply List.map_congr_left
  intro i _
  rw [Nat.add_right_comm]

theorem polysBytes_shift (cd : Nat → UInt8) (p m : Nat) : polysBytes (shift64 cd) p m = polysBytes cd (p + 64) m := by
  unfold polysBytes spBytes
  apply MLDSA.FIPS204.flatMap_congr
  intro i _
  rw [cdBytes_shift, Nat.add_right_comm]

theorem cdBytes_wire132 (cd : Nat → UInt8) (wire : Bytes) (h : ∀ i, i < wire.length → cd (132 + i) = wire.getD i 0) :
    cdBytes (shift64 cd) 68 wire.length = wire := by
  rw [cdBytes_shift]
  apply List.ext_getElem
  · exact cdBytes_length _ _ _
  · intro i h1 h2
    simp only [cdBytes, List.getElem_map, List.getElem_range]
    rw [h i h2, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
    rfl

/-- The expanded key that `verify` rebuilds from an explicit ML-DSA-44 wire key at 132 in its calldata. -/
def vkey44 (cd : Nat → UInt8) : Key := key44 (shift64 cd)

theorem vser44 (cd : Nat → UInt8) :
    (serialize (vkey44 cd)).map UInt8.toNat =
      polysBytes cd 3143 16 ++ (polysBytes cd 199 4 ++ (wbytes 64 ++ (List.range 64).map fun i => (cd (135 + i)).toNat)) := by
  unfold vkey44
  rw [ser44, polysBytes_shift, polysBytes_shift]
  congr 3

theorem vser44_length (cd : Nat → UInt8) : (serialize (vkey44 cd)).length = 0x52e0 := ser44_length _

/-- The expanded key in memory after the loops of `_expand`, read at pk. -/
theorem vblob44 (M0 : Nat → Nat) (cd : Nat → UInt8) :
    readMem (polysMem cd (polysMem cd (writeMem (mstore M0 0x5aa0 64) 0x5ac0
      ((List.range 64).map fun i => (cd (135 + i)).toNat)) 0x4a20 199 4) 0x820 3143 16) 0x820 0x52e0 =
      (serialize (vkey44 cd)).map UInt8.toNat := by
  rw [vser44]
  simp only [mstore_wm, polysMem_eq]
  rw [show (0x52e0 : Nat) = 16896 + (4224 + (32 + 64)) by decide]
  rw [readMem_add, readMem_add, readMem_add]
  simp only [Nat.reduceAdd, Nat.reduceMul]
  simp (disch := simp only [wbytes_length, polysBytes_length, List.length_map, List.length_range,
      Nat.reduceMul, Nat.reduceAdd, Nat.reduceLeDiff, Nat.le_refl, or_true, true_or, Nat.reduceEqDiff])
    only [readMem_exact3, readMem_disj]

/-- The calldata facts of `verify` on an explicit ML-DSA-44 key. -/
theorem vcd44 (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) (D : VerifyCall E wire digest sig)
    (hlen : wire.length = 14787) (hs : sig.length < 2^32) :
    wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 ∧ cdword E.toEnv.cd 4 = 96 ∧ cdword E.toEnv.cd 68 = 14944 ∧
      cdword E.toEnv.cd 100 = 14787 ∧ cdword E.toEnv.cd 14948 = sig.length ∧
      E.cdsize = 14980 + ceil32 sig.length := by
  have hc : ceil32 wire.length = 14816 := by rw [hlen]; decide
  refine ⟨cd_sel _ D.sel, cdword_of _ _ _ (by decide) D.off, cdword_of _ _ _ (by decide) (fun i hi => ?_),
    cdword_of _ _ _ (by decide) (fun i hi => ?_), cdword_of _ _ _ (by omega) (fun i hi => ?_), ?_⟩
  · have := D.soff i hi; rw [hc] at this; exact this
  · have := D.len i hi; rw [hlen] at this; exact this
  · have := D.slen i hi; rw [hc] at this; rw [show 14948 + i = 132 + 14816 + i by omega]; exact this
  · rw [D.size, hc]

theorem ceil32_le (s : Nat) : s ≤ ceil32 s ∧ ceil32 s < s + 32 := by unfold ceil32; omega

/-- **verify, explicit ML-DSA-44 keys, from pc 0 to KECCAK256.** The stack holds the address and the length
    of the expanded key, the call frame of the verifier is in memory around it (`frameMem`), and the expanded
    key in memory is `serialize (vkey44 cd)`. -/
theorem vrun44 (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hs : sig.length < 2^32) (hv : v44 ≠ 0) :
    ∃ M, readMem M 0x820 0x52e0 = (serialize (vkey44 E.toEnv.cd)).map UInt8.toNat ∧
      Run E ⟨0, S, mem, rds⟩ buf ⟨1340, 0x820 :: 0x52e0 :: ceil32 sig.length :: 164 ::
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: v44 :: 0x820 :: 0 :: 32 :: 0x52e0 ::
        0x24ad318 :: S, frameMem M 0x820 0x52e0 sig.length (cdword E.toEnv.cd 36)
        ((List.range sig.length).map fun i => (E.toEnv.cd (14980 + i)).toNat), rds⟩ buf := by
  obtain ⟨c0, c4, c68, c100, c14948, csz⟩ := vcd44 E wire digest sig D hlen hs
  have hcs := ceil32_le sig.length
  have hb : ∀ i, i < 3 → (E.toEnv.cd (132 + i)).toNat = ([0x40, 0xff, 0xff] : List Nat).getD i 0 := by
    intro i hi
    have e : wire.getD i 0 = (wire.take 3).getD i 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
    rw [D.body i (by omega), e, hhead]
    match i, hi with
    | 0, _ => rfl
    | 1, _ => rfl
    | 2, _ => rfl
  have b0 := hb 0 (by decide); have b1 := hb 1 (by decide); have b2 := hb 2 (by decide)
  simp only [List.getD_cons_zero, List.getD_cons_succ, Nat.add_zero] at b0 b1 b2
  have w100 : wadd 4 96 = 100 := by decide +kernel
  have w14948 : wadd 4 14944 = 14948 := by decide +kernel
  have hv160 : (wand v44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256 = v44 := by
    rw [wand160 _ C.v44Lt]; exact Nat.mod_eq_of_lt (by have := C.v44Lt; omega)
  have s0 := wVer44_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [csz]; (repeat' split) <;> omega) (by rw [c0]; decide)
    D.value
    (by rw [csz, wadd_neg (14980 + ceil32 sig.length) 4 _ (by decide) (by omega) (by omega),
      wslt_small' (14980 + ceil32 sig.length - 4) 96 (by omega) (by decide)]; (repeat' split) <;> omega)
    (by rw [c4]; decide)
    (by rw [c4, w100, show wadd 100 31 = 131 by decide +kernel, csz,
      wslt_small' 131 (14980 + ceil32 sig.length) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c4, w100, c100]; decide)
    (by rw [c4, w100, c100, csz, show wadd (wadd 100 14787) 32 = 14919 by decide +kernel]; (repeat' split) <;> omega)
    (by rw [c68]; decide)
    (by rw [c68, w14948, show wadd 14948 31 = 14979 by decide +kernel, csz,
      wslt_small' 14979 (14980 + ceil32 sig.length) (by decide) (by omega)]; (repeat' split) <;> omega)
    (by rw [c68, w14948, c14948]; (repeat' split) <;> omega)
    (by rw [c68, w14948, c14948, csz, wadd_of_lt 14948 sig.length (by omega),
      wadd_of_lt (14948 + sig.length) 32 (by omega)]; (repeat' split) <;> omega)
  rw [c4, w100, c100, c68, w14948, c14948, c0, show wadd 100 32 = 132 by decide +kernel,
    show wadd 14948 32 = 14980 by decide +kernel] at s0
  have s1 := wVer44_1 E v44 v65 v87 h44 h65 h87 C 132 sig.length 14980 sig.length 0x24ad318 S (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [cdword_mask2, b1, b2])
    (by rw [hv160, if_neg hv]; decide +kernel)
    (by decide +kernel)
  rw [show wadd (wadd 1 (wadd 132 2)) 64 = 199 by decide +kernel, show wadd 1 (wadd 132 2) = 135 by decide +kernel,
    hv160] at s1
  have r := run_trans s0 (run_trans s1 (run_trans (t1_loop E v44 v65 v87 h44 h65 h87 C 0x5aa0 4 320 4 _ 132 0x39c3 23 0x43c v44 0x52e0 0x820
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c (164 :: 14980 :: 0 :: 32 :: sig.length :: 0x24ad318 :: S)
    rds buf (by decide) 4 0x4a20 199 _ (by decide) (by decide))
    (run_trans (wT1Exit E v44 v65 v87 h44 h65 h87 C 0x5aa0 0x5aa0 4 (199 + 736 * 4) 320 4
    ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) 132 0x39c3 23 0x43c v44 0x52e0 0x820
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c (164 :: 14980 :: 0 :: 32 :: sig.length :: 0x24ad318 :: S)
    _ rds buf (by decide))
    (run_trans (a_loop E v44 v65 v87 h44 h65 h87 C 23 4 320 4 ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
    132 0x39c3 0x43c v44 0x52e0 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c 16
    (164 :: 14980 :: 0 :: 32 :: sig.length :: 0x24ad318 :: S) rds buf (by decide +kernel)
    (by
      intro f hf
      rw [show wsub 256 (wand 23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = 240 by
        decide +kernel, cdword_mask2, b1, b2]
      revert f; decide)
    16 0 0x820 (199 + 736 * 4) _ (by decide) (by decide) (by decide) (by decide))
    (wVExit E v44 v65 v87 h44 h65 h87 C 23 4 (0x820 + 1056 * 16) 320 4
    ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256) (0 + 16) 132 0x39c3 (199 + 736 * 4 + 736 * 16)
    v44 0x52e0 0x820 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c 164 14980 0 32 sig.length 0x24ad318 S _
    rds buf (by decide +kernel) (by decide +kernel))))))
  have hframe : ∀ M, wVExit_mem E M 0x52e0 0x820 14980 0 32 sig.length = frameMem M 0x820 0x52e0 sig.length (cdword E.toEnv.cd 36)
      ((List.range sig.length).map fun i => (E.toEnv.cd (14980 + i)).toNat) := by
    intro M
    unfold wVExit_mem frameMem
    rw [wadd_neg 0x820 160 _ (by decide) (by decide) (by decide), wadd_neg 0x820 128 _ (by decide) (by decide) (by decide),
      wadd_neg 0x820 96 _ (by decide) (by decide) (by decide), wadd_neg 0x820 64 _ (by decide) (by decide) (by decide),
      wadd_neg 0x820 32 _ (by decide) (by decide) (by decide), show wadd 128 0x52e0 = 128 + 0x52e0 by decide +kernel,
      show wadd 0x820 0x52e0 = 0x820 + 0x52e0 by decide +kernel, pad_eq sig.length (by omega),
      wadd_of_lt (0x820 + 0x52e0) (ceil32 sig.length) (by have := ceil32_le sig.length; omega),
      wadd_of_lt (0x820 + 0x52e0) 32 (by decide)]
  rw [hframe, pad_eq sig.length (by omega)] at r
  exact ⟨_, vblob44 _ _, r⟩

/-- The end of `verify` after the call of the verifier, by the answer of the call: the reply word and the
    hash for a reply of 32 bytes, `VerifierCallFailed()` for a reply of another size, the (empty) return
    data of a failed call. -/
def frontOut (r : Option (List Nat)) (h : Nat) : Res :=
  match r with
  | some out => if out.length = 32 then .ret (out ++ wbytes h) else .rev [0xbe, 0xee, 0x77, 0xb7]
  | none => .rev []

/-- The end of `verify` from KECCAK256 on, for a verifier at v, an expanded key of n bytes at pk and a
    signature of s bytes. -/
theorem vend (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (v pk n s : Nat) (hpk : 160 ≤ pk) (hpk' : pk < 2^64)
    (hn : n < 2^64) (hs : s < 2^64) :
    RunEnd5 X ⟨1340, pk :: n :: ceil32 s :: 164 ::
        0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: v :: pk :: 0 :: 32 :: n ::
        0x24ad318 :: S, M, rds⟩ buf
      (frontOut (X.E.toEnv.call v (readMem M (pk - 132) (n + ceil32 s + 164))) (X.keccak (readMem M pk n))) := by
  have hcs := ceil32_le s
  have k := run5_keccak X 1340 1341 rfl pk n (ceil32 s :: 164 ::
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c :: v :: pk :: 0 :: 32 :: n :: 0x24ad318 :: S) M rds buf (C.byte 1340 0x20 (by decide +kernel))
  have h1 := wVHash X.E v44 v65 v87 h44 h65 h87 C (X.keccak (readMem M pk n)) (ceil32 s) 164
    0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7c v pk 0 32 n 0x24ad318 S M rds buf
  rw [wadd_neg pk 132 _ (by decide) (by omega) (by omega), wadd_of_lt n (ceil32 s) (by omega),
    wadd_of_lt (n + ceil32 s) 164 (by omega)] at h1
  have r := run5_trans k (run5_of_run h1)
  have hcode : X.E.toEnv.code 1348 = 0xfa := C.byte 1348 0xfa (by decide +kernel)
  cases hc : X.E.toEnv.call v (readMem M (pk - 132) (n + ceil32 s + 164)) with
  | none =>
    have c := run_call_fail X.E 1348 1349 rfl X.E.toEnv.gas v (pk - 132) (n + ceil32 s + 164) 0 32
      (X.keccak (readMem M pk n) :: 0x24ad318 :: S) M rds buf hcode hc
    have f := wVFail X.E v44 v65 v87 h44 h65 h87 C 0 (X.keccak (readMem M pk n)) 0x24ad318 S M 0 [] (by decide)
      (by simp)
    simp only [List.drop_zero, List.take_nil] at f
    have e : readMem (writeMem M 0 []) 0 0 = [] := rfl
    rw [e] at f
    simp only [frontOut]
    exact run5_end r (run5_end (run5_of_run c) (end5_of_end (by simp) f))
  | some out =>
    have c := run_call X.E 1348 1349 rfl X.E.toEnv.gas v (pk - 132) (n + ceil32 s + 164) 0 32
      (X.keccak (readMem M pk n) :: 0x24ad318 :: S) M rds buf hcode out hc
    simp only [frontOut]
    by_cases hl : out.length = 32
    · rw [if_pos hl]
      have f := wVRet X.E v44 v65 v87 h44 h65 h87 C 1 (X.keccak (readMem M pk n)) 0x24ad318 S
        (writeMem M 0 (out.take 32)) out.length out (by decide) (by rw [hl]; decide)
      have e : readMem (mstore (writeMem M 0 (out.take 32)) 32 (X.keccak (readMem M pk n))) 0 64 =
          out ++ wbytes (X.keccak (readMem M pk n)) := by
        rw [show (64 : Nat) = 32 + 32 from rfl, readMem_add, mstore_wm,
          readMem_disj _ _ _ _ _ (by left; omega), readMem_exact2 _ _ _ _ (by rw [List.length_take, hl]; rfl),
          List.take_of_length_le (by omega), Nat.zero_add, readMem_exact2 _ _ _ _ (wbytes_length _)]
      rw [e] at f
      exact run5_end r (run5_end (run5_of_run c) (end5_of_end (by simp) f))
    · rw [if_neg hl]
      have f := wVLen X.E v44 v65 v87 h44 h65 h87 C 1 (X.keccak (readMem M pk n)) 0x24ad318 S
        (writeMem M 0 (out.take 32)) out.length out (by decide)
        (by intro h0; apply hl; unfold wxor at h0; exact xor_eq_zero' _ _ h0)
      have e : readMem (mstore (writeMem M 0 (out.take 32)) 0 0xbeee77b7) 28 4 = [0xbe, 0xee, 0x77, 0xb7] := by
        rw [mstore_wm, readMem_sub _ _ _ _ _ (by omega) (by rw [wbytes_length]; omega)]
        decide
      rw [e] at f
      exact run5_end r (run5_end (run5_of_run c) (end5_of_end (by simp) f))

/-- **verify on the bytecode, explicit ML-DSA-44 wire keys.** On the pinned bytecode of `ZKNOX_mldsa_wire`
    (deployed with a nonzero ML-DSA-44 verifier `v44`), in the model with KECCAK256 (Evm5), the call
    `verify(wire, digest, sig)` with an explicit ML-DSA-44 wire key (mode 0, full mask, 14787 bytes)
    hashes the expanded key `B = serialize (vkey44 cd)` (the model's `Wire.decode` of the key, `vdecode44`),
    calls `v44` with the canonical calldata of `verify(B, digest, sig)`, and ends as `frontOut` says on the
    answer of that call. -/
theorem verify44_run (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff])
    (hs : sig.length < 2^32) (hv : v44 ≠ 0) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf
      (frontOut (X.E.toEnv.call v44 (verifyInput ((serialize (vkey44 X.E.toEnv.cd)).map UInt8.toNat)
          (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)))
        (X.keccak ((serialize (vkey44 X.E.toEnv.cd)).map UInt8.toNat))) := by
  obtain ⟨M, hM, r⟩ := vrun44 X.E v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hlen hhead hs hv
  have f := vend X v44 v65 v87 h44 h65 h87 C S (frameMem M 0x820 0x52e0 sig.length (cdword X.E.toEnv.cd 36)
    ((List.range sig.length).map fun i => (X.E.toEnv.cd (14980 + i)).toNat)) rds buf v44 0x820 0x52e0 sig.length (by decide) (by decide)
    (by decide) (by omega)
  have hBl : ((serialize (vkey44 X.E.toEnv.cd)).map UInt8.toNat).length = 0x52e0 := by
    rw [List.length_map, vser44_length]
  have hin : readMem (frameMem M 0x820 0x52e0 sig.length (cdword X.E.toEnv.cd 36)
      ((List.range sig.length).map fun i => (X.E.toEnv.cd (14980 + i)).toNat)) (0x820 - 132)
      (0x52e0 + ceil32 sig.length + 164) =
      verifyInput ((serialize (vkey44 X.E.toEnv.cd)).map UInt8.toNat) (digest.val.map UInt8.toNat)
        (sig.map UInt8.toNat) := by
    rw [frame_input _ _ _ _ _ _ (by decide) (by simp), hM, digest_bytes _ digest D.dig,
      cdBytes_sig _ 14980 sig (fun i hi => by have := D.sbody i hi; rw [hlen] at this; exact this),
      verifyInput, hBl, List.length_map]
  rw [frame_key _ _ _ _ _ _ (by decide), hM, hin] at f
  exact run5_end (run5_of_run r) f

/-- The model decodes the same key: `Wire.decode H wire = .ok (.l44, vkey44 cd)`. -/
theorem vdecode44 (H : Xof) (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall E wire digest sig) (hlen : wire.length = 14787) (hhead : wire.take 3 = [0x40, 0xff, 0xff]) :
    Wire.decode H wire = .ok (.l44, vkey44 E.toEnv.cd) := by
  have hb : ∀ i, i < 3 → (E.toEnv.cd (132 + i)).toNat = ([0x40, 0xff, 0xff] : List Nat).getD i 0 := by
    intro i hi
    have e : wire.getD i 0 = (wire.take 3).getD i 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
    rw [D.body i (by omega), e, hhead]
    match i, hi with
    | 0, _ => rfl
    | 1, _ => rfl
    | 2, _ => rfl
  have hw := cdBytes_wire132 E.toEnv.cd wire D.body
  rw [hlen] at hw
  rw [← hw]
  exact decode44 H (shift64 E.toEnv.cd) (hb 0 (by decide)) (hb 1 (by decide)) (hb 2 (by decide))

end MLDSA.KS.Wire
