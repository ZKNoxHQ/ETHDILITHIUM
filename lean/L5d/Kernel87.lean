/- SPDX-License-Identifier: MIT
   The ML-DSA-87 inverse kernel as inlined in DFQ87X2 (tail/kernels.py,
   inverse_inline(87, rows)): the header hdr87 (with its two NOT), then the
   transform and the tail with every CALLDATALOAD of a row word turned into an
   MLOAD at the row word of the host (rows87), the hint mask staying at 2072.

   body87_run: in calldata form, from the header stack, the kernel writes the
   128 bytes w1Byte of the 65 kernel at [0, 128).
   inl_row87: the inlined code on a host memory whose row words hold the
   lanes y keeps memory from 2072 on and writes Noble's w1 bytes (Inv.w1Bytes)
   at [0, 128). -/
import L5d.Trans87
import L5d.Tail87Spec
import MLDSA.KS.Inv.Row

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

def tailBody87 : List Op := tail87.take (tail87.length - 3)

set_option maxRecDepth 100000 in
theorem tail87_split : tail87 = tailBody87 ++ [.push 1 128, .push 0 0, .ret] := by decide +kernel

/-- The kernel after its header, in calldata form, without its RETURN. -/
def body87 : List Op := trs87 ++ tailBody87

def rows87 (zs n : Nat) : Nat := zs + rowOff87.getD n 0

def rowF87 (zs a : Nat) : Nat := if a = 2072 then 2072 else rows87 zs ((a - 24) / 32)

def inl87 (zs : Nat) : List Op := hdr87 ++ inl (rowF87 zs) body87

set_option maxRecDepth 100000 in
theorem inl87_bytesB : eqNL ((assemble (inl87 ZS87)).map UInt8.toNat) inlB87 = true := by decide +kernel

theorem inl87_bytes : (assemble (inl87 ZS87)).map UInt8.toNat = inlB87 := eqNL_eq _ _ inl87_bytesB

set_option maxRecDepth 100000 in
theorem okB_body87 : okB body87 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem loads_body87 : (loadsOf body87).all loadOK = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem len_body87 : body87.foldl (fun n op => lenOp op n) 13 = 35 ∧ hdrStk87.length = 13 := by decide +kernel

set_option maxRecDepth 100000 in
theorem noret_body87 : body87.all (fun op => op != .ret) = true := by decide +kernel

/-- The kernel in calldata form: the w1 bytes of the 65 kernel at [0, 128). -/
theorem body87_run (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (M : Nat → Nat) (hM : ∀ a, M a < 256) :
    ∃ s : State, run cd body87 (.running ⟨hdrStk87, M⟩) = .running s ∧
      ∀ b, b < 128 → s.mem b = w1Byte y (cdword cd 2072) b := by
  obtain ⟨st, mem, hr, hs, hw⟩ := trs87_run cd y h M
  have hb : ∀ a, mem a < 256 := run_bytes cd trs87 hdrStk87 M hM ⟨st, mem⟩ hr
  have ht := tail87_spec cd y mem hb hw
  rw [← hs, tail87_split, run_append] at ht
  have hnr : ∀ op ∈ tailBody87, op ≠ .ret := by
    intro op ho e
    have := List.all_eq_true.mp noret_body87 op (by unfold body87; simp [ho])
    rw [e] at this; simp at this
  rcases run_noret cd tailBody87 hnr ⟨st, mem⟩ with hf | ⟨s, hs'⟩
  · rw [hf, run_failed] at ht; cases ht
  · refine ⟨s, ?_, ?_⟩
    · unfold body87; rw [run_append, hr]; exact hs'
    · rw [hs'] at ht
      have hout : (List.range 128).map (fun i => s.mem (0 + i)) =
          (List.range 128).map fun b => w1Byte y (cdword cd 2072) b := by
        simp only [run, List.foldl, step] at ht
        exact Result.returned.inj ht
      intro b hb'
      have := congrArg (fun L => L.getD b 0) hout
      simp only [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hb', Option.map_some,
        Option.getD_some, Nat.zero_add] at this
      exact this

/-! Calldata standing for the host memory. -/

def relocA87 (zs x : Nat) : Nat := if 24 ≤ x ∧ x < 2072 then rows87 zs ((x - 24) / 32) + (x - 24) % 32 else x

def cdOf87 (zs : Nat) (M : Nat → Nat) : Nat → UInt8 := fun x => UInt8.ofNat (M (relocA87 zs x))

theorem cdOf87_word (zs : Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) (n : Nat) (hn : n < 64) :
    cdword (cdOf87 zs M) (24 + 32 * n) = wordAt M (rows87 zs n) := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_shift
  intro i hi
  simp only [cdOf87, u8, relocA87]
  rw [if_pos (by omega), show (24 + 32 * n + i - 24) / 32 = n by omega,
    show (24 + 32 * n + i - 24) % 32 = i by omega, Nat.mod_eq_of_lt (hM _)]

theorem cdOf87_mask (zs : Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) : cdword (cdOf87 zs M) 2072 = wordAt M 2072 := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  simp only [cdOf87, u8, relocA87]
  rw [if_neg (by omega), Nat.mod_eq_of_lt (hM _)]

theorem rows87_ge (zs n : Nat) (hz : 2072 ≤ zs) : 2072 ≤ rows87 zs n := by unfold rows87; omega

/-- The inlined 87 kernel after its header, on a row of the host memory. -/
theorem inl_row87 (zs : Nat) (hz : 2072 ≤ zs) (cd' : Nat → UInt8) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rows87 zs n) = pk (y n 0) (y n 1) (y n 2) (y n 3)) (S : List Nat) :
    ∃ st mem', st.length = 35 ∧ run cd' (inl (rowF87 zs) body87) (.running ⟨hdrStk87 ++ S, M⟩) = .running ⟨st ++ S, mem'⟩ ∧
      Fixed M mem' ∧ (∀ a, mem' a < 256) ∧ (List.range 128).map mem' = w1Bytes y (wordAt M 2072) := by
  let cd := cdOf87 zs M
  have hcd : CdIn cd y := ⟨hy, fun n hn => by rw [cdOf87_word zs M hM n hn, hrow n hn]⟩
  have hl : ∀ a ∈ loadsOf body87, wordAt M (rowF87 zs a) = cdword cd a ∧ 2072 ≤ rowF87 zs a := by
    intro a ha
    have h := List.all_eq_true.mp loads_body87 a ha
    unfold loadOK at h
    simp only [Bool.or_eq_true, beq_iff_eq, Bool.and_eq_true, decide_eq_true_eq] at h
    rcases h with rfl | ⟨⟨h1, h2⟩, h3⟩
    · exact ⟨(cdOf87_mask zs M hM).symm, by simp [rowF87]⟩
    · have hn : a = 24 + 32 * ((a - 24) / 32) := by omega
      have hr : rowF87 zs a = rows87 zs ((a - 24) / 32) := by unfold rowF87; rw [if_neg (by omega)]
      refine ⟨?_, by rw [hr]; exact rows87_ge zs _ hz⟩
      rw [hr, hn, cdOf87_word zs M hM _ (by omega)]
      rw [show (24 + 32 * ((a - 24) / 32) - 24) / 32 = (a - 24) / 32 by omega]
  have htr := inl_run cd cd' (rowF87 zs) M body87.length body87 (Nat.le_refl _) okB_body87 hl (hdrStk87 ++ S) M
    (fun _ _ => rfl)
  obtain ⟨s, hs, hw⟩ := body87_run cd y hcd M hM
  have hlen : s.stack.length = 35 := by
    rw [run_len cd body87 hdrStk87 M s hs, len_body87.2]; exact len_body87.1
  have hfix : Fixed M s.mem := okB_fixed cd M body87.length body87 (Nat.le_refl _) okB_body87 hdrStk87 M
    (fun _ _ => rfl) s.stack s.mem hs
  have hext := run_ext cd body87 hdrStk87 S M s.stack s.mem hs
  refine ⟨s.stack, s.mem, hlen, ?_, hfix, run_bytes cd body87 hdrStk87 M hM s hs, ?_⟩
  · rw [htr]; exact hext
  · unfold w1Bytes
    rw [← w1_noble y hy, List.map_map]
    apply List.map_congr_left
    intro b hb
    have hb' := hw b (List.mem_range.mp hb)
    simp only [Function.comp, u8]
    rw [hb', cdOf87_mask zs M hM]
    have := nibK_lt y (wordAt M 2072) (2 * b); have := nibK_lt y (wordAt M 2072) (2 * b + 1)
    unfold w1Byte
    omega

end MLDSA.KS.L5d
