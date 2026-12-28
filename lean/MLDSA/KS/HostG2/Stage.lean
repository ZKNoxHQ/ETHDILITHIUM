/- SPDX-License-Identifier: MIT
   The challenge stage of the host of DFQ65G2, on its bytes (`Rec/Stage.lean` for DFQ65X2): from the call
   of the SHAKE helper on c̃ to the jump into the tail at 52307.

   In DFQ65G2 the helper, the forward kernel and the terminal are the contract itself. The helper call
   writes the marker word 0xface6504 (`markG`) over the length word of c̃ at `slot`, calls with the 80
   bytes from `slot` (the marker word, then the 48 bytes of c̃) and writes the length 48 back.

   stage_runG: the stage when the first 128 candidates supply the 49 draws: the calldata of the kernel
   call is a well-formed record (`RecOK`); after the kernel returns a block the stage stores the
   address of the contract twice (terminal and helper), the two words of c̃, and jumps to the tail. -/
import MLDSA.KS.HostG2.Loop
import MLDSA.KS.HostG2.Paths
import MLDSA.KS.Q.GlueG2

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (bt accepted DrawOK)
open MLDSA.KS.Rec (B1 B2 b1_ok b2_ok segR byteR LoopAtE filter_runE batch1 batch2 record_ok RecOK SEL M3a M4a M3b
  M4b M8 C0 C1 C2 C3 wadd_small wm_lt mstore_lt mstore_in wordAt_mstore wordAt_congr
  wordAt_bytes bt_wordAt rm_lt cdOfL_toNat getD_drop lst lst_congr lst_of_list st3_call st3_rdsize)

theorem loop1G (E : Env3) (impl helper : Nat) (C : HostCodeG E impl helper) : LoopAtE E B1 62200 62397 where
  hd := byteR E 61100 gN C.n 1100 91 (bgN (1100, 91) (by decide))
  jh := C.jd 62200 (by decide)
  t1 := codeAt_of_slice _ 61100 gN C.n 1101 _ kg62201.1
  j1 := byteR E 61100 gN C.n 1178 87 (bgN (1178, 87) (by decide))
  u1 := codeAt_of_slice _ 61100 gN C.n 1179 _ kg62279.1
  j2 := byteR E 61100 gN C.n 1274 87 (bgN (1274, 87) (by decide))
  u2 := codeAt_of_slice _ 61100 gN C.n 1275 _ kg62375.1
  j3 := byteR E 61100 gN C.n 1296 86 (bgN (1296, 86) (by decide))
  xd := byteR E 61100 gN C.n 1297 91 (bgN (1297, 91) (by decide))
  jx := C.jd 62397 (by decide)
  xs := codeAt_of_slice _ 61100 gN C.n 1298 _ kg62398.1
  xj := byteR E 61100 gN C.n 1302 86 (bgN (1302, 86) (by decide))

theorem loop2G (E : Env3) (impl helper : Nat) (C : HostCodeG E impl helper) : LoopAtE E B2 62407 62397 where
  hd := byteR E 61100 gN C.n 1307 91 (bgN (1307, 91) (by decide))
  jh := C.jd 62407 (by decide)
  t1 := codeAt_of_slice _ 61100 gN C.n 1308 _ kg62408.1
  j1 := byteR E 61100 gN C.n 1385 87 (bgN (1385, 87) (by decide))
  u1 := codeAt_of_slice _ 61100 gN C.n 1386 _ kg62486.1
  j2 := byteR E 61100 gN C.n 1481 87 (bgN (1481, 87) (by decide))
  u2 := codeAt_of_slice _ 61100 gN C.n 1482 _ kg62582.1
  j3 := byteR E 61100 gN C.n 1503 86 (bgN (1503, 86) (by decide))
  xd := byteR E 61100 gN C.n 1297 91 (bgN (1297, 91) (by decide))
  jx := C.jd 62397 (by decide)
  xs := codeAt_of_slice _ 61100 gN C.n 1298 _ kg62398.1
  xj := byteR E 61100 gN C.n 1302 86 (bgN (1302, 86) (by decide))

section
attribute [local irreducible] wadd wmul wsub wand wor wxor wshl wshr mstore wordAt cdword writeMem readMem grow

/-- The first two words of the record. -/
theorem rec12G_run (E : Env3) (c1 w1 sw slot : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E sg61670 (.running ⟨c1 :: w1 :: M4a :: M3a :: 24 :: 0xf177 :: M4b :: sw :: M3b :: 128 :: slot :: S,
        mem⟩, m) =
      (.running ⟨0xf3c3 :: wadd c1 24 :: 0xf177 :: M4b :: sw :: M3b :: 128 :: slot :: S,
        mstore (mstore mem (wadd slot 0x800) (wadd (wxor M3a w1) M4a)) (wadd slot 0x820)
          (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8)⟩, m') := ⟨_, rfl⟩

/-- The last two words of the record and the test of the cursor. -/
theorem rec34G_run (E : Env3) (c2 w2 sw slot ok : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E sg61816 (.running ⟨c2 :: w2 :: M4b :: sw :: M3b :: 128 :: slot :: ok :: S, mem⟩, m) =
      (.running ⟨0xefc0 :: 0 :: ok :: 128 :: slot :: (if wadd slot 0x7a7 < c2 then 1 else 0) :: S,
        mstore (mstore mem (wadd slot 0x840) (wadd (wxor M3b w2) M4b)) (wadd slot 0x860)
          (wor (wand (wor (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) (wmul (bt 5 sw) C2)) M8)
            (wand (wshr 141 sw) C3))⟩, m') := ⟨_, rfl⟩

end

/-- The memory outside the area of the stage and outside the four words of the tail is unchanged
    (`Rec.frame_chain` with the marker write and its restoration at `slot`). -/
theorem frame_chainG (mem mem1 mem2 mem3 mem4 mem5 mem6 mem7 mem8 : Nat → Nat) (slot r1 r2 : Nat)
    (zs : List Nat) (W0 W1 W2 W3 S T h c c' : Nat) (out2 : List Nat)
    (h1m : ∀ a, (a < slot ∨ slot + 1984 ≤ a) → mem1 a = mem a) (em2 : mem2 = writeMem mem1 (slot + 1984) zs)
    (h3 : ∀ a, (a < slot + 1856 ∨ slot + 1856 + r1 + 32 ≤ a) → mem3 a = mem2 a)
    (em4 : mem4 = mstore (mstore mem3 (slot + 2048) W0) (slot + 2080) W1)
    (h5 : ∀ a, (a < slot + 1856 + r1 + 24 ∨ slot + 1856 + r1 + 24 + r2 + 32 ≤ a) → mem5 a = mem4 a)
    (em6 : mem6 = mstore (mstore mem5 (slot + 2112) W2) (slot + 2144) W3)
    (em7 : mem7 = mstore mem6 (slot + 2016) S) (em8 : mem8 = writeMem mem7 slot out2)
    (hz : zs.length = 64) (hl2 : out2.length = 2048) (hr : r1 + r2 ≤ 79) (h1 : 2272 ≤ slot) :
    ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) →
      mstore (mstore (mstore (mstore mem8 0x860 T) 0x880 h) 0x8a0 c) 0x8c0 c' a = mem a := by
  intro a ha1 ha2
  rw [mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega),
    mstore_out _ _ _ _ (by omega), em8, wm_out _ _ _ _ (by omega), em7, mstore_out _ _ _ _ (by omega), em6,
    mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), h5 a (by omega), em4,
    mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega), h3 a (by omega), em2,
    wm_out _ _ _ _ (by omega), h1m a (by omega)]

set_option maxHeartbeats 1600000 in
/-- The challenge stage of DFQ65G2: from the call of the helper on c̃ to the jump into the tail, when
    the first 128 candidate bytes supply the 49 draws. -/
theorem stage_runG (E : Env3) (impl helper : Nat) (C : HostCodeG E impl helper) (hjt : E.toEnv.jd 52307 = true)
    (slot sigoff : Nat) (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h1 : 2272 ≤ slot) (h2 : slot < 2^64)
    (h3 : sigoff < 2^64) (hh : helper < 2^256) (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem (mstore mem slot markG) slot 80) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 49 207 (out.drop 8)).length = 49) :
    ∃ K, RecOK K out ∧ ∀ out2, E.toEnv.call helper K = some out2 → out2.length = 2048 → (∀ v ∈ out2, v < 256) →
      ∃ M m', Reach3 E (.run ⟨61307, slot :: sigoff :: helper :: R, mem, rds⟩, m)
          (.run ⟨52307, R, M, 2048⟩, m') ∧
        (∀ a, M a < 256) ∧ wordAt M 2144 = helper ∧ wordAt M 2176 = helper ∧
        wordAt M 2208 = cdword E.toEnv.cd sigoff ∧ wordAt M 2240 = cdword E.toEnv.cd (sigoff + 16) ∧
        (∀ j, j < 2048 → M (slot + j) = out2.getD j 0) ∧
        ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) → M a = mem a := by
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
  -- the marker word and the helper call
  have s1 := reach3_step (st3_jumpdest E 61307 (slot :: sigoff :: helper :: R) mem rds m
    (byteR E 61100 gN C.n 207 91 (bgN (207, 91) (by decide))))
  obtain ⟨m2, e2⟩ := rg61308 E slot sigoff helper R mem m
  rw [a738] at e2
  have s2 := segR E 61100 gN C.n 208 sg61308 _ kg61308 _ mem rds m _ _ m2 e2
  have s3 := reach3_step (st3_call E (61100 + 260) E.toEnv.gas helper slot 80 (slot + 1848) 136
    ((slot + 1848) :: 128 :: slot :: 0 :: sigoff :: helper :: R) (mstore mem slot markG) rds m2
    (byteR E 61100 gN C.n 260 250 (bgN (260, 250) (by decide))) out hcall)
  rw [hout, hlen] at s3
  obtain ⟨mem0, em0⟩ : ∃ x, x = writeMem (mstore mem slot markG) (slot + 1848) out := ⟨_, rfl⟩
  rw [← em0] at s3
  obtain ⟨m4, e4⟩ := rg61361 E 1 (slot + 1848) 128 slot (0 :: sigoff :: helper :: R) mem0
    (grow (grow m2 slot 80) (slot + 1848) 136)
  obtain ⟨mem1, em1⟩ : ∃ x, x = mstore mem0 slot 48 := ⟨_, rfl⟩
  rw [← em1] at e4
  have hmem1 : ∀ a, mem1 a < 256 := by
    rw [em1, em0]; exact mstore_lt _ _ _ (wm_lt _ _ out (mstore_lt _ _ _ hmem) hbytes)
  have h1m : ∀ a, (a < slot ∨ slot + 1984 ≤ a) → mem1 a = mem a := by
    intro a ha
    rw [em1, mstore_out _ _ _ _ (by omega), em0, wm_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]
  have s4 := segR E 61100 gN C.n 261 sg61361 _ kg61361 _ mem0 136 _ _ _ m4 e4
  have s5 := reach3_step (st3_rdsize E (61100 + 267)
    (136 :: 1 :: (slot + 1848) :: 128 :: slot :: 0 :: sigoff :: helper :: R) mem1 136 m4
    (byteR E 61100 gN C.n 267 61 (bgN (267, 61) (by decide))))
  obtain ⟨m6, e6⟩ := rg61368 E 136 136 1 (slot + 1848) (128 :: slot :: 0 :: sigoff :: helper :: R) mem1 m4
  rw [show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by decide] at e6
  have s6 := segR E 61100 gN C.n 268 sg61368 _ kg61368 _ mem1 136 m4 _ _ m6 e6
  have s7 := reach3_step (st3_jumpi_yes E (61100 + 275) 0xf042 1
    ((slot + 1848) :: 1 :: 128 :: slot :: 0 :: sigoff :: helper :: R) mem1 136 m6
    (byteR E 61100 gN C.n 275 87 (bgN (275, 87) (by decide))) (by decide) (C.jd 61506 (by decide)))
  -- the zero guard, the word of signs, the first filter
  have s8 := reach3_step (st3_jumpdest E 61506 ((slot + 1848) :: 1 :: 128 :: slot :: 0 :: sigoff :: helper :: R)
    mem1 136 m6 (byteR E 61100 gN C.n 406 91 (bgN (406, 91) (by decide))))
  obtain ⟨m9, e9⟩ := rg61507 E (slot + 1848) 1 128 slot 0 (sigoff :: helper :: R) mem1 m6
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
  have s9 := segR E 61100 gN C.n 407 sg61507 _ kg61507 _ mem1 136 m6 _ _ m9 e9
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 (slot + 1848) := ⟨_, rfl⟩
  rw [← esw] at s9
  have s10 := reach3_step (st3_jump E (61100 + 568) 0xf2f4
    ((slot + 1856) :: 0xf0e5 :: M4a :: M3a :: 24 :: 0xf177 :: M4b :: sw :: M3b :: 128 :: slot :: 1 :: sigoff ::
      helper :: R) mem2 136 m9 (byteR E 61100 gN C.n 568 86 (bgN (568, 86) (by decide))) (C.jd 62196 (by decide)))
  -- the stream of candidates in memory
  have hstr : ∀ j, j < 136 → mem2 (slot + 1848 + j) = out.getD j 0 := by
    intro j hj
    rw [em2, wm_out _ _ _ _ (Or.inl (by omega)), em1, mstore_out _ _ _ _ (Or.inr (by omega)), em0,
      wm_in _ _ _ _ (by omega) (by omega), show slot + 1848 + j - (slot + 1848) = j by omega]
  have eS : lst (fun t => mem2 (slot + 1856 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (slot + 1856 + (0 + t)) = _
    rw [getD_drop, show slot + 1856 + (0 + t) = slot + 1848 + (8 + t) by omega, hstr _ (by omega)]
  obtain ⟨r1, w1, mem3, m11, I1, hz1, R1⟩ := filter_runE E B1 62200 62397 207 62196 (by decide) (by decide) b1_ok
    (loop1G E impl helper C) rfl (byteR E 61100 gN C.n 1096 91 (bgN (1096, 91) (by decide)))
    (codeAt_of_slice _ 61100 gN C.n 1097 _ kg62197.1)
    mem2 hmem2 (slot + 1856) 128 49 (by decide) (by omega) (by rw [eS]; exact hno) 0xf0e5 (C.jd 61669 (by decide))
    (M4a :: M3a :: 24 :: 0xf177 :: M4b :: sw :: M3b :: 128 :: slot :: 1 :: sigoff :: helper :: R) 136 m9
  rw [eS] at I1
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1 mem2 (slot + 1856) r1 w1 mem3 _ hno I1 hz1
  -- the first two words of the record, the second filter
  have s11 := reach3_step (st3_jumpdest E 61669 ((slot + 1856 + r1) :: w1 :: M4a :: M3a :: 24 :: 0xf177 :: M4b :: sw ::
    M3b :: 128 :: slot :: 1 :: sigoff :: helper :: R) mem3 136 m11
    (byteR E 61100 gN C.n 569 91 (bgN (569, 91) (by decide))))
  obtain ⟨m12, e12⟩ := rec12G_run E (slot + 1856 + r1) w1 sw slot (1 :: sigoff :: helper :: R) mem3 m11
  rw [a800, a820, wadd_small (slot + 1856 + r1) 24 (by omega)] at e12
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 (slot + 2048) (wadd (wxor M3a w1) M4a)) (slot + 2080)
    (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := ⟨_, rfl⟩
  have hmem4 : ∀ a, mem4 a < 256 := by rw [em4]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I1.bytes)
  rw [← em4] at e12
  have s12 := segR E 61100 gN C.n 570 sg61670 _ kg61670 _ mem3 136 m11 _ _ m12 e12
  have s13 := reach3_step (st3_jump E (61100 + 714) 0xf3c3
    ((slot + 1856 + r1 + 24) :: 0xf177 :: M4b :: sw :: M3b :: 128 :: slot :: 1 :: sigoff :: helper :: R) mem4 136 m12
    (byteR E 61100 gN C.n 714 86 (bgN (714, 86) (by decide))) (C.jd 62403 (by decide)))
  have eS2 : lst (fun t => mem4 (slot + 1856 + r1 + 24 + t)) 0 (104 - r1) =
      lst (fun t => mem3 (slot + 1856 + r1 + 24 + t)) 0 (104 - r1) := by
    apply lst_congr
    intro t _ ht
    show mem4 (slot + 1856 + r1 + 24 + t) = mem3 (slot + 1856 + r1 + 24 + t)
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))]
  obtain ⟨r2, w2, mem5, m14, I2, hz2, R2⟩ := filter_runE E B2 62407 62397 231 62403 (by decide) (by decide) b2_ok
    (loop2G E impl helper C) rfl (byteR E 61100 gN C.n 1303 91 (bgN (1303, 91) (by decide)))
    (codeAt_of_slice _ 61100 gN C.n 1304 _ kg62404.1)
    mem4 hmem4 (slot + 1856 + r1 + 24) (104 - r1) 25 (by decide) (by omega) (by rw [eS2]; exact hl2) 0xf177
    (C.jd 61815 (by decide)) (M4b :: sw :: M3b :: 128 :: slot :: 1 :: sigoff :: helper :: R) 136 m12
  rw [eS2] at I2
  obtain ⟨hr2, hb2, hA2'⟩ := batch2 mem4 (slot + 1856 + r1 + 24) (104 - r1) r2 w2 mem5 _ hl2 I2 hz2
  -- the last two words of the record
  have s14 := reach3_step (st3_jumpdest E 61815 ((slot + 1856 + r1 + 24 + r2) :: w2 :: M4b :: sw :: M3b :: 128 ::
    slot :: 1 :: sigoff :: helper :: R) mem5 136 m14 (byteR E 61100 gN C.n 715 91 (bgN (715, 91) (by decide))))
  obtain ⟨m15, e15⟩ := rec34G_run E (slot + 1856 + r1 + 24 + r2) w2 sw slot 1 (sigoff :: helper :: R) mem5 m14
  rw [a840, a860, a7a7, if_neg (show ¬ slot + 1959 < slot + 1856 + r1 + 24 + r2 by omega)] at e15
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 (slot + 2112) (wadd (wxor M3b w2) M4b)) (slot + 2144)
    (wor (wand (wor (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) (wmul (bt 5 sw) C2)) M8) (wand (wshr 141 sw) C3)) :=
    ⟨_, rfl⟩
  have hmem6 : ∀ a, mem6 a < 256 := by rw [em6]; exact mstore_lt _ _ _ (mstore_lt _ _ _ I2.bytes)
  rw [← em6] at e15
  have s15 := segR E 61100 gN C.n 716 sg61816 _ kg61816 _ mem5 136 m14 _ _ m15 e15
  have s16 := reach3_step (st3_jump E (61100 + 885) 0xefc0
    (0 :: 1 :: 128 :: slot :: 0 :: sigoff :: helper :: R) mem6 136 m15
    (byteR E 61100 gN C.n 885 86 (bgN (885, 86) (by decide))) (C.jd 61376 (by decide)))
  -- the two tests, the selector word
  have s17 := reach3_step (st3_jumpdest E 61376 (0 :: 1 :: 128 :: slot :: 0 :: sigoff :: helper :: R) mem6 136 m15
    (byteR E 61100 gN C.n 276 91 (bgN (276, 91) (by decide))))
  obtain ⟨m18, e18⟩ := rg61377 E 0 1 (128 :: slot :: 0 :: sigoff :: helper :: R) mem6 m15
  rw [show (if (1 : Nat) = 0 then 1 else 0) = 0 from rfl] at e18
  have s18 := segR E 61100 gN C.n 277 sg61377 _ kg61377 _ mem6 136 m15 _ _ m18 e18
  have s19 := reach3_step (st3_jumpi_no E (61100 + 282) 0xed36 (128 :: slot :: 0 :: sigoff :: helper :: R) mem6 136 m18
    (byteR E 61100 gN C.n 282 87 (bgN (282, 87) (by decide))))
  obtain ⟨m20, e20⟩ := rg61383 E 128 slot 0 (sigoff :: helper :: R) mem6 m18
  have s20 := segR E 61100 gN C.n 283 sg61383 _ kg61383 _ mem6 136 m18 _ _ m20 e20
  have s21 := reach3_step (st3_jumpi_no E (61100 + 290) 0xf028 (128 :: slot :: 0x800 :: sigoff :: helper :: R)
    mem6 136 m20 (byteR E 61100 gN C.n 290 87 (bgN (290, 87) (by decide))))
  have s22 := reach3_step (st3_jumpdest E (61100 + 291) (128 :: slot :: 0x800 :: sigoff :: helper :: R) mem6 136 m20
    (byteR E 61100 gN C.n 291 91 (bgN (291, 91) (by decide))))
  obtain ⟨m23, e23⟩ := rg61392 E 128 slot 0x800 sigoff helper R mem6 m20
  rw [a7e0, show wadd 128 32 = 160 by decide,
    show (0xface650100000000000000000000000000000000000000000000000000000000 : Nat) = SEL from rfl] at e23
  obtain ⟨mem7, em7⟩ : ∃ x, x = mstore mem6 (slot + 2016) SEL := ⟨_, rfl⟩
  have hmem7 : ∀ a, mem7 a < 256 := by rw [em7]; exact mstore_lt _ _ _ hmem6
  rw [← em7] at e23
  have s23 := segR E 61100 gN C.n 292 sg61392 _ kg61392 _ mem6 136 m20 _ _ m23 e23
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
    have t1 := reach3_step (st3_call E (61100 + 339) E.toEnv.gas helper (slot + 2016) 160 slot 0x800
      (sigoff :: helper :: R) mem7 136 m23 (byteR E 61100 gN C.n 339 250 (bgN (339, 250) (by decide))) out2 hc2)
    rw [hout2, hl2'] at t1
    obtain ⟨mem8, em8⟩ : ∃ x, x = writeMem mem7 slot out2 := ⟨_, rfl⟩
    rw [← em8] at t1
    have hmem8 : ∀ a, mem8 a < 256 := by rw [em8]; exact wm_lt mem7 _ out2 hmem7 hb2'
    obtain ⟨n2, f2⟩ := rg61440 E (1 :: sigoff :: helper :: R) mem8 (grow (grow m23 (slot + 2016) 160) slot 0x800)
    have t2 := segR E 61100 gN C.n 340 sg61440 _ kg61440 _ mem8 2048 _ _ _ n2 f2
    have t3 := reach3_step (st3_rdsize E (61100 + 343) (0x800 :: 1 :: sigoff :: helper :: R) mem8 2048 n2
      (byteR E 61100 gN C.n 343 61 (bgN (343, 61) (by decide))))
    obtain ⟨n4, f4⟩ := rg61444 E 2048 0x800 1 (sigoff :: helper :: R) mem8 n2
    rw [show (if wand (if (2048 : Nat) = 0x800 then 1 else 0) 1 = 0 then 1 else 0) = 0 by decide] at f4
    have t4 := segR E 61100 gN C.n 344 sg61444 _ kg61444 _ mem8 2048 n2 _ _ n4 f4
    have t5 := reach3_step (st3_jumpi_no E (61100 + 350) 0xed36 (sigoff :: helper :: R) mem8 2048 n4
      (byteR E 61100 gN C.n 350 87 (bgN (350, 87) (by decide))))
    obtain ⟨n6, f6⟩ := rg61451 E sigoff helper R mem8 n4
    rw [wadd_small sigoff 16 (by omega)] at f6
    have t6 := segR E 61100 gN C.n 351 sg61451 _ kg61451 _ mem8 2048 n4 _ _ n6 f6
    have t9 := reach3_step (st3_jump E (61100 + 378) 0xcc53 R
      (mstore (mstore (mstore (mstore mem8 0x860 helper) 0x880 helper) 0x8a0 (cdword E.toEnv.cd sigoff)) 0x8c0
        (cdword E.toEnv.cd (sigoff + 16))) 2048 n6 (byteR E 61100 gN C.n 378 86 (bgN (378, 86) (by decide))) hjt)
    have RB := reach3_trans RA t1
    replace RB := reach3_trans RB t2
    replace RB := reach3_trans RB t3
    replace RB := reach3_trans RB t4
    replace RB := reach3_trans RB t5
    replace RB := reach3_trans RB t6
    replace RB := reach3_trans RB t9
    have c1lt := Hint.cdword_lt E.toEnv.cd sigoff
    have c2lt := Hint.cdword_lt E.toEnv.cd (sigoff + 16)
    refine ⟨_, n6, RB, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · exact mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ (mstore_lt _ _ _ hmem8)))
    · rw [wordAt_congr _ (mstore mem8 0x860 helper) 2144 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
          mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ hh
    · rw [wordAt_congr _ (mstore (mstore mem8 0x860 helper) 0x880 helper) 2176 (fun j hj => by
        rw [mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ hh
    · rw [wordAt_congr _ (mstore (mstore (mstore mem8 0x860 helper) 0x880 helper) 0x8a0 (cdword E.toEnv.cd sigoff))
        2208 (fun j hj => by rw [mstore_out _ _ _ _ (Or.inl (by omega))])]
      exact wordAt_mstore _ _ _ c1lt
    · exact wordAt_mstore _ _ _ c2lt
    · intro j hj
      rw [mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)),
        mstore_out _ _ _ _ (Or.inr (by omega)), mstore_out _ _ _ _ (Or.inr (by omega)), em8,
        wm_in _ _ _ _ (by omega) (by omega), show slot + j - slot = j by omega]
    · exact frame_chainG mem mem1 mem2 mem3 mem4 mem5 mem6 mem7 mem8 slot r1 r2 _ _ _ _ _ SEL helper helper _ _ out2
        h1m em2 (fun a ha => by
          rcases ha with h | h
          · exact I1.low a h
          · exact I1.far a h) em4 (fun a ha => by
          rcases ha with h | h
          · exact I2.low a h
          · exact I2.far a h) em6 em7 em8 (by simp only [List.length_map, List.length_range]) hl2' (by omega) h1

end MLDSA.KS.Host
