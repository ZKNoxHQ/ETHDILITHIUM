/- SPDX-License-Identifier: MIT
   L11: SHAKE with the Keccak permutation as a parameter, and permutation tables.

   `spongeP perm` is `Shake.sponge` with `perm` in place of `Shake.permute` (`spongeP_permute`). A table
   `tblOf L` answers the listed states with listed outputs and every other state with `Shake.permute`; when
   every listed output is the permutation of its input (`AllPerm L`), it is `Shake.permute` (`tblOf_eq`).
   So a SHAKE output can be evaluated in the kernel with the permutation calls answered from a table whose
   entries are proved one by one (`decide +kernel` on a single Keccak-f each). -/
import MLDSA.Key
import MLDSA.Concrete

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L11
open MLDSA MLDSA.Shake

def absorbP (perm : Array UInt64 → Array UInt64) (rate : Nat) :
    List UInt8 → Array UInt64 → Nat → Array UInt64 × Nat
  | [], state, pos => (state, pos)
  | b :: bytes, state, pos =>
    if pos + 1 == rate then absorbP perm rate bytes (perm (inject state pos b)) 0
    else absorbP perm rate bytes (inject state pos b) (pos + 1)

def paddedP (perm : Array UInt64 → Array UInt64) (rate : Nat) (bytes : List UInt8) : Array UInt64 :=
  let last := absorbP perm rate bytes (Array.replicate 25 (0 : UInt64)) 0
  inject (inject last.1 last.2 0x1f) (rate - 1) 0x80

def squeezeP (perm : Array UInt64 → Array UInt64) (rate : Nat) :
    Nat → Array UInt64 → Array UInt8 → List UInt8
  | 0, _, out => out.toList
  | n+1, state, out =>
    let offset := out.size % rate
    let next := if offset == 0 then perm state else state
    let b := ((next.getD (offset / 8) 0 >>> (8 * (offset % 8)).toUInt64).toUInt8)
    squeezeP perm rate n next (out.push b)

def spongeP (perm : Array UInt64 → Array UInt64) (rate : Nat) (bytes : List UInt8) (n : Nat) : List UInt8 :=
  squeezeP perm rate n (paddedP perm rate bytes) #[]

theorem absorbP_permute (rate : Nat) : ∀ (bytes : List UInt8) (state : Array UInt64) (pos : Nat),
    absorbP permute rate bytes state pos = absorb rate bytes state pos
  | [], _, _ => rfl
  | b :: bytes, state, pos => by
    unfold absorbP absorb
    split
    · exact absorbP_permute rate bytes _ _
    · exact absorbP_permute rate bytes _ _

theorem squeezeP_permute (rate : Nat) : ∀ (n : Nat) (state : Array UInt64) (out : Array UInt8),
    squeezeP permute rate n state out = squeeze rate n state out
  | 0, _, _ => rfl
  | n + 1, state, out => by
    unfold squeezeP squeeze
    exact squeezeP_permute rate n _ _

theorem spongeP_permute (rate : Nat) (bytes : List UInt8) (n : Nat) :
    spongeP permute rate bytes n = sponge rate bytes n := by
  unfold spongeP sponge paddedP padded
  rw [absorbP_permute, squeezeP_permute]

/-- A permutation table: listed states answered by their listed images, the others by `permute`. -/
def tblOf : List (Array UInt64 × Array UInt64) → Array UInt64 → Array UInt64
  | [], s => permute s
  | e :: L, s => if s = e.1 then e.2 else tblOf L s

/-- Every listed image is the permutation of its state. -/
def AllPerm : List (Array UInt64 × Array UInt64) → Prop
  | [] => True
  | e :: L => permute e.1 = e.2 ∧ AllPerm L

theorem tblOf_eq : ∀ (L : List (Array UInt64 × Array UInt64)), AllPerm L → tblOf L = permute
  | [], _ => rfl
  | e :: L, ⟨h, hL⟩ => by
    funext s
    unfold tblOf
    split
    · next hs => rw [hs, h]
    · rw [tblOf_eq L hL]

theorem shake128_tbl (L : List (Array UInt64 × Array UInt64)) (h : AllPerm L) (bytes : List UInt8) (n : Nat) :
    shake128 bytes n = spongeP (tblOf L) 168 bytes n := by
  rw [tblOf_eq L h, spongeP_permute]; rfl

theorem shake256_tbl (L : List (Array UInt64 × Array UInt64)) (h : AllPerm L) (bytes : List UInt8) (n : Nat) :
    shake256 bytes n = spongeP (tblOf L) 136 bytes n := by
  rw [tblOf_eq L h, spongeP_permute]; rfl

/-! SHAKE block by block. -/

/-- The byte at offset `o` of the rate part of a state. -/
def byteAt (t : Array UInt64) (o : Nat) : UInt8 := (t.getD (o / 8) 0 >>> (8 * (o % 8)).toUInt64).toUInt8

/-- The `rate` output bytes of a state. -/
def bytesOf (rate : Nat) (t : Array UInt64) : List UInt8 := (List.range rate).map (byteAt t)

/-- The output of `k` squeezing blocks from the state `s` (each block permutes first). -/
def blocks (rate : Nat) : Nat → Array UInt64 → List UInt8
  | 0, _ => []
  | k + 1, s => bytesOf rate (permute s) ++ blocks rate k (permute s)

theorem blocks_succ_of (rate k : Nat) (s t : Array UInt64) (h : permute s = t) :
    blocks rate (k + 1) s = bytesOf rate t ++ blocks rate k t := by
  rw [blocks, h]

theorem squeeze_step (rate n : Nat) (t : Array UInt64) (out : Array UInt8) (h : out.size % rate ≠ 0) :
    squeeze rate (n + 1) t out = squeeze rate n t (out.push (byteAt t (out.size % rate))) := by
  rw [squeeze]
  have hne : (out.size % rate == 0) = false := by simpa using h
  simp only [hne, Bool.false_eq_true, if_false]
  rfl

theorem squeeze_step0 (rate n : Nat) (s : Array UInt64) (out : Array UInt8) (h : out.size % rate = 0) :
    squeeze rate (n + 1) s out = squeeze rate n (permute s) (out.push (byteAt (permute s) 0)) := by
  rw [squeeze]
  simp only [h, beq_self_eq_true, if_true]
  rfl

theorem squeeze_inner (rate m : Nat) (t : Array UInt64) : ∀ (j : Nat) (out : Array UInt8),
    (j = 0 ∨ (out.size % rate + j = rate ∧ out.size % rate ≠ 0)) →
    squeeze rate (j + m) t out = squeeze rate m t (out ++ ((List.range' (out.size % rate) j).map (byteAt t)).toArray)
  | 0, out, _ => by simp
  | j + 1, out, h => by
    have hr : out.size % rate + (j + 1) = rate ∧ out.size % rate ≠ 0 := by
      rcases h with h | h
      · cases h
      · exact h
    rw [show j + 1 + m = (j + m) + 1 by omega, squeeze_step rate _ t out hr.2]
    by_cases hj : j = 0
    · subst hj
      rw [Nat.zero_add, List.range'_succ, List.range'_zero, List.map_cons, List.map_nil, Array.push_eq_append]
    · have hpush : (out.push (byteAt t (out.size % rate))).size % rate = out.size % rate + 1 := by
        rw [Array.size_push, Nat.add_mod]
        have h1 : 1 % rate = 1 := Nat.mod_eq_of_lt (by omega)
        rw [h1, Nat.mod_eq_of_lt (by omega)]
      rw [squeeze_inner rate m t j _ (Or.inr ⟨by rw [hpush]; omega, by rw [hpush]; omega⟩), hpush, List.range'_succ,
        List.map_cons, List.push_append_toArray]

theorem squeeze_block (rate m : Nat) (hr : 0 < rate) (s : Array UInt64) (out : Array UInt8)
    (hout : out.size % rate = 0) :
    squeeze rate (rate + m) s out = squeeze rate m (permute s) (out ++ (bytesOf rate (permute s)).toArray) := by
  obtain ⟨r, rfl⟩ : ∃ r, rate = r + 1 := ⟨rate - 1, by omega⟩
  rw [show r + 1 + m = (r + m) + 1 by omega, squeeze_step0 _ _ s out hout]
  unfold bytesOf
  by_cases hj : r = 0
  · subst hj
    rw [Nat.zero_add, List.range_one, List.map_cons, List.map_nil, Array.push_eq_append, Nat.zero_add]
  · have hpush : (out.push (byteAt (permute s) 0)).size % (r + 1) = 1 := by
      rw [Array.size_push, Nat.add_mod, hout, Nat.zero_add, Nat.mod_mod, Nat.mod_eq_of_lt (by omega)]
    rw [squeeze_inner (r + 1) m (permute s) r _ (Or.inr ⟨by rw [hpush]; omega, by rw [hpush]; omega⟩), hpush,
      List.range_eq_range', List.range'_succ, List.map_cons, List.push_append_toArray]

theorem squeeze_blocks (rate : Nat) (hr : 0 < rate) : ∀ (k : Nat) (s : Array UInt64) (out : Array UInt8),
    out.size % rate = 0 → squeeze rate (rate * k) s out = out.toList ++ blocks rate k s
  | 0, s, out, _ => by simp [squeeze, blocks]
  | k + 1, s, out, h => by
    rw [Nat.mul_succ, Nat.add_comm, squeeze_block rate _ hr s out h,
      squeeze_blocks rate hr k _ _ (by rw [Array.size_append, List.size_toArray]; simp [bytesOf, Nat.add_mod, h]),
      blocks]
    simp

/-- SHAKE as its padded state followed by squeezing blocks. -/
theorem sponge_blocks (rate k : Nat) (hr : 0 < rate) (bytes : List UInt8) :
    sponge rate bytes (rate * k) = blocks rate k (padded rate bytes) := by
  unfold sponge
  rw [squeeze_blocks rate hr k _ #[] rfl]
  rfl

/-! Absorbing block by block. -/

/-- XOR of bytes into the state from position `pos`, without permutation. -/
def injAll : Array UInt64 → List UInt8 → Nat → Array UInt64
  | s, [], _ => s
  | s, b :: bs, pos => injAll (inject s pos b) bs (pos + 1)

theorem absorb_part (rate : Nat) (rest : List UInt8) : ∀ (blk : List UInt8) (s : Array UInt64) (pos : Nat),
    pos + blk.length < rate → absorb rate (blk ++ rest) s pos = absorb rate rest (injAll s blk pos) (pos + blk.length)
  | [], _, _, _ => rfl
  | b :: blk, s, pos, h => by
    simp only [List.cons_append, List.length_cons] at h ⊢
    rw [absorb]
    have : (pos + 1 == rate) = false := by simp; omega
    rw [this, if_neg (by simp), absorb_part rate rest blk _ _ (by omega), injAll, show pos + 1 + blk.length = pos + (blk.length + 1) by omega]

/-- One full block: XOR the block, then permute. -/
theorem absorb_block (rate : Nat) (blk : List UInt8) (b : UInt8) (rest : List UInt8) (s : Array UInt64)
    (hl : blk.length + 1 = rate) :
    absorb rate (blk ++ b :: rest) s 0 = absorb rate rest (permute (injAll s (blk ++ [b]) 0)) 0 := by
  rw [absorb_part rate (b :: rest) blk s 0 (by omega), absorb]
  have : (0 + blk.length + 1 == rate) = true := by simp; omega
  rw [this, if_pos rfl]
  congr 2
  clear hl this
  suffices ∀ (s : Array UInt64) (pos : Nat), injAll s (blk ++ [b]) pos = inject (injAll s blk pos) (pos + blk.length) b by
    rw [this]
  induction blk with
  | nil => intro s pos; rfl
  | cons c blk ih =>
    intro s pos
    rw [List.cons_append, injAll, injAll, ih, List.length_cons, show pos + 1 + blk.length = pos + (blk.length + 1) by omega]

/-- The last, partial block. -/
theorem absorb_last (rate : Nat) (blk : List UInt8) (s : Array UInt64) (hl : blk.length < rate) :
    absorb rate blk s 0 = (injAll s blk 0, blk.length) := by
  have := absorb_part rate [] blk s 0 (by omega)
  rw [List.append_nil] at this
  rw [this, absorb, Nat.zero_add]

/-- A full first block, by `take` and `drop`. -/
theorem absorb_take (rate : Nat) (hr : 0 < rate) (bytes : List UInt8) (h : rate ≤ bytes.length)
    (s : Array UInt64) :
    absorb rate bytes s 0 = absorb rate (bytes.drop rate) (permute (injAll s (bytes.take rate) 0)) 0 := by
  obtain ⟨r, rfl⟩ : ∃ r, rate = r + 1 := ⟨rate - 1, by omega⟩
  have hr' : r < bytes.length := by omega
  have e1 : bytes = bytes.take r ++ bytes[r] :: bytes.drop (r + 1) := by
    rw [← List.drop_eq_getElem_cons hr', List.take_append_drop]
  have e2 : bytes.take (r + 1) = bytes.take r ++ [bytes[r]] := by
    rw [List.take_succ, List.getElem?_eq_getElem hr']
    rfl
  conv => lhs; rw [e1]
  rw [absorb_block (r + 1) _ _ _ s (by rw [List.length_take]; omega), e2]

/-- A full block at offset `n`. -/
theorem absorb_drop (rate : Nat) (hr : 0 < rate) (n : Nat) (bytes : List UInt8) (h : n + rate ≤ bytes.length)
    (s : Array UInt64) :
    absorb rate (bytes.drop n) s 0 =
      absorb rate (bytes.drop (n + rate)) (permute (injAll s ((bytes.drop n).take rate) 0)) 0 := by
  rw [absorb_take rate hr _ (by rw [List.length_drop]; omega), List.drop_drop]

theorem fips_matrix (a c : Nat) (seed : Bytes) : (fips a c).matrix seed = shake128 seed (168 * a) := rfl

/-- An entry of ExpandA from its stream. -/
theorem expandBatched_of (width : Nat) (H : Xof) (rho : Bytes) (i j : Nat) (tape : Bytes)
    (h : H.matrix (rho ++ [UInt8.ofNat j, UInt8.ofNat i]) = tape) :
    expandBatched width H rho i j =
      if ((chunks width tape.length tape).take 256).length = 256
      then some ((chunks width tape.length tape).take 256).toArray else none := by
  unfold expandBatched
  rw [h]

/-- The comparison that the kernel evaluates for an entry. -/
theorem ite_some_of (l : List Nat) (A : Array Nat) (h : l = A.toList) (hl : A.size = 256) :
    (if l.length = 256 then some l.toArray else none) = some A := by
  subst h
  rw [Array.length_toList, if_pos hl, Array.toArray_toList]

/-! `expandWith` from its entries. -/

theorem mapM_some {α β : Type} (f : α → Option β) (g : α → β) :
    ∀ (l : List α), (∀ x ∈ l, f x = some (g x)) → l.mapM f = some (l.map g)
  | [], _ => rfl
  | x :: l, h => by
    rw [List.mapM_cons, h x (List.mem_cons_self ..), mapM_some f g l (fun y hy => h y (List.mem_cons_of_mem _ hy))]
    rfl

/-- If every entry of the matrix is read as `A i j`, `expandWith` returns the key built from `A`, the
    transforms of the shifted t1 rows and `H.hash pk 64`. -/
theorem expandWith_of (reader : Xof → Bytes → Nat → Nat → Option (Array Nat)) (trans : Bool → Poly → Array Nat)
    (p : Level) (H : Xof) (pk : Bytes) (A : Nat → Nat → Array Nat)
    (h : ∀ i, i < p.k → ∀ j, j < p.l → reader H (pk.take 32) i j = some (A i j)) :
    expandWith reader trans p H pk =
      some ⟨((List.range p.k).map fun i => ((List.range p.l).map (A i)).toArray).toArray,
        ((List.range p.k).map fun i => trans false (shifted pk i)).toArray, H.hash pk 64⟩ := by
  unfold expandWith
  have hrow : ∀ i ∈ List.range p.k,
      (do let row ← (List.range p.l).mapM (reader H (pk.take 32) i); pure row.toArray : Option (Array (Array Nat)))
        = some ((List.range p.l).map (A i)).toArray := by
    intro i hi
    rw [mapM_some _ (A i) _ (fun j hj => h i (List.mem_range.mp hi) j (List.mem_range.mp hj))]
    rfl
  simp only [bind, Option.bind] at hrow ⊢
  rw [mapM_some _ _ _ hrow]
  rfl

end L11
