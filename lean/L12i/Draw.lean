/- SPDX-License-Identifier: MIT
   L12i: the 128-byte draw mode of the generic ML-DSA-65 forward kernel (bytes [19153, 20086) of
   tests/generic/forward65.hex).

   The draw path is KS's (`Dec/Draw.lean`, fast/forward.hex [10032, 10965)) with the four calldata words read
   32 bytes lower (the record has no selector word): `drawHead65` / `drawMid65` replace `drawHead` / `drawMid`,
   the 49 insertions `its i` are the same instructions. It falls into the challenge lift at 20086 (KS's lift,
   as in L12d `fwd65_raw`) and the NTT body at 3820 (L12e `fwd65_body`).

   `shCd cd`: the calldata moved up by 32 bytes, so that KS's record conditions `DrawOK` apply unchanged.
   `fwd65_draw`: on 128 bytes whose shifted calldata is a well-formed record (`DrawOK` for the 49 draws), the
   kernel returns `fwdOut` of NTT of the challenge `drawC js ss` (the 49 insertions of SampleInBall). -/
import L12e.Kernel
import L12d.FwdRaw65
import MLDSA.KS.Dec.Draw

set_option autoImplicit false

namespace L12i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Dec MLDSA.KS.Fwd L12d
open MLDSA.KS.Inv (pk eqNL_eq)

/-- The calldata moved up by 32 bytes (a zero word in front). -/
def shCd (cd : Nat → UInt8) : Nat → UInt8 := fun x => if x < 32 then 0 else cd (x - 32)

theorem cdword_sh (cd : Nat → UInt8) (a : Nat) : cdword (shCd cd) (a + 32) = cdword cd a := by
  rw [cdword_eq, cdword_eq]
  apply MLDSA.KS.Evm.wordN_shift
  intro i _
  show (if a + 32 + i < 32 then (0 : UInt8) else cd (a + 32 + i - 32)).toNat = _
  rw [if_neg (by omega), show a + 32 + i - 32 = a + i by omega]

/-- The head of the draw path: the sentinel lanes, the first index word (offset 0) and sign word (32). -/
def drawHead65 : List Op := [.push 8 72057594037960672, .push 1 136, .shl, .push 0 0, .mstore, .push 2 2040,
  .push 1 8, .push 1 5, .push 0 0, .cdl, .dup 2, .shr, .push 2 2079, .mstore, .push 1 32, .cdl]

/-- The second half of the record: index word at 64, sign word at 96. -/
def drawMid65 : List Op := [.push 1 64, .cdl, .dup 3, .shr, .push 2 2079, .mstore, .push 1 96, .cdl]

/-- The instructions of the draw path: bytes [19154, 20086) of the kernel. -/
def drawSeg65 : List Op := drawHead65 ++ (seg 0 24 ++ (drawMid65 ++ (seg 24 21 ++ (its 45 ++ seg 46 3))))

set_option maxRecDepth 1000000 in
theorem draw65_bytes : fwdSlice 19154 ((assemble drawSeg65).map UInt8.toNat) = true ∧ seg3OK drawSeg65 = true ∧
    (assemble drawSeg65).length = 932 ∧ fwdSlice 19153 [0x5b] = true ∧ 19153 ∈ fwd65JD := by decide +kernel

theorem head65_run0 (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E drawHead65 (.running ⟨S, mem⟩, m) =
      (.running ⟨cdword E.toEnv.cd 32 :: 5 :: 8 :: 2040 :: S,
        mstore (mstore mem 0 SENT) 2079 (cdword E.toEnv.cd 0 / 32)⟩, m') := ⟨_, rfl⟩

theorem mid65_run0 (E : Env3) (G : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E drawMid65 (.running ⟨G :: 5 :: 8 :: 2040 :: S, mem⟩, m) =
      (.running ⟨cdword E.toEnv.cd 96 :: G :: 5 :: 8 :: 2040 :: S,
        mstore mem 2079 (cdword E.toEnv.cd 64 / 32)⟩, m') := ⟨_, rfl⟩

theorem head65_run (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E drawHead65 (.running ⟨S, mem⟩, m) =
      (.running ⟨cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S,
        mstore (mstore mem 0 SENT) 2079 (cdword (shCd E.toEnv.cd) 32 / 32)⟩, m') := by
  rw [show (64 : Nat) = 32 + 32 from rfl, cdword_sh, show (32 : Nat) = 0 + 32 from rfl, cdword_sh]
  exact head65_run0 E S mem m

theorem mid65_run (E : Env3) (G : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E drawMid65 (.running ⟨G :: 5 :: 8 :: 2040 :: S, mem⟩, m) =
      (.running ⟨cdword (shCd E.toEnv.cd) 128 :: G :: 5 :: 8 :: 2040 :: S,
        mstore mem 2079 (cdword (shCd E.toEnv.cd) 96 / 32)⟩, m') := by
  rw [show (128 : Nat) = 96 + 32 from rfl, cdword_sh, show (96 : Nat) = 64 + 32 from rfl, cdword_sh]
  exact mid65_run0 E G S mem m

/-- The whole draw path on lanes (KS `draw_run` on the shifted calldata). -/
theorem draw65_run (E : Env3) (js ss : Nat → Nat) (hrec : ∀ i, i < 49 → DrawOK (shCd E.toEnv.cd) i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (m : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ mem' m', run1 E drawSeg65 (.running ⟨S, mem⟩, m) =
        (.running ⟨cdword (shCd E.toEnv.cd) 128 :: cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S, mem'⟩, m') ∧
      DInv mem' (foldE js ss 0 49 (fun _ => 0)) 256 := by
  have low (i : Nat) (hi : i < 45) : Ball.lane (js i) < 255 ∧ Ball.lane (207 + i) < 255 :=
    ⟨lane_lt255 _ (by have := (hrec i (by omega)).le; omega), lane_lt255 _ (by omega)⟩
  have any (i : Nat) (hi : i < 49) : Ball.lane (js i) < 256 ∧ Ball.lane (207 + i) < 256 :=
    ⟨lane_lt _ (by have := (hrec i hi).le; omega), lane_lt _ (by omega)⟩
  obtain ⟨m0, r0⟩ := head65_run E S mem m
  have inv0 := inv_head mem (cdword (shCd E.toEnv.cd) 32 / 32) hmem
  have scr0 := scr_store (mstore mem 0 SENT) (cdword (shCd E.toEnv.cd) 32 / 32)
  obtain ⟨mem1, m1, r1, inv1, _⟩ := chain E (5 :: 8 :: 2040 :: S) (cdword (shCd E.toEnv.cd) 32)
    (cdword (shCd E.toEnv.cd) 64) 255 0 js ss (fun _ => Nat.le_refl _) (by decide) 24 0 (by decide)
    (fun i _ hi => by
      obtain ⟨c1, c2, c3⟩ := condA (shCd E.toEnv.cd) i _ _ (by omega) (hrec i (by omega))
      exact ⟨semA E S i (by omega), c1, c2, c3, (low i (by omega)).1, (low i (by omega)).2, Nat.zero_le _⟩)
    _ _ m0 inv0 scr0
  obtain ⟨m2, r2⟩ := mid65_run E (cdword (shCd E.toEnv.cd) 64) S mem1 m1
  have inv2 := inv_store mem1 _ (cdword (shCd E.toEnv.cd) 96 / 32) inv1
  have scr2 := scr_store mem1 (cdword (shCd E.toEnv.cd) 96 / 32)
  obtain ⟨mem3, m3, r3, inv3, scr3⟩ := chain E (cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S)
    (cdword (shCd E.toEnv.cd) 96) (cdword (shCd E.toEnv.cd) 128) 255 0 js ss (fun _ => Nat.le_refl _) (by decide) 21 24
    (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3⟩ := condB (shCd E.toEnv.cd) i _ _ (by omega) (by omega) (hrec i (by omega))
      exact ⟨semB E _ S i h1 (by omega), c1, c2, c3, (low i (by omega)).1, (low i (by omega)).2, Nat.zero_le _⟩)
    _ _ m2 inv2 scr2
  obtain ⟨c1, c2, c3⟩ := condB (shCd E.toEnv.cd) 45 _ _ (by decide) (by decide) (hrec 45 (by decide))
  obtain ⟨mem4, m4, r4, inv4, scr4⟩ := step_inv E (cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S)
    (cdword (shCd E.toEnv.cd) 96) (cdword (shCd E.toEnv.cd) 128) 45 (its 45) (semB E _ S 45 (by decide) (by decide))
    (js 45) (ss 45) 255 256 0 1 (by decide) c1 c2 c3 (by have := (any 45 (by decide)).1; omega)
    (by
      have hle := (hrec 45 (by decide)).le
      by_cases e : js 45 = 252
      · exact Or.inr (by rw [e])
      · exact Or.inl (lane_lt255 _ (by omega)))
    (fun p hp => by rw [lane252]; omega) (Nat.zero_le _) (by decide) (fun h => absurd h (by decide))
    mem3 _ m3 inv3 scr3
  obtain ⟨mem5, m5, r5, inv5, _⟩ := chain E (cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S)
    (cdword (shCd E.toEnv.cd) 96) (cdword (shCd E.toEnv.cd) 128) 256 1 js ss (fun h => absurd h (by decide))
    (Nat.le_refl _) 3 46 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3⟩ := condB (shCd E.toEnv.cd) i _ _ (by omega) (by omega) (hrec i (by omega))
      refine ⟨semB E _ S i (by omega) (by omega), c1, c2, c3, (any i (by omega)).1, (any i (by omega)).2, ?_⟩
      unfold kOf; rw [if_neg (by omega)]; omega)
    mem4 _ m4 inv4 scr4
  refine ⟨mem5, m5, ?_, ?_⟩
  · unfold drawSeg65
    rw [run1_append, r0, run1_append, r1, run1_append, r2, run1_append, r3, run1_append, r4, r5]
  · rw [fold49]
    exact inv5

/-- From the lift at 20086 to the NTT body at 3820, on a memory whose words 1..64 hold the packed
    coefficients of c (the lift part of L12d `fwd65_raw`). -/
theorem lift65 (E : Env3) (F : FwdCode65 E) (S : List Nat) (mem : Nat → Nat) (rds m : Nat) (c : Nat → Nat)
    (hcq : ∀ k, k < 256 → c k < 8380417)
    (hw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    (∃ m', Reach3 E (.run ⟨20086, S, mem, rds⟩, m) (.run ⟨3820, S, liftMem mem, rds⟩, m')) ∧
    (∀ n, n < 64 → wordAt (liftMem mem) (32 * (n + 1)) = inWordOf (liftV c) n) ∧
    (∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ liftV c n i ∧ liftV c n i ≤ hiRow.getD (n / 8) 0) ∧
    (∀ n, n < 64 → ∀ i, i < 4 → liftV c n i % 8380417 = (c (4 * n + i) : Int) % 8380417) := by
  obtain ⟨_, _, _, _, r5, r6, r7, r8⟩ := raw_bytes
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have hjp := F.at _ _ r8
  have t0 := reach_step (st_jumpdest E.toEnv 20086 S mem rds (F.byte _ _ r6))
  have t1 := reach_seg E.toEnv liftOps (segOK_sound _ hseg) (20086 + 1) S mem rds S
    (liftMem mem) (by rw [hbytes]; exact F.at _ _ r7) (lift_run E.toEnv.cd S _)
  rw [hlen', show 20086 + 1 + 335 = 20422 by omega] at t1
  have b0 : E.toEnv.code 20422 = 0x61 := hjp 0 (by show (0 : Nat) < 4; omega)
  have b1 : E.toEnv.code (20422 + 1) = 3820 / 256 := hjp 1 (by show (1 : Nat) < 4; omega)
  have b2 : E.toEnv.code (20422 + 2) = 3820 % 256 := hjp 2 (by show (2 : Nat) < 4; omega)
  have b3 : E.toEnv.code (20422 + 3) = 0x56 := hjp 3 (by show (3 : Nat) < 4; omega)
  have t2 := reach_step (st_push2 E.toEnv 20422 S (liftMem mem) rds b0)
  rw [b1, b2] at t2
  have t3 := reach_step (st_jump E.toEnv (20422 + 3) 3820 S (liftMem mem) rds b3
    (F.jd _ (dec_bytes.2.2.2.2.2.2.1)))
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ m _ (reach_trans t0 (reach_trans t1 (reach_trans t2 t3)))
    (fun h => by cases h)
  refine ⟨⟨m', hm'⟩, liftMem_word _ c hcq hw, ?_, ?_⟩
  · intro n hn i hi
    have hci := hcq (4 * n + i) (by omega)
    unfold liftV
    rcases rows n hn with ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ <;> rw [h1, h2] <;> omega
  · intro n hn i hi
    unfold liftV
    rcases rows n hn with ⟨h1, _, _⟩ | ⟨h1, _, _⟩ | ⟨h1, _, _⟩ <;> rw [h1] <;> omega

/-- **The generic forward kernel on a draw record of 128 bytes**: it returns `fwdOut` of the forward NTT of
    the challenge built by the 49 insertions of the record. -/
theorem fwd65_draw (E : Env3) (F : FwdCode65 E) (hsz : E.cdsize = 128) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 49 → DrawOK (shCd E.toEnv.cd) i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0)
      (.ret (L12e.fwdOut fun k => (transformE false (drawC js ss)).getD k 0), m') := by
  obtain ⟨d1, d2, d3, d4, d5, d6⟩ := disp_bytes
  obtain ⟨r1, r2, _, _, _, _, _, _⟩ := raw_bytes
  obtain ⟨q1, q2, q3, q4, q5⟩ := draw65_bytes
  have s1 := reach3_seg E (entryOps 9123) (entry_plain 9123 (by omega)) 0 S mem rds 0 _ _ 0 (F.at _ _ d1)
    (entry_run E 9123 S mem)
  rw [show (assemble (entryOps 9123)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 8) (9123 + 10002) _ S mem rds 0 (F.byte _ _ d2)
    (xor_ne 644 E.cdsize (by rw [hsz]; decide)) (F.jd _ d4))
  have s3 := reach3_step (st3_jumpdest E (9123 + 10002) S mem rds 0 (F.byte _ _ d3))
  have s4 := reach3_seg E (sizeOps 93 20426) (size_plain _ _ (by decide) (by omega)) (9123 + 10002 + 1)
    S mem rds 0 _ _ 0 (F.at _ _ d5) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 93 20426)).length = 7 from rfl, if_neg (by rw [hsz]; decide),
    show 9123 + 10002 + 1 + 7 = 19133 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E 19133 20426 S mem rds 0 (F.byte _ _ d6))
  have s6 := reach3_seg E (sizeOps 128 19153) (size_plain _ _ (by decide) (by omega)) (19133 + 1) S mem rds 0
    _ _ 0 (F.at _ _ r1) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 128 19153)).length = 7 from rfl, if_pos hsz.symm,
    show 19133 + 1 + 7 = 19141 by omega] at s6
  have s7 := reach3_step (st3_jumpi_yes E 19141 19153 1 S mem rds 0 (F.byte _ _ r2) (by decide) (F.jd _ q5))
  have s8 := reach3_step (st3_jumpdest E 19153 S mem rds 0 (F.byte _ _ q4))
  obtain ⟨mem', m1, hrun, hinv⟩ := draw65_run E js ss hrec S mem 0 hmem
  have s9 := reach3_seg E drawSeg65 (seg3OK_sound drawSeg65 q2) (19153 + 1) S mem rds 0 _ _ m1 (F.at _ _ q1) hrun
  rw [q3, show 19153 + 1 + 932 = 20086 by omega] at s9
  obtain ⟨⟨m2, s10⟩, hw, hb, hu⟩ := lift65 E F
    (cdword (shCd E.toEnv.cd) 128 :: cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S) mem' rds m1 (drawC js ss) (fun k _ => drawC_lt js ss k)
    (draw_words mem' js ss hinv)
  have h2 := L12e.fwd65_body E F
    (cdword (shCd E.toEnv.cd) 128 :: cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S) (liftMem mem') rds (drawC js ss) (liftV (drawC js ss)) hw hb hu
  obtain ⟨m', h3⟩ := reach3_of_reach E _ m2 _ h2 (fun h => by cases h)
  exact ⟨m', reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 (reach3_trans s10 h3)))))))))⟩

end L12i
