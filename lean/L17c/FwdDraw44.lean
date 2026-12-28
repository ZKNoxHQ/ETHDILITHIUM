/- SPDX-License-Identifier: MIT
   L17c: the 128-byte draw mode of the generic ML-DSA-44 forward kernel (bytes [19549, 20302) of
   tests/generic/forward44.hex).

   The draw path is DFQ44X2's (L5e `drawSeg44`, runtime [11438, 12191)) with the four calldata words read 32 bytes
   lower (no selector word): the head and middle are L12i's `drawHead65` / `drawMid65` (the generic ML-DSA-65
   kernel's), the 39 insertions `its44 i` are L5e's instructions. It falls into the challenge lift at 20302 and
   the NTT body at 4216 (`fwd44_body`).

   `fwd44_draw`: on 128 bytes whose shifted calldata (L12i `shCd`) is a well-formed record (L5e's `DrawOK44` for
   the 39 draws), the kernel returns `fwdOut` of nist-lean's NTT of the challenge `drawC44 js ss` (the 39
   insertions of SampleInBall, L5e `draw44_noble`). -/
import L17c.FwdRaw44
import L12i.Draw
import L5e.Draw44
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Inv (pk eqNL_eq)
open MLDSA.Ball (lane)
open MLDSA.KS.Dec (DInv lane_lt lane_lt255 inv_head inv_store scr_store SENT sizeOps size_plain size_run xor_ne)
open MLDSA.KS.L5e (DrawOK44 seg44d its44 chain44 condA44 condB44 semA44 semB44 step44_inv lane252_44 fold39
  seg44d_split foldE44 dkOf44 drawC44 drawC44_lt draw44_words)
open L12i (shCd drawHead65 drawMid65 head65_run mid65_run)

/-- The instructions of the draw path: bytes [19550, 20302) of the kernel. -/
def drawSegG44 : List Op := drawHead65 ++ (seg44d 0 24 ++ (drawMid65 ++ (seg44d 24 11 ++ seg44d 35 4)))

set_option maxRecDepth 1000000 in
theorem draw44_bytesG : fwdSlice44 19550 ((assemble drawSegG44).map UInt8.toNat) = true ∧
    seg3OK drawSegG44 = true ∧ (assemble drawSegG44).length = 752 ∧ fwdSlice44 19549 [0x5b] = true ∧
    19549 ∈ fwd44JD := by decide +kernel

/-- The whole draw path on lanes (L5e `draw44_run` on the shifted calldata). -/
theorem drawG44_run (E : Env3) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 39 → DrawOK44 (shCd E.toEnv.cd) i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (m : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ mem' m', run1 E drawSegG44 (.running ⟨S, mem⟩, m) =
        (.running ⟨cdword (shCd E.toEnv.cd) 128 :: cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S, mem'⟩, m') ∧
      DInv mem' (foldE44 js ss 0 39 (fun _ => 0)) 256 := by
  have low (i : Nat) (hi : i < 35) : lane (js i) < 255 ∧ lane (217 + i) < 255 :=
    ⟨lane_lt255 _ (by have := (hrec i (by omega)).le; omega), lane_lt255 _ (by omega)⟩
  have any (i : Nat) (hi : i < 39) : lane (js i) < 256 ∧ lane (217 + i) < 256 :=
    ⟨lane_lt _ (by have := (hrec i hi).le; omega), lane_lt _ (by omega)⟩
  obtain ⟨m0, r0⟩ := head65_run E S mem m
  have inv0 := inv_head mem (cdword (shCd E.toEnv.cd) 32 / 32) hmem
  have scr0 := scr_store (mstore mem 0 SENT) (cdword (shCd E.toEnv.cd) 32 / 32)
  obtain ⟨mem1, m1, r1, inv1, _⟩ := chain44 E (5 :: 8 :: 2040 :: S) (cdword (shCd E.toEnv.cd) 32)
    (cdword (shCd E.toEnv.cd) 64) 255 0 js ss (fun _ => Nat.le_refl _) (by decide) 24 0 (by decide)
    (fun i _ hi => by
      obtain ⟨c1, c2, c3⟩ := condA44 (shCd E.toEnv.cd) i _ _ (by omega) (hrec i (by omega))
      exact ⟨semA44 E S i (by omega), c1, c2, c3, (low i (by omega)).1, (low i (by omega)).2, Nat.zero_le _⟩)
    _ _ m0 inv0 scr0
  obtain ⟨m2, r2⟩ := mid65_run E (cdword (shCd E.toEnv.cd) 64) S mem1 m1
  have inv2 := inv_store mem1 _ (cdword (shCd E.toEnv.cd) 96 / 32) inv1
  have scr2 := scr_store mem1 (cdword (shCd E.toEnv.cd) 96 / 32)
  obtain ⟨mem3, m3, r3, inv3, scr3⟩ := chain44 E (cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S)
    (cdword (shCd E.toEnv.cd) 96) (cdword (shCd E.toEnv.cd) 128) 255 0 js ss (fun _ => Nat.le_refl _) (by decide)
    11 24 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3⟩ := condB44 (shCd E.toEnv.cd) i _ _ (by omega) (by omega) (hrec i (by omega))
      exact ⟨semB44 E _ S i h1 (by omega), c1, c2, c3, (low i (by omega)).1, (low i (by omega)).2, Nat.zero_le _⟩)
    _ _ m2 inv2 scr2
  obtain ⟨c1, c2, c3⟩ := condB44 (shCd E.toEnv.cd) 35 _ _ (by decide) (by decide) (hrec 35 (by decide))
  obtain ⟨mem4, m4, r4, inv4, scr4⟩ := step44_inv E (cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S)
    (cdword (shCd E.toEnv.cd) 96) (cdword (shCd E.toEnv.cd) 128) 35 (its44 35)
    (semB44 E _ S 35 (by decide) (by decide))
    (js 35) (ss 35) 255 256 0 1 (by decide) c1 c2 c3 (by have := (any 35 (by decide)).1; omega)
    (by
      have hle := (hrec 35 (by decide)).le
      by_cases e : js 35 = 252
      · exact Or.inr (by rw [e])
      · exact Or.inl (lane_lt255 _ (by omega)))
    (fun p hp => by rw [lane252_44]; omega) (Nat.zero_le _) (by decide) (fun h => absurd h (by decide))
    mem3 _ m3 inv3 scr3
  obtain ⟨mem5, m5, r5, inv5, _⟩ := chain44 E (cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S)
    (cdword (shCd E.toEnv.cd) 96) (cdword (shCd E.toEnv.cd) 128) 256 1 js ss (fun h => absurd h (by decide))
    (Nat.le_refl _) 3 36 (by decide)
    (fun i h1 hi => by
      obtain ⟨c1, c2, c3⟩ := condB44 (shCd E.toEnv.cd) i _ _ (by omega) (by omega) (hrec i (by omega))
      refine ⟨semB44 E _ S i (by omega) (by omega), c1, c2, c3, (any i (by omega)).1, (any i (by omega)).2, ?_⟩
      unfold dkOf44; rw [if_neg (by omega)]; omega)
    mem4 _ m4 inv4 scr4
  refine ⟨mem5, m5, ?_, ?_⟩
  · unfold drawSegG44
    rw [seg44d_split, run1_append, r0, run1_append, r1, run1_append, r2, run1_append, r3, run1_append, r4, r5]
  · rw [fold39]
    exact inv5

/-- **The generic ML-DSA-44 forward kernel on a draw record of 128 bytes**: it returns `fwdOut` of the forward
    NTT of the challenge built by the 39 insertions of the record. -/
theorem fwd44_draw (E : Env3) (F : FwdCode44 E) (hsz : E.cdsize = 128) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 39 → DrawOK44 (shCd E.toEnv.cd) i (js i) (ss i))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0)
      (.ret (L12e.fwdOut fun k => (transformE false (drawC44 js ss)).getD k 0), m') := by
  obtain ⟨b1, b2, -⟩ := resp_bytes
  obtain ⟨d0, d1, d2, d3, -⟩ := hint_disp_bytes
  obtain ⟨r1, r2, -, -, r5, r6, r7, r8, r9⟩ := raw_bytes44
  obtain ⟨q1, q2, q3, q4, q5⟩ := draw44_bytesG
  have s1 := reach3_seg E entF44 (seg3OK_sound _ (by decide)) 0 S mem rds 0 _ _ 0 (F.at _ _ b1)
    (entF44_run E S mem)
  rw [show (assemble entF44).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 8) 19521 _ S mem rds 0 (F.byte _ _ b2)
    (xor_ne 582 E.cdsize (by rw [hsz]; decide)) (F.jd _ d1))
  have s3 := reach3_step (st3_jumpdest E 19521 S mem rds 0 (F.byte _ _ d0))
  have s4 := reach3_seg E (sizeOps 116 20642) (size_plain _ _ (by decide) (by omega)) (19521 + 1)
    S mem rds 0 _ _ 0 (F.at _ _ d2) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 20642)).length = 7 from rfl, if_neg (by rw [hsz]; decide),
    show 19521 + 1 + 7 = 19529 by omega] at s4
  have s5 := reach3_step (st3_jumpi_no E 19529 20642 S mem rds 0 (F.byte _ _ d3))
  have s6 := reach3_seg E (sizeOps 128 19549) (size_plain _ _ (by decide) (by omega)) (19529 + 1) S mem rds 0
    _ _ 0 (F.at _ _ r1) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 128 19549)).length = 7 from rfl, if_pos hsz.symm,
    show 19529 + 1 + 7 = 19537 by omega] at s6
  have s7 := reach3_step (st3_jumpi_yes E 19537 19549 1 S mem rds 0 (F.byte _ _ r2) (by decide) (F.jd _ q5))
  have s8 := reach3_step (st3_jumpdest E 19549 S mem rds 0 (F.byte _ _ q4))
  obtain ⟨mem', m1, hrun, hinv⟩ := drawG44_run E js ss hrec S mem 0 hmem
  have s9 := reach3_seg E drawSegG44 (seg3OK_sound drawSegG44 q2) (19549 + 1) S mem rds 0 _ _ m1 (F.at _ _ q1)
    hrun
  rw [q3, show 19549 + 1 + 752 = 20302 by omega] at s9
  -- the lift (as in `fwd44_raw`)
  obtain ⟨hbytes, hseg, hlen⟩ := lift_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen' : (assemble liftOps).length = 335 := by
    have := congrArg List.length hbytes
    rw [List.length_map, hlen] at this
    exact this
  have hjp := F.at _ _ r8
  generalize cdword (shCd E.toEnv.cd) 128 :: cdword (shCd E.toEnv.cd) 64 :: 5 :: 8 :: 2040 :: S = T at s9
  have t0 := reach_step (st_jumpdest E.toEnv 20302 T mem' rds (F.byte _ _ r6))
  have t1 := reach_seg E.toEnv liftOps (segOK_sound _ hseg) (20302 + 1) T mem' rds T
    (liftMem mem') (by rw [hbytes]; exact F.at _ _ r7) (lift_run E.toEnv.cd T _)
  rw [hlen', show 20302 + 1 + 335 = 20638 by omega] at t1
  have b0 : E.toEnv.code 20638 = 0x61 := hjp 0 (by show (0 : Nat) < 4; omega)
  have b1' : E.toEnv.code (20638 + 1) = 4216 / 256 := hjp 1 (by show (1 : Nat) < 4; omega)
  have b2' : E.toEnv.code (20638 + 2) = 4216 % 256 := hjp 2 (by show (2 : Nat) < 4; omega)
  have b3 : E.toEnv.code (20638 + 3) = 0x56 := hjp 3 (by show (3 : Nat) < 4; omega)
  have t2 := reach_step (st_push2 E.toEnv 20638 T (liftMem mem') rds b0)
  rw [b1', b2'] at t2
  have t3 := reach_step (st_jump E.toEnv (20638 + 3) 4216 T (liftMem mem') rds b3 (F.jd _ r9))
  have t4 := fwd44_body E F T (liftMem mem') rds (drawC44 js ss) (liftV (drawC44 js ss))
    (liftMem_word _ _ (fun k _ => drawC44_lt js ss k) (draw44_words mem' js ss hinv))
    (by
      intro n hn i hi
      have hci := drawC44_lt js ss (4 * n + i)
      unfold liftV
      rcases rows n hn with ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ | ⟨h1, h2, _⟩ <;> rw [h1, h2] <;> omega)
    (by
      intro n hn i hi
      unfold liftV
      rcases rows n hn with ⟨h1, _, _⟩ | ⟨h1, _, _⟩ | ⟨h1, _, _⟩ <;> rw [h1] <;> omega)
  obtain ⟨m', hm'⟩ := reach3_of_reach E _ m1 _ (reach_trans t0 (reach_trans t1 (reach_trans t2 (reach_trans t3 t4))))
    (fun h => by cases h)
  exact ⟨m', reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 hm'))))))))⟩

end L17c
