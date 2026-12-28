/- SPDX-License-Identifier: MIT
   L12d: the response decoder of the generic ML-DSA-65 forward kernel IS KS's decoder.

   On 644 bytes of calldata (four bytes, then the 640 bytes of one polynomial of the response, 256 fields of 20
   bits), the generic forward kernel runs bytes [0, 3820) exactly as KS's forward kernel (tests/generic/forward65.hex
   = fast/forward.hex on [8, 3817), L12): the size test, KS's straight-line decoder `decOps` (bytes [9, 3816)), and a
   JUMPI to the rejection, whose address is 19116 here (KS: kb + 9993). `fwd65_dec`:
   - when every field lies in [197, 2^20 - 197] (`ZRange`, the ML-DSA-65 bound on the response), the kernel reaches
     the JUMPDEST of its NTT body (3820) with the 64 input words of KS's body (`inWordOf (vOf cd)`, in KS's bounds,
     congruent to the coefficients 2^19 - field modulo q): KS's hypotheses of `fwd_body`;
   - otherwise it returns the word 1.
   The NTT body itself ([3820, 19116), 3080 returned bytes) differs from KS's after byte 6638 (L12). -/
import L12d.FwdHint65
import MLDSA.KS.Dec.Kernel
set_option autoImplicit false

namespace L12d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Dec MLDSA.KS.Fwd
open MLDSA.KS.Inv (eqNL eqNL_eq)

set_option maxRecDepth 1000000 in
theorem dec_bytes : fwdSlice 0 ((assemble (entryOps 9123)).map UInt8.toNat) = true ∧ fwdSlice 8 [0x57] = true ∧
    fwdSlice 9 decB = true ∧ fwdSlice 3816 ((assemble [Op.push 2 19116]).map UInt8.toNat) = true ∧
    fwdSlice 3819 [0x57] = true ∧ fwdSlice 3820 [0x5b] = true ∧ 3820 ∈ fwd65JD ∧
    fwdSlice 19116 [0x5b] = true ∧ 19116 ∈ fwd65JD ∧ fwdSlice 19117 ((assemble rejectOps).map UInt8.toNat) = true ∧
    fwdSlice 19124 [0xf3] = true := by decide +kernel

/-- **The generic forward kernel on one polynomial of the response, up to its NTT body.** -/
theorem fwd65_dec (E : Env3) (F : FwdCode65 E) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd →
      Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.run ⟨3820, decStk S, mstoreAll mem (decStores E.toEnv.cd), rds⟩, 2080) ∧
      (∀ n, n < 64 → wordAt (mstoreAll mem (decStores E.toEnv.cd)) (32 * (n + 1)) = inWordOf (vOf E.toEnv.cd) n) ∧
      (∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ vOf E.toEnv.cd n i ∧ vOf E.toEnv.cd n i ≤ hiRow.getD (n / 8) 0) ∧
      (∀ n, n < 64 → ∀ i, i < 4 → vOf E.toEnv.cd n i % 8380417 = (zcoef E.toEnv.cd (4 * n + i) : Int) % 8380417)) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11⟩ := dec_bytes
  obtain ⟨hcode, hplain, hlen⟩ := dec_code
  have hasm := eqNL_eq _ _ hcode
  have s1 := reach3_seg E (entryOps 9123) (entry_plain 9123 (by omega)) 0 S mem rds 0 _ _ 0 (F.at _ _ b1)
    (entry_run E 9123 S mem)
  rw [show (assemble (entryOps 9123)).length = 8 from rfl, hsz, show wxor 644 644 = 0 from by decide] at s1
  have s2 := reach3_step (st3_jumpi_no E (0 + 8) (9123 + 10002) S mem rds 0 (F.byte _ _ b2))
  have s3 := reach3_seg E decOps (seg3OK_sound decOps hplain) (0 + 8 + 1) S mem rds 0 _ _ 2080
    (by rw [hasm]; exact F.at _ _ b3) (dec_run E S mem)
  rw [asm_length _ _ hasm, hlen, show 0 + 8 + 1 + 3807 = 3816 by omega] at s3
  have s4 := reach3_seg E [Op.push 2 19116] (push_plain _ (by omega)) 3816
    (wand MASKF (accE E.toEnv.cd) :: decStk S) (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 _ _ 2080
    (F.at _ _ b4) (push_run E _ _ _ 2080)
  rw [show (assemble [Op.push 2 19116]).length = 3 from rfl, show 3816 + 3 = 3819 by omega] at s4
  have pre := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  have hflag := flag_zero E.toEnv.cd hz
  constructor
  · intro hrange
    have s5 := reach3_step (st3_jumpi_no E 3819 19116 (decStk S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 (F.byte _ _ b5))
    rw [show wand MASKF (accE E.toEnv.cd) = 0 from hflag.mpr hrange] at pre
    exact ⟨reach3_trans pre s5,
      fun n hn => by rw [dec_read _ _ n hn (by rw [sval_eq _ hz n hn]; exact wsub_lt _ _), store_in _ hz n hn],
      fun n hn i _ => vOf_bounds _ n hn i, fun n _ i _ => vOf_cong _ n i⟩
  · intro hrange
    have hne : wand MASKF (accE E.toEnv.cd) ≠ 0 := fun h => hrange (hflag.mp h)
    have s5 := reach3_step (st3_jumpi_yes E 3819 19116 _ (decStk S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 (F.byte _ _ b5) hne (F.jd _ b9))
    have s6 := reach3_step (st3_jumpdest E 19116 (decStk S) (mstoreAll mem (decStores E.toEnv.cd)) rds 2080
      (F.byte _ _ b8))
    have s7 := reach3_seg E rejectOps (seg3OK_sound rejectOps (by decide)) (19116 + 1) (decStk S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 _ _ 2080 (F.at _ _ b10) (reject_run E _ _ 2080 rfl)
    rw [show (assemble rejectOps).length = 7 from rfl, show 19116 + 1 + 7 = 19124 by omega] at s7
    have s8 := reach3_step (st3_return E 19124 0 32 (decStk S)
      (mstore (mstoreAll mem (decStores E.toEnv.cd)) 0 1) rds 2080 (F.byte _ _ b11))
    rw [reject_bytes] at s8
    exact ⟨_, reach3_trans pre (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 s8)))⟩

end L12d
