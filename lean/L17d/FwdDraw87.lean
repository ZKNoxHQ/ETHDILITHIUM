/- SPDX-License-Identifier: MIT
   L17d: the 128-byte draw mode of the generic ML-DSA-87 forward kernel (bytes [19153, 20285) of
   tests/generic/forward87.hex, Verity draw87.hex).

   The draw path is DFQ87X2's (L5g `drawSeg87`, runtime [11042, 12174)) with the four calldata words read 32 bytes
   lower (the record has no selector word): `drawHeadG87` / `drawMidG87` replace `draw87Head` / `draw87Mid`, the 60
   insertions `its87 i` are the same instructions (`drawG87_bytes`, kernel-checked against the 87 image). It falls
   into the challenge lift at 20285 (`lift87`) and the NTT body at 3820 (`fwd87_body`).

   As in L12i (`fwd65_draw`), the record conditions are L5g's `DrawOK87` on the calldata moved up by 32 bytes
   (`L12i.shCd`).
   * `drawG87_run`: L5g's `draw87_run` for the generic head and middle (the proof is L5g's, on `shCd`).
   * **`fwd87_draw`**: on 128 bytes whose shifted calldata is a well-formed record of the 60 draws, the kernel
     returns `fwdOut` of the forward NTT of the challenge `drawC87 js ss`, whose coefficients are the residues of the
     60 insertions `Ball.insertN` of SampleInBall (L5g `draw87_noble`). -/
import L17d.FwdRaw87
import L5g.Draw87
import L12i.Draw
set_option autoImplicit false

namespace L17d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.L5g
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.Ball (lane insertE insertN)
open MLDSA.KS.Dec (DInv Scr LaneAt bt bt_lt xw xw_eq mv2 mv_out move_inv move_scr lane_lt lane_lt255 cdword_bt
  SENT scr_store inv_store insertE_lt lanes_word lane4 and2040 sent_one sent_neg selector sizeOps size_plain
  size_run xor_ne entryOps entry_plain entry_run)
open L12i (shCd cdword_sh)

/-- The head of the generic draw path: the sentinel lanes, the first index word (offset 0, stored shifted left by
    3 at 2080) and the first sign word (offset 32). -/
def drawHeadG87 : List Op := [.push 8 72057594037960672, .push 1 136, .shl, .push 0 0, .mstore, .push 2 2040,
  .push 1 3, .push 1 8, .push 0 0, .cdl, .dup 1, .dup 4, .shl, .push 2 2080, .mstore, .push 1 32, .cdl]

/-- The second half of the record: index word at 64, sign word at 96. -/
def drawMidG87 : List Op := [.push 1 64, .cdl, .push 1 5, .shr, .push 2 2079, .mstore, .push 1 96, .cdl]

/-- The instructions of the generic draw path: bytes [19154, 20285) of the kernel. -/
def drawSegG87 : List Op := drawHeadG87 ++ (seg87d 0 32 ++ (drawMidG87 ++ seg87d 32 28))

set_option maxRecDepth 1000000 in
theorem drawG87_bytes : fwd87Slice 19154 ((assemble drawSegG87).map UInt8.toNat) = true ∧ seg3OK drawSegG87 = true ∧
    (assemble drawSegG87).length = 1131 ∧ fwd87Slice 19153 [0x5b] = true ∧ 19153 ∈ fwd87JD := by decide +kernel

theorem headG87_run0 (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E drawHeadG87 (.running ⟨S, mem⟩, m) =
      (.running ⟨cdword E.toEnv.cd 32 :: cdword E.toEnv.cd 0 :: 8 :: 3 :: 2040 :: S,
        mstore (mstore mem 0 SENT) 2080 (wshl 3 (cdword E.toEnv.cd 0))⟩, m') := ⟨_, rfl⟩

theorem midG87_run0 (E : Env3) (G W : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E drawMidG87 (.running ⟨G :: W :: 8 :: 3 :: 2040 :: S, mem⟩, m) =
      (.running ⟨cdword E.toEnv.cd 96 :: G :: W :: 8 :: 3 :: 2040 :: S,
        mstore mem 2079 (cdword E.toEnv.cd 64 / 32)⟩, m') := ⟨_, rfl⟩

theorem headG87_run (E : Env3) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E drawHeadG87 (.running ⟨S, mem⟩, m) =
      (.running ⟨cdword (shCd E.toEnv.cd) 64 :: cdword (shCd E.toEnv.cd) 32 :: 8 :: 3 :: 2040 :: S,
        mstore (mstore mem 0 SENT) 2080 (wshl 3 (cdword (shCd E.toEnv.cd) 32))⟩, m') := by
  rw [show (64 : Nat) = 32 + 32 from rfl, cdword_sh, show (32 : Nat) = 0 + 32 from rfl, cdword_sh]
  exact headG87_run0 E S mem m

theorem midG87_run (E : Env3) (G W : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E drawMidG87 (.running ⟨G :: W :: 8 :: 3 :: 2040 :: S, mem⟩, m) =
      (.running ⟨cdword (shCd E.toEnv.cd) 128 :: G :: W :: 8 :: 3 :: 2040 :: S,
        mstore mem 2079 (cdword (shCd E.toEnv.cd) 96 / 32)⟩, m') := by
  rw [show (128 : Nat) = 96 + 32 from rfl, cdword_sh, show (96 : Nat) = 64 + 32 from rfl, cdword_sh]
  exact midG87_run0 E G W S mem m

/-- The whole generic draw path on lanes (L5g `draw87_run` on the shifted calldata). -/
theorem drawG87_run (E : Env3) (js ss : Nat → Nat) (hrec : ∀ i, i < 60 → DrawOK87 (shCd E.toEnv.cd) i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (m : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ mem' m', run1 E drawSegG87 (.running ⟨S, mem⟩, m) =
        (.running ⟨cdword (shCd E.toEnv.cd) 128 :: cdword (shCd E.toEnv.cd) 64 :: cdword (shCd E.toEnv.cd) 32 :: 8 :: 3 :: 2040 :: S,
          mem'⟩, m') ∧
      DInv mem' (foldE87 js ss 0 60 (fun _ => 0)) 256 := by
  have low (i : Nat) (hi : i < 56) : lane (js i) < 255 ∧ lane (196 + i) < 255 :=
    ⟨lane_lt255 _ (by have := (hrec i (by omega)).le; omega), lane_lt255 _ (by omega)⟩
  have any (i : Nat) (hi : i < 60) : lane (js i) < 256 ∧ lane (196 + i) < 256 :=
    ⟨lane_lt _ (by have := (hrec i hi).le; omega), lane_lt _ (by omega)⟩
  -- head
  obtain ⟨m0, r0⟩ := headG87_run E S mem m
  have inv0 := inv_head87 mem (wshl 3 (cdword (shCd E.toEnv.cd) 32)) hmem
  obtain ⟨scr0, low0⟩ := scr_head87 (mstore mem 0 SENT) (cdword (shCd E.toEnv.cd) 32)
  -- draw 0
  obtain ⟨a0, s0', -, -, -⟩ := condA87 (shCd E.toEnv.cd) 0 _ _ (by decide) (hrec 0 (by decide))
  obtain ⟨mem1, m1, r1, inv1, scr1, hi1⟩ := step87 E (cdword (shCd E.toEnv.cd) 32 :: 8 :: 3 :: 2040 :: S) (its87 0)
    (fun _ => wshl 3 (bt 0 (cdword (shCd E.toEnv.cd) 32))) 0 0 (js 0) (ss 0) (cdword (shCd E.toEnv.cd) 64)
    (it87_0 E _ S) (by decide) 255 255 1 1 _ _ _ m0
    (by
      have hb := bt_lt 0 (cdword (shCd E.toEnv.cd) 32)
      show wshl 3 (bt 0 (cdword (shCd E.toEnv.cd) 32)) = _
      unfold wshl W
      rw [if_pos (by decide), Nat.mod_eq_of_lt (by omega)]
      rw [show dkOf87 0 = 0 from rfl] at a0
      rw [a0]; omega)
    (by rw [show dkOf87 0 = 0 from rfl] at s0'; exact s0') (hrec 0 (by decide)).bit
    (by have := (low 0 (by decide)).1; omega) (Or.inl (low 0 (by decide)).1) (fun p hp => Or.inl hp)
    (Nat.le_refl _) (fun h => absurd h (by decide)) inv0 scr0
  -- draws 1 to 31
  obtain ⟨mem2, m2, r2, inv2, -, -⟩ := chain87 E (cdword (shCd E.toEnv.cd) 32 :: 8 :: 3 :: 2040 :: S)
    (cdword (shCd E.toEnv.cd) 32 / 32) (cdword (shCd E.toEnv.cd) 64) 255 (fun M => M 2111 = cdword (shCd E.toEnv.cd) 32 * 8 % 256) js ss
    (fun M M' h hq => by rw [h 2111 (by decide)]; exact hq) (by decide) 31 1 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3, ck, ce⟩ := condA87 (shCd E.toEnv.cd) i _ _ (by omega) (hrec i (by omega))
      refine ⟨semA87 E _ S i h1 (by omega), fun M hs hq => ?_, c2, c3, (low i (by omega)).1, (low i (by omega)).2⟩
      rw [ck] at c1
      rw [ck, ce, xwA M _ i h1 (by omega) hs hq, c1]
      omega)
    mem1 _ m1 inv1 scr1 (by rw [hi1 2111 (by decide)]; exact low0)
  -- second half of the record
  obtain ⟨m3, r3⟩ := midG87_run E (cdword (shCd E.toEnv.cd) 64) (cdword (shCd E.toEnv.cd) 32) S mem2 m2
  have inv3 := inv_store mem2 _ (cdword (shCd E.toEnv.cd) 96 / 32) inv2
  have scr3 := scr_store mem2 (cdword (shCd E.toEnv.cd) 96 / 32)
  -- draw 32 (byte 0 of the second words, scratch from byte 0)
  obtain ⟨b1, b2, b3, bex, bk⟩ := condB87 (shCd E.toEnv.cd) 32 _ _ (by decide) (by decide) (hrec 32 (by decide))
  obtain ⟨mem4, m4, r4, inv4, scr4, -⟩ := step87 E (cdword (shCd E.toEnv.cd) 64 :: cdword (shCd E.toEnv.cd) 32 :: 8 :: 3 :: 2040 :: S)
    (its87 32) _ (dkOf87 32) 32 (js 32) (ss 32) (cdword (shCd E.toEnv.cd) 128)
    (semB87 E _ _ S 32 (by decide) (by decide)) (by decide) 255 255 0 1 _ _ _ m3
    (by rw [xwB _ _ _ _ 0 bex (by rw [bk]; decide) (Nat.zero_le _) scr3]; exact b1) b2 b3
    (by have := (low 32 (by decide)).1; omega) (Or.inl (low 32 (by decide)).1) (fun p hp => Or.inl hp)
    (Nat.zero_le _) (fun h => absurd h (by decide)) inv3 scr3
  -- draws 33 to 55
  obtain ⟨mem5, m5, r5, inv5, scr5, -⟩ := chain87 E (cdword (shCd E.toEnv.cd) 64 :: cdword (shCd E.toEnv.cd) 32 :: 8 :: 3 :: 2040 :: S)
    (cdword (shCd E.toEnv.cd) 96 / 32) (cdword (shCd E.toEnv.cd) 128) 255 (fun _ => True) js ss (fun _ _ _ _ => trivial)
    (by decide) 23 33 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3, ce, ck⟩ := condB87 (shCd E.toEnv.cd) i _ _ (by omega) (by omega) (hrec i (by omega))
      refine ⟨semB87 E _ _ S i (by omega) (by omega), fun M hs _ => ?_, c2, c3, (low i (by omega)).1,
        (low i (by omega)).2⟩
      rw [xwB M _ _ _ 1 ce (by rw [ck]; omega) (by rw [ck]; omega) hs]
      exact c1)
    mem4 _ m4 inv4 scr4 trivial
  -- draw 56 writes lane 255
  obtain ⟨d1, d2, d3, dex, dk⟩ := condB87 (shCd E.toEnv.cd) 56 _ _ (by decide) (by decide) (hrec 56 (by decide))
  obtain ⟨mem6, m6, r6, inv6, scr6, -⟩ := step87 E (cdword (shCd E.toEnv.cd) 64 :: cdword (shCd E.toEnv.cd) 32 :: 8 :: 3 :: 2040 :: S)
    (its87 56) _ (dkOf87 56) 56 (js 56) (ss 56) (cdword (shCd E.toEnv.cd) 128)
    (semB87 E _ _ S 56 (by decide) (by decide)) (by decide) 255 256 1 1 _ _ _ m5
    (by rw [xwB _ _ _ _ 1 dex (by rw [dk]; decide) (by rw [dk]; decide) scr5]; exact d1) d2 d3
    (by have := (any 56 (by decide)).1; omega)
    (by
      have hle := (hrec 56 (by decide)).le
      by_cases e : js 56 = 252
      · exact Or.inr (by rw [e])
      · exact Or.inl (lane_lt255 _ (by omega)))
    (fun p hp => by rw [lane252_87]; omega) (Nat.le_refl _) (fun h => absurd h (by decide)) inv5 scr5
  -- draws 57 to 59
  obtain ⟨mem7, m7, r7, inv7, -, -⟩ := chain87 E (cdword (shCd E.toEnv.cd) 64 :: cdword (shCd E.toEnv.cd) 32 :: 8 :: 3 :: 2040 :: S)
    (cdword (shCd E.toEnv.cd) 96 / 32) (cdword (shCd E.toEnv.cd) 128) 256 (fun _ => True) js ss (fun _ _ _ _ => trivial)
    (Nat.le_refl _) 3 57 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3, ce, ck⟩ := condB87 (shCd E.toEnv.cd) i _ _ (by omega) (by omega) (hrec i (by omega))
      refine ⟨semB87 E _ _ S i (by omega) (by omega), fun M hs _ => ?_, c2, c3, (any i (by omega)).1,
        (any i (by omega)).2⟩
      rw [xwB M _ _ _ 1 ce (by rw [ck]; omega) (by rw [ck]; omega) hs]
      exact c1)
    mem6 _ m6 inv6 scr6 trivial
  refine ⟨mem7, m7, ?_, ?_⟩
  · unfold drawSegG87
    rw [seg_split87A, seg_split87]
    simp only [run1_append]
    rw [r0, r1, r2, r3, r4, r5, r6, r7]
  · rw [fold60]
    exact inv7

/-- From the lift at 20285 to the NTT body at 3820, on a memory whose words 1..64 hold the packed coefficients
    of c (the lift part of `fwd87_raw`). -/
theorem lift87 (E : Env3) (F : FwdCode87 E) (S : List Nat) (mem : Nat → Nat) (rds m : Nat) (c : Nat → Nat)
    (hcq : ∀ k, k < 256 → c k < 8380417)
    (hw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    (∃ m', Reach3 E (.run ⟨20285, S, mem, rds⟩, m) (.run ⟨3820, S, liftMem mem, rds⟩, m')) ∧
    (∀ n, n < 64 → wordAt (liftMem mem) (32 * (n + 1)) = inWordOf (liftV c) n) ∧
    (∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ liftV c n i ∧ liftV c n i ≤ hiRow.getD (n / 8) 0) ∧
    (∀ n, n < 64 → ∀ i, i < 4 → liftV c n i % 8380417 = (c (4 * n + i) : Int) % 8380417) := by
  obtain ⟨_, _, _, _, r5, r6, r7, r8⟩ := raw87_bytes
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have hjp := F.at _ _ r8
  have t0 := reach_step (st_jumpdest E.toEnv 20285 S mem rds (F.byte _ _ r6))
  have t1 := reach_seg E.toEnv liftOps (segOK_sound _ hseg) (20285 + 1) S mem rds S
    (liftMem mem) (by rw [hbytes]; exact F.at _ _ r7) (lift_run E.toEnv.cd S _)
  rw [hlen', show 20285 + 1 + 335 = 20621 by omega] at t1
  have b0 : E.toEnv.code 20621 = 0x61 := hjp 0 (by show (0 : Nat) < 4; omega)
  have b1 : E.toEnv.code (20621 + 1) = 3820 / 256 := hjp 1 (by show (1 : Nat) < 4; omega)
  have b2 : E.toEnv.code (20621 + 2) = 3820 % 256 := hjp 2 (by show (2 : Nat) < 4; omega)
  have b3 : E.toEnv.code (20621 + 3) = 0x56 := hjp 3 (by show (3 : Nat) < 4; omega)
  have t2 := reach_step (st_push2 E.toEnv 20621 S (liftMem mem) rds b0)
  rw [b1, b2] at t2
  have t3 := reach_step (st_jump E.toEnv (20621 + 3) 3820 S (liftMem mem) rds b3
    (F.jd _ (dec87_bytes.2.2.2.2.2.2.1)))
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

/-- **The generic ML-DSA-87 forward kernel on a draw record of 128 bytes**: it returns `fwdOut` of the forward
    NTT of the challenge built by the 60 insertions of the record. -/
theorem fwd87_draw (E : Env3) (F : FwdCode87 E) (hsz : E.cdsize = 128) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 60 → DrawOK87 (shCd E.toEnv.cd) i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0)
      (.ret (L12e.fwdOut fun k => (transformE false (drawC87 js ss)).getD k 0), m') := by
  obtain ⟨-, -, -, d6⟩ := disp87_bytes
  obtain ⟨r1, r2, _, _, _, _, _, _⟩ := raw87_bytes
  obtain ⟨q1, q2, q3, q4, q5⟩ := drawG87_bytes
  have s4 := route87 E F (by rw [hsz]; decide) S mem rds
  rw [if_neg (by rw [hsz]; decide)] at s4
  have s5 := reach3_step (st3_jumpi_no E 19133 20625 S mem rds 0 (F.byte _ _ d6))
  have s6 := reach3_seg E (sizeOps 128 19153) (size_plain _ _ (by decide) (by omega)) (19133 + 1) S mem rds 0
    _ _ 0 (F.at _ _ r1) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 128 19153)).length = 7 from rfl, if_pos hsz.symm,
    show 19133 + 1 + 7 = 19141 by omega] at s6
  have s7 := reach3_step (st3_jumpi_yes E 19141 19153 1 S mem rds 0 (F.byte _ _ r2) (by decide) (F.jd _ q5))
  have s8 := reach3_step (st3_jumpdest E 19153 S mem rds 0 (F.byte _ _ q4))
  obtain ⟨mem', m1, hrun, hinv⟩ := drawG87_run E js ss hrec S mem 0 hmem
  have s9 := reach3_seg E drawSegG87 (seg3OK_sound drawSegG87 q2) (19153 + 1) S mem rds 0 _ _ m1 (F.at _ _ q1) hrun
  rw [q3, show 19153 + 1 + 1131 = 20285 by omega] at s9
  obtain ⟨⟨m2, s10⟩, hw, hb, hu⟩ := lift87 E F
    (cdword (shCd E.toEnv.cd) 128 :: cdword (shCd E.toEnv.cd) 64 :: cdword (shCd E.toEnv.cd) 32 :: 8 :: 3 :: 2040 :: S)
    mem' rds m1 (drawC87 js ss) (fun k _ => drawC87_lt js ss k) (draw87_words mem' js ss hinv)
  have h2 := fwd87_body E F
    (cdword (shCd E.toEnv.cd) 128 :: cdword (shCd E.toEnv.cd) 64 :: cdword (shCd E.toEnv.cd) 32 :: 8 :: 3 :: 2040 :: S)
    (liftMem mem') rds (drawC87 js ss) (liftV (drawC87 js ss)) hw hb hu
  obtain ⟨m', h3⟩ := reach3_of_reach E _ m2 _ h2 (fun h => by cases h)
  exact ⟨m', reach3_trans s4 (reach3_trans s5 (reach3_trans s6 (reach3_trans s7 (reach3_trans s8
    (reach3_trans s9 (reach3_trans s10 h3))))))⟩

/-- The draw mode against SampleInBall's insertions (L5g `draw87_noble`), in the matrix lane layout. -/
theorem fwd87_draw_words (E : Env3) (F : FwdCode87 E) (hsz : E.cdsize = 128) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 60 → DrawOK87 (shCd E.toEnv.cd) i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret B, m') ∧
      L12g.FwdOut65 B (fun k => (transformE false (drawC87 js ss)).getD k 0) ∧
      ∀ k, drawC87 js ss k = Ball.repr (foldN87 js ss 0 60 (fun _ => 0) k) := by
  obtain ⟨m', h⟩ := fwd87_draw E F hsz js ss hrec S mem rds hmem
  exact ⟨_, m', h, L12h.fwdOut65_ntt _, draw87_noble js ss⟩

end L17d
