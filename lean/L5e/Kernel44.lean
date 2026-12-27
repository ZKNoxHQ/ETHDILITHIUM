/- SPDX-License-Identifier: MIT
   The forward kernel of DFQ44X2 on a packed response.

   fwd44_response: called with 582 bytes of calldata (four bytes, two
   bytes copied by the host in front of the response, then the 576 bytes
   of one polynomial of the response, 256 fields of 18 bits), the kernel,
   entered at its JUMPDEST (runtime 1009) with an empty memory,
   - returns a 2048-byte block that satisfies BlockOK for the coefficients
     2^17 - field modulo q, when every field lies in [79, 2^18 - 79];
   - returns the 32-byte word 1 otherwise.
   The bound is the one of ML-DSA-44 on the response: a coefficient
   2^17 - field has absolute value below γ1 - β = 2^17 - 78 exactly when
   79 ≤ field ≤ 2^18 - 79.

   dfq44x2_response: the same from pc 0 of DFQ44X2 with the selector
   0xface6501 (the self-call of the host). The kernel bytes are those of
   `L5c.Kern44` (checked against the artifact by tools/l5c_gen.py); the
   rejection is a jump destination (`hrj`). -/
import L5e.Spec44
import L5e.Code44
import MLDSA.KS.Dec.Kernel

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Inv (eqNL eqNL_eq)
open MLDSA.KS.L5c (Kern44 Disp44 kern44A kern44B kern44A_ok kern44B_ok kA_byte kA_slice kB_byte kB_slice
  entryOps44 entry44_run x44_dispatch)
open MLDSA.KS.Dec (selector rejectOps reject_run reject_bytes wsub_lt push_plain push_run asm_length)

set_option maxRecDepth 200000 in
theorem kern44_rej : sliceOK kern44A 4213 ((assemble [Op.push 2 11399]).map UInt8.toNat) = true ∧
    kern44A.getD 4216 0 = 0x57 ∧ kern44B.getD 1 0 = 0x5b ∧
    sliceOK kern44B 2 ((assemble rejectOps).map UInt8.toNat) = true ∧ kern44B.getD 9 0 = 0xf3 := by
  decide +kernel

theorem dec44_read (cd : Nat → UInt8) (mem : Nat → Nat) (n : Nat) (hn : n < 64) (hlt : sval44 cd n < 2^256) :
    wordAt (mstoreAll mem (decStores44 cd)) (32 * (n + 1)) = sval44 cd n := by
  obtain ⟨X, hX, hgt⟩ := QTerm.range_split n 64 hn
  unfold decStores44
  rw [hX, List.map_append, List.map_cons, wordAt_eq,
    read_last mem _ _ (32 * (n + 1)) (sval44 cd n) 32 (32 * (n + 1)) (Nat.le_refl _) (Nat.le_refl _)]
  · rw [show 32 * (n + 1) + 32 - 32 * (n + 1) - 32 = 0 by omega, Nat.pow_zero, Nat.div_one]
    exact Nat.mod_eq_of_lt (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact hlt)
  · intro p hp
    simp only [List.mem_map] at hp
    obtain ⟨x, hx, rfl⟩ := hp
    have := hgt x hx
    right
    show 32 * (n + 1) + 32 ≤ 32 * (x + 1)
    omega

theorem sval44_lt (cd : Nat → UInt8) (hz : ∀ i, 582 ≤ i → cd i = 0) (n : Nat) (hn : n < 64) :
    sval44 cd n < 2^256 := by
  rw [sval44_eq cd hz n hn]; exact wsub_lt _ _

/-- The forward kernel of DFQ44X2 on one polynomial of the response. -/
theorem fwd44_response (E : Env3) (K : Kern44 E.toEnv) (hrj : E.toEnv.jd 11399 = true)
    (hsz : E.cdsize = 582) (hz : ∀ i, 582 ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange44 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret B, m') ∧
      BlockOK (zcoef44 E.toEnv.cd) B) ∧
    (¬ ZRange44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨-, b0, sE, b9, b4217⟩ := kern44A_ok
  obtain ⟨-, b10389, -, -, -, -, -, -, -, -, -, -⟩ := kern44B_ok
  obtain ⟨sP, bJ, bR, sR, bRR⟩ := kern44_rej
  obtain ⟨hcode, hplain, hlen⟩ := dec44_code
  have hasm := eqNL_eq _ _ hcode
  have hd : CodeAt E.toEnv.code 1019 dec44B := dec44_at _ K.kernA
  -- the size test
  have s0 := reach3_step (st3_jumpdest E 1009 S mem rds 0 (kA_byte E.toEnv K 0 _ (by decide) b0))
  have s1 := reach3_seg E entryOps44 (seg3OK_sound _ (by decide)) (1009 + 1) S mem rds 0 _ _ 0
    (kA_slice E.toEnv K 1 _ sE) (entry44_run E S mem)
  rw [show (assemble entryOps44).length = 8 from rfl, hsz, show wxor 582 582 = 0 from by decide] at s1
  have s2 := reach3_step (st3_jumpi_no E (1009 + 1 + 8) 11408 S mem rds 0 (kA_byte E.toEnv K 9 _ (by decide) b9))
  -- the decoder
  have s3 := reach3_seg E dec44Ops (seg3OK_sound dec44Ops hplain) (1009 + 1 + 8 + 1) S mem rds 0 _ _ 2080
    (by rw [hasm]; exact hd) (dec44_run E S mem)
  rw [asm_length _ _ hasm, hlen, show 1009 + 1 + 8 + 1 + 4203 = 1009 + 4213 by omega] at s3
  have s4 := reach3_seg E [Op.push 2 11399] (push_plain _ (by omega)) (1009 + 4213)
    (wand MASK44 (accE44 E.toEnv.cd) :: dec44Stk S) (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 _ _ 2080
    (kA_slice E.toEnv K 4213 _ sP) (push_run E _ _ _ 2080)
  rw [show (assemble [Op.push 2 11399]).length = 3 from rfl, show 1009 + 4213 + 3 = 1009 + 4216 by omega] at s4
  have pre := reach3_trans s0 (reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4)))
  have hflag := flag44_zero E.toEnv.cd hz
  have hJ : E.toEnv.code (1009 + 4216) = 0x57 := kA_byte E.toEnv K 4216 _ (by decide) bJ
  constructor
  · intro hrange
    have s5 := reach3_step (st3_jumpi_no E (1009 + 4216) 11399 (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 hJ)
    rw [show wand MASK44 (accE44 E.toEnv.cd) = 0 from hflag.mpr hrange] at pre
    obtain ⟨B, hB, hok⟩ := fwd_body_ret E.toEnv 5226 (kA_byte E.toEnv K 4217 _ (by decide) b4217) K.body
      (kB_byte E.toEnv K 0 _ (by decide) b10389) (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds (zcoef44 E.toEnv.cd) (vOf44 E.toEnv.cd)
      (fun n hn => by
        rw [dec44_read _ _ n hn (sval44_lt _ hz n hn), store_in44 _ hz n hn])
      (fun n hn i _ => vOf44_bounds _ n hn i) (fun n _ i _ => vOf44_cong _ n i)
    obtain ⟨m', hm'⟩ := reach3_of_reach E _ 2080 (.ret B) hB (fun h => by cases h)
    exact ⟨B, m', reach3_trans pre (reach3_trans s5 hm'), hok⟩
  · intro hrange
    have hne : wand MASK44 (accE44 E.toEnv.cd) ≠ 0 := fun h => hrange (hflag.mp h)
    have s5 := reach3_step (st3_jumpi_yes E (1009 + 4216) 11399 _ (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 hJ hne hrj)
    have s6 := reach3_step (st3_jumpdest E 11399 (dec44Stk S) (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080
      (kB_byte E.toEnv K 1 _ (by decide) bR))
    have s7 := reach3_seg E rejectOps (seg3OK_sound rejectOps (by decide)) (11399 + 1) (dec44Stk S)
      (mstoreAll mem (decStores44 E.toEnv.cd)) rds 2080 _ _ 2080 (kB_slice E.toEnv K 2 _ sR) (reject_run E _ _ 2080 rfl)
    rw [show (assemble rejectOps).length = 7 from rfl] at s7
    have s8 := reach3_step (st3_return E (11399 + 1 + 7) 0 32 (dec44Stk S)
      (mstore (mstoreAll mem (decStores44 E.toEnv.cd)) 0 1) rds 2080 (kB_byte E.toEnv K 9 _ (by decide) bRR))
    rw [reject_bytes] at s8
    exact ⟨_, reach3_trans pre (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 s8)))⟩

/-- DFQ44X2 called with the selector 0xface6501 and one polynomial of the response. -/
theorem dfq44x2_response (E : Env3) (D : Disp44 E) (K : Kern44 E.toEnv) (hrj : E.toEnv.jd 11399 = true)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 582) (hz : ∀ i, 582 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange44 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧
      BlockOK (zcoef44 E.toEnv.cd) B) ∧
    (¬ ZRange44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := x44_dispatch E D hsel mem rds
  obtain ⟨h1, h2⟩ := fwd44_response E K hrj hsz hz [] mem rds
  exact ⟨fun hr => by obtain ⟨B, m', hB, hok⟩ := h1 hr; exact ⟨B, m', reach3_trans d hB, hok⟩,
    fun hr => by obtain ⟨m', hB⟩ := h2 hr; exact ⟨m', reach3_trans d hB⟩⟩

end MLDSA.KS.L5e
