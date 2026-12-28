/- SPDX-License-Identifier: MIT
   L16j: the generic steps of `_refillBallM` of DFS44G3 / DFS44G3C on the bytes (pieces of L16j/HPathsR.lean): port of
   L5h/Rf44.lean (KS Host/RfRun.lean) to the host of L16d. The stack shapes and the memory layout of the refill are
   those of DFQ44X2's `_refillBall`: only the pcs, the return labels and the code predicate (`HCode`) change.

   rev_aJ / rev_dJ / rev_eJ: the byte reversal of a word with its three return labels.
   xor_step0J: the first word of the padded block xored into the state.
   rf_innerJ: the candidates of a block, as the fold `fy` of Host/BallN.lean.
   sq_nextJ / rf_squeezeJ: the next block (raw permutation call, five words). -/
import L16j.HPathsR
import L5h.Rf44

set_option autoImplicit false

namespace L16j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)
open MLDSA.KS.Host (PolyAt ScrAt StAt absorb absorbN blocks blocks_lt bt_zero byte0 encState encState_length encState_lt fy fy_acc fy_done fy_le fy_rej getD_drop' getD_range_map lane_a1 lane_a2 le64 le64_congr le64_sgn pack padBlock padMem pad_mem poly_frame poly_step rm_cons rm_getD_lt rm_of_getD run_refl scr_mstore shortMem short_block sq_bytes squeeze squeeze_getD squeeze_length sr_val stAt_frame stAt_read stAt_write stepMem sub32 swar swar_lanes swar_zero wm_in_map wm_out_map ws0 ws32 xor4 xorBlock xorBlock_lt zeros_cd zeros_lt)
open L16d.H (HCode pJRevA0 pJRevA1 pJRevD0 pJRevD1 pJRevE0 pJRevE1 pJXor0 pJInLast pJInAcc pJInRej pJInMore pJSqN pJSqZ pJOuter)

theorem rev_aJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨50891, w :: 0xc61d :: S, mem, rds⟩ buf ⟨50717, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact pJRevA0 E impl helper fw ksz kof C 0 S mem rds buf (by decide)
  · exact pJRevA1 E impl helper fw ksz kof C w S mem rds buf (by rw [if_neg h])


theorem xor_step0J (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 32 ≤ rem) :
    Run E ⟨50717, G :: 0 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨50891, wordAt (xor4 M st G) (ptr + 32) :: 0xc61d :: 32 :: rem :: st :: ptr :: R, xor4 M st G, rds⟩ buf := by
  have r := pJXor0 E impl helper fw ksz kof C G rem st ptr R M rds buf
    (by rw [Rec.wadd_small 0 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws0, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r


theorem rev_dJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨50891, w :: 0xc4c0 :: S, mem, rds⟩ buf ⟨50368, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact pJRevD0 E impl helper fw ksz kof C 0 S mem rds buf (by decide)
  · exact pJRevD1 E impl helper fw ksz kof C w S mem rds buf (by rw [if_neg h])


theorem rev_eJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨50891, w :: 0xc534 :: S, mem, rds⟩ buf ⟨50484, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact pJRevE0 E impl helper fw ksz kof C 0 S mem rds buf (by decide)
  · exact pJRevE1 E impl helper fw ksz kof C w S mem rds buf (by rw [if_neg h])


/-- The candidates of a block from the cursor `pos` to the end `endR` of the block: the index of the
    draw, the sign register and the polynomial follow the fold `fy` over these bytes. -/
theorem rf_innerJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (endR a3 a4 a6 poly b0 b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (rds : Nat) (buf : List Nat)
    (hp1 : endR ≤ poly + 32) (hp2 : poly < 2^32) :
    ∀ (n pos i sr : Nat) (e : Packed) (M : Nat → Nat), pos + n = endR → i < 256 → (∀ x, M x < 256) →
      PolyAt M (poly + 32) e → ScrAt M →
      ∃ pos' sr' M', Run E ⟨50409, pos :: endR :: i :: a3 :: a4 :: sr :: a6 :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 ::
            b6 :: T, M, rds⟩ buf
          ⟨50409, pos' :: endR :: ((readMem M pos n).foldl fy (i, sr / 8, e)).1 :: a3 :: a4 :: sr' :: a6 :: poly :: b0 ::
            b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M', rds⟩ buf ∧
        endR ≤ pos' ∧ pos' ≤ endR + 1 ∧ sr' / 8 = ((readMem M pos n).foldl fy (i, sr / 8, e)).2.1 ∧
        PolyAt M' (poly + 32) ((readMem M pos n).foldl fy (i, sr / 8, e)).2.2 ∧ ScrAt M' ∧ (∀ x, M' x < 256) ∧
        (∀ x, x < poly + 32 ∨ poly + 2080 ≤ x → M' x = M x) := by
  intro n
  induction n with
  | zero =>
    intro pos i sr e M hpn hi hM hP hS
    rw [Nat.add_zero] at hpn
    subst hpn
    exact ⟨pos, sr, M, run_refl E _ buf, Nat.le_refl _, Nat.le_succ _, rfl, hP, hS, hM, fun _ _ => rfl⟩
  | succ n ih =>
    intro pos i sr e M hpn hi hM hP hS
    have hlt : pos < endR := by omega
    have eb := byte0 M hM pos
    have hxb : M pos < 256 := hM pos
    rw [rm_cons, List.foldl_cons]
    by_cases hx : M pos ≤ i
    · -- the candidate is accepted
      obtain ⟨q1, q2, q3, q4⟩ := poly_step M hM (poly + 32) e hP hS (by omega) i (M pos) sr hi hxb
      have fr : readMem (stepMem M (poly + 32) i (M pos) sr) (pos + 1) n = readMem M (pos + 1) n :=
        rm_ext _ _ _ _ _ (fun t ht => q4 _ (Or.inl (by omega)))
      rw [fy_acc i (sr / 8) e (M pos) (by omega) hx]
      by_cases hlast : i + 1 = 256
      · -- the last draw
        have r := pJInLast E impl helper fw ksz kof C pos endR i a3 a4 sr a6 poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
          (by rw [if_pos hlt]; decide) (by rw [eb, if_neg (show ¬ i < M pos by omega)]; decide)
          (by rw [Rec.wadd_small i 1 (by omega), if_pos hlast]; decide)
        rw [eb, lane_a1 i poly hi hp2, lane_a2 (M pos) poly hxb hp2, Rec.wadd_small 1 endR (by omega),
          Rec.wadd_small i 1 (by omega), show wshr 1 sr = sr / 2 from rfl, hlast] at r
        rw [hlast, fy_done]
        refine ⟨1 + endR, sr / 2, stepMem M (poly + 32) i (M pos) sr, r, by omega, by omega, ?_, q1, q2, q3, q4⟩
        show sr / 2 / 8 = sr / 8 / 2
        rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul]
      · have r := pJInAcc E impl helper fw ksz kof C pos endR i a3 a4 sr a6 poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
          (by rw [if_pos hlt]; decide) (by rw [eb, if_neg (show ¬ i < M pos by omega)]; decide)
          (by rw [Rec.wadd_small i 1 (by omega), if_neg hlast])
        rw [eb, lane_a1 i poly hi hp2, lane_a2 (M pos) poly hxb hp2, Rec.wadd_small 1 pos (by omega),
          Rec.wadd_small i 1 (by omega), show wshr 1 sr = sr / 2 from rfl, Nat.add_comm 1 pos] at r
        obtain ⟨pos', sr', M', r', g1, g2, g3, g4, g5, g6, g7⟩ := ih (pos + 1) (i + 1) (sr / 2)
          (insertE i (M pos) (sr / 8) e) (stepMem M (poly + 32) i (M pos) sr) (by omega) (by omega) q3 q1 q2
        rw [fr, show sr / 2 / 8 = sr / 8 / 2 by rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul]] at r' g3 g4
        exact ⟨pos', sr', M', run_trans r r', g1, g2, g3, g4, g5, g6, fun x hx => by rw [g7 x hx]; exact q4 x hx⟩
    · -- the candidate is skipped
      rw [fy_rej i (sr / 8) e (M pos) (by omega) hx]
      have r := pJInRej E impl helper fw ksz kof C pos endR i a3 a4 sr a6 poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
        (by rw [if_pos hlt]; decide) (by rw [eb, if_pos (show i < M pos by omega)]; decide)
      rw [Rec.wadd_small 1 pos (by omega), Nat.add_comm 1 pos] at r
      obtain ⟨pos', sr', M', r', g⟩ := ih (pos + 1) i sr e M (by omega) hi hM hP hS
      exact ⟨pos', sr', M', run_trans r r', g⟩


/-- One word of the block is stored and the four lanes of the next one are packed. -/
theorem sq_nextJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (w off off' i a3 a4 sr st poly b0 b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (S : Nat → Nat)
    (hn : wand (2^256 - 1 - 31) (wadd (2^256 - 1 - 0) off) = off') (h0 : off ≠ 0) (ho : off ≤ 104) (ho' : off' ≤ 96)
    (h8 : off' % 8 = 0) (hSt : StAt M st S) (hd : poly ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32) :
    Run E ⟨50484, w :: off :: i :: a3 :: a4 :: sr :: st :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩ buf
      ⟨50891, pack (S (off' / 8)) (S (off' / 8 + 1)) (S (off' / 8 + 2)) (S (off' / 8 + 3)) :: 0xc534 :: off' :: i ::
        a3 :: a4 :: sr :: st :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, mstore M (poly - 168 + off) w,
        rds⟩ buf := by
  have r := pJSqN E impl helper fw ksz kof C w off i a3 a4 sr st poly b0 b1 b2 b3 b4 b5 b6 T M rds buf (by rw [if_neg h0])
  have ea : wadd (wadd poly off) (2^256 - 1 - 167) = poly - 168 + off := by
    show ((poly + off) % 2^256 + (2^256 - 1 - 167)) % 2^256 = _
    omega
  have es : wshl 2 off' = 4 * off' := by
    show (if 2 < 256 then off' * 2^2 % 2^256 else 0) = _
    rw [if_pos (by decide)]
    omega
  rw [hn, ea, es, Rec.wadd_small st (4 * off') (by omega), Rec.wadd_small (st + 4 * off') 32 (by omega),
    Rec.wadd_small (st + 4 * off') 64 (by omega), Rec.wadd_small (st + 4 * off') 96 (by omega)] at r
  have wd : ∀ k, k < 4 → wordAt (mstore M (poly - 168 + off) w) (st + 4 * off' + 32 * k) = S (off' / 8 + k) := by
    intro k hk
    rw [← hSt (off' / 8 + k) (by omega), show st + 32 * (off' / 8 + k) = st + 4 * off' + 32 * k by omega]
    exact Rec.wordAt_congr _ _ _ (fun j hj => Rec.mstore_out _ _ _ _ (Or.inr (by omega)))
  have w0 := wd 0 (by decide); have w1 := wd 1 (by decide); have w2 := wd 2 (by decide); have w3 := wd 3 (by decide)
  rw [Nat.mul_zero, Nat.add_zero] at w0
  rw [w0, w1, w2, w3] at r
  exact r


/-- A block is exhausted with draws left: the state is permuted and its first 136 bytes are written
    over the block. The run goes from the head of the loop on the candidates back to it. -/
theorem rf_squeezeJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (pos i a3 sr st poly b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (S : Nat → Nat) (hM : ∀ x, M x < 256) (hSt : StAt M st S) (hS : ∀ k, S k < 2^64)
    (hpos : poly - 32 ≤ pos) (hi : i ≠ 256) (hd : poly + 2080 ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32) :
    ∃ M', Run E ⟨50409, pos :: (poly - 32) :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 ::
          b5 :: b6 :: T, M, rds⟩ buf
        ⟨50409, (poly - 168) :: (poly - 32) :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 ::
          b5 :: b6 :: T, M', 800⟩ (encState (P S)) ∧
      StAt M' st (P S) ∧ (∀ x, M' x < 256) ∧ ScrAt M' ∧ readMem M' (poly - 168) 136 = squeeze (P S) 136 ∧
      (∀ x, 32 ≤ x → (x < poly - 168 ∨ poly - 32 ≤ x) → (x < st ∨ st + 800 ≤ x) → M' x = M x) := by
  generalize hS' : P S = S'
  have hS'l : ∀ k, S' k < 2^64 := by rw [← hS']; exact hPl S hS
  have hread : readMem M st 800 = encState S := stAt_read M hM st S hSt
  have r1 := pJInMore E impl helper fw ksz kof C pos (poly - 32) i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M rds buf
    (encState S') (by rw [if_neg (by omega)]) (by rw [if_neg hi])
    (by rw [hread, ← hS']; exact hperm S hS) (by rw [encState_length]; decide)
  rw [List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _), encState_length,
    show wshl 2 104 = 416 from by decide, Rec.wadd_small st 416 (by omega), Rec.wadd_small (st + 416) 32 (by omega),
    Rec.wadd_small (st + 416) 64 (by omega), Rec.wadd_small (st + 416) 96 (by omega)] at r1
  generalize hM1 : writeMem M st (encState S') = M1 at r1
  have hSt1 : StAt M1 st S' := by
    rw [← hM1]; exact stAt_write _ st _ (fun k => Nat.lt_of_lt_of_le (hS'l k) (by decide))
  have b1' : ∀ x, M1 x < 256 := by rw [← hM1]; exact Rec.wm_lt _ _ _ hM (encState_lt _)
  have f1 : ∀ x, x < st ∨ st + 800 ≤ x → M1 x = M x := by
    intro x hx
    rw [← hM1, wm_out _ _ _ _ (by rw [encState_length]; omega)]
  have e13 : wordAt M1 (st + 416) = S' 13 := hSt1 13 (by decide)
  have e14 : wordAt M1 (st + 416 + 32) = S' 14 := hSt1 14 (by decide)
  have e15 : wordAt M1 (st + 416 + 64) = S' 15 := hSt1 15 (by decide)
  have e16 : wordAt M1 (st + 416 + 96) = S' 16 := hSt1 16 (by decide)
  rw [e13, e14, e15, e16] at r1
  have r1' : Run E ⟨50409, pos :: (poly - 32) :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 ::
        b5 :: b6 :: T, M, rds⟩ buf
      ⟨50891, pack (S' 13) (S' 14) (S' 15) (S' 16) :: 0xc534 :: 104 :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) ::
        b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M1, 800⟩ (encState S') := r1
  clear r1
  -- the five words
  have fr : ∀ (N : Nat → Nat) (o w : Nat), o ≤ 104 → StAt N st S' → StAt (mstore N (poly - 168 + o) w) st S' :=
    fun N o w ho h => stAt_frame N _ st S' h (fun x h1 h2 => Rec.mstore_out _ _ _ _ (Or.inr (by omega)))
  have q1 := sq_nextJ E impl helper fw ksz kof C (swar (pack (S' 13) (S' 14) (S' 15) (S' 16))) 104 96 i a3 hp sr st poly
    (poly - 168) b1 b2 b3 b4 b5 b6 T M1 800 (encState S') S' (by decide) (by decide) (by decide) (by decide) (by decide)
    hSt1 (by omega) hpl hst
  generalize hM2 : mstore M1 (poly - 168 + 104) (swar (pack (S' 13) (S' 14) (S' 15) (S' 16))) = M2 at q1
  have hSt2 : StAt M2 st S' := by rw [← hM2]; exact fr M1 104 _ (by decide) hSt1
  have q2 := sq_nextJ E impl helper fw ksz kof C (swar (pack (S' (96 / 8)) (S' (96 / 8 + 1)) (S' (96 / 8 + 2)) (S' (96 / 8 + 3))))
    96 64 i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M2 800 (encState S') S' (by decide) (by decide) (by decide)
    (by decide) (by decide) hSt2 (by omega) hpl hst
  generalize hM3 : mstore M2 (poly - 168 + 96) (swar (pack (S' (96 / 8)) (S' (96 / 8 + 1)) (S' (96 / 8 + 2))
    (S' (96 / 8 + 3)))) = M3 at q2
  have hSt3 : StAt M3 st S' := by rw [← hM3]; exact fr M2 96 _ (by decide) hSt2
  have q3 := sq_nextJ E impl helper fw ksz kof C (swar (pack (S' (64 / 8)) (S' (64 / 8 + 1)) (S' (64 / 8 + 2)) (S' (64 / 8 + 3))))
    64 32 i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M3 800 (encState S') S' (by decide) (by decide) (by decide)
    (by decide) (by decide) hSt3 (by omega) hpl hst
  generalize hM4 : mstore M3 (poly - 168 + 64) (swar (pack (S' (64 / 8)) (S' (64 / 8 + 1)) (S' (64 / 8 + 2))
    (S' (64 / 8 + 3)))) = M4 at q3
  have hSt4 : StAt M4 st S' := by rw [← hM4]; exact fr M3 64 _ (by decide) hSt3
  have q4 := sq_nextJ E impl helper fw ksz kof C (swar (pack (S' (32 / 8)) (S' (32 / 8 + 1)) (S' (32 / 8 + 2)) (S' (32 / 8 + 3))))
    32 0 i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M4 800 (encState S') S' (by decide) (by decide) (by decide)
    (by decide) (by decide) hSt4 (by omega) hpl hst
  generalize hM5 : mstore M4 (poly - 168 + 32) (swar (pack (S' (32 / 8)) (S' (32 / 8 + 1)) (S' (32 / 8 + 2))
    (S' (32 / 8 + 3)))) = M5 at q4
  have hSt5 : StAt M5 st S' := by rw [← hM5]; exact fr M4 32 _ (by decide) hSt4
  have q5 := pJSqZ E impl helper fw ksz kof C (swar (pack (S' (0 / 8)) (S' (0 / 8 + 1)) (S' (0 / 8 + 2)) (S' (0 / 8 + 3)))) 0 i
    a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M5 800 (encState S') (by decide)
  rw [show wadd (wadd poly 0) (2^256 - 1 - 167) = poly - 168 + 0 from by
    show ((poly + 0) % 2^256 + (2^256 - 1 - 167)) % 2^256 = _; omega] at q5
  generalize hM6 : mstore M5 (poly - 168 + 0) (swar (pack (S' (0 / 8)) (S' (0 / 8 + 1)) (S' (0 / 8 + 2))
    (S' (0 / 8 + 3)))) = M6 at q5
  have hSt6 : StAt M6 st S' := by rw [← hM6]; exact fr M5 0 _ (by decide) hSt5
  have q6 := pJOuter E impl helper fw ksz kof C (poly - 168) i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M6 800
    (encState S')
  rw [sub32 poly (by omega) (by omega)] at q6
  have b6' : ∀ x, M6 x < 256 := by
    rw [← hM6, ← hM5, ← hM4, ← hM3, ← hM2]
    exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ b1'))))
  have f6 : ∀ x, (x < poly - 168 ∨ poly - 32 ≤ x) → M6 x = M1 x := by
    intro x hx
    rw [← hM6, ← hM5, ← hM4, ← hM3, ← hM2, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  refine ⟨mstore M6 0 0x100000000007fe00000000000000000000000000000000000,
    run_trans r1' (run_trans (rev_eJ E impl helper fw ksz kof C _ _ _ _ _) (run_trans q1
      (run_trans (rev_eJ E impl helper fw ksz kof C _ _ _ _ _) (run_trans q2
        (run_trans (rev_eJ E impl helper fw ksz kof C _ _ _ _ _) (run_trans q3
          (run_trans (rev_eJ E impl helper fw ksz kof C _ _ _ _ _) (run_trans q4
            (run_trans (rev_eJ E impl helper fw ksz kof C _ _ _ _ _) (run_trans q5 q6)))))))))),
    stAt_frame M6 _ st S' hSt6 (fun x h1 h2 => Rec.mstore_out _ _ _ _ (Or.inr (by omega))),
    Rec.mstore_lt _ _ _ b6', scr_mstore M6, ?_, ?_⟩
  · apply rm_of_getD _ _ _ _ (squeeze_length _ _)
    intro t ht
    rw [squeeze_getD _ _ _ ht, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), ← hM6, ← hM5, ← hM4, ← hM3, ← hM2]
    exact sq_bytes M1 S' hS'l (poly - 168) t ht
  · intro x h1 h2 h3
    rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega)), f6 x h2]
    exact f1 x h3


end L16j
