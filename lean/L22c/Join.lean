/- SPDX-License-Identifier: MIT
   L22c: the join of the kernel interfaces of L21c and L21d, and the accept theorems of
   `verify(bytes,bytes,bytes,bytes)` with the kernels and the glue discharged.

   * `core2RunE_of`: L21c's `KernelSpecs` + `WpRun` give `Core2RunE` (L21c's `Core2Run` under `Core2Lo` and c < q).
   * `core2RunEC_of`: L21d's `KernelSpecs` (with `96 ≤ F` and `MvExtra`) + `WpRun` give `Core2RunEC` (also under
     `KeyContig`): the extras are discharged from the state at pc 3984 — `96 ≤ F` from the layout of `Core2In`
     (F ≥ cp + 2080), `MvExtra` from `KeyContig`, `Core2Lo` and the bounds of `Core2In`.
   * `PreSpecX`: L21c's `PreSpec` whose state at 3984 also satisfies `Core2Lo` and `KeyContig` (both facts of the
     memory that `readPubKeyPacked` builds from the key blob); `preSpec_of_X` gives L21c's `PreSpec` back.
   * `verify4_accept_of_arith` / `ethVerify_correct_of_arith`: L21c's `verify4_accept_of_kernels` /
     `ethVerify_correct_of_kernels` with `KernelSpecs` replaced by L21d's `ArithOK`, `Core2Glue` discharged, and
     `PreSpecX` for `PreSpec`; `WpRun` is a hypothesis here and is discharged in L22c/Final.lean. -/
import L22c.Glue
import L21d.KSpec
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f L21c

theorem core2RunE_of (X : Env6) (C : ECode X.E) (KS : KernelSpecs X.E) (W : WpRun X.E) : Core2RunE X := by
  intro S mem rds buf F pk mP L zp cp hm so sel key mPr x h c I Lo hc
  obtain ⟨Tab, Split, Acc, K⟩ := KS
  exact core2_glue X C Tab Split Acc _ (ks2_of_l21c X.E Tab Split Acc K) W S mem rds buf F pk mP L zp cp hm so sel
    key mPr x h c I Lo hc (fun _ _ _ _ => trivial)

/-- The extra hypothesis of L21d's matvec, from the state at pc 3984. -/
theorem mvExtra_of (mem m' : Nat → Nat) (F pk mP L zp cp hm : Nat) (key : Key) (mPr : Bytes) (x : Nat) (h : Rows)
    (c : Poly) (I : Core2In mem F pk mP L zp cp hm key mPr x h c) (Lo : Core2Lo mem pk) (KC : KeyContig mem pk)
    (hm' : ∀ y, 96 ≤ y → y < zp → m' y = mem y) (i : Nat) (hi : i < 4) :
    L21d.K.MvExtra m' (rowP mem pk i) (F + tabSize) (t1P mem pk i) := by
  obtain ⟨aP1, aP2, aP3⟩ := I.aP
  have rB : rowP mem pk i + 160 ≤ mP := (aP3 i hi).2.1
  have pB : ∀ j, j < 4 → wordAt mem (rowP mem pk i + 32 + 32 * j) + 1056 ≤ mP := (aP3 i hi).2.2
  have rL : 96 ≤ rowP mem pk i := Lo.a1 i hi
  have pL : ∀ j, j < 4 → 96 ≤ wordAt mem (rowP mem pk i + 32 + 32 * j) := fun j hj => Lo.a2 i j hi hj
  have tL : 96 ≤ t1P mem pk i := Lo.t1 i hi
  have tB : t1P mem pk i + 1056 ≤ mP := (I.tP.2.2 i hi).2
  have hc : ∀ j, j < 4 → wordAt mem (rowP mem pk i + 32 + 32 * j) = wordAt mem (rowP mem pk i + 32) + 1056 * j :=
    fun j hj => KC i j hi hj
  have e : ∀ j, j < 4 → wordAt m' (rowP mem pk i + 32 + 32 * j) = wordAt mem (rowP mem pk i + 32 + 32 * j) :=
    fun j hj => wordAt_agree mem m' _ (fun y y1 y2 => hm' y (by omega) (by have := I.mpB; have := I.hmB; omega))
  have e0 : wordAt m' (rowP mem pk i + 32) = wordAt mem (rowP mem pk i + 32) := by
    have := e 0 (by decide); simpa using this
  have p0 := pL 0 (by decide)
  have h3 := hc 3 (by decide)
  have b3 := pB 3 (by decide)
  simp only [Nat.mul_zero, Nat.add_zero] at p0
  have FB := I.FB; have cB := I.cB; have zB := I.zB; have hmB := I.hmB; have mpB := I.mpB
  refine ⟨by omega, by rw [e0]; omega, by rw [e0]; omega, fun j hj => ?_, by unfold tabSize; omega, by omega,
    by omega⟩
  rw [e j hj, e0]
  exact hc j hj

theorem core2RunEC_of (X : Env6) (C : ECode X.E) (KS : L21d.K.KernelSpecs X.E) (W : WpRun X.E) : Core2RunEC X := by
  intro S mem rds buf F pk mP L zp cp hm so sel key mPr x h c I Lo KC hc
  obtain ⟨Tab, Split, Acc, K⟩ := KS
  exact core2_glue X C Tab Split Acc _ (ks2_of_l21d X.E Tab Split Acc K) W S mem rds buf F pk mP L zp cp hm so sel
    key mPr x h c I Lo hc (fun m' hm' i hi => mvExtra_of mem m' F pk mP L zp cp hm key mPr x h c I Lo KC hm' i hi)

/-- L21c's `PreSpec`, whose state at pc 3984 also has the key pointers above the scratch words and the rows of
    Â contiguous (the layout of the key blob, zero-copy). -/
def PreSpecX (X : Env6) : Prop :=
  ∀ (C : ECode X.E) (po mo so co pl ml sl cl : Nat), EAbi4 X.E po mo so co pl ml sl cl → sl = 2420 → pl = 20 →
    cl ≤ 255 → ∀ (key : Key), KeyCode X (keyPtr X.E po) key →
    ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    ((hintsNoble .l44 (indices .l44 (argB X.E so 2420)) (counts .l44 (argB X.E so 2420)) = none ∨
        ∃ hr, hintsNoble .l44 (indices .l44 (argB X.E so 2420)) (counts .l44 (argB X.E so 2420)) = some hr ∧
          goodN .l44 (fields .l44 (argB X.E so 2420)) = false) →
      RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes 0))) ∧
    (∀ (hr : Rows) (nH : Nat) (c : Poly),
      hintsNoble .l44 (indices .l44 (argB X.E so 2420)) (counts .l44 (argB X.E so 2420)) = some hr →
      goodN .l44 (fields .l44 (argB X.E so 2420)) = true →
      sampleNoble .l44 (signs (stream X.keccak nH ((argB X.E so 2420).take 32)))
        (draws (stream X.keccak nH ((argB X.E so 2420).take 32))) = some c →
      ∃ (mem' : Nat → Nat) (buf' S' : List Nat) (F pk mP L zp cp hm sel : Nat),
        Run6 X ⟨0, S, mem, rds⟩ buf ⟨3984, core2Stack pk zp cp hm mP (4 + so + 32) sel S', mem', rds⟩ buf' ∧
        Core2In mem' F pk mP L zp cp hm key (mPrime (argB X.E co cl) (argB X.E mo ml)) (fields .l44 (argB X.E so 2420))
          hr c ∧ Core2Lo mem' pk ∧ KeyContig mem' pk)

theorem preSpec_of_X (X : Env6) (P : PreSpecX X) : PreSpec X := by
  intro C po mo so co pl ml sl cl A hs hp hc key K S mem rds buf
  obtain ⟨P1, P2⟩ := P C po mo so co pl ml sl cl A hs hp hc key K S mem rds buf
  refine ⟨P1, fun hr nH c h1 h2 h3 => ?_⟩
  obtain ⟨mem', buf', S', F, pk, mP, L, zp, cp, hm, sel, r, I, _, _⟩ := P2 hr nH c h1 h2 h3
  exact ⟨mem', buf', S', F, pk, mP, L, zp, cp, hm, sel, r, I⟩

/-- **`verify(bytes,bytes,bytes,bytes)` accepts as `contractCore` says**, from `PreSpecX` and the glue under the
    `Core2Lo` / `KeyContig` / c < q hypotheses (`Core2RunEC`). -/
theorem verify4_accept_of_EC (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256) (P : PreSpecX X)
    (G : Core2RunEC X) (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl = 20) (hc : cl ≤ 255) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (nH : Nat) (b : Bool)
    (hb : contractCore X.keccak nH key (mPrime (argB X.E co cl) (argB X.E mo ml)) (argB X.E so 2420) = some b)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes (if b then 1 else 0))) := by
  have P' := P C po mo so co pl ml sl cl A hs hp hc key K S mem rds buf
  unfold contractCore at hb
  rw [argB_length] at hb
  simp only [bne_self_eq_false, Bool.false_eq_true, ↓reduceIte] at hb
  cases hh : hintsNoble .l44 (indices .l44 (argB X.E so 2420)) (counts .l44 (argB X.E so 2420)) with
  | none =>
    rw [hh] at hb
    cases hb
    exact P'.1 (Or.inl hh)
  | some hr =>
    rw [hh] at hb
    by_cases hg : goodN .l44 (fields .l44 (argB X.E so 2420)) = false
    · simp only [hg, Bool.not_false, ↓reduceIte] at hb
      cases hb
      exact P'.1 (Or.inr ⟨hr, hh, hg⟩)
    · have hg' : goodN .l44 (fields .l44 (argB X.E so 2420)) = true := by
        cases e : goodN .l44 (fields .l44 (argB X.E so 2420)) <;> simp_all
      simp only [hg', Bool.not_true, Bool.false_eq_true, ↓reduceIte] at hb
      cases hsm : sampleNoble .l44 (signs (stream X.keccak nH ((argB X.E so 2420).take 32)))
          (draws (stream X.keccak nH ((argB X.E so 2420).take 32))) with
      | none => rw [hsm] at hb; cases hb
      | some c =>
        rw [hsm] at hb
        have hb' : decide ((argB X.E so 2420).take 32 = finHash X.keccak key.tr
            (mPrime (argB X.E co cl) (argB X.E mo ml)) (wN .l44 key (fields .l44 (argB X.E so 2420)) hr c)) = b := by
          simpa [finHash, List.append_assoc] using hb
        obtain ⟨mem1, buf1, S1, F, pk, mP, L, zp, cp, hm, sel, r1, I1, Lo1, KC1⟩ := P'.2 hr nH c hh hg' hsm
        obtain ⟨mem2, F2, wP, r2, I2⟩ := G S1 mem1 rds buf1 F pk mP L zp cp hm (4 + so + 32) sel key _ _ hr c I1 Lo1
          KC1 (fun k _ => sample_lt44 _ _ c hsm k)
        have r3 := final_of X C hk wP pk mP (4 + so + 32) sel S1 mem2 rds buf1 F2 _ L _ _ _ I2
        rw [← ct_word] at r3
        rw [← hb']
        simp only [decide_eq_true_eq]
        exact run6_end (run6_trans r1 r2) r3

/-- **ETH ML-DSA-44 on the bytecode**, from `PreSpecX` and `Core2RunEC` (as L21c's `ethVerify_correct_of`). -/
theorem ethVerify_correct_of_EC (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256) (P : PreSpecX X)
    (G : Core2RunEC X) (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl = 20) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (pk : Bytes) (nG nH : Nat)
    (hpk : pk.length = 1312) (hkey : expandNoble .l44 (xof X.keccak nG nH) pk = some key)
    (enough : FIPS204.Enough .l44 (xof X.keccak nG nH) pk (argB X.E so 2420))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∀ b, EthMLDSA.Verify .l44 X.keccak nG nH pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) = some b →
      RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes (if b then 1 else 0)))) ∧
    (255 < cl → (∃ d, RunEnd6 X ⟨0, S, mem, rds⟩ buf (.rev d)) ∧
      ∀ b, ¬ EthMLDSA.Verdict .l44 X.keccak pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) b ∧
        ¬ FIPS204.Verdict .l44 pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) b) := by
  refine ⟨fun b hv => ?_, fun hc => verify4_ctx_spec X S mem rds buf po mo so co pl ml sl cl C A hs hp key K
    X.keccak pk _ _ _ (argB_length _ _ _) hc⟩
  by_cases hc : cl ≤ 255
  · rw [contract_spec X.keccak nG nH pk _ _ _ key hpk (by rw [argB_length]; exact hc) hkey enough] at hv
    exact verify4_accept_of_EC X C hk P G po mo so co pl ml sl cl A hs hp hc key K nH b hv S mem rds buf
  · exfalso
    have := (same_reject_ctx .l44 X.keccak pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl)
      (by rw [argB_length]; omega) b).1
    exact this ⟨nG, nH, hv⟩

/-- **`verify4` accepts as `contractCore` says, from the arithmetic obligation of L21d** (`ArithOK`), the
    specification of `writePhaseHint44` (`WpRun`, proved in L22c/Final.lean) and `PreSpecX`. -/
theorem verify4_accept_of_arith_wp (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (hA : L21d.ArithOK X.E) (W : WpRun X.E) (P : PreSpecX X)
    (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl = 20) (hc : cl ≤ 255) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (nH : Nat) (b : Bool)
    (hb : contractCore X.keccak nH key (mPrime (argB X.E co cl) (argB X.E mo ml)) (argB X.E so 2420) = some b)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes (if b then 1 else 0))) :=
  verify4_accept_of_EC X C hk P (core2RunEC_of X C (L21d.kernelSpecs X.E C hA) W) po mo so co pl ml sl cl A hs hp hc
    key K nH b hb S mem rds buf

/-- **ETH ML-DSA-44 on the bytecode, from `ArithOK`, `WpRun` and `PreSpecX`.** -/
theorem ethVerify_correct_of_arith_wp (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (hA : L21d.ArithOK X.E) (W : WpRun X.E) (P : PreSpecX X)
    (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl = 20) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (pk : Bytes) (nG nH : Nat)
    (hpk : pk.length = 1312) (hkey : expandNoble .l44 (xof X.keccak nG nH) pk = some key)
    (enough : FIPS204.Enough .l44 (xof X.keccak nG nH) pk (argB X.E so 2420))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∀ b, EthMLDSA.Verify .l44 X.keccak nG nH pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) = some b →
      RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes (if b then 1 else 0)))) ∧
    (255 < cl → (∃ d, RunEnd6 X ⟨0, S, mem, rds⟩ buf (.rev d)) ∧
      ∀ b, ¬ EthMLDSA.Verdict .l44 X.keccak pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) b ∧
        ¬ FIPS204.Verdict .l44 pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) b) :=
  ethVerify_correct_of_EC X C hk P (core2RunEC_of X C (L21d.kernelSpecs X.E C hA) W) po mo so co pl ml sl cl A hs hp
    key K pk nG nH hpk hkey enough S mem rds buf

end L22c
