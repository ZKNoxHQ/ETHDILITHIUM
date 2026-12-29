/- SPDX-License-Identifier: MIT
   L22b: the main loop of `sampleInBallKeccakPacked` (loop head pc 2841) against Noble's SampleIn
   (`MLDSA.Ball.noble`) on the Keccak PRNG stream: every iteration refills when the pool is used up (KECCAK256 at
   3199 on the state kept at 0 and the counter word at 32), reads the next byte, rejects it when it is > i, and
   otherwise performs c[i] := c[j], c[j] := ±1 on the packed challenge. By induction on the tape: when `noble`
   ends (all τ draws accepted within the tape), the run reaches the loop head with i = 256 and the packed result
   of `noble`; when the tape runs out first (`noble = none`), the run reaches the refill that asks for the first
   block after the tape (the frame needs more of the PRNG than the tape holds: no verdict from that prefix). -/
import L22b.Stream
import L20f.Evm6
set_option autoImplicit false

namespace L22b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f

theorem run6_refl (X : Env6) (a : St) (b : List Nat) : Run6 X a b a b := fun m => ⟨m, 0, rfl⟩

theorem repr_lt (x : Int) : Ball.repr x < q := by
  unfold Ball.repr
  have h1 := Int.emod_nonneg x (show (q : Int) ≠ 0 by decide)
  have h2 := Int.emod_lt_of_pos x (show (0 : Int) < q by decide)
  omega

theorem lt64_repr (p : Ball.Signed) : Lt64 (fun k => Ball.repr (p k)) :=
  fun k => Nat.lt_trans (repr_lt _) (by decide)

theorem ins_repr (i j s : Nat) (p : Ball.Signed) :
    ins i j s (fun k => Ball.repr (p k)) = fun k => Ball.repr (Ball.insertN i j s p k) := by
  funext k
  unfold ins Ball.insertN
  by_cases h1 : k = j
  · rw [if_pos h1, if_pos h1, Ball.sign_eq]; rfl
  · rw [if_neg h1, if_neg h1]
    split <;> rfl

theorem wadd_lt (a b : Nat) (h : a + b < 2^256) : wadd a b = a + b := Nat.mod_eq_of_lt h

theorem wshr1 (s : Nat) : wshr 1 s = s / 2 := by unfold wshr; simp

/-- The facts of the loop head on the PRNG side: `nb` blocks loaded, the pool is block nb − 1, pos bytes of it
    consumed; the counter is nb (mod 2^256); the state is kept at 0. -/
structure Pool (kec : List Nat → Nat) (st : Bytes) (mem : Nat → Nat) (pool pos ctr nb : Nat) : Prop where
  hpos : pos ≤ 32
  hnb : 1 ≤ nb
  hpool : pool = poolW kec st (nb - 1)
  hctr : ctr = nb % 2^256
  hst : readMem mem 0 32 = st.map UInt8.toNat

/-- The frame of the loop: only the scratch counter word and the challenge words change. -/
def LFrame (cp : Nat) (mem mem' : Nat → Nat) : Prop := ∀ x, 64 ≤ x → (x < cp + 32 ∨ cp + 2080 ≤ x) → mem' x = mem x

theorem lframe_refl (cp : Nat) (mem : Nat → Nat) : LFrame cp mem mem := fun _ _ _ => rfl

theorem lframe_trans {cp : Nat} {m1 m2 m3 : Nat → Nat} (h1 : LFrame cp m1 m2) (h2 : LFrame cp m2 m3) :
    LFrame cp m1 m3 := fun x a b => (h2 x a b).trans (h1 x a b)

theorem wordAt_out (m m' : Nat → Nat) (a : Nat) (h : ∀ y, a ≤ y → y < a + 32 → m' y = m y) :
    wordAt m' a = wordAt m a := by
  rw [wordAt_eq, wordAt_eq]
  exact wordN_congr _ _ _ _ (fun i hi => h _ (by omega) (by omega))

theorem readMem_out (m m' : Nat → Nat) (a n : Nat) (h : ∀ y, a ≤ y → y < a + n → m' y = m y) :
    readMem m' a n = readMem m a n := by
  unfold readMem
  apply List.map_congr_left
  intro i hi
  exact h (a + i) (by omega) (by have := List.mem_range.mp hi; omega)

/-- Byte g of the tape `T` (the stream), as the bytecode reads it from the pool. -/
def TapeOK (kec : List Nat → Nat) (st T : Bytes) : Prop :=
  ∀ g, g < T.length → T[g]? = some (UInt8.ofNat (byteAt (poolW kec st (g / 32)) (g % 32)))

theorem cw_out (mem mem' : Nat → Nat) (cp : Nat) (f : Nat → Nat) (hc : CW mem cp f)
    (h : ∀ x, cp + 32 ≤ x → x < cp + 2080 → mem' x = mem x) : CW mem' cp f := by
  intro w hw
  rw [← hc w hw]
  exact wordAt_out _ _ _ (fun x h1 h2 => h x (by omega) (by omega))

/-- From the loop's refill test (pc 3035) to the byte read (pc 3044): a refill when pos = 32. -/
theorem refill (X : Env6) (C : ECode X.E) (st : Bytes) (s pool pos i ctr zp cp hm : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (nb : Nat) (P : Pool X.keccak st mem pool pos ctr nb) :
    ∃ mem' pool' pos' ctr' nb', Run6 X ⟨3035, s :: pool :: pos :: i :: ctr :: zp :: cp :: hm :: S, mem, rds⟩ buf
      ⟨3044, s :: pool' :: pos' :: i :: ctr' :: zp :: cp :: hm :: S, mem', rds⟩ buf ∧
      Pool X.keccak st mem' pool' pos' ctr' nb' ∧ pos' < 32 ∧ 32 * (nb' - 1) + pos' = 32 * (nb - 1) + pos ∧
      (∀ x, 64 ≤ x → mem' x = mem x) := by
  by_cases h32 : pos = 32
  · have r1 := run6_of_run X (rfA X.E C s pool pos i ctr zp cp hm S mem rds buf (by simp [h32]))
    have r2 := run6_keccak X 3199 3200 rfl 0 40 (1 :: s :: i :: ctr :: zp :: cp :: hm :: S) (rfA_mem X.E mem ctr) rds
      buf (C.byte 3199 32 (by decide +kernel))
    have r3 := run6_of_run X (rfB X.E C (X.keccak (readMem (rfA_mem X.E mem ctr) 0 40)) 1 s i ctr zp cp hm S
      (rfA_mem X.E mem ctr) rds buf)
    refine ⟨_, _, _, _, nb + 1, run6_trans r1 (run6_trans r2 r3), ⟨by omega, by omega, ?_, ?_, ?_⟩, by omega,
      by have := P.hnb; omega, ?_⟩
    · rw [rfA_mem, P.hctr, readMem_refill mem st P.hst nb]; rfl
    · rw [P.hctr, wadd, W, Nat.add_mod, Nat.mod_mod, ← Nat.add_mod]
    · rw [readMem_out _ _ 0 32 (fun y _ h2 => by unfold rfA_mem mstore; rw [if_neg (by omega)])]; exact P.hst
    · intro x hx; unfold rfA_mem mstore; rw [if_neg (by omega)]
  · have r1 := run6_of_run X (noRf X.E C s pool pos i ctr zp cp hm S mem rds buf (by simp [h32]))
    exact ⟨mem, pool, pos, ctr, nb, r1, P, by have := P.hpos; omega, rfl, fun _ _ => rfl⟩

theorem acc_frame (mem : Nat → Nat) (cp J V : Nat) (hJ : J < 256) (hcp : cp + 2080 < 2^256) :
    ∀ x, (x < cp + 32 ∨ cp + 2080 ≤ x) → mstore mem (accA cp J) V x = mem x := by
  intro x hx
  rw [accA_eq cp J hJ hcp]; unfold mstore; rw [if_neg (by omega)]

theorem accM0_frame (mem : Nat → Nat) (cp J s : Nat) (hJ : J < 256) (hcp : cp + 2080 < 2^256) :
    ∀ x, (x < cp + 32 ∨ cp + 2080 ≤ x) → accM0 mem cp J s x = mem x :=
  acc_frame mem cp J _ hJ hcp

theorem accM1_frame (mem : Nat → Nat) (cp J s i : Nat) (hJ : J < 256) (hi : i < 256) (hcp : cp + 2080 < 2^256) :
    ∀ x, (x < cp + 32 ∨ cp + 2080 ≤ x) → accM1 mem cp J s i x = mem x := by
  intro x hx
  unfold accM1
  rw [acc_frame _ cp i _ hi hcp x hx, accM0_frame mem cp J s hJ hcp x hx]

theorem pool_frame {kec : List Nat → Nat} {st : Bytes} {mem mem' : Nat → Nat} {pool pos ctr nb : Nat}
    (P : Pool kec st mem pool pos ctr nb) (h : ∀ x, x < 32 → mem' x = mem x) (pos' : Nat) (hp : pos' ≤ 32) :
    Pool kec st mem' pool pos' ctr nb :=
  ⟨hp, P.hnb, P.hpool, P.hctr, by rw [readMem_out _ _ 0 32 (fun y _ h2 => h y (by omega))]; exact P.hst⟩

/-- **The main loop** (from the loop head 2841 back to it with i = 256), by induction on the tape: when Noble's
    `noble n i s p xs` ends with `r` (the τ − (i − 217) remaining draws all accepted within the tape xs, which is
    the stream from the byte the pool points at), the run reaches the loop head with i = 256, the sign word
    `r.1` and the packed `r.2.1` in the challenge words. -/
theorem loop (X : Env6) (C : ECode X.E) (st T : Bytes) (hT : TapeOK X.keccak st T) (zp cp hm : Nat) (S : List Nat)
    (rds : Nat) (buf : List Nat) (hcp : cp + 2080 < 2^256) (hcp0 : 32 ≤ cp) :
    ∀ (xs : List Nat) (n i s : Nat) (p : Ball.Signed) (mem : Nat → Nat) (pool pos ctr nb : Nat)
      (r : Ball.Result Ball.Signed),
    Ball.noble n i s p xs = some r → n + i = 256 → (∀ k, i ≤ k → p k = 0) →
    CW mem cp (fun k => Ball.repr (p k)) → Pool X.keccak st mem pool pos ctr nb →
    (T.drop (32 * (nb - 1) + pos)).map UInt8.toNat = xs →
    ∃ mem' pool' pos' ctr', Run6 X ⟨2841, s :: pool :: pos :: i :: ctr :: zp :: cp :: hm :: S, mem, rds⟩ buf
      ⟨2841, r.1 :: pool' :: pos' :: 256 :: ctr' :: zp :: cp :: hm :: S, mem', rds⟩ buf ∧
      CW mem' cp (fun k => Ball.repr (r.2.1 k)) ∧ LFrame cp mem mem' := by
  intro xs
  induction xs with
  | nil =>
    intro n i s p mem pool pos ctr nb r hr hn hz hc hP ht
    cases n with
    | zero =>
      simp only [Ball.noble, Option.some.injEq] at hr
      subst hr
      rw [show i = 256 by omega]
      exact ⟨mem, pool, pos, ctr, run6_refl _ _ _, hc, lframe_refl _ _⟩
    | succ n => simp [Ball.noble] at hr
  | cons x xs ih =>
    intro n i s p mem pool pos ctr nb r hr hn hz hc hP ht
    cases n with
    | zero =>
      simp only [Ball.noble, Option.some.injEq] at hr
      subst hr
      rw [show i = 256 by omega]
      exact ⟨mem, pool, pos, ctr, run6_refl _ _ _, hc, lframe_refl _ _⟩
    | succ n =>
      have hi : i < 256 := by omega
      obtain ⟨hg, hx, ht'⟩ := tape_cons T _ x xs ht
      have r1 := run6_of_run X (mlHead X.E C s pool pos i ctr zp cp hm S mem rds buf (by simp [hi]))
      obtain ⟨mem2, pool2, pos2, ctr2, nb2, r2, P2, hp2, hg2, hf2⟩ :=
        refill X C st s pool pos i ctr zp cp hm S mem rds buf nb hP
      have hJ : byteAt pool2 pos2 = x := by
        have h1 := hT _ hg
        rw [← hg2, show (32 * (nb2 - 1) + pos2) / 32 = nb2 - 1 by omega,
          show (32 * (nb2 - 1) + pos2) % 32 = pos2 by omega, ← P2.hpool] at h1
        rw [← hg2, h1, Option.map_some, toNat_ofNat_byte _ (byteAt_lt _ _)] at hx
        exact Option.some.inj hx
      have hx256 : x < 256 := hJ ▸ byteAt_lt _ _
      have hc2 : CW mem2 cp (fun k => Ball.repr (p k)) :=
        cw_out mem mem2 cp _ hc (fun y h1 _ => hf2 y (by omega))
      have hfr2 : LFrame cp mem mem2 := fun y h1 _ => hf2 y h1
      have ht2 : (T.drop (32 * (nb2 - 1) + (pos2 + 1))).map UInt8.toNat = xs := by
        rw [← Nat.add_assoc, hg2]; exact ht'
      rw [Ball.noble.eq_3] at hr
      by_cases hxi : x ≤ i
      · rw [if_pos hxi] at hr
        have hfi : Ball.repr (p i) = 0 := by rw [hz i (Nat.le_refl _)]; rfl
        have hb3059 : (if i < byteAt pool2 pos2 then 1 else 0) = 0 := by rw [hJ, if_neg (by omega)]
        have hz' : ∀ k, i + 1 ≤ k → Ball.insertN i x s p k = 0 := by
          intro k hk; unfold Ball.insertN; rw [if_neg (by omega), if_neg (by omega)]; exact hz k (by omega)
        by_cases hf0 : Ball.repr (p x) = 0
        · have hb : accL mem2 cp (byteAt pool2 pos2) = 0 := by
            rw [hJ, accL_eq mem2 cp _ hc2 (lt64_repr p) x hx256 hcp]; exact hf0
          have r3 := run6_of_run X (dAcc0 X.E C s pool2 pos2 i ctr2 zp cp hm S mem2 rds buf hb3059 hb)
          rw [wshr1, wadd_lt _ _ (by omega), wadd_lt _ _ (by omega), dAcc0_mem_eq, hJ] at r3
          have hcw := acc0_ins mem2 cp _ hc2 (lt64_repr p) x s i hx256 hcp hf0 hfi
          rw [ins_repr] at hcw
          have hfr3 := accM0_frame mem2 cp x s hx256 hcp
          obtain ⟨mem4, pool4, pos4, ctr4, r4, c4, f4⟩ := ih n (i + 1) (s / 2) (Ball.insertN i x s p)
            (accM0 mem2 cp x s) pool2 (pos2 + 1) ctr2 nb2 r hr (by omega) hz' hcw
            (pool_frame P2 (fun y hy => hfr3 y (by omega)) _ (by omega)) ht2
          exact ⟨mem4, pool4, pos4, ctr4, run6_trans r1 (run6_trans r2 (run6_trans r3 r4)), c4,
            lframe_trans hfr2 (lframe_trans (fun y _ h2 => hfr3 y h2) f4)⟩
        · have hb : accL mem2 cp (byteAt pool2 pos2) ≠ 0 := by
            rw [hJ, accL_eq mem2 cp _ hc2 (lt64_repr p) x hx256 hcp]; exact hf0
          have r3 := run6_of_run X (dAcc1 X.E C s pool2 pos2 i ctr2 zp cp hm S mem2 rds buf hb3059 hb)
          rw [wshr1, wadd_lt _ _ (by omega), wadd_lt _ _ (by omega), dAcc1_mem_eq, hJ] at r3
          have hcw := acc1_ins mem2 cp _ hc2 (lt64_repr p) x s i hx256 hi hcp hf0 hfi
          rw [ins_repr] at hcw
          have hfr3 := accM1_frame mem2 cp x s i hx256 hi hcp
          obtain ⟨mem4, pool4, pos4, ctr4, r4, c4, f4⟩ := ih n (i + 1) (s / 2) (Ball.insertN i x s p)
            (accM1 mem2 cp x s i) pool2 (pos2 + 1) ctr2 nb2 r hr (by omega) hz' hcw
            (pool_frame P2 (fun y hy => hfr3 y (by omega)) _ (by omega)) ht2
          exact ⟨mem4, pool4, pos4, ctr4, run6_trans r1 (run6_trans r2 (run6_trans r3 r4)), c4,
            lframe_trans hfr2 (lframe_trans (fun y _ h2 => hfr3 y h2) f4)⟩
      · rw [if_neg hxi] at hr
        have hb : (if i < byteAt pool2 pos2 then 1 else 0) ≠ 0 := by rw [hJ, if_pos (by omega)]; decide
        have r3 := run6_of_run X (dRej X.E C s pool2 pos2 i ctr2 zp cp hm S mem2 rds buf hb)
        rw [wadd_lt _ _ (by omega)] at r3
        obtain ⟨mem4, pool4, pos4, ctr4, r4, c4, f4⟩ := ih (n + 1) i s p mem2 pool2 (pos2 + 1) ctr2 nb2 r hr hn hz hc2
          (pool_frame P2 (fun _ _ => rfl) _ (by omega)) ht2
        exact ⟨mem4, pool4, pos4, ctr4, run6_trans r1 (run6_trans r2 (run6_trans r3 r4)), c4,
          lframe_trans hfr2 f4⟩

/-- **The main loop when the tape runs out** (`noble = none`): with the tape `T` of `nH` blocks (the stream cut
    after nH blocks) and at least one byte of the pool consumed, the run reaches the refill's KECCAK256 (pc 3199)
    with the counter word nH at 32, i.e. it asks for block nH, the first block past the tape, with i < 256 draws
    still to make: SampleIn does not end within the nH blocks, in the bytecode as in `noble`. -/
theorem loop_none (X : Env6) (C : ECode X.E) (st T : Bytes) (hT : TapeOK X.keccak st T) (nH : Nat)
    (hTl : T.length = 32 * nH) (zp cp hm : Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (hcp : cp + 2080 < 2^256) (hcp0 : 32 ≤ cp) :
    ∀ (xs : List Nat) (n i s : Nat) (p : Ball.Signed) (mem : Nat → Nat) (pool pos ctr nb : Nat),
    Ball.noble n i s p xs = none → n + i = 256 → (∀ k, i ≤ k → p k = 0) →
    CW mem cp (fun k => Ball.repr (p k)) → Pool X.keccak st mem pool pos ctr nb → 1 ≤ pos →
    32 * (nb - 1) + pos ≤ T.length → (T.drop (32 * (nb - 1) + pos)).map UInt8.toNat = xs →
    ∃ mem' s' i' ctr', Run6 X ⟨2841, s :: pool :: pos :: i :: ctr :: zp :: cp :: hm :: S, mem, rds⟩ buf
      ⟨3199, 0 :: 40 :: 1 :: s' :: i' :: ctr' :: zp :: cp :: hm :: S, mem', rds⟩ buf ∧
      readMem mem' 0 40 = (st ++ be64 nH).map UInt8.toNat ∧ i' < 256 := by
  intro xs
  induction xs with
  | nil =>
    intro n i s p mem pool pos ctr nb hr hn hz hc hP hp1 hg' ht
    cases n with
    | zero => simp [Ball.noble] at hr
    | succ n =>
      have hi : i < 256 := by omega
      have hg : T.length ≤ 32 * (nb - 1) + pos := by
        have := congrArg List.length ht; simp at this; omega
      have hpos := hP.hpos
      have hnb := hP.hnb
      have e32 : pos = 32 := by omega
      have enb : nb = nH := by omega
      have r1 := run6_of_run X (mlHead X.E C s pool pos i ctr zp cp hm S mem rds buf (by simp [hi]))
      have r2 := run6_of_run X (rfA X.E C s pool pos i ctr zp cp hm S mem rds buf (by simp [e32]))
      refine ⟨_, s, i, ctr, run6_trans r1 r2, ?_, hi⟩
      rw [rfA_mem, hP.hctr, readMem_refill mem st hP.hst nb, enb]
  | cons x xs ih =>
    intro n i s p mem pool pos ctr nb hr hn hz hc hP hp1 hgl ht
    cases n with
    | zero => simp [Ball.noble] at hr
    | succ n =>
      have hi : i < 256 := by omega
      obtain ⟨hg, hx, ht'⟩ := tape_cons T _ x xs ht
      have r1 := run6_of_run X (mlHead X.E C s pool pos i ctr zp cp hm S mem rds buf (by simp [hi]))
      obtain ⟨mem2, pool2, pos2, ctr2, nb2, r2, P2, hp2, hg2, hf2⟩ :=
        refill X C st s pool pos i ctr zp cp hm S mem rds buf nb hP
      have hJ : byteAt pool2 pos2 = x := by
        have h1 := hT _ hg
        rw [← hg2, show (32 * (nb2 - 1) + pos2) / 32 = nb2 - 1 by omega,
          show (32 * (nb2 - 1) + pos2) % 32 = pos2 by omega, ← P2.hpool] at h1
        rw [← hg2, h1, Option.map_some, toNat_ofNat_byte _ (byteAt_lt _ _)] at hx
        exact Option.some.inj hx
      have hx256 : x < 256 := hJ ▸ byteAt_lt _ _
      have hc2 : CW mem2 cp (fun k => Ball.repr (p k)) :=
        cw_out mem mem2 cp _ hc (fun y h1 _ => hf2 y (by omega))
      have ht2 : (T.drop (32 * (nb2 - 1) + (pos2 + 1))).map UInt8.toNat = xs := by
        rw [← Nat.add_assoc, hg2]; exact ht'
      rw [Ball.noble.eq_3] at hr
      by_cases hxi : x ≤ i
      · rw [if_pos hxi] at hr
        have hfi : Ball.repr (p i) = 0 := by rw [hz i (Nat.le_refl _)]; rfl
        have hb3059 : (if i < byteAt pool2 pos2 then 1 else 0) = 0 := by rw [hJ, if_neg (by omega)]
        have hz' : ∀ k, i + 1 ≤ k → Ball.insertN i x s p k = 0 := by
          intro k hk; unfold Ball.insertN; rw [if_neg (by omega), if_neg (by omega)]; exact hz k (by omega)
        by_cases hf0 : Ball.repr (p x) = 0
        · have hb : accL mem2 cp (byteAt pool2 pos2) = 0 := by
            rw [hJ, accL_eq mem2 cp _ hc2 (lt64_repr p) x hx256 hcp]; exact hf0
          have r3 := run6_of_run X (dAcc0 X.E C s pool2 pos2 i ctr2 zp cp hm S mem2 rds buf hb3059 hb)
          rw [wshr1, wadd_lt _ _ (by omega), wadd_lt _ _ (by omega), dAcc0_mem_eq, hJ] at r3
          have hcw := acc0_ins mem2 cp _ hc2 (lt64_repr p) x s i hx256 hcp hf0 hfi
          rw [ins_repr] at hcw
          have hfr3 := accM0_frame mem2 cp x s hx256 hcp
          obtain ⟨mem4, s4, i4, ctr4, r4, e4, l4⟩ := ih n (i + 1) (s / 2) (Ball.insertN i x s p)
            (accM0 mem2 cp x s) pool2 (pos2 + 1) ctr2 nb2 hr (by omega) hz' hcw
            (pool_frame P2 (fun y hy => hfr3 y (by omega)) _ (by omega)) (by omega) (by omega) ht2
          exact ⟨mem4, s4, i4, ctr4, run6_trans r1 (run6_trans r2 (run6_trans r3 r4)), e4, l4⟩
        · have hb : accL mem2 cp (byteAt pool2 pos2) ≠ 0 := by
            rw [hJ, accL_eq mem2 cp _ hc2 (lt64_repr p) x hx256 hcp]; exact hf0
          have r3 := run6_of_run X (dAcc1 X.E C s pool2 pos2 i ctr2 zp cp hm S mem2 rds buf hb3059 hb)
          rw [wshr1, wadd_lt _ _ (by omega), wadd_lt _ _ (by omega), dAcc1_mem_eq, hJ] at r3
          have hcw := acc1_ins mem2 cp _ hc2 (lt64_repr p) x s i hx256 hi hcp hf0 hfi
          rw [ins_repr] at hcw
          have hfr3 := accM1_frame mem2 cp x s i hx256 hi hcp
          obtain ⟨mem4, s4, i4, ctr4, r4, e4, l4⟩ := ih n (i + 1) (s / 2) (Ball.insertN i x s p)
            (accM1 mem2 cp x s i) pool2 (pos2 + 1) ctr2 nb2 hr (by omega) hz' hcw
            (pool_frame P2 (fun y hy => hfr3 y (by omega)) _ (by omega)) (by omega) (by omega) ht2
          exact ⟨mem4, s4, i4, ctr4, run6_trans r1 (run6_trans r2 (run6_trans r3 r4)), e4, l4⟩
      · rw [if_neg hxi] at hr
        have hb : (if i < byteAt pool2 pos2 then 1 else 0) ≠ 0 := by rw [hJ, if_pos (by omega)]; decide
        have r3 := run6_of_run X (dRej X.E C s pool2 pos2 i ctr2 zp cp hm S mem2 rds buf hb)
        rw [wadd_lt _ _ (by omega)] at r3
        obtain ⟨mem4, s4, i4, ctr4, r4, e4, l4⟩ := ih (n + 1) i s p mem2 pool2 (pos2 + 1) ctr2 nb2 hr hn hz hc2
          (pool_frame P2 (fun _ _ => rfl) _ (by omega)) (by omega) (by omega) ht2
        exact ⟨mem4, s4, i4, ctr4, run6_trans r1 (run6_trans r2 (run6_trans r3 r4)), e4, l4⟩

end L22b
