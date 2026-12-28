/- SPDX-License-Identifier: MIT
   L22e: **`L22e.arith_matvec`**. From the accumulator hypotheses of L21d's `AccR` with the tables and the lane splits
   in mathematical form (`AccRM`, the text of lot L22d's `L22d.AccRM` with `_TW_DOT` as `L22e.TW`), the row words that
   `_matvecRowDotMem` leaves at p + 32 .. p + 2080 satisfy `MLDSA.KS.RowSpec v`: lane l of word n is the canonical
   residue of the first two inverse NTT layers of v = Â_i·ẑ − ĉ·t̂_i (Noble's `dotNoble`) at 4n + l. With
   `MLDSA.KS.inverse_split`, the remaining six layers of the inverse routine then give `transformN true v`. -/
import L22e.MvSpec
import L21d.KSpec
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv MLDSA.KS.Evm L21d L19f L21d.K
open L19f.EthMLDSA (compact)
open MLDSA.KS.Evm3 (Env3)

local notation "Q" => (q : Int)

/-- The tables in mathematical form (L22d's `TabM`, with `_TW_DOT` as `TW`). -/
def TabM (mem : Nat → Nat) (F : Nat) : Prop :=
  wordAt mem F = 0x1200 ∧ ∀ i, i < 144 → wordAt mem (F + 32 + 32 * i) = TW.getD i 0

/-- The lane split in mathematical form (L22d's `SplitM`). -/
def SplitM (mem : Nat → Nat) (d : Nat) (v : Array Nat) : Prop :=
  (∀ k, k < 256 → v.getD k 0 < q) ∧
  ∀ n, n < 64 → wordAt mem (d + 64 * n) = v.getD (4 * n) 0 + 2 ^ 64 * v.getD (4 * n + 2) 0 ∧
    wordAt mem (d + 64 * n + 32) = v.getD (4 * n + 1) 0 + 2 ^ 64 * v.getD (4 * n + 3) 0

/-- L21d's `AccR` with the tables and the lane splits in mathematical form (L22d's `AccRM`). -/
def AccRM (E : Env3) (mem : Nat → Nat) (p : Nat) (v : Poly) : Prop :=
  ∃ (mem0 : Nat → Nat) (F aRow zs t1 : Nat) (key : Key) (i : Nat) (z : Vec) (cHat : Array Nat),
    TabM mem0 F ∧ (∀ j, j < 4 → SplitM mem0 (zs + 4096 * j) (z.getD j #[])) ∧
    SplitM mem0 (zs + 0x4000) cHat ∧
    KeyRow mem0 aRow key i ∧ KeyPoly mem0 t1 (key.t.getD i #[]) ∧
    (∀ j k, j < 4 → k < 256 → ((key.a.getD i #[]).getD j #[]).getD k 0 < q) ∧
    (∀ k, k < 256 → (key.t.getD i #[]).getD k 0 < q) ∧
    wordAt mem0 p = 64 ∧ 96 ≤ p ∧ p + 2080 < 2 ^ 32 ∧ zs + 0x5000 < 2 ^ 32 ∧ F + tabSize < 2 ^ 32 ∧
    Disj p 2080 zs 0x5000 ∧ Disj p 2080 F tabSize ∧
    (∀ j, j < 4 → Disj p 2080 (wordAt mem0 (aRow + 32 + 32 * j)) 1056) ∧ Disj p 2080 aRow 160 ∧
    Disj p 2080 t1 1056 ∧ MvExtra mem0 aRow zs t1 ∧
    v = (fun k => dotNoble (matrixInput .l44 key z i k) (cHat.getD k 0) ((key.t.getD i #[]).getD k 0)) ∧
    Agree p (p + 2080)
      (mvMem E (wordAt mem0 (aRow + 32) + 32) t1 zs (p + 32) (F + 0xb20 + 256) 4215 mem0 16) mem

/-- **The accumulator meaning** chosen by L22e: the 256 lanes at p + 32 are the row of the first two inverse layers
    of v (`RowSpec`), and the 64 row words are words (below 2^256). -/
def AccM (mem : Nat → Nat) (p : Nat) (v : Poly) : Prop :=
  RowSpec v (fun k => lane (wordAt mem (p + 32 + 32 * (k / 4))) (k % 4)) ∧
  ∀ n, n < 64 → wordAt mem (p + 32 + 32 * n) < 2 ^ 256

/-- Key coefficients: columns j < 4 of row i, and t_i as column 4. -/
def Akey (key : Key) (i : Nat) (j c : Nat) : Nat :=
  if j < 4 then ((key.a.getD i #[]).getD j #[]).getD c 0 else (key.t.getD i #[]).getD c 0

/-- NTT-domain inputs: ẑ_j for j < 4, ĉ as column 4. -/
def Zv (z : Vec) (cHat : Array Nat) (j c : Nat) : Nat :=
  if j < 4 then (z.getD j #[]).getD c 0 else cHat.getD c 0

theorem fold8 (f : Nat → Nat) : List.foldl (fun acc j => acc + f j) 0 (List.range 8) =
    0 + f 0 + f 1 + f 2 + f 3 + f 4 + f 5 + f 6 + f 7 := rfl

theorem compact_getD (a : Array Nat) (w : Nat) (hw : w < 32) :
    (compact a).getD w 0 = kw8 (a.getD (8 * w) 0) (a.getD (8 * w + 1) 0) (a.getD (8 * w + 2) 0)
      (a.getD (8 * w + 3) 0) (a.getD (8 * w + 4) 0) (a.getD (8 * w + 5) 0) (a.getD (8 * w + 6) 0)
      (a.getD (8 * w + 7) 0) := by
  unfold compact
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hw, Option.map_some, Option.getD_some]
  show List.foldl (fun acc j => acc + (fun j => a.getD (8 * w + j) 0 * 2 ^ (32 * j)) j) 0 (List.range 8) = _
  rw [fold8]
  show 0 + a.getD (8 * w + 0) 0 * 2 ^ (32 * 0) + a.getD (8 * w + 1) 0 * 2 ^ (32 * 1) + a.getD (8 * w + 2) 0 * 2 ^ (32 * 2)
    + a.getD (8 * w + 3) 0 * 2 ^ (32 * 3) + a.getD (8 * w + 4) 0 * 2 ^ (32 * 4) + a.getD (8 * w + 5) 0 * 2 ^ (32 * 5)
    + a.getD (8 * w + 6) 0 * 2 ^ (32 * 6) + a.getD (8 * w + 7) 0 * 2 ^ (32 * 7) = _
  unfold kw8
  generalize a.getD (8 * w + 1) 0 = f1
  generalize a.getD (8 * w + 2) 0 = f2
  generalize a.getD (8 * w + 3) 0 = f3
  generalize a.getD (8 * w + 4) 0 = f4
  generalize a.getD (8 * w + 5) 0 = f5
  generalize a.getD (8 * w + 6) 0 = f6
  generalize a.getD (8 * w + 7) 0 = f7
  generalize a.getD (8 * w + 0) 0 = f0
  show 0 + f0 * 1 + f1 * 2 ^ 32 + f2 * 2 ^ 64 + f3 * 2 ^ 96 + f4 * 2 ^ 128 + f5 * 2 ^ 160 + f6 * 2 ^ 192
    + f7 * 2 ^ 224 = _
  omega
theorem dotEvm_l44 (key : Key) (z : Vec) (cHat : Array Nat) (i c : Nat) :
    dotEvm (matrixInput .l44 key z i c) (cHat.getD c 0) ((key.t.getD i #[]).getD c 0) =
      (((dotOffset : Int) - ((Zv z cHat 4 c * Akey key i 4 c : Nat) : Int) +
        ((Akey key i 0 c * Zv z cHat 0 c + (Akey key i 1 c * Zv z cHat 1 c + (Akey key i 2 c * Zv z cHat 2 c +
          (Akey key i 3 c * Zv z cHat 3 c + 0))) : Nat) : Int)) % Q).toNat := rfl

theorem dot_cong (key : Key) (z : Vec) (cHat : Array Nat) (i c : Nat) :
    ((dotNoble (matrixInput .l44 key z i c) (cHat.getD c 0) ((key.t.getD i #[]).getD c 0) : Nat) : Int) % Q =
      rowI (Akey key i) (Zv z cHat) c % Q := by
  rw [← dot_eq, dotEvm_l44]
  rw [Int.toNat_of_nonneg (Int.emod_nonneg _ (by unfold q; decide)), Int.emod_emod_of_dvd _ (Int.dvd_refl _)]
  unfold rowI
  rw [Nat.mul_comm (Zv z cHat 0 c), Nat.mul_comm (Zv z cHat 1 c), Nat.mul_comm (Zv z cHat 2 c),
    Nat.mul_comm (Zv z cHat 3 c)]
  generalize Akey key i 0 c * Zv z cHat 0 c = a0
  generalize Akey key i 1 c * Zv z cHat 1 c = a1
  generalize Akey key i 2 c * Zv z cHat 2 c = a2
  generalize Akey key i 3 c * Zv z cHat 3 c = a3
  generalize Zv z cHat 4 c * Akey key i 4 c = a4
  unfold dotOffset q
  omega

theorem wordAt_agree (M M' : Nat → Nat) (a b x : Nat) (h : Agree a b M M') (h1 : a ≤ x) (h2 : x + 32 ≤ b) :
    wordAt M' x = wordAt M x :=
  wordAt_ext _ _ x (fun y hy1 hy2 => h y (by omega) (by omega))

/-- **`L22e.arith_matvec`**: `_matvecRowDotMem` (`mvMem`, 16 iterations, read off the bytecode by L21d) leaves the
    row of the first two inverse layers of v = Â_i·ẑ − ĉ·t̂_i at p + 32. -/
theorem arith_matvec (E : Env3) (mem : Nat → Nat) (p : Nat) (v : Poly) (h : AccRM E mem p v) : AccM mem p v := by
  obtain ⟨mem0, F, aRow, zs, t1, key, i, z, cHat, hT, hZ, hC, hK, hKt, hab, htb, _, hp0, hp1, hzs, hF, dz, dF, dA,
    _, dt, hX, hv, hAg⟩ := h
  have P0 := hX.p_lo
  have P1 := hX.p_lt
  have cg := hX.contig
  have dA0 := dA 0 (by decide); have dA1 := dA 1 (by decide); have dA2 := dA 2 (by decide)
  have dA3 := dA 3 (by decide)
  rw [cg 0 (by decide)] at dA0; rw [cg 1 (by decide)] at dA1; rw [cg 2 (by decide)] at dA2
  rw [cg 3 (by decide)] at dA3
  unfold K.Disj at dA0 dA1 dA2 dA3 dz dF dt
  unfold tabSize at hF dF
  have t0 := hX.t1_lo; have t1' := hX.t1_lt; have z0 := hX.zs_lo
  have L : MvLay (wordAt mem0 (aRow + 32) + 32) t1 zs (p + 32) (F + 0xb20 + 256) :=
    ⟨by omega, by omega, t0, t1', z0, hzs, by omega, by omega, by omega, by omega, by omega, by omega, by omega,
      by omega⟩
  have I : MvIn mem0 (wordAt mem0 (aRow + 32) + 32) t1 zs (F + 0xb20 + 256) (Akey key i) (Zv z cHat) := by
    refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro j w hj hw
      have := (hK.2 j hj).2 w hw
      rw [cg j hj, compact_getD _ w hw,
        show wordAt mem0 (aRow + 32) + 1056 * j + 32 + 32 * w = wordAt mem0 (aRow + 32) + 32 + 1056 * j + 32 * w
          by omega] at this
      simp only [Akey, if_pos hj]; exact this
    · intro w hw
      rw [hKt.2 w hw, compact_getD _ w hw]; rfl
    · intro j n hj hn
      by_cases h4 : j < 4
      · simp only [Zv, if_pos h4]; exact ((hZ j h4).2 n hn).1
      · have : j = 4 := by omega
        subst this; exact (hC.2 n hn).1
    · intro j n hj hn
      by_cases h4 : j < 4
      · simp only [Zv, if_pos h4]; exact ((hZ j h4).2 n hn).2
      · have : j = 4 := by omega
        subst this; exact (hC.2 n hn).2
    · intro m hm
      rw [show F + 0xb20 + 256 + 32 * m = F + 32 + 32 * (96 + m) by omega]
      exact hT.2 _ (by omega)
    · intro j c hj hc
      by_cases h4 : j < 4
      · simp only [Akey, if_pos h4]; exact hab j c h4 hc
      · simp only [Akey, if_neg h4]; exact htb c hc
    · intro j c hj hc
      by_cases h4 : j < 4
      · simp only [Zv, if_pos h4]; exact (hZ j h4).1 c hc
      · simp only [Zv, if_neg h4]; exact hC.1 c hc
  subst hv
  have hw (n : Nat) (hn : n < 64) := word_n E _ t1 zs (p + 32) _ 4215 L mem0 (Akey key i) (Zv z cHat) I n hn
    (fun r => ((dotNoble (matrixInput .l44 key z i (4 * n + r)) (cHat.getD (4 * n + r) 0)
      ((key.t.getD i #[]).getD (4 * n + r) 0) : Nat) : Int))
    (fun r _ => dot_cong key z cHat i (4 * n + r))
  refine ⟨⟨fun n hn => ?_⟩, fun n hn => ?_⟩
  · simp only []
    have hw := hw n hn
    rw [← wordAt_agree _ _ p (p + 2080) _ hAg (by omega) (by omega)] at hw
    refine ⟨?_, ?_, ?_, ?_⟩
    · rw [show 4 * n / 4 = n by omega, show 4 * n % 4 = 0 by omega, hw]; exact (lane_pk _ _ _ _ (res_lt _) (res_lt _) (res_lt _) (res_lt _)).1
    · rw [show (4 * n + 1) / 4 = n by omega, show (4 * n + 1) % 4 = 1 by omega, hw]; exact (lane_pk _ _ _ _ (res_lt _) (res_lt _) (res_lt _) (res_lt _)).2.1
    · rw [show (4 * n + 2) / 4 = n by omega, show (4 * n + 2) % 4 = 2 by omega, hw]; exact (lane_pk _ _ _ _ (res_lt _) (res_lt _) (res_lt _) (res_lt _)).2.2.1
    · rw [show (4 * n + 3) / 4 = n by omega, show (4 * n + 3) % 4 = 3 by omega, hw]; exact (lane_pk _ _ _ _ (res_lt _) (res_lt _) (res_lt _) (res_lt _)).2.2.2
  · have hw := hw n hn
    rw [← wordAt_agree _ _ p (p + 2080) _ hAg (by omega) (by omega)] at hw
    rw [hw]; exact pk_lt _ _ _ _ (res_lt _) (res_lt _) (res_lt _) (res_lt _)

/-- With `MLDSA.KS.inverse_split`: the six remaining inverse layers applied to the accumulator lanes are Noble's
    NTT⁻¹ of the row (`transformE true` = `transformN true`, `MLDSA.KS.transform_eq`). -/
theorem arith_matvec_inverse (E : Env3) (mem : Nat → Nat) (p : Nat) (v : Poly) (h : AccRM E mem p v) :
    toCoeffs (nttRead (restList.foldl lazyStep
      (start (fun k => lane (wordAt mem (p + 32 + 32 * (k / 4))) (k % 4))))) = transformE true v :=
  inverse_split v _ (arith_matvec E mem p v h).1

end L22e
