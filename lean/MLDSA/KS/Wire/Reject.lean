/- SPDX-License-Identifier: MIT
   L6b: the reject paths of the wire front end on the bytecode, for all levels, composed from pc 0.

   `WireReject v44 v65 v87 wire` lists the wire keys that `_expand` refuses without reading t1 or Â values:
   * `level`: an empty key or level bits 0;
   * `mode`: a key of a level whose mode is above 1, or whose verifier address is zero;
   * `explicit`: a key with the header of an explicit key (mode 0, full mask) of another length than
     `explicitLen p`, with a nonzero verifier.

   * `expandKey_reject`, `verify_reject`: on these keys, `expandKey(bytes)` and `verify(bytes,bytes32,bytes)`
     revert with `BadWireKey()` (selector 0xf2208b09) on the bytecode; `verify` does so before KECCAK256 and before
     any STATICCALL.
   * `wireReject_model`: the model `Wire.decode` refuses these keys (verifiers nonzero, which is the deployment
     case: `WireReject 1 1 1 wire`).
   * `verify_reject_noaccept`: on these keys, `verify` returns nothing at all, so in particular never the
     accept word of `frontOut`. -/
import MLDSA.KS.Wire.Reject44
import MLDSA.KS.Wire.Reject65
import MLDSA.KS.Wire.Reject87

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The verifier address of a level. -/
def vSel (v44 v65 v87 : Nat) : Level → Nat
  | .l44 => v44
  | .l65 => v65
  | .l87 => v87

/-- The wire keys that `_expand` refuses on its header (see the module doc). -/
inductive WireReject (v44 v65 v87 : Nat) (wire : Bytes) : Prop
  | level (h : ∀ b, wire.head? = some b → b.toNat / 64 = 0)
  | mode (p : Level) (b : UInt8) (rest : Bytes) (hw : wire = b :: rest) (hb : b.toNat / 64 = Wire.code p)
      (hm : b.toNat % 64 > 1 ∨ vSel v44 v65 v87 p = 0)
  | explicit (p : Level) (hh : wire.take (1 + (p.k * p.l + 7) / 8) = Wire.headerBytes p false (2 ^ (p.k * p.l) - 1))
      (hne : wire.length ≠ Wire.explicitLen p) (hv : vSel v44 v65 v87 p ≠ 0)

/-- From the entry of `_expand`, with the key at `off` in the calldata: the keys of `WireReject` revert with
    `BadWireKey()`. -/
theorem rej_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire) (hoff : off + wire.length < 2^32)
    (R : WireReject v44 v65 v87 wire) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  cases R with
  | level h => exact rej_level_at E v44 v65 v87 h44 h65 h87 C off wire y2 y3 y4 y5 S M rds buf hM K h
  | mode p b rest hw hb hm =>
    cases p with
    | l44 => exact rej_mode44_at E v44 v65 v87 h44 h65 h87 C off wire y2 y3 y4 y5 S M rds buf hM K b rest hw hb hm
    | l65 => exact rej_mode65_at E v44 v65 v87 h44 h65 h87 C off wire y2 y3 y4 y5 S M rds buf hM K b rest hw hb hm
    | l87 => exact rej_mode87_at E v44 v65 v87 h44 h65 h87 C off wire y2 y3 y4 y5 S M rds buf hM K b rest hw hb hm
  | explicit p hh hne hv =>
    cases p with
    | l44 =>
      by_cases hn : wire.length < 3011
      · exact rej_len44_at E v44 v65 v87 h44 h65 h87 C off wire y2 y3 y4 y5 S M rds buf hM K hh hn (by omega) hv
      · exact rej_end44_at E v44 v65 v87 h44 h65 h87 C off wire y2 y3 y4 y5 S M rds buf hM K hh (by omega)
          (fun h => hne (by rw [h]; rfl)) hoff hv
    | l65 =>
      by_cases hn : wire.length < 4485
      · exact rej_len65_at E v44 v65 v87 h44 h65 h87 C off wire y2 y3 y4 y5 S M rds buf hM K hh hn (by omega) hv
      · exact rej_end65_at E v44 v65 v87 h44 h65 h87 C off wire y2 y3 y4 y5 S M rds buf hM K hh (by omega)
          (fun h => hne (by rw [h]; rfl)) hoff hv
    | l87 =>
      by_cases hn : wire.length < 5960
      · exact rej_len87_at E v44 v65 v87 h44 h65 h87 C off wire y2 y3 y4 y5 S M rds buf hM K hh hn (by omega) hv
      · exact rej_end87_at E v44 v65 v87 h44 h65 h87 C off wire y2 y3 y4 y5 S M rds buf hM K hh (by omega)
          (fun h => hne (by rw [h]; rfl)) hoff hv

/-- **expandKey on the bytecode, rejected keys**: `expandKey(wire)` reverts with `BadWireKey()`. -/
theorem expandKey_reject (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (D : ExpandCall E wire)
    (hn : wire.length + 68 < 2^32) (R : WireReject v44 v65 v87 wire) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.rev badKeyOut) :=
  run_end (expand_entry E v44 v65 v87 h44 h65 h87 C S mem rds buf wire D (by omega))
    (rej_at E v44 v65 v87 h44 h65 h87 C 68 wire _ _ _ _ S _ rds buf (by rw [rd_same]) D.body (by omega) R)

/-- **verify on the bytecode, rejected keys**: `verify(wire, digest, sig)` reverts with `BadWireKey()`
    before hashing the key and before calling any verifier. -/
theorem verify_reject (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hn : wire.length + 132 < 2^32) (hs : sig.length < 2^32)
    (R : WireReject v44 v65 v87 wire) :
    RunEnd5 X ⟨0, S, mem, rds⟩ buf (.rev badKeyOut) :=
  end5_of_end (by intro h; cases h)
    (run_end (verify_entry X.E v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D (by omega) hs)
      (rej_at X.E v44 v65 v87 h44 h65 h87 C 132 wire _ _ _ _ _ _ rds buf (by rw [rd_same]) D.body (by omega) R))

/-- On a rejected key, the end of `verify` is the revert and no other: it never returns (so never accepts). -/
theorem verify_reject_noaccept (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hn : wire.length + 132 < 2^32) (hs : sig.length < 2^32)
    (R : WireReject v44 v65 v87 wire) (r : Res) (hr : RunEnd5 X ⟨0, S, mem, rds⟩ buf r) (hh : Halted r) :
    r = .rev badKeyOut :=
  end5_unique hr (verify_reject X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hn hs R) hh trivial

/-- In particular `verify` on a rejected key never ends as the front end of an accepted signature. -/
theorem verify_reject_not_front (X : Env5) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode X.E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (D : VerifyCall X.E wire digest sig) (hn : wire.length + 132 < 2^32) (hs : sig.length < 2^32)
    (R : WireReject v44 v65 v87 wire) (out : List Nat) (hr : RunEnd5 X ⟨0, S, mem, rds⟩ buf (.ret out)) : False := by
  have := verify_reject_noaccept X v44 v65 v87 h44 h65 h87 C S mem rds buf wire digest sig D hn hs R _ hr trivial
  cases this

/-- **The model refuses the same keys** (with nonzero verifiers, `WireReject 1 1 1`). -/
theorem wireReject_model (H : Xof) (wire : Bytes) (R : WireReject 1 1 1 wire) :
    ∀ v, Wire.decode H wire ≠ .ok v := by
  intro v hd
  cases R with
  | level h => rw [Wire.decode_level H wire h] at hd; cases hd
  | mode p b rest hw hb hm =>
    have hm' : b.toNat % 64 > 1 := by
      rcases hm with hm | hm
      · exact hm
      · cases p <;> simp [vSel] at hm
    have hl : Wire.levelOf (b.toNat / 64) ≠ none := by
      rw [hb]; cases p <;> simp [Wire.code, Wire.levelOf]
    rw [hw, Wire.decode_mode H b rest hl hm'] at hd; cases hd
  | explicit p hh hne hv => exact hne (Wire.decode_explicit_length H p wire hh v hd)

end MLDSA.KS.Wire
