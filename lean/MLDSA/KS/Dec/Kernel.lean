/- SPDX-License-Identifier: MIT
   The forward kernel on a packed response.

   fwd_response: called with 644 bytes of calldata (four bytes, then the 640
   bytes of one polynomial of the response, 256 fields of 20 bits), the
   kernel, entered at its first byte with an empty memory,
   - returns a 2048-byte block that satisfies BlockOK for the coefficients
     2^19 - field modulo q, when every field lies in [197, 2^20 - 197];
   - returns the 32-byte word 1 otherwise.
   The bound is the one of ML-DSA-65 on the response: a coefficient
   2^19 - field has absolute value below γ1 - β = 2^19 - 196 exactly when
   197 ≤ field ≤ 2^20 - 197.

   The kernel is at kb in the runtime. Its two jump targets (the path of the
   other calldata sizes at kb + 10002, the rejection at kb + 9993) are
   absolute addresses, so the instructions that push them are stated with
   kb; tools/ks_dec_gen.py compares them with the deployed runtimes. -/
import MLDSA.KS.Dec.Spec

namespace MLDSA.KS.Dec
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Inv (eqNL eqNL_eq)

/-- The test on the calldata size: CALLDATASIZE, PUSH2 644, XOR, PUSH2 (kb + 10002), then JUMPI. -/
def entryOps (kb : Nat) : List Op := [.other 0x36, .push 2 644, .xor, .push 2 (kb + 10002)]

/-- The rejection: MSTORE(0, 1), then RETURN(0, 32). -/
def rejectOps : List Op := [.push 1 1, .push 0 0, .mstore, .push 1 32, .push 0 0]

theorem entry_plain (kb : Nat) (hkb : kb + 10002 < 65536) : ∀ op ∈ entryOps kb, Plain3 op := by
  intro op hop
  simp only [entryOps, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl
  · exact Or.inr ⟨0x36, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨trivial, rfl⟩
  · exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem entry_run (E : Env3) (kb : Nat) (S : List Nat) (mem : Nat → Nat) :
    run1 E (entryOps kb) (.running ⟨S, mem⟩, 0) =
      (.running ⟨(kb + 10002) :: wxor 644 E.cdsize :: S, mem⟩, 0) := rfl

theorem push_plain (v : Nat) (hv : v < 65536) : ∀ op ∈ [Op.push 2 v], Plain3 op := by
  intro op hop
  simp only [List.mem_cons, List.mem_nil_iff, or_false] at hop
  subst hop
  exact Or.inl ⟨⟨by decide, by omega⟩, rfl⟩

theorem push_run (E : Env3) (v : Nat) (st : List Nat) (mem : Nat → Nat) (m : Nat) :
    run1 E [Op.push 2 v] (.running ⟨st, mem⟩, m) = (.running ⟨v :: st, mem⟩, m) := rfl

/-- The constants left on the stack by the decoder. -/
def decStk (S : List Nat) : List Nat :=
  KB :: C14 :: C13 :: C12 :: C11 :: C10 :: C9 :: C8 :: C7 :: C6 :: C5 :: C4 :: C3 :: C2 :: C1 :: S

theorem reject_run (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) (hm : m = 2080) :
    run1 E rejectOps (.running ⟨S, mem⟩, m) = (.running ⟨0 :: 32 :: S, mstore mem 0 1⟩, 2080) := by
  subst hm
  exact run1_resolved E rejectOps rejectOps 2080 2080 _ _ (by decide) rfl

theorem wsub_lt (a b : Nat) : wsub a b < 2^256 := by
  unfold wsub W; exact Nat.mod_lt _ (by decide)

theorem dec_read (cd : Nat → UInt8) (mem : Nat → Nat) (n : Nat) (hn : n < 64) (hlt : sval cd n < 2^256) :
    wordAt (mstoreAll mem (decStores cd)) (32 * (n + 1)) = sval cd n := by
  obtain ⟨X, hX, hgt⟩ := QTerm.range_split n 64 hn
  unfold decStores
  rw [hX, List.map_append, List.map_cons, wordAt_eq,
    read_last mem _ _ (32 * (n + 1)) (sval cd n) 32 (32 * (n + 1)) (Nat.le_refl _) (Nat.le_refl _)]
  · rw [show 32 * (n + 1) + 32 - 32 * (n + 1) - 32 = 0 by omega, Nat.pow_zero, Nat.div_one]
    exact Nat.mod_eq_of_lt (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact hlt)
  · intro p hp
    simp only [List.mem_map] at hp
    obtain ⟨x, hx, rfl⟩ := hp
    have := hgt x hx
    right
    show 32 * (n + 1) + 32 ≤ 32 * (x + 1)
    omega

theorem reject_bytes (mem : Nat → Nat) : readMem (mstore mem 0 1) 0 32 = wordBytes 1 := by
  apply (rm_eq_iff _ _ _ _ (by simp [wordBytes])).mpr
  intro j hj
  unfold mstore
  rw [if_pos (by omega), show 0 + 31 - (0 + j) = 31 - j by omega]
  simp only [wordBytes, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hj, Option.map_some,
    Option.getD_some]

theorem asm_length (P : List Op) (B : List Nat) (h : (assemble P).map UInt8.toNat = B) :
    (assemble P).length = B.length := by rw [← h, List.length_map]

/-- The forward kernel on one polynomial of the response. -/
theorem fwd_response (E : Env3) (kb : Nat) (hkb : kb + 10002 < 65536)
    (he : CodeAt E.toEnv.code kb ((assemble (entryOps kb)).map UInt8.toNat)) (hej : E.toEnv.code (kb + 8) = 0x57)
    (hd : CodeAt E.toEnv.code (kb + 9) decB)
    (hp : CodeAt E.toEnv.code (kb + 3816) ((assemble [Op.push 2 (kb + 9993)]).map UInt8.toNat))
    (hpj : E.toEnv.code (kb + 3819) = 0x57)
    (hj : E.toEnv.code (kb + 3820) = 0x5b) (hc : CodeAt E.toEnv.code (kb + 3821) bodyB)
    (hr : E.toEnv.code (kb + 9992) = 0xf3)
    (hrj : E.toEnv.code (kb + 9993) = 0x5b) (hjd : E.toEnv.jd (kb + 9993) = true)
    (hro : CodeAt E.toEnv.code (kb + 9994) ((assemble rejectOps).map UInt8.toNat))
    (hrr : E.toEnv.code (kb + 10001) = 0xf3)
    (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hcode, hplain, hlen⟩ := dec_code
  have hasm := eqNL_eq _ _ hcode
  -- the size test
  have s1 := reach3_seg E (entryOps kb) (entry_plain kb hkb) kb S mem rds 0 _ _ 0 he (entry_run E kb S mem)
  rw [show (assemble (entryOps kb)).length = 8 from rfl, hsz, show wxor 644 644 = 0 from by decide] at s1
  have s2 := reach3_step (st3_jumpi_no E (kb + 8) (kb + 10002) S mem rds 0 hej)
  -- the decoder
  have s3 := reach3_seg E decOps (seg3OK_sound decOps hplain) (kb + 8 + 1) S mem rds 0 _ _ 2080
    (by rw [hasm]; exact hd) (dec_run E S mem)
  rw [asm_length _ _ hasm, hlen, show kb + 8 + 1 + 3807 = kb + 3816 by omega] at s3
  have s4 := reach3_seg E [Op.push 2 (kb + 9993)] (push_plain _ (by omega)) (kb + 3816)
    (wand MASKF (accE E.toEnv.cd) :: decStk S) (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 _ _ 2080 hp
    (push_run E _ _ _ 2080)
  rw [show (assemble [Op.push 2 (kb + 9993)]).length = 3 from rfl, show kb + 3816 + 3 = kb + 3819 by omega] at s4
  have pre := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))
  have hflag := flag_zero E.toEnv.cd hz
  constructor
  · intro hrange
    have s5 := reach3_step (st3_jumpi_no E (kb + 3819) (kb + 9993) (decStk S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 hpj)
    rw [show wand MASKF (accE E.toEnv.cd) = 0 from hflag.mpr hrange] at pre
    obtain ⟨B, hB, hok⟩ := fwd_body_ret E.toEnv (kb + 3820) hj hc hr (decStk S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds (zcoef E.toEnv.cd) (vOf E.toEnv.cd)
      (fun n hn => by
        rw [dec_read _ _ n hn (by rw [sval_eq _ hz n hn]; exact wsub_lt _ _), store_in _ hz n hn])
      (fun n hn i _ => vOf_bounds _ n hn i) (fun n _ i _ => vOf_cong _ n i)
    obtain ⟨m', hm'⟩ := reach3_of_reach E _ 2080 (.ret B) hB (fun h => by cases h)
    exact ⟨B, m', reach3_trans pre (reach3_trans s5 hm'), hok⟩
  · intro hrange
    have hne : wand MASKF (accE E.toEnv.cd) ≠ 0 := fun h => hrange (hflag.mp h)
    have s5 := reach3_step (st3_jumpi_yes E (kb + 3819) (kb + 9993) _ (decStk S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 hpj hne hjd)
    have s6 := reach3_step (st3_jumpdest E (kb + 9993) (decStk S) (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 hrj)
    have s7 := reach3_seg E rejectOps (seg3OK_sound rejectOps (by decide)) (kb + 9993 + 1) (decStk S)
      (mstoreAll mem (decStores E.toEnv.cd)) rds 2080 _ _ 2080 hro (reject_run E _ _ 2080 rfl)
    rw [show (assemble rejectOps).length = 7 from rfl, show kb + 9993 + 1 + 7 = kb + 10001 by omega] at s7
    have s8 := reach3_step (st3_return E (kb + 10001) 0 32 (decStk S)
      (mstore (mstoreAll mem (decStores E.toEnv.cd)) 0 1) rds 2080 hrr)
    rw [reject_bytes] at s8
    exact ⟨_, reach3_trans pre (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 s8)))⟩

end MLDSA.KS.Dec
