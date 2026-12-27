/- SPDX-License-Identifier: MIT
   The forward kernel interface for any number of forward outputs.

   `ForwardOutN nb cd u` is `ForwardOut` (formal 1.1.0) for the first nb
   blocks of 2,048 bytes of cd, plus the fact that the two top bytes of the
   word right after the last block are zero (a slab terminal loads its last
   input two bytes late; in a call frame whose calldata is exactly the nb
   blocks, those bytes are zero, `forwardOutN_of_blocks`). ML-DSA-44 has
   nb = 5 (four responses and the challenge), the two terminal calls of
   ML-DSA-87 have nb = 4. The forward NTT body and the challenge lift of
   the 44 and 87 artifacts are byte for byte those of DFQ65X2
   (tools/l5_term_gen.py checks that the artifacts contain them), so `fwd_body_ret` and
   `fwd_lift_ret` give the blocks. -/
import MLDSA.KS.Q.TermSpec
import MLDSA.KS.Fwd.Kernel

set_option autoImplicit false

namespace MLDSA.KS.L5
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2
open MLDSA.KS.Q (cdOfL)
open MLDSA.KS.Term (root sigma bound inOff inWord tvq lane out_spec)

local notation "Q" => (q : Int)

structure ForwardOutN (nb : Nat) (cd : Nat → UInt8) (u : Nat → Poly) : Prop where
  bounded : ∀ j n l, j < nb → n < 64 → l < 4 → lane (inWord cd n j) l ≤ bound n
  scaled : ∀ j n l, j < nb → n < 64 → l < 4 →
    ((sigma n * lane (inWord cd n j) l : Nat) : Int) % Q = (s6 (u j)).getD (4*n + l) 0 % Q
  pad : cdword cd (inOff 0 nb) < 2^240

theorem term_transformN (nb : Nat) (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOutN nb cd u)
    (j n idx : Nat) (hj : j < nb) (hn : n < 64) (hi : idx < 4) :
    tvq n idx (inWord cd n j) = (transformE false (u j)).getD (4*n + idx) 0 := by
  have h := forward_split (u j) (fun k => tvq (k/4) (k%4) (inWord cd (k/4) j)) ?_ (4*n+idx) (by omega)
  · simp only [show (4*n+idx)/4 = n by omega, show (4*n+idx)%4 = idx by omega] at h
    exact h
  · constructor
    intro m hm
    refine ⟨fun l => ((sigma m * lane (inWord cd m j) l : Nat) : Int), fun r hr => hf.scaled j m r hj hm hr, ?_⟩
    have o (idx : Nat) (hi : idx < 4) := out_spec m idx (inWord cd m j) hm hi (Row.cdword_lt _ _)
      (fun l hl => hf.bounded j m l hj hm hl)
    simp only [show 4*m/4 = m by omega, show 4*m%4 = 0 by omega, show (4*m+1)/4 = m by omega,
      show (4*m+1)%4 = 1 by omega, show (4*m+2)/4 = m by omega, show (4*m+2)%4 = 2 by omega,
      show (4*m+3)/4 = m by omega, show (4*m+3)%4 = 3 by omega]
    exact ⟨o 0 (by decide), o 1 (by decide), o 2 (by decide), o 3 (by decide)⟩

/-- nb blocks satisfying BlockOK, read as calldata of exactly 2048·nb bytes. -/
theorem forwardOutN_of_blocks (nb : Nat) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (zs : Nat) (u : Nat → Poly)
    (h : ∀ j, j < nb → Fwd.BlockOK (u j) (readMem M0 (zs + 2048 * j) 2048)) :
    ForwardOutN nb (cdOfL (readMem M0 zs (2048 * nb))) u := by
  have key (j n : Nat) (hj : j < nb) (hn : n < 64) :
      inWord (cdOfL (readMem M0 zs (2048 * nb))) n j =
        wordN 32 (fun x => (readMem M0 (zs + 2048 * j) 2048).getD x 0) (32 * n) := by
    unfold inWord inOff
    rw [cdword_eq]
    apply wordN_shift
    intro i hi
    simp only [cdOfL, u8]
    have : 2048 * j + 32 * n + i < 2048 * nb := by
      have : j + 1 ≤ nb := hj
      have : 2048 * (j + 1) ≤ 2048 * nb := Nat.mul_le_mul_left _ this
      omega
    rw [Fwd.readMem_getD _ _ _ _ this, Fwd.readMem_getD _ _ _ _ (by omega), Nat.mod_eq_of_lt (hM0 _)]
    congr 1; omega
  refine ⟨?_, ?_, ?_⟩
  · intro j n l hj hn hl
    rw [key j n hj hn]
    exact ((h j hj).2 n hn l hl).1
  · intro j n l hj hn hl
    rw [key j n hj hn]
    exact ((h j hj).2 n hn l hl).2
  · have z : cdword (cdOfL (readMem M0 zs (2048 * nb))) (inOff 0 nb) = 0 := by
      rw [cdword_eq]
      have e : ∀ k, wordN k (fun a => (cdOfL (readMem M0 zs (2048 * nb)) a).toNat) (inOff 0 nb) =
          wordN k (fun _ => 0) 0 := by
        intro k
        apply wordN_shift
        intro i _
        simp only [cdOfL, inOff]
        rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [Fwd.readMem_len]; omega)]
        rfl
      rw [e]
      clear e
      generalize 32 = k
      induction k with
      | zero => rfl
      | succ k ih => rw [wordN_add k 1, ih]; rfl
    rw [z]; decide

end MLDSA.KS.L5
