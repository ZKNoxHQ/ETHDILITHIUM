/- SPDX-License-Identifier: MIT
   L6c: expandKey on every ML-DSA-44 wire key of mode 0 with a clear bit in its mask that the model of
   Wire.lean accepts (`expandKey44_model`): the bytecode returns the ABI encoding of the bytes of the
   model. The shape hypotheses of `expandKey44_derived` (count bytes, length) follow from the success of
   the model (`decode44_inv`). -/
import L6c.Expand44D
import L6c.Inv

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem decode44_inv (a c : Nat) (ha : 255 ≤ a) (cd : Nat → UInt8) (n : Nat)
    (h0 : (cd 68).toNat = 0x40) (hmask : mask44 cd ≠ 0xffff) (hn : 3043 ≤ n) (p : Level) (key : Key)
    (h : Wire.decode (fips a c) (Wire.cdBytes cd 68 n) = .ok (p, key)) :
    (∀ j, j < 16 → mbit (mask44 cd) j = false → (cd (P44 cd j)).toNat ≠ 0) ∧ P44 cd 16 = 68 + n := by
  obtain ⟨m, rfl⟩ : ∃ m, n = 3043 + m := ⟨n - 3043, by omega⟩
  have hw : Wire.cdBytes cd 68 (3043 + m) = Wire.headerBytes .l44 false (mask44 cd) ++ (Wire.cdBytes cd 71 32 ++
      (Wire.cdBytes cd 103 64 ++ (((List.range 4).flatMap fun i => Wire.cdBytes cd (167 + 736 * i) 736) ++
      (Wire.cdBytes cd 3111 m ++ [])))) := by
    rw [show 3043 + m = 3 + (32 + (64 + (736 * 4 + m))) by omega,
      cdBytes_add, cdBytes_add, cdBytes_add, cdBytes_add, cdBytes_flat, header44 cd h0, List.append_nil]
  simp only [List.append_nil] at hw
  unfold Wire.decode at h
  rw [hw, Wire.header_bytes _ _ _ _ (Nat.lt_of_lt_of_le (mask44_lt cd) (by decide))] at h
  dsimp only [Wire.andThen] at h
  unfold Wire.seed at h
  rw [if_neg (show ¬ (mask44 cd = 2 ^ (Level.l44.k * Level.l44.l) - 1) by intro h'; apply hmask; rw [h']; decide)] at h
  rw [Wire.take_append _ _ 32 (Wire.cdBytes_length _ _ _)] at h
  simp only [Wire.andThen] at h
  rw [Wire.take_append _ _ 64 (Wire.cdBytes_length _ _ _),
    show Level.l44.k * Level.l44.l = 16 from rfl, show Level.l44.k = 4 from rfl] at h
  simp only [Wire.andThen] at h
  rw [many_poly23 cd 167 4 _ (fun f r _ => by simp)] at h
  simp only [Wire.andThen] at h
  cases hq : Wire.many (Wire.polyA (fips a c) (Wire.cdBytes cd 71 32) .l44 (mask44 cd)) 0 16
      (Wire.cdBytes cd 3111 m) with
  | error e => rw [hq] at h; cases h
  | ok v =>
    obtain ⟨xs, rest⟩ := v
    rw [hq] at h
    simp only [Wire.andThen] at h
    have hr0 : rest.length = 0 := by
      by_cases hne : rest.length = 0
      · exact hne
      · rw [if_neg hne] at h; cases h
    obtain ⟨hc, hle, hr⟩ := many_polyA_inv a c ha (Wire.cdBytes cd 71 32) (by simp [Wire.cdBytes]) cd .l44
      (mask44 cd) 16 0 3111 m xs rest (fun j hj => by simp only [Level.l]; omega) hq
    simp only [show Level.l44.l = 4 from rfl, Nat.zero_add] at hc hle hr
    refine ⟨fun j hj hb => hc j hj hb, ?_⟩
    rw [hr, Wire.cdBytes_length] at hr0
    unfold P44 T44
    omega

/-- **expandKey on ML-DSA-44 wire keys that the model accepts.** On the pinned bytecode, a call
    `expandKey(wire)` with a wire key of mode 0 whose mask has a clear bit, that holds t1
    (3043 bytes at least) and that the model of Wire.lean expands to `(p, B)` with the XOF
    `fips a c` (a ≥ 255), returns the ABI encoding of `B`, and `p` is ML-DSA-44. -/
theorem expandKey44_model (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (a c : Nat) (ha : 255 ≤ a) (wire : Bytes)
    (D : ExpandCall E wire) (hsmall : wire.length < 2^32) (hlen : 3043 ≤ wire.length)
    (hmode : wire.take 1 = [0x40]) (hmask : mask44 E.toEnv.cd ≠ 0xffff)
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T)))
    (p : Level) (B : Bytes) (hB : Wire.expand (fips a c) wire = .ok (p, B)) :
    p = .l44 ∧ RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes B.length ++ B.map UInt8.toNat))) := by
  have h0 : (E.toEnv.cd 68).toNat = 0x40 := by
    have e : wire.getD 0 0 = (wire.take 1).getD 0 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, show 0 < 1 from Nat.one_pos, if_true]
    rw [show (68 : Nat) = 68 + 0 from rfl, D.body 0 (by omega), e, hmode]
    rfl
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  have hB' := hB
  unfold Wire.expand at hB'
  cases hd : Wire.decode (fips a c) wire with
  | error e => rw [hd] at hB'; cases hB'
  | ok v =>
    obtain ⟨p', key⟩ := v
    rw [← hw] at hd
    obtain ⟨hcnt, hend⟩ := decode44_inv a c ha E.toEnv.cd wire.length h0 hmask hlen p' key hd
    obtain ⟨B', hB2, r⟩ := expandKey44_derived E v44 v65 v87 h44 h65 h87 C S mem rds buf a c ha wire D hsmall hmode
      hmask hcnt hend hv hmem hz hperm
    rw [hB] at hB2
    injection hB2 with hB2
    injection hB2 with hp hBB
    rw [hBB]
    exact ⟨hp, r⟩

end L6c
