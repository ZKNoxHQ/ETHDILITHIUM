/- SPDX-License-Identifier: MIT
   L16j: the 2048-byte raw mode of the tail of DFS44G3 / DFS44G3C (the challenge record size 2048 at 0x860, after the
   refill): from 21192 the tail copies the 256 lanes of the polynomial at 0x34c0 into the 256 slots of 7 bytes at 256
   (slot i takes q − c_k for k = 64 (3 − i mod 4) + i / 4, the coefficient of L16h's `sidx k = i`), then joins the
   loads of the forward kernel at 22229. The loaded words are the forward kernel's input words of minus the
   challenge (L16h `ldW_xword`). -/
import L16j.TPathsR
import L16h.Load
import MLDSA.KS.Host.RfRun

set_option autoImplicit false

namespace L16j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Host (PolyAt)
open L16h (SlotRep sidx encB negrep slot_addr)

/-- One step of the copy loop (the code's store at slot i). -/
def rawStep (N : Nat → Nat) (i : Nat) : Nat → Nat :=
  mstore N (wadd 256 (wmul 7 i)) (wshl 232 (wmod (wsub 0x7fe001 (wand 0xffffffffffffffff (wordAt N (wadd 0x34a8
    (wshl 3 (wxor 3 (wadd (wshl 6 (wsub 3 (wand 3 i))) (wshr 2 i)))))))) 0x7fe001))

/-- n steps of the copy loop from slot i. -/
def rawIt : Nat → Nat → (Nat → Nat) → (Nat → Nat)
  | _, 0, N => N
  | i, n + 1, N => rawIt (i + 1) n (rawStep N i)

/-- The memory after the copy loop. -/
def rawMem (M : Nat → Nat) : Nat → Nat := rawIt 0 256 M

theorem xor256 : ∀ i, i < 255 → wxor 256 (wadd 1 i) ≠ 0 := by decide

theorem raw_loop (E : Env3) (TC : L16g.T.TCode E) (S : List Nat) (buf : List Nat) :
    ∀ (n i : Nat) (N : Nat → Nat) (rds : Nat), i + n + 1 = 256 →
      Run E ⟨23225, i :: S, N, rds⟩ buf ⟨22229, S, rawIt i (n + 1) N, rds⟩ buf := by
  intro n
  induction n with
  | zero =>
    intro i N rds h
    obtain rfl : i = 255 := by omega
    exact L16g.T.pJRawE E TC 255 S N rds buf (by decide)
  | succ n ih =>
    intro i N rds h
    have r := L16g.T.pJRawL E TC i S N rds buf (xor256 i (by omega))
    rw [Rec.wadd_small 1 i (by omega), Nat.add_comm 1 i] at r
    exact run_trans r (ih (i + 1) (rawStep N i) rds (by omega))

/-- **The raw mode of the tail on the bytes**: from 21192 (record size 2048) to the loads at 22229. -/
theorem raw_run (E : Env3) (TC : L16g.T.TCode E) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hsz : wordAt M 0x860 = 2048) :
    Run E ⟨21192, S, M, rds⟩ buf ⟨22229, S, rawMem M, rds⟩ buf :=
  run_trans (L16g.T.pJRaw0 E TC S M rds buf (by rw [hsz]; decide)) (raw_loop E TC S buf 255 0 M rds rfl)

/-! The slots after the loop. -/

/-- The coefficient copied into slot i. -/
def kOf (i : Nat) : Nat := (3 - i % 4) * 64 + i / 4

theorem kOf_lt (i : Nat) (hi : i < 256) : kOf i < 256 := by unfold kOf; omega

theorem kOf_sidx (k : Nat) (hk : k < 256) : kOf (sidx k) = k := by unfold kOf sidx; omega

theorem raw_addr : ∀ i, i < 256 →
    wadd 0x34a8 (wshl 3 (wxor 3 (wadd (wshl 6 (wsub 3 (wand 3 i))) (wshr 2 i)))) = 0x34a8 + 8 * Ball.lane (kOf i) := by
  decide +kernel

theorem lane_lane : ∀ k, k < 256 → Ball.lane k < 256 ∧ Ball.lane (Ball.lane k) = k := by decide +kernel

/-- The low 8 bytes of a word. -/
theorem low8 (N : Nat → Nat) (hN : ∀ x, N x < 256) (a : Nat) :
    wand 0xffffffffffffffff (wordAt N a) = wordN 8 N (a + 24) := by
  have hy := wordN_lt 8 N (a + 24) (fun i _ => hN _)
  have hw : wordAt N a = wordN 24 N a * 256 ^ 8 + wordN 8 N (a + 24) := by
    rw [wordAt_eq, show (32 : Nat) = 24 + 8 from rfl, wordN_add]
  unfold wand
  rw [Nat.and_comm, show (0xffffffffffffffff : Nat) = 2 ^ 64 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod, hw]
  rw [show (256 : Nat) ^ 8 = 2 ^ 64 from rfl] at hy ⊢
  rw [Nat.mul_comm, Nat.mul_add_mod, Nat.mod_eq_of_lt hy]

theorem val_eq (x : Nat) (hx : x < q) : wmod (wsub 0x7fe001 x) 0x7fe001 = (q - x) % q := by
  have hq : q = 8380417 := rfl
  rw [hq] at hx ⊢
  simp only [wsub, wmod, W, Nat.reducePow]
  rw [if_neg (by decide)]
  omega

theorem bt_shl (v t : Nat) (hv : v < 2 ^ 24) (ht : t < 7) : bt t (wshl 232 v) = encB v t := by
  have e : wshl 232 v = v * 2 ^ 232 := by
    unfold wshl W
    rw [if_pos (by decide), Nat.mod_eq_of_lt (by
      calc v * 2 ^ 232 < 2 ^ 24 * 2 ^ 232 := Nat.mul_lt_mul_of_pos_right hv (Nat.two_pow_pos 232)
        _ = 2 ^ 256 := by rw [← Nat.pow_add])]
  rw [e]
  have : t = 0 ∨ t = 1 ∨ t = 2 ∨ t = 3 ∨ t = 4 ∨ t = 5 ∨ t = 6 := by omega
  rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    simp only [bt, encB, Nat.reducePow, Nat.reduceLT, Nat.reduceSub, ite_true, ite_false, Nat.reduceEqDiff,
      Nat.one_ne_zero] <;> omega

/-- The invariant of the copy loop after n slots. -/
def RawInv (M : Nat → Nat) (c : Nat → Nat) (N : Nat → Nat) (n : Nat) : Prop :=
  (∀ s, s < n → ∀ t, t < 7 → N (256 + 7 * s + t) = encB ((q - c (kOf s)) % q) t) ∧
  (∀ x, (x < 256 ∨ 256 + 7 * n + 25 ≤ x) → N x = M x) ∧ (∀ x, N x < 256)

theorem raw_step (M : Nat → Nat) (c : Nat → Nat) (hP : PolyAt M 0x34c0 (fun k => c (Ball.lane k)))
    (hcq : ∀ k, c k < q) (N : Nat → Nat) (n : Nat) (hn : n < 256) (I : RawInv M c N n) :
    RawInv M c (rawStep N n) (n + 1) := by
  obtain ⟨I1, I2, I3⟩ := I
  obtain ⟨hl1, hl2⟩ := lane_lane (kOf n) (kOf_lt n hn)
  have hread : wand 0xffffffffffffffff (wordAt N (wadd 0x34a8 (wshl 3 (wxor 3 (wadd (wshl 6 (wsub 3 (wand 3 n)))
      (wshr 2 n)))))) = c (kOf n) := by
    rw [raw_addr n hn, low8 N I3, show 0x34a8 + 8 * Ball.lane (kOf n) + 24 = 0x34c0 + 8 * Ball.lane (kOf n) by omega,
      wordN_congr 8 N M _ (fun i hi => I2 _ (Or.inr (by omega))), hP _ hl1]
    show c (Ball.lane (Ball.lane (kOf n))) = _
    rw [hl2]
  have hv : (q - c (kOf n)) % q < 2 ^ 24 := Nat.lt_of_lt_of_le (Nat.mod_lt _ (by decide)) (by decide)
  unfold rawStep
  rw [hread, val_eq _ (hcq _), slot_addr n hn]
  refine ⟨?_, ?_, Rec.mstore_lt _ _ _ I3⟩
  · intro s hs t ht
    by_cases e : s = n
    · subst e
      rw [Rec.mstore_in _ _ _ _ (by omega), bt_shl _ _ hv ht]
    · rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega))]
      exact I1 s (by omega) t ht
  · intro x hx
    rw [Rec.mstore_out _ _ _ _ (by omega)]
    exact I2 x (by omega)

theorem raw_it (M : Nat → Nat) (c : Nat → Nat) (hP : PolyAt M 0x34c0 (fun k => c (Ball.lane k)))
    (hcq : ∀ k, c k < q) : ∀ (k n : Nat) (N : Nat → Nat), n + k ≤ 256 → RawInv M c N n →
      RawInv M c (rawIt n k N) (n + k) := by
  intro k
  induction k with
  | zero => intro n N _ I; exact I
  | succ k ih =>
    intro n N h I
    rw [show n + (k + 1) = (n + 1) + k by omega]
    exact ih (n + 1) (rawStep N n) (by omega) (raw_step M c hP hcq N n (by omega) I)

theorem raw_inv (M : Nat → Nat) (hM : ∀ x, M x < 256) (c : Nat → Nat)
    (hP : PolyAt M 0x34c0 (fun k => c (Ball.lane k))) (hcq : ∀ k, c k < q) : RawInv M c (rawMem M) 256 :=
  raw_it M c hP hcq 256 0 M (by decide) ⟨fun s hs => absurd hs (Nat.not_lt_zero _), fun _ _ => rfl, hM⟩

/-- The challenge as a signed polynomial (coefficients in [0, q)). -/
def sgnP (c : Nat → Nat) : Ball.Signed := fun k => ((c k : Nat) : Int)

theorem negrep_sgnP (c : Nat → Nat) (hcq : ∀ k, c k < q) (k : Nat) : negrep (sgnP c k) = (q - c k) % q := by
  have h := hcq k
  have e : Ball.repr (sgnP c k) = c k := by
    unfold Ball.repr sgnP
    rw [Int.emod_eq_of_lt (Int.natCast_nonneg _) (by exact_mod_cast h)]
    rfl
  unfold negrep
  rw [e]

/-- **The slots after the copy loop hold minus the challenge.** -/
theorem raw_rep (M : Nat → Nat) (hM : ∀ x, M x < 256) (c : Nat → Nat)
    (hP : PolyAt M 0x34c0 (fun k => c (Ball.lane k))) (hcq : ∀ k, c k < q) : SlotRep (rawMem M) (sgnP c) := by
  intro k hk t ht
  rw [(raw_inv M hM c hP hcq).1 (sidx k) (L16h.sidx_lt k hk) t ht, kOf_sidx k hk, negrep_sgnP c hcq]

theorem rawMem_lt (M : Nat → Nat) (hM : ∀ x, M x < 256) (c : Nat → Nat)
    (hP : PolyAt M 0x34c0 (fun k => c (Ball.lane k))) (hcq : ∀ k, c k < q) (x : Nat) : rawMem M x < 256 :=
  (raw_inv M hM c hP hcq).2.2 x

theorem rawMem_out (M : Nat → Nat) (hM : ∀ x, M x < 256) (c : Nat → Nat)
    (hP : PolyAt M 0x34c0 (fun k => c (Ball.lane k))) (hcq : ∀ k, c k < q) (x : Nat) (hx : x < 256 ∨ 2073 ≤ x) :
    rawMem M x = M x :=
  (raw_inv M hM c hP hcq).2.1 x (by omega)

/-- **The loaded challenge words of the raw mode are the forward kernel's input words of minus the challenge.** -/
theorem ldW_raw (M : Nat → Nat) (hM : ∀ x, M x < 256) (c : Nat → Nat)
    (hP : PolyAt M 0x34c0 (fun k => c (Ball.lane k))) (hcq : ∀ k, c k < q) (h0 : ∀ i, i < 4 → M (252 + i) = 0)
    (v : Nat) (hv : v < 64) : L16g.T.ldW (rawMem M) v = L16a.xword (fun k => (q - c k) % q) v := by
  rw [L16h.ldW_xword _ _ (raw_rep M hM c hP hcq) (fun i hi => by
    rw [rawMem_out M hM c hP hcq _ (Or.inl (by omega))]; exact h0 i hi) v hv]
  congr 1
  funext k
  exact negrep_sgnP c hcq k

end L16j
