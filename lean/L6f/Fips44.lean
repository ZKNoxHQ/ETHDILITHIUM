/- SPDX-License-Identifier: MIT
   L6f: **expandKey on the mode-1 wire key of a FIPS 204 public key (ML-DSA-44)**, for every valid transport
   whose t1 is in the 10-bit form of FIPS 204 (`plan.fipsT1 = true`), explicit or derived polynomials of Â. -/
import L6f.Expand44F
import L6d.VFront44

set_option autoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 200000
set_option linter.unusedSimpArgs false

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

theorem headerBytes_injT (p : Level) (m1 m2 : Nat) (h1 : m1 < 256 ^ ((p.k * p.l + 7) / 8))
    (h2 : m2 < 256 ^ ((p.k * p.l + 7) / 8)) (h : Wire.headerBytes p true m1 = Wire.headerBytes p true m2) :
    m1 = m2 := by
  unfold Wire.headerBytes at h
  have h' := List.append_cancel_left h
  rw [← Wire.big_emitBE _ _ h1, ← Wire.big_emitBE _ _ h2, h']

/-- A wire key that the model decodes, of mode 1 and a mask that is not full, holds at least the header,
    rho, tr and t1. -/
theorem decode_m1_length_ge (H : Xof) (p : Level) (mask : Nat) (hm : mask < 2 ^ (p.k * p.l))
    (hfull : mask ≠ 2 ^ (p.k * p.l) - 1) (wire : Bytes)
    (hh : wire.take (1 + (p.k * p.l + 7) / 8) = Wire.headerBytes p true mask)
    (v : Level × Key) (hd : Wire.decode H wire = .ok v) :
    1 + (p.k * p.l + 7) / 8 + 32 + 64 + 320 * p.k ≤ wire.length := by
  have hlen : (Wire.headerBytes p true mask).length = 1 + (p.k * p.l + 7) / 8 := by
    unfold Wire.headerBytes; rw [List.length_append, Wire.emitBE_length]; rfl
  have hw : wire = Wire.headerBytes p true mask ++ wire.drop (1 + (p.k * p.l + 7) / 8) := by
    rw [← hh, List.take_append_drop]
  have hwl : wire.length = 1 + (p.k * p.l + 7) / 8 + (wire.drop (1 + (p.k * p.l + 7) / 8)).length := by
    rw [List.length_drop]
    have := congrArg List.length hh
    rw [List.length_take, hlen] at this
    omega
  generalize hr : wire.drop (1 + (p.k * p.l + 7) / 8) = rest at hw hwl
  unfold Wire.decode at hd
  rw [hw, Wire.header_bytes _ _ _ _ hm] at hd
  simp only [Wire.andThen] at hd
  unfold Wire.seed at hd
  rw [if_neg hfull] at hd
  obtain ⟨rho, r0, h0, hd⟩ := Wire.andThen_ok hd
  obtain ⟨tr, r1, h1, h2⟩ := Wire.andThen_ok hd
  obtain ⟨t, r2, h3, _⟩ := Wire.andThen_ok h2
  have e0 := Wire.take_len h0
  have e1 := Wire.take_len h1
  have e2 := Wire.many_len _ 320 p.k 0 r1 t r2 (fun g bs' x r' _ _ hg => by
    simp only [if_true] at hg; exact polyT1_len hg) h3
  rw [hwl, e0, e1, e2]
  omega

/-- The shape of a mode-1 ML-DSA-44 wire key at 68 in the calldata of `expandKey`. -/
theorem shape44M1 (E : Env3) (wire : Bytes) (D : ExpandCall E wire) (mask : Nat) (hn : 3 ≤ wire.length)
    (hhead : wire.take 3 = Wire.headerBytes .l44 true mask) (hm : mask < 2^16) :
    wire.take 1 = [0x41] ∧ (E.toEnv.cd 68).toNat = 0x41 ∧ mask44 E.toEnv.cd = mask := by
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  have h3 : Wire.cdBytes E.toEnv.cd 68 3 = wire.take 3 := by
    rw [← hw, show wire.length = 3 + (wire.length - 3) by omega, cdBytes_add,
      List.take_left' (Wire.cdBytes_length _ _ _)]
  rw [hhead] at h3
  have h1 : wire.take 1 = [0x41] := by
    rw [show wire.take 1 = (wire.take 3).take 1 by rw [List.take_take]; rfl, hhead]
    rfl
  have h0 : (E.toEnv.cd 68).toNat = 0x41 := by
    have e : wire.getD 0 0 = (wire.take 1).getD 0 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, show 0 < 1 from Nat.one_pos, if_true]
    rw [show (68 : Nat) = 68 + 0 from rfl, D.body 0 (by omega), e, h1]
    rfl
  refine ⟨h1, h0, ?_⟩
  have hh := header44M1 E.toEnv.cd h0
  rw [h3] at hh
  exact headerBytes_injT .l44 _ _ (Nat.lt_of_lt_of_le (mask44_lt _) (by decide)) (Nat.lt_of_lt_of_le hm (by decide)) hh.symm

/-- **expandKey on the mode-1 wire key of a FIPS 204 public key (ML-DSA-44).** For a public key `pk` whose
    expanded key is `key` (`expandFront` with the SHAKE of nist-lean), and every valid transport `plan` whose
    t1 is in the 10-bit form of FIPS 204, the call `expandKey(Wire.encode .l44 (fips x y) pk key plan)` on the
    pinned bytecode returns the ABI encoding of `serialize key`. When the mask has a clear bit, the SHAKE
    helper is Keccak-f[1600] (`hperm`), the memory holds bytes and the calldata reads zero past its end. -/
theorem expandKey44_mode1_fips (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (x y : Nat) (hx : 255 ≤ x)
    (pk : Bytes) (key : Key) (hpk : pk.length = Level.l44.pkBytes) (hk : expandFront .l44 (fips x y) pk = some key)
    (plan : Wire.Plan) (hT : plan.fipsT1 = true) (hpv : plan.Valid .l44 (fips x y) (pk.take 32))
    (D : ExpandCall E (Wire.encode .l44 (fips x y) pk key plan))
    (hv : wand v44 0xffffffffffffffffffffffffffffffffffffffff ≠ 0)
    (hmem : ∀ x, mem x < 256) (hz : ∀ i, i < 800 → E.toEnv.cd (E.cdsize + i) = 0)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call ((wand h44 0xffffffffffffffffffffffffffffffffffffffff) % 2^256)
      (encState T) = some (encState (keccakF T))) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes (serialize key).length ++ (serialize key).map UInt8.toNat))) := by
  have hdec := Wire.decode_encode .l44 (fips x y) pk key plan hpk hk (fips_length x y 64 pk) hpv
  have hhead := L6d.encode_take .l44 (fips x y) pk key plan 3 rfl
  rw [hT] at hhead
  replace hhead : (Wire.encode .l44 (fips x y) pk key plan).take 3 =
      Wire.headerBytes .l44 true (Wire.maskOf 16 plan.blocks) := hhead
  have hm : Wire.maskOf 16 plan.blocks < 2^16 := Wire.maskOf_lt _ _
  have hn3 : 3 ≤ (Wire.encode .l44 (fips x y) pk key plan).length := by
    have := congrArg List.length hhead
    rw [List.length_take, show (Wire.headerBytes .l44 true (Wire.maskOf 16 plan.blocks)).length = 3 by
      unfold Wire.headerBytes; rw [List.length_append, Wire.emitBE_length]; rfl] at this
    omega
  obtain ⟨h1, h0, hmk⟩ := shape44M1 E _ D _ hn3 hhead hm
  by_cases hfull : Wire.maskOf 16 plan.blocks = 2^16 - 1
  · have hlen := decode_m1full_length (fips x y) .l44 _ (by show List.take 3 _ = Wire.headerBytes .l44 true (2^16-1); rw [← hfull]; exact hhead) _ hdec
    obtain ⟨B, hB, r⟩ := expandKey44_mode1_full E v44 v65 v87 h44 h65 h87 C S mem rds buf (fips x y) _ D hlen h1
      (by rw [hmk, hfull]) hv hmem
    unfold Wire.expand at hB
    rw [hdec] at hB
    cases hB
    exact r
  · have hmask : mask44 E.toEnv.cd ≠ 0xffff := by rw [hmk]; exact hfull
    have hn1 := decode_m1_length_ge (fips x y) .l44 _ hm hfull _ hhead _ hdec
    have hw := cdBytes_wire E.toEnv.cd _ D.body
    have hd := hdec
    rw [← hw] at hd
    obtain ⟨hcnt, hend⟩ := decode44M1_inv x y hx E.toEnv.cd _ h0 hmask (by simp only [Level.k, Level.l] at hn1; omega)
      _ _ hd
    have hsmall : (Wire.encode .l44 (fips x y) pk key plan).length < 2^32 := by
      have := L6d.ptrAt_le E.toEnv.cd (T44 E.toEnv.cd) 4 (mbit (mask44 E.toEnv.cd)) 16 0 1447
      unfold P44M1 at hend; omega
    obtain ⟨B, hB, r⟩ := expandKey44_mode1_derived E v44 v65 v87 h44 h65 h87 C S mem rds buf x y hx _ D hsmall h1
      hmask hcnt hend hv hmem hz hperm
    unfold Wire.expand at hB
    rw [hdec] at hB
    cases hB
    exact r

end L6f
