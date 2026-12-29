/- SPDX-License-Identifier: MIT
   The kernels of the hinted contracts of Osaka.

   `oldKern G p hi lo KJ` is the frame G of the hinted contract with the bytes of the contract without hint
   in the dispatcher: the destination of the host (the operand hi lo at p + 17), and only the jump
   destinations KJ of the kernels. kern_ret: when it returns, G returns the same bytes. -/
import H4.Region
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim

def oldCode (c : Nat → Nat) (p hi lo : Nat) (x : Nat) : Nat :=
  if x = 39 then 0xfe else if x = p + 17 then hi else if x = p + 18 then lo else c x

def oldKern (G : Env3) (p hi lo : Nat) (KJ : List Nat) : Env3 :=
  reCode G (oldCode G.toEnv.code p hi lo) fun d => Nat.beq d p || (Nat.ble (p + 20) d && KJ.any (Nat.beq d))

/-- The dispatcher: PUSH32 self, ADDRESS EQ PUSH2 p JUMPI at 0; the test of the selector at p. -/
structure DispH (c : Nat → Nat) (p : Nat) : Prop where
  h0 : c 0 = 0x7f
  h33 : c 33 = 0x30
  h34 : c 34 = 0x14
  h35 : c 35 = 0x61
  h38 : c 38 = 0x57
  s0 : c p = 0x5b
  s1 : c (p + 1) = 0x5f
  s2 : c (p + 2) = 0x35
  s3 : c (p + 3) = 0x60
  s5 : c (p + 5) = 0x1c
  s6 : c (p + 6) = 0x63
  s11 : c (p + 11) = 0x14
  s12 : c (p + 12) = 0x61
  s15 : c (p + 15) = 0x57
  s16 : c (p + 16) = 0x61
  s19 : c (p + 19) = 0x56
  hp : 39 < p

/-- The positions of the dispatcher and of the kernels. -/
def KP (p x : Nat) : Prop :=
  x = 0 ∨ x = 33 ∨ x = 34 ∨ x = 35 ∨ x = 38 ∨ x = 39 ∨ x = p ∨ x = p + 1 ∨ x = p + 2 ∨ x = p + 3 ∨ x = p + 5 ∨ x = p + 6 ∨
    x = p + 11 ∨ x = p + 12 ∨ x = p + 15 ∨ x = p + 16 ∨ x = p + 19 ∨ p + 20 ≤ x

theorem kern_ret (G : Env3) (p hi lo : Nat) (KJ : List Nat) (D : DispH G.toEnv.code p)
    (hj : ∀ d, d = p ∨ d ∈ KJ → G.toEnv.jd d = true) (hn : hi * 256 + lo ∉ KJ) (hne : hi * 256 + lo ≠ p)
    (B : List Nat) (n m m' : Nat) (s : St) (hs : s.pc = 0)
    (h : runN3 (oldKern G p hi lo KJ) n (.run s, m) = (.ret B, m')) : runN3 G n (.run s, m) = (.ret B, m') := by
  have hp := D.hp
  have co : ∀ x, x ≠ 39 → x ≠ p + 17 → x ≠ p + 18 → (oldKern G p hi lo KJ).toEnv.code x = G.toEnv.code x := by
    intro x h1 h2 h3
    show oldCode _ _ _ _ x = _
    rw [oldCode, if_neg h1, if_neg h2, if_neg h3]
  have c39 : (oldKern G p hi lo KJ).toEnv.code 39 = 0xfe := rfl
  have jo : ∀ d, (oldKern G p hi lo KJ).toEnv.jd d = true → d = p ∨ (p + 20 ≤ d ∧ d ∈ KJ) := by
    intro d hd
    have hd : (Nat.beq d p || (Nat.ble (p + 20) d && KJ.any (Nat.beq d))) = true := hd
    simp only [Bool.or_eq_true, Bool.and_eq_true, List.any_eq_true, Nat.beq_eq, Nat.ble_eq] at hd
    rcases hd with h | ⟨h1, x, h2, h3⟩
    · exact Or.inl h
    · exact Or.inr ⟨h1, h3 ▸ h2⟩
  have e : G = reCode (oldKern G p hi lo KJ) G.toEnv.code G.toEnv.jd := rfl
  rw [e]
  refine region_ret _ _ _ ?_ (KP p) ?_ ?_ B m' n s m (Or.inl hs) h
  · intro d hd
    rcases jo d hd with h | h
    · exact hj d (Or.inl h)
    · exact hj d (Or.inr h.2)
  · intro s s' m m' h1 h2
    have nx := next_pc _ s s' m m' h2
    have key : ∀ o, (oldKern G p hi lo KJ).toEnv.code s.pc = o → (0x5f ≤ o ∧ o ≤ 0x7f ∧ s'.pc = s.pc + 1 + (o - 0x5f)) ∨
        (¬(0x5f ≤ o ∧ o ≤ 0x7f) ∧ s'.pc = s.pc + 1) ∨ (0xe6 ≤ o ∧ o ≤ 0xe8) ∨ ((o = 0x56 ∨ o = 0x57) ∧ (s'.pc = p ∨ p + 20 ≤ s'.pc)) := by
      intro o ho
      rw [ho] at nx
      rcases nx with ⟨a, b, c⟩ | ⟨a, b | b | b⟩
      · exact Or.inl ⟨a, b, c⟩
      · exact Or.inr (Or.inl ⟨a, b⟩)
      · exact Or.inr (Or.inr (Or.inl ⟨b.1, b.2.1⟩))
      · refine Or.inr (Or.inr (Or.inr ⟨b.1, ?_⟩))
        rcases jo _ b.2.1 with h | h
        · exact Or.inl h
        · exact Or.inr h.1
    unfold KP at h1 ⊢
    have fin : ∀ x o, s.pc = x → x ≠ 39 → x ≠ p + 17 → x ≠ p + 18 → G.toEnv.code x = o → (oldKern G p hi lo KJ).toEnv.code s.pc = o := by
      intro x o h1 h2 h3 h4 h5
      rw [h1, co x h2 h3 h4, h5]
    rcases h1 with h | h | h | h | h | h | h | h | h | h | h | h | h | h | h | h | h | h
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.h0); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.h33); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.h34); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.h35); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.h38); omega
    · exfalso
      have c : (oldKern G p hi lo KJ).toEnv.code s.pc = 0xfe := by rw [h]; exact c39
      unfold step3 at h2
      dsimp only at h2
      rw [c] at h2
      have : ext (oldKern G p hi lo KJ) s m 0xfe = none := rfl
      rw [this] at h2
      dsimp only at h2
      have h2 := (Prod.mk.inj h2).1
      unfold step2 at h2
      simp only [c] at h2
      rw [if_neg (by decide)] at h2
      cases h2
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s0); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s1); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s2); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s3); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s5); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s6); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s11); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s12); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s15); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s16); omega
    · have := key _ (fin _ _ h (by omega) (by omega) (by omega) D.s19); omega
    · rcases nx with ⟨_, _, c⟩ | ⟨_, b | b | b⟩
      · omega
      · omega
      · omega
      · rcases jo _ b.2.1 with h | h <;> omega
  · intro s m h1
    have so : ∀ x o, s.pc = x → x ≠ 39 → x ≠ p + 17 → x ≠ p + 18 → G.toEnv.code x = o →
        (0x5f ≤ o → o ≤ 0x7f → x + (o - 0x5f) < 39 ∨ (39 < x ∧ x + (o - 0x5f) < p + 17)) → ¬ (0xe6 ≤ o ∧ o ≤ 0xe8) →
        SameOp (oldKern G p hi lo KJ).toEnv.code G.toEnv.code s.pc := by
      intro x o h1 h2 h3 h4 h5 h6 h7
      have a := co x h2 h3 h4
      rw [h1]
      refine ⟨a.symm, ?_, ?_⟩
      · intro i i1 i2 i3
        rw [a, h5] at i1 i2 i3
        exact (co _ (by omega) (by omega) (by omega)).symm
      · intro i1 i2
        rw [a, h5] at i1 i2
        exact absurd ⟨i1, i2⟩ h7
    unfold KP at h1
    rcases h1 with h | h | h | h | h | h | h | h | h | h | h | h | h | h | h | h | h | h
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.h0 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.h33 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.h34 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.h35 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.h38 (by omega) (by omega))
    · refine Or.inr ?_
      have c : (oldKern G p hi lo KJ).toEnv.code s.pc = 0xfe := by rw [h]; exact c39
      have : step3 (oldKern G p hi lo KJ) (.run s, m) = (.fail, msizeAfter 0xfe s.stack m) := by
        unfold step3
        dsimp only
        rw [c]
        have : ext (oldKern G p hi lo KJ) s m 0xfe = none := rfl
        rw [this]
        dsimp only
        have : step2 (oldKern G p hi lo KJ).toEnv (.run s) = .fail := by
          unfold step2
          simp only [c]
          rw [if_neg (by decide)]
          rfl
        rw [this]
      show (step3 _ (step3 _ (.run s, m))).1 = _
      rw [this]
      rfl
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.s0 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.s1 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.s2 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.s3 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.s5 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.s6 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.s11 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.s12 (by omega) (by omega))
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.s15 (by omega) (by omega))
    · -- the destination of the host is not a jump destination of this frame
      refine Or.inr ?_
      have c0 : (oldKern G p hi lo KJ).toEnv.code s.pc = 0x61 := by rw [h, co _ (by omega) (by omega) (by omega)]; exact D.s16
      have c1 : (oldKern G p hi lo KJ).toEnv.code (s.pc + 1) = hi := by
        rw [h]; show oldCode _ _ _ _ _ = _; rw [oldCode, if_neg (by omega), if_pos (by omega)]
      have c2 : (oldKern G p hi lo KJ).toEnv.code (s.pc + 1 + 1) = lo := by
        rw [h]; show oldCode _ _ _ _ _ = _; rw [oldCode, if_neg (by omega), if_neg (by omega), if_pos (by omega)]
      have c3 : (oldKern G p hi lo KJ).toEnv.code (s.pc + 1 + 2) = 0x56 := by
        rw [h, co _ (by omega) (by omega) (by omega)]; exact D.s19
      have st1 : step3 (oldKern G p hi lo KJ) (.run s, m) = (.run ⟨s.pc + 1 + 2, (hi * 256 + lo) :: s.stack, s.mem, s.rds⟩, msizeAfter 0x61 s.stack m) := by
        unfold step3
        dsimp only
        rw [c0]
        have : ext (oldKern G p hi lo KJ) s m 0x61 = none := rfl
        rw [this]
        dsimp only
        have : step2 (oldKern G p hi lo KJ).toEnv (.run s) = .run ⟨s.pc + 1 + 2, (hi * 256 + lo) :: s.stack, s.mem, s.rds⟩ := by
          unfold step2
          simp only [c0]
          rw [if_pos (by decide)]
          simp only [Nat.reduceSub, wordN, show List.range 2 = [0, 1] from rfl, List.foldl, Nat.add_zero, c1, c2, Nat.zero_mul, Nat.zero_add]
        rw [this]
      have hd : (oldKern G p hi lo KJ).toEnv.jd (hi * 256 + lo) = false := by
        cases hh : (oldKern G p hi lo KJ).toEnv.jd (hi * 256 + lo) with
        | false => rfl
        | true => rcases jo _ hh with h | h
                  · exact absurd h hne
                  · exact absurd h.2 hn
      show (step3 _ (step3 _ (.run s, m))).1 = _
      rw [st1]
      unfold step3
      dsimp only
      rw [c3]
      have : ∀ s' m', ext (oldKern G p hi lo KJ) s' m' 0x56 = none := fun _ _ => rfl
      rw [this]
      dsimp only
      unfold step2
      simp only [c3]
      rw [if_neg (by decide)]
      show ctl _ _ 0x56 = _
      simp only [ctl, Nat.reduceEqDiff, if_false, if_true, hd]
      rfl
    · exact Or.inl (so _ _ h (by omega) (by omega) (by omega) D.s19 (by omega) (by omega))
    · refine Or.inl ⟨(co _ (by omega) (by omega) (by omega)).symm, fun i _ _ _ => (co _ (by omega) (by omega) (by omega)).symm,
        fun _ _ => (co _ (by omega) (by omega) (by omega)).symm⟩

end MLDSA.KS.H4
