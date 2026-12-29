/- SPDX-License-Identifier: MIT
   W4: the forward transform of the polynomials of t1 in mode 1 on the bytecode (`nttTurn`, one turn of the loop at
   14119; `nttLoop`, the loop). The statement and its proof follow L6e/Ntt.lean and L6e/Loop.lean; the coefficients
   (`transformE false (t1v …)`, `PolyAt`) are those of L6e. -/
import W4.N.Ntt0
import L6e.Loop
import W4.Paths

set_option autoImplicit false

namespace W4.N
open L6e MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Inv MLDSA.KS.Wire MLDSA.KS.Fwd

def betaOf (cp d i w3 : Nat) (ws : List Nat) (b : Nat) : Nat :=
  if b = 0 then cp else if b = 1 then d else if b = 2 then i else if b = 3 then w3 else ws.getD (b - 4) 0

theorem tab_lookup (addr : Nat) (av : AW) (h : tabMem.lookup addr = some av) :
    (addr = 0x140 ∧ av = .const 0xc40) ∨ ∃ j, j < 80 ∧ addr = 0x240 + 32 * j ∧ av = .const (twWords.getD j 0) := by
  have hm := lookup_mem' addr av _ h
  simp only [tabMem, List.mem_cons, List.mem_map, List.mem_range, Prod.mk.injEq] at hm
  rcases hm with ⟨e1, e2⟩ | ⟨j, hj, e1, e2⟩
  · exact Or.inl ⟨e1, e2⟩
  · exact Or.inr ⟨j, hj, e1.symm, e2.symm⟩

variable {E : Env3} {K : Imms}

theorem nttTurn (C : W4Code E K) (cp d i w3 : Nat) (ws rest : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hcp : cp < 2^64) (hd : d < 2^64) (hi : i < 2^64) (hLIM : LIM ≤ d) (hw3 : w3 < 2^256)
    (hws : ws.length = 8) (hws' : ∀ w ∈ ws, w < 2^256)
    (htab : ∀ j, j < 80 → wordAt mem (0x240 + 32 * j) = twWords.getD j 0) (hB : wordAt mem 0x140 = 0xc40)
    (hby : ∀ x, mem x < 256) :
    ∃ mem' : Nat → Nat,
      Run E ⟨14134, 0x220 :: d :: i :: w3 :: cp :: (ws ++ rest), mem, rds⟩ buf
        ⟨14119, 0x220 :: (d + 1056) :: (i + 1) :: w3 :: (cp + 320) :: (ws ++ rest), mem', rds⟩
        buf ∧
      wordAt mem' d = 32 ∧
      (∀ m, m < 32 → wordAt mem' (d + 32 + 32 * m) =
        pkv ((List.range 8).map fun j => (transformE false (t1v E.toEnv.cd cp)).getD (8 * m + j) 0)) ∧
      (∀ y, ¬ InRegion d y → mem' y = mem y) ∧ (∀ x, mem' x < 256) := by
  let X : Cx := ⟨E.toEnv.cd, betaOf cp d i w3 ws⟩
  let ρ0 : Nat → Nat → Int := fun l n => ((8192 * fld (cdword E.toEnv.cd (cp + 5 * n) / 2^216) l : Nat) : Int)
  let ws0 : List Nat := 0x220 :: d :: i :: w3 :: cp :: ws
  have hβ0 : X.β 0 = cp := rfl
  have hβ1 : X.β 1 = d := rfl
  have hβ2 : X.β 2 = i := rfl
  have hβ3 : X.β 3 = w3 := rfl
  have hβs : ∀ j, j < ws.length → X.β (4 + j) = ws.getD j 0 := by
    intro j _
    show betaOf cp d i w3 ws (4 + j) = _
    unfold betaOf
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega),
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
    · show RepL X ρ0 ([.const 0x220, .sym 1 0, .sym 2 0, .sym 3 0, .sym 0 0] ++
        symsFrom 4 8) ws0
      rw [← hws]
      refine ⟨⟨rfl, by decide⟩, ⟨?_, ?_⟩, ⟨?_, ?_⟩, ⟨?_, ?_⟩, ⟨?_, ?_⟩,
        repL_syms X ρ0 ws 4 hβs hws'⟩
      all_goals first
        | (show _ = X.β _ + 0; rfl)
        | omega
    · intro addr av hl
      rcases tab_lookup addr av hl with ⟨rfl, rfl⟩ | ⟨j, hj, rfl, rfl⟩
      · exact ⟨by decide, by decide, hB, by decide⟩
      · refine ⟨by omega, by unfold LIM; omega, ?_, twWords_lt j⟩
        exact htab j hj
    · intro o av hl
      simp [a0] at hl
  have hOK := nttOK_true
  unfold nttOK at hOK
  split at hOK
  · rename_i sF hrun
    obtain ⟨ρ', c', hR, hs', hb'⟩ :=
      aexec_soundB C X rfl ρ0 mem rest nttBlocks nttBlocks_ok nttBlocks_safe 14119 rds buf FUEL 14134 ρ0 a0 sF _ hsim hby hrun
    unfold finalOK at hOK
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hOK
    obtain ⟨⟨hstk, h0⟩, hwords⟩ := hOK
    let ws1 : List Nat := 0x220 :: (d + 1056) :: (i + 1) :: w3 :: (cp + 320) :: ws
    have hrep1 : RepL X ρ' stk1 ws1 := by
      show RepL X ρ' ([.const 0x220, .sym 1 1056, .sym 2 1, .sym 3 0, .sym 0 320] ++
        symsFrom 4 8) ws1
      rw [← hws]
      refine ⟨⟨rfl, by decide⟩, ⟨rfl, by omega⟩, ⟨rfl, by omega⟩, ⟨rfl, by omega⟩,
        ⟨rfl, by omega⟩, repL_syms X ρ' ws 4 hβs hws'⟩
    obtain ⟨ws', hcs, hrl⟩ := hs'.stack
    rw [hstk] at hrl
    have hw' : ws' = ws1 := repL_det X ρ' stk1 ws' ws1 hrl hrep1
    rw [hw'] at hcs
    refine ⟨c'.mem, ?_, ?_, ?_, hs'.frame, hb'⟩
    · have e : (⟨14119, 0x220 :: (d + 1056) :: (i + 1) :: w3 :: (cp + 320) :: (ws ++ rest), c'.mem,
          rds⟩ : St) = ⟨14119, c'.stack, c'.mem, rds⟩ := by rw [hcs]; rfl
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

/-- The loop over the polynomials of t1 in mode 1, from its head to the entry of A. -/
theorem nttLoop (C : W4Code E K) (n7 l k : Nat) (ws rest : List Nat) (rds : Nat) (buf : List Nat) (hn7 : n7 < 2^256)
    (hl : l < 2^256) (hk : k < 2^64) (hws : ws.length = 5) (hws' : ∀ w ∈ ws, w < 2^256) :
    ∀ (n i d cp : Nat) (mem : Nat → Nat), i + n = k → cp + 320 * n < 2^64 → d + 1056 * n < 2^64 → LIM ≤ d →
      (∀ j, j < 80 → wordAt mem (0x240 + 32 * j) = twWords.getD j 0) → wordAt mem 0x140 = 0xc40 →
      (∀ x, mem x < 256) →
      ∃ mem' : Nat → Nat,
        Run E ⟨14119, 0x220 :: d :: i :: 1 :: cp :: n7 :: l :: k :: (ws ++ rest), mem, rds⟩ buf
          ⟨7784, (cp + 320 * n) :: n7 :: l :: k :: (ws ++ rest), mem', rds⟩ buf ∧
        (∀ t, t < n → PolyAt E.toEnv.cd mem' (d + 1056 * t) (cp + 320 * t)) ∧
        (∀ y, ¬ (y < 64 ∨ (BUF ≤ y ∧ y < LIM) ∨ (d ≤ y ∧ y < d + 1056 * n)) → mem' y = mem y) ∧
        (∀ x, mem' x < 256)
  | 0, i, d, cp, mem, hik, _, _, _, _, _, hby => by
    have hik' : i = k := by omega
    subst hik'
    refine ⟨mem, ?_, fun t ht => absurd ht (Nat.not_lt_zero t), fun _ _ => rfl, hby⟩
    simp only [Nat.add_zero, Nat.mul_zero]
    exact wT1Out E K C 0x220 d i 1 cp n7 l i (ws ++ rest) mem rds buf (by rw [if_neg (Nat.lt_irrefl i)]) (by decide)
  | n + 1, i, d, cp, mem, hik, hcp, hd, hL, htab, hB, hby => by
    have s : Run E ⟨14119, 0x220 :: d :: i :: 1 :: cp :: n7 :: l :: k :: (ws ++ rest), mem, rds⟩ buf _ _ :=
      run_jumpdest E 14119 14120 rfl _ _ _ _ (C.byte 14119 91 (by decide +kernel))
    replace s := run_trans s (run_segC C 14120 s14120 6 k14120 14126 rfl _ _ _ _ _ _ (r14120 E _ _ _ _ _ _ _ _ _ _))
    replace s := run_trans s (run_jumpi_yes E 14126 14133 _ _ _ _ _ (C.byte 14126 87 (by decide +kernel))
      (by rw [if_pos (by omega)]; decide) (C.jd 14133 (by decide)))
    replace s := run_trans s (run_jumpdest E 14133 14134 rfl _ _ _ _ (C.byte 14133 91 (by decide +kernel)))
    obtain ⟨mem1, r1, h32, hwords, hfr1, hby1⟩ := nttTurn C cp d i 1 (n7 :: l :: k :: ws) rest mem rds buf (by omega)
      (by omega) (by omega) hL (by decide) (by simp [hws]) (by
        intro w hw
        rcases List.mem_cons.mp hw with rfl | hw
        · exact hn7
        rcases List.mem_cons.mp hw with rfl | hw
        · exact hl
        rcases List.mem_cons.mp hw with rfl | hw
        · omega
        · exact hws' w hw) htab hB hby
    replace s := run_trans s r1
    have htab1 : ∀ j, j < 80 → wordAt mem1 (0x240 + 32 * j) = twWords.getD j 0 := by
      intro j hj
      rw [wordAt_frame mem mem1 _ (fun y h1 h2 => hfr1 y (by unfold InRegion BUF LIM SMAX at *; omega))]
      exact htab j hj
    have hB1 : wordAt mem1 0x140 = 0xc40 := by
      rw [wordAt_frame mem mem1 _ (fun y h1 h2 => hfr1 y (by unfold InRegion BUF LIM SMAX at *; omega))]
      exact hB
    obtain ⟨mem2, r2, hp2, hfr2, hby2⟩ := nttLoop C n7 l k ws rest rds buf hn7 hl hk hws hws' n (i + 1) (d + 1056)
      (cp + 320) mem1 (by omega) (by omega) (by omega) (by omega) htab1 hB1 hby1
    refine ⟨mem2, ?_, ?_, ?_, hby2⟩
    · rw [show cp + 320 * (n + 1) = cp + 320 + 320 * n by omega]
      exact run_trans s r2
    · intro t ht
      cases t with
      | zero =>
        simp only [Nat.mul_zero, Nat.add_zero]
        refine polyAt_frame E.toEnv.cd mem1 mem2 d cp (fun y h1 h2 => hfr2 y (by unfold BUF LIM at *; omega))
          ⟨h32, hwords⟩
      | succ t =>
        have := hp2 t (by omega)
        rw [show d + 1056 + 1056 * t = d + 1056 * (t + 1) by omega,
          show cp + 320 + 320 * t = cp + 320 * (t + 1) by omega] at this
        exact this
    · intro y hy
      rw [hfr2 y (by omega), hfr1 y (by unfold InRegion SMAX; omega)]

end W4.N
