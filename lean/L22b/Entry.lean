/- SPDX-License-Identifier: MIT
   L22b: `sampleInBallKeccakPacked(signature[0:32], 39)` in `verifyInternal`, from pc 2790 (the inlined entry, after
   the copy of c̃ into a `bytes memory` and the `tau <= 64` check) to pc 3984 (the call of
   `dilithiumCore2DotPacked`): the challenge array allocated at the free pointer F (zeroed by CALLDATACOPY from
   CALLDATASIZE), state = keccak256(c̃) (KECCAK256 2806) kept at 0, block 0 (KECCAK256 2816), the sign word from
   its first 8 bytes (little-endian), the main loop (L22b/Loop.lean, refills at 3199), then the call.
   `sample_run`: when SampleIn on the Keccak stream of c̃ cut after nH blocks (`sampleNoble`) gives c, the run
   reaches pc 3984 with c packed at F, the free pointer F + 0x820, memory below F unchanged from 96 on. -/
import L22b.Loop
import L21c.Accept
set_option autoImplicit false

namespace L22b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f

/-! ## The sign word -/

/-- The sign word after b bytes of the pool (little-endian). -/
def sigAcc (pool : Nat) : Nat → Nat
  | 0 => 0
  | b + 1 => sigAcc pool b + byteAt pool b * 256 ^ b

theorem sigAcc_lt (pool : Nat) : ∀ b, sigAcc pool b < 256 ^ b
  | 0 => by simp [sigAcc]
  | b + 1 => by
    have h1 := sigAcc_lt pool b
    have h2 := byteAt_lt pool b
    rw [sigAcc, Nat.pow_succ]
    have : byteAt pool b * 256 ^ b ≤ 255 * 256 ^ b := Nat.mul_le_mul_right _ (by omega)
    omega

theorem sign_step (pool b : Nat) (hb : b < 8) :
    wor (wshl (wshl 3 b) (byteAt pool b)) (sigAcc pool b) = sigAcc pool (b + 1) := by
  have hl := sigAcc_lt pool b
  have hx := byteAt_lt pool b
  have e3 : wshl 3 b = 8 * b := by
    unfold wshl W; rw [if_pos (by decide), Nat.mod_eq_of_lt (by omega)]; omega
  have hp : (256 : Nat) ^ b = 2 ^ (8 * b) := by rw [Nat.pow_mul]
  have hb8 : 2 ^ (8 * b) ≤ 2 ^ 56 := Nat.pow_le_pow_right (by decide) (by omega)
  have e : wshl (8 * b) (byteAt pool b) = byteAt pool b * 2 ^ (8 * b) := by
    unfold wshl W; rw [if_pos (by omega), Nat.mod_eq_of_lt]
    have : byteAt pool b * 2 ^ (8 * b) ≤ 255 * 2 ^ 56 := Nat.mul_le_mul (by omega) hb8
    omega
  rw [e3, e, sigAcc, wor, ← Nat.shiftLeft_eq, ← Nat.shiftLeft_add_eq_or_of_lt (by rw [← hp]; exact hl),
    Nat.shiftLeft_eq, hp]
  omega

/-- The sign loop (pc 2823), from b bytes to 8. -/
theorem signs_run (X : Env6) (C : ECode X.E) (pool zp cp hm mP : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : ∀ k b, b + k = 8 →
    Run6 X ⟨2823, b :: pool :: sigAcc pool b :: 1 :: zp :: cp :: hm :: mP :: S, mem, rds⟩ buf
      ⟨2841, sigAcc pool 8 :: pool :: 8 :: 217 :: 1 :: zp :: cp :: hm :: mP :: S, mem, rds⟩ buf
  | 0, b, h => by
    subst h
    exact run6_of_run X (sgExit X.E C 8 pool _ zp cp hm mP S mem rds buf (by decide))
  | k + 1, b, h => by
    have r1 := run6_of_run X (sgBody X.E C b pool (sigAcc pool b) zp cp hm mP S mem rds buf
      (by rw [if_pos (by omega)]; decide))
    rw [show (if b < 32 then pool / 256 ^ (31 - b) % 256 else 0) = byteAt pool b from rfl, sign_step pool b (by omega),
      wadd_lt _ _ (by omega)] at r1
    exact run6_trans r1 (signs_run X C pool zp cp hm mP S mem rds buf k (b + 1) (by omega))

theorem little_take_succ (L : Bytes) : ∀ (b : Nat) (hb : b < L.length),
    little (L.take (b + 1)) = little (L.take b) + (L[b]).toNat * 256 ^ b := by
  induction L with
  | nil => intro b hb; simp at hb
  | cons a L ih =>
    intro b hb
    cases b with
    | zero => simp [little]
    | succ b =>
      simp only [List.take_succ_cons, little, List.getElem_cons_succ]
      have hb' : b < L.length := by simp at hb; omega
      rw [ih b hb', Nat.pow_succ, ← Nat.mul_assoc]
      generalize little (List.take b L) = A
      generalize L[b].toNat * 256 ^ b = B
      omega

theorem little_tape (kec : List Nat → Nat) (st T : Bytes) (hT : TapeOK kec st T) (h8 : 8 ≤ T.length) :
    ∀ b, b ≤ 8 → little (T.take b) = sigAcc (poolW kec st 0) b
  | 0, _ => by simp [little, sigAcc]
  | b + 1, hb => by
    rw [little_take_succ T b (by omega), little_tape kec st T hT h8 b (by omega), sigAcc]
    have h1 := hT b (by omega)
    rw [List.getElem?_eq_getElem (by omega), show b / 32 = 0 by omega, show b % 32 = b by omega] at h1
    rw [Option.some.inj h1, toNat_ofNat_byte _ (byteAt_lt _ _)]

/-! ## The challenge array -/

theorem cw_zero (mem : Nat → Nat) (cp : Nat) (h : ∀ x, cp + 32 ≤ x → x < cp + 2080 → mem x = 0) :
    CW mem cp (fun k => Ball.repr (Ball.zero k)) := by
  intro w hw
  rw [wordAt_eq, show cword (fun k => Ball.repr (Ball.zero k)) w = 0 from rfl]
  have : ∀ k, k ≤ 32 → wordN k mem (cp + 32 + 32 * w) = 0 := by
    intro k hk
    induction k with
    | zero => rfl
    | succ k ih => rw [wordN_succ, ih (by omega), h _ (by omega) (by omega)]
  exact this 32 (by omega)

theorem lane_cword (f : Nat → Nat) (hf : Lt64 f) (k : Nat) : L21c.lane (cword f (k / 4)) (k % 4) = f k := by
  have := lane_get (f (4*(k/4))) (f (4*(k/4)+1)) (f (4*(k/4)+2)) (f (4*(k/4)+3)) (k % 4) (by omega) (hf _) (hf _)
    (hf _) (hf _)
  rw [sel4_cword] at this
  rw [← this]
  unfold L21c.lane cword wand wshr
  rw [if_pos (by omega), show (0xffffffffffffffff : Nat) = 2^64 - 1 by decide, Nat.and_two_pow_sub_one_eq_mod]

theorem packed_of_cw (mem : Nat → Nat) (cp : Nat) (f : Nat → Nat) (hf : Lt64 f) (hl : wordAt mem cp = 64)
    (hc : CW mem cp f) : L21c.Packed mem cp f :=
  ⟨hl, fun k hk => by rw [hc (k / 4) (by omega), lane_cword f hf k]⟩

/-- `sampleNoble` as Noble's `noble` on the stream's bytes after the 8 sign bytes. -/
theorem sampleNoble_eq (T : Bytes) (c : Poly)
    (h : sampleNoble .l44 (signs T) (draws T) = some c) :
    ∃ r, Ball.noble 39 217 (signs T) Ball.zero ((T.drop 8).map UInt8.toNat) = some r ∧
      c = fun k => Ball.repr (r.2.1 k) := by
  unfold sampleNoble Ball.runN draws at h
  have e : ((T.drop 8).map UInt8.toNat).map (· % 256) = (T.drop 8).map UInt8.toNat := by
    rw [List.map_map]; apply List.map_congr_left; intro b _
    simp only [Function.comp]; exact Nat.mod_eq_of_lt (UInt8.toNat_lt _)
  rw [e] at h
  cases hn : Ball.noble 39 217 (signs T) Ball.zero ((T.drop 8).map UInt8.toNat) with
  | none =>
    have : Level.tau .l44 = 39 := rfl
    rw [this, show 256 - 39 = 217 from rfl, hn] at h; cases h
  | some r =>
    have : Level.tau .l44 = 39 := rfl
    rw [this, show 256 - 39 = 217 from rfl, hn] at h
    exact ⟨r, rfl, (Option.some.inj h).symm⟩

end L22b

namespace L22b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f

/-! ## The allocation of the challenge array (`sbA`) -/

theorem sbA_eq (E : Env3) (mem : Nat → Nat) (F : Nat) (hfp : wordAt mem 64 = F) (hF : F + 0x820 < 2^64) :
    sbA_mem E mem = writeMem (mstore (mstore mem 64 (F + 0x820)) F 64) (F + 32)
      ((List.range 0x800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) := by
  unfold sbA_mem; rw [hfp, wadd_lt _ _ (by omega), wadd_lt _ _ (by omega)]

theorem sbA_out (E : Env3) (mem : Nat → Nat) (F : Nat) (hfp : wordAt mem 64 = F) (hF : F + 0x820 < 2^64)
    (y : Nat) (h1 : 96 ≤ y) (h2 : y < F) : sbA_mem E mem y = mem y := by
  rw [sbA_eq E mem F hfp hF, writeMem_out _ _ _ _ (by omega)]
  unfold mstore; rw [if_neg (by omega), if_neg (by omega)]

theorem sbA_hi (E : Env3) (mem : Nat → Nat) (F : Nat) (hfp : wordAt mem 64 = F) (hF : F + 0x820 < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (y : Nat) (h1 : F + 32 ≤ y) (h2 : y < F + 2080) :
    sbA_mem E mem y = 0 := by
  rw [sbA_eq E mem F hfp hF]
  unfold writeMem
  rw [if_pos (by simp; omega), List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
  simp [cdz _ (Nat.le_add_right _ _)]

theorem sbA_F (E : Env3) (mem : Nat → Nat) (F : Nat) (hfp : wordAt mem 64 = F) (hF : F + 0x820 < 2^64)
    (h96 : 96 ≤ F) : wordAt (sbA_mem E mem) F = 64 := by
  rw [wordAt_out (mstore (mstore mem 64 (F + 0x820)) F 64) (sbA_mem E mem) F
    (fun y _ h2 => by rw [sbA_eq E mem F hfp hF, writeMem_out _ _ _ _ (by omega)]), rd_same]

theorem sbA_64 (E : Env3) (mem : Nat → Nat) (F : Nat) (hfp : wordAt mem 64 = F) (hF : F + 0x820 < 2^64)
    (h96 : 96 ≤ F) : wordAt (sbA_mem E mem) 64 = F + 0x820 := by
  rw [wordAt_out (mstore mem 64 (F + 0x820)) (sbA_mem E mem) 64
    (fun y _ h2 => by
      rw [sbA_eq E mem F hfp hF, writeMem_out _ _ _ _ (by omega)]; unfold mstore; rw [if_neg (by omega)]), rd_same,
    Nat.mod_eq_of_lt (by omega)]

theorem run6_eq {X : Env6} {a b c : St} {ba bb : List Nat} (h : Run6 X a ba b bb) (e : b = c) : Run6 X a ba c bb :=
  e ▸ h

/-- The prefix of `sampleInBallKeccakPacked` (pc 2790 → the main loop head 2841): the challenge array allocated
    and zeroed at F, the state keccak256(c̃) at 0, block 0 in the pool, the sign word = the first 8 bytes of the
    stream (little-endian), 8 bytes consumed, i = 217, counter 1. -/
theorem sample_pre (X : Env6) (C : ECode X.E) (cdz : ∀ i, X.E.cdsize ≤ i → X.E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F zp ctp hm mP pk so sel : Nat) (ct : Bytes)
    (nH : Nat) (hnH : 1 ≤ nH)
    (hfp : wordAt mem 64 = F) (hctl : wordAt mem ctp = 32) (hctb : readMem mem (ctp + 32) 32 = ct.map UInt8.toNat)
    (hct : 96 ≤ ctp) (hctF : ctp + 64 ≤ F) (hF : F + 0x820 < 2^64) :
    ∃ M2, Run6 X ⟨2790, zp :: ctp :: hm :: mP :: pk :: 2420 :: so :: 1697 :: 486 :: 504 :: sel :: S, mem, rds⟩ buf
        ⟨2841, signs (stream X.keccak nH ct) :: poolW X.keccak (state X.keccak ct) 0 :: 8 :: 217 :: 1 :: zp :: F ::
          hm :: mP :: pk :: 2420 :: so :: 1697 :: 486 :: 504 :: sel :: S, M2, rds⟩ buf ∧
      CW M2 F (fun k => Ball.repr (Ball.zero k)) ∧
      Pool X.keccak (state X.keccak ct) M2 (poolW X.keccak (state X.keccak ct) 0) 8 1 1 ∧
      wordAt M2 F = 64 ∧ wordAt M2 64 = F + 0x820 ∧ (∀ y, 96 ≤ y → y < F → M2 y = mem y) ∧
      TapeOK X.keccak (state X.keccak ct) (stream X.keccak nH ct) := by
  generalize hT : stream X.keccak nH ct = T
  have hTl : T.length = 32 * nH := by rw [← hT, stream_length]
  have h8 : 8 ≤ T.length := by omega
  have hTO : TapeOK X.keccak (wordBytes (X.keccak (ct.map UInt8.toNat))) T := by
    intro g hg
    rw [← hT]; rw [← hT] at hg
    exact stream_get X.keccak ct nH g (by rw [stream_length] at hg; exact hg)
  -- pc 2790 → 2806: the allocation
  have r1 := run6_of_run X (sbA X.E C zp ctp hm mP pk so sel S mem rds buf
    (by rw [hfp, wadd_lt _ _ (by omega), if_neg (by omega), if_neg (by omega)]; rfl))
  change Run6 X _ buf ⟨2806, (wadd ctp 32) :: wordAt (sbA_mem X.E mem) ctp :: zp :: wordAt mem 64 :: hm :: mP :: pk ::
    2420 :: so :: 1697 :: 486 :: 504 :: sel :: S, sbA_mem X.E mem, rds⟩ buf at r1
  have hA := sbA_out X.E mem F hfp hF
  rw [wordAt_out _ _ ctp (fun y h1 h2 => hA y (by omega) (by omega)), hctl, hfp, wadd_lt _ _ (by omega)] at r1
  -- KECCAK256 2806: the state
  have r2 := run6_keccak X 2806 2807 rfl (ctp + 32) 32 (zp :: F :: hm :: mP :: pk :: 2420 :: so :: 1697 :: 486 :: 504 ::
    sel :: S) (sbA_mem X.E mem) rds buf (C.byte 2806 32 (by decide +kernel))
  rw [readMem_out _ _ _ _ (fun y h1 h2 => hA y (by omega) (by omega)), hctb] at r2
  -- 2807 → 2816, KECCAK256 2816: block 0
  have r3 := run6_of_run X (sbB X.E C (X.keccak (ct.map UInt8.toNat)) zp F hm mP pk so sel S (sbA_mem X.E mem) rds buf)
  generalize hM2 : sbB_mem X.E (sbA_mem X.E mem) (X.keccak (ct.map UInt8.toNat)) = M2 at r3
  have hM2e : M2 = mstore (mstore (sbA_mem X.E mem) 0 (X.keccak (ct.map UInt8.toNat))) 32 0 := hM2.symm
  have r4 := run6_keccak X 2816 2817 rfl 0 40 (zp :: F :: hm :: mP :: pk :: 2420 :: so :: 1697 :: 486 :: 504 :: sel :: S)
    M2 rds buf (C.byte 2816 32 (by decide +kernel))
  rw [hM2e, readMem_block0] at r4
  rw [← hM2e] at r4
  have r5 := run6_of_run X (sbC X.E C (X.keccak ((wordBytes (X.keccak (ct.map UInt8.toNat)) ++ be64 0).map UInt8.toNat))
    zp F hm mP pk so sel S M2 rds buf)
  -- the sign loop
  have r6 := signs_run X C (poolW X.keccak (wordBytes (X.keccak (ct.map UInt8.toNat))) 0) zp F hm mP
    (pk :: 2420 :: so :: 1697 :: 486 :: 504 :: sel :: S) M2 rds buf 8 0 rfl
  rw [← little_tape X.keccak _ T hTO h8 8 (Nat.le_refl _)] at r6
  have hM2hi : ∀ y, 64 ≤ y → M2 y = sbA_mem X.E mem y := by
    intro y hy; rw [hM2e]; unfold mstore; rw [if_neg (by omega), if_neg (by omega)]
  refine ⟨M2, run6_trans r1 (run6_trans r2 (run6_trans r3 (run6_trans r4 (run6_trans r5 r6)))), ?_, ?_, ?_, ?_, ?_,
    hTO⟩
  · exact cw_zero M2 F (fun y h1 h2 => by rw [hM2hi y (by omega)]; exact sbA_hi X.E mem F hfp hF cdz y h1 h2)
  · exact ⟨by omega, by omega, rfl, rfl, by
      rw [hM2e, readMem_out (mstore (sbA_mem X.E mem) 0 (X.keccak (ct.map UInt8.toNat))) _ 0 32
        (fun y _ h2 => by unfold mstore; rw [if_neg (by omega)]), readMem_mstore0]; rfl⟩
  · rw [wordAt_out (sbA_mem X.E mem) M2 F (fun y h1 _ => hM2hi y (by omega))]
    exact sbA_F X.E mem F hfp hF (by omega)
  · rw [wordAt_out (sbA_mem X.E mem) M2 64 (fun y h1 _ => hM2hi y (by omega))]
    exact sbA_64 X.E mem F hfp hF (by omega)
  · intro y h1 h2
    rw [hM2hi y (by omega)]
    exact hA y h1 h2

/-- **`sampleInBallKeccakPacked` from the bytecode** (pc 2790 → pc 3984): with c̃ = `ct` as a 32-byte
    `bytes memory` at ctp and the free pointer F above it, when SampleIn on the Keccak stream of `ct` cut after
    nH blocks gives c, the run reaches the call of `dilithiumCore2DotPacked(pk, z, F, hm)` with c packed at F,
    the free pointer F + 0x820, and the memory unchanged on [96, F). The calldata reads as 0 from CALLDATASIZE on
    (`cdz`, the EVM's calldata semantics: the challenge array is zeroed by CALLDATACOPY from CALLDATASIZE). -/
theorem sample_run (X : Env6) (C : ECode X.E) (cdz : ∀ i, X.E.cdsize ≤ i → X.E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F zp ctp hm mP pk so sel : Nat) (ct : Bytes)
    (nH : Nat) (c : Poly)
    (hfp : wordAt mem 64 = F) (hctl : wordAt mem ctp = 32) (hctb : readMem mem (ctp + 32) 32 = ct.map UInt8.toNat)
    (hct : 96 ≤ ctp) (hctF : ctp + 64 ≤ F) (hF : F + 0x820 < 2^64)
    (hs : sampleNoble .l44 (signs (stream X.keccak nH ct)) (draws (stream X.keccak nH ct)) = some c) :
    ∃ mem', Run6 X ⟨2790, zp :: ctp :: hm :: mP :: pk :: 2420 :: so :: 1697 :: 486 :: 504 :: sel :: S, mem, rds⟩ buf
        ⟨3984, L21c.core2Stack pk zp F hm mP so sel S, mem', rds⟩ buf ∧
      L21c.Packed mem' F c ∧ wordAt mem' 64 = F + 0x820 ∧ ∀ y, 96 ≤ y → y < F → mem' y = mem y := by
  obtain ⟨r, hr, hc⟩ := sampleNoble_eq _ c hs
  have hnH : 1 ≤ nH := by
    rcases Nat.eq_zero_or_pos nH with h0 | h0
    · subst h0; simp [stream, Ball.noble] at hr
    · exact h0
  obtain ⟨M2, r6, hcw0, hP0, hF2, h642, hfr2, hTO⟩ :=
    sample_pre X C cdz S mem rds buf F zp ctp hm mP pk so sel ct nH hnH hfp hctl hctb hct hctF hF
  obtain ⟨mem7, pool7, pos7, ctr7, r7, c7, f7⟩ := loop X C _ _ hTO zp F hm
    (mP :: pk :: 2420 :: so :: 1697 :: 486 :: 504 :: sel :: S) rds buf (by omega) (by omega)
    (((stream X.keccak nH ct).drop 8).map UInt8.toNat) 39 217 _ Ball.zero M2 _ 8 1 1 r hr rfl (fun _ _ => rfl) hcw0
    hP0 rfl
  have r8 := run6_of_run X (mlExit X.E C r.1 pool7 pos7 256 ctr7 zp F hm mP pk so sel S mem7 rds buf (by decide))
  refine ⟨mem7, run6_trans r6 (run6_trans r7 r8), ?_, ?_, ?_⟩
  · rw [hc]
    refine packed_of_cw mem7 F _ (lt64_repr _) ?_ c7
    rw [wordAt_out M2 _ F (fun y h1 h2 => f7 y (by omega) (by omega))]
    exact hF2
  · rw [wordAt_out M2 _ 64 (fun y h1 h2 => f7 y (by omega) (by omega))]
    exact h642
  · intro y h1 h2
    rw [f7 y (by omega) (by omega)]
    exact hfr2 y h1 h2

/-- `sampleNoble = none` as Noble's `noble` on the stream's bytes after the 8 sign bytes. -/
theorem sampleNoble_none (T : Bytes) (h : sampleNoble .l44 (signs T) (draws T) = none) :
    Ball.noble 39 217 (signs T) Ball.zero ((T.drop 8).map UInt8.toNat) = none := by
  unfold sampleNoble Ball.runN draws at h
  have e : ((T.drop 8).map UInt8.toNat).map (· % 256) = (T.drop 8).map UInt8.toNat := by
    rw [List.map_map]; apply List.map_congr_left; intro b _
    simp only [Function.comp]; exact Nat.mod_eq_of_lt (UInt8.toNat_lt _)
  rw [e] at h
  have : Level.tau .l44 = 39 := rfl
  rw [this, show 256 - 39 = 217 from rfl] at h
  cases hn : Ball.noble 39 217 (signs T) Ball.zero ((T.drop 8).map UInt8.toNat) with
  | none => rfl
  | some r => rw [hn] at h; cases h

/-- **The non-accepting case** (the PRNG cut too short): when SampleIn on the Keccak stream of c̃ cut after
    nH ≥ 1 blocks does not end (`sampleNoble = none`), the run from pc 2790 reaches the refill's KECCAK256 (pc 3199)
    asking for block nH (the counter word nH at 32, the state at 0), the first block past the cut, with draws
    still to make (i < 256): the bytecode never answers from the first nH blocks alone. -/
theorem sample_short (X : Env6) (C : ECode X.E) (cdz : ∀ i, X.E.cdsize ≤ i → X.E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F zp ctp hm mP pk so sel : Nat) (ct : Bytes)
    (nH : Nat) (hnH : 1 ≤ nH)
    (hfp : wordAt mem 64 = F) (hctl : wordAt mem ctp = 32) (hctb : readMem mem (ctp + 32) 32 = ct.map UInt8.toNat)
    (hct : 96 ≤ ctp) (hctF : ctp + 64 ≤ F) (hF : F + 0x820 < 2^64)
    (hs : sampleNoble .l44 (signs (stream X.keccak nH ct)) (draws (stream X.keccak nH ct)) = none) :
    ∃ mem' s' i' ctr', Run6 X ⟨2790, zp :: ctp :: hm :: mP :: pk :: 2420 :: so :: 1697 :: 486 :: 504 :: sel :: S, mem,
        rds⟩ buf ⟨3199, 0 :: 40 :: 1 :: s' :: i' :: ctr' :: zp :: F :: hm :: mP :: pk :: 2420 :: so :: 1697 :: 486 ::
          504 :: sel :: S, mem', rds⟩ buf ∧
      readMem mem' 0 40 = (state X.keccak ct ++ be64 nH).map UInt8.toNat ∧ i' < 256 := by
  have hr := sampleNoble_none _ hs
  obtain ⟨M2, r6, hcw0, hP0, _, _, _, hTO⟩ :=
    sample_pre X C cdz S mem rds buf F zp ctp hm mP pk so sel ct nH hnH hfp hctl hctb hct hctF hF
  obtain ⟨mem7, s7, i7, ctr7, r7, e7, l7⟩ := loop_none X C _ _ hTO nH (stream_length _ _ _) zp F hm
    (mP :: pk :: 2420 :: so :: 1697 :: 486 :: 504 :: sel :: S) rds buf (by omega) (by omega)
    (((stream X.keccak nH ct).drop 8).map UInt8.toNat) 39 217 _ Ball.zero M2 _ 8 1 1 hr rfl (fun _ _ => rfl) hcw0
    hP0 (by omega) (by rw [stream_length]; omega) rfl
  exact ⟨mem7, s7, i7, ctr7, run6_trans r6 r7, e7, l7⟩

end L22b
