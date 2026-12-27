/- SPDX-License-Identifier: MIT -/
import L16a.SAlg
import L16a.Ntt

set_option autoImplicit false

/-!
# The S forward transform is nist-lean's NTT, re-indexed by POINT

`sval_forward`: the value of E_n = forward p n at EPS k is entry POINT n k of nist-lean's NTT of p.
`forward_eq_fromNtt`: E_n = fromNtt (nttOf p) n. `point_bij`: POINT is a bijection.
-/

namespace L16a

open Fin.IntCast Fin.NatCast

theorem zF_512 : zF ^ 512 = 1 := by decide

theorem one_powF (n : Nat) : (1 : F) ^ n = 1 := by
  induction n with
  | zero => rfl
  | succ n ih => rw [Lean.Grind.Semiring.pow_succ, ih]; decide

theorem pow_mod512 (c : F) (hc : c ^ 512 = 1) (e : Nat) : c ^ (e % 512) = c ^ e := by
  conv => rhs; rw [← Nat.mod_add_div e 512, pow_addF, pow_mulF, hc]
  rw [one_powF]; grind

theorem R_F (k : Nat) : ((R k : Nat) : F) = zF ^ (2 * k + 1) := by
  unfold R; rw [cast_mod, natCast_powF]; rfl

theorem EPS_F (k : Nat) : ((EPS k : Nat) : F) = zF ^ ((2 * k + 1) * 64) := by
  unfold EPS; rw [cast_mod, natCast_powF, R_F, ← pow_mulF]

theorem sval_rho (e k : Nat) (hk : k < 4) : ((sval (rho e) k : Nat) : F) = zF ^ ((2 * k + 1) * e) := by
  unfold rho; rw [sval_fromValues _ k hk, cast_mod, natCast_powF, R_F, ← pow_mulF]
  have h : (zF ^ (2 * k + 1)) ^ 512 = 1 := by rw [← pow_mulF, Nat.mul_comm, pow_mulF, zF_512, one_powF]
  rw [pow_mulF, pow_mod512 _ h, ← pow_mulF]

theorem sval_words (p : Nat → Nat) (v k : Nat) :
    ((sval (words p v) k : Nat) : F) = sumF 4 (fun u => (p (v + 64 * u) : F) * zF ^ ((2 * k + 1) * 64 * u)) := by
  rw [sval_F, EPS_F]; simp only [words, sumF, pow_mulF]
  simp only [Nat.mul_zero, Nat.add_zero, Nat.mul_one, Lean.Grind.Semiring.pow_zero, Lean.Grind.Semiring.pow_one]
  rw [show (64 * 2 : Nat) = 128 from rfl, show (64 * 3 : Nat) = 192 from rfl]; grind

theorem sumF_concat (a b : Nat) (f : Nat → F) : sumF (a + b) f = sumF a f + sumF b (fun t => f (a + t)) := by
  induction b with
  | zero => rw [Nat.add_zero, sumF_zero]; grind
  | succ b ih => rw [← Nat.add_assoc, sumF_succ, ih, sumF_succ]; grind

theorem sumF_blocks (m : Nat) (f : Nat → F) :
    sumF (64 * m) f = sumF m (fun u => sumF 64 (fun v => f (v + 64 * u))) := by
  induction m with
  | zero => rfl
  | succ m ih =>
    rw [Nat.mul_succ, sumF_concat, ih, sumF_succ m]
    congr 1; exact sumF_congr _ _ _ (fun t _ => by rw [Nat.add_comm])

theorem point_exp : ∀ n, n < 64 → ∀ k, k < 4 → 2 * brv8 (POINT n k) + 1 = (2 * k + 1) * (8 * n + 1) % 512 := by
  decide

/-- **The values of E_n are NTT entries**: sval (forward p n) at EPS k is the value of p at
psi^((2k+1)(8n+1)), entry POINT n k of FIPS 204's NTT. -/
theorem sval_forward_sum (p : Nat → Nat) (n k : Nat) (hk : k < 4) :
    ((sval (forward p n) k : Nat) : F) = sumF 256 (fun j => (p j : F) * zF ^ ((2 * k + 1) * (8 * n + 1) * j)) := by
  unfold forward
  rw [sval_ssum]
  rw [show (256 : Nat) = 64 * 4 from rfl, sumF_blocks, sumF_comm]
  apply sumF_congr; intro v _
  rw [sval_smul _ _ k hk, sval_words, sval_rho _ _ hk, show ∀ (s c : F), s * c = c * s from fun s c => by grind, ← sumF_mul]
  apply sumF_congr; intro u _
  have h : zF ^ ((2 * k + 1) * (8 * n + 1) * (v + 64 * u)) =
      zF ^ ((2 * k + 1) * ((8 * n + 1) * v)) * zF ^ ((2 * k + 1) * 64 * u) := by
    rw [← pow_addF]
    have e : (2 * k + 1) * (8 * n + 1) * (v + 64 * u) =
        ((2 * k + 1) * ((8 * n + 1) * v) + (2 * k + 1) * 64 * u) + 512 * ((2 * k + 1) * n * u) := by
      grind
    rw [e, pow_addF, pow_mulF zF 512, zF_512]
    rw [one_powF]; grind
  rw [h]; grind

/-- Entry i of nist-lean's NTT, in Z_q. -/
theorem nttOf_F (p : Nat → Nat) (i : Nat) (hi : i < 256) :
    ((nttOf p i : Nat) : F) = sumF 256 (fun j => (p j : F) * zF ^ ((2 * brv8 i + 1) * j)) := by
  unfold nttOf
  obtain ⟨_, hr⟩ := ntt_ninv (MLDSA.FIPS204.poly fun j => (p j : Int))
  have ⟨h0, h1⟩ := hr i hi
  have e : ((MLDSA.FIPS204.NTT (MLDSA.FIPS204.poly fun j => (p j : Int))).getD i 0) % 8380417 =
      (MLDSA.FIPS204.NTT (MLDSA.FIPS204.poly fun j => (p j : Int))).getD i 0 := Int.emod_eq_of_lt h0 h1
  rw [← e, cast_toNat_emod, ntt_eval _ i hi]
  apply sumF_congr; intro j hj
  rw [L7.coeff_poly _ j hj, intCast_natCast]

theorem nttOf_lt (p : Nat → Nat) (i : Nat) (hi : i < 256) : nttOf p i < q := by
  unfold nttOf
  obtain ⟨_, hr⟩ := ntt_ninv (MLDSA.FIPS204.poly fun j => (p j : Int))
  have ⟨h0, h1⟩ := hr i hi
  show _ < 8380417
  omega

theorem point_lt : ∀ n, n < 64 → ∀ k, k < 4 → POINT n k < 256 := by decide

/-- **The S forward transform is the NTT of FIPS 204**: the value of E_n at EPS k is entry POINT n k. -/
theorem sval_forward (p : Nat → Nat) (n k : Nat) (hn : n < 64) (hk : k < 4) :
    ((sval (forward p n) k : Nat) : F) = ((nttOf p (POINT n k) : Nat) : F) := by
  rw [sval_forward_sum p n k hk, nttOf_F p _ (point_lt n hn k hk), point_exp n hn k hk]
  apply sumF_congr; intro j _
  rw [pow_mulF zF (_ % 512), pow_mod512 _ zF_512, ← pow_mulF]

theorem ssum_lt (n : Nat) (f : Nat → Elt) (u : Nat) : ssum n f u < q := Nat.mod_lt _ (by decide)
theorem fromValues_lt (v : Nat → Nat) (u : Nat) : fromValues v u < q := Nat.mod_lt _ (by decide)
theorem smul_lt (a b : Elt) (u : Nat) : smul a b u < q := by
  unfold smul q
  have h1 := Int.emod_nonneg (smulI a b u) (show (8380417 : Int) ≠ 0 by decide)
  have h2 := Int.emod_lt_of_pos (smulI a b u) (show (0 : Int) < 8380417 by decide)
  rw [show ((8380417 : Nat) : Int) = 8380417 from rfl]
  omega

/-- **E_n = fromNtt (NTT p) n**: the S forward transform is nist-lean's NTT re-indexed by POINT. -/
theorem forward_eq_fromNtt (p : Nat → Nat) (n : Nat) (hn : n < 64) (u : Nat) (hu : u < 4) :
    forward p n u = fromNtt (nttOf p) n u := by
  refine ext_sval (forward p n) (fromNtt (nttOf p) n) (fun u _ => ssum_lt _ _ u) (fun u _ => fromValues_lt _ u)
    (fun k hk => ?_) u hu
  rw [sval_forward p n k hn hk]; unfold fromNtt; rw [sval_fromValues _ k hk]

/-- The NTT index i as (n, k): k from the residue mod 8 of 2 brv8(i) + 1, n from the inverse of 2k + 1 mod 512. -/
def pointInv (i : Nat) : Nat × Nat :=
  let e := 2 * brv8 i + 1
  let k := (e % 8 - 1) / 2
  let inv := [1, 171, 205, 439].getD k 0
  ((e * inv % 512 - 1) / 8, k)

/-- **POINT is a bijection** {0..63} × {0..3} → {0..255}. -/
theorem point_bij :
    (∀ n, n < 64 → ∀ k, k < 4 → POINT n k < 256 ∧ pointInv (POINT n k) = (n, k)) ∧
    (∀ i, i < 256 → (pointInv i).1 < 64 ∧ (pointInv i).2 < 4 ∧ POINT (pointInv i).1 (pointInv i).2 = i) := by
  constructor <;> decide

theorem point_inj (n n' k k' : Nat) (hn : n < 64) (hn' : n' < 64) (hk : k < 4) (hk' : k' < 4)
    (h : POINT n k = POINT n' k') : n = n' ∧ k = k' := by
  have a := (point_bij.1 n hn k hk).2
  have b := (point_bij.1 n' hn' k' hk').2
  rw [h, b] at a
  exact ⟨(Prod.mk.inj a).1.symm, (Prod.mk.inj a).2.symm⟩

/-- **Products in S are products in T_q** (MultiplyNTT), point by point. -/
theorem smul_fromNtt (a b : Nat → Nat) (n u : Nat) (hu : u < 4) :
    smul (fromNtt a n) (fromNtt b n) u = fromNtt (fun i => a i * b i % q) n u := by
  refine ext_sval (smul (fromNtt a n) (fromNtt b n)) (fromNtt (fun i => a i * b i % q) n)
    (fun u _ => smul_lt _ _ u) (fun u _ => fromValues_lt _ u) (fun k hk => ?_) u hu
  unfold fromNtt
  rw [sval_smul _ _ k hk, sval_fromValues _ k hk, sval_fromValues _ k hk, sval_fromValues _ k hk, cast_mod,
    natCast_mulF]

theorem sval_lanes_eq (a b : Elt) (h : ∀ u, u < 4 → a u = b u) (k : Nat) : sval a k = sval b k := by
  unfold sval; rw [h 0 (by omega), h 1 (by omega), h 2 (by omega), h 3 (by omega)]

/-- **Sums of products in S are sums of products in T_q**: the m-term inner product at point n. -/
theorem ssum_smul_fromNtt (m : Nat) (a b : Nat → Nat → Nat) (n u : Nat) (hu : u < 4) :
    ssum m (fun j => smul (fromNtt (a j) n) (fromNtt (b j) n)) u =
      fromNtt (fun i => sumN m (fun j => a j i * b j i) % q) n u := by
  refine ext_sval (ssum m (fun j => smul (fromNtt (a j) n) (fromNtt (b j) n)))
    (fromNtt (fun i => sumN m (fun j => a j i * b j i) % q) n)
    (fun u _ => ssum_lt _ _ u) (fun u _ => fromValues_lt _ u) (fun k hk => ?_) u hu
  unfold fromNtt
  rw [sval_ssum, sval_fromValues _ k hk, cast_mod]
  induction m with
  | zero => rfl
  | succ m ih =>
    rw [sumF_succ, ih, sumN, natCast_addF]
    congr 1
    rw [sval_smul _ _ k hk, sval_fromValues _ k hk, sval_fromValues _ k hk, natCast_mulF]

end L16a
