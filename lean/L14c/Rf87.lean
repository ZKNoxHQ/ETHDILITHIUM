/- SPDX-License-Identifier: MIT
   L14c: the refill of the challenge in the host of DFQ87X2 (`_refillBall`), on its bytes: from its entry
   in the challenge stage at 22478 to the call of the kernel at 22358. Port of L5h/Rf44.lean to the host of
   DFQ87X2: the pieces are L14c/H87XRf.lean and L14c/H87XSp.lean (the code is DFQ44X2's at +309), c̃ has
   64 bytes (its padded block has three words: `short_block3`), the draws start at 196 (tau = 60), and the
   offset of the signature sits above the helper address on the stack.

   rf_absorb87: from the entry to the byte reversal of the sign bytes.
   rf_inner87: the candidates of a block, as the fold `fy` of Host/BallN.lean.
   rf_squeeze87: the next block.
   rf_blocks87: all blocks, by induction on the blocks left on the tape.
   rf_run87: the whole refill. -/
import L14c.H87XRf
import MLDSA.KS.Host.RfRun

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)
open MLDSA.KS.Host (PolyAt ScrAt StAt absorb absorbN blocks blocks_lt bt_zero byte0 encState encState_length encState_lt fy fy_acc fy_done fy_le fy_rej getD_drop' getD_range_map lane_a1 lane_a2 le64 le64_congr le64_sgn pack padBlock padMem pad_mem poly_frame poly_step rm_cons rm_getD_lt rm_of_getD run_refl scr_mstore le64_lt le64_top le64_zero laneOf laneOf_mem stAt_xor xor4_out xor4_lt xor4_st sq_bytes squeeze squeeze_getD squeeze_length sr_val stAt_frame stAt_read stAt_write stepMem sub32 swar swar_lanes swar_zero wm_in_map wm_out_map ws0 ws32 xor4 xorBlock xorBlock_lt zeros_cd zeros_lt)

/-- The challenge of ML-DSA-87 on a tape of bytes: the fold over the tape, from the index 196 and the
    zero polynomial, ends at the index 256 with the challenge in packed lanes. -/
theorem sample_fy87 (sg : Nat) (T : List Nat) (hT : ∀ v ∈ T, v < 256) (c : Nat → Nat)
    (h : sampleNoble .l87 sg T = some c) :
    ∃ s', T.foldl MLDSA.KS.Host.fy (196, sg, fun _ => 0) = (256, s', fun k => c (lane k)) := by
  unfold sampleNoble Ball.runN at h
  rw [Rec.map_mod T hT] at h
  cases hn : Ball.noble Level.l87.tau (256 - Level.l87.tau) sg Ball.zero T with
  | none => rw [hn] at h; cases h
  | some r =>
    rw [hn] at h
    have e : c = fun k => Ball.repr (r.2.1 k) := (Option.some.inj h).symm
    have f := MLDSA.KS.Host.noble_fy T 60 196 sg Ball.zero r rfl hn
    refine ⟨r.1, ?_⟩
    rw [e]
    exact f

theorem rev_a87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨24264, w :: 0x5e1a :: S, mem, rds⟩ buf ⟨24090, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact pRevA0 E impl helper hash fw tk C X 0 S mem rds buf (by decide)
  · exact pRevA1 E impl helper hash fw tk C X w S mem rds buf (by rw [if_neg h])


theorem xor_step0_87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E)
    (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 32 ≤ rem) :
    Run E ⟨24090, G :: 0 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨24264, wordAt (xor4 M st G) (ptr + 32) :: 0x5e1a :: 32 :: rem :: st :: ptr :: R, xor4 M st G, rds⟩ buf := by
  have r := pXor0 E impl helper hash fw tk C X G rem st ptr R M rds buf
    (by rw [Rec.wadd_small 0 32 (by decide), if_neg (by omega)])
  simp (disch := omega) only [ws0, Rec.wadd_small, Nat.add_zero, Nat.reduceAdd] at r
  exact r


theorem rev_d87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨24264, w :: 0x5cbd :: S, mem, rds⟩ buf ⟨23741, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact pRevD0 E impl helper hash fw tk C X 0 S mem rds buf (by decide)
  · exact pRevD1 E impl helper hash fw tk C X w S mem rds buf (by rw [if_neg h])


theorem rev_e87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E) (w : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨24264, w :: 0x5d31 :: S, mem, rds⟩ buf ⟨23857, swar w :: S, mem, rds⟩ buf := by
  by_cases h : w = 0
  · subst h
    rw [swar_zero]
    exact pRevE0 E impl helper hash fw tk C X 0 S mem rds buf (by decide)
  · exact pRevE1 E impl helper hash fw tk C X w S mem rds buf (by rw [if_neg h])


/-- The memory after the third word of a short block and the bit of lane 16. -/
def shortMem3 (M : Nat → Nat) (st G : Nat) : Nat → Nat :=
  mstore (xor4 M (st + 256) G) (st + 512) (wxor (wordAt (xor4 M (st + 256) G) (st + 512)) 0x8000000000000000)

/-- A padded block whose input ends before byte 96: the host XORs its first three words and the bit of
    lane 16, which is `xorBlock` of the block (the three-word analogue of `Host.short_block`, for the 64
    bytes of c̃ of ML-DSA-87). -/
theorem short_block3 (M0 : Nat → Nat) (hM : ∀ x, M0 x < 256) (st d : Nat) (S : Nat → Nat) (h : StAt M0 st S)
    (hS : ∀ i, S i < 2^64) (hd : d + 136 ≤ st ∨ st + 800 ≤ d)
    (h0 : ∀ t, 96 ≤ t → t < 135 → M0 (d + t) = 0) (h1 : M0 (d + 135) = 128)
    (M1 M2 M3 : Nat → Nat) (e1 : xor4 M0 st (swar (wordAt M0 d)) = M1)
    (e2 : xor4 M1 (st + 128) (swar (wordAt M1 (d + 32))) = M2)
    (e3 : shortMem3 M2 st (swar (wordAt M2 (d + 64))) = M3) :
    StAt M3 st (xorBlock S (readMem M0 d 136)) ∧ (∀ x, M3 x < 256) ∧ (∀ x, x < st ∨ st + 544 ≤ x → M3 x = M0 x) := by
  have f1 : ∀ x, x < st ∨ st + 128 ≤ x → M1 x = M0 x := fun x hx => by rw [← e1]; exact xor4_out _ _ _ _ hx
  have b1 : ∀ x, M1 x < 256 := by rw [← e1]; exact xor4_lt _ _ _ hM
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
  have w1 : wordAt M1 (d + 32) = wordAt M0 (d + 32) := Rec.wordAt_congr _ _ _ (fun j hj => f1 _ (by omega))
  rw [w1] at e2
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
  have w2 : wordAt M2 (d + 64) = wordAt M0 (d + 64) := Rec.wordAt_congr _ _ _ (fun j hj => f2 _ (by omega))
  rw [w2] at e3
  unfold shortMem3 at e3
  generalize e4 : xor4 M2 (st + 256) (swar (wordAt M0 (d + 64))) = M4 at e3
  have f4 : ∀ x, x < st ∨ st + 384 ≤ x → M4 x = M0 x := fun x hx => by
    rw [← e4, xor4_out _ _ _ _ (by omega)]; exact f2 x (by omega)
  have b4 : ∀ x, M4 x < 256 := by rw [← e4]; exact xor4_lt _ _ _ b2
  have t4 : StAt M4 st (fun i => if 8 ≤ i ∧ i < 8 + 4 then S2 i ^^^ le64 M0 (d + 64 + 8 * (i - 8)) else S2 i) := by
    have := xor4_st M2 st S2 t2 c2 8 (by decide) M0 hM (d + 64)
    rw [show st + 32 * 8 = st + 256 from rfl, e4] at this
    exact this
  generalize hS4 : (fun i => if 8 ≤ i ∧ i < 8 + 4 then S2 i ^^^ le64 M0 (d + 64 + 8 * (i - 8)) else S2 i) = S4 at t4
  have c4 : ∀ i, S4 i < 2^64 := by
    intro i; rw [← hS4]; show (if _ then _ else _) < _
    split
    · exact Nat.xor_lt_two_pow (c2 i) (le64_lt _ _ hM)
    · exact c2 i
  have t5 := stAt_xor M4 st S4 t4 16 0x8000000000000000 (by decide)
    (Nat.lt_of_lt_of_le (Nat.xor_lt_two_pow (c4 16) (by decide)) (by decide))
  rw [show st + 32 * 16 = st + 512 from rfl, e3] at t5
  refine ⟨?_, by rw [← e3]; exact Rec.mstore_lt _ _ _ b4,
    fun x hx => by rw [← e3, Rec.mstore_out _ _ _ _ (by omega)]; exact f4 x (by omega)⟩
  intro i hi
  rw [t5 i hi]
  show (if i = 16 then S4 16 ^^^ 0x8000000000000000 else S4 i) =
    if i < 17 then S i ^^^ laneOf (readMem M0 d 136) i else S i
  have v4 : ∀ k, S4 k = if 8 ≤ k ∧ k < 8 + 4 then S2 k ^^^ le64 M0 (d + 64 + 8 * (k - 8)) else S2 k := by
    intro k; rw [← hS4]
  have v2 : ∀ k, S2 k = if 4 ≤ k ∧ k < 4 + 4 then S1 k ^^^ le64 M0 (d + 32 + 8 * (k - 4)) else S1 k := by
    intro k; rw [← hS2]
  have v1 : ∀ k, S1 k = if 0 ≤ k ∧ k < 0 + 4 then S k ^^^ le64 M0 (d + 8 * (k - 0)) else S k := by
    intro k; rw [← hS1]
  by_cases h16 : i = 16
  · subst h16
    rw [if_pos rfl, if_pos (by decide), v4 16, if_neg (by decide), v2 16, if_neg (by decide), v1 16, if_neg (by decide),
      laneOf_mem M0 d 16 (by decide), le64_top M0 (d + 8 * 16) (fun t ht => by
        rw [show d + 8 * 16 + t = d + (128 + t) by omega]; exact h0 _ (by omega) (by omega))
        (by rw [show d + 8 * 16 + 7 = d + 135 by omega]; exact h1)]
  · rw [if_neg h16]
    by_cases h17 : i < 17
    · rw [if_pos h17, laneOf_mem M0 d i h17, v4 i]
      by_cases h12 : i < 12
      · by_cases h8 : i < 8
        · rw [if_neg (by omega), v2 i]
          by_cases h4 : i < 4
          · rw [if_neg (by omega), v1 i, if_pos (by omega), Nat.sub_zero]
          · rw [if_pos (by omega), v1 i, if_neg (by omega), show d + 32 + 8 * (i - 4) = d + 8 * i by omega]
        · rw [if_pos (by omega), v2 i, if_neg (by omega), v1 i, if_neg (by omega),
            show d + 64 + 8 * (i - 8) = d + 8 * i by omega]
      · rw [if_neg (by omega), v2 i, if_neg (by omega), v1 i, if_neg (by omega), le64_zero M0 (d + 8 * i) (fun t ht => by
          rw [show d + 8 * i + t = d + (8 * i + t) by omega]; exact h0 _ (by omega) (by omega)), Nat.xor_zero]
    · rw [if_neg h17, v4 i, if_neg (by omega), v2 i, if_neg (by omega), v1 i, if_neg (by omega)]

theorem xor_step32_87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk)
    (X : HostCode87X E) (G rem st ptr : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hst : st < 2^64) (hptr : ptr < 2^64) (hrem : 64 ≤ rem) :
    Run E ⟨24090, G :: 32 :: rem :: st :: ptr :: R, M, rds⟩ buf
      ⟨24264, wordAt (xor4 M (st + 128) G) (ptr + 64) :: 0x5e1a :: 64 :: rem :: st :: ptr :: R, xor4 M (st + 128) G,
        rds⟩ buf := by
  have r := pXor32 E impl helper hash fw tk C X G rem st ptr R M rds buf
    (by rw [show wadd 32 32 = 64 by decide, if_neg (by omega)])
  simp (disch := omega) only [ws32, Rec.wadd_small, Nat.reduceAdd] at r
  exact r

/-- From the entry of the refill at 22478 to the byte reversal of the word that ends with the eight sign
    bytes. `fp` is the free memory pointer: the state takes 800 bytes there and the padded block of c̃
    (64 bytes, at slot + 32, its length at slot) the 136 bytes after them. The state holds the sponge after
    c̃ is absorbed, the first 136 bytes of the tape are at slot + 1848 again, and the 2,048 bytes of the
    polynomial at slot + 2048 are zero. -/
theorem rf_absorb87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (a0 fwv slot sz sg fp : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : ∀ x, M x < 256) (hs1 : 96 ≤ slot) (hfp : wordAt M 64 = fp) (hf1 : slot + 4096 ≤ fp) (hf2 : fp < 2^32)
    (hlen : wordAt M slot = 64) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M (slot + 32) 64) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) :
    ∃ M', Run E ⟨22478, a0 :: fwv :: slot :: sz :: sg :: hp :: R, M, rds⟩ buf
        ⟨24264, wordAt M' (slot + 1824) :: 0x5cbd :: 0x7fffffffffffffff8 :: 196 :: 0x57e3 :: hp :: (slot + 1856) :: fp ::
          (slot + 2016) :: (slot + 1848) :: sz :: fwv :: slot :: sz :: sg :: hp :: R, M', 136⟩ out ∧
      StAt M' fp (absorb P (readMem M (slot + 32) 64)) ∧ (∀ i, absorb P (readMem M (slot + 32) 64) i < 2^64) ∧
      (∀ x, M' x < 256) ∧
      (∀ j, j < 136 → M' (slot + 1848 + j) = out.getD j 0) ∧ (∀ j, j < 2048 → M' (slot + 2048 + j) = 0) ∧
      (∀ x, (x < 64 ∨ 96 ≤ x) → (x < slot + 1848 ∨ slot + 1984 ≤ x) → (x < slot + 2016 ∨ slot + 4096 ≤ x) →
        (x < fp ∨ fp + 936 ≤ x) → M' x = M x) := by
  have a2016 : wadd slot 0x7e0 = slot + 2016 := Rec.wadd_small _ _ (by omega)
  have e1 : wordAt (mstore M (slot + 2016) 64) slot = 64 := by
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
  have e3 : wordAt M3 slot = 64 := by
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
  have r0 := pRf0 E impl helper hash fw tk C X a0 fwv slot sz sg hp R M rds buf
    (by rw [a2016, e1]; decide)
    (by rw [a2016, e2, Rec.wadd_small fp 800 (by omega), if_neg (by omega), if_neg (by omega)]; decide)
    (by rw [a2016, e2, Rec.wadd_small fp 800 (by omega), hM3, e3]; decide)
  rw [a2016, e2, Rec.wadd_small fp 800 (by omega), hM3, e3, e4] at r0
  simp (disch := omega) only [Rec.wadd_small, Nat.add_zero, Nat.reduceMod] at r0
  have r0' : Run E ⟨22478, a0 :: fwv :: slot :: sz :: sg :: hp :: R, M, rds⟩ buf
      ⟨24264, wordAt (padMem M3 (fp + 800) (slot + 32) 64
          ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (fp + 800) ::
        0x5e1a :: 0 :: 64 :: fp :: (fp + 800) :: 0x5c13 :: (if 64 < 136 then 1 else 0) :: (fp + 800) :: 0x57e3 :: hp ::
        fp :: (slot + 2016) :: (slot + 32) :: slot :: 64 :: sz :: fwv :: slot :: sz :: sg :: hp :: R,
        padMem M3 (fp + 800) (slot + 32) 64 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat),
        rds⟩ buf := r0
  clear r0
  -- the padded block
  obtain ⟨hpad, hbP, hfP⟩ := pad_mem M3 b3 (fp + 800) (slot + 32) 64 _ (by simp) (fun i hi => zeros_cd E cdz 136 i hi)
    (by decide) (Or.inl (by omega))
  generalize hPM : padMem M3 (fp + 800) (slot + 32) 64 ((List.range 136).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = PM at r0' hpad hbP hfP
  have ect : readMem M3 (slot + 32) 64 = readMem M (slot + 32) 64 :=
    rm_ext _ _ _ _ _ (fun j hj => f3 _ (by omega) (by omega) (by omega))
  rw [ect] at hpad
  generalize hct : readMem M (slot + 32) 64 = ct at hpad hout
  have hctl : ct.length = 64 := by rw [← hct, rm_length]
  have pb : ∀ t, t < 136 → PM (fp + 800 + t) = (padBlock ct).getD t 0 := by
    intro t ht
    rw [← hpad, rm_getD _ _ _ _ ht]
  have h0 : ∀ t, 96 ≤ t → t < 135 → PM (fp + 800 + t) = 0 := by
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
  -- the three words of the block
  have r1 := rev_a87 E impl helper hash fw tk C X (wordAt PM (fp + 800))
    (0 :: 64 :: fp :: (fp + 800) :: 0x5c13 :: (if 64 < 136 then 1 else 0) :: (fp + 800) :: 0x57e3 :: hp ::
      fp :: (slot + 2016) :: (slot + 32) :: slot :: 64 :: sz :: fwv :: slot :: sz :: sg :: hp :: R) PM rds buf
  have r2 := xor_step0_87 E impl helper hash fw tk C X (swar (wordAt PM (fp + 800))) 64 fp (fp + 800)
    (0x5c13 :: (if 64 < 136 then 1 else 0) :: (fp + 800) :: 0x57e3 :: hp ::
      fp :: (slot + 2016) :: (slot + 32) :: slot :: 64 :: sz :: fwv :: slot :: sz :: sg :: hp :: R) PM rds buf
    (by omega) (by omega) (by decide)
  generalize hM1 : xor4 PM fp (swar (wordAt PM (fp + 800))) = M1 at r2
  have r3 := rev_a87 E impl helper hash fw tk C X (wordAt M1 (fp + 800 + 32))
    (32 :: 64 :: fp :: (fp + 800) :: 0x5c13 :: (if 64 < 136 then 1 else 0) :: (fp + 800) :: 0x57e3 :: hp ::
      fp :: (slot + 2016) :: (slot + 32) :: slot :: 64 :: sz :: fwv :: slot :: sz :: sg :: hp :: R) M1 rds buf
  have r3b := xor_step32_87 E impl helper hash fw tk C X (swar (wordAt M1 (fp + 800 + 32))) 64 fp (fp + 800)
    (0x5c13 :: (if 64 < 136 then 1 else 0) :: (fp + 800) :: 0x57e3 :: hp ::
      fp :: (slot + 2016) :: (slot + 32) :: slot :: 64 :: sz :: fwv :: slot :: sz :: sg :: hp :: R) M1 rds buf
    (by omega) (by omega) (by decide)
  generalize hM2 : xor4 M1 (fp + 128) (swar (wordAt M1 (fp + 800 + 32))) = M2 at r3b
  have r3c := rev_a87 E impl helper hash fw tk C X (wordAt M2 (fp + 800 + 64))
    (64 :: 64 :: fp :: (fp + 800) :: 0x5c13 :: (if 64 < 136 then 1 else 0) :: (fp + 800) :: 0x57e3 :: hp ::
      fp :: (slot + 2016) :: (slot + 32) :: slot :: 64 :: sz :: fwv :: slot :: sz :: sg :: hp :: R) M2 rds buf
  generalize hG2 : swar (wordAt M2 (fp + 800 + 64)) = G2 at r3c
  generalize hMB : shortMem3 M2 fp G2 = MB
  obtain ⟨hstB, hbB, hfB⟩ := short_block3 PM hbP fp (fp + 800) (fun _ => 0) hStP (fun _ => Nat.two_pow_pos 64)
    (Or.inr (by omega)) h0 h1 M1 M2 MB hM1 hM2 (by rw [hG2]; exact hMB)
  rw [hpad] at hstB
  have hX : ∀ i, xorBlock (fun _ => 0) (padBlock ct) i < 2^64 := by
    rw [← hpad]
    exact xorBlock_lt _ (fun _ => Nat.two_pow_pos 64) (readMem PM (fp + 800) 136) (rm_getD_lt PM hbP _ 136)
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
  have ecl : wordAt MC slot = 64 := by
    rw [← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfC _ (by omega) (by omega) (by omega))
  have ecc : readMem MC (slot + 32) 64 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfC _ (by omega) (by omega) (by omega))
  have r4 := pRf1 E impl helper hash fw tk C X G2 64 fp (fp + 800) (if 64 < 136 then 1 else 0) (fp + 800) 0x57e3 hp fp
    (slot + 2016) (slot + 32) slot 64 sz fwv slot sz sg hp R M2 rds buf (encState S1) out
    (by decide)
    (by
      rw [show wshl 2 64 = 256 by decide, Rec.wadd_small fp 256 (by omega), Rec.wadd_small (fp + 256) 32 (by omega),
        Rec.wadd_small (fp + 256) 64 (by omega), Rec.wadd_small (fp + 256) 96 (by omega),
        Rec.wadd_small fp 512 (by omega)]
      show E.toEnv.call hp (readMem (shortMem3 M2 fp G2) fp 800) = _
      rw [hMB, hread, ← hS1]
      exact hperm _ hX)
    (by rw [encState_length]; decide) (by decide)
    (by
      rw [show wshl 2 64 = 256 by decide, Rec.wadd_small fp 256 (by omega), Rec.wadd_small (fp + 256) 32 (by omega),
        Rec.wadd_small (fp + 256) 64 (by omega), Rec.wadd_small (fp + 256) 96 (by omega),
        Rec.wadd_small fp 512 (by omega), List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _)]
      show E.toEnv.call hp (readMem (writeMem (shortMem3 M2 fp G2) fp (encState S1)) (slot + 32)
        (wordAt (writeMem (shortMem3 M2 fp G2) fp (encState S1)) slot)) = _
      rw [hMB, hMC, ecl, ecc]
      exact hout)
    (by rw [hol]; decide)
  rw [show wshl 2 64 = 256 by decide, Rec.wadd_small fp 256 (by omega), Rec.wadd_small (fp + 256) 32 (by omega),
    Rec.wadd_small (fp + 256) 64 (by omega), Rec.wadd_small (fp + 256) 96 (by omega),
    Rec.wadd_small fp 512 (by omega), List.take_of_length_le (by rw [encState_length]; exact Nat.le_refl _),
    List.take_of_length_le (by rw [hol]; exact Nat.le_refl _), hol,
    show wadd (slot + 2016) (2^256 - 1 - 167) = slot + 1848 from by
      show (slot + 2016 + (2^256 - 1 - 167)) % 2^256 = _; omega,
    show wadd (slot + 2016) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60 = slot + 1856 from by
      show (slot + 2016 + 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60) % 2^256 = _; omega,
    show wadd (slot + 2016) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff40 = slot + 1824 from by
      show (slot + 2016 + 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff40) % 2^256 = _; omega,
    Rec.wadd_small (slot + 2016) 32 (by omega)] at r4
  have r4' : Run E ⟨24090, G2 :: 64 :: 64 :: fp :: (fp + 800) :: 0x5c13 :: (if 64 < 136 then 1 else 0) :: (fp + 800) ::
        0x57e3 :: hp :: fp :: (slot + 2016) :: (slot + 32) :: slot :: 64 :: sz :: fwv :: slot :: sz :: sg :: hp :: R,
        M2, rds⟩ buf
      ⟨24264, wordAt (writeMem (writeMem MC (slot + 1848) out) (slot + 2016 + 32)
          ((List.range 0x800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (slot + 1824) :: 0x5cbd ::
        0x7fffffffffffffff8 :: 196 :: 0x57e3 :: hp :: (slot + 1856) :: fp :: (slot + 2016) :: (slot + 1848) :: sz ::
        fwv :: slot :: sz :: sg :: hp :: R,
        writeMem (writeMem MC (slot + 1848) out) (slot + 2016 + 32)
          ((List.range 0x800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), 136⟩ out := by
    rw [← hMC, ← hMB]; exact r4
  clear r4
  refine ⟨_, run_trans r0' (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r3b (run_trans r3c r4'))))),
    ?_, ?_, ?_, ?_, ?_, ?_⟩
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


/-- The candidates of a block from the cursor `pos` to the end `endR` of the block: the index of the
    draw, the sign register and the polynomial follow the fold `fy` over these bytes. -/
theorem rf_inner87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E)
    (endR a3 a4 a6 poly b0 b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (rds : Nat) (buf : List Nat)
    (hp1 : endR ≤ poly + 32) (hp2 : poly < 2^32) :
    ∀ (n pos i sr : Nat) (e : Packed) (M : Nat → Nat), pos + n = endR → i < 256 → (∀ x, M x < 256) →
      PolyAt M (poly + 32) e → ScrAt M →
      ∃ pos' sr' M', Run E ⟨23782, pos :: endR :: i :: a3 :: a4 :: sr :: a6 :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 ::
            b6 :: T, M, rds⟩ buf
          ⟨23782, pos' :: endR :: ((readMem M pos n).foldl fy (i, sr / 8, e)).1 :: a3 :: a4 :: sr' :: a6 :: poly :: b0 ::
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
        have r := pInLast E impl helper hash fw tk C X pos endR i a3 a4 sr a6 poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
          (by rw [if_pos hlt]; decide) (by rw [eb, if_neg (show ¬ i < M pos by omega)]; decide)
          (by rw [Rec.wadd_small i 1 (by omega), if_pos hlast]; decide)
        rw [eb, lane_a1 i poly hi hp2, lane_a2 (M pos) poly hxb hp2, Rec.wadd_small 1 endR (by omega),
          Rec.wadd_small i 1 (by omega), show wshr 1 sr = sr / 2 from rfl, hlast] at r
        rw [hlast, fy_done]
        refine ⟨1 + endR, sr / 2, stepMem M (poly + 32) i (M pos) sr, r, by omega, by omega, ?_, q1, q2, q3, q4⟩
        show sr / 2 / 8 = sr / 8 / 2
        rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul]
      · have r := pInAcc E impl helper hash fw tk C X pos endR i a3 a4 sr a6 poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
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
      have r := pInRej E impl helper hash fw tk C X pos endR i a3 a4 sr a6 poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
        (by rw [if_pos hlt]; decide) (by rw [eb, if_pos (show i < M pos by omega)]; decide)
      rw [Rec.wadd_small 1 pos (by omega), Nat.add_comm 1 pos] at r
      obtain ⟨pos', sr', M', r', g⟩ := ih (pos + 1) i sr e M (by omega) hi hM hP hS
      exact ⟨pos', sr', M', run_trans r r', g⟩


/-- One word of the block is stored and the four lanes of the next one are packed. -/
theorem sq_next87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E)
    (w off off' i a3 a4 sr st poly b0 b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat)
    (buf : List Nat) (S : Nat → Nat)
    (hn : wand (2^256 - 1 - 31) (wadd (2^256 - 1 - 0) off) = off') (h0 : off ≠ 0) (ho : off ≤ 104) (ho' : off' ≤ 96)
    (h8 : off' % 8 = 0) (hSt : StAt M st S) (hd : poly ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32) :
    Run E ⟨23857, w :: off :: i :: a3 :: a4 :: sr :: st :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩ buf
      ⟨24264, pack (S (off' / 8)) (S (off' / 8 + 1)) (S (off' / 8 + 2)) (S (off' / 8 + 3)) :: 0x5d31 :: off' :: i ::
        a3 :: a4 :: sr :: st :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, mstore M (poly - 168 + off) w,
        rds⟩ buf := by
  have r := pSqN E impl helper hash fw tk C X w off i a3 a4 sr st poly b0 b1 b2 b3 b4 b5 b6 T M rds buf (by rw [if_neg h0])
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
theorem rf_squeeze87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (pos i a3 sr st poly b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (S : Nat → Nat) (hM : ∀ x, M x < 256) (hSt : StAt M st S) (hS : ∀ k, S k < 2^64)
    (hpos : poly - 32 ≤ pos) (hi : i ≠ 256) (hd : poly + 2080 ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32) :
    ∃ M', Run E ⟨23782, pos :: (poly - 32) :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 ::
          b5 :: b6 :: T, M, rds⟩ buf
        ⟨23782, (poly - 168) :: (poly - 32) :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 ::
          b5 :: b6 :: T, M', 800⟩ (encState (P S)) ∧
      StAt M' st (P S) ∧ (∀ x, M' x < 256) ∧ ScrAt M' ∧ readMem M' (poly - 168) 136 = squeeze (P S) 136 ∧
      (∀ x, 32 ≤ x → (x < poly - 168 ∨ poly - 32 ≤ x) → (x < st ∨ st + 800 ≤ x) → M' x = M x) := by
  generalize hS' : P S = S'
  have hS'l : ∀ k, S' k < 2^64 := by rw [← hS']; exact hPl S hS
  have hread : readMem M st 800 = encState S := stAt_read M hM st S hSt
  have r1 := pInMore E impl helper hash fw tk C X pos (poly - 32) i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M rds buf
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
  have r1' : Run E ⟨23782, pos :: (poly - 32) :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 ::
        b5 :: b6 :: T, M, rds⟩ buf
      ⟨24264, pack (S' 13) (S' 14) (S' 15) (S' 16) :: 0x5d31 :: 104 :: i :: a3 :: hp :: sr :: st :: poly :: (poly - 168) ::
        b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M1, 800⟩ (encState S') := r1
  clear r1
  -- the five words
  have fr : ∀ (N : Nat → Nat) (o w : Nat), o ≤ 104 → StAt N st S' → StAt (mstore N (poly - 168 + o) w) st S' :=
    fun N o w ho h => stAt_frame N _ st S' h (fun x h1 h2 => Rec.mstore_out _ _ _ _ (Or.inr (by omega)))
  have q1 := sq_next87 E impl helper hash fw tk C X (swar (pack (S' 13) (S' 14) (S' 15) (S' 16))) 104 96 i a3 hp sr st poly
    (poly - 168) b1 b2 b3 b4 b5 b6 T M1 800 (encState S') S' (by decide) (by decide) (by decide) (by decide) (by decide)
    hSt1 (by omega) hpl hst
  generalize hM2 : mstore M1 (poly - 168 + 104) (swar (pack (S' 13) (S' 14) (S' 15) (S' 16))) = M2 at q1
  have hSt2 : StAt M2 st S' := by rw [← hM2]; exact fr M1 104 _ (by decide) hSt1
  have q2 := sq_next87 E impl helper hash fw tk C X (swar (pack (S' (96 / 8)) (S' (96 / 8 + 1)) (S' (96 / 8 + 2)) (S' (96 / 8 + 3))))
    96 64 i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M2 800 (encState S') S' (by decide) (by decide) (by decide)
    (by decide) (by decide) hSt2 (by omega) hpl hst
  generalize hM3 : mstore M2 (poly - 168 + 96) (swar (pack (S' (96 / 8)) (S' (96 / 8 + 1)) (S' (96 / 8 + 2))
    (S' (96 / 8 + 3)))) = M3 at q2
  have hSt3 : StAt M3 st S' := by rw [← hM3]; exact fr M2 96 _ (by decide) hSt2
  have q3 := sq_next87 E impl helper hash fw tk C X (swar (pack (S' (64 / 8)) (S' (64 / 8 + 1)) (S' (64 / 8 + 2)) (S' (64 / 8 + 3))))
    64 32 i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M3 800 (encState S') S' (by decide) (by decide) (by decide)
    (by decide) (by decide) hSt3 (by omega) hpl hst
  generalize hM4 : mstore M3 (poly - 168 + 64) (swar (pack (S' (64 / 8)) (S' (64 / 8 + 1)) (S' (64 / 8 + 2))
    (S' (64 / 8 + 3)))) = M4 at q3
  have hSt4 : StAt M4 st S' := by rw [← hM4]; exact fr M3 64 _ (by decide) hSt3
  have q4 := sq_next87 E impl helper hash fw tk C X (swar (pack (S' (32 / 8)) (S' (32 / 8 + 1)) (S' (32 / 8 + 2)) (S' (32 / 8 + 3))))
    32 0 i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M4 800 (encState S') S' (by decide) (by decide) (by decide)
    (by decide) (by decide) hSt4 (by omega) hpl hst
  generalize hM5 : mstore M4 (poly - 168 + 32) (swar (pack (S' (32 / 8)) (S' (32 / 8 + 1)) (S' (32 / 8 + 2))
    (S' (32 / 8 + 3)))) = M5 at q4
  have hSt5 : StAt M5 st S' := by rw [← hM5]; exact fr M4 32 _ (by decide) hSt4
  have q5 := pSqZ E impl helper hash fw tk C X (swar (pack (S' (0 / 8)) (S' (0 / 8 + 1)) (S' (0 / 8 + 2)) (S' (0 / 8 + 3)))) 0 i
    a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M5 800 (encState S') (by decide)
  rw [show wadd (wadd poly 0) (2^256 - 1 - 167) = poly - 168 + 0 from by
    show ((poly + 0) % 2^256 + (2^256 - 1 - 167)) % 2^256 = _; omega] at q5
  generalize hM6 : mstore M5 (poly - 168 + 0) (swar (pack (S' (0 / 8)) (S' (0 / 8 + 1)) (S' (0 / 8 + 2))
    (S' (0 / 8 + 3)))) = M6 at q5
  have hSt6 : StAt M6 st S' := by rw [← hM6]; exact fr M5 0 _ (by decide) hSt5
  have q6 := pOuter E impl helper hash fw tk C X (poly - 168) i a3 hp sr st poly (poly - 168) b1 b2 b3 b4 b5 b6 T M6 800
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
    run_trans r1' (run_trans (rev_e87 E impl helper hash fw tk C X _ _ _ _ _) (run_trans q1
      (run_trans (rev_e87 E impl helper hash fw tk C X _ _ _ _ _) (run_trans q2
        (run_trans (rev_e87 E impl helper hash fw tk C X _ _ _ _ _) (run_trans q3
          (run_trans (rev_e87 E impl helper hash fw tk C X _ _ _ _ _) (run_trans q4
            (run_trans (rev_e87 E impl helper hash fw tk C X _ _ _ _ _) (run_trans q5 q6)))))))))),
    stAt_frame M6 _ st S' hSt6 (fun x h1 h2 => Rec.mstore_out _ _ _ _ (Or.inr (by omega))),
    Rec.mstore_lt _ _ _ b6', scr_mstore M6, ?_, ?_⟩
  · apply rm_of_getD _ _ _ _ (squeeze_length _ _)
    intro t ht
    rw [squeeze_getD _ _ _ ht, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), ← hM6, ← hM5, ← hM4, ← hM3, ← hM2]
    exact sq_bytes M1 S' hS'l (poly - 168) t ht
  · intro x h1 h2 h3
    rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega)), f6 x h2]
    exact f1 x h3


theorem rf_done87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E)
    (pos endR i hp sr st poly b0 b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h1 : endR ≤ pos) (hi : i = 256) :
    Run E ⟨23782, pos :: endR :: i :: 0x57e3 :: hp :: sr :: st :: poly :: b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M,
        rds⟩ buf ⟨22358, b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩ buf :=
  pInDone E impl helper hash fw tk C X pos endR i hp sr st poly b0 b1 b2 b3 b4 b5 b6 T M rds buf
    (by rw [if_neg (by omega)]) (by rw [if_pos hi]; decide)


/-- The draws over the blocks left on the tape: when the fold over the rest of the current block and m
    more blocks reaches the index 256, the host returns to the challenge stage with the polynomial of the
    fold. `st` is the sponge state, `poly` the place of the polynomial (its lanes start 32 bytes
    further), and the block is the 136 bytes that end 32 bytes before it. -/
theorem rf_blocks87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E)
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
        ∃ M' rds' buf', Run E ⟨23782, pos :: (poly - 32) :: i :: 0x57e3 :: hp :: sr :: st :: poly :: (poly - 168) :: b1 ::
              b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩ buf
            ⟨22358, b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M', rds'⟩ buf' ∧
          PolyAt M' (poly + 32) ef ∧ (∀ x, M' x < 256) ∧
          (∀ x, 32 ≤ x → (x < poly - 168 ∨ poly + 2080 ≤ x) → (x < st ∨ st + 800 ≤ x) → M' x = M x) := by
  intro m
  induction m with
  | zero =>
    intro pos i sr e S M rds buf h1 h2 hi hM hP hSc hSt hS sf ef hf
    obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_inner87 E impl helper hash fw tk C X (poly - 32) 0x57e3 hp st
      poly (poly - 168) b1 b2 b3 b4 b5 b6 T rds buf (by omega) (by omega) (poly - 32 - pos) pos i sr e M (by omega) hi
      hM hP hSc
    rw [show blocks P 0 S = [] from rfl, List.append_nil] at hf
    rw [hf] at r1 g4
    exact ⟨M1, rds, buf, run_trans r1 (rf_done87 E impl helper hash fw tk C X _ _ _ _ _ _ _ _ _ _ _ _ _ _ T M1 rds buf g1 rfl),
      g4, g6, fun x _ h4 _ => g7 x (by omega)⟩
  | succ m ih =>
    intro pos i sr e S M rds buf h1 h2 hi hM hP hSc hSt hS sf ef hf
    obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_inner87 E impl helper hash fw tk C X (poly - 32) 0x57e3 hp st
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
      exact ⟨M1, rds, buf, run_trans r1 (rf_done87 E impl helper hash fw tk C X _ _ _ _ _ _ _ _ _ _ _ _ _ _ T M1 rds buf g1 rfl),
        g4, g6, fun x _ h4 _ => g7 x (by omega)⟩
    · have hi1 : i1 < 256 := by
        have : i1 ≤ 256 := hle
        omega
      have hSt1 : StAt M1 st S := stAt_frame M M1 st S hSt (fun x a1 a2 => g7 x (Or.inr (by omega)))
      obtain ⟨M2, r2, t1, t2, t3, t4, t5⟩ := rf_squeeze87 E impl helper hash fw tk C X P hp hperm hPl pos' i1 0x57e3 sr' st poly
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


/-- The refill of the challenge, from its entry in the challenge stage at 22478 to the call of the
    kernel at 22358. `out` is the answer of the helper on c̃; when the sampler of the base model draws
    the challenge c from its candidates followed by m blocks of the sponge of P on c̃, the 256 lanes of
    the polynomial at slot + 2048 hold c, coefficient k in lane k xor 3. -/
theorem rf_run87 (E : Env3) (impl helper hash fw tk : Nat) (C : HostCode87 E impl helper hash fw tk) (X : HostCode87X E)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (a0 fwv slot sz sg fp : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : ∀ x, M x < 256) (hs1 : 96 ≤ slot) (hfp : wordAt M 64 = fp) (hf1 : slot + 4096 ≤ fp) (hf2 : fp < 2^32)
    (hlen : wordAt M slot = 64) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M (slot + 32) 64) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) (m : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l87 (Rec.sgnOf out) (out.drop 8 ++ blocks P m (absorb P (readMem M (slot + 32) 64))) =
      some c) :
    ∃ M' rds' buf', Run E ⟨22478, a0 :: fwv :: slot :: sz :: sg :: hp :: R, M, rds⟩ buf
        ⟨22358, sz :: fwv :: slot :: sz :: sg :: hp :: R, M', rds'⟩ buf' ∧
      (∀ x, M' x < 256) ∧ PolyAt M' (slot + 2048) (fun k => c (lane k)) ∧
      (∀ x, 96 ≤ x → (x < slot + 1848 ∨ slot + 4096 ≤ x) → (x < fp ∨ fp + 936 ≤ x) → M' x = M x) := by
  obtain ⟨M1, r1, hSt, hSl, hb1, hrate, hzero, hfr1⟩ := rf_absorb87 E impl helper hash fw tk C X P hp hperm hPl cdz a0 fwv slot
    sz sg fp R M rds buf hM hs1 hfp hf1 hf2 hlen out hout hol hob
  generalize hS : absorb P (readMem M (slot + 32) 64) = S at hSt hSl hc
  -- the sign register
  have r2 := rev_d87 E impl helper hash fw tk C X (wordAt M1 (slot + 1824)) (0x7fffffffffffffff8 :: 196 :: 0x57e3 :: hp ::
    (slot + 1856) :: fp :: (slot + 2016) :: (slot + 1848) :: sz :: fwv :: slot :: sz :: sg :: hp :: R) M1 136 out
  have r3 := pRf2 E impl helper hash fw tk C X (swar (wordAt M1 (slot + 1824))) 196 0x57e3 hp (slot + 1856) fp (slot + 2016)
    (slot + 1848) sz fwv slot sz sg hp R M1 136 out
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
  have r4 := pOuter E impl helper hash fw tk C X (slot + 1856) 196 0x57e3 hp (8 * Rec.sgnOf out) fp (slot + 2016)
    (slot + 1848) sz fwv slot sz sg hp R M1 136 out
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
  obtain ⟨s', hfold⟩ := sample_fy87 (Rec.sgnOf out) _ hT c hc
  have erd : readMem M2 (slot + 1856) (slot + 2016 - 32 - (slot + 1856)) = out.drop 8 := by
    rw [show slot + 2016 - 32 - (slot + 1856) = 128 by omega]
    apply rm_of_getD _ _ _ _ (by rw [List.length_drop, hol])
    intro t ht
    rw [f2 _ (by omega), show slot + 1856 + t = slot + 1848 + (8 + t) by omega, hrate _ (by omega), getD_drop']
  obtain ⟨M3, rds3, buf3, r5, u1, u2, u3⟩ := rf_blocks87 E impl helper hash fw tk C X P hp hperm hPl fp (slot + 2016) sz fwv slot
    sz sg hp R (by omega) (by omega) hf2 m (slot + 1856) 196 (8 * Rec.sgnOf out) (fun _ => 0) S M2 136 out
    (by omega) (by omega) (by decide) b2 p2 s2 t2 hSl s' (fun k => c (lane k))
    (by rw [erd, Nat.mul_div_cancel_left _ (by decide : 0 < 8)]; exact hfold)
  rw [show slot + 2016 - 168 = slot + 1848 by omega] at r5
  refine ⟨M3, rds3, buf3, run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 r5))), u2, ?_, ?_⟩
  · rw [show slot + 2048 = slot + 2016 + 32 by omega]
    exact u1
  · intro x a1 a2 a3
    rw [u3 x (by omega) (by omega) (by omega), f2 x (by omega)]
    exact hfr1 x (Or.inr a1) (by omega) (by omega) a3


end MLDSA.KS.H87
