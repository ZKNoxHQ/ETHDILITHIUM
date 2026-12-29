/- SPDX-License-Identifier: MIT
   The check of `H4/Sim.lean` is sound: one segment. -/
import H4.Sim
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-! Valuations. -/

def upd (ρ : Nat → Nat) (n w : Nat) : Nat → Nat := fun i => if i = n then w else ρ i

def Sl.bd (nv : Nat) : Sl → Prop
  | .v n => n < nv
  | .c _ => True

theorem upd_self (ρ : Nat → Nat) (n w : Nat) : upd ρ n w n = w := if_pos rfl

theorem val_upd {ρ : Nat → Nat} {nv w : Nat} {a : Sl} (h : a.bd nv) : a.val (upd ρ nv w) = a.val ρ := by
  cases a with
  | v n => exact if_neg (Nat.ne_of_lt h)
  | c k => rfl

theorem vals_upd {ρ : Nat → Nat} {nv w : Nat} {l : List Sl} (h : ∀ a ∈ l, a.bd nv) :
    vals (upd ρ nv w) l = vals ρ l := List.map_congr_left fun a ha => val_upd (h a ha)

theorem bd_succ {nv : Nat} {a : Sl} (h : a.bd nv) : a.bd (nv + 1) := by
  cases a with
  | v n => exact Nat.lt_succ_of_lt h
  | c k => trivial

/-- The memories of the two sides. -/
def MR (D W : Nat) (x : Xs) (ρ : Nat → Nat) (m0 m1 : Nat → Nat) : Prop :=
  match x with
  | none => m1 = m0
  | some l => (∀ a, (a < D ∨ D + W ≤ a) → m1 a = m0 a) ∧ ∀ e ∈ l, wordAt m1 e.1 = e.2.val ρ % 2^256

/-- The slots of the known words are bounded. -/
def Xb (nv : Nat) (x : Xs) : Prop := ∀ l, x = some l → ∀ e ∈ l, Sl.bd nv e.2

theorem MR.upd {D W : Nat} {x : Xs} {ρ : Nat → Nat} {m0 m1 : Nat → Nat} {nv w : Nat} (h : MR D W x ρ m0 m1)
    (hb : Xb nv x) : MR D W x (upd ρ nv w) m0 m1 := by
  cases x with
  | none => exact h
  | some l => exact ⟨h.1, fun e he => by rw [h.2 e he, val_upd (hb l rfl e he)]⟩

theorem disj_iff {a n b m : Nat} (h : disj a n b m = true) : a + n ≤ b ∨ b + m ≤ a := by
  simp only [disj, Bool.or_eq_true, Nat.ble_eq] at h
  exact h

/-- What may be read is the same. -/
theorem MR.read {D W : Nat} {x : Xs} {ρ : Nat → Nat} {m0 m1 : Nat → Nat} (h : MR D W x ρ m0 m1) {a n : Sl}
    (hr : rdOK D W x a n = true) : ∀ i, i < n.val ρ → m1 (a.val ρ + i) = m0 (a.val ρ + i) := by
  intro i hi
  cases x with
  | none => rw [show m1 = m0 from h]
  | some s =>
    cases a with
    | v _ => cases hr
    | c a =>
      cases n with
      | v _ => cases hr
      | c n =>
        rcases disj_iff hr with h1 | h1
        · exact h.1 _ (Or.inl (by simp only [Sl.val] at hi ⊢; omega))
        · exact h.1 _ (Or.inr (by simp only [Sl.val] at hi ⊢; omega))

theorem MR.word {D W : Nat} {x : Xs} {ρ : Nat → Nat} {m0 m1 : Nat → Nat} (h : MR D W x ρ m0 m1) {a : Sl}
    (hr : rdOK D W x a (.c 32) = true) : wordAt m1 (a.val ρ) = wordAt m0 (a.val ρ) := by
  rw [wordAt_eq, wordAt_eq]
  exact wordN_congr _ _ _ _ (fun i hi => h.read hr i hi)

theorem MR.readMem {D W : Nat} {x : Xs} {ρ : Nat → Nat} {m0 m1 : Nat → Nat} (h : MR D W x ρ m0 m1) {a n : Sl}
    (hr : rdOK D W x a n = true) : readMem m1 (a.val ρ) (n.val ρ) = readMem m0 (a.val ρ) (n.val ρ) :=
  List.map_congr_left fun i hi => h.read hr i (List.mem_range.mp hi)

structure Inv (G : Gl) (F : Nat → Nat) (E0 : Env3) (ρ : Nat → Nat) (m0 m1 : Nat → Nat) (rds nv : Nat) (s0 s1 : List Sl) (q qa : List Q)
    (x : Xs) (ce : List (Nat × Nat)) : Prop where
  fx : G.nf ≤ nv ∧ ∀ i, i < G.nf → ρ i = F i
  b0 : ∀ a ∈ s0, a.bd nv
  b1 : ∀ a ∈ s1, a.bd nv
  bx : Xb nv x
  bq : ∀ e ∈ qa, e.id < nv ∧ ∀ a ∈ e.a, a.bd nv
  vq : ∀ e ∈ qa, ρ e.id = pv E0 e.o (vals ρ e.a) m0 rds
  pq : ∀ e ∈ qa, (e.o, e.a.length) ∈ pures
  hq : ∀ e ∈ q, e ∈ qa
  mr : MR G.D G.W x ρ m0 m1
  hc : ∀ e ∈ ce, wordAt m0 e.1 = e.2

section
variable {G : Gl} {F : Nat → Nat} {E0 E : Env3} {ρ : Nat → Nat} {m0 m1 : Nat → Nat} {rds nv : Nat} {s0 s1 : List Sl} {q qa : List Q}
  {x : Xs} {ce : List (Nat × Nat)}

theorem Inv.fresh (I : Inv G F E0 ρ m0 m1 rds nv s0 s1 q qa x ce) (w : Nat) :
    Inv G F E0 (upd ρ nv w) m0 m1 rds (nv + 1) s0 s1 q qa x ce where
  fx := ⟨Nat.le_succ_of_le I.fx.1, fun i hi => (if_neg (Nat.ne_of_lt (Nat.lt_of_lt_of_le hi I.fx.1))).trans (I.fx.2 i hi)⟩
  b0 a h := bd_succ (I.b0 a h)
  b1 a h := bd_succ (I.b1 a h)
  bx l h e he := bd_succ (I.bx l h e he)
  bq e h := ⟨Nat.lt_succ_of_lt (I.bq e h).1, fun a ha => bd_succ ((I.bq e h).2 a ha)⟩
  vq e h := by
    rw [vals_upd (I.bq e h).2, ← I.vq e h]
    exact if_neg (Nat.ne_of_lt (I.bq e h).1)
  pq := I.pq
  hq := I.hq
  mr := I.mr.upd I.bx
  hc := I.hc

theorem Inv.st0 (I : Inv G F E0 ρ m0 m1 rds nv s0 s1 q qa x ce) (s : List Sl) (h : ∀ a ∈ s, a.bd nv) :
    Inv G F E0 ρ m0 m1 rds nv s s1 q qa x ce := { I with b0 := h }

theorem Inv.st1 (I : Inv G F E0 ρ m0 m1 rds nv s0 s1 q qa x ce) (s : List Sl) (h : ∀ a ∈ s, a.bd nv) :
    Inv G F E0 ρ m0 m1 rds nv s0 s q qa x ce := { I with b1 := h }

end

/-! What `mv1` does to the bounds. -/

theorem bd_get {nv : Nat} {st : List Sl} (h : ∀ a ∈ st, a.bd nv) {i : Nat} {a : Sl} (ha : st[i]? = some a) : a.bd nv :=
  h a (List.mem_of_getElem? ha)

theorem bd_set {nv : Nat} {st : List Sl} (h : ∀ a ∈ st, a.bd nv) {i : Nat} {a : Sl} (ha : a.bd nv) :
    ∀ b ∈ st.set i a, b.bd nv := by
  intro b hb
  rcases List.mem_or_eq_of_mem_set hb with h1 | rfl
  · exact h b h1
  · exact ha

theorem bd_sw {nv : Nat} {st st' : List Sl} (h : ∀ a ∈ st, a.bd nv) {i j : Nat} (hs : swS st i j = some st') :
    ∀ a ∈ st', a.bd nv := by
  unfold swS at hs
  split at hs
  · rename_i a b ha hb
    cases hs
    exact bd_set (bd_set h (bd_get h hb)) (bd_get h ha)
  · cases hs

/-- The bounds of the stack after a move. -/
def BdM (nv : Nat) : Mv → Prop
  | .go _ s => ∀ a ∈ s, a.bd nv
  | _ => True

theorem bd_cons {nv : Nat} {a : Sl} {s : List Sl} (ha : a.bd nv) (hs : ∀ a ∈ s, a.bd nv) : ∀ b ∈ a :: s, b.bd nv := by
  intro b hb
  rcases List.mem_cons.mp hb with rfl | hb
  · exact ha
  · exact hs b hb

theorem bd_tail {nv : Nat} {a : Sl} {s : List Sl} (h : ∀ b ∈ a :: s, b.bd nv) : ∀ b ∈ s, b.bd nv :=
  fun b hb => h b (List.mem_cons_of_mem _ hb)

theorem bdm_cond {nv : Nat} {b : Bool} {m m' : Mv} (h : BdM nv m) (h' : BdM nv m') : BdM nv (bif b then m else m') := by
  cases b
  · exact h'
  · exact h

theorem mv1_bd (I : Img) (pc nv : Nat) (hn : I.nf ≤ nv) (st : List Sl) (h : ∀ a ∈ st, a.bd nv) : BdM nv (mv1 I pc st) := by
  unfold mv1
  simp only [fN_eq, fS_eq]
  cases hm : imF I.im pc with
  | some i =>
    dsimp only
    cases hi : Nat.blt i I.nf with
    | true => exact bd_cons (Nat.lt_of_lt_of_le (Nat.blt_eq.mp hi) hn) h
    | false => trivial
  | none =>
  dsimp only
  refine bdm_cond (bdm_cond (bd_cons (a := .c _) True.intro h) trivial) (bdm_cond ?_ trivial)
  refine bdm_cond ?_ (bdm_cond ?_ (bdm_cond ?_ (bdm_cond ?_ (bdm_cond h (bdm_cond ?_ (bdm_cond ?_ (bdm_cond ?_ trivial)))))))
  · cases hg : st[natCode I.N I.n pc - 0x80]? with
    | none => trivial
    | some a => exact bd_cons (bd_get h hg) h
  · cases st with
    | nil => trivial
    | cons a st =>
      dsimp only
      cases hg : st[natCode I.N I.n pc - 0x90]? with
      | none => trivial
      | some b => exact bd_cons (bd_get (bd_tail h) hg) (bd_set (bd_tail h) (h _ (List.mem_cons_self ..)))
  · split <;> trivial
  · cases st with
    | nil => trivial
    | cons a st => exact bd_tail h
  · match st with
    | [] | .v _ :: _ => trivial
    | .c d :: st => exact bdm_cond (bd_tail h) trivial
  rotate_left
  · match st with
    | [] | [.v _] | [.c _] | .v _ :: _ :: _ | .c _ :: .v _ :: _ => trivial
    | .c d :: .c k :: st' => exact bdm_cond (bd_tail (bd_tail h)) (bdm_cond (bd_tail (bd_tail h)) trivial)
  · refine bdm_cond trivial ?_
    refine bdm_cond (bdm_cond ?_ trivial) (bdm_cond (bdm_cond ?_ trivial) (bdm_cond ?_ trivial))
    · cases hg : st[decodeSingle (natCode I.N I.n (pc + 1)) - 1]? with
      | none => trivial
      | some a => exact bd_cons (bd_get h hg) h
    · cases hg : swS st 0 (decodeSingle (natCode I.N I.n (pc + 1))) with
      | none => trivial
      | some st' => exact bd_sw h hg
    · cases hg : swS st (decodePair (natCode I.N I.n (pc + 1))).1 (decodePair (natCode I.N I.n (pc + 1))).2 with
      | none => trivial
      | some st' => exact bd_sw h hg

end MLDSA.KS.H4.Sim
