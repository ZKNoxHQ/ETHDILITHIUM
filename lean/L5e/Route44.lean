/- SPDX-License-Identifier: MIT
   Where the 44 response decoder puts the fields.

   The packed response is a string of 256 fields of 18 bits, field k at bit
   18k, least significant bit first, in bytes 6 to 581 of the calldata
   (`zbit44`, `zfld44`): four bytes of selector, then two bytes that the
   host copies in front of the response (the end of c̃ or of the previous
   polynomial). A decoder block reads 216 of these bits through two
   overlapping big-endian words and routes them with masks, a byte swap,
   rotations (MULMOD by 2^256 - 1) and a multiplication. The proof runs its
   instructions on abstract bits (Bits.lean, BitsN.lean) and checks that
   every bit of the routed word, and of the three words taken from it, is
   one given bit of the calldata or zero (`std44_ok`, `last44_ok`).

   block44_words: the routed word holds fields 12b + 4 + l, 12b + l and
   12b + 8 + l in lane l, at bits 0, 26 and 44; the three masked words hold
   one field per lane. last44_word: the word of the last block holds fields
   252 to 255, one per lane. -/
import L5e.Run44
import L5e.BitsN
import MLDSA.KS.Dec.Route

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits
open MLDSA.KS.Inv (varW varW_ag varW_length xorMask xorMask_sound xorPar xorPar_pow xorPar_zero pk)
open MLDSA.KS.Dec (bitsVal bitsVal_lt bitsVal_testBit bitsVal_congr totE topOf top_wag sag_consts mag_zero
  cdR sigS sigS_hi cdR_ag cdword_lt cd_bit cdword_shift)

/-! Entries of 18-bit fields. -/

/-- An entry of a word: a width, and the field held in its low 18 bits, if any. -/
abbrev Ent := Nat × Option Nat

def entVal (st : Nat → Bool) (e : Ent) : Nat :=
  match e.2 with
  | some k => bitsVal (fun j => st (18 * k + j)) 18
  | none => 0

def catE (st : Nat → Bool) : List Ent → Nat
  | [] => 0
  | e :: r => entVal st e + 2^e.1 * catE st r

def srcOf : List Ent → Nat → Option Nat
  | [], _ => none
  | e :: r, i =>
    if i < e.1 then
      match e.2 with
      | some k => if i < 18 then some (18 * k + i) else none
      | none => none
    else srcOf r (i - e.1)

def entsOK (L : List Ent) : Bool := L.all fun e => decide (18 ≤ e.1)

theorem entVal_lt (st : Nat → Bool) (e : Ent) : entVal st e < 2^18 := by
  unfold entVal
  cases e.2 with
  | none => exact Nat.two_pow_pos 18
  | some k => exact bitsVal_lt _ 18

theorem catE_testBit (st : Nat → Bool) (L : List Ent) (h : entsOK L = true) (i : Nat) :
    (catE st L).testBit i = (match srcOf L i with | some s => st s | none => false) := by
  induction L generalizing i with
  | nil => simp [catE, srcOf]
  | cons e r ih =>
    simp only [entsOK, List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at h
    have hlt : entVal st e < 2^e.1 :=
      Nat.lt_of_lt_of_le (entVal_lt st e) (Nat.pow_le_pow_right (by decide) h.1)
    rw [catE, Nat.add_comm, Nat.testBit_two_pow_mul_add _ hlt]
    by_cases hi : i < e.1
    · rw [if_pos hi]
      simp only [srcOf, if_pos hi]
      unfold entVal
      cases e.2 with
      | none => simp
      | some k =>
        simp only []
        rw [bitsVal_testBit]
        by_cases h18 : i < 18
        · simp [h18]
        · simp [h18]
    · rw [if_neg hi, ih h.2]
      simp only [srcOf, if_neg hi]

theorem srcOf_out (L : List Ent) (i : Nat) (h : totE L ≤ i) : srcOf L i = none := by
  induction L generalizing i with
  | nil => rfl
  | cons e r ih =>
    simp only [totE] at h
    simp only [srcOf, if_neg (show ¬ i < e.1 by omega)]
    exact ih _ (by omega)

/-! The check of an abstract word against its entries. -/

def routeChk (pos : Nat → Nat) (aw : AW) (L : List Ent) : Bool :=
  aw.length == 256 && entsOK L && totE L == 256 && (List.range 256).all fun i =>
    xorMask (aw.getD i ff) == (match srcOf L i with | some s => some (2^(pos s)) | none => some 0)

theorem route_sound (σ : Nat → Bool) (pos : Nat → Nat) (hpos : ∀ s, pos s < 256) (aw : AW) (x : Nat)
    (L : List Ent) (ha : WAg σ aw x) (hc : routeChk pos aw L = true) :
    x = catE (fun s => σ (16384 + pos s)) L := by
  simp only [routeChk, Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at hc
  obtain ⟨⟨⟨hl, hok⟩, htot⟩, hall⟩ := hc
  apply Nat.eq_of_testBit_eq
  intro i
  rw [ha.2, bv_testBit, catE_testBit _ L hok]
  by_cases hi : i < 256
  · have h := hall i hi
    cases hs : srcOf L i with
    | none =>
      rw [hs] at h
      simp only [] at h ⊢
      rw [xorMask_sound σ _ _ h, xorPar_zero]
    | some s =>
      rw [hs] at h
      simp only [] at h ⊢
      rw [xorMask_sound σ _ _ h, xorPar_pow σ _ (hpos s)]
  · rw [getD_out _ _ (by omega), srcOf_out L i (by omega)]
    rfl

theorem chk_len (pos : Nat → Nat) (aw : AW) (L : List Ent) (h : routeChk pos aw L = true) : aw.length = 256 := by
  simp only [routeChk, Bool.and_eq_true, beq_iff_eq] at h
  exact h.1.1.1

/-! A block. -/

def stdStack : List Nat := [E14, E13, E12, E11, E10, E9, E8, E7, E6, E5, E4, E3, E2, E1]

def stdInit : AR := .run ⟨stdStack.map ofNatW, fun _ => zerosW 8⟩

/-- The instructions of a block up to its routed word, and the three masked words taken from it. -/
def preOps : List Op := dec44P0.take 45
def contA : List Op := [.dup 1, .push 1 26, .shr, .dup 4, .and]
def contB : List Op := [.dup 1, .dup 4, .and]
def contC : List Op := [.dup 1, .push 1 44, .shr, .dup 4, .and]

/-- Bit s of the 216 bits of a block is bit wb s of the word loaded at its offset 2. -/
def wb (s : Nat) : Nat := 8 * (27 - s / 8) + s % 8

def yE : List Ent := [(26, some 4), (18, some 0), (20, some 8), (26, some 5), (18, some 1), (20, some 9),
  (26, some 6), (18, some 2), (20, some 10), (26, some 7), (18, some 3), (20, some 11)]
def aE : List Ent := [(64, some 0), (64, some 1), (64, some 2), (64, some 3)]
def bE : List Ent := [(64, some 4), (64, some 5), (64, some 6), (64, some 7)]
def cE : List Ent := [(64, some 8), (64, some 9), (64, some 10), (64, some 11)]

set_option maxRecDepth 1000000 in
theorem std44_ok : routeChk wb (topOf (arunN cdR preOps stdInit)) yE = true ∧
    routeChk wb (topOf (arunN cdR (preOps ++ contA) stdInit)) aE = true ∧
    routeChk wb (topOf (arunN cdR (preOps ++ contB) stdInit)) bE = true ∧
    routeChk wb (topOf (arunN cdR (preOps ++ contC) stdInit)) cE = true := by decide +kernel

/-- The last block: one word, fields 252 to 255 in its nine high bytes. -/
def lastStack : List Nat := [0, KB44, E13, E12]
def lastInit : AR := .run ⟨lastStack.map ofNatW, fun _ => zerosW 8⟩
def lastOps : List Op := dec44P21.take 22
/-- The word loaded at 573: nine bytes of the response, then zeros past the end of the calldata. -/
def wLA : AW := (List.range 256).map fun i => if i < 184 then ff else .var (16384 + i)
def cdL (n : Nat) : Option AW := if n = 573 then some wLA else none
def wbL (s : Nat) : Nat := 8 * (31 - s / 8) + s % 8

set_option maxRecDepth 1000000 in
theorem last44_ok : routeChk wbL (topOf (arunN cdL lastOps lastInit)) aE = true := by decide +kernel

/-! The concrete runs. -/

def Ystd (cd' : Nat → UInt8) : Nat := y44 E3 E4 E5 E6 E7 E8 E9 E10 E11 E12 (cdword cd' 2) (cdword cd' 0)

theorem pre_run (cd' : Nat → UInt8) :
    run cd' preOps (.running ⟨stdStack, fun _ => 0⟩) = .running ⟨Ystd cd' :: stdStack, fun _ => 0⟩ := rfl

theorem preA_run (cd' : Nat → UInt8) : run cd' (preOps ++ contA) (.running ⟨stdStack, fun _ => 0⟩) =
    .running ⟨wand E13 (wshr 26 (Ystd cd')) :: Ystd cd' :: stdStack, fun _ => 0⟩ := rfl

theorem preB_run (cd' : Nat → UInt8) : run cd' (preOps ++ contB) (.running ⟨stdStack, fun _ => 0⟩) =
    .running ⟨wand E13 (Ystd cd') :: Ystd cd' :: stdStack, fun _ => 0⟩ := rfl

theorem preC_run (cd' : Nat → UInt8) : run cd' (preOps ++ contC) (.running ⟨stdStack, fun _ => 0⟩) =
    .running ⟨wand E13 (wshr 44 (Ystd cd')) :: Ystd cd' :: stdStack, fun _ => 0⟩ := rfl

theorem last_run (cd : Nat → UInt8) :
    run cd lastOps (.running ⟨lastStack, fun _ => 0⟩) = .running ⟨yL44 cd :: lastStack, fun _ => 0⟩ := rfl

theorem wLA_length : wLA.length = 256 := by
  unfold wLA; rw [List.length_map, List.length_range]

theorem cdL_ag (cd : Nat → UInt8) (hz : ∀ i, 582 ≤ i → cd i = 0) :
    ∀ n w, cdL n = some w → WAg (fun v => (cdword cd 573).testBit (v - 16384)) w (cdword cd n) := by
  intro n w h
  unfold cdL at h
  by_cases h2 : n = 573
  · subst h2
    rw [if_pos rfl] at h
    cases h
    refine ⟨wLA_length, ?_⟩
    apply Nat.eq_of_testBit_eq
    intro i
    rw [bv_testBit]
    by_cases hi : i < 256
    · rw [getD_eq _ _ (by rw [wLA_length]; exact hi)]
      simp only [wLA, List.getElem_map, List.getElem_range]
      by_cases h184 : i < 184
      · rw [if_pos h184, cd_bit cd 573 i hi, hz _ (by omega)]
        exact Nat.zero_testBit _
      · rw [if_neg h184]
        simp only [BE.eval]
        rw [Nat.add_sub_cancel_left]
    · rw [getD_out _ _ (by rw [wLA_length]; omega)]
      simp only [ff, BE.eval]
      exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (cdword_lt cd 573) (Nat.pow_le_pow_right (by decide) (by omega)))
  · rw [if_neg h2] at h; cases h

theorem wb_lt (s : Nat) : wb s < 256 := by unfold wb; omega
theorem wbL_lt (s : Nat) : wbL s < 256 := by unfold wbL; omega

/-- The four words of a block as fields of the bits of the word loaded at offset 2. -/
theorem std_words (cd' : Nat → UInt8) :
    Ystd cd' = catE (fun s => (cdword cd' 2).testBit (wb s)) yE ∧
    wand E13 (wshr 26 (Ystd cd')) = catE (fun s => (cdword cd' 2).testBit (wb s)) aE ∧
    wand E13 (Ystd cd') = catE (fun s => (cdword cd' 2).testBit (wb s)) bE ∧
    wand E13 (wshr 44 (Ystd cd')) = catE (fun s => (cdword cd' 2).testBit (wb s)) cE := by
  obtain ⟨o1, o2, o3, o4⟩ := std44_ok
  have hst : (fun s => sigS (cdword cd' 2) (cdword cd' 0) (16384 + wb s)) =
      (fun s => (cdword cd' 2).testBit (wb s)) := by
    funext s
    rw [sigS_hi _ _ _ (by omega), Nat.add_sub_cancel_left]
  have init : RAg (sigS (cdword cd' 2) (cdword cd' 0)) stdInit (.running ⟨stdStack, fun _ => 0⟩) :=
    ⟨sag_consts _ stdStack (by decide), mag_zero _⟩
  have key (P : List Op) (x : Nat) (rest : List Nat) (L : List Ent)
      (hr : run cd' P (.running ⟨stdStack, fun _ => 0⟩) = .running ⟨x :: rest, fun _ => 0⟩)
      (hc : routeChk wb (topOf (arunN cdR P stdInit)) L = true) :
      x = catE (fun s => (cdword cd' 2).testBit (wb s)) L := by
    have h := arunN_sound _ cd' cdR (cdR_ag cd') P stdInit _ init
    rw [hr] at h
    rw [← hst]
    exact route_sound _ wb wb_lt _ x L (top_wag _ _ x rest _ h (chk_len _ _ _ hc)) hc
  exact ⟨key _ _ _ _ (pre_run cd') o1, key _ _ _ _ (preA_run cd') o2, key _ _ _ _ (preB_run cd') o3,
    key _ _ _ _ (preC_run cd') o4⟩

/-! The packed response. -/

/-- Bit t of the packed response: bit t % 8 of calldata byte 6 + t / 8. -/
def zbit44 (cd : Nat → UInt8) (t : Nat) : Bool := (cd (6 + t / 8)).toNat.testBit (t % 8)

/-- Field k of the packed response: eighteen bits from bit 18k, least significant first. -/
def zfld44 (cd : Nat → UInt8) (k : Nat) : Nat := bitsVal (fun j => zbit44 cd (18 * k + j)) 18

theorem zfld44_lt (cd : Nat → UInt8) (k : Nat) : zfld44 cd k < 2^18 := bitsVal_lt _ 18

theorem Ystd_shift (cd : Nat → UInt8) (b : Nat) : Ystd (fun i => cd (27 * b + i)) = Yw44 cd b := by
  unfold Ystd Yw44
  rw [cdword_shift, cdword_shift]
  rfl

theorem wa_bit (cd : Nat → UInt8) (b s : Nat) (hs : s < 216) :
    (cdword cd (27 * b + 2)).testBit (wb s) = zbit44 cd (216 * b + s) := by
  rw [cd_bit cd (27 * b + 2) (wb s) (wb_lt s)]
  unfold zbit44 wb
  rw [show 27 * b + 2 + 31 - (8 * (27 - s / 8) + s % 8) / 8 = 6 + (216 * b + s) / 8 by omega,
    show (8 * (27 - s / 8) + s % 8) % 8 = (216 * b + s) % 8 by omega]

theorem ent_field (cd : Nat → UInt8) (b w k : Nat) (hk : k < 12) :
    entVal (fun s => (cdword cd (27 * b + 2)).testBit (wb s)) (w, some k) = zfld44 cd (12 * b + k) := by
  show bitsVal (fun j => (cdword cd (27 * b + 2)).testBit (wb (18 * k + j))) 18 = bitsVal _ 18
  apply bitsVal_congr
  intro j hj
  rw [wa_bit cd b _ (by omega)]
  exact congrArg (zbit44 cd) (by omega)

theorem wl_bit (cd : Nat → UInt8) (s : Nat) (hs : s < 72) :
    (cdword cd 573).testBit (wbL s) = zbit44 cd (4536 + s) := by
  rw [cd_bit cd 573 (wbL s) (wbL_lt s)]
  unfold zbit44 wbL
  rw [show 573 + 31 - (8 * (31 - s / 8) + s % 8) / 8 = 6 + (4536 + s) / 8 by omega,
    show (8 * (31 - s / 8) + s % 8) % 8 = (4536 + s) % 8 by omega]

theorem entL_field (cd : Nat → UInt8) (w k : Nat) (hk : k < 4) :
    entVal (fun s => (cdword cd 573).testBit (wbL s)) (w, some k) = zfld44 cd (252 + k) := by
  show bitsVal (fun j => (cdword cd 573).testBit (wbL (18 * k + j))) 18 = bitsVal _ 18
  apply bitsVal_congr
  intro j hj
  rw [wl_bit cd _ (by omega)]
  exact congrArg (zbit44 cd) (by omega)

set_option maxRecDepth 100000 in
/-- The word of the last block: fields 252 to 255, one per lane. -/
theorem last44_word (cd : Nat → UInt8) (hz : ∀ i, 582 ≤ i → cd i = 0) :
    yL44 cd = pk (zfld44 cd 252) (zfld44 cd 253) (zfld44 cd 254) (zfld44 cd 255) := by
  have hcs : ∀ c ∈ lastStack, c < 2^256 := by decide
  have init : RAg (fun v => (cdword cd 573).testBit (v - 16384)) lastInit (.running ⟨lastStack, fun _ => 0⟩) :=
    ⟨sag_consts _ lastStack hcs, mag_zero _⟩
  have h := arunN_sound _ cd cdL (cdL_ag cd hz) lastOps lastInit _ init
  rw [last_run] at h
  have e := route_sound _ wbL wbL_lt _ (yL44 cd) aE (top_wag _ _ _ _ _ h (chk_len _ _ _ last44_ok)) last44_ok
  have hst : (fun s => (cdword cd 573).testBit (16384 + wbL s - 16384)) =
      (fun s => (cdword cd 573).testBit (wbL s)) := by
    funext s; rw [Nat.add_sub_cancel_left]
  rw [hst] at e
  rw [e]
  simp only [aE, catE]
  rw [entL_field cd 64 0 (by decide), entL_field cd 64 1 (by decide), entL_field cd 64 2 (by decide),
    entL_field cd 64 3 (by decide)]
  simp only [Nat.add_zero, Nat.reduceAdd]
  unfold pk; omega

end MLDSA.KS.L5e
