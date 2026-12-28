/- SPDX-License-Identifier: MIT
   L23b: **metadata independence**. A frame whose code differs from another's only at or after a position ws
   (the CBOR metadata that solc appends after the final INVALID) runs exactly as the other, when every
   instruction start below ws reads only bytes below ws (or is INVALID, 0xfe) and every jump destination lies
   below ws (`Sealed`). Then the runs (Evm4, and the wire's Env5) are equal step for step (`runN4_withCode`,
   `runN5w_withCode`).

   `withCode E c`: the frame E with the code c. `rdLen o`: the bytes an instruction o reads from the code
   (PUSHn: 1 + n; DUPN/SWAPN/EXCHANGE of EIP-8024: 2; else 1). `step4_withCode`: one step only reads the code on
   [pc, pc + rdLen). -/
import L15.NoExt
import MLDSA.KS.Wire.Evm5
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L23b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4
open MLDSA.KS.Deploy (opLen isJD)
open L15 (Start Reachable JdStart NextPc)

/-- The frame E with the code c (same jump table, calldata, calls, storage...). -/
def withCode (E : Env3) (c : Nat → Nat) : Env3 := { E with toEnv := { E.toEnv with code := c } }

/-- The bytes that the instruction o reads from the code. -/
def rdLen (o : Nat) : Nat := if o = 0xe6 ∨ o = 0xe7 ∨ o = 0xe8 then 2 else opLen o

theorem wordN_congr (c c' : Nat → Nat) (p : Nat) : ∀ k, (∀ i, i < k → c' (p + i) = c (p + i)) →
    wordN k c' p = wordN k c p
  | 0, _ => rfl
  | k + 1, h => by
    rw [wordN_succ, wordN_succ, wordN_congr c c' p k (fun i hi => h i (by omega)), h k (by omega)]

theorem step2_withCode (E : Env) (c : Nat → Nat) (s : St) (h0 : c s.pc = E.code s.pc)
    (hw : 0x5f ≤ E.code s.pc ∧ E.code s.pc ≤ 0x7f →
      wordN (E.code s.pc - 0x5f) c (s.pc + 1) = wordN (E.code s.pc - 0x5f) E.code (s.pc + 1)) :
    step2 { E with code := c } (.run s) = step2 E (.run s) := by
  simp only [step2]
  rw [h0]
  by_cases hp : 0x5f ≤ E.code s.pc ∧ E.code s.pc ≤ 0x7f
  · rw [if_pos hp, if_pos hp, hw hp]
  · rw [if_neg hp, if_neg hp]; rfl

theorem ext_withCode (E : Env3) (c : Nat → Nat) (s : St) (m o : Nat)
    (h1 : o = 0xe6 ∨ o = 0xe7 ∨ o = 0xe8 → c (s.pc + 1) = E.toEnv.code (s.pc + 1)) :
    ext (withCode E c) s m o = ext E s m o := by
  by_cases he : o = 0xe6 ∨ o = 0xe7 ∨ o = 0xe8
  · have e := h1 he
    simp only [ext, withCode, e]
  · simp only [not_or] at he
    obtain ⟨h6, h7, h8⟩ := he
    simp only [ext, withCode, h6, h7, h8, ↓reduceIte]

theorem withCode_code (E : Env3) (c : Nat → Nat) : (withCode E c).toEnv.code = c := rfl

theorem withCode_toEnv (E : Env3) (c : Nat → Nat) : (withCode E c).toEnv = { E.toEnv with code := c } := rfl

theorem rdLen_pos (o : Nat) : 1 ≤ rdLen o := by
  unfold rdLen opLen; split
  · omega
  · split <;> omega

theorem opLen_le_rdLen (o : Nat) : opLen o ≤ rdLen o := by
  unfold rdLen; split
  · unfold opLen; rw [if_neg (by omega)]; omega
  · omega

/-- **One instruction reads the code only on [pc, pc + rdLen).** -/
theorem step3_withCode (E : Env3) (c : Nat → Nat) (s : St) (m : Nat)
    (hr : ∀ i, i < rdLen (E.toEnv.code s.pc) → c (s.pc + i) = E.toEnv.code (s.pc + i)) :
    step3 (withCode E c) (.run s, m) = step3 E (.run s, m) := by
  have h0 : c s.pc = E.toEnv.code s.pc := hr 0 (rdLen_pos _)
  have h1 : E.toEnv.code s.pc = 0xe6 ∨ E.toEnv.code s.pc = 0xe7 ∨ E.toEnv.code s.pc = 0xe8 →
      c (s.pc + 1) = E.toEnv.code (s.pc + 1) := fun h => hr 1 (by unfold rdLen; rw [if_pos h]; omega)
  have hw : 0x5f ≤ E.toEnv.code s.pc ∧ E.toEnv.code s.pc ≤ 0x7f →
      wordN (E.toEnv.code s.pc - 0x5f) c (s.pc + 1) = wordN (E.toEnv.code s.pc - 0x5f) E.toEnv.code (s.pc + 1) :=
    fun hp => wordN_congr _ _ _ _ (fun i hi => by
      have e := hr (1 + i) (by
        unfold rdLen; rw [if_neg (by omega)]; unfold opLen; split <;> omega)
      rwa [← Nat.add_assoc] at e)
  simp only [step3, withCode_code, h0]
  rw [ext_withCode E c s m _ h1, withCode_toEnv, step2_withCode _ _ _ h0 hw]

theorem step4_withCode (E : Env3) (c : Nat → Nat) (s : St) (m : Nat) (buf : List Nat)
    (hr : ∀ i, i < rdLen (E.toEnv.code s.pc) → c (s.pc + i) = E.toEnv.code (s.pc + i)) :
    step4 (withCode E c) ((.run s, m), buf) = step4 E ((.run s, m), buf) := by
  have h0 : c s.pc = E.toEnv.code s.pc := hr 0 (rdLen_pos _)
  have e3 := step3_withCode E c s m hr
  have er : rdNext (withCode E c).toEnv s buf = rdNext E.toEnv s buf := by
    unfold rdNext; rw [withCode_code, h0]; rfl
  simp only [step4, withCode_code, h0]
  rw [e3, er]

/-- INVALID halts (Evm4). -/
theorem step4_invalid (E : Env3) (s : St) (m : Nat) (buf : List Nat) (h : E.toEnv.code s.pc = 0xfe) :
    (step4 E ((.run s, m), buf)).1.1 = .fail := by
  simp only [step4, h]
  simp only [step3, ext, h]
  simp only [step2, h]
  rfl

/-! The simulation. -/

/-- **The code of a frame is sealed below ws**: every instruction start below ws reads only bytes below ws, or
    is INVALID; every jump destination is a start below ws. -/
def Sealed (c : Nat → Nat) (jd : Nat → Bool) (ws : Nat) : Prop :=
  (∀ t, Start c t → t < ws → t + rdLen (c t) < ws ∨ c t = 0xfe) ∧ (∀ d, jd d = true → Start c d ∧ d < ws)

/-- The state runs at a start below ws, or has stopped. -/
def InW (c : Nat → Nat) (ws : Nat) : (Res × Nat) × List Nat → Prop
  | ((.run s, _), _) => Start c s.pc ∧ s.pc < ws
  | _ => True

theorem rd_below (c : Nat → Nat) (jd : Nat → Bool) (ws : Nat) (S : Sealed c jd ws) (pc : Nat) (hs : Start c pc)
    (hw : pc < ws) : ∀ i, i < rdLen (c pc) → pc + i < ws := by
  intro i hi
  rcases S.1 pc hs hw with h | h
  · omega
  · rw [h] at hi; unfold rdLen opLen at hi; simp at hi; omega

/-- The next state of a run of Evm4 at a start below ws (sealed code). -/
theorem inW_step4 (E : Env3) (ws : Nat) (S : Sealed E.toEnv.code E.toEnv.jd ws) (s : St) (m : Nat)
    (buf : List Nat) (hx : Start E.toEnv.code s.pc ∧ s.pc < ws) : InW E.toEnv.code ws (step4 E ((.run s, m), buf)) := by
  generalize hy : step4 E ((.run s, m), buf) = y
  obtain ⟨⟨r', m'⟩, buf'⟩ := y
  cases r' with
  | run s' =>
    have hJ : JdStart E := fun d hd => (S.2 d hd).1
    have hn := L15.step4_pc E s s' m m' buf buf' hy
    refine ⟨L15.nextPc_start E hJ s s'.pc hx.1 hn, ?_⟩
    have hnf : E.toEnv.code s.pc ≠ 0xfe := by
      intro h; have := step4_invalid E s m buf h; rw [hy] at this; cases this
    rcases hn with e | e | ⟨e, ho, -⟩
    · rcases S.1 _ hx.1 hx.2 with h | h
      · have := opLen_le_rdLen (E.toEnv.code s.pc); omega
      · exact absurd h hnf
    · exact (S.2 _ e).2
    · rcases S.1 _ hx.1 hx.2 with h | h
      · unfold rdLen at h; rw [if_pos ho] at h; omega
      · exact absurd h hnf
  | _ => trivial

/-- **Metadata independence (Evm4)**: a frame whose code agrees with c below ws runs as the frame with the code
    c, from every start below ws (sealed code). -/
theorem runN4_withCode (E : Env3) (c : Nat → Nat) (ws : Nat) (hag : ∀ q, q < ws → c q = E.toEnv.code q)
    (S : Sealed E.toEnv.code E.toEnv.jd ws) :
    ∀ n x, InW E.toEnv.code ws x → runN4 (withCode E c) n x = runN4 E n x := by
  intro n
  induction n with
  | zero => intro x _; rfl
  | succ n ih =>
    intro x hx
    obtain ⟨⟨r, m⟩, buf⟩ := x
    cases r with
    | run s =>
      have e : step4 (withCode E c) ((.run s, m), buf) = step4 E ((.run s, m), buf) :=
        step4_withCode E c s m buf (fun i hi => hag _ (rd_below _ _ ws S s.pc hx.1 hx.2 i hi))
      show runN4 (withCode E c) n (step4 (withCode E c) ((.run s, m), buf)) = runN4 E n (step4 E ((.run s, m), buf))
      rw [e]
      exact ih _ (inW_step4 E ws S s m buf hx)
    | ret B => exact ih _ trivial
    | rev B => exact ih _ trivial
    | fail => exact ih _ trivial

theorem reach4_withCode (E : Env3) (c : Nat → Nat) (ws : Nat) (hag : ∀ q, q < ws → c q = E.toEnv.code q)
    (S : Sealed E.toEnv.code E.toEnv.jd ws) (x y : (Res × Nat) × List Nat) (hx : InW E.toEnv.code ws x) :
    Reach4 (withCode E c) x y ↔ Reach4 E x y := by
  constructor
  · rintro ⟨n, h⟩; exact ⟨n, by rw [← runN4_withCode E c ws hag S n x hx, h]⟩
  · rintro ⟨n, h⟩; exact ⟨n, by rw [runN4_withCode E c ws hag S n x hx, h]⟩

/-! The wire's model (Evm4 with KECCAK256). -/

/-- The wire frame X with the code c. -/
def withCode5 (X : Wire.Env5) (c : Nat → Nat) : Wire.Env5 := { X with E := withCode X.E c }

/-- **Metadata independence (wire model).** -/
theorem runN5w_withCode (X : Wire.Env5) (c : Nat → Nat) (ws : Nat) (hag : ∀ q, q < ws → c q = X.E.toEnv.code q)
    (S : Sealed X.E.toEnv.code X.E.toEnv.jd ws) :
    ∀ n x, InW X.E.toEnv.code ws x → Wire.runN5 (withCode5 X c) n x = Wire.runN5 X n x := by
  intro n
  induction n with
  | zero => intro x _; rfl
  | succ n ih =>
    intro x hx
    obtain ⟨⟨r, m⟩, buf⟩ := x
    cases r with
    | run s =>
      have hr := rd_below _ _ ws S s.pc hx.1 hx.2
      have h0 : c s.pc = X.E.toEnv.code s.pc := hag _ (hr 0 (rdLen_pos _))
      show Wire.runN5 (withCode5 X c) n (Wire.step5 (withCode5 X c) ((.run s, m), buf)) =
        Wire.runN5 X n (Wire.step5 X ((.run s, m), buf))
      by_cases hk : X.E.toEnv.code s.pc = 0x20
      · have e1 : Wire.step5 (withCode5 X c) ((.run s, m), buf) = Wire.step5 X ((.run s, m), buf) := by
          show (if c s.pc = 0x20 then _ else _) = (if X.E.toEnv.code s.pc = 0x20 then _ else _)
          rw [h0]
          rw [if_pos hk, if_pos hk]
          rfl
        rw [e1]
        apply ih
        show InW X.E.toEnv.code ws (if X.E.toEnv.code s.pc = 0x20 then _ else _)
        rw [if_pos hk]
        split
        · refine ⟨?_, ?_⟩
          · have := Reachable.step s.pc hx.1
            rwa [hk, show opLen 0x20 = 1 from rfl] at this
          · rcases S.1 _ hx.1 hx.2 with h | h
            · rw [hk] at h; exact Nat.lt_of_le_of_lt (Nat.le_refl _) h
            · rw [hk] at h; cases h
        · trivial
      · have e1 : Wire.step5 (withCode5 X c) ((.run s, m), buf) = step4 X.E ((.run s, m), buf) := by
          show (if c s.pc = 0x20 then _ else _) = _
          rw [h0, if_neg hk]
          exact step4_withCode X.E c s m buf (fun i hi => hag _ (hr i hi))
        have e2 : Wire.step5 X ((.run s, m), buf) = step4 X.E ((.run s, m), buf) := by
          show (if X.E.toEnv.code s.pc = 0x20 then _ else _) = _
          rw [if_neg hk]
        rw [e1, e2]
        exact ih _ (inW_step4 X.E ws S s m buf hx)
    | ret B => exact ih _ trivial
    | rev B => exact ih _ trivial
    | fail => exact ih _ trivial

theorem reach5w_withCode (X : Wire.Env5) (c : Nat → Nat) (ws : Nat) (hag : ∀ q, q < ws → c q = X.E.toEnv.code q)
    (S : Sealed X.E.toEnv.code X.E.toEnv.jd ws) (x y : (Res × Nat) × List Nat) (hx : InW X.E.toEnv.code ws x) :
    Wire.Reach5 (withCode5 X c) x y ↔ Wire.Reach5 X x y := by
  constructor
  · rintro ⟨n, h⟩; exact ⟨n, by rw [← runN5w_withCode X c ws hag S n x hx, h]⟩
  · rintro ⟨n, h⟩; exact ⟨n, by rw [runN5w_withCode X c ws hag S n x hx, h]⟩

/-! Checking a code: the seal from a walk of the pinned image (`wcheck`), the jump destinations. -/

/-- The starts below ws of a code that agrees with `code0` below ws outside windows (`free` false) that hold no
    start of `code0`, are starts of `code0`. -/
theorem start_below (c code0 : Nat → Nat) (ws : Nat) (free : Nat → Bool)
    (hw : ∀ t, Start code0 t → t < ws → free t = true)
    (he : ∀ p, p < ws → free p = true → c p = code0 p) : ∀ t, Start c t → t < ws → Start code0 t := by
  intro t ht
  induction ht with
  | refl => intro _; exact .refl
  | step q hq ih =>
    intro hlt
    have hq0 : q < ws := by have := L15.opLen_pos (c q); omega
    have s0 := ih hq0
    rw [he q hq0 (hw q s0 hq0)]
    exact .step q s0

/-- **The seal of a code from the check of the pinned image `code0`** (below ws, outside the windows). -/
theorem sealed_of_check (c code0 : Nat → Nat) (jd : Nat → Bool) (ws : Nat) (free : Nat → Bool)
    (hck : L15.wcheck code0 ws (fun p => free p && (decide (p + rdLen (code0 p) < ws) || code0 p == 0xfe)) ws 0 = true)
    (he : ∀ p, p < ws → free p = true → c p = code0 p)
    (hjd : ∀ d, jd d = true → Start c d ∧ d < ws) : Sealed c jd ws := by
  have S := L15.wcheck_sound code0 ws _ ws 0 hck
  have hw : ∀ t, Start code0 t → t < ws → free t = true := fun t ht hlt => by
    have := S t ht hlt; simp only [Bool.and_eq_true] at this; exact this.1
  refine ⟨fun t ht hlt => ?_, hjd⟩
  have h0 := start_below c code0 ws free hw he t ht hlt
  have := S t h0 hlt
  simp only [Bool.and_eq_true, Bool.or_eq_true, decide_eq_true_eq, beq_iff_eq] at this
  rw [he t hlt this.1]
  exact this.2

/-- The EVM's jump destinations lie below ws when no byte at or after ws is JUMPDEST. -/
theorem jdIn_of_isJD (c : Nat → Nat) (jd : Nat → Bool) (ws : Nat) (hjd : ∀ d, jd d = isJD c d)
    (h5b : ∀ p, ws ≤ p → c p ≠ 0x5b) : ∀ d, jd d = true → Start c d ∧ d < ws := by
  intro d hd
  rw [hjd] at hd
  refine ⟨L15.isJD_start c d hd, ?_⟩
  unfold isJD at hd
  simp only [Bool.and_eq_true, beq_iff_eq] at hd
  exact Classical.byContradiction fun h => h5b d (by omega) hd.2

/-- One pass of decoding from pc that meets the elements of ds in increasing order. -/
def scanR (c : Nat → Nat) : Nat → Nat → List Nat → Bool
  | _, _, [] => true
  | 0, _, _ :: _ => false
  | f + 1, pc, d :: ds =>
    if d < pc then false
    else if pc = d then scanR c f (pc + opLen (c pc)) ds else scanR c f (pc + opLen (c pc)) (d :: ds)

theorem scanR_sound (c : Nat → Nat) : ∀ f pc ds, scanR c f pc ds = true → ∀ d ∈ ds, Reachable c pc d := by
  intro f
  induction f with
  | zero => intro pc ds h d hd; cases ds with
    | nil => cases hd
    | cons _ _ => simp [scanR] at h
  | succ f ih =>
    intro pc ds h d hd
    cases ds with
    | nil => cases hd
    | cons e ds =>
      simp only [scanR] at h
      by_cases h1 : e < pc
      · rw [if_pos h1] at h; cases h
      rw [if_neg h1] at h
      have one : ∀ t, Reachable c (pc + opLen (c pc)) t → Reachable c pc t := fun t ht =>
        L15.reachable_trans c pc _ t (L15.reachable_one c pc) ht
      by_cases h2 : pc = e
      · rw [if_pos h2] at h
        rcases List.mem_cons.1 hd with e' | e'
        · subst e'; rw [← h2]; exact .refl
        · exact one d (ih _ _ h d e')
      · rw [if_neg h2] at h
        exact one d (ih _ _ h d hd)

end L23b
