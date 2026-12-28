/- SPDX-License-Identifier: MIT
   L16e: **the inverse kernel s_inv writes the w1 encoding of UseHint(h, w') for its row** (lot L16c's open item 1).

   `inv_w1`: the inverse kernel segment of DFS44G3 / DFS44G3C (L16c `inv_run`, from the JUMPDEST at 39897) leaves at
   bytes 0 .. 191 the packing (6 bits per coefficient, `packN 6`, the byte order of FIPS 204 w1Encode) of
   ((f_k xor h_k) + 1) mod 88 / 2, f_k the extracted half-step index of coefficient k and h_k bit k of the hint word.

   `row_w1`: when the 64 junction words at ZS are the key contract's words on the forward kernel's outputs (the
   L16a pipeline, `s_row`), this is Noble's UseHint (`hintNoble .l44`) of nist-lean's NTT⁻¹ of the NTT-domain row
   Σ_j NTT(−f_j) ∘ Â_ij, coefficient by coefficient: the bytes of `nobleRow`'s shape
   (`emitLE 192 (packN 6 (map UseHint …))`, see `row_w1_emit`). -/
import L16e.Last
import L16e.Hint
import L16a.Row
set_option autoImplicit false

namespace L16e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Deep L16c

/-- The two copies of L16a's specification (L16c.S16a is L16a/Spec.lean verbatim) agree. -/
theorem invN_same (D : Nat → Nat) (v : Nat) : S16a.invN D v = L16a.invN D v := rfl
theorem extractLane_same (N t : Nat) : S16a.extractLane N t = L16a.extractLane N t := rfl
theorem halfStep_same (r : Nat) : S16a.halfStep r = L16a.halfStep r := rfl

/-- **The inverse kernel segment with its last stage**: the stack as in L16c `inv_run`, and bytes 0 .. 191 of the
    memory are the packing of the corrected fields. -/
theorem inv_w1 (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (M ret : Nat) (acc : Nat → Nat)
    (R : List Nat) (hM : M < 2 ^ 256) :
    runP cd (invProg.map (TI.inst C)) (.running ⟨M :: ret :: (resV acc).reverse ++ R, m⟩) =
      .running ⟨ret :: (resV acc).reverse ++ R,
        mstoreAll m (lastSto (fun v => extWord (S16a.invN (Dw m) v) (slotOf v)) M)⟩ ∧
    ∀ d, d < 192 → mstoreAll m (lastSto (fun v => extWord (S16a.invN (Dw m) v) (slotOf v)) M) d =
      packN 6 ((List.range 256).map fun k =>
        ((S16a.extractLane (S16a.invN (Dw m) (k % 64)) (k / 64) ^^^ (M.testBit k).toNat) + 1) % 88 / 2) /
        2 ^ (8 * d) % 256 :=
  ⟨inv_run cd C m M ret acc R, fun d hd => last_bytes (fun v => S16a.invN (Dw m) v) M hM m d hd⟩

/-- The memory outside [0, 218) is not changed by the last stage. -/
theorem lastSto_frame (Ef : Nat → Nat) (M : Nat) (m : Nat → Nat) (a : Nat) (ha : 218 ≤ a) :
    mstoreAll m (lastSto Ef M) a = m a := by
  rw [lastSto_eq]
  apply mstoreAll_skip
  intro p hp
  simp only [List.mem_map, List.mem_range] at hp
  obtain ⟨n, hn, rfl⟩ := hp
  left; simp only; omega

/-- The NTT-domain row of the S layout (L16a `s_row`) and its inverse. -/
def rowNtt (f : Nat → Nat → Nat) (Ahat : Nat → Nat → Nat → Nat) (i : Nat) : Nat → Nat :=
  fun x => L16a.sumN 5 (fun j => L16a.nttOf (L16a.negPoly (f j)) x * Ahat i j x) % L16a.q

def rowW (f : Nat → Nat → Nat) (Ahat : Nat → Nat → Nat → Nat) (i k : Nat) : Nat :=
  L16a.nttInvOf (rowNtt f Ahat i) k

theorem rowW_lt (f : Nat → Nat → Nat) (Ahat : Nat → Nat → Nat → Nat) (i k : Nat) (hk : k < 256) :
    rowW f Ahat i k < q :=
  L16a.nttInvOf_lt _ (fun _ _ => Nat.mod_lt _ (by decide)) k hk

/-- **Row theorem**: if the 64 junction words at ZS are the key contract's words on the forward kernel's outputs
    for responses f_j (fields ≤ q + γ1) and the NTT-domain key Â, the 192 bytes at 0 after s_inv are the packing
    of Noble's UseHint (level 44) of the coefficients of nist-lean's NTT⁻¹ of the row, with hint bit k of M. -/
theorem row_w1 (f : Nat → Nat → Nat) (hf : ∀ j x, x < 256 → f j x ≤ L16a.A_IN) (Ahat : Nat → Nat → Nat → Nat)
    (i : Nat) (m : Nat → Nat)
    (hD : ∀ idx, idx < 64 → Dw m idx = L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (f j)) n)
      (fun n i j => L16a.slabConst (L16a.fromNtt (Ahat i j) n) n) i idx)
    (M : Nat) (hM : M < 2 ^ 256) (d : Nat) (hd : d < 192) :
    mstoreAll m (lastSto (fun v => extWord (S16a.invN (Dw m) v) (slotOf v)) M) d =
      packN 6 ((List.range 256).map fun k => hintNoble .l44 (rowW f Ahat i k) (M.testBit k)) / 2 ^ (8 * d) % 256 := by
  have hmap : (List.range 256).map (fun k => yv (fun v => S16a.invN (Dw m) v) M k / 2) =
      (List.range 256).map (fun k => hintNoble .l44 (rowW f Ahat i k) (M.testBit k)) := by
    apply List.map_congr_left
    intro k hk
    have hk' := List.mem_range.mp hk
    have hx : S16a.extractLane (S16a.invN (Dw m) (k % 64)) (k / 64) = S16a.halfStep (rowW f Ahat i k) := by
      rewrite [extractLane_same, invN_same, L16a.invN_congr _ _ hD,
        L16a.s_row f hf Ahat i (k % 64) (k / 64) (by omega) (by omega), halfStep_same,
        show k % 64 + 64 * (k / 64) = k by omega]
      exact rfl
    rewrite [hint44 _ (rowW_lt f Ahat i k hk')]
    show ((S16a.extractLane (S16a.invN (Dw m) (k % 64)) (k / 64) ^^^ (M.testBit k).toNat) + 1) % 88 / 2 = _
    rewrite [hx]
    exact rfl
  rewrite [last_bytes (fun v => S16a.invN (Dw m) v) M hM m d hd, hmap]
  exact rfl

/-- The same as a byte list: `emitLE 192 (packN 6 …)`, the shape of `nobleRow .l44` (FIPS 204 w1Encode of one row). -/
theorem row_w1_emit (f : Nat → Nat → Nat) (hf : ∀ j x, x < 256 → f j x ≤ L16a.A_IN) (Ahat : Nat → Nat → Nat → Nat)
    (i : Nat) (m : Nat → Nat)
    (hD : ∀ idx, idx < 64 → Dw m idx = L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (f j)) n)
      (fun n i j => L16a.slabConst (L16a.fromNtt (Ahat i j) n) n) i idx)
    (M : Nat) (hM : M < 2 ^ 256) :
    (List.range 192).map (fun d => UInt8.ofNat (mstoreAll m (lastSto (fun v => extWord (S16a.invN (Dw m) v)
      (slotOf v)) M) d)) =
      emitLE 192 (packN 6 ((List.range 256).map fun k => hintNoble .l44 (rowW f Ahat i k) (M.testBit k))) := by
  unfold emitLE
  apply List.map_congr_left
  intro d hd
  rewrite [row_w1 f hf Ahat i m hD M hM d (List.mem_range.mp hd), Nat.shiftRight_eq_div_pow]
  apply UInt8.toNat_inj.mp
  rewrite [u8, u8, Nat.mod_mod]
  exact rfl

end L16e
