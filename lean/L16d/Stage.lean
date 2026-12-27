/- SPDX-License-Identifier: MIT
   L16d: the challenge stage of the host of DFS44G3 / DFS44G3C (Draw44S.sol): the call of the helper on c̃,
   the two filters of SampleInBall on the 128 candidate bytes, the record (two words of slot indices and two
   words of sign bits), the size 128, the helper and the first word of the signature, to the tail at 19049.

   loop1S / loop2S: the filters of the image (`LoopAtE3`, heads 49692 and 49899, return block 49889).
   filterS: one filter as a run of Evm4. -/
import L16d.Loop
import MLDSA.KS.Host.Mem
import L16d.HPaths
import L5f.Stage44

set_option autoImplicit false

namespace L16d.H
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Rec (LoopAtE3 tstE3 upd flg nxt LInv lst)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.R44 (B1 B2 b1_ok b2_ok BOKc)

section
variable {E : Env3} {impl helper fw ksz kof : Nat}

theorem loop1S (C : HCode E impl helper fw ksz kof) : LoopAtE3 E B1 49692 49889 where
  hd := byteAt E 48725 hN C.n 967 91 49692 (bN (967, 91) (by decide)) rfl
  jh := C.jd 49692 (by decide)
  t1 := codeAt_of_slice _ 48725 hN C.n 968 _ (by decide +kernel)
  j1 := byteAt E 48725 hN C.n 1045 87 _ (bN (1045, 87) (by decide)) rfl
  u1 := codeAt_of_slice _ 48725 hN C.n 1046 _ (by decide +kernel)
  j2 := byteAt E 48725 hN C.n 1141 87 _ (bN (1141, 87) (by decide)) rfl
  u2 := codeAt_of_slice _ 48725 hN C.n 1142 _ (by decide +kernel)
  j3 := byteAt E 48725 hN C.n 1163 86 _ (bN (1163, 86) (by decide)) rfl
  xd := byteAt E 48725 hN C.n 1164 91 _ (bN (1164, 91) (by decide)) rfl
  jx := C.jd 49889 (by decide)
  xs := codeAt_of_slice _ 48725 hN C.n 1165 _ (by decide +kernel)
  xj := byteAt E 48725 hN C.n 1169 86 _ (bN (1169, 86) (by decide)) rfl

theorem loop2S (C : HCode E impl helper fw ksz kof) : LoopAtE3 E B2 49899 49889 where
  hd := byteAt E 48725 hN C.n 1174 91 49899 (bN (1174, 91) (by decide)) rfl
  jh := C.jd 49899 (by decide)
  t1 := codeAt_of_slice _ 48725 hN C.n 1175 _ (by decide +kernel)
  j1 := byteAt E 48725 hN C.n 1252 87 _ (bN (1252, 87) (by decide)) rfl
  u1 := codeAt_of_slice _ 48725 hN C.n 1253 _ (by decide +kernel)
  j2 := byteAt E 48725 hN C.n 1348 87 _ (bN (1348, 87) (by decide)) rfl
  u2 := codeAt_of_slice _ 48725 hN C.n 1349 _ (by decide +kernel)
  j3 := byteAt E 48725 hN C.n 1370 86 _ (bN (1370, 86) (by decide)) rfl
  xd := byteAt E 48725 hN C.n 1164 91 _ (bN (1164, 91) (by decide)) rfl
  jx := C.jd 49889 (by decide)
  xs := codeAt_of_slice _ 48725 hN C.n 1165 _ (by decide +kernel)
  xj := byteAt E 48725 hN C.n 1169 86 _ (bN (1169, 86) (by decide)) rfl

end

/-! The memory of the stage. -/

abbrev MARK : Nat := 0xface650400000000000000000000000000000000000000000000000000000000

/-- 64 bytes of calldata from its size on (zero bytes when the calldata reads zero past its size). -/
abbrev cdp (E : Env3) : List Nat := (List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat

abbrev sm1 (M0 : Nat → Nat) : Nat → Nat := mstore M0 0xcc0 MARK
abbrev sm2 (E : Env3) (M0 : Nat → Nat) (out : List Nat) : Nat → Nat :=
  writeMem (mstore (writeMem (sm1 M0) 0x33f8 (out.take 136)) 0xcc0 32) 0x3480 (cdp E)

/-- A record word: the slot index of each draw (rotation of the byte by two bits, xor 3). -/
abbrev recW (w : Nat) : Nat :=
  wxor (wor (wand (wshl 2 w) 0xfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfcfc)
    (wand (wshr 6 w) 0x303030303030303030303030303030303030303030303030303030303030303))
    0x303030303030303030303030303030303030303030303030303030303030303

/-- The two words of sign bits: bytes 0, 1, 2 (draws 0 to 23) and 3, 4 (draws 24 to 38) of the helper output. -/
abbrev sgn1 (o : List Nat) : Nat :=
  wand (wor (wor (wmul (o.getD 0 0) 0x804020100804020100000000000000000000000000000000000000000000000)
    (wmul (o.getD 1 0) 0x80402010080402010000000000000000000000000000000))
    (wmul (o.getD 2 0) 0x8040201008040201000000000000000)) 0x808080808080808080808080808080808080808080808080000000000000000
abbrev sgn2 (o : List Nat) : Nat :=
  wand (wor (wmul (o.getD 3 0) 0x804020100804020100000000000000000000000000000000000000000000000)
    (wmul (o.getD 4 0) 0x80402010080402010000000000000000000000000000000)) 0x808080808080808080808080808080800000000000000000000000000000000

theorem e738 : wadd 0x2cc0 0x738 = 0x33f8 := by decide
theorem e740 : wadd 0x2cc0 0x740 = 0x3400 := by decide
theorem e7c0 : wadd 0x2cc0 0x7c0 = 0x3480 := by decide
theorem e800 : wadd 0x2cc0 0x800 = 0x34c0 := by decide
theorem e820 : wadd 0x2cc0 0x820 = 0x34e0 := by decide
theorem e840 : wadd 0x2cc0 0x840 = 0x3500 := by decide
theorem e860 : wadd 0x2cc0 0x860 = 0x3520 := by decide
theorem e7b1 : wadd 0x2cc0 0x7b1 = 0x3471 := by decide

theorem sm2_bytes (E : Env3) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (out : List Nat) (hb : ∀ v ∈ out, v < 256) :
    ∀ a, sm2 E M0 out a < 256 := by
  apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => UInt8.toNat_lt _))
  apply Rec.mstore_lt
  apply Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hM0) (Host.take_lt _ _ hb)

theorem sm2_stream (E : Env3) (M0 : Nat → Nat) (out : List Nat) (hl : out.length = 136) :
    lst (fun t => sm2 E M0 out (0x3400 + t)) 0 128 = out.drop 8 := by
  have h := Rec.lst_of_list (fun t => sm2 E M0 out (0x3400 + t)) (out.drop 8) 0 (by
    intro t ht
    rw [List.length_drop, hl] at ht
    simp only [sm2, sm1]
    rw [Nat.zero_add, Rec.getD_drop]
    memr
    congr 1
    omega)
  rwa [List.length_drop, hl] at h

/-- The sign word read by the stage: its bytes are those of the helper output. -/
theorem sm2_sw (E : Env3) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (out : List Nat) (hb : ∀ v ∈ out, v < 256)
    (hl : out.length = 136) (k : Nat) (hk : k < 32) :
    (if k < 32 then wordAt (sm2 E M0 out) 0x33f8 / 256 ^ (31 - k) % 256 else 0) = out.getD k 0 := by
  show bt k (wordAt (sm2 E M0 out) 0x33f8) = _
  rw [Rec.bt_wordAt _ _ k (sm2_bytes E M0 hM0 out hb) hk]
  simp only [sm2, sm1]
  memr

/-- What the tail finds in memory at 19049: the memory of the host before the stage outside the area of the
    stage, the size 128, the helper and the first word of c̃ at 2144, 2176, 2208, and the record: the window
    words w1, w2 that the two filters leave (their first 24 and 15 bytes are the 39 draws of SampleInBall on
    the candidates `out.drop 8`), as slot indices at 13504 and 13568, and the sign words at 13536 and 13600. -/
structure AtTail (E : Env3) (helper sg : Nat) (M0 : Nat → Nat) (out : List Nat) (M : Nat → Nat) : Prop where
  bytes : ∀ a, M a < 256
  frame : ∀ a, (a < 0x860 ∨ 0x8c0 ≤ a) → (a < 0xcc0 ∨ 0xce0 ≤ a) → (a < 0x33f8 ∨ 0x3540 ≤ a) → M a = M0 a
  size : wordAt M 0x860 = 128
  hlp : wordAt M 0x880 = helper
  ct0 : wordAt M 0x8a0 = cdword E.toEnv.cd sg
  draws : ∃ w1 w2, w1 < 2^256 ∧ w2 < 2^256 ∧ (∀ k, k < 32 → bt k w1 ≤ bt k B1) ∧ (∀ k, k < 32 → bt k w2 ≤ bt k B2) ∧
    (∀ i, i < 24 → (accepted 39 217 (out.drop 8)).getD i 0 = bt i w1) ∧
    (∀ i, i < 15 → (accepted 39 217 (out.drop 8)).getD (24 + i) 0 = bt i w2) ∧
    wordAt M 0x34c0 = recW w1 ∧ wordAt M 0x34e0 = sgn1 out ∧ wordAt M 0x3500 = recW w2 ∧ wordAt M 0x3520 = sgn2 out

end L16d.H

namespace L16d.H
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Rec (LoopAtE3 flg LInv lst)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.R44 (B1 B2 b1_ok b2_ok batch1_44 batch2_44)
open L16d.Loop (clampM clampM_hi loopR_of filter_headR)

abbrev K3 : Nat := 0x303030303030303030303030303030303030303030303030303030303030303
abbrev K8 : Nat := 0x808080808080808080808080808080800000000000000000000000000000000

abbrev bS (k sw : Nat) : Nat := if k < 32 then sw / 256 ^ (31 - k) % 256 else 0
abbrev sgnW1 (sw : Nat) : Nat :=
  wand (wor (wor (wmul (bS 0 sw) 0x804020100804020100000000000000000000000000000000000000000000000)
    (wmul (bS 1 sw) 0x80402010080402010000000000000000000000000000000))
    (wmul (bS 2 sw) 0x8040201008040201000000000000000)) 0x808080808080808080808080808080808080808080808080000000000000000
abbrev sgnW2 (sw : Nat) : Nat :=
  wand (wor (wmul (bS 3 sw) 0x804020100804020100000000000000000000000000000000000000000000000)
    (wmul (bS 4 sw) 0x80402010080402010000000000000000000000000000000)) 0x808080808080808080808080808080800000000000000000000000000000000

theorem recW_lt (w : Nat) : recW w < 2^256 := by
  unfold recW wxor wor wand
  apply Nat.xor_lt_two_pow _ (by decide)
  apply Nat.or_lt_two_pow
  · exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)
  · exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)

theorem wand_lt (a b : Nat) (hb : b < 2^256) : wand a b < 2^256 := Nat.lt_of_le_of_lt Nat.and_le_right hb

theorem wa_out (M : Nat → Nat) (a b v : Nat) (h : a + 32 ≤ b ∨ b + 32 ≤ a) : wordAt (mstore M b v) a = wordAt M a :=
  Rec.wordAt_congr _ _ a (fun j hj => Rec.mstore_out _ _ _ _ (by omega))

theorem lst_eq (f g : Nat → Nat) (len : Nat) (h : ∀ t, t < len → f t = g t) : lst f 0 len = lst g 0 len :=
  Rec.lst_congr f g len 0 (fun t _ h2 => h t (by omega))

set_option maxHeartbeats 4000000 in
/-- **The challenge stage** from the call of the helper on c̃ to the jump into the tail, when the first block
    of 136 bytes supplies the 39 draws. -/
theorem stage_run (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (sg y2 y3 : Nat)
    (S : List Nat) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (rds : Nat) (buf : List Nat) (out : List Nat)
    (hc : E.toEnv.call helper (readMem (sm1 M0) 0xcc0 64) = some out) (hl : out.length = 136)
    (hb : ∀ v ∈ out, v < 256) (hno : (accepted 39 217 (out.drop 8)).length = 39) :
    ∃ M, AtTail E helper sg M0 out M ∧
      Run E ⟨48910, 0x2cc0 :: helper :: sg :: 0xfdb52ce7 :: y2 :: y3 :: S, M0, rds⟩ buf
        ⟨19049, 0xfdb52ce7 :: y2 :: y3 :: S, M, 136⟩ out := by
  have r0 := pSt0 E impl helper fw ksz kof C helper sg y2 y3 S M0 rds buf out hc (by rw [hl]; decide)
  rw [e738, e740, e7c0, hl] at r0
  have hb2 := sm2_bytes E M0 hM0 out hb
  -- the first filter
  have hA : (accepted 39 217 (lst (fun t => sm2 E M0 out (0x3400 + t)) 0 128)).length = 39 := by
    rw [sm2_stream E M0 out hl]; exact hno
  obtain ⟨r1, w1, mem1, I1, low1, -, hz1, R1⟩ := filter_headR E B1 49692 49889 (49692 + 78) (49692 + 174) 217 24 b1_ok
    (loopR_of E B1 49692 49889 b1_ok.lt (by decide) (by decide) (loop1S C)) 0 (sm2 E M0 out) (fun a _ => hb2 a)
    0x3400 128 39 (by omega) (by decide) (by decide) hA 49144 (C.jd 49144 (by decide))
    (K3 :: 24 :: 0xc0b7 :: wordAt (sm2 E M0 out) 0x33f8 :: K8 :: K3 :: wand (if 136 = 136 then 1 else 0) 1 :: 0x2cc0 ::
      128 :: helper :: sg :: 0xfdb52ce7 :: y2 :: y3 :: S) 136 out
    (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) trivial
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1_44 _ _ _ _ _ _ hA I1 hz1
  have r2 := pStA E impl helper fw ksz kof C (0x3400 + r1) w1 (wordAt (sm2 E M0 out) 0x33f8)
    (wand (if 136 = 136 then 1 else 0) 1) helper sg y2 y3 S mem1 136 out
  rw [e800, e820, Rec.wadd_small _ _ (by omega)] at r2
  have R := run_trans r0 (run_trans R1 r2)
  have m1b : ∀ a, mem1 a < 256 := fun a => by rw [← clampM_hi 0 mem1 a (Nat.zero_le _)]; exact I1.bytes a
  generalize hsw : wordAt (sm2 E M0 out) 0x33f8 = sw at R
  -- the second filter
  have hM3 : ∀ a, mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw) a < 256 :=
    Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ m1b)
  have eq2 : lst (fun t => mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw) (0x3400 + r1 + 24 + t)) 0 (104 - r1) =
      lst (fun t => clampM 0 mem1 (0x3400 + r1 + 24 + t)) 0 (104 - r1) := by
    apply lst_eq
    intro t ht
    rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega)),
      clampM_hi 0 mem1 _ (Nat.zero_le _)]
  have hA2' := hl2
  rw [← eq2] at hA2'
  obtain ⟨r2, w2, mem2, I2, low2, -, hz2, R2⟩ := filter_headR E B2 49899 49889 (49899 + 78) (49899 + 174) 241 15 b2_ok
    (loopR_of E B2 49899 49889 b2_ok.lt (by decide) (by decide) (loop2S C)) 0
    (mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw)) (fun a _ => hM3 a)
    (0x3400 + r1 + 24) (104 - r1) 15 (by omega) (Nat.le_refl _) (by omega) hA2' 49335 (C.jd 49335 (by decide))
    (sw :: K8 :: K3 :: wand (if 136 = 136 then 1 else 0) 1 :: 0x2cc0 :: 128 :: helper :: sg :: 0xfdb52ce7 :: y2 :: y3 :: S)
    136 out (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) trivial
  obtain ⟨hr2, hb2', hA2b⟩ := batch2_44 _ _ _ _ _ _ _ hA2' I2 hz2
  have r3 := pStB E impl helper fw ksz kof C (0x3400 + r1 + 24 + r2) w2 sw (wand (if 136 = 136 then 1 else 0) 1) helper sg
    y2 y3 S mem2 136 out (by decide) (by rw [e7b1, if_neg (by omega)])
  rw [e840, e860] at r3
  have RR := run_trans R (run_trans R2 r3)
  have m2b : ∀ a, mem2 a < 256 := fun a => by rw [← clampM_hi 0 mem2 a (Nat.zero_le _)]; exact I2.bytes a
  -- frames of the filters
  have f1 : ∀ a, (a < 0x3400 ∨ 0x3480 ≤ a) → mem1 a = sm2 E M0 out a := by
    intro a ha
    rcases ha with ha | ha
    · exact low1 a ha
    · have := I1.far a (by omega)
      rwa [clampM_hi 0 _ a (Nat.zero_le _), clampM_hi 0 _ a (Nat.zero_le _)] at this
  have f2 : ∀ a, (a < 0x3400 + r1 + 24 ∨ 0x34c0 ≤ a) →
      mem2 a = mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw) a := by
    intro a ha
    rcases ha with ha | ha
    · exact low2 a ha
    · have := I2.far a (by omega)
      rwa [clampM_hi 0 _ a (Nat.zero_le _), clampM_hi 0 _ a (Nat.zero_le _)] at this
  have esw : ∀ k, k < 32 → bS k sw = out.getD k 0 := fun k hk => by
    rw [← hsw]; exact sm2_sw E M0 hM0 out hb hl k hk
  have es1 : sgnW1 sw = sgn1 out := by
    simp only [sgnW1, sgn1]; rw [esw 0 (by decide), esw 1 (by decide), esw 2 (by decide)]
  have es2 : sgnW2 sw = sgn2 out := by
    simp only [sgnW2, sgn2]; rw [esw 3 (by decide), esw 4 (by decide)]
  have hacc : accepted 39 217 (lst (fun t => clampM 0 (sm2 E M0 out) (0x3400 + t)) 0 128) = accepted 39 217 (out.drop 8) := by
    rw [← sm2_stream E M0 out hl]
    congr 1
  refine ⟨_, ?_, RR⟩
  refine ⟨?_, ?_, ?_, ?_, ?_, ⟨w1, w2, I1.wlt, I2.wlt, hb1, hb2', ?_, ?_, ?_, ?_, ?_, ?_⟩⟩
  · repeat (first | exact m2b | apply Rec.mstore_lt)
  · intro a h1 h2 h3
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), f2 a (by omega),
      Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), f1 a (by omega)]
    simp only [sm2, sm1]
    rw [Evm2.writeMem_out _ _ _ _ (by simp; omega), Rec.mstore_out _ _ _ _ (by omega),
      Evm2.writeMem_out _ _ _ _ (by rw [List.length_take, hl]; omega), Rec.mstore_out _ _ _ _ (by omega)]
  · rw [wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ (by decide)
  · rw [wa_out _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ C.helperLt
  · exact Rec.wordAt_mstore _ _ _ (Rec.wordAt_lt _ _ (fun x => UInt8.toNat_lt _))
  · intro i hi
    rw [← sm2_stream E M0 out hl]
    exact hA1 i hi
  · intro i hi
    rw [← sm2_stream E M0 out hl, hA2 i hi, ← eq2]
    exact hA2b i hi
  · rw [wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega),
      wa_out _ _ _ _ (by omega)]
    rw [Rec.wordAt_congr mem2 (mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw)) 0x34c0
      (fun j hj => f2 _ (Or.inr (by omega))), wa_out _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ (recW_lt w1)
  · rw [← es1, wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega),
      wa_out _ _ _ _ (by omega)]
    rw [Rec.wordAt_congr mem2 (mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw)) 0x34e0
      (fun j hj => f2 _ (Or.inr (by omega)))]
    exact Rec.wordAt_mstore _ _ _ (wand_lt _ _ (by decide))
  · rw [wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ (recW_lt w2)
  · rw [← es2, wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ (wand_lt _ _ (by decide))

end L16d.H
