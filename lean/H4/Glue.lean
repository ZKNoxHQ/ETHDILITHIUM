/- SPDX-License-Identifier: MIT
   From an image to the frame.

   codeAt_img, push_img: the bytes of a frame that runs an image, in the form that the earlier proofs use.
   mkCode, mkCode_ok: the runtime of an image with the values F written at the places of the deployment.
   oldEnv: the frame E with this code and other answers to calls.
   reach_unique: two runs that arrive at a position met only once arrive in the same state. -/
import H4.SimT
import H4.Call
import MLDSA.KS.Rec.Challenge
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4
open MLDSA.KS.Dec (bt)

theorem codeAt_img {I : Img} {F : Nat → Nat} {E : Env3} (h : I.Ok F E) (base : Nat) (L : List Nat)
    (hc : (I.has base (base + L.length) && L.all (Nat.blt · 256) && Nat.ble (base + L.length) I.n &&
      Nat.beq (I.N / 256 ^ (I.n - (base + L.length)) % 256 ^ L.length) (bigN L)) = true) : CodeAt E.toEnv.code base L := by
  simp only [Bool.and_eq_true] at hc
  obtain ⟨⟨⟨h1, h2⟩, h3⟩, h4⟩ := hc
  have k := codeAt_nat (fun p => natCode I.N I.n p) I.N I.n base L (fun _ _ => rfl)
    (fun b hb => Nat.blt_eq.mp (List.all_eq_true.mp h2 b hb)) (Nat.le_of_ble_eq_true h3) (Nat.eq_of_beq_eq_true h4)
  intro i hi
  rw [h.code _ (I.has_mono _ _ _ _ h1 (by omega) (by omega))]
  exact k i hi

theorem be_get : ∀ (w v i : Nat), i < w → ((be w v).map UInt8.toNat).getD i 0 = v / 256 ^ (w - 1 - i) % 256
  | 0, _, _, h => absurd h (Nat.not_lt_zero _)
  | w + 1, v, i, h => by
    rw [be, List.map_append, List.getD_eq_getElem?_getD]
    have hl : ((be w (v / 256)).map UInt8.toNat).length = w := by rw [List.length_map, be_length]
    by_cases hi : i < w
    · rw [List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD, be_get w _ i hi, Nat.div_div_eq_div_mul,
        ← Nat.pow_succ', show w + 1 - 1 - i = (w - 1 - i).succ by omega]
    · obtain rfl : i = w := by omega
      rw [List.getElem?_append_right (by omega), hl]
      simp [u8]

/-- The bytes of PUSH32 v. -/
theorem push_bytes (v : Nat) : (assemble [Op.push 32 v]).map UInt8.toNat = 0x7f :: (be 32 v).map UInt8.toNat := by
  simp [assemble, enc]

theorem push_get (v i : Nat) (hi : i < 32) : ((assemble [Op.push 32 v]).map UInt8.toNat).getD (i + 1) 0 = bt i v := by
  rw [push_bytes, List.getD_cons_succ, be_get _ _ _ hi, bt, if_pos hi]

/-- The value of an image at a place of the deployment. -/
theorem push_img {I : Img} {F : Nat → Nat} {E : Env3} (h : I.Ok F E) (hb : ∀ p, E.toEnv.code p < 256) (p i : Nat) (hp : (p, i) ∈ I.im) :
    CodeAt E.toEnv.code p ((assemble [Op.push 32 (F i)]).map UInt8.toNat) := by
  obtain ⟨h1, h2⟩ := h.imm _ hp
  dsimp only at h1 h2
  intro j hj
  have hl : ((assemble [Op.push 32 (F i)]).map UInt8.toNat).length = 33 := by rw [push_bytes]; simp [be_length]
  rw [hl] at hj
  match j with
  | 0 => rw [Nat.add_zero, h1, push_bytes]; rfl
  | j + 1 =>
    rw [push_get _ _ (by omega), ← h2, ← wordAt_eq, Rec.bt_wordAt _ _ _ hb (by omega), show p + 1 + j = p + (j + 1) by omega]

/-- The byte p of the places of the deployment. -/
def immB (F : Nat → Nat) : List (Nat × Nat) → Nat → Option Nat
  | [], _ => none
  | e :: l, p => if p = e.1 then some 0x7f else if e.1 < p ∧ p < e.1 + 33 then some (bt (p - e.1 - 1) (F e.2)) else immB F l p

/-- The runtime of the image with the values F written at the places of the deployment. -/
def mkCode (I : Img) (F : Nat → Nat) (p : Nat) : Nat := (immB F I.im p).getD (natCode I.N I.n p)

/-- The places of the deployment are apart from one another and from the parts of the image that are used. -/
def immOK (I : Img) : Bool :=
  (I.im.all fun e => I.win.all fun w => Nat.ble w.2 e.1 || Nat.ble (e.1 + 33) w.1) &&
  (I.im.all fun e => I.im.all fun e' => (Nat.beq e.1 e'.1 && Nat.beq e.2 e'.2) || Nat.ble (e.1 + 33) e'.1 || Nat.ble (e'.1 + 33) e.1)

theorem immB_none (F : Nat → Nat) : ∀ (l : List (Nat × Nat)) (p : Nat), (∀ e ∈ l, p < e.1 ∨ e.1 + 33 ≤ p) → immB F l p = none
  | [], _, _ => rfl
  | e :: l, p, h => by
    have := h e (List.mem_cons_self ..)
    rw [immB, if_neg (by omega), if_neg (by omega)]
    exact immB_none F l p fun e he => h e (List.mem_cons_of_mem _ he)

theorem immB_some (F : Nat → Nat) (e : Nat × Nat) (p : Nat) (hp : e.1 ≤ p ∧ p < e.1 + 33) : ∀ (l : List (Nat × Nat)), e ∈ l →
    (∀ e' ∈ l, (e.1 = e'.1 ∧ e.2 = e'.2) ∨ e.1 + 33 ≤ e'.1 ∨ e'.1 + 33 ≤ e.1) →
    immB F l p = some (if p = e.1 then 0x7f else bt (p - e.1 - 1) (F e.2))
  | [], h, _ => by cases h
  | d :: l, h, hd => by
    rw [immB]
    rcases hd d (List.mem_cons_self ..) with ⟨h1, h2⟩ | h1
    · rw [← h1, ← h2]
      by_cases h : p = e.1
      · rw [if_pos h, if_pos h]
      · rw [if_neg h, if_pos (by omega), if_neg h]
    · rw [if_neg (by omega), if_neg (by omega)]
      rcases List.mem_cons.mp h with rfl | h
      · omega
      · exact immB_some F e p hp l h fun e' he => hd e' (List.mem_cons_of_mem _ he)

theorem bt_lt (i v : Nat) : bt i v < 256 := by
  unfold bt; split
  · exact Nat.mod_lt _ (by decide)
  · decide

theorem mkCode_lt (I : Img) (F : Nat → Nat) (p : Nat) : mkCode I F p < 256 := by
  have : ∀ l, ∀ v ∈ immB F l p, v < 256 := by
    intro l
    induction l with
    | nil => intro v h; cases h
    | cons e l ih =>
      intro v h
      rw [immB] at h
      split at h
      · cases h; decide
      split at h
      · cases h; exact bt_lt _ _
      · exact ih v h
  unfold mkCode
  cases h : immB F I.im p with
  | none => exact Nat.mod_lt _ (by decide)
  | some v => exact this _ v h

/-- The runtime made from an image runs this image. -/
theorem mkCode_ok (I : Img) (F : Nat → Nat) (hI : immOK I = true) (hF : ∀ e ∈ I.im, F e.2 < 2^256) (E : Env3)
    (hc : E.toEnv.code = mkCode I F) (hj : ∀ d, I.jd d = true → E.toEnv.jd d = true) : I.Ok F E := by
  simp only [immOK, Bool.and_eq_true, List.all_eq_true, Bool.or_eq_true, Nat.ble_eq, Nat.beq_eq] at hI
  obtain ⟨h1, h2⟩ := hI
  have key : ∀ e ∈ I.im, ∀ p, e.1 ≤ p ∧ p < e.1 + 33 → mkCode I F p = if p = e.1 then 0x7f else bt (p - e.1 - 1) (F e.2) := by
    intro e he p hp
    unfold mkCode
    rw [immB_some F e p hp I.im he fun e' he' => by have := h2 e he e' he'; omega]
    rfl
  refine ⟨?_, hj, ?_⟩
  · intro p hp
    simp only [Img.has, List.any_eq_true, Bool.and_eq_true, Nat.ble_eq] at hp
    obtain ⟨w, hw, a, b⟩ := hp
    rw [hc, mkCode, immB_none]
    · rfl
    · intro e he
      have := h1 e he w hw
      omega
  · intro e he
    rw [hc]
    refine ⟨by rw [key e he _ (by omega), if_pos rfl], ?_⟩
    rw [← wordAt_eq]
    apply Rec.wordAt_bytes _ _ _ (hF e he)
    intro j hj
    rw [key e he _ (by omega), if_neg (by omega)]
    congr 1; omega

/-- Two runs that arrive at a position that is met only once arrive in the same state. -/
theorem reach_unique {E : Env3} {a : (Res × Nat) × List Nat} {S1 S2 : St} {m1 m2 : Nat} {b1 b2 : List Nat}
    (h1 : Reach4 E a ((.run S1, m1), b1)) (h2 : Reach4 E a ((.run S2, m2), b2)) (e : S1.pc = S2.pc)
    (n1 : NoBack E S1.pc S1) (n2 : NoBack E S2.pc S2) : S1 = S2 ∧ m1 = m2 ∧ b1 = b2 := by
  obtain ⟨n, f1⟩ := h1
  obtain ⟨k, f2⟩ := h2
  rcases Nat.lt_trichotomy n k with h | h | h
  · obtain ⟨d, rfl⟩ : ∃ d, k = n + d := ⟨k - n, by omega⟩
    rw [runN4_add, f1] at f2
    exact absurd e.symm (n1 d (by omega) _ _ _ _ _ f2)
  · subst h
    rw [f1] at f2
    cases f2
    exact ⟨rfl, rfl, rfl⟩
  · obtain ⟨d, rfl⟩ : ∃ d, n = k + d := ⟨n - k, by omega⟩
    rw [runN4_add, f2] at f1
    exact absurd e (n2 d (by omega) _ _ _ _ _ f1)

/-- The run after a state on the way. -/
theorem reach_after {E : Env3} {a : (Res × Nat) × List Nat} {x : (Res × Nat) × List Nat} {r : Res} {m : Nat} {b : List Nat}
    (hr : Halted r) (h1 : Reach4 E a x) (h2 : Reach4 E a ((r, m), b)) : Reach4 E x ((r, m), b) := by
  obtain ⟨n, f1⟩ := h1
  obtain ⟨k, f2⟩ := h2
  rcases Nat.le_total n k with h | h
  · obtain ⟨d, rfl⟩ : ∃ d, k = n + d := ⟨k - n, by omega⟩
    rw [runN4_add, f1] at f2
    exact ⟨d, f2⟩
  · obtain ⟨d, rfl⟩ : ∃ d, n = k + d := ⟨n - k, by omega⟩
    rw [runN4_add, f2, runN4_halted E hr] at f1
    exact ⟨0, f1.symm⟩

/-- The bytes a ≤ p < b of two images are the same. -/
def winEq (I I' : Img) (a b : Nat) : Bool :=
  Nat.ble b I.n && Nat.ble b I'.n && Nat.beq (I.N / 256 ^ (I.n - b) % 256 ^ (b - a)) (I'.N / 256 ^ (I'.n - b) % 256 ^ (b - a))

theorem byte_win (X i j : Nat) : X / 256 ^ i % 256 = X % 256 ^ (i + (j + 1)) / 256 ^ i % 256 := by
  rw [Nat.pow_add, Nat.mod_mul_right_div_self, Nat.mod_mod_of_dvd _ (by
    rw [Nat.pow_succ]; exact Nat.dvd_mul_left _ _)]

theorem natCode_win (N n a b p : Nat) (hb : b ≤ n) (h1 : a ≤ p) (h2 : p < b) :
    natCode N n p = N / 256 ^ (n - b) % 256 ^ (b - a) / 256 ^ (b - 1 - p) % 256 := by
  have e1 : n - 1 - p = (n - b) + (b - 1 - p) := by omega
  have e2 : b - a = (b - 1 - p) + (p - a + 1) := by omega
  rw [e2, ← byte_win, Nat.div_div_eq_div_mul, ← Nat.pow_add, ← e1]
  rfl

theorem winEq_sound {I I' : Img} {a b : Nat} (h : winEq I I' a b = true) (p : Nat) (h1 : a ≤ p) (h2 : p < b) :
    natCode I.N I.n p = natCode I'.N I'.n p := by
  simp only [winEq, Bool.and_eq_true] at h
  rw [natCode_win _ _ a b p (Nat.le_of_ble_eq_true h.1.1) h1 h2, natCode_win _ _ a b p (Nat.le_of_ble_eq_true h.1.2) h1 h2,
    Nat.eq_of_beq_eq_true h.2]

end MLDSA.KS.H4.Sim
