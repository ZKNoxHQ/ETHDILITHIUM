/- SPDX-License-Identifier: MIT
   The transform of the forward kernel of DFQ65G3 (bytes [4150, 10275) of the kernel), run on its
   bytecode with DUPN, SWAPN and EXCHANGE.

   The transform starts at the JUMPDEST 4149 with the 64 input words on top of the stack, in the
   order in which the adapter of the challenge path pushes them (`adapterA`, the last address on
   top), and stores its 64 output words at 32(n + 1). `deepOK_true` runs the abstract interpreter
   of Fwd/Abs.lean (with the three instructions, Deep/Abs.lean) on its 2,542 instructions and
   checks each output word as `fwd_body` does for DFQ65G2: lanes in [0, bound n], and sigma n times
   a lane congruent to the state of Noble's forward NTT after six stages. `deep_body_ret`: from the
   JUMPDEST to RETURN, the block returned satisfies `BlockOK`, whatever lies below the 64 words. -/
import MLDSA.KS.Deep.Abs
import MLDSA.KS.Deep.Code
import MLDSA.KS.Fwd.Kernel

namespace MLDSA.KS.Deep
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd MLDSA.KS.Inv MLDSA.KS.Term

def arunPD : AS → List (List DOp) → Option AS
  | s, [] => some s
  | s, P :: Ps =>
    match arunD s P with
    | some s' => arunPD s' Ps
    | none => none

/-- The 64 input words in the order of the stack at the JUMPDEST of the transform, top first. -/
def inOrder : List Nat := adapterA.reverse.map fun a => a / 32 - 1

def deepS0 : AS := ⟨(List.range 64).map inVar, inOrder.map inAV, []⟩

def deepOK : Bool :=
  match arunPD deepS0 deepBodyParts with
  | some s => (List.range 64).all (outOK s)
  | none => false

set_option maxRecDepth 1000000 in
theorem deepOK_true : deepOK = true := by decide +kernel

def deepBodyOps : List DOp := deepBodyParts.flatten

def retPD : List DOp := [.op (.push 2 2048), .op (.push 1 32)]

set_option maxRecDepth 1000000 in
theorem deep_body_code : eqNL (asmD (deepBodyOps ++ retPD)) deepBodyB = true ∧
    (deepBodyOps ++ retPD).all okD = true ∧ deepBodyB.length = 6125 := by decide +kernel

theorem inOrder_lt : ∀ n ∈ inOrder, n < 64 := by decide

theorem arunPD_sound (x : Nat → Nat → Int) (cd : Nat → UInt8) :
    ∀ (Ps : List (List DOp)) (ρ : Nat → Nat → Int) (a a' : AS) (c : State), Sim x ρ a c →
    arunPD a Ps = some a' → ∃ ρ' c', runP cd Ps.flatten (.running c) = .running c' ∧ Sim x ρ' a' c'
  | [], ρ, a, a', c, hs, h => by
    simp only [arunPD, Option.some.injEq] at h
    subst h
    exact ⟨ρ, c, rfl, hs⟩
  | P :: Ps, ρ, a, a', c, hs, h => by
    simp only [arunPD] at h
    split at h
    · rename_i s' hP
      obtain ⟨ρ1, c1, r1, s1⟩ := arunD_sound x cd P ρ a s' c hs hP
      obtain ⟨ρ2, c2, r2, s2⟩ := arunPD_sound x cd Ps ρ1 s' a' c1 s1 h
      exact ⟨ρ2, c2, by rw [List.flatten_cons, runP_append, r1, r2], s2⟩
    · cases h

theorem repL_map (ρ : Nat → Nat → Int) (f : Nat → Nat) (g : Nat → AV) :
    ∀ (L : List Nat), (∀ n ∈ L, Rep ρ (f n) (g n)) → RepL ρ (L.map g) (L.map f)
  | [], _ => trivial
  | n :: L, h => ⟨h n (by simp), repL_map ρ f g L (fun k hk => h k (by simp [hk]))⟩

/-- The transform on its instructions: from the 64 input words on top of any stack. -/
theorem deep_body (cd : Nat → UInt8) (mem : Nat → Nat) (R : List Nat) (u : Nat → Nat) (v : Nat → Nat → Int)
    (hb : ∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ v n i ∧ v n i ≤ hiRow.getD (n / 8) 0)
    (hu : ∀ n, n < 64 → ∀ i, i < 4 → v n i % 8380417 = (u (4 * n + i) : Int) % 8380417) :
    ∃ st' mem', runP cd deepBodyOps (.running ⟨inOrder.map (inWordOf v) ++ R, mem⟩) = .running ⟨st' ++ R, mem'⟩ ∧
      ∀ n, n < 64 → ∃ o : Nat → Nat, wordAt mem' (32 * (n + 1)) = pk (o 0) (o 1) (o 2) (o 3) ∧
        ∀ i, i < 4 → o i ≤ bound n ∧ o i < 2 ^ 64 ∧
          ((sigma n * o i : Nat) : Int) % 8380417 = (s6 u).getD (4 * n + i) 0 % 8380417 := by
  have hOK := deepOK_true
  unfold deepOK at hOK
  split at hOK
  · rename_i sE hrun
    let x : Nat → Nat → Int := fun i n => (u (4 * n + i) : Int)
    let ρ0 : Nat → Nat → Int := fun i k => v k i
    have hsim : Sim x ρ0 deepS0 ⟨inOrder.map (inWordOf v), mem⟩ := by
      refine ⟨?_, ?_, ?_⟩
      · intro k hk
        have hk64 : k < 64 := by simpa [deepS0] using hk
        have e : deepS0.vars[k]'hk = inVar k := by simp [deepS0]
        rw [e]
        intro i hi
        refine ⟨(hb k hk64 i hi).1, (hb k hk64 i hi).2, ?_⟩
        exact (Means.unit k hk64 (x i)).congr (by
          show (v k i - 0) % 8380417 = (u (4 * k + i) : Int) % 8380417
          rw [Int.sub_zero]; exact hu k hk64 i hi)
      · apply repL_map
        intro n _
        unfold inAV inWordOf
        by_cases h : n = 32 ∨ n = 33
        · rw [if_pos h, if_pos h]
          show _ = wadd (lanesOf ρ0 ⟨0, [(n, 1)]⟩) DELTA
          rw [lanes_var]
        · rw [if_neg h, if_neg h]
          show _ = lanesOf ρ0 ⟨0, [(n, 1)]⟩
          rw [lanes_var]
      · intro addr av hl
        simp [deepS0, List.lookup] at hl
    obtain ⟨ρ', c', hr, hs'⟩ := arunPD_sound x cd deepBodyParts ρ0 deepS0 sE _ hsim hrun
    refine ⟨c'.stack, c'.mem, runP_frame cd _ _ R mem c' hr, ?_⟩
    intro n hn
    have hn' := List.all_eq_true.mp hOK n (List.mem_range.mpr hn)
    unfold outOK at hn'
    split at hn'
    · rename_i f hl
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hn'
      obtain ⟨⟨⟨⟨⟨⟨hsc, hlo⟩, hhi⟩, h64⟩, hc0⟩, hβ⟩, hcong⟩ := hn'
      have hw' : wordAt c'.mem (32 * (n + 1)) = lanesOf ρ' f := (hs'.mem _ _ hl).2
      have hiv (i : Nat) (hi : i < 4) := iv_sound sE.vars (ρ' i) f hsc
        (fun k hk => ⟨(hs'.valid k hk i hi).1, (hs'.valid k hk i hi).2.1⟩)
      have h0 := hiv 0 (by omega)
      have h1 := hiv 1 (by omega)
      have h2 := hiv 2 (by omega)
      have h3 := hiv 3 (by omega)
      refine ⟨fun i => (f.eval (ρ' i)).toNat, ?_, ?_⟩
      · rw [hw']
        unfold lanesOf
        exact ipk_pk _ _ _ _ (by omega) (by omega) (by omega) (by omega)
      · intro i hi
        have hI := hiv i hi
        have hmean := meanP_sound sE.vars (ρ' i) (x i) f.t hsc (fun k hk => (hs'.valid k hk i hi).2.2)
        have hE := hmean.evP hβ
        have hC := congP_sound 64 (sigma n) _ _ (x i) hcong
        have hS := s6_packed u (4 * n + i) (by omega)
        have ex : ctx (fun m => (u m : Int)) (4 * n + i) = x i := by
          funext m
          show ((u (4 * m + (4 * n + i) % 4) : Nat) : Int) = (u (4 * m + i) : Int)
          rw [show (4 * n + i) % 4 = i by omega]
        rw [ex, show (4 * n + i) / 4 = n by omega] at hS
        have hev : f.eval (ρ' i) = f.c + evT (ρ' i) f.t := rfl
        have hnn : ((f.eval (ρ' i)).toNat : Int) = f.eval (ρ' i) := Int.toNat_of_nonneg (by omega)
        show (f.eval (ρ' i)).toNat ≤ bound n ∧ (f.eval (ρ' i)).toNat < 2 ^ 64 ∧
          ((sigma n * (f.eval (ρ' i)).toNat : Nat) : Int) % 8380417 = _
        refine ⟨by omega, by omega, ?_⟩
        rw [Int.natCast_mul, hnn, hS, hev]
        exact final_arith _ _ _ _ _ _ hc0 hE hC
    · cases hn'
  · cases hOK

/-- The transform from its JUMPDEST (4149 in the kernel) to RETURN. -/
theorem deep_body_ret (E : Env3) (b : Nat) (hj : E.toEnv.code b = 0x5b) (hc : CodeAt E.toEnv.code (b + 1) deepBodyB)
    (hr : E.toEnv.code (b + 6126) = 0xf3) (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (u : Nat → Nat)
    (v : Nat → Nat → Int)
    (hb : ∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ v n i ∧ v n i ≤ hiRow.getD (n / 8) 0)
    (hu : ∀ n, n < 64 → ∀ i, i < 4 → v n i % 8380417 = (u (4 * n + i) : Int) % 8380417) :
    ∃ B m', Reach3 E (.run ⟨b, inOrder.map (inWordOf v) ++ R, mem, rds⟩, m) (.ret B, m') ∧ BlockOK u B := by
  obtain ⟨st', mem', hrun, hout⟩ := deep_body E.toEnv.cd mem R u v hb hu
  have hfull : runP E.toEnv.cd (deepBodyOps ++ retPD) (.running ⟨inOrder.map (inWordOf v) ++ R, mem⟩) =
      .running ⟨32 :: 2048 :: (st' ++ R), mem'⟩ := by
    rw [runP_append, hrun]; rfl
  obtain ⟨hbytes, hok, hblen⟩ := deep_body_code
  have hbytes := eqNL_eq _ _ hbytes
  have hlen : (asmD (deepBodyOps ++ retPD)).length = 6125 := by rw [hbytes, hblen]
  have s0 := reach3_step (st3_jumpdest E b (inOrder.map (inWordOf v) ++ R) mem rds m hj)
  obtain ⟨m1, s1⟩ := reach3_segP E _ hok (b + 1) _ mem rds m _ _ (by rw [hbytes]; exact hc) hfull
  rw [hlen] at s1
  have s2 := reach3_step (st3_return E (b + 1 + 6125) 32 2048 (st' ++ R) mem' rds m1 (by
    rw [show b + 1 + 6125 = b + 6126 by omega]; exact hr))
  exact ⟨readMem mem' 32 2048, _, reach3_trans s0 (reach3_trans s1 s2), blockOK_of_words u mem' hout⟩

end MLDSA.KS.Deep
