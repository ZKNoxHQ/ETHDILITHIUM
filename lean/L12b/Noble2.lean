/- SPDX-License-Identifier: MIT
   L12b: the link of the matrix kernel's dot groups with nist-lean's `transformE true` (MLDSA/Key.lean).

   * `updL`/`startL`: public copies of the private butterfly step and start array of MLDSA/Matrix.lean;
     `evm_eq`: `nttEvmArray sch v = sch.foldl updL (startL sch v)` (definitional).
   * `sched_split`: the first 256 butterflies of `schedule true` are the two stages `st0 ++ st1`.
   * `stage2_getD`: after them, entry m (< 256) of the array is `lazy2 v m`, the body of `inv2`.
   * `transformE_split`: `transformE true v` is the rest of the schedule run from that array; `inv2_read`:
     `inv2 v m` is its residue. So the kernel's memory after the groups (`groups65_mem`) holds the residues of
     nist-lean's own inverse-NTT state after its first two layers.
   * `rawX_dot`: the raw lane is congruent to `dotEvm (matrixInput …)`, the input of `evmRow`. -/
import L12b.GroupMem65
import MLDSA.Verify
set_option autoImplicit false

namespace L12b
open MLDSA

def lazyL (s : Butterfly) (a b : Int) : Int × Int :=
  let w := (s.twiddle : Int)
  if s.inverse then (a + b, (a - b) * w) else (a + b * w, a - b * w)

def updL (v : Array Int) (s : Butterfly) : Array Int :=
  let z := lazyL s (v.getD s.i 0) (v.getD s.j 0)
  (v.setIfInBounds s.i z.1).setIfInBounds s.j z.2

def startL (schedule : List Butterfly) (v : Nat → Nat) : Array Int :=
  let n := schedule.foldl (fun size s => max size (max s.i s.j + 1)) 256
  Array.ofFn (fun i : Fin n => (v i : Int))

theorem evm_eq (sch : List Butterfly) (v : Nat → Nat) : nttEvmArray sch v = sch.foldl updL (startL sch v) := rfl

/-- Stage 0 of the inverse schedule: pairs (2g, 2g+1), ζ index 255 − g. -/
def st0 : List Butterfly := (List.range 128).map fun g => ⟨2*g, 2*g+1, q - zeta (255 - g), true⟩

/-- Stage 1: pairs (4g + o, 4g + o + 2), ζ index 127 − g. -/
def st1g (g : Nat) : List Butterfly :=
  [⟨4*g, 4*g+2, q - zeta (127 - g), true⟩, ⟨4*g+1, 4*g+3, q - zeta (127 - g), true⟩]

def st1 : List Butterfly := (List.range 64).flatMap st1g

theorem sched_split : (schedule true).take 256 = st0 ++ st1 := by decide +kernel

theorem startL_size (v : Nat → Nat) : (startL (schedule true) v).size = 256 := by
  unfold startL; rw [Array.size_ofFn]; decide +kernel

theorem startL_getD (v : Nat → Nat) (m : Nat) (hm : m < 256) : (startL (schedule true) v).getD m 0 = v m := by
  have hs := startL_size v
  rw [Array.getD_eq_getD_getElem?, Array.getElem?_eq_getElem (by omega)]
  unfold startL
  simp

theorem updL_size (v : Array Int) (s : Butterfly) : (updL v s).size = v.size := by
  unfold updL; simp

theorem updL_getD (v : Array Int) (s : Butterfly) (m : Nat) (hi : s.i < v.size)
    (hj : s.j < v.size) :
    (updL v s).getD m 0 =
      if m = s.j then (lazyL s (v.getD s.i 0) (v.getD s.j 0)).2
      else if m = s.i then (lazyL s (v.getD s.i 0) (v.getD s.j 0)).1 else v.getD m 0 := by
  unfold updL
  simp only [Array.getD_eq_getD_getElem?, Array.getElem?_setIfInBounds, Array.size_setIfInBounds]
  by_cases h1 : m = s.j
  · subst h1; simp [hj]
  · by_cases h2 : m = s.i
    · subst h2; simp [hi, Ne.symm h1, h1]
    · simp [Ne.symm h1, Ne.symm h2, h1, h2]

/-- After the first G butterflies of stage 0. -/
theorem st0_fold (A : Array Int) (hA : A.size = 256) (G : Nat) (hG : G ≤ 128) :
    let B := ((List.range G).map fun g => (⟨2*g, 2*g+1, q - zeta (255 - g), true⟩ : Butterfly)).foldl updL A
    B.size = 256 ∧ ∀ m, B.getD m 0 = if m < 2*G then
      (if m % 2 = 0 then A.getD m 0 + A.getD (m+1) 0
       else (A.getD (m-1) 0 - A.getD m 0) * ((q - zeta (255 - m/2) : Nat) : Int))
      else A.getD m 0 := by
  induction G with
  | zero => simp [hA]
  | succ G ih =>
    obtain ⟨hs, hg⟩ := ih (by omega)
    simp only [List.range_succ, List.map_append, List.map_cons, List.map_nil, List.foldl_append, List.foldl_cons,
      List.foldl_nil] at hs hg ⊢
    refine ⟨by rw [updL_size, hs], fun m => ?_⟩
    rw [updL_getD _ _ _ (by simp only [hs]; omega) (by simp only [hs]; omega)]
    simp only []
    rw [hg (2*G), hg (2*G+1)]
    simp only [show ¬ 2*G < 2*G by omega, show ¬ 2*G+1 < 2*G by omega, if_false]
    by_cases h1 : m = 2*G+1
    · subst h1
      simp only [if_true, show 2*G+1 < 2*(G+1) by omega, show (2*G+1) % 2 = 1 by omega, show (2*G+1) - 1 = 2*G by omega,
        show (2*G+1)/2 = G by omega, lazyL]
      rfl
    · by_cases h2 : m = 2*G
      · subst h2
        simp only [h1, if_false, if_true, show 2*G < 2*(G+1) by omega, show (2*G) % 2 = 0 by omega, lazyL]
      · rw [if_neg h1, if_neg h2, hg m]
        by_cases h3 : m < 2*G
        · rw [if_pos h3, if_pos (show m < 2*(G+1) by omega)]
        · rw [if_neg h3, if_neg (show ¬ m < 2*(G+1) by omega)]

/-- After the first G groups of stage 1. -/
theorem st1_fold (A : Array Int) (hA : A.size = 256) (G : Nat) (hG : G ≤ 64) :
    let B := ((List.range G).flatMap st1g).foldl updL A
    B.size = 256 ∧ ∀ m, B.getD m 0 = if m < 4*G then
      (if m % 4 < 2 then A.getD m 0 + A.getD (m+2) 0
       else (A.getD (m-2) 0 - A.getD m 0) * ((q - zeta (127 - m/4) : Nat) : Int))
      else A.getD m 0 := by
  induction G with
  | zero => simp [hA]
  | succ G ih =>
    obtain ⟨hs, hg⟩ := ih (by omega)
    simp only [List.range_succ, List.flatMap_append, List.flatMap_cons, List.flatMap_nil, List.append_nil,
      List.foldl_append] at hs hg ⊢
    generalize List.foldl updL A (List.flatMap st1g (List.range G)) = B at hs hg ⊢
    simp only [st1g, List.foldl_cons, List.foldl_nil]
    have hs1 := updL_size B ⟨4*G, 4*G+2, q - zeta (127 - G), true⟩
    rw [hs] at hs1
    refine ⟨by rw [updL_size, hs1], fun m => ?_⟩
    rw [updL_getD _ _ _ (by simp only [hs1]; omega) (by simp only [hs1]; omega)]
    simp only []
    have hB1 : ∀ x, (updL B ⟨4*G, 4*G+2, q - zeta (127 - G), true⟩).getD x 0 =
        if x = 4*G+2 then (lazyL ⟨4*G, 4*G+2, q - zeta (127 - G), true⟩ (B.getD (4*G) 0) (B.getD (4*G+2) 0)).2
        else if x = 4*G then (lazyL ⟨4*G, 4*G+2, q - zeta (127 - G), true⟩ (B.getD (4*G) 0) (B.getD (4*G+2) 0)).1
        else B.getD x 0 := fun x => updL_getD _ _ _ (by simp only [hs]; omega) (by simp only [hs]; omega)
    simp only [hB1]
    simp only [show ¬ (4*G+1 = 4*G+2) by omega, show ¬ (4*G+3 = 4*G+2) by omega, show ¬ (4*G+1 = 4*G) by omega,
      show ¬ (4*G+3 = 4*G) by omega, if_false]
    rw [hg (4*G), hg (4*G+1), hg (4*G+2), hg (4*G+3)]
    simp only [show ¬ 4*G < 4*G by omega, show ¬ 4*G+1 < 4*G by omega, show ¬ 4*G+2 < 4*G by omega,
      show ¬ 4*G+3 < 4*G by omega, if_false]
    by_cases e3 : m = 4*G+3
    · subst e3
      simp only [if_true, show 4*G+3 < 4*(G+1) by omega, show (4*G+3) % 4 = 3 by omega, show (4*G+3) - 2 = 4*G+1 by omega,
        show (4*G+3)/4 = G by omega, lazyL]
      rfl
    · by_cases e1 : m = 4*G+1
      · subst e1
        simp only [e3, if_false, if_true, show 4*G+1 < 4*(G+1) by omega, show (4*G+1) % 4 = 1 by omega, lazyL]
        rfl
      · rw [if_neg e3, if_neg e1]
        by_cases e2 : m = 4*G+2
        · subst e2
          simp only [if_true, show 4*G+2 < 4*(G+1) by omega, show (4*G+2) % 4 = 2 by omega, show (4*G+2) - 2 = 4*G by omega,
            show (4*G+2)/4 = G by omega, lazyL]
          rfl
        · by_cases e0 : m = 4*G
          · subst e0
            simp only [e2, if_false, if_true, show 4*G < 4*(G+1) by omega, show (4*G) % 4 = 0 by omega, lazyL]
            rfl
          · rw [if_neg e2, if_neg e0, hg m]
            by_cases h3 : m < 4*G
            · rw [if_pos h3, if_pos (show m < 4*(G+1) by omega)]
            · rw [if_neg h3, if_neg (show ¬ m < 4*(G+1) by omega)]

/-- The lazy (unreduced) value at index m after the two layers. -/
def lazy2 (X : Nat → Nat) (m : Nat) : Int :=
  let g := m / 4
  let w0 : Int := q - zeta (255 - 2*g)
  let w1 : Int := q - zeta (254 - 2*g)
  let w2 : Int := q - zeta (127 - g)
  let x0 : Int := X (4*g); let x1 : Int := X (4*g+1); let x2 : Int := X (4*g+2); let x3 : Int := X (4*g+3)
  let u0 := x0 + x1; let u1 := (x0 - x1) * w0; let u2 := x2 + x3; let u3 := (x2 - x3) * w1
  match m % 4 with
  | 0 => u0 + u2
  | 1 => u1 + u3
  | 2 => (u0 - u2) * w2
  | _ => (u1 - u3) * w2

theorem inv2_eq (X : Nat → Nat) (m : Nat) : inv2 X m = (lazy2 X m % q).toNat := by
  unfold inv2 lazy2
  simp only []
  rcases (show m % 4 = 0 ∨ m % 4 = 1 ∨ m % 4 = 2 ∨ m % 4 = 3 by omega) with h | h | h | h <;> simp only [h]

/-- **After the first 256 butterflies of `schedule true`** (nist-lean's inverse NTT), entry m is `lazy2 v m`. -/
theorem stage2_getD (v : Nat → Nat) (m : Nat) (hm : m < 256) :
    ((st0 ++ st1).foldl updL (startL (schedule true) v)).getD m 0 = lazy2 v m := by
  rw [List.foldl_append]
  obtain ⟨hs0, hg0⟩ := st0_fold (startL (schedule true) v) (startL_size v) 128 (by decide)
  have e0 : st0 = (List.range 128).map fun g => (⟨2*g, 2*g+1, q - zeta (255 - g), true⟩ : Butterfly) := rfl
  rw [← e0] at hs0 hg0
  obtain ⟨_, hg1⟩ := st1_fold _ hs0 64 (by decide)
  rw [show st1 = (List.range 64).flatMap st1g from rfl, hg1 m]
  have hA : ∀ k, k < 256 → (st0.foldl updL (startL (schedule true) v)).getD k 0 =
      if k % 2 = 0 then (v k : Int) + v (k+1) else ((v (k-1) : Int) - v k) * ((q - zeta (255 - k/2) : Nat) : Int) := by
    intro k hk
    rw [hg0 k, if_pos (by omega)]
    by_cases h : k % 2 = 0
    · rw [if_pos h, if_pos h, startL_getD v k hk, startL_getD v (k+1) (by omega)]
    · rw [if_neg h, if_neg h, startL_getD v (k-1) (by omega), startL_getD v k hk]
  rw [if_pos (by omega)]
  obtain ⟨g, c, hc, rfl⟩ : ∃ g c, c < 4 ∧ m = 4*g + c := ⟨m/4, m%4, Nat.mod_lt _ (by decide), by omega⟩
  have hg : (4*g+c)/4 = g := by omega
  have hmod : (4*g+c) % 4 = c := by omega
  generalize st0.foldl updL (startL (schedule true) v) = F at hA ⊢
  have a0 : F.getD (4*g) 0 = (v (4*g) : Int) + v (4*g+1) := by
    rw [hA _ (by omega), if_pos (by omega)]
  have a1 : F.getD (4*g+1) 0 = ((v (4*g) : Int) - v (4*g+1)) * ((q : Int) - zeta (255 - 2*g)) := by
    rw [hA _ (by omega), if_neg (by omega), show 4*g+1-1 = 4*g by omega, show (4*g+1)/2 = 2*g by omega, cast_w]
  have a2 : F.getD (4*g+2) 0 = (v (4*g+2) : Int) + v (4*g+3) := by
    rw [hA _ (by omega), if_pos (by omega)]
  have a3 : F.getD (4*g+3) 0 = ((v (4*g+2) : Int) - v (4*g+3)) * ((q : Int) - zeta (254 - 2*g)) := by
    rw [hA _ (by omega), if_neg (by omega), show 4*g+3-1 = 4*g+2 by omega, show (4*g+3)/2 = 2*g+1 by omega, cast_w,
      show 255 - (2*g+1) = 254 - 2*g by omega]
  unfold lazy2
  simp only [hg, hmod]
  rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 by omega) with rfl | rfl | rfl | rfl
  · rw [if_pos (by decide), Nat.add_zero, a0, a2]; rfl
  · rw [if_pos (by decide), show 4*g+1+2 = 4*g+3 by omega, a1, a3]; rfl
  · rw [if_neg (by decide), show 4*g+2-2 = 4*g by omega, a0, a2, cast_w]; rfl
  · rw [if_neg (by decide), show 4*g+3-2 = 4*g+1 by omega, a1, a3, cast_w]; rfl

/-- nist-lean's array after the first two inverse layers. -/
def A2 (v : Nat → Nat) : Array Int := (st0 ++ st1).foldl updL (startL (schedule true) v)

/-- The rest of nist-lean's inverse schedule. -/
def rest : List Butterfly := (schedule true).drop 256

/-- **`transformE true` is the rest of the schedule run from `A2`.** -/
theorem transformE_split (v : Nat → Nat) :
    transformE true v = toCoeffs (nttRead (rest.foldl updL (A2 v))) := by
  have e : schedule true = (st0 ++ st1) ++ rest := by rw [← sched_split]; exact (List.take_append_drop 256 _).symm
  have h : (schedule true).foldl updL (startL (schedule true) v) = rest.foldl updL (A2 v) := by
    unfold A2
    rw [← List.foldl_append, ← e]
  unfold transformE
  rw [evm_eq, h]

/-- **The residue of `A2` is `inv2`.** -/
theorem inv2_read (v : Nat → Nat) (m : Nat) (hm : m < 256) : inv2 v m = nttRead (A2 v) m := by
  rw [inv2_eq]
  unfold nttRead A2
  rw [stage2_getD v m hm]

/-- **The kernel's memory after the 64 groups holds nist-lean's inverse-NTT state after two layers**: the slot s
    of `groupsMem` is `nttRead (A2 (rawX K Z))` at index 4·(s/4) + σ(s % 4), where `transformE true (rawX K Z)` is
    the rest of the schedule run from `A2 (rawX K Z)` (`transformE_split`). -/
theorem groups65_noble (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : MatrixIn65 cd K Z) :
    L12.groupsMem cd = lanesMem (fun s => nttRead (A2 (rawX K Z)) (4 * (s / 4) + sigma4 (s % 4))) := by
  rw [groups65_mem cd K Z h]
  unfold lanesMem lanesFrom slotV
  funext a
  split
  · rename_i ha
    rw [inv2_read _ _ (by
      have : (a - 24) / 8 < 256 := by omega
      have : sigma4 ((a - 24) / 8 % 4) < 4 := by unfold sigma4; split <;> decide
      omega)]
  · rfl

/-! ### The raw lanes and `dotEvm` (the input of `evmRow`) -/

/-- The key fields of row i of a key: A[i][j] for j < 5, t[i] for j = 5. -/
def Krow (key : Key) (i : Nat) (j m : Nat) : Nat :=
  if j < 5 then ((key.a.getD i #[]).getD j #[]).getD m 0 else (key.t.getD i #[]).getD m 0

/-- The NTT values: ẑ[j] for j < 5, ĉ for j = 5. -/
def Zrow (z : Vec) (c : Array Nat) (j m : Nat) : Nat :=
  if j < 5 then (z.getD j #[]).getD m 0 else c.getD m 0

theorem dotEvm65 (key : Key) (z : Vec) (i m c t : Nat) :
    dotEvm (matrixInput .l65 key z i m) c t =
      ((((q * 2^23 : Nat) : Int) - ((c * t : Nat) : Int) +
        ((Krow key i 0 m * Zrow z (#[]) 0 m + (Krow key i 1 m * Zrow z (#[]) 1 m + (Krow key i 2 m * Zrow z (#[]) 2 m +
          (Krow key i 3 m * Zrow z (#[]) 3 m + (Krow key i 4 m * Zrow z (#[]) 4 m + 0))))) : Nat)) % q).toNat := rfl

/-- **The raw lane of the kernel is the `dotEvm` of `evmRow`**, modulo q. -/
theorem rawX_dot (key : Key) (z : Vec) (c : Array Nat) (i m : Nat)
    (hb : Zrow z c 5 m * Krow key i 5 m ≤ OFFW) :
    rawX (Krow key i) (Zrow z c) m % q =
      dotEvm (matrixInput .l65 key z i m) (c.getD m 0) ((key.t.getD i #[]).getD m 0) := by
  rw [dotEvm65]
  have e5 : Zrow z c 5 m * Krow key i 5 m = c.getD m 0 * (key.t.getD i #[]).getD m 0 := by
    unfold Zrow Krow; simp
  have ez : ∀ j, j < 5 → Zrow z (#[]) j m = Zrow z c j m := fun j hj => by unfold Zrow; simp [hj]
  rw [ez 0 (by decide), ez 1 (by decide), ez 2 (by decide), ez 3 (by decide), ez 4 (by decide)]
  unfold rawX
  rw [e5] at hb ⊢
  unfold OFFW at hb ⊢
  generalize c.getD m 0 * (key.t.getD i #[]).getD m 0 = P at hb ⊢
  have c0 := Nat.mul_comm (Zrow z c 0 m) (Krow key i 0 m)
  have c1 := Nat.mul_comm (Zrow z c 1 m) (Krow key i 1 m)
  have c2 := Nat.mul_comm (Zrow z c 2 m) (Krow key i 2 m)
  have c3 := Nat.mul_comm (Zrow z c 3 m) (Krow key i 3 m)
  have c4 := Nat.mul_comm (Zrow z c 4 m) (Krow key i 4 m)
  unfold q
  omega

theorem startL_congr (v w : Nat → Nat) (h : ∀ k, k < 256 → v k = w k) :
    startL (schedule true) v = startL (schedule true) w := by
  have hn : (schedule true).foldl (fun size s => max size (max s.i s.j + 1)) 256 = 256 := by decide +kernel
  unfold startL
  simp only []
  congr 1
  funext i
  have := i.2
  rw [h i (by omega)]

/-- `transformE true` depends only on the residues of its input on [0, 256). -/
theorem transformE_congr (v w : Nat → Nat) (h : ∀ k, k < 256 → v k % q = w k % q) :
    transformE true v = transformE true w := by
  let w' : Nat → Nat := fun k => if k < 256 then v k else w k
  have e1 : transformE true v = transformE true w' := by
    unfold transformE
    rw [evm_eq, evm_eq, startL_congr v w' (fun k hk => by simp [w', hk])]
  have e2 : nttEvm (schedule true) w' = nttEvm (schedule true) w := by
    rw [ntt_residue_eq (schedule true) w' w (fun k => by
      by_cases hk : k < 256
      · simp only [w', hk, if_true]; exact h k hk
      · simp only [w', hk, if_false]), ntt_eq]
  rw [e1]
  exact congrArg toCoeffs e2

/-- **The input of `evmRow`'s inverse transform**: for a key row with A and t1 fields and NTT values bounded as
    in `MatrixIn65`, `transformE true` of the kernel's raw lanes is `transformE true` of the dot products of
    `evmRow .l65 key z c h err i`. -/
theorem transformE_rawX (key : Key) (z : Vec) (c : Array Nat) (i : Nat)
    (hb : ∀ m, m < 256 → Zrow z c 5 m * Krow key i 5 m ≤ OFFW) :
    transformE true (rawX (Krow key i) (Zrow z c)) =
      transformE true (fun k => dotEvm (matrixInput .l65 key z i k) (c.getD k 0) ((key.t.getD i #[]).getD k 0)) := by
  apply transformE_congr
  intro k hk
  rw [rawX_dot key z c i k (hb k hk), Nat.mod_eq_of_lt]
  unfold dotEvm
  have hq : (0 : Int) < (q : Int) := by decide
  rw [Int.toNat_lt (Int.emod_nonneg _ (by decide))]
  exact Int.emod_lt_of_pos _ hq

end L12b
