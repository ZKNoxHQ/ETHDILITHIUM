import Standards.Fips180.Lemmas

/-! Functions that are proved equal to the definitions and replace them in compiled code: rounds on machine
words, parsing in one pass, and the functions on bytes without a detour through bits. -/
namespace Standards.Fips180.Fast
variable {α β : Type}

/-! ## Parsing -/

def pieces (r : Nat) (f : List α → β) : Nat → List α → Array β → Array β
  | 0, _, acc => acc
  | n + 1, X, acc => pieces r f n (X.drop r) (acc.push (f (X.take r)))

theorem pieces_eq (r : Nat) (f : List α → β) (n X acc) :
    pieces r f n X acc = acc ++ ((List.range n).map fun k => f ((X.drop (r * k)).take r)).toArray := by
  induction n generalizing X acc with
  | zero => simp [pieces]
  | succ n ih => simp [pieces, ih, List.range_succ_eq_map, Function.comp_def, Nat.mul_succ, Nat.add_comm]

def blocks (r N : Nat) (f : List α → β) (X : List α) : Vector (Vector β 16) N :=
  let W : Vector β (16 * N) := ⟨pieces r f (16 * N) X #[], by simp [pieces_eq]⟩
  .ofFn fun i => .ofFn fun j => W[16 * i.val + j.val]

theorem getElem_blocks (r N : Nat) (f : List α → β) (X) (i j : Nat) (hi : i < N) (hj : j < 16) :
    (blocks r N f X)[i][j] = f ((X.drop (r * (16 * i + j))).take r) := by
  simp [blocks, pieces_eq]

theorem bitsOfBytesMsb_zeros (n : Nat) : bitsOfBytesMsb (.replicate n 0) = .replicate (8 * n) 0 := by
  induction n with
  | zero => rfl
  | succ n ih => rw [List.replicate_succ, bitsOfBytesMsb_cons, ih, Nat.mul_succ, Nat.add_comm,
      ← List.replicate_append_replicate]; congr 1; decide +kernel

def parse512 (P : Bits) := blocks 32 (P.length / 512) (fun X => BitVec.ofNat 32 (natOfBitsMsb X)) P

@[csimp] theorem parse512_eq : @Fips180.parse512 = @parse512 := by
  funext P; ext i hi j hj : 2; rw [getElem_parse512, parse512, getElem_blocks]

/-- Padding and parsing on bytes. -/
def preprocess512 (M : Bytes) : List (Block 32) :=
  let P := M ++ [0x80] ++ .replicate ((55 - M.length) mod 64) 0 ++
    (bytesBE (n := 8) (.ofNat _ (8 * M.length))).toList
  (blocks 4 (P.length / 64) (fun X => BitVec.ofNat 32 (natOfBytesBE X)) P).toList

theorem preprocess512_eq (M : Bytes) (h) :
    (Fips180.parse512 (pad512 (bitsOfBytesMsb M) h)).toList = preprocess512 M := by
  obtain ⟨k, hk, hk', e⟩ := pad512_eq _ h
  unfold preprocess512
  extract_lets P
  have : pad512 _ h = bitsOfBytesMsb P := by
    obtain rfl : k = 7 + 8 * ((55 - M.length) mod 64).val := by simp at hk ⊢; omega
    rw [e, ← List.replicate_append_replicate]
    simp only [P, bitsOfBytesMsb_append, bitsOfBytesMsb_bytesBE, bitsOfBytesMsb_zeros, length_bitsOfBytesMsb,
      show bitsOfBytesMsb [0x80] = [1] ++ .replicate 7 0 by decide +kernel, List.append_assoc]
  rw [this]
  refine List.ext_getElem (by simp; omega) fun i hi _ => Vector.ext fun j hj => ?_
  rw [Vector.getElem_toList, Vector.getElem_toList, getElem_parse512, getElem_blocks,
    ← natOfBitsMsb_bitsOfBytesMsb, bitsOfBytesMsb_take, bitsOfBytesMsb_drop, ← Nat.mul_assoc]

def parse1024 (P : Bits) := blocks 64 (P.length / 1024) (fun X => BitVec.ofNat 64 (natOfBitsMsb X)) P

@[csimp] theorem parse1024_eq : @Fips180.parse1024 = @parse1024 := by
  funext P; ext i hi j hj : 2; rw [getElem_parse1024, parse1024, getElem_blocks]

/-- Padding and parsing on bytes. -/
def preprocess1024 (M : Bytes) : List (Block 64) :=
  let P := M ++ [0x80] ++ .replicate ((111 - M.length) mod 128) 0 ++
    (bytesBE (n := 16) (.ofNat _ (8 * M.length))).toList
  (blocks 8 (P.length / 128) (fun X => BitVec.ofNat 64 (natOfBytesBE X)) P).toList

theorem preprocess1024_eq (M : Bytes) (h) :
    (Fips180.parse1024 (pad1024 (bitsOfBytesMsb M) h)).toList = preprocess1024 M := by
  obtain ⟨k, hk, hk', e⟩ := pad1024_eq _ h
  unfold preprocess1024
  extract_lets P
  have : pad1024 _ h = bitsOfBytesMsb P := by
    obtain rfl : k = 7 + 8 * ((111 - M.length) mod 128).val := by simp at hk ⊢; omega
    rw [e, ← List.replicate_append_replicate]
    simp only [P, bitsOfBytesMsb_append, bitsOfBytesMsb_bytesBE, bitsOfBytesMsb_zeros, length_bitsOfBytesMsb,
      show bitsOfBytesMsb [0x80] = [1] ++ .replicate 7 0 by decide +kernel, List.append_assoc]
  rw [this]
  refine List.ext_getElem (by simp; omega) fun i hi _ => Vector.ext fun j hj => ?_
  rw [Vector.getElem_toList, Vector.getElem_toList, getElem_parse1024, getElem_blocks,
    ← natOfBitsMsb_bitsOfBytesMsb, bitsOfBytesMsb_take, bitsOfBytesMsb_drop, ← Nat.mul_assoc]

/-! ## Rounds -/

namespace SHA1

def schedule (M : Block 32) : (t : Nat) → Vector UInt32 t
  | 0 => #v[]
  | t + 1 =>
    let W := schedule M t
    W.push (if h : t ≤ 15 then .ofBitVec M[t] else
      let x := W[t - 3] ^^^ W[t - 8] ^^^ W[t - 14] ^^^ W[t - 16]
      x <<< 1 ||| x >>> 31)

theorem map_schedule (M : Block 32) (t : Nat) : (schedule M t).map (·.toBitVec) = Fips180.SHA1.schedule M t := by
  induction t with
  | zero => simp [schedule, Fips180.SHA1.schedule]
  | succ t ih =>
    simp only [schedule, Fips180.SHA1.schedule, Vector.map_push, ← ih, Vector.getElem_map]
    split <;> rfl

@[inline] def f (t : Fin 80) (x y z : UInt32) : UInt32 :=
  if t.val ≤ 19 then x &&& y ^^^ ~~~x &&& z else if t.val ≤ 39 then x ^^^ y ^^^ z
  else if t.val ≤ 59 then x &&& y ^^^ x &&& z ^^^ y &&& z else x ^^^ y ^^^ z

theorem toBitVec_f (t x y z) : (f t x y z).toBitVec = Fips180.SHA1.f t x.toBitVec y.toBitVec z.toBitVec := by
  simp only [f, Fips180.SHA1.f, apply_ite UInt32.toBitVec]; rfl

def rounds (W : Vector UInt32 80) : List (Fin 80) → (a b c d e : UInt32) →
    Word 32 × Word 32 × Word 32 × Word 32 × Word 32
  | [], a, b, c, d, e => (a.toBitVec, b.toBitVec, c.toBitVec, d.toBitVec, e.toBitVec)
  | t :: ts, a, b, c, d, e =>
    rounds W ts ((a <<< 5 ||| a >>> 27) + f t b c d + e + .ofBitVec (SHA1.K t) + W[t]) a (b <<< 30 ||| b >>> 2) c d

theorem rounds_eq (W ts a b c d e) : rounds W ts a b c d e =
    ts.foldl (fun s t => Fips180.SHA1.round t W[t].toBitVec s)
      (a.toBitVec, b.toBitVec, c.toBitVec, d.toBitVec, e.toBitVec) := by
  induction ts generalizing a b c d e with
  | nil => rfl
  | cons t ts ih => rw [rounds, ih, List.foldl_cons, Fips180.SHA1.round, ← toBitVec_f]; rfl

def processBlock (H : Vector (Word 32) 5) (M : Block 32) : Vector (Word 32) 5 :=
  let s := rounds (schedule M 80) (List.finRange 80) (.ofBitVec H[0]) (.ofBitVec H[1]) (.ofBitVec H[2])
    (.ofBitVec H[3]) (.ofBitVec H[4])
  #v[s.1 + H[0], s.2.1 + H[1], s.2.2.1 + H[2], s.2.2.2.1 + H[3], s.2.2.2.2 + H[4]]

@[csimp] theorem processBlock_eq : @Fips180.SHA1.processBlock = @processBlock := by
  funext H M
  simp [Fips180.SHA1.processBlock_eq, processBlock, rounds_eq, ← map_schedule]

def hashComputation {N : Nat} (H : Vector (Word 32) 5) (M : Vector (Block 32) N) :=
  M.toList.foldl processBlock H

@[csimp] theorem hashComputation_eq : @Fips180.SHA1.hashComputation = @hashComputation := by
  funext N H M; rw [Fips180.SHA1.hashComputation_eq, processBlock_eq]; rfl

end SHA1

namespace SHA256

@[inline] def Sigma0 (x : UInt32) := (x >>> 2 ||| x <<< 30) ^^^ (x >>> 13 ||| x <<< 19) ^^^ (x >>> 22 ||| x <<< 10)
@[inline] def Sigma1 (x : UInt32) := (x >>> 6 ||| x <<< 26) ^^^ (x >>> 11 ||| x <<< 21) ^^^ (x >>> 25 ||| x <<< 7)
@[inline] def σ0 (x : UInt32) := (x >>> 7 ||| x <<< 25) ^^^ (x >>> 18 ||| x <<< 14) ^^^ x >>> 3
@[inline] def σ1 (x : UInt32) := (x >>> 17 ||| x <<< 15) ^^^ (x >>> 19 ||| x <<< 13) ^^^ x >>> 10

def K : Vector UInt32 64 := Fips180.SHA256.K.map .ofBitVec

def schedule (M : Block 32) : (t : Nat) → Vector UInt32 t
  | 0 => #v[]
  | t + 1 =>
    let W := schedule M t
    W.push (if h : t ≤ 15 then .ofBitVec M[t] else σ1 W[t - 2] + W[t - 7] + σ0 W[t - 15] + W[t - 16])

theorem map_schedule (M : Block 32) (t : Nat) : (schedule M t).map (·.toBitVec) = Fips180.SHA256.schedule M t := by
  induction t with
  | zero => simp [schedule, Fips180.SHA256.schedule]
  | succ t ih =>
    simp only [schedule, Fips180.SHA256.schedule, Vector.map_push, ← ih, Vector.getElem_map]
    split <;> rfl

def rounds (W : Vector UInt32 64) : List (Fin 64) → (a b c d e f g h : UInt32) →
    Word 32 × Word 32 × Word 32 × Word 32 × Word 32 × Word 32 × Word 32 × Word 32
  | [], a, b, c, d, e, f, g, h =>
    (a.toBitVec, b.toBitVec, c.toBitVec, d.toBitVec, e.toBitVec, f.toBitVec, g.toBitVec, h.toBitVec)
  | t :: ts, a, b, c, d, e, f, g, h =>
    let T1 := h + Sigma1 e + (e &&& f ^^^ ~~~e &&& g) + K[t] + W[t]
    rounds W ts (T1 + (Sigma0 a + (a &&& b ^^^ a &&& c ^^^ b &&& c))) a b c (d + T1) e f g

theorem rounds_eq (W ts a b c d e f g h) : rounds W ts a b c d e f g h =
    ts.foldl (fun s t => Fips180.SHA256.round K[t].toBitVec W[t].toBitVec s)
      (a.toBitVec, b.toBitVec, c.toBitVec, d.toBitVec, e.toBitVec, f.toBitVec, g.toBitVec, h.toBitVec) := by
  induction ts generalizing a b c d e f g h with
  | nil => rfl
  | cons t ts ih => exact ih ..

def processBlock (H : Vector (Word 32) 8) (M : Block 32) : Vector (Word 32) 8 :=
  let s := rounds (schedule M 64) (List.finRange 64) (.ofBitVec H[0]) (.ofBitVec H[1]) (.ofBitVec H[2])
    (.ofBitVec H[3]) (.ofBitVec H[4]) (.ofBitVec H[5]) (.ofBitVec H[6]) (.ofBitVec H[7])
  #v[s.1 + H[0], s.2.1 + H[1], s.2.2.1 + H[2], s.2.2.2.1 + H[3], s.2.2.2.2.1 + H[4],
    s.2.2.2.2.2.1 + H[5], s.2.2.2.2.2.2.1 + H[6], s.2.2.2.2.2.2.2 + H[7]]

@[csimp] theorem processBlock_eq : @Fips180.SHA256.processBlock = @processBlock := by
  funext H M
  simp [Fips180.SHA256.processBlock_eq, processBlock, rounds_eq, ← map_schedule, K]

def hashComputation {N : Nat} (H : Vector (Word 32) 8) (M : Vector (Block 32) N) :=
  M.toList.foldl processBlock H

@[csimp] theorem hashComputation_eq : @Fips180.SHA256.hashComputation = @hashComputation := by
  funext N H M; rw [Fips180.SHA256.hashComputation_eq, processBlock_eq]; rfl

end SHA256

namespace SHA512

@[inline] def Sigma0 (x : UInt64) := (x >>> 28 ||| x <<< 36) ^^^ (x >>> 34 ||| x <<< 30) ^^^ (x >>> 39 ||| x <<< 25)
@[inline] def Sigma1 (x : UInt64) := (x >>> 14 ||| x <<< 50) ^^^ (x >>> 18 ||| x <<< 46) ^^^ (x >>> 41 ||| x <<< 23)
@[inline] def σ0 (x : UInt64) := (x >>> 1 ||| x <<< 63) ^^^ (x >>> 8 ||| x <<< 56) ^^^ x >>> 7
@[inline] def σ1 (x : UInt64) := (x >>> 19 ||| x <<< 45) ^^^ (x >>> 61 ||| x <<< 3) ^^^ x >>> 6

def K : Vector UInt64 80 := Fips180.SHA512.K.map .ofBitVec

def schedule (M : Block 64) : (t : Nat) → Vector UInt64 t
  | 0 => #v[]
  | t + 1 =>
    let W := schedule M t
    W.push (if h : t ≤ 15 then .ofBitVec M[t] else σ1 W[t - 2] + W[t - 7] + σ0 W[t - 15] + W[t - 16])

theorem map_schedule (M : Block 64) (t : Nat) : (schedule M t).map (·.toBitVec) = Fips180.SHA512.schedule M t := by
  induction t with
  | zero => simp [schedule, Fips180.SHA512.schedule]
  | succ t ih =>
    simp only [schedule, Fips180.SHA512.schedule, Vector.map_push, ← ih, Vector.getElem_map]
    split <;> rfl

def rounds (W : Vector UInt64 80) : List (Fin 80) → (a b c d e f g h : UInt64) →
    Word 64 × Word 64 × Word 64 × Word 64 × Word 64 × Word 64 × Word 64 × Word 64
  | [], a, b, c, d, e, f, g, h =>
    (a.toBitVec, b.toBitVec, c.toBitVec, d.toBitVec, e.toBitVec, f.toBitVec, g.toBitVec, h.toBitVec)
  | t :: ts, a, b, c, d, e, f, g, h =>
    let T1 := h + Sigma1 e + (e &&& f ^^^ ~~~e &&& g) + K[t] + W[t]
    rounds W ts (T1 + (Sigma0 a + (a &&& b ^^^ a &&& c ^^^ b &&& c))) a b c (d + T1) e f g

theorem rounds_eq (W ts a b c d e f g h) : rounds W ts a b c d e f g h =
    ts.foldl (fun s t => Fips180.SHA512.round K[t].toBitVec W[t].toBitVec s)
      (a.toBitVec, b.toBitVec, c.toBitVec, d.toBitVec, e.toBitVec, f.toBitVec, g.toBitVec, h.toBitVec) := by
  induction ts generalizing a b c d e f g h with
  | nil => rfl
  | cons t ts ih => exact ih ..

def processBlock (H : Vector (Word 64) 8) (M : Block 64) : Vector (Word 64) 8 :=
  let s := rounds (schedule M 80) (List.finRange 80) (.ofBitVec H[0]) (.ofBitVec H[1]) (.ofBitVec H[2])
    (.ofBitVec H[3]) (.ofBitVec H[4]) (.ofBitVec H[5]) (.ofBitVec H[6]) (.ofBitVec H[7])
  #v[s.1 + H[0], s.2.1 + H[1], s.2.2.1 + H[2], s.2.2.2.1 + H[3], s.2.2.2.2.1 + H[4],
    s.2.2.2.2.2.1 + H[5], s.2.2.2.2.2.2.1 + H[6], s.2.2.2.2.2.2.2 + H[7]]

@[csimp] theorem processBlock_eq : @Fips180.SHA512.processBlock = @processBlock := by
  funext H M
  simp [Fips180.SHA512.processBlock_eq, processBlock, rounds_eq, ← map_schedule, K]

def hashComputation {N : Nat} (H : Vector (Word 64) 8) (M : Vector (Block 64) N) :=
  M.toList.foldl processBlock H

@[csimp] theorem hashComputation_eq : @Fips180.SHA512.hashComputation = @hashComputation := by
  funext N H M; rw [Fips180.SHA512.hashComputation_eq, processBlock_eq]; rfl

end SHA512

/-! ## The hash functions -/

theorem toList5 (H : Vector α 5) : H.toList = [H[0], H[1], H[2], H[3], H[4]] :=
  List.ext_getElem (by simp) fun | 0, _, _ | 1, _, _ | 2, _, _ | 3, _, _ | 4, _, _ => rfl
theorem toList8 (H : Vector α 8) : H.toList = [H[0], H[1], H[2], H[3], H[4], H[5], H[6], H[7]] :=
  List.ext_getElem (by simp) fun
    | 0, _, _ | 1, _, _ | 2, _, _ | 3, _, _ | 4, _, _ | 5, _, _ | 6, _, _ | 7, _, _ => rfl

theorem length_bits {w : Nat} (H : List (Word w)) : (H.flatMap fun x => (bitsMsb x).toList).length = H.length * w := by
  induction H <;> simp_all [Nat.succ_mul, Nat.add_comm]

theorem bits_bytes {k : Nat} (H : List (Word (8 * k))) :
    bitsOfBytesMsb (H.flatMap fun x => bytesBE x) = H.flatMap fun x => bitsMsb x := by
  induction H <;> simp_all [bitsOfBytesMsb_bytesBE]

/-- The first `L` bytes of a hash value. -/
def digest {k n : Nat} (L : Nat) (H : Vector (Word (8 * k)) n) (h : L ≤ n * k := by decide) : Vector Byte L :=
  first L (H.toList.flatMap fun x => bytesBE x) (by
    have := congrArg List.length (bits_bytes H.toList)
    rw [length_bits, length_bitsOfBytesMsb, Vector.length_toList, Nat.mul_left_comm] at this; omega)

theorem digest_eq {k n L : Nat} {H : Vector (Word (8 * k)) n} {h} {D : Vector Bool (8 * L)}
    (e : D.toList = (H.toList.flatMap fun x => bitsMsb x).take (8 * L)) : bytesOfBitsMsb D = digest L H h := by
  apply Vector.toList_inj.1 (bitsOfBytesMsb_inj _)
  rw [bitsOfBytesMsb_bytesOfBitsMsb, e, digest, toList_first, bitsOfBytesMsb_take, bits_bytes]

def SHA1 (M : Bits) (h : M.length < 2 ^ 64) : Vector Bool 160 :=
  first 160 ((SHA1.hashComputation SHA1.H0 (parse512 (pad512 M))).toList.flatMap fun x => bitsMsb x)
    (by simp [-List.length_flatMap, length_bits])

@[csimp] theorem SHA1_eq : @Fips180.SHA1 = @SHA1 := by
  funext M h
  rw [SHA1, ← Vector.toList_inj, toList_first, ← parse512_eq, ← SHA1.hashComputation_eq, toList5]
  exact (toList_append5 ..).trans (by simp [List.take_of_length_le])

def SHA1.bytes : Hash := ⟨64, 20, 2 ^ 61, fun M _ => digest (k := 4) 20
  ((preprocess512 M).foldl SHA1.processBlock SHA1.H0), by decide⟩

@[csimp] theorem SHA1.bytes_eq : @Fips180.SHA1.bytes = @bytes := by
  refine congrArg (Hash.mk 64 20 (2 ^ 61) · (by decide)) (funext fun M => funext fun h => digest_eq ?_)
  rw [SHA1_eq, ← preprocess512_eq M (by simp; omega), parse512_eq]; rfl

def SHA224 (M : Bits) (h : M.length < 2 ^ 64) : Vector Bool 224 :=
  first 224 ((SHA256.hashComputation SHA224.H0 (parse512 (pad512 M))).toList.flatMap fun x => bitsMsb x)
    (by simp [-List.length_flatMap, length_bits])

@[csimp] theorem SHA224_eq : @Fips180.SHA224 = @SHA224 := by
  funext M h
  rw [SHA224, ← Vector.toList_inj, toList_first, ← parse512_eq, ← SHA256.hashComputation_eq, toList8]
  exact (toList_append7 ..).trans (by simp [List.take_append, List.take_of_length_le])

def SHA224.bytes : Hash := ⟨64, 28, 2 ^ 61, fun M _ => digest (k := 4) 28
  ((preprocess512 M).foldl SHA256.processBlock SHA224.H0), by decide⟩

@[csimp] theorem SHA224.bytes_eq : @Fips180.SHA224.bytes = @bytes := by
  refine congrArg (Hash.mk 64 28 (2 ^ 61) · (by decide)) (funext fun M => funext fun h => digest_eq ?_)
  rw [SHA224_eq, ← preprocess512_eq M (by simp; omega), parse512_eq]; rfl

def SHA256 (M : Bits) (h : M.length < 2 ^ 64) : Vector Bool 256 :=
  first 256 ((SHA256.hashComputation SHA256.H0 (parse512 (pad512 M))).toList.flatMap fun x => bitsMsb x)
    (by simp [-List.length_flatMap, length_bits])

@[csimp] theorem SHA256_eq : @Fips180.SHA256 = @SHA256 := by
  funext M h
  rw [SHA256, ← Vector.toList_inj, toList_first, ← parse512_eq, ← SHA256.hashComputation_eq, toList8]
  exact (toList_append8 ..).trans (by simp [List.take_of_length_le])

def SHA256.bytes : Hash := ⟨64, 32, 2 ^ 61, fun M _ => digest (k := 4) 32
  ((preprocess512 M).foldl SHA256.processBlock SHA256.H0), by decide⟩

@[csimp] theorem SHA256.bytes_eq : @Fips180.SHA256.bytes = @bytes := by
  refine congrArg (Hash.mk 64 32 (2 ^ 61) · (by decide)) (funext fun M => funext fun h => digest_eq ?_)
  rw [SHA256_eq, ← preprocess512_eq M (by simp; omega), parse512_eq]; rfl

def SHA384 (M : Bits) (h : M.length < 2 ^ 128) : Vector Bool 384 :=
  first 384 ((SHA512.hashComputation SHA384.H0 (parse1024 (pad1024 M))).toList.flatMap fun x => bitsMsb x)
    (by simp [-List.length_flatMap, length_bits])

@[csimp] theorem SHA384_eq : @Fips180.SHA384 = @SHA384 := by
  funext M h
  rw [SHA384, ← Vector.toList_inj, toList_first, ← parse1024_eq, ← SHA512.hashComputation_eq, toList8]
  exact (toList_append6 ..).trans (by simp [List.take_append, List.take_of_length_le])

def SHA384.bytes : Hash := ⟨128, 48, 2 ^ 125, fun M _ => digest (k := 8) 48
  ((preprocess1024 M).foldl SHA512.processBlock SHA384.H0), by decide⟩

@[csimp] theorem SHA384.bytes_eq : @Fips180.SHA384.bytes = @bytes := by
  refine congrArg (Hash.mk 128 48 (2 ^ 125) · (by decide)) (funext fun M => funext fun h => digest_eq ?_)
  rw [SHA384_eq, ← preprocess1024_eq M (by simp; omega), parse1024_eq]; rfl

def SHA512 (M : Bits) (h : M.length < 2 ^ 128) : Vector Bool 512 :=
  first 512 ((SHA512.hashComputation SHA512.H0 (parse1024 (pad1024 M))).toList.flatMap fun x => bitsMsb x)
    (by simp [-List.length_flatMap, length_bits])

@[csimp] theorem SHA512_eq : @Fips180.SHA512 = @SHA512 := by
  funext M h
  rw [SHA512, ← Vector.toList_inj, toList_first, ← parse1024_eq, ← SHA512.hashComputation_eq, toList8]
  exact (toList_append8 ..).trans (by simp [List.take_of_length_le])

def SHA512.bytes : Hash := ⟨128, 64, 2 ^ 125, fun M _ => digest (k := 8) 64
  ((preprocess1024 M).foldl SHA512.processBlock SHA512.H0), by decide⟩

@[csimp] theorem SHA512.bytes_eq : @Fips180.SHA512.bytes = @bytes := by
  refine congrArg (Hash.mk 128 64 (2 ^ 125) · (by decide)) (funext fun M => funext fun h => digest_eq ?_)
  rw [SHA512_eq, ← preprocess1024_eq M (by simp; omega), parse1024_eq]; rfl

def SHA512_224 (M : Bits) (h : M.length < 2 ^ 128) : Vector Bool 224 :=
  first 224 ((SHA512.hashComputation SHA512_224.H0 (parse1024 (pad1024 M))).toList.flatMap fun x => bitsMsb x)
    (by simp [-List.length_flatMap, length_bits])

@[csimp] theorem SHA512_224_eq : @Fips180.SHA512_224 = @SHA512_224 := by
  funext M h
  rw [SHA512_224, ← Vector.toList_inj, toList_first, ← parse1024_eq, ← SHA512.hashComputation_eq, toList8]
  simp only [Fips180.SHA512_224, toList_first, show ∀ H, (SHA512.digest H).toList = _ from fun _ => toList_append8 ..,
    List.flatMap_cons, List.flatMap_nil]

def SHA512_224.bytes : Hash := ⟨128, 28, 2 ^ 125, fun M _ => digest (k := 8) 28
  ((preprocess1024 M).foldl SHA512.processBlock SHA512_224.H0), by decide⟩

@[csimp] theorem SHA512_224.bytes_eq : @Fips180.SHA512_224.bytes = @bytes := by
  refine congrArg (Hash.mk 128 28 (2 ^ 125) · (by decide)) (funext fun M => funext fun h => digest_eq ?_)
  rw [SHA512_224_eq, ← preprocess1024_eq M (by simp; omega), parse1024_eq]; rfl

def SHA512_256 (M : Bits) (h : M.length < 2 ^ 128) : Vector Bool 256 :=
  first 256 ((SHA512.hashComputation SHA512_256.H0 (parse1024 (pad1024 M))).toList.flatMap fun x => bitsMsb x)
    (by simp [-List.length_flatMap, length_bits])

@[csimp] theorem SHA512_256_eq : @Fips180.SHA512_256 = @SHA512_256 := by
  funext M h
  rw [SHA512_256, ← Vector.toList_inj, toList_first, ← parse1024_eq, ← SHA512.hashComputation_eq, toList8]
  simp only [Fips180.SHA512_256, toList_first, show ∀ H, (SHA512.digest H).toList = _ from fun _ => toList_append8 ..,
    List.flatMap_cons, List.flatMap_nil]

def SHA512_256.bytes : Hash := ⟨128, 32, 2 ^ 125, fun M _ => digest (k := 8) 32
  ((preprocess1024 M).foldl SHA512.processBlock SHA512_256.H0), by decide⟩

@[csimp] theorem SHA512_256.bytes_eq : @Fips180.SHA512_256.bytes = @bytes := by
  refine congrArg (Hash.mk 128 32 (2 ^ 125) · (by decide)) (funext fun M => funext fun h => digest_eq ?_)
  rw [SHA512_256_eq, ← preprocess1024_eq M (by simp; omega), parse1024_eq]; rfl

end Standards.Fips180.Fast
