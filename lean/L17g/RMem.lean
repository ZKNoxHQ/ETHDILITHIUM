/- SPDX-License-Identifier: MIT
   L17g (port of L12j and L17e): memories whose bytes are known only outside [96, 22906).

   `rf_run` takes for the refill routine a memory whose cells are bytes on [0, 96) ∪ [22906, ∞) only: the
   memory of the generic verifier below 22906 holds the key's columns and is not known to be bytes. The routine
   reads and writes only [0, 96) and [22906, ∞). The KS lemmas of the sponge and of the draws (Host/Sponge,
   Host/RfRun) assume every cell is a byte; they are used here on `clampZ M`, the memory with [96, 22906) set to 0,
   and transported back with `AgO` (equality outside [96, 22906)), under which every memory operation of the
   routine is a congruence.

   Bz M: the cells outside [96, 22906) are bytes. -/
import L17g.PathsJ
import MLDSA.KS.Host.RfRun
import L14c.Rf87

set_option autoImplicit false

namespace L17g.J
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)

/-- The address is outside [96, 22906). -/
def Out (x : Nat) : Prop := x < 96 ∨ 22906 ≤ x

/-- The cells outside [96, 22906) are bytes. -/
def Bz (M : Nat → Nat) : Prop := ∀ x, Out x → M x < 256

/-- Two memories agree outside [96, 22906). -/
def AgO (M N : Nat → Nat) : Prop := ∀ x, Out x → M x = N x

/-- The memory with [96, 22906) cleared. -/
def clampZ (M : Nat → Nat) : Nat → Nat := fun x => if 96 ≤ x ∧ x < 22906 then 0 else M x

theorem clampZ_lt {M : Nat → Nat} (h : Bz M) : ∀ x, clampZ M x < 256 := by
  intro x
  unfold clampZ
  split
  · decide
  · exact h x (by unfold Out; omega)

theorem agO_clampZ (M : Nat → Nat) : AgO M (clampZ M) := by
  intro x hx
  unfold clampZ Out at *
  rw [if_neg (by omega)]

theorem agO_refl (M : Nat → Nat) : AgO M M := fun _ _ => rfl

theorem agO_symm {M N : Nat → Nat} (h : AgO M N) : AgO N M := fun x hx => (h x hx).symm

theorem agO_trans {M N P : Nat → Nat} (h1 : AgO M N) (h2 : AgO N P) : AgO M P := fun x hx => (h1 x hx).trans (h2 x hx)

theorem bz_of_agO {M N : Nat → Nat} (h : AgO M N) (hN : ∀ x, N x < 256) : Bz M := fun x hx => by
  rw [h x hx]; exact hN x

theorem agO_mstore {M N : Nat → Nat} (h : AgO M N) (a v : Nat) : AgO (mstore M a v) (mstore N a v) := by
  intro x hx
  unfold mstore
  split
  · rfl
  · exact h x hx

theorem agO_wm {M N : Nat → Nat} (h : AgO M N) (a : Nat) (o : List Nat) : AgO (writeMem M a o) (writeMem N a o) := by
  intro x hx
  unfold writeMem
  split
  · rfl
  · exact h x hx

/-- A region outside [96, 22906). -/
def OutR (a n : Nat) : Prop := 22906 ≤ a ∨ a + n ≤ 96

theorem outR_at {a n j : Nat} (h : OutR a n) (hj : j < n) : Out (a + j) := by
  unfold OutR at h; unfold Out; omega

theorem agO_word {M N : Nat → Nat} (h : AgO M N) {a : Nat} (ha : OutR a 32) : wordAt M a = wordAt N a :=
  Rec.wordAt_congr _ _ _ (fun j hj => h _ (outR_at ha hj))

theorem agO_rm {M N : Nat → Nat} (h : AgO M N) {a n : Nat} (ha : OutR a n) : readMem M a n = readMem N a n :=
  rm_ext _ _ _ _ _ (fun j hj => h _ (outR_at ha hj))

theorem bz_mstore {M : Nat → Nat} (h : Bz M) (a v : Nat) : Bz (mstore M a v) := by
  intro x hx
  unfold mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · exact h x hx

theorem bz_wm {M : Nat → Nat} (h : Bz M) (a : Nat) (o : List Nat) (ho : ∀ v ∈ o, v < 256) : Bz (writeMem M a o) := by
  intro x hx
  unfold writeMem
  split
  · rename_i hh
    apply ho
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    exact List.getElem_mem _
  · exact h x hx

/-! Read-only lemmas through the clamp. -/

theorem stAt_agO {M N : Nat → Nat} (h : AgO M N) {st : Nat} (hst : 22906 ≤ st) {S : Nat → Nat} (hS : StAt M st S) :
    StAt N st S :=
  stAt_frame M N st S hS (fun x h1 _ => (h x (Or.inr (by omega))).symm)

theorem stAt_readZ {M : Nat → Nat} (hM : Bz M) {st : Nat} (hst : 22906 ≤ st) {S : Nat → Nat} (h : StAt M st S) :
    readMem M st 800 = encState S := by
  rw [agO_rm (agO_clampZ M) (Or.inl hst)]
  exact stAt_read _ (clampZ_lt hM) st S (stAt_agO (agO_clampZ M) hst h)

theorem bt_wordAtZ {M : Nat → Nat} (hM : Bz M) {a : Nat} (ha : OutR a 32) {j : Nat} (hj : j < 32) :
    bt j (wordAt M a) = M (a + j) := by
  rw [agO_word (agO_clampZ M) ha, Rec.bt_wordAt _ _ _ (clampZ_lt hM) hj, ← agO_clampZ M _ (outR_at ha hj)]

theorem byte0Z {M : Nat → Nat} (hM : Bz M) {pos : Nat} (hp : 22906 ≤ pos) :
    (if 0 < 32 then wordAt M pos / 256 ^ (31 - 0) % 256 else 0) = M pos := by
  rw [agO_word (agO_clampZ M) (Or.inl hp), byte0 _ (clampZ_lt hM) pos, ← agO_clampZ M _ (Or.inr hp)]

theorem le64_agO {M N : Nat → Nat} (h : AgO M N) {a : Nat} (ha : OutR a 8) : le64 M a = le64 N a :=
  le64_congr _ _ _ _ (fun t ht => h _ (outR_at ha ht))

theorem swar_lanesZ {M : Nat → Nat} (hM : Bz M) {a : Nat} (ha : 22906 ≤ a) :
    wshr 192 (swar (wordAt M a)) = le64 M a ∧
    wand (wshr 128 (swar (wordAt M a))) 0xffffffffffffffff = le64 M (a + 8) ∧
    wand (wshr 64 (swar (wordAt M a))) 0xffffffffffffffff = le64 M (a + 16) ∧
    wand (swar (wordAt M a)) 0xffffffffffffffff = le64 M (a + 24) := by
  have e := agO_clampZ M
  rw [agO_word e (Or.inl ha), le64_agO e (Or.inl ha), le64_agO e (Or.inl (by omega)),
    le64_agO e (Or.inl (by omega)), le64_agO e (Or.inl (by omega))]
  exact swar_lanes _ (clampZ_lt hM) a

theorem rm_getD_ltZ {M : Nat → Nat} (hM : Bz M) {a : Nat} (ha : 22906 ≤ a) (n x : Nat) :
    (readMem M a n).getD x 0 < 256 := by
  rw [agO_rm (agO_clampZ M) (Or.inl ha)]
  exact rm_getD_lt _ (clampZ_lt hM) a n x

theorem rm_ltZ {M : Nat → Nat} (hM : Bz M) {a n : Nat} (ha : OutR a n) : ∀ v ∈ readMem M a n, v < 256 := by
  rw [agO_rm (agO_clampZ M) ha]
  exact Rec.rm_lt _ _ _ (clampZ_lt hM)

/-! The padded block. -/

theorem padMem_agO {M N : Nat → Nat} (h : AgO M N) (d ptr len : Nat) (Z : List Nat) (hd : 22906 ≤ d)
    (hp : OutR ptr len) : AgO (padMem M d ptr len Z) (padMem N d ptr len Z) := by
  unfold padMem
  have h1 := agO_wm h d Z
  rw [agO_rm h1 hp]
  have h2 := agO_wm (agO_wm h1 d (readMem (writeMem N d Z) ptr len)) (d + len) [31]
  rw [agO_word h2 (Or.inl (by omega))]
  exact agO_mstore h2 _ _

theorem pad_memZ (M : Nat → Nat) (hM : Bz M) (d ptr len : Nat) (Z : List Nat) (hZl : Z.length = 136)
    (hZ : ∀ i, i < 136 → Z.getD i 0 = 0) (hlen : len < 136) (hd : ptr + len ≤ d ∨ d + 136 ≤ ptr)
    (hd1 : 22906 ≤ d) (hp1 : 22906 ≤ ptr) :
    readMem (padMem M d ptr len Z) d 136 = padBlock (readMem M ptr len) ∧
    Bz (padMem M d ptr len Z) ∧ (∀ x, x < d ∨ d + 136 ≤ x → padMem M d ptr len Z x = M x) := by
  have e := padMem_agO (agO_clampZ M) d ptr len Z hd1 (Or.inl hp1)
  obtain ⟨k1, k2, -⟩ := pad_mem (clampZ M) (clampZ_lt hM) d ptr len Z hZl hZ hlen hd
  refine ⟨?_, bz_of_agO e k2, ?_⟩
  · rw [agO_rm e (Or.inl hd1), k1, agO_rm (agO_clampZ M) (Or.inl hp1)]
  · intro x hx
    unfold padMem
    rw [Rec.mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by simp; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
      wm_out _ _ _ _ (by omega)]

/-! The block of a short input. -/

theorem xor4_agO {M N : Nat → Nat} (h : AgO M N) (p G : Nat) (hp : 22906 ≤ p) : AgO (xor4 M p G) (xor4 N p G) := by
  unfold xor4
  have h1 := agO_mstore h p (wxor (wordAt N p) (wshr 192 G))
  rw [agO_word h (Or.inl hp)]
  generalize mstore M p (wxor (wordAt N p) (wshr 192 G)) = M1 at h1 ⊢
  generalize mstore N p (wxor (wordAt N p) (wshr 192 G)) = N1 at h1 ⊢
  rw [agO_word h1 (Or.inl (by omega))]
  have h2 := agO_mstore h1 (p + 32) (wxor (wordAt N1 (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff))
  generalize mstore M1 (p + 32) (wxor (wordAt N1 (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff)) = M2 at h2 ⊢
  generalize mstore N1 (p + 32) (wxor (wordAt N1 (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff)) = N2 at h2 ⊢
  rw [agO_word h2 (Or.inl (by omega))]
  have h3 := agO_mstore h2 (p + 64) (wxor (wordAt N2 (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff))
  generalize mstore M2 (p + 64) (wxor (wordAt N2 (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff)) = M3 at h3 ⊢
  generalize mstore N2 (p + 64) (wxor (wordAt N2 (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff)) = N3 at h3 ⊢
  rw [agO_word h3 (Or.inl (by omega))]
  exact agO_mstore h3 _ _

theorem shortMem3_agO {M N : Nat → Nat} (h : AgO M N) (st G : Nat) (hst : 22906 ≤ st) :
    AgO (MLDSA.KS.H87.shortMem3 M st G) (MLDSA.KS.H87.shortMem3 N st G) := by
  unfold MLDSA.KS.H87.shortMem3
  have h1 := xor4_agO h (st + 256) G (by omega)
  rw [agO_word h1 (Or.inl (by omega))]
  exact agO_mstore h1 _ _

/-- L14c's `short_block3` (the three words of the padded block of a 64-byte input and the bit of lane 16) on a
    memory whose cells are bytes outside [96, 22906) only. -/
theorem short_block3Z (M0 : Nat → Nat) (hM : Bz M0) (st d : Nat) (S : Nat → Nat) (h : StAt M0 st S)
    (hS : ∀ i, S i < 2^64) (hd : d + 136 ≤ st ∨ st + 800 ≤ d) (hst : 22906 ≤ st) (hd1 : 22906 ≤ d)
    (h0 : ∀ t, 96 ≤ t → t < 135 → M0 (d + t) = 0) (h1 : M0 (d + 135) = 128)
    (M1 M2 M3 : Nat → Nat) (e1 : xor4 M0 st (swar (wordAt M0 d)) = M1)
    (e2 : xor4 M1 (st + 128) (swar (wordAt M1 (d + 32))) = M2)
    (e3 : MLDSA.KS.H87.shortMem3 M2 st (swar (wordAt M2 (d + 64))) = M3) :
    StAt M3 st (xorBlock S (readMem M0 d 136)) ∧ Bz M3 ∧ (∀ x, x < st ∨ st + 544 ≤ x → M3 x = M0 x) := by
  have e := agO_clampZ M0
  have a1 : AgO M1 (xor4 (clampZ M0) st (swar (wordAt (clampZ M0) d))) := by
    rw [← e1, ← agO_word e (Or.inl hd1)]
    exact xor4_agO e _ _ hst
  have a2 : AgO M2 (xor4 (xor4 (clampZ M0) st (swar (wordAt (clampZ M0) d))) (st + 128)
      (swar (wordAt (xor4 (clampZ M0) st (swar (wordAt (clampZ M0) d))) (d + 32)))) := by
    rw [← e2, ← agO_word a1 (Or.inl (by omega))]
    exact xor4_agO a1 _ _ (by omega)
  generalize hN2 : xor4 (xor4 (clampZ M0) st (swar (wordAt (clampZ M0) d))) (st + 128)
      (swar (wordAt (xor4 (clampZ M0) st (swar (wordAt (clampZ M0) d))) (d + 32))) = N2 at a2
  have a3 : AgO M3 (MLDSA.KS.H87.shortMem3 N2 st (swar (wordAt N2 (d + 64)))) := by
    rw [← e3, ← agO_word a2 (Or.inl (by omega))]
    exact shortMem3_agO a2 _ _ hst
  obtain ⟨k1, k2, -⟩ := MLDSA.KS.H87.short_block3 (clampZ M0) (clampZ_lt hM) st d S (stAt_agO e hst h) hS hd
    (fun t a b => by rw [← e _ (Or.inr (by omega))]; exact h0 t a b)
    (by rw [← e _ (Or.inr (by omega))]; exact h1) _ _ _ rfl hN2 rfl
  rw [← agO_rm e (Or.inl hd1)] at k1
  refine ⟨stAt_agO (agO_symm a3) hst k1, bz_of_agO a3 k2, ?_⟩
  intro x hx
  rw [← e3, ← e2, ← e1]
  unfold MLDSA.KS.H87.shortMem3
  rw [Rec.mstore_out _ _ _ _ (by omega), xor4_out _ _ _ _ (by omega), xor4_out _ _ _ _ (by omega),
    xor4_out _ _ _ _ (by omega)]

theorem polyAt_agO {M N : Nat → Nat} (h : AgO M N) {base : Nat} (hb : 22906 ≤ base) {e : Packed} (hP : PolyAt M base e) :
    PolyAt N base e := by
  intro k hk
  rw [← hP k hk]
  exact wordN_congr _ _ _ _ (fun t ht => (h _ (Or.inr (by omega))).symm)

theorem scrAt_agO {M N : Nat → Nat} (h : AgO M N) (hS : ScrAt M) : ScrAt N := by
  constructor
  · rw [← hS.1]; exact wordN_congr _ _ _ _ (fun t ht => (h _ (Or.inl (by omega))).symm)
  · rw [← hS.2]; exact wordN_congr _ _ _ _ (fun t ht => (h _ (Or.inl (by omega))).symm)

theorem stepMem_agO {M N : Nat → Nat} (h : AgO M N) (base i j sr : Nat) (hb : 22906 ≤ base) (hj : j < 256) :
    AgO (stepMem M base i j sr) (stepMem N base i j sr) := by
  unfold stepMem
  have lj := lane_lt j hj
  rw [agO_rm h (Or.inl (show 22906 ≤ base + 8 * lane j by omega))]
  have h1 := agO_wm h (base + 8 * lane i) (readMem N (base + 8 * lane j) 8)
  rw [agO_rm h1 (show OutR (wand sr 8) 8 by unfold OutR; rw [and8]; split <;> omega)]
  exact agO_wm h1 _ _

theorem poly_stepZ (M : Nat → Nat) (hM : Bz M) (base : Nat) (e : Packed) (hP : PolyAt M base e)
    (hS : ScrAt M) (hb : 22906 ≤ base) (i j sr : Nat) (hi : i < 256) (hj : j < 256) :
    PolyAt (stepMem M base i j sr) base (insertE i j (sr / 8) e) ∧ ScrAt (stepMem M base i j sr) ∧
      Bz (stepMem M base i j sr) ∧
      (∀ x, x < base ∨ base + 2048 ≤ x → stepMem M base i j sr x = M x) := by
  have e0 := agO_clampZ M
  obtain ⟨k1, k2, k3, -⟩ := poly_step (clampZ M) (clampZ_lt hM) base e (polyAt_agO e0 hb hP) (scrAt_agO e0 hS)
    (by omega) i j sr hi hj
  have es := stepMem_agO e0 base i j sr hb hj
  refine ⟨polyAt_agO (agO_symm es) hb k1, scrAt_agO (agO_symm es) k2, bz_of_agO es k3, ?_⟩
  have li := lane_lt i hi
  have lj := lane_lt j hj
  intro x hx
  unfold stepMem
  rw [wm_out_rm _ _ _ _ _ _ (by omega), wm_out_rm _ _ _ _ _ _ (by omega)]

end L17g.J
