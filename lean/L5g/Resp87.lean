/- SPDX-License-Identifier: MIT
   The forward kernel of DFQ87X2 on a packed response.

   fwd87_response_at: the 65 theorem Dec.fwd_response with the 87 decoder, for a kernel at kb.
   dfq87x2_response: called with 644 bytes of calldata (the selector 0xface6501, then the 640
   bytes of one polynomial of the response, 256 fields of 20 bits), the deployed runtime of
   DFQ87X2, entered at its first byte with an empty stack,
   - returns a 2048-byte block that satisfies BlockOK for the coefficients 2^19 - field modulo q,
     when every field lies in [121, 2^20 - 121];
   - returns the 32-byte word 1 otherwise.
   In the runtime the kernel of the 65 verifier sits at kb = 1010, after the JUMPDEST at 1009. -/
import L5g.Raw87
import L5g.Spec87

set_option autoImplicit false

namespace MLDSA.KS.L5g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.Dec
open MLDSA.KS.Inv (eqNL eqNL_eq)

/-- The constants left on the stack by the 87 decoder. -/
def decStk87 (S : List Nat) : List Nat :=
  KB :: C14 :: C13 :: C12 :: C11 :: C10 :: C9 :: C8 :: Dec.C7 :: C6 :: C5 :: C4 :: B87 :: A87 :: C1 :: S

theorem fwd87_response_at (E : Env3) (kb : Nat) (hkb : kb + 10002 < 65536)
    (he : CodeAt E.toEnv.code kb ((assemble (entryOps kb)).map UInt8.toNat)) (hej : E.toEnv.code (kb + 8) = 0x57)
    (hd : CodeAt E.toEnv.code (kb + 9) dec87B)
    (hp : CodeAt E.toEnv.code (kb + 3816) ((assemble [Op.push 2 (kb + 9993)]).map UInt8.toNat))
    (hpj : E.toEnv.code (kb + 3819) = 0x57)
    (hj : E.toEnv.code (kb + 3820) = 0x5b) (hc : CodeAt E.toEnv.code (kb + 3821) bodyB)
    (hr : E.toEnv.code (kb + 9992) = 0xf3)
    (hrj : E.toEnv.code (kb + 9993) = 0x5b) (hjd : E.toEnv.jd (kb + 9993) = true)
    (hro : CodeAt E.toEnv.code (kb + 9994) ((assemble rejectOps).map UInt8.toNat))
    (hrr : E.toEnv.code (kb + 10001) = 0xf3)
    (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hcode, hplain, hlen⟩ := dec87_code
  have hasm := eqNL_eq _ _ hcode
  have s1 := reach3_seg E (entryOps kb) (entry_plain kb hkb) kb S mem rds 0 _ _ 0 he (entry_run E kb S mem)
  rw [show (assemble (entryOps kb)).length = 8 from rfl, hsz, show wxor 644 644 = 0 from by decide] at s1
  have s2 := reach3_step (st3_jumpi_no E (kb + 8) (kb + 10002) S mem rds 0 hej)
  have s3 := reach3_seg E dec87Ops (seg3OK_sound dec87Ops hplain) (kb + 8 + 1) S mem rds 0 _ _ 2080
    (by rw [hasm]; exact hd) (dec87_run E S mem)
  rw [asm_length _ _ hasm, hlen, show kb + 8 + 1 + 3807 = kb + 3816 by omega] at s3
  have s4 := reach3_seg E [Op.push 2 (kb + 9993)] (push_plain _ (by omega)) (kb + 3816)
    (wand MASKF (accE87 E.toEnv.cd) :: decStk87 S) (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 _ _ 2080 hp
    (push_run E _ _ _ 2080)
  rw [show (assemble [Op.push 2 (kb + 9993)]).length = 3 from rfl, show kb + 3816 + 3 = kb + 3819 by omega] at s4
  have pre := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  have hflag := flag_zero87 E.toEnv.cd hz
  constructor
  · intro hrange
    have s5 := reach3_step (st3_jumpi_no E (kb + 3819) (kb + 9993) (decStk87 S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 hpj)
    rw [show wand MASKF (accE87 E.toEnv.cd) = 0 from hflag.mpr hrange] at pre
    obtain ⟨B, hB, hok⟩ := fwd_body_ret E.toEnv (kb + 3820) hj hc hr (decStk87 S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds (zcoef E.toEnv.cd) (vOf E.toEnv.cd)
      (fun n hn => by
        rw [dec_read _ _ n hn (by rw [sval_eq _ hz n hn]; exact wsub_lt _ _), store_in _ hz n hn])
      (fun n hn i _ => vOf_bounds _ n hn i) (fun n _ i _ => vOf_cong _ n i)
    obtain ⟨m', hm'⟩ := reach3_of_reach E _ 2080 (.ret B) hB (fun h => by cases h)
    exact ⟨B, m', reach3_trans pre (reach3_trans s5 hm'), hok⟩
  · intro hrange
    have hne : wand MASKF (accE87 E.toEnv.cd) ≠ 0 := fun h => hrange (hflag.mp h)
    have s5 := reach3_step (st3_jumpi_yes E (kb + 3819) (kb + 9993) _ (decStk87 S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 hpj hne hjd)
    have s6 := reach3_step (st3_jumpdest E (kb + 9993) (decStk87 S) (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 hrj)
    have s7 := reach3_seg E rejectOps (seg3OK_sound rejectOps (by decide)) (kb + 9993 + 1) (decStk87 S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 _ _ 2080 hro (reject_run E _ _ 2080 rfl)
    rw [show (assemble rejectOps).length = 7 from rfl, show kb + 9993 + 1 + 7 = kb + 10001 by omega] at s7
    have s8 := reach3_step (st3_return E (kb + 10001) 0 32 (decStk87 S)
      (mstore (mstoreAll mem (decStores E.toEnv.cd)) 0 1) rds 2080 hrr)
    rw [reject_bytes] at s8
    exact ⟨_, reach3_trans pre (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 s8)))⟩

/-! ## The response path in the runtime of DFQ87X2 -/

theorem codeAt_dropTake87 (code : Nat → Nat) (a : Nat) (L : List Nat) (h : CodeAt code a L) (k n : Nat) :
    CodeAt code (a + k) ((L.drop k).take n) := by
  intro i hi
  simp only [List.length_take, List.length_drop] at hi
  have h1 := h (k + i) (by omega)
  rw [Nat.add_assoc, h1]
  simp only [List.getD_eq_getElem?_getD, List.getElem?_take, List.getElem?_drop]
  rw [if_pos (by omega)]

set_option maxRecDepth 1000000 in
theorem dec87_slice : eqNL ((kern87A.drop 10).take 3807) dec87B = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem kern87_resp : sliceOK kern87A 1 ((assemble (entryOps 1010)).map UInt8.toNat) = true ∧
    kern87A.getD 9 0 = 0x57 ∧ sliceOK kern87A 3817 ((assemble [Op.push 2 (1010 + 9993)]).map UInt8.toNat) = true ∧
    kern87A.getD 3820 0 = 0x57 ∧ kern87B.getD 1 0 = 0x5b ∧
    sliceOK kern87B 2 ((assemble rejectOps).map UInt8.toNat) = true ∧ kern87B.getD 9 0 = 0xf3 := by
  decide +kernel

/-- The kernel of DFQ87X2 entered at 1010 (after its JUMPDEST) on a response polynomial. -/
theorem fwd87_response (E : Env3) (K : Kern87 E.toEnv) (hrj : E.toEnv.jd 11003 = true)
    (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨1009, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨-, b0, -, -, b3821⟩ := kern87A_ok
  obtain ⟨-, b10389, -, -, -, -, -, -, -, -, -, -⟩ := kern87B_ok
  obtain ⟨se, b9, sp, b3820, r1, sr, r9⟩ := kern87_resp
  have hd : CodeAt E.toEnv.code (1010 + 9) dec87B := by
    have := codeAt_dropTake87 E.toEnv.code 1009 _ K.kernA 10 3807
    rwa [eqNL_eq _ _ dec87_slice] at this
  have R := fwd87_response_at E 1010 (by decide) (kA87_slice E.toEnv K 1 _ se) (kA87_byte E.toEnv K 9 _ (by decide) b9)
    hd (kA87_slice E.toEnv K 3817 _ sp) (kA87_byte E.toEnv K 3820 _ (by decide) b3820)
    (kA87_byte E.toEnv K 3821 _ (by decide) b3821) K.body (kB87_byte E.toEnv K 0 _ (by decide) b10389)
    (kB87_byte E.toEnv K 1 _ (by decide) r1) hrj (kB87_slice E.toEnv K 2 _ sr) (kB87_byte E.toEnv K 9 _ (by decide) r9)
    hsz hz S mem rds
  have s0 := reach3_step (st3_jumpdest E 1009 S mem rds 0 (kA87_byte E.toEnv K 0 _ (by decide) b0))
  exact ⟨fun h => let ⟨B, m', hB, hok⟩ := R.1 h; ⟨B, m', reach3_trans s0 hB, hok⟩,
    fun h => let ⟨m', hm⟩ := R.2 h; ⟨m', reach3_trans s0 hm⟩⟩

/-- DFQ87X2 called with the selector 0xface6501 and one packed polynomial of the response. -/
theorem dfq87x2_response (E : Env3) (D : Disp87 E) (K : Kern87 E.toEnv) (hrj : E.toEnv.jd 11003 = true)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have R := fwd87_response E K hrj hsz hz [] mem rds
  have s0 := x87_dispatch E D hsel mem rds
  exact ⟨fun h => let ⟨B, m', hB, hok⟩ := R.1 h; ⟨B, m', reach3_trans s0 hB, hok⟩,
    fun h => let ⟨m', hm⟩ := R.2 h; ⟨m', reach3_trans s0 hm⟩⟩

end MLDSA.KS.L5g
