/- SPDX-License-Identifier: MIT
   The refill of the challenge in the host of DFQ65X2 (`_refillBall`), on its bytes: from its entry in
   the challenge stage at 22409 to the call of the kernel at 22289.

   The host takes the 25 words of a sponge state at the free pointer, absorbs c̃, calls the helper on c̃
   again for the first 136 bytes of the tape, clears the polynomial and draws: each candidate byte at
   most equal to the index of the draw moves a lane of the polynomial and writes a sign. When a block
   is exhausted the host permutes the state and writes the next 136 bytes over the block.

   short_block: the block of a short input, two words and the bit of lane 16.
   rf_absorb: from the entry to the byte reversal of the sign bytes.
   rf_inner: the candidates of a block, as the fold `fy` of Host/BallN.lean.
   rf_squeeze: the next block.
   rf_blocks: all blocks, by induction on the blocks left on the tape.
   rf_run: the whole refill. -/
import MLDSA.KS.Host.PathsRf
import MLDSA.KS.Host.SpRun
import MLDSA.KS.Host.BallN

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)

/-! The byte reversal at its two call sites of the refill. -/

theorem rev_d (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨24238, w :: 0x5ca3 :: S, mem, rds⟩ buf ⟨23715, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact pRevD0 E impl helper hash fw C 0 S mem rds buf (by decide)
  · exact pRevD1 E impl helper hash fw C w S mem rds buf (by rw [if_neg h])

theorem rev_e (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨24238, w :: 0x5d17 :: S, mem, rds⟩ buf ⟨23831, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact pRevE0 E impl helper hash fw C 0 S mem rds buf (by decide)
  · exact pRevE1 E impl helper hash fw C w S mem rds buf (by rw [if_neg h])

/-! The block of a short input. -/

/-- Eight zero bytes. -/
theorem le64_zero (f : Nat → Nat) (a : Nat) (h : ∀ t, t < 8 → f (a + t) = 0) : le64 f a = 0 := by
  unfold le64
  apply (Hint.wordN_zero_iff 8 _ 0).mpr
  intro i hi
  show f (a + 7 - (0 + i)) = 0
  rw [show a + 7 - (0 + i) = a + (7 - i) by omega]
  exact h _ (by omega)

/-- Seven zero bytes and the byte 0x80: the highest bit of the lane. -/
theorem le64_top (f : Nat → Nat) (a : Nat) (h0 : ∀ t, t < 7 → f (a + t) = 0) (h1 : f (a + 7) = 128) :
    le64 f a = 0x8000000000000000 := by
  unfold le64
  rw [show (8 : Nat) = 1 + 7 from rfl, wordN_add,
    (Hint.wordN_zero_iff 7 _ (0 + 1)).mpr (fun i hi => by
      show f (a + 7 - (0 + 1 + i)) = 0
      rw [show a + 7 - (0 + 1 + i) = a + (6 - i) by omega]
      exact h0 _ (by omega)),
    show wordN 1 (fun t => f (a + 7 - t)) 0 = f (a + 7) from by simp [wordN, List.range_succ], h1]

/-- The memory after the second word of a short block and the bit of lane 16. -/
def shortMem (M : Nat → Nat) (st G : Nat) : Nat → Nat :=
  mstore (xor4 M (st + 128) G) (st + 512) (wxor (wordAt (xor4 M (st + 128) G) (st + 512)) 0x8000000000000000)

/-- A padded block whose input ends before byte 64: the host XORs its first two words and the bit of
    lane 16, which is `xorBlock` of the block. -/
theorem short_block (M0 : Nat → Nat) (hM : ∀ x, M0 x < 256) (st d : Nat) (S : Nat → Nat) (h : StAt M0 st S)
    (hS : ∀ i, S i < 2^64) (hd : d + 136 ≤ st ∨ st + 800 ≤ d)
    (h0 : ∀ t, 64 ≤ t → t < 135 → M0 (d + t) = 0) (h1 : M0 (d + 135) = 128) :
    StAt (shortMem (xor4 M0 st (swar (wordAt M0 d))) st (swar (wordAt (xor4 M0 st (swar (wordAt M0 d))) (d + 32)))) st
        (xorBlock S (readMem M0 d 136)) ∧
      (∀ x, shortMem (xor4 M0 st (swar (wordAt M0 d))) st
        (swar (wordAt (xor4 M0 st (swar (wordAt M0 d))) (d + 32))) x < 256) ∧
      (∀ x, x < st ∨ st + 544 ≤ x → shortMem (xor4 M0 st (swar (wordAt M0 d))) st
        (swar (wordAt (xor4 M0 st (swar (wordAt M0 d))) (d + 32))) x = M0 x) := by
  generalize e1 : xor4 M0 st (swar (wordAt M0 d)) = M1
  have f1 : ∀ x, x < st ∨ st + 128 ≤ x → M1 x = M0 x := fun x hx => by rw [← e1]; exact xor4_out _ _ _ _ hx
  have b1 : ∀ x, M1 x < 256 := by rw [← e1]; exact xor4_lt _ _ _ hM
  have w1 : wordAt M1 (d + 32) = wordAt M0 (d + 32) :=
    Rec.wordAt_congr _ _ _ (fun j hj => f1 _ (by omega))
  have t1 : StAt M1 st (fun i => if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (d + 8 * (i - 0)) else S i) := by
    have := xor4_st M0 st S h hS 0 (by decide) M0 hM d
    rw [Nat.mul_zero, Nat.add_zero, e1] at this
    exact this
  generalize hS1 : (fun i => if 0 ≤ i ∧ i < 0 + 4 then S i ^^^ le64 M0 (d + 8 * (i - 0)) else S i) = S1 at t1
  have c1 : ∀ i, S1 i < 2^64 := by
    intro i; rw [← hS1]; show (if _ then _ else _) < _
    split
    · exact Nat.xor_lt_two_pow (hS i) (le64_lt _ _ hM)
    · exact hS i
  unfold shortMem
  rw [w1]
  generalize e2 : xor4 M1 (st + 128) (swar (wordAt M0 (d + 32))) = M2
  have f2 : ∀ x, x < st ∨ st + 256 ≤ x → M2 x = M0 x := fun x hx => by
    rw [← e2, xor4_out _ _ _ _ (by omega)]; exact f1 x (by omega)
  have b2 : ∀ x, M2 x < 256 := by rw [← e2]; exact xor4_lt _ _ _ b1
  have t2 : StAt M2 st (fun i => if 4 ≤ i ∧ i < 4 + 4 then S1 i ^^^ le64 M0 (d + 32 + 8 * (i - 4)) else S1 i) := by
    have := xor4_st M1 st S1 t1 c1 4 (by decide) M0 hM (d + 32)
    rw [show st + 32 * 4 = st + 128 from rfl, e2] at this
    exact this
  generalize hS2 : (fun i => if 4 ≤ i ∧ i < 4 + 4 then S1 i ^^^ le64 M0 (d + 32 + 8 * (i - 4)) else S1 i) = S2 at t2
  have c2 : ∀ i, S2 i < 2^64 := by
    intro i; rw [← hS2]; show (if _ then _ else _) < _
    split
    · exact Nat.xor_lt_two_pow (c1 i) (le64_lt _ _ hM)
    · exact c1 i
  have t3 := stAt_xor M2 st S2 t2 16 0x8000000000000000 (by decide)
    (Nat.lt_of_lt_of_le (Nat.xor_lt_two_pow (c2 16) (by decide)) (by decide))
  rw [show st + 32 * 16 = st + 512 from rfl] at t3
  refine ⟨?_, Rec.mstore_lt _ _ _ b2, fun x hx => by rw [Rec.mstore_out _ _ _ _ (by omega)]; exact f2 x (by omega)⟩
  intro i hi
  rw [t3 i hi]
  show (if i = 16 then S2 16 ^^^ 0x8000000000000000 else S2 i) =
    if i < 17 then S i ^^^ laneOf (readMem M0 d 136) i else S i
  have v2 : ∀ k, S2 k = if 4 ≤ k ∧ k < 4 + 4 then S1 k ^^^ le64 M0 (d + 32 + 8 * (k - 4)) else S1 k := by
    intro k; rw [← hS2]
  have v1 : ∀ k, S1 k = if 0 ≤ k ∧ k < 0 + 4 then S k ^^^ le64 M0 (d + 8 * (k - 0)) else S k := by
    intro k; rw [← hS1]
  by_cases h16 : i = 16
  · subst h16
    rw [if_pos rfl, if_pos (by decide), v2 16, if_neg (by decide), v1 16, if_neg (by decide),
      laneOf_mem M0 d 16 (by decide), le64_top M0 (d + 8 * 16) (fun t ht => by
        rw [show d + 8 * 16 + t = d + (128 + t) by omega]; exact h0 _ (by omega) (by omega))
        (by rw [show d + 8 * 16 + 7 = d + 135 by omega]; exact h1)]
  · rw [if_neg h16]
    by_cases h17 : i < 17
    · rw [if_pos h17, laneOf_mem M0 d i h17, v2 i]
      by_cases h8 : i < 8
      · by_cases h4 : i < 4
        · rw [if_neg (by omega), v1 i, if_pos (by omega), Nat.sub_zero]
        · rw [if_pos (by omega), v1 i, if_neg (by omega), show d + 32 + 8 * (i - 4) = d + 8 * i by omega]
      · rw [if_neg (by omega), v1 i, if_neg (by omega), le64_zero M0 (d + 8 * i) (fun t ht => by
          rw [show d + 8 * i + t = d + (8 * i + t) by omega]; exact h0 _ (by omega) (by omega)), Nat.xor_zero]
    · rw [if_neg h17, v2 i, if_neg (by omega), v1 i, if_neg (by omega)]

/-! From the entry of the refill to the sign bytes. -/

theorem zeros_cd (E : Env3) (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (n i : Nat) (hi : i < n) :
    ((List.range n).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD i 0 = 0 := by
  rw [getD_range_map n _ i hi, cdz _ (by omega)]
  rfl

theorem zeros_lt (E : Env3) (n : Nat) : ∀ v ∈ (List.range n).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat, v < 256 := by
  intro v hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
  exact UInt8.toNat_lt _

/-- From the entry of the refill at 22409 to the byte reversal of the word that ends with the eight sign
    bytes. `fp` is the free memory pointer: the state takes 800 bytes there and the padded block of c̃
    the 136 bytes after them. The state holds the sponge after c̃ is absorbed, the first 136 bytes of
    the tape are at slot + 1848 again, and the 2,048 bytes of the polynomial at slot + 2048 are zero. -/
theorem rf_absorb (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (a0 fwv slot sz sigoff fp : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : ∀ x, M x < 256) (hs1 : 96 ≤ slot) (hfp : wordAt M 64 = fp) (hf1 : slot + 4096 ≤ fp) (hf2 : fp < 2^32)
    (hlen : wordAt M slot = 48) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M (slot + 32) 48) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) :
    ∃ M', Run E ⟨22409, a0 :: fwv :: slot :: sz :: sigoff :: hp :: R, M, rds⟩ buf
        ⟨24238, wordAt M' (slot + 1824) :: 0x5ca3 :: 0x7fffffffffffffff8 :: 207 :: 0x579e :: hp :: (slot + 1856) :: fp ::
          (slot + 2016) :: (slot + 1848) :: sz :: fwv :: slot :: sz :: sigoff :: hp :: R, M', 136⟩ out ∧
      StAt M' fp (absorb P (readMem M (slot + 32) 48)) ∧ (∀ i, absorb P (readMem M (slot + 32) 48) i < 2^64) ∧
      (∀ x, M' x < 256) ∧
      (∀ j, j < 136 → M' (slot + 1848 + j) = out.getD j 0) ∧ (∀ j, j < 2048 → M' (slot + 2048 + j) = 0) ∧
      (∀ x, (x < 64 ∨ 96 ≤ x) → (x < slot + 1848 ∨ slot + 1984 ≤ x) → (x < slot + 2016 ∨ slot + 4096 ≤ x) →
        (x < fp ∨ fp + 936 ≤ x) → M' x = M x) := by
  have a2016 : wadd slot 0x7e0 = slot + 2016 := Rec.wadd_small _ _ (by omega)
  have e1 : wordAt (mstore M (slot + 2016) 64) slot = 48 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => Rec.mstore_out _ _ _ _ (Or.inl (by omega)))
  have e2 : wordAt (mstore M (slot + 2016) 64) 64 = fp := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => Rec.mstore_out _ _ _ _ (Or.inl (by omega)))
  -- the state taken at the free pointer and cleared
  generalize hM3 : writeMem (mstore (mstore M (slot + 2016) 64) 64 (fp + 800)) fp
    ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = M3
  have b3 : ∀ x, M3 x < 256 := by
    rw [← hM3]
    exact Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hM)) (zeros_lt E 800)
  have f3 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < slot + 2016 ∨ slot + 2048 ≤ x) → (x < fp ∨ fp + 800 ≤ x) → M3 x = M x := by
    intro x h1 h2 h3
    rw [← hM3, wm_out_map _ _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have z3 : ∀ j, j < 800 → M3 (fp + j) = 0 := by
    intro j hj
    rw [← hM3, wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left, cdz _ (by omega)]
    rfl
  have e3 : wordAt M3 slot = 48 := by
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
  have r0 := pRf0 E impl helper hash fw C a0 fwv slot sz sigoff hp R M rds buf
    (by rw [a2016, e1]; decide)
    (by rw [a2016, e2, Rec.wadd_small fp 800 (by omega), if_neg (by omega), if_neg (by omega)]; decide)
    (by rw [a2016, e2, Rec.wadd_small fp 800 (by omega), hM3, e3]; decide)
  rw [a2016, e2, Rec.wadd_small fp 800 (by omega), hM3, e3, e4] at r0
  simp (disch := omega) only [Rec.wadd_small, Nat.add_zero, Nat.reduceMod] at r0
  have r0' : Run E ⟨22409, a0 :: fwv :: slot :: sz :: sigoff :: hp :: R, M, rds⟩ buf
      ⟨24238, wordAt (padMem M3 (fp + 800) (slot + 32) 48
          ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (fp + 800) ::
        0x5e00 :: 0 :: 48 :: fp :: (fp + 800) :: 0x5bf9 :: (if 48 < 136 then 1 else 0) :: (fp + 800) :: 0x579e :: hp ::
        fp :: (slot + 2016) :: (slot + 32) :: slot :: 48 :: sz :: fwv :: slot :: sz :: sigoff :: hp :: R,
        padMem M3 (fp + 800) (slot + 32) 48 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat),
        rds⟩ buf := r0
  clear r0
  -- the padded block
  obtain ⟨hpad, hbP, hfP⟩ := pad_mem M3 b3 (fp + 800) (slot + 32) 48 _ (by simp) (fun i hi => zeros_cd E cdz 136 i hi)
    (by decide) (Or.inl (by omega))
  generalize hPM : padMem M3 (fp + 800) (slot + 32) 48 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = PM at r0' hpad hbP hfP
  have ect : readMem M3 (slot + 32) 48 = readMem M (slot + 32) 48 :=
    rm_ext _ _ _ _ _ (fun j hj => f3 _ (by omega) (by omega) (by omega))
  rw [ect] at hpad
  generalize hct : readMem M (slot + 32) 48 = ct at hpad hout
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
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
  have r1 := rev_a E impl helper hash fw C (wordAt PM (fp + 800))
    (0 :: 48 :: fp :: (fp + 800) :: 0x5bf9 :: (if 48 < 136 then 1 else 0) :: (fp + 800) :: 0x579e :: hp ::
      fp :: (slot + 2016) :: (slot + 32) :: slot :: 48 :: sz :: fwv :: slot :: sz :: sigoff :: hp :: R) PM rds buf
  have r2 := xor_step0 E impl helper hash fw C (swar (wordAt PM (fp + 800))) 48 fp (fp + 800)
    (0x5bf9 :: (if 48 < 136 then 1 else 0) :: (fp + 800) :: 0x579e :: hp ::
      fp :: (slot + 2016) :: (slot + 32) :: slot :: 48 :: sz :: fwv :: slot :: sz :: sigoff :: hp :: R) PM rds buf
    (by omega) (by omega) (by decide)
  generalize hM1 : xor4 PM fp (swar (wordAt PM (fp + 800))) = M1 at r2 hstB hbB hfB
  have r3 := rev_a E impl helper hash fw C (wordAt M1 (fp + 800 + 32))
    (32 :: 48 :: fp :: (fp + 800) :: 0x5bf9 :: (if 48 < 136 then 1 else 0) :: (fp + 800) :: 0x579e :: hp ::
      fp :: (slot + 2016) :: (slot + 32) :: slot :: 48 :: sz :: fwv :: slot :: sz :: sigoff :: hp :: R) M1 rds buf
  generalize hG1 : swar (wordAt M1 (fp + 800 + 32)) = G1 at r3 hstB hbB hfB
  generalize hMB : shortMem M1 fp G1 = MB at hstB hbB hfB
  generalize hS1 : P (xorBlock (fun _ => 0) (padBlock ct)) = S1
  have hS1l : ∀ i, S1 i < 2^64 := by rw [← hS1]; exact hPl _ hX
  have hread : readMem MB fp 800 = encState (xorBlock (fun _ => 0) (padBlock ct)) := stAt_read _ hbB fp _ hstB
  -- the memory after the permutation, and the bytes of c̃ in it
  generalize hMC : writeMem MB fp (encState S1) = MC
  have hbC : ∀ x, MC x < 256 := by rw [← hMC]; exact Rec.wm_lt _ _ _ hbB (encState_lt _)
  have hfC : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < slot + 2016 ∨ slot + 2048 ≤ x) → (x < fp ∨ fp + 936 ≤ x) → MC x = M x := by
    intro x h1 h2 h3
    rw [← hMC, wm_out _ _ _ _ (by rw [encState_length]; omega), hfB x (by omega), hfP x (by omega)]
    exact f3 x h1 h2 (by omega)
  have ecl : wordAt MC slot = 48 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfC _ (by omega) (by omega) (by omega))
  have ecc : readMem MC (slot + 32) 48 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfC _ (by omega) (by omega) (by omega))
  have r4 := pRf1 E impl helper hash fw C G1 48 fp (fp + 800) (if 48 < 136 then 1 else 0) (fp + 800) 0x579e hp fp
    (slot + 2016) (slot + 32) slot 48 sz fwv slot sz sigoff hp R M1 rds buf (encState S1) out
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
      show E.toEnv.call hp (readMem (writeMem (shortMem M1 fp G1) fp (encState S1)) (slot + 32)
        (wordAt (writeMem (shortMem M1 fp G1) fp (encState S1)) slot)) = _
      rw [hMB, hMC, ecl, ecc]
      exact hout)
    (by rw [hol]; decide)
  rw [ws32, Rec.wadd_small fp 128 (by omega), Rec.wadd_small (fp + 128) 32 (by omega),
    Rec.wadd_small (fp + 128) 64 (by omega), Rec.wadd_small (fp + 128) 96 (by omega),
    Rec.wadd_small fp 512 (by omega), List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _),
    List.take_of_length_le (by rw [hol]; exact Nat.le_refl _), hol,
    show wadd (slot + 2016) (2^256 - 1 - 167) = slot + 1848 from by
      show (slot + 2016 + (2^256 - 1 - 167)) % 2^256 = _; omega,
    show wadd (slot + 2016) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60 = slot + 1856 from by
      show (slot + 2016 + 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60) % 2^256 = _; omega,
    show wadd (slot + 2016) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff40 = slot + 1824 from by
      show (slot + 2016 + 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff40) % 2^256 = _; omega,
    Rec.wadd_small (slot + 2016) 32 (by omega)] at r4
  have r4' : Run E ⟨24064, G1 :: 32 :: 48 :: fp :: (fp + 800) :: 0x5bf9 :: (if 48 < 136 then 1 else 0) :: (fp + 800) ::
        0x579e :: hp :: fp :: (slot + 2016) :: (slot + 32) :: slot :: 48 :: sz :: fwv :: slot :: sz :: sigoff :: hp :: R,
        M1, rds⟩ buf
      ⟨24238, wordAt (writeMem (writeMem MC (slot + 1848) out) (slot + 2016 + 32)
          ((List.range 0x800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (slot + 1824) :: 0x5ca3 ::
        0x7fffffffffffffff8 :: 207 :: 0x579e :: hp :: (slot + 1856) :: fp :: (slot + 2016) :: (slot + 1848) :: sz ::
        fwv :: slot :: sz :: sigoff :: hp :: R,
        writeMem (writeMem MC (slot + 1848) out) (slot + 2016 + 32)
          ((List.range 0x800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), 136⟩ out := by
    rw [← hMC, ← hMB]; exact r4
  clear r4
  refine ⟨_, run_trans r0' (run_trans r1 (run_trans r2 (run_trans r3 r4'))), ?_, ?_, ?_, ?_, ?_, ?_⟩
  · -- the state
    have e : absorb P ct = S1 := by
      rw [← hS1]
      show absorbN P (ct.length / 136) (fun _ => 0) ct = _
      rw [hctl]
      rfl
    rw [e]
    have hStC : StAt MC fp S1 := by
      rw [← hMC]; exact stAt_write _ fp _ (fun i => Nat.lt_of_lt_of_le (hS1l i) (by decide))
    exact stAt_frame MC _ fp S1 hStC (fun x h1 h2 => by
      rw [wm_out_map _ _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)])
  · intro i
    have e : absorb P ct = S1 := by
      rw [← hS1]
      show absorbN P (ct.length / 136) (fun _ => 0) ct = _
      rw [hctl]
      rfl
    rw [e]; exact hS1l i
  · exact Rec.wm_lt _ _ _ (Rec.wm_lt _ _ _ hbC hob) (zeros_lt E 0x800)
  · intro j hj
    rw [wm_out_map _ _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left]
  · intro j hj
    rw [wm_in_map _ _ _ _ _ (by omega) (by omega), cdz _ (by omega)]
    rfl
  · intro x h1 h2 h3 h4
    rw [wm_out_map _ _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)]
    exact hfC x h1 (by omega) h4

/-! The polynomial in memory and one draw. -/

/-- The 256 lanes of the packed polynomial at `base`, eight bytes each, highest first. -/
def PolyAt (M : Nat → Nat) (base : Nat) (e : Packed) : Prop := ∀ k, k < 256 → wordN 8 M (base + 8 * k) = e k

/-- The two lanes at 0 and 8 that a draw copies: 1 and q - 1. -/
def ScrAt (M : Nat → Nat) : Prop := wordN 8 M 0 = 1 ∧ wordN 8 M 8 = 8380416

theorem scr_mstore (M : Nat → Nat) : ScrAt (mstore M 0 0x100000000007fe00000000000000000000000000000000000) := by
  constructor
  · rw [wordN_mstore_in 8 M 0 _ 0 (Nat.le_refl _) (by decide)]
  · rw [wordN_mstore_in 8 M 0 _ 8 (by decide) (by decide)]

/-- The memory after a draw: lane i takes lane j, then lane j takes the lane at 0 or at 8. -/
def stepMem (M : Nat → Nat) (base i j sr : Nat) : Nat → Nat :=
  writeMem (writeMem M (base + 8 * lane i) (readMem M (base + 8 * lane j) 8)) (base + 8 * lane j)
    (readMem (writeMem M (base + 8 * lane i) (readMem M (base + 8 * lane j) 8)) (wand sr 8) 8)

theorem and8 (sr : Nat) : wand sr 8 = if sr / 8 % 2 = 0 then 0 else 8 := by
  show sr &&& 8 = _
  have h1 : sr &&& 8 = (sr &&& 8) % 2^4 :=
    (Nat.mod_eq_of_lt (Nat.lt_of_le_of_lt Nat.and_le_right (by decide))).symm
  have h2 : ∀ r, r < 16 → (r &&& 8 % 2^4) = if r / 8 % 2 = 0 then 0 else 8 := by decide
  rw [h1, Nat.and_mod_two_pow, h2 (sr % 2^4) (Nat.mod_lt _ (by decide)), show sr % 2^4 / 8 % 2 = sr / 8 % 2 by omega]

/-- Eight bytes copied to a lane. -/
theorem lane_copy (M : Nat → Nat) (base : Nat) (e : Packed) (hP : PolyAt M base e) (a src : Nat) (ha : a < 256) :
    PolyAt (writeMem M (base + 8 * a) (readMem M src 8)) base (fun k => if k = a then wordN 8 M src else e k) := by
  intro k hk
  show _ = if k = a then wordN 8 M src else e k
  by_cases h : k = a
  · subst h
    rw [if_pos rfl]
    apply wordN_shift
    intro t ht
    rw [wm_in_rm _ _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left]
  · rw [if_neg h, ← hP k hk]
    apply wordN_congr
    intro t ht
    exact wm_out_rm _ _ _ _ _ _ (by omega)

/-- A draw on the polynomial in memory is the insertion of the base model on packed lanes. -/
theorem poly_step (M : Nat → Nat) (hM : ∀ x, M x < 256) (base : Nat) (e : Packed) (hP : PolyAt M base e)
    (hS : ScrAt M) (hb : 16 ≤ base) (i j sr : Nat) (hi : i < 256) (hj : j < 256) :
    PolyAt (stepMem M base i j sr) base (insertE i j (sr / 8) e) ∧ ScrAt (stepMem M base i j sr) ∧
      (∀ x, stepMem M base i j sr x < 256) ∧
      (∀ x, x < base ∨ base + 2048 ≤ x → stepMem M base i j sr x = M x) := by
  have li := lane_lt i hi
  have lj := lane_lt j hj
  unfold stepMem
  generalize hM1 : writeMem M (base + 8 * lane i) (readMem M (base + 8 * lane j) 8) = M1
  have p1 : PolyAt M1 base (fun k => if k = lane i then e (lane j) else e k) := by
    have := lane_copy M base e hP (lane i) (base + 8 * lane j) li
    rw [hM1, hP (lane j) lj] at this
    exact this
  have f1 : ∀ x, x < base ∨ base + 2048 ≤ x → M1 x = M x := by
    intro x hx
    rw [← hM1]
    exact wm_out_rm _ _ _ _ _ _ (by omega)
  have b1 : ∀ x, M1 x < 256 := by rw [← hM1]; exact Rec.wm_lt _ _ _ hM (Rec.rm_lt _ _ _ hM)
  have s1 : wordN 8 M1 0 = 1 ∧ wordN 8 M1 8 = 8380416 := by
    constructor
    · rw [← hS.1]; exact wordN_congr _ _ _ _ (fun t ht => f1 _ (by omega))
    · rw [← hS.2]; exact wordN_congr _ _ _ _ (fun t ht => f1 _ (by omega))
  have hsrc : wordN 8 M1 (wand sr 8) = if sr / 8 % 2 = 0 then 1 else MLDSA.q - 1 := by
    rw [and8]
    by_cases h : sr / 8 % 2 = 0
    · rw [if_pos h, if_pos h]; exact s1.1
    · rw [if_neg h, if_neg h]; exact s1.2
  have hsl : wand sr 8 + 8 ≤ 16 := by
    rw [and8]
    split <;> omega
  have p2 := lane_copy M1 base _ p1 (lane j) (wand sr 8) lj
  rw [hsrc] at p2
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro k hk
    rw [p2 k hk]
    show (if k = lane j then _ else if k = lane i then e (lane j) else e k) =
      if k = lane j then (if sr / 8 % 2 = 0 then 1 else MLDSA.q - 1) else if k = lane i then e (lane j) else e k
    rfl
  · constructor
    · rw [← s1.1]; exact wordN_congr _ _ _ _ (fun t ht => wm_out_rm _ _ _ _ _ _ (by omega))
    · rw [← s1.2]; exact wordN_congr _ _ _ _ (fun t ht => wm_out_rm _ _ _ _ _ _ (by omega))
  · exact Rec.wm_lt _ _ _ b1 (Rec.rm_lt _ _ _ b1)
  · intro x hx
    rw [wm_out_rm _ _ _ _ _ _ (by omega)]
    exact f1 x hx

/-! The candidates of a block. -/

theorem rm_cons (M : Nat → Nat) (a n : Nat) : readMem M a (n + 1) = M a :: readMem M (a + 1) n := by
  unfold readMem
  rw [List.range_succ_eq_map, List.map_cons, List.map_map]
  congr 1
  apply List.map_congr_left
  intro i _
  show M (a + (i + 1)) = M (a + 1 + i)
  congr 1
  omega

theorem lane_a1 (k poly : Nat) (hk : k < 256) (hp : poly < 2^32) :
    wadd (wadd (wshl 3 (wxor k 3)) poly) 32 = poly + 32 + 8 * lane k := by
  have := lane_lt k hk
  show ((lane k * 2^3 % 2^256 + poly) % 2^256 + 32) % 2^256 = _
  omega

theorem lane_a2 (k poly : Nat) (hk : k < 256) (hp : poly < 2^32) :
    wadd (wadd poly (wshl 3 (wxor k 3))) 32 = poly + 32 + 8 * lane k := by
  have := lane_lt k hk
  show ((poly + lane k * 2^3 % 2^256) % 2^256 + 32) % 2^256 = _
  omega

theorem byte0 (M : Nat → Nat) (hM : ∀ x, M x < 256) (pos : Nat) :
    (if 0 < 32 then wordAt M pos / 256 ^ (31 - 0) % 256 else 0) = M pos := by
  have := Rec.bt_wordAt M pos 0 hM (by decide)
  rw [Nat.add_zero] at this
  exact this

theorem run_refl (E : Env3) (a : St) (buf : List Nat) : Run E a buf a buf := fun m => ⟨m, reach4_refl _ _⟩

/-- The candidates of a block from the cursor `pos` to the end `endR` of the block: the index of the
    draw, the sign register and the polynomial follow the fold `fy` over these bytes. -/
theorem rf_inner (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (endR a3 a4 a6 poly b0 b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (rds : Nat) (buf : List Nat)
    (hp1 : endR ≤ poly + 32) (hp2 : poly < 2^32) :
    ∀ (n pos i sr : Nat) (e : Packed) (M : Nat → Nat), pos + n = endR → i < 256 → (∀ x, M x < 256) →
      PolyAt M (poly + 32) e → ScrAt M →
      ∃ pos' sr' M', Run E ⟨23756, pos :: endR :: i :: a3 :: a4 :: sr :: a6 :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 ::
            b6 :: T, M, rds⟩ buf
          ⟨23756, pos' :: endR :: ((readMem M pos n).foldl fy (i, sr / 8, e)).1 :: a3 :: a4 :: sr' :: a6 :: poly :: b0 ::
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
        have r := pInLast E impl helper hash fw C pos endR i a3 a4 sr a6 poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
          (by rw [if_pos hlt]; decide) (by rw [eb, if_neg (show ¬ i < M pos by omega)]; decide)
          (by rw [Rec.wadd_small i 1 (by omega), if_pos hlast]; decide)
        rw [eb, lane_a1 i poly hi hp2, lane_a2 (M pos) poly hxb hp2, Rec.wadd_small 1 endR (by omega),
          Rec.wadd_small i 1 (by omega), show wshr 1 sr = sr / 2 from rfl, hlast] at r
        rw [hlast, fy_done]
        refine ⟨1 + endR, sr / 2, stepMem M (poly + 32) i (M pos) sr, r, by omega, by omega, ?_, q1, q2, q3, q4⟩
        show sr / 2 / 8 = sr / 8 / 2
        rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul]
      · have r := pInAcc E impl helper hash fw C pos endR i a3 a4 sr a6 poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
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
      have r := pInRej E impl helper hash fw C pos endR i a3 a4 sr a6 poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
        (by rw [if_pos hlt]; decide) (by rw [eb, if_pos (show i < M pos by omega)]; decide)
      rw [Rec.wadd_small 1 pos (by omega), Nat.add_comm 1 pos] at r
      obtain ⟨pos', sr', M', r', g⟩ := ih (pos + 1) i sr e M (by omega) hi hM hP hS
      exact ⟨pos', sr', M', run_trans r r', g⟩

/-! The next block. -/

theorem sub32 (poly : Nat) (h1 : 32 ≤ poly) (h2 : poly < 2^32) : wadd poly (2^256 - 1 - 31) = poly - 32 := by
  show (poly + (2^256 - 1 - 31)) % 2^256 = _
  omega

/-- One word of the block is stored and the four lanes of the next one are packed. -/
theorem sq_next (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (w off off' i a3 a4 sr st poly b0 b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (S : Nat → Nat)
    (hn : wand (2^256 - 1 - 31) (wadd (2^256 - 1 - 0) off) = off') (h0 : off ≠ 0) (ho : off ≤ 104) (ho' : off' ≤ 96)
    (h8 : off' % 8 = 0) (hSt : StAt M st S) (hd : poly ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32) :
    Run E ⟨23831, w :: off :: i :: a3 :: a4 :: sr :: st :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩ buf
      ⟨24238, pack (S (off' / 8)) (S (off' / 8 + 1)) (S (off' / 8 + 2)) (S (off' / 8 + 3)) :: 0x5d17 :: off' :: i ::
        a3 :: a4 :: sr :: st :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, mstore M (poly - 168 + off) w,
        rds⟩ buf := by
  have r := pSqN E impl helper hash fw C w off i a3 a4 sr st poly b0 b1 b2 b3 b4 b5 b6 T M rds buf (by rw [if_neg h0])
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

/-- The five words of a block of output, stored from the last to the first: its 136 bytes. -/
theorem sq_bytes (M : Nat → Nat) (S : Nat → Nat) (hS : ∀ k, S k < 2^64) (a : Nat) (t : Nat) (ht : t < 136) :
    mstore (mstore (mstore (mstore (mstore M (a + 104) (swar (pack (S 13) (S 14) (S 15) (S 16)))) (a + 96)
      (swar (pack (S 12) (S 13) (S 14) (S 15)))) (a + 64) (swar (pack (S 8) (S 9) (S 10) (S 11)))) (a + 32)
      (swar (pack (S 4) (S 5) (S 6) (S 7)))) (a + 0) (swar (pack (S 0) (S 1) (S 2) (S 3))) (a + t) =
      S (t / 8) / 256 ^ (t % 8) % 256 := by
  have key : ∀ o, o % 8 = 0 → o ≤ t → t < o + 32 →
      bt (t - o) (swar (pack (S (o / 8)) (S (o / 8 + 1)) (S (o / 8 + 2)) (S (o / 8 + 3)))) =
        S (t / 8) / 256 ^ (t % 8) % 256 := by
    intro o h8 h1 h2
    have : bt (t - o) (swar (pack (S (o / 8 + 0)) (S (o / 8 + 1)) (S (o / 8 + 2)) (S (o / 8 + 3)))) =
        S (o / 8 + (t - o) / 8) / 256 ^ ((t - o) % 8) % 256 :=
      pack_byte (fun k => S (o / 8 + k)) (fun k => hS _) (t - o) (by omega)
    rw [Nat.add_zero] at this
    rw [this, show o / 8 + (t - o) / 8 = t / 8 by omega, show (t - o) % 8 = t % 8 by omega]
  by_cases h1 : t < 32
  · rw [show a + t = a + 0 + t by omega, Rec.mstore_in _ _ _ _ h1]
    exact key 0 (by decide) (by omega) (by omega)
  · rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
    by_cases h2 : t < 64
    · rw [show a + t = a + 32 + (t - 32) by omega, Rec.mstore_in _ _ _ _ (by omega)]
      exact key 32 (by decide) (by omega) (by omega)
    · rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
      by_cases h3 : t < 96
      · rw [show a + t = a + 64 + (t - 64) by omega, Rec.mstore_in _ _ _ _ (by omega)]
        exact key 64 (by decide) (by omega) (by omega)
      · rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
        by_cases h4 : t < 128
        · rw [show a + t = a + 96 + (t - 96) by omega, Rec.mstore_in _ _ _ _ (by omega)]
          exact key 96 (by decide) (by omega) (by omega)
        · rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega)), show a + t = a + 104 + (t - 104) by omega,
            Rec.mstore_in _ _ _ _ (by omega)]
          exact key 104 (by decide) (by omega) (by omega)

/-- A block is exhausted with draws left: the state is permuted and its first 136 bytes are written
    over the block. The run goes from the head of the loop on the candidates back to it. -/
theorem rf_squeeze (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (pos i a3 sr st poly b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (S : Nat → Nat) (hM : ∀ x, M x < 256) (hSt : StAt M st S) (hS : ∀ k, S k < 2^64)
    (hpos : poly - 32 ≤ pos) (hi : i ≠ 256) (hd : poly + 2080 ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32) :
    ∃ M', Run E ⟨23756, pos :: (poly - 32) :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 ::
          b5 :: b6 :: T, M, rds⟩ buf
        ⟨23756, (poly - 168) :: (poly - 32) :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 ::
          b5 :: b6 :: T, M', 800⟩ (encState (P S)) ∧
      StAt M' st (P S) ∧ (∀ x, M' x < 256) ∧ ScrAt M' ∧ readMem M' (poly - 168) 136 = squeeze (P S) 136 ∧
      (∀ x, 32 ≤ x → (x < poly - 168 ∨ poly - 32 ≤ x) → (x < st ∨ st + 800 ≤ x) → M' x = M x) := by
  generalize hS' : P S = S'
  have hS'l : ∀ k, S' k < 2^64 := by rw [← hS']; exact hPl S hS
  have hread : readMem M st 800 = encState S := stAt_read M hM st S hSt
  have r1 := pInMore E impl helper hash fw C pos (poly - 32) i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M rds buf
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
  have r1' : Run E ⟨23756, pos :: (poly - 32) :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 ::
        b5 :: b6 :: T, M, rds⟩ buf
      ⟨24238, pack (S' 13) (S' 14) (S' 15) (S' 16) :: 0x5d17 :: 104 :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) ::
        b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M1, 800⟩ (encState S') := r1
  clear r1
  -- the five words
  have fr : ∀ (N : Nat → Nat) (o w : Nat), o ≤ 104 → StAt N st S' → StAt (mstore N (poly - 168 + o) w) st S' :=
    fun N o w ho h => stAt_frame N _ st S' h (fun x h1 h2 => Rec.mstore_out _ _ _ _ (Or.inr (by omega)))
  have q1 := sq_next E impl helper hash fw C (swar (pack (S' 13) (S' 14) (S' 15) (S' 16))) 104 96 i a3 hp sr st poly
    (poly - 168) b1 b2 b3 b4 b5 b6 T M1 800 (encState S') S' (by decide) (by decide) (by decide) (by decide) (by decide)
    hSt1 (by omega) hpl hst
  generalize hM2 : mstore M1 (poly - 168 + 104) (swar (pack (S' 13) (S' 14) (S' 15) (S' 16))) = M2 at q1
  have hSt2 : StAt M2 st S' := by rw [← hM2]; exact fr M1 104 _ (by decide) hSt1
  have q2 := sq_next E impl helper hash fw C (swar (pack (S' (96 / 8)) (S' (96 / 8 + 1)) (S' (96 / 8 + 2)) (S' (96 / 8 + 3))))
    96 64 i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M2 800 (encState S') S' (by decide) (by decide) (by decide)
    (by decide) (by decide) hSt2 (by omega) hpl hst
  generalize hM3 : mstore M2 (poly - 168 + 96) (swar (pack (S' (96 / 8)) (S' (96 / 8 + 1)) (S' (96 / 8 + 2))
    (S' (96 / 8 + 3)))) = M3 at q2
  have hSt3 : StAt M3 st S' := by rw [← hM3]; exact fr M2 96 _ (by decide) hSt2
  have q3 := sq_next E impl helper hash fw C (swar (pack (S' (64 / 8)) (S' (64 / 8 + 1)) (S' (64 / 8 + 2)) (S' (64 / 8 + 3))))
    64 32 i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M3 800 (encState S') S' (by decide) (by decide) (by decide)
    (by decide) (by decide) hSt3 (by omega) hpl hst
  generalize hM4 : mstore M3 (poly - 168 + 64) (swar (pack (S' (64 / 8)) (S' (64 / 8 + 1)) (S' (64 / 8 + 2))
    (S' (64 / 8 + 3)))) = M4 at q3
  have hSt4 : StAt M4 st S' := by rw [← hM4]; exact fr M3 64 _ (by decide) hSt3
  have q4 := sq_next E impl helper hash fw C (swar (pack (S' (32 / 8)) (S' (32 / 8 + 1)) (S' (32 / 8 + 2)) (S' (32 / 8 + 3))))
    32 0 i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M4 800 (encState S') S' (by decide) (by decide) (by decide)
    (by decide) (by decide) hSt4 (by omega) hpl hst
  generalize hM5 : mstore M4 (poly - 168 + 32) (swar (pack (S' (32 / 8)) (S' (32 / 8 + 1)) (S' (32 / 8 + 2))
    (S' (32 / 8 + 3)))) = M5 at q4
  have hSt5 : StAt M5 st S' := by rw [← hM5]; exact fr M4 32 _ (by decide) hSt4
  have q5 := pSqZ E impl helper hash fw C (swar (pack (S' (0 / 8)) (S' (0 / 8 + 1)) (S' (0 / 8 + 2)) (S' (0 / 8 + 3)))) 0 i
    a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M5 800 (encState S') (by decide)
  rw [show wadd (wadd poly 0) (2^256 - 1 - 167) = poly - 168 + 0 from by
    show ((poly + 0) % 2^256 + (2^256 - 1 - 167)) % 2^256 = _; omega] at q5
  generalize hM6 : mstore M5 (poly - 168 + 0) (swar (pack (S' (0 / 8)) (S' (0 / 8 + 1)) (S' (0 / 8 + 2))
    (S' (0 / 8 + 3)))) = M6 at q5
  have hSt6 : StAt M6 st S' := by rw [← hM6]; exact fr M5 0 _ (by decide) hSt5
  have q6 := pOuter E impl helper hash fw C (poly - 168) i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M6 800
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
    run_trans r1' (run_trans (rev_e E impl helper hash fw C _ _ _ _ _) (run_trans q1
      (run_trans (rev_e E impl helper hash fw C _ _ _ _ _) (run_trans q2
        (run_trans (rev_e E impl helper hash fw C _ _ _ _ _) (run_trans q3
          (run_trans (rev_e E impl helper hash fw C _ _ _ _ _) (run_trans q4
            (run_trans (rev_e E impl helper hash fw C _ _ _ _ _) (run_trans q5 q6)))))))))),
    stAt_frame M6 _ st S' hSt6 (fun x h1 h2 => Rec.mstore_out _ _ _ _ (Or.inr (by omega))),
    Rec.mstore_lt _ _ _ b6', scr_mstore M6, ?_, ?_⟩
  · apply rm_of_getD _ _ _ _ (squeeze_length _ _)
    intro t ht
    rw [squeeze_getD _ _ _ ht, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), ← hM6, ← hM5, ← hM4, ← hM3, ← hM2]
    exact sq_bytes M1 S' hS'l (poly - 168) t ht
  · intro x h1 h2 h3
    rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega)), f6 x h2]
    exact f1 x h3

/-! All blocks. -/

theorem rf_done (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (pos endR i hp sr st poly b0 b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h1 : endR ≤ pos) (hi : i = 256) :
    Run E ⟨23756, pos :: endR :: i :: 0x579e :: hp :: sr :: st :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M,
        rds⟩ buf ⟨22289, b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩ buf :=
  pInDone E impl helper hash fw C pos endR i hp sr st poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
    (by rw [if_neg (by omega)]) (by rw [if_pos hi]; decide)

theorem poly_frame (M M' : Nat → Nat) (base : Nat) (e : Packed) (h : PolyAt M base e)
    (hf : ∀ x, base ≤ x → x < base + 2048 → M' x = M x) : PolyAt M' base e := by
  intro k hk
  rw [← h k hk]
  exact wordN_congr _ _ _ _ (fun t ht => hf _ (by omega) (by omega))

/-- The draws over the blocks left on the tape: when the fold over the rest of the current block and m
    more blocks reaches the index 256, the host returns to the challenge stage with the polynomial of the
    fold. `st` is the sponge state, `poly` the place of the polynomial (its lanes start 32 bytes
    further), and the block is the 136 bytes that end 32 bytes before it. -/
theorem rf_blocks (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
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
        ∃ M' rds' buf', Run E ⟨23756, pos :: (poly - 32) :: i :: 0x579e :: hp :: sr :: st :: poly :: (poly - 168) :: b1 ::
              b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩ buf
            ⟨22289, b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M', rds'⟩ buf' ∧
          PolyAt M' (poly + 32) ef ∧ (∀ x, M' x < 256) ∧
          (∀ x, 32 ≤ x → (x < poly - 168 ∨ poly + 2080 ≤ x) → (x < st ∨ st + 800 ≤ x) → M' x = M x) := by
  intro m
  induction m with
  | zero =>
    intro pos i sr e S M rds buf h1 h2 hi hM hP hSc hSt hS sf ef hf
    obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_inner E impl helper hash fw C (poly - 32) 0x579e hp st
      poly (poly - 168) b1 b2 b3 b4 b5 b6 T rds buf (by omega) (by omega) (poly - 32 - pos) pos i sr e M (by omega) hi
      hM hP hSc
    rw [show blocks P 0 S = [] from rfl, List.append_nil] at hf
    rw [hf] at r1 g4
    exact ⟨M1, rds, buf, run_trans r1 (rf_done E impl helper hash fw C _ _ _ _ _ _ _ _ _ _ _ _ _ _ T M1 rds buf g1 rfl),
      g4, g6, fun x _ h4 _ => g7 x (by omega)⟩
  | succ m ih =>
    intro pos i sr e S M rds buf h1 h2 hi hM hP hSc hSt hS sf ef hf
    obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_inner E impl helper hash fw C (poly - 32) 0x579e hp st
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
      exact ⟨M1, rds, buf, run_trans r1 (rf_done E impl helper hash fw C _ _ _ _ _ _ _ _ _ _ _ _ _ _ T M1 rds buf g1 rfl),
        g4, g6, fun x _ h4 _ => g7 x (by omega)⟩
    · have hi1 : i1 < 256 := by
        have : i1 ≤ 256 := hle
        omega
      have hSt1 : StAt M1 st S := stAt_frame M M1 st S hSt (fun x a1 a2 => g7 x (Or.inr (by omega)))
      obtain ⟨M2, r2, t1, t2, t3, t4, t5⟩ := rf_squeeze E impl helper hash fw C P hp hperm hPl pos' i1 0x579e sr' st poly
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

/-! The whole refill. -/

/-- The sign register: the low lane of the reversed word, shifted by three bits. -/
theorem sr_val (X : Nat) : wand (wshl 3 X) 0x7fffffffffffffff8 = 8 * (X % 2^64) := by
  rw [wand, wshl, W]
  rw [if_pos (by decide)]
  have e1 : X * 2^3 % 2^256 = (X % 2^253) <<< 3 := by rw [Nat.shiftLeft_eq]; omega
  have e2 : (0x7fffffffffffffff8 : Nat) = (2^64 - 1) <<< 3 := by decide
  rw [e1, e2, ← Nat.shiftLeft_and_distrib, Nat.and_two_pow_sub_one_eq_mod, Nat.shiftLeft_eq]
  omega

theorem le64_sgn (f : Nat → Nat) : le64 f 0 = Rec.sgn8 f := by
  simp only [le64, wordN, List.range_succ, List.range_zero, List.nil_append, List.foldl_append, List.foldl_cons,
    List.foldl_nil, Rec.sgn8, Nat.zero_add, Nat.zero_mul, Nat.reduceSub]
  omega

/-- The refill of the challenge, from its entry in the challenge stage at 22409 to the call of the
    kernel at 22289. `out` is the answer of the helper on c̃; when the sampler of the base model draws
    the challenge c from its candidates followed by m blocks of the sponge of P on c̃, the 256 lanes of
    the polynomial at slot + 2048 hold c, coefficient k in lane k xor 3. -/
theorem rf_run (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (a0 fwv slot sz sigoff fp : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : ∀ x, M x < 256) (hs1 : 96 ≤ slot) (hfp : wordAt M 64 = fp) (hf1 : slot + 4096 ≤ fp) (hf2 : fp < 2^32)
    (hlen : wordAt M slot = 48) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M (slot + 32) 48) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) (m : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l65 (Rec.sgnOf out) (out.drop 8 ++ blocks P m (absorb P (readMem M (slot + 32) 48))) =
      some c) :
    ∃ M' rds' buf', Run E ⟨22409, a0 :: fwv :: slot :: sz :: sigoff :: hp :: R, M, rds⟩ buf
        ⟨22289, sz :: fwv :: slot :: sz :: sigoff :: hp :: R, M', rds'⟩ buf' ∧
      (∀ x, M' x < 256) ∧ PolyAt M' (slot + 2048) (fun k => c (lane k)) ∧
      (∀ x, 96 ≤ x → (x < slot + 1848 ∨ slot + 4096 ≤ x) → (x < fp ∨ fp + 936 ≤ x) → M' x = M x) := by
  obtain ⟨M1, r1, hSt, hSl, hb1, hrate, hzero, hfr1⟩ := rf_absorb E impl helper hash fw C P hp hperm hPl cdz a0 fwv slot
    sz sigoff fp R M rds buf hM hs1 hfp hf1 hf2 hlen out hout hol hob
  generalize hS : absorb P (readMem M (slot + 32) 48) = S at hSt hSl hc
  -- the sign register
  have r2 := rev_d E impl helper hash fw C (wordAt M1 (slot + 1824)) (0x7fffffffffffffff8 :: 207 :: 0x579e :: hp ::
    (slot + 1856) :: fp :: (slot + 2016) :: (slot + 1848) :: sz :: fwv :: slot :: sz :: sigoff :: hp :: R) M1 136 out
  have r3 := pRf2 E impl helper hash fw C (swar (wordAt M1 (slot + 1824))) 207 0x579e hp (slot + 1856) fp (slot + 2016)
    (slot + 1848) sz fwv slot sz sigoff hp R M1 136 out
  have esr : wand (wshl 3 (swar (wordAt M1 (slot + 1824)))) 0x7fffffffffffffff8 = 8 * Rec.sgnOf out := by
    rw [sr_val, ← Nat.and_two_pow_sub_one_eq_mod]
    have := (swar_lanes M1 hb1 (slot + 1824)).2.2.2
    rw [show (2^64 - 1 : Nat) = 0xffffffffffffffff from rfl]
    rw [← wand]
    rw [this]
    show 8 * le64 M1 (slot + 1824 + 24) = 8 * Rec.sgn8 (fun a => out.getD a 0)
    rw [← le64_sgn, le64_congr M1 (fun a => out.getD a 0) (slot + 1824 + 24) 0 (fun t ht => by
      rw [show slot + 1824 + 24 + t = slot + 1848 + t by omega, hrate t (by omega), Nat.zero_add])]
  rw [esr] at r3
  have r4 := pOuter E impl helper hash fw C (slot + 1856) 207 0x579e hp (8 * Rec.sgnOf out) fp (slot + 2016)
    (slot + 1848) sz fwv slot sz sigoff hp R M1 136 out
  rw [sub32 (slot + 2016) (by omega) (by omega)] at r4
  generalize hM2 : mstore M1 0 0x100000000007fe00000000000000000000000000000000000 = M2 at r4
  have f2 : ∀ x, 32 ≤ x → M2 x = M1 x := fun x hx => by rw [← hM2]; exact Rec.mstore_out _ _ _ _ (Or.inr (by omega))
  have b2 : ∀ x, M2 x < 256 := by rw [← hM2]; exact Rec.mstore_lt _ _ _ hb1
  have p2 : PolyAt M2 (slot + 2016 + 32) (fun _ => 0) := by
    intro k hk
    apply (Hint.wordN_zero_iff 8 _ _).mpr
    intro t ht
    rw [f2 _ (by omega), show slot + 2016 + 32 + 8 * k + t = slot + 2048 + (8 * k + t) by omega, hzero _ (by omega)]
  have s2 : ScrAt M2 := by rw [← hM2]; exact scr_mstore M1
  have t2 : StAt M2 fp S := stAt_frame M1 M2 fp S hSt (fun x a1 a2 => f2 x (by omega))
  -- the fold over the tape
  have hT : ∀ v ∈ out.drop 8 ++ blocks P m S, v < 256 := by
    intro v hv
    rcases List.mem_append.mp hv with h | h
    · exact hob v (List.mem_of_mem_drop h)
    · exact blocks_lt P m S v h
  obtain ⟨s', hfold⟩ := sample_fy (Rec.sgnOf out) _ hT c hc
  have erd : readMem M2 (slot + 1856) (slot + 2016 - 32 - (slot + 1856)) = out.drop 8 := by
    rw [show slot + 2016 - 32 - (slot + 1856) = 128 by omega]
    apply rm_of_getD _ _ _ _ (by rw [List.length_drop, hol])
    intro t ht
    rw [f2 _ (by omega), show slot + 1856 + t = slot + 1848 + (8 + t) by omega, hrate _ (by omega), getD_drop']
  obtain ⟨M3, rds3, buf3, r5, u1, u2, u3⟩ := rf_blocks E impl helper hash fw C P hp hperm hPl fp (slot + 2016) sz fwv slot
    sz sigoff hp R (by omega) (by omega) hf2 m (slot + 1856) 207 (8 * Rec.sgnOf out) (fun _ => 0) S M2 136 out
    (by omega) (by omega) (by decide) b2 p2 s2 t2 hSl s' (fun k => c (lane k))
    (by rw [erd, Nat.mul_div_cancel_left _ (by decide : 0 < 8)]; exact hfold)
  rw [show slot + 2016 - 168 = slot + 1848 by omega] at r5
  refine ⟨M3, rds3, buf3, run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 r5))), u2, ?_, ?_⟩
  · rw [show slot + 2048 = slot + 2016 + 32 by omega]
    exact u1
  · intro x a1 a2 a3
    rw [u3 x (by omega) (by omega) (by omega), f2 x (by omega)]
    exact hfr1 x (Or.inr a1) (by omega) (by omega) a3

end MLDSA.KS.Host
