/- SPDX-License-Identifier: MIT
   L12j: the draws of the refill routine of the generic ML-DSA-44 verifier (KS `Host/RfRun.lean` `rf_inner`,
   `sq_next`, `rf_squeeze`, `rf_done`, `rf_blocks` on the pieces of L12j/Paths.lean).

   The loop on the candidates has its head at 3806 with the stack `pos :: endR :: i :: a3 :: hp :: sr :: poly ::
   blk :: st`: the cursor, the end of the block, the index of the draw, the return address 2496, the helper, the
   sign register, the polynomial ((s + 2016); its lanes start at (s + 2048)), the block ((s + 1848), 136 bytes) and the state
   ((s + 8384)). The memory is known to hold bytes outside [96, s) only (L12j/Mem.lean). -/
import L20d.RAbsorb
import L17e.RDraw

set_option autoImplicit false

namespace L20d.J
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L17a
open MLDSA.KS.Dec (bt)
open L17e.J (tInLast tInAcc tInRej tSqN tSqZ tOuter tInMore tInDone rev_e)
open MLDSA.Ball (Packed insertE lane)

section
variable {E : Env3} {hp hh fw mx : Nat} {s : Nat}

/-- The candidates of a block from the cursor `pos` to the end `endR` of the block: the index of the
    draw, the sign register and the polynomial follow the fold `fy` over these bytes. -/
theorem rf_inner (C : VCode44 E hp hh fw mx) (endR a3 a4 poly b0 b1 : Nat) (T : List Nat) (rds : Nat)
    (buf : List Nat) (hp1 : endR ≤ poly + 32) (hp2 : poly < 2^32) (hp3 : s ≤ poly) :
    ∀ (n pos i sr : Nat) (e : Packed) (M : Nat → Nat), pos + n = endR → s ≤ pos → i < 256 → Bz s M →
      PolyAt M (poly + 32) e → ScrAt M →
      ∃ pos' sr' M', Run E ⟨3806, pos :: endR :: i :: a3 :: a4 :: sr :: poly :: b0 :: b1 :: T, M, rds⟩ buf
          ⟨3806, pos' :: endR :: ((readMem M pos n).foldl fy (i, sr / 8, e)).1 :: a3 :: a4 :: sr' :: poly :: b0 ::
            b1 :: T, M', rds⟩ buf ∧
        endR ≤ pos' ∧ pos' ≤ endR + 1 ∧ sr' / 8 = ((readMem M pos n).foldl fy (i, sr / 8, e)).2.1 ∧
        PolyAt M' (poly + 32) ((readMem M pos n).foldl fy (i, sr / 8, e)).2.2 ∧ ScrAt M' ∧ Bz s M' ∧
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
    have hlt : pos < endR := by omega
    have eb := byte0Z hM hpos
    have hxb : M pos < 256 := hM pos (Or.inr hpos)
    rw [rm_cons, List.foldl_cons]
    by_cases hx : M pos ≤ i
    · -- the candidate is accepted
      obtain ⟨q1, q2, q3, q4⟩ := poly_stepZ M hM (poly + 32) e hP hS (by omega) (by omega) i (M pos) sr hi hxb
      have fr : readMem (stepMem M (poly + 32) i (M pos) sr) (pos + 1) n = readMem M (pos + 1) n :=
        rm_ext _ _ _ _ _ (fun t ht => q4 _ (Or.inl (by omega)))
      rw [fy_acc i (sr / 8) e (M pos) (by omega) hx]
      by_cases hlast : i + 1 = 256
      · -- the last draw
        have r := tInLast E hp hh fw mx C pos endR i a3 a4 sr poly b0 b1 T M rds buf
          (by rw [if_pos hlt]; decide) (by rw [eb, if_neg (show ¬ i < M pos by omega)]; decide)
          (by rw [Rec.wadd_small i 1 (by omega), if_pos hlast]; decide)
        rw [eb, lane_a2 i poly hi hp2, lane_a2 (M pos) poly hxb hp2, Rec.wadd_small 1 endR (by omega),
          Rec.wadd_small i 1 (by omega), show wshr 1 sr = sr / 2 from rfl, hlast] at r
        rw [hlast, fy_done]
        refine ⟨1 + endR, sr / 2, stepMem M (poly + 32) i (M pos) sr, r, by omega, by omega, ?_, q1, q2, q3, q4⟩
        show sr / 2 / 8 = sr / 8 / 2
        rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul]
      · have r := tInAcc E hp hh fw mx C pos endR i a3 a4 sr poly b0 b1 T M rds buf
          (by rw [if_pos hlt]; decide) (by rw [eb, if_neg (show ¬ i < M pos by omega)]; decide)
          (by rw [Rec.wadd_small i 1 (by omega), if_neg hlast])
        rw [eb, lane_a2 i poly hi hp2, lane_a2 (M pos) poly hxb hp2, Rec.wadd_small 1 pos (by omega),
          Rec.wadd_small i 1 (by omega), show wshr 1 sr = sr / 2 from rfl, Nat.add_comm 1 pos] at r
        obtain ⟨pos', sr', M', r', g1, g2, g3, g4, g5, g6, g7⟩ := ih (pos + 1) (i + 1) (sr / 2)
          (insertE i (M pos) (sr / 8) e) (stepMem M (poly + 32) i (M pos) sr) (by omega) (by omega) (by omega) q3 q1 q2
        rw [fr, show sr / 2 / 8 = sr / 8 / 2 by rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul]] at r' g3 g4
        exact ⟨pos', sr', M', run_trans r r', g1, g2, g3, g4, g5, g6, fun x hx => by rw [g7 x hx]; exact q4 x hx⟩
    · -- the candidate is skipped
      rw [fy_rej i (sr / 8) e (M pos) (by omega) hx]
      have r := tInRej E hp hh fw mx C pos endR i a3 a4 sr poly b0 b1 T M rds buf
        (by rw [if_pos hlt]; decide) (by rw [eb, if_pos (show i < M pos by omega)]; decide)
      rw [Rec.wadd_small 1 pos (by omega), Nat.add_comm 1 pos] at r
      obtain ⟨pos', sr', M', r', g⟩ := ih (pos + 1) i sr e M (by omega) (by omega) hi hM hP hS
      exact ⟨pos', sr', M', run_trans r r', g⟩

/-- One word of the block is stored and the four lanes of the next one are packed. -/
theorem sq_next (C : VCode44 E hp hh fw mx) (hs : s + 2^20 < 2^32) (w off off' i a3 a4 sr : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (S : Nat → Nat)
    (hn : wand 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0
      (wadd 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff off) = off')
    (h0 : off ≠ 0) (ho : off ≤ 104) (ho' : off' ≤ 96) (h8 : off' % 8 = 0) (hSt : StAt M (s + 8384) S) :
    Run E ⟨3881, w :: off :: i :: a3 :: a4 :: sr :: (s + 2016) :: (s + 1848) :: (s + 8384) :: T, M, rds⟩ buf
      ⟨4473, pack (S (off' / 8)) (S (off' / 8 + 1)) (S (off' / 8 + 2)) (S (off' / 8 + 3)) :: 3881 :: off' :: i ::
        a3 :: a4 :: sr :: (s + 2016) :: (s + 1848) :: (s + 8384) :: T, mstore M ((s + 1848) + off) w, rds⟩ buf := by
  have r := tSqN E hp hh fw mx C w off i a3 a4 sr (s + 2016) (s + 1848) (s + 8384) T M rds buf (by rw [if_neg h0])
  have ea : wadd (wadd (s + 2016) off) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff58 = (s + 1848) + off := by
    show (((s + 2016) + off) % 2^256 + 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff58) % 2^256 = _
    omega
  have es : wshl 2 off' = 4 * off' := by
    show (if 2 < 256 then off' * 2^2 % 2^256 else 0) = _
    rw [if_pos (by decide)]
    omega
  rw [hn, ea, es, Rec.wadd_small (s + 8384) (4 * off') (by omega), Rec.wadd_small ((s + 8384) + 4 * off') 32 (by omega),
    Rec.wadd_small ((s + 8384) + 4 * off') 64 (by omega), Rec.wadd_small ((s + 8384) + 4 * off') 96 (by omega)] at r
  have wd : ∀ k, k < 4 → wordAt (mstore M ((s + 1848) + off) w) ((s + 8384) + 4 * off' + 32 * k) = S (off' / 8 + k) := by
    intro k hk
    rw [← hSt (off' / 8 + k) (by omega), show (s + 8384) + 32 * (off' / 8 + k) = (s + 8384) + 4 * off' + 32 * k by omega]
    exact Rec.wordAt_congr _ _ _ (fun j hj => Rec.mstore_out _ _ _ _ (Or.inr (by omega)))
  have w0 := wd 0 (by decide); have w1 := wd 1 (by decide); have w2 := wd 2 (by decide); have w3 := wd 3 (by decide)
  simp only [Nat.mul_zero, Nat.add_zero] at w0
  rw [w0, w1, w2, w3] at r
  exact r

/-- A block is exhausted with draws left: the state is permuted and its first 136 bytes are written
    over the block. The run goes from the head of the loop on the candidates back to it. -/
theorem rf_squeeze (C : VCode44 E hp hh fw mx) (hs : s + 2^20 < 2^32) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (pos i a3 sr : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (S : Nat → Nat) (hM : Bz s M) (hSt : StAt M (s + 8384) S) (hS : ∀ k, S k < 2^64)
    (hpos : (s + 1984) ≤ pos) (hi : i ≠ 256) :
    ∃ M', Run E ⟨3806, pos :: (s + 1984) :: i :: a3 :: hp :: sr :: (s + 2016) :: (s + 1848) :: (s + 8384) :: T, M, rds⟩ buf
        ⟨3806, (s + 1848) :: (s + 1984) :: i :: a3 :: hp :: sr :: (s + 2016) :: (s + 1848) :: (s + 8384) :: T, M', 800⟩ (encState (P S)) ∧
      StAt M' (s + 8384) (P S) ∧ Bz s M' ∧ ScrAt M' ∧ readMem M' (s + 1848) 136 = squeeze (P S) 136 ∧
      (∀ x, 32 ≤ x → (x < (s + 1848) ∨ (s + 1984) ≤ x) → (x < (s + 8384) ∨ (s + 9184) ≤ x) → M' x = M x) := by
  generalize hS' : P S = S'
  have hS'l : ∀ k, S' k < 2^64 := by rw [← hS']; exact hPl S hS
  have hread : readMem M (s + 8384) 800 = encState S := stAt_readZ hM (by omega) hSt
  have r1 := tInMore E hp hh fw mx C pos (s + 1984) i a3 hp sr (s + 2016) (s + 1848) (s + 8384) T M rds buf
    (encState S') (by rw [if_neg (by omega)]) (by rw [if_neg hi])
    (by rw [hread, ← hS']; exact hperm S hS) (by rw [encState_length]; decide)
  simp only [List.take_of_length_le (Nat.le_of_eq (encState_length S')), encState_length,
    show wshl 2 104 = 416 by decide, show wadd (s + 8384) 416 = (s + 8384 + 32 * 13) from wa (by omega) (by omega),
    show wadd (s + 8384 + 32 * 13) 32 = (s + 8384 + 32 * 14) from wa (by omega) (by omega),
    show wadd (s + 8384 + 32 * 13) 64 = (s + 8384 + 32 * 15) from wa (by omega) (by omega),
    show wadd (s + 8384 + 32 * 13) 96 = (s + 8384 + 32 * 16) from wa (by omega) (by omega)] at r1
  generalize hM1 : writeMem M (s + 8384) (encState S') = M1 at r1
  have hSt1 : StAt M1 (s + 8384) S' := by
    rw [← hM1]; exact stAt_write _ (s + 8384) _ (fun k => Nat.lt_of_lt_of_le (hS'l k) (by decide))
  have b1' : Bz s M1 := by rw [← hM1]; exact bz_wm hM _ _ (encState_lt _)
  have f1 : ∀ x, x < (s + 8384) ∨ (s + 9184) ≤ x → M1 x = M x := by
    intro x hx
    rw [← hM1, wm_out _ _ _ _ (by rw [encState_length]; omega)]
  have e13 : wordAt M1 (s + 8384 + 32 * 13) = S' 13 := hSt1 13 (by decide)
  have e14 : wordAt M1 (s + 8384 + 32 * 14) = S' 14 := hSt1 14 (by decide)
  have e15 : wordAt M1 (s + 8384 + 32 * 15) = S' 15 := hSt1 15 (by decide)
  have e16 : wordAt M1 (s + 8384 + 32 * 16) = S' 16 := hSt1 16 (by decide)
  rw [e13, e14, e15, e16] at r1
  have r1' : Run E ⟨3806, pos :: (s + 1984) :: i :: a3 :: hp :: sr :: (s + 2016) :: (s + 1848) :: (s + 8384) :: T, M, rds⟩ buf
      ⟨4473, pack (S' 13) (S' 14) (S' 15) (S' 16) :: 3881 :: 104 :: i :: a3 :: hp :: sr :: (s + 2016) :: (s + 1848) :: (s + 8384) :: T,
        M1, 800⟩ (encState S') := r1
  clear r1
  -- the five words
  have fr : ∀ (N : Nat → Nat) (o w : Nat), o ≤ 104 → StAt N (s + 8384) S' → StAt (mstore N ((s + 1848) + o) w) (s + 8384) S' :=
    fun N o w ho h => stAt_frame N _ (s + 8384) S' h (fun x h1 h2 => Rec.mstore_out _ _ _ _ (Or.inr (by omega)))
  have q1 := sq_next C hs (swar (pack (S' 13) (S' 14) (S' 15) (S' 16))) 104 96 i a3 hp sr T M1 800 (encState S') S'
    (by decide) (by decide) (by decide) (by decide) (by decide) hSt1
  generalize hM2 : mstore M1 ((s + 1848) + 104) (swar (pack (S' 13) (S' 14) (S' 15) (S' 16))) = M2 at q1
  have hSt2 : StAt M2 (s + 8384) S' := by rw [← hM2]; exact fr M1 104 _ (by decide) hSt1
  have q2 := sq_next C hs (swar (pack (S' (96 / 8)) (S' (96 / 8 + 1)) (S' (96 / 8 + 2)) (S' (96 / 8 + 3))))
    96 64 i a3 hp sr T M2 800 (encState S') S' (by decide) (by decide) (by decide) (by decide) (by decide) hSt2
  generalize hM3 : mstore M2 ((s + 1848) + 96) (swar (pack (S' (96 / 8)) (S' (96 / 8 + 1)) (S' (96 / 8 + 2))
    (S' (96 / 8 + 3)))) = M3 at q2
  have hSt3 : StAt M3 (s + 8384) S' := by rw [← hM3]; exact fr M2 96 _ (by decide) hSt2
  have q3 := sq_next C hs (swar (pack (S' (64 / 8)) (S' (64 / 8 + 1)) (S' (64 / 8 + 2)) (S' (64 / 8 + 3))))
    64 32 i a3 hp sr T M3 800 (encState S') S' (by decide) (by decide) (by decide) (by decide) (by decide) hSt3
  generalize hM4 : mstore M3 ((s + 1848) + 64) (swar (pack (S' (64 / 8)) (S' (64 / 8 + 1)) (S' (64 / 8 + 2))
    (S' (64 / 8 + 3)))) = M4 at q3
  have hSt4 : StAt M4 (s + 8384) S' := by rw [← hM4]; exact fr M3 64 _ (by decide) hSt3
  have q4 := sq_next C hs (swar (pack (S' (32 / 8)) (S' (32 / 8 + 1)) (S' (32 / 8 + 2)) (S' (32 / 8 + 3))))
    32 0 i a3 hp sr T M4 800 (encState S') S' (by decide) (by decide) (by decide) (by decide) (by decide) hSt4
  generalize hM5 : mstore M4 ((s + 1848) + 32) (swar (pack (S' (32 / 8)) (S' (32 / 8 + 1)) (S' (32 / 8 + 2))
    (S' (32 / 8 + 3)))) = M5 at q4
  have hSt5 : StAt M5 (s + 8384) S' := by rw [← hM5]; exact fr M4 32 _ (by decide) hSt4
  have q5 := tSqZ E hp hh fw mx C (swar (pack (S' (0 / 8)) (S' (0 / 8 + 1)) (S' (0 / 8 + 2)) (S' (0 / 8 + 3)))) 0 i
    a3 hp sr (s + 2016) (s + 1848) (s + 8384) T M5 800 (encState S') (by decide)
  rw [show wadd (wadd (s + 2016) 0) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff58 = (s + 1848) + 0
    by rw [wa (show s + 2016 + 0 = s + 2016 by omega) (by omega)]; exact wn 168 (by decide) (by omega) (by omega)] at q5
  generalize hM6 : mstore M5 ((s + 1848) + 0) (swar (pack (S' (0 / 8)) (S' (0 / 8 + 1)) (S' (0 / 8 + 2))
    (S' (0 / 8 + 3)))) = M6 at q5
  have hSt6 : StAt M6 (s + 8384) S' := by rw [← hM6]; exact fr M5 0 _ (by decide) hSt5
  have q6 := tOuter E hp hh fw mx C (s + 1848) i a3 hp sr (s + 2016) (s + 1848) (s + 8384) T M6 800 (encState S')
  rw [show wadd (s + 2016) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = (s + 1984) from wn 32 (by decide) (by omega) (by omega)] at q6
  have b6' : Bz s M6 := by
    rw [← hM6, ← hM5, ← hM4, ← hM3, ← hM2]
    exact bz_mstore (bz_mstore (bz_mstore (bz_mstore (bz_mstore b1' _ _) _ _) _ _) _ _) _ _
  have f6 : ∀ x, (x < (s + 1848) ∨ (s + 1984) ≤ x) → M6 x = M1 x := by
    intro x hx
    rw [← hM6, ← hM5, ← hM4, ← hM3, ← hM2, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  refine ⟨mstore M6 0 0x100000000007fe00000000000000000000000000000000000,
    run_trans r1' (run_trans (rev_e C _ _ _ _ _) (run_trans q1
      (run_trans (rev_e C _ _ _ _ _) (run_trans q2
        (run_trans (rev_e C _ _ _ _ _) (run_trans q3
          (run_trans (rev_e C _ _ _ _ _) (run_trans q4
            (run_trans (rev_e C _ _ _ _ _) (run_trans q5 q6)))))))))),
    stAt_frame M6 _ (s + 8384) S' hSt6 (fun x h1 h2 => Rec.mstore_out _ _ _ _ (Or.inr (by omega))),
    bz_mstore b6' _ _, scr_mstore M6, ?_, ?_⟩
  · apply rm_of_getD _ _ _ _ (squeeze_length _ _)
    intro t ht
    rw [squeeze_getD _ _ _ ht, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), ← hM6, ← hM5, ← hM4, ← hM3, ← hM2]
    exact sq_bytes M1 S' hS'l (s + 1848) t ht
  · intro x h1 h2 h3
    rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega)), f6 x h2]
    exact f1 x h3

theorem rf_done (C : VCode44 E hp hh fw mx) (pos endR i y3 y4 y5 y6 y7 : Nat) (T : List Nat) (M : Nat → Nat)
    (rds : Nat) (buf : List Nat) (h1 : endR ≤ pos) (hi : i = 256) :
    Run E ⟨3806, pos :: endR :: i :: 2496 :: y3 :: y4 :: y5 :: y6 :: y7 :: T, M, rds⟩ buf ⟨2496, T, M, rds⟩ buf :=
  tInDone E hp hh fw mx C pos endR i y3 y4 y5 y6 y7 T M rds buf (by rw [if_neg (by omega)]) (by rw [if_pos hi]; decide)

/-- The draws over the blocks left on the tape: when the fold over the rest of the current block and m
    more blocks reaches the index 256, the routine returns to 2496 with the polynomial of the fold. -/
theorem rf_blocks (C : VCode44 E hp hh fw mx) (hs : s + 2^20 < 2^32) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64) (T : List Nat) :
    ∀ (m pos i sr : Nat) (e : Packed) (S : Nat → Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat),
      (s + 1848) ≤ pos → pos ≤ (s + 1984) → i < 256 → Bz s M → PolyAt M (s + 2048) e → ScrAt M →
      StAt M (s + 8384) S → (∀ k, S k < 2^64) →
      ∀ (sf : Nat) (ef : Packed),
        (readMem M pos ((s + 1984) - pos) ++ blocks P m S).foldl fy (i, sr / 8, e) = (256, sf, ef) →
        ∃ M' rds' buf', Run E ⟨3806, pos :: (s + 1984) :: i :: 2496 :: hp :: sr :: (s + 2016) :: (s + 1848) :: (s + 8384) :: T, M, rds⟩ buf
            ⟨2496, T, M', rds'⟩ buf' ∧
          PolyAt M' (s + 2048) ef ∧ Bz s M' ∧
          (∀ x, 32 ≤ x → (x < (s + 1848) ∨ (s + 4096) ≤ x) → (x < (s + 8384) ∨ (s + 9184) ≤ x) → M' x = M x) := by
  intro m
  induction m with
  | zero =>
    intro pos i sr e S M rds buf h1 h2 hi hM hP hSc hSt hS sf ef hf
    obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_inner C (s + 1984) 2496 hp (s + 2016) (s + 1848) (s + 8384)
      T rds buf (by omega) (by omega) (by omega) ((s + 1984) - pos) pos i sr e M (by omega) (by omega) hi hM hP hSc
    rw [show blocks P 0 S = [] from rfl, List.append_nil] at hf
    rw [hf] at r1 g4
    exact ⟨M1, rds, buf, run_trans r1 (rf_done C _ _ _ _ _ _ _ _ T M1 rds buf g1 rfl),
      g4, g6, fun x _ h4 _ => g7 x (by omega)⟩
  | succ m ih =>
    intro pos i sr e S M rds buf h1 h2 hi hM hP hSc hSt hS sf ef hf
    obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_inner C (s + 1984) 2496 hp (s + 2016) (s + 1848) (s + 8384)
      T rds buf (by omega) (by omega) (by omega) ((s + 1984) - pos) pos i sr e M (by omega) (by omega) hi hM hP hSc
    rw [List.foldl_append] at hf
    have hle := fy_le (readMem M pos ((s + 1984) - pos)) i (sr / 8) e (by omega)
    generalize hF : (readMem M pos ((s + 1984) - pos)).foldl fy (i, sr / 8, e) = F at hf r1 g3 g4 hle
    obtain ⟨i1, s1, e1⟩ := F
    by_cases hdone : i1 = 256
    · subst hdone
      rw [fy_done] at hf
      have ee : e1 = ef := congrArg (fun t => t.2.2) hf
      rw [← ee]
      exact ⟨M1, rds, buf, run_trans r1 (rf_done C _ _ _ _ _ _ _ _ T M1 rds buf g1 rfl),
        g4, g6, fun x _ h4 _ => g7 x (by omega)⟩
    · have hi1 : i1 < 256 := by
        have : i1 ≤ 256 := hle
        omega
      have hSt1 : StAt M1 (s + 8384) S := stAt_frame M M1 (s + 8384) S hSt (fun x a1 a2 => g7 x (Or.inr (by omega)))
      obtain ⟨M2, r2, t1, t2, t3, t4, t5⟩ := rf_squeeze C hs P hperm hPl pos' i1 2496 sr' T M1 rds buf
        S g6 hSt1 hS g1 hdone
      have p2 : PolyAt M2 (s + 2048) e1 :=
        poly_frame M1 M2 (s + 2048) e1 g4 (fun x a1 a2 => t5 x (by omega) (Or.inr (by omega)) (Or.inl (by omega)))
      have hf2 : (readMem M2 (s + 1848) ((s + 1984) - (s + 1848)) ++ blocks P m (P S)).foldl fy (i1, sr' / 8, e1) =
          (256, sf, ef) := by
        rw [show (s + 1984) - (s + 1848) = 136 by omega, t4, show sr' / 8 = s1 from g3]
        exact hf
      obtain ⟨M3, rds3, buf3, r3, u1, u2, u3⟩ := ih (s + 1848) i1 sr' e1 (P S) M2 800 (encState (P S)) (Nat.le_refl _)
        (by omega) hi1 t2 p2 t3 t1 (hPl S hS) sf ef hf2
      refine ⟨M3, rds3, buf3, run_trans r1 (run_trans r2 r3), u1, u2, ?_⟩
      intro x a1 a2 a3
      rw [u3 x a1 a2 a3, t5 x a1 (by omega) a3]
      exact g7 x (by omega)

end

end L20d.J
