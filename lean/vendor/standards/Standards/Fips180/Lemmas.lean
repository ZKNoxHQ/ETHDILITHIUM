import Standards.Basic.Lemmas
import Standards.Fips180

/-! What FIPS 180-4 asserts of its operations, and its loops in closed form, without Mathlib. -/
namespace Standards.Fips180
variable {w : Nat}

/-! ## Words -/

theorem bitsMsb_word (X : Vector Bool w) : bitsMsb (word X) = X := bitsMsb_ofNat_natOfBitsMsb X

theorem word_bitsMsb (x : Word w) : word (bitsMsb x) = x := bitsMsb_inj (bitsMsb_word _)

/-- The word represents the integer that its bits write, the most significant first. -/
theorem toNat_word (X : Vector Bool w) : (word X).toNat = natOfBitsMsb X := by
  conv => rhs; rw [← bitsMsb_word X]
  simp [natOfBitsMsb, bitsMsb, Vector.toList_reverse, natOfBitsLsb_bitsLsb]

/-- An integer below `2^(2w)` is a pair of words. -/
theorem bitsMsb_pair (x y : Word w) :
    bitsMsb (.ofNat (w + w) (2 ^ w * x.toNat + y.toNat)) = bitsMsb x ++ bitsMsb y := by
  rw [← bitsMsb_append]
  congr 1
  apply BitVec.eq_of_toNat_eq
  rw [BitVec.toNat_ofNat, BitVec.toNat_append, ← Nat.shiftLeft_add_eq_or_of_lt y.isLt, Nat.shiftLeft_eq, Nat.mul_comm]
  refine Nat.mod_eq_of_lt ?_
  have := Nat.mul_le_mul_right (2 ^ w) (Nat.succ_le_of_lt x.isLt); have := y.isLt
  rw [Nat.pow_add]; rw [Nat.succ_mul] at *; omega

theorem toNat_add (x y : Word w) : (x + y).toNat = (x.toNat + y.toNat) % 2 ^ w := BitVec.toNat_add x y

theorem bitsMsb_shiftLeft (x : Word w) (n : Nat) (h : n ≤ w) :
    (bitsMsb (x <<< n)).toList = (bitsMsb x).toList.drop n ++ (zeros n).toList := by
  refine List.ext_getElem (by simp; omega) fun i hi _ => ?_
  simp at hi
  simp [List.getElem_append]
  split
  · simp [show ¬ w - 1 - i < n by omega]; congr 1; omega
  · simp [show w - 1 - i < n by omega]

theorem bitsMsb_shiftRight (x : Word w) (n : Nat) (h : n ≤ w) :
    (bitsMsb (x >>> n)).toList = (zeros n).toList ++ (bitsMsb x).toList.take (w - n) := by
  refine List.ext_getElem (by simp; omega) fun i hi _ => ?_
  simp at hi
  simp [List.getElem_append]
  split
  · exact BitVec.getLsbD_of_ge _ _ (by omega)
  · rw [← BitVec.getLsbD_eq_getElem]; congr 1; omega

theorem ROTR_eq_rotateRight (n : Nat) (x : Word w) (h) : ROTR n x h = x.rotateRight n := by
  rw [BitVec.rotateRight_eq_rotateRightAux_of_lt h]; rfl

theorem ROTL_eq_rotateLeft (n : Nat) (x : Word w) (h) : ROTL n x h = x.rotateLeft n := by
  rw [BitVec.rotateLeft_eq_rotateLeftAux_of_lt h]; rfl

theorem ROTL_eq_ROTR (n : Nat) (x : Word w) (h : 0 < n ∧ n < w) : ROTL n x = ROTR (w - n) x := by
  simp [ROTL, ROTR, show w - (w - n) = n by omega, BitVec.or_comm]

theorem ROTR_eq_ROTL (n : Nat) (x : Word w) (h : 0 < n ∧ n < w) : ROTR n x = ROTL (w - n) x := by
  simp [ROTL, ROTR, show w - (w - n) = n by omega, BitVec.or_comm]

theorem Ch_eq_or (x y z : Word w) : Ch x y z = (x &&& y) ||| (~~~x &&& z) := by
  ext i; simp only [Ch, BitVec.getElem_xor, BitVec.getElem_and, BitVec.getElem_or, BitVec.getElem_not]
  cases x[i] <;> simp

theorem Maj_eq_or (x y z : Word w) : Maj x y z = (x &&& y) ||| (x &&& z) ||| (y &&& z) := by
  ext i; simp only [Maj, BitVec.getElem_xor, BitVec.getElem_and, BitVec.getElem_or]
  cases x[i] <;> cases y[i] <;> simp

/-! ## Padding and parsing -/

theorem pad512_eq (M : Bits) (h) : ∃ k, (M.length + 1 + k) % 512 = 448 ∧ k < 512 ∧
    pad512 M h = M ++ [1] ++ .replicate k 0 ++ (bitsMsb (n := 64) (.ofNat _ M.length)).toList :=
  ⟨((448 - (M.length + 1)) mod 512).val, by simp; omega, Fin.isLt _, by simp [pad512, BitVec.ofNatLT_eq_ofNat]⟩

theorem length_pad512 (M : Bits) (h) : 512 ∣ (pad512 M h).length := by
  obtain ⟨k, hk, -, e⟩ := pad512_eq M h
  simp [e]; omega

theorem pad512_append (X Y : Bits) (h) :
    pad512 (X ++ Y) h = X ++ (pad512 ((zeros X.length).toList ++ Y) (by simpa using h)).drop X.length := by
  simp [pad512]

theorem getElem_parse512 (P : Bits) (i j : Nat) (hi : i < P.length / 512) (hj : j < 16) :
    (parse512 P)[i][j] = .ofNat 32 (natOfBitsMsb ((P.drop (32 * (16 * i + j))).take 32)) := by
  simp only [parse512, word, Vector.getElem_ofFn, toList_block, List.drop_take, List.take_take, List.drop_drop]
  congr 4 <;> omega

/-- The words of the blocks are the string, in order. -/
theorem getElem_bitsMsb_parse512 (P : Bits) (i j k : Nat) (hi : i < P.length / 512) (hj : j < 16) (hk : k < 32) :
    (bitsMsb (parse512 P)[i][j])[k] = P[512 * i + 32 * j + k] := by
  simp only [parse512, Vector.getElem_ofFn, bitsMsb_word]
  simp [block, Nat.add_assoc]

theorem parse512_append (X Y : Bits) (h : 512 ∣ X.length) :
    (parse512 (X ++ Y)).toList = (parse512 X).toList ++ (parse512 Y).toList := by
  refine List.ext_getElem (by simp; omega) fun i hi _ => Vector.ext fun j hj => ?_
  simp only [Vector.length_toList, List.length_append] at hi
  simp only [List.getElem_append, Vector.getElem_toList, Vector.length_toList]
  split <;> rw [getElem_parse512, getElem_parse512] <;> congr 2
  · rw [List.drop_append_of_le_length (by omega), List.take_append_of_le_length (by simp; omega)]
  · rw [List.drop_append, List.drop_eq_nil_of_le (by omega), List.nil_append]; congr 2; omega

theorem pad1024_eq (M : Bits) (h) : ∃ k, (M.length + 1 + k) % 1024 = 896 ∧ k < 1024 ∧
    pad1024 M h = M ++ [1] ++ .replicate k 0 ++ (bitsMsb (n := 128) (.ofNat _ M.length)).toList :=
  ⟨((896 - (M.length + 1)) mod 1024).val, by simp; omega, Fin.isLt _, by simp [pad1024, BitVec.ofNatLT_eq_ofNat]⟩

theorem length_pad1024 (M : Bits) (h) : 1024 ∣ (pad1024 M h).length := by
  obtain ⟨k, hk, -, e⟩ := pad1024_eq M h
  simp [e]; omega

theorem pad1024_append (X Y : Bits) (h) :
    pad1024 (X ++ Y) h = X ++ (pad1024 ((zeros X.length).toList ++ Y) (by simpa using h)).drop X.length := by
  simp [pad1024]

theorem getElem_parse1024 (P : Bits) (i j : Nat) (hi : i < P.length / 1024) (hj : j < 16) :
    (parse1024 P)[i][j] = .ofNat 64 (natOfBitsMsb ((P.drop (64 * (16 * i + j))).take 64)) := by
  simp only [parse1024, word, Vector.getElem_ofFn, toList_block, List.drop_take, List.take_take, List.drop_drop]
  congr 4 <;> omega

/-- The words of the blocks are the string, in order. -/
theorem getElem_bitsMsb_parse1024 (P : Bits) (i j k : Nat) (hi : i < P.length / 1024) (hj : j < 16) (hk : k < 64) :
    (bitsMsb (parse1024 P)[i][j])[k] = P[1024 * i + 64 * j + k] := by
  simp only [parse1024, Vector.getElem_ofFn, bitsMsb_word]
  simp [block, Nat.add_assoc]

theorem parse1024_append (X Y : Bits) (h : 1024 ∣ X.length) :
    (parse1024 (X ++ Y)).toList = (parse1024 X).toList ++ (parse1024 Y).toList := by
  refine List.ext_getElem (by simp; omega) fun i hi _ => Vector.ext fun j hj => ?_
  simp only [Vector.length_toList, List.length_append] at hi
  simp only [List.getElem_append, Vector.getElem_toList, Vector.length_toList]
  split <;> rw [getElem_parse1024, getElem_parse1024] <;> congr 2
  · rw [List.drop_append_of_le_length (by omega), List.take_append_of_le_length (by simp; omega)]
  · rw [List.drop_append, List.drop_eq_nil_of_le (by omega), List.nil_append]; congr 2; omega

/-! ## Hash computation -/

theorem foldl_finRange {α β : Type} {N : Nat} (f : β → α → β) (b : β) (M : Vector α N) :
    (List.finRange N).foldl (fun b i => f b M[i]) b = M.toList.foldl f b := by
  rw [← List.foldl_map (f := fun i : Fin N => M[i])]
  congr 1
  exact List.ext_getElem (by simp) (by simp)

theorem SHA1.getElem_schedule_of_lt (M : Block 32) {n t : Nat} (h : t < n) :
    (schedule M n)[t] = (schedule M (t + 1))[t] := by
  induction n with
  | zero => omega
  | succ n ih =>
    by_cases e : t = n
    · subst e; rfl
    · rw [schedule, Vector.getElem_push_lt (by omega), ih (by omega)]

/-- The message schedule satisfies the recurrence of step 1. -/
theorem SHA1.getElem_schedule (M : Block 32) {n t : Nat} (h : t < n) :
    let W := schedule M n
    W[t] = if h : t ≤ 15 then M[t] else ROTL 1 (W[t - 3] ^^^ W[t - 8] ^^^ W[t - 14] ^^^ W[t - 16]) := by
  intro W
  rw [getElem_schedule_of_lt, schedule, Vector.getElem_push_eq]
  split
  · rfl
  · simp only [W, getElem_schedule_of_lt M (n := n), getElem_schedule_of_lt M (n := t)]

theorem SHA256.getElem_schedule_of_lt (M : Block 32) {n t : Nat} (h : t < n) :
    (schedule M n)[t] = (schedule M (t + 1))[t] := by
  induction n with
  | zero => omega
  | succ n ih =>
    by_cases e : t = n
    · subst e; rfl
    · rw [schedule, Vector.getElem_push_lt (by omega), ih (by omega)]

/-- The message schedule satisfies the recurrence of step 1. -/
theorem SHA256.getElem_schedule (M : Block 32) {n t : Nat} (h : t < n) :
    let W := schedule M n
    W[t] = if h : t ≤ 15 then M[t] else σ1 W[t - 2] + W[t - 7] + σ0 W[t - 15] + W[t - 16] := by
  intro W
  rw [getElem_schedule_of_lt, schedule, Vector.getElem_push_eq]
  split
  · rfl
  · simp only [W, getElem_schedule_of_lt M (n := n), getElem_schedule_of_lt M (n := t)]

theorem SHA512.getElem_schedule_of_lt (M : Block 64) {n t : Nat} (h : t < n) :
    (schedule M n)[t] = (schedule M (t + 1))[t] := by
  induction n with
  | zero => omega
  | succ n ih =>
    by_cases e : t = n
    · subst e; rfl
    · rw [schedule, Vector.getElem_push_lt (by omega), ih (by omega)]

/-- The message schedule satisfies the recurrence of step 1. -/
theorem SHA512.getElem_schedule (M : Block 64) {n t : Nat} (h : t < n) :
    let W := schedule M n
    W[t] = if h : t ≤ 15 then M[t] else σ1 W[t - 2] + W[t - 7] + σ0 W[t - 15] + W[t - 16] := by
  intro W
  rw [getElem_schedule_of_lt, schedule, Vector.getElem_push_eq]
  split
  · rfl
  · simp only [W, getElem_schedule_of_lt M (n := n), getElem_schedule_of_lt M (n := t)]

theorem SHA1.hashComputation_eq {N : Nat} (H : Vector (Word 32) 5) (M : Vector (Block 32) N) :
    hashComputation H M = M.toList.foldl processBlock H := by
  simp only [hashComputation, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure]
  exact foldl_finRange ..

theorem SHA256.hashComputation_eq {N : Nat} (H : Vector (Word 32) 8) (M : Vector (Block 32) N) :
    hashComputation H M = M.toList.foldl processBlock H := by
  simp only [hashComputation, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure]
  exact foldl_finRange ..

theorem SHA512.hashComputation_eq {N : Nat} (H : Vector (Word 64) 8) (M : Vector (Block 64) N) :
    hashComputation H M = M.toList.foldl processBlock H := by
  simp only [hashComputation, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure]
  exact foldl_finRange ..

/-- Whole blocks at the start of a message can be processed before the rest is known, and the rest needs only
their number and the hash value after them. -/
theorem SHA1.hashComputation_append (H : Vector (Word 32) 5) (X Y : Bits) (hX : 512 ∣ X.length) (h) :
    hashComputation H (parse512 (pad512 (X ++ Y) h)) = hashComputation (hashComputation H (parse512 X))
      (parse512 ((pad512 ((zeros X.length).toList ++ Y) (by simpa using h)).drop X.length)) := by
  simp only [hashComputation_eq]
  rw [pad512_append X Y, parse512_append X _ hX, List.foldl_append]

/-- Whole blocks at the start of a message can be processed before the rest is known, and the rest needs only
their number and the hash value after them. -/
theorem SHA256.hashComputation_append (H : Vector (Word 32) 8) (X Y : Bits) (hX : 512 ∣ X.length) (h) :
    hashComputation H (parse512 (pad512 (X ++ Y) h)) = hashComputation (hashComputation H (parse512 X))
      (parse512 ((pad512 ((zeros X.length).toList ++ Y) (by simpa using h)).drop X.length)) := by
  simp only [hashComputation_eq]
  rw [pad512_append X Y, parse512_append X _ hX, List.foldl_append]

/-- Whole blocks at the start of a message can be processed before the rest is known, and the rest needs only
their number and the hash value after them. -/
theorem SHA512.hashComputation_append (H : Vector (Word 64) 8) (X Y : Bits) (hX : 1024 ∣ X.length) (h) :
    hashComputation H (parse1024 (pad1024 (X ++ Y) h)) = hashComputation (hashComputation H (parse1024 X))
      (parse1024 ((pad1024 ((zeros X.length).toList ++ Y) (by simpa using h)).drop X.length)) := by
  simp only [hashComputation_eq]
  rw [pad1024_append X Y, parse1024_append X _ hX, List.foldl_append]

/-- Step 3 for one `t`. -/
def SHA1.round (t : Fin 80) (Wt : Word 32) : Word 32 × Word 32 × Word 32 × Word 32 × Word 32 →
    Word 32 × Word 32 × Word 32 × Word 32 × Word 32
  | (a, b, c, d, e) => (ROTL 5 a + f t b c d + e + K t + Wt, a, ROTL 30 b, c, d)

theorem SHA1.processBlock_eq (H : Vector (Word 32) 5) (M : Block 32) : processBlock H M =
    let s := (List.finRange 80).foldl (fun s t => round t (schedule M 80)[t] s)
      (H[0], H[1], H[2], H[3], H[4])
    #v[s.1 + H[0], s.2.1 + H[1], s.2.2.1 + H[2], s.2.2.2.1 + H[3], s.2.2.2.2 + H[4]] := by
  simp only [processBlock, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure]
  generalize List.finRange _ = ts, schedule M _ = W
  rfl

/-- Step 3 for one `t`. -/
def SHA256.round (Kt Wt : Word 32) :
    Word 32 × Word 32 × Word 32 × Word 32 × Word 32 × Word 32 × Word 32 × Word 32 →
    Word 32 × Word 32 × Word 32 × Word 32 × Word 32 × Word 32 × Word 32 × Word 32
  | (a, b, c, d, e, f, g, h) =>
    let T1 := h + Sigma1 e + Ch e f g + Kt + Wt
    (T1 + (Sigma0 a + Maj a b c), a, b, c, d + T1, e, f, g)

theorem SHA256.processBlock_eq (H : Vector (Word 32) 8) (M : Block 32) : processBlock H M =
    let s := (List.finRange 64).foldl (fun s t => round K[t] (schedule M 64)[t] s)
      (H[0], H[1], H[2], H[3], H[4], H[5], H[6], H[7])
    #v[s.1 + H[0], s.2.1 + H[1], s.2.2.1 + H[2], s.2.2.2.1 + H[3], s.2.2.2.2.1 + H[4],
      s.2.2.2.2.2.1 + H[5], s.2.2.2.2.2.2.1 + H[6], s.2.2.2.2.2.2.2 + H[7]] := by
  simp only [processBlock, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure]
  generalize List.finRange _ = ts, schedule M _ = W
  rfl

/-- Step 3 for one `t`. -/
def SHA512.round (Kt Wt : Word 64) :
    Word 64 × Word 64 × Word 64 × Word 64 × Word 64 × Word 64 × Word 64 × Word 64 →
    Word 64 × Word 64 × Word 64 × Word 64 × Word 64 × Word 64 × Word 64 × Word 64
  | (a, b, c, d, e, f, g, h) =>
    let T1 := h + Sigma1 e + Ch e f g + Kt + Wt
    (T1 + (Sigma0 a + Maj a b c), a, b, c, d + T1, e, f, g)

theorem SHA512.processBlock_eq (H : Vector (Word 64) 8) (M : Block 64) : processBlock H M =
    let s := (List.finRange 80).foldl (fun s t => round K[t] (schedule M 80)[t] s)
      (H[0], H[1], H[2], H[3], H[4], H[5], H[6], H[7])
    #v[s.1 + H[0], s.2.1 + H[1], s.2.2.1 + H[2], s.2.2.2.1 + H[3], s.2.2.2.2.1 + H[4],
      s.2.2.2.2.2.1 + H[5], s.2.2.2.2.2.2.1 + H[6], s.2.2.2.2.2.2.2 + H[7]] := by
  simp only [processBlock, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure]
  generalize List.finRange _ = ts, schedule M _ = W
  rfl

/-- Two loops keep a relation that may depend on the number of steps taken. -/
theorem foldl_finRange_rel {β γ : Type} {n : Nat} (R : Nat → β → γ → Prop) (f : β → Fin n → β) (g : γ → Fin n → γ)
    {b : β} {c : γ} (h0 : R 0 b c) (h : ∀ (i : Fin n) b c, R i b c → R (i + 1) (f b i) (g c i)) :
    R n ((List.finRange n).foldl f b) ((List.finRange n).foldl g c) := by
  have (k : Nat) (hk : k ≤ n) : R k (((List.finRange n).take k).foldl f b) (((List.finRange n).take k).foldl g c) := by
    induction k with
    | zero => exact h0
    | succ k ih =>
      rw [List.take_succ_eq_append_getElem (by simp; omega), List.foldl_append, List.foldl_append]
      simpa using h ⟨k, hk⟩ _ _ (ih (by omega))
  simpa [List.take_of_length_le] using this n (Nat.le_refl n)

theorem Alternate.val_masked (n : Nat) : (masked n).val = n % 16 := Nat.and_two_pow_sub_one_eq_mod n 4

/-- The sixteen words of 6.1.3 after the update in step 3. -/
def Alternate.queue (t : Nat) (W : Block 32) : Block 32 :=
  let s := masked t
  if t ≥ 16 then W.set s (ROTL 1 (W[masked (s + 13)] ^^^ W[masked (s + 8)] ^^^ W[masked (s + 2)] ^^^ W[s])) else W

open SHA1 in
theorem Alternate.getElem_queue (M Q : Block 32) (t : Nat) (ht : t < 80)
    (h : ∀ u (hu : u < 80), u < max t 16 → t ≤ u + 16 → Q[u % 16] = (schedule M 80)[u])
    (u : Nat) (hu : u < 80) (h1 : u < max (t + 1) 16) (h2 : t + 1 ≤ u + 16) :
    (queue t Q)[u % 16] = (schedule M 80)[u] := by
  simp only [queue, Fin.getElem_fin, val_masked]
  split
  · rw [Vector.getElem_set]
    split
    · obtain rfl : u = t := by omega
      rw [getElem_schedule M hu]
      simp only [show ¬ u ≤ 15 by omega, ↓reduceDIte]
      rw [← h (u - 3), ← h (u - 8), ← h (u - 14), ← h (u - 16)]
      · simp only [show (u % 16 + 13) % 16 = (u - 3) % 16 by omega, show (u % 16 + 8) % 16 = (u - 8) % 16 by omega,
          show (u % 16 + 2) % 16 = (u - 14) % 16 by omega, show (u - 16) % 16 = u % 16 by omega]
      all_goals omega
    · exact h u hu (by omega) (by omega)
  · exact h u hu (by omega) (by omega)

open SHA1 (schedule getElem_schedule round) in
theorem Alternate.processBlock_eq (H : Vector (Word 32) 5) (M : Block 32) :
    processBlock H M = SHA1.processBlock H M := by
  have := foldl_finRange_rel
    (fun t (q : Block 32 × _) s => q.2 = s ∧
      ∀ u (hu : u < 80), u < max t 16 → t ≤ u + 16 → q.1[u % 16] = (schedule M 80)[u])
    (fun q t => (queue t q.1, round t (queue t q.1)[masked t] q.2)) (fun s t => round t (schedule M 80)[t] s)
    (b := (M, H[0], H[1], H[2], H[3], H[4])) (c := (H[0], H[1], H[2], H[3], H[4]))
    ⟨rfl, fun u hu h _ => by
      rw [getElem_schedule M hu]; simp [show u ≤ 15 by omega, show u % 16 = u by omega]⟩
    (fun t q s ⟨e, h⟩ => ⟨by
      have := getElem_queue M q.1 t t.isLt h t t.isLt (by omega) (by omega)
      simp only [e, Fin.getElem_fin, val_masked, this], getElem_queue M q.1 t t.isLt h⟩)
  rw [SHA1.processBlock_eq, ← this.1]
  simp only [processBlock, ← apply_ite, List.forIn_pure_yield_eq_foldl, pure_bind, Id.run_pure]
  generalize List.finRange _ = ts
  refine congrArg (fun F => let s := (ts.foldl F (M, H[0], H[1], H[2], H[3], H[4])).2
    #v[s.1 + H[0], s.2.1 + H[1], s.2.2.1 + H[2], s.2.2.2.1 + H[3], s.2.2.2.2 + H[4]]) ?_
  funext q t
  by_cases h : t.val ≥ 16 <;> simp only [queue, round, h, ↓reduceIte]

/-- The alternate method yields the same message digest. -/
theorem Alternate.SHA1_eq (M : Bits) (h) : Alternate.SHA1 M h = Fips180.SHA1 M h := by
  simp only [Alternate.SHA1, Fips180.SHA1, hashComputation, SHA1.hashComputation, processBlock_eq]

/-! ## Digests and initial values -/

theorem toList_append5 (a b c d e : Vector Bool w) :
    (a ++ b ++ c ++ d ++ e).toList = [a, b, c, d, e].flatMap (·.toList) := by
  simp [-Vector.append_assoc]
theorem toList_append6 (a b c d e f : Vector Bool w) :
    (a ++ b ++ c ++ d ++ e ++ f).toList = [a, b, c, d, e, f].flatMap (·.toList) := by
  simp [-Vector.append_assoc]
theorem toList_append7 (a b c d e f g : Vector Bool w) :
    (a ++ b ++ c ++ d ++ e ++ f ++ g).toList = [a, b, c, d, e, f, g].flatMap (·.toList) := by
  simp [-Vector.append_assoc]
theorem toList_append8 (a b c d e f g h : Vector Bool w) :
    (a ++ b ++ c ++ d ++ e ++ f ++ g ++ h).toList = [a, b, c, d, e, f, g, h].flatMap (·.toList) := by
  simp [-Vector.append_assoc]

/-- The seven words that 6.3 shows are the leftmost 224 bits of the final hash value. -/
theorem SHA224_eq (M : Bits) (h) :
    let H := SHA256.hashComputation SHA224.H0 (parse512 (pad512 M))
    (SHA224 M h).toList = ([H[0], H[1], H[2], H[3], H[4], H[5], H[6], H[7]].flatMap fun x => bitsMsb x).take 224 :=
  (toList_append7 ..).trans (by simp [List.take_append, List.take_of_length_le])

theorem SHA384_eq (M : Bits) (h) : SHA384 M h =
    first 384 (SHA512.digest (SHA512.hashComputation SHA384.H0 (parse1024 (pad1024 M)))) := by
  refine Vector.toList_inj.1 ((toList_append6 ..).trans ?_)
  rw [toList_first, show (SHA512.digest _).toList = _ from toList_append8 ..]
  simp [List.take_append, List.take_of_length_le]

instance : Truncation 224 := ⟨by decide⟩
instance : Truncation 256 := ⟨by decide⟩

theorem SHA512_224.H0_eq : H0 = SHA512_t.H0 224 := by decide +kernel
theorem SHA512_256.H0_eq : H0 = SHA512_t.H0 256 := by decide +kernel

theorem SHA512_224_eq (M : Bits) (h) : SHA512_224 M h = SHA512_t 224 M h := by
  simp only [SHA512_224, SHA512_t, SHA512_224.H0_eq]
theorem SHA512_256_eq (M : Bits) (h) : SHA512_256 M h = SHA512_t 256 M h := by
  simp only [SHA512_256, SHA512_t, SHA512_256.H0_eq]

/-! ## Intermediate hash values -/

/-- `F` needs of the first `m` bits of a message only what `start` makes of them, and goes on from there as `resume`. -/
def Resumes {S : Type} {m d max : Nat} (F : (M : Bits) → M.length < max → Vector Bool d) (start : Vector Bool m → S)
    (resume : S → (Y : Bits) → m + Y.length < max → Vector Bool d) : Prop :=
  ∀ X Y h, F (X.toList ++ Y) h = resume (start X) Y (by simpa using h)

/-- The blocks after the first, for a message that has `Y` after its first block. -/
def rest512 (Y : Bits) (h : 512 + Y.length < 2 ^ 64) :=
  parse512 ((pad512 ((zeros 512).toList ++ Y) (by rwa [List.length_append, Vector.length_toList])).drop 512)
def rest1024 (Y : Bits) (h : 1024 + Y.length < 2 ^ 128) :=
  parse1024 ((pad1024 ((zeros 1024).toList ++ Y) (by rwa [List.length_append, Vector.length_toList])).drop 1024)

theorem SHA1.hashComputation_block (H : Vector (Word 32) 5) (X : Vector Bool 512) (Y : Bits) (h) :
    hashComputation H (parse512 (pad512 (X.toList ++ Y) h)) =
      hashComputation (hashComputation H (parse512 X)) (rest512 Y (by simpa using h)) := by
  have (n : Nat) (e : n = 512) (h h') :
      (parse512 ((pad512 ((zeros n).toList ++ Y) h).drop n)).toList = (rest512 Y h').toList := by subst e; rfl
  rw [hashComputation_append _ _ _ (by simp), hashComputation_eq, this _ Vector.length_toList, ← hashComputation_eq]

theorem SHA256.hashComputation_block (H : Vector (Word 32) 8) (X : Vector Bool 512) (Y : Bits) (h) :
    hashComputation H (parse512 (pad512 (X.toList ++ Y) h)) =
      hashComputation (hashComputation H (parse512 X)) (rest512 Y (by simpa using h)) := by
  have (n : Nat) (e : n = 512) (h h') :
      (parse512 ((pad512 ((zeros n).toList ++ Y) h).drop n)).toList = (rest512 Y h').toList := by subst e; rfl
  rw [hashComputation_append _ _ _ (by simp), hashComputation_eq, this _ Vector.length_toList, ← hashComputation_eq]

theorem SHA512.hashComputation_block (H : Vector (Word 64) 8) (X : Vector Bool 1024) (Y : Bits) (h) :
    hashComputation H (parse1024 (pad1024 (X.toList ++ Y) h)) =
      hashComputation (hashComputation H (parse1024 X)) (rest1024 Y (by simpa using h)) := by
  have (n : Nat) (e : n = 1024) (h h') :
      (parse1024 ((pad1024 ((zeros n).toList ++ Y) h).drop n)).toList = (rest1024 Y h').toList := by subst e; rfl
  rw [hashComputation_append _ _ _ (by simp), hashComputation_eq, this _ Vector.length_toList, ← hashComputation_eq]

/-- Each function goes on from the hash value after the first block. -/
theorem SHA1_resumes : ∃ digest : Vector (Word 32) 5 → Vector Bool 160, Resumes (@SHA1)
    (fun X => SHA1.hashComputation SHA1.H0 (parse512 X)) fun H Y h => digest (SHA1.hashComputation H (rest512 Y h)) :=
  ⟨fun H => bitsMsb H[0] ++ bitsMsb H[1] ++ bitsMsb H[2] ++ bitsMsb H[3] ++ bitsMsb H[4],
    fun X Y h => by simp only [SHA1, SHA1.hashComputation_block]⟩

theorem SHA224_resumes : ∃ digest : Vector (Word 32) 8 → Vector Bool 224, Resumes (@SHA224)
    (fun X => SHA256.hashComputation SHA224.H0 (parse512 X)) fun H Y h => digest (SHA256.hashComputation H (rest512 Y h)) :=
  ⟨fun H => bitsMsb H[0] ++ bitsMsb H[1] ++ bitsMsb H[2] ++ bitsMsb H[3] ++ bitsMsb H[4] ++ bitsMsb H[5] ++
    bitsMsb H[6],
    fun X Y h => by simp only [SHA224, SHA256.hashComputation_block]⟩

theorem SHA256_resumes : ∃ digest : Vector (Word 32) 8 → Vector Bool 256, Resumes (@SHA256)
    (fun X => SHA256.hashComputation SHA256.H0 (parse512 X)) fun H Y h => digest (SHA256.hashComputation H (rest512 Y h)) :=
  ⟨fun H => bitsMsb H[0] ++ bitsMsb H[1] ++ bitsMsb H[2] ++ bitsMsb H[3] ++ bitsMsb H[4] ++ bitsMsb H[5] ++
    bitsMsb H[6] ++ bitsMsb H[7],
    fun X Y h => by simp only [SHA256, SHA256.hashComputation_block]⟩

theorem SHA384_resumes : ∃ digest : Vector (Word 64) 8 → Vector Bool 384, Resumes (@SHA384)
    (fun X => SHA512.hashComputation SHA384.H0 (parse1024 X)) fun H Y h => digest (SHA512.hashComputation H (rest1024 Y h)) :=
  ⟨fun H => bitsMsb H[0] ++ bitsMsb H[1] ++ bitsMsb H[2] ++ bitsMsb H[3] ++ bitsMsb H[4] ++ bitsMsb H[5],
    fun X Y h => by simp only [SHA384, SHA512.hashComputation_block]⟩

theorem SHA512_resumes : ∃ digest : Vector (Word 64) 8 → Vector Bool 512, Resumes (@SHA512)
    (fun X => SHA512.hashComputation SHA512.H0 (parse1024 X)) fun H Y h => digest (SHA512.hashComputation H (rest1024 Y h)) :=
  ⟨SHA512.digest,
    fun X Y h => by simp only [SHA512, SHA512.hashComputation_block]⟩

theorem SHA512_224_resumes : ∃ digest : Vector (Word 64) 8 → Vector Bool 224, Resumes (@SHA512_224)
    (fun X => SHA512.hashComputation SHA512_224.H0 (parse1024 X)) fun H Y h => digest (SHA512.hashComputation H (rest1024 Y h)) :=
  ⟨fun H => first 224 (SHA512.digest H),
    fun X Y h => by simp only [SHA512_224, SHA512.hashComputation_block]⟩

theorem SHA512_256_resumes : ∃ digest : Vector (Word 64) 8 → Vector Bool 256, Resumes (@SHA512_256)
    (fun X => SHA512.hashComputation SHA512_256.H0 (parse1024 X)) fun H Y h => digest (SHA512.hashComputation H (rest1024 Y h)) :=
  ⟨fun H => first 256 (SHA512.digest H),
    fun X Y h => by simp only [SHA512_256, SHA512.hashComputation_block]⟩

end Standards.Fips180
