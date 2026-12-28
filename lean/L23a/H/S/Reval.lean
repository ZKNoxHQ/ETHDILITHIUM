/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/Reval.lean to the helper V20.
   L2b: a change of valuation. Runs computed under a valuation ρ (the atoms of the calldata, or of a
   state and a block) describe the same bits as a template under another valuation ρ' (the atoms of
   the lanes before the rounds), when every atom α of the template that is read is given by `σ α`: a
   mask of atoms of ρ and a constant, with ρ' α = parity of ρ on the mask, XOR the constant. The check
   compares position by position; a cell of the template that is constant or unknown is compared by
   `cellLe` instead. -/
import L23a.H.Trans

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS

/-- The atom read by the formula `.lin (2 ^ a) false` at position P. -/
def atomAt (P a : Nat) : Nat := 64 * (a / 64) + (a % 64 + (64 - P % 64)) % 64

def cellR (σ : Nat → Option (Nat × Bool)) (P : Nat) (c d : Cell) : Bool :=
  (cst3 d && cellLe c d) ||
  match d, c with
  | some (.lin md false), some (.lin mc cc) =>
    md == 2 ^ md.log2 && decide (md.log2 < 64 * NB) &&
    match σ (atomAt P md.log2) with
    | some (m, b) => rotM (64 - P % 64) mc == m && cc == b
    | none => false
  | _, _ => false

theorem atomAt_eval (ρ : Nat → Bool) (P a : Nat) (ha : a < 64 * NB) :
    evalF (posV ρ P) (.lin (2 ^ a) false) = ρ (atomAt P a) := by
  simp only [evalF, Bool.xor_false, posV]
  rw [par_pow _ _ ha]
  rfl

theorem cellR_ok (ρ ρ' : Nat → Bool) (σ : Nat → Option (Nat × Bool))
    (hσ : ∀ α p, σ α = some p → ρ' α = (par ρ p.1 ^^ p.2)) (P : Nat) (b : Bool) (c d : Cell)
    (h : cellR σ P c d = true) (hc : cellOK (posV ρ P) b c) : cellOK (posV ρ' P) b d := by
  unfold cellR at h
  simp only [Bool.or_eq_true, Bool.and_eq_true] at h
  rcases h with ⟨h1, h2⟩ | h
  · exact cst3_ok _ _ _ d h1 (cellLe_ok _ _ _ _ h2 hc)
  · split at h
    · next md mc cc =>
      simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at h
      obtain ⟨⟨hm, ha⟩, h3⟩ := h
      split at h3
      · next m b' hs =>
        simp only [Bool.and_eq_true, beq_iff_eq] at h3
        obtain ⟨h4, h5⟩ := h3
        simp only [cellOK] at hc ⊢
        rw [hm, atomAt_eval ρ' P _ ha, hσ _ _ hs, ← hc]
        simp only [evalF, posV]
        rw [← par_rotM, h4, h5]
      · cases h3
    · cases h

def revalW (σ : Nat → Option (Nat × Bool)) (w e : Word) : Bool :=
  wlen w == 256 && wlen e == 256 && (List.range 256).all fun P => cellR σ P (cellAt w P) (cellAt e P)

theorem revalW_ok (ρ ρ' : Nat → Bool) (σ : Nat → Option (Nat × Bool))
    (hσ : ∀ α p, σ α = some p → ρ' α = (par ρ p.1 ^^ p.2)) (x : Nat) (w e : Word) (hw : WordOK ρ x w)
    (h : revalW σ w e = true) : WordOK ρ' x e := by
  unfold revalW at h
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at h
  obtain ⟨⟨_, he⟩, h3⟩ := h
  refine ⟨hw.1, he, (segsOK_iff _ _ _ 0).2 fun p hp => ?_⟩
  rw [he] at hp
  have := (segsOK_iff _ _ _ 0).1 hw.2.2 p (by rw [hw.2.1]; exact hp)
  rw [Nat.zero_add] at this ⊢
  exact cellR_ok ρ ρ' σ hσ _ _ _ _ (h3 p hp) this

def revalWs (σ : Nat → Option (Nat × Bool)) : List Word → List Word → Bool
  | [], [] => true
  | w :: ws, e :: es => revalW σ w e && revalWs σ ws es
  | _, _ => false

theorem revalWs_ok (ρ ρ' : Nat → Bool) (σ : Nat → Option (Nat × Bool))
    (hσ : ∀ α p, σ α = some p → ρ' α = (par ρ p.1 ^^ p.2)) :
    ∀ (xs : List Nat) (ws es : List Word), WordsOK ρ xs ws → revalWs σ ws es = true → WordsOK ρ' xs es
  | [], [], [], _, _ => trivial
  | x :: xs, w :: ws, e :: es, ⟨h1, h2⟩, h => by
    simp only [revalWs, Bool.and_eq_true] at h
    exact ⟨revalW_ok ρ ρ' σ hσ x w e h1 h.1, revalWs_ok ρ ρ' σ hσ xs ws es h2 h.2⟩
  | [], _ :: _, _, h, _ | _ :: _, [], _, h, _ => by simp [WordsOK] at h
  | _, [], _ :: _, _, h | _, _ :: _, [], _, h => by simp [revalWs] at h

/-- The same for memory: positions [0, n). -/
def revalM (σ : Nat → Option (Nat × Bool)) (n : Nat) (ms es : List Seg) : Bool :=
  decide (wlen es = n) && decide (n ≤ wlen ms) && (List.range n).all fun P => cellR σ P (cellAt ms P) (cellAt es P)

theorem revalM_ok (ρ ρ' : Nat → Bool) (σ : Nat → Option (Nat × Bool))
    (hσ : ∀ α p, σ α = some p → ρ' α = (par ρ p.1 ^^ p.2)) (bit : Nat → Bool) (n : Nat) (ms es : List Seg)
    (hm : SegsOK ρ bit 0 ms) (h : revalM σ n ms es = true) : SegsOK ρ' bit 0 es := by
  unfold revalM at h
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at h
  obtain ⟨⟨he, hn⟩, h3⟩ := h
  refine (segsOK_iff _ _ _ 0).2 fun p hp => ?_
  rw [he] at hp
  have := (segsOK_iff _ _ _ 0).1 hm p (by omega)
  rw [Nat.zero_add] at this ⊢
  exact cellR_ok ρ ρ' σ hσ _ _ _ _ (h3 p hp) this

end MLDSA.KS.Helper.V
