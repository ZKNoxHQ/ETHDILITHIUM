/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/Fresh.lean to the helper V20.
   L2b: the calldata of an input I of n bytes as symbolic words. Atom 8 j + b is bit b of byte j of I
   (`ρI I`): this is atom 64 l + e of the lanes of the block, l = j / 8, e = 8 (j % 8) + b. Byte j of a
   word read from byte a is a run of 8 cells; bytes from n on are zero. `σF n` gives the lanes of the
   padded block of an input of n < 136 bytes in these atoms: the data bits, and the constant bits of the
   suffix 0x1f at byte n and of the bit 0x80 at byte 135. -/
import L23a.H.S.R0
import MLDSA.KS.Host.ShakeLink

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-- Bit b of byte j of I is atom 8 j + b. -/
def ρI (I : List Nat) (α : Nat) : Bool := (I.getD (α / 8) 0).testBit (α % 8)

/-- Byte a + k of the calldata (n bytes), at byte k of a word. -/
def cdRun (n a k : Nat) : Seg :=
  if a + k < n then (8, some (.lin (2 ^ (64 * ((a + k) / 8) + (8 * ((a + k) % 8) + 8 * k + 7) % 64)) false)) else (8, c0)

def cdWordN (n a : Nat) : Word := mergeS ((List.range 32).map (cdRun n a))

def cdCtx (n : Nat) : SCtx := ⟨fun a => some (cdWordN n a), some n⟩

/-- The padding bits: the suffix 0x1f at byte n, the bit 0x80 at byte 135. -/
def padB (n j b : Nat) : Bool := (decide (j = n) && (0x1f : Nat).testBit b) ^^ (decide (j = 135) && decide (b = 7))

/-- The lanes of the padded block of an input of n < 136 bytes. -/
def σF (n : Nat) (α : Nat) : Option (Nat × Bool) :=
  if α < 1600 then (if α / 8 < n then some (2 ^ α, false) else some (0, padB n (α / 8) (α % 8))) else none

/-- Fresh memory: 1024 zero bytes. -/
def memZ : List Seg := [(8192, c0)]

/-! Runs of 8 cells. -/

theorem cellAt_eight : ∀ (L : List Seg) (p : Nat), (∀ s ∈ L, s.1 = 8) → p < 8 * L.length →
    cellAt L p = (L.getD (p / 8) (0, none)).2
  | [], p, _, h => by simp at h
  | (n, c) :: L, p, hL, h => by
    have hn : n = 8 := hL (n, c) (by simp)
    subst hn
    simp only [cellAt]
    split
    · rw [show p / 8 = 0 by omega]; rfl
    · rw [cellAt_eight L (p - 8) (fun s hs => hL s (by simp [hs])) (by simp at h; omega)]
      rw [show p / 8 = (p - 8) / 8 + 1 by omega]; rfl

theorem wlen_eight : ∀ (L : List Seg), (∀ s ∈ L, s.1 = 8) → wlen L = 8 * L.length
  | [], _ => rfl
  | (n, c) :: L, hL => by
    have hn : n = 8 := hL (n, c) (by simp)
    rw [wlen_cons, wlen_eight L (fun s hs => hL s (by simp [hs])), hn]; simp; omega

theorem testBit_byteL (x e : Nat) : x.testBit e = (byteL x (e / 8)).testBit (e % 8) := by
  unfold byteL
  rw [show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  simp only [show e % 8 < 8 from Nat.mod_lt _ (by decide), decide_true, Bool.true_and]
  congr 1; omega

theorem wbit_cdw (cd : Nat → UInt8) (a p : Nat) (hp : p < 256) :
    wbit (cdword cd a) p = (cd (a + p / 8)).toNat.testBit (7 - p % 8) := by
  unfold cdword
  rw [wbit_wordAt _ (fun x => UInt8.toNat_lt _) a p hp]
  unfold bitM
  rw [show (8 * a + p) / 8 = a + p / 8 by omega, show (8 * a + p) % 8 = p % 8 by omega]

theorem getD_byte (I : List Nat) (hI : ∀ v ∈ I, v < 256) (j : Nat) : I.getD j 0 < 256 := by
  rw [List.getD_eq_getElem?_getD]
  cases h : I[j]? with
  | none => simp
  | some v => simpa using hI v (List.mem_of_getElem? h)

theorem cdOfL_byte (I : List Nat) (hI : ∀ v ∈ I, v < 256) (j : Nat) : (cdOfL I j).toNat = I.getD j 0 := by
  unfold cdOfL
  rw [UInt8.toNat_ofNat', Nat.mod_eq_of_lt (getD_byte I hI j)]

/-- The calldata of an input of fewer than 136 bytes, as words of `cdCtx`. -/
theorem cdCtx_ok (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hn : I.length < 136) (E : Env3)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) : CtxOK (ρI I) E (cdCtx I.length) := by
  refine ⟨fun n h => by simp only [cdCtx, Option.some.injEq] at h; omega, fun a w h => ?_⟩
  simp only [cdCtx, Option.some.injEq] at h
  subst h
  have hL : ∀ s ∈ (List.range 32).map (cdRun I.length a), s.1 = 8 := by
    intro s hs
    obtain ⟨k, _, rfl⟩ := List.mem_map.1 hs
    unfold cdRun; split <;> rfl
  have hw : wlen ((List.range 32).map (cdRun I.length a)) = 256 := by rw [wlen_eight _ hL]; simp
  have hs : SegsOK (ρI I) (wbit (cdword E.toEnv.cd a)) 0 ((List.range 32).map (cdRun I.length a)) := by
    rw [segsOK_iff]
    intro p hp
    rw [hw] at hp
    rw [Nat.zero_add, cellAt_eight _ p hL (by simp; omega), List.getD_eq_getElem?_getD, List.getElem?_map,
      List.getElem?_range (by omega)]
    simp only [Option.map_some, Option.getD_some]
    rw [wbit_cdw _ _ _ hp, hcd, cdOfL_byte I hI]
    unfold cdRun
    split
    · next hlt =>
      simp only [cellOK]
      rw [atomAt_eval _ _ _ (by unfold NB; omega)]
      have e : atomAt p (64 * ((a + p / 8) / 8) + (8 * ((a + p / 8) % 8) + 8 * (p / 8) + 7) % 64) =
          8 * (a + p / 8) + (7 - p % 8) := by unfold atomAt; omega
      rw [e]
      unfold ρI
      rw [show (8 * (a + p / 8) + (7 - p % 8)) / 8 = a + p / 8 by omega,
        show (8 * (a + p / 8) + (7 - p % 8)) % 8 = 7 - p % 8 by omega]
    · next hge =>
      rw [cellOK_c0, List.getD_eq_getElem?_getD, List.getElem?_eq_none (by omega)]
      simp
  obtain ⟨m1, m2⟩ := mergeS_ok _ _ _ 0 hs
  exact ⟨Row.cdword_lt _ _, by unfold cdWordN; rw [m2, hw], m1⟩

theorem bits_1f_80 (b : Nat) (hb : b < 8) : (0x80 : Nat).testBit b = decide (b = 7) := by
  revert b; decide

/-- The lanes of the padded block in the atoms of the input, for n < 136. -/
theorem σF_ok (I : List Nat) (hI : ∀ v ∈ I, v < 256) (hn : I.length < 136) :
    ∀ α p, σF I.length α = some p → α < 1600 ∧ ρA (xorBlock (fun _ => 0) (padBlock I)) α = (par (ρI I) p.1 ^^ p.2) := by
  intro α p h
  unfold σF at h
  split at h
  · next hα =>
    refine ⟨hα, ?_⟩
    have hpad : ∀ x, (padBlock I).getD x 0 < 256 := fun x => getD_byte _ (padBlock_lt I hI) x
    -- the bit of the lanes
    have key : ρA (xorBlock (fun _ => 0) (padBlock I)) α =
        if α / 8 < 136 then ((padBlock I).getD (α / 8) 0).testBit (α % 8) else false := by
      unfold ρA xorBlock
      split
      · next h17 =>
        rw [if_pos (by omega), Nat.zero_xor]
        unfold laneOf
        rw [testBit_byteL, byteL_le64 _ hpad _ _ (by omega), show 8 * (α / 64) + α % 64 / 8 = α / 8 by omega,
          show α % 64 % 8 = α % 8 by omega]
      · next h17 => rw [if_neg (by omega)]; simp
    rw [key]
    split at h
    · next hj =>
      cases h
      simp only [Bool.xor_false]
      rw [par_pow _ _ (by unfold NB; omega), if_pos (by omega)]
      unfold padBlock
      rw [getD_range_map 136 _ _ (by omega), if_pos hj, if_neg (by omega), Nat.xor_zero]
      rfl
    · next hj =>
      cases h
      simp only [par_zero, Bool.false_xor]
      unfold padB
      split
      · next h136 =>
        unfold padBlock
        rw [getD_range_map 136 _ _ h136, if_neg hj, Nat.testBit_xor]
        have hb : α % 8 < 8 := Nat.mod_lt _ (by decide)
        generalize α / 8 = j at *
        generalize α % 8 = c at *
        by_cases e1 : j = I.length
        · subst e1
          by_cases e2 : I.length = 135
          · rw [if_pos rfl, if_pos e2, bits_1f_80 _ hb]; simp [e2]
          · rw [if_pos rfl, if_neg e2]; simp [e2]
        · rw [if_neg e1]
          by_cases e2 : j = 135
          · subst e2
            have e3 : ¬ (135 = I.length) := e1
            rw [if_pos rfl, bits_1f_80 _ hb]; simp [e3]
          · rw [if_neg e2]; simp [e1, e2]
      · next h136 =>
        have e1 : ¬ α / 8 = I.length := by omega
        have e2 : ¬ α / 8 = 135 := by omega
        simp [e1, e2]
  · cases h

theorem memZ_ok (ρ : Nat → Bool) : MemOK ρ (fun _ => 0) memZ := by
  refine ⟨fun _ => by simp, fun j _ => ?_, trivial⟩
  rw [cellOK_c0]; simp [bitM]

end MLDSA.KS.Helper.V
