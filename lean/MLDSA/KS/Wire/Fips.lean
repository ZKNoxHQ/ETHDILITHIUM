/- SPDX-License-Identifier: MIT
   expandKey on the explicit wire key of a FIPS 204 public key, at the three levels: with
   `Wire.decode_encode`, the bytes that the bytecode returns are `serialize` of `expandFront`. -/
import MLDSA.KS.Wire.Expand65
import MLDSA.KS.Wire.Expand87
import MLDSA.Blob
namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The transport in which every polynomial of Â is explicit and t1 is in 23-bit fields. -/
def explicitPlan : Wire.Plan := ⟨false, fun _ => none⟩

theorem explicitPlan_valid (p : Level) (H : Xof) (rho : Bytes) : explicitPlan.Valid p H rho :=
  ⟨fun _ _ h => (nomatch h), fun _ _ h => (nomatch h)⟩

theorem flatMap_len (f : Nat → Bytes) (w : Nat) (h : ∀ i, (f i).length = w) :
    ∀ n, ((List.range n).flatMap f).length = w * n := by
  intro n
  induction n with
  | zero => rfl
  | succ n ih => rw [List.range_succ, List.flatMap_append, List.length_append, ih]; simp [h]; rw [Nat.mul_succ]

theorem encode_explicit (p : Level) (H : Xof) (pk : Bytes) (key : Key)
    (hfull : Wire.maskOf (p.k * p.l) explicitPlan.blocks = 2 ^ (p.k * p.l) - 1) :
    Wire.encode p H pk key explicitPlan = Wire.headerBytes p false (2 ^ (p.k * p.l) - 1) ++
      (key.tr ++ (((List.range p.k).flatMap fun i => Wire.encodeT pk key false i) ++
        ((List.range (p.k * p.l)).flatMap fun f => Wire.encodeA H p (pk.take 32) key explicitPlan.blocks f))) := by
  unfold Wire.encode
  rw [hfull, if_pos rfl, List.nil_append]
  rfl

theorem encode_rest_length (p : Level) (H : Xof) (pk : Bytes) (key : Key) (htr : key.tr.length = 64) :
    (key.tr ++ (((List.range p.k).flatMap fun i => Wire.encodeT pk key false i) ++
        ((List.range (p.k * p.l)).flatMap fun f => Wire.encodeA H p (pk.take 32) key explicitPlan.blocks f))).length =
      64 + (736 * p.k + 736 * (p.k * p.l)) := by
  rw [List.length_append, List.length_append, htr,
    flatMap_len _ 736 (fun i => by unfold Wire.encodeT; rw [if_neg (by decide), Wire.pack23_length]),
    flatMap_len _ 736 (fun f => by unfold Wire.encodeA explicitPlan; simp only []; rw [Wire.pack23_length])]

/-- **expandKey on the explicit wire key of a FIPS 204 public key (ML-DSA-44).** For a public key `pk`
    whose expanded key is `key` (`expandFront`), the call `expandKey(Wire.encode .l44 H pk key explicitPlan)`
    on the pinned bytecode returns the ABI encoding of `serialize key`: the expanded key that the verifier
    contracts take, as `decode_encode` says the model of Wire.lean rebuilds it. -/
theorem expandKey44_fips (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (H : Xof) (pk : Bytes) (key : Key)
    (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 H pk = some key)
    (hh : (H.hash pk 64).length = 64)
    (D : ExpandCall E (Wire.encode .l44 H pk key explicitPlan))
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes (serialize key).length ++ (serialize key).map UInt8.toNat))) := by
  have hdec := Wire.decode_encode .l44 H pk key explicitPlan hpk hk hh (explicitPlan_valid _ _ _)
  have htr := (expanded_layout .l44 H pk key hh hk).digest
  have he := encode_explicit .l44 H pk key (by decide)
  have hlen : (Wire.encode .l44 H pk key explicitPlan).length = 14787 := by
    rw [he, List.length_append, encode_rest_length _ _ _ _ htr]
    rfl
  have hhead : (Wire.encode .l44 H pk key explicitPlan).take 3 = [0x40, 0xff, 0xff] := by
    rw [he, List.take_left' (by rfl)]
    decide
  obtain ⟨B, hB, r⟩ := expandKey44_explicit E v44 v65 v87 h44 h65 h87 C S mem rds buf H _ D hlen hhead hv
  unfold Wire.expand at hB
  rw [hdec] at hB
  cases hB
  exact r


/-- **expandKey on the explicit wire key of a FIPS 204 public key (ML-DSA-65).** For a public key `pk`
    whose expanded key is `key` (`expandFront`), the call `expandKey(Wire.encode .l65 H pk key explicitPlan)`
    on the pinned bytecode returns the ABI encoding of `serialize key`: the expanded key that the verifier
    contracts take, as `decode_encode` says the model of Wire.lean rebuilds it. -/
theorem expandKey65_fips (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (H : Xof) (pk : Bytes) (key : Key)
    (hpk : pk.length = Level.l65.pkBytes) (hk : expandFront .l65 H pk = some key)
    (hh : (H.hash pk 64).length = 64)
    (D : ExpandCall E (Wire.encode .l65 H pk key explicitPlan))
    (hv : wand v65 0xffffffffffffffffffffffffffffffffffffffff ≠ 0) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes (serialize key).length ++ (serialize key).map UInt8.toNat))) := by
  have hdec := Wire.decode_encode .l65 H pk key explicitPlan hpk hk hh (explicitPlan_valid _ _ _)
  have htr := (expanded_layout .l65 H pk key hh hk).digest
  have he := encode_explicit .l65 H pk key (by decide)
  have hlen : (Wire.encode .l65 H pk key explicitPlan).length = 26565 := by
    rw [he, List.length_append, encode_rest_length _ _ _ _ htr]
    rfl
  have hhead : (Wire.encode .l65 H pk key explicitPlan).take 5 = Wire.headerBytes .l65 false 0x3fffffff := by
    rw [he, List.take_left' (by rfl)]
    rfl
  obtain ⟨B, hB, r⟩ := expandKey65_explicit E v44 v65 v87 h44 h65 h87 C S mem rds buf H _ D hlen hhead hv
  unfold Wire.expand at hB
  rw [hdec] at hB
  cases hB
  exact r


/-- **expandKey on the explicit wire key of a FIPS 204 public key (ML-DSA-87).** For a public key `pk`
    whose expanded key is `key` (`expandFront`), the call `expandKey(Wire.encode .l87 H pk key explicitPlan)`
    on the pinned bytecode returns the ABI encoding of `serialize key`: the expanded key that the verifier
    contracts take, as `decode_encode` says the model of Wire.lean rebuilds it. -/
theorem expandKey87_fips (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (H : Xof) (pk : Bytes) (key : Key)
    (hpk : pk.length = Level.l87.pkBytes) (hk : expandFront .l87 H pk = some key)
    (hh : (H.hash pk 64).length = 64)
    (D : ExpandCall E (Wire.encode .l87 H pk key explicitPlan))
    (hv : wand v87 0xffffffffffffffffffffffffffffffffffffffff ≠ 0) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes (serialize key).length ++ (serialize key).map UInt8.toNat))) := by
  have hdec := Wire.decode_encode .l87 H pk key explicitPlan hpk hk hh (explicitPlan_valid _ _ _)
  have htr := (expanded_layout .l87 H pk key hh hk).digest
  have he := encode_explicit .l87 H pk key (by decide)
  have hlen : (Wire.encode .l87 H pk key explicitPlan).length = 47176 := by
    rw [he, List.length_append, encode_rest_length _ _ _ _ htr]
    rfl
  have hhead : (Wire.encode .l87 H pk key explicitPlan).take 8 = Wire.headerBytes .l87 false 0xffffffffffffff := by
    rw [he, List.take_left' (by rfl)]
    rfl
  obtain ⟨B, hB, r⟩ := expandKey87_explicit E v44 v65 v87 h44 h65 h87 C S mem rds buf H _ D hlen hhead hv
  unfold Wire.expand at hB
  rw [hdec] at hB
  cases hB
  exact r

end MLDSA.KS.Wire
