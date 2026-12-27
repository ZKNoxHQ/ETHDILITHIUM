/- SPDX-License-Identifier: MIT
   L16c: the 1280 constants of the ACVP key contract are L16a's `slabConst` of the elements of S of the key:
   `fromNtt` of the NTT-domain entries of `L5j.K.keyLit` (the matrix Â for columns 0..3, −t̂ = −NTT(t1 2^13)
   mod q for column 4). With `acvp_code` and `slab_returns`, the compiled ACVP key contract returns
   `slabOut E (acvpC) i idx` = L16a's word-level junction of A·z − t1·2^13·c (L16a `slabOut_spec`). -/
import L16c.Slab
import L16c.SlabAcvp
import L5j.Key
set_option autoImplicit false

namespace L16c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Deep

/-- The NTT-domain key polynomial of row i, column j (j = 4: −t̂ mod q), from L5j's literal key. -/
def keyNtt (i j x : Nat) : Nat :=
  if j < 4 then ((L5j.K.keyLit.a.getD i #[]).getD j #[]).getD x 0
  else (S16a.q - (L5j.K.keyLit.t.getD i #[]).getD x 0 % S16a.q) % S16a.q

def constOK (n : Nat) : Bool := (List.range 4).all fun i => (List.range 5).all fun j =>
    acvpC n i j == S16a.slabConst (S16a.fromNtt (keyNtt i j) n) n

theorem consts_ok0 : ((List.range 8).map (· + 0)).all constOK = true := by decide +kernel
theorem consts_ok1 : ((List.range 8).map (· + 8)).all constOK = true := by decide +kernel
theorem consts_ok2 : ((List.range 8).map (· + 16)).all constOK = true := by decide +kernel
theorem consts_ok3 : ((List.range 8).map (· + 24)).all constOK = true := by decide +kernel
theorem consts_ok4 : ((List.range 8).map (· + 32)).all constOK = true := by decide +kernel
theorem consts_ok5 : ((List.range 8).map (· + 40)).all constOK = true := by decide +kernel
theorem consts_ok6 : ((List.range 8).map (· + 48)).all constOK = true := by decide +kernel
theorem consts_ok7 : ((List.range 8).map (· + 56)).all constOK = true := by decide +kernel

theorem consts_ok' (n : Nat) (hn : n < 64) : constOK n = true := by
  have key : ∀ b, b < 8 → ((List.range 8).map (· + 8 * b)).all constOK = true := by
    intro b hb
    match b, hb with
    | 0, _ => exact consts_ok0 | 1, _ => exact consts_ok1 | 2, _ => exact consts_ok2 | 3, _ => exact consts_ok3
    | 4, _ => exact consts_ok4 | 5, _ => exact consts_ok5 | 6, _ => exact consts_ok6 | 7, _ => exact consts_ok7
  have h := List.all_eq_true.mp (key (n / 8) (by omega)) n
  exact h (List.mem_map.mpr ⟨n % 8, List.mem_range.mpr (Nat.mod_lt _ (by decide)), by omega⟩)

theorem acvp_const (n i j : Nat) (hn : n < 64) (hi : i < 4) (hj : j < 5) :
    acvpC n i j = S16a.slabConst (S16a.fromNtt (keyNtt i j) n) n := by
  have h1 := consts_ok' n hn
  unfold constOK at h1
  have h2 := List.all_eq_true.mp h1 i (List.mem_range.mpr hi)
  have h3 := List.all_eq_true.mp h2 j (List.mem_range.mpr hj)
  exact beq_iff_eq.mp h3

theorem slabIn_congr (E : Nat → Nat → Nat) (C C' : Nat → Nat → Nat → Nat)
    (h : ∀ n i j, n < 64 → i < 4 → j < 5 → C n i j = C' n i j) (n0 i k : Nat) (hn : n0 < 8) (hi : i < 4)
    (hk : k < 8) : S16a.slabIn E C n0 i k = S16a.slabIn E C' n0 i k := by
  unfold S16a.slabIn
  simp only
  rw [h _ i 0 (by omega) hi (by omega), h _ i 1 (by omega) hi (by omega), h _ i 2 (by omega) hi (by omega),
    h _ i 3 (by omega) hi (by omega), h _ i 4 (by omega) hi (by omega)]

theorem slabOut_congr (E : Nat → Nat → Nat) (C C' : Nat → Nat → Nat → Nat)
    (h : ∀ n i j, n < 64 → i < 4 → j < 5 → C n i j = C' n i j) (i idx : Nat) (hi : i < 4) (hidx : idx < 64) :
    S16a.slabOut E C i idx = S16a.slabOut E C' i idx := by
  unfold S16a.slabOut S16a.zdft8
  have hn : idx % 8 < 8 := Nat.mod_lt _ (by decide)
  simp only [slabIn_congr E C C' h (idx % 8) i 0 hn hi (by decide), slabIn_congr E C C' h (idx % 8) i 1 hn hi (by decide),
    slabIn_congr E C C' h (idx % 8) i 2 hn hi (by decide), slabIn_congr E C C' h (idx % 8) i 3 hn hi (by decide),
    slabIn_congr E C C' h (idx % 8) i 4 hn hi (by decide), slabIn_congr E C C' h (idx % 8) i 5 hn hi (by decide),
    slabIn_congr E C C' h (idx % 8) i 6 hn hi (by decide), slabIn_congr E C C' h (idx % 8) i 7 hn hi (by decide)]

/-- **The ACVP key contract.** The program whose bytes are the compiled contract (`acvp_code`) returns 8192
    bytes; word idx of row i is `slabOut E C i idx` with E the calldata words and C n i j the `slabConst` of
    the key entries of `L5j.K.keyLit`. -/
theorem acvp_returns (cd : Nat → UInt8) (m : Nat → Nat) :
    ∃ out : List Nat, runP cd (slabProg.map (TI.inst acvpC)) (.running ⟨[], m⟩) = .returned out ∧
      asmD (slabProg.map (TI.inst acvpC)) = acvpCode ∧ out.length = 8192 ∧ ∀ i idx, i < 4 → idx < 64 →
        wordAt (fun a => out.getD a 0) (2048 * i + 32 * idx) =
          S16a.slabOut (Ecall cd) (fun n i j => S16a.slabConst (S16a.fromNtt (keyNtt i j) n) n) i idx := by
  obtain ⟨out, h1, h2, h3⟩ := slab_returns cd acvpC m
  refine ⟨out, h1, acvp_code, h2, fun i idx hi hidx => ?_⟩
  rw [h3 i idx hi hidx]
  exact slabOut_congr _ _ _ (fun n i j hn hi hj => acvp_const n i j hn hi hj) i idx hi hidx

end L16c
