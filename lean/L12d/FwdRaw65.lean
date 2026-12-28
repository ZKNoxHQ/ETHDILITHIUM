/- SPDX-License-Identifier: MIT
   L12d: the challenge path of the generic ML-DSA-65 forward kernel IS KS's challenge lift.

   On a calldata of any size other than 644, 93 and 128 (the verifier's call on the prepared challenge), the kernel
   copies 2048 calldata bytes from offset 0 to memory 32 (KS: from offset 32), then jumps to its challenge lift at
   20086, which is KS's lift `liftOps` (fast/forward.hex offset 10965, MLDSA/KS/Fwd/Lift.lean), and from there to its
   NTT body at 3820. `fwd65_raw`: with the 64 calldata words of a polynomial with canonical coefficients c, the
   kernel reaches the NTT body with KS's body hypotheses (`inWordOf (liftV c)`, KS's bounds, congruent to c). -/
import L12d.FwdDec65
import MLDSA.KS.Dec.Call
import MLDSA.KS.Fwd.Lift
set_option autoImplicit false

namespace L12d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Dec MLDSA.KS.Fwd
open MLDSA.KS.Inv (eqNL eqNL_eq pk)

/-- CALLDATACOPY(32, 0, 2048), then PUSH2 of the lift, before its JUMP. -/
def rawOps65 : List Op := [.push 2 2048, .push 0 0, .push 1 32, .other 0x37, .push 2 20086]

theorem raw65_plain : ∀ op ∈ rawOps65, Plain3 op := by
  intro op hop
  simp only [rawOps65, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x37, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩

/-- Memory after the copy of the challenge. -/
def rawMem65 (cd : Nat → UInt8) (mem : Nat → Nat) : Nat → Nat :=
  writeMem mem 32 ((List.range 2048).map fun i => (cd (0 + i)).toNat)

theorem raw65_run (E : Env3) (S : List Nat) (mem : Nat → Nat) :
    run1 E rawOps65 (.running ⟨S, mem⟩, 0) = (.running ⟨20086 :: S, rawMem65 E.toEnv.cd mem⟩, 2080) := rfl

theorem rawMem65_word (cd : Nat → UInt8) (mem : Nat → Nat) (n : Nat) (hn : n < 64) :
    wordAt (rawMem65 cd mem) (32 * (n + 1)) = cdword cd (32 * n) := by
  rw [wordAt_eq, cdword_eq]
  apply wordN_shift
  intro j hj
  unfold rawMem65
  rw [wm_in _ _ _ _ (by omega) (by simp; omega)]
  simp only [List.getD_eq_getElem?_getD, List.getElem?_map,
    List.getElem?_range (show 32 * (n + 1) + j - 32 < 2048 by omega), Option.map_some, Option.getD_some]
  congr 2
  omega

set_option maxRecDepth 1000000 in
theorem raw_bytes : fwdSlice 19134 ((assemble (sizeOps 128 19153)).map UInt8.toNat) = true ∧
    fwdSlice 19141 [0x57] = true ∧ fwdSlice 19142 ((assemble rawOps65).map UInt8.toNat) = true ∧
    fwdSlice 19152 [0x56] = true ∧ 20086 ∈ fwd65JD ∧ fwdSlice 20086 [0x5b] = true ∧ fwdSlice 20087 liftB = true ∧
    fwdSlice 20422 [0x61, 3820 / 256, 3820 % 256, 0x56] = true := by decide +kernel

/-- **The generic forward kernel on a challenge, up to its NTT body.** -/
theorem fwd65_raw (E : Env3) (F : FwdCode65 E) (h644 : E.cdsize ≠ 644) (h93 : E.cdsize ≠ 93)
    (h128 : E.cdsize ≠ 128) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * n) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.run ⟨3820, S, liftMem (rawMem65 E.toEnv.cd mem), rds⟩, m')) ∧
    (∀ n, n < 64 → wordAt (liftMem (rawMem65 E.toEnv.cd mem)) (32 * (n + 1)) = inWordOf (liftV c) n) ∧
    (∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ liftV c n i ∧ liftV c n i ≤ hiRow.getD (n / 8) 0) ∧
    (∀ n, n < 64 → ∀ i, i < 4 → liftV c n i % 8380417 = (c (4 * n + i) : Int) % 8380417) := by
  obtain ⟨d1, d2, d3, d4, d5, d6⟩ := disp_bytes
  obtain ⟨r1, r2, r3, r4, r5, r6, r7, r8⟩ := raw_bytes
  have s1 := reach3_seg E (entryOps 9123) (entry_plain 9123 (by omega)) 0 S mem rds 0 _ _ 0 (F.at _ _ d1)
    (entry_run E 9123 S mem)
  rw [show (assemble (entryOps 9123)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 8) (9123 + 10002) _ S mem rds 0 (F.byte _ _ d2)
    (xor_ne 644 E.cdsize (fun h => h644 h.symm)) (F.jd _ d4))
  have s3 := reach3_step (st3_jumpdest E (9123 + 10002) S mem rds 0 (F.byte _ _ d3))
  have s4 := reach3_seg E (sizeOps 93 20426) (size_plain _ _ (by decide) (by omega)) (9123 + 10002 + 1)
    S mem rds 0 _ _ 0 (F.at _ _ d5) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 93 20426)).length = 7 from rfl, if_neg (fun h => h93 h.symm),
    show 9123 + 10002 + 1 + 7 = 19133 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E 19133 20426 S mem rds 0 (F.byte _ _ d6))
  have s6 := reach3_seg E (sizeOps 128 19153) (size_plain _ _ (by decide) (by omega)) (19133 + 1) S mem rds 0
    _ _ 0 (F.at _ _ r1) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 128 19153)).length = 7 from rfl, if_neg (fun h => h128 h.symm),
    show 19133 + 1 + 7 = 19141 by omega] at s6
  have s7 := reach3_step (st3_jumpi_no E 19141 19153 S mem rds 0 (F.byte _ _ r2))
  have s8 := reach3_seg E rawOps65 raw65_plain (19141 + 1) S mem rds 0 _ _ 2080 (F.at _ _ r3) (raw65_run E S mem)
  rw [show (assemble rawOps65).length = 10 from rfl, show 19141 + 1 + 10 = 19152 by omega] at s8
  have s9 := reach3_step (st3_jump E 19152 20086 S (rawMem65 E.toEnv.cd mem) rds 2080 (F.byte _ _ r4) (F.jd _ r5))
  -- the lift, in the plain model
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have hjp := F.at _ _ r8
  have t0 := reach_step (st_jumpdest E.toEnv 20086 S (rawMem65 E.toEnv.cd mem) rds (F.byte _ _ r6))
  have t1 := reach_seg E.toEnv liftOps (segOK_sound _ hseg) (20086 + 1) S (rawMem65 E.toEnv.cd mem) rds S
    (liftMem (rawMem65 E.toEnv.cd mem)) (by rw [hbytes]; exact F.at _ _ r7) (lift_run E.toEnv.cd S _)
  rw [hlen', show 20086 + 1 + 335 = 20422 by omega] at t1
  have b0 : E.toEnv.code 20422 = 0x61 := hjp 0 (by show (0 : Nat) < 4; omega)
  have b1 : E.toEnv.code (20422 + 1) = 3820 / 256 := hjp 1 (by show (1 : Nat) < 4; omega)
  have b2 : E.toEnv.code (20422 + 2) = 3820 % 256 := hjp 2 (by show (2 : Nat) < 4; omega)
  have b3 : E.toEnv.code (20422 + 3) = 0x56 := hjp 3 (by show (3 : Nat) < 4; omega)
  have t2 := reach_step (st_push2 E.toEnv 20422 S (liftMem (rawMem65 E.toEnv.cd mem)) rds b0)
  rw [b1, b2] at t2
  have t3 := reach_step (st_jump E.toEnv (20422 + 3) 3820 S (liftMem (rawMem65 E.toEnv.cd mem)) rds b3
    (F.jd _ (dec_bytes.2.2.2.2.2.2.1)))
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ 2080 _ (reach_trans t0 (reach_trans t1 (reach_trans t2 t3)))
    (fun h => by cases h)
  refine ⟨⟨m', reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 hm'))))))))⟩,
    liftMem_word _ c hcq (fun n hn => by rw [rawMem65_word _ _ n hn, hraw n hn]), ?_, ?_⟩
  · intro n hn i hi
    have hci := hcq (4 * n + i) (by omega)
    unfold liftV
    rcases rows n hn with ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ <;> rw [h1, h2] <;> omega
  · intro n hn i hi
    unfold liftV
    rcases rows n hn with ⟨h1, _, _⟩ | ⟨h1, _, _⟩ | ⟨h1, _, _⟩ <;> rw [h1] <;> omega

end L12d
