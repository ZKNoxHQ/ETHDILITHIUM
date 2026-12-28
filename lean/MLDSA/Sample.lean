/- SPDX-License-Identifier: MIT
   SampleInBall from Noble 0.5.4 ml-dsa.ts and the batched ML-DSA kernels.

   Both algorithms receive the low-bit-first sign word (the first eight
   SHAKE bytes in little-endian order) and the remaining candidate bytes.
   The logical EVM model propagates byte carries through each rejection
   mask and deletes the rightmost flagged byte. It models zero padding
   of the first batch for ML-DSA-44, lane order, and the streaming restart.
   Word loads, sign-spreading constants, the mask-to-shift idiom and the
   SHAKE permutation itself are outside this model. Failure to fill a
   batch before the end of the supplied finite tape gives none. -/
import MLDSA.Params

namespace MLDSA
namespace Ball

abbrev Signed := Nat → Int
abbrev Packed := Nat → Nat
abbrev Result (α : Type) := Nat × α × List Nat

def repr (x : Int) : Nat := (x % (q : Int)).toNat

/-- Byte offset divided by eight. Each 256-bit word contains four lanes. -/
def lane (i : Nat) := i ^^^ 3

@[simp] theorem lane_lane (i : Nat) : lane (lane i) = i := by
  simp [lane, Nat.xor_assoc]

theorem lane_eq (x y : Nat) : lane x = y ↔ x = lane y := by
  constructor <;> intro h
  · rw [← h, lane_lane]
  · rw [h, lane_lane]

def pack (p : Signed) : Packed := fun k => repr (p (lane k))
def unpack (e : Packed) : Packed := fun k => e (lane k)

def encodeResult (r : Result Signed) : Result Packed :=
  (r.1, pack r.2.1, r.2.2)

-- Noble copies pre[j] into pre[i] before writing the sign to pre[j].
-- The second assignment wins when i = j.
def insertN (i j signs : Nat) (p : Signed) : Signed := fun k =>
  if k = j then 1 - 2 * ((signs % 2 : Nat) : Int)
  else if k = i then p j else p k

-- A physical lane receives either scratch word 1 or scratch word q-1.
def insertE (i j signs : Nat) (p : Packed) : Packed := fun k =>
  if k = lane j then (if signs % 2 = 0 then 1 else q - 1)
  else if k = lane i then p (lane j) else p k

theorem sign_eq (s : Nat) :
    repr (1 - 2 * ((s % 2 : Nat) : Int)) = if s % 2 = 0 then 1 else q - 1 := by
  have h : s % 2 = 0 ∨ s % 2 = 1 := by omega
  rcases h with h | h <;> rw [h] <;> decide

theorem insert_eq (i j signs : Nat) (p : Signed) :
    insertE i j signs (pack p) = pack (insertN i j signs p) := by
  funext k
  simp only [insertE, pack, insertN, lane_lane, lane_eq]
  by_cases hj : k = lane j
  · rw [if_pos hj, if_pos hj, sign_eq]
  · rw [if_neg hj, if_neg hj]
    split <;> rfl

/-- One candidate byte at a time, consuming a sign only on acceptance. -/
def noble : Nat → Nat → Nat → Signed → List Nat → Option (Result Signed)
  | 0, _, s, p, xs => some (s, p, xs)
  | _+1, _, _, _, [] => none
  | n+1, i, s, p, x :: xs =>
    if x ≤ i then noble n (i+1) (s/2) (insertN i x s p) xs
    else noble (n+1) i s p xs

/-- Find the rightmost failure in a tentative window of n accepted draws.
    A later rejected byte still fails if moved left by earlier rejections. -/
def prune : Nat → Nat → List Nat → Option (List Nat)
  | 0, _, _ => none
  | _+1, _, [] => none
  | n+1, i, x :: xs =>
    match prune n (i+1) xs with
    | some ys => some (x :: ys)
    | none => if x ≤ i then none else some xs

def Bytes (xs : List Nat) : Prop := ∀ x ∈ xs, x < 256

/-- Big-endian bytes of the assembly rejection mask, processed from the
    least significant byte up. The carry into the window is zero, since
    all lower bytes of the addend are zero. Alongside carry-out we track the
    tape with the rightmost flagged byte removed, or none if no flag. -/
def masked : Nat → Nat → List Nat → Bool × Option (List Nat)
  | 0, _, _ => (false, none)
  | _+1, _, [] => (false, none)
  | n+1, i, x :: xs =>
    let tail := masked n (i+1) xs
    let total := x + (255-i) + tail.1.toNat
    (decide (256 ≤ total), match tail.2 with
    | some ys => some (x :: ys)
    | none => if 128 ≤ x ∧ total % 256 < 128 then some xs else none)

/-- A flag always removes exactly one byte. -/
theorem masked_drop {n i : Nat} {xs ys : List Nat} (h : (masked n i xs).2 = some ys) :
    ys.Sublist xs ∧ ys.length < xs.length := by
  induction n generalizing i xs ys with
  | zero => simp [masked] at h
  | succ n ih =>
    cases xs with
    | nil => simp [masked] at h
    | cons x xs =>
      simp only [masked] at h
      cases ht : (masked n (i+1) xs).2 with
      | none =>
        simp only [ht] at h
        split at h
        · cases h
          exact ⟨(List.Sublist.refl _).cons x, by simp⟩
        · contradiction
      | some zs =>
        simp [ht] at h
        subst ys
        exact ⟨(ih ht).1.cons₂ x, by simpa using (ih ht).2⟩

/-- If all less significant lanes passed, the incoming carry vanishes.
    A false positive due to carry cannot be the rightmost flagged byte. -/
theorem masked_eq (n i : Nat) (xs : List Nat) (hbytes : Bytes xs)
    (hi : 128 ≤ i) (hw : i+n ≤ 256) :
    (masked n i xs).2 = prune n i xs ∧
    (prune n i xs = none → (masked n i xs).1 = false) := by
  induction n generalizing i xs with
  | zero => simp [masked, prune]
  | succ n ih =>
    cases xs with
    | nil => simp [masked, prune]
    | cons x xs =>
      have hx := hbytes x (by simp)
      have ht : Bytes xs := fun b hb => hbytes b (List.mem_cons_of_mem _ hb)
      obtain ⟨e, carry⟩ := ih (i+1) xs ht (by omega) (by omega)
      simp only [masked, prune, e]
      cases h : prune n (i+1) xs with
      | some ys => simp
      | none =>
        rw [carry h]
        simp only [Bool.toNat_false, Nat.add_zero]
        by_cases ha : x ≤ i
        · have hb : ¬(128 ≤ x ∧ (x+(255-i)) % 256 < 128) := by omega
          simp [ha, hb, show ¬256 ≤ x + (255-i) by omega]
        · have hb : 128 ≤ x ∧ (x+(255-i)) % 256 < 128 := by omega
          simp [ha, hb]

/-- No restriction on the earlier part of the window. It may contain
    any number of rejections. The remaining tape and sign bits agree too. -/
theorem prune_preserves {width start : Nat} {xs ys : List Nat}
    (h : prune width start xs = some ys) (n i s : Nat) (p : Signed)
    (hi : i ≤ start) (hn : width ≤ n) :
    noble n i s p ys = noble n i s p xs := by
  induction width generalizing start xs ys n i s p with
  | zero => simp [prune] at h
  | succ w ih =>
    cases n with
    | zero => omega
    | succ n =>
      cases xs with
      | nil => simp [prune] at h
      | cons x xs =>
        simp only [prune] at h
        cases ht : prune w (start+1) xs with
        | none =>
          by_cases hx : x ≤ start <;> simp [ht, hx] at h
          subst ys
          have hxi : ¬ x ≤ i := by omega
          rw [noble.eq_3, if_neg hxi]
        | some zs =>
          simp [ht] at h
          subst ys
          rw [noble.eq_3, noble.eq_3]
          split <;> apply ih ht <;> omega

/-- Once a batch has passed the rejection test, apply its lane moves
    without any further rejection branches. -/
def moves : Bool → Nat → Nat → Nat → Packed → List Nat → Option (Result Packed)
  | _, 0, _, s, p, xs => some (s, p, xs)
  | _, _+1, _, _, _, [] => none
  | pad, n+1, i, s, p, x :: xs =>
    let next := if pad then (fun k => if k = lane x then 0 else
        if k = lane i then p (lane x) else p k)
      else insertE i x s p
    moves false n (i+1) (s/2) next xs

theorem moves_eq (n i s : Nat) (p : Signed) (xs : List Nat)
    (h : prune n i xs = none) :
    moves false n i s (pack p) xs = (noble n i s p xs).map encodeResult := by
  induction n generalizing i s p xs with
  | zero => simp [moves, noble, encodeResult]
  | succ n ih =>
    cases xs with
    | nil => rfl
    | cons x xs =>
      cases ht : prune n (i+1) xs with
      | some zs => simp [prune, ht] at h
      | none =>
        have hx : x ≤ i := by
          by_cases hb : x ≤ i
          · exact hb
          · simp [prune, ht, hb] at h
        simp only [moves, Bool.false_eq_true, if_false, insert_eq, noble.eq_3, if_pos hx]
        exact ih _ _ _ _ ht

def batch (pad : Bool) (n i s : Nat) (e : Packed) (xs : List Nat) : Option (Result Packed) :=
  match _h : (masked n i xs).2 with
  | none => moves pad n i s e xs
  | some ys => batch pad n i s e ys
termination_by xs.length
decreasing_by exact (masked_drop (by assumption)).2

theorem batch_eq (n i s : Nat) (p : Signed) (xs : List Nat)
    (hb : Bytes xs) (hi : 128 ≤ i) (hw : i+n ≤ 256) :
    batch false n i s (pack p) xs = (noble n i s p xs).map encodeResult := by
  rw [batch]
  split
  next h => exact moves_eq _ _ _ _ _ ((masked_eq _ _ _ hb hi hw).1.symm.trans h)
  next ys h =>
    have hy : Bytes ys := fun x hx => hb x ((masked_drop h).1.subset hx)
    have h' := (masked_eq _ _ _ hb hi hw).1.symm.trans h
    rw [batch_eq n i s p ys hy hi hw, prune_preserves h' n i s p (Nat.le_refl _) (Nat.le_refl _)]
termination_by xs.length
decreasing_by exact (masked_drop (by assumption)).2

def zero : Signed := fun _ => 0

/-- Prepended byte zero and a zero coefficient write for the first draw
    of ML-DSA-44. It leaves the zero polynomial unchanged. -/
theorem mask_zero (n i : Nat) (xs : List Nat) :
    (masked (n+1) i (0::xs)).2 = ((masked n (i+1) xs).2).map (0 :: ·) := by
  rw [masked]
  cases h : (masked n (i+1) xs).2 <;> simp [h]

theorem pad_eq (n i s : Nat) (xs : List Nat) :
    batch true (n+1) i (2*s) (pack zero) (0::xs) =
    batch false n (i+1) s (pack zero) xs := by
  rw [batch, batch]
  cases h : (masked n (i+1) xs).2 with
  | none =>
    split
    case h_2 ys hpr => simp [mask_zero, h] at hpr
    simp only [moves, if_true]
    have hs : 2*s/2 = s := by omega
    rw [hs]
    have hp : (fun k => if k = lane 0 then 0 else
          if k = lane i then pack zero (lane 0) else pack zero k) = pack zero := by
      funext k
      split
      · rfl
      · split <;> rfl
    rw [hp]
  | some ys =>
    split
    case h_1 hpr => simp [mask_zero, h] at hpr
    rename_i zs hpr
    simp [mask_zero, h] at hpr
    subst zs
    exact pad_eq n i s ys
termination_by xs.length
decreasing_by exact (masked_drop (by assumption)).2

theorem noble_bytes {n i s : Nat} {xs : List Nat} {p : Signed} {r : Result Signed}
    (h : noble n i s p xs = some r) (hb : Bytes xs) :
    Bytes r.2.2 := by
  induction xs generalizing n i s p with
  | nil =>
    cases n with
    | zero => simp [noble] at h; subst r; exact hb
    | succ n => simp [noble] at h
  | cons x xs ih =>
    cases n with
    | zero => simp [noble] at h; subst r; exact hb
    | succ n =>
      have ht : Bytes xs := fun b h' => hb b (List.mem_cons_of_mem _ h')
      rw [noble.eq_3] at h
      split at h <;> exact ih h ht

theorem noble_add (n m i s : Nat) (p : Signed) (xs : List Nat) :
    noble (n+m) i s p xs =
      (noble n i s p xs).bind (fun r => noble m (i+n) r.1 r.2.1 r.2.2) := by
  induction xs generalizing n i s p with
  | nil =>
    cases n with
    | zero => simp [noble]
    | succ n => simp [Nat.succ_add, noble]
  | cons x xs ih =>
    cases n with
    | zero => simp [noble]
    | succ n =>
      rw [Nat.succ_add, noble.eq_3, noble.eq_3]
      split
      · rw [ih n (i+1)]
        rw [show i+1+n = i+n.succ by omega]
      · rw [show n+m+1 = (n+1)+m by omega]
        exact ih (n+1) i s p

def batches : List Nat → Nat → Nat → Packed → List Nat → Option (Result Packed)
  | [], _, s, p, xs => some (s, p, xs)
  | n :: ns, i, s, p, xs =>
    (batch false n i s p xs).bind (fun r => batches ns (i+n) r.1 r.2.1 r.2.2)

theorem batches_eq (ns : List Nat) (i s : Nat) (p : Signed) (xs : List Nat)
    (hb : Bytes xs) (hi : 128 ≤ i) (hw : i+ns.sum ≤ 256) :
    batches ns i s (pack p) xs =
      (noble ns.sum i s p xs).map encodeResult := by
  induction ns generalizing i s p xs with
  | nil => simp [batches, noble, encodeResult]
  | cons n ns ih =>
    rw [List.sum_cons] at hw
    rw [batches, batch_eq n i s p xs hb hi (by omega), List.sum_cons, noble_add]
    cases h : noble n i s p xs with
    | none => rfl
    | some r =>
      simp only [Option.map_some, Option.bind_some, encodeResult]
      exact ih _ _ _ _ (noble_bytes h hb) (by omega) (by omega)

/-- A successful result on a short prefix survives all further refills. -/
theorem noble_append {n i s u : Nat} {p v : Signed} {xs rest : List Nat}
    (h : noble n i s p xs = some (u, v, rest)) (ys : List Nat) :
    noble n i s p (xs ++ ys) = some (u, v, rest ++ ys) := by
  induction xs generalizing n i s p with
  | nil =>
    cases n with
    | zero =>
      simp [noble] at h
      rcases h with ⟨rfl, rfl, rfl⟩
      simp [noble]
    | succ n => simp [noble] at h
  | cons x xs ih =>
    cases n with
    | zero =>
      simp [noble] at h
      rcases h with ⟨rfl, rfl, rfl⟩
      simp [noble]
    | succ n =>
      rw [noble.eq_3] at h
      rw [List.cons_append, noble.eq_3]
      split <;> (split at h <;> first | contradiction | exact ih h)

-- 44 has 39 true draws and an initial zero draw in the first 20-lane
-- batch. 65 ends with a separate draw at index 255, accepting any byte.
def plan : Level → List Nat
  | .l44 => [19, 20]
  | .l65 => [24, 24, 1]
  | .l87 => [20, 20, 20]

theorem plan_sum (p : Level) : (plan p).sum = p.tau := by cases p <;> decide

def runN (p : Level) (signs : Nat) (xs : List Nat) : Option Packed :=
  (noble p.tau (256-p.tau) signs zero xs).map fun r k => repr (r.2.1 k)

/-- The window sizes are literal EVM schedules, including the padding draw. -/
def scheduled (p : Level) (s : Nat) (xs : List Nat) : Option (Result Packed) :=
  match p with
  | .l44 =>
    (batch true 20 216 (2*s) (pack zero) (0::xs)).bind
      fun r => batches [20] 236 r.1 r.2.1 r.2.2
  | .l65 => batches [24,24,1] 207 s (pack zero) xs
  | .l87 => batches [20,20,20] 196 s (pack zero) xs

theorem scheduled_eq (p : Level) (s : Nat) (xs : List Nat) :
    scheduled p s xs = batches (plan p) (256-p.tau) s (pack zero) xs := by
  cases p with
  | l44 =>
    rw [scheduled, pad_eq 19 216]
    rfl
  | l65 => rfl
  | l87 => rfl

def runE (p : Level) (signs : Nat) (xs : List Nat) : Option Packed :=
  (scheduled p signs xs).map fun r => unpack r.2.1

theorem unpack_result (v : Option (Result Signed)) :
    (v.map encodeResult).map (fun r => unpack r.2.1) = v.map (fun r k => repr (r.2.1 k)) := by
  rw [Option.map_map]
  have hup (w : Signed) : unpack (pack w) = fun k => repr (w k) := by
    funext k
    simp [unpack, pack]
  simp [Function.comp_def, encodeResult, hup]

theorem run_eq (p : Level) (signs : Nat) (xs : List Nat) (hb : Bytes xs) :
    runE p signs xs = runN p signs xs := by
  have ht := (Level.widths p).2.2.2.2
  unfold runE runN
  rw [scheduled_eq, batches_eq _ _ _ _ _ hb (by omega) (by rw [plan_sum]; omega),
      plan_sum, unpack_result]

/-- On refill, the compact streaming code can skip copying a zero lane.
    Every destination at or above the current i is still zero. -/
def insertStream (i j signs : Nat) (p : Packed) : Packed := fun k =>
  if k = lane j then (if signs % 2 = 0 then 1 else q - 1)
  else if k = lane i ∧ p (lane j) ≠ 0 then p (lane j) else p k

theorem stream_insert (i j signs : Nat) (p : Signed) (hz : p i = 0) :
    insertStream i j signs (pack p) = pack (insertN i j signs p) := by
  rw [← insert_eq]
  funext k
  unfold insertStream insertE
  by_cases hj : k = lane j
  · rw [if_pos hj, if_pos hj]
  rw [if_neg hj, if_neg hj]
  by_cases hi : k = lane i
  · rw [if_pos hi]
    split
    · rfl
    next h =>
      have hzero : pack p (lane j) = 0 := by
        by_cases he : pack p (lane j) = 0
        · exact he
        · exact False.elim (h ⟨hi, he⟩)
      rw [hzero, hi]
      simp only [pack, lane_lane, hz]
      rfl
  · simp [hi]

def stream : Nat → Nat → Nat → Packed → List Nat → Option (Result Packed)
  | 0, _, s, p, xs => some (s, p, xs)
  | _+1, _, _, _, [] => none
  | n+1, i, s, p, x :: xs =>
    if x > i then stream (n+1) i s p xs
    else stream n (i+1) (s/2) (insertStream i x s p) xs

theorem stream_eq (n i s : Nat) (p : Signed) (xs : List Nat) (hz : ∀ k ≥ i, p k = 0) :
    stream n i s (pack p) xs = (noble n i s p xs).map encodeResult := by
  induction xs generalizing n i s p with
  | nil => cases n <;> simp [noble, stream, encodeResult]
  | cons x xs ih =>
    cases n with
    | zero => simp [noble, stream, encodeResult]
    | succ n =>
      rw [noble.eq_3, stream.eq_3]
      by_cases hx : x ≤ i
      · rw [if_pos hx, if_neg (by omega : ¬ x > i), stream_insert _ _ _ _ (hz i (Nat.le_refl _))]
        apply ih
        intro k hk
        rw [insertN, if_neg (by omega : k ≠ x), if_neg (by omega : k ≠ i)]
        exact hz k (by omega)
      · rw [if_neg hx, if_pos (by omega : x > i)]
        exact ih _ _ _ _ hz

def restart (p : Level) (signs : Nat) (xs : List Nat) : Option Packed :=
  (stream p.tau (256-p.tau) signs (pack zero) xs).map fun r => unpack r.2.1

theorem restart_eq (p : Level) (signs : Nat) (xs : List Nat) :
    restart p signs xs = runN p signs xs := by
  unfold restart runN
  rw [stream_eq _ _ _ _ _ (by intros; rfl), unpack_result]

theorem extend {p : Level} {s : Nat} {xs : List Nat} {result : Packed}
    (h : runN p s (xs.take 128) = some result) : runN p s xs = some result := by
  unfold runN at *
  cases ht : noble p.tau (256 - p.tau) s zero (xs.take 128) with
  | none => simp [ht] at h
  | some r =>
    obtain ⟨u, v, rest⟩ := r
    have hh := noble_append ht (xs.drop 128)
    rw [List.take_append_drop] at hh
    rw [hh]
    rw [ht] at h
    exact h

end Ball

/-- Noble sign bit arithmetic, mapped to canonical field elements after sampling. -/
def sampleNoble (p : Level) (signs : Nat) (tape : List Nat) : Option (Nat → Nat) :=
  Ball.runN p signs (tape.map (· % 256))

/-- The first block leaves 128 candidate bytes. When these run out the
    implementation discards its temporary array and starts over. -/
def sampleEvm (p : Level) (signs : Nat) (tape : List Nat) : Option (Nat → Nat) :=
  let xs := tape.map (· % 256)
  match Ball.runE p signs (xs.take 128) with
  | some result => some result
  | none => Ball.restart p signs xs

theorem sample_eq (p : Level) (signs : Nat) (tape : List Nat) :
    sampleEvm p signs tape = sampleNoble p signs tape := by
  unfold sampleEvm sampleNoble
  have hb : Ball.Bytes (tape.map (· % 256)) := by
    intro x hx
    obtain ⟨b, _, rfl⟩ := List.mem_map.mp hx
    omega
  have ht : Ball.Bytes ((tape.map (· % 256)).take 128) :=
    fun x hx => hb x (List.mem_of_mem_take hx)
  simp only [Ball.run_eq p signs _ ht, Ball.restart_eq]
  split
  next _ h => exact (Ball.extend h).symm
  next => rfl

end MLDSA
