/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/T/HFirst.lean to the helper V20.
   L2c: the helper on 832 and 1088 bytes (the FIRST chain): leg 0 absorbs block 0, the legs BLOCK1 to
   BLOCK5 (and BLOCK6, BLOCK7 for 1088 bytes) absorb one full block each, TAIL16 (832 bytes: 16 bytes
   and the padding) or BLOCK8 (1088 bytes: the padding block) the last one; each leg is followed by
   the 24 rounds, the last by the output leg. -/
import L23a.H.T.FirstChecks1
import L23a.H.T.FirstChecks2
import MLDSA.KS.Helper.T.Absorb
import L23a.H.S.ShortChecks0

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

theorem cdOfL_zero (I : List Nat) (j : Nat) (hj : I.length ≤ j) : cdOfL I j = 0 := by
  unfold cdOfL
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none hj]
  rfl

theorem hz_some (E : Env3) (I : List Nat) (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) :
    ∀ m, some I.length = some m → E.cdsize = m ∧ ∀ j, m ≤ j → E.toEnv.cd j = 0 := by
  intro m h
  simp only [Option.some.injEq] at h
  subst h
  exact ⟨hsz, fun j hj => by rw [hcd]; exact cdOfL_zero I j hj⟩

theorem hz_none (E : Env3) : ∀ m, (none : Option Nat) = some m → E.cdsize = m ∧ ∀ j, m ≤ j → E.toEnv.cd j = 0 := by
  intro m h; cases h

/-- A leg of the FIRST chain from pc 12370, then the 24 rounds. -/
theorem first_step (E : Env3) (hE : HCode E sJds) (zero : Option Nat) (base : Nat)
    (hz : ∀ m, zero = some m → E.cdsize = m ∧ ∀ j, m ≤ j → E.toEnv.cd j = 0)
    (ps : List PieceS) (L : Nat) (F : List Seg) (L' sh : Nat) (F' : List Seg) (r : Nat) (pad : Bool)
    (hchk : legCheck8 (relCtx 1600 312 zero base) ps 12370 (startK8 L F) (σB true 1920 r pad) L' sh F' = true)
    (hL : L < 2 ^ 256) (hL' : L' < 2 ^ 256) (h8 : sh % 8 = 0)
    (D : List Nat) (hD : ∀ v ∈ D, v < 256) (hDr : D.length = r)
    (hDcd : ∀ j, j < r → D.getD j 0 = (E.toEnv.cd (base + 40 + j)).toNat) (hpad : pad = false → r = 136)
    (Sp : Nat → Nat) (hSp : ∀ i, Sp i < 2 ^ 64) (a : Array UInt64) (G : Nat → Nat) (hSA : ∀ l, l < 25 → Sp l = extL a G l)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hs : StOK (ρA (extL a G)) st mem finStateS8)
    (hG : ∀ i, i < 4 → extL a G (57 + i) = L / 2 ^ (64 * (3 - i)) % 2 ^ 64)
    (hF2 : wlen F = 2048) (hF : ∀ A', SegsOK (ρL 1600 A' E.toEnv.cd base) (bitM mem) 2304 F) :
    ∃ st' mem' G', Run E ⟨12370, st, mem, rds⟩ buf ⟨12370, st', mem', rds⟩ buf ∧
      StOK (ρA (extL (kRC.foldl kRound (a0Of (xorBlock Sp (if pad then padBlock D else D)))) G')) st' mem' finStateS8 ∧
      (∀ i, i < 4 → extL (kRC.foldl kRound (a0Of (xorBlock Sp (if pad then padBlock D else D)))) G' (57 + i) =
        L' / 2 ^ (64 * (3 - i)) % 2 ^ 64) ∧
      wlen F' = 2048 ∧ (∀ A', SegsOK (ρL 1600 A' E.toEnv.cd (base + sh / 8)) (bitM mem') 2304 F') := by
  have h0 := start_ok8 a G L hL hG E.toEnv.cd base F hF2 st mem hs (hF _)
  have hB : ∀ x, (if pad then padBlock D else D).getD x 0 < 256 := by
    intro x; split
    · exact getD_byte _ (padBlock_lt D hD) x
    · exact getD_byte _ hD x
  have hσ := σB_ok 1600 (by decide) (extL a G) Sp hSA E.toEnv.cd base (base + 40) 1920 r true pad (by omega)
    (by omega) (by decide) D hD hDr (fun j hj => hDcd j hj) hpad
  simp only [↓reduceIte] at hσ
  exact leg_run8 E hE zero base hz ps 12370 _ _ L' sh F' hchk hL' h8 (extL a G) st mem rds buf h0 _
    (fun i _ => xorBlock_lt Sp hSp _ hB i) hσ

/-- The lanes after a leg: the permutation of the absorbed state. -/
theorem lanes_after (S : Nat → Nat) (G : Nat → Nat) (l : Nat) (hl : l < 25) :
    keccakF S l = extL (kRC.foldl kRound (a0Of S)) G l := by
  rw [extL_lo _ _ _ hl]; exact (lanes_fin S l).symm

theorem blk_cd (E : Env3) (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hcd : E.toEnv.cd = cdOfL I) (b : Nat) :
    ∀ j, j < 136 → ((I.drop b).take 136).getD j 0 = (E.toEnv.cd (b + j)).toNat := by
  intro j hj
  rw [blk_getD I hI b j, if_pos hj, hcd]

theorem blk_len (I : List Nat) (b : Nat) (h : b + 136 ≤ I.length) : ((I.drop b).take 136).length = 136 := by
  simp; omega

theorem blk_bytes (I : List Nat) (hI : ∀ v ∈ I, v < 256) (b : Nat) : ∀ v ∈ (I.drop b).take 136, v < 256 :=
  fun v hv => hI v (List.mem_of_mem_drop (List.mem_of_mem_take hv))

theorem fin_of8 (A : Nat → Nat) (st : List Nat) (mem : Nat → Nat) (h : StOK (ρA A) st mem finStateS8) :
    StOK (ρA A) st mem finStateS :=
  ⟨h.1, ((memS8_iff _ (ρA A) mem).1 h.2).1⟩

/-- **The helper on 832 bytes.** -/
theorem helper_832 (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hn : I.length = 832)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  have hzs := hz_some E I hcd hsz
  rw [hn] at hzs
  have hzn := hz_none E
  -- leg 0
  have hσ0 := σB_ok 1600 (by decide) (fun _ => 0) (fun _ => 0) (fun _ _ => rfl) E.toEnv.cd 0 0 1600 136 false false
    (by omega) (by omega) (by decide) ((I.drop 0).take 136) (blk_bytes I hI 0) (blk_len I 0 (by omega))
    (blk_cd E I hI hcd 0) (fun _ => rfl)
  simp only [Bool.false_eq_true, ↓reduceIte] at hσ0
  obtain ⟨st1, mem1, G1, r1, s1, g1, w1, f1⟩ := leg_run8 E hE (some 832) 0 hzs legF832 0 ⟨[], memZ⟩ _ BLOCK1 768 frame1
    chkF832_ok (by decide) (by decide) (fun _ => 0) [] (fun _ => 0) rds buf ⟨trivial, memZ_ok _⟩ _
    (fun i _ => xorBlock_lt _ (fun _ => by decide) _ (fun x => getD_byte _ (blk_bytes I hI 0) x) i) hσ0
  -- blocks 1 to 5
  obtain ⟨st2, mem2, G2, r2, s2, g2, w2, f2⟩ := first_step E hE none 96 hzn legB1 BLOCK1 frame1 BLOCK2 1088 frame2 136
    false chkB1_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 136) (blk_len I 136 (by omega))
    (blk_cd E I hI hcd 136) (fun _ => rfl) (chainS keccakF I 1) (keccakF_lt _) _ G1
    (fun l hl => lanes_after _ G1 l hl) st1 mem1 rds buf s1 g1 w1 f1
  obtain ⟨st3, mem3, G3, r3, s3, g3, w3, f3⟩ := first_step E hE none 232 hzn legB2 BLOCK2 frame2 BLOCK3 1088 frame3 136
    false chkB2_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 272) (blk_len I 272 (by omega))
    (blk_cd E I hI hcd 272) (fun _ => rfl) (chainS keccakF I 2) (keccakF_lt _) _ G2
    (fun l hl => lanes_after _ G2 l hl) st2 mem2 rds buf s2 g2 w2 f2
  obtain ⟨st4, mem4, G4, r4, s4, g4, w4, f4⟩ := first_step E hE none 368 hzn legB3 BLOCK3 frame3 BLOCK4 1088 frame4 136
    false chkB3_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 408) (blk_len I 408 (by omega))
    (blk_cd E I hI hcd 408) (fun _ => rfl) (chainS keccakF I 3) (keccakF_lt _) _ G3
    (fun l hl => lanes_after _ G3 l hl) st3 mem3 rds buf s3 g3 w3 f3
  obtain ⟨st5, mem5, G5, r5, s5, g5, w5, f5⟩ := first_step E hE none 504 hzn legB4 BLOCK4 frame4 BLOCK5 1088 frame5 136
    false chkB4_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 544) (blk_len I 544 (by omega))
    (blk_cd E I hI hcd 544) (fun _ => rfl) (chainS keccakF I 4) (keccakF_lt _) _ G4
    (fun l hl => lanes_after _ G4 l hl) st4 mem4 rds buf s4 g4 w4 f4
  obtain ⟨st6, mem6, G6, r6, s6, g6, w6, f6⟩ := first_step E hE (some 832) 640 hzs legB5a BLOCK5 frame5 TAIL16 1088
    frame6a 136 false chkB5a_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 680) (blk_len I 680 (by omega))
    (blk_cd E I hI hcd 680) (fun _ => rfl) (chainS keccakF I 5) (keccakF_lt _) _ G5
    (fun l hl => lanes_after _ G5 l hl) st5 mem5 rds buf s5 g5 w5 f5
  -- TAIL16: 16 bytes and the padding
  have hD16 : (I.drop 816).length = 16 := by simp; omega
  obtain ⟨st7, mem7, G7, r7, s7, g7, _, _⟩ := first_step E hE (some 832) 776 hzs legT16 TAIL16 frame6a OUTPUT 0
    [(2048, none)] 16 true chkT16_ok (by decide) (by decide) (by decide) (I.drop 816)
    (fun v hv => hI v (List.mem_of_mem_drop hv)) hD16
    (fun j _ => by rw [drop_getD I hI, hcd]) (fun h => by cases h) (chainS keccakF I 6) (keccakF_lt _) _ G6
    (fun l hl => lanes_after _ G6 l hl) st6 mem6 rds buf s6 g6 w6 f6
  simp only [↓reduceIte] at s7 g7
  have hout := out_run E hE out_ok _ g7 st7 mem7 rds buf (fin_of8 _ st7 mem7 s7)
  have e : squeeze (extL (kRC.foldl kRound (a0Of (xorBlock (chainS keccakF I 6) (padBlock (I.drop 816))))) G7) 136 =
      shakeK I := by
    unfold shakeK shakeP
    rw [absorb_chain, hn]
    apply squeeze_eq17 _ _ 136 (by decide)
    intro l hl
    rw [extL_lo _ _ _ (by omega)]
    exact lanes_fin _ l
  rw [← e]
  exact run_end (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 (run_trans r5 (run_trans r6 r7)))))) hout

/-- **The helper on 1088 bytes.** -/
theorem helper_1088 (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hn : I.length = 1088)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  have hzs := hz_some E I hcd hsz
  rw [hn] at hzs
  have hzn := hz_none E
  have hσ0 := σB_ok 1600 (by decide) (fun _ => 0) (fun _ => 0) (fun _ _ => rfl) E.toEnv.cd 0 0 1600 136 false false
    (by omega) (by omega) (by decide) ((I.drop 0).take 136) (blk_bytes I hI 0) (blk_len I 0 (by omega))
    (blk_cd E I hI hcd 0) (fun _ => rfl)
  simp only [Bool.false_eq_true, ↓reduceIte] at hσ0
  obtain ⟨st1, mem1, G1, r1, s1, g1, w1, f1⟩ := leg_run8 E hE (some 1088) 0 hzs legF1088 0 ⟨[], memZ⟩ _ BLOCK1 768 frame1
    chkF1088_ok (by decide) (by decide) (fun _ => 0) [] (fun _ => 0) rds buf ⟨trivial, memZ_ok _⟩ _
    (fun i _ => xorBlock_lt _ (fun _ => by decide) _ (fun x => getD_byte _ (blk_bytes I hI 0) x) i) hσ0
  obtain ⟨st2, mem2, G2, r2, s2, g2, w2, f2⟩ := first_step E hE none 96 hzn legB1 BLOCK1 frame1 BLOCK2 1088 frame2 136
    false chkB1_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 136) (blk_len I 136 (by omega))
    (blk_cd E I hI hcd 136) (fun _ => rfl) (chainS keccakF I 1) (keccakF_lt _) _ G1
    (fun l hl => lanes_after _ G1 l hl) st1 mem1 rds buf s1 g1 w1 f1
  obtain ⟨st3, mem3, G3, r3, s3, g3, w3, f3⟩ := first_step E hE none 232 hzn legB2 BLOCK2 frame2 BLOCK3 1088 frame3 136
    false chkB2_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 272) (blk_len I 272 (by omega))
    (blk_cd E I hI hcd 272) (fun _ => rfl) (chainS keccakF I 2) (keccakF_lt _) _ G2
    (fun l hl => lanes_after _ G2 l hl) st2 mem2 rds buf s2 g2 w2 f2
  obtain ⟨st4, mem4, G4, r4, s4, g4, w4, f4⟩ := first_step E hE none 368 hzn legB3 BLOCK3 frame3 BLOCK4 1088 frame4 136
    false chkB3_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 408) (blk_len I 408 (by omega))
    (blk_cd E I hI hcd 408) (fun _ => rfl) (chainS keccakF I 3) (keccakF_lt _) _ G3
    (fun l hl => lanes_after _ G3 l hl) st3 mem3 rds buf s3 g3 w3 f3
  obtain ⟨st5, mem5, G5, r5, s5, g5, w5, f5⟩ := first_step E hE none 504 hzn legB4 BLOCK4 frame4 BLOCK5 1088 frame5 136
    false chkB4_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 544) (blk_len I 544 (by omega))
    (blk_cd E I hI hcd 544) (fun _ => rfl) (chainS keccakF I 4) (keccakF_lt _) _ G4
    (fun l hl => lanes_after _ G4 l hl) st4 mem4 rds buf s4 g4 w4 f4
  obtain ⟨st6, mem6, G6, r6, s6, g6, w6, f6⟩ := first_step E hE (some 1088) 640 hzs legB5b BLOCK5 frame5 BLOCK6 1088
    frame6b 136 false chkB5b_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 680) (blk_len I 680 (by omega))
    (blk_cd E I hI hcd 680) (fun _ => rfl) (chainS keccakF I 5) (keccakF_lt _) _ G5
    (fun l hl => lanes_after _ G5 l hl) st5 mem5 rds buf s5 g5 w5 f5
  obtain ⟨st7, mem7, G7, r7, s7, g7, w7, f7⟩ := first_step E hE (some 1088) 776 hzs legB6 BLOCK6 frame6b BLOCK7 1088
    frame7 136 false chkB6_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 816) (blk_len I 816 (by omega))
    (blk_cd E I hI hcd 816) (fun _ => rfl) (chainS keccakF I 6) (keccakF_lt _) _ G6
    (fun l hl => lanes_after _ G6 l hl) st6 mem6 rds buf s6 g6 w6 f6
  obtain ⟨st8, mem8, G8, r8, s8, g8, w8, f8⟩ := first_step E hE (some 1088) 912 hzs legB7 BLOCK7 frame7 BLOCK8 1088
    frame8 136 false chkB7_ok (by decide) (by decide) (by decide) _ (blk_bytes I hI 952) (blk_len I 952 (by omega))
    (blk_cd E I hI hcd 952) (fun _ => rfl) (chainS keccakF I 7) (keccakF_lt _) _ G7
    (fun l hl => lanes_after _ G7 l hl) st7 mem7 rds buf s7 g7 w7 f7
  have hD0 : (I.drop 1088).length = 0 := by simp; omega
  obtain ⟨st9, mem9, G9, r9, s9, g9, _, _⟩ := first_step E hE (some 1088) 1048 hzs legB8 BLOCK8 frame8 OUTPUT 0
    [(2048, none)] 0 true chkB8_ok (by decide) (by decide) (by decide) (I.drop 1088)
    (fun v hv => hI v (List.mem_of_mem_drop hv)) hD0
    (fun j hj => absurd hj (by omega)) (fun h => by cases h) (chainS keccakF I 8) (keccakF_lt _) _ G8
    (fun l hl => lanes_after _ G8 l hl) st8 mem8 rds buf s8 g8 w8 f8
  simp only [↓reduceIte] at s9 g9
  have hout := out_run E hE out_ok _ g9 st9 mem9 rds buf (fin_of8 _ st9 mem9 s9)
  have e : squeeze (extL (kRC.foldl kRound (a0Of (xorBlock (chainS keccakF I 8) (padBlock (I.drop 1088))))) G9) 136 =
      shakeK I := by
    unfold shakeK shakeP
    rw [absorb_chain, hn]
    apply squeeze_eq17 _ _ 136 (by decide)
    intro l hl
    rw [extL_lo _ _ _ (by omega)]
    exact lanes_fin _ l
  rw [← e]
  exact run_end (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 (run_trans r5 (run_trans r6 (run_trans r7
    (run_trans r8 r9)))))))) hout

end MLDSA.KS.Helper.V
