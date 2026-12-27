/- SPDX-License-Identifier: MIT
   L18e: port of the L14c file described below to the host of DFQ87G3 (addresses shifted by tools of L18e:
   X2 pc p -> G3 pc, memory -96, the second helper call of the refill marked: MARK over the length word at
   the slot, `MARK ++ c̃`, output at slot+1848, 64 stored back; one stack item fewer in the absorb).

   L14c: the challenge stage of the host of DFQ87X2 when the first 128 candidates do not supply the 60
   draws, on its bytes: the part before the refill and the part after it. Port of L5h/Pre44.lean to the
   stage of DFQ87X2 (L5k/StageRun87.lean: the generated pieces pStA/pStB, two filters of 32 and 28 draws
   from 196 and 228, `BOKc87`, `LInv87`).

   The two filters run as in `stage_run87`, on the 128 candidates followed by the 64 zero bytes that the
   host writes after them (the calldata reads as zero past its end): a zero passes every bound, so the
   filters end. The cursor of the second filter then lies beyond 19876 (slot + 1956), the place that 60
   draws within the candidates would leave at most, and the stage jumps to the refill at 57830 (pStR).
   After the refill the stage calls the kernel on the polynomial, 2,080 bytes of calldata, and reaches
   the tail (pStPost).

   loop_runQ87, filter_runQ87: a filter with an invariant Q (port of L5f's loop_runQ44).
   pend_step87, zinv_step87: one removal of a filter with bounds `BOKc87` keeps `Rec.ZInv`.
   split32_87: the first 32 draws and the stream of the 28 others.
   stage_pre87: from the entry of the stage (57626) to the entry of the refill.
   stage_post87: from the call of the kernel on a raw challenge (57710) to the entry of the tail. -/
import L18b.StageRun
import MLDSA.KS.Rec.Refill

set_option autoImplicit false

namespace L18e
open L18b
open MLDSA.KS.H87 (M3f M4f M4c M8f SW87 SELW)
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Rec (flg nxt bt_lt nxt_bytes bt_wordAt wordAt_lt pend dl accepted_del lst upd_run back_run plain_app
  upd_plain back_plain upd_len lst_congr lst_length lst_of_list lst_getD accepted_take accepted_zero flg_zero
  ent_run wadd_small wm_lt getD_drop mstore_lt mstore_in mstore_out ZInv zinv_init accepted_zeros wordAt_congr
  wordAt_mstore rm_lt cdOfL_toNat)
open MLDSA.KS.Dec (bt accepted)

/-! The filters with an invariant. -/

/-- From either test of the loop to the return of the filter. `Q` is any property of the number of
    removals and of the window that a removal keeps. -/
theorem loop_runQ87 (E : Env3) (B head i0 c : Nat) (hh : head < 65536) (hB : BOKc87 B i0 c) (L : LoopAt87 E B head)
    (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (hn : c ≤ n) (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv87 mem0 s0 N n i0 A r w mem → Q r w → flg B w ≠ 0 →
      Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))) :
    ∀ (d r w : Nat) (mem : Nat → Nat) (m : Nat), N - r ≤ n + d → LInv87 mem0 s0 N n i0 A r w mem → Q r w →
      ∀ σ, (σ = head + 78 ∨ σ = head + 174) →
        ∃ r' w' mem' m', LInv87 mem0 s0 N n i0 A r' w' mem' ∧ Q r' w' ∧ flg B w' = 0 ∧
          Reach3 E (.run ⟨σ, 0xe553 :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S,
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
      obtain ⟨m', R⟩ := exit_run87 E B head L σ (hσc σ hσ) (s0 + r) w ret (flg B w) hret S mem rds m
      exact ⟨r, w, mem, m', I, hq, hF, R⟩
    · have := (linv_step87 B i0 c hB mem0 s0 N n A r w mem hn hA I hF).2
      omega
  | succ d ih =>
    intro r w mem m hd I hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      obtain ⟨m', R⟩ := exit_run87 E B head L σ (hσc σ hσ) (s0 + r) w ret (flg B w) hret S mem rds m
      exact ⟨r, w, mem, m', I, hq, hF, R⟩
    · obtain ⟨I', hlen⟩ := linv_step87 B i0 c hB mem0 s0 N n A r w mem hn hA I hF
      have hc : wadd 1 (s0 + r) = s0 + r + 1 := by
        show (1 + (s0 + r)) % W = _
        rw [Nat.mod_eq_of_lt (by show 1 + (s0 + r) < 2^256; omega)]
        omega
      rw [if_neg hF]
      obtain ⟨m1, h1⟩ := upd_run E B (s0 + r) w ret S mem m
      rw [hc] at h1
      rcases hσ with rfl | rfl
      · have s1 := reach3_step (st3_jumpi_no E (head + 78) 0xe553 ((s0 + r) :: w :: ret :: flg B w :: S) mem rds m L.j1)
        obtain ⟨m2, h2⟩ := tst87_run E B (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S
          (mstore mem (s0 + r) w) m1
        have s2 := reach3_seg E (Rec.upd ++ tst87 B) (plain_app _ _ upd_plain (tst87_plain B hB.lt)) (head + 78 + 1) _
          mem rds m _ _ m2 L.u1 (by rw [run1_append, h1, h2])
        rw [show (assemble (Rec.upd ++ tst87 B)).length = 95 by
          rw [show assemble (Rec.upd ++ tst87 B) = assemble Rec.upd ++ assemble (tst87 B) from List.flatMap_append,
            List.length_append, upd_len, tst87_len], show head + 78 + 1 + 95 = head + 174 by omega] at s2
        obtain ⟨r', w', mem', m', I2, hq2, hz, R⟩ := ih (r + 1) _ _ m2 (by omega) I' (hQ r w mem I hq hF) (head + 174)
          (Or.inr rfl)
        exact ⟨r', w', mem', m', I2, hq2, hz, reach3_trans s1 (reach3_trans s2 R)⟩
      · have s1 := reach3_step (st3_jumpi_no E (head + 174) 0xe553 ((s0 + r) :: w :: ret :: flg B w :: S) mem rds m L.j2)
        obtain ⟨m2, h2⟩ := back_run E head (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) :: ret ::
          (s0 + r + 1) :: S) (mstore mem (s0 + r) w) m1
        have s2 := reach3_seg E (Rec.upd ++ [.push 2 head]) (plain_app _ _ upd_plain (back_plain head hh))
          (head + 174 + 1) _ mem rds m _ _ m2 L.u2 (by rw [run1_append, h1, h2])
        rw [show (assemble (Rec.upd ++ [Op.push 2 head])).length = 21 by
          rw [show assemble (Rec.upd ++ [Op.push 2 head]) = assemble Rec.upd ++ assemble [Op.push 2 head] from
            List.flatMap_append, List.length_append, upd_len]
          simp [assemble, enc, be_length], show head + 174 + 1 + 21 = head + 196 by omega] at s2
        have s3 := reach3_step (st3_jump E (head + 196) head (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) ::
          ret :: (s0 + r + 1) :: S) (mstore mem (s0 + r) w) rds m2 L.j3 L.jh)
        have s4 := reach3_step (st3_jumpdest E head (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) ::
          ret :: (s0 + r + 1) :: S) (mstore mem (s0 + r) w) rds m2 L.hd)
        obtain ⟨m5, h5⟩ := tst87_run E B (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S
          (mstore mem (s0 + r) w) m2
        have s5 := reach3_seg E (tst87 B) (tst87_plain B hB.lt) (head + 1) _ (mstore mem (s0 + r) w) rds m2 _ _ m5 L.t1 h5
        rw [tst87_len, show head + 1 + 77 = head + 78 by omega] at s5
        obtain ⟨r', w', mem', m', I2, hq2, hz, R⟩ := ih (r + 1) _ _ m5 (by omega) I' (hQ r w mem I hq hF) (head + 78)
          (Or.inl rfl)
        exact ⟨r', w', mem', m', I2, hq2, hz,
          reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5 R))))⟩

/-- One filter with an invariant Q that a removal keeps, from its entry to its return. -/
theorem filter_runQ87 (E : Env3) (B head i0 c ent : Nat) (hh : head < 65536) (hB : BOKc87 B i0 c)
    (L : LoopAt87 E B head) (hent : ent + 1 + 3 = head) (hed : E.toEnv.code ent = 0x5b)
    (hes : CodeAt E.toEnv.code (ent + 1) ((assemble [Op.swap 1, .dup 2, .mload]).map UInt8.toNat))
    (mem0 : Nat → Nat) (hm0 : ∀ a, mem0 a < 256) (s0 N n : Nat) (hn : c ≤ n) (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds m : Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv87 mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem → Q r w →
      flg B w ≠ 0 → Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))))
    (hq0 : Q 0 (wordAt mem0 s0)) :
    ∃ r w mem m', LInv87 mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem ∧ Q r w ∧
      flg B w = 0 ∧
      Reach3 E (.run ⟨ent, s0 :: ret :: S, mem0, rds⟩, m) (.run ⟨ret, (s0 + r) :: w :: S, mem, rds⟩, m') := by
  have s1 := reach3_step (st3_jumpdest E ent (s0 :: ret :: S) mem0 rds m hed)
  obtain ⟨m2, h2⟩ := ent_run E s0 ret S mem0 m
  have s2 := reach3_seg E [Op.swap 1, .dup 2, .mload] (seg3OK_sound _ (by decide)) (ent + 1) _ mem0 rds m _ _ m2 hes h2
  rw [show (assemble [Op.swap 1, .dup 2, .mload]).length = 3 from rfl, hent] at s2
  have s3 := reach3_step (st3_jumpdest E head (wordAt mem0 s0 :: ret :: s0 :: S) mem0 rds m2 L.hd)
  obtain ⟨m4, h4⟩ := tst87_run E B (wordAt mem0 s0) ret s0 S mem0 m2
  have s4 := reach3_seg E (tst87 B) (tst87_plain B hB.lt) (head + 1) _ mem0 rds m2 _ _ m4 L.t1 h4
  rw [tst87_len, show head + 1 + 77 = head + 78 by omega] at s4
  have I0 : LInv87 mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) 0 (wordAt mem0 s0) mem0 :=
    { wlt := wordAt_lt _ _ hm0
      bytes := hm0
      far := fun _ _ => rfl
      low := fun _ _ => rfl
      acc := by
        rw [Nat.sub_zero]
        congr 1
        apply lst_congr
        intro t _ _
        show (if t < 32 then bt t (wordAt mem0 s0) else mem0 (s0 + 0 + t)) = mem0 (s0 + t)
        by_cases h : t < 32
        · rw [if_pos h, bt_wordAt _ _ t hm0 h]
        · rw [if_neg h, Nat.add_zero] }
  obtain ⟨r, w, mem, m', I, hq, hz, R⟩ := loop_runQ87 E B head i0 c hh hB L mem0 s0 N n _ hn hA hs ret hret S rds Q
    hQ N 0 (wordAt mem0 s0) mem0 m4 (by omega) I0 hq0 (head + 78) (Or.inl rfl)
  rw [Nat.add_zero] at R
  exact ⟨r, w, mem, m', I, hq, hz, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 R)))⟩

/-- The byte that a removal deletes stands at a place k < c of the window, above the bound of its draw;
    the pending candidates after the removal are the former ones without it. -/
theorem pend_step87 (B i0 c : Nat) (hB : BOKc87 B i0 c) (mem0 : Nat → Nat) (s0 N n : Nat) (A : List Nat) (r w : Nat)
    (mem : Nat → Nat) (I : LInv87 mem0 s0 N n i0 A r w mem) (hF : flg B w ≠ 0) :
    ∃ k, k < 32 ∧ i0 + k < bt k w ∧
      (∀ j, j < 32 → bt j (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) =
        if j < k then bt j w else if j < 31 then bt (j + 1) w else mem0 (s0 + r + 32)) ∧
      pend mem0 s0 (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) = dl (0 + k) (pend mem0 s0 r w) := by
  have hbytes := mstore_lt mem (s0 + r) w I.bytes
  obtain ⟨k, hk, hgt, hby⟩ := nxt_bytes B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) I.wlt hB.hi hF
  have hkc : k < c := by
    apply Classical.byContradiction
    intro hc
    have := hB.top k (by omega) hk
    have := bt_lt k w
    omega
  have hlo := hB.lo k hkc
  have hv : ∀ j, j < 32 → bt j (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)) =
      if j < 31 then bt (j + 1) w else mem0 (s0 + r + 32) := by
    intro j hj
    rw [bt_wordAt _ _ j hbytes hj]
    by_cases h : j < 31
    · rw [if_pos h, show s0 + r + 1 + j = s0 + r + (j + 1) by omega, mstore_in _ _ _ _ (by omega)]
    · rw [if_neg h, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), I.far _ (by omega)]
      congr 1; omega
  refine ⟨k, hk, by omega, fun j hj => by rw [hby j hj, hv j hj], ?_⟩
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

/-- One removal keeps `ZInv`: a byte above its bound is not one of the zeros. -/
theorem zinv_step87 (B i0 c : Nat) (hB : BOKc87 B i0 c) (mem0 : Nat → Nat) (s0 N N' n : Nat) (A A' : List Nat)
    (r w : Nat) (mem : Nat → Nat) (hg : ∀ t, N' ≤ t → t < N' + 32 → mem0 (s0 + t) = 0)
    (I : LInv87 mem0 s0 N n i0 A r w mem) (Z : ZInv mem0 s0 N' n i0 A' r w) (hF : flg B w ≠ 0) :
    ZInv mem0 s0 N' n i0 A' (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) := by
  obtain ⟨k, hk32, hgt, hby, hP⟩ := pend_step87 B i0 c hB mem0 s0 N n A r w mem I hF
  have hk : k < N' - r := by
    apply Classical.byContradiction
    intro c
    have := Z.zero k (by omega) (by omega)
    omega
  refine ⟨by omega, ?_, ?_⟩
  · intro t h1 h2
    rw [hby t h2, if_neg (by omega)]
    by_cases h31 : t < 31
    · rw [if_pos h31]
      exact Z.zero (t + 1) (by omega) (by omega)
    · rw [if_neg h31, show s0 + r + 32 = s0 + (r + 32) by omega]
      exact hg _ (by omega) (by omega)
  · rw [hP, show N' - (r + 1) = N' - r - 1 by omega,
      accepted_del (pend mem0 s0 r w) k (N' - r - 1) n i0 0
        (by show i0 + k < (if 0 + k < 32 then bt (0 + k) w else _)
            rw [if_pos (by omega), Nat.zero_add]; exact hgt) (by omega),
      show N' - r - 1 + 1 = N' - r by omega]
    exact Z.acc

/-- After the first filter, on the first N bytes of its stream: 32 accepted bytes in the window, then
    the bytes accepted by the 28 other draws from the stream that starts 32 bytes after the cursor. -/
theorem split32_87 (mem0 : Nat → Nat) (s0 r w : Nat) (N : Nat) (hN : r + 32 ≤ N)
    (hb : ∀ k, k < 32 → bt k w ≤ bt k B1) :
    accepted 60 196 (lst (pend mem0 s0 r w) 0 (N - r)) =
      lst (pend mem0 s0 r w) 0 32 ++ accepted 28 228 (lst (fun t => mem0 (s0 + r + 32 + t)) 0 (N - r - 32)) := by
  have e := accepted_take (pend mem0 s0 r w) 32 28 196 0 (N - r - 32) (fun t ht => by
    show (if 0 + t < 32 then bt (0 + t) w else _) ≤ 196 + t
    rw [if_pos (by omega), Nat.zero_add, ← b1_ok.lo t ht]
    exact hb t (by omega))
  rw [show 32 + 28 = 60 from rfl, show 32 + (N - r - 32) = N - r by omega, show 196 + 32 = 228 from rfl,
    show 0 + 32 = 32 from rfl] at e
  have gen : ∀ (len a : Nat), lst (pend mem0 s0 r w) (32 + a) len = lst (fun t => mem0 (s0 + r + 32 + t)) a len := by
    intro len
    induction len with
    | zero => intro a; rfl
    | succ len ih =>
      intro a
      show pend mem0 s0 r w (32 + a) :: lst (pend mem0 s0 r w) (32 + a + 1) len =
        mem0 (s0 + r + 32 + a) :: lst (fun t => mem0 (s0 + r + 32 + t)) (a + 1) len
      rw [show 32 + a + 1 = 32 + (a + 1) by omega, ih (a + 1)]
      congr 1
      show (if 32 + a < 32 then bt (32 + a) w else mem0 (s0 + r + (32 + a))) = _
      rw [if_neg (by omega)]
      congr 1; omega
  rw [e, gen (N - r - 32) 0]

/-! The stage before the refill. -/

/-- The memory at the entry of the refill: the last two words of the record. -/
def rmem87 (mem : Nat → Nat) (w sw : Nat) : Nat → Nat :=
  mstore (mstore mem 20032 (wadd (wxor M3f w) M4c)) 20064 (SW87 (bt 4 sw) (bt 5 sw) (bt 6 sw) (bt 7 sw))

theorem stR87 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T)
    (c w sw sg y4 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hc : 19876 < c) :
    Run E ⟨58153, c :: w :: M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4600 :: 1 :: sg :: helper :: y4 :: S, mem, rds⟩ buf
      ⟨57830, 128 :: fw :: 0x4600 :: 0x800 :: sg :: helper :: y4 :: S, rmem87 mem w sw, rds⟩ buf := by
  have h := pStR E impl helper fw T C c w sw fw 1 sg helper y4 S mem rds buf (by decide)
    (by rw [show wadd 0x4600 0x7a4 = 19876 from rfl, if_pos hc]; decide)
  rw [show wadd 0x4600 0x840 = 20032 from rfl, show wadd 0x4600 0x860 = 20064 from rfl] at h
  exact h

/-- From the call of the kernel on the selector word and the polynomial to the jump into the tail. -/
theorem stage_post87 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (sg y4 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsg : sg + 32 < 2^256) (out2 : List Nat)
    (hc2 : E.toEnv.call fw (readMem (mstore M 19936 SELW) 19936 2080) = some out2) (hl2 : out2.length = 2048) :
    Run E ⟨57710, 0x800 :: fw :: 0x4600 :: 0x800 :: sg :: helper :: y4 :: S, M, rds⟩ buf
      ⟨50815, y4 :: S, tmem E T helper sg (writeMem (mstore M 19936 SELW) 17920 out2), 2048⟩ out2 := by
  have hout : out2.take 0x800 = out2 := List.take_of_length_le (by omega)
  have h := pStPost E impl helper fw T C fw sg helper y4 S M rds buf out2
    (by rw [show wadd 0x4600 0x7e0 = 19936 from rfl, show wadd 0x800 32 = 2080 from rfl]; exact hc2)
    (by rw [hl2]; decide)
  rw [show wadd 0x4600 0x7e0 = 19936 from rfl, wadd_small sg 32 hsg, hout, hl2] at h
  exact h

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

set_option maxHeartbeats 1600000 in
/-- The challenge stage when the first 128 candidates do not supply the 60 draws: from the call of the
    helper on c̃ to the entry of the refill at 57830. The calldata reads as zero past its end, so 64
    zeros follow the candidates. -/
theorem stage_pre87 (E : Env3) (impl helper fw T : Nat) (C : HostCode87G E impl helper fw T) (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (sg y4 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ a, mem a < 256) (h64 : wordAt mem 17920 = 64) (out : List Nat)
    (hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 17952 64) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 60 196 (out.drop 8)).length ≠ 60) (m : Nat) :
    ∃ M m' bb, Reach4 E ((.run ⟨57626, 0x4600 :: fw :: sg :: helper :: y4 :: S, mem, rds⟩, m), buf)
        ((.run ⟨57830, 128 :: fw :: 0x4600 :: 0x800 :: sg :: helper :: y4 :: S, M, 136⟩, m'), bb) ∧
      (∀ a, M a < 256) ∧ ∀ a, (a < 19768 ∨ 20096 ≤ a) → M a = mem a := by
  -- the helper call, the masks
  obtain ⟨m1, RA⟩ := stA87 E impl helper fw T C sg y4 S mem rds buf out hcall hlen m
  obtain ⟨mem2, em2⟩ : ∃ x, x = gmem E mem out := ⟨_, rfl⟩
  rw [← em2] at RA
  have hG : ∀ v ∈ (List.range 64).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat), v < 256 := by
    intro v hv
    obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
    exact UInt8.toNat_lt _
  have hmem2 : ∀ a, mem2 a < 256 := by
    rw [em2]; exact wm_lt _ _ _ (mstore_lt _ _ _ (wm_lt _ _ out (mstore_lt _ _ _ hmem) hbytes)) hG
  have hGl : ((List.range 64).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat)).length = 64 := by simp
  have hstr : ∀ j, j < 136 → mem2 (19768 + j) = out.getD j 0 := by
    intro j hj
    rw [em2, gmem, wm_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      wm_in _ _ _ _ (by omega) (by omega), show 19768 + j - 19768 = j by omega]
  have hfr2 : ∀ a, (a < 19768 ∨ 19968 ≤ a) → mem2 a = mem a := by
    intro a ha
    by_cases hin : 17920 ≤ a ∧ a < 17952
    · obtain ⟨j, rfl, hj⟩ : ∃ j, a = 17920 + j ∧ j < 32 := ⟨a - 17920, by omega, by omega⟩
      rw [em2, gmem, wm_out _ _ _ _ (by rw [hGl]; omega), Rec.mstore_in _ _ _ _ hj, ← h64,
        Rec.bt_wordAt _ _ _ hmem hj]
    · rw [em2, gmem, wm_out _ _ _ _ (by rw [hGl]; omega), Rec.mstore_out _ _ _ _ (by omega),
        wm_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  have hgz : ∀ t, 128 ≤ t → t < 192 → mem2 (19776 + t) = 0 := by
    intro t h1 h2
    rw [em2, gmem, wm_in _ _ _ _ (by omega) (by rw [hGl]; omega)]
    have e : ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD (19776 + t - 19904) 0 =
        (E.toEnv.cd (E.cdsize + (19776 + t - 19904))).toNat := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
      rfl
    rw [e, cdz _ (by omega)]
    rfl
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 19768 := ⟨_, rfl⟩
  rw [← esw] at RA
  -- the first filter, on the candidates and the zeros
  have eS : lst (fun t => mem2 (19776 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (19776 + (0 + t)) = _
    rw [getD_drop, show 19776 + (0 + t) = 19768 + (8 + t) by omega, hstr _ (by omega)]
  have hA : (accepted 60 196 (lst (fun t => mem2 (19776 + t)) 0 192)).length = 60 :=
    accepted_zeros (fun t => mem2 (19776 + t)) 128 60 196 0 (by decide) (fun t h1 h2 => by
      show mem2 (19776 + (0 + t)) = 0
      rw [Nat.zero_add]; exact hgz t h1 h2)
  obtain ⟨r1, w1, mem3, m2, I1, Z1, hz1, R1⟩ := filter_runQ87 E B1 58510 196 32 58506 (by decide) b1_ok
    (loop1_87 E C.l C.jd) rfl (Rec.byteR E 58506 hL C.l 0 91 (bL (0, 91) (by decide)))
    (codeAt_of_slice _ 58506 hL C.l 1 _ k58507.1) mem2 hmem2 19776 192 60 (by decide) (by decide) hA 58021
    (C.jd 58021 (by decide))
    (M4f :: M3f :: 32 :: 0xe329 :: M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4600 :: 1 :: sg :: helper ::
      y4 :: S) 136 m1
    (fun r w => ZInv mem2 19776 128 60 196 (accepted 60 196 (lst (fun t => mem2 (19776 + t)) 0 128)) r w)
    (fun r w mm I Z hF => zinv_step87 B1 196 32 b1_ok mem2 19776 192 128 60 _ _ r w mm
      (fun t a b => hgz t a (by omega)) I Z hF)
    (zinv_init mem2 hmem2 19776 128 60 196 (fun t a b => hgz t a (by omega)))
  rw [eS] at Z1
  have hb1 := (flg_zero B1 w1 I1.wlt b1_ok.hi).mp hz1
  have hr1z : r1 ≤ 128 := Z1.le
  have sp1 := split32_87 mem2 19776 r1 w1 192 (by omega) hb1
  rw [I1.acc] at sp1
  have hl2 : (accepted 28 228 (lst (fun t => mem2 (19776 + r1 + 32 + t)) 0 (160 - r1))).length = 28 := by
    have := congrArg List.length sp1
    rw [hA, List.length_append, lst_length, show 192 - r1 - 32 = 160 - r1 by omega] at this
    omega
  obtain ⟨buf2, R1'⟩ := reach4_of_reach3 E _ _ out R1 (by intro h; cases h)
  -- the first two words of the record
  obtain ⟨m3, RB⟩ := stB87 E impl helper fw T C (19776 + r1) w1 sw 1 sg y4 S mem3 136 buf2 (by omega) m2
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 19968 (wadd (wxor M3f w1) M4f)) 20000
    (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)) := ⟨_, rfl⟩
  rw [← em4] at RB
  have hmem4 : ∀ a, mem4 a < 256 := by rw [em4]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I1.bytes)
  have e42 : ∀ a, 19776 + r1 + 32 ≤ a → a < 19968 → mem4 a = mem2 a := by
    intro a a1 a2
    rw [em4, Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega)), I1.far _ (by omega)]
  have eS2 : ∀ len, len ≤ 160 - r1 → lst (fun t => mem4 (19776 + r1 + 32 + t)) 0 len =
      lst (fun t => mem2 (19776 + r1 + 32 + t)) 0 len := by
    intro len hlen'
    apply lst_congr
    intro t _ ht
    exact e42 _ (by omega) (by omega)
  have hg4 : ∀ t, 96 - r1 ≤ t → t < 96 - r1 + 32 → mem4 (19776 + r1 + 32 + t) = 0 := by
    intro t a1 a2
    rw [e42 _ (by omega) (by omega)]
    have := hgz (r1 + 32 + t) (by omega) (by omega)
    rw [show 19776 + (r1 + 32 + t) = 19776 + r1 + 32 + t by omega] at this
    exact this
  -- the second filter
  obtain ⟨r2, w2, mem5, m4, I2, Z2, hz2, R2⟩ := filter_runQ87 E B2 58717 228 28 58713 (by decide) b2_ok
    (loop2_87 E C.l C.jd) rfl (Rec.byteR E 58506 hL C.l 207 91 (bL (207, 91) (by decide)))
    (codeAt_of_slice _ 58506 hL C.l 208 _ k58714.1) mem4 hmem4 (19776 + r1 + 32) (160 - r1) 28 (by decide)
    (by omega) (by rw [eS2 _ (Nat.le_refl _)]; exact hl2) 0xe329 (C.jd 58153 (by decide))
    (M4c :: sw :: M8f :: M3f :: 128 :: fw :: 0x4600 :: 1 :: sg :: helper :: y4 :: S) 136 m3
    (fun r w => ZInv mem4 (19776 + r1 + 32) (96 - r1) 28 228
      (accepted 28 228 (lst (fun t => mem4 (19776 + r1 + 32 + t)) 0 (96 - r1))) r w)
    (fun r w mm I Z hF => zinv_step87 B2 228 28 b2_ok mem4 (19776 + r1 + 32) (160 - r1) (96 - r1) 28 _ _ r w mm
      hg4 I Z hF)
    (zinv_init mem4 hmem4 (19776 + r1 + 32) (96 - r1) 28 228 hg4)
  have hb2 := (flg_zero B2 w2 I2.wlt b2_ok.hi).mp hz2
  have hr2 : 28 ≤ 160 - r1 - r2 := linv87_len mem4 (19776 + r1 + 32) (160 - r1) 28 228 _ r2 w2 mem5
    (by rw [eS2 _ (Nat.le_refl _)]; exact hl2) I2
  obtain ⟨buf3, R2'⟩ := reach4_of_reach3 E _ _ buf2 R2 (by intro h; cases h)
  -- the cursor lies beyond the place that 60 draws within the candidates would leave
  have hrr : 69 ≤ r1 + r2 := by
    apply Classical.byContradiction
    intro c
    apply hno
    -- the 28 draws of the second filter within the candidates
    have e2 := accepted_take (pend mem4 (19776 + r1 + 32) r2 w2) 28 0 228 0 (96 - r1 - r2 - 28) (fun t ht => by
      show (if 0 + t < 32 then bt (0 + t) w2 else _) ≤ 228 + t
      rw [if_pos (by omega), Nat.zero_add]
      have := hb2 t (by omega)
      rw [b2_ok.lo t ht] at this; exact this)
    rw [show 28 + 0 = 28 from rfl, show 28 + (96 - r1 - r2 - 28) = 96 - r1 - r2 by omega, Z2.acc, accepted_zero,
      List.append_nil, eS2 _ (by omega)] at e2
    -- the 60 draws within the candidates
    have sp := split32_87 mem2 19776 r1 w1 128 (by omega) hb1
    rw [Z1.acc, show 128 - r1 - 32 = 96 - r1 by omega] at sp
    rw [sp, List.length_append, lst_length, e2, lst_length]
  -- the last two words of the record and the test of the cursor
  obtain ⟨m5, RC⟩ := stR87 E impl helper fw T C (19776 + r1 + 32 + r2) w2 sw sg y4 S mem5 136 buf3 (by omega) m4
  refine ⟨_, m5, buf3, reach4_trans RA (reach4_trans R1' (reach4_trans RB (reach4_trans R2' RC))), ?_, ?_⟩
  · unfold rmem87
    exact mstore_lt _ _ _ (mstore_lt _ _ _ I2.bytes)
  · intro a ha
    unfold rmem87
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
    have e5 : mem5 a = mem4 a := by
      rcases ha with h | h
      · exact I2.low a (by omega)
      · exact I2.far a (by omega)
    rw [e5, em4, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
    have e3 : mem3 a = mem2 a := by
      rcases ha with h | h
      · exact I1.low a (by omega)
      · exact I1.far a (by omega)
    rw [e3, hfr2 a (by omega)]

end

end L18e
