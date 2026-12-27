/- SPDX-License-Identifier: MIT
   The sponge of the host around Keccak-f[1600] is SHAKE256 of the base model.

   The statements on the host of DFQ65X2 take the helper as a function H and a permutation P. Here
   P is `keccakF` and H is `shakeK`, the first 136 bytes of `shakeP keccakF`. This file proves that
   `shakeK` is `shake256` of MLDSA/Shake.lean on 136 bytes, and that the challenge tape `tapeN` of
   Host/BallN.lean is `shake256` on 136 (n + 1) bytes, so that the XOF `fips` of the base model with
   n + 1 blocks of challenge tape meets `XofN` and the statements of Host/Full.lean hold against
   `verifyNoble` for this XOF.

   `kInject`, `kPadded`, `kSqueeze` and `kSponge` are copies of the text of MLDSA/Shake.lean as formal
   2.12.1 found it (private definitions with do blocks), as `kRound` of Host/Keccak.lean is a copy of
   its round. Since nist-lean 2.0.0 the definitions of MLDSA/Shake.lean are public and written without
   do blocks (same computation). The copies are kept, and `shake256_copy` (same statement) is now
   proved through the bridges `kRound_eq`, `kPermute_eq`, `kInject_eq`, `kPadded_eq` and `kSqueeze_eq`
   to the public definitions, instead of by unfolding both sides.

   fnA: the lanes of an array of the base model as numbers.
   fnA_permute: the permutation of the base model is `keccakF` on these lanes.
   lane_step, lane_pad: one byte XORed into a lane, and the two bytes of the padding.
   absorb_fold: the state before the last permutation is the padded last block XORed into the state
   after the full blocks.
   kSqueeze_range: the output as a list indexed by position, block by block.
   shake256_shakeP, shake256_tape: the two identities. -/
import MLDSA.Shake
import MLDSA.Concrete
import MLDSA.KS.Host.Keccak
import MLDSA.KS.Host.Full

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2

/-! Copies of the private definitions of MLDSA/Shake.lean. -/

def kPermute (state : Array UInt64) : Array UInt64 := kRC.foldl kRound state

@[inline] def kInject (state : Array UInt64) (i : Nat) (b : UInt8) : Array UInt64 :=
  let word := i/8
  let mixed := state[word]! ^^^ (b.toUInt64 <<< (8*(i%8)).toUInt64)
  state.set! word mixed

def kPadded (rate : Nat) (bytes : List UInt8) : Array UInt64 := Id.run do
  let mut state := Array.replicate 25 (0 : UInt64)
  let mut pos := 0
  for b in bytes do
    state := kInject state pos b
    pos := pos + 1
    if pos == rate then
      state := kPermute state
      pos := 0
  -- Byte-aligned SHAKE suffix and pad10*1. The two bytes overlap
  -- exactly when one rate byte is left, producing 0x9f by XOR.
  state := kInject state pos 0x1f
  state := kInject state (rate - 1) 0x80
  return state

def kSqueeze (rate : Nat) : Nat → Array UInt64 → Array UInt8 → List UInt8
  | 0, _, out => out.toList
  | n+1, state, out =>
    let offset := out.size % rate
    let next := if offset == 0 then kPermute state else state
    let b := ((next[offset/8]! >>> (8*(offset%8)).toUInt64).toUInt8)
    kSqueeze rate n next (out.push b)

def kSponge (rate : Nat) (bytes : List UInt8) (outputBytes : Nat) : List UInt8 :=
  kSqueeze rate outputBytes (kPadded rate bytes) #[]

/-! Sizes. -/

theorem kRound_size (a : Array UInt64) (k : UInt64) : (kRound a k).size = 25 := by
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range']

theorem foldl_kRound_size : ∀ (l : List UInt64) (a : Array UInt64), a.size = 25 → (l.foldl kRound a).size = 25
  | [], _, h => h
  | k :: l, a, _ => foldl_kRound_size l (kRound a k) (kRound_size a k)

theorem kPermute_size (a : Array UInt64) (h : a.size = 25) : (kPermute a).size = 25 := by
  unfold kPermute
  rw [← Array.foldl_toList]
  exact foldl_kRound_size _ a h

theorem kInject_size (a : Array UInt64) (i : Nat) (b : UInt8) : (kInject a i b).size = a.size := by
  unfold kInject
  simp

/-! The lanes as numbers. -/

/-- Lane i of an array of the base model, zero past its end. -/
def fnA (a : Array UInt64) : Nat → Nat := fun i => (a.getD i 0).toNat

theorem fnA_lt (a : Array UInt64) (i : Nat) : fnA a i < 2^64 := UInt64.toNat_lt _

theorem keccakF_congr (S S' : Nat → Nat) (h : ∀ i, i < 25 → S i = S' i) : keccakF S = keccakF S' := by
  funext i
  show (keccakL ((List.range 25).map S)).getD i 0 = (keccakL ((List.range 25).map S')).getD i 0
  rw [List.map_congr_left (fun j hj => h j (List.mem_range.mp hj))]

/-- The permutation of the base model is `keccakF` on the lanes. -/
theorem fnA_permute (a : Array UInt64) (h : a.size = 25) : fnA (kPermute a) = keccakF (fnA a) := by
  funext i
  show _ = (keccakL ((List.range 25).map (fnA a))).getD i 0
  unfold keccakL
  have e : ((Array.range 25).map fun i => UInt64.ofNat (((List.range 25).map (fnA a)).getD i 0)) = a := by
    apply Array.ext
    · simp [h]
    · intro j h1 h2
      rw [Array.getElem_map, Array.getElem_range, getD_range_map 25 _ j (by rw [← h]; exact h2)]
      show UInt64.ofNat (a.getD j 0).toNat = a[j]
      rw [UInt64.ofNat_toNat, Array.getD_eq_getD_getElem?, Array.getElem?_eq_getElem h2]
      rfl
  rw [e, List.getD_eq_getElem?_getD, List.getElem?_map, Array.getElem?_toList]
  show ((kPermute a).getD i 0).toNat = _
  rw [Array.getD_eq_getD_getElem?]
  show _ = (Option.map UInt64.toNat (kPermute a)[i]?).getD 0
  cases (kPermute a)[i]? <;> rfl

/-! Bytes of a lane. -/

/-- Byte u of a number, the lowest first. -/
def byteL (x u : Nat) : Nat := x / 256 ^ u % 256

theorem byteL_xor (x y u : Nat) : byteL (x ^^^ y) u = byteL x u ^^^ byteL y u := by
  unfold byteL
  rw [show (256 : Nat) ^ u = 2 ^ (8 * u) by rw [Nat.pow_mul], ← Nat.shiftRight_eq_div_pow, ← Nat.shiftRight_eq_div_pow,
    ← Nat.shiftRight_eq_div_pow, Nat.shiftRight_xor_distrib]
  exact Nat.xor_mod_two_pow (n := 8)

theorem u8cases (u : Nat) (h : u < 8) : u = 0 ∨ u = 1 ∨ u = 2 ∨ u = 3 ∨ u = 4 ∨ u = 5 ∨ u = 6 ∨ u = 7 := by omega

/-- Two lanes with the same eight bytes are equal. -/
theorem byteL_inj (x y : Nat) (hx : x < 2^64) (hy : y < 2^64) (h : ∀ u, u < 8 → byteL x u = byteL y u) : x = y := by
  have h0 := h 0 (by decide)
  have h1 := h 1 (by decide)
  have h2 := h 2 (by decide)
  have h3 := h 3 (by decide)
  have h4 := h 4 (by decide)
  have h5 := h 5 (by decide)
  have h6 := h 6 (by decide)
  have h7 := h 7 (by decide)
  unfold byteL at h0 h1 h2 h3 h4 h5 h6 h7
  omega

/-- A byte placed at position v of a lane. -/
theorem byteL_place (b u v : Nat) (hb : b < 256) (hu : u < 8) (hv : v < 8) :
    byteL (b * 256 ^ v % 2 ^ 64) u = if u = v then b else 0 := by
  unfold byteL
  rcases u8cases v hv with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
  rcases u8cases u hu with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
  simp only [Nat.reduceEqDiff, if_true, if_false, reduceIte] <;> omega

theorem le64_sum (f : Nat → Nat) (a : Nat) :
    le64 f a = ((((((f (a + 7) * 256 + f (a + 6)) * 256 + f (a + 5)) * 256 + f (a + 4)) * 256 + f (a + 3)) * 256
      + f (a + 2)) * 256 + f (a + 1)) * 256 + f a := by
  simp [le64, wordN, List.range_succ]

/-- Byte u of a lane read from eight bytes. -/
theorem byteL_le64 (f : Nat → Nat) (hf : ∀ t, f t < 256) (a u : Nat) (hu : u < 8) : byteL (le64 f a) u = f (a + u) := by
  rw [le64_sum]
  have f0 := hf a
  have f1 := hf (a + 1)
  have f2 := hf (a + 2)
  have f3 := hf (a + 3)
  have f4 := hf (a + 4)
  have f5 := hf (a + 5)
  have f6 := hf (a + 6)
  have f7 := hf (a + 7)
  unfold byteL
  rcases u8cases u hu with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
  (try simp only [Nat.pow_zero, Nat.div_one, Nat.add_zero]) <;> omega

/-- One byte XORed into the state, on the lanes. -/
theorem fnA_inject (a : Array UInt64) (i : Nat) (b : UInt8) (hi : i / 8 < a.size) (w : Nat) :
    fnA (kInject a i b) w = if w = i / 8 then fnA a w ^^^ (b.toNat * 256 ^ (i % 8) % 2 ^ 64) else fnA a w := by
  have hs : (b.toUInt64 <<< (8 * (i % 8)).toUInt64).toNat = b.toNat * 256 ^ (i % 8) % 2 ^ 64 := by
    rw [UInt64.toNat_shiftLeft, UInt8.toNat_toUInt64, Nat.shiftLeft_eq]
    show b.toNat * 2 ^ ((UInt64.ofNat (8 * (i % 8))).toNat % 64) % 2 ^ 64 = _
    rw [UInt64.toNat_ofNat', show 8 * (i % 8) % 2 ^ 64 % 64 = 8 * (i % 8) by omega, Nat.pow_mul]
  unfold fnA kInject
  simp only [Array.set!_eq_setIfInBounds, Array.getD_eq_getD_getElem?, Array.getElem?_setIfInBounds]
  by_cases h : w = i / 8
  · subst h
    rw [if_pos rfl, if_pos hi, if_pos rfl]
    show (a[i / 8]! ^^^ (b.toUInt64 <<< (8 * (i % 8)).toUInt64)).toNat = _
    rw [UInt64.toNat_xor, hs, Array.getElem!_eq_getD, Array.getD_eq_getD_getElem?]
    rfl
  · rw [if_neg (fun e => h e.symm), if_neg h]

/-! The state during the absorption. -/

theorem getD_none (R : List Nat) (j : Nat) (h : R.length ≤ j) : R.getD j 0 = 0 := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none h]
  rfl

theorem getD_snoc (R : List Nat) (b j : Nat) : (R ++ [b]).getD j 0 = if j = R.length then b else R.getD j 0 := by
  by_cases h1 : j < R.length
  · rw [if_neg (by omega), List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append, if_pos h1]
  · by_cases h2 : j = R.length
    · subst h2
      rw [if_pos rfl, List.getD_eq_getElem?_getD, List.getElem?_append, if_neg h1, Nat.sub_self]
      rfl
    · rw [if_neg h2, getD_none R j (by omega), getD_none _ j (by rw [List.length_append]; simp; omega)]

/-- Byte u of lane w after a block of bytes is XORed into the state. -/
theorem byteL_xorBlock (S : Nat → Nat) (R : List Nat) (hR : R.length ≤ 136) (hb : ∀ v ∈ R, v < 256) (w u : Nat)
    (hu : u < 8) : byteL (xorBlock S R w) u = byteL (S w) u ^^^ R.getD (8 * w + u) 0 := by
  unfold xorBlock
  by_cases h : w < 17
  · rw [if_pos h, byteL_xor]
    show _ ^^^ byteL (le64 (fun x => R.getD x 0) (8 * w)) u = _
    rw [byteL_le64 _ (Rec.getD_lt R hb) _ u hu]
  · rw [if_neg h, getD_none R _ (by omega), Nat.xor_zero]

/-- The lanes of `a` are the state S with the bytes R of the current block XORed in. -/
def LInv (a : Array UInt64) (S : Nat → Nat) (R : List Nat) : Prop :=
  a.size = 25 ∧ ∀ w, w < 25 → fnA a w = xorBlock S R w

theorem snoc_lt (R : List Nat) (b : Nat) (hb : ∀ v ∈ R, v < 256) (h : b < 256) : ∀ v ∈ R ++ [b], v < 256 := by
  intro v hv
  rcases List.mem_append.mp hv with h1 | h1
  · exact hb v h1
  · rw [List.mem_singleton.mp h1]
    exact h

/-- One byte XORed into the state, on the bytes of the lanes. -/
theorem byteL_inject (a : Array UInt64) (i : Nat) (b : UInt8) (hi : i / 8 < a.size) (w u : Nat) (hu : u < 8) :
    byteL (fnA (kInject a i b) w) u = byteL (fnA a w) u ^^^ (if w = i / 8 ∧ u = i % 8 then b.toNat else 0) := by
  rw [fnA_inject a i b hi w]
  by_cases h : w = i / 8
  · rw [if_pos h, byteL_xor, byteL_place b.toNat u (i % 8) (UInt8.toNat_lt b) hu (Nat.mod_lt _ (by decide))]
    by_cases h2 : u = i % 8
    · rw [if_pos h2, if_pos ⟨h, h2⟩]
    · rw [if_neg h2, if_neg (fun c => h2 c.2)]
  · rw [if_neg h, if_neg (fun c => h c.1), Nat.xor_zero]

/-- One more byte of the block. -/
theorem lane_step (a : Array UInt64) (S : Nat → Nat) (R : List Nat) (b : UInt8) (hI : LInv a S R)
    (hR : R.length < 136) (hb : ∀ v ∈ R, v < 256) (hS : ∀ i, S i < 2^64) :
    LInv (kInject a R.length b) S (R ++ [b.toNat]) := by
  have hb' := snoc_lt R b.toNat hb (UInt8.toNat_lt b)
  refine ⟨(kInject_size a _ b).trans hI.1, fun w hw => ?_⟩
  apply byteL_inj _ _ (fnA_lt _ _) (xorBlock_lt S hS _ (Rec.getD_lt _ hb') w)
  intro u hu
  rw [byteL_inject a R.length b (by rw [hI.1]; omega) w u hu, hI.2 w hw, byteL_xorBlock S R (by omega) hb w u hu,
    byteL_xorBlock S _ (by rw [List.length_append]; simp; omega) hb' w u hu, getD_snoc]
  by_cases h : 8 * w + u = R.length
  · rw [if_pos h, if_pos (by omega), getD_none R _ (by omega), Nat.xor_zero]
  · rw [if_neg h, if_neg (by omega), Nat.xor_zero]

theorem padBlock_length (R : List Nat) : (padBlock R).length = 136 := by simp [padBlock]

theorem padBlock_lt (R : List Nat) (hb : ∀ v ∈ R, v < 256) : ∀ v ∈ padBlock R, v < 256 := by
  intro v hv
  obtain ⟨j, _, rfl⟩ := List.mem_map.mp hv
  apply Nat.xor_lt_two_pow (n := 8)
  · split
    · exact Rec.getD_lt R hb j
    · split <;> decide
  · split <;> decide

/-- The two bytes of the padding. -/
theorem lane_pad (a : Array UInt64) (S : Nat → Nat) (R : List Nat) (hI : LInv a S R)
    (hR : R.length < 136) (hb : ∀ v ∈ R, v < 256) (hS : ∀ i, S i < 2^64) (w : Nat) (hw : w < 25) :
    fnA (kInject (kInject a R.length 31) 135 128) w = xorBlock S (padBlock R) w := by
  have hp := padBlock_lt R hb
  apply byteL_inj _ _ (fnA_lt _ _) (xorBlock_lt S hS _ (Rec.getD_lt _ hp) w)
  intro u hu
  rw [byteL_inject _ 135 128 (by rw [kInject_size, hI.1]; decide) w u hu,
    byteL_inject a R.length 31 (by rw [hI.1]; omega) w u hu, hI.2 w hw, byteL_xorBlock S R (by omega) hb w u hu,
    byteL_xorBlock S _ (by rw [padBlock_length]; omega) hp w u hu]
  show byteL (S w) u ^^^ R.getD (8 * w + u) 0 ^^^ (if w = R.length / 8 ∧ u = R.length % 8 then 31 else 0) ^^^
    (if w = 16 ∧ u = 7 then 128 else 0) = _
  by_cases h17 : w < 17
  · have epad : (padBlock R).getD (8 * w + u) 0 =
        (if 8 * w + u < R.length then R.getD (8 * w + u) 0 else if 8 * w + u = R.length then 0x1f else 0) ^^^
          (if 8 * w + u = 135 then 0x80 else 0) := getD_range_map 136 _ _ (by omega)
    have e1 : R.getD (8 * w + u) 0 ^^^ (if w = R.length / 8 ∧ u = R.length % 8 then 31 else 0) =
        (if 8 * w + u < R.length then R.getD (8 * w + u) 0 else if 8 * w + u = R.length then 0x1f else 0) := by
      by_cases a1 : 8 * w + u < R.length
      · rw [if_pos a1, if_neg (by omega), Nat.xor_zero]
      · rw [if_neg a1, getD_none R _ (by omega), Nat.zero_xor]
        by_cases a2 : 8 * w + u = R.length
        · rw [if_pos a2, if_pos (by omega)]
        · rw [if_neg a2, if_neg (by omega)]
    have e2 : (if w = 16 ∧ u = 7 then 128 else 0) = (if 8 * w + u = 135 then 0x80 else 0) := by
      by_cases a3 : 8 * w + u = 135
      · rw [if_pos a3, if_pos (by omega)]
      · rw [if_neg a3, if_neg (by omega)]
    rw [epad, Nat.xor_assoc (byteL (S w) u), e1, Nat.xor_assoc, e2]
  · rw [if_neg (by omega), if_neg (by omega), getD_none R _ (by omega), getD_none _ _ (by rw [padBlock_length]; omega),
      Nat.xor_zero, Nat.xor_zero]

/-! The absorption as a fold over the bytes. -/

/-- One byte of the absorption: position in the block and state. -/
def kStep (rate : Nat) (r : MProd Nat (Array UInt64)) (b : UInt8) : MProd Nat (Array UInt64) :=
  if (r.fst + 1 == rate) = true then ⟨0, kPermute (kInject r.snd r.fst b)⟩ else ⟨r.fst + 1, kInject r.snd r.fst b⟩

theorem kloop (rate : Nat) : ∀ (bytes : List UInt8) (r : MProd Nat (Array UInt64)),
    (forIn (m := Id) bytes r fun b r =>
      if (r.fst + 1 == rate) = true then ForInStep.yield ⟨0, kPermute (kInject r.snd r.fst b)⟩
      else ForInStep.yield ⟨r.fst + 1, kInject r.snd r.fst b⟩) = bytes.foldl (kStep rate) r := by
  intro bytes
  induction bytes with
  | nil => intro r; rfl
  | cons b bs ih =>
    intro r
    rw [List.forIn_cons, List.foldl_cons]
    by_cases h : (r.fst + 1 == rate) = true
    · rw [if_pos h, show kStep rate r b = ⟨0, kPermute (kInject r.snd r.fst b)⟩ from if_pos h]
      exact ih _
    · rw [if_neg h, show kStep rate r b = ⟨r.fst + 1, kInject r.snd r.fst b⟩ from if_neg h]
      exact ih _

/-- The loop of `kPadded` as the `do` elaborator of Lean 4.36 produces it (state first, then position). -/
private theorem kloop_new (rate : Nat) : ∀ (bytes : List UInt8) (st : Array UInt64) (pos : Nat),
    (forIn (m := Id) bytes (st, pos) fun b __s =>
      if (__s.snd + 1 == rate) = true then pure (ForInStep.yield (kPermute (kInject __s.fst __s.snd b), 0))
      else pure (ForInStep.yield (kInject __s.fst __s.snd b, __s.snd + 1))) =
      ((bytes.foldl (kStep rate) ⟨pos, st⟩).snd, (bytes.foldl (kStep rate) ⟨pos, st⟩).fst) := by
  intro bytes
  induction bytes with
  | nil => intro st pos; rfl
  | cons b bs ih =>
    intro st pos
    rw [List.forIn_cons, List.foldl_cons]
    by_cases h : (pos + 1 == rate) = true
    · rw [if_pos h, show kStep rate ⟨pos, st⟩ b = ⟨0, kPermute (kInject st pos b)⟩ from if_pos h]
      exact ih _ _
    · rw [if_neg h, show kStep rate ⟨pos, st⟩ b = ⟨pos + 1, kInject st pos b⟩ from if_neg h]
      exact ih _ _

theorem kPadded_fold (rate : Nat) (bytes : List UInt8) :
    kPadded rate bytes = kInject (kInject (bytes.foldl (kStep rate) ⟨0, Array.replicate 25 0⟩).snd
      (bytes.foldl (kStep rate) ⟨0, Array.replicate 25 0⟩).fst 31) (rate - 1) 128 := by
  unfold kPadded
  simp only [Id.run_bind, Id.run_pure]
  rw [kloop_new]
  rfl

/-! Bridges from the copies to the public definitions of MLDSA/Shake.lean (nist-lean 2.0.0). -/

theorem u64_default : (default : UInt64) = 0 := rfl

/-- The round of Host/Keccak.lean is the round of MLDSA/Shake.lean, on every array: both sides
    evaluate to the same 25 lanes, written with `a[i]!` on one side and `a.getD i 0` on the other. -/
theorem kRound_eq (a : Array UInt64) (c : UInt64) : kRound a c = Shake.round a c := by
  apply Array.toList_inj.mp
  simp [kRound, Std.Legacy.Range.forIn_eq_forIn_range', Std.Legacy.Range.size, List.range', kRho, kRol]
  simp [Shake.round, Shake.moved, Shake.effect, Shake.columns, Shake.rho, Shake.rol, List.ofFn_succ,
    Array.getD_eq_getD_getElem?, Array.getElem!_eq_getD, u64_default]

theorem kRC_eq : kRC = Shake.rc := rfl

theorem kPermute_eq (a : Array UInt64) : kPermute a = Shake.permute a := by
  unfold kPermute Shake.permute
  rw [kRC_eq, show kRound = Shake.round from funext fun a => funext fun c => kRound_eq a c]

theorem kInject_eq (a : Array UInt64) (i : Nat) (b : UInt8) : kInject a i b = Shake.inject a i b := by
  simp only [kInject, Shake.inject, Array.set!, Array.getElem!_eq_getD, u64_default]

theorem absorb_kStep (rate : Nat) : ∀ (bytes : List UInt8) (st : Array UInt64) (pos : Nat),
    Shake.absorb rate bytes st pos =
      ((bytes.foldl (kStep rate) ⟨pos, st⟩).snd, (bytes.foldl (kStep rate) ⟨pos, st⟩).fst) := by
  intro bytes
  induction bytes with
  | nil => intro st pos; rfl
  | cons b bs ih =>
    intro st pos
    rw [Shake.absorb, List.foldl_cons]
    by_cases h : (pos + 1 == rate) = true
    · rw [if_pos h, show kStep rate ⟨pos, st⟩ b = ⟨0, kPermute (kInject st pos b)⟩ from if_pos h,
        kPermute_eq, kInject_eq]
      exact ih _ _
    · rw [if_neg h, show kStep rate ⟨pos, st⟩ b = ⟨pos + 1, kInject st pos b⟩ from if_neg h, kInject_eq]
      exact ih _ _

theorem kPadded_eq (rate : Nat) (bytes : List UInt8) : kPadded rate bytes = Shake.padded rate bytes := by
  rw [kPadded_fold, kInject_eq, kInject_eq, Shake.padded, absorb_kStep]

theorem kSqueeze_eq (rate : Nat) : ∀ (n : Nat) (st : Array UInt64) (out : Array UInt8),
    kSqueeze rate n st out = Shake.squeeze rate n st out := by
  intro n
  induction n with
  | zero => intro st out; rfl
  | succ n ih =>
    intro st out
    rw [kSqueeze, Shake.squeeze, ih, kPermute_eq, Array.getElem!_eq_getD, u64_default]

/-- `shake256` of the base model is the copy (proof changed with nist-lean 2.0.0, statement unchanged). -/
theorem shake256_copy (bytes : List UInt8) (n : Nat) : shake256 bytes n = kSponge 136 bytes n := by
  rw [kSponge, kSqueeze_eq, kPadded_eq]
  rfl

theorem laneOf_nil (w : Nat) : laneOf [] w = 0 := by
  unfold laneOf
  rw [le64_sum]
  simp

theorem xorBlock_nil (S : Nat → Nat) (w : Nat) : xorBlock S [] w = S w := by
  unfold xorBlock
  split
  · rw [laneOf_nil, Nat.xor_zero]
  · rfl

/-- The fold from a state that holds S with the bytes R of the current block: the state at the end
    holds some S' with the rest R' of the input, and the absorption of the specification from S on R
    followed by the bytes is the last step from S' on R'. -/
theorem absorb_fold : ∀ (bytes : List UInt8) (a : Array UInt64) (S : Nat → Nat) (R : List Nat),
    LInv a S R → R.length < 136 → (∀ v ∈ R, v < 256) → (∀ i, S i < 2^64) →
    ∃ a' S' R', bytes.foldl (kStep 136) ⟨R.length, a⟩ = ⟨R'.length, a'⟩ ∧ LInv a' S' R' ∧ R'.length < 136 ∧
      (∀ v ∈ R', v < 256) ∧ (∀ i, S' i < 2^64) ∧
      absorbN keccakF ((R ++ bytes.map UInt8.toNat).length / 136) S (R ++ bytes.map UInt8.toNat) =
        keccakF (xorBlock S' (padBlock R')) := by
  intro bytes
  induction bytes with
  | nil =>
    intro a S R hI hR hb hS
    refine ⟨a, S, R, rfl, hI, hR, hb, hS, ?_⟩
    rw [List.map_nil, List.append_nil, Nat.div_eq_of_lt hR]
    rfl
  | cons b bs ih =>
    intro a S R hI hR hb hS
    have hstep := lane_step a S R b hI hR hb hS
    have hb' := snoc_lt R b.toNat hb (UInt8.toNat_lt b)
    rw [List.foldl_cons]
    by_cases h : R.length + 1 = 136
    · have hk : kStep 136 ⟨R.length, a⟩ b = ⟨([] : List Nat).length, kPermute (kInject a R.length b)⟩ :=
        if_pos (beq_iff_eq.mpr h)
      have hI1 : LInv (kPermute (kInject a R.length b)) (keccakF (xorBlock S (R ++ [b.toNat]))) [] := by
        refine ⟨kPermute_size _ hstep.1, fun w _ => ?_⟩
        rw [fnA_permute _ hstep.1, xorBlock_nil, keccakF_congr _ _ hstep.2]
      obtain ⟨a', S', R', e1, e2, e3, e4, e5, e6⟩ := ih _ _ [] hI1 (by decide) (fun v hv => nomatch hv)
        (fun i => keccakF_lt _ i)
      refine ⟨a', S', R', by rw [hk]; exact e1, e2, e3, e4, e5, ?_⟩
      rw [← e6, List.nil_append, List.map_cons]
      have el : (R ++ b.toNat :: bs.map UInt8.toNat).length / 136 = (bs.map UInt8.toNat).length / 136 + 1 := by
        rw [List.length_append, List.length_cons]
        omega
      rw [el]
      show absorbN keccakF _ (keccakF (xorBlock S ((R ++ b.toNat :: bs.map UInt8.toNat).take 136)))
        ((R ++ b.toNat :: bs.map UInt8.toNat).drop 136) = _
      have ea : R ++ b.toNat :: bs.map UInt8.toNat = (R ++ [b.toNat]) ++ bs.map UInt8.toNat := by
        rw [List.append_assoc]
        rfl
      rw [ea, List.take_left' (by rw [List.length_append]; simp; omega),
        List.drop_left' (by rw [List.length_append]; simp; omega)]
    · have hk : kStep 136 ⟨R.length, a⟩ b = ⟨(R ++ [b.toNat]).length, kInject a R.length b⟩ := by
        rw [List.length_append]
        exact if_neg (fun c => h (beq_iff_eq.mp c))
      obtain ⟨a', S', R', e1, e2, e3, e4, e5, e6⟩ := ih _ S (R ++ [b.toNat]) hstep
        (by rw [List.length_append]; simp; omega) hb' hS
      refine ⟨a', S', R', by rw [hk]; exact e1, e2, e3, e4, e5, ?_⟩
      rw [← e6, List.map_cons, List.append_assoc]
      rfl

/-- The state of the base model after the input and one permutation is `absorb` of the specification. -/
theorem padded_absorb (I : List UInt8) :
    (kPadded 136 I).size = 25 ∧ fnA (kPermute (kPadded 136 I)) = absorb keccakF (I.map UInt8.toNat) := by
  have h0 : LInv (Array.replicate 25 0) (fun _ => 0) [] := by
    refine ⟨by simp, fun w hw => ?_⟩
    rw [xorBlock_nil]
    show ((Array.replicate 25 (0 : UInt64)).getD w 0).toNat = 0
    rw [Array.getD_eq_getD_getElem?, Array.getElem?_replicate, if_pos hw]
    rfl
  obtain ⟨a', S', R', e1, e2, e3, e4, e5, e6⟩ := absorb_fold I _ _ [] h0 (by decide) (fun v hv => nomatch hv)
    (fun _ => Nat.two_pow_pos 64)
  rw [kPadded_fold]
  have e1' : I.foldl (kStep 136) ⟨0, Array.replicate 25 0⟩ = ⟨R'.length, a'⟩ := e1
  rw [e1']
  have hs : (kInject (kInject a' R'.length 31) (136 - 1) 128).size = 25 := by
    rw [kInject_size, kInject_size]
    exact e2.1
  refine ⟨hs, ?_⟩
  rw [fnA_permute _ hs, keccakF_congr _ _ (lane_pad a' S' R' e2 e3 e4 e5), ← e6, List.nil_append]
  rfl

/-! The output. -/

/-- The state after k more permutations. -/
def kIter : Nat → Array UInt64 → Array UInt64
  | 0, a => a
  | k + 1, a => kIter k (kPermute a)

theorem kIter_succ (k : Nat) (a : Array UInt64) : kPermute (kIter k a) = kIter (k + 1) a := by
  induction k generalizing a with
  | zero => rfl
  | succ k ih => exact ih (kPermute a)

/-- Byte `off` of the rate of a state. -/
def kByte (a : Array UInt64) (off : Nat) : UInt8 := (a[off/8]! >>> (8*(off%8)).toUInt64).toUInt8

theorem kByte_toNat (a : Array UInt64) (off : Nat) : (kByte a off).toNat = fnA a (off / 8) / 256 ^ (off % 8) % 256 := by
  unfold kByte fnA
  rw [UInt64.toNat_toUInt8, UInt64.toNat_shiftRight, Nat.shiftRight_eq_div_pow]
  show (a[off / 8]!).toNat / 2 ^ ((UInt64.ofNat (8 * (off % 8))).toNat % 64) % 2 ^ 8 = _
  rw [UInt64.toNat_ofNat', show 8 * (off % 8) % 2 ^ 64 % 64 = 8 * (off % 8) by omega, Nat.pow_mul, Array.getElem!_eq_getD]
  rfl

/-- The output of the base model as a list indexed by position: byte j is read from the state after
    j / 136 + 1 permutations. -/
theorem kSqueeze_range : ∀ (n : Nat) (a0 st : Array UInt64) (out : Array UInt8),
    st = kIter (if out.size % 136 = 0 then out.size / 136 else out.size / 136 + 1) a0 →
    kSqueeze 136 n st out = out.toList ++
      (List.range n).map fun j => kByte (kIter ((out.size + j) / 136 + 1) a0) ((out.size + j) % 136) := by
  intro n
  induction n with
  | zero =>
    intro a0 st out _
    show out.toList = _
    rw [List.range_zero, List.map_nil, List.append_nil]
  | succ n ih =>
    intro a0 st out hst
    have hnext : (if (out.size % 136 == 0) = true then kPermute st else st) = kIter (out.size / 136 + 1) a0 := by
      by_cases h : out.size % 136 = 0
      · rw [if_pos (beq_iff_eq.mpr h), hst, if_pos h, kIter_succ]
      · rw [if_neg (fun c => h (beq_iff_eq.mp c)), hst, if_neg h]
    have hidx : (if (out.size + 1) % 136 = 0 then (out.size + 1) / 136 else (out.size + 1) / 136 + 1) =
        out.size / 136 + 1 := by
      split <;> omega
    show kSqueeze 136 n (if (out.size % 136 == 0) = true then kPermute st else st)
      (out.push (kByte (if (out.size % 136 == 0) = true then kPermute st else st) (out.size % 136))) = _
    rw [hnext, ih a0 _ _ (by rw [Array.size_push, hidx]), Array.toList_push, Array.size_push, List.append_assoc,
      List.range_succ_eq_map, List.map_cons, List.map_map, Nat.add_zero]
    congr 1
    show _ :: _ = _ :: _
    congr 1
    apply List.map_congr_left
    intro j _
    show kByte (kIter ((out.size + 1 + j) / 136 + 1) a0) ((out.size + 1 + j) % 136) =
      kByte (kIter ((out.size + (j + 1)) / 136 + 1) a0) ((out.size + (j + 1)) % 136)
    rw [show out.size + 1 + j = out.size + (j + 1) by omega]

theorem kSponge_range (I : List UInt8) (n : Nat) :
    kSponge 136 I n = (List.range n).map fun j => kByte (kIter (j / 136 + 1) (kPadded 136 I)) (j % 136) := by
  unfold kSponge
  rw [kSqueeze_range n (kPadded 136 I) (kPadded 136 I) #[] rfl]
  show [] ++ _ = _
  rw [List.nil_append]
  apply List.map_congr_left
  intro j _
  show kByte (kIter ((0 + j) / 136 + 1) _) ((0 + j) % 136) = _
  rw [Nat.zero_add]

/-- The first 136 bytes of SHAKE256 of the base model are the sponge of the specification around
    `keccakF`. -/
theorem shake256_shakeP (I : List UInt8) (n : Nat) (hn : n ≤ 136) :
    (shake256 I n).map UInt8.toNat = shakeP keccakF (I.map UInt8.toNat) n := by
  rw [shake256_copy, kSponge_range, List.map_map]
  unfold shakeP squeeze
  apply List.map_congr_left
  intro j hj
  have hj' : j < 136 := Nat.lt_of_lt_of_le (List.mem_range.mp hj) hn
  show (kByte (kIter (j / 136 + 1) (kPadded 136 I)) (j % 136)).toNat = _
  rw [Nat.div_eq_of_lt hj', Nat.mod_eq_of_lt hj', kByte_toNat]
  show fnA (kPermute (kPadded 136 I)) (j / 8) / 256 ^ (j % 8) % 256 = _
  rw [(padded_absorb I).2]

theorem kIter_size (k : Nat) (a : Array UInt64) (h : a.size = 25) : (kIter k a).size = 25 := by
  induction k generalizing a with
  | zero => exact h
  | succ k ih => exact ih _ (kPermute_size a h)

/-- m blocks of output after the state a are `blocks` of the specification. -/
theorem blocks_range : ∀ (m : Nat) (a : Array UInt64), a.size = 25 →
    (List.range (136 * m)).map (fun j => (kByte (kIter (j / 136 + 1) a) (j % 136)).toNat) =
      blocks keccakF m (fnA a) := by
  intro m
  induction m with
  | zero => intro a _; rfl
  | succ m ih =>
    intro a ha
    rw [show 136 * (m + 1) = 136 + 136 * m by omega, List.range_add, List.map_append, List.map_map]
    show _ = squeeze (keccakF (fnA a)) 136 ++ blocks keccakF m (keccakF (fnA a))
    rw [← fnA_permute a ha, ← ih (kPermute a) (kPermute_size a ha)]
    congr 1
    · unfold squeeze
      apply List.map_congr_left
      intro j hj
      have hj' := List.mem_range.mp hj
      rw [Nat.div_eq_of_lt hj', Nat.mod_eq_of_lt hj', kByte_toNat]
      rfl
    · apply List.map_congr_left
      intro j _
      show (kByte (kIter ((136 + j) / 136 + 1) a) ((136 + j) % 136)).toNat =
        (kByte (kIter (j / 136 + 1) (kPermute a)) (j % 136)).toNat
      rw [show (136 + j) / 136 = j / 136 + 1 by omega, show (136 + j) % 136 = j % 136 by omega]
      rfl

/-! The helper and the XOF of the base model. -/

/-- The helper of the statements below: the first 136 bytes of the sponge around `keccakF`. On a
    list of bytes this is SHAKE256 of the base model (`shakeK_shake256`). -/
def shakeK (I : List Nat) : List Nat := shakeP keccakF I 136

theorem shakeK_length (I : List Nat) : (shakeK I).length = 136 := squeeze_length _ _

theorem shakeK_lt (I : List Nat) : ∀ v ∈ shakeK I, v < 256 := squeeze_lt _ _

theorem shakeK_shake256 (I : List UInt8) : shakeK (I.map UInt8.toNat) = (shake256 I 136).map UInt8.toNat :=
  (shake256_shakeP I 136 (Nat.le_refl _)).symm

/-- The challenge tape of the host with n more blocks is SHAKE256 of the base model on 136 (n + 1)
    bytes. -/
theorem shake256_tape (ct : List UInt8) (n : Nat) :
    (shake256 ct (136 * (n + 1))).map UInt8.toNat = tapeN shakeK keccakF n (ct.map UInt8.toNat) := by
  rw [shake256_copy, kSponge_range, List.map_map]
  have hp := padded_absorb ct
  have hb := blocks_range (n + 1) (kPadded 136 ct) hp.1
  show (List.range (136 * (n + 1))).map (fun j => (kByte (kIter (j / 136 + 1) (kPadded 136 ct)) (j % 136)).toNat) = _
  rw [hb]
  show squeeze (keccakF (fnA (kPadded 136 ct))) 136 ++ blocks keccakF n (keccakF (fnA (kPadded 136 ct))) = _
  rw [← fnA_permute _ hp.1, hp.2]
  rfl

theorem squeeze_take (S : Nat → Nat) (m n : Nat) (h : m ≤ n) : (squeeze S n).take m = squeeze S m := by
  unfold squeeze
  rw [← List.map_take, List.take_range, Nat.min_eq_left h]

theorem map_ofNat_toNat (l : List UInt8) : (l.map UInt8.toNat).map UInt8.ofNat = l := by
  induction l with
  | nil => rfl
  | cons x xs ih =>
    show UInt8.ofNat x.toNat :: (xs.map UInt8.toNat).map UInt8.ofNat = _
    rw [ih, ofNat_toNat]

theorem fips_hash (blocksA blocksC : Nat) (I : Bytes) (n : Nat) : (fips blocksA blocksC).hash I n = shake256 I n := rfl

theorem fips_ball (blocksA blocksC : Nat) (ct : Bytes) : (fips blocksA blocksC).ball ct = shake256 ct (136 * blocksC) :=
  rfl

/-- The XOF `fips` of the base model with n + 1 blocks of challenge tape is the XOF of the statements
    of Host/Full.lean for the helper `shakeK` and the permutation `keccakF`. -/
theorem xofN_fips (blocksA n : Nat) : XofN (fips blocksA (n + 1)) shakeK keccakF n where
  h64 I := by
    rw [fips_hash, show shakeK (I.map UInt8.toNat) = squeeze (absorb keccakF (I.map UInt8.toNat)) 136 from rfl,
      squeeze_take _ 64 136 (by decide), ← map_ofNat_toNat (shake256 I 64), shake256_shakeP I 64 (by decide)]
    rfl
  h48 I := by
    rw [fips_hash, show shakeK (I.map UInt8.toNat) = squeeze (absorb keccakF (I.map UInt8.toNat)) 136 from rfl,
      squeeze_take _ 48 136 (by decide), ← map_ofNat_toNat (shake256 I 48), shake256_shakeP I 48 (by decide)]
    rfl
  tape ct := by
    rw [fips_ball, ← shake256_tape, map_ofNat_toNat]

/-- For the helper `shakeK`, the hypotheses of a transcript of 800 bytes are those of the refill: H is
    the sponge of `keccakF` by definition. -/
theorem perm800_shakeK (E : Evm3.Env3) (helper : Nat) (Y : PermEnv E helper keccakF) :
    Perm800 E shakeK helper keccakF :=
  ⟨Y.perm, Y.lanes, fun _ _ => squeeze_take _ 64 136 (by decide), Y.cdz⟩

/-- The hypotheses of the refill for `keccakF`: the helper permutes a state of 800 bytes by `keccakF`
    and the calldata reads as zero past its end. -/
theorem permEnv_keccak (E : Evm3.Env3) (helper : Nat)
    (perm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call helper (encState S) = some (encState (keccakF S)))
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) : PermEnv E helper keccakF :=
  ⟨perm, fun S _ i => keccakF_lt S i, cdz⟩

/-! The two `verify` functions of DFQ65X2 against the base model with its SHAKE256.

    `fips blocksA (n + 1)` is the XOF of MLDSA/Concrete.lean: SHAKE128 and SHAKE256 of MLDSA/Shake.lean,
    with a challenge tape of n + 1 blocks. The helper is `shakeK` on the inputs whose length is not
    800 (`shake` of `HostEnv`) and `keccakF` on a state of 800 bytes (`perm` of `PermEnv`). -/

section Final
open MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (selector)

/-- `verify(bytes,bytes32,bytes)` returns the verdict of `verifyNoble` with the XOF `fips`. -/
theorem dfq65x2_verify_fips (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l65 (fips blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65x2_verify_n_noble (fips blocksA (n + 1)) shakeK keccakF n (xofN_fips blocksA n) pk key hkey E impl helper hash fw T
    callee addr dir X Y hraw po so msg sig A hml hm hs b hb

/-- `verify(bytes,bytes,bytes,bytes)` returns the verdict of `verifyNoble` with the XOF `fips`, for a
    signature of 3,309 bytes, a context of at most 255 bytes and a transcript of any length. -/
theorem dfq65x2_verify_ctx_fips (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : verifyNoble .l65 (fips blocksA (n + 1)) pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65x2_verify_ctx_n_noble (fips blocksA (n + 1)) shakeK keccakF n (xofN_fips blocksA n) pk key hkey E impl helper hash fw
    T callee addr dir X (perm800_shakeK E helper Y) hraw po mo so co msg sig ctx A hsl hcl hm hs hc b hb

/-- An accepting run of `verify(bytes,bytes32,bytes)`: `verifyNoble` with the XOF `fips` does not reject
    the message and the signature read in the calldata, for any number of blocks of challenge tape. -/
theorem dfq65x2_verify_sound_fips (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      verifyNoble .l65 (fips blocksA (n + 1)) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false :=
  dfq65x2_verify_sound_n_noble (fips blocksA (n + 1)) shakeK keccakF n (xofN_fips blocksA n) pk key hkey E impl helper hash
    fw T callee addr dir X Y hraw hsel h4 hsz hok

/-- An accepting run of `verify(bytes,bytes,bytes,bytes)`. -/
theorem dfq65x2_verify_ctx_sound_fips (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      verifyNoble .l65 (fips blocksA (n + 1)) pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) ≠ some false :=
  dfq65x2_verify_ctx_sound_n_noble (fips blocksA (n + 1)) shakeK keccakF n (xofN_fips blocksA n) pk key hkey E impl helper
    hash fw T callee addr dir X (perm800_shakeK E helper Y) hraw hsel h4 hsz hok

end Final

end MLDSA.KS.Host
