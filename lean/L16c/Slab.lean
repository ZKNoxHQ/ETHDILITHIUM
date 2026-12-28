/- SPDX-License-Identifier: MIT
   L16c: **the key contract of DFS44G3 (inline form) computes L16a's word-level `slabOut`**, for every key.

   `slab_returns`: for any constants C (the 1280 PUSH28 of the template), calldata and initial memory, the
   program (`slabProg` with C) returns 8192 bytes whose word 64 i + idx (at 2048 i + 32 idx) is
   `S16a.slabOut E C i idx`, E j n the calldata word at 2048 j + 32 n (the forward output E_n of column j). -/
import L16c.SlabCheck
import MLDSA.KS.Inv.Read
set_option autoImplicit false

namespace L16c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Deep MLDSA.KS.Inv

/-- The environment of a class: calldata words, the words of its initial memory, the key. -/
def envOf (C : Nat → Nat → Nat → Nat) (cd : Nat → UInt8) (M : Nat → Nat) : Env :=
  ⟨fun _ => 0, cdword cd, wordAt M, C⟩

def clsSto (c : Nat) : List (Nat × Ex) :=
  match symRun ⟨resSt, []⟩ (slabCls c) with
  | some s => s.sto
  | none => []

theorem cls_spec (c : Nat) (hc : c < 8) : ∃ s : SS, symRun ⟨resSt, []⟩ (slabCls c) = some s ∧
    listEqC s.st resSt = true ∧ stoOK c s.sto = true ∧ clsSto c = s.sto := by
  have h := cls_ok c hc
  unfold clsOK at h
  unfold clsSto
  cases hs : symRun ⟨resSt, []⟩ (slabCls c) with
  | none => rw [hs] at h; cases h
  | some s =>
    rw [hs] at h
    simp only [Bool.and_eq_true] at h
    exact ⟨s, rfl, h.1, h.2, rfl⟩

theorem resSt_eval (V : Env) : resSt.map (Ex.eval V) = resVals := by
  simp only [resSt, List.map_map]; rfl

/-- Memory after class c from M. -/
def stepM (C : Nat → Nat → Nat → Nat) (cd : Nat → UInt8) (c : Nat) (M : Nat → Nat) : Nat → Nat :=
  mstoreAll M (stoV (envOf C cd M) (clsSto c))

theorem run_cls (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (c : Nat) (hc : c < 8) (M : Nat → Nat) :
    runP cd ((slabCls c).map (TI.inst C)) (.running ⟨resVals, M⟩) = .running ⟨resVals, stepM C cd c M⟩ := by
  obtain ⟨s, hs, hst, _, hsto⟩ := cls_spec c hc
  have h : runP cd ((slabCls c).map (TI.inst C)) (conc (envOf C cd M) M ⟨resSt, []⟩) = conc (envOf C cd M) M s :=
    symRun_sound cd (envOf C cd M) M (fun _ => rfl) (fun _ => rfl) (slabCls c) _ s hs
  have e0 : conc (envOf C cd M) M ⟨resSt, []⟩ = .running ⟨resVals, M⟩ := by
    simp only [conc, resSt_eval]; rfl
  rw [e0] at h
  rw [h]
  simp only [conc, stepM, hsto]
  rw [listEqC_sound _ _ _ hst, resSt_eval]

theorem run_pre (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (M : Nat → Nat) :
    runP cd (slabPre.map (TI.inst C)) (.running ⟨[], M⟩) = .running ⟨resVals, M⟩ := by
  have hp : preOK = true := pre_ok
  unfold preOK at hp
  cases hs : symRun ⟨[], []⟩ slabPre with
  | none => rw [hs] at hp; cases hp
  | some s =>
    rw [hs] at hp
    simp only [Bool.and_eq_true] at hp
    have h : runP cd (slabPre.map (TI.inst C)) (conc (envOf C cd M) M ⟨[], []⟩) = conc (envOf C cd M) M s :=
      symRun_sound cd (envOf C cd M) M (fun _ => rfl) (fun _ => rfl) slabPre _ s hs
    have e0 : conc (envOf C cd M) M ⟨[], []⟩ = .running ⟨[], M⟩ := rfl
    rw [e0] at h
    rw [h]
    obtain ⟨st, sto⟩ := s
    simp only at hp
    have hsto : sto = [] := List.isEmpty_iff.mp hp.2
    subst hsto
    simp only [conc]
    rw [listEqC_sound _ _ _ hp.1, resSt_eval]
    rfl

/-- Memory after the classes 0 .. k - 1. -/
def memAfter (C : Nat → Nat → Nat → Nat) (cd : Nat → UInt8) (m : Nat → Nat) : Nat → Nat → Nat
  | 0 => m
  | k + 1 => stepM C cd k (memAfter C cd m k)

theorem run_end (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (M : Nat → Nat) :
    runP cd (slabEnd.map (TI.inst C)) (.running ⟨resVals, M⟩) =
      .returned ((List.range 8192).map fun i => M (0 + i)) := rfl

theorem run_slab (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) :
    runP cd (slabProg.map (TI.inst C)) (.running ⟨[], m⟩) =
      .returned ((List.range 8192).map fun i => memAfter C cd m 8 (0 + i)) := by
  simp only [slabProg, List.map_append, runP_append]
  rw [run_pre]
  rw [show slabC0 = slabCls 0 from rfl, run_cls cd C 0 (by decide)]
  rw [show slabC1 = slabCls 1 from rfl, run_cls cd C 1 (by decide)]
  rw [show slabC2 = slabCls 2 from rfl, run_cls cd C 2 (by decide)]
  rw [show slabC3 = slabCls 3 from rfl, run_cls cd C 3 (by decide)]
  rw [show slabC4 = slabCls 4 from rfl, run_cls cd C 4 (by decide)]
  rw [show slabC5 = slabCls 5 from rfl, run_cls cd C 5 (by decide)]
  rw [show slabC6 = slabCls 6 from rfl, run_cls cd C 6 (by decide)]
  rw [show slabC7 = slabCls 7 from rfl, run_cls cd C 7 (by decide)]
  rw [run_end]
  rfl

/-! Reading the words back. -/

theorem lastVal_cases (L : List (Nat × Nat)) (b v : Nat) (hall : ∀ p ∈ L, p.1 = b → p.2 % 2^256 = v) :
    ∀ d, lastVal L b d = v ∨ (lastVal L b d = d ∧ ∀ p ∈ L, p.1 ≠ b) := by
  induction L with
  | nil => intro d; right; exact ⟨rfl, fun _ h => absurd h List.not_mem_nil⟩
  | cons p L ih =>
    intro d
    have e : lastVal (p :: L) b d = lastVal L b (if p.1 = b then p.2 % 2^256 else d) := rfl
    rw [e]
    have ih' := ih (fun r hr => hall r (List.mem_cons_of_mem _ hr))
    by_cases hp : p.1 = b
    · rw [if_pos hp]
      rcases ih' (p.2 % 2^256) with h | ⟨h, _⟩
      · left; exact h
      · left; rw [h]; exact hall p List.mem_cons_self hp
    · rw [if_neg hp]
      rcases ih' d with h | ⟨h, h2⟩
      · left; exact h
      · right
        refine ⟨h, fun r hr => ?_⟩
        rcases List.mem_cons.mp hr with rfl | hr
        · exact hp
        · exact h2 r hr

theorem lastVal_eq (L : List (Nat × Nat)) (b v d : Nat) (hall : ∀ p ∈ L, p.1 = b → p.2 % 2^256 = v)
    (hex : ∃ p ∈ L, p.1 = b) : lastVal L b d = v := by
  rcases lastVal_cases L b v hall d with h | ⟨_, h2⟩
  · exact h
  · obtain ⟨p, hp, hb⟩ := hex; exact absurd hb (h2 p hp)

theorem lastVal_none (L : List (Nat × Nat)) (b : Nat) (h : ∀ p ∈ L, p.1 ≠ b) : ∀ d, lastVal L b d = d := by
  induction L with
  | nil => intro d; rfl
  | cons p L ih =>
    intro d
    have e : lastVal (p :: L) b d = lastVal L b (if p.1 = b then p.2 % 2^256 else d) := rfl
    rw [e, if_neg (h p List.mem_cons_self)]
    exact ih (fun r hr => h r (List.mem_cons_of_mem _ hr)) d

theorem phaseU_lt (x : Nat) : S16a.phaseU x < 2 ^ 256 := by
  unfold S16a.phaseU
  have h1 : S16a.LOU < 2 ^ 256 := by unfold S16a.LOU S16a.LOW S16a.ONES S16a.B; decide
  exact Nat.lt_of_le_of_lt Nat.and_le_right h1

theorem slabOut_lt (E : Nat → Nat → Nat) (C : Nat → Nat → Nat → Nat) (i idx : Nat) :
    S16a.slabOut E C i idx < 2 ^ 256 := phaseU_lt _

/-- E_(j, n): the calldata word at 2048 j + 32 n. -/
def Ecall (cd : Nat → UInt8) (j n : Nat) : Nat := cdword cd (2048 * j + 32 * n)

theorem read_cls (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (c : Nat) (hc : c < 8) (M : Nat → Nat) (a : Nat)
    (ha : a % 32 = 0) :
    wordAt (stepM C cd c M) a =
      if a < 8192 ∧ a % 2048 / 32 % 8 = c then S16a.slabOut (Ecall cd) C (a / 2048) (a % 2048 / 32)
      else wordAt M a := by
  obtain ⟨s, _, _, hok, hsto⟩ := cls_spec c hc
  unfold stoOK at hok
  simp only [Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at hok
  obtain ⟨h1, h2⟩ := hok
  unfold stepM
  rw [hsto]
  have hal : ∀ p ∈ stoV (envOf C cd M) s.sto, p.1 % 32 = a % 32 := by
    intro p hp
    unfold stoV at hp
    obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hp
    have := (h1 q (List.mem_reverse.mp hq)).1
    rw [ha]; exact this.1
  rw [read_aligned _ _ a hal]
  split
  · rename_i hcond
    apply lastVal_eq
    · intro p hp hpa
      unfold stoV at hp
      obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hp
      have hq2 := (h1 q (List.mem_reverse.mp hq)).2
      simp only at hpa ⊢
      rw [eqC_sound _ _ _ hq2, slabOutE_eval, hpa]
      exact Nat.mod_eq_of_lt (slabOut_lt _ _ _ _)
    · have hi := h2 (8 * (a / 2048) + a % 2048 / 32 / 8) (List.mem_range.mpr (by omega))
      obtain ⟨q, hq, hqa⟩ := List.any_eq_true.mp hi
      refine ⟨(q.1, q.2.eval (envOf C cd M)), ?_, ?_⟩
      · unfold stoV; exact List.mem_map.mpr ⟨q, List.mem_reverse.mpr hq, rfl⟩
      · simp only [beq_iff_eq] at hqa
        rw [hqa]; unfold addrOf; omega
  · rename_i hcond
    refine lastVal_none _ a ?_ _
    intro p hp hpa
    unfold stoV at hp
    obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hp
    have := (h1 q (List.mem_reverse.mp hq)).1
    simp only at hpa
    exact hcond ⟨by omega, by rw [← hpa]; exact this.2.2⟩

theorem read_after (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (a : Nat) (ha : a % 32 = 0)
    (hlt : a < 8192) : ∀ k, a % 2048 / 32 % 8 < k → k ≤ 8 →
      wordAt (memAfter C cd m k) a = S16a.slabOut (Ecall cd) C (a / 2048) (a % 2048 / 32) := by
  intro k
  induction k with
  | zero => intro h; omega
  | succ k ih =>
    intro h1 h2
    show wordAt (stepM C cd k (memAfter C cd m k)) a = _
    rw [read_cls cd C k (by omega) _ a ha]
    by_cases hk : a % 2048 / 32 % 8 = k
    · rw [if_pos ⟨hlt, hk⟩]
    · rw [if_neg (fun h => hk h.2)]
      exact ih (by omega) (by omega)

/-- **The key contract template, inline form.** For any constants C, calldata cd and initial memory m, the
    program returns 8192 bytes; word idx of row i (bytes 2048 i + 32 idx ..) is `slabOut E C i idx` of L16a,
    E j n the calldata word at 2048 j + 32 n. -/
theorem slab_returns (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) :
    ∃ out : List Nat, runP cd (slabProg.map (TI.inst C)) (.running ⟨[], m⟩) = .returned out ∧
      out.length = 8192 ∧ ∀ i idx, i < 4 → idx < 64 →
        wordAt (fun a => out.getD a 0) (2048 * i + 32 * idx) = S16a.slabOut (Ecall cd) C i idx := by
  refine ⟨_, run_slab cd C m, by simp, ?_⟩
  intro i idx hi hidx
  have e1 : wordAt (fun a => ((List.range 8192).map fun j => memAfter C cd m 8 (0 + j)).getD a 0) (2048 * i + 32 * idx) =
      wordAt (memAfter C cd m 8) (2048 * i + 32 * idx) := by
    rw [wordAt_eq, wordAt_eq]
    apply wordN_congr
    intro k hk
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
    simp
  rw [e1, read_after cd C m _ (by omega) (by omega) 8 (by omega) (by omega)]
  congr 1
  · omega
  · omega

end L16c
