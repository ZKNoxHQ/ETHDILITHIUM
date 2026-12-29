/- SPDX-License-Identifier: MIT
   L22c: the second loop of `dilithiumCore2DotPacked` (pc 4069): for i < 4, the length checks of the key
   polynomials of row i and of t1[i], `_matvecRowDotMem` (KS2 `matvec`), `nttInvPhaseTailTb` (KS2 `invTail`) and
   `writePhaseHint44` (`WpRun`): row i of w1 (`nobleRow .l44`) at wP + 32 + 192 i. -/
import L22c.JLoop
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f L19f.EthMLDSA L20f L21c

/-- Pointers of the decoded key: row i of Â, its polynomial j, t1[i]. -/
def rowP (m : Nat → Nat) (pk i : Nat) : Nat := wordAt m (wordAt m pk + 32 + 32 * i)
def polyP (m : Nat → Nat) (pk i j : Nat) : Nat := wordAt m (rowP m pk i + 32 + 32 * j)
def t1P (m : Nat → Nat) (pk i : Nat) : Nat := wordAt m (wordAt m (pk + 64) + 32 + 32 * i)

theorem rowBytes_eq (key : Key) (z : Vec) (cHat : Array Nat) (h : Rows) (i hmw : Nat)
    (hb : ∀ k, k < 256 → hmw.testBit k = (h[i]?.getD fun _ => false) k) :
    rowBytes (fun k => invScaled (transformN true (fun k => dotNoble (matrixInput .l44 key z i k) (cHat.getD k 0)
      ((key.t.getD i #[]).getD k 0))) k) (fun k => hmw.testBit k) = (nobleRow .l44 key z cHat h i).map UInt8.toNat := by
  have hl : ∀ r : Nat → Nat, (List.range 256).map (fun k => hintNoble .l44 (r k) (hmw.testBit k)) =
      (List.range 256).map (fun k => hintNoble .l44 (r k) ((h[i]?.getD fun _ => false) k)) := fun r =>
    List.map_congr_left (fun k hk => by rw [hb k (List.mem_range.mp hk)])
  unfold rowBytes nobleRow
  dsimp only
  rw [hl]
  rfl

/-- The stack of the second loop head. -/
def iStack (n F pk zp hm wP : Nat) (S : List Nat) : List Nat :=
  n :: (F + tabSize) :: (F + 0xb20) :: pk :: zp :: hm :: 2887 :: wP :: S

/-- The facts at the second loop head that the loop uses (memory `mh` after `phaseHintBuffer`). -/
structure IIn (Tab : (Nat → Nat) → Nat → Prop) (Split : (Nat → Nat) → Nat → Array Nat → Prop)
    (mh : Nat → Nat) (F pk zp hm wP : Nat) (key : Key) (z : Vec) (cHat : Array Nat) (h : Rows) : Prop where
  tab : Tab mh F
  spz : ∀ j, j < 4 → Split mh (F + tabSize + 4096 * j) (z.getD j #[])
  spc : Split mh (F + tabSize + 0x4000) cHat
  zl : wordAt mh zp = 4
  zr : ∀ i, i < 4 → wordAt mh (zp + 32 + 32 * i) = zp + 2176 + 4096 * i ∧ wordAt mh (zp + 2176 + 4096 * i) = 64
  al : wordAt mh (wordAt mh pk) = 4
  rows : ∀ i, i < 4 → KeyRow mh (rowP mh pk i) key i
  tl : wordAt mh (wordAt mh (pk + 64)) = 4
  t1s : ∀ i, i < 4 → KeyPoly mh (t1P mh pk i) (key.t.getD i #[])
  kq : ∀ i j k, i < 4 → j < 4 → k < 256 → ((key.a.getD i #[]).getD j #[]).getD k 0 < q
  tq : ∀ i k, i < 4 → k < 256 → (key.t.getD i #[]).getD k 0 < q
  hb : ∀ i k, i < 4 → k < 256 → (wordAt mh (hm + 32 * i)).testBit k = (h[i]?.getD fun _ => false) k
  bpk : 96 ≤ pk ∧ pk + 96 ≤ zp
  ba : 96 ≤ wordAt mh pk ∧ wordAt mh pk + 160 ≤ zp
  br : ∀ i, i < 4 → 96 ≤ rowP mh pk i ∧ rowP mh pk i + 160 ≤ zp ∧
    ∀ j, j < 4 → 96 ≤ polyP mh pk i j ∧ polyP mh pk i j + 1056 ≤ zp
  bt : 96 ≤ wordAt mh (pk + 64) ∧ wordAt mh (pk + 64) + 160 ≤ zp
  bt1 : ∀ i, i < 4 → 96 ≤ t1P mh pk i ∧ t1P mh pk i + 1056 ≤ zp
  bhm : 96 ≤ hm ∧ hm + 128 ≤ zp
  bzp : zp + 0x6540 ≤ F
  bw : wP = F + tabSize + 0x5000
  bF : F + 0x20000 < 2 ^ 32

theorem iloop (E : Env3) (C : ECode E) (Tab : (Nat → Nat) → Nat → Prop) (Split : (Nat → Nat) → Nat → Array Nat → Prop)
    (Acc : (Nat → Nat) → Nat → Poly → Prop) (Ex : (Nat → Nat) → Nat → Nat → Nat → Prop) (K : KS2 E Tab Split Acc Ex)
    (W : WpRun E) (S : List Nat) (mh : Nat → Nat) (rds : Nat) (buf : List Nat) (F pk zp hm wP : Nat) (key : Key)
    (z : Vec) (cHat : Array Nat) (h : Rows) (I : IIn Tab Split mh F pk zp hm wP key z cHat h)
    (hEx : ∀ m' : Nat → Nat, (∀ y, 96 ≤ y → y < zp → m' y = mh y) → ∀ i, i < 4 →
      Ex m' (rowP mh pk i) (F + tabSize) (t1P mh pk i)) :
    ∀ n, n ≤ 4 → ∃ mem', Run E ⟨4069, iStack 0 F pk zp hm wP S, mh, rds⟩ buf ⟨4069, iStack n F pk zp hm wP S, mem', rds⟩ buf ∧
      (∀ y, 64 ≤ y → y < wP + 32 → (∀ i, i < n → y < zp + 2176 + 4096 * i + 32 ∨ zp + 2176 + 4096 * i + 2080 ≤ y) →
        mem' y = mh y) ∧
      (∀ i, i < n → readMem mem' (wP + 32 + 192 * i) 192 = (nobleRow .l44 key z cHat h i).map UInt8.toNat) := by
  intro n
  induction n with
  | zero =>
    intro _
    exact ⟨mh, L21d.run_refl E _ buf, fun y _ _ _ => rfl, fun i hi => absurd hi (by omega)⟩
  | succ n ih =>
    intro hn
    obtain ⟨m, r, hU, hO⟩ := ih (by omega)
    have bw := I.bw
    have bF := I.bF
    have bzp := I.bzp
    unfold tabSize at *
    -- facts at m (below zp they are mh's)
    have lo : ∀ p, 96 ≤ p → p + 32 ≤ zp → wordAt m p = wordAt mh p := fun p h1 h2 =>
      wordAt_agree mh m p (fun y y1 y2 => hU y (by omega) (by omega) (fun i hi => Or.inl (by omega)))
    have loF : ∀ y, 96 ≤ y → y < zp → m y = mh y := fun y y1 y2 => hU y (by omega) (by omega)
      (fun i hi => Or.inl (by omega))
    obtain ⟨bpk1, bpk2⟩ := I.bpk
    obtain ⟨ba1, ba2⟩ := I.ba
    obtain ⟨bt1, bt2⟩ := I.bt
    obtain ⟨bh1, bh2⟩ := I.bhm
    obtain ⟨br1, br2, br3⟩ := I.br n (by omega)
    obtain ⟨bq1, bq2⟩ := I.bt1 n (by omega)
    obtain ⟨zr1, zr2⟩ := I.zr n (by omega)
    have e1 : wordAt m pk = (wordAt mh pk) := lo pk (by omega) (by omega)
    have e2 : wadd (wadd (wshl 5 n) (wordAt mh pk)) 32 = (wordAt mh pk) + 32 + 32 * n := idx_addr n (wordAt mh pk) (by omega) (by omega)
    have e3 : wordAt m ((wordAt mh pk) + 32 + 32 * n) = (rowP mh pk n) := by rw [lo _ (by omega) (by omega)]; rfl
    have e4 : wordAt m (wordAt mh pk) = 4 := by rw [lo _ (by omega) (by omega)]; exact I.al
    have KR := I.rows n (by omega)
    have kR' : KeyRow m (rowP mh pk n) key n := keyRow_agree mh m (rowP mh pk n) key n (fun y y1 y2 => loF y (by omega) (by omega))
      (fun j hj y y1 y2 => by
        have := (br3 j hj); unfold polyP at this; exact loF y (by omega) (by omega)) KR
    have e5 : wordAt m (rowP mh pk n) = 4 := kR'.1
    have pl : ∀ j, j < 4 → wordAt m (wordAt m ((rowP mh pk n) + 32 + 32 * j)) = 32 := fun j hj => (kR'.2 j hj).1
    have p0 := pl 0 (by omega)
    have p1 := pl 1 (by omega)
    have p2 := pl 2 (by omega)
    have p3 := pl 3 (by omega)
    rw [show (rowP mh pk n) + 32 + 32 * 0 = (rowP mh pk n) + 32 by omega] at p0
    rw [show (rowP mh pk n) + 32 + 32 * 1 = (rowP mh pk n) + 64 by omega] at p1
    rw [show (rowP mh pk n) + 32 + 32 * 2 = (rowP mh pk n) + 96 by omega] at p2
    rw [show (rowP mh pk n) + 32 + 32 * 3 = (rowP mh pk n) + 128 by omega] at p3
    have w32 : wadd 32 (rowP mh pk n) = (rowP mh pk n) + 32 := by rw [L21d.wadd_s 32 (rowP mh pk n) (by omega)]; omega
    have w64 : wadd 64 (rowP mh pk n) = (rowP mh pk n) + 64 := by rw [L21d.wadd_s 64 (rowP mh pk n) (by omega)]; omega
    have w96 : wadd 96 (rowP mh pk n) = (rowP mh pk n) + 96 := by rw [L21d.wadd_s 96 (rowP mh pk n) (by omega)]; omega
    have w128 : wadd 128 (rowP mh pk n) = (rowP mh pk n) + 128 := by rw [L21d.wadd_s 128 (rowP mh pk n) (by omega)]; omega
    have f1 : wadd pk 64 = pk + 64 := L21d.wadd_s pk 64 (by omega)
    have f2 : wordAt m (pk + 64) = (wordAt mh (pk + 64)) := lo _ (by omega) (by omega)
    have f3 : wordAt m (wordAt mh (pk + 64)) = 4 := by rw [lo _ (by omega) (by omega)]; exact I.tl
    have f4 : wadd (wadd (wshl 5 n) (wordAt mh (pk + 64))) 32 = (wordAt mh (pk + 64)) + 32 + 32 * n := idx_addr n (wordAt mh (pk + 64)) (by omega) (by omega)
    have f5 : wordAt m ((wordAt mh (pk + 64)) + 32 + 32 * n) = (t1P mh pk n) := by rw [lo _ (by omega) (by omega)]; rfl
    have kT : KeyPoly m (t1P mh pk n) (key.t.getD n #[]) :=
      keyPoly_agree mh m (t1P mh pk n) _ (fun y y1 y2 => loF y (by omega) (by omega)) (I.t1s n (by omega))
    have f6 : wordAt m (t1P mh pk n) = 32 := kT.1
    have z1 : wordAt m zp = 4 := by
      rw [wordAt_agree mh m zp (fun y y1 y2 => hU y (by omega) (by omega) (fun i hi => Or.inl (by omega)))]; exact I.zl
    have z2 : wadd (wadd (wshl 5 n) zp) 32 = zp + 32 + 32 * n := idx_addr n zp (by omega) (by omega)
    have z3 : wordAt m (zp + 32 + 32 * n) = zp + 2176 + 4096 * n := by
      rw [wordAt_agree mh m _ (fun y y1 y2 => hU y (by omega) (by omega) (fun i hi => Or.inl (by omega)))]; exact zr1
    have z4 : wordAt m (zp + 2176 + 4096 * n) = 64 := by
      rw [wordAt_agree mh m _ (fun y y1 y2 => hU y (by omega) (by omega) (fun i hi => Or.inr (by omega)))]; exact zr2
    have t256 : wadd (F + 0xb20) 256 = F + 0xb20 + 256 := L21d.wadd_s (F + 0xb20) 256 (by omega)
    have g := gI E C n (F + 0x1220) (F + 0xb20) pk zp hm wP S m rds buf (L21d.lt_if _ _ (by omega))
      (by rw [z1]; exact ite_ite_lt _ _ (by omega))
      (by rw [e1, e4]; exact ite_ite_lt _ _ (by omega))
      (by rw [e1, e2, e3, e5]; decide)
      (by rw [e1, e2, e3, w32, p0]; decide)
      (by rw [e1, e2, e3, e5]; decide)
      (by unfold gI_v1; rw [e1, e2, e3, w64, p1]; decide)
      (by rw [e1, e2, e3, e5]; decide)
      (by unfold gI_v2; rw [e1, e2, e3, w96, p2]; decide)
      (by rw [e1, e2, e3, e5]; decide)
      (by rw [e1, e2, e3, w128, p3]; decide)
      (by rw [f1, f2, f3]; exact ite_ite_lt _ _ (by omega))
      (by rw [f1, f2, f4, f5, f6]; decide)
      (by rw [f1, f2, f3]; exact ite_ite_lt _ _ (by omega))
      (by rw [t256]; exact ite_lt_zero _ _ (by omega))
    rw [e1, e2, e3, f1, f2, f4, f5, z2, z3, t256] at g
    -- matvec
    have hTm : Tab m F := K.tab_local mh m F I.tab (fun y y1 y2 => by
      unfold tabSize at y2; exact hU y (by omega) (by omega) (fun i hi => Or.inr (by omega)))
    have hZm : ∀ j, j < 4 → Split m (F + 0x1220 + 4096 * j) (z.getD j #[]) := fun j hj =>
      K.split_local mh m _ _ (I.spz j hj) (fun y y1 y2 => hU y (by omega) (by omega) (fun i hi => Or.inr (by omega)))
    have hCm : Split m (F + 0x1220 + 0x4000) cHat :=
      K.split_local mh m _ _ I.spc (fun y y1 y2 => hU y (by omega) (by omega) (fun i hi => Or.inr (by omega)))
    have hD3 : ∀ j, j < 4 → L21c.Disj (zp + 2176 + 4096 * n) 2080 (wordAt m ((rowP mh pk n) + 32 + 32 * j)) 1056 := by
      intro j hj
      have := br3 j hj
      unfold polyP at this
      rw [lo _ (by omega) (by omega)]
      unfold L21c.Disj; omega
    obtain ⟨m2, r2, hAcc, hF2⟩ := K.matvec
      ((zp + 2176 + 4096 * n) :: wP :: n :: 4241 :: n :: 1 :: (F + 0x1220) :: (F + 0xb20) :: pk :: zp :: hm :: 2887 :: wP :: S) m rds buf F (rowP mh pk n)
      (F + 0x1220) (t1P mh pk n) (zp + 2176 + 4096 * n) key n z cHat hTm hZm hCm kR' kT (fun j k hj hk => I.kq n j k (by omega) hj hk)
      (fun k hk => I.tq n k (by omega) hk) z4 (by omega) (by omega) (by omega) (by unfold tabSize; omega)
      (by unfold L21c.Disj; omega) (by unfold L21c.Disj tabSize; omega) hD3 (by unfold L21c.Disj; omega)
      (by unfold L21c.Disj; omega) (hEx m loF n (by omega))
    -- invTail
    have hTm2 : Tab m2 F := K.tab_local m m2 F hTm (fun y y1 y2 => by
      unfold tabSize at y2; exact frame1 hF2 y (by omega) (by omega))
    have z4' : wordAt m2 (zp + 2176 + 4096 * n) = 64 := by
      rw [wordAt_agree m m2 (zp + 2176 + 4096 * n) (fun y y1 y2 => frame1 hF2 y (by omega) (by omega))]; exact z4
    have g2 := gI2 E C (zp + 2176 + 4096 * n) wP n n (F + 0x1220) (F + 0xb20) pk zp hm wP S m2 rds buf
    obtain ⟨m3, r3, hPh, hF3⟩ := K.invTail
      ((zp + 2176 + 4096 * n) :: wP :: n :: 4241 :: n :: 1 :: (F + 0x1220) :: (F + 0xb20) :: pk :: zp :: hm :: 2887 :: wP :: S) m2 rds buf F
      (zp + 2176 + 4096 * n) _ hTm2 hAcc z4' (by omega) (by omega) (by unfold tabSize; omega) (by unfold L21c.Disj tabSize; omega)
    -- writePhaseHint44
    have g3 := gI3 E C (zp + 2176 + 4096 * n) wP n n (F + 0x1220) (F + 0xb20) pk zp hm wP S m3 rds buf (ite_ite_lt _ _ (by omega))
    have eh : wadd (wshl 5 n) hm = hm + 32 * n := idx_addr' n hm (by omega) (by omega)
    rw [eh] at g3
    have z4'' : wordAt m3 (zp + 2176 + 4096 * n) = 64 := by
      rw [wordAt_agree m2 m3 (zp + 2176 + 4096 * n) (fun y y1 y2 => frame1 hF3 y (by omega) (by omega))]; exact z4'
    obtain ⟨m4, r4, hRow, hF4⟩ := W (n :: 1 :: (F + 0x1220) :: (F + 0xb20) :: pk :: zp :: hm :: 2887 :: wP :: S) m3 rds
      buf (wordAt m3 (hm + 32 * n)) (zp + 2176 + 4096 * n) wP n _ z4'' (fun k hk => ⟨Nat.mod_lt _ (by decide), hPh k hk⟩) (by omega)
      (by omega) (by omega) (by omega) (by unfold L21c.Disj; omega)
    have g4 := gI4 E C n (F + 0x1220) (F + 0xb20) pk zp hm wP S m4 rds buf
    rw [L21d.wadd_s n 1 (by omega)] at g4
    -- the hint word is mh's
    have ehm : wordAt m3 (hm + 32 * n) = wordAt mh (hm + 32 * n) := by
      rw [wordAt_agree m2 m3 _ (fun y y1 y2 => frame1 hF3 y (by omega) (by omega)),
        wordAt_agree m m2 _ (fun y y1 y2 => frame1 hF2 y (by omega) (by omega)), lo _ (by omega) (by omega)]
    refine ⟨m4, run_trans r (run_trans g (run_trans r2 (run_trans g2 (run_trans r3 (run_trans g3
      (run_trans r4 g4)))))), ?_, ?_⟩
    · intro y y1 y2 yr
      have yn := yr n (by omega)
      rw [frame1 hF4 y (by omega) (by omega), frame1 hF3 y (by omega) yn, frame1 hF2 y (by omega) yn]
      exact hU y y1 y2 (fun i hi => yr i (by omega))
    · intro i hi
      by_cases hin : i < n
      · rw [readMem_agree m3 m4 _ _ (fun y y1 y2 => frame1 hF4 y (by omega) (by omega)),
          readMem_agree m2 m3 _ _ (fun y y1 y2 => frame1 hF3 y (by omega) (by omega)),
          readMem_agree m m2 _ _ (fun y y1 y2 => frame1 hF2 y (by omega) (by omega))]
        exact hO i hin
      · have : i = n := by omega
        subst this
        rw [hRow, ehm]
        exact rowBytes_eq key z cHat h i _ (fun k hk => I.hb i k (by omega) hk)

end L22c
