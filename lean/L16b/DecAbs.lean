/- SPDX-License-Identifier: MIT
   L16b: an abstract interpreter for the operations of the response decoder (`PI`, L16b/Sym.lean).

   A value is unknown (`top`), a word of bits (`w`, MLDSA/KS/Bits.lean: formulas over the bits of the
   initial memory), a word of slots (`pk`, L16b/Dom.lean), a guard word (`grd`) or an accumulator
   (`acc j s`: the initial accumulator j OR a guard word). The memory is abstracted byte by byte as in
   Bits.lean. `astepPI_sound`, `aexec_sound`: the concrete evaluation of the operations (`evalL`) is
   represented by the abstract one. A word of bits becomes a word of slots when the decoder adds a
   constant to it (`parse`: its bits must be exactly those of whole 18-bit fields of the response). -/
import L16b.Sym
import L16b.Dom
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits MLDSA.KS.Dec

/-- The response is at ZB in memory. -/
def ZB : Nat := 10912

/-- The variable of bit t of field F: bit (18F + t) % 8 of byte ZB + (18F + t) / 8. -/
def fbit (F t : Nat) : Nat := 8 * (ZB + (18 * F + t) / 8) + (18 * F + t) % 8

/-- The value of field F under a valuation of the bits. -/
def fvS (σ : Nat → Bool) (F : Nat) : Nat := bitsVal (fun t => σ (fbit F t)) 18

theorem fvS_FB (σ : Nat → Bool) : FB (fvS σ) := fun F => bitsVal_lt _ 18

/-- The valuation of the bits of a memory: variable n is bit n % 8 of byte n / 8. -/
def sigM (mem : Nat → Nat) (n : Nat) : Bool := (mem (n / 8)).testBit (n % 8)

/-- Field F of the response in memory: eighteen bits from bit 18F of the bytes at ZB, least
    significant first (the packing of FIPS 204 BitPack, as `zfld44`). -/
def zfM (mem : Nat → Nat) (F : Nat) : Nat :=
  bitsVal (fun t => (mem (ZB + (18 * F + t) / 8)).testBit ((18 * F + t) % 8)) 18

theorem fvS_sigM (mem : Nat → Nat) (F : Nat) : fvS (sigM mem) F = zfM mem F := by
  unfold fvS zfM sigM fbit
  congr 1
  funext t
  rw [show (8 * (ZB + (18 * F + t) / 8) + (18 * F + t) % 8) / 8 = ZB + (18 * F + t) / 8 by omega,
    show (8 * (ZB + (18 * F + t) / 8) + (18 * F + t) % 8) % 8 = (18 * F + t) % 8 by omega]

/-! Abstract values. -/

inductive AV where
  | top
  | w (l : AW)
  | pk (s : List Slot)
  | grd (s : List (Nat × Nat))
  | acc (j : Nat) (s : List (Nat × Nat))
deriving DecidableEq

def Rep (σ : Nat → Bool) (A : Nat → Nat) (x : Nat) : AV → Prop
  | .top => True
  | .w l => WAg σ l x
  | .pk s => validS s = true ∧ x = pkVal (fvS σ) s
  | .grd s => GrdRep (fvS σ) x s
  | .acc j s => ∃ w, x = A j ||| w ∧ GrdRep (fvS σ) w s

/-! Words of bits as words of slots. -/

def renderAt (l : List Slot) (i : Nat) : BE :=
  l.foldr (fun s acc => if s.p ≤ i ∧ i < s.p + 18 then .var (fbit s.F (i - s.p)) else acc) ff

def render (l : List Slot) : AW := (List.range 256).map (renderAt l)

/-- (F, t) of the variable of bit t of field F, for the bits of the response. -/
def fieldOfVar (n : Nat) : Option (Nat × Nat) :=
  if ZB ≤ n / 8 ∧ n / 8 < ZB + 576 then
    some ((8 * (n / 8 - ZB) + n % 8) / 18, (8 * (n / 8 - ZB) + n % 8) % 18)
  else none

def slotAt : Nat × BE → Option Slot
  | (i, .var n) =>
    match fieldOfVar n with
    | some (F, 0) => some ⟨i, F, 0, false⟩
    | _ => none
  | _ => none

def parse (l : AW) : Option (List Slot) :=
  let s := ((List.range 256).zip l).filterMap slotAt
  if render s = l ∧ validS s = true ∧ s.all (fun x => x.a == 0 && !x.neg) = true then some s else none

theorem gap18 (s : Slot) (r : List Slot) (h : validS (s :: r) = true) (hs : 2^18 - 1 ≤ shi s) :
    ∀ t ∈ r, s.p + 18 ≤ t.p := by
  rw [validS_cons] at h
  have h1 := (slotOK_iff s _).mp h.1
  have hd : 18 ≤ headP r - s.p := by
    rcases Nat.lt_or_ge (headP r - s.p) 18 with hl | hl
    · exfalso
      have : 2^(headP r - s.p) ≤ 2^17 := Nat.pow_le_pow_right (by decide) (by omega)
      have := h1.2.1
      simp only [Nat.reducePow] at *
      omega
    · exact hl
  intro t ht
  have := sorted_le r h.2 t ht
  omega

theorem renderAt_eval (σ : Nat → Bool) (l : List Slot) (h : validS l = true)
    (hz : l.all (fun x => x.a == 0 && !x.neg) = true) (i : Nat) :
    (renderAt l i).eval σ = true ↔ ∃ s ∈ l, s.p ≤ i ∧ (sval (fvS σ) s).testBit (i - s.p) = true := by
  induction l with
  | nil => simp [renderAt, ff, BE.eval]
  | cons s r ih =>
    simp only [List.all_cons, Bool.and_eq_true, beq_iff_eq, Bool.not_eq_true'] at hz
    have hsv : sval (fvS σ) s = fvS σ s.F := by unfold sval; rw [hz.1.2, hz.1.1]; simp
    have hshi : 2^18 - 1 ≤ shi s := by unfold shi; rw [hz.1.2]; simp
    have hg := gap18 s r h hshi
    have hr : validS r = true := ((validS_cons s r).mp h).2
    have hrz : r.all (fun x => x.a == 0 && !x.neg) = true := by
      simpa [List.all_eq_true] using hz.2
    show (if s.p ≤ i ∧ i < s.p + 18 then BE.var (fbit s.F (i - s.p)) else renderAt r i).eval σ = true ↔ _
    by_cases hc : s.p ≤ i ∧ i < s.p + 18
    · rw [if_pos hc]
      simp only [BE.eval]
      constructor
      · intro hv
        refine ⟨s, List.mem_cons_self, hc.1, ?_⟩
        rw [hsv]; unfold fvS; rw [bitsVal_testBit]; simp [hv]; omega
      · rintro ⟨t, ht, h1, h2⟩
        simp only [List.mem_cons] at ht
        rcases ht with rfl | ht
        · rw [hsv] at h2; unfold fvS at h2; rw [bitsVal_testBit] at h2; simp at h2; exact h2.2
        · have := hg t ht; omega
    · rw [if_neg hc, ih hr hrz]
      constructor
      · rintro ⟨t, ht, h1, h2⟩; exact ⟨t, List.mem_cons_of_mem _ ht, h1, h2⟩
      · rintro ⟨t, ht, h1, h2⟩
        simp only [List.mem_cons] at ht
        rcases ht with rfl | ht
        · exfalso
          rw [hsv] at h2; unfold fvS at h2; rw [bitsVal_testBit] at h2; simp at h2; omega
        · exact ⟨t, ht, h1, h2⟩

theorem parse_sound (σ : Nat → Bool) (l : AW) (x : Nat) (hx : WAg σ l x) (s : List Slot) (hp : parse l = some s) :
    validS s = true ∧ x = pkVal (fvS σ) s := by
  unfold parse at hp
  generalize ((List.range 256).zip l).filterMap slotAt = S at hp
  simp only at hp
  by_cases hc : render S = l ∧ validS S = true ∧ S.all (fun x => x.a == 0 && !x.neg) = true
  · rw [if_pos hc] at hp
    cases hp
    obtain ⟨hr, hv, hz⟩ := hc
    refine ⟨hv, ?_⟩
    rw [hx.2, ← hr]
    apply Nat.eq_of_testBit_eq
    intro i
    rw [bv_testBit]
    by_cases hi : i < 256
    · rw [getD_eq _ _ (by simp [render, hi])]
      simp only [render, List.getElem_map, List.getElem_range]
      cases he : (renderAt s i).eval σ with
      | true => exact ((testBit_pk _ (fvS_FB σ) s hv i).mpr ((renderAt_eval σ s hv hz i).mp he)).symm
      | false =>
        cases hb : (pkVal (fvS σ) s).testBit i with
        | false => rfl
        | true =>
          rw [(renderAt_eval σ s hv hz i).mpr ((testBit_pk _ (fvS_FB σ) s hv i).mp hb)] at he
          cases he
    · rw [getD_out (render s) i (by simp [render]; omega)]
      rw [testBit_of_lt _ i (Nat.lt_of_lt_of_le (pk_lt _ (fvS_FB σ) s hv)
            (Nat.pow_le_pow_right (by decide) (by omega)))]
      rfl
  · rw [if_neg hc] at hp; cases hp

/-! The abstract operations. -/

def pkAddA (m : Nat) (s : List Slot) : AV :=
  if cpart m s = m ∧ m < 2^256 ∧ validS (addC m s) = true then .pk (addC m s) else .top

def pkSubA (m : Nat) (s : List Slot) : AV :=
  if s.all (fun x => !x.neg) = true ∧ cpart m s = m ∧ m < 2^256 ∧ validS (subC m s) = true then .pk (subC m s)
  else .top

def pkAndA (m : Nat) (s : List Slot) : AV :=
  match andM m s with
  | some s' => if validS s' = true then .pk s' else .top
  | none => .top

def grdA (s1 s2 : List Slot) : AV :=
  if grdOK s1 s2 = true ∧ sep19 (s1.map fun s => (s.p, s.F)) = true then .grd (s1.map fun s => (s.p, s.F))
  else if grdOK s2 s1 = true ∧ sep19 (s2.map fun s => (s.p, s.F)) = true then .grd (s2.map fun s => (s.p, s.F))
  else .top

/-- An operand: a literal or an abstract value. -/
inductive AA where
  | c (n : Nat)
  | a (v : AV)

def aget (env : Nat → AV) : Arg → AA
  | .v i => .a (env i)
  | .k c => .c c

def abin (o : Nat) : AA → AA → AV
  | .c m, .a (.w l) =>
    if o = 0x16 then (if m < 2^256 ∧ l.length = 256 then .w (zipW mkAnd (ofNatW m) l) else .top)
    else if o = 0x1c then (if l.length = 256 then .w (shrW m l) else .top)
    else if o = 0x01 then
      match parse l with
      | some s => pkAddA m s
      | none => .top
    else .top
  | .c m, .a (.pk s) =>
    if o = 0x16 then pkAndA m s else if o = 0x01 then pkAddA m s else if o = 0x03 then pkSubA m s else .top
  | .a (.w l1), .a (.w l2) => if o = 0x01 ∧ l1.length = 256 ∧ l2.length = 256 then .w (addW l1 l2) else .top
  | .a (.pk s1), .a (.pk s2) => if o = 0x17 then grdA s1 s2 else .top
  | .a (.acc j s), .a (.grd s') => if o = 0x17 ∧ compat s s' = true then .acc j (s ++ s') else .top
  | _, _ => .top

/-- The initial abstract memory: the bits of each byte, the six bytes below the scratch area zero. -/
def am0 (a : Nat) : List BE :=
  if 154 ≤ a ∧ a < 160 then zerosW 8 else (List.range 8).map fun t => .var (8 * a + t)

/-- Abstract state: values by number (the last binding first; unbound: unknown), the words stored at
    constant addresses (the last store first; elsewhere `am0`), the number of the next value. -/
structure AState where
  env : List (Nat × AV)
  mem : List (Nat × AW)
  n : Nat

def lookE : List (Nat × AV) → Nat → AV
  | [], _ => .top
  | (j, v) :: r, i => if i = j then v else lookE r i

def lookM : List (Nat × AW) → Nat → List BE
  | [], x => am0 x
  | (a, l) :: r, x => if a ≤ x ∧ x < a + 32 then (List.range 8).map (fun t => l.getD (8 * (a + 31 - x) + t) ff)
    else lookM r x

def aupd (env : Nat → AV) (n : Nat) (v : AV) : Nat → AV := fun i => if i = n then v else env i

theorem lookE_cons (env : List (Nat × AV)) (n : Nat) (v : AV) (i : Nat) :
    lookE ((n, v) :: env) i = aupd (lookE env) n v i := rfl

theorem lookM_cons (mem : List (Nat × AW)) (a : Nat) (l : AW) (x : Nat) :
    lookM ((a, l) :: mem) x = mstoreW (lookM mem) a l x := rfl

theorem lookM_prune (mem : List (Nat × AW)) (a : Nat) (l : AW) (x : Nat) :
    lookM ((a, l) :: mem.filter (fun e => e.1 != a)) x = lookM ((a, l) :: mem) x := by
  show (if a ≤ x ∧ x < a + 32 then _ else lookM (mem.filter (fun e => e.1 != a)) x) =
    (if a ≤ x ∧ x < a + 32 then _ else lookM mem x)
  by_cases hx : a ≤ x ∧ x < a + 32
  · rw [if_pos hx, if_pos hx]
  · rw [if_neg hx, if_neg hx]
    induction mem with
    | nil => rfl
    | cons e r ih =>
      obtain ⟨b, w⟩ := e
      by_cases hb : b = a
      · subst hb
        have : ((b, w) :: r).filter (fun e => e.1 != b) = r.filter (fun e => e.1 != b) := by
          simp [List.filter_cons]
        rw [this, ih]
        show _ = if b ≤ x ∧ x < b + 32 then _ else lookM r x
        rw [if_neg hx]
      · have : ((b, w) :: r).filter (fun e => e.1 != a) = (b, w) :: r.filter (fun e => e.1 != a) := by
          simp [List.filter_cons, hb]
        rw [this]
        show (if b ≤ x ∧ x < b + 32 then _ else _) = (if b ≤ x ∧ x < b + 32 then _ else _)
        split
        · rfl
        · exact ih

def astepPI (st : AState) : PI → Option AState
  | .ld (.k a) => some ⟨(st.n, .w (mloadW (lookM st.mem) a)) :: st.env, st.mem, st.n + 1⟩
  | .ld (.v _) => some ⟨(st.n, .top) :: st.env, st.mem, st.n + 1⟩
  | .st (.k a) (.v x) =>
    match lookE st.env x with
    | .w l => if l.length = 256 then some ⟨st.env, (a, l) :: st.mem.filter (fun e => e.1 != a), st.n⟩ else none
    | _ => none
  | .st _ _ => none
  | .mm _ _ _ => some ⟨(st.n, .top) :: st.env, st.mem, st.n + 1⟩
  | .bin o a b => some ⟨(st.n, abin o (aget (lookE st.env) a) (aget (lookE st.env) b)) :: st.env, st.mem, st.n + 1⟩

def aexec : AState → List PI → Option AState
  | st, [] => some st
  | st, p :: l =>
    match astepPI st p with
    | some st' => aexec st' l
    | none => none

/-! Soundness. -/

def SRep (σ : Nat → Bool) (A : Nat → Nat) (c : CS) (st : AState) : Prop :=
  c.n = st.n ∧ (∀ i, Rep σ A (c.ρ i) (lookE st.env i)) ∧ MAg σ (lookM st.mem) c.mem

def ARep (σ : Nat → Bool) (A : Nat → Nat) (x : Nat) : AA → Prop
  | .c n => x = n
  | .a v => Rep σ A x v

theorem aget_rep (σ : Nat → Bool) (A : Nat → Nat) (c : CS) (st : AState) (h : SRep σ A c st) (a : Arg) :
    ARep σ A (aval c.ρ a) (aget (lookE st.env) a) := by
  cases a with
  | v i => exact h.2.1 i
  | k n => rfl

theorem pkAddA_sound (σ : Nat → Bool) (A : Nat → Nat) (m x : Nat) (s : List Slot) (hv : validS s = true)
    (hx : x = pkVal (fvS σ) s) : Rep σ A (wadd m x) (pkAddA m s) := by
  unfold pkAddA
  split
  · rename_i hc
    obtain ⟨hcp, hm, hv'⟩ := hc
    refine ⟨hv', ?_⟩
    rw [pkVal_addC _ (fvS_FB σ) m s hv, hcp, ← hx]
    have := pk_lt _ (fvS_FB σ) _ hv'
    rw [pkVal_addC _ (fvS_FB σ) m s hv, hcp, ← hx] at this
    unfold wadd W
    rw [Nat.add_comm, Nat.mod_eq_of_lt this]
  · trivial

theorem pkSubA_sound (σ : Nat → Bool) (A : Nat → Nat) (m x : Nat) (s : List Slot) (hv : validS s = true)
    (hx : x = pkVal (fvS σ) s) : Rep σ A (wsub m x) (pkSubA m s) := by
  unfold pkSubA
  split
  · rename_i hc
    obtain ⟨hpos, hcp, hm, hv'⟩ := hc
    refine ⟨hv', ?_⟩
    have e := pkVal_subC _ (fvS_FB σ) m s hpos hv'
    rw [hcp, ← hx] at e
    unfold wsub W
    have hxl : x < 2^256 := by omega
    rw [Nat.mod_eq_of_lt hxl]
    rw [show m + (2^256 - x) = 2^256 + pkVal (fvS σ) (subC m s) by omega, Nat.add_mod_left,
      Nat.mod_eq_of_lt (by omega)]
  · trivial

theorem pkAndA_sound (σ : Nat → Bool) (A : Nat → Nat) (m x : Nat) (s : List Slot) (hv : validS s = true)
    (hx : x = pkVal (fvS σ) s) : Rep σ A (wand m x) (pkAndA m s) := by
  unfold pkAndA
  split
  · rename_i s' hs'
    split
    · rename_i hv'
      refine ⟨hv', ?_⟩
      unfold wand
      rw [Nat.and_comm, hx, pkVal_or _ (fvS_FB σ) s hv, andM_or _ (fvS_FB σ) m s hv s' hs',
        pkVal_or _ (fvS_FB σ) s' hv']
    · trivial
  · trivial

theorem grdA_sound (σ : Nat → Bool) (A : Nat → Nat) (x y : Nat) (s1 s2 : List Slot) (h1 : validS s1 = true)
    (hx : x = pkVal (fvS σ) s1) (h2 : validS s2 = true) (hy : y = pkVal (fvS σ) s2) :
    Rep σ A (wor x y) (grdA s1 s2) := by
  unfold grdA
  split
  · rename_i hc
    show GrdRep _ (x ||| y) _
    rw [hx, hy]
    exact grd_of _ (fvS_FB σ) s1 s2 h1 h2 hc.1 hc.2
  · split
    · rename_i _ hc
      show GrdRep _ (x ||| y) _
      rw [hx, hy, Nat.or_comm]
      exact grd_of _ (fvS_FB σ) s2 s1 h2 h1 hc.1 hc.2
    · trivial

theorem binop_eq (o a b : Nat) :
    binop o a b = if o = 0x01 then wadd a b else if o = 0x02 then wmul a b else if o = 0x03 then wsub a b
      else if o = 0x06 then wmod a b else if o = 0x16 then wand a b else if o = 0x17 then wor a b
      else if o = 0x18 then wxor a b else if o = 0x1b then wshl a b else if o = 0x1c then wshr a b else 0 := rfl

theorem abin_sound (σ : Nat → Bool) (A : Nat → Nat) (o : Nat) (x y : Nat) (a b : AA) (ha : ARep σ A x a)
    (hb : ARep σ A y b) : Rep σ A (binop o x y) (abin o a b) := by
  cases a with
  | c m =>
    have hxm : x = m := ha
    rw [hxm]
    cases b with
    | c n => trivial
    | a v =>
      cases v with
      | w l =>
        have hw : WAg σ l y := hb
        simp only [abin]
        by_cases h16 : o = 0x16
        · subst h16
          rw [if_pos rfl]
          split
          · rename_i hc
            have := wag_and σ (ofNatW m) l m y ⟨ofNatW_length m, (bv_ofNatW σ m hc.1).symm⟩ hw
            exact this
          · trivial
        · rw [if_neg h16]
          by_cases h1c : o = 0x1c
          · subst h1c
            rw [if_pos rfl]
            split
            · rename_i hl
              refine ⟨shrW_length m l hl, ?_⟩
              rw [hw.2, bv_shrW σ m l hl]
              rfl
            · trivial
          · rw [if_neg h1c]
            by_cases h01 : o = 0x01
            · subst h01
              rw [if_pos rfl]
              split
              · rename_i s hs
                obtain ⟨hv, hyv⟩ := parse_sound σ l y hw s hs
                exact pkAddA_sound σ A m y s hv hyv
              · trivial
            · rw [if_neg h01]; trivial
      | pk s =>
        obtain ⟨hv, hyv⟩ := hb
        simp only [abin]
        by_cases h16 : o = 0x16
        · subst h16; rw [if_pos rfl]; exact pkAndA_sound σ A m y s hv hyv
        · rw [if_neg h16]
          by_cases h01 : o = 0x01
          · subst h01; rw [if_pos rfl]; exact pkAddA_sound σ A m y s hv hyv
          · rw [if_neg h01]
            by_cases h03 : o = 0x03
            · subst h03; rw [if_pos rfl]; exact pkSubA_sound σ A m y s hv hyv
            · rw [if_neg h03]; trivial
      | _ => simp only [abin]; trivial
  | a v =>
    cases b with
    | c n => cases v <;> simp only [abin] <;> trivial
    | a v' =>
      cases v with
      | w l1 =>
        cases v' with
        | w l2 =>
          simp only [abin]
          split
          · rename_i hc
            obtain ⟨ho, hl1, hl2⟩ := hc
            subst ho
            have h1 : WAg σ l1 x := ha
            have h2 : WAg σ l2 y := hb
            refine ⟨addW_length l1 l2 hl1 hl2, ?_⟩
            rw [bv_addW σ l1 l2 hl1 hl2, ← h1.2, ← h2.2]
            rfl
          · trivial
        | _ => simp only [abin]; trivial
      | pk s1 =>
        cases v' with
        | pk s2 =>
          simp only [abin]
          split
          · rename_i ho
            subst ho
            exact grdA_sound σ A x y s1 s2 ha.1 ha.2 hb.1 hb.2
          · trivial
        | _ => simp only [abin]; trivial
      | acc j s =>
        cases v' with
        | grd s' =>
          simp only [abin]
          split
          · rename_i hc
            obtain ⟨ho, hcp⟩ := hc
            subst ho
            obtain ⟨w, hxw, hw⟩ := ha
            refine ⟨w ||| y, ?_, grd_union _ w y s s' hw hb hcp⟩
            show x ||| y = _
            rw [hxw, Nat.or_assoc]
          · trivial
        | _ => simp only [abin]; trivial
      | _ => cases v' <;> simp only [abin] <;> trivial

theorem rep_upd (σ : Nat → Bool) (A : Nat → Nat) (ρ : Nat → Nat) (env : Nat → AV) (h : ∀ i, Rep σ A (ρ i) (env i))
    (n x : Nat) (v : AV) (hv : Rep σ A x v) : ∀ i, Rep σ A (upd ρ n x i) (aupd env n v i) := by
  intro i
  unfold upd aupd
  by_cases hi : i = n
  · rw [if_pos hi, if_pos hi]; exact hv
  · rw [if_neg hi, if_neg hi]; exact h i

theorem astepPI_sound (σ : Nat → Bool) (A : Nat → Nat) (c : CS) (st st' : AState) (p : PI)
    (h : SRep σ A c st) (hs : astepPI st p = some st') : SRep σ A (evalPI c p) st' := by
  obtain ⟨hn, henv, hmem⟩ := h
  cases p with
  | ld a =>
    cases a with
    | k addr =>
      simp only [astepPI] at hs; cases hs
      refine ⟨by simp [evalPI, hn], ?_, hmem⟩
      simp only [evalPI, aval]
      rw [hn]
      exact rep_upd σ A _ _ henv _ _ _ (show Rep σ A (wordAt c.mem addr) (.w (mloadW (lookM st.mem) addr)) from
        ⟨mloadW_length _ _, bv_mloadW σ (lookM st.mem) c.mem hmem addr⟩)
    | v i =>
      simp only [astepPI] at hs; cases hs
      refine ⟨by simp [evalPI, hn], ?_, hmem⟩
      simp only [evalPI]
      rw [hn]
      exact rep_upd σ A _ _ henv _ _ _ (show Rep σ A _ .top from trivial)
  | st a x =>
    cases a with
    | k addr =>
      cases x with
      | v i =>
        simp only [astepPI] at hs
        split at hs
        · rename_i l hl
          split at hs
          · rename_i hlen
            cases hs
            have hw : WAg σ l (c.ρ i) := by have := henv i; rw [hl] at this; exact this
            refine ⟨hn, henv, ?_⟩
            simp only [evalPI, aval]
            rw [hw.2]
            intro x
            rw [lookM_prune, lookM_cons]
            exact mstoreW_ag σ (lookM st.mem) c.mem hmem addr l hlen x
          · cases hs
        · cases hs
      | k _ => simp [astepPI] at hs
    | v _ => simp [astepPI] at hs
  | mm a b m =>
    simp only [astepPI] at hs; cases hs
    refine ⟨by simp [evalPI, hn], ?_, hmem⟩
    simp only [evalPI]
    rw [hn]
    exact rep_upd σ A _ _ henv _ _ _ (show Rep σ A _ .top from trivial)
  | bin o a b =>
    simp only [astepPI] at hs; cases hs
    refine ⟨by simp [evalPI, hn], ?_, hmem⟩
    simp only [evalPI]
    rw [hn]
    exact rep_upd σ A _ _ henv _ _ _
      (abin_sound σ A o _ _ _ _ (aget_rep σ A c st ⟨hn, henv, hmem⟩ a) (aget_rep σ A c st ⟨hn, henv, hmem⟩ b))

/-! Forgetting values that are not used again. -/

def argIds : Arg → List Nat
  | .v i => [i]
  | .k _ => []

def piIds : PI → List Nat
  | .bin _ a b => argIds a ++ argIds b
  | .mm a b m => argIds a ++ argIds b ++ argIds m
  | .ld a => argIds a
  | .st a x => argIds a ++ argIds x

/-- The values read by the rest of the program or left as outputs. -/
def liveIn (rest : List PI) (outs : List Nat) (i : Nat) : Bool :=
  outs.contains i || rest.any (fun p => (piIds p).contains i)

def weaken (keep : Nat → Bool) (st : AState) : AState := ⟨st.env.filter (fun e => keep e.1), st.mem, st.n⟩

theorem lookE_filter (keep : Nat → Bool) (env : List (Nat × AV)) (i : Nat) :
    lookE (env.filter (fun e => keep e.1)) i = if keep i then lookE env i else .top := by
  induction env with
  | nil => simp [lookE]
  | cons e r ih =>
    obtain ⟨j, v⟩ := e
    by_cases hk : keep j = true
    · have : ((j, v) :: r).filter (fun e => keep e.1) = (j, v) :: r.filter (fun e => keep e.1) := by
        simp [List.filter_cons, hk]
      rw [this]
      show (if i = j then v else lookE (r.filter (fun e => keep e.1)) i) = if keep i then (if i = j then v else lookE r i) else .top
      by_cases hij : i = j
      · subst hij; simp [hk]
      · rw [if_neg hij, ih, if_neg hij]
    · have : ((j, v) :: r).filter (fun e => keep e.1) = r.filter (fun e => keep e.1) := by
        simp [List.filter_cons, hk]
      rw [this, ih]
      show _ = if keep i then (if i = j then v else lookE r i) else .top
      by_cases hij : i = j
      · subst hij; simp [hk]
      · rw [if_neg hij]

theorem weaken_sound (σ : Nat → Bool) (A : Nat → Nat) (c : CS) (st : AState) (keep : Nat → Bool)
    (h : SRep σ A c st) : SRep σ A c (weaken keep st) := by
  refine ⟨h.1, ?_, h.2.2⟩
  intro i
  show Rep σ A _ (lookE (st.env.filter (fun e => keep e.1)) i)
  rw [lookE_filter]
  split
  · exact h.2.1 i
  · trivial

theorem aexec_sound (σ : Nat → Bool) (A : Nat → Nat) (l : List PI) :
    ∀ (c : CS) (st st' : AState), SRep σ A c st → aexec st l = some st' → SRep σ A (evalL c l) st' := by
  induction l with
  | nil => intro c st st' h hs; simp only [aexec] at hs; cases hs; exact h
  | cons p l ih =>
    intro c st st' h hs
    simp only [aexec] at hs
    split at hs
    · rename_i st1 h1
      exact ih (evalPI c p) st1 st' (astepPI_sound σ A c st st1 p h h1) hs
    · cases hs

end L16b
