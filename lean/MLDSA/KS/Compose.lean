/- SPDX-License-Identifier: MIT
   Terminal kernel followed by a key-specific row. The row input is now
   derived from the bytes returned by the terminal kernel instead of being
   assumed (`Row.Layout`). -/
import MLDSA.KS.TermSpec

namespace MLDSA.KS.Term
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Row

/-- Polynomials entering the forward kernel: the five decoded responses,
    then the challenge. -/
def inputs (x : Nat) (c : Poly) (j : Nat) : Poly :=
  if j < 5 then fun k => zLane .l65 (fieldE Level.l65.zBits x (256*j + k)) else c

/-- The host copies the terminal output into the row arena: Kronecker
    words to 7,208 and the split challenge to 15,400 (`mcopy` in DFX.sol). -/
def HostCopy (cd : Nat → UInt8) (out : List Nat) : Prop :=
  (∀ a, a < 8192 → (cd (7208 + a)).toNat = out.getD (3080 + a) 0) ∧
  (∀ b, b < 3080 → (cd (15400 + b)).toNat = out.getD b 0)

theorem termOut_get (tcd : Nat → UInt8) (x : Nat) (hx : x < 11272) :
    (termOut tcd).getD x 0 = termMem tcd (8 + x) := by
  simp [termOut, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hx]

set_option maxRecDepth 100000 in
theorem response_get (x : Nat) (c : Poly) (j : Nat) (hj : j < 5) :
    (responseE .l65 x).getD j #[] = transformE false (inputs x c j) := by
  simp only [responseE, inputs, hj, if_true, Array.getD_eq_getD_getElem?, List.getElem?_toArray,
    List.getElem?_map]
  rw [List.getElem?_range (by simpa [Level.l] using hj)]
  rfl

theorem zv_lt (n idx : Nat) (W : Nat → Nat) : zv q (root n idx) W < 256 ^ 32 := by
  rw [zv_kron]
  have t (c : Nat) := tvq_lt n idx (W c)
  have := t 0; have := t 1; have := t 2; have := t 3; have := t 4
  unfold kronZ q at *
  simp only []
  omega

theorem layout_of_terminal (x : Nat) (c : Poly) (tcd cd : Nat → UInt8)
    (hf : ForwardOut tcd (inputs x c)) (hh : HostCopy cd (termOut tcd)) :
    Layout cd (responseE .l65 x) (transformE false c) := by
  constructor
  · intro n r hn hr
    have e : zwords cd n r = wordN 32 (termMem tcd) (zAddr n r) := by
      unfold zwords
      rw [cdword_eq]
      apply wordN_shift
      intro i hi
      rw [show 7208 + 32*(4*n+r) + i = 7208 + (32*(4*n+r) + i) by omega, hh.1 _ (by omega),
        termOut_get _ _ (by omega)]
      unfold zAddr; congr 1; omega
    rw [e, zv_read tcd n r hn hr, Nat.mod_eq_of_lt (zv_lt _ _ _), zv_kron]
    unfold kronZ
    have col (k : Nat) (hk : k < 5) : tvq n r (inWord tcd n k) = respZ (responseE .l65 x) n r k := by
      unfold respZ
      rw [response_get x c k hk, term_transform tcd _ hf k n r (by omega) hn hr]
    simp only []
    rw [col 0 (by decide), col 1 (by decide), col 2 (by decide), col 3 (by decide), col 4 (by decide)]
  · intro n odd hn ho
    have hc (r : Nat) (hr : r < 4) : tvq n r (inWord tcd n 5) = chalC (transformE false c) n r := by
      unfold chalC
      rw [term_transform tcd _ hf 5 n r (by decide) hn hr]; rfl
    have e : cwords cd n odd = wordN 32 (termMem tcd) (48*n + 8 + 24*odd) := by
      unfold cwords
      rw [cdword_eq]
      apply wordN_shift
      intro i hi
      rw [show 15400 + 48*n + 24*odd + i = 15400 + (48*n + 24*odd + i) by omega, hh.2 _ (by omega),
        termOut_get _ _ (by omega)]
      congr 1; omega
    rw [e]
    have : odd = 0 ∨ odd = 1 := by omega
    rcases this with rfl | rfl
    · rw [show 48*n + 8 + 24*0 = 48*n+8 by omega, cw_read0 tcd n hn, hc 0 (by decide), hc 2 (by decide)]; rfl
    · rw [show 48*n + 8 + 24*1 = 48*n+32 by omega, cw_read1 tcd n hn, hc 1 (by decide), hc 3 (by decide)]; rfl

/-- The terminal kernel followed by a key-specific row. Given the forward
    kernel interface and the host copy, the deployed row returns the
    two inverse layers of the matrix row for the decoded responses and
    the transformed challenge. -/
theorem row_after_terminal (key : Key) (x : Nat) (c : Poly) (i : Nat) (tcd cd : Nat → UInt8)
    (rest : List UInt8) (hf : ForwardOut tcd (inputs x c)) (out : List Nat)
    (ht : exec termImage tcd = .returned out) (hh : HostCopy cd out) :
    exec (rowImage (rowA key i) (rowT key i) ++ rest) cd =
      .returned ((List.range 2072).map (outByte (quartetOut key (responseE .l65 x) (transformE false c) i))) := by
  have e : termOut tcd = out := Result.returned.inj ((term_exec tcd).symm.trans ht)
  rw [← e] at hh
  have hl := layout_of_terminal x c tcd cd hf hh
  exact row_exec_layout key _ _ i cd rest (response_canonical x) (transform_canonical false c) hl

end MLDSA.KS.Term
