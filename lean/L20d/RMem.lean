/- SPDX-License-Identifier: MIT
   L12j: memories whose bytes are known only outside [96, s).

   `RefillRun65` (L12i) gives the refill routine a memory whose cells are bytes on [0, 96) ∪ [s, ∞) only: the
   memory of the generic verifier below s holds the key's columns and is not known to be bytes. The routine
   reads and writes only [0, 96) and [s, ∞). The KS lemmas of the sponge and of the draws (Host/Sponge,
   Host/RfRun) assume every cell is a byte; they are used here on `clampZ s M`, the memory with [96, s) set to 0,
   and transported back with `AgO` (equality outside [96, s)), under which every memory operation of the
   routine is a congruence.

   Bz s M: the cells outside [96, s) are bytes. -/
import L17e.PathsJ
import MLDSA.KS.Host.RfRun

set_option autoImplicit false

namespace L20d.J
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)

variable {s : Nat}

/-- The address is outside [96, s). -/
def Out (s x : Nat) : Prop := x < 96 ∨ s ≤ x

/-- The cells outside [96, s) are bytes. -/
def Bz (s : Nat) (M : Nat → Nat) : Prop := ∀ x, Out s x → M x < 256

/-- Two memories agree outside [96, s). -/
def AgO (s : Nat) (M N : Nat → Nat) : Prop := ∀ x, Out s x → M x = N x

/-- The memory with [96, s) cleared. -/
def clampZ (s : Nat) (M : Nat → Nat) : Nat → Nat := fun x => if 96 ≤ x ∧ x < s then 0 else M x

theorem clampZ_lt {M : Nat → Nat} (h : Bz s M) : ∀ x, clampZ s M x < 256 := by
  intro x
  unfold clampZ
  split
  · decide
  · exact h x (by unfold Out; omega)

theorem agO_clampZ (M : Nat → Nat) : AgO s M (clampZ s M) := by
  intro x hx
  unfold clampZ Out at *
  rw [if_neg (by omega)]

theorem agO_refl (M : Nat → Nat) : AgO s M M := fun _ _ => rfl

theorem agO_symm {M N : Nat → Nat} (h : AgO s M N) : AgO s N M := fun x hx => (h x hx).symm

theorem agO_trans {M N P : Nat → Nat} (h1 : AgO s M N) (h2 : AgO s N P) : AgO s M P := fun x hx => (h1 x hx).trans (h2 x hx)

theorem bz_of_agO {M N : Nat → Nat} (h : AgO s M N) (hN : ∀ x, N x < 256) : Bz s M := fun x hx => by
  rw [h x hx]; exact hN x

theorem agO_mstore {M N : Nat → Nat} (h : AgO s M N) (a v : Nat) : AgO s (mstore M a v) (mstore N a v) := by
  intro x hx
  unfold mstore
  split
  · rfl
  · exact h x hx

theorem agO_wm {M N : Nat → Nat} (h : AgO s M N) (a : Nat) (o : List Nat) : AgO s (writeMem M a o) (writeMem N a o) := by
  intro x hx
  unfold writeMem
  split
  · rfl
  · exact h x hx

/-- A region outside [96, s). -/
def OutR (s a n : Nat) : Prop := s ≤ a ∨ a + n ≤ 96

theorem outR_at {a n j : Nat} (h : OutR s a n) (hj : j < n) : Out s (a + j) := by
  unfold OutR at h; unfold Out; omega

theorem agO_word {M N : Nat → Nat} (h : AgO s M N) {a : Nat} (ha : OutR s a 32) : wordAt M a = wordAt N a :=
  Rec.wordAt_congr _ _ _ (fun j hj => h _ (outR_at ha hj))

theorem agO_rm {M N : Nat → Nat} (h : AgO s M N) {a n : Nat} (ha : OutR s a n) : readMem M a n = readMem N a n :=
  rm_ext _ _ _ _ _ (fun j hj => h _ (outR_at ha hj))

theorem bz_mstore {M : Nat → Nat} (h : Bz s M) (a v : Nat) : Bz s (mstore M a v) := by
  intro x hx
  unfold mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · exact h x hx

theorem bz_wm {M : Nat → Nat} (h : Bz s M) (a : Nat) (o : List Nat) (ho : ∀ v ∈ o, v < 256) : Bz s (writeMem M a o) := by
  intro x hx
  unfold writeMem
  split
  · rename_i hh
    apply ho
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    exact List.getElem_mem _
  · exact h x hx

/-! Read-only lemmas through the clamp. -/

theorem stAt_agO {M N : Nat → Nat} (h : AgO s M N) {st : Nat} (hst : s ≤ st) {S : Nat → Nat} (hS : StAt M st S) :
    StAt N st S :=
  stAt_frame M N st S hS (fun x h1 _ => (h x (Or.inr (by omega))).symm)

theorem stAt_readZ {M : Nat → Nat} (hM : Bz s M) {st : Nat} (hst : s ≤ st) {S : Nat → Nat} (h : StAt M st S) :
    readMem M st 800 = encState S := by
  rw [agO_rm (agO_clampZ M) (Or.inl hst)]
  exact stAt_read _ (clampZ_lt hM) st S (stAt_agO (agO_clampZ M) hst h)

theorem bt_wordAtZ {M : Nat → Nat} (hM : Bz s M) {a : Nat} (ha : OutR s a 32) {j : Nat} (hj : j < 32) :
    bt j (wordAt M a) = M (a + j) := by
  rw [agO_word (agO_clampZ M) ha, Rec.bt_wordAt _ _ _ (clampZ_lt hM) hj, ← agO_clampZ M _ (outR_at ha hj)]

theorem byte0Z {M : Nat → Nat} (hM : Bz s M) {pos : Nat} (hp : s ≤ pos) :
    (if 0 < 32 then wordAt M pos / 256 ^ (31 - 0) % 256 else 0) = M pos := by
  rw [agO_word (agO_clampZ M) (Or.inl hp), byte0 _ (clampZ_lt hM) pos, ← agO_clampZ M _ (Or.inr hp)]

theorem le64_agO {M N : Nat → Nat} (h : AgO s M N) {a : Nat} (ha : OutR s a 8) : le64 M a = le64 N a :=
  le64_congr _ _ _ _ (fun t ht => h _ (outR_at ha ht))

theorem swar_lanesZ {M : Nat → Nat} (hM : Bz s M) {a : Nat} (ha : s ≤ a) :
    wshr 192 (swar (wordAt M a)) = le64 M a ∧
    wand (wshr 128 (swar (wordAt M a))) 0xffffffffffffffff = le64 M (a + 8) ∧
    wand (wshr 64 (swar (wordAt M a))) 0xffffffffffffffff = le64 M (a + 16) ∧
    wand (swar (wordAt M a)) 0xffffffffffffffff = le64 M (a + 24) := by
  have e := agO_clampZ (s := s) M
  rw [agO_word e (Or.inl ha), le64_agO e (Or.inl ha), le64_agO e (Or.inl (by omega)),
    le64_agO e (Or.inl (by omega)), le64_agO e (Or.inl (by omega))]
  exact swar_lanes _ (clampZ_lt hM) a

theorem rm_getD_ltZ {M : Nat → Nat} (hM : Bz s M) {a : Nat} (ha : s ≤ a) (n x : Nat) :
    (readMem M a n).getD x 0 < 256 := by
  rw [agO_rm (agO_clampZ M) (Or.inl ha)]
  exact rm_getD_lt _ (clampZ_lt hM) a n x

theorem rm_ltZ {M : Nat → Nat} (hM : Bz s M) {a n : Nat} (ha : OutR s a n) : ∀ v ∈ readMem M a n, v < 256 := by
  rw [agO_rm (agO_clampZ M) ha]
  exact Rec.rm_lt _ _ _ (clampZ_lt hM)

/-! The padded block. -/

theorem padMem_agO {M N : Nat → Nat} (h : AgO s M N) (d ptr len : Nat) (Z : List Nat) (hd : s ≤ d)
    (hp : OutR s ptr len) : AgO s (padMem M d ptr len Z) (padMem N d ptr len Z) := by
  unfold padMem
  have h1 := agO_wm h d Z
  rw [agO_rm h1 hp]
  have h2 := agO_wm (agO_wm h1 d (readMem (writeMem N d Z) ptr len)) (d + len) [31]
  rw [agO_word h2 (Or.inl (by omega))]
  exact agO_mstore h2 _ _

theorem pad_memZ (M : Nat → Nat) (hM : Bz s M) (d ptr len : Nat) (Z : List Nat) (hZl : Z.length = 136)
    (hZ : ∀ i, i < 136 → Z.getD i 0 = 0) (hlen : len < 136) (hd : ptr + len ≤ d ∨ d + 136 ≤ ptr)
    (hd1 : s ≤ d) (hp1 : s ≤ ptr) :
    readMem (padMem M d ptr len Z) d 136 = padBlock (readMem M ptr len) ∧
    Bz s (padMem M d ptr len Z) ∧ (∀ x, x < d ∨ d + 136 ≤ x → padMem M d ptr len Z x = M x) := by
  have e := padMem_agO (agO_clampZ M) d ptr len Z hd1 (Or.inl hp1)
  obtain ⟨k1, k2, -⟩ := pad_mem (clampZ s M) (clampZ_lt hM) d ptr len Z hZl hZ hlen hd
  refine ⟨?_, bz_of_agO e k2, ?_⟩
  · rw [agO_rm e (Or.inl hd1), k1, agO_rm (agO_clampZ M) (Or.inl hp1)]
  · intro x hx
    unfold padMem
    rw [Rec.mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by simp; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
      wm_out _ _ _ _ (by omega)]

/-! The block of a short input. -/

theorem xor4_agO {M N : Nat → Nat} (h : AgO s M N) (p G : Nat) (hp : s ≤ p) : AgO s (xor4 M p G) (xor4 N p G) := by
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

theorem shortMem_agO {M N : Nat → Nat} (h : AgO s M N) (st G : Nat) (hst : s ≤ st) :
    AgO s (shortMem M st G) (shortMem N st G) := by
  unfold shortMem
  have h1 := xor4_agO h (st + 128) G (by omega)
  rw [agO_word h1 (Or.inl (by omega))]
  exact agO_mstore h1 _ _

theorem short_blockZ (M0 : Nat → Nat) (hM : Bz s M0) (st d : Nat) (S : Nat → Nat) (h : StAt M0 st S)
    (hS : ∀ i, S i < 2^64) (hd : d + 136 ≤ st ∨ st + 800 ≤ d) (hst : s ≤ st) (hd1 : s ≤ d)
    (h0 : ∀ t, 64 ≤ t → t < 135 → M0 (d + t) = 0) (h1 : M0 (d + 135) = 128) :
    StAt (shortMem (xor4 M0 st (swar (wordAt M0 d))) st (swar (wordAt (xor4 M0 st (swar (wordAt M0 d))) (d + 32)))) st
        (xorBlock S (readMem M0 d 136)) ∧
      Bz s (shortMem (xor4 M0 st (swar (wordAt M0 d))) st (swar (wordAt (xor4 M0 st (swar (wordAt M0 d))) (d + 32)))) ∧
      (∀ x, x < st ∨ st + 544 ≤ x → shortMem (xor4 M0 st (swar (wordAt M0 d))) st
        (swar (wordAt (xor4 M0 st (swar (wordAt M0 d))) (d + 32))) x = M0 x) := by
  have e := agO_clampZ (s := s) M0
  obtain ⟨k1, k2, -⟩ := short_block (clampZ s M0) (clampZ_lt hM) st d S (stAt_agO e hst h) hS hd
    (fun t a b => by rw [← e _ (Or.inr (by omega))]; exact h0 t a b)
    (by rw [← e _ (Or.inr (by omega))]; exact h1)
  have ex : AgO s (xor4 M0 st (swar (wordAt M0 d))) (xor4 (clampZ s M0) st (swar (wordAt (clampZ s M0) d))) := by
    rw [← agO_word e (Or.inl hd1)]
    exact xor4_agO e _ _ hst
  have es : AgO s (shortMem (xor4 M0 st (swar (wordAt M0 d))) st (swar (wordAt (xor4 M0 st (swar (wordAt M0 d))) (d + 32))))
      (shortMem (xor4 (clampZ s M0) st (swar (wordAt (clampZ s M0) d))) st
        (swar (wordAt (xor4 (clampZ s M0) st (swar (wordAt (clampZ s M0) d))) (d + 32)))) := by
    rw [← agO_word ex (Or.inl (by omega))]
    exact shortMem_agO ex _ _ hst
  rw [← agO_rm e (Or.inl hd1)] at k1
  refine ⟨stAt_agO (agO_symm es) hst k1, bz_of_agO es k2, ?_⟩
  intro x hx
  unfold shortMem
  rw [Rec.mstore_out _ _ _ _ (by omega), xor4_out _ _ _ _ (by omega), xor4_out _ _ _ _ (by omega)]

/-! One draw. -/

theorem polyAt_agO {M N : Nat → Nat} (h : AgO s M N) {base : Nat} (hb : s ≤ base) {e : Packed} (hP : PolyAt M base e) :
    PolyAt N base e := by
  intro k hk
  rw [← hP k hk]
  exact wordN_congr _ _ _ _ (fun t ht => (h _ (Or.inr (by omega))).symm)

theorem scrAt_agO {M N : Nat → Nat} (h : AgO s M N) (hS : ScrAt M) : ScrAt N := by
  constructor
  · rw [← hS.1]; exact wordN_congr _ _ _ _ (fun t ht => (h _ (Or.inl (by omega))).symm)
  · rw [← hS.2]; exact wordN_congr _ _ _ _ (fun t ht => (h _ (Or.inl (by omega))).symm)

theorem stepMem_agO {M N : Nat → Nat} (h : AgO s M N) (base i j sr : Nat) (hb : s ≤ base) (hj : j < 256) :
    AgO s (stepMem M base i j sr) (stepMem N base i j sr) := by
  unfold stepMem
  have lj := lane_lt j hj
  rw [agO_rm h (Or.inl (show s ≤ base + 8 * lane j by omega))]
  have h1 := agO_wm h (base + 8 * lane i) (readMem N (base + 8 * lane j) 8)
  rw [agO_rm h1 (show OutR s (wand sr 8) 8 by unfold OutR; rw [and8]; split <;> omega)]
  exact agO_wm h1 _ _

theorem poly_stepZ (M : Nat → Nat) (hM : Bz s M) (base : Nat) (e : Packed) (hP : PolyAt M base e)
    (hS : ScrAt M) (hb : s ≤ base) (h16 : 16 ≤ base) (i j sr : Nat) (hi : i < 256) (hj : j < 256) :
    PolyAt (stepMem M base i j sr) base (insertE i j (sr / 8) e) ∧ ScrAt (stepMem M base i j sr) ∧
      Bz s (stepMem M base i j sr) ∧
      (∀ x, x < base ∨ base + 2048 ≤ x → stepMem M base i j sr x = M x) := by
  have e0 := agO_clampZ (s := s) M
  obtain ⟨k1, k2, k3, -⟩ := poly_step (clampZ s M) (clampZ_lt hM) base e (polyAt_agO e0 hb hP) (scrAt_agO e0 hS)
    h16 i j sr hi hj
  have es := stepMem_agO e0 base i j sr hb hj
  refine ⟨polyAt_agO (agO_symm es) hb k1, scrAt_agO (agO_symm es) k2, bz_of_agO es k3, ?_⟩
  have li := lane_lt i hi
  have lj := lane_lt j hj
  intro x hx
  unfold stepMem
  rw [wm_out_rm _ _ _ _ _ _ (by omega), wm_out_rm _ _ _ _ _ _ (by omega)]

end L20d.J

namespace L20d.J
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-- A word addition without overflow, as an equation for `rw`/`simp`. -/
theorem wa {a b c : Nat} (h : a + b = c) (hc : c < 2^256) : wadd a b = c := by
  rw [← h]; exact MLDSA.KS.Rec.wadd_small a b (by omega)

/-- The word addition of the two's complement of d. -/
theorem wn {a k c : Nat} (d : Nat) (hk : k + d = 2^256) (h : c + d = a) (ha : a < 2^256) : wadd a k = c := by
  unfold wadd W
  rw [show a + k = c + 2^256 by omega, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

end L20d.J
