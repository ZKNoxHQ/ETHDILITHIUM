/- SPDX-License-Identifier: MIT
   L17g (port of L12j and L17e): the draws of the refill routine of the generic ML-DSA-87 verifier (KS `Host/RfRun.lean` `rf_inner (Q := Q)`,
   `sq_next (Q := Q)`, `rf_squeeze (Q := Q)`, `rf_done`, `rf_blocks (Q := Q)` on the pieces of L12j/Paths.lean).

   The loop on the candidates has its head at 6011 with the stack `pos :: endR :: i :: a3 :: hp :: sr :: poly ::
   blk :: st`: the cursor, the end of the block, the index of the draw, the return address 4673, the helper, the
   sign register, the polynomial ((Q + 2016); its lanes start at (Q + 2048)), the block ((Q + 1848), 136 bytes) and the state
   ((Q + 11528)). The memory is known to hold bytes outside [96, Q) only (L12j/Mem.lean). -/
import L20e.QRAbsorb

set_option autoImplicit false
set_option maxHeartbeats 400000

namespace L20e.J
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17b
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)

open L17g.J (tRf0 tXor0 tXor32 tRf1 tRf2 tOuter tInRej tInAcc tInLast tInDone tInMore tSqN tSqZ tRevA0 tRevA1
  tRevD0 tRevD1 tRevE0 tRevE1)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- The candidates of a block from the cursor `pos` to the end `endR` of the block: the index of the
    draw, the sign register and the polynomial follow the fold `fy` over these bytes. -/
theorem rf_inner {Q : Nat} [hQ : L20e.QB Q] (C : VCode87 E hp hh fw mx) (endR a3 a4 poly b0 b1 : Nat) (T : List Nat) (rds : Nat)
    (buf : List Nat) (hp1 : endR ≤ poly + 32) (hp2 : poly < 2^32) (hp3 : Q ≤ poly) :
    ∀ (n pos i sr : Nat) (e : Packed) (M : Nat → Nat), pos + n = endR → Q ≤ pos → i < 256 → Bz Q M →
      PolyAt M (poly + 32) e → ScrAt M →
      ∃ pos' sr' M', Run E ⟨6011, pos :: endR :: i :: a3 :: a4 :: sr :: poly :: b0 :: b1 :: T, M, rds⟩ buf
          ⟨6011, pos' :: endR :: ((readMem M pos n).foldl fy (i, sr / 8, e)).1 :: a3 :: a4 :: sr' :: poly :: b0 ::
            b1 :: T, M', rds⟩ buf ∧
        endR ≤ pos' ∧ pos' ≤ endR + 1 ∧ sr' / 8 = ((readMem M pos n).foldl fy (i, sr / 8, e)).2.1 ∧
        PolyAt M' (poly + 32) ((readMem M pos n).foldl fy (i, sr / 8, e)).2.2 ∧ ScrAt M' ∧ Bz Q M' ∧
        (∀ x, x < poly + 32 ∨ poly + 2080 ≤ x → M' x = M x) := by
  intro n
  induction n with
  | zero =>
    intro pos i sr e M hpn hpos hi hM hP hS
    rw [Nat.add_zero] at hpn
    subst hpn
    exact ⟨pos, sr, M, run_refl E _ buf, Nat.le_refl _, Nat.le_succ _, rfl, hP, hS, hM, fun _ _ => rfl⟩
  | succ n ih =>
    intro pos i sr e M hpn hpos hi hM hP hS
    have hlt : pos < endR := by qo
    have eb := byte0Z (Q := Q) hM hpos
    have hxb : M pos < 256 := hM pos (Or.inr hpos)
    rw [rm_cons, List.foldl_cons]
    by_cases hx : M pos ≤ i
    · -- the candidate is accepted
      obtain ⟨q1, q2, q3, q4⟩ := poly_stepZ (Q := Q) M hM (poly + 32) e hP hS (by qo) i (M pos) sr hi hxb
      have fr : readMem (stepMem M (poly + 32) i (M pos) sr) (pos + 1) n = readMem M (pos + 1) n :=
        rm_ext _ _ _ _ _ (fun t ht => q4 _ (Or.inl (by qo)))
      rw [fy_acc i (sr / 8) e (M pos) (by qo) hx]
      by_cases hlast : i + 1 = 256
      · -- the last draw
        have r := tInLast E hp hh fw mx C pos endR i a3 a4 sr poly b0 b1 T M rds buf
          (by rw [if_pos hlt]; wq) (by rw [eb, if_neg (show ¬ i < M pos by qo)]; wq)
          (by rw [Rec.wadd_small i 1 (by qo), if_pos hlast]; wq)
        rw [eb, lane_a2 i poly hi hp2, lane_a2 (M pos) poly hxb hp2, Rec.wadd_small 1 endR (by qo),
          Rec.wadd_small i 1 (by qo), show wshr 1 sr = sr / 2 from rfl, hlast] at r
        rw [hlast, fy_done]
        refine ⟨1 + endR, sr / 2, stepMem M (poly + 32) i (M pos) sr, r, by qo, by qo, ?_, q1, q2, q3, q4⟩
        show sr / 2 / 8 = sr / 8 / 2
        rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul]
      · have r := tInAcc E hp hh fw mx C pos endR i a3 a4 sr poly b0 b1 T M rds buf
          (by rw [if_pos hlt]; wq) (by rw [eb, if_neg (show ¬ i < M pos by qo)]; wq)
          (by rw [Rec.wadd_small i 1 (by qo), if_neg hlast])
        rw [eb, lane_a2 i poly hi hp2, lane_a2 (M pos) poly hxb hp2, Rec.wadd_small 1 pos (by qo),
          Rec.wadd_small i 1 (by qo), show wshr 1 sr = sr / 2 from rfl, Nat.add_comm 1 pos] at r
        obtain ⟨pos', sr', M', r', g1, g2, g3, g4, g5, g6, g7⟩ := ih (pos + 1) (i + 1) (sr / 2)
          (insertE i (M pos) (sr / 8) e) (stepMem M (poly + 32) i (M pos) sr) (by qo) (by qo) (by qo) q3 q1 q2
        rw [fr, show sr / 2 / 8 = sr / 8 / 2 by rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul]] at r' g3 g4
        exact ⟨pos', sr', M', run_trans r r', g1, g2, g3, g4, g5, g6, fun x hx => by rw [g7 x hx]; exact q4 x hx⟩
    · -- the candidate is skipped
      rw [fy_rej i (sr / 8) e (M pos) (by qo) hx]
      have r := tInRej E hp hh fw mx C pos endR i a3 a4 sr poly b0 b1 T M rds buf
        (by rw [if_pos hlt]; wq) (by rw [eb, if_pos (show i < M pos by qo)]; wq)
      rw [Rec.wadd_small 1 pos (by qo), Nat.add_comm 1 pos] at r
      obtain ⟨pos', sr', M', r', g⟩ := ih (pos + 1) i sr e M (by qo) (by qo) hi hM hP hS
      exact ⟨pos', sr', M', run_trans r r', g⟩

/-- One word of the block is stored and the four lanes of the next one are packed. -/
theorem sq_next {Q : Nat} [hQ : L20e.QB Q] (C : VCode87 E hp hh fw mx) (w off off' i a3 a4 sr : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (S : Nat → Nat)
    (hn : wand 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0
      (wadd 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff off) = off')
    (h0 : off ≠ 0) (ho : off ≤ 104) (ho' : off' ≤ 96) (h8 : off' % 8 = 0) (hSt : StAt M (Q + 11528) S) :
    Run E ⟨6086, w :: off :: i :: a3 :: a4 :: sr :: (Q + 2016) :: (Q + 1848) :: (Q + 11528) :: T, M, rds⟩ buf
      ⟨6678, pack (S (off' / 8)) (S (off' / 8 + 1)) (S (off' / 8 + 2)) (S (off' / 8 + 3)) :: 6086 :: off' :: i ::
        a3 :: a4 :: sr :: (Q + 2016) :: (Q + 1848) :: (Q + 11528) :: T, mstore M ((Q + 1848) + off) w, rds⟩ buf := by
  have r := tSqN E hp hh fw mx C w off i a3 a4 sr (Q + 2016) (Q + 1848) (Q + 11528) T M rds buf (by rw [if_neg h0])
  have ea : wadd (wadd (Q + 2016) off) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff58 = (Q + 1848) + off := by
    show (((Q + 2016) + off) % 2^256 + 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff58) % 2^256 = _
    qo
  have es : wshl 2 off' = 4 * off' := by
    show (if 2 < 256 then off' * 2^2 % 2^256 else 0) = _
    rw [if_pos (by wq)]
    qo
  rw [hn, ea, es, Rec.wadd_small (Q + 11528) (4 * off') (by qo), Rec.wadd_small ((Q + 11528) + 4 * off') 32 (by qo),
    Rec.wadd_small ((Q + 11528) + 4 * off') 64 (by qo), Rec.wadd_small ((Q + 11528) + 4 * off') 96 (by qo)] at r
  have wd : ∀ k, k < 4 → wordAt (mstore M ((Q + 1848) + off) w) ((Q + 11528) + 4 * off' + 32 * k) = S (off' / 8 + k) := by
    intro k hk
    rw [← hSt (off' / 8 + k) (by qo), show (Q + 11528) + 32 * (off' / 8 + k) = (Q + 11528) + 4 * off' + 32 * k by qo]
    exact Rec.wordAt_congr _ _ _ (fun j hj => Rec.mstore_out _ _ _ _ (Or.inr (by qo)))
  have w0 := wd 0 (by wq); have w1 := wd 1 (by wq); have w2 := wd 2 (by wq); have w3 := wd 3 (by wq)
  simp only [Nat.mul_zero, Nat.add_zero] at w0
  rw [w0, w1, w2, w3] at r
  exact r

/-- A block is exhausted with draws left: the state is permuted and its first 136 bytes are written
    over the block. The run goes from the head of the loop on the candidates back to it. -/
theorem rf_squeeze {Q : Nat} [hQ : L20e.QB Q] (C : VCode87 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (pos i a3 sr : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (S : Nat → Nat) (hM : Bz Q M) (hSt : StAt M (Q + 11528) S) (hS : ∀ k, S k < 2^64)
    (hpos : (Q + 1984) ≤ pos) (hi : i ≠ 256) :
    ∃ M', Run E ⟨6011, pos :: (Q + 1984) :: i :: a3 :: hp :: sr :: (Q + 2016) :: (Q + 1848) :: (Q + 11528) :: T, M, rds⟩ buf
        ⟨6011, (Q + 1848) :: (Q + 1984) :: i :: a3 :: hp :: sr :: (Q + 2016) :: (Q + 1848) :: (Q + 11528) :: T, M', 800⟩ (encState (P S)) ∧
      StAt M' (Q + 11528) (P S) ∧ Bz Q M' ∧ ScrAt M' ∧ readMem M' (Q + 1848) 136 = squeeze (P S) 136 ∧
      (∀ x, 32 ≤ x → (x < (Q + 1848) ∨ (Q + 1984) ≤ x) → (x < (Q + 11528) ∨ (Q + 12328) ≤ x) → M' x = M x) := by
  generalize hS' : P S = S'
  have hS'l : ∀ k, S' k < 2^64 := by rw [← hS']; exact hPl S hS
  have hread : readMem M (Q + 11528) 800 = encState S := stAt_readZ (Q := Q) hM (by qo) hSt
  have r1 := tInMore E hp hh fw mx C pos (Q + 1984) i a3 hp sr (Q + 2016) (Q + 1848) (Q + 11528) T M rds buf
    (encState S') (by rw [if_neg (by qo)]) (by rw [if_neg hi])
    (by rw [hread, ← hS']; exact hperm S hS) (by rw [encState_length]; wq)
  simp only [List.take_of_length_le (Nat.le_of_eq (encState_length S')), encState_length,
    show wshl 2 104 = 416 by wq, show wadd (Q + 11528) 416 = (Q + 11944) by wq, show wadd (Q + 11944) 32 = (Q + 11976) by wq,
    show wadd (Q + 11944) 64 = (Q + 12008) by wq, show wadd (Q + 11944) 96 = (Q + 12040) by wq] at r1
  generalize hM1 : writeMem M (Q + 11528) (encState S') = M1 at r1
  have hSt1 : StAt M1 (Q + 11528) S' := by
    rw [← hM1]; exact stAt_write _ (Q + 11528) _ (fun k => Nat.lt_of_lt_of_le (hS'l k) (by wq))
  have b1' : Bz Q M1 := by rw [← hM1]; exact bz_wm (Q := Q) hM _ _ (encState_lt _)
  have f1 : ∀ x, x < (Q + 11528) ∨ (Q + 12328) ≤ x → M1 x = M x := by
    intro x hx
    rw [← hM1, wm_out _ _ _ _ (by rw [encState_length]; qo)]
  have e13 : wordAt M1 (Q + 11944) = S' 13 := hSt1 13 (by wq)
  have e14 : wordAt M1 (Q + 11976) = S' 14 := hSt1 14 (by wq)
  have e15 : wordAt M1 (Q + 12008) = S' 15 := hSt1 15 (by wq)
  have e16 : wordAt M1 (Q + 12040) = S' 16 := hSt1 16 (by wq)
  rw [e13, e14, e15, e16] at r1
  have r1' : Run E ⟨6011, pos :: (Q + 1984) :: i :: a3 :: hp :: sr :: (Q + 2016) :: (Q + 1848) :: (Q + 11528) :: T, M, rds⟩ buf
      ⟨6678, pack (S' 13) (S' 14) (S' 15) (S' 16) :: 6086 :: 104 :: i :: a3 :: hp :: sr :: (Q + 2016) :: (Q + 1848) :: (Q + 11528) :: T,
        M1, 800⟩ (encState S') := r1
  clear r1
  -- the five words
  have fr : ∀ (N : Nat → Nat) (o w : Nat), o ≤ 104 → StAt N (Q + 11528) S' → StAt (mstore N ((Q + 1848) + o) w) (Q + 11528) S' :=
    fun N o w ho h => stAt_frame N _ (Q + 11528) S' h (fun x h1 h2 => Rec.mstore_out _ _ _ _ (Or.inr (by qo)))
  have q1 := sq_next (Q := Q) C (swar (pack (S' 13) (S' 14) (S' 15) (S' 16))) 104 96 i a3 hp sr T M1 800 (encState S') S'
    (by wq) (by wq) (by wq) (by wq) (by wq) hSt1
  generalize hM2 : mstore M1 ((Q + 1848) + 104) (swar (pack (S' 13) (S' 14) (S' 15) (S' 16))) = M2 at q1
  have hSt2 : StAt M2 (Q + 11528) S' := by rw [← hM2]; exact fr M1 104 _ (by wq) hSt1
  have q2 := sq_next (Q := Q) C (swar (pack (S' (96 / 8)) (S' (96 / 8 + 1)) (S' (96 / 8 + 2)) (S' (96 / 8 + 3))))
    96 64 i a3 hp sr T M2 800 (encState S') S' (by wq) (by wq) (by wq) (by wq) (by wq) hSt2
  generalize hM3 : mstore M2 ((Q + 1848) + 96) (swar (pack (S' (96 / 8)) (S' (96 / 8 + 1)) (S' (96 / 8 + 2))
    (S' (96 / 8 + 3)))) = M3 at q2
  have hSt3 : StAt M3 (Q + 11528) S' := by rw [← hM3]; exact fr M2 96 _ (by wq) hSt2
  have q3 := sq_next (Q := Q) C (swar (pack (S' (64 / 8)) (S' (64 / 8 + 1)) (S' (64 / 8 + 2)) (S' (64 / 8 + 3))))
    64 32 i a3 hp sr T M3 800 (encState S') S' (by wq) (by wq) (by wq) (by wq) (by wq) hSt3
  generalize hM4 : mstore M3 ((Q + 1848) + 64) (swar (pack (S' (64 / 8)) (S' (64 / 8 + 1)) (S' (64 / 8 + 2))
    (S' (64 / 8 + 3)))) = M4 at q3
  have hSt4 : StAt M4 (Q + 11528) S' := by rw [← hM4]; exact fr M3 64 _ (by wq) hSt3
  have q4 := sq_next (Q := Q) C (swar (pack (S' (32 / 8)) (S' (32 / 8 + 1)) (S' (32 / 8 + 2)) (S' (32 / 8 + 3))))
    32 0 i a3 hp sr T M4 800 (encState S') S' (by wq) (by wq) (by wq) (by wq) (by wq) hSt4
  generalize hM5 : mstore M4 ((Q + 1848) + 32) (swar (pack (S' (32 / 8)) (S' (32 / 8 + 1)) (S' (32 / 8 + 2))
    (S' (32 / 8 + 3)))) = M5 at q4
  have hSt5 : StAt M5 (Q + 11528) S' := by rw [← hM5]; exact fr M4 32 _ (by wq) hSt4
  have q5 := tSqZ E hp hh fw mx C (swar (pack (S' (0 / 8)) (S' (0 / 8 + 1)) (S' (0 / 8 + 2)) (S' (0 / 8 + 3)))) 0 i
    a3 hp sr (Q + 2016) (Q + 1848) (Q + 11528) T M5 800 (encState S') (by wq)
  rw [show wadd (wadd (Q + 2016) 0) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff58 = (Q + 1848) + 0
    by wq] at q5
  generalize hM6 : mstore M5 ((Q + 1848) + 0) (swar (pack (S' (0 / 8)) (S' (0 / 8 + 1)) (S' (0 / 8 + 2))
    (S' (0 / 8 + 3)))) = M6 at q5
  have hSt6 : StAt M6 (Q + 11528) S' := by rw [← hM6]; exact fr M5 0 _ (by wq) hSt5
  have q6 := tOuter E hp hh fw mx C (Q + 1848) i a3 hp sr (Q + 2016) (Q + 1848) (Q + 11528) T M6 800 (encState S')
  rw [show wadd (Q + 2016) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = (Q + 1984) by wq] at q6
  have b6' : Bz Q M6 := by
    rw [← hM6, ← hM5, ← hM4, ← hM3, ← hM2]
    exact bz_mstore (Q := Q) (bz_mstore (Q := Q) (bz_mstore (Q := Q) (bz_mstore (Q := Q) (bz_mstore (Q := Q) b1' _ _) _ _) _ _) _ _) _ _
  have f6 : ∀ x, (x < (Q + 1848) ∨ (Q + 1984) ≤ x) → M6 x = M1 x := by
    intro x hx
    rw [← hM6, ← hM5, ← hM4, ← hM3, ← hM2, Rec.mstore_out _ _ _ _ (by qo), Rec.mstore_out _ _ _ _ (by qo),
      Rec.mstore_out _ _ _ _ (by qo), Rec.mstore_out _ _ _ _ (by qo), Rec.mstore_out _ _ _ _ (by qo)]
  refine ⟨mstore M6 0 0x100000000007fe00000000000000000000000000000000000,
    run_trans r1' (run_trans (rev_e C _ _ _ _ _) (run_trans q1
      (run_trans (rev_e C _ _ _ _ _) (run_trans q2
        (run_trans (rev_e C _ _ _ _ _) (run_trans q3
          (run_trans (rev_e C _ _ _ _ _) (run_trans q4
            (run_trans (rev_e C _ _ _ _ _) (run_trans q5 q6)))))))))),
    stAt_frame M6 _ (Q + 11528) S' hSt6 (fun x h1 h2 => Rec.mstore_out _ _ _ _ (Or.inr (by qo))),
    bz_mstore (Q := Q) b6' _ _, scr_mstore M6, ?_, ?_⟩
  · apply rm_of_getD _ _ _ _ (squeeze_length _ _)
    intro t ht
    rw [squeeze_getD _ _ _ ht, Rec.mstore_out _ _ _ _ (Or.inr (by qo)), ← hM6, ← hM5, ← hM4, ← hM3, ← hM2]
    exact sq_bytes M1 S' hS'l (Q + 1848) t ht
  · intro x h1 h2 h3
    rw [Rec.mstore_out _ _ _ _ (Or.inr (by qo)), f6 x h2]
    exact f1 x h3

theorem rf_done (C : VCode87 E hp hh fw mx) (pos endR i y3 y4 y5 y6 y7 : Nat) (T : List Nat) (M : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h1 : endR ≤ pos) (hi : i = 256) :
    Run E ⟨6011, pos :: endR :: i :: 4673 :: y3 :: y4 :: y5 :: y6 :: y7 :: T, M, rds⟩ buf ⟨4673, T, M, rds⟩ buf :=
  tInDone E hp hh fw mx C pos endR i y3 y4 y5 y6 y7 T M rds buf (by rw [if_neg (by omega)]) (by rw [if_pos hi]; decide)

/-- The draws over the blocks left on the tape: when the fold over the rest of the current block and m
    more blocks reaches the index 256, the routine returns to 4673 with the polynomial of the fold. -/
theorem rf_blocks {Q : Nat} [hQ : L20e.QB Q] (C : VCode87 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64) (T : List Nat) :
    ∀ (m pos i sr : Nat) (e : Packed) (S : Nat → Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat),
      (Q + 1848) ≤ pos → pos ≤ (Q + 1984) → i < 256 → Bz Q M → PolyAt M (Q + 2048) e → ScrAt M →
      StAt M (Q + 11528) S → (∀ k, S k < 2^64) →
      ∀ (sf : Nat) (ef : Packed),
        (readMem M pos ((Q + 1984) - pos) ++ blocks P m S).foldl fy (i, sr / 8, e) = (256, sf, ef) →
        ∃ M' rds' buf', Run E ⟨6011, pos :: (Q + 1984) :: i :: 4673 :: hp :: sr :: (Q + 2016) :: (Q + 1848) :: (Q + 11528) :: T, M, rds⟩ buf
            ⟨4673, T, M', rds'⟩ buf' ∧
          PolyAt M' (Q + 2048) ef ∧ Bz Q M' ∧
          (∀ x, 32 ≤ x → (x < (Q + 1848) ∨ (Q + 4096) ≤ x) → (x < (Q + 11528) ∨ (Q + 12328) ≤ x) → M' x = M x) := by
  intro m
  induction m with
  | zero =>
    intro pos i sr e S M rds buf h1 h2 hi hM hP hSc hSt hS sf ef hf
    obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_inner (Q := Q) C (Q + 1984) 4673 hp (Q + 2016) (Q + 1848) (Q + 11528)
      T rds buf (by qo) (by qo) (by qo) ((Q + 1984) - pos) pos i sr e M (by qo) (by qo) hi hM hP hSc
    rw [show blocks P 0 S = [] from rfl, List.append_nil] at hf
    rw [hf] at r1 g4
    exact ⟨M1, rds, buf, run_trans r1 (rf_done C _ _ _ _ _ _ _ _ T M1 rds buf g1 rfl),
      g4, g6, fun x _ h4 _ => g7 x (by qo)⟩
  | succ m ih =>
    intro pos i sr e S M rds buf h1 h2 hi hM hP hSc hSt hS sf ef hf
    obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_inner (Q := Q) C (Q + 1984) 4673 hp (Q + 2016) (Q + 1848) (Q + 11528)
      T rds buf (by qo) (by qo) (by qo) ((Q + 1984) - pos) pos i sr e M (by qo) (by qo) hi hM hP hSc
    rw [List.foldl_append] at hf
    have hle := fy_le (readMem M pos ((Q + 1984) - pos)) i (sr / 8) e (by qo)
    generalize hF : (readMem M pos ((Q + 1984) - pos)).foldl fy (i, sr / 8, e) = F at hf r1 g3 g4 hle
    obtain ⟨i1, s1, e1⟩ := F
    by_cases hdone : i1 = 256
    · subst hdone
      rw [fy_done] at hf
      have ee : e1 = ef := congrArg (fun t => t.2.2) hf
      rw [← ee]
      exact ⟨M1, rds, buf, run_trans r1 (rf_done C _ _ _ _ _ _ _ _ T M1 rds buf g1 rfl),
        g4, g6, fun x _ h4 _ => g7 x (by qo)⟩
    · have hi1 : i1 < 256 := by
        have : i1 ≤ 256 := hle
        qo
      have hSt1 : StAt M1 (Q + 11528) S := stAt_frame M M1 (Q + 11528) S hSt (fun x a1 a2 => g7 x (Or.inr (by qo)))
      obtain ⟨M2, r2, t1, t2, t3, t4, t5⟩ := rf_squeeze (Q := Q) C P hperm hPl pos' i1 4673 sr' T M1 rds buf
        S g6 hSt1 hS g1 hdone
      have p2 : PolyAt M2 (Q + 2048) e1 :=
        poly_frame M1 M2 (Q + 2048) e1 g4 (fun x a1 a2 => t5 x (by qo) (Or.inr (by qo)) (Or.inl (by qo)))
      have hf2 : (readMem M2 (Q + 1848) ((Q + 1984) - (Q + 1848)) ++ blocks P m (P S)).foldl fy (i1, sr' / 8, e1) =
          (256, sf, ef) := by
        rw [show (Q + 1984) - (Q + 1848) = 136 by qo, t4, show sr' / 8 = s1 from g3]
        exact hf
      obtain ⟨M3, rds3, buf3, r3, u1, u2, u3⟩ := ih (Q + 1848) i1 sr' e1 (P S) M2 800 (encState (P S)) (Nat.le_refl _)
        (by qo) hi1 t2 p2 t3 t1 (hPl S hS) sf ef hf2
      refine ⟨M3, rds3, buf3, run_trans r1 (run_trans r2 r3), u1, u2, ?_⟩
      intro x a1 a2 a3
      rw [u3 x a1 a2 a3, t5 x a1 (by qo) a3]
      exact g7 x (by qo)

end

end L20e.J
