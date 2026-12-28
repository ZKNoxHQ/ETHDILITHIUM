/- SPDX-License-Identifier: MIT
   L17c: the challenge path of the generic ML-DSA-44 forward kernel (calldata of any size but 582, 116, 128).

   The kernel copies 2048 calldata bytes from offset 0 to memory 32 (as the generic ML-DSA-65 kernel, L12d's
   `rawMem65`), jumps to its challenge lift at 20302, KS's lift `liftOps` (DFQ44X2 runtime 12191 + 8111, L5c), and
   from there to its NTT body at 4216 (L12e's body, `fwd44_body`).
   * `fwd44_raw`: up to the body, with KS's body hypotheses on `liftV c`.
   * `fwd44_raw_full`: the kernel returns `fwdOut` of nist-lean's forward NTT of the challenge polynomial c. -/
import L17c.FwdHint44
import L12d.FwdRaw65
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Dec MLDSA.KS.Fwd
open MLDSA.KS.Inv (eqNL eqNL_eq pk)

/-- CALLDATACOPY(32, 0, 2048), then PUSH2 of the lift, before its JUMP. -/
def rawOps44 : List Op := [.push 2 2048, .push 0 0, .push 1 32, .other 0x37, .push 2 20302]

theorem raw44_plain : ∀ op ∈ rawOps44, Plain3 op := by
  intro op hop
  simp only [rawOps44, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x37, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩

theorem raw44_run (E : Env3) (S : List Nat) (mem : Nat → Nat) :
    run1 E rawOps44 (.running ⟨S, mem⟩, 0) = (.running ⟨20302 :: S, L12d.rawMem65 E.toEnv.cd mem⟩, 2080) := rfl

set_option maxRecDepth 1000000 in
theorem raw_bytes44 : fwdSlice44 19530 ((assemble (sizeOps 128 19549)).map UInt8.toNat) = true ∧
    fwdSlice44 19537 [0x57] = true ∧ fwdSlice44 19538 ((assemble rawOps44).map UInt8.toNat) = true ∧
    fwdSlice44 19548 [0x56] = true ∧ 20302 ∈ fwd44JD ∧ fwdSlice44 20302 [0x5b] = true ∧
    fwdSlice44 20303 liftB = true ∧ fwdSlice44 20638 [0x61, 4216 / 256, 4216 % 256, 0x56] = true ∧
    4216 ∈ fwd44JD := by decide +kernel

/-- **The generic ML-DSA-44 forward kernel on a challenge, up to its NTT body.** -/
theorem fwd44_raw (E : Env3) (F : FwdCode44 E) (h582 : E.cdsize ≠ 582) (h116 : E.cdsize ≠ 116)
    (h128 : E.cdsize ≠ 128) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * n) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0)
      (.run ⟨4216, S, liftMem (L12d.rawMem65 E.toEnv.cd mem), rds⟩, m')) ∧
    (∀ n, n < 64 → wordAt (liftMem (L12d.rawMem65 E.toEnv.cd mem)) (32 * (n + 1)) = inWordOf (liftV c) n) ∧
    (∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ liftV c n i ∧ liftV c n i ≤ hiRow.getD (n / 8) 0) ∧
    (∀ n, n < 64 → ∀ i, i < 4 → liftV c n i % 8380417 = (c (4 * n + i) : Int) % 8380417) := by
  obtain ⟨b1, b2, -⟩ := resp_bytes
  obtain ⟨d0, d1, d2, d3, -⟩ := hint_disp_bytes
  obtain ⟨r1, r2, r3, r4, r5, r6, r7, r8, r9⟩ := raw_bytes44
  have s1 := reach3_seg E entF44 (seg3OK_sound _ (by decide)) 0 S mem rds 0 _ _ 0 (F.at _ _ b1)
    (entF44_run E S mem)
  rw [show (assemble entF44).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 8) 19521 _ S mem rds 0 (F.byte _ _ b2)
    (xor_ne 582 E.cdsize (fun h => h582 h.symm)) (F.jd _ d1))
  have s3 := reach3_step (st3_jumpdest E 19521 S mem rds 0 (F.byte _ _ d0))
  have s4 := reach3_seg E (sizeOps 116 20642) (size_plain _ _ (by decide) (by omega)) (19521 + 1)
    S mem rds 0 _ _ 0 (F.at _ _ d2) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 20642)).length = 7 from rfl, if_neg (fun h => h116 h.symm),
    show 19521 + 1 + 7 = 19529 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E 19529 20642 S mem rds 0 (F.byte _ _ d3))
  have s6 := reach3_seg E (sizeOps 128 19549) (size_plain _ _ (by decide) (by omega)) (19529 + 1) S mem rds 0
    _ _ 0 (F.at _ _ r1) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 128 19549)).length = 7 from rfl, if_neg (fun h => h128 h.symm),
    show 19529 + 1 + 7 = 19537 by omega] at s6
  have s7 := reach3_step (st3_jumpi_no E 19537 19549 S mem rds 0 (F.byte _ _ r2))
  have s8 := reach3_seg E rawOps44 raw44_plain (19537 + 1) S mem rds 0 _ _ 2080 (F.at _ _ r3) (raw44_run E S mem)
  rw [show (assemble rawOps44).length = 10 from rfl, show 19537 + 1 + 10 = 19548 by omega] at s8
  have s9 := reach3_step (st3_jump E 19548 20302 S (L12d.rawMem65 E.toEnv.cd mem) rds 2080 (F.byte _ _ r4)
    (F.jd _ r5))
  -- the lift, in the plain model
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have hjp := F.at _ _ r8
  have t0 := reach_step (st_jumpdest E.toEnv 20302 S (L12d.rawMem65 E.toEnv.cd mem) rds (F.byte _ _ r6))
  have t1 := reach_seg E.toEnv liftOps (segOK_sound _ hseg) (20302 + 1) S (L12d.rawMem65 E.toEnv.cd mem) rds S
    (liftMem (L12d.rawMem65 E.toEnv.cd mem)) (by rw [hbytes]; exact F.at _ _ r7) (lift_run E.toEnv.cd S _)
  rw [hlen', show 20302 + 1 + 335 = 20638 by omega] at t1
  have b0 : E.toEnv.code 20638 = 0x61 := hjp 0 (by show (0 : Nat) < 4; omega)
  have b1 : E.toEnv.code (20638 + 1) = 4216 / 256 := hjp 1 (by show (1 : Nat) < 4; omega)
  have b2 : E.toEnv.code (20638 + 2) = 4216 % 256 := hjp 2 (by show (2 : Nat) < 4; omega)
  have b3 : E.toEnv.code (20638 + 3) = 0x56 := hjp 3 (by show (3 : Nat) < 4; omega)
  have t2 := reach_step (st_push2 E.toEnv 20638 S (liftMem (L12d.rawMem65 E.toEnv.cd mem)) rds b0)
  rw [b1, b2] at t2
  have t3 := reach_step (st_jump E.toEnv (20638 + 3) 4216 S (liftMem (L12d.rawMem65 E.toEnv.cd mem)) rds b3
    (F.jd _ r9))
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ 2080 _ (reach_trans t0 (reach_trans t1 (reach_trans t2 t3)))
    (fun h => by cases h)
  refine ⟨⟨m', reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 hm'))))))))⟩,
    liftMem_word _ c hcq (fun n hn => by rw [L12d.rawMem65_word _ _ n hn, hraw n hn]), ?_, ?_⟩
  · intro n hn i hi
    have hci := hcq (4 * n + i) (by omega)
    unfold liftV
    rcases rows n hn with ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ <;> rw [h1, h2] <;> omega
  · intro n hn i hi
    unfold liftV
    rcases rows n hn with ⟨h1, _, _⟩ | ⟨h1, _, _⟩ | ⟨h1, _, _⟩ <;> rw [h1] <;> omega

/-- **The generic ML-DSA-44 forward kernel on a challenge**: it returns `fwdOut` of nist-lean's NTT of c. -/
theorem fwd44_raw_full (E : Env3) (F : FwdCode44 E) (h582 : E.cdsize ≠ 582) (h116 : E.cdsize ≠ 116)
    (h128 : E.cdsize ≠ 128) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * n) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (L12e.fwdOut fun k => (transformE false c).getD k 0), m') := by
  obtain ⟨⟨m1, h1⟩, hw, hb, hu⟩ := fwd44_raw E F h582 h116 h128 c hcq hraw S mem rds
  have h2 := fwd44_body E F S (liftMem (L12d.rawMem65 E.toEnv.cd mem)) rds c (liftV c) hw hb hu
  obtain ⟨m', h3⟩ := reach3_of_reach E _ m1 _ h2 (fun h => by cases h)
  exact ⟨m', reach3_trans h1 h3⟩

end L17c
