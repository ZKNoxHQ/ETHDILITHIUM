/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/Trans.lean to the helper V20.
   From the output template of round k (formulas `chiF`, valuation of the lanes before the round) to
   the input template of round k + 1 (atoms, valuation of the lanes after `kRound`). -/
import L23a.H.Tmpl

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Host

theorem cxor_some (f g : Form) : ∃ h, cxor (some f) (some g) = some h := by
  unfold cxor
  split <;> simp_all [cnot]

theorem cxor_inv (σ : Nat → Bool) (b : Bool) (f g : Form) (h : cellOK σ b (cxor (some f) (some g))) :
    b = (evalF σ f ^^ evalF σ g) := by
  have h2 := cxor_ok σ (evalF σ f) (evalF σ g) (some f) (some g) rfl rfl
  obtain ⟨k, hk⟩ := cxor_some f g
  rw [hk] at h h2
  simp only [cellOK] at h h2
  rw [← h, ← h2]

theorem eval_slot (σ : Nat → Bool) (r j : Nat) (f : Form) (hr : r < 64) (hj : j < 64) :
    evalF (rotV (64 - j) σ) (rotF ((63 - r) % 64) f) = evalF (rotV ((127 - j - r) % 64) σ) f := by
  rw [evalF_rotF, rotV_rotV, ← rotV_mod, show ((63 - r) % 64 + (64 - j)) % 64 = (127 - j - r) % 64 by omega]

theorem posV_eq (ρ : Nat → Bool) (p : Nat) : posV ρ p = rotV (64 - p % 64) ρ := rfl

theorem eval_chiF (A : Nat → Nat) (l e : Nat) (he : e < 64) :
    evalF (rotV e (ρA A)) (chiF l) =
      (kB A l e ^^ (!kB A ((l % 5 + 1) % 5 + 5 * (l / 5)) e && kB A ((l % 5 + 2) % 5 + 5 * (l / 5)) e)) := by
  simp only [chiF, evalF, par_bMask A _ e he, Bool.xor_false, Bool.xor_true]

theorem eval_atomF (A : Nat → Nat) (l e : Nat) (hl : l < 25) (he : e < 64) :
    evalF (rotV e (ρA A)) (atomF l) = (A l).testBit e := by
  simp only [atomF, evalF, Bool.xor_false]
  have := par_atom A e l 0 (by decide) (by omega)
  rw [Nat.add_zero, Nat.zero_add, Nat.mod_eq_of_lt he] at this
  exact this

/-- The cell of one lane: from the output of the round to the input of the next. -/
theorem slot_trans (a : Array UInt64) (c : UInt64) (r l p : Nat) (b : Bool) (hr : r < 64) (hl : l < 25)
    (h : cellOK (posV (ρA fun s => (a[s]!).toNat) p) b (slotCell chiF c.toNat r l (p % 64))) :
    cellOK (posV (ρA fun s => ((kRound a c)[s]!).toNat) p) b (slotCell atomF 0 r l (p % 64)) := by
  have hj : p % 64 < 64 := Nat.mod_lt _ (by decide)
  have he : (127 - p % 64 - r) % 64 < 64 := Nat.mod_lt _ (by decide)
  have key := kRound_bit a c l _ hl he
  unfold slotCell at h ⊢
  rw [posV_eq] at h ⊢
  split
  · next hl0 =>
    subst hl0
    rw [if_pos rfl] at h
    have hb := cxor_inv _ _ _ _ h
    rw [eval_slot _ r _ _ hr hj, eval_chiF _ _ _ he] at hb
    simp only [evalF_const] at hb
    have := cxor_ok (rotV (64 - p % 64) (ρA fun s => ((kRound a c)[s]!).toNat))
      (((kRound a c)[0]!).toNat.testBit ((127 - p % 64 - r) % 64)) false (some (rotF ((63 - r) % 64) (atomF 0)))
      (some (Form.lin 0 ((0 : Nat).testBit ((127 - p % 64 - r) % 64))))
      (by simp only [cellOK]; rw [eval_slot _ r _ _ hr hj, eval_atomF _ 0 _ (by decide) he])
      (by simp only [cellOK, evalF_const, Nat.zero_testBit])
    rw [Bool.xor_false, key] at this
    rw [hb]
    simpa [kO] using this
  · next hl0 =>
    rw [if_neg hl0] at h
    simp only [cellOK] at h ⊢
    rw [eval_slot _ r _ _ hr hj] at h ⊢
    rw [eval_atomF _ l _ hl he, key, ← h, eval_chiF _ _ _ he]
    have h0 : (l == 0) = false := by simp [hl0]
    simp only [kO, h0, Bool.false_and, Bool.xor_false]

theorem getD_lt (L : List Nat) (s : Nat) (h : ∀ x ∈ L, x < 25) : L.getD s 0 < 25 := by
  rw [List.getD_eq_getElem?_getD]
  cases hs : L[s]? with
  | none => simp
  | some v => simpa using h v (List.mem_of_getElem? hs)

theorem layout_lt (t s : Nat) : (LAYOUT.getD t []).getD s 0 < 25 := by
  apply getD_lt
  intro x hx
  rw [List.getD_eq_getElem?_getD] at hx
  cases ht : LAYOUT[t]? with
  | none => simp [ht] at hx
  | some L =>
    rw [ht, Option.getD_some] at hx
    have hL := List.mem_of_getElem? ht
    have : ∀ L ∈ LAYOUT, ∀ x ∈ L, x < 25 := by decide
    exact this L hL x hx

theorem word_trans (a : Array UInt64) (c : UInt64) (r t x : Nat) (hr : r < 64) (ht : t < 7)
    (h : WordOK (ρA fun s => (a[s]!).toNat) x (tmplW chiF c.toNat r t)) :
    WordOK (ρA fun s => ((kRound a c)[s]!).toNat) x (tmplW atomF 0 r t) := by
  obtain ⟨h1, h2, h3⟩ := h
  refine ⟨h1, wlen_tmplW _ _ _ _ ht, ?_⟩
  rw [segsOK_iff] at h3 ⊢
  intro p hp
  rw [wlen_tmplW _ _ _ _ ht] at hp
  have := h3 p (by rw [wlen_tmplW _ _ _ _ ht]; exact hp)
  rw [Nat.zero_add] at this ⊢
  rw [cellAt_tmplW _ _ _ _ _ ht hp] at this ⊢
  split
  · trivial
  · next hd =>
    rw [if_neg hd] at this
    exact slot_trans a c r _ p _ hr (layout_lt t _) this

/-! Cells that do not depend on the valuation. -/

def cst3 : Cell → Bool
  | none => true
  | some (.lin 0 _) => true
  | _ => false

theorem cst3_ok (σ σ' : Nat → Bool) (b : Bool) (c : Cell) (hc : cst3 c = true) (h : cellOK σ b c) : cellOK σ' b c := by
  match c, hc with
  | none, _ => trivial
  | some (.lin 0 d), _ => simp only [cellOK, evalF_const] at h ⊢; exact h

theorem segs_free (ρ ρ' : Nat → Bool) (bit : Nat → Bool) :
    ∀ (w : List Seg) (q : Nat), w.all (fun s => cst3 s.2) = true → SegsOK ρ bit q w → SegsOK ρ' bit q w
  | [], _, _, _ => trivial
  | (n, c) :: w, q, hw, ⟨h1, h2⟩ => by
    simp only [List.all_cons, Bool.and_eq_true] at hw
    exact ⟨fun j hj => cst3_ok _ _ _ c hw.1 (h1 j hj), segs_free ρ ρ' bit w (q + n) hw.2 h2⟩

theorem lowStack_free : lowStack.all (fun w => w.all fun s => cst3 s.2) = true := by decide
theorem memRaw_free : memRaw.all (fun s => cst3 s.2) = true := by decide

theorem words_free (ρ ρ' : Nat → Bool) : ∀ (xs : List Nat) (ws : List Word),
    ws.all (fun w => w.all fun s => cst3 s.2) = true → WordsOK ρ xs ws → WordsOK ρ' xs ws
  | [], [], _, _ => trivial
  | x :: xs, w :: ws, hw, ⟨h1, h2⟩ => by
    simp only [List.all_cons, Bool.and_eq_true] at hw
    exact ⟨⟨h1.1, h1.2.1, segs_free ρ ρ' _ w 0 hw.1 h1.2.2⟩, words_free ρ ρ' xs ws hw.2 h2⟩
  | [], _ :: _, _, h | _ :: _, [], _, h => by simp [WordsOK] at h

theorem words_map (ρ ρ' : Nat → Bool) (f g : Nat → Word) (rest : List Word)
    (hfg : ∀ t ∈ (List.range 7), ∀ x, WordOK ρ x (f t) → WordOK ρ' x (g t))
    (hr : ∀ xs, WordsOK ρ xs rest → WordsOK ρ' xs rest) :
    ∀ (L : List Nat) (xs : List Nat), (∀ t ∈ L, t < 7) → WordsOK ρ xs (L.map f ++ rest) → WordsOK ρ' xs (L.map g ++ rest)
  | [], xs, _, h => hr xs h
  | t :: L, [], _, h => by simp [WordsOK] at h
  | t :: L, x :: xs, hL, ⟨h1, h2⟩ =>
    ⟨hfg t (List.mem_range.2 (hL t (by simp))) x h1, words_map ρ ρ' f g rest hfg hr L xs (fun u hu => hL u (by simp [hu])) h2⟩

/-- The state after round k, read as the state before round k + 1. -/
theorem state_trans (a : Array UInt64) (c : UInt64) (r : Nat) (hr : r < 64) (ord : List Nat) (hord : ∀ t ∈ ord, t < 7)
    (st : List Nat) (mem : Nat → Nat)
    (h : StOK (ρA fun s => (a[s]!).toNat) st mem ⟨stateK chiF c.toNat r ord ++ lowStack, memRaw⟩) :
    StOK (ρA fun s => ((kRound a c)[s]!).toNat) st mem ⟨stateK atomF 0 r ord ++ lowStack, memRaw⟩ := by
  obtain ⟨h1, h2⟩ := h
  refine ⟨?_, h2.1, segs_free _ _ _ memRaw 0 memRaw_free h2.2⟩
  exact words_map _ _ _ _ lowStack (fun t ht x hx => word_trans a c r t x hr (List.mem_range.1 ht) hx)
    (fun xs hx => words_free _ _ xs lowStack lowStack_free hx) ord.reverse st (fun t ht => hord t (List.mem_reverse.1 ht)) h1

end MLDSA.KS.Helper.V
