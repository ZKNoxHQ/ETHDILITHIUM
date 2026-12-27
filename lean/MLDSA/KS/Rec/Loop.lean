/- SPDX-License-Identifier: MIT
   The two filters of the draw record (host of DFQ65X2, `filterDraws`), on
   their bytes.

   A filter holds 32 candidate bytes in a window w and a cursor c. While a
   byte of the window exceeds its bound it stores the window at c, moves
   the cursor by one and replaces the lowest flagged byte and the bytes
   after it by the bytes read one place further: the flagged candidate is
   removed and the next byte of the stream enters the window.

   nxt_bytes: one removal, on the bytes of the window.
   linv_step: the invariant `LInv` of the loop. The candidates still
   pending (the window, then the untouched memory) give the same accepted
   bytes as the stream at the start (`accepted` of Dec/Sample.lean).
   loop_run: from either test of the loop to the return of the filter,
   with a window that passes every bound. -/
import MLDSA.KS.Rec.Filter
import MLDSA.KS.Rec.Greedy
import MLDSA.KS.Rec.Code

namespace MLDSA.KS.Rec
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Hint (lb)

/-- The flags of a window against the bounds B. -/
def flg (B w : Nat) : Nat := wand H80 (wand w (wsub B w))

/-- The window after one removal; v is the word read one byte after the stored window. -/
def nxt (B w v : Nat) : Nat := wxor (wand (wxor w v) (wxor (wadd (flg B w) (2^256 - 1 - 0)) (flg B w))) w

theorem bt_lb (w k : Nat) (hk : k < 32) : bt k w = lb w (31 - k) := by
  unfold bt lb
  rw [if_pos hk]

theorem bt_lt (k w : Nat) : bt k w < 256 := by
  unfold bt
  split
  · exact Nat.mod_lt _ (by decide)
  · decide

/-- No flag: the window passes every bound. -/
theorem flg_zero (B w : Nat) (hw : w < 2^256) (hb : ∀ n, n < 32 → 128 ≤ lb B n) :
    flg B w = 0 ↔ ∀ k, k < 32 → bt k w ≤ bt k B := by
  have h := flags_zero B w hw hb
  rw [flg, wand, wand]
  constructor
  · intro h0 k hk
    rw [bt_lb w k hk, bt_lb B k hk]
    exact (h.mp h0) (31 - k) (by omega)
  · intro h0
    apply h.mpr
    intro n hn
    have := h0 (31 - n) (by omega)
    rw [bt_lb w _ (by omega), bt_lb B _ (by omega), show 31 - (31 - n) = n by omega] at this
    exact this

theorem splice' (w v s : Nat) : wxor (wand (wxor w v) (2^s - 1)) w = 2^s * (w / 2^s) + v % 2^s := by
  rw [← splice w v s]
  exact Nat.xor_comm _ _

/-- One removal: the bytes before a byte above its bound stay, the others come from v. -/
theorem nxt_bytes (B w v : Nat) (hw : w < 2^256) (hb : ∀ n, n < 32 → 128 ≤ lb B n) (hF : flg B w ≠ 0) :
    ∃ k, k < 32 ∧ bt k B < bt k w ∧ ∀ j, j < 32 → bt j (nxt B w v) = if j < k then bt j w else bt j v := by
  have ef : flg B w = H80 &&& (w &&& wsub B w) := by rw [flg, wand, wand]
  obtain ⟨n, hn, hset, hmin, hgt⟩ := flags_first B w hw hb (by rw [← ef]; exact hF)
  rw [← ef] at hset hmin
  have hFlt : flg B w < 2^256 := by rw [ef]; exact Nat.lt_of_le_of_lt Nat.and_le_left h80_lt
  have hm := low_mask (flg B w) (8 * n + 7) hFlt hset hmin
  have e : nxt B w v = 2^(8 * (n + 1)) * (w / 2^(8 * (n + 1))) + v % 2^(8 * (n + 1)) := by
    rw [nxt]
    rw [hm, show 8 * n + 7 + 1 = 8 * (n + 1) by omega]
    exact splice' w v _
  refine ⟨31 - n, by omega, ?_, ?_⟩
  · rw [bt_lb B _ (by omega), bt_lb w _ (by omega), show 31 - (31 - n) = n by omega]
    exact hgt
  · intro j hj
    rw [bt_lb _ j hj, e, splice_lb, bt_lb w j hj, bt_lb v j hj]
    by_cases h : j < 31 - n
    · rw [if_pos h, if_neg (by omega)]
    · rw [if_neg h, if_pos (by omega)]

theorem nxt_lt (B w v : Nat) (hw : w < 2^256) (hv : v < 2^256) : nxt B w v < 2^256 :=
  Nat.xor_lt_two_pow (Nat.lt_of_le_of_lt Nat.and_le_left (Nat.xor_lt_two_pow hw hv)) hw

/-! Words and bytes of the memory. -/

theorem bt_wordAt (f : Nat → Nat) (a j : Nat) (hf : ∀ x, f x < 256) (hj : j < 32) : bt j (wordAt f a) = f (a + j) := by
  have := wordN_byte f a hf 32 j hj
  unfold bt
  rw [if_pos hj, wordAt_eq]
  exact this

theorem wordAt_lt (f : Nat → Nat) (a : Nat) (hf : ∀ x, f x < 256) : wordAt f a < 2^256 := by
  rw [wordAt_eq]
  exact wordN_lt 32 f a (fun i _ => hf _)

theorem mstore_lt (m : Nat → Nat) (a v : Nat) (hm : ∀ x, m x < 256) : ∀ x, mstore m a v x < 256 := by
  intro x
  unfold mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · exact hm x

theorem mstore_in (m : Nat → Nat) (a v j : Nat) (hj : j < 32) : mstore m a v (a + j) = bt j v := by
  unfold mstore bt
  rw [if_pos (by omega), if_pos hj, show a + 31 - (a + j) = 31 - j by omega]

theorem mstore_out (m : Nat → Nat) (a v x : Nat) (h : x < a ∨ a + 32 ≤ x) : mstore m a v x = m x := by
  unfold mstore
  rw [if_neg (by omega)]

/-! The invariant of a filter. -/

/-- Bounds of a filter: 24 draws from the index i0, then bytes that pass every candidate. -/
structure BOK (B i0 : Nat) : Prop where
  lt : B < 2^256
  hi : ∀ n, n < 32 → 128 ≤ lb B n
  lo : ∀ k, k < 24 → bt k B = i0 + k
  top : ∀ k, 24 ≤ k → k < 32 → bt k B = 255

/-- The pending candidates after r removals: the window, then the memory as it was at the start. -/
def pend (mem0 : Nat → Nat) (s0 r w : Nat) : Nat → Nat := fun t => if t < 32 then bt t w else mem0 (s0 + r + t)

/-- The state of a filter after r removals, for a stream of N bytes at s0 in the memory mem0 and the
    n accepted bytes A. -/
structure LInv (mem0 : Nat → Nat) (s0 N n i0 : Nat) (A : List Nat) (r w : Nat) (mem : Nat → Nat) : Prop where
  wlt : w < 2^256
  bytes : ∀ a, mem a < 256
  far : ∀ a, s0 + r + 32 ≤ a → mem a = mem0 a
  near : ∀ k, 24 ≤ k → k < 32 → mem (s0 + r + k) = bt k w
  low : ∀ a, a < s0 → mem a = mem0 a
  acc : accepted n i0 (lst (pend mem0 s0 r w) 0 (N - r)) = A

/-- The stream is long enough for the accepted bytes. -/
theorem linv_len (mem0 : Nat → Nat) (s0 N n i0 : Nat) (A : List Nat) (r w : Nat) (mem : Nat → Nat)
    (hA : A.length = n) (I : LInv mem0 s0 N n i0 A r w mem) : n ≤ N - r := by
  have := accepted_length_le (lst (pend mem0 s0 r w) 0 (N - r)) n i0
  rw [I.acc, hA, lst_length] at this
  exact this

/-- One removal keeps the invariant. -/
theorem linv_step (B i0 : Nat) (hB : BOK B i0) (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (r w : Nat)
    (mem : Nat → Nat) (hn : 24 ≤ n) (hA : A.length = n) (I : LInv mem0 s0 N n i0 A r w mem) (hF : flg B w ≠ 0) :
    LInv mem0 s0 N n i0 A (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) (mstore mem (s0 + r) w) ∧
      n + 1 ≤ N - r := by
  have hbytes := mstore_lt mem (s0 + r) w I.bytes
  obtain ⟨k, hk, hgt, hby⟩ := nxt_bytes B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) I.wlt hB.hi hF
  have hk24 : k < 24 := by
    apply Classical.byContradiction
    intro c
    have := hB.top k (by omega) hk
    have := bt_lt k w
    omega
  have hlo := hB.lo k hk24
  have hlen := linv_len mem0 s0 N n i0 A r w mem hA I
  -- the bytes of the word read after the store
  have hv : ∀ j, j < 32 → bt j (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) =
      if j < 31 then bt (j + 1) w else mem0 (s0 + r + 32) := by
    intro j hj
    rw [bt_wordAt _ _ j hbytes hj]
    by_cases h : j < 31
    · rw [if_pos h, show s0 + r + 1 + j = s0 + r + (j + 1) by omega, mstore_in _ _ _ _ (by omega)]
    · rw [if_neg h, mstore_out _ _ _ _ (Or.inr (by omega)), I.far _ (by omega)]
      congr 1; omega
  have hP : pend mem0 s0 (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) =
      dl (0 + k) (pend mem0 s0 r w) := by
    funext t
    show (if t < 32 then bt t (nxt B w _) else mem0 (s0 + (r + 1) + t)) =
      if t < 0 + k then (if t < 32 then bt t w else mem0 (s0 + r + t))
      else (if t + 1 < 32 then bt (t + 1) w else mem0 (s0 + r + (t + 1)))
    by_cases h32 : t < 32
    · rw [if_pos h32, hby t h32]
      by_cases hkt : t < k
      · rw [if_pos hkt, if_pos (by omega), if_pos h32]
      · rw [if_neg hkt, if_neg (by omega), hv t h32]
        by_cases h31 : t < 31
        · rw [if_pos h31, if_pos (by omega)]
        · rw [if_neg h31, if_neg (by omega)]
          congr 1; omega
    · rw [if_neg h32, if_neg (by omega), if_neg (by omega)]
      congr 1; omega
  have hacc : accepted n i0 (lst (pend mem0 s0 (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))) 0
      (N - (r + 1))) = A := by
    rw [hP, show N - (r + 1) = N - r - 1 by omega,
      accepted_del (pend mem0 s0 r w) k (N - r - 1) n i0 0
        (by show i0 + k < (if 0 + k < 32 then bt (0 + k) w else _)
            rw [if_pos (by omega), Nat.zero_add]; omega) (by omega),
      show N - r - 1 + 1 = N - r by omega]
    exact I.acc
  have I' : LInv mem0 s0 N n i0 A (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))
      (mstore mem (s0 + r) w) :=
    { wlt := nxt_lt B w _ I.wlt (wordAt_lt _ _ hbytes)
      bytes := hbytes
      far := fun a ha => by rw [mstore_out _ _ _ _ (Or.inr (by omega))]; exact I.far a (by omega)
      near := fun j h1 h2 => by
        rw [hby j h2, if_neg (by omega), bt_wordAt _ _ j hbytes h2]
        rfl
      low := fun a ha => by rw [mstore_out _ _ _ _ (Or.inl (by omega))]; exact I.low a ha
      acc := hacc }
  refine ⟨I', ?_⟩
  have := linv_len mem0 s0 N n i0 A (r + 1) _ _ hA I'
  omega

/-! The loop on its bytes. -/

/-- The test of a filter: flags of the window, and the address of the return block. -/
def tst (B : Nat) : List Op :=
  [.dup 1, .push 32 B, .sub, .dup 2, .and, .push 32 H80, .and, .swap 3, .dup 4, .other 21, .push 2 0x5af3]

/-- One removal. -/
def upd : List Op :=
  [.dup 2, .dup 2, .mstore, .push 1 1, .add, .swap 3, .push 0 0, .other 25, .dup 2, .add, .xor, .dup 4, .mload,
    .dup 3, .xor, .and, .xor]

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

theorem tst_run (E : Env3) (B w ret c : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E (tst B) (.running ⟨w :: ret :: c :: S, mem⟩, m) =
      (.running ⟨0x5af3 :: (if flg B w = 0 then 1 else 0) :: c :: w :: ret :: flg B w :: S, mem⟩, m') := ⟨_, rfl⟩

theorem upd_run (E : Env3) (B c w ret : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E upd (.running ⟨c :: w :: ret :: flg B w :: S, mem⟩, m) =
      (.running ⟨nxt B w (wordAt (mstore mem c w) (wadd 1 c)) :: ret :: wadd 1 c :: S, mstore mem c w⟩, m') :=
  ⟨_, rfl⟩

theorem back_run (E : Env3) (head : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E [.push 2 head] (.running ⟨S, mem⟩, m) = (.running ⟨head :: S, mem⟩, m') := ⟨_, rfl⟩

end

theorem plain_app (P Q : List Op) (hP : ∀ op ∈ P, Plain3 op) (hQ : ∀ op ∈ Q, Plain3 op) :
    ∀ op ∈ P ++ Q, Plain3 op := by
  intro op h
  rcases List.mem_append.mp h with h | h
  · exact hP op h
  · exact hQ op h

theorem plain_push (w v : Nat) (hw : w ≤ 32) (hv : v < 256^w) : ∀ op ∈ [Op.push w v], Plain3 op := by
  intro op h
  rw [List.mem_singleton] at h
  subst h
  exact Or.inl ⟨⟨hw, hv⟩, rfl⟩

theorem tst_plain (B : Nat) (hB : B < 2^256) : ∀ op ∈ tst B, Plain3 op := by
  have e : tst B = [.dup 1] ++ ([.push 32 B] ++
      [.sub, .dup 2, .and, .push 32 H80, .and, .swap 3, .dup 4, .other 21, .push 2 0x5af3]) := rfl
  rw [e]
  exact plain_app _ _ (seg3OK_sound _ (by decide))
    (plain_app _ _ (plain_push 32 B (by decide) (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact hB))
      (seg3OK_sound _ (by decide)))

theorem upd_plain : ∀ op ∈ upd, Plain3 op := seg3OK_sound _ (by decide)

theorem back_plain (head : Nat) (hh : head < 65536) : ∀ op ∈ [Op.push 2 head], Plain3 op :=
  plain_push 2 head (by decide) (by rw [show (256 : Nat)^2 = 65536 by decide]; exact hh)

theorem tst_len (B : Nat) : (assemble (tst B)).length = 77 := by
  simp [assemble, tst, enc, be_length]

theorem upd_len : (assemble upd).length = 18 := by decide

/-- The code of a filter whose loop starts at `head`, and of the return block shared by both. -/
structure LoopAt (E : Env3) (B head : Nat) : Prop where
  hd : E.toEnv.code head = 0x5b
  jh : E.toEnv.jd head = true
  t1 : CodeAt E.toEnv.code (head + 1) ((assemble (tst B)).map UInt8.toNat)
  j1 : E.toEnv.code (head + 78) = 0x57
  u1 : CodeAt E.toEnv.code (head + 78 + 1) ((assemble (upd ++ tst B)).map UInt8.toNat)
  j2 : E.toEnv.code (head + 174) = 0x57
  u2 : CodeAt E.toEnv.code (head + 174 + 1) ((assemble (upd ++ [.push 2 head])).map UInt8.toNat)
  j3 : E.toEnv.code (head + 196) = 0x56
  xd : E.toEnv.code 23283 = 0x5b
  jx : E.toEnv.jd 23283 = true
  xs : CodeAt E.toEnv.code (23283 + 1) ((assemble s23284).map UInt8.toNat)
  xj : E.toEnv.code (23283 + 1 + 4) = 0x56

/-- The return of a filter: cursor and window on the stack. -/
theorem exit_run (E : Env3) (B head : Nat) (L : LoopAt E B head) (σ : Nat) (hσ : E.toEnv.code σ = 0x57)
    (c w ret F : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (mem : Nat → Nat) (rds m : Nat) :
    ∃ m', Reach3 E (.run ⟨σ, 0x5af3 :: 1 :: c :: w :: ret :: F :: S, mem, rds⟩, m)
      (.run ⟨ret, c :: w :: S, mem, rds⟩, m') := by
  have s1 := reach3_step (st3_jumpi_yes E σ 0x5af3 1 (c :: w :: ret :: F :: S) mem rds m hσ (by decide) L.jx)
  have s2 := reach3_step (st3_jumpdest E 23283 (c :: w :: ret :: F :: S) mem rds m L.xd)
  obtain ⟨m3, h3⟩ := r23284 E c w ret F S mem m
  have s3 := reach3_seg E s23284 (seg3OK_sound _ k23284.2.1) (23283 + 1) _ mem rds m _ _ m3 L.xs h3
  rw [k23284.2.2] at s3
  have s4 := reach3_step (st3_jump E (23283 + 1 + 4) ret (c :: w :: S) mem rds m3 L.xj hret)
  exact ⟨m3, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 s4))⟩

/-- From either test of the loop to the return of the filter. `Q` is any property of the number of
    removals and of the window that a removal keeps. -/
theorem loop_runQ (E : Env3) (B head i0 : Nat) (hh : head < 65536) (hB : BOK B i0) (L : LoopAt E B head)
    (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (hn : 24 ≤ n) (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv mem0 s0 N n i0 A r w mem → Q r w → flg B w ≠ 0 →
      Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))) :
    ∀ (d r w : Nat) (mem : Nat → Nat) (m : Nat), N - r ≤ n + d → LInv mem0 s0 N n i0 A r w mem → Q r w →
      ∀ σ, (σ = head + 78 ∨ σ = head + 174) →
        ∃ r' w' mem' m', LInv mem0 s0 N n i0 A r' w' mem' ∧ Q r' w' ∧ flg B w' = 0 ∧
          Reach3 E (.run ⟨σ, 0x5af3 :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S,
              mem, rds⟩, m)
            (.run ⟨ret, (s0 + r') :: w' :: S, mem', rds⟩, m') := by
  have hσc : ∀ σ, (σ = head + 78 ∨ σ = head + 174) → E.toEnv.code σ = 0x57 := by
    rintro σ (rfl | rfl)
    · exact L.j1
    · exact L.j2
  intro d
  induction d with
  | zero =>
    intro r w mem m hd I hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      obtain ⟨m', R⟩ := exit_run E B head L σ (hσc σ hσ) (s0 + r) w ret (flg B w) hret S mem rds m
      exact ⟨r, w, mem, m', I, hq, hF, R⟩
    · have := (linv_step B i0 hB mem0 s0 N n A r w mem hn hA I hF).2
      omega
  | succ d ih =>
    intro r w mem m hd I hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      obtain ⟨m', R⟩ := exit_run E B head L σ (hσc σ hσ) (s0 + r) w ret (flg B w) hret S mem rds m
      exact ⟨r, w, mem, m', I, hq, hF, R⟩
    · obtain ⟨I', hlen⟩ := linv_step B i0 hB mem0 s0 N n A r w mem hn hA I hF
      have hc : wadd 1 (s0 + r) = s0 + r + 1 := by
        show (1 + (s0 + r)) % W = _
        rw [Nat.mod_eq_of_lt (by show 1 + (s0 + r) < 2^256; omega)]
        omega
      rw [if_neg hF]
      obtain ⟨m1, h1⟩ := upd_run E B (s0 + r) w ret S mem m
      rw [hc] at h1
      rcases hσ with rfl | rfl
      · have s1 := reach3_step (st3_jumpi_no E (head + 78) 0x5af3 ((s0 + r) :: w :: ret :: flg B w :: S) mem rds m L.j1)
        obtain ⟨m2, h2⟩ := tst_run E B (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S
          (mstore mem (s0 + r) w) m1
        have s2 := reach3_seg E (upd ++ tst B) (plain_app _ _ upd_plain (tst_plain B hB.lt)) (head + 78 + 1) _ mem
          rds m _ _ m2 L.u1 (by rw [run1_append, h1, h2])
        rw [show (assemble (upd ++ tst B)).length = 95 by
          rw [show assemble (upd ++ tst B) = assemble upd ++ assemble (tst B) from List.flatMap_append,
            List.length_append, upd_len, tst_len], show head + 78 + 1 + 95 = head + 174 by omega] at s2
        obtain ⟨r', w', mem', m', I2, hq2, hz, R⟩ := ih (r + 1) _ _ m2 (by omega) I' (hQ r w mem I hq hF) (head + 174)
          (Or.inr rfl)
        exact ⟨r', w', mem', m', I2, hq2, hz, reach3_trans s1 (reach3_trans s2 R)⟩
      · have s1 := reach3_step (st3_jumpi_no E (head + 174) 0x5af3 ((s0 + r) :: w :: ret :: flg B w :: S) mem rds m L.j2)
        obtain ⟨m2, h2⟩ := back_run E head (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) :: ret ::
          (s0 + r + 1) :: S) (mstore mem (s0 + r) w) m1
        have s2 := reach3_seg E (upd ++ [.push 2 head]) (plain_app _ _ upd_plain (back_plain head hh)) (head + 174 + 1)
          _ mem rds m _ _ m2 L.u2 (by rw [run1_append, h1, h2])
        rw [show (assemble (upd ++ [Op.push 2 head])).length = 21 by
          rw [show assemble (upd ++ [Op.push 2 head]) = assemble upd ++ assemble [Op.push 2 head] from
            List.flatMap_append, List.length_append, upd_len]
          simp [assemble, enc, be_length], show head + 174 + 1 + 21 = head + 196 by omega] at s2
        have s3 := reach3_step (st3_jump E (head + 196) head (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) ::
          ret :: (s0 + r + 1) :: S) (mstore mem (s0 + r) w) rds m2 L.j3 L.jh)
        have s4 := reach3_step (st3_jumpdest E head (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) ::
          ret :: (s0 + r + 1) :: S) (mstore mem (s0 + r) w) rds m2 L.hd)
        obtain ⟨m5, h5⟩ := tst_run E B (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S
          (mstore mem (s0 + r) w) m2
        have s5 := reach3_seg E (tst B) (tst_plain B hB.lt) (head + 1) _ (mstore mem (s0 + r) w) rds m2 _ _ m5 L.t1 h5
        rw [tst_len, show head + 1 + 77 = head + 78 by omega] at s5
        obtain ⟨r', w', mem', m', I2, hq2, hz, R⟩ := ih (r + 1) _ _ m5 (by omega) I' (hQ r w mem I hq hF) (head + 78)
          (Or.inl rfl)
        exact ⟨r', w', mem', m', I2, hq2, hz,
          reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5 R))))⟩

/-- From either test of the loop to the return of the filter. -/
theorem loop_run (E : Env3) (B head i0 : Nat) (hh : head < 65536) (hB : BOK B i0) (L : LoopAt E B head)
    (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (hn : 24 ≤ n) (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) :
    ∀ (d r w : Nat) (mem : Nat → Nat) (m : Nat), N - r ≤ n + d → LInv mem0 s0 N n i0 A r w mem →
      ∀ σ, (σ = head + 78 ∨ σ = head + 174) →
        ∃ r' w' mem' m', LInv mem0 s0 N n i0 A r' w' mem' ∧ flg B w' = 0 ∧
          Reach3 E (.run ⟨σ, 0x5af3 :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S,
              mem, rds⟩, m)
            (.run ⟨ret, (s0 + r') :: w' :: S, mem', rds⟩, m') := by
  intro d r w mem m hd I σ hσ
  obtain ⟨r', w', mem', m', I', _, hz, R⟩ := loop_runQ E B head i0 hh hB L mem0 s0 N n A hn hA hs ret hret S rds
    (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) d r w mem m hd I trivial σ hσ
  exact ⟨r', w', mem', m', I', hz, R⟩

end MLDSA.KS.Rec
