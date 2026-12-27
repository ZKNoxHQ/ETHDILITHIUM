/- SPDX-License-Identifier: MIT
   What the ML-DSA-44 slab terminal returns: the Z words of its records,
   read back from its final memory, given the forward kernel interface on
   its five inputs (four responses and the challenge).

   The lanes are those of the 65 terminal (same moduli, same multipliers,
   same loads and store offsets), so the arithmetic of Q/TermSpec applies
   unchanged (`QTerm.zLanes_val`); only the store sequence and the record
   size (136 bytes) differ. Lane j of the Z word of coefficient k is
   2^j·phi k times the NTT coefficient k of forward input j, input 4 being
   the challenge. -/
import L5.Term44
import L5.TSpec

set_option autoImplicit false

namespace MLDSA.KS.QT44
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Term (root sigma bound inOff inWord tvq lane)
open MLDSA.KS.QTerm (zOff md kT kP uSum zLanes zLanes_val kron49 gainZ phi ktOK ktOK_all uSum_mod nmul_cong
  cdword_lt256 word_small cdword_shift2 range_split)
open MLDSA.KS.L5 (ForwardOutN term_transformN)
open MLDSA.KS.Q (cdOfL runCode runCode_of)

theorem wmulmod_comm (a b m : Nat) : wmulmod a b m = wmulmod b a m := by
  unfold wmulmod; rw [Nat.mul_comm]

def relOffs : List Nat :=
  [0, 8, 14, 20, 26, 32, 40, 46, 52, 58, 64, 72, 78, 84, 90, 96, 104, 110, 116, 122]

theorem relStores_offs (K w : Nat → Nat) (m : Nat → Nat) :
    (relStores K w m).map (·.1) = relOffs := rfl

theorem later_addr (cd : Nat → UInt8) (n : Nat) (X : List Nat) (hX : ∀ x ∈ X, n < x) (p : Nat × Nat)
    (hp : p ∈ allStores cd X) : recA n + 136 ≤ p.1 := by
  simp only [allStores, List.mem_flatMap] at hp
  obtain ⟨n', hn', h⟩ := hp
  simp only [stores, List.mem_map] at h
  obtain ⟨y, _, rfl⟩ := h
  have := hX n' hn'
  show recA n + 136 ≤ recA n' + y.1
  unfold recA; omega

/-- Bytes [o, o + k) of record n, from the store (a, V) that covers them last. -/
theorem read_rec (cd : Nat → UInt8) (n : Nat) (hn : n < 64) (i o k a V : Nat)
    (hc : covers relOffs i o k = true) (hok : o + k ≤ 136)
    (hget : (relStores (kP n) (ldW cd n) md).getD i (0, 0) = (a, V)) :
    wordN k (termMem cd) (recA n + o) = V / 256 ^ (a + 32 - o - k) % 256 ^ k := by
  obtain ⟨X, hX, hgt⟩ := range_split n 64 hn
  unfold termMem
  rw [hX]
  have e : allStores cd (List.range n ++ n :: X) = allStores cd (List.range n) ++
      (relStores (kP n) (ldW cd n) md).map (fun p => (recA n + p.1, p.2)) ++
      allStores cd X := by
    simp only [allStores, List.flatMap_append, List.flatMap_cons, stores, List.append_assoc]
  rw [e]
  have h := read_idx (mstoreAll (fun _ => 0) (allStores cd (List.range n))) (recA n)
    (relStores (kP n) (ldW cd n) md) [] (allStores cd X) i o k
    (by rw [relStores_offs]; exact hc)
    (fun p hp => Or.inr (by have := later_addr cd n X hgt p hp; omega))
  rw [hget] at h
  rw [← h, List.nil_append, ← mstoreAll_append, ← List.append_assoc]

theorem zv_read (cd : Nat → UInt8) (n idx : Nat) (hn : n < 64) (hi : idx < 4) :
    wordN 32 (termMem cd) (zA n idx) = zLanes (kP n idx) (ldW cd n) := by
  rcases (show idx = 0 ∨ idx = 1 ∨ idx = 2 ∨ idx = 3 by omega) with rfl | rfl | rfl | rfl
  · show wordN 32 (termMem cd) (recA n + 64) = _
    rw [QTerm.z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 10 64 8 64 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 11 72 6 72 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 12 78 6 78 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 13 84 6 84 _ (by decide +kernel) (by decide) rfl
    have r4 := read_rec cd n hn 14 90 6 90 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3 r4
    rw [r0, r1, r2, r3, r4]
    unfold zLanes
    simp only [Nat.add_assoc, wmulmod_comm (ldW cd n 4)]
  · show wordN 32 (termMem cd) (recA n + 0) = _
    rw [QTerm.z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 0 0 8 0 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 1 8 6 8 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 2 14 6 14 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 3 20 6 20 _ (by decide +kernel) (by decide) rfl
    have r4 := read_rec cd n hn 4 26 6 26 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3 r4
    rw [r0, r1, r2, r3, r4]
    unfold zLanes
    simp only [Nat.add_assoc, wmulmod_comm (ldW cd n 4)]
  · show wordN 32 (termMem cd) (recA n + 96) = _
    rw [QTerm.z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 15 96 8 96 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 16 104 6 104 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 17 110 6 110 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 18 116 6 116 _ (by decide +kernel) (by decide) rfl
    have r4 := read_rec cd n hn 19 122 6 122 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3 r4
    rw [r0, r1, r2, r3, r4]
    unfold zLanes
    simp only [Nat.add_assoc]
  · show wordN 32 (termMem cd) (recA n + 32) = _
    rw [QTerm.z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 5 32 8 32 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 6 40 6 40 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 7 46 6 46 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 8 52 6 52 _ (by decide +kernel) (by decide) rfl
    have r4 := read_rec cd n hn 9 58 6 58 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3 r4
    rw [r0, r1, r2, r3, r4]
    unfold zLanes
    simp only [Nat.add_assoc, wmulmod_comm (ldW cd n 4)]

section
variable (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOutN 5 cd u)
include hf

theorem fw_small (n j : Nat) (hn : n < 64) (hj : j < 5) : inWord cd n j < 2^240 := by
  have chk := ktOK_all n hn
  simp only [ktOK, Bool.and_eq_true, decide_eq_true_eq] at chk
  exact word_small _ _ (cdword_lt256 cd _) (hf.bounded j n 3 hj hn (by decide)) chk.1

/-- The words loaded two bytes late are the forward words shifted by 16 bits. -/
theorem ldW_shift (n j : Nat) (hn : n < 64) (h1 : 1 ≤ j) (h4 : j ≤ 4) : ldW cd n j = inWord cd n j * 2^16 := by
  have hnext : cdword cd (inOff n j + 32) < 2^240 := by
    by_cases h : n < 63
    · have := fw_small cd u hf (n + 1) j (by omega) (by omega)
      rw [show inOff n j + 32 = inOff (n + 1) j by unfold inOff; omega]; exact this
    · by_cases hj : j < 4
      · have := fw_small cd u hf 0 (j + 1) (by omega) (by omega)
        rw [show inOff n j + 32 = inOff 0 (j + 1) by unfold inOff; omega]; exact this
      · have := hf.pad
        rw [show inOff n j + 32 = inOff 0 5 by unfold inOff; omega]; exact this
  have hs := cdword_shift2 cd (inOff n j) (fw_small cd u hf n j hn (by omega)) hnext
  rcases (show j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 by omega) with rfl | rfl | rfl | rfl <;> exact hs

end

/-- The values carried by the records of the 44 terminal: lane j of the Z
    word of coefficient k = 4n + idx is 2^j·phi k times coefficient k of the
    NTT of forward input j (responses 0 to 3, then the challenge). -/
theorem record_z (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOutN 5 cd u) (n idx : Nat)
    (hn : n < 64) (hi : idx < 4) :
    wordN 32 (termMem cd) (zA n idx) =
      kron49 (fun j => gainZ j * (phi (4*n + idx) * (transformE false (u j)).getD (4*n + idx) 0) % q) := by
  have chk := ktOK_all n hn
  simp only [ktOK, List.all_eq_true, List.mem_range, Bool.and_eq_true, decide_eq_true_eq] at chk
  obtain ⟨⟨hK, hlow⟩, _⟩ := chk.2 idx hi
  rw [zv_read cd n idx hn hi]
  show zLanes (16 * kT n idx) (ldW cd n) = _
  rw [zLanes_val (kT n idx) (bound n) (ldW cd n) (inWord cd n) hK hlow (fun j _ => cdword_lt256 cd _)
    (fun j hj l hl => hf.bounded j n l (by omega) hn hl) rfl
    (fun j h1 h4 => ldW_shift cd u hf n j hn h1 h4)]
  have key (j : Nat) (hj : j < 5) : (gainZ j * uSum (kT n idx) (inWord cd n j)) % 8380417 =
      gainZ j * (phi (4*n + idx) * (transformE false (u j)).getD (4*n + idx) 0) % q := by
    have h := uSum_mod n idx (inWord cd n j) hn hi (cdword_lt256 cd _)
      (fun l hl => hf.bounded j n l (by omega) hn hl)
    rw [term_transformN 5 cd u hf j n idx hj hn hi] at h
    exact nmul_cong _ _ _ h
  unfold kron49
  dsimp only
  rw [key 0 (by decide), key 1 (by decide), key 2 (by decide), key 3 (by decide), key 4 (by decide)]

/-- The terminal answers a call on input I with the 8,704 bytes of its records. -/
theorem term_out (I : List Nat) :
    runCode termImage I = some (termOut (cdOfL I)) :=
  runCode_of _ _ _ (term_exec _)

end MLDSA.KS.QT44
