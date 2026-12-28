/- SPDX-License-Identifier: MIT
   Where the response decoder puts the fields.

   The packed response is a string of 256 fields of 20 bits, field k at bit
   20k, least significant bit first, in bytes 4 to 643 of the calldata
   (`zbit`, `zfld`). A decoder block reads 240 of these bits through two
   overlapping big-endian words and routes them with masks, a byte swap and
   multiplications. The proof runs its instructions on abstract bits
   (Bits.lean, with BitsM.lean for MULMOD) and checks that every bit of the
   routed word, and of the three words taken from it, is one given bit of
   the calldata or zero (`std_ok`, `last_ok`).

   Yw_fields, stA_fields, stB_fields, stC_fields, yL_fields: the routed word
   holds fields 12b + 4 + l, 12b + l and 12b + 8 + l in lane l, at bits 0,
   20 and 44; the three masked words hold one field per lane; the word of
   the last block holds fields 252 to 255. -/
import MLDSA.KS.Dec.Run
import MLDSA.KS.Dec.Window
import MLDSA.KS.BitsM
import MLDSA.KS.Inv.TailSpec

namespace MLDSA.KS.Dec
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits
open MLDSA.KS.Inv (varW varW_ag varW_length xorMask xorMask_sound xorPar xorPar_pow xorPar_zero pk)

/-! Fields of bits. -/

/-- The value of n bits, least significant first. -/
def bitsVal (f : Nat → Bool) : Nat → Nat
  | 0 => 0
  | n+1 => bitsVal f n + 2^n * (f n).toNat

theorem bitsVal_lt (f : Nat → Bool) (n : Nat) : bitsVal f n < 2^n := by
  induction n with
  | zero => simp [bitsVal]
  | succ n ih =>
    simp only [bitsVal, Nat.pow_succ]
    have h1 := toNat_le (f n)
    have h2 : 2^n * (f n).toNat ≤ 2^n * 1 := Nat.mul_le_mul_left _ h1
    omega

theorem bitsVal_testBit (f : Nat → Bool) (n j : Nat) : (bitsVal f n).testBit j = (decide (j < n) && f j) := by
  induction n with
  | zero => simp [bitsVal]
  | succ n ih =>
    rw [bitsVal, Nat.add_comm, Nat.testBit_two_pow_mul_add _ (bitsVal_lt f n)]
    by_cases hj : j < n
    · rw [if_pos hj, ih]
      simp [hj, show j < n + 1 by omega]
    · rw [if_neg hj]
      by_cases he : j = n
      · subst he
        rw [Nat.sub_self]
        cases f j <;> simp
      · have hlt : (f n).toNat < 2^(j - n) := by
          have h1 := toNat_le (f n)
          have h2 : 2 ≤ 2^(j - n) := by
            have : 2^1 ≤ 2^(j - n) := Nat.pow_le_pow_right (by decide) (by omega)
            simpa using this
          omega
        rw [Nat.testBit_lt_two_pow hlt]
        simp [show ¬ j < n + 1 by omega]

theorem bitsVal_congr (f g : Nat → Bool) (n : Nat) (h : ∀ j, j < n → f j = g j) : bitsVal f n = bitsVal g n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [bitsVal]; rw [ih (fun j hj => h j (by omega)), h n (by omega)]

/-- An entry of a word: a width, and the field held in its low 20 bits, if any. -/
abbrev Ent := Nat × Option Nat

def entVal (st : Nat → Bool) (e : Ent) : Nat :=
  match e.2 with
  | some k => bitsVal (fun j => st (20 * k + j)) 20
  | none => 0

def catE (st : Nat → Bool) : List Ent → Nat
  | [] => 0
  | e :: r => entVal st e + 2^e.1 * catE st r

/-- The bit of the string found at bit i of a word. -/
def srcOf : List Ent → Nat → Option Nat
  | [], _ => none
  | e :: r, i =>
    if i < e.1 then
      match e.2 with
      | some k => if i < 20 then some (20 * k + i) else none
      | none => none
    else srcOf r (i - e.1)

def totE : List Ent → Nat
  | [] => 0
  | e :: r => e.1 + totE r

def entsOK (L : List Ent) : Bool := L.all fun e => decide (20 ≤ e.1)

theorem entVal_lt (st : Nat → Bool) (e : Ent) : entVal st e < 2^20 := by
  unfold entVal
  cases e.2 with
  | none => exact Nat.two_pow_pos 20
  | some k => exact bitsVal_lt _ 20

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
        by_cases h20 : i < 20
        · simp [h20]
        · simp [h20]
    · rw [if_neg hi, ih h.2]
      simp only [srcOf, if_neg hi]

theorem srcOf_out (L : List Ent) (i : Nat) (h : totE L ≤ i) : srcOf L i = none := by
  induction L generalizing i with
  | nil => rfl
  | cons e r ih =>
    simp only [totE] at h
    simp only [srcOf, if_neg (show ¬ i < e.1 by omega)]
    exact ih _ (by omega)

theorem catE_congr (st st' : Nat → Bool) (L : List Ent)
    (h : ∀ e ∈ L, ∀ k, e.2 = some k → ∀ j, j < 20 → st (20 * k + j) = st' (20 * k + j)) :
    catE st L = catE st' L := by
  induction L with
  | nil => rfl
  | cons e r ih =>
    simp only [catE]
    rw [ih (fun e' he' => h e' (List.mem_cons_of_mem _ he'))]
    congr 1
    unfold entVal
    cases he : e.2 with
    | none => rfl
    | some k => exact bitsVal_congr _ _ 20 (h e (List.mem_cons_self) k he)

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

def topOf : AR → AW
  | .run s => s.stack.headD []
  | _ => []

theorem top_wag (σ : Nat → Bool) (ar : AR) (x : Nat) (rest : List Nat) (mem : Nat → Nat)
    (h : RAg σ ar (.running ⟨x :: rest, mem⟩)) (hl : (topOf ar).length = 256) : WAg σ (topOf ar) x := by
  match ar, h with
  | .run ⟨a :: as, am⟩, h => exact h.1.1
  | .run ⟨[], am⟩, h => exact h.1.elim
  | .fail, _ => simp [topOf] at hl

theorem sag_consts (σ : Nat → Bool) (l : List Nat) (h : ∀ c ∈ l, c < 2^256) : SAg σ (l.map ofNatW) l := by
  induction l with
  | nil => trivial
  | cons c l ih =>
    exact ⟨⟨ofNatW_length c, (bv_ofNatW σ c (h c (List.mem_cons_self))).symm⟩,
      ih (fun c' hc' => h c' (List.mem_cons_of_mem _ hc'))⟩

theorem mag_zero (σ : Nat → Bool) : MAg σ (fun _ => zerosW 8) (fun _ => 0) := by
  intro x
  exact ⟨by simp [zerosW], (bv_zeros σ 8).symm⟩

theorem chk_len (pos : Nat → Nat) (aw : AW) (L : List Ent) (h : routeChk pos aw L = true) : aw.length = 256 := by
  simp only [routeChk, Bool.and_eq_true, beq_iff_eq] at h
  exact h.1.1.1

/-! A block. -/

def stdStack : List Nat := [C15, C14, C13, C12, C11, C10, C9, C8, C7, C6, C5, C4, C3, C2, C1]

def stdInit : AR := .run ⟨stdStack.map ofNatW, fun _ => zerosW 8⟩

/-- The instructions of a block up to its routed word, and the three masked words taken from it. -/
def preOps : List Op := decP0.take 44
def contA : List Op := [.dup 1, .push 1 20, .shr, .dup 4, .and]
def contB : List Op := [.dup 1, .dup 4, .and]
def contC : List Op := [.dup 1, .push 1 44, .shr, .dup 4, .and]

/-- The word loaded two bytes after w0 shares 240 bits with it: bit i of w0 is bit i + 16 of wa. -/
def w0A : AW := (List.range 256).map fun i => if i < 240 then .var (16384 + (i + 16)) else .var (i - 240)

def cdR (n : Nat) : Option AW := if n = 2 then some (varW 64) else if n = 0 then some w0A else none

def sigS (wa w0 : Nat) : Nat → Bool := fun v => if 16384 ≤ v then wa.testBit (v - 16384) else w0.testBit (v + 240)

/-- Bit s of the 240 bits of a block is bit wb s of the word loaded at its offset 2. -/
def wb (s : Nat) : Nat := 8 * (29 - s / 8) + s % 8

def yE : List Ent := [(20, some 4), (24, some 0), (20, some 8), (20, some 5), (24, some 1), (20, some 9),
  (20, some 6), (24, some 2), (20, some 10), (20, some 7), (24, some 3), (20, some 11)]
def aE : List Ent := [(64, some 0), (64, some 1), (64, some 2), (64, some 3)]
def bE : List Ent := [(64, some 4), (64, some 5), (64, some 6), (64, some 7)]
def cE : List Ent := [(64, some 8), (64, some 9), (64, some 10), (64, some 11)]

set_option maxRecDepth 1000000 in
theorem std_ok : routeChk wb (topOf (arunM cdR preOps stdInit)) yE = true ∧
    routeChk wb (topOf (arunM cdR (preOps ++ contA) stdInit)) aE = true ∧
    routeChk wb (topOf (arunM cdR (preOps ++ contB) stdInit)) bE = true ∧
    routeChk wb (topOf (arunM cdR (preOps ++ contC) stdInit)) cE = true := by decide +kernel

/-- The last block: one word, fields 252 to 255 in its ten high bytes. -/
def lastStack : List Nat := [0, KB, C14, C13, C12, C11]
def lastInit : AR := .run ⟨lastStack.map ofNatW, fun _ => zerosW 8⟩
def lastOps : List Op := decP21.take 22
/-- The word loaded at 634: ten bytes of the response, then zeros past the end of the calldata. -/
def wLA : AW := (List.range 256).map fun i => if i < 176 then ff else .var (16384 + i)
def cdL (n : Nat) : Option AW := if n = 634 then some wLA else none
def wbL (s : Nat) : Nat := 8 * (31 - s / 8) + s % 8

set_option maxRecDepth 1000000 in
theorem last_ok : routeChk wbL (topOf (arunM cdL lastOps lastInit)) aE = true := by decide +kernel

/-! The concrete runs. -/

def Ystd (cd' : Nat → UInt8) : Nat := yOf C1 C4 C5 C6 C7 C8 C9 C10 C11 C12 C13 (cdword cd' 2) (cdword cd' 0)

theorem pre_run (cd' : Nat → UInt8) :
    run cd' preOps (.running ⟨stdStack, fun _ => 0⟩) = .running ⟨Ystd cd' :: stdStack, fun _ => 0⟩ := rfl

theorem preA_run (cd' : Nat → UInt8) : run cd' (preOps ++ contA) (.running ⟨stdStack, fun _ => 0⟩) =
    .running ⟨wand C14 (wshr 20 (Ystd cd')) :: Ystd cd' :: stdStack, fun _ => 0⟩ := rfl

theorem preB_run (cd' : Nat → UInt8) : run cd' (preOps ++ contB) (.running ⟨stdStack, fun _ => 0⟩) =
    .running ⟨wand C14 (Ystd cd') :: Ystd cd' :: stdStack, fun _ => 0⟩ := rfl

theorem preC_run (cd' : Nat → UInt8) : run cd' (preOps ++ contC) (.running ⟨stdStack, fun _ => 0⟩) =
    .running ⟨wand C14 (wshr 44 (Ystd cd')) :: Ystd cd' :: stdStack, fun _ => 0⟩ := rfl

theorem last_run (cd : Nat → UInt8) :
    run cd lastOps (.running ⟨lastStack, fun _ => 0⟩) = .running ⟨yL cd :: lastStack, fun _ => 0⟩ := rfl

theorem cdword_lt (cd : Nat → UInt8) (off : Nat) : cdword cd off < 2^256 := by
  have := wordN_lt 32 (fun a => (cd a).toNat) off (fun i _ => (cd (off + i)).toNat_lt)
  exact Nat.lt_of_lt_of_le this (by decide)

theorem cd_bit (cd : Nat → UInt8) (off i : Nat) (hi : i < 256) :
    (cdword cd off).testBit i = (cd (off + 31 - i / 8)).toNat.testBit (i % 8) := by
  rw [cdword_eq, testBit_wordN 32 (fun a => (cd a).toNat) off i (fun j _ => (cd (off + j)).toNat_lt),
    if_pos (by omega), show off + 32 - 1 - i / 8 = off + 31 - i / 8 by omega]

theorem overlap (cd' : Nat → UInt8) (i : Nat) (hi : i < 240) :
    (cdword cd' 2).testBit (i + 16) = (cdword cd' 0).testBit i := by
  rw [cd_bit cd' 2 (i + 16) (by omega), cd_bit cd' 0 i (by omega),
    show 2 + 31 - (i + 16) / 8 = 0 + 31 - i / 8 by omega, show (i + 16) % 8 = i % 8 by omega]

theorem sigS_hi (wa w0 v : Nat) (h : 16384 ≤ v) : sigS wa w0 v = wa.testBit (v - 16384) := by
  unfold sigS; rw [if_pos h]

theorem sigS_lo (wa w0 v : Nat) (h : v < 16384) : sigS wa w0 v = w0.testBit (v + 240) := by
  unfold sigS; rw [if_neg (by omega)]

theorem cdR_ag (cd' : Nat → UInt8) :
    ∀ n w, cdR n = some w → WAg (sigS (cdword cd' 2) (cdword cd' 0)) w (cdword cd' n) := by
  intro n w h
  unfold cdR at h
  by_cases h2 : n = 2
  · subst h2
    rw [if_pos rfl] at h
    cases h
    apply varW_ag _ _ _ (cdword_lt cd' 2)
    intro i _
    rw [sigS_hi _ _ _ (by omega), show 256 * 64 + i - 16384 = i by omega]
  · rw [if_neg h2] at h
    by_cases h0 : n = 0
    · subst h0
      rw [if_pos rfl] at h
      cases h
      have hlen : w0A.length = 256 := by unfold w0A; rw [List.length_map, List.length_range]
      refine ⟨hlen, ?_⟩
      apply Nat.eq_of_testBit_eq
      intro i
      rw [bv_testBit]
      by_cases hi : i < 256
      · rw [getD_eq _ _ (by rw [hlen]; exact hi)]
        simp only [w0A, List.getElem_map, List.getElem_range]
        by_cases h240 : i < 240
        · rw [if_pos h240]
          simp only [BE.eval]
          rw [sigS_hi _ _ _ (by omega), Nat.add_sub_cancel_left, overlap cd' i h240]
        · rw [if_neg h240]
          simp only [BE.eval]
          rw [sigS_lo _ _ _ (by omega), show i - 240 + 240 = i by omega]
      · rw [getD_out _ _ (by rw [hlen]; omega)]
        simp only [ff, BE.eval]
        exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (cdword_lt cd' 0) (Nat.pow_le_pow_right (by decide) (by omega)))
    · rw [if_neg h0] at h; cases h

theorem wLA_length : wLA.length = 256 := by
  unfold wLA; rw [List.length_map, List.length_range]

theorem cdL_ag (cd : Nat → UInt8) (hz : ∀ i, 644 ≤ i → cd i = 0) :
    ∀ n w, cdL n = some w → WAg (fun v => (cdword cd 634).testBit (v - 16384)) w (cdword cd n) := by
  intro n w h
  unfold cdL at h
  by_cases h2 : n = 634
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
      by_cases h176 : i < 176
      · rw [if_pos h176, cd_bit cd 634 i hi, hz _ (by omega)]
        exact Nat.zero_testBit _
      · rw [if_neg h176]
        simp only [BE.eval]
        rw [Nat.add_sub_cancel_left]
    · rw [getD_out _ _ (by rw [wLA_length]; omega)]
      simp only [ff, BE.eval]
      exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (cdword_lt cd 634) (Nat.pow_le_pow_right (by decide) (by omega)))
  · rw [if_neg h2] at h; cases h

theorem wb_lt (s : Nat) : wb s < 256 := by unfold wb; omega
theorem wbL_lt (s : Nat) : wbL s < 256 := by unfold wbL; omega

/-- The four words of a block as fields of the bits of the word loaded at offset 2. -/
theorem std_words (cd' : Nat → UInt8) :
    Ystd cd' = catE (fun s => (cdword cd' 2).testBit (wb s)) yE ∧
    wand C14 (wshr 20 (Ystd cd')) = catE (fun s => (cdword cd' 2).testBit (wb s)) aE ∧
    wand C14 (Ystd cd') = catE (fun s => (cdword cd' 2).testBit (wb s)) bE ∧
    wand C14 (wshr 44 (Ystd cd')) = catE (fun s => (cdword cd' 2).testBit (wb s)) cE := by
  obtain ⟨o1, o2, o3, o4⟩ := std_ok
  have hst : (fun s => sigS (cdword cd' 2) (cdword cd' 0) (16384 + wb s)) =
      (fun s => (cdword cd' 2).testBit (wb s)) := by
    funext s
    rw [sigS_hi _ _ _ (by omega), Nat.add_sub_cancel_left]
  have init : RAg (sigS (cdword cd' 2) (cdword cd' 0)) stdInit (.running ⟨stdStack, fun _ => 0⟩) :=
    ⟨sag_consts _ stdStack (by decide), mag_zero _⟩
  have key (P : List Op) (x : Nat) (rest : List Nat) (L : List Ent)
      (hr : run cd' P (.running ⟨stdStack, fun _ => 0⟩) = .running ⟨x :: rest, fun _ => 0⟩)
      (hc : routeChk wb (topOf (arunM cdR P stdInit)) L = true) :
      x = catE (fun s => (cdword cd' 2).testBit (wb s)) L := by
    have h := arunM_sound _ cd' cdR (cdR_ag cd') P stdInit _ init
    rw [hr] at h
    rw [← hst]
    exact route_sound _ wb wb_lt _ x L (top_wag _ _ x rest _ h (chk_len _ _ _ hc)) hc
  exact ⟨key _ _ _ _ (pre_run cd') o1, key _ _ _ _ (preA_run cd') o2, key _ _ _ _ (preB_run cd') o3,
    key _ _ _ _ (preC_run cd') o4⟩

/-! The packed response. -/

/-- Bit t of the packed response: bit t % 8 of calldata byte 4 + t / 8. -/
def zbit (cd : Nat → UInt8) (t : Nat) : Bool := (cd (4 + t / 8)).toNat.testBit (t % 8)

/-- Field k of the packed response: twenty bits from bit 20k, least significant first. -/
def zfld (cd : Nat → UInt8) (k : Nat) : Nat := bitsVal (fun j => zbit cd (20 * k + j)) 20

theorem zfld_lt (cd : Nat → UInt8) (k : Nat) : zfld cd k < 2^20 := bitsVal_lt _ 20

theorem cdword_shift (cd : Nat → UInt8) (a off : Nat) : cdword (fun i => cd (a + i)) off = cdword cd (a + off) := by
  rw [cdword_eq, cdword_eq]
  apply wordN_shift
  intro i _
  show (cd (a + (off + i))).toNat = (cd (a + off + i)).toNat
  rw [Nat.add_assoc]

theorem Ystd_shift (cd : Nat → UInt8) (b : Nat) : Ystd (fun i => cd (30 * b + i)) = Yw cd b := by
  unfold Ystd Yw
  rw [cdword_shift, cdword_shift]
  rfl

theorem wa_bit (cd : Nat → UInt8) (b s : Nat) (hs : s < 240) :
    (cdword cd (30 * b + 2)).testBit (wb s) = zbit cd (240 * b + s) := by
  rw [cd_bit cd (30 * b + 2) (wb s) (wb_lt s)]
  unfold zbit wb
  rw [show 30 * b + 2 + 31 - (8 * (29 - s / 8) + s % 8) / 8 = 4 + (240 * b + s) / 8 by omega,
    show (8 * (29 - s / 8) + s % 8) % 8 = (240 * b + s) % 8 by omega]

theorem ent_field (cd : Nat → UInt8) (b w k : Nat) (hk : k < 12) :
    entVal (fun s => (cdword cd (30 * b + 2)).testBit (wb s)) (w, some k) = zfld cd (12 * b + k) := by
  show bitsVal (fun j => (cdword cd (30 * b + 2)).testBit (wb (20 * k + j))) 20 = bitsVal _ 20
  apply bitsVal_congr
  intro j hj
  rw [wa_bit cd b _ (by omega)]
  exact congrArg (zbit cd) (by omega)

/-- The windows of the routed word of block b. -/
def winsOf (cd : Nat → UInt8) (b : Nat) : List Win :=
  [(20, zfld cd (12 * b + 4), 2^19), (24, zfld cd (12 * b + 0), 2^19), (20, zfld cd (12 * b + 8), 2^19),
   (20, zfld cd (12 * b + 5), 2^19), (24, zfld cd (12 * b + 1), 2^19), (20, zfld cd (12 * b + 9), 2^19),
   (20, zfld cd (12 * b + 6), 2^19), (24, zfld cd (12 * b + 2), 2^19), (20, zfld cd (12 * b + 10), 2^19),
   (20, zfld cd (12 * b + 7), 2^19), (24, zfld cd (12 * b + 3), 2^19), (20, zfld cd (12 * b + 11), 2^19)]

theorem block_words (cd : Nat → UInt8) (b : Nat) :
    Yw cd b = cat dF (winsOf cd b) ∧
    wand C14 (wshr 20 (Yw cd b)) =
      pk (zfld cd (12 * b + 0)) (zfld cd (12 * b + 1)) (zfld cd (12 * b + 2)) (zfld cd (12 * b + 3)) ∧
    wand C14 (Yw cd b) =
      pk (zfld cd (12 * b + 4)) (zfld cd (12 * b + 5)) (zfld cd (12 * b + 6)) (zfld cd (12 * b + 7)) ∧
    wand C14 (wshr 44 (Yw cd b)) =
      pk (zfld cd (12 * b + 8)) (zfld cd (12 * b + 9)) (zfld cd (12 * b + 10)) (zfld cd (12 * b + 11)) := by
  obtain ⟨h1, h2, h3, h4⟩ := std_words (fun i => cd (30 * b + i))
  rw [Ystd_shift, cdword_shift] at h1 h2 h3 h4
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [h1]
    simp only [yE, catE]
    rw [ent_field cd b 20 4 (by decide), ent_field cd b 24 0 (by decide), ent_field cd b 20 8 (by decide),
      ent_field cd b 20 5 (by decide), ent_field cd b 24 1 (by decide), ent_field cd b 20 9 (by decide),
      ent_field cd b 20 6 (by decide), ent_field cd b 24 2 (by decide), ent_field cd b 20 10 (by decide),
      ent_field cd b 20 7 (by decide), ent_field cd b 24 3 (by decide), ent_field cd b 20 11 (by decide)]
    rfl
  · rw [h2]
    simp only [aE, catE]
    rw [ent_field cd b 64 0 (by decide), ent_field cd b 64 1 (by decide), ent_field cd b 64 2 (by decide),
      ent_field cd b 64 3 (by decide)]
    unfold pk; omega
  · rw [h3]
    simp only [bE, catE]
    rw [ent_field cd b 64 4 (by decide), ent_field cd b 64 5 (by decide), ent_field cd b 64 6 (by decide),
      ent_field cd b 64 7 (by decide)]
    unfold pk; omega
  · rw [h4]
    simp only [cE, catE]
    rw [ent_field cd b 64 8 (by decide), ent_field cd b 64 9 (by decide), ent_field cd b 64 10 (by decide),
      ent_field cd b 64 11 (by decide)]
    unfold pk; omega

theorem wl_bit (cd : Nat → UInt8) (s : Nat) (hs : s < 80) :
    (cdword cd 634).testBit (wbL s) = zbit cd (5040 + s) := by
  rw [cd_bit cd 634 (wbL s) (wbL_lt s)]
  unfold zbit wbL
  rw [show 634 + 31 - (8 * (31 - s / 8) + s % 8) / 8 = 4 + (5040 + s) / 8 by omega,
    show (8 * (31 - s / 8) + s % 8) % 8 = (5040 + s) % 8 by omega]

theorem entL_field (cd : Nat → UInt8) (w k : Nat) (hk : k < 4) :
    entVal (fun s => (cdword cd 634).testBit (wbL s)) (w, some k) = zfld cd (252 + k) := by
  show bitsVal (fun j => (cdword cd 634).testBit (wbL (20 * k + j))) 20 = bitsVal _ 20
  apply bitsVal_congr
  intro j hj
  rw [wl_bit cd _ (by omega)]
  exact congrArg (zbit cd) (by omega)

set_option maxRecDepth 100000 in
/-- The word of the last block: fields 252 to 255, one per lane. -/
theorem last_word (cd : Nat → UInt8) (hz : ∀ i, 644 ≤ i → cd i = 0) :
    yL cd = pk (zfld cd 252) (zfld cd 253) (zfld cd 254) (zfld cd 255) := by
  have hcs : ∀ c ∈ lastStack, c < 2^256 := by decide
  have init : RAg (fun v => (cdword cd 634).testBit (v - 16384)) lastInit (.running ⟨lastStack, fun _ => 0⟩) :=
    ⟨sag_consts _ lastStack hcs, mag_zero _⟩
  have h := arunM_sound _ cd cdL (cdL_ag cd hz) lastOps lastInit _ init
  rw [last_run] at h
  have e := route_sound _ wbL wbL_lt _ (yL cd) aE (top_wag _ _ _ _ _ h (chk_len _ _ _ last_ok)) last_ok
  have hst : (fun s => (cdword cd 634).testBit (16384 + wbL s - 16384)) =
      (fun s => (cdword cd 634).testBit (wbL s)) := by
    funext s; rw [Nat.add_sub_cancel_left]
  rw [hst] at e
  rw [e]
  simp only [aE, catE]
  rw [entL_field cd 64 0 (by decide), entL_field cd 64 1 (by decide), entL_field cd 64 2 (by decide),
    entL_field cd 64 3 (by decide)]
  simp only [Nat.add_zero, Nat.reduceAdd]
  unfold pk; omega

end MLDSA.KS.Dec
