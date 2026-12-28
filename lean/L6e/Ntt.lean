/- SPDX-License-Identifier: MIT
   L6e: one turn of the loop over the polynomials of t1 in mode 1 (nttFwWire inlined) on the deployed
   bytecode of the wire front end.

   `nttTurn`: from pc 6947 (the body of the loop, after its JUMPDEST at 6946) with the stack
   0x140, d, i, w3, w4, cp, 0xb60, w7..w15 (then any words) and the table _TW_WIRE at 0x160, the code
   runs to the loop head 6932 with d + 1056, i + 1 and cp + 320 in place of d, i and cp. It writes 32
   at d and, at d + 32 + 32 m (m < 32), the eight coefficients 8 m .. 8 m + 7 of Noble's forward NTT
   (`transformE false`) of the polynomial whose coefficient k is 2^13 times the 10-bit field k mod 4 of
   the five bytes at cp + 5 (k / 4) of calldata (the FIPS 204 encoding of t1), as 32-bit slots, low
   slot first. Memory outside [0, 64), [0x1260, 0x1a60) and [d, d + 1056) is unchanged. -/
import L6e.NttCheck

set_option autoImplicit false

namespace L6e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Inv MLDSA.KS.Wire
  MLDSA.KS.Fwd

/-- Coefficient k of 2^13 · t1, read from the calldata at cp (FIPS 204 `SimpleBitPack` with 10 bits). -/
def t1v (cd : Nat → UInt8) (cp : Nat) (k : Nat) : Nat :=
  8192 * fld (cdword cd (cp + 5 * (k / 4)) / 2^216) (k % 4)

/-! ## The last two stages -/

def fyr (r n : Nat) (V : Nat → Int) : Int :=
  match r with
  | 0 => fy0 n V
  | 1 => fy1 n V
  | 2 => fy2 n V
  | _ => fy3 n V

/-- Coefficient k of the forward transform, from the state after six stages. -/
theorem fwd_res (v : Nat → Nat) (k : Nat) (hk : k < 256) :
    (transformE false v).getD k 0 = KS.res (fyr (k % 4) (k / 4) (fun l => (s6 v).getD (4 * (k / 4) + l) 0)) := by
  let V : Nat → Nat → Int := fun n l => (s6 v).getD (4 * n + l) 0
  let o : Nat → Nat := fun k' => KS.res (fyr (k' % 4) (k' / 4) (V (k' / 4)))
  have h : FwdSpec v o := by
    refine ⟨fun n _ => ⟨V n, fun r _ => rfl, ?_, ?_, ?_, ?_⟩⟩
    · show KS.res (fyr ((4 * n) % 4) ((4 * n) / 4) (V ((4 * n) / 4))) = _
      rw [show (4 * n) % 4 = 0 by omega, show (4 * n) / 4 = n by omega]; rfl
    · show KS.res (fyr ((4 * n + 1) % 4) ((4 * n + 1) / 4) (V ((4 * n + 1) / 4))) = _
      rw [show (4 * n + 1) % 4 = 1 by omega, show (4 * n + 1) / 4 = n by omega]; rfl
    · show KS.res (fyr ((4 * n + 2) % 4) ((4 * n + 2) / 4) (V ((4 * n + 2) / 4))) = _
      rw [show (4 * n + 2) % 4 = 2 by omega, show (4 * n + 2) / 4 = n by omega]; rfl
    · show KS.res (fyr ((4 * n + 3) % 4) ((4 * n + 3) / 4) (V ((4 * n + 3) / 4))) = _
      rw [show (4 * n + 3) % 4 = 3 by omega, show (4 * n + 3) / 4 = n by omega]; rfl
  exact (forward_split v o h k hk).symm

theorem fy_tco (r n : Nat) (hr : r < 4) (V : Nat → Int) :
    fyr r n V = tco r 0 n * V 0 + tco r 1 n * V 1 + tco r 2 n * V 2 + tco r 3 n * V 3 := by
  match r, hr with
  | 0, _ =>
    simp only [fyr, fy0, f0, f1, tco]
    generalize ((w6 n : Nat) : Int) = c6
    generalize ((wa n : Nat) : Int) = ca
    simp only [Int.add_mul, Int.mul_add, Int.sub_mul, Int.mul_sub, Int.neg_mul, Int.mul_neg, Int.one_mul, Int.mul_comm, Int.mul_assoc, Int.mul_left_comm]
    omega
  | 1, _ =>
    simp only [fyr, fy1, f0, f1, tco]
    generalize ((w6 n : Nat) : Int) = c6
    generalize ((wa n : Nat) : Int) = ca
    simp only [Int.add_mul, Int.mul_add, Int.sub_mul, Int.mul_sub, Int.neg_mul, Int.mul_neg, Int.one_mul, Int.mul_comm, Int.mul_assoc, Int.mul_left_comm]
    omega
  | 2, _ =>
    simp only [fyr, fy2, f2, f3, tco]
    generalize ((w6 n : Nat) : Int) = c6
    generalize ((wb n : Nat) : Int) = cb
    simp only [Int.add_mul, Int.mul_add, Int.sub_mul, Int.mul_sub, Int.neg_mul, Int.mul_neg, Int.one_mul, Int.mul_comm, Int.mul_assoc, Int.mul_left_comm]
    omega
  | 3, _ =>
    simp only [fyr, fy3, f2, f3, tco]
    generalize ((w6 n : Nat) : Int) = c6
    generalize ((wb n : Nat) : Int) = cb
    simp only [Int.add_mul, Int.mul_add, Int.sub_mul, Int.mul_sub, Int.neg_mul, Int.mul_neg, Int.one_mul, Int.mul_comm, Int.mul_assoc, Int.mul_left_comm]
    omega

/-! ## The arithmetic of a slot -/

theorem lane_arith (e t σ A M2 P S : Int) (he : (e - t * σ) % 8380417 = 0)
    (hA : (A - M2) % 8380417 = P % 8380417) (hP : σ * P % 8380417 = S % 8380417) :
    (e * (A - M2)) % 8380417 = (t * S) % 8380417 := by
  have he' : e % 8380417 = (t * σ) % 8380417 := Int.emod_eq_emod_iff_emod_sub_eq_zero.mpr he
  have h1 : (e * (A - M2)) % 8380417 = ((t * σ) * (A - M2)) % 8380417 := by
    rw [Int.mul_comm e, Int.mul_comm (t * σ)]
    exact emod_mul_cong _ _ _ _ he'
  have h2 : (σ * (A - M2)) % 8380417 = S % 8380417 := by
    rw [emod_mul_cong σ _ _ _ hA]; exact hP
  have h3 : (t * (σ * (A - M2))) % 8380417 = (t * S) % 8380417 := emod_mul_cong t _ _ _ h2
  rw [h1, Int.mul_assoc]; exact h3

theorem dot_arith (e0 e1 e2 e3 ec c M2 σ A0 A1 A2 A3 P0 P1 P2 P3 S0 S1 S2 S3 t0 t1 t2 t3 : Int)
    (hk : (e0 * (c + M2) + e1 * (c + M2) + e2 * (c + M2) + e3 * (c + M2) + ec) % 8380417 = 0)
    (he0 : (e0 - t0 * σ) % 8380417 = 0) (he1 : (e1 - t1 * σ) % 8380417 = 0)
    (he2 : (e2 - t2 * σ) % 8380417 = 0) (he3 : (e3 - t3 * σ) % 8380417 = 0)
    (hA0 : (A0 - M2) % 8380417 = P0 % 8380417) (hA1 : (A1 - M2) % 8380417 = P1 % 8380417)
    (hA2 : (A2 - M2) % 8380417 = P2 % 8380417) (hA3 : (A3 - M2) % 8380417 = P3 % 8380417)
    (hP0 : σ * P0 % 8380417 = S0 % 8380417) (hP1 : σ * P1 % 8380417 = S1 % 8380417)
    (hP2 : σ * P2 % 8380417 = S2 % 8380417) (hP3 : σ * P3 % 8380417 = S3 % 8380417) :
    (e0 * (c + A0) + e1 * (c + A1) + e2 * (c + A2) + e3 * (c + A3) + ec) % 8380417 =
      (t0 * S0 + t1 * S1 + t2 * S2 + t3 * S3) % 8380417 := by
  have l0 := lane_arith e0 t0 σ A0 M2 P0 S0 he0 hA0 hP0
  have l1 := lane_arith e1 t1 σ A1 M2 P1 S1 he1 hA1 hP1
  have l2 := lane_arith e2 t2 σ A2 M2 P2 S2 he2 hA2 hP2
  have l3 := lane_arith e3 t3 σ A3 M2 P3 S3 he3 hA3 hP3
  have x0 : e0 * (c + A0) = e0 * (c + M2) + e0 * (A0 - M2) := by rw [← Int.mul_add]; congr 1; omega
  have x1 : e1 * (c + A1) = e1 * (c + M2) + e1 * (A1 - M2) := by rw [← Int.mul_add]; congr 1; omega
  have x2 : e2 * (c + A2) = e2 * (c + M2) + e2 * (A2 - M2) := by rw [← Int.mul_add]; congr 1; omega
  have x3 : e3 * (c + A3) = e3 * (c + M2) + e3 * (A3 - M2) := by rw [← Int.mul_add]; congr 1; omega
  omega

/-- A checked slot is the coefficient of the transform. -/
theorem dot_out (cd : Nat → UInt8) (cp : Nat) (Γ : List Var) (ρ : Nat → Nat → Int)
    (hv : Valid (fun l n => ((8192 * fld (cdword cd (cp + 5 * n) / 2^216) l : Nat) : Int)) ρ Γ)
    (k : Nat) (hk : k < 256) (d : Dot) (h : slotDotOK Γ (k / 4) (k % 4) d = true) :
    d.val ρ = (transformE false (t1v cd cp)).getD k 0 := by
  let x : Nat → Nat → Int := fun l n => ((8192 * fld (cdword cd (cp + 5 * n) / 2^216) l : Nat) : Int)
  unfold slotDotOK at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨⟨⟨⟨⟨⟨⟨hsc, hβ⟩, hcong⟩, he0⟩, he1⟩, he2⟩, he3⟩, hk0⟩ := h
  generalize hM : meanP Γ d.f.t = M at *
  generalize hσ : (d.e0 % 8380417).toNat = σ at *
  have hctx (l : Nat) (hl : l < 4) : ctx (fun m => ((t1v cd cp m : Nat) : Int)) (4 * (k / 4) + l) = x l := by
    funext m
    show ((t1v cd cp (4 * m + (4 * (k / 4) + l) % 4) : Nat) : Int) = x l m
    rw [show (4 * (k / 4) + l) % 4 = l by omega]
    show ((8192 * fld (cdword cd (cp + 5 * ((4 * m + l) / 4)) / 2^216) ((4 * m + l) % 4) : Nat) : Int) = _
    rw [show (4 * m + l) / 4 = m by omega, show (4 * m + l) % 4 = l by omega]
  have lane (l : Nat) (hl : l < 4) :
      (evT (ρ l) d.f.t - M.2.2) % 8380417 = evP 64 M.1 (x l) % 8380417 ∧
      (σ : Int) * evP 64 M.1 (x l) % 8380417 = (s6 (t1v cd cp)).getD (4 * (k / 4) + l) 0 % 8380417 := by
    have hmean := meanP_sound Γ (ρ l) (x l) d.f.t hsc (fun j hj => (hv j hj l hl).2.2)
    rw [hM] at hmean
    refine ⟨hmean.evP hβ, ?_⟩
    rw [congP_sound 64 σ M.1 _ (x l) hcong, s6_packed (t1v cd cp) (4 * (k / 4) + l) (by omega), hctx l hl,
      show (4 * (k / 4) + l) / 4 = k / 4 by omega]
  obtain ⟨a0', p0⟩ := lane 0 (by decide)
  obtain ⟨a1', p1⟩ := lane 1 (by decide)
  obtain ⟨a2', p2⟩ := lane 2 (by decide)
  obtain ⟨a3', p3⟩ := lane 3 (by decide)
  rw [fwd_res _ k hk, fy_tco (k % 4) (k / 4) (by omega)]
  unfold Dot.val KS.res Dot.sum
  congr 1
  have hq : ((q : Nat) : Int) = 8380417 := rfl
  rw [hq]
  have hfe (l : Nat) : d.f.eval (ρ l) = d.f.c + evT (ρ l) d.f.t := rfl
  rw [hfe 0, hfe 1, hfe 2, hfe 3]
  exact dot_arith d.e0 d.e1 d.e2 d.e3 d.ec d.f.c M.2.2 σ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ hk0 he0 he1 he2 he3
    a0' a1' a2' a3' p0 p1 p2 p3

/-! ## Stacks -/

theorem repW_det (X : Cx) (ρ : Nat → Nat → Int) (w w' : Nat) :
    ∀ a : AW, RepW X ρ w a → RepW X ρ w' a → w = w'
  | .const _, h, h' => h.1.trans h'.1.symm
  | .lin _, h, h' => h.trans h'.symm
  | .hi _, h, h' => h.trans h'.symm
  | .rot _, h, h' => h.trans h'.symm
  | .sym _ _, h, h' => h.1.trans h'.1.symm
  | .cdw _, h, h' => h.trans h'.symm
  | .cd5 _, h, h' => h.trans h'.symm
  | .cdm _, h, h' => h.trans h'.symm
  | .xr _, h, h' => h.trans h'.symm
  | .ilin _, h, h' => by have := h.1; have := h'.1; omega
  | .mulk _ _, h, h' => by
    obtain ⟨W1, e1, r1⟩ := h
    obtain ⟨W2, e2, r2⟩ := h'
    have : W1 = W2 := by omega
    subst this
    exact r1.trans r2.symm
  | .pk _, h, h' => h.1.trans h'.1.symm

theorem repL_det (X : Cx) (ρ : Nat → Nat → Int) :
    ∀ (as : List AW) (ws ws' : List Nat), RepL X ρ as ws → RepL X ρ as ws' → ws = ws'
  | [], [], [], _, _ => rfl
  | [], [], _ :: _, _, h' => False.elim h'
  | [], _ :: _, _, h, _ => False.elim h
  | _ :: _, [], _, h, _ => False.elim h
  | _ :: _, _ :: _, [], _, h' => False.elim h'
  | a :: as, w :: ws, w' :: ws', h, h' => by
    rw [repW_det X ρ w w' a h.1 h'.1, repL_det X ρ as ws ws' h.2 h'.2]

theorem repL_syms (X : Cx) (ρ : Nat → Nat → Int) :
    ∀ (ws : List Nat) (s : Nat), (∀ j, j < ws.length → X.β (s + j) = ws.getD j 0) → (∀ w ∈ ws, w < 2^256) →
      RepL X ρ (symsFrom s ws.length) ws
  | [], _, _, _ => trivial
  | w :: ws, s, hb, hl => by
    refine ⟨⟨?_, hl w (by simp)⟩, repL_syms X ρ ws (s + 1) ?_ (fun w' hw' => hl w' (by simp [hw']))⟩
    · have := hb 0 (by simp)
      simp only [Nat.add_zero, List.getD_cons_zero] at this
      rw [this, Nat.add_zero]
    · intro j hj
      have := hb (j + 1) (by simp; omega)
      rw [show s + (j + 1) = s + 1 + j by omega] at this
      rw [this]
      simp

/-! ## The turn -/

def betaOf (cp d i w3 w4 : Nat) (ws : List Nat) (b : Nat) : Nat :=
  if b = 0 then cp else if b = 1 then d else if b = 2 then i else if b = 3 then w3 else if b = 4 then w4
  else ws.getD (b - 7) 0

theorem twWords_lt (j : Nat) : twWords.getD j 0 < 2^256 := by
  have h : twWords.all (fun w => decide (w < 2^256)) = true := by decide
  rw [List.getD_eq_getElem?_getD]
  cases hj : twWords[j]? with
  | none => simp
  | some w =>
    have := List.all_eq_true.mp h w (List.mem_of_getElem? hj)
    simpa using this

theorem tab_lookup (addr : Nat) (av : AW) (h : tabMem.lookup addr = some av) :
    ∃ j, j < 80 ∧ addr = 0x160 + 32 * j ∧ av = .const (twWords.getD j 0) := by
  have hm := lookup_mem' addr av _ h
  simp only [tabMem, List.mem_map, List.mem_range, Prod.mk.injEq] at hm
  obtain ⟨j, hj, e1, e2⟩ := hm
  exact ⟨j, hj, e1.symm, e2.symm⟩

variable {E : Env3} {v44 v65 v87 h44 h65 h87 : Nat}

theorem nttTurn (C : WireCode E v44 v65 v87 h44 h65 h87) (cp d i w3 w4 : Nat) (ws rest : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hcp : cp < 2^64) (hd : d < 2^64) (hi : i < 2^64) (hLIM : LIM ≤ d) (hw3 : w3 < 2^256) (hw4 : w4 < 2^256)
    (hws : ws.length = 9) (hws' : ∀ w ∈ ws, w < 2^256)
    (htab : ∀ j, j < 80 → wordAt mem (0x160 + 32 * j) = twWords.getD j 0) :
    ∃ mem' : Nat → Nat,
      Run E ⟨6947, 0x140 :: d :: i :: w3 :: w4 :: cp :: 0xb60 :: (ws ++ rest), mem, rds⟩ buf
        ⟨6932, 0x140 :: (d + 1056) :: (i + 1) :: w3 :: w4 :: (cp + 320) :: 0xb60 :: (ws ++ rest), mem', rds⟩
        buf ∧
      wordAt mem' d = 32 ∧
      (∀ m, m < 32 → wordAt mem' (d + 32 + 32 * m) =
        pkv ((List.range 8).map fun j => (transformE false (t1v E.toEnv.cd cp)).getD (8 * m + j) 0)) ∧
      (∀ y, ¬ InRegion d y → mem' y = mem y) := by
  let X : Cx := ⟨E.toEnv.cd, betaOf cp d i w3 w4 ws⟩
  let ρ0 : Nat → Nat → Int := fun l n => ((8192 * fld (cdword E.toEnv.cd (cp + 5 * n) / 2^216) l : Nat) : Int)
  let ws0 : List Nat := 0x140 :: d :: i :: w3 :: w4 :: cp :: 0xb60 :: ws
  have hβ0 : X.β 0 = cp := rfl
  have hβ1 : X.β 1 = d := rfl
  have hβ2 : X.β 2 = i := rfl
  have hβ3 : X.β 3 = w3 := rfl
  have hβ4 : X.β 4 = w4 := rfl
  have hβs : ∀ j, j < ws.length → X.β (7 + j) = ws.getD j 0 := by
    intro j _
    show betaOf cp d i w3 w4 ws (7 + j) = _
    unfold betaOf
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
      Nat.add_sub_cancel_left]
  have hvalid : Valid ρ0 ρ0 a0.vars := by
    intro k hk
    have hk64 : k < 64 := by simpa [a0] using hk
    have e : a0.vars[k]'hk = inVarW k := by simp [a0]
    rw [e]
    intro l hl
    have hf : fld (cdword E.toEnv.cd (cp + 5 * k) / 2^216) l < 1024 := Nat.mod_lt _ (by decide)
    refine ⟨?_, ?_, ?_⟩
    · show (0 : Int) ≤ ((8192 * fld (cdword E.toEnv.cd (cp + 5 * k) / 2^216) l : Nat) : Int)
      omega
    · show ((8192 * fld (cdword E.toEnv.cd (cp + 5 * k) / 2^216) l : Nat) : Int) ≤ 8192 * 1023
      omega
    · exact (Means.unit k hk64 (ρ0 l)).congr (by show (ρ0 l k - 0) % 8380417 = _; rw [Int.sub_zero])
  have hsim : Sim X ρ0 ρ0 mem rest a0 ⟨ws0 ++ rest, mem⟩ := by
    refine ⟨⟨hvalid, fun n _ l _ => rfl, ?_⟩, ?_, hLIM, ⟨ws0, rfl, ?_⟩, ?_, ?_, fun _ _ => rfl⟩
    · intro b hb
      match b, hb with
      | 0, _ => exact hcp
      | 1, _ => exact hd
      | 2, _ => exact hi
    · simp [a0]
    · show RepL X ρ0 ([.const 0x140, .sym 1 0, .sym 2 0, .sym 3 0, .sym 4 0, .sym 0 0, .const 0xb60] ++
        symsFrom 7 9) ws0
      rw [← hws]
      refine ⟨⟨rfl, by decide⟩, ⟨?_, ?_⟩, ⟨?_, ?_⟩, ⟨?_, ?_⟩, ⟨?_, ?_⟩, ⟨?_, ?_⟩, ⟨rfl, by decide⟩,
        repL_syms X ρ0 ws 7 hβs hws'⟩
      all_goals first
        | (show _ = X.β _ + 0; rfl)
        | omega
    · intro addr av hl
      obtain ⟨j, hj, rfl, rfl⟩ := tab_lookup addr av hl
      refine ⟨by omega, by unfold LIM; omega, ?_, twWords_lt j⟩
      exact htab j hj
    · intro o av hl
      simp [a0] at hl
  have hOK := nttOK_true
  unfold nttOK at hOK
  split at hOK
  · rename_i sF hrun
    obtain ⟨ρ', c', hR, hs'⟩ :=
      aexec_sound C X rfl ρ0 mem rest nttBlocks nttBlocks_ok 6932 rds buf FUEL 6947 ρ0 a0 sF _ hsim hrun
    unfold finalOK at hOK
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hOK
    obtain ⟨⟨hstk, h0⟩, hwords⟩ := hOK
    let ws1 : List Nat := 0x140 :: (d + 1056) :: (i + 1) :: w3 :: w4 :: (cp + 320) :: 0xb60 :: ws
    have hrep1 : RepL X ρ' stk1 ws1 := by
      show RepL X ρ' ([.const 0x140, .sym 1 1056, .sym 2 1, .sym 3 0, .sym 4 0, .sym 0 320, .const 0xb60] ++
        symsFrom 7 9) ws1
      rw [← hws]
      refine ⟨⟨rfl, by decide⟩, ⟨rfl, by omega⟩, ⟨rfl, by omega⟩, ⟨rfl, by omega⟩, ⟨rfl, by omega⟩,
        ⟨rfl, by omega⟩, ⟨rfl, by decide⟩, repL_syms X ρ' ws 7 hβs hws'⟩
    obtain ⟨ws', hcs, hrl⟩ := hs'.stack
    rw [hstk] at hrl
    have hw' : ws' = ws1 := repL_det X ρ' stk1 ws' ws1 hrl hrep1
    rw [hw'] at hcs
    refine ⟨c'.mem, ?_, ?_, ?_, hs'.frame⟩
    · have e : (⟨6932, 0x140 :: (d + 1056) :: (i + 1) :: w3 :: w4 :: (cp + 320) :: 0xb60 :: (ws ++ rest), c'.mem,
          rds⟩ : St) = ⟨6932, c'.stack, c'.mem, rds⟩ := by rw [hcs]; rfl
      rw [e]
      exact hR
    · have := (hs'.smem 0 _ h0).2.2.1
      rw [Nat.add_zero] at this
      exact this
    · intro m hm
      have hw := List.all_eq_true.mp hwords m (List.mem_range.mpr hm)
      unfold wordOK at hw
      split at hw
      · rename_i S hl
        simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at hw
        obtain ⟨hlen, hslots⟩ := hw
        have hr := (hs'.smem _ _ hl).2.2
        have e : d + 32 + 32 * m = X.β 1 + (32 + 32 * m) := by rw [hβ1]; omega
        rw [e, hr.1]
        congr 1
        apply List.ext_getElem
        · simp [hlen]
        · intro j h1 h2
          have hj : j < 8 := by simpa using h2
          rw [List.getElem_map, List.getElem_map, List.getElem_range]
          have hsl := hslots j hj
          unfold slotOK at hsl
          rw [List.getElem?_eq_getElem (by omega)] at hsl
          split at hsl
          · rename_i dd hdd
            have hSj : S[j]'(by omega) = some dd := by
              simpa using hdd
            rw [hSj]
            exact dot_out E.toEnv.cd cp sF.vars ρ' hs'.env.valid (8 * m + j) (by omega) dd hsl
          · cases hsl
      · cases hw
  · cases hOK

end L6e
