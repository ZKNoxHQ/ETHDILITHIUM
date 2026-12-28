/- SPDX-License-Identifier: MIT
   The complete four-way helper on its bytes. It copies 800 bytes of calldata to 0, runs a kernel
   (`KernelRun`, one of X4/KLoop0, X4/KRes0), writes the 21 rate lanes at 800 in the layout of 64-bit
   fields, and returns 1,472 bytes. `helper_run`: on the four states S 0 .. S 3 woven in 25 words it
   returns `x4Ans` of the four permuted states. -/
import X4.Kernel
import X4.Fields

set_option autoImplicit false

namespace X4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Helper MLDSA.KS.Dec MLDSA.KS.Deep

/-! The answer. -/

/-- The bytes of n words. -/
def encW (n : Nat) (W : Nat → Nat) : List Nat := (List.range (32 * n)).map fun x => bt (x % 32) (W (x / 32))

theorem encW_length (n : Nat) (W : Nat → Nat) : (encW n W).length = 32 * n := by simp [encW]

/-- Word i of the four states S 0 .. S 3. -/
def stW (S : Nat → Nat → Nat) (i : Nat) : Nat := weave fun k => S k i

/-- The input of the helper: 25 words. -/
def x4In (S : Nat → Nat → Nat) : List Nat := encW 25 (stW S)

/-- The answer of the helper for the states S: 25 woven words, then the 21 rate lanes in fields. -/
def x4Ans (S : Nat → Nat → Nat) : List Nat :=
  encW 46 fun i => if i < 25 then stW S i else fieldsW fun k => S k (i - 25)

theorem encW_congr (n : Nat) (V W : Nat → Nat) (h : ∀ i, i < n → V i = W i) : encW n V = encW n W := by
  unfold encW
  refine List.map_congr_left (fun x hx => ?_)
  rw [h _ (by have := List.mem_range.mp hx; omega)]

theorem encW_lt (n : Nat) (W : Nat → Nat) : ∀ v ∈ encW n W, v < 256 := by
  intro v hv
  obtain ⟨x, _, rfl⟩ := List.mem_map.mp hv
  exact Rec.bt_lt _ _

theorem encW_getD (n : Nat) (W : Nat → Nat) (x : Nat) (hx : x < 32 * n) : (encW n W).getD x 0 = bt (x % 32) (W (x / 32)) := by
  unfold encW
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hx]; rfl

/-- Reading n words. -/
theorem encW_read (M : Nat → Nat) (hM : ∀ x, M x < 256) (a n : Nat) (W : Nat → Nat)
    (h : ∀ i, i < n → wordAt M (a + 32 * i) = W i) : readMem M a (32 * n) = encW n W := by
  unfold readMem encW
  refine List.map_congr_left (fun x hx => ?_)
  have := List.mem_range.mp hx
  rw [← h (x / 32) (by omega), Rec.bt_wordAt M _ _ hM (Nat.mod_lt _ (by decide))]
  congr 1
  omega

/-- Writing n words. -/
theorem encW_write (M : Nat → Nat) (a n : Nat) (W : Nat → Nat) (hW : ∀ i, W i < 2 ^ 256) (i : Nat) (hi : i < n) :
    wordAt (writeMem M a (encW n W)) (a + 32 * i) = W i := by
  apply Rec.wordAt_bytes _ _ _ (hW i)
  intro j hj
  unfold writeMem
  rw [if_pos (by rw [encW_length]; omega), encW_getD n W _ (by omega), show (a + 32 * i + j - a) % 32 = j by omega,
    show (a + 32 * i + j - a) / 32 = i by omega]

/-! The code after the kernel. -/

/-- Number of bytes of v, below 2^256. -/
def wdt (v : Nat) : Nat := ((List.range 32).find? fun n => decide (v < 256 ^ n)).getD 32

def psh (v : Nat) : XOp := .d (.op (.push (wdt v) v))
def o1 (o : Op) : XOp := .d (.op o)

def swOps (s : Nat × Nat) : List XOp :=
  [o1 (.dup 1), psh s.1, o1 .shr, o1 (.dup 2), o1 .xor, psh s.2, o1 .and, o1 (.dup 1), psh s.1, o1 .shl, o1 .xor, o1 .xor]

/-- Lane i: from the word at 32i to the fields at 800 + 32i. -/
def blkOps (i : Nat) : List XOp :=
  [psh (32 * i), o1 .mload] ++ deint.flatMap swOps ++ [psh (800 + 32 * i), o1 .mstore]

def blk (i : Nat) : List Nat := asmX (blkOps i)

/-- The bytes after the kernel. -/
def tailBytes : List Nat := (List.range 21).flatMap blk ++ [0x61, 0x05, 0xc0, 0x5f, 0xf3]

/-- The bytes before the kernel: PUSH2 800, PUSH0, PUSH0, CALLDATACOPY. -/
def headBytes : List Nat := [0x61, 0x03, 0x20, 0x5f, 0x5f, 0x37]

def chkBlk (i : Nat) : Bool := (blkOps i).all okX &&
  match arun 0 800 (blkOps i) ⟨[], ids 50, 50, dNodes deint (.n i) 50⟩ with
  | some s => decide (s.stack = []) && decide (s.mem = (ids 50).set (25 + i) (.n 85))
  | none => false

theorem blk_ok : ∀ i, i < 21 → chkBlk i = true := by decide +kernel

theorem ids_length (n : Nat) : (ids n).length = n := by simp [ids]

/-- The values of the swaps, as a function. -/
theorem vals_ex (sw : List (Nat × Nat)) (hne : sw ≠ []) (x : Nat) (hx : x < 2 ^ 256) :
    ∃ vs : Nat → Nat, (∀ k, vs k < 2 ^ 256) ∧ vs (6 * sw.length - 1) = dOut sw x ∧
      ∀ (val : Nat → Nat) (ref : AV) (b : Nat), dn val ref = x → (∀ k, val (b + k) = vs k) → Sat val b (dNodes sw ref b) := by
  refine ⟨fun k => (dVals sw x).getD k 0, fun k => ?_, dVals_last sw x hne, fun val ref b h1 h2 =>
    sat_dNodes val sw x ref b h1 (fun k _ => h2 k)⟩
  show (dVals sw x).getD k 0 < _
  rw [List.getD_eq_getElem?_getD]
  cases h : (dVals sw x)[k]? with
  | none => exact Nat.two_pow_pos 256
  | some v => exact dVals_lt sw x hx v (List.mem_of_getElem? h)

theorem deint_ne : deint ≠ [] := by decide
theorem deint_len : 6 * deint.length - 1 = 35 := by decide

/-- One lane. -/
theorem blk_run (E : Env3) (i : Nat) (hi : i < 21) (pc : Nat) (hc : CodeAt E.toEnv.code pc (blk i)) (mem : Nat → Nat)
    (hmem : ∀ x, mem x < 256) (rds : Nat) (buf : List Nat) :
    ∃ mem', Run E ⟨pc, [], mem, rds⟩ buf ⟨pc + (blk i).length, [], mem', rds⟩ buf ∧ (∀ x, mem' x < 256) ∧
      wordAt mem' (800 + 32 * i) = fieldsW (lane4 (wordAt mem (32 * i))) ∧
      (∀ j, j < 50 → j ≠ 25 + i → wordAt mem' (32 * j) = wordAt mem (32 * j)) := by
  have hk := blk_ok i hi
  simp only [chkBlk, Bool.and_eq_true] at hk
  obtain ⟨hok, hk⟩ := hk
  split at hk
  · rename_i s' hs'
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hk
    obtain ⟨hst, hme⟩ := hk
    let x := wordAt mem (32 * i)
    have hx : x < 2 ^ 256 := word_lt mem hmem _
    obtain ⟨vs, hvs, hv35, hsat⟩ := vals_ex deint deint_ne x hx
    rw [deint_len, dOut_fields x hx] at hv35
    let val : Nat → Nat := fun j => if j < 50 then wordAt mem (32 * j) else vs (j - 50)
    have hv : ∀ j, val j < 2 ^ 256 := by
      intro j
      show (if j < 50 then wordAt mem (32 * j) else vs (j - 50)) < _
      split
      · exact word_lt mem hmem _
      · exact hvs _
    have ha : ∀ j, j < 50 → adr 0 800 j = 32 * j := by intro j _; unfold adr; split <;> omega
    have hlo : ∀ j, j < 50 → val j = wordAt mem (32 * j) := fun j hj => if_pos hj
    have hhi : ∀ k, val (50 + k) = vs k := by
      intro k
      show (if 50 + k < 50 then _ else vs (50 + k - 50)) = _
      rw [if_neg (by omega), Nat.add_sub_cancel_left]
    have H : Sim 0 800 val [] mem ⟨[], ids 50, 50, dNodes deint (.n i) 50⟩ [] mem := by
      refine ⟨rfl, ids_length 50, ?_, fun _ _ _ => rfl, hmem, fun a h => (by cases h), ids_c 50, ?_⟩
      · intro j hj
        show _ = dn val ((ids 50).getD j (.c 0))
        rw [ids_getD val 50 j hj, hlo j hj, ha j hj]
      · exact hsat val (.n i) 50 (hlo i (by omega)) hhi
    obtain ⟨st', mem', hrun, H'⟩ := arun_run E 0 800 (by decide) val hv [] mem _ hok _ s' [] mem pc rds buf H hs' hc
    have e : st' = [] := by have := H'.stk; rwa [hst] at this
    subst e
    refine ⟨mem', hrun, H'.bytes, ?_, ?_⟩
    · have := H'.slots (25 + i) (by omega)
      rw [hme, ha _ (by omega), List.getD_eq_getElem?_getD, List.getElem?_set, if_pos rfl,
        if_pos (by rw [ids_length]; omega)] at this
      rw [show 800 + 32 * i = 32 * (25 + i) by omega, this]
      exact (hhi 35).trans hv35
    · intro j hj hne
      have := H'.slots j hj
      rw [hme, ha _ hj, List.getD_eq_getElem?_getD, List.getElem?_set, if_neg (by omega),
        ← List.getD_eq_getElem?_getD, ids_getD val 50 j hj, hlo j hj] at this
      exact this
  · cases hk

/-- The lanes from i on. -/
theorem blks_run (E : Env3) (n : Nat) : ∀ (i : Nat), i + n = 21 → ∀ (pc : Nat),
    CodeAt E.toEnv.code pc ((List.range' i n).flatMap blk) → ∀ (mem : Nat → Nat), (∀ x, mem x < 256) →
    ∀ (rds : Nat) (buf : List Nat),
    ∃ mem', Run E ⟨pc, [], mem, rds⟩ buf ⟨pc + ((List.range' i n).flatMap blk).length, [], mem', rds⟩ buf ∧
      (∀ x, mem' x < 256) ∧
      (∀ j, i ≤ j → j < 21 → wordAt mem' (800 + 32 * j) = fieldsW (lane4 (wordAt mem (32 * j)))) ∧
      (∀ j, j < 25 + i → wordAt mem' (32 * j) = wordAt mem (32 * j)) := by
  induction n with
  | zero =>
    intro i hi pc _ mem hmem rds buf
    exact ⟨mem, fun m => ⟨m, reach4_refl E _⟩, hmem, fun j _ _ => by omega, fun _ _ => rfl⟩
  | succ n ih =>
    intro i hi pc hc mem hmem rds buf
    rw [List.range'_succ, List.flatMap_cons] at hc ⊢
    obtain ⟨c1, c2⟩ := codeAt_append _ _ _ _ hc
    obtain ⟨m1, r1, b1, w1, f1⟩ := blk_run E i (by omega) pc c1 mem hmem rds buf
    obtain ⟨m2, r2, b2, w2, f2⟩ := ih (i + 1) (by omega) _ c2 m1 b1 rds buf
    refine ⟨m2, ?_, b2, ?_, ?_⟩
    · rw [List.length_append, ← Nat.add_assoc]; exact run_trans r1 r2
    · intro j h1 h2
      by_cases hj : j = i
      · subst hj
        rw [show 800 + 32 * j = 32 * (25 + j) by omega, f2 _ (by omega), ← w1]
        congr 1; omega
      · rw [w2 j (by omega) h2, f1 j (by omega) (by omega)]
    · intro j hj
      rw [f2 j (by omega), f1 j (by omega) (by omega)]

/-! The helper. -/

/-- The bytes of the helper with the kernel K. -/
def helperBytes (K : List Nat) : List Nat := headBytes ++ (K ++ tailBytes)

/-- CALLDATACOPY(0, 0, 800) at the entry. -/
theorem head_run (E : Env3) (hc : CodeAt E.toEnv.code 0 headBytes) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, [], mem, rds⟩ buf
      ⟨6, [], writeMem mem 0 ((List.range 800).map fun i => (E.toEnv.cd (0 + i)).toNat), rds⟩ buf := by
  have s1 := run_segX E [.d (.op (.push 2 800)), .d (.op (.push 0 0)), .d (.op (.push 0 0))] (by decide) 0 [] mem rds buf
    [0, 0, 800] mem (codeAt_append _ 0 [0x61, 0x03, 0x20, 0x5f, 0x5f] [0x37] hc).1 rfl
  refine run_trans s1 ?_
  have h5 : E.toEnv.code 5 = 0x37 := hc 5 (by decide)
  intro m
  refine ⟨grow m 0 800, reach4_step ?_⟩
  show step4 E ((.run ⟨5, [0, 0, 800], mem, rds⟩, m), buf) = _
  rw [step4_plain E _ m buf (by show E.toEnv.code 5 ≠ _; rw [h5]; decide) (by show E.toEnv.code 5 ≠ _; rw [h5]; decide)
    (by show E.toEnv.code 5 ≠ _; rw [h5]; decide)]
  congr 1
  apply step3_of_ext
  show ext E ⟨5, [0, 0, 800], mem, rds⟩ m (E.toEnv.code 5) = _
  rw [h5]; rfl

/-- **The helper**: called on the four states S 0 .. S 3 (lanes below 2^64), it returns the four states after
    Keccak-f[1600], woven, and their rate lanes in fields. -/
theorem helper_run (E : Env3) (K : List Nat) (hK : KernelRun E 0 800 6 K.length)
    (hc : CodeAt E.toEnv.code 0 (helperBytes K)) (S : Nat → Nat → Nat) (hS : ∀ k i, k < 4 → S k i < 2 ^ 64)
    (hcd : ∀ x, x < 800 → (E.toEnv.cd x).toNat = (x4In S).getD x 0) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (x4Ans fun k => keccakF (S k))) := by
  obtain ⟨c0, c1⟩ := codeAt_append _ _ _ _ hc
  obtain ⟨c2, c3⟩ := codeAt_append _ _ _ _ c1
  obtain ⟨c4, c5⟩ := codeAt_append _ _ _ _ c3
  have r0 := head_run E c0 (fun _ => 0) rds buf
  have ecd : ((List.range 800).map fun i => (E.toEnv.cd (0 + i)).toNat) = x4In S := by
    apply List.ext_getElem (by simp [x4In, encW_length])
    intro i h1 h2
    have hi : i < 800 := by simpa using h1
    rw [List.getElem_map, List.getElem_range, Nat.zero_add, hcd i hi, List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem h2, Option.getD_some]
  rw [ecd] at r0
  generalize hM : writeMem (fun _ => 0) 0 (x4In S) = M0 at r0
  have b0 : ∀ x, M0 x < 256 := by
    intro x; rw [← hM]; unfold writeMem
    split
    · rename_i h
      rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega), Option.getD_some]
      exact encW_lt _ _ _ (List.getElem_mem _)
    · exact Nat.succ_pos _
  have w0 : ∀ i, i < 25 → wordAt M0 (0 + 32 * i) = stW S i := by
    intro i hi; rw [← hM]
    exact encW_write _ 0 25 (stW S) (fun i => weave_lt _) i hi
  obtain ⟨M1, r1, b1, l1, _⟩ := hK [] M0 rds buf b0
  have w1 : ∀ i, i < 25 → wordAt M1 (32 * i) = stW (fun k => keccakF (S k)) i := by
    intro i hi
    refine eq_weave _ _ (word_lt M1 b1 _) (fun k hk => ?_)
    have := l1 i hi k hk
    rw [Nat.zero_add] at this
    rw [this]
    have ea : a0Of (fun j => lane4 (wordAt M0 (0 + 32 * j)) k) = a0Of (S k) := by
      unfold a0Of
      congr 1; funext i
      congr 1; congr 1
      refine List.map_congr_left (fun j hj => ?_)
      rw [w0 j (List.mem_range.mp hj)]
      exact lane4_weave _ k hk (hS k j hk)
    have h1 := lanes_fin (fun j => lane4 (wordAt M0 (0 + 32 * j)) k) i
    rw [ea, lanes_fin] at h1
    exact h1.symm
  have hlen : 6 + K.length = 0 + headBytes.length + K.length := by simp [headBytes]
  rw [List.range_eq_range'] at c4 c5
  rw [← hlen] at c4 c5
  obtain ⟨M2, r2, b2, w2, f2⟩ := blks_run E 21 0 rfl _ c4 M1 b1 rds buf
  generalize 6 + K.length + ((List.range' 0 21).flatMap blk).length = p at *
  have r3 := run_segX E [.d (.op (.push 2 1472)), .d (.op (.push 0 0))] (by decide) p [] M2 rds buf [0, 1472] M2
    (codeAt_append _ p [0x61, 0x05, 0xc0, 0x5f] [0xf3] c5).1 rfl
  have hf : E.toEnv.code (p + 4) = 0xf3 := c5 4 (by decide)
  have := run_end (run_trans r0 (run_trans r1 (run_trans r2 r3))) (end_return E (p + 4) 0 1472 [] M2 rds buf hf)
  rwa [show readMem M2 0 1472 = x4Ans fun k => keccakF (S k) from encW_read M2 b2 0 46 _ (fun i hi => by
    rw [Nat.zero_add]
    by_cases h : i < 25
    · rw [if_pos h, f2 i (by omega), w1 i h]
    · rw [if_neg h, show 32 * i = 800 + 32 * (i - 25) by omega, w2 _ (by omega) (by omega), w1 _ (by omega)]
      refine eq_of_bits _ _ 256 (fieldsW_lt _) (fieldsW_lt _) (fun q hq => ?_)
      unfold fieldsW
      rw [ofBits_bit _ _ _ hq, ofBits_bit _ _ _ hq]
      congr 1
      refine lane4_weave _ _ (by omega) ?_
      show keccakF (S (q / 64)) (i - 25) < _
      rw [← lanes_fin]; exact UInt64.toNat_lt _)] at this

end X4
