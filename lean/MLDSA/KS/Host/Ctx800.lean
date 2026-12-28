/- SPDX-License-Identifier: MIT
   `verify(bytes,bytes,bytes,bytes)` of DFQ65X2 on a transcript of exactly 800 bytes.

   The helper reads an input of 800 bytes as a raw permutation, so the host hashes such a transcript
   through its own sponge: five full blocks, the padded block of 120 bytes, and the first two words of
   output. `Perm800` states what this path assumes: the helper answers the 800 bytes of a state with
   the permuted state, the function H of `HostEnv` is the sponge of this permutation on inputs of 800
   bytes, and the calldata reads as zero past its end (the host clears memory by copying from there).

   blocks_run: n full blocks, by induction on n.
   mu_run800: from the end of the decode stage to the challenge stage, with the first 64 bytes of
   `shakeP P` of the transcript at 2528.
   mu_800: this run as the stage `MuRun` of Ctx.lean.
   dfq65x2_verify_ctx_any: the statement of `dfq65x2_verify_ctx` for a transcript of any length.
   dfq65x2_verify_ctx_sound_any: soundness of the entry with a context, with the refill of the
   challenge as its only open case. -/
import MLDSA.KS.Host.SpRun
import MLDSA.KS.Host.Total

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt selector)

/-- What the path of a transcript of 800 bytes assumes on the helper and on the calldata. -/
structure Perm800 (E : Env3) (H : List Nat → List Nat) (helper : Nat) (P : (Nat → Nat) → Nat → Nat) : Prop where
  perm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call helper (encState S) = some (encState (P S))
  lanes : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64
  link : ∀ I, I.length = 800 → (H I).take 64 = shakeP P I 64
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0

/-! Blocks read in memory. -/

theorem rm_take (M : Nat → Nat) (a n m : Nat) : (readMem M a (n + m)).take n = readMem M a n := by
  refine ((rm_eq_iff M a n _ (by rw [List.length_take, rm_length]; omega)).mpr ?_).symm
  intro j hj
  rw [getD_take' _ _ _ _ hj, rm_getD _ _ _ _ (by omega)]

theorem rm_drop (M : Nat → Nat) (a n m : Nat) : (readMem M a (n + m)).drop n = readMem M (a + n) m := by
  refine ((rm_eq_iff M (a + n) m _ (by rw [List.length_drop, rm_length]; omega)).mpr ?_).symm
  intro j hj
  rw [getD_drop', rm_getD _ _ _ _ (by omega), Nat.add_assoc]

/-- The state after n full blocks read at `ptr`. -/
def absorbM (P : (Nat → Nat) → Nat → Nat) : Nat → (Nat → Nat) → (Nat → Nat) → Nat → Nat → Nat
  | 0, S, _, _ => S
  | n + 1, S, M, ptr => absorbM P n (P (xorBlock S (readMem M ptr 136))) M (ptr + 136)

theorem absorbM_congr (P : (Nat → Nat) → Nat → Nat) : ∀ (n : Nat) (S : Nat → Nat) (M M' : Nat → Nat) (ptr : Nat),
    (∀ x, ptr ≤ x → x < ptr + 136 * n → M' x = M x) → absorbM P n S M' ptr = absorbM P n S M ptr := by
  intro n
  induction n with
  | zero => intro S M M' ptr _; rfl
  | succ n ih =>
    intro S M M' ptr h
    show absorbM P n (P (xorBlock S (readMem M' ptr 136))) M' (ptr + 136) =
      absorbM P n (P (xorBlock S (readMem M ptr 136))) M (ptr + 136)
    rw [rm_ext M' M ptr ptr 136 (fun j hj => h _ (by omega) (by omega))]
    exact ih _ M M' (ptr + 136) (fun x h1 h2 => h x (by omega) (by omega))

theorem absorbM_lt (P : (Nat → Nat) → Nat → Nat) (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64) :
    ∀ (n : Nat) (S : Nat → Nat) (M : Nat → Nat) (ptr : Nat), (∀ x, M x < 256) → (∀ i, S i < 2^64) →
      ∀ i, absorbM P n S M ptr i < 2^64 := by
  intro n
  induction n with
  | zero => intro S M ptr _ hS; exact hS
  | succ n ih =>
    intro S M ptr hM hS
    exact ih _ M (ptr + 136) hM (hPl _ (xorBlock_lt S hS _ (rm_getD_lt M hM ptr 136)))

/-- The specification on an input read in memory: n full blocks and the rest. -/
theorem absorbN_mem (P : (Nat → Nat) → Nat → Nat) : ∀ (n : Nat) (S : Nat → Nat) (M : Nat → Nat) (ptr r : Nat),
    absorbN P n S (readMem M ptr (136 * n + r)) =
      P (xorBlock (absorbM P n S M ptr) (padBlock (readMem M (ptr + 136 * n) r))) := by
  intro n
  induction n with
  | zero => intro S M ptr r; rw [Nat.mul_zero, Nat.zero_add, Nat.add_zero]; rfl
  | succ n ih =>
    intro S M ptr r
    rw [show 136 * (n + 1) + r = 136 + (136 * n + r) by omega]
    show absorbN P n (P (xorBlock S ((readMem M ptr (136 + (136 * n + r))).take 136)))
      ((readMem M ptr (136 + (136 * n + r))).drop 136) = _
    rw [rm_take, rm_drop, ih, show ptr + 136 + 136 * n = ptr + 136 * (n + 1) by omega]
    rfl

/-- n full blocks, from the head of the loop back to it. -/
theorem blocks_run (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64) (fwv sg st sel : Nat) (R : List Nat) (hst : st < 2^64) :
    ∀ (n : Nat) (ptr len : Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat),
      (∀ x, M x < 256) → StAt M st S → (∀ i, S i < 2^64) → ptr + 136 * n < 2^64 → len < 2^64 →
      (ptr + 136 * n ≤ st ∨ st + 800 ≤ ptr) → 136 * n ≤ len →
      ∃ M' rds' buf', Run E ⟨22107, ptr :: fwv :: sg :: st :: hp :: 0x3520 :: len :: sel :: R, M, rds⟩ buf
          ⟨22107, (ptr + 136 * n) :: fwv :: sg :: st :: hp :: 0x3520 :: (len - 136 * n) :: sel :: R, M', rds'⟩ buf' ∧
        StAt M' st (absorbM P n S M ptr) ∧ (∀ x, M' x < 256) ∧ (∀ x, x < st ∨ st + 800 ≤ x → M' x = M x) := by
  intro n
  induction n with
  | zero =>
    intro ptr len M rds buf S hM hSt _ _ _ _ _
    exact ⟨M, rds, buf, fun m => ⟨m, reach4_refl _ _⟩, hSt, hM, fun _ _ => rfl⟩
  | succ n ih =>
    intro ptr len M rds buf S hM hSt hS hp1 hl hd hlen
    obtain ⟨M1, r1, hSt1, hM1, hf1⟩ := block_full E impl helper hash fw C P hp hperm hPl ptr fwv sg st len sel R M rds
      buf S hM hSt hS hst (by omega) hl (by omega) (by omega)
    obtain ⟨M2, rds2, buf2, r2, hSt2, hM2, hf2⟩ := ih (ptr + 136) (len - 136) M1 800 _
      (P (xorBlock S (readMem M ptr 136))) hM1 hSt1
      (hPl _ (xorBlock_lt S hS _ (rm_getD_lt M hM ptr 136))) (by omega) (by omega) (by omega) (by omega)
    refine ⟨M2, rds2, buf2, ?_, ?_, hM2, fun x hx => by rw [hf2 x hx, hf1 x hx]⟩
    · have r := run_trans r1 r2
      rw [show ptr + 136 + 136 * n = ptr + 136 * (n + 1) by omega,
        show len - 136 - 136 * n = len - 136 * (n + 1) by omega] at r
      exact r
    · rw [absorbM_congr P n _ M M1 (ptr + 136) (fun x h1 h2 => hf1 x (by omega))] at hSt2
      exact hSt2

/-! From the decode stage to the challenge stage. -/

/-- The memory after the directory and tr are copied: bytes, the root address, the directory, the
    words that the sponge reads, and what is left unchanged. -/
theorem u1_facts (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    (∀ a, u1 E mem a < 256) ∧
    (∀ i, i < 32 → u1 E mem (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 160 → u1 E mem (2368 + i) = E.extcode (E.sload 0) (22074 + i)) ∧
    ∀ a, (a < 2336 ∨ 2528 ≤ a) → (a < 15808 ∨ 15872 ≤ a) → u1 E mem a = mem a := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · simp only [u1, u0]
    apply Rec.wm_lt _ _ _ _ (Rec.rm_lt _ _ _ ?_)
    · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
    · apply Rec.wm_lt _ _ _ _ (map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
  · intro i hi
    simp only [u1, u0]
    memr
  · intro i hi
    simp only [u1, u0]
    memr
  · intro a h1 h2
    simp only [u1, u0]
    memr

/-- A transcript of 800 bytes: from the end of the decode stage to the challenge stage. The first 64
    bytes of the sponge of the transcript are at 2528; the memory that the stage and the tail read is
    the one of the other path. -/
theorem mu_run800 (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (Y : Perm800 E H helper P) (sg fwv sel : Nat)
    (R : List Nat) (M1 : Nat → Nat) (rds : Nat) (buf : List Nat) (hM1 : ∀ a, M1 a < 256)
    (htl : wordAt M1 0x3da0 = 800) (hfp : wordAt M1 64 = 0x5650) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    ∃ M2 rds2 buf2, Run E ⟨22039, 0x3520 :: sg :: helper :: fwv :: 584 :: sel :: R, M1, rds⟩ buf
        ⟨22241, 0x3520 :: fwv :: sg :: helper :: sel :: R, M2, rds2⟩ buf2 ∧
      (∀ a, M2 a < 256) ∧ readMem M2 2528 64 = shakeP P (readMem (u1 E M1) 0x3dc0 800) 64 ∧
      (∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0)) ∧
      (∀ i, i < 160 → M2 (2368 + i) = E.extcode (E.sload 0) (22074 + i)) ∧
      (∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2592 ≤ a ∧ a < 15808) → M2 a = M1 a) ∧ wordAt M2 64 = 22896 := by
  obtain ⟨hU, hUroot, hUdir, hUfr⟩ := u1_facts E M1 hM1 hx
  have eU1 : wordAt (u1 E M1) 0x3da0 = 800 := by
    rw [← htl]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hUfr _ (by omega) (by omega))
  have eU2 : wordAt (u1 E M1) 64 = 0x5650 := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hUfr _ (by omega) (by omega))
  have r0 := pSpInit E impl helper hash fw C sg helper fwv sel R M1 rds buf
    (by show wsub (wordAt (u1 E M1) 0x3da0) 800 = 0; rw [eU1]; decide)
    (by
      show wor (if 0xffffffffffffffff < wadd (wordAt (u1 E M1) 64) 800 then 1 else 0)
        (if wadd (wordAt (u1 E M1) 64) 800 < wordAt (u1 E M1) 64 then 1 else 0) = 0
      rw [eU2]; decide)
  have r0' : Run E ⟨22039, 0x3520 :: sg :: helper :: fwv :: 584 :: sel :: R, M1, rds⟩ buf
      ⟨22107, 0x3dc0 :: fwv :: sg :: wordAt (u1 E M1) 64 :: helper :: 0x3520 ::
        wordAt (writeMem (mstore (u1 E M1) 64 (wadd (wordAt (u1 E M1) 64) 800)) (wordAt (u1 E M1) 64)
          ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 0x3da0 :: sel :: R,
        writeMem (mstore (u1 E M1) 64 (wadd (wordAt (u1 E M1) 64) 800)) (wordAt (u1 E M1) 64)
          ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), rds⟩ buf := r0
  clear r0
  rw [eU2, show wadd 0x5650 800 = 22896 by decide] at r0'
  generalize hUe : u1 E M1 = U at r0' hU hUroot hUdir hUfr eU1 eU2
  generalize hM0e : writeMem (mstore U 64 22896) 0x5650 ((List.range 800).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)
    = M0 at r0'
  -- the memory at the head of the loop
  have hZb : ∀ v ∈ (List.range 800).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat), v < 256 :=
    map_lt _ _ (fun i => UInt8.toNat_lt _)
  have hM0 : ∀ x, M0 x < 256 := by rw [← hM0e]; exact Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hU) hZb
  have hf0 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 22096 ∨ 22896 ≤ x) → M0 x = U x := by
    intro x h1 h2
    rw [← hM0e, wm_out _ _ _ _ (by simp; omega), Rec.mstore_out _ _ _ _ (by omega)]
  have hSt0 : StAt M0 22096 (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos _)
    intro j hj
    rw [← hM0e, wm_in _ _ _ _ (by omega) (by simp; omega), getD_range_map 800 _ _ (by omega), Y.cdz _ (by omega), bt_zero]
    rfl
  have hlen0 : wordAt M0 0x3da0 = 800 := by
    rw [← eU1]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf0 _ (by omega) (by omega))
  have hfp0 : wordAt M0 64 = 22896 := by
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    rw [← hM0e, wm_out _ _ _ _ (by simp; omega), Rec.mstore_in _ _ _ _ hj]
  rw [hlen0] at r0'
  -- five full blocks
  obtain ⟨M5, rds5, buf5, r5, hSt5, hM5, hf5⟩ := blocks_run E impl helper hash fw C P helper Y.perm Y.lanes fwv sg 22096
    sel R (by decide) 5 0x3dc0 800 M0 rds buf (fun _ => 0) hM0 hSt0 (fun _ => Nat.two_pow_pos _) (by decide) (by decide)
    (Or.inl (by decide)) (by decide)
  have hS5 := absorbM_lt P Y.lanes 5 (fun _ => 0) M0 0x3dc0 hM0 (fun _ => Nat.two_pow_pos _)
  have hfp5 : wordAt M5 64 = 22896 := by
    rw [← hfp0]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf5 _ (by omega))
  -- the last block and the output
  obtain ⟨M', r6, hmu, hM', hf'⟩ := block_last E impl helper hash fw C P helper Y.perm Y.lanes Y.cdz (0x3dc0 + 136 * 5)
    fwv sg 22096 (800 - 136 * 5) sel 22896 R M5 rds5 buf5 _ hM5 hSt5 hS5 (by decide) hfp5 (by decide) (by decide)
    (by decide) (Or.inl (by decide)) (Or.inr (by decide)) (by decide)
  have toU : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < 2528 ∨ 2592 ≤ x) → (x < 22096 ∨ 23032 ≤ x) → M' x = U x := by
    intro x h1 h2 h3
    rw [hf' x h2 (by omega) (by omega), hf5 x (by omega), hf0 x h1 (by omega)]
  refine ⟨M', 800, _, run_trans r0' (run_trans r5 r6), hM', ?_, ?_, ?_, ?_, ?_⟩
  · rw [hmu]
    unfold shakeP absorb
    rw [rm_length, show (800 : Nat) / 136 = 5 from rfl]
    have e := absorbN_mem P 5 (fun _ => 0) U 0x3dc0 120
    rw [show 136 * 5 + 120 = 800 from rfl] at e
    rw [e, absorbM_congr P 5 (fun _ => 0) U M0 0x3dc0 (fun x h1 h2 => hf0 x (by omega) (by omega)),
      rm_ext M5 U (0x3dc0 + 136 * 5) (0x3dc0 + 136 * 5) (800 - 136 * 5)
        (fun j hj => by rw [hf5 _ (by omega), hf0 _ (by omega) (by omega)])]
  · intro i hi
    rw [toU _ (by omega) (by omega) (by omega)]
    exact hUroot i hi
  · intro i hi
    rw [toU _ (by omega) (by omega) (by omega)]
    exact hUdir i hi
  · intro a ha
    rw [toU _ (by omega) (by omega) (by omega)]
    exact hUfr a (by omega) (by omega)
  · rw [← hfp5]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hf' _ (by omega) (by omega) (by omega))

/-- A transcript of 800 bytes: the stage that computes µ is the sponge of the host. -/
theorem mu_800 (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P) (so : Nat) (msg ctx : Bytes) (h800 : 66 + ctx.length + msg.length = 800) :
    MuRun E H key helper fw so msg ctx := by
  intro M1 rds buf hM1 tl hfp hT
  rw [h800] at tl hT
  obtain ⟨M2, rds2, buf2, r, hM2, hmu, hroot, hdir, hkeep, hfp2⟩ := mu_run800 E impl helper hash fw X.host H P Y
    (4 + so + 32) fw 0x67874cf [] M1 rds buf hM1 tl hfp (by rw [X.root]; exact X.codeBytes)
  refine ⟨M2, rds2, buf2, r, hM2, ?_, hroot, hdir, hkeep, by rw [hfp2]; decide, by rw [hfp2]; decide⟩
  have hlen : ((msgN key.tr ctx msg).map UInt8.toNat).length = 800 := by
    have := congrArg List.length hT
    rw [rm_length] at this
    exact this.symm
  rw [hmu, hT, Y.link _ hlen]

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ65X2 returns the verdict of the base model, for a signature
    of 3,309 bytes, a context of at most 255 bytes and a transcript of any length. -/
theorem dfq65x2_verify_ctx_any (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : coreNoble .l65 (xofOf H) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') := by
  by_cases h800 : 66 + ctx.length + msg.length = 800
  · exact ctx_core key H H E impl helper hash fw T callee addr dir X X.shakeBytes
      (fun I => by rw [X.shakeLen]; decide) po mo so co msg sig ctx A hsl hcl
      (mu_800 key H E impl helper hash fw T callee addr dir X P Y so msg ctx h800) hm hs hc
      (fun c hc' => stageTail_rec key H E impl helper hash fw T callee addr dir X (4 + so + 32)
        (by have := A.sob; have := A.size; omega) _ c hc') b hb
  · exact dfq65x2_verify_ctx key H E impl helper hash fw T callee addr dir X po mo so co msg sig ctx A hsl hcl h800
      hm hs hc b hb

/-- The same against `verifyNoble` on a public key whose expansion is `key`. -/
theorem dfq65x2_verify_ctx_any_noble (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf X0 H) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 X0 pk = some key) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : verifyNoble .l65 X0 pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65x2_verify_ctx_any key H E impl helper hash fw T callee addr dir X P Y po mo so co msg sig ctx A hsl hcl hm hs hc
    b (by rw [← core_xof X0 H hx]; exact verify_core X0 pk msg sig ctx key hkey b hb)

/-- An accepting run of `verify(bytes,bytes,bytes,bytes)`, for a transcript of any length: well-formed
    calldata, an empty key argument, 3,309 signature bytes, a context of at most 255 bytes, and no
    rejection by the base model. -/
theorem dfq65x2_verify_ctx_sound_any (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      coreNoble .l65 (xofOf H) key (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) ≠ some false := by
  have C := X.host
  rcases verify4_dec E impl helper hash fw C hsel h4 hsz [] (fun _ => 0) 0 []
    with ⟨po, mo, so, co, pl, ml, sl, cl, D⟩ | r
  · by_cases hl : sl = 3309
    · subst hl
      by_cases hp : pl = 0
      · subst hp
        by_cases hc : cl ≤ 255
        · have A := abi4_of_dec E po mo so co ml 3309 cl D hsel hsz
          refine ⟨po, mo, so, co, ml, cl, A, hc, fun hf => ?_⟩
          have e : Ends E (.ret (verdictC false)) :=
            dfq65x2_verify_ctx_any key H E impl helper hash fw T callee addr dir X P Y po mo so co
              (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl)
              (by rw [cdBytes_length, cdBytes_length, cdBytes_length]; exact A) (cdBytes_length _ _ _)
              (by rw [cdBytes_length]; exact hc) (cdBytes_at _ _ _) (cdBytes_at _ _ _) (cdBytes_at _ _ _) false hf
          exact one_ne (Res.ret.inj (ends_unique E _ _ hok e trivial trivial))
        · have e := ends_of E _ (verify4_ctx E impl helper hash fw C po mo so co ml cl D hsel hsz X.helperHash
            (by omega) [] (fun _ => 0) 0 [])
          exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
      · have e := ends_of E _ (verify4_key E impl helper hash fw C po mo so co pl ml cl D hsel hsz X.helperHash hp []
          (fun _ => 0) 0 [])
        exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
    · have e := ends_of E _ (verify4_length E impl helper hash fw C po mo so co pl ml sl cl D hsel hsz hl []
        (fun _ => 0) 0 [])
      exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
  · exact Res.noConfusion (ends_unique E _ _ hok (ends_of E _ r) trivial trivial)

end MLDSA.KS.Host
