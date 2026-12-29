/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/Perm.lean to the helper V20.
   The helper on 800 bytes: run in a fresh frame on the encoding of a state of 25 lanes, its code
   returns the encoding of `keccakF` of the state (Keccak-f[1600] of Host/Keccak.lean). -/
import L23a.H.Chain
import L23a.H.PathChecks

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q
open MLDSA.KS.Dec (bt)

theorem testBit_hi (x n i : Nat) (hx : x < 2 ^ n) (hi : n ≤ i) : x.testBit i = false :=
  Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) hi))

theorem bt_testBit (k G i : Nat) (hk : k < 32) (hi : i < 8) : (bt k G).testBit i = G.testBit (8 * (31 - k) + i) := by
  unfold bt
  rw [if_pos hk, show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  simp [hi, Nat.add_comm]

/-! The lane words. -/

theorem laneW_cell (l p : Nat) (hp : p < 256) :
    cellAt (laneW l) p = if p < 192 then c0 else some (.lin (2 ^ (64 * l + 63)) false) := by
  unfold laneW
  simp only [cellAt]
  by_cases h : p < 192
  · rw [if_pos h, if_pos h]
  · rw [if_neg h, if_neg h, if_pos (by omega)]

theorem wlen_laneW (l : Nat) : wlen (laneW l) = 256 := rfl

/-- What a cell of a lane word says, at a position of the same residue mod 64. -/
theorem laneW_bit (A : Nat → Nat) (l p P : Nat) (b : Bool) (hl : l < 25) (hA : A l < 2 ^ 64) (hp : p < 256)
    (hP : P % 64 = p % 64) :
    cellOK (posV (ρA A) P) b (cellAt (laneW l) p) ↔ b = (A l).testBit (255 - p) := by
  rw [laneW_cell l p hp]
  split
  · rw [cellOK_c0, testBit_hi _ 64 _ hA (by omega)]
  · simp only [cellOK, evalF, Bool.xor_false]
    rw [posV_eq, par_atom A _ l 63 (by decide) (by omega), hP]
    rw [show (63 + (64 - p % 64)) % 64 = 255 - p by omega]
    exact eq_comm

theorem laneW_ok (A : Nat → Nat) (l x : Nat) (hl : l < 25) (hA : A l < 2 ^ 64) (hx : x < 2 ^ 256)
    (hb : ∀ p, p < 256 → wbit x p = (A l).testBit (255 - p)) : WordOK (ρA A) x (laneW l) := by
  refine ⟨hx, wlen_laneW l, (segsOK_iff _ _ _ 0).2 fun p hp => ?_⟩
  rw [wlen_laneW] at hp
  rw [Nat.zero_add, laneW_bit A l p p _ hl hA hp rfl]
  exact hb p hp

/-! Calldata. -/

theorem cd_byte (S : Nat → Nat) (x : Nat) (hx : x < 800) :
    (cdOfL (encState S) x).toNat = bt (x % 32) (S (x / 32)) := by
  unfold cdOfL
  rw [UInt8.toNat_ofNat', encState_getD S x hx]
  exact Nat.mod_eq_of_lt (Rec.bt_lt _ _)

theorem cd_word (S : Nat → Nat) (l p : Nat) (hl : l < 25) (hp : p < 256) :
    wbit (cdword (cdOfL (encState S)) (32 * l)) p = (S l).testBit (255 - p) := by
  unfold cdword
  rw [wbit_wordAt _ (fun a => UInt8.toNat_lt _) _ _ hp]
  unfold bitM
  dsimp only
  rw [cd_byte S _ (by omega), bt_testBit _ _ _ (Nat.mod_lt _ (by decide)) (by omega)]
  congr 1
  · congr 1; omega
  · omega

theorem craw_ok (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64) (E : Env3)
    (hcd : E.toEnv.cd = cdOfL (encState S)) (hsz : E.cdsize = 800) : CtxOK (ρA S) E Craw := by
  refine ⟨fun n h => by simp [Craw] at h; omega, fun a w h => ?_⟩
  simp only [Craw] at h
  split at h
  · next ha =>
    cases h
    obtain ⟨l, rfl⟩ : ∃ l, a = 32 * l := ⟨a / 32, by omega⟩
    rw [show 32 * l / 32 = l by omega]
    refine laneW_ok S l _ (by omega) (hS l (by omega)) (Row.cdword_lt _ _) (fun p hp => ?_)
    rw [hcd]; exact cd_word S l p (by omega) hp
  · cases h

/-! Memory [0, 800) after the path. -/

theorem wlen_flat : ∀ n, wlen ((List.range n).flatMap laneW) = 256 * n
  | 0 => rfl
  | n + 1 => by rw [List.range_succ, List.flatMap_append, wlen_append, wlen_flat n]; simp [wlen_laneW]; omega

theorem cellAt_flat : ∀ (n p : Nat), p < 256 * n →
    cellAt ((List.range n).flatMap laneW) p = cellAt (laneW (p / 256)) (p % 256)
  | 0, _, h => by omega
  | n + 1, p, h => by
    rw [List.range_succ, List.flatMap_append, cellAt_append, wlen_flat]
    split
    · exact cellAt_flat n p (by assumption)
    · simp only [List.flatMap_cons, List.flatMap_nil, List.append_nil]
      rw [show p / 256 = n by omega, show p % 256 = p - 256 * n by omega]

theorem readMem_out (A : Nat → Nat) (hA : ∀ l, l < 25 → A l < 2 ^ 64) (mem : Nat → Nat)
    (hm : MemOK (ρA A) mem outMem) : readMem mem 0 800 = encState A := by
  unfold readMem encState
  apply List.map_congr_left
  intro x hx
  rw [List.mem_range] at hx
  rw [Nat.zero_add]
  apply Nat.eq_of_testBit_eq
  intro i
  by_cases hi : i < 8
  · have hP := (segsOK_iff _ _ _ 0).1 hm.2 (8 * x + (7 - i)) (by unfold outMem; rw [wlen_flat]; omega)
    unfold outMem at hP
    rw [Nat.zero_add, cellAt_flat 25 _ (by omega)] at hP
    rw [laneW_bit A _ _ _ _ (by omega) (hA _ (by omega)) (Nat.mod_lt _ (by decide)) (by omega)] at hP
    unfold bitM at hP
    rw [show (8 * x + (7 - i)) / 8 = x by omega, show 7 - (8 * x + (7 - i)) % 8 = i by omega] at hP
    rw [hP, bt_testBit _ _ _ (Nat.mod_lt _ (by decide)) hi]
    congr 1
    · congr 1; omega
    · omega
  · rw [testBit_hi _ 8 _ (hm.1 x) (by omega), testBit_hi _ 8 _ (by unfold bt; split <;> omega) (by omega)]

/-! The path. -/

theorem mem0_ok (ρ : Nat → Bool) : MemOK ρ (fun _ => 0) mem0 := by
  refine ⟨fun _ => by simp, fun j _ => ?_, trivial⟩
  rw [cellOK_c0]; simp [bitM]

theorem fin_ok (ρ : Nat → Bool) (st : List Nat) (mem : Nat → Nat)
    (h : StOK ρ st mem ⟨stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6] ++ lowStack, memRaw⟩) : StOK ρ st mem finState :=
  ⟨h.1, h.2.1, (segsOK_append _ _ _ _ 0).2 ⟨h.2.2, fun _ _ => trivial, trivial⟩⟩

theorem exit_run (ρ : Nat → Bool) (E : Env3) (hE : HCode E rawJds) (hsz : E.cdsize = 800) (st : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK ρ st mem finState) :
    ∃ mem', MemOK ρ mem' outMem ∧ RunEnd E ⟨12370, st, mem, rds⟩ buf (.ret (readMem mem' 0 800)) := by
  have h := exit_ok
  unfold exitOK at h
  split at h
  · next pc a b rest m hr =>
    simp only [Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨⟨hpc, ha⟩, hb⟩, hm⟩ := h
    subst hpc
    have hC : CtxOK ρ E C1 := ⟨fun n hn => by simp [C1] at hn; omega, fun _ _ hw => by simp [C1] at hw⟩
    obtain ⟨st', mem', ⟨hw, hmo⟩, hrun⟩ := pRun_ok ρ E C1 rawJds hE hC exitPieces 12370 12714 finState _ st mem rds buf hs hr
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st' a _ hw
    obtain ⟨y, ys, rfl, hyb, _⟩ := wordsOK_cons ρ xs b _ hxs
    rw [val_eq ρ x 0 a hxa ha, val_eq ρ y 800 b hyb hb] at hrun
    refine ⟨mem', ⟨hmo.1, leS_ok ρ _ 8192 m outMem 0 hm hmo.2⟩, run_end hrun ?_⟩
    exact end_return E 12714 0 800 ys mem' rds buf (codeOK_byte E rawJds hE 12714 0xf3 (by decide))
  · cases h

/-- The initial lanes of `keccakL`. -/
def a0Of (S : Nat → Nat) : Array UInt64 := (Array.range 25).map fun i => UInt64.ofNat (((List.range 25).map S).getD i 0)

theorem lanes_a0 (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64) (l : Nat) (hl : l < 25) :
    lanesOf (a0Of S) l = S l := by
  unfold lanesOf a0Of
  rw [getElem!_pos _ _ (by simp; omega)]
  simp [hl, Nat.mod_eq_of_lt (hS l hl)]

theorem lanes_fin (S : Nat → Nat) (l : Nat) : lanesOf (kRC.foldl kRound (a0Of S)) l = keccakF S l := by
  unfold lanesOf keccakF fnOf keccakL a0Of
  generalize kRC.foldl kRound _ = arr
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, Array.getElem?_toList]
  by_cases h : l < arr.size
  · rw [getElem!_pos arr l h, Array.getElem?_eq_getElem h]; rfl
  · rw [getElem!_neg arr l h, Array.getElem?_eq_none (by omega)]; rfl

end MLDSA.KS.Helper.V

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

theorem encState_congr (S T : Nat → Nat) (h : ∀ l, l < 25 → S l = T l) : encState S = encState T := by
  unfold encState
  apply List.map_congr_left
  intro x hx
  rw [List.mem_range] at hx
  rw [h _ (by omega)]

/-- **The helper on 800 bytes.** In a frame whose code is the image of the helper (with its two jump
    destinations of this path) and whose calldata is the encoding of a state of 25 lanes, the run from
    pc 0 returns the encoding of `keccakF` of the state. -/
theorem helper_raw (E : Env3) (hE : HCode E rawJds) (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64)
    (hcd : E.toEnv.cd = cdOfL (encState S)) (hsz : E.cdsize = 800) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (encState (keccakF S))) := by
  -- the lanes of keccakL
  have hl : ∀ l, l < 25 → lanesOf (a0Of S) l = S l := lanes_a0 S hS
  have hcd' : E.toEnv.cd = cdOfL (encState (lanesOf (a0Of S))) := by
    rw [hcd, encState_congr _ _ (fun l h => (hl l h).symm)]
  have hC := craw_ok (lanesOf (a0Of S)) (fun i _ => UInt64.toNat_lt _) E hcd' hsz
  -- before the rounds
  obtain ⟨st1, mem1, h1, r1⟩ := stepCheck_ok _ E Craw rawJds hE hC entryPieces 0 1000 ⟨[], mem0⟩
    (inState 0).stack memRaw entry_ok [] (fun _ => 0) rds buf ⟨trivial, mem0_ok _⟩
  -- the rounds
  obtain ⟨st2, mem2, h2, r2⟩ := rounds_run (a0Of S) E hE rds buf st1 mem1 h1
  -- after them
  obtain ⟨mem3, h3, r3⟩ := exit_run _ E hE hsz st2 mem2 rds buf (fin_ok _ _ _ h2)
  have e : readMem mem3 0 800 = encState (keccakF S) := by
    rw [readMem_out _ (fun l _ => UInt64.toNat_lt _) mem3 h3]
    exact encState_congr _ _ (fun l _ => lanes_fin S l)
  rw [← e]
  exact run_end (run_trans r1 r2) r3

/-- The calls of the helper: a call with calldata K returns what a run of the helper's code returns in
    a fresh frame (`callee K`) with calldata K. -/
structure HelperCall (E : Env3) (helper : Nat) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, ∀ p, p < helperLen → (callee K).toEnv.code p = helperByte p
  jd : ∀ K, ∀ d ∈ rawJds, (callee K).toEnv.jd d = true
  ret : ∀ K B m' buf', Reach4 (callee K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') →
    E.toEnv.call helper K = some B

/-- **helper_perm**: the hypothesis `perm` of `PermEnv`, for the helper given as code. -/
theorem helper_perm (E : Env3) (helper : Nat) (callee : List Nat → Env3) (X : HelperCall E helper callee)
    (S : Nat → Nat) (hS : ∀ i, S i < 2 ^ 64) : E.toEnv.call helper (encState S) = some (encState (keccakF S)) := by
  have hE : HCode (callee (encState S)) rawJds := ⟨X.code _, X.jd _⟩
  have := helper_raw (callee (encState S)) hE S (fun i _ => hS i) (X.cd _) (by rw [X.size, encState_length]) 0 [] 0
  obtain ⟨m', bb, h⟩ := this
  exact X.ret _ _ m' bb h

end MLDSA.KS.Helper.V
