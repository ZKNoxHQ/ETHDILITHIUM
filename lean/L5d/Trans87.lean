/- SPDX-License-Identifier: MIT
   The transform of the ML-DSA-87 inverse kernel (engine87) computes the same
   64 words of the last layers as the 65 kernel.

   Both transforms run symbolically against one table of nodes (L5d.Sym*): the
   65 one (preOps ++ colOpsAll) and the 87 one (trs87, after the header).
   Where the 87 run leaves a column word in memory, the 65 run leaves the
   same symbolic value, in memory or on the stack (slots_ok). The 65 run is
   known (Inv.cols_run), so the 87 memory holds colWord (uu y) c j at
   slotAddr j c (trs87_run). -/
import L5d.SymTab
import L5d.Sym65_0
import L5d.Sym65_1
import L5d.Sym65_2
import L5d.Sym65_3
import L5d.Sym87_0
import L5d.Sym87_1
import L5d.Sym87_2
import L5d.Sym87_3
import MLDSA.KS.Inv.Kernel

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

theorem chain_step (T : List Nd) (hT : tabOk T = true) (cd : Nat → UInt8) (L : List Op) (st0 : State)
    (a n : Nat) (s s' : SS) (c : List Nat) (st : State)
    (h1 : run cd (L.take a) (.running st0) = .running st) (hI : SInv T cd s st)
    (h2 : srun T ((L.drop a).take n) (s, c) = some (s', [])) :
    ∃ st', run cd (L.take (a + n)) (.running st0) = .running st' ∧ SInv T cd s' st' := by
  obtain ⟨st', h3, hI'⟩ := srun_sound T hT cd _ s c st (s', []) hI h2
  refine ⟨st', ?_, hI'⟩
  rw [List.take_add, run_append, h1]
  exact h3

theorem chain4 (cd : Nat → UInt8) (L : List Op) (snap : List SS) (cert : List (List Nat)) (st0 : State)
    (hI0 : SInv symT cd (snap.getD 0 ⟨[], []⟩) st0) (hL : L.length ≤ chunk * 4)
    (h0 : srun symT ((L.drop (chunk * 0)).take chunk) (snap.getD 0 ⟨[], []⟩, cert.getD 0 []) =
      some (snap.getD 1 ⟨[], []⟩, []))
    (h1 : srun symT ((L.drop (chunk * 1)).take chunk) (snap.getD 1 ⟨[], []⟩, cert.getD 1 []) =
      some (snap.getD 2 ⟨[], []⟩, []))
    (h2 : srun symT ((L.drop (chunk * 2)).take chunk) (snap.getD 2 ⟨[], []⟩, cert.getD 2 []) =
      some (snap.getD 3 ⟨[], []⟩, []))
    (h3 : srun symT ((L.drop (chunk * 3)).take chunk) (snap.getD 3 ⟨[], []⟩, cert.getD 3 []) =
      some (snap.getD 4 ⟨[], []⟩, [])) :
    ∃ st, run cd L (.running st0) = .running st ∧ SInv symT cd (snap.getD 4 ⟨[], []⟩) st := by
  have e0 : run cd (L.take (chunk * 0)) (.running st0) = .running st0 := by simp [run]
  obtain ⟨s1, r1, i1⟩ := chain_step symT symT_ok cd L st0 _ chunk _ _ _ st0 e0 hI0 h0
  rw [show chunk * 0 + chunk = chunk * 1 by omega] at r1
  obtain ⟨s2, r2, i2⟩ := chain_step symT symT_ok cd L st0 _ chunk _ _ _ s1 r1 i1 h1
  rw [show chunk * 1 + chunk = chunk * 2 by omega] at r2
  obtain ⟨s3, r3, i3⟩ := chain_step symT symT_ok cd L st0 _ chunk _ _ _ s2 r2 i2 h2
  rw [show chunk * 2 + chunk = chunk * 3 by omega] at r3
  obtain ⟨s4, r4, i4⟩ := chain_step symT symT_ok cd L st0 _ chunk _ _ _ s3 r3 i3 h3
  refine ⟨s4, ?_, i4⟩
  rw [List.take_of_length_le (by unfold chunk at hL ⊢; omega)] at r4
  exact r4

set_option maxRecDepth 100000 in
theorem len65 : (preOps ++ colOpsAll).length ≤ chunk * 4 := by decide +kernel

set_option maxRecDepth 100000 in
theorem len87 : trs87.length ≤ chunk * 4 := by decide +kernel

theorem fin65_eq : snap65.getD 4 ⟨[], []⟩ = fin65 := by decide +kernel
theorem fin87_eq : snap87.getD 4 ⟨[], []⟩ = fin87 := by decide +kernel

theorem sym65 (cd : Nat → UInt8) (M : Nat → Nat) :
    ∃ st, run cd (preOps ++ colOpsAll) (.running ⟨[], M⟩) = .running st ∧ SInv symT cd fin65 st := by
  have hI : SInv symT cd (snap65.getD 0 ⟨[], []⟩) ⟨[], M⟩ :=
    ⟨rfl, fun v hv => by simp [snap65] at hv, fun a v h => by simp [snap65, mlook] at h⟩
  rw [← fin65_eq]
  exact chain4 cd _ snap65 cert65 ⟨[], M⟩ hI len65 run65_0 run65_1 run65_2 run65_3

set_option maxRecDepth 100000 in
theorem hdr_ok : (hdrStk87.all fun v => decide (v < 2^256)) = true ∧ snap87.getD 0 ⟨[], []⟩ = ⟨hdrStk87.map SV.c, []⟩ := by
  decide +kernel

theorem sym87 (cd : Nat → UInt8) (M : Nat → Nat) :
    ∃ st, run cd trs87 (.running ⟨hdrStk87, M⟩) = .running st ∧ SInv symT cd fin87 st := by
  have hI : SInv symT cd (snap87.getD 0 ⟨[], []⟩) ⟨hdrStk87, M⟩ := by
    rw [hdr_ok.2]
    refine ⟨?_, ?_, fun a v h => by simp [mlook] at h⟩
    · simp only [List.map_map]
      conv => lhs; rw [← List.map_id hdrStk87]
      rfl
    · intro v hv
      simp only [List.mem_map] at hv
      obtain ⟨x, hx, rfl⟩ := hv
      have := List.all_eq_true.mp hdr_ok.1 x hx
      simpa [svOk] using this
  rw [← fin87_eq]
  exact chain4 cd _ snap87 cert87 _ hI len87 run87_0 run87_1 run87_2 run87_3

/-- The symbolic value of column word (c, j) = (k mod 8, k / 8) at the end of the 65 transform. -/
def col65 (k : Nat) : Option SV :=
  if k % 8 = 2 ∧ k / 8 = 3 then fin65.stk[0]?
  else if k % 8 = 2 ∧ k / 8 = 5 then fin65.stk[1]?
  else mlook fin65.mem (slotAddr (k / 8) (k % 8))

set_option maxRecDepth 100000 in
theorem slots_ok : (List.range 64).all (fun k =>
    (mlook fin87.mem (slotAddr (k / 8) (k % 8))).isSome && mlook fin87.mem (slotAddr (k / 8) (k % 8)) == col65 k) = true := by
  decide +kernel

theorem fin65_stk : ∃ a b r, fin65.stk = a :: b :: r := ⟨_, _, _, rfl⟩

theorem col65_den (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (k : Nat) (hk : k < 64) (v : SV)
    (hv : col65 k = some v) : den symT cd v = colWord (uu y) (k % 8) (k / 8) := by
  obtain ⟨st, hr, hs, -, hm⟩ := sym65 cd (fun _ => 0)
  rw [cols_run cd y h (fun _ => 0)] at hr
  cases hr
  simp only [] at hs hm
  unfold col65 at hv
  obtain ⟨a, b, r, hab⟩ := fin65_stk
  rw [hab] at hv hs
  simp only [List.map_cons, List.cons.injEq] at hs
  split at hv
  · rename_i h23
    simp only [List.getElem?_cons_zero, Option.some.injEq] at hv
    subst hv
    rw [← hs.1, h23.1, h23.2]
  · split at hv
    · rename_i _ h25
      simp only [List.getElem?_cons_succ, List.getElem?_cons_zero, Option.some.injEq] at hv
      subst hv
      rw [← hs.2.1, h25.1, h25.2]
    · rename_i h23 h25
      obtain ⟨-, -, hw⟩ := hm _ v hv
      rw [← hw]
      exact memCols_get y _ _ _ (Nat.mod_lt _ (by decide)) (by omega) (by omega)

/-- The 87 transform from the header stack: every column word in memory at its slot. -/
theorem trs87_run (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (M : Nat → Nat) :
    ∃ st mem, run cd trs87 (.running ⟨hdrStk87, M⟩) = .running ⟨st, mem⟩ ∧
      st = fin87.stk.map (den symT cd) ∧
      ∀ c j, c < 8 → j < 8 → wordAt mem (slotAddr j c) = colWord (uu y) c j := by
  obtain ⟨⟨st, mem⟩, hr, hs, -, hm⟩ := sym87 cd M
  refine ⟨st, mem, hr, hs, ?_⟩
  intro c j hc hj
  have hk := List.all_eq_true.mp slots_ok (8 * j + c) (List.mem_range.mpr (by omega))
  rw [show (8 * j + c) / 8 = j by omega, show (8 * j + c) % 8 = c by omega] at hk
  simp only [Bool.and_eq_true, beq_iff_eq] at hk
  obtain ⟨hs1, he⟩ := hk
  cases hl : mlook fin87.mem (slotAddr j c) with
  | none => rw [hl] at hs1; cases hs1
  | some v =>
    rw [hl] at he
    obtain ⟨-, -, hw⟩ := hm _ v hl
    rw [hw]
    have := col65_den cd y h (8 * j + c) (by omega) v he.symm
    rwa [show (8 * j + c) / 8 = j by omega, show (8 * j + c) % 8 = c by omega] at this

end MLDSA.KS.L5d
