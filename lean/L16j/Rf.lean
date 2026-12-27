/- SPDX-License-Identifier: MIT
   L16j: `_refillBallM` of DFS44G3 / DFS44G3C on the bytes, from the refill branch of the challenge stage (49016) to
   the tail (19049). Port of L5h/Rf44.lean: the state of the sponge at the free pointer `fp`, c̃ (32 bytes at 0xce0,
   its length at 0xcc0) absorbed with the raw permutation of the helper, the first block of the tape is the answer
   of the helper on the marker word and c̃ (the marked call of the code, the same input as the stage's), the
   polynomial at 0x34a0 (lanes at 0x34c0), the candidates at 0x3400; at the end the code stores 2048 at 0x860, the
   helper at 0x880 and the first word of c̃ at 0x8a0 (`doneMem`).

   rf_absorbJ: from the entry to the byte reversal of the sign bytes.
   rf_doneJ / rf_blocksJ: the blocks of the tape, by induction.
   rf_runJ: the whole refill. -/
import L16j.RfInner
import L16d.Stage
import MLDSA.KS.Wire.Region

set_option autoImplicit false

namespace L16j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)
open MLDSA.KS.Host (PolyAt ScrAt StAt absorb absorbN blocks blocks_lt bt_zero byte0 encState encState_length encState_lt fy fy_acc fy_done fy_le fy_rej getD_drop' getD_range_map lane_a1 lane_a2 le64 le64_congr le64_sgn pack padBlock padMem pad_mem poly_frame poly_step rm_cons rm_getD_lt rm_of_getD run_refl scr_mstore shortMem short_block sq_bytes squeeze squeeze_getD squeeze_length sr_val stAt_frame stAt_read stAt_write stepMem sub32 swar swar_lanes swar_zero wm_in_map wm_out_map ws0 ws32 xor4 xorBlock xorBlock_lt zeros_cd zeros_lt)
open MLDSA.KS.H44 (sample_fy44)
open L16d.H (HCode MARK pJRf0 pJRf1 pJRf2 pJInDone pJOuter)

/-- The memory at the jump to the tail: the size of the challenge record (0x860), the helper (0x880) and the first
    word of c̃ from the calldata (0x8a0). -/
def doneMem (E : Env3) (M : Nat → Nat) (b1 b2 b3 : Nat) : Nat → Nat :=
  mstore (mstore (mstore M 0x860 b1) 0x880 b2) 0x8a0 (cdword E.toEnv.cd b3)

/-- The input of the marked call: the marker word, then the bytes after it. -/
theorem rm_markJ (M : Nat → Nat) (a n : Nat) :
    readMem (mstore M a MARK) a (32 + n) = wordBytes MARK ++ readMem (mstore M a MARK) (a + 32) n := by
  rw [Wire.readMem_add, Host.rm_mstore]

/-- From the refill branch (49016) to the byte reversal of the word that ends with the eight sign bytes. `fp` is the
    free memory pointer: the state takes 800 bytes there and the padded block of c̃ the 136 bytes after them. The
    state holds the sponge after c̃ is absorbed, the first 136 bytes of the tape (the answer of the helper on the
    marker word and c̃) are at 0x33f8, and the 2,048 bytes of the polynomial at 0x34c0 are zero. -/
theorem rf_absorbJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (b3 b4 b5 b6 fp : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : ∀ x, M x < 256) (hfp : wordAt M 64 = fp) (hf1 : 0x3cc0 ≤ fp) (hf2 : fp < 2^32)
    (hlen : wordAt M 0xcc0 = 32) (out : List Nat)
    (hout : E.toEnv.call hp (wordBytes MARK ++ readMem M 0xce0 32) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) :
    ∃ M', Run E ⟨49016, 0x2cc0 :: 128 :: hp :: b3 :: b4 :: b5 :: b6 :: R, M, rds⟩ buf
        ⟨50891, wordAt M' 0x33e0 :: 0xc4c0 :: 0x7fffffffffffffff8 :: 217 :: 0xbf8f :: hp :: 0x3400 :: fp ::
          0x34a0 :: 0x33f8 :: 0x800 :: hp :: b3 :: b4 :: b5 :: b6 :: R, M', 136⟩ out ∧
      StAt M' fp (absorb P (readMem M 0xce0 32)) ∧ (∀ i, absorb P (readMem M 0xce0 32) i < 2^64) ∧
      (∀ x, M' x < 256) ∧
      (∀ j, j < 136 → M' (0x33f8 + j) = out.getD j 0) ∧ (∀ j, j < 2048 → M' (0x34c0 + j) = 0) ∧
      (∀ x, (x < 64 ∨ 96 ≤ x) → (x < 0x33f8 ∨ 0x3480 ≤ x) → (x < 0x34a0 ∨ 0x3cc0 ≤ x) →
        (x < fp ∨ fp + 936 ≤ x) → M' x = M x) := by
  have a2016 : wadd 0x2cc0 0x7e0 = 0x34a0 := by decide
  have e1 : wordAt (mstore M 0x34a0 64) 0xcc0 = 32 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => Rec.mstore_out _ _ _ _ (Or.inl (by omega)))
  have e2 : wordAt (mstore M 0x34a0 64) 64 = fp := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => Rec.mstore_out _ _ _ _ (Or.inl (by omega)))
  -- the state taken at the free pointer and cleared
  generalize hM3 : writeMem (mstore (mstore M 0x34a0 64) 64 (fp + 800)) fp
    ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = M3
  have b3' : ∀ x, M3 x < 256 := by
    rw [← hM3]
    exact Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hM)) (zeros_lt E 800)
  have f3 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 0x34a0 ∨ 0x34c0 ≤ x) → (x < fp ∨ fp + 800 ≤ x) → M3 x = M x := by
    intro x h1 h2 h3
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have z3 : ∀ j, j < 800 → M3 (fp + j) = 0 := by
    intro j hj
    rw [← hM3, wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, cdz _ (by omega)]
    rfl
  have e3 : wordAt M3 0xcc0 = 32 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => f3 _ (by omega) (by omega) (by omega))
  have e4 : wordAt M3 64 = fp + 800 := by
    apply Rec.wordAt_bytes _ _ _ (by omega)
    intro j hj
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_in _ _ _ _ hj]
  have hSt3 : StAt M3 fp (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos 256)
    intro j hj
    rw [show fp + 32 * i + j = fp + (32 * i + j) by omega, z3 _ (by omega), bt_zero]
  -- the first piece
  have r0 := pJRf0 E impl helper fw ksz kof C hp b3 b4 b5 b6 R M rds buf
    (by rw [a2016, e1]; decide)
    (by rw [a2016, e2, Rec.wadd_small fp 800 (by omega), if_neg (by omega), if_neg (by omega)]; decide)
    (by rw [a2016, e2, Rec.wadd_small fp 800 (by omega), hM3, e3]; decide)
  rw [a2016, e2, Rec.wadd_small fp 800 (by omega), hM3, e3, e4] at r0
  simp (disch := omega) only [Rec.wadd_small, Nat.add_zero, Nat.reduceMod] at r0
  have r0' : Run E ⟨49016, 0x2cc0 :: 128 :: hp :: b3 :: b4 :: b5 :: b6 :: R, M, rds⟩ buf
      ⟨50891, wordAt (padMem M3 (fp + 800) 0xce0 32
          ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (fp + 800) ::
        0xc61d :: 0 :: 32 :: fp :: (fp + 800) :: 0xc3e7 :: (if 32 < 136 then 1 else 0) :: (fp + 800) :: fp ::
        0x34a0 :: 0xbf8f :: hp :: 32 :: 0x800 :: hp :: b3 :: b4 :: b5 :: b6 :: R,
        padMem M3 (fp + 800) 0xce0 32 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat),
        rds⟩ buf := r0
  clear r0
  -- the padded block
  obtain ⟨hpad, hbP, hfP⟩ := pad_mem M3 b3' (fp + 800) 0xce0 32 _ (by simp) (fun i hi => zeros_cd E cdz 136 i hi)
    (by decide) (Or.inl (by omega))
  generalize hPM : padMem M3 (fp + 800) 0xce0 32 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = PM at r0' hpad hbP hfP
  have ect : readMem M3 0xce0 32 = readMem M 0xce0 32 :=
    rm_ext _ _ _ _ _ (fun j hj => f3 _ (by omega) (by omega) (by omega))
  rw [ect] at hpad
  generalize hct : readMem M 0xce0 32 = ct at hpad hout
  have hctl : ct.length = 32 := by rw [← hct, rm_length]
  have pb : ∀ t, t < 136 → PM (fp + 800 + t) = (padBlock ct).getD t 0 := by
    intro t ht
    rw [← hpad, rm_getD _ _ _ _ ht]
  have h0 : ∀ t, 64 ≤ t → t < 135 → PM (fp + 800 + t) = 0 := by
    intro t h1 h2
    rw [pb t (by omega)]
    unfold padBlock
    rw [getD_range_map 136 _ t (by omega), hctl, if_neg (by omega), if_neg (by omega), if_neg (by omega)]
    rfl
  have h1 : PM (fp + 800 + 135) = 128 := by
    rw [pb 135 (by decide)]
    unfold padBlock
    rw [getD_range_map 136 _ 135 (by decide), hctl, if_neg (by decide), if_neg (by decide), if_pos rfl]
    rfl
  have hStP : StAt PM fp (fun _ => 0) := stAt_frame M3 PM fp _ hSt3 (fun x h1 h2 => hfP x (by omega))
  obtain ⟨hstB, hbB, hfB⟩ := short_block PM hbP fp (fp + 800) (fun _ => 0) hStP (fun _ => Nat.two_pow_pos 64)
    (Or.inr (by omega)) h0 h1
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock (fun _ => 0) (padBlock ct) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt _ (fun _ => Nat.two_pow_pos 64) (readMem PM (fp + 800) 136) (rm_getD_lt PM hbP _ 136)
  -- the two words of the block
  have r1 := rev_aJ E impl helper fw ksz kof C (wordAt PM (fp + 800))
    (0 :: 32 :: fp :: (fp + 800) :: 0xc3e7 :: (if 32 < 136 then 1 else 0) :: (fp + 800) :: fp ::
      0x34a0 :: 0xbf8f :: hp :: 32 :: 0x800 :: hp :: b3 :: b4 :: b5 :: b6 :: R) PM rds buf
  have r2 := xor_step0J E impl helper fw ksz kof C (swar (wordAt PM (fp + 800))) 32 fp (fp + 800)
    (0xc3e7 :: (if 32 < 136 then 1 else 0) :: (fp + 800) :: fp ::
      0x34a0 :: 0xbf8f :: hp :: 32 :: 0x800 :: hp :: b3 :: b4 :: b5 :: b6 :: R) PM rds buf
    (by omega) (by omega) (by decide)
  generalize hM1 : xor4 PM fp (swar (wordAt PM (fp + 800))) = M1 at r2 hstB hbB hfB
  have r3 := rev_aJ E impl helper fw ksz kof C (wordAt M1 (fp + 800 + 32))
    (32 :: 32 :: fp :: (fp + 800) :: 0xc3e7 :: (if 32 < 136 then 1 else 0) :: (fp + 800) :: fp ::
      0x34a0 :: 0xbf8f :: hp :: 32 :: 0x800 :: hp :: b3 :: b4 :: b5 :: b6 :: R) M1 rds buf
  generalize hG1 : swar (wordAt M1 (fp + 800 + 32)) = G1 at r3 hstB hbB hfB
  generalize hMB : shortMem M1 fp G1 = MB at hstB hbB hfB
  generalize hS1 : P (xorBlock (fun _ => 0) (padBlock ct)) = S1
  have hS1l : ∀ i, S1 i < 2^64 := by rw [← hS1]; exact hPl _ hX
  have hread : readMem MB fp 800 = encState (xorBlock (fun _ => 0) (padBlock ct)) := stAt_read _ hbB fp _ hstB
  -- the memory after the permutation, and the bytes of c̃ in it
  generalize hMC : writeMem MB fp (encState S1) = MC
  have hbC : ∀ x, MC x < 256 := by rw [← hMC]; exact Rec.wm_lt _ _ _ hbB (encState_lt _)
  have hfC : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 0x34a0 ∨ 0x34c0 ≤ x) → (x < fp ∨ fp + 936 ≤ x) → MC x = M x := by
    intro x h1 h2 h3
    rw [← hMC, wm_out _ _ _ _ (by rw [encState_length]; omega), hfB x (by omega), hfP x (by omega)]
    exact f3 x h1 h2 (by omega)
  have ecl : wordAt MC 0xcc0 = 32 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfC _ (by omega) (by omega) (by omega))
  have ecc : readMem MC 0xce0 32 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfC _ (by omega) (by omega) (by omega))
  have emk : readMem (mstore MC 0xcc0 MARK) 0xcc0 (wadd (wordAt MC 0xcc0) 32) = wordBytes MARK ++ ct := by
    rw [ecl, show wadd 32 32 = 32 + 32 from rfl, rm_markJ, ← ecc, show (0xcc0 + 32 : Nat) = 0xce0 from rfl]
    exact congrArg (wordBytes MARK ++ ·) (rm_ext _ _ _ _ _ (fun j hj => Rec.mstore_out _ _ _ _ (Or.inr (by omega))))
  have r4 := pJRf1 E impl helper fw ksz kof C G1 32 fp (fp + 800) (if 32 < 136 then 1 else 0) (fp + 800) fp hp 32
    hp b3 b4 b5 b6 R M1 rds buf (encState S1) out
    (by decide)
    (by
      rw [ws32, Rec.wadd_small fp 128 (by omega), Rec.wadd_small (fp + 128) 32 (by omega),
        Rec.wadd_small (fp + 128) 64 (by omega), Rec.wadd_small (fp + 128) 96 (by omega),
        Rec.wadd_small fp 512 (by omega)]
      show E.toEnv.call hp (readMem (shortMem M1 fp G1) fp 800) = _
      rw [hMB, hread, ← hS1]
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by decide)
    (by
      rw [ws32, Rec.wadd_small fp 128 (by omega), Rec.wadd_small (fp + 128) 32 (by omega),
        Rec.wadd_small (fp + 128) 64 (by omega), Rec.wadd_small (fp + 128) 96 (by omega),
        Rec.wadd_small fp 512 (by omega), List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _)]
      show E.toEnv.call hp (readMem (mstore (writeMem (shortMem M1 fp G1) fp (encState S1)) 0xcc0 MARK) 0xcc0
        (wadd (wordAt (writeMem (shortMem M1 fp G1) fp (encState S1)) 0xcc0) 32)) = _
      rw [hMB, hMC, emk]
      exact hout)
    (by rw [hol]; decide)
  rw [ws32, Rec.wadd_small fp 128 (by omega), Rec.wadd_small (fp + 128) 32 (by omega),
    Rec.wadd_small (fp + 128) 64 (by omega), Rec.wadd_small (fp + 128) 96 (by omega),
    Rec.wadd_small fp 512 (by omega), List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _),
    List.take_of_length_le (by rw [hol]; exact Nat.le_refl _), hol,
    show wadd 0x34a0 (2^256 - 1 - 167) = 0x33f8 from by decide,
    show wadd 0x34a0 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60 = 0x3400 from by decide,
    show wadd 0x34a0 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff40 = 0x33e0 from by decide,
    show wadd 0x34a0 32 = 0x34c0 from by decide] at r4
  have r4' : Run E ⟨50717, G1 :: 32 :: 32 :: fp :: (fp + 800) :: 0xc3e7 :: (if 32 < 136 then 1 else 0) :: (fp + 800) ::
        fp :: 0x34a0 :: 0xbf8f :: hp :: 32 :: 0x800 :: hp :: b3 :: b4 :: b5 :: b6 :: R, M1, rds⟩ buf
      ⟨50891, wordAt (writeMem (mstore (writeMem (mstore MC 0xcc0 MARK) 0x33f8 out) 0xcc0 (wordAt MC 0xcc0)) 0x34c0
          ((List.range 0x800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 0x33e0 :: 0xc4c0 ::
        0x7fffffffffffffff8 :: 217 :: 0xbf8f :: hp :: 0x3400 :: fp :: 0x34a0 :: 0x33f8 :: 0x800 :: hp :: b3 :: b4 ::
        b5 :: b6 :: R,
        writeMem (mstore (writeMem (mstore MC 0xcc0 MARK) 0x33f8 out) 0xcc0 (wordAt MC 0xcc0)) 0x34c0
          ((List.range 0x800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), 136⟩ out := by
    rw [← hMC, ← hMB]; exact r4
  clear r4
  have hS : absorb P ct = S1 := by
    rw [← hS1]
    show absorbN P (ct.length / 136) (fun _ => 0) ct = _
    rw [hctl]
    rfl
  refine ⟨_, run_trans r0' (run_trans r1 (run_trans r2 (run_trans r3 r4'))), ?_, ?_, ?_, ?_, ?_, ?_⟩
  · -- the state
    rw [hS]
    have hStC : StAt MC fp S1 := by
      rw [← hMC]; exact stAt_write _ fp _ (fun i => Nat.lt_of_lt_of_le (hS1l i) (by decide))
    exact stAt_frame MC _ fp S1 hStC (fun x h1 h2 => by
      rw [wm_out_map _ _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by rw [hol]; omega),
        Rec.mstore_out _ _ _ _ (by omega)])
  · intro i
    rw [hS]; exact hS1l i
  · exact Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hbC) hob)) (zeros_lt E 0x800)
  · intro j hj
    rw [wm_out_map _ _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
      wm_in _ _ _ _ (by omega) (by rw [hol]; omega), Nat.add_sub_cancel_left]
  · intro j hj
    rw [wm_in_map _ _ _ _ _ (by omega) (by omega), cdz _ (by omega)]
    rfl
  · intro x h1 h2 h3 h4
    rw [wm_out_map _ _ _ _ _ (by omega)]
    by_cases hx : 0xcc0 ≤ x ∧ x < 0xce0
    · obtain ⟨j, hj, rfl⟩ : ∃ j, j < 32 ∧ x = 0xcc0 + j := ⟨x - 0xcc0, by omega, by omega⟩
      rw [Rec.mstore_in _ _ _ _ hj, Rec.bt_wordAt _ _ _ hbC hj]
      exact hfC _ h1 (by omega) h4
    · rw [Rec.mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by rw [hol]; omega), Rec.mstore_out _ _ _ _ (by omega)]
      exact hfC x h1 (by omega) h4


theorem rf_doneJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (pos endR i hp sr st poly b0 b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h1 : endR ≤ pos) (hi : i = 256) :
    Run E ⟨50409, pos :: endR :: i :: 0xbf8f :: hp :: sr :: st :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M,
        rds⟩ buf ⟨19049, b4 :: b5 :: b6 :: T, doneMem E M b1 b2 b3, rds⟩ buf :=
  pJInDone E impl helper fw ksz kof C pos endR i hp sr st poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
    (by rw [if_neg (by omega)]) (by rw [if_pos hi]; decide)


/-- The draws over the blocks left on the tape: when the fold over the rest of the current block and m
    more blocks reaches the index 256, the host stores the size 2048, the helper and the first word of c̃
    at 0x860, 0x880, 0x8a0 and jumps to the tail (19049), with the polynomial of the fold. `st` is the sponge state, `poly` the place of the polynomial (its lanes start 32 bytes
    further), and the block is the 136 bytes that end 32 bytes before it. -/
theorem rf_blocksJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (st poly b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat)
    (hd : poly + 2080 ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32) :
    ∀ (m pos i sr : Nat) (e : Packed) (S : Nat → Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat),
      poly - 168 ≤ pos → pos ≤ poly - 32 → i < 256 → (∀ x, M x < 256) → PolyAt M (poly + 32) e → ScrAt M →
      StAt M st S → (∀ k, S k < 2^64) →
      ∀ (sf : Nat) (ef : Packed),
        (readMem M pos (poly - 32 - pos) ++ blocks P m S).foldl fy (i, sr / 8, e) = (256, sf, ef) →
        ∃ M' rds' buf', Run E ⟨50409, pos :: (poly - 32) :: i :: 0xbf8f :: hp :: sr :: st :: poly :: (poly - 168) :: b1 ::
              b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩ buf
            ⟨19049, b4 :: b5 :: b6 :: T, doneMem E M' b1 b2 b3, rds'⟩ buf' ∧
          PolyAt M' (poly + 32) ef ∧ (∀ x, M' x < 256) ∧
          (∀ x, 32 ≤ x → (x < poly - 168 ∨ poly + 2080 ≤ x) → (x < st ∨ st + 800 ≤ x) → M' x = M x) := by
  intro m
  induction m with
  | zero =>
    intro pos i sr e S M rds buf h1 h2 hi hM hP hSc hSt hS sf ef hf
    obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_innerJ E impl helper fw ksz kof C (poly - 32) 0xbf8f hp st
      poly (poly - 168) b1 b2 b3 b4 b5 b6 T rds buf (by omega) (by omega) (poly - 32 - pos) pos i sr e M (by omega) hi
      hM hP hSc
    rw [show blocks P 0 S = [] from rfl, List.append_nil] at hf
    rw [hf] at r1 g4
    exact ⟨M1, rds, buf, run_trans r1 (rf_doneJ E impl helper fw ksz kof C _ _ _ _ _ _ _ _ _ _ _ _ _ _ T M1 rds buf g1 rfl),
      g4, g6, fun x _ h4 _ => g7 x (by omega)⟩
  | succ m ih =>
    intro pos i sr e S M rds buf h1 h2 hi hM hP hSc hSt hS sf ef hf
    obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_innerJ E impl helper fw ksz kof C (poly - 32) 0xbf8f hp st
      poly (poly - 168) b1 b2 b3 b4 b5 b6 T rds buf (by omega) (by omega) (poly - 32 - pos) pos i sr e M (by omega) hi
      hM hP hSc
    rw [List.foldl_append] at hf
    have hle := fy_le (readMem M pos (poly - 32 - pos)) i (sr / 8) e (by omega)
    generalize hF : (readMem M pos (poly - 32 - pos)).foldl fy (i, sr / 8, e) = F at hf r1 g3 g4 hle
    obtain ⟨i1, s1, e1⟩ := F
    by_cases hdone : i1 = 256
    · subst hdone
      rw [fy_done] at hf
      have ee : e1 = ef := congrArg (fun t => t.2.2) hf
      rw [← ee]
      exact ⟨M1, rds, buf, run_trans r1 (rf_doneJ E impl helper fw ksz kof C _ _ _ _ _ _ _ _ _ _ _ _ _ _ T M1 rds buf g1 rfl),
        g4, g6, fun x _ h4 _ => g7 x (by omega)⟩
    · have hi1 : i1 < 256 := by
        have : i1 ≤ 256 := hle
        omega
      have hSt1 : StAt M1 st S := stAt_frame M M1 st S hSt (fun x a1 a2 => g7 x (Or.inr (by omega)))
      obtain ⟨M2, r2, t1, t2, t3, t4, t5⟩ := rf_squeezeJ E impl helper fw ksz kof C P hp hperm hPl pos' i1 0xbf8f sr' st poly
        b1 b2 b3 b4 b5 b6 T M1 rds buf S g6 hSt1 hS g1 hdone hd hpl hst
      have p2 : PolyAt M2 (poly + 32) e1 :=
        poly_frame M1 M2 (poly + 32) e1 g4 (fun x a1 a2 => t5 x (by omega) (Or.inr (by omega)) (Or.inl (by omega)))
      have hf2 : (readMem M2 (poly - 168) (poly - 32 - (poly - 168)) ++ blocks P m (P S)).foldl fy (i1, sr' / 8, e1) =
          (256, sf, ef) := by
        rw [show poly - 32 - (poly - 168) = 136 by omega, t4, show sr' / 8 = s1 from g3]
        exact hf
      obtain ⟨M3, rds3, buf3, r3, u1, u2, u3⟩ := ih (poly - 168) i1 sr' e1 (P S) M2 800 (encState (P S)) (Nat.le_refl _)
        (by omega) hi1 t2 p2 t3 t1 (hPl S hS) sf ef hf2
      refine ⟨M3, rds3, buf3, run_trans r1 (run_trans r2 r3), u1, u2, ?_⟩
      intro x a1 a2 a3
      rw [u3 x a1 a2 a3, t5 x a1 (by omega) a3]
      exact g7 x (by omega)


/-- **The refill of the challenge**, from the refill branch of the challenge stage (49016) to the tail (19049).
    `out` is the answer of the helper on the marker word and c̃; when the sampler of the base model draws the
    challenge c from its candidates followed by m blocks of the sponge of P on c̃, the 256 lanes of the polynomial
    at 0x34c0 hold c, coefficient k in lane k xor 3, and the code stores 2048, the helper and the first word of c̃
    at 0x860, 0x880, 0x8a0. -/
theorem rf_runJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (b3 b4 b5 b6 fp : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : ∀ x, M x < 256) (hfp : wordAt M 64 = fp) (hf1 : 0x3cc0 ≤ fp) (hf2 : fp < 2^32)
    (hlen : wordAt M 0xcc0 = 32) (out : List Nat)
    (hout : E.toEnv.call hp (wordBytes MARK ++ readMem M 0xce0 32) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) (m : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l44 (Rec.sgnOf out) (out.drop 8 ++ blocks P m (absorb P (readMem M 0xce0 32))) = some c) :
    ∃ M' rds' buf', Run E ⟨49016, 0x2cc0 :: 128 :: hp :: b3 :: b4 :: b5 :: b6 :: R, M, rds⟩ buf
        ⟨19049, b4 :: b5 :: b6 :: R, doneMem E M' 0x800 hp b3, rds'⟩ buf' ∧
      (∀ x, M' x < 256) ∧ PolyAt M' 0x34c0 (fun k => c (lane k)) ∧
      (∀ x, 96 ≤ x → (x < 0x33f8 ∨ 0x3cc0 ≤ x) → (x < fp ∨ fp + 936 ≤ x) → M' x = M x) := by
  obtain ⟨M1, r1, hSt, hSl, hb1, hrate, hzero, hfr1⟩ := rf_absorbJ E impl helper fw ksz kof C P hp hperm hPl cdz
    b3 b4 b5 b6 fp R M rds buf hM hfp hf1 hf2 hlen out hout hol hob
  generalize hS : absorb P (readMem M 0xce0 32) = S at hSt hSl hc
  -- the sign register
  have r2 := rev_dJ E impl helper fw ksz kof C (wordAt M1 0x33e0) (0x7fffffffffffffff8 :: 217 :: 0xbf8f :: hp ::
    0x3400 :: fp :: 0x34a0 :: 0x33f8 :: 0x800 :: hp :: b3 :: b4 :: b5 :: b6 :: R) M1 136 out
  have r3 := pJRf2 E impl helper fw ksz kof C (swar (wordAt M1 0x33e0)) hp 0x3400 fp 0x34a0 0x33f8 0x800 hp b3 b4 b5
    b6 R M1 136 out
  have esr : wand (wshl 3 (swar (wordAt M1 0x33e0))) 0x7fffffffffffffff8 = 8 * Rec.sgnOf out := by
    rw [sr_val, ← Nat.and_two_pow_sub_one_eq_mod]
    have := (swar_lanes M1 hb1 0x33e0).2.2.2
    rw [show (2^64 - 1 : Nat) = 0xffffffffffffffff from rfl]
    rw [← wand]
    rw [this]
    show 8 * le64 M1 (0x33e0 + 24) = 8 * Rec.sgn8 (fun a => out.getD a 0)
    rw [← le64_sgn, le64_congr M1 (fun a => out.getD a 0) (0x33e0 + 24) 0 (fun t ht => by
      rw [show 0x33e0 + 24 + t = 0x33f8 + t by omega, hrate t (by omega), Nat.zero_add])]
  rw [esr] at r3
  have r4 := pJOuter E impl helper fw ksz kof C 0x3400 217 0xbf8f hp (8 * Rec.sgnOf out) fp 0x34a0 0x33f8 0x800 hp
    b3 b4 b5 b6 R M1 136 out
  rw [sub32 0x34a0 (by decide) (by decide)] at r4
  generalize hM2 : mstore M1 0 0x100000000007fe00000000000000000000000000000000000 = M2 at r4
  have f2 : ∀ x, 32 ≤ x → M2 x = M1 x := fun x hx => by rw [← hM2]; exact Rec.mstore_out _ _ _ _ (Or.inr (by omega))
  have b2 : ∀ x, M2 x < 256 := by rw [← hM2]; exact Rec.mstore_lt _ _ _ hb1
  have p2 : PolyAt M2 (0x34a0 + 32) (fun _ => 0) := by
    intro k hk
    apply (Hint.wordN_zero_iff 8 _ _).mpr
    intro t ht
    rw [f2 _ (by omega), show 0x34a0 + 32 + 8 * k + t = 0x34c0 + (8 * k + t) by omega, hzero _ (by omega)]
  have s2 : ScrAt M2 := by rw [← hM2]; exact scr_mstore M1
  have t2 : StAt M2 fp S := stAt_frame M1 M2 fp S hSt (fun x a1 a2 => f2 x (by omega))
  -- the fold over the tape
  have hT : ∀ v ∈ out.drop 8 ++ blocks P m S, v < 256 := by
    intro v hv
    rcases List.mem_append.mp hv with h | h
    · exact hob v (List.mem_of_mem_drop h)
    · exact blocks_lt P m S v h
  obtain ⟨s', hfold⟩ := sample_fy44 (Rec.sgnOf out) _ hT c hc
  have erd : readMem M2 0x3400 (0x34a0 - 32 - 0x3400) = out.drop 8 := by
    rw [show (0x34a0 - 32 - 0x3400 : Nat) = 128 by decide]
    apply rm_of_getD _ _ _ _ (by rw [List.length_drop, hol])
    intro t ht
    rw [f2 _ (by omega), show 0x3400 + t = 0x33f8 + (8 + t) by omega, hrate _ (by omega), getD_drop']
  obtain ⟨M3, rds3, buf3, r5, u1, u2, u3⟩ := rf_blocksJ E impl helper fw ksz kof C P hp hperm hPl fp 0x34a0 0x800 hp
    b3 b4 b5 b6 R (by omega) (by decide) hf2 m 0x3400 217 (8 * Rec.sgnOf out) (fun _ => 0) S M2 136 out
    (by decide) (by decide) (by decide) b2 p2 s2 t2 hSl s' (fun k => c (lane k))
    (by rw [erd, Nat.mul_div_cancel_left _ (by decide : 0 < 8)]; exact hfold)
  rw [show (0x34a0 - 168 : Nat) = 0x33f8 from rfl, show (0x34a0 - 32 : Nat) = 0x3480 from rfl] at r5
  refine ⟨M3, rds3, buf3, run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 r5))), u2, u1, ?_⟩
  intro x a1 a2 a3
  rw [u3 x (by omega) (by omega) (by omega), f2 x (by omega)]
  exact hfr1 x (Or.inr a1) (by omega) (by omega) a3


end L16j
