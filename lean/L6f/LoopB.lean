/- SPDX-License-Identifier: MIT
   L6f: L6e's `nttTurn` and `nttLoop` with the bytes of the memory (`nttTurnB`, `nttLoopB`): the proofs are
   L6e's, with `aexec_soundB` in place of `aexec_sound`. -/
import L6f.Bytes

set_option autoImplicit false
set_option maxRecDepth 200000
set_option maxHeartbeats 2000000
set_option linter.deprecated false

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Inv MLDSA.KS.Wire
  MLDSA.KS.Fwd L6e

variable {E : Env3} {v44 v65 v87 h44 h65 h87 : Nat}

theorem nttTurnB (C : WireCode E v44 v65 v87 h44 h65 h87) (cp d i w3 w4 : Nat) (ws rest : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hcp : cp < 2^64) (hd : d < 2^64) (hi : i < 2^64) (hLIM : LIM ≤ d) (hw3 : w3 < 2^256) (hw4 : w4 < 2^256)
    (hws : ws.length = 9) (hws' : ∀ w ∈ ws, w < 2^256)
    (htab : ∀ j, j < 80 → wordAt mem (0x160 + 32 * j) = twWords.getD j 0) (hby : Bytes8 mem) :
    ∃ mem' : Nat → Nat,
      Run E ⟨6947, 0x140 :: d :: i :: w3 :: w4 :: cp :: 0xb60 :: (ws ++ rest), mem, rds⟩ buf
        ⟨6932, 0x140 :: (d + 1056) :: (i + 1) :: w3 :: w4 :: (cp + 320) :: 0xb60 :: (ws ++ rest), mem', rds⟩
        buf ∧
      wordAt mem' d = 32 ∧
      (∀ m, m < 32 → wordAt mem' (d + 32 + 32 * m) =
        pkv ((List.range 8).map fun j => (transformE false (t1v E.toEnv.cd cp)).getD (8 * m + j) 0)) ∧
      (∀ y, ¬ InRegion d y → mem' y = mem y) ∧ Bytes8 mem' := by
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
    obtain ⟨ρ', c', hR, hs', hbF⟩ :=
      aexec_soundB C X rfl ρ0 mem rest nttBlocks nttBlocks_ok nttBlocks_safe 6932 rds buf FUEL 6947 ρ0 a0 sF _ hsim
        hby hrun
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
    refine ⟨c'.mem, ?_, ?_, ?_, hs'.frame, hbF⟩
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


theorem nttLoopB (C : WireCode E v44 v65 v87 h44 h65 h87) (w3 w4 k : Nat) (ws rest : List Nat) (rds : Nat)
    (buf : List Nat) (hw3 : w3 < 2^256) (hw4 : w4 < 2^256) (hk : k < 2^64) (hws : ws.length = 8)
    (hws' : ∀ w ∈ ws, w < 2^256) :
    ∀ (n i d cp : Nat) (mem : Nat → Nat), i + n = k → cp + 320 * n < 2^64 → d + 1056 * n < 2^64 → LIM ≤ d →
      (∀ j, j < 80 → wordAt mem (0x160 + 32 * j) = twWords.getD j 0) → Bytes8 mem →
      ∃ mem' : Nat → Nat,
        Run E ⟨6932, 0x140 :: d :: i :: w3 :: w4 :: cp :: 0xb60 :: k :: (ws ++ rest), mem, rds⟩ buf
          ⟨6940, 0x140 :: (d + 1056 * n) :: k :: w3 :: w4 :: (cp + 320 * n) :: 0xb60 :: k :: (ws ++ rest), mem',
            rds⟩ buf ∧
        (∀ t, t < n → PolyAt E.toEnv.cd mem' (d + 1056 * t) (cp + 320 * t)) ∧
        (∀ y, ¬ (y < 64 ∨ (BUF ≤ y ∧ y < LIM) ∨ (d ≤ y ∧ y < d + 1056 * n)) → mem' y = mem y) ∧ Bytes8 mem'
  | 0, i, d, cp, mem, hik, _, _, _, _, hby => by
    have hik' : i = k := by omega
    subst hik'
    refine ⟨mem, ?_, fun t ht => absurd ht (Nat.not_lt_zero t), fun _ _ => rfl, hby⟩
    simp only [Nat.add_zero, Nat.mul_zero]
    have s := run_jumpdest E 6932 6933 rfl (0x140 :: d :: i :: w3 :: w4 :: cp :: 0xb60 :: i :: (ws ++ rest)) mem
      rds buf (C.byte 6932 91 (by decide +kernel))
    replace s := run_trans s (run_segW C 6933 s6933 6 k6933 6939 rfl _ _ _ _ _ _ (r6933 E _ _ _ _ _ _ _ _ _ _))
    replace s := run_trans s (run_jumpi_no E 6939 6940 rfl _ _ _ _ _ _ (C.byte 6939 87 (by decide +kernel))
      (by rw [if_neg (Nat.lt_irrefl i)]))
    exact s
  | n + 1, i, d, cp, mem, hik, hcp, hd, hL, htab, hby => by
    have s := run_jumpdest E 6932 6933 rfl (0x140 :: d :: i :: w3 :: w4 :: cp :: 0xb60 :: k :: (ws ++ rest)) mem
      rds buf (C.byte 6932 91 (by decide +kernel))
    replace s := run_trans s (run_segW C 6933 s6933 6 k6933 6939 rfl _ _ _ _ _ _ (r6933 E _ _ _ _ _ _ _ _ _ _))
    replace s := run_trans s (run_jumpi_yes E 6939 6946 _ _ _ _ _ (C.byte 6939 87 (by decide +kernel))
      (by rw [if_pos (by omega)]; decide) (C.jd 6946 (by decide)))
    replace s := run_trans s (run_jumpdest E 6946 6947 rfl _ _ _ _ (C.byte 6946 91 (by decide +kernel)))
    obtain ⟨mem1, r1, h32, hwords, hfr1, hb1⟩ := nttTurnB C cp d i w3 w4 (k :: ws) rest mem rds buf (by omega) (by omega)
      (by omega) hL hw3 hw4 (by simp [hws]) (by
        intro w hw
        rcases List.mem_cons.mp hw with rfl | hw
        · omega
        · exact hws' w hw) htab hby
    replace s := run_trans s r1
    have htab1 : ∀ j, j < 80 → wordAt mem1 (0x160 + 32 * j) = twWords.getD j 0 := by
      intro j hj
      rw [wordAt_frame mem mem1 _ (fun y h1 h2 => hfr1 y (by unfold InRegion BUF LIM at *; omega))]
      exact htab j hj
    obtain ⟨mem2, r2, hp2, hfr2, hb2⟩ := nttLoopB C w3 w4 k ws rest rds buf hw3 hw4 hk hws hws' n (i + 1)
      (d + 1056) (cp + 320) mem1 (by omega) (by omega) (by omega) (by omega) htab1 hb1
    refine ⟨mem2, ?_, ?_, ?_, hb2⟩
    · rw [show d + 1056 * (n + 1) = d + 1056 + 1056 * n by omega,
        show cp + 320 * (n + 1) = cp + 320 + 320 * n by omega]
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


end L6f
