/- SPDX-License-Identifier: MIT
   L17g (port of L12j and L17e): memories whose bytes are known only outside [96, Q).

   `rf_run (Q := Q)` takes for the refill routine a memory whose cells are bytes on [0, 96) ∪ [Q, ∞) only: the
   memory of the generic verifier below Q holds the key's columns and is not known to be bytes. The routine
   reads and writes only [0, 96) and [Q, ∞). The KS lemmas of the sponge and of the draws (Host/Sponge,
   Host/RfRun) assume every cell is a byte; they are used here on `clampZ Q M`, the memory with [96, Q) set to 0,
   and transported back with `AgO Q` (equality outside [96, Q)), under which every memory operation of the
   routine is a congruence.

   Bz Q M: the cells outside [96, Q) are bytes. -/
import L17g.PathsJ
import L20e.Aff
import MLDSA.KS.Host.RfRun
import L14c.Rf87

set_option autoImplicit false
set_option maxHeartbeats 400000

namespace L20e.J
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)

open L17g.J (tRf0 tXor0 tXor32 tRf1 tRf2 tOuter tInRej tInAcc tInLast tInDone tInMore tSqN tSqZ tRevA0 tRevA1
  tRevD0 tRevD1 tRevE0 tRevE1)

/-- The address is outside [96, Q). -/
def Out (Q x : Nat) : Prop := x < 96 ∨ Q ≤ x

/-- The cells outside [96, Q) are bytes. -/
def Bz (Q : Nat) (M : Nat → Nat) : Prop := ∀ x, Out Q x → M x < 256

/-- Two memories agree outside [96, Q). -/
def AgO (Q : Nat) (M N : Nat → Nat) : Prop := ∀ x, Out Q x → M x = N x

/-- The memory with [96, Q) cleared. -/
def clampZ (Q : Nat) (M : Nat → Nat) : Nat → Nat := fun x => if 96 ≤ x ∧ x < Q then 0 else M x

theorem clampZ_lt {Q : Nat} [hQ : L20e.QB Q] {M : Nat → Nat} (h : Bz Q M) : ∀ x, clampZ Q M x < 256 := by
  intro x
  unfold clampZ
  split
  · wq
  · exact h x (by unfold Out; qo)

theorem agO_clampZ {Q : Nat} [hQ : L20e.QB Q] (M : Nat → Nat) : AgO Q M (clampZ Q M) := by
  intro x hx
  unfold clampZ Out at *
  rw [if_neg (by qo)]

theorem agO_refl {Q : Nat} [hQ : L20e.QB Q] (M : Nat → Nat) : AgO Q M M := fun _ _ => rfl

theorem agO_symm {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) : AgO Q N M := fun x hx => (h x hx).symm

theorem agO_trans {Q : Nat} [hQ : L20e.QB Q] {M N P : Nat → Nat} (h1 : AgO Q M N) (h2 : AgO Q N P) : AgO Q M P := fun x hx => (h1 x hx).trans (h2 x hx)

theorem bz_of_agO {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) (hN : ∀ x, N x < 256) : Bz Q M := fun x hx => by
  rw [h x hx]; exact hN x

theorem agO_mstore {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) (a v : Nat) : AgO Q (mstore M a v) (mstore N a v) := by
  intro x hx
  unfold mstore
  split
  · rfl
  · exact h x hx

theorem agO_wm {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) (a : Nat) (o : List Nat) : AgO Q (writeMem M a o) (writeMem N a o) := by
  intro x hx
  unfold writeMem
  split
  · rfl
  · exact h x hx

/-- A region outside [96, Q). -/
def OutR (Q a n : Nat) : Prop := Q ≤ a ∨ a + n ≤ 96

theorem outR_at {Q : Nat} [hQ : L20e.QB Q] {a n j : Nat} (h : OutR Q a n) (hj : j < n) : Out Q (a + j) := by
  unfold OutR at h; unfold Out; qo

theorem agO_word {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) {a : Nat} (ha : OutR Q a 32) : wordAt M a = wordAt N a :=
  Rec.wordAt_congr _ _ _ (fun j hj => h _ (outR_at (Q := Q) ha hj))

theorem agO_rm {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) {a n : Nat} (ha : OutR Q a n) : readMem M a n = readMem N a n :=
  rm_ext _ _ _ _ _ (fun j hj => h _ (outR_at (Q := Q) ha hj))

theorem bz_mstore {Q : Nat} [hQ : L20e.QB Q] {M : Nat → Nat} (h : Bz Q M) (a v : Nat) : Bz Q (mstore M a v) := by
  intro x hx
  unfold mstore
  split
  · exact Nat.mod_lt _ (by wq)
  · exact h x hx

theorem bz_wm {Q : Nat} [hQ : L20e.QB Q] {M : Nat → Nat} (h : Bz Q M) (a : Nat) (o : List Nat) (ho : ∀ v ∈ o, v < 256) : Bz Q (writeMem M a o) := by
  intro x hx
  unfold writeMem
  split
  · rename_i hh
    apply ho
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by qo)]
    exact List.getElem_mem _
  · exact h x hx

/-! Read-only lemmas through the clamp. -/

theorem stAt_agO {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) {st : Nat} (hst : Q ≤ st) {S : Nat → Nat} (hS : StAt M st S) :
    StAt N st S :=
  stAt_frame M N st S hS (fun x h1 _ => (h x (Or.inr (by qo))).symm)

theorem stAt_readZ {Q : Nat} [hQ : L20e.QB Q] {M : Nat → Nat} (hM : Bz Q M) {st : Nat} (hst : Q ≤ st) {S : Nat → Nat} (h : StAt M st S) :
    readMem M st 800 = encState S := by
  rw [agO_rm (Q := Q) (agO_clampZ (Q := Q) M) (Or.inl hst)]
  exact stAt_read _ (clampZ_lt (Q := Q) hM) st S (stAt_agO (Q := Q) (agO_clampZ (Q := Q) M) hst h)

theorem bt_wordAtZ {Q : Nat} [hQ : L20e.QB Q] {M : Nat → Nat} (hM : Bz Q M) {a : Nat} (ha : OutR Q a 32) {j : Nat} (hj : j < 32) :
    bt j (wordAt M a) = M (a + j) := by
  rw [agO_word (Q := Q) (agO_clampZ (Q := Q) M) ha, Rec.bt_wordAt _ _ _ (clampZ_lt (Q := Q) hM) hj, ← agO_clampZ (Q := Q) M _ (outR_at (Q := Q) ha hj)]

theorem byte0Z {Q : Nat} [hQ : L20e.QB Q] {M : Nat → Nat} (hM : Bz Q M) {pos : Nat} (hp : Q ≤ pos) :
    (if 0 < 32 then wordAt M pos / 256 ^ (31 - 0) % 256 else 0) = M pos := by
  rw [agO_word (Q := Q) (agO_clampZ (Q := Q) M) (Or.inl hp), byte0 _ (clampZ_lt (Q := Q) hM) pos, ← agO_clampZ (Q := Q) M _ (Or.inr hp)]

theorem le64_agO {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) {a : Nat} (ha : OutR Q a 8) : le64 M a = le64 N a :=
  le64_congr _ _ _ _ (fun t ht => h _ (outR_at (Q := Q) ha ht))

theorem swar_lanesZ {Q : Nat} [hQ : L20e.QB Q] {M : Nat → Nat} (hM : Bz Q M) {a : Nat} (ha : Q ≤ a) :
    wshr 192 (swar (wordAt M a)) = le64 M a ∧
    wand (wshr 128 (swar (wordAt M a))) 0xffffffffffffffff = le64 M (a + 8) ∧
    wand (wshr 64 (swar (wordAt M a))) 0xffffffffffffffff = le64 M (a + 16) ∧
    wand (swar (wordAt M a)) 0xffffffffffffffff = le64 M (a + 24) := by
  have e := agO_clampZ (Q := Q) M
  rw [agO_word (Q := Q) e (Or.inl ha), le64_agO (Q := Q) e (Or.inl ha), le64_agO (Q := Q) e (Or.inl (by qo)),
    le64_agO (Q := Q) e (Or.inl (by qo)), le64_agO (Q := Q) e (Or.inl (by qo))]
  exact swar_lanes _ (clampZ_lt (Q := Q) hM) a

theorem rm_getD_ltZ {Q : Nat} [hQ : L20e.QB Q] {M : Nat → Nat} (hM : Bz Q M) {a : Nat} (ha : Q ≤ a) (n x : Nat) :
    (readMem M a n).getD x 0 < 256 := by
  rw [agO_rm (Q := Q) (agO_clampZ (Q := Q) M) (Or.inl ha)]
  exact rm_getD_lt _ (clampZ_lt (Q := Q) hM) a n x

theorem rm_ltZ {Q : Nat} [hQ : L20e.QB Q] {M : Nat → Nat} (hM : Bz Q M) {a n : Nat} (ha : OutR Q a n) : ∀ v ∈ readMem M a n, v < 256 := by
  rw [agO_rm (Q := Q) (agO_clampZ (Q := Q) M) ha]
  exact Rec.rm_lt _ _ _ (clampZ_lt (Q := Q) hM)

/-! The padded block. -/

theorem padMem_agO {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) (d ptr len : Nat) (Z : List Nat) (hd : Q ≤ d)
    (hp : OutR Q ptr len) : AgO Q (padMem M d ptr len Z) (padMem N d ptr len Z) := by
  unfold padMem
  have h1 := agO_wm (Q := Q) h d Z
  rw [agO_rm (Q := Q) h1 hp]
  have h2 := agO_wm (Q := Q) (agO_wm (Q := Q) h1 d (readMem (writeMem N d Z) ptr len)) (d + len) [31]
  rw [agO_word (Q := Q) h2 (Or.inl (by qo))]
  exact agO_mstore (Q := Q) h2 _ _

theorem pad_memZ {Q : Nat} [hQ : L20e.QB Q] (M : Nat → Nat) (hM : Bz Q M) (d ptr len : Nat) (Z : List Nat) (hZl : Z.length = 136)
    (hZ : ∀ i, i < 136 → Z.getD i 0 = 0) (hlen : len < 136) (hd : ptr + len ≤ d ∨ d + 136 ≤ ptr)
    (hd1 : Q ≤ d) (hp1 : Q ≤ ptr) :
    readMem (padMem M d ptr len Z) d 136 = padBlock (readMem M ptr len) ∧
    Bz Q (padMem M d ptr len Z) ∧ (∀ x, x < d ∨ d + 136 ≤ x → padMem M d ptr len Z x = M x) := by
  have e := padMem_agO (Q := Q) (agO_clampZ (Q := Q) M) d ptr len Z hd1 (Or.inl hp1)
  obtain ⟨k1, k2, -⟩ := pad_mem (clampZ Q M) (clampZ_lt (Q := Q) hM) d ptr len Z hZl hZ hlen hd
  refine ⟨?_, bz_of_agO (Q := Q) e k2, ?_⟩
  · rw [agO_rm (Q := Q) e (Or.inl hd1), k1, agO_rm (Q := Q) (agO_clampZ (Q := Q) M) (Or.inl hp1)]
  · intro x hx
    unfold padMem
    rw [Rec.mstore_out _ _ _ _ (by qo), wm_out _ _ _ _ (by simp; qo), wm_out _ _ _ _ (by rw [rm_length]; qo),
      wm_out _ _ _ _ (by qo)]

/-! The block of a short input. -/

theorem xor4_agO {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) (p G : Nat) (hp : Q ≤ p) : AgO Q (xor4 M p G) (xor4 N p G) := by
  unfold xor4
  have h1 := agO_mstore (Q := Q) h p (wxor (wordAt N p) (wshr 192 G))
  rw [agO_word (Q := Q) h (Or.inl hp)]
  generalize mstore M p (wxor (wordAt N p) (wshr 192 G)) = M1 at h1 ⊢
  generalize mstore N p (wxor (wordAt N p) (wshr 192 G)) = N1 at h1 ⊢
  rw [agO_word (Q := Q) h1 (Or.inl (by qo))]
  have h2 := agO_mstore (Q := Q) h1 (p + 32) (wxor (wordAt N1 (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff))
  generalize mstore M1 (p + 32) (wxor (wordAt N1 (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff)) = M2 at h2 ⊢
  generalize mstore N1 (p + 32) (wxor (wordAt N1 (p + 32)) (wand (wshr 128 G) 0xffffffffffffffff)) = N2 at h2 ⊢
  rw [agO_word (Q := Q) h2 (Or.inl (by qo))]
  have h3 := agO_mstore (Q := Q) h2 (p + 64) (wxor (wordAt N2 (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff))
  generalize mstore M2 (p + 64) (wxor (wordAt N2 (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff)) = M3 at h3 ⊢
  generalize mstore N2 (p + 64) (wxor (wordAt N2 (p + 64)) (wand (wshr 64 G) 0xffffffffffffffff)) = N3 at h3 ⊢
  rw [agO_word (Q := Q) h3 (Or.inl (by qo))]
  exact agO_mstore (Q := Q) h3 _ _

theorem shortMem3_agO {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) (st G : Nat) (hst : Q ≤ st) :
    AgO Q (MLDSA.KS.H87.shortMem3 M st G) (MLDSA.KS.H87.shortMem3 N st G) := by
  unfold MLDSA.KS.H87.shortMem3
  have h1 := xor4_agO (Q := Q) h (st + 256) G (by qo)
  rw [agO_word (Q := Q) h1 (Or.inl (by qo))]
  exact agO_mstore (Q := Q) h1 _ _

/-- L14c's `short_block3` (the three words of the padded block of a 64-byte input and the bit of lane 16) on a
    memory whose cells are bytes outside [96, Q) only. -/
theorem short_block3Z {Q : Nat} [hQ : L20e.QB Q] (M0 : Nat → Nat) (hM : Bz Q M0) (st d : Nat) (S : Nat → Nat) (h : StAt M0 st S)
    (hS : ∀ i, S i < 2^64) (hd : d + 136 ≤ st ∨ st + 800 ≤ d) (hst : Q ≤ st) (hd1 : Q ≤ d)
    (h0 : ∀ t, 96 ≤ t → t < 135 → M0 (d + t) = 0) (h1 : M0 (d + 135) = 128)
    (M1 M2 M3 : Nat → Nat) (e1 : xor4 M0 st (swar (wordAt M0 d)) = M1)
    (e2 : xor4 M1 (st + 128) (swar (wordAt M1 (d + 32))) = M2)
    (e3 : MLDSA.KS.H87.shortMem3 M2 st (swar (wordAt M2 (d + 64))) = M3) :
    StAt M3 st (xorBlock S (readMem M0 d 136)) ∧ Bz Q M3 ∧ (∀ x, x < st ∨ st + 544 ≤ x → M3 x = M0 x) := by
  have e := agO_clampZ (Q := Q) M0
  have a1 : AgO Q M1 (xor4 (clampZ Q M0) st (swar (wordAt (clampZ Q M0) d))) := by
    rw [← e1, ← agO_word (Q := Q) e (Or.inl hd1)]
    exact xor4_agO (Q := Q) e _ _ hst
  have a2 : AgO Q M2 (xor4 (xor4 (clampZ Q M0) st (swar (wordAt (clampZ Q M0) d))) (st + 128)
      (swar (wordAt (xor4 (clampZ Q M0) st (swar (wordAt (clampZ Q M0) d))) (d + 32)))) := by
    rw [← e2, ← agO_word (Q := Q) a1 (Or.inl (by qo))]
    exact xor4_agO (Q := Q) a1 _ _ (by qo)
  generalize hN2 : xor4 (xor4 (clampZ Q M0) st (swar (wordAt (clampZ Q M0) d))) (st + 128)
      (swar (wordAt (xor4 (clampZ Q M0) st (swar (wordAt (clampZ Q M0) d))) (d + 32))) = N2 at a2
  have a3 : AgO Q M3 (MLDSA.KS.H87.shortMem3 N2 st (swar (wordAt N2 (d + 64)))) := by
    rw [← e3, ← agO_word (Q := Q) a2 (Or.inl (by qo))]
    exact shortMem3_agO (Q := Q) a2 _ _ hst
  obtain ⟨k1, k2, -⟩ := MLDSA.KS.H87.short_block3 (clampZ Q M0) (clampZ_lt (Q := Q) hM) st d S (stAt_agO (Q := Q) e hst h) hS hd
    (fun t a b => by rw [← e _ (Or.inr (by qo))]; exact h0 t a b)
    (by rw [← e _ (Or.inr (by qo))]; exact h1) _ _ _ rfl hN2 rfl
  rw [← agO_rm (Q := Q) e (Or.inl hd1)] at k1
  refine ⟨stAt_agO (Q := Q) (agO_symm (Q := Q) a3) hst k1, bz_of_agO (Q := Q) a3 k2, ?_⟩
  intro x hx
  rw [← e3, ← e2, ← e1]
  unfold MLDSA.KS.H87.shortMem3
  rw [Rec.mstore_out _ _ _ _ (by qo), xor4_out _ _ _ _ (by qo), xor4_out _ _ _ _ (by qo),
    xor4_out _ _ _ _ (by qo)]

theorem polyAt_agO {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) {base : Nat} (hb : Q ≤ base) {e : Packed} (hP : PolyAt M base e) :
    PolyAt N base e := by
  intro k hk
  rw [← hP k hk]
  exact wordN_congr _ _ _ _ (fun t ht => (h _ (Or.inr (by qo))).symm)

theorem scrAt_agO {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) (hS : ScrAt M) : ScrAt N := by
  constructor
  · rw [← hS.1]; exact wordN_congr _ _ _ _ (fun t ht => (h _ (Or.inl (by qo))).symm)
  · rw [← hS.2]; exact wordN_congr _ _ _ _ (fun t ht => (h _ (Or.inl (by qo))).symm)

theorem stepMem_agO {Q : Nat} [hQ : L20e.QB Q] {M N : Nat → Nat} (h : AgO Q M N) (base i j sr : Nat) (hb : Q ≤ base) (hj : j < 256) :
    AgO Q (stepMem M base i j sr) (stepMem N base i j sr) := by
  unfold stepMem
  have lj := lane_lt j hj
  rw [agO_rm (Q := Q) h (Or.inl (show Q ≤ base + 8 * lane j by qo))]
  have h1 := agO_wm (Q := Q) h (base + 8 * lane i) (readMem N (base + 8 * lane j) 8)
  rw [agO_rm (Q := Q) h1 (show OutR Q (wand sr 8) 8 by unfold OutR; rw [and8]; split <;> qo)]
  exact agO_wm (Q := Q) h1 _ _

theorem poly_stepZ {Q : Nat} [hQ : L20e.QB Q] (M : Nat → Nat) (hM : Bz Q M) (base : Nat) (e : Packed) (hP : PolyAt M base e)
    (hS : ScrAt M) (hb : Q ≤ base) (i j sr : Nat) (hi : i < 256) (hj : j < 256) (hb16 : 16 ≤ base := by qo) :
    PolyAt (stepMem M base i j sr) base (insertE i j (sr / 8) e) ∧ ScrAt (stepMem M base i j sr) ∧
      Bz Q (stepMem M base i j sr) ∧
      (∀ x, x < base ∨ base + 2048 ≤ x → stepMem M base i j sr x = M x) := by
  have e0 := agO_clampZ (Q := Q) M
  obtain ⟨k1, k2, k3, -⟩ := poly_step (clampZ Q M) (clampZ_lt (Q := Q) hM) base e (polyAt_agO (Q := Q) e0 hb hP) (scrAt_agO (Q := Q) e0 hS)
    hb16 i j sr hi hj
  have es := stepMem_agO (Q := Q) e0 base i j sr hb hj
  refine ⟨polyAt_agO (Q := Q) (agO_symm (Q := Q) es) hb k1, scrAt_agO (Q := Q) (agO_symm (Q := Q) es) k2, bz_of_agO (Q := Q) es k3, ?_⟩
  have li := lane_lt i hi
  have lj := lane_lt j hj
  intro x hx
  unfold stepMem
  rw [wm_out_rm _ _ _ _ _ _ (by qo), wm_out_rm _ _ _ _ _ _ (by qo)]

end L20e.J
