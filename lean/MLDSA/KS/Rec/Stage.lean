/- SPDX-License-Identifier: MIT
   The challenge stage of the host of DFQ65X2, on its bytes: from the call
   of the SHAKE helper on c̃ to the jump into the tail.

   The helper returns 136 bytes: eight bytes of signs and 128 candidate
   bytes. Two filters keep the candidates accepted by the 49 draws of
   SampleInBall; four words form the record of 128 bytes that the forward
   kernel replays (Dec/Draw.lean).

   filter_run: one filter, from its entry to its return.
   stage_run: the whole stage when the 128 candidates supply the 49 draws.
   The calldata of the kernel call starts with the selector 0xface6501 and
   is a well-formed record (`DrawOK`) for the accepted bytes
   `accepted 49 207` and the bits of the sign number; the stage then
   stores the addresses and the two words of c̃ that the tail reads, and
   jumps to the tail at 13182. -/
import MLDSA.KS.Rec.Words
import MLDSA.KS.Q.Tail

namespace MLDSA.KS.Rec
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt accepted DrawOK)
open MLDSA.KS.Hint (lb)

/-- Bounds of the first 24 draws: 207, ..., 230. -/
def B1 : Nat := 0xcfd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3e4e5e6ffffffffffffffff

/-- Bounds of the last 25 draws: 231, ..., 255. -/
def B2 : Nat := 0xe7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeffffffffffffffff

theorem b1_ok : BOK B1 207 :=
  ⟨by decide, by decide, by decide, fun k h1 h2 => (by decide : ∀ k, k < 32 → 24 ≤ k → bt k B1 = 255) k h2 h1⟩

theorem b2_ok : BOK B2 231 :=
  ⟨by decide, by decide, by decide, fun k h1 h2 => (by decide : ∀ k, k < 32 → 24 ≤ k → bt k B2 = 255) k h2 h1⟩

/-! Single instructions. -/

theorem st3_call (E : Env3) (pc g a ao an ro rn : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0xfa) (out : List Nat) (hc : E.toEnv.call a (readMem mem ao an) = some out) :
    step3 E (.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩, m) =
      (.run ⟨pc + 1, 1 :: st, writeMem mem ro (out.take rn), out.length⟩, grow (grow m ao an) ro rn) := by
  simp only [step3, ext, h]
  rw [st_call E.toEnv pc g a ao an ro rn st mem rds h out hc]
  rfl

theorem st3_rdsize (E : Env3) (pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat)
    (h : E.toEnv.code pc = 0x3d) :
    step3 E (.run ⟨pc, st, mem, rds⟩, m) = (.run ⟨pc + 1, rds :: st, mem, rds⟩, m) := by
  simp only [step3, ext, h]
  rw [st_rdsize E.toEnv pc st mem rds h]
  rfl

/-- A segment of a region of the code. -/
theorem segR (E : Env3) (base : Nat) (L : List Nat) (hL : CodeAt E.toEnv.code base L) (off : Nat) (P : List Op)
    (n : Nat) (hk : sliceOK L off ((assemble P).map UInt8.toNat) = true ∧ seg3OK P = true ∧ (assemble P).length = n)
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat) (m' : Nat)
    (h : run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Reach3 E (.run ⟨base + off, st, mem, rds⟩, m) (.run ⟨base + off + n, st', mem', rds⟩, m') := by
  have := reach3_seg E P (seg3OK_sound _ hk.2.1) (base + off) st mem rds m st' mem' m'
    (codeAt_of_slice _ base L hL off _ hk.1) h
  rw [hk.2.2] at this
  exact this

/-- One byte of a region of the code. -/
theorem byteR (E : Env3) (base : Nat) (L : List Nat) (hL : CodeAt E.toEnv.code base L) (off b : Nat)
    (h : L.getD off 0 = b ∧ off < L.length) : E.toEnv.code (base + off) = b := by
  rw [hL off h.2, h.1]

/-- The code of the stage, with the address T of the terminal kernel as PUSH32 operand, and its jump
    destinations. -/
structure RecCode (E : Env3) (T : Nat) : Prop where
  a : CodeAt E.toEnv.code 22241 recA
  imm : CodeAt E.toEnv.code 22351 ((assemble [Op.push 32 T]).map UInt8.toNat)
  t : CodeAt E.toEnv.code 22384 recT
  b : CodeAt E.toEnv.code 22435 recB
  c : CodeAt E.toEnv.code 23082 recC
  jd : ∀ p, p ∈ recJD → E.toEnv.jd p = true
  jt : E.toEnv.jd 13182 = true

theorem loop1 (E : Env3) (T : Nat) (C : RecCode E T) : LoopAt E B1 23086 where
  hd := byteR E 23082 recC C.c 4 91 (bC (4, 91) (by decide))
  jh := C.jd 23086 (by decide)
  t1 := codeAt_of_slice _ 23082 recC C.c 5 _ k23087.1
  j1 := byteR E 23082 recC C.c 82 87 (bC (82, 87) (by decide))
  u1 := codeAt_of_slice _ 23082 recC C.c 83 _ k23165.1
  j2 := byteR E 23082 recC C.c 178 87 (bC (178, 87) (by decide))
  u2 := codeAt_of_slice _ 23082 recC C.c 179 _ k23261.1
  j3 := byteR E 23082 recC C.c 200 86 (bC (200, 86) (by decide))
  xd := byteR E 23082 recC C.c 201 91 (bC (201, 91) (by decide))
  jx := C.jd 23283 (by decide)
  xs := codeAt_of_slice _ 23082 recC C.c 202 _ k23284.1
  xj := byteR E 23082 recC C.c 206 86 (bC (206, 86) (by decide))

theorem loop2 (E : Env3) (T : Nat) (C : RecCode E T) : LoopAt E B2 23293 where
  hd := byteR E 23082 recC C.c 211 91 (bC (211, 91) (by decide))
  jh := C.jd 23293 (by decide)
  t1 := codeAt_of_slice _ 23082 recC C.c 212 _ k23294.1
  j1 := byteR E 23082 recC C.c 289 87 (bC (289, 87) (by decide))
  u1 := codeAt_of_slice _ 23082 recC C.c 290 _ k23372.1
  j2 := byteR E 23082 recC C.c 385 87 (bC (385, 87) (by decide))
  u2 := codeAt_of_slice _ 23082 recC C.c 386 _ k23468.1
  j3 := byteR E 23082 recC C.c 407 86 (bC (407, 86) (by decide))
  xd := byteR E 23082 recC C.c 201 91 (bC (201, 91) (by decide))
  jx := C.jd 23283 (by decide)
  xs := codeAt_of_slice _ 23082 recC C.c 202 _ k23284.1
  xj := byteR E 23082 recC C.c 206 86 (bC (206, 86) (by decide))

/-- The selector word of the kernel call. -/
def SEL : Nat := 0xface650100000000000000000000000000000000000000000000000000000000

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

/-- The first two words of the record. -/
theorem rec12_run (E : Env3) (c1 w1 sw fw slot : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E s22599 (.running ⟨c1 :: w1 :: M4a :: M3a :: 24 :: 0x58d8 :: M4b :: sw :: M3b :: 128 :: fw :: slot :: S,
        mem⟩, m) =
      (.running ⟨0x5af9 :: wadd c1 24 :: 0x58d8 :: M4b :: sw :: M3b :: 128 :: fw :: slot :: S,
        mstore (mstore mem (wadd slot 0x800) (wadd (wxor M3a w1) M4a)) (wadd slot 0x820)
          (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8)⟩, m') := ⟨_, rfl⟩

/-- The last two words of the record and the test of the cursor. -/
theorem rec34_run (E : Env3) (c2 w2 sw fw slot ok : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E s22745 (.running ⟨c2 :: w2 :: M4b :: sw :: M3b :: 128 :: fw :: slot :: ok :: S, mem⟩, m) =
      (.running ⟨0x5702 :: 0 :: ok :: 128 :: fw :: slot :: (if wadd slot 0x7a7 < c2 then 1 else 0) :: S,
        mstore (mstore mem (wadd slot 0x840) (wadd (wxor M3b w2) M4b)) (wadd slot 0x860)
          (wor (wand (wor (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) (wmul (bt 5 sw) C2)) M8)
            (wand (wshr 141 sw) C3))⟩, m') := ⟨_, rfl⟩

/-- The selector word and the operands of the kernel call. -/
theorem sel_run (E : Env3) (x0 fw slot : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E s22290 (.running ⟨x0 :: fw :: slot :: S, mem⟩, m) =
      (.running ⟨E.toEnv.gas :: fw :: wadd slot 0x7e0 :: wadd x0 32 :: slot :: S,
        mstore mem (wadd slot 0x7e0) SEL⟩, m') := ⟨_, rfl⟩

theorem ent_run (E : Env3) (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E [Op.swap 1, .dup 2, .mload] (.running ⟨s0 :: ret :: S, mem⟩, m) =
      (.running ⟨wordAt mem s0 :: ret :: s0 :: S, mem⟩, m') := ⟨_, rfl⟩

theorem imm_run (E : Env3) (T : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E [Op.push 32 T] (.running ⟨S, mem⟩, m) = (.running ⟨T :: S, mem⟩, m') := ⟨_, rfl⟩

end

/-- One filter, from its entry to its return: the stream of N bytes at s0 supplies the n draws. `Q` is
    any property of the number of removals and of the window that a removal keeps. -/
theorem filter_runQ (E : Env3) (B head i0 ent : Nat) (hh : head < 65536) (hB : BOK B i0) (L : LoopAt E B head)
    (hent : ent + 1 + 3 = head) (hed : E.toEnv.code ent = 0x5b)
    (hes : CodeAt E.toEnv.code (ent + 1) ((assemble [Op.swap 1, .dup 2, .mload]).map UInt8.toNat))
    (mem0 : Nat → Nat) (hm0 : ∀ a, mem0 a < 256) (s0 N n : Nat) (hn : 24 ≤ n) (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds m : Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem → Q r w →
      flg B w ≠ 0 → Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))))
    (hq0 : Q 0 (wordAt mem0 s0)) :
    ∃ r w mem m', LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem ∧ Q r w ∧
      flg B w = 0 ∧
      Reach3 E (.run ⟨ent, s0 :: ret :: S, mem0, rds⟩, m) (.run ⟨ret, (s0 + r) :: w :: S, mem, rds⟩, m') := by
  have s1 := reach3_step (st3_jumpdest E ent (s0 :: ret :: S) mem0 rds m hed)
  obtain ⟨m2, h2⟩ := ent_run E s0 ret S mem0 m
  have s2 := reach3_seg E [Op.swap 1, .dup 2, .mload] (seg3OK_sound _ (by decide)) (ent + 1) _ mem0 rds m _ _ m2 hes h2
  rw [show (assemble [Op.swap 1, .dup 2, .mload]).length = 3 from rfl, hent] at s2
  have s3 := reach3_step (st3_jumpdest E head (wordAt mem0 s0 :: ret :: s0 :: S) mem0 rds m2 L.hd)
  obtain ⟨m4, h4⟩ := tst_run E B (wordAt mem0 s0) ret s0 S mem0 m2
  have s4 := reach3_seg E (tst B) (tst_plain B hB.lt) (head + 1) _ mem0 rds m2 _ _ m4 L.t1 h4
  rw [tst_len, show head + 1 + 77 = head + 78 by omega] at s4
  have I0 : LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) 0 (wordAt mem0 s0) mem0 :=
    { wlt := wordAt_lt _ _ hm0
      bytes := hm0
      far := fun _ _ => rfl
      near := fun k _ h2 => by rw [bt_wordAt _ _ k hm0 h2]; rfl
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
  obtain ⟨r, w, mem, m', I, hq, hz, R⟩ := loop_runQ E B head i0 hh hB L mem0 s0 N n _ hn hA hs ret hret S rds Q hQ
    N 0 (wordAt mem0 s0) mem0 m4 (by omega) I0 hq0 (head + 78) (Or.inl rfl)
  exact ⟨r, w, mem, m', I, hq, hz, reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 R)))⟩

/-- One filter, from its entry to its return: the stream of N bytes at s0 supplies the n draws. -/
theorem filter_run (E : Env3) (B head i0 ent : Nat) (hh : head < 65536) (hB : BOK B i0) (L : LoopAt E B head)
    (hent : ent + 1 + 3 = head) (hed : E.toEnv.code ent = 0x5b)
    (hes : CodeAt E.toEnv.code (ent + 1) ((assemble [Op.swap 1, .dup 2, .mload]).map UInt8.toNat))
    (mem0 : Nat → Nat) (hm0 : ∀ a, mem0 a < 256) (s0 N n : Nat) (hn : 24 ≤ n) (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds m : Nat) :
    ∃ r w mem m', LInv mem0 s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem ∧ flg B w = 0 ∧
      Reach3 E (.run ⟨ent, s0 :: ret :: S, mem0, rds⟩, m) (.run ⟨ret, (s0 + r) :: w :: S, mem, rds⟩, m') := by
  obtain ⟨r, w, mem, m', I, _, hz, R⟩ := filter_runQ E B head i0 ent hh hB L hent hed hes mem0 hm0 s0 N n hn hs hA ret
    hret S rds m (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) trivial
  exact ⟨r, w, mem, m', I, hz, R⟩

/-! Memory and lists. -/

theorem wadd_small (a b : Nat) (h : a + b < 2^256) : wadd a b = a + b := Nat.mod_eq_of_lt h

theorem getD_lt (o : List Nat) (h : ∀ v ∈ o, v < 256) (i : Nat) : o.getD i 0 < 256 := by
  rw [List.getD_eq_getElem?_getD]
  cases e : o[i]? with
  | none => decide
  | some v => exact h v (List.mem_of_getElem? e)

theorem wm_lt (M : Nat → Nat) (a : Nat) (o : List Nat) (hM : ∀ x, M x < 256) (ho : ∀ v ∈ o, v < 256) :
    ∀ x, writeMem M a o x < 256 := by
  intro x
  unfold writeMem
  split
  · exact getD_lt o ho _
  · exact hM x

theorem getD_drop (l : List Nat) (n i : Nat) : (l.drop n).getD i 0 = l.getD (n + i) 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_drop]

theorem wordAt_mstore (M : Nat → Nat) (a v : Nat) (hv : v < 2^256) : wordAt (mstore M a v) a = v := by
  rw [wordAt_eq, wordN_mstore_in 32 M a v a (Nat.le_refl _) (Nat.le_refl _), show a + 32 - a - 32 = 0 by omega,
    Nat.pow_zero, Nat.div_one, show (256 : Nat)^32 = 2^256 by decide, Nat.mod_eq_of_lt hv]

theorem wordAt_congr (M M' : Nat → Nat) (a : Nat) (h : ∀ j, j < 32 → M (a + j) = M' (a + j)) :
    wordAt M a = wordAt M' a := by
  rw [wordAt_eq, wordAt_eq]
  exact wordN_congr 32 M M' a h

/-- A word given by its 32 bytes. -/
theorem wordAt_bytes (f : Nat → Nat) (a v : Nat) (hv : v < 2^256) (h : ∀ j, j < 32 → f (a + j) = bt j v) :
    wordAt f a = v := by
  rw [wordAt_congr f (mstore f a v) a (fun j hj => by rw [h j hj, mstore_in f a v j hj]), wordAt_mstore f a v hv]

/-! The accepted bytes in the two windows. -/

/-- After the first filter: 24 accepted bytes in its window, and the 25 others are the bytes accepted
    from the memory that follows them. -/
theorem batch1 (mem0 : Nat → Nat) (s0 r w : Nat) (mem : Nat → Nat) (A : List Nat) (hA : A.length = 49)
    (I : LInv mem0 s0 128 49 207 A r w mem) (hz : flg B1 w = 0) :
    r ≤ 79 ∧ (∀ k, k < 32 → bt k w ≤ bt k B1) ∧ (∀ i, i < 24 → A.getD i 0 = bt i w) ∧
      (accepted 25 231 (lst (fun t => mem (s0 + r + 24 + t)) 0 (104 - r))).length = 25 ∧
      ∀ i, i < 25 → A.getD (24 + i) 0 =
        (accepted 25 231 (lst (fun t => mem (s0 + r + 24 + t)) 0 (104 - r))).getD i 0 := by
  have hlen := linv_len mem0 s0 128 49 207 A r w mem hA I
  have hb := (flg_zero B1 w I.wlt b1_ok.hi).mp hz
  have hr : r ≤ 79 := by omega
  have e := accepted_take (pend mem0 s0 r w) 24 25 207 0 (104 - r) (fun t ht => by
    show (if 0 + t < 32 then bt (0 + t) w else _) ≤ 207 + t
    rw [if_pos (by omega), Nat.zero_add, ← b1_ok.lo t ht]
    exact hb t (by omega))
  rw [show 24 + 25 = 49 from rfl, show 24 + (104 - r) = 128 - r by omega, I.acc, show 207 + 24 = 231 from rfl,
    show 0 + 24 = 24 from rfl] at e
  have es : lst (pend mem0 s0 r w) 24 (104 - r) = lst (fun t => mem (s0 + r + 24 + t)) 0 (104 - r) := by
    have gen : ∀ (len a : Nat), lst (pend mem0 s0 r w) (24 + a) len = lst (fun t => mem (s0 + r + 24 + t)) a len := by
      intro len
      induction len with
      | zero => intro a; rfl
      | succ len ih =>
        intro a
        show pend mem0 s0 r w (24 + a) :: lst (pend mem0 s0 r w) (24 + a + 1) len =
          mem (s0 + r + 24 + a) :: lst (fun t => mem (s0 + r + 24 + t)) (a + 1) len
        rw [show 24 + a + 1 = 24 + (a + 1) by omega, ih (a + 1)]
        congr 1
        show (if 24 + a < 32 then bt (24 + a) w else mem0 (s0 + r + (24 + a))) = _
        by_cases h : 24 + a < 32
        · rw [if_pos h, ← I.near (24 + a) (by omega) h]
          congr 1; omega
        · rw [if_neg h, ← I.far (s0 + r + (24 + a)) (by omega)]
          congr 1; omega
    exact gen (104 - r) 0
  rw [es] at e
  have hl : (lst (pend mem0 s0 r w) 0 24).length = 24 := lst_length _ _ _
  refine ⟨hr, hb, ?_, ?_, ?_⟩
  · intro i hi
    rw [e, List.getD_eq_getElem?_getD, List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD,
      lst_getD _ 24 0 i hi, Nat.zero_add]
    show (if i < 32 then bt i w else _) = _
    rw [if_pos (by omega)]
  · have := congrArg List.length e
    rw [hA, List.length_append, hl] at this
    omega
  · intro i _
    rw [e, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), hl, Nat.add_sub_cancel_left,
      ← List.getD_eq_getElem?_getD]

/-- After the second filter: 25 accepted bytes in its window. -/
theorem batch2 (mem0 : Nat → Nat) (s0 N r w : Nat) (mem : Nat → Nat) (A : List Nat) (hA : A.length = 25)
    (I : LInv mem0 s0 N 25 231 A r w mem) (hz : flg B2 w = 0) :
    r + 25 ≤ N ∧ (∀ k, k < 32 → bt k w ≤ bt k B2) ∧ ∀ i, i < 25 → A.getD i 0 = bt i w := by
  have hlen := linv_len mem0 s0 N 25 231 A r w mem hA I
  have hb := (flg_zero B2 w I.wlt b2_ok.hi).mp hz
  have e := accepted_take (pend mem0 s0 r w) 25 0 231 0 (N - r - 25) (fun t ht => by
    show (if 0 + t < 32 then bt (0 + t) w else _) ≤ 231 + t
    rw [if_pos (by omega), Nat.zero_add]
    have := hb t (by omega)
    by_cases h : t < 24
    · rw [b2_ok.lo t h] at this; exact this
    · have := bt_lt t w; omega)
  rw [show 25 + 0 = 25 from rfl, show 25 + (N - r - 25) = N - r by omega, I.acc, accepted_zero, List.append_nil] at e
  refine ⟨by omega, hb, ?_⟩
  intro i hi
  rw [e, lst_getD _ 25 0 i hi, Nat.zero_add]
  show (if i < 32 then bt i w else _) = _
  rw [if_pos (by omega)]

/-! The record. -/

/-- The four words of the record are a well-formed record for the accepted bytes and the sign bits. -/
theorem record_ok (cd : Nat → UInt8) (out : List Nat) (w1 w2 sw : Nat) (hbytes : ∀ v ∈ out, v < 256)
    (hw1 : w1 < 2^256) (hw2 : w2 < 2^256) (hsw : ∀ a, a < 8 → bt a sw = out.getD a 0)
    (A : List Nat) (hA1 : ∀ i, i < 24 → A.getD i 0 = bt i w1) (hA2 : ∀ i, i < 25 → A.getD (24 + i) 0 = bt i w2)
    (hb1 : ∀ k, k < 32 → bt k w1 ≤ bt k B1) (hb2 : ∀ k, k < 32 → bt k w2 ≤ bt k B2)
    (c0 : ∀ i, i < 24 → (cd (32 + i)).toNat = bt i (wadd (wxor M3a w1) M4a))
    (c1 : ∀ i, i < 24 → (cd (64 + i)).toNat =
      bt i (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8))
    (c2 : ∀ i, i < 25 → (cd (96 + i)).toNat = bt i (wadd (wxor M3b w2) M4b))
    (c3 : ∀ i, i < 25 → (cd (128 + i)).toNat =
      bt i (wor (wand (wor (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) (wmul (bt 5 sw) C2)) M8)
        (wand (wshr 141 sw) C3))) :
    ∀ i, i < 49 → DrawOK cd i (A.getD i 0) (sgn8 (fun a => out.getD a 0) / 2^i % 2) := by
  have ht : ∀ a, a < 8 → (fun a => out.getD a 0) a < 256 := fun a _ => getD_lt out hbytes a
  have x1 : ∀ k, k < 32 → (bt k M3a ^^^ bt k w1) + bt k M4a < 256 := by
    intro k hk
    rw [m3a_bt k hk, m4a_bt k hk]
    by_cases h : k < 24
    · have := hb1 k hk
      rw [b1_ok.lo k h] at this
      have := xor3_le (bt k w1) (by omega)
      rw [if_pos h, if_pos h]; omega
    · have := bt_lt k w1
      rw [if_neg h, if_neg h, Nat.zero_xor]; omega
  have x2 : ∀ k, k < 32 → (bt k M3b ^^^ bt k w2) + bt k M4b < 256 := by
    intro k hk
    rw [m3b_bt k hk, m4b_bt k hk]
    by_cases h : k < 21
    · have := hb2 k hk
      rw [b2_ok.lo k (by omega)] at this
      have := xor3_le (bt k w2) (by omega)
      rw [if_pos (by omega), if_pos h]; omega
    · rw [if_neg h, Nat.add_zero]
      by_cases g : k < 25
      · rw [if_pos g]
        exact Nat.xor_lt_two_pow (n := 8) (by decide) (bt_lt k w2)
      · have := bt_lt k w2
        rw [if_neg g, Nat.zero_xor]; exact this
  have i1 := idx_word M3a M4a w1 hw1 (by decide) (by decide) x1
  have i2 := idx_word M3b M4b w2 hw2 (by decide) (by decide) x2
  have b0 := bt_lt 0 sw; have b1 := bt_lt 1 sw; have b2 := bt_lt 2 sw
  have b3 := bt_lt 3 sw; have b4 := bt_lt 4 sw; have b5 := bt_lt 5 sw
  intro i hi
  by_cases h24 : i < 24
  · have hj := hA1 i h24
    have hle := hb1 i (by omega)
    rw [b1_ok.lo i h24] at hle
    refine ⟨?_, by rw [hj]; omega, ?_, by have := Nat.mod_lt (sgn8 (fun a => out.getD a 0) / 2^i) (by decide : 0 < 2); omega⟩
    · rw [if_pos h24, if_pos (by omega), c0 i h24, i1 i (by omega), m3a_bt i (by omega), m4a_bt i (by omega),
        if_pos h24, if_pos h24, hj]
      show _ = (bt i w1 ^^^ 3) + 4
      rw [Nat.xor_comm]
    · rw [if_pos h24, c1 i h24, sign_word _ _ _ b0 b1 b2 i h24]
      congr 1
      have sb := sgn_bit (fun a => out.getD a 0) ht (i / 8) (i % 8) (by omega) (Nat.mod_lt _ (by decide))
      rw [show 8 * (i / 8) + i % 8 = i by omega] at sb
      rw [sb]
      show _ = out.getD (i / 8) 0 / 2^(i % 8) % 2
      by_cases a : i < 8
      · rw [if_pos a, hsw 0 (by decide), show i / 8 = 0 by omega]
      · by_cases b : i < 16
        · rw [if_neg a, if_pos b, hsw 1 (by decide), show i / 8 = 1 by omega]
        · rw [if_neg a, if_neg b, hsw 2 (by decide), show i / 8 = 2 by omega]
  · have hi' : i - 24 < 25 := by omega
    have hj := hA2 (i - 24) hi'
    rw [show 24 + (i - 24) = i by omega] at hj
    have hle := hb2 (i - 24) (by omega)
    refine ⟨?_, ?_, ?_, by have := Nat.mod_lt (sgn8 (fun a => out.getD a 0) / 2^i) (by decide : 0 < 2); omega⟩
    · rw [if_neg h24, show 72 + i = 96 + (i - 24) by omega, c2 (i - 24) hi', i2 (i - 24) (by omega),
        m3b_bt (i - 24) (by omega), m4b_bt (i - 24) (by omega), if_pos hi', hj]
      by_cases h45 : i < 45
      · rw [if_pos h45, if_pos (by omega)]
        show _ = (bt (i - 24) w2 ^^^ 3) + 4
        rw [Nat.xor_comm]
      · rw [if_neg h45, if_neg (by omega), Nat.add_zero]
        show _ = bt (i - 24) w2 ^^^ 3
        rw [Nat.xor_comm]
    · rw [hj]
      by_cases h : i - 24 < 24
      · rw [b2_ok.lo (i - 24) h] at hle; omega
      · have := bt_lt (i - 24) w2; omega
    · rw [if_neg h24, show 104 + i = 128 + (i - 24) by omega, c3 (i - 24) hi', sign_word2 _ _ _ sw b3 b4 b5 (i - 24) hi']
      have sb := sgn_bit (fun a => out.getD a 0) ht (i / 8) (i % 8) (by omega) (Nat.mod_lt _ (by decide))
      rw [show 8 * (i / 8) + i % 8 = i by omega] at sb
      rw [sb]
      show _ = 8 * (out.getD (i / 8) 0 / 2^(i % 8) % 2)
      by_cases h : i - 24 < 24
      · rw [if_pos h, show (i - 24) % 8 = i % 8 by omega]
        congr 1
        by_cases a : i - 24 < 8
        · rw [if_pos a, hsw 3 (by decide), show i / 8 = 3 by omega]
        · by_cases b : i - 24 < 16
          · rw [if_neg a, if_pos b, hsw 4 (by decide), show i / 8 = 4 by omega]
          · rw [if_neg a, if_neg b, hsw 5 (by decide), show i / 8 = 5 by omega]
      · rw [if_neg h, hsw 6 (by decide), show i / 8 = 6 by omega, show i % 8 = 0 by omega, Nat.pow_zero, Nat.div_one]

/-- The memory outside the area of the stage and outside the four words of the tail is unchanged. -/
theorem frame_chain (mem mem1 mem2 mem3 mem4 mem5 mem6 mem7 mem8 : Nat → Nat) (slot r1 r2 : Nat)
    (out out2 zs : List Nat) (W0 W1 W2 W3 S T h c c' : Nat)
    (em1 : mem1 = writeMem mem (slot + 1848) out) (em2 : mem2 = writeMem mem1 (slot + 1984) zs)
    (h3 : ∀ a, (a < slot + 1856 ∨ slot + 1856 + r1 + 32 ≤ a) → mem3 a = mem2 a)
    (em4 : mem4 = mstore (mstore mem3 (slot + 2048) W0) (slot + 2080) W1)
    (h5 : ∀ a, (a < slot + 1856 + r1 + 24 ∨ slot + 1856 + r1 + 24 + r2 + 32 ≤ a) → mem5 a = mem4 a)
    (em6 : mem6 = mstore (mstore mem5 (slot + 2112) W2) (slot + 2144) W3)
    (em7 : mem7 = mstore mem6 (slot + 2016) S) (em8 : mem8 = writeMem mem7 slot out2)
    (hl : out.length = 136) (hz : zs.length = 64) (hl2 : out2.length = 2048) (hr : r1 + r2 ≤ 79) (h1 : 2272 ≤ slot) :
    ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) →
      mstore (mstore (mstore (mstore mem8 0x860 T) 0x880 h) 0x8a0 c) 0x8c0 c' a = mem a := by
  intro a ha1 ha2
  rw [mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega),
    mstore_out _ _ _ _ (by omega), em8, wm_out _ _ _ _ (by omega), em7, mstore_out _ _ _ _ (by omega), em6,
    mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), h5 a (by omega), em4,
    mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), h3 a (by omega), em2,
    wm_out _ _ _ _ (by omega), em1, wm_out _ _ _ _ (by omega)]

/-! The stage. -/

/-- The number written by the eight sign bytes of the helper output. -/
def sgnOf (out : List Nat) : Nat := sgn8 (fun a => out.getD a 0)

/-- The calldata of the kernel call: the selector and a well-formed record for the bytes accepted
    from the candidates `out.drop 8` and the bits of the sign number. -/
def RecOK (K out : List Nat) : Prop :=
  K.length = 160 ∧ (∀ v ∈ K, v < 256) ∧ Dec.selector (cdOfL K) = 0xface6501 ∧
    ∀ i, i < 49 → DrawOK (cdOfL K) i ((accepted 49 207 (out.drop 8)).getD i 0) (sgnOf out / 2^i % 2)

theorem cdOfL_toNat (K : List Nat) (hK : ∀ v ∈ K, v < 256) (x : Nat) : (cdOfL K x).toNat = K.getD x 0 := by
  show (UInt8.ofNat (K.getD x 0)).toNat = _
  rw [u8]
  exact Nat.mod_eq_of_lt (getD_lt K hK x)

theorem rm_lt (M : Nat → Nat) (a n : Nat) (hM : ∀ x, M x < 256) : ∀ v ∈ readMem M a n, v < 256 := by
  intro v hv
  unfold readMem at hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
  exact hM _

set_option maxHeartbeats 1600000 in
/-- The challenge stage: from the call of the helper on c̃ to the jump into the tail, when the first
    128 candidate bytes supply the 49 draws. -/
theorem stage_run (E : Env3) (T : Nat) (hT : T < 2^256) (C : RecCode E T) (slot fw sigoff helper : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h1 : 2272 ≤ slot) (h2 : slot < 2^64) (h3 : sigoff < 2^64)
    (hh : helper < 2^256) (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem mem (slot + 32) 48) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 49 207 (out.drop 8)).length = 49) :
    ∃ K, RecOK K out ∧ ∀ out2, E.toEnv.call fw K = some out2 → out2.length = 2048 → (∀ v ∈ out2, v < 256) →
      ∃ M m', Reach3 E (.run ⟨22241, slot :: fw :: sigoff :: helper :: R, mem, rds⟩, m)
          (.run ⟨13182, R, M, 2048⟩, m') ∧
        (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
        wordAt M 2208 = cdword E.toEnv.cd sigoff ∧ wordAt M 2240 = cdword E.toEnv.cd (sigoff + 16) ∧
        (∀ j, j < 2048 → M (slot + j) = out2.getD j 0) ∧
        ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) → M a = mem a := by
  have a32 : wadd slot 32 = slot + 32 := wadd_small _ _ (by omega)
  have a738 : wadd slot 0x738 = slot + 1848 := wadd_small _ _ (by omega)
  have a740 : wadd slot 0x740 = slot + 1856 := wadd_small _ _ (by omega)
  have a7c0 : wadd slot 0x7c0 = slot + 1984 := wadd_small _ _ (by omega)
  have a7e0 : wadd slot 0x7e0 = slot + 2016 := wadd_small _ _ (by omega)
  have a800 : wadd slot 0x800 = slot + 2048 := wadd_small _ _ (by omega)
  have a820 : wadd slot 0x820 = slot + 2080 := wadd_small _ _ (by omega)
  have a840 : wadd slot 0x840 = slot + 2112 := wadd_small _ _ (by omega)
  have a860 : wadd slot 0x860 = slot + 2144 := wadd_small _ _ (by omega)
  have a7a7 : wadd slot 0x7a7 = slot + 1959 := wadd_small _ _ (by omega)
  have hout : out.take 136 = out := List.take_of_length_le (by omega)
  -- the helper call
  have s1 := reach3_step (st3_jumpdest E 22241 (slot :: fw :: sigoff :: helper :: R) mem rds m
    (byteR E 22241 recA C.a 0 91 (bA (0, 91) (by decide))))
  obtain ⟨m2, e2⟩ := r22242 E slot fw sigoff helper R mem m
  rw [a32, a738] at e2
  have s2 := segR E 22241 recA C.a 1 s22242 _ k22242 _ mem rds m _ _ m2 e2
  have s3 := reach3_step (st3_call E (22241 + 21) E.toEnv.gas helper (slot + 32) 48 (slot + 1848) 136
    ((slot + 1848) :: 128 :: fw :: slot :: 0 :: sigoff :: helper :: R) mem rds m2
    (byteR E 22241 recA C.a 21 250 (bA (21, 250) (by decide))) out hcall)
  rw [hout, hlen] at s3
  obtain ⟨mem1, em1⟩ : ∃ x, x = writeMem mem (slot + 1848) out := ⟨_, rfl⟩
  rw [← em1] at s3
  have hmem1 : ∀ a, mem1 a < 256 := by rw [em1]; exact wm_lt mem _ out hmem hbytes
  obtain ⟨m4, e4⟩ := r22263 E (1 :: (slot + 1848) :: 128 :: fw :: slot :: 0 :: sigoff :: helper :: R) mem1
    (grow (grow m2 (slot + 32) 48) (slot + 1848) 136)
  have s4 := segR E 22241 recA C.a 22 s22263 _ k22263 _ mem1 136 _ _ _ m4 e4
  have s5 := reach3_step (st3_rdsize E (22241 + 24)
    (136 :: 1 :: (slot + 1848) :: 128 :: fw :: slot :: 0 :: sigoff :: helper :: R) mem1 136 m4
    (byteR E 22241 recA C.a 24 61 (bA (24, 61) (by decide))))
  obtain ⟨m6, e6⟩ := r22266 E 136 136 1 (slot + 1848) (128 :: fw :: slot :: 0 :: sigoff :: helper :: R) mem1 m4
  rw [show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by decide] at e6
  have s6 := segR E 22241 recA C.a 25 s22266 _ k22266 _ mem1 136 m4 _ _ m6 e6
  have s7 := reach3_step (st3_jumpi_yes E (22241 + 32) 0x57a3 1
    ((slot + 1848) :: 1 :: 128 :: fw :: slot :: 0 :: sigoff :: helper :: R) mem1 136 m6
    (byteR E 22241 recA C.a 32 87 (bA (32, 87) (by decide))) (by decide) (C.jd 22435 (by decide)))
  -- the zero guard, the word of signs, the first filter
  have s8 := reach3_step (st3_jumpdest E 22435 ((slot + 1848) :: 1 :: 128 :: fw :: slot :: 0 :: sigoff :: helper :: R)
    mem1 136 m6 (byteR E 22435 recB C.b 0 91 (bB (0, 91) (by decide))))
  obtain ⟨m9, e9⟩ := r22436 E (slot + 1848) 1 128 fw slot 0 (sigoff :: helper :: R) mem1 m6
  rw [a740, a7c0] at e9
  obtain ⟨mem2, em2⟩ : ∃ x, x = writeMem mem1 (slot + 1984)
    ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) := ⟨_, rfl⟩
  rw [← em2] at e9
  have hmem2 : ∀ a, mem2 a < 256 := by
    rw [em2]
    refine wm_lt mem1 _ _ hmem1 ?_
    intro v hv
    obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
    exact UInt8.toNat_lt _
  have s9 := segR E 22435 recB C.b 1 s22436 _ k22436 _ mem1 136 m6 _ _ m9 e9
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 (slot + 1848) := ⟨_, rfl⟩
  rw [← esw] at s9
  have s10 := reach3_step (st3_jump E (22435 + 162) 0x5a2a
    ((slot + 1856) :: 0x5846 :: M4a :: M3a :: 24 :: 0x58d8 :: M4b :: sw :: M3b :: 128 :: fw :: slot :: 1 :: sigoff ::
      helper :: R) mem2 136 m9 (byteR E 22435 recB C.b 162 86 (bB (162, 86) (by decide))) (C.jd 23082 (by decide)))
  -- the stream of candidates in memory
  have hstr : ∀ j, j < 136 → mem2 (slot + 1848 + j) = out.getD j 0 := by
    intro j hj
    rw [em2, wm_out _ _ _ _ (Or.inl (by omega)), em1, wm_in _ _ _ _ (by omega) (by omega),
      show slot + 1848 + j - (slot + 1848) = j by omega]
  have eS : lst (fun t => mem2 (slot + 1856 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (slot + 1856 + (0 + t)) = _
    rw [getD_drop, show slot + 1856 + (0 + t) = slot + 1848 + (8 + t) by omega, hstr _ (by omega)]
  obtain ⟨r1, w1, mem3, m11, I1, hz1, R1⟩ := filter_run E B1 23086 207 23082 (by decide) b1_ok (loop1 E T C) rfl
    (byteR E 23082 recC C.c 0 91 (bC (0, 91) (by decide))) (codeAt_of_slice _ 23082 recC C.c 1 _ k23083.1)
    mem2 hmem2 (slot + 1856) 128 49 (by decide) (by omega) (by rw [eS]; exact hno) 0x5846 (C.jd 22598 (by decide))
    (M4a :: M3a :: 24 :: 0x58d8 :: M4b :: sw :: M3b :: 128 :: fw :: slot :: 1 :: sigoff :: helper :: R) 136 m9
  rw [eS] at I1
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1 mem2 (slot + 1856) r1 w1 mem3 _ hno I1 hz1
  -- the first two words of the record, the second filter
  have s11 := reach3_step (st3_jumpdest E 22598 ((slot + 1856 + r1) :: w1 :: M4a :: M3a :: 24 :: 0x58d8 :: M4b :: sw ::
    M3b :: 128 :: fw :: slot :: 1 :: sigoff :: helper :: R) mem3 136 m11
    (byteR E 22435 recB C.b 163 91 (bB (163, 91) (by decide))))
  obtain ⟨m12, e12⟩ := rec12_run E (slot + 1856 + r1) w1 sw fw slot (1 :: sigoff :: helper :: R) mem3 m11
  rw [a800, a820, wadd_small (slot + 1856 + r1) 24 (by omega)] at e12
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 (slot + 2048) (wadd (wxor M3a w1) M4a)) (slot + 2080)
    (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := ⟨_, rfl⟩
  have hmem4 : ∀ a, mem4 a < 256 := by rw [em4]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I1.bytes)
  rw [← em4] at e12
  have s12 := segR E 22435 recB C.b 164 s22599 _ k22599 _ mem3 136 m11 _ _ m12 e12
  have s13 := reach3_step (st3_jump E (22435 + 308) 0x5af9
    ((slot + 1856 + r1 + 24) :: 0x58d8 :: M4b :: sw :: M3b :: 128 :: fw :: slot :: 1 :: sigoff :: helper :: R) mem4 136 m12
    (byteR E 22435 recB C.b 308 86 (bB (308, 86) (by decide))) (C.jd 23289 (by decide)))
  have eS2 : lst (fun t => mem4 (slot + 1856 + r1 + 24 + t)) 0 (104 - r1) =
      lst (fun t => mem3 (slot + 1856 + r1 + 24 + t)) 0 (104 - r1) := by
    apply lst_congr
    intro t _ ht
    show mem4 (slot + 1856 + r1 + 24 + t) = mem3 (slot + 1856 + r1 + 24 + t)
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))]
  obtain ⟨r2, w2, mem5, m14, I2, hz2, R2⟩ := filter_run E B2 23293 231 23289 (by decide) b2_ok (loop2 E T C) rfl
    (byteR E 23082 recC C.c 207 91 (bC (207, 91) (by decide))) (codeAt_of_slice _ 23082 recC C.c 208 _ k23290.1)
    mem4 hmem4 (slot + 1856 + r1 + 24) (104 - r1) 25 (by decide) (by omega) (by rw [eS2]; exact hl2) 0x58d8
    (C.jd 22744 (by decide)) (M4b :: sw :: M3b :: 128 :: fw :: slot :: 1 :: sigoff :: helper :: R) 136 m12
  rw [eS2] at I2
  obtain ⟨hr2, hb2, hA2'⟩ := batch2 mem4 (slot + 1856 + r1 + 24) (104 - r1) r2 w2 mem5 _ hl2 I2 hz2
  -- the last two words of the record
  have s14 := reach3_step (st3_jumpdest E 22744 ((slot + 1856 + r1 + 24 + r2) :: w2 :: M4b :: sw :: M3b :: 128 :: fw ::
    slot :: 1 :: sigoff :: helper :: R) mem5 136 m14 (byteR E 22435 recB C.b 309 91 (bB (309, 91) (by decide))))
  obtain ⟨m15, e15⟩ := rec34_run E (slot + 1856 + r1 + 24 + r2) w2 sw fw slot 1 (sigoff :: helper :: R) mem5 m14
  rw [a840, a860, a7a7, if_neg (show ¬ slot + 1959 < slot + 1856 + r1 + 24 + r2 by omega)] at e15
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 (slot + 2112) (wadd (wxor M3b w2) M4b)) (slot + 2144)
    (wor (wand (wor (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) (wmul (bt 5 sw) C2)) M8) (wand (wshr 141 sw) C3)) :=
    ⟨_, rfl⟩
  have hmem6 : ∀ a, mem6 a < 256 := by rw [em6]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I2.bytes)
  rw [← em6] at e15
  have s15 := segR E 22435 recB C.b 310 s22745 _ k22745 _ mem5 136 m14 _ _ m15 e15
  have s16 := reach3_step (st3_jump E (22435 + 479) 0x5702
    (0 :: 1 :: 128 :: fw :: slot :: 0 :: sigoff :: helper :: R) mem6 136 m15
    (byteR E 22435 recB C.b 479 86 (bB (479, 86) (by decide))) (C.jd 22274 (by decide)))
  -- the two tests, the selector word
  have s17 := reach3_step (st3_jumpdest E 22274 (0 :: 1 :: 128 :: fw :: slot :: 0 :: sigoff :: helper :: R) mem6 136 m15
    (byteR E 22241 recA C.a 33 91 (bA (33, 91) (by decide))))
  obtain ⟨m18, e18⟩ := r22275 E 0 1 (128 :: fw :: slot :: 0 :: sigoff :: helper :: R) mem6 m15
  rw [show (if (1 : Nat) = 0 then 1 else 0) = 0 from rfl] at e18
  have s18 := segR E 22241 recA C.a 34 s22275 _ k22275 _ mem6 136 m15 _ _ m18 e18
  have s19 := reach3_step (st3_jumpi_no E (22241 + 39) 0x5476 (128 :: fw :: slot :: 0 :: sigoff :: helper :: R) mem6 136 m18
    (byteR E 22241 recA C.a 39 87 (bA (39, 87) (by decide))))
  obtain ⟨m20, e20⟩ := r22281 E 128 fw slot 0 (sigoff :: helper :: R) mem6 m18
  have s20 := segR E 22241 recA C.a 40 s22281 _ k22281 _ mem6 136 m18 _ _ m20 e20
  have s21 := reach3_step (st3_jumpi_no E (22241 + 47) 0x5789 (128 :: fw :: slot :: 0x800 :: sigoff :: helper :: R)
    mem6 136 m20 (byteR E 22241 recA C.a 47 87 (bA (47, 87) (by decide))))
  have s22 := reach3_step (st3_jumpdest E (22241 + 48) (128 :: fw :: slot :: 0x800 :: sigoff :: helper :: R) mem6 136 m20
    (byteR E 22241 recA C.a 48 91 (bA (48, 91) (by decide))))
  obtain ⟨m23, e23⟩ := sel_run E 128 fw slot (0x800 :: sigoff :: helper :: R) mem6 m20
  rw [a7e0, show wadd 128 32 = 160 by decide] at e23
  obtain ⟨mem7, em7⟩ : ∃ x, x = mstore mem6 (slot + 2016) SEL := ⟨_, rfl⟩
  have hmem7 : ∀ a, mem7 a < 256 := by rw [em7]; exact mstore_lt _ _ _ hmem6
  rw [← em7] at e23
  have s23 := segR E 22241 recA C.a 49 s22290 _ k22290 _ mem6 136 m20 _ _ m23 e23
  have RA := reach3_trans s1 s2
  replace RA := reach3_trans RA s3
  replace RA := reach3_trans RA s4
  replace RA := reach3_trans RA s5
  replace RA := reach3_trans RA s6
  replace RA := reach3_trans RA s7
  replace RA := reach3_trans RA s8
  replace RA := reach3_trans RA s9
  replace RA := reach3_trans RA s10
  replace RA := reach3_trans RA R1
  replace RA := reach3_trans RA s11
  replace RA := reach3_trans RA s12
  replace RA := reach3_trans RA s13
  replace RA := reach3_trans RA R2
  replace RA := reach3_trans RA s14
  replace RA := reach3_trans RA s15
  replace RA := reach3_trans RA s16
  replace RA := reach3_trans RA s17
  replace RA := reach3_trans RA s18
  replace RA := reach3_trans RA s19
  replace RA := reach3_trans RA s20
  replace RA := reach3_trans RA s21
  replace RA := reach3_trans RA s22
  replace RA := reach3_trans RA s23
  clear s1 s2 s3 s4 s5 s6 s7 s8 s9 s10 R1 s11 s12 s13 R2 s14 s15 s16 s17 s18 s19 s20 s21 s22 s23
  -- the record in memory
  have hfar5 : ∀ a, slot + 2048 ≤ a → mem5 a = mem4 a := fun a ha => I2.far a (by omega)
  have rec0 : ∀ j, j < 32 → mem7 (slot + 2048 + j) = bt j (wadd (wxor M3a w1) M4a) := by
    intro j hj
    rw [em7, mstore_out _ _ _ _ (Or.inr (by omega)), em6, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega), em4, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_in _ _ _ _ hj]
  have rec1 : ∀ j, j < 32 → mem7 (slot + 2080 + j) =
      bt j (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := by
    intro j hj
    rw [em7, mstore_out _ _ _ _ (Or.inr (by omega)), em6, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega), em4, mstore_in _ _ _ _ hj]
  have rec2 : ∀ j, j < 32 → mem7 (slot + 2112 + j) = bt j (wadd (wxor M3b w2) M4b) := by
    intro j hj
    rw [em7, mstore_out _ _ _ _ (Or.inr (by omega)), em6, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_in _ _ _ _ hj]
  have rec3 : ∀ j, j < 32 → mem7 (slot + 2144 + j) =
      bt j (wor (wand (wor (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) (wmul (bt 5 sw) C2)) M8)
        (wand (wshr 141 sw) C3)) := by
    intro j hj
    rw [em7, mstore_out _ _ _ _ (Or.inr (by omega)), em6, mstore_in _ _ _ _ hj]
  have rsel : ∀ j, j < 32 → mem7 (slot + 2016 + j) = bt j SEL := by
    intro j hj
    rw [em7, mstore_in _ _ _ _ hj]
  have hsw : ∀ a, a < 8 → bt a sw = out.getD a 0 := by
    intro a ha
    rw [esw, bt_wordAt _ _ a hmem2 (by omega), hstr a (by omega)]
  have hK : ∀ v ∈ readMem mem7 (slot + 2016) 160, v < 256 := rm_lt mem7 _ _ hmem7
  have kb : ∀ x, x < 160 → (cdOfL (readMem mem7 (slot + 2016) 160) x).toNat = mem7 (slot + 2016 + x) := by
    intro x hx
    rw [cdOfL_toNat _ hK, rm_getD _ _ _ _ hx]
  refine ⟨readMem mem7 (slot + 2016) 160, ⟨rm_length _ _ _, hK, ?_, ?_⟩, ?_⟩
  · -- the selector
    have e : cdword (cdOfL (readMem mem7 (slot + 2016) 160)) 0 = SEL := by
      show wordAt (fun a => (cdOfL (readMem mem7 (slot + 2016) 160) a).toNat) 0 = SEL
      apply wordAt_bytes _ _ _ (by decide)
      intro j hj
      show (cdOfL (readMem mem7 (slot + 2016) 160) (0 + j)).toNat = _
      rw [Nat.zero_add, kb j (by omega), rsel j hj]
    show wshr 224 (cdword (cdOfL (readMem mem7 (slot + 2016) 160)) 0) = 0xface6501
    rw [e]
    decide
  · -- the record
    refine record_ok _ out w1 w2 sw hbytes I1.wlt I2.wlt hsw _ hA1 (fun i hi => by rw [hA2 i hi, hA2' i hi]) hb1 hb2
      ?_ ?_ ?_ ?_
    · intro i hi
      rw [kb _ (by omega), show slot + 2016 + (32 + i) = slot + 2048 + i by omega, rec0 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show slot + 2016 + (64 + i) = slot + 2080 + i by omega, rec1 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show slot + 2016 + (96 + i) = slot + 2112 + i by omega, rec2 i (by omega)]
    · intro i hi
      rw [kb _ (by omega), show slot + 2016 + (128 + i) = slot + 2144 + i by omega, rec3 i (by omega)]
  · -- the kernel call and the stores of the tail
    intro out2 hc2 hl2' hb2'
    have hout2 : out2.take 0x800 = out2 := List.take_of_length_le (by omega)
    have t1 := reach3_step (st3_call E (22241 + 95) E.toEnv.gas fw (slot + 2016) 160 slot 0x800
      (sigoff :: helper :: R) mem7 136 m23 (byteR E 22241 recA C.a 95 250 (bA (95, 250) (by decide))) out2 hc2)
    rw [hout2, hl2'] at t1
    obtain ⟨mem8, em8⟩ : ∃ x, x = writeMem mem7 slot out2 := ⟨_, rfl⟩
    rw [← em8] at t1
    have hmem8 : ∀ a, mem8 a < 256 := by rw [em8]; exact wm_lt mem7 _ out2 hmem7 hb2'
    obtain ⟨n2, f2⟩ := r22337 E (1 :: sigoff :: helper :: R) mem8 (grow (grow m23 (slot + 2016) 160) slot 0x800)
    have t2 := segR E 22241 recA C.a 96 s22337 _ k22337 _ mem8 2048 _ _ _ n2 f2
    have t3 := reach3_step (st3_rdsize E (22241 + 99) (0x800 :: 1 :: sigoff :: helper :: R) mem8 2048 n2
      (byteR E 22241 recA C.a 99 61 (bA (99, 61) (by decide))))
    obtain ⟨n4, f4⟩ := r22341 E 2048 0x800 1 (sigoff :: helper :: R) mem8 n2
    rw [show (if wand (if (2048 : Nat) = 0x800 then 1 else 0) 1 = 0 then 1 else 0) = 0 by decide] at f4
    have t4 := segR E 22241 recA C.a 100 s22341 _ k22341 _ mem8 2048 n2 _ _ n4 f4
    have t5 := reach3_step (st3_jumpi_no E (22241 + 106) 0x5476 (sigoff :: helper :: R) mem8 2048 n4
      (byteR E 22241 recA C.a 106 87 (bA (106, 87) (by decide))))
    obtain ⟨n6, f6⟩ := r22348 E sigoff helper R mem8 n4
    have t6 := segR E 22241 recA C.a 107 s22348 _ k22348 _ mem8 2048 n4 _ _ n6 f6
    obtain ⟨n7, f7⟩ := imm_run E T (helper :: sigoff :: 16 :: R) mem8 n6
    have t7 := reach3_seg E [Op.push 32 T] (plain_push 32 T (by decide)
      (by rw [show (256 : Nat)^32 = 2^256 by decide]; exact hT)) 22351 _ mem8 2048 n6 _ _ n7 C.imm f7
    rw [show (assemble [Op.push 32 T]).length = 33 by simp [assemble, enc, be_length]] at t7
    obtain ⟨n8, f8⟩ := r22384 E T helper sigoff 16 R mem8 n7
    rw [wadd_small sigoff 16 (by omega)] at f8
    have t8 := segR E 22384 recT C.t 0 s22384 _ k22384 _ mem8 2048 n7 _ _ n8 f8
    have t9 := reach3_step (st3_jump E (22384 + 23) 0x337e R
      (mstore (mstore (mstore (mstore mem8 0x860 T) 0x880 helper) 0x8a0 (cdword E.toEnv.cd sigoff)) 0x8c0
        (cdword E.toEnv.cd (sigoff + 16))) 2048 n8 (byteR E 22384 recT C.t 23 86 (bT (23, 86) (by decide))) C.jt)
    have RB := reach3_trans RA t1
    replace RB := reach3_trans RB t2
    replace RB := reach3_trans RB t3
    replace RB := reach3_trans RB t4
    replace RB := reach3_trans RB t5
    replace RB := reach3_trans RB t6
    replace RB := reach3_trans RB t7
    replace RB := reach3_trans RB t8
    replace RB := reach3_trans RB t9
    have c1lt := Hint.cdword_lt E.toEnv.cd sigoff
    have c2lt := Hint.cdword_lt E.toEnv.cd (sigoff + 16)
    refine ⟨_, n8, RB, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · exact mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ hmem8)))
    · rw [wordAt_congr _ (mstore mem8 0x860 T) 2144 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
          mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ hT
    · rw [wordAt_congr _ (mstore (mstore mem8 0x860 T) 0x880 helper) 2176 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ hh
    · rw [wordAt_congr _ (mstore (mstore (mstore mem8 0x860 T) 0x880 helper) 0x8a0 (cdword E.toEnv.cd sigoff)) 2208
        (fun j hj => by rw [mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ c1lt
    · exact wordAt_mstore _ _ _ c2lt
    · intro j hj
      rw [mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)),
        mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)), em8,
        wm_in _ _ _ _ (by omega) (by omega), show slot + j - slot = j by omega]
    · exact frame_chain mem mem1 mem2 mem3 mem4 mem5 mem6 mem7 mem8 slot r1 r2 out out2 _ _ _ _ _ SEL T helper _ _
        em1 em2 (fun a ha => by
          rcases ha with h | h
          · exact I1.low a h
          · exact I1.far a h) em4 (fun a ha => by
          rcases ha with h | h
          · exact I2.low a h
          · exact I2.far a h) em6 em7 em8 hlen (by simp only [List.length_map, List.length_range]) hl2' (by omega) h1

end MLDSA.KS.Rec
