/- SPDX-License-Identifier: MIT
   L16f: **the w1 row that s_inv writes is the row of the Noble model** (`nobleRow .l44`).

   L16e `row_w1_emit` gives the 192 bytes of s_inv as `emitLE 192 (packN 6 (UseHint of rowW))`, where `rowW` is
   nist-lean's NTT⁻¹ (L16a `nttInvOf`) of the NTT-domain row Σ_j NTT(−f_j) ∘ Â_ij (L16a `nttOf`). Here:
   * `keyHat key`: Â of the S layout from a `Key` (columns 0..3 the matrix, column 4 = −t̂ mod q), which is
     L16c's `keyNtt` for L5j's ACVP key (`keyNtt_eq`);
   * `rowW_noble`: rowW = `invScaled (transformN true (dotNoble …))`, Noble's inverse network on the eager dot
     products, when −f_s (s < 4) is Noble's response polynomial s before its NTT and −f_4 is the challenge c;
   * `row_nobleRow`: the 192 bytes are `nobleRow .l44 key (responseN .l44 x) (transformN false c) hr i`. -/
import L16e.Row
import L5j.Key
import L16c.SlabKey
set_option autoImplicit false

namespace L16f
open MLDSA

/-- Â of the S layout from a key: columns 0..3 the NTT-domain matrix, column 4 the residue of −t̂. -/
def keyHat (key : Key) (i j x : Nat) : Nat :=
  if j < 4 then ((key.a.getD i #[]).getD j #[]).getD x 0
  else (L16a.q - (key.t.getD i #[]).getD x 0 % L16a.q) % L16a.q

theorem keyNtt_eq : L16c.keyNtt = keyHat L5j.K.keyLit := rfl

/-- Noble's response polynomial s before its NTT (the function under `transformN false` in `responseN .l44`). -/
def zPoly (x s k : Nat) : Nat := (zNoble .l44 (fieldN 18 x (256 * s + k)) % (q : Int)).toNat

theorem zPoly_lt (x s k : Nat) : zPoly x s k < q := by
  unfold zPoly
  have h0 := Int.emod_nonneg (zNoble .l44 (fieldN 18 x (256 * s + k))) (show (q : Int) ≠ 0 by decide)
  have h1 := Int.emod_lt_of_pos (zNoble .l44 (fieldN 18 x (256 * s + k))) (show (0 : Int) < q by decide)
  omega

theorem negPoly_lt (f : Nat → Nat) (k : Nat) : L16a.negPoly f k < q :=
  Nat.mod_lt _ (by decide)

/-! ### Transforms -/

theorem nttOf_congr (p p' : Nat → Nat) (h : ∀ j, j < 256 → p j = p' j) : L16a.nttOf p = L16a.nttOf p' := by
  funext i
  unfold L16a.nttOf
  have e : (FIPS204.poly fun j => (p j : Int)) = FIPS204.poly fun j => (p' j : Int) := by
    unfold FIPS204.poly
    congr 1
    funext j
    show (p j : Int) = (p' j : Int)
    rw [h j.1 j.2]
  rw [e]

theorem tN_mod (v : Nat → Nat) : transformN false v = transformN false (fun y => v y % q) := by
  have h1 : nttNoble (schedule false) v = nttNoble (schedule false) (fun y => v y % q) :=
    (MLDSA.ntt_eq _ v).symm.trans (ntt_residue_eq _ _ _ (fun i => (Nat.mod_mod _ _).symm))
  unfold nttNoble at h1
  unfold transformN
  dsimp only
  rw [h1]

theorem coeff_eq (A : Array Int) (j : Nat) : FIPS204.coeff A j = A.getD j 0 := rfl

theorem toNat_of (T : Nat) (X : Int) (b0 : 0 ≤ X) (b1 : X < 8380417) (e1 : (T : Int) = X % ((q : Nat) : Int)) :
    T = X.toNat := by
  unfold q at e1
  omega

/-- A coefficient of Noble's forward transform is L16a's `nttOf` of the residues. -/
theorem tN_get (v : Nat → Nat) (j : Nat) (hj : j < 256) :
    (transformN false v).getD j 0 = L16a.nttOf (fun y => v y % q) j := by
  rw [tN_mod v]
  have e1 := FIPS204.transformN_get false (fun y => v y % q) j hj
  have e3 := FIPS204.ntt_eq (FIPS204.poly fun y => ((v y % q : Nat) : Int)) (fun y => v y % q)
    (fun y hy => by
      rw [FIPS204.coeff_poly_lt _ _ hy]
      have : v y % q < q := Nat.mod_lt _ (by decide)
      unfold q at *
      omega)
  obtain ⟨-, hb⟩ := L16a.ntt_ninv (FIPS204.poly fun y => ((v y % q : Nat) : Int))
  have ⟨b0, b1⟩ := hb j hj
  rw [e3] at b0 b1
  unfold L16a.nttOf
  show _ = ((FIPS204.NTT (FIPS204.poly fun y => ((v y % q : Nat) : Int))).getD j 0).toNat
  rw [e3]
  rw [coeff_eq] at e1
  clear e3
  generalize nttNobleArray (schedule false) (fun y => v y % q) = A at e1 b0 b1 ⊢
  generalize transformN false (fun y => v y % q) = B at e1 ⊢
  exact toNat_of _ _ b0 b1 e1

theorem arith_inv (B : Array Nat) (k : Nat) (X : Int) (e1 : ((B.getD k 0 : Nat) : Int) = X % ((q : Nat) : Int)) :
    ((8347681 * X) % ((q : Nat) : Int)).toNat = invScaled B k := by
  unfold invScaled
  generalize B.getD k 0 = T at *
  unfold q at *
  omega

theorem fin_inv (A : Array Int) (B : Array Nat) (k : Nat) (hk : k < 256)
    (e1 : ((B.getD k 0 : Nat) : Int) = FIPS204.coeff A k % ((q : Nat) : Int)) :
    ((FIPS204.poly fun j => (8347681 * FIPS204.coeff A j) % ((q : Nat) : Int)).getD k 0).toNat = invScaled B k := by
  rw [← coeff_eq, FIPS204.coeff_poly_lt _ _ hk]
  rw [coeff_eq] at e1 ⊢
  exact arith_inv B k _ e1

/-- nist-lean's NTT⁻¹ (L16a `nttInvOf`) of canonical residues R is `invScaled` of Noble's inverse network on any
    D that agrees with R on 0 .. 255. -/
theorem inv_link (R D : Nat → Nat) (h : ∀ j, j < 256 → R j = D j) (k : Nat) (hk : k < 256) :
    L16a.nttInvOf R k = invScaled (transformN true D) k := by
  unfold L16a.nttInvOf
  rw [FIPS204.nttInv_eq (FIPS204.poly fun i => (R i : Int)) D
    (fun j hj => by rw [FIPS204.coeff_poly_lt _ _ hj, h j hj])]
  exact fin_inv _ _ k hk (FIPS204.transformN_get true D k hk)

/-! ### The dot products -/

theorem getD_range_toArray {α : Type} (f : Nat → α) (n i : Nat) (d : α) (h : i < n) :
    ((List.range n).map f).toArray.getD i d = f i := by
  rw [FIPS204.getD_toArray, FIPS204.getD_map_range _ _ _ _ h]

/-- Coefficient j of Noble's response s is L16a's `nttOf` of −f_s. -/
theorem resp_get (x : Nat) (f : Nat → Nat) (s j : Nat) (hs : s < 4) (hj : j < 256)
    (hz : ∀ k, k < 256 → L16a.negPoly f k = zPoly x s k) :
    ((responseN .l44 x).getD s #[]).getD j 0 = L16a.nttOf (L16a.negPoly f) j := by
  have e : (responseN .l44 x).getD s #[] = transformN false (zPoly x s) :=
    getD_range_toArray (fun s => transformN false (zPoly x s)) 4 s #[] hs
  rw [e, tN_get _ j hj]
  apply congrFun
  apply nttOf_congr
  intro k hk
  rw [hz k hk]
  exact Nat.mod_eq_of_lt (zPoly_lt x s k)

theorem chal_get (c : Poly) (f : Nat → Nat) (j : Nat) (hj : j < 256)
    (hc : ∀ k, k < 256 → L16a.negPoly f k = c k % q) :
    (transformN false c).getD j 0 = L16a.nttOf (L16a.negPoly f) j := by
  rw [tN_get _ j hj]
  apply congrFun
  apply nttOf_congr
  intro k hk
  rw [hc k hk]

theorem range4 : List.range 4 = [0, 1, 2, 3] := rfl

/-- The arithmetic of one coefficient: the S-layout sum with −t̂ as fifth column is Noble's eager dot product. -/
theorem dot_arith (a0 a1 a2 a3 z0 z1 z2 z3 ch t : Nat) :
    (z0 * a0 + z1 * a1 + z2 * a2 + z3 * a3 + ch * ((8380417 - t % 8380417) % 8380417)) % 8380417 =
      ((((((((0 + a0 * z0 % 8380417) % 8380417 + a1 * z1 % 8380417) % 8380417 + a2 * z2 % 8380417) % 8380417 +
        a3 * z3 % 8380417) % 8380417 : Nat) : Int) - ((ch * t % 8380417 : Nat) : Int)) % 8380417).toNat := by
  have hK : ((8380417 - t % 8380417) % 8380417 + t) % 8380417 = 0 := by omega
  have hd := Nat.div_add_mod ((8380417 - t % 8380417) % 8380417 + t) 8380417
  rw [hK, Nat.add_zero] at hd
  have hP : ch * ((8380417 - t % 8380417) % 8380417) + ch * t =
      8380417 * (ch * (((8380417 - t % 8380417) % 8380417 + t) / 8380417)) := by
    rw [← Nat.mul_add, ← hd, Nat.mul_left_comm]
    rw [hd]
  rw [Nat.mul_comm z0 a0, Nat.mul_comm z1 a1, Nat.mul_comm z2 a2, Nat.mul_comm z3 a3]
  generalize a0 * z0 = P0 at *
  generalize a1 * z1 = P1 at *
  generalize a2 * z2 = P2 at *
  generalize a3 * z3 = P3 at *
  generalize ch * ((8380417 - t % 8380417) % 8380417) = Pw at *
  generalize ch * t = Pt at *
  generalize ch * (((8380417 - t % 8380417) % 8380417 + t) / 8380417) = K at *
  omega

/-- Coefficient j of the NTT-domain row (L16e `rowNtt` with Â = keyHat) is Noble's `dotNoble`. -/
theorem rowNtt_dot (key : Key) (x : Nat) (c : Poly) (i : Nat) (f : Nat → Nat → Nat)
    (hz : ∀ s, s < 4 → ∀ k, k < 256 → L16a.negPoly (f s) k = zPoly x s k)
    (hc : ∀ k, k < 256 → L16a.negPoly (f 4) k = c k % q) (j : Nat) (hj : j < 256) :
    L16e.rowNtt f (keyHat key) i j =
      dotNoble (matrixInput .l44 key (responseN .l44 x) i j) ((transformN false c).getD j 0)
        ((key.t.getD i #[]).getD j 0) := by
  unfold L16e.rowNtt matrixInput
  rw [dotNoble_def, chal_get c (f 4) j hj hc]
  rw [show Level.l44.l = 4 from rfl, range4]
  simp only [List.map_cons, List.map_nil, List.foldl_cons, List.foldl_nil]
  rw [resp_get x (f 0) 0 j (by decide) hj (hz 0 (by decide)), resp_get x (f 1) 1 j (by decide) hj (hz 1 (by decide)),
    resp_get x (f 2) 2 j (by decide) hj (hz 2 (by decide)), resp_get x (f 3) 3 j (by decide) hj (hz 3 (by decide))]
  simp only [L16a.sumN, keyHat]
  simp only [show (0 : Nat) < 4 from by decide, show (1 : Nat) < 4 from by decide, show (2 : Nat) < 4 from by decide,
    show (3 : Nat) < 4 from by decide, show ¬ (4 : Nat) < 4 from by decide, if_true, if_false, Nat.zero_add]
  generalize L16a.nttOf (L16a.negPoly (f 0)) j = z0
  generalize L16a.nttOf (L16a.negPoly (f 1)) j = z1
  generalize L16a.nttOf (L16a.negPoly (f 2)) j = z2
  generalize L16a.nttOf (L16a.negPoly (f 3)) j = z3
  generalize L16a.nttOf (L16a.negPoly (f 4)) j = ch
  generalize ((key.a.getD i #[]).getD 0 #[]).getD j 0 = a0
  generalize ((key.a.getD i #[]).getD 1 #[]).getD j 0 = a1
  generalize ((key.a.getD i #[]).getD 2 #[]).getD j 0 = a2
  generalize ((key.a.getD i #[]).getD 3 #[]).getD j 0 = a3
  generalize (key.t.getD i #[]).getD j 0 = t
  have e := dot_arith a0 a1 a2 a3 z0 z1 z2 z3 ch t
  rw [Nat.zero_add] at e
  unfold L16a.q q
  exact e

/-- **L16e's row is Noble's inverse network on the dot products** (coefficient k < 256). -/
theorem rowW_noble (key : Key) (x : Nat) (c : Poly) (i : Nat) (f : Nat → Nat → Nat)
    (hz : ∀ s, s < 4 → ∀ k, k < 256 → L16a.negPoly (f s) k = zPoly x s k)
    (hc : ∀ k, k < 256 → L16a.negPoly (f 4) k = c k % q) (k : Nat) (hk : k < 256) :
    L16e.rowW f (keyHat key) i k =
      invScaled (transformN true fun k => dotNoble (matrixInput .l44 key (responseN .l44 x) i k)
        ((transformN false c).getD k 0) ((key.t.getD i #[]).getD k 0)) k := by
  unfold L16e.rowW
  exact inv_link (L16e.rowNtt f (keyHat key) i) (fun k => dotNoble (matrixInput .l44 key (responseN .l44 x) i k)
    ((transformN false c).getD k 0) ((key.t.getD i #[]).getD k 0)) (fun j hj => rowNtt_dot key x c i f hz hc j hj) k hk

/-! ### The row bytes -/

/-- **The 192 bytes that s_inv leaves at 0 are `nobleRow .l44`** (the w1 encoding of row i of the Noble model),
    when the 64 junction words at ZS are the key contract's words (Â = `keyHat key`) on the forward kernel's
    outputs for f_0 .. f_4, −f_s (s < 4) is Noble's response polynomial s before its NTT, −f_4 is the challenge
    c, and bit k of the hint word M is hint bit k of row i. -/
theorem row_nobleRow (key : Key) (x : Nat) (c : Poly) (hr : Rows) (i : Nat) (f : Nat → Nat → Nat)
    (hf : ∀ j y, y < 256 → f j y ≤ L16a.A_IN)
    (hz : ∀ s, s < 4 → ∀ k, k < 256 → L16a.negPoly (f s) k = zPoly x s k)
    (hc : ∀ k, k < 256 → L16a.negPoly (f 4) k = c k % q)
    (m : Nat → Nat)
    (hD : ∀ idx, idx < 64 → L16c.Dw m idx = L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (f j)) n)
      (fun n i j => L16a.slabConst (L16a.fromNtt (keyHat key i j) n) n) i idx)
    (M : Nat) (hM : M < 2 ^ 256) (hbits : ∀ k, k < 256 → M.testBit k = (hr[i]?.getD fun _ => false) k) :
    (List.range 192).map (fun d => UInt8.ofNat (MLDSA.KS.Evm.mstoreAll m
        (L16c.lastSto (fun v => L16c.extWord (L16c.S16a.invN (L16c.Dw m) v) (L16c.slotOf v)) M) d)) =
      nobleRow .l44 key (responseN .l44 x) (transformN false c) hr i := by
  rw [L16e.row_w1_emit f hf (keyHat key) i m hD M hM]
  have hl : (List.range 256).map (fun k => hintNoble .l44 (L16e.rowW f (keyHat key) i k) (M.testBit k)) =
      (List.range 256).map (fun k => hintNoble .l44 (invScaled (transformN true fun k =>
        dotNoble (matrixInput .l44 key (responseN .l44 x) i k) ((transformN false c).getD k 0)
          ((key.t.getD i #[]).getD k 0)) k) ((hr[i]?.getD fun _ => false) k)) := by
    apply List.map_congr_left
    intro k hk
    have hk' := List.mem_range.mp hk
    rw [rowW_noble key x c i f hz hc k hk', hbits k hk']
  rw [hl]
  rfl

/-- The w1 bytes that the Noble model hashes (`wN .l44`) are the four rows `nobleRow .l44` in order. -/
theorem wN_rows (key : Key) (x : Nat) (hr : Rows) (c : Poly) :
    wN .l44 key x hr c = (List.range 4).flatMap (nobleRow .l44 key (responseN .l44 x) (transformN false c) hr) := rfl

/-! ### The inputs of the forward kernel -/

/-- A lifted response field (L16b `liftF`: q − γ1 + F, F < 2^18) gives Noble's response coefficient. -/
theorem negPoly_lift (f : Nat → Nat) (x s : Nat)
    (h : ∀ k, k < 256 → f k = 8249345 + fieldN 18 x (256 * s + k)) :
    ∀ k, k < 256 → L16a.negPoly f k = zPoly x s k := by
  intro k hk
  unfold L16a.negPoly zPoly
  have hF : fieldN 18 x (256 * s + k) < 2 * Level.gamma1 .l44 := by
    unfold fieldN; exact Nat.mod_lt _ (by decide)
  rw [h k hk, z_decode .l44 _ hF, show Level.gamma1 .l44 = 131072 from rfl]
  rw [show Level.gamma1 .l44 = 131072 from rfl] at hF
  generalize fieldN 18 x (256 * s + k) = F at *
  unfold L16a.q q at *
  omega

/-- The challenge slot: an input f with f + c ≡ 0 (q) gives c (kernel.py SIGNS: q − 1 for c = 1, 1 for c = −1). -/
theorem negPoly_chal (f c : Nat → Nat) (h : ∀ k, k < 256 → (f k + c k) % q = 0) :
    ∀ k, k < 256 → L16a.negPoly f k = c k % q := by
  intro k hk
  have := h k hk
  unfold L16a.negPoly
  generalize f k = a at *
  generalize c k = b at *
  unfold L16a.q q at *
  omega

end L16f
