/- SPDX-License-Identifier: MIT
   L17c: the generic ML-DSA-44 forward kernel from byte 0 to RETURN on a response polynomial, and `fwdSpec44`.

   * `fwd44_dec`: on 582 bytes of calldata (zero beyond), the size test and L5e's decoder (`dec44Ops`, KS's body
     words of the coefficients 2^17 − field) reach the body's JUMPDEST 4216 when every field is in range
     (`ZRange44`), and the rejection RETURN of the word 1 otherwise.
   * `fwd44_resp`: with `fwd44_body`, the kernel returns `fwdOut` of nist-lean's forward NTT of `zcoef44`.
   * `FwdSpec44`: L12g's `FwdSpec65` shape for 44 (582-byte calls, L5e's `ZRange44`/`zcoef44`, the output contract
     `FwdOut65`); `fwdSpec44`: it holds. -/
import L17c.FwdResp44
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.L5e
open MLDSA.KS.Inv (eqNL eqNL_eq)
open MLDSA.KS.Dec (rejectOps reject_run reject_bytes wsub_lt push_plain push_run asm_length)

/-- **The generic ML-DSA-44 forward kernel on one response polynomial, up to its NTT body.** -/
theorem fwd44_dec (E : Env3) (F : FwdCode44 E) (hsz : E.cdsize = 582) (hz : ∀ i, 582 ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange44 E.toEnv.cd →
      Reach3 E (.run ⟨0, S, mem, rds⟩, 0)
        (.run ⟨4216, dec44Stk S, mstoreAll mem (decStores44 E.toEnv.cd), rds⟩, 2080)) ∧
    (¬ ZRange44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨b1, b2, b3, b4, b5, -, -, b8, b9, b10, b11⟩ := resp_bytes
  obtain ⟨hcode, hplain, hlen⟩ := dec44_code
  have hasm := eqNL_eq _ _ hcode
  have s1 := reach3_seg E entF44 (seg3OK_sound _ (by decide)) 0 S mem rds 0 _ _ 0 (F.at _ _ b1)
    (entF44_run E S mem)
  rw [show (assemble entF44).length = 8 from rfl, hsz, show wxor 582 582 = 0 from by decide] at s1
  have s2 := reach3_step (st3_jumpi_no E (0 + 8) 19521 S mem rds 0 (F.byte _ _ b2))
  have s3 := reach3_seg E dec44Ops (seg3OK_sound dec44Ops hplain) (0 + 8 + 1) S mem rds 0 _ _ 2080
    (by rw [hasm]; exact F.at _ _ b3) (dec44_run E S mem)
  rw [asm_length _ _ hasm, hlen, show 0 + 8 + 1 + 4203 = 4212 by omega] at s3
  have s4 := reach3_seg E [Op.push 2 19512] (push_plain _ (by omega)) 4212
    (wand MASK44 (accE44 E.toEnv.cd) :: dec44Stk S) (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 _ _ 2080
    (F.at _ _ b4) (push_run E _ _ _ 2080)
  rw [show (assemble [Op.push 2 19512]).length = 3 from rfl, show 4212 + 3 = 4215 by omega] at s4
  have pre := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  have hflag := flag44_zero E.toEnv.cd hz
  constructor
  · intro hrange
    have s5 := reach3_step (st3_jumpi_no E 4215 19512 (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 (F.byte _ _ b5))
    rw [show wand MASK44 (accE44 E.toEnv.cd) = 0 from hflag.mpr hrange] at pre
    exact reach3_trans pre s5
  · intro hrange
    have hne : wand MASK44 (accE44 E.toEnv.cd) ≠ 0 := fun h => hrange (hflag.mp h)
    have s5 := reach3_step (st3_jumpi_yes E 4215 19512 _ (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 (F.byte _ _ b5) hne (F.jd _ b9))
    have s6 := reach3_step (st3_jumpdest E 19512 (dec44Stk S) (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080
      (F.byte _ _ b8))
    have s7 := reach3_seg E rejectOps (seg3OK_sound rejectOps (by decide)) (19512 + 1) (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 _ _ 2080 (F.at _ _ b10) (reject_run E _ _ 2080 rfl)
    rw [show (assemble rejectOps).length = 7 from rfl, show 19512 + 1 + 7 = 19520 by omega] at s7
    have s8 := reach3_step (st3_return E 19520 0 32 (dec44Stk S)
      (mstore (mstoreAll mem (decStores44 E.toEnv.cd)) 0 1) rds 2080 (F.byte _ _ b11))
    rw [reject_bytes] at s8
    exact ⟨_, reach3_trans pre (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 s8)))⟩

/-- **The generic ML-DSA-44 forward kernel on one polynomial of the response, from byte 0 to RETURN.** -/
theorem fwd44_resp (E : Env3) (F : FwdCode44 E) (hsz : E.cdsize = 582) (hz : ∀ i, 582 ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0)
      (.ret (L12e.fwdOut fun k => (transformE false (zcoef44 E.toEnv.cd)).getD k 0), m')) ∧
    (¬ ZRange44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hyes, hno⟩ := fwd44_dec E F hsz hz S mem rds
  refine ⟨fun hr => ?_, hno⟩
  have h1 := hyes hr
  have h2 := fwd44_body E F (dec44Stk S) (mstoreAll mem (decStores44 E.toEnv.cd)) rds (zcoef44 E.toEnv.cd)
    (vOf44 E.toEnv.cd) (fun n hn => by rw [dec44_read _ _ n hn (sval44_lt _ hz n hn), store_in44 _ hz n hn])
    (fun n hn i _ => vOf44_bounds _ n hn i) (fun n _ i _ => vOf44_cong _ n i)
  obtain ⟨m', h3⟩ := reach3_of_reach E _ 2080 _ h2 (fun h => by cases h)
  exact ⟨m', reach3_trans h1 h3⟩

/-- **The forward kernel on a response polynomial, ML-DSA-44** (the shape of L12g's `FwdSpec65`). -/
structure FwdSpec44 : Prop where
  dec : ∀ G : Env3, FwdCode44 G → G.cdsize = 582 → (∀ i, 582 ≤ i → G.toEnv.cd i = 0) →
    ZRange44 G.toEnv.cd →
    ∃ B m, Reach3 G (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m) ∧
      L12g.FwdOut65 B (fun k => (transformE false (zcoef44 G.toEnv.cd)).getD k 0)

/-- **`FwdSpec44` holds.** -/
theorem fwdSpec44 : FwdSpec44 :=
  ⟨fun G FC hsz hz hr => by
    obtain ⟨m', h⟩ := (fwd44_resp G FC hsz hz [] (fun _ => 0) 0).1 hr
    exact ⟨_, m', h, L12h.fwdOut65_ntt _⟩⟩

end L17c
