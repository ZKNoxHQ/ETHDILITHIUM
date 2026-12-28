/- SPDX-License-Identifier: MIT -/
import L16a.InvK

set_option autoImplicit false

/-!
# The S pipeline end to end at the level of words and of FIPS 204

forward kernel (`fwdE_spec`) → key contract (`slabOut_spec`) → inverse kernel (`invY_spec`), and the
mathematics: the row's NTT-domain inner product, its junction and `invWord` give nist-lean's NTT⁻¹.
-/

namespace L16a

theorem zdft8_congr (inv : Bool) (x y : Nat → Nat) (h : ∀ j, j < 8 → x j = y j) (k : Nat) :
    zdft8 inv x k = zdft8 inv y k := by
  unfold zdft8
  rw [h 0 (by omega), h 1 (by omega), h 2 (by omega), h 3 (by omega), h 4 (by omega), h 5 (by omega),
    h 6 (by omega), h 7 (by omega)]

theorem invY_congr (D D' : Nat → Nat) (h : ∀ idx, idx < 64 → D idx = D' idx) (v : Nat) : invY D v = invY D' v := by
  unfold invY
  rw [zdft8_congr true (invIn D (v % 8)) (invIn D' (v % 8)) (fun n0 hn0 => by unfold invIn; rw [h _ (by omega)])]

/-- **Key contract then inverse kernel**: the inverse kernel run on the key contract's words of row i returns
B · word (invPre (junction R) v), R_n = Σ_j E_(j,n) K_(n,i,j). -/
theorem slab_invY (e : Nat → Nat → Elt) (el : Nat → Nat → Nat → Elt) (he : ∀ j n u, u < 4 → e j n u < q)
    (i v : Nat) (hv : v < 64) :
    invY (fun idx => slabOut (fun j n => B * word (e j n)) (fun n i j => slabConst (el n i j) n) i idx) v =
      B * word (invPre (junction (fun n => ssum 5 (fun j => smul (e j n) (el n i j)))) v) := by
  rw [invY_congr _ (fun idx => B * word (junction (fun n => ssum 5 (fun j => smul (e j n) (el n i j))) idx))
    (fun idx hidx => slabOut_spec e el he i idx hidx) v]
  exact invY_spec _ (fun idx t _ => ssum_lt _ _ t) v hv

/-- **The untwist gives the inverse**: lane u of invWord of the junction of the row elements R_n = fromNtt w n
is coefficient v + 64 u of nist-lean's NTT⁻¹ of w. -/
theorem invWord_fromNtt (w : Nat → Nat) (hw : ∀ i, i < 256 → w i < q) (v u : Nat) (hv : v < 64) (hu : u < 4) :
    invWord (junction (fromNtt w)) v u = nttInvOf w (v + 64 * u) := by
  rw [invWord_junction _ v u hv hu, inverse_fromNtt w hw _ (by omega)]

/-- **The row of the verifier in S is FIPS 204's**: for NTT-domain vectors a_j (the five forward outputs) and
A_ij (the key), the row elements Σ_j fromNtt(a_j) fromNtt(A_ij) are fromNtt of the NTT-domain inner product,
and invWord of their junction is nist-lean's NTT⁻¹ of it, coefficient v + 64 u. -/
theorem row_invWord (a : Nat → Nat → Nat) (A : Nat → Nat → Nat) (v u : Nat) (hv : v < 64) (hu : u < 4) :
    invWord (junction (fun n => ssum 5 (fun j => smul (fromNtt (a j) n) (fromNtt (A j) n)))) v u =
      nttInvOf (fun i => sumN 5 (fun j => a j i * A j i) % q) (v + 64 * u) := by
  rw [← invWord_fromNtt _ (fun i _ => Nat.mod_lt _ (by decide)) v u hv hu]
  rw [invWord_junction _ v u hv hu, invWord_junction _ v u hv hu]
  apply inverse_congr _ _ (fun n _ t ht => ssum_smul_fromNtt 5 a A n t ht) _ (by omega)

end L16a
