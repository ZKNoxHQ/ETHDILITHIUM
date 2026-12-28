/- SPDX-License-Identifier: MIT
   L17d: the challenge (raw) path of the generic ML-DSA-87 forward kernel (port of L12d `fwd65_raw` and L12e
   `fwd65_raw_full`).

   On a calldata of any size other than 644, 115 and 128, the kernel copies 2048 calldata bytes from offset 0 to
   memory 32, jumps to its challenge lift at 20285 (KS's lift `liftOps`, byte for byte forward65's lift at 20086)
   and from there to its NTT body at 3820 (forward65's, `fwd87_body`).
   * `fwd87_raw`: up to the NTT body, with KS's body hypotheses for `liftV c`.
   * **`fwd87_raw_full`**: from byte 0 to RETURN of `fwdOut` of the forward NTT of the challenge c (canonical
     coefficients in the 64 calldata words); `fwd87_raw_words`: the returned words in the matrix lane layout. -/
import L17d.FwdResp87
import MLDSA.KS.Dec.Call
import MLDSA.KS.Fwd.Lift
import L12d.FwdRaw65
set_option autoImplicit false

namespace L17d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Dec MLDSA.KS.Fwd
open MLDSA.KS.Inv (eqNL eqNL_eq pk)

/-- CALLDATACOPY(32, 0, 2048), then PUSH2 of the lift, before its JUMP. -/
def rawOps87 : List Op := [.push 2 2048, .push 0 0, .push 1 32, .other 0x37, .push 2 20285]

theorem raw87_plain : ∀ op ∈ rawOps87, Plain3 op := by
  intro op hop
  simp only [rawOps87, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x37, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩

theorem raw87_run (E : Env3) (S : List Nat) (mem : Nat → Nat) :
    run1 E rawOps87 (.running ⟨S, mem⟩, 0) = (.running ⟨20285 :: S, L12d.rawMem65 E.toEnv.cd mem⟩, 2080) := rfl

set_option maxRecDepth 1000000 in
theorem disp87_bytes : fwd87Slice 19125 [0x5b] = true ∧ 19125 ∈ fwd87JD ∧
    fwd87Slice 19126 ((assemble (sizeOps 115 20625)).map UInt8.toNat) = true ∧ fwd87Slice 19133 [0x57] = true := by
  decide +kernel

set_option maxRecDepth 1000000 in
theorem raw87_bytes : fwd87Slice 19134 ((assemble (sizeOps 128 19153)).map UInt8.toNat) = true ∧
    fwd87Slice 19141 [0x57] = true ∧ fwd87Slice 19142 ((assemble rawOps87).map UInt8.toNat) = true ∧
    fwd87Slice 19152 [0x56] = true ∧ 20285 ∈ fwd87JD ∧ fwd87Slice 20285 [0x5b] = true ∧ fwd87Slice 20286 liftB = true ∧
    fwd87Slice 20621 [0x61, 3820 / 256, 3820 % 256, 0x56] = true := by decide +kernel

/-- From byte 0 to the route (19133) on a size other than 644 (the dispatch, shared by the hint, draw and raw
    paths). -/
theorem route87 (E : Env3) (F : FwdCode87 E) (h644 : E.cdsize ≠ 644) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, S, mem, rds⟩, 0)
      (.run ⟨19133, 20625 :: (if 115 = E.cdsize then 1 else 0) :: S, mem, rds⟩, 0) := by
  obtain ⟨d1, d2, -, -, -, -, -, -, -, -, -⟩ := dec87_bytes
  obtain ⟨d3, d4, d5, -⟩ := disp87_bytes
  have s1 := reach3_seg E (entryOps 9123) (entry_plain 9123 (by omega)) 0 S mem rds 0 _ _ 0 (F.at _ _ d1)
    (entry_run E 9123 S mem)
  rw [show (assemble (entryOps 9123)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 8) (9123 + 10002) _ S mem rds 0 (F.byte _ _ d2)
    (xor_ne 644 E.cdsize (fun h => h644 h.symm)) (F.jd _ d4))
  have s3 := reach3_step (st3_jumpdest E (9123 + 10002) S mem rds 0 (F.byte _ _ d3))
  have s4 := reach3_seg E (sizeOps 115 20625) (size_plain _ _ (by decide) (by omega)) (9123 + 10002 + 1)
    S mem rds 0 _ _ 0 (F.at _ _ d5) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 115 20625)).length = 7 from rfl,
    show 9123 + 10002 + 1 + 7 = 19133 by omega] at s4
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))

/-- **The generic ML-DSA-87 forward kernel on a challenge, up to its NTT body.** -/
theorem fwd87_raw (E : Env3) (F : FwdCode87 E) (h644 : E.cdsize ≠ 644) (h115 : E.cdsize ≠ 115)
    (h128 : E.cdsize ≠ 128) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * n) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.run ⟨3820, S, liftMem (L12d.rawMem65 E.toEnv.cd mem), rds⟩, m')) ∧
    (∀ n, n < 64 → wordAt (liftMem (L12d.rawMem65 E.toEnv.cd mem)) (32 * (n + 1)) = inWordOf (liftV c) n) ∧
    (∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ liftV c n i ∧ liftV c n i ≤ hiRow.getD (n / 8) 0) ∧
    (∀ n, n < 64 → ∀ i, i < 4 → liftV c n i % 8380417 = (c (4 * n + i) : Int) % 8380417) := by
  obtain ⟨-, -, -, -, -, -, -, -, -, -, -⟩ := dec87_bytes
  obtain ⟨-, -, -, d6⟩ := disp87_bytes
  obtain ⟨r1, r2, r3, r4, r5, r6, r7, r8⟩ := raw87_bytes
  have s4 := route87 E F h644 S mem rds
  rw [if_neg (fun h => h115 h.symm)] at s4
  have s5 := reach3_step (st3_jumpi_no E 19133 20625 S mem rds 0 (F.byte _ _ d6))
  have s6 := reach3_seg E (sizeOps 128 19153) (size_plain _ _ (by decide) (by omega)) (19133 + 1) S mem rds 0
    _ _ 0 (F.at _ _ r1) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 128 19153)).length = 7 from rfl, if_neg (fun h => h128 h.symm),
    show 19133 + 1 + 7 = 19141 by omega] at s6
  have s7 := reach3_step (st3_jumpi_no E 19141 19153 S mem rds 0 (F.byte _ _ r2))
  have s8 := reach3_seg E rawOps87 raw87_plain (19141 + 1) S mem rds 0 _ _ 2080 (F.at _ _ r3) (raw87_run E S mem)
  rw [show (assemble rawOps87).length = 10 from rfl, show 19141 + 1 + 10 = 19152 by omega] at s8
  have s9 := reach3_step (st3_jump E 19152 20285 S (L12d.rawMem65 E.toEnv.cd mem) rds 2080 (F.byte _ _ r4) (F.jd _ r5))
  -- the lift, in the plain model
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have hjp := F.at _ _ r8
  have t0 := reach_step (st_jumpdest E.toEnv 20285 S (L12d.rawMem65 E.toEnv.cd mem) rds (F.byte _ _ r6))
  have t1 := reach_seg E.toEnv liftOps (segOK_sound _ hseg) (20285 + 1) S (L12d.rawMem65 E.toEnv.cd mem) rds S
    (liftMem (L12d.rawMem65 E.toEnv.cd mem)) (by rw [hbytes]; exact F.at _ _ r7) (lift_run E.toEnv.cd S _)
  rw [hlen', show 20285 + 1 + 335 = 20621 by omega] at t1
  have b0 : E.toEnv.code 20621 = 0x61 := hjp 0 (by show (0 : Nat) < 4; omega)
  have b1 : E.toEnv.code (20621 + 1) = 3820 / 256 := hjp 1 (by show (1 : Nat) < 4; omega)
  have b2 : E.toEnv.code (20621 + 2) = 3820 % 256 := hjp 2 (by show (2 : Nat) < 4; omega)
  have b3 : E.toEnv.code (20621 + 3) = 0x56 := hjp 3 (by show (3 : Nat) < 4; omega)
  have t2 := reach_step (st_push2 E.toEnv 20621 S (liftMem (L12d.rawMem65 E.toEnv.cd mem)) rds b0)
  rw [b1, b2] at t2
  have t3 := reach_step (st_jump E.toEnv (20621 + 3) 3820 S (liftMem (L12d.rawMem65 E.toEnv.cd mem)) rds b3
    (F.jd _ (dec87_bytes.2.2.2.2.2.2.1)))
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ 2080 _ (reach_trans t0 (reach_trans t1 (reach_trans t2 t3)))
    (fun h => by cases h)
  refine ⟨⟨m', reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 (reach3_trans s8
    (reach3_trans s9 hm')))))⟩,
    liftMem_word _ c hcq (fun n hn => by rw [L12d.rawMem65_word _ _ n hn, hraw n hn]), ?_, ?_⟩
  · intro n hn i hi
    have hci := hcq (4 * n + i) (by omega)
    unfold liftV
    rcases rows n hn with ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ <;> rw [h1, h2] <;> omega
  · intro n hn i hi
    unfold liftV
    rcases rows n hn with ⟨h1, _, _⟩ | ⟨h1, _, _⟩ | ⟨h1, _, _⟩ <;> rw [h1] <;> omega

/-- **The generic ML-DSA-87 forward kernel on a challenge, from byte 0 to RETURN.** -/
theorem fwd87_raw_full (E : Env3) (F : FwdCode87 E) (h644 : E.cdsize ≠ 644) (h115 : E.cdsize ≠ 115)
    (h128 : E.cdsize ≠ 128) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * n) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (L12e.fwdOut fun k => (transformE false c).getD k 0), m') := by
  obtain ⟨⟨m1, h1⟩, hw, hb, hu⟩ := fwd87_raw E F h644 h115 h128 c hcq hraw S mem rds
  have h2 := fwd87_body E F S (liftMem (L12d.rawMem65 E.toEnv.cd mem)) rds c (liftV c) hw hb hu
  obtain ⟨m', h3⟩ := reach3_of_reach E _ m1 _ h2 (fun h => by cases h)
  exact ⟨m', reach3_trans h1 h3⟩

/-- **The challenge path**: its returned words in the matrix lane layout (`MatrixIn87.zw` for j = 7). -/
theorem fwd87_raw_words (E : Env3) (F : FwdCode87 E) (h644 : E.cdsize ≠ 644) (h115 : E.cdsize ≠ 115)
    (h128 : E.cdsize ≠ 128) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * n) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret B, m') ∧ L12g.FwdOut65 B (fun k => (transformE false c).getD k 0) := by
  obtain ⟨m', h⟩ := fwd87_raw_full E F h644 h115 h128 c hcq hraw S mem rds
  exact ⟨_, m', h, L12h.fwdOut65_ntt c⟩

end L17d
