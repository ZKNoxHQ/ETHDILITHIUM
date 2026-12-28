/- SPDX-License-Identifier: MIT
   L20e: memories whose cells are bytes only on the regions that the 800-byte sponge path reads: the transcript
   [160, 960) and the state [st, e) (`In8 st e`; e = st + 800 for the state, st + 936 with the padded block). The KS lemmas of the sponge (Host/Sponge)
   assume every cell is a byte; they are used on `cl8 st e M` (the memory with every other cell set to 0) and
   transported back with `A8` (equality on `In8`), under which every memory operation of the sponge is a
   congruence (as L20e/QRMem.lean for the refill routine). -/
import L20e.SRun

set_option autoImplicit false
set_option maxHeartbeats 400000

namespace L20e.S

section
variable {st e : Nat}
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host

/-- The cells that the sponge path reads: the transcript and the state with the padded block. -/
def In8 (st e x : Nat) : Prop := (160 ≤ x ∧ x < 960) ∨ (st ≤ x ∧ x < e)

/-- The cells of `In8` are bytes. -/
def B8 (st e : Nat) (M : Nat → Nat) : Prop := ∀ x, In8 st e x → M x < 256

/-- Two memories agree on `In8`. -/
def A8 (st e : Nat) (M N : Nat → Nat) : Prop := ∀ x, In8 st e x → M x = N x

/-- The memory with the cells outside `In8` cleared. -/
def cl8 (st e : Nat) (M : Nat → Nat) : Nat → Nat := fun x => if (160 ≤ x ∧ x < 960) ∨ (st ≤ x ∧ x < e) then M x else 0

theorem cl8_lt {M : Nat → Nat} (h : B8 st e M) : ∀ x, cl8 st e M x < 256 := by
  intro x
  unfold cl8
  split
  · exact h x ‹_›
  · decide

theorem a8_cl (M : Nat → Nat) : A8 st e M (cl8 st e M) := fun x hx =>
  (if_pos (show (160 ≤ x ∧ x < 960) ∨ (st ≤ x ∧ x < e) from hx)).symm

theorem a8_mstore {M N : Nat → Nat} (h : A8 st e M N) (a v : Nat) : A8 st e (mstore M a v) (mstore N a v) := by
  intro x hx
  unfold mstore
  split
  · rfl
  · exact h x hx

theorem a8_wm {M N : Nat → Nat} (h : A8 st e M N) (a : Nat) (o : List Nat) : A8 st e (writeMem M a o) (writeMem N a o) := by
  intro x hx
  unfold writeMem
  split
  · rfl
  · exact h x hx

theorem a8_word {M N : Nat → Nat} (h : A8 st e M N) {a : Nat} (ha : ∀ j, j < 32 → In8 st e (a + j)) : wordAt M a = wordAt N a :=
  Rec.wordAt_congr _ _ _ (fun j hj => h _ (ha j hj))

theorem a8_rm {M N : Nat → Nat} (h : A8 st e M N) {a n : Nat} (ha : ∀ j, j < n → In8 st e (a + j)) :
    readMem M a n = readMem N a n :=
  rm_ext _ _ _ _ _ (fun j hj => h _ (ha j hj))

theorem b8_of_a8 {M N : Nat → Nat} (h : A8 st e M N) (hN : ∀ x, N x < 256) : B8 st e M := fun x hx => by
  rw [h x hx]; exact hN x

theorem b8_mstore {M : Nat → Nat} (h : B8 st e M) (a v : Nat) : B8 st e (mstore M a v) := by
  intro x hx
  unfold mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · exact h x hx

theorem b8_wm {M : Nat → Nat} (h : B8 st e M) (a : Nat) (o : List Nat) (ho : ∀ v ∈ o, v < 256) : B8 st e (writeMem M a o) := by
  intro x hx
  unfold writeMem
  split
  · rename_i hh
    apply ho
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    exact List.getElem_mem _
  · exact h x hx

/-- The state words at st lie in `In8`. -/
theorem in8_st (j : Nat) (hj : st + j < e) : In8 st e (st + j) := Or.inr ⟨by omega, hj⟩

theorem in8_tx (ptr n j : Nat) (h1 : 160 ≤ ptr) (h2 : ptr + n ≤ 960) (hj : j < n) : In8 st e (ptr + j) :=
  Or.inl ⟨by omega, by omega⟩

theorem stAt_a8 (he : st + 800 ≤ e) {M N : Nat → Nat} (h : A8 st e M N) {S : Nat → Nat} (hS : StAt M st S) : StAt N st S :=
  stAt_frame M N st S hS (fun x h1 h2 => (h x (Or.inr ⟨h1, by omega⟩)).symm)

theorem stAt_read8 (he : st + 800 ≤ e) {M : Nat → Nat} (hM : B8 st e M) {S : Nat → Nat} (h : StAt M st S) :
    readMem M st 800 = encState S := by
  rw [a8_rm (a8_cl (st := st) (e := e) M) (fun j hj => in8_st j (by omega))]
  exact stAt_read _ (cl8_lt hM) st S (stAt_a8 he (a8_cl M) h)

theorem rm_getD_lt8 {M : Nat → Nat} (hM : B8 st e M) {a n : Nat} (ha : ∀ j, j < n → In8 st e (a + j)) (x : Nat) :
    (readMem M a n).getD x 0 < 256 := by
  rw [a8_rm (a8_cl M) ha]
  exact rm_getD_lt _ (cl8_lt hM) a n x

/-! The block XORed into the state. -/

theorem xor4_a8 {M N : Nat → Nat} (h : A8 st e M N) (p G : Nat) (hp : ∀ j, j < 128 → In8 st e (p + j)) :
    A8 st e (xor4 M p G) (xor4 N p G) := by
  unfold xor4
  have h1 := a8_mstore h p (wxor (wordAt N p) (wshr 192 G))
  rw [a8_word h (fun j hj => hp j (by omega))]
  generalize mstore M p (wxor (wordAt N p) (wshr 192 G)) = M1 at h1 ⊢
  generalize mstore N p (wxor (wordAt N p) (wshr 192 G)) = N1 at h1 ⊢
  rw [a8_word h1 (fun j hj => by rw [Nat.add_assoc]; exact hp _ (by omega))]
  have h2 := a8_mstore h1 (p + 32) (wxor (wordAt N1 (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff))
  generalize mstore M1 (p + 32) (wxor (wordAt N1 (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff)) = M2 at h2 ⊢
  generalize mstore N1 (p + 32) (wxor (wordAt N1 (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff)) = N2 at h2 ⊢
  rw [a8_word h2 (fun j hj => by rw [Nat.add_assoc]; exact hp _ (by omega))]
  have h3 := a8_mstore h2 (p + 64) (wxor (wordAt N2 (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff))
  generalize mstore M2 (p + 64) (wxor (wordAt N2 (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff)) = M3 at h3 ⊢
  generalize mstore N2 (p + 64) (wxor (wordAt N2 (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff)) = N3 at h3 ⊢
  rw [a8_word h3 (fun j hj => by rw [Nat.add_assoc]; exact hp _ (by omega))]
  exact a8_mstore h3 _ _

theorem blockMem_a8 (he : st + 800 ≤ e) {M N : Nat → Nat} (h : A8 st e M N) (ptr : Nat) (hp : ∀ j, j < 136 → In8 st e (ptr + j)) :
    A8 st e (blockMem M st ptr) (blockMem N st ptr) := by
  have hpw : ∀ k, k ≤ 104 → ∀ j, j < 32 → In8 st e (ptr + k + j) := fun k hk j hj => by
    rw [Nat.add_assoc]; exact hp _ (by omega)
  have hsw : ∀ k, k ≤ 512 → ∀ j, j < 128 → k + j < 544 → In8 st e (st + k + j) := fun k _ j _ hkj => by
    rw [Nat.add_assoc]; exact in8_st _ (by omega)
  unfold blockMem blockMem4
  rw [a8_word h (fun j hj => by simpa using hpw 0 (by omega) j hj)]
  have h1 := xor4_a8 h st (swar (wordAt N ptr)) (fun j hj => in8_st j (by omega))
  generalize xor4 M st (swar (wordAt N ptr)) = M1 at h1 ⊢
  generalize xor4 N st (swar (wordAt N ptr)) = N1 at h1 ⊢
  rw [a8_word h1 (hpw 32 (by omega))]
  have h2 := xor4_a8 h1 (st + 128) (swar (wordAt N1 (ptr + 32))) (fun j hj => hsw 128 (by omega) j hj (by omega))
  generalize xor4 M1 (st + 128) (swar (wordAt N1 (ptr + 32))) = M2 at h2 ⊢
  generalize xor4 N1 (st + 128) (swar (wordAt N1 (ptr + 32))) = N2 at h2 ⊢
  rw [a8_word h2 (hpw 64 (by omega))]
  have h3 := xor4_a8 h2 (st + 256) (swar (wordAt N2 (ptr + 64))) (fun j hj => hsw 256 (by omega) j hj (by omega))
  generalize xor4 M2 (st + 256) (swar (wordAt N2 (ptr + 64))) = M3 at h3 ⊢
  generalize xor4 N2 (st + 256) (swar (wordAt N2 (ptr + 64))) = N3 at h3 ⊢
  rw [a8_word h3 (hpw 96 (by omega))]
  have h4 := xor4_a8 h3 (st + 384) (swar (wordAt N3 (ptr + 96))) (fun j hj => hsw 384 (by omega) j hj (by omega))
  generalize xor4 M3 (st + 384) (swar (wordAt N3 (ptr + 96))) = M4 at h4 ⊢
  generalize xor4 N3 (st + 384) (swar (wordAt N3 (ptr + 96))) = N4 at h4 ⊢
  rw [a8_word h4 (fun j hj => hsw 512 (by omega) j (by omega) (by omega)), a8_word h4 (hpw 104 (by omega))]
  exact a8_mstore h4 _ _

theorem blockMem_frame (M : Nat → Nat) (st ptr x : Nat) (hx : x < st ∨ st + 544 ≤ x) : blockMem M st ptr x = M x := by
  unfold blockMem
  rw [Rec.mstore_out _ _ _ _ (by omega)]
  unfold blockMem4
  rw [xor4_out _ _ _ _ (by omega), xor4_out _ _ _ _ (by omega), xor4_out _ _ _ _ (by omega),
    xor4_out _ _ _ _ (by omega)]

/-- KS `xorblock_mem` on a memory whose cells are bytes on `In8` only (state at st). -/
theorem xorblock_mem8 (he : st + 800 ≤ e) (M : Nat → Nat) (hM : B8 st e M) (ptr : Nat) (hp : ∀ j, j < 136 → In8 st e (ptr + j))
    (hd : ptr + 136 ≤ st ∨ (st + 800) ≤ ptr) (S : Nat → Nat) (h : StAt M st S) (hS : ∀ i, S i < 2^64) :
    StAt (blockMem M st ptr) st (xorBlock S (readMem M ptr 136)) ∧ B8 st e (blockMem M st ptr) ∧
      (∀ x, x < st ∨ st + 544 ≤ x → blockMem M st ptr x = M x) := by
  have e0 := a8_cl (st := st) (e := e) M
  obtain ⟨k1, k2, -⟩ := xorblock_mem (cl8 st e M) (cl8_lt hM) st ptr S (stAt_a8 he e0 h) hS hd
  have eB := blockMem_a8 he e0 ptr hp
  rw [← a8_rm e0 hp] at k1
  exact ⟨stAt_a8 he (fun x hx => (eB x hx).symm) k1, b8_of_a8 eB k2, fun x hx => blockMem_frame M _ _ x hx⟩

/-! The padded block at st + 800: it covers [st + 800, st + 936), so the memory before it needs bytes on
    `In8 st (st + 800)` only. -/

theorem padMem_a8 {M N : Nat → Nat} (h : A8 st (st + 800) M N) (ptr len : Nat) (Z : List Nat) (hZl : Z.length = 136)
    (hp1 : 160 ≤ ptr) (hp2 : ptr + len ≤ 960) (hlen : len < 136) (hst : 960 ≤ st) :
    A8 st (st + 936) (padMem M (st + 800) ptr len Z) (padMem N (st + 800) ptr len Z) := by
  have h1 : A8 st (st + 936) (writeMem M (st + 800) Z) (writeMem N (st + 800) Z) := by
    intro x hx
    unfold writeMem
    split
    · rfl
    · rename_i hh
      rw [hZl] at hh
      exact h x (by unfold In8 at hx ⊢; omega)
  unfold padMem
  rw [a8_rm h1 (fun j hj => Or.inl ⟨by omega, by omega⟩)]
  have h2 := a8_wm (a8_wm h1 (st + 800) (readMem (writeMem N (st + 800) Z) ptr len)) (st + 800 + len) [31]
  rw [a8_word h2 (fun j hj => Or.inr ⟨by omega, by omega⟩)]
  exact a8_mstore h2 _ _

theorem pad_mem8 (M : Nat → Nat) (hM : B8 st (st + 800) M) (ptr len : Nat) (Z : List Nat) (hZl : Z.length = 136)
    (hZ : ∀ i, i < 136 → Z.getD i 0 = 0) (hlen : len < 136) (hp1 : 160 ≤ ptr) (hp2 : ptr + len ≤ 960) (hst : 960 ≤ st) :
    readMem (padMem M (st + 800) ptr len Z) (st + 800) 136 = padBlock (readMem M ptr len) ∧
    B8 st (st + 936) (padMem M (st + 800) ptr len Z) ∧
    (∀ x, x < (st + 800) ∨ (st + 800) + 136 ≤ x → padMem M (st + 800) ptr len Z x = M x) := by
  have e := padMem_a8 (a8_cl (st := st) (e := st + 800) M) ptr len Z hZl hp1 hp2 hlen hst
  obtain ⟨k1, k2, -⟩ := pad_mem (cl8 st (st + 800) M) (cl8_lt hM) (st + 800) ptr len Z hZl hZ hlen (Or.inl (by omega))
  refine ⟨?_, b8_of_a8 e k2, ?_⟩
  · rw [a8_rm e (fun j hj => Or.inr ⟨by omega, by omega⟩), k1,
      a8_rm (a8_cl (st := st) (e := st + 800) M) (fun j hj => Or.inl ⟨by omega, by omega⟩)]
  · intro x hx
    unfold padMem
    rw [Rec.mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by simp; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
      wm_out _ _ _ _ (by omega)]

end

end L20e.S
