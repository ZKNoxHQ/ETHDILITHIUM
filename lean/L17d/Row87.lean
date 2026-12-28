/- SPDX-License-Identifier: MIT
   L17d: the whole generic ML-DSA-87 matrix kernel (tests/generic/matrix87.hex) against nist-lean.

   * `matrix87_execN_tail`: in the straight-line model with NOT (`execN`, L17d/EvmN), the kernel is its closing
     code run from the seven registers and the memory of the 64 dot groups (L17b `matrix87_groups`, NOT-free part).
   * `mrest87_sim`: the closing code after its header (MLOAD windows, mask at 24640) runs as KS's calldata form
     (L5d `trs87 ++ tail87`) on a calldata `cdM` holding the memory below 2072 and the kernel's mask word at 2072.
   * **`matrix87_returns`**: on an input `MatrixIn87 cd K Z` (L17b), the kernel returns 128 bytes: KS's w1 bytes
     `w1Byte` of the windows `yA (rawX87 K Z)` (Noble's inverse NTT state after two layers), with the mask word of
     the calldata at 24640. Proof: L17b's groups, then L5d's `body87_run` (KS's 87 transform and tail).
   * `matrix87_noble`: these bytes are Noble's w1 encoding of UseHint (`hintNoble .l87`) of nist-lean's scaled
     inverse NTT of the raw lanes.
   * **`matrix87_row`**: on the input of row i (key fields `Krow87 key i`: A[i][0..6] and t1[i]; NTT values
     `Zrow87 z c`: ẑ[0..6] and ĉ), with hint bits of row i equal to the mask bits, the kernel returns nist-lean's
     `evmRow .l87 key z c h err i` (every phase error `err`) and `nobleRow .l87`.
   * `matrix87_reach3`: the same return in the pc-based model Evm3, for every frame running the kernel's code
     (through `execN_reach3`). -/
import L17d.MTail87
import L17b.Group87
import L12c.KsLink
import L12d.MatrixRow65
import L5d.Row87
set_option autoImplicit false

namespace L17d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.L5d

/-! ### The kernel in the model with NOT -/

theorem decode_nil (g : Nat) : decode g [] = [] := by cases g <;> rfl

theorem matrix87_execN_eq (cd : Nat → UInt8) :
    execN L17b.matrix87Code cd = runN cd L17b.matrixProg87 (.running ⟨[], fun _ => 0⟩) := by
  unfold execN
  rw [L17b.matrix87_template]
  obtain ⟨g, hg⟩ := decode_append L17b.matrixProg87 [] (assemble L17b.matrixProg87).length L17b.matrixProg87_plain
    (assemble_length L17b.matrixProg87)
  rw [List.append_nil] at hg
  rw [hg, decode_nil, List.append_nil]

set_option maxRecDepth 200000 in
theorem noNot_pre87 : noNot (L17b.mhdr87 ++ L17b.groups87) = true := by decide +kernel

theorem pre87_run (cd : Nat → UInt8) :
    run cd (L17b.mhdr87 ++ L17b.groups87) (.running ⟨[], fun _ => 0⟩) =
      .running ⟨L17b.regs87, L17b.groupsMem87 cd⟩ := by
  rw [run_append, L17b.mhdr87_run]
  unfold L17b.groups87 L17b.regs87
  rw [L17b.groups87_run_list cd _ _ _ _ _ _ _ [] ((List.range 64).reverse) (fun _ => 0)]
  rfl

/-- The kernel is its closing code run from the registers and the memory of the 64 groups (model with NOT). -/
theorem matrix87_execN_tail (cd : Nat → UInt8) :
    execN L17b.matrix87Code cd = runN cd L17b.mtail87 (.running ⟨L17b.regs87, L17b.groupsMem87 cd⟩) := by
  rw [matrix87_execN_eq]
  unfold L17b.matrixProg87
  rw [runN_append, runN_eq_run cd _ _ (noNot_sound _ noNot_pre87), pre87_run]

/-- The header of the closing code (two NOT) puts KS's six header constants on the registers. -/
theorem hdrM87_run (cd : Nat → UInt8) (S : List Nat) (M : Nat → Nat) :
    runN cd hdrM87 (.running ⟨S, M⟩) = .running ⟨hdrStk87.take 6 ++ S, M⟩ := rfl

/-! ### The closing code as KS's calldata form -/

theorem run_pc (cd : Nat → UInt8) (a : Nat) (r : Result) :
    run cd [.push 2 a, .cdl] r = (match r with
      | .running ⟨st, m⟩ => .running ⟨cdword cd a :: st, m⟩
      | r => r) := by
  rcases r with ⟨⟨st, m⟩⟩ | o | _ <;> rfl

theorem run_gen (cd : Nat → UInt8) (P : List Op) (r : Result) (h : ∀ s, r ≠ .running s) : run cd P r = r := by
  rcases r with ⟨s⟩ | o | _
  · exact absurd rfl (h s)
  · exact run_returned' cd o P
  · exact run_failed' cd P

/-- **The closing code after its header runs as KS's calldata form** on any calldata cd0 whose windows hold the
    initial memory's words and whose word at 2072 is the kernel's word at 24640. -/
theorem mrest87_sim (cd cd0 : Nat → UInt8) (h2072 : cdword cd 24640 = cdword cd0 2072) (st : List Nat)
    (M : Nat → Nat) (hs : ∀ a ∈ winL87, wordAt M a = cdword cd0 a) :
    run cd (L12c.mOps trs87 ++ tailM87) (.running ⟨st, M⟩) = run cd0 (trs87 ++ tail87) (.running ⟨st, M⟩) := by
  rw [run_append, run_append, L12c.sim cd cd0 trs87 none winL87 st M wf_trs87 (fun _ h => by cases h) hs]
  generalize run cd0 trs87 (.running ⟨st, M⟩) = r
  rw [tail87_hint]
  unfold tailM87
  rw [run_append, run_append, run_append, run_append, L12c.run_nocdl cd cd0 tailA87 r nocdl_tail87.1]
  generalize run cd0 tailA87 r = r'
  rw [run_pc, run_pc]
  rcases r' with ⟨⟨st', m'⟩⟩ | o | _
  · simp only []
    rw [h2072]
    exact L12c.run_nocdl cd cd0 tailB87 _ nocdl_tail87.2
  · simp only []; rw [run_returned', run_returned']
  · simp only []; rw [run_failed', run_failed']

/-- The calldata of KS's form: the memory below 2072 (the windows), the kernel's calldata from 24640 at 2072. -/
def cdM (cd : Nat → UInt8) (M : Nat → Nat) : Nat → UInt8 :=
  fun x => if x < 2072 then UInt8.ofNat (M x) else cd (x - 2072 + 24640)

theorem cdM_mask (cd : Nat → UInt8) (M : Nat → Nat) : cdword (cdM cd M) 2072 = cdword cd 24640 := by
  rw [cdword_eq, cdword_eq]
  apply wordN_shift
  intro i _
  simp only [cdM]
  rw [if_neg (by omega), show 2072 + i - 2072 + 24640 = 24640 + i by omega]

theorem cdM_win (cd : Nat → UInt8) (M : Nat → Nat) (hM : ∀ a, M a < 256) (a : Nat) (ha : a + 32 ≤ 2072) :
    cdword (cdM cd M) a = wordAt M a := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  simp only [cdM]
  rw [if_pos (by omega), u8, Nat.mod_eq_of_lt (hM _)]

theorem winL87_mem (a : Nat) (ha : a ∈ winL87) : ∃ n, n < 64 ∧ a = 24 + 32 * n := by
  unfold winL87 at ha
  obtain ⟨n, hn, rfl⟩ := List.mem_map.mp ha
  exact ⟨n, List.mem_range.mp hn, rfl⟩

/-! ### The windows of the 87 dot groups -/

/-- `groups87_mem` in nist-lean's form: the slots hold `nttRead (A2 (rawX87 K Z))`. -/
theorem groups87_noble (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : L17b.MatrixIn87 cd K Z) :
    L17b.groupsMem87 cd =
      L12b.lanesMem (fun s => nttRead (L12b.A2 (L17b.rawX87 K Z)) (4 * (s / 4) + L12b.sigma4 (s % 4))) := by
  rw [L17b.groups87_mem cd K Z h]
  unfold L12b.lanesMem L12b.lanesFrom L12b.slotV
  funext a
  split
  · rename_i ha
    rw [L12b.inv2_read _ _ (by
      have : (a - 24) / 8 < 256 := by omega
      have : L12b.sigma4 ((a - 24) / 8 % 4) < 4 := by unfold L12b.sigma4; split <;> decide
      omega)]
  · rfl

theorem groupsMem87_lt (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : L17b.MatrixIn87 cd K Z) (a : Nat) :
    L17b.groupsMem87 cd a < 256 := by
  rw [groups87_noble cd K Z h]; exact L12c.lanesMem_lt _ a

theorem cdIn87 (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : L17b.MatrixIn87 cd K Z) :
    CdIn (cdM cd (L17b.groupsMem87 cd)) (L12c.yA (L17b.rawX87 K Z)) := by
  refine ⟨fun n l => L12c.yA_lt _ n l, fun n hn => ?_⟩
  rw [cdM_win cd _ (groupsMem87_lt cd K Z h) _ (by omega), groups87_noble cd K Z h]
  exact L12c.groups_word _ n hn

/-! ### The kernel returns KS's w1 bytes -/

/-- KS's calldata form from its header stack returns the w1 bytes of the windows (L5d `body87_run`). -/
theorem ks87_returns (cd0 : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd0 y) (M : Nat → Nat)
    (hM : ∀ a, M a < 256) :
    run cd0 (trs87 ++ tail87) (.running ⟨hdrStk87, M⟩) =
      .returned ((List.range 128).map fun b => w1Byte y (cdword cd0 2072) b) := by
  obtain ⟨s, hs, hw⟩ := body87_run cd0 y h M hM
  rw [tail87_split, ← List.append_assoc, show trs87 ++ tailBody87 = body87 from rfl, run_append, hs]
  show Result.returned ((List.range 128).map fun i => s.mem (0 + i)) = _
  congr 1
  apply List.map_congr_left
  intro b hb
  rw [Nat.zero_add]
  exact hw b (List.mem_range.mp hb)

/-- **The generic ML-DSA-87 matrix kernel returns KS's w1 bytes** of its windows, with the mask at 24640
    (straight-line model with NOT). -/
theorem matrix87_returns (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : L17b.MatrixIn87 cd K Z) :
    execN L17b.matrix87Code cd =
      .returned ((List.range 128).map fun b => w1Byte (L12c.yA (L17b.rawX87 K Z)) (cdword cd 24640) b) := by
  let M := L17b.groupsMem87 cd
  let cd0 := cdM cd M
  have hM : ∀ a, M a < 256 := groupsMem87_lt cd K Z h
  have hs : ∀ a ∈ winL87, wordAt M a = cdword cd0 a := by
    intro a ha
    obtain ⟨n, hn, rfl⟩ := winL87_mem a ha
    exact (cdM_win cd M hM _ (by omega)).symm
  rw [matrix87_execN_tail, mtail87_split, runN_append, hdrM87_run,
    runN_eq_run cd _ _ (noNot_sound _ noNot_rest),
    mrest87_sim cd cd0 (cdM_mask cd M).symm _ M hs]
  have hlen : (hdrStk87.take 6).length = 6 := by decide
  have hK := ks87_returns cd0 _ (cdIn87 cd K Z h) M hM
  rw [hdrStk87_split, run_floor cd0 _ _ _ M (by rw [hlen]; exact depth_body87)] at hK
  rw [run_floor cd0 _ _ _ M (by rw [hlen]; exact depth_body87), extR_returned _ _ _ hK]
  simp only [extR]
  rw [show cdword cd0 2072 = cdword cd 24640 from cdM_mask cd M]

/-! ### Against nist-lean -/

/-- **The returned bytes are Noble's w1 encoding of UseHint (level 87) of the scaled inverse NTT of the raw
    lanes.** -/
theorem matrix87_noble (K Z : Nat → Nat → Nat) (mask : Nat) :
    (List.range 128).map (fun b => UInt8.ofNat (w1Byte (L12c.yA (L17b.rawX87 K Z)) mask b)) =
      emitLE 128 (packN 4 ((List.range 256).map fun k =>
        hintNoble .l87 (invScaled (transformE true (L17b.rawX87 K Z)) k) (mask.testBit k))) := by
  rw [w1_noble _ (L12c.yA_lt _) mask]
  unfold w1Coeffs
  rw [L12c.vOf_A2, hint87_65]

/-- The key fields of row i of a key: A[i][j] for j < 7, t1[i] for j = 7. -/
def Krow87 (key : Key) (i : Nat) (j m : Nat) : Nat :=
  if j < 7 then ((key.a.getD i #[]).getD j #[]).getD m 0 else (key.t.getD i #[]).getD m 0

/-- The NTT values: ẑ[j] for j < 7, ĉ for j = 7. -/
def Zrow87 (z : Vec) (c : Array Nat) (j m : Nat) : Nat :=
  if j < 7 then (z.getD j #[]).getD m 0 else c.getD m 0

theorem dotEvm87 (key : Key) (z : Vec) (i m c t : Nat) :
    dotEvm (matrixInput .l87 key z i m) c t =
      ((((q * 2^23 : Nat) : Int) - ((c * t : Nat) : Int) +
        ((Krow87 key i 0 m * Zrow87 z (#[]) 0 m + (Krow87 key i 1 m * Zrow87 z (#[]) 1 m +
          (Krow87 key i 2 m * Zrow87 z (#[]) 2 m + (Krow87 key i 3 m * Zrow87 z (#[]) 3 m +
          (Krow87 key i 4 m * Zrow87 z (#[]) 4 m + (Krow87 key i 5 m * Zrow87 z (#[]) 5 m +
          (Krow87 key i 6 m * Zrow87 z (#[]) 6 m + 0))))))) : Nat)) % q).toNat := rfl

/-- **The raw lane of the 87 kernel is the `dotEvm` of `evmRow .l87`**, modulo q. -/
theorem rawX87_dot (key : Key) (z : Vec) (c : Array Nat) (i m : Nat)
    (hb : Zrow87 z c 7 m * Krow87 key i 7 m ≤ L12b.OFFW) :
    L17b.rawX87 (Krow87 key i) (Zrow87 z c) m % q =
      dotEvm (matrixInput .l87 key z i m) (c.getD m 0) ((key.t.getD i #[]).getD m 0) := by
  rw [dotEvm87]
  have e7 : Zrow87 z c 7 m * Krow87 key i 7 m = c.getD m 0 * (key.t.getD i #[]).getD m 0 := by
    unfold Zrow87 Krow87; simp
  have ez : ∀ j, j < 7 → Zrow87 z (#[]) j m = Zrow87 z c j m := fun j hj => by unfold Zrow87; simp [hj]
  rw [ez 0 (by decide), ez 1 (by decide), ez 2 (by decide), ez 3 (by decide), ez 4 (by decide),
    ez 5 (by decide), ez 6 (by decide)]
  unfold L17b.rawX87
  rw [e7] at hb ⊢
  unfold L12b.OFFW at hb ⊢
  generalize c.getD m 0 * (key.t.getD i #[]).getD m 0 = P at hb ⊢
  have c0 := Nat.mul_comm (Zrow87 z c 0 m) (Krow87 key i 0 m)
  have c1 := Nat.mul_comm (Zrow87 z c 1 m) (Krow87 key i 1 m)
  have c2 := Nat.mul_comm (Zrow87 z c 2 m) (Krow87 key i 2 m)
  have c3 := Nat.mul_comm (Zrow87 z c 3 m) (Krow87 key i 3 m)
  have c4 := Nat.mul_comm (Zrow87 z c 4 m) (Krow87 key i 4 m)
  have c5 := Nat.mul_comm (Zrow87 z c 5 m) (Krow87 key i 5 m)
  have c6 := Nat.mul_comm (Zrow87 z c 6 m) (Krow87 key i 6 m)
  unfold q
  omega

/-- **The input of `evmRow .l87`'s inverse transform** is the kernel's raw lanes (mod q). -/
theorem transformE_rawX87 (key : Key) (z : Vec) (c : Array Nat) (i : Nat)
    (hb : ∀ m, m < 256 → Zrow87 z c 7 m * Krow87 key i 7 m ≤ L12b.OFFW) :
    transformE true (L17b.rawX87 (Krow87 key i) (Zrow87 z c)) =
      transformE true (fun k => dotEvm (matrixInput .l87 key z i k) (c.getD k 0) ((key.t.getD i #[]).getD k 0)) := by
  apply L12b.transformE_congr
  intro k hk
  rw [rawX87_dot key z c i k (hb k hk), Nat.mod_eq_of_lt]
  unfold dotEvm
  have hq : (0 : Int) < (q : Int) := by decide
  rw [Int.toNat_lt (Int.emod_nonneg _ (by decide))]
  exact Int.emod_lt_of_pos _ hq

theorem rawX87_bound (cd : Nat → UInt8) (key : Key) (z : Vec) (c : Array Nat) (i : Nat)
    (h : L17b.MatrixIn87 cd (Krow87 key i) (Zrow87 z c)) :
    ∀ m, m < 256 → Zrow87 z c 7 m * Krow87 key i 7 m ≤ L12b.OFFW :=
  fun m hm => L17b.prod87_le _ _ (h.zb 7 m (by decide) hm) (h.kb 7 m (by decide) hm)

/-- **Row i of nist-lean's w1 from the generic ML-DSA-87 matrix kernel**: on the input of row i whose hint bits are
    the bits of the calldata word at 24640, the kernel returns `evmRow .l87 key z c h err i` (= `nobleRow`), for
    every `err` (straight-line model with NOT). -/
theorem matrix87_row (cd : Nat → UInt8) (key : Key) (z : Vec) (c : Array Nat) (hR : Rows) (err : PhaseError)
    (i : Nat) (h : L17b.MatrixIn87 cd (Krow87 key i) (Zrow87 z c))
    (hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k = (cdword cd 24640).testBit k) :
    ∃ B : List Nat, execN L17b.matrix87Code cd = .returned B ∧
      B.map UInt8.ofNat = evmRow .l87 key z c hR err i ∧ B.map UInt8.ofNat = nobleRow .l87 key z c hR i := by
  refine ⟨_, matrix87_returns cd _ _ h, ?_⟩
  have hn : List.map UInt8.ofNat ((List.range 128).map (fun b => w1Byte (L12c.yA (L17b.rawX87 (Krow87 key i)
      (Zrow87 z c))) (cdword cd 24640) b)) = nobleRow .l87 key z c hR i := by
    rw [List.map_map]
    refine (matrix87_noble _ _ _).trans ?_
    rw [transformE_rawX87 key z c i (rawX87_bound cd key z c i h)]
    unfold nobleRow
    simp only [dot_eq, transform_eq]
    show emitLE 128 _ = emitLE (32 * 4) _
    congr 2
    apply List.map_congr_left
    intro k hk
    rw [hbits k (List.mem_range.mp hk)]
  exact ⟨by rw [row_eq]; exact hn, hn⟩

/-- **The row in the pc-based model** (Evm3): every frame running the kernel's code returns the same bytes. -/
theorem matrix87_reach3 (F : Env3) (hc : ∀ p, F.toEnv.code p = (L17b.matrix87Code.getD p 0).toNat) (key : Key)
    (z : Vec) (c : Array Nat) (hR : Rows) (err : PhaseError) (i : Nat)
    (h : L17b.MatrixIn87 F.toEnv.cd (Krow87 key i) (Zrow87 z c))
    (hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k = (cdword F.toEnv.cd 24640).testBit k) :
    ∃ B : List Nat, (∃ m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m')) ∧
      B.map UInt8.ofNat = evmRow .l87 key z c hR err i ∧ B.map UInt8.ofNat = nobleRow .l87 key z c hR i := by
  obtain ⟨B, hB, h1, h2⟩ := matrix87_row F.toEnv.cd key z c hR err i h hbits
  exact ⟨B, execN_reach3 F _ hc B hB, h1, h2⟩

end L17d
