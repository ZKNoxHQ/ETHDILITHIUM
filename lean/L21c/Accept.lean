/- SPDX-License-Identifier: MIT
   L21c: the accept path of `verify(bytes,bytes,bytes,bytes)` of ZKNOX_ethdilithium, composed from three stages of
   the bytecode, and its link with the ETH specification (`L19f.EthMLDSA.contract_spec`) and with L20f's key read.

   Stage boundaries (pcs of the pinned runtime; tools/l21c_kernels.py checks the facts below on real runs):
   * pc 3984, the entry of `dilithiumCore2DotPacked(pk, zp, cNtt, hintMasks)`: `Core2In` (the decoded key in
     memory, z decoded packed with lazy lanes, the challenge packed, the four hint masks, tr and mPrime);
   * pc 2887, its return: `FinState` (w1 in a 768-byte `bytes`, tr and mPrime unchanged), from where the final
     hash runs (L21c/Final.lean, `final_run`, proved).

   `Core2Glue X`: given the kernels (`KernelSpecs`, lot L21d), the run from 3984 reaches 2887 with
   w1 = `wN .l44 key x h c` (the glue of `dilithiumCore2DotPacked`: the length checks, the five forward
   transforms, the four rows (matvec, inverse, `writePhaseHint44`)). `PreSpec X`: the run from pc 0 of a
   well-formed call (ABI, key read, ctx ≤ 255, mPrime, `dilithiumCore1DotCalldata`, `sampleInBallKeccakPacked`
   with its KECCAK256 sites 2806/2816/3199) reaches 3984 with `Core2In`, or returns the false word when the hint
   encoding or the bound of z fails. Both are open obligations of this lot (see the report): they are stated
   here exactly, and `verify4_accept_of` / `ethVerify_correct_of` are proved from them. -/
import L21c.Final
import L21c.Kernels
import L20f.KeyRead
set_option autoImplicit false

namespace L21c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f

/-- The bytes of an ABI `bytes` argument whose head offset is `off` and length `n`. -/
def argB (E : Env3) (off n : Nat) : Bytes := (List.range n).map fun i => E.toEnv.cd (4 + off + 32 + i)

/-- The facts at pc 2887 that `final_run` uses. -/
structure FinState (mem : Nat → Nat) (F pk trp mP L wP : Nat) (tr mPr w : Bytes) : Prop where
  fp : wordAt mem 64 = F
  tp : wordAt mem (wadd pk 32) = trp
  trl : wordAt mem trp = 64
  trb : readMem mem (trp + 32) 64 = tr.map UInt8.toNat
  mpl : wordAt mem mP = L
  mpb : readMem mem (mP + 32) L = mPr.map UInt8.toNat
  wl : wordAt mem wP = 768
  wb : readMem mem (wP + 32) 768 = w.map UInt8.toNat
  h1 : 96 ≤ trp
  h2 : trp + 96 ≤ F
  h3 : 96 ≤ mP
  h4 : mP + 32 + L ≤ F
  h6 : 96 ≤ wP
  h7 : wP + 800 ≤ F
  h5 : F + 4096 + L < 2 ^ 64

/-- The facts at pc 3984 (entry of `dilithiumCore2DotPacked`): the memory layout that `readPubKeyPacked`,
    `abi.encodePacked` (mPrime), `dilithiumCore1DotCalldata` and `sampleInBallKeccakPacked` leave. -/
structure Core2In (mem : Nat → Nat) (F pk mP L zp cp hm : Nat) (key : Key) (mPr : Bytes) (x : Nat)
    (h : Rows) (c : Poly) : Prop where
  fp : wordAt mem 64 = F
  /-- the key (`PubKey memory`: aHat, tr, t1), zero-copy in the blob copied by EXTCODECOPY, below mPrime -/
  aP : wordAt mem pk + 160 ≤ mP ∧ wordAt mem (wordAt mem pk) = 4 ∧
    ∀ i, i < 4 → KeyRow mem (wordAt mem (wordAt mem pk + 32 + 32 * i)) key i ∧
      wordAt mem (wordAt mem pk + 32 + 32 * i) + 160 ≤ mP ∧
      ∀ j, j < 4 → wordAt mem (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j) + 1056 ≤ mP
  tP : wordAt mem (pk + 64) + 160 ≤ mP ∧ wordAt mem (wordAt mem (pk + 64)) = 4 ∧
    ∀ i, i < 4 → KeyPoly mem (wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i)) (key.t.getD i #[]) ∧
      wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i) + 1056 ≤ mP
  trl : wordAt mem (wordAt mem (pk + 32)) = 64
  trb : readMem mem (wordAt mem (pk + 32) + 32) 64 = key.tr.map UInt8.toNat
  trB : 96 ≤ wordAt mem (pk + 32) ∧ wordAt mem (pk + 32) + 96 ≤ mP
  pkB : 96 ≤ pk ∧ pk + 96 ≤ mP
  key_lt : (∀ i j k, i < 4 → j < 4 → k < 256 → ((key.a.getD i #[]).getD j #[]).getD k 0 < q) ∧
    (∀ i k, i < 4 → k < 256 → (key.t.getD i #[]).getD k 0 < q)
  /-- mPrime = abi.encodePacked(0, |ctx|, ctx, m) -/
  mpl : wordAt mem mP = L
  mpb : readMem mem (mP + 32) L = mPr.map UInt8.toNat
  mpB : 96 ≤ mP ∧ mP + 32 + L ≤ hm
  /-- the four hint masks (`uint256[4] memory`): bit k of mask i is h[i] k -/
  hmb : ∀ i k, i < 4 → k < 256 → (wordAt mem (hm + 32 * i)).testBit k = (h[i]?.getD (fun _ => false)) k
  hmB : hm + 128 ≤ zp
  /-- z: four packed rows at zp + 2176 + 4096 j, lane k = q + γ1 − field (in (0, 2q)) -/
  zl : wordAt mem zp = 4
  zr : ∀ j, j < 4 → wordAt mem (zp + 32 + 32 * j) = zp + 2176 + 4096 * j ∧
    Packed mem (zp + 2176 + 4096 * j) (fun k => q + 131072 - fieldN 18 x (256 * j + k))
  zB : zp + 0x6540 ≤ cp
  /-- the challenge, packed canonical -/
  cpk : Packed mem cp c
  cB : cp + 2080 ≤ F
  FB : F + 0x20000 + L < 2 ^ 32

/-- The stack at pc 3984: the arguments of `dilithiumCore2DotPacked`, its return pc 2887, the frame of
    `verifyInternal` and of `verify` (return pcs, mPrime, pk, the signature's calldata offset `so`). -/
def core2Stack (pk zp cp hm mP so sel : Nat) (S : List Nat) : List Nat :=
  pk :: zp :: cp :: hm :: 2887 :: 32 :: 2917 :: 948 :: mP :: pk :: 3019 :: 2420 :: 3025 :: 3031 :: so :: 1697 ::
    486 :: 504 :: sel :: S

/-- The stack at pc 2887 (what `final_run` starts from). -/
def finStack (wP pk mP so sel : Nat) (S : List Nat) : List Nat :=
  wP :: 32 :: 2917 :: 948 :: mP :: pk :: 3019 :: 2420 :: 3025 :: 3031 :: so :: 1697 :: 486 :: 504 :: sel :: S

/-- **Open obligation (glue of `dilithiumCore2DotPacked`)**: from pc 3984 with `Core2In`, the run reaches pc 2887
    with w1 = `wN .l44 key x h c` in a 768-byte array, tr and mPrime kept. -/
def Core2Run (X : Env6) : Prop :=
  ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F pk mP L zp cp hm so sel : Nat) (key : Key)
    (mPr : Bytes) (x : Nat) (h : Rows) (c : Poly),
    Core2In mem F pk mP L zp cp hm key mPr x h c →
    ∃ mem' F' wP, Run6 X ⟨3984, core2Stack pk zp cp hm mP so sel S, mem, rds⟩ buf
      ⟨2887, finStack wP pk mP so sel S, mem', rds⟩ buf ∧
      FinState mem' F' pk (wordAt mem (pk + 32)) mP L wP key.tr mPr (wN .l44 key x h c)

/-- The open obligation of the core-2 glue, given the kernels. -/
def Core2Glue (X : Env6) : Prop := KernelSpecs X.E → Core2Run X

/-- **Open obligation (pc 0 to `dilithiumCore2DotPacked`)**: for a well-formed `verify(bytes,bytes,bytes,bytes)`
    call with a 2420-byte signature, a 20-byte key handle whose account holds the key blob and ctx ≤ 255:
    if the hint encoding or the bound of z fails, the frame returns the false word; otherwise, when
    SampleInBall on the Keccak stream of c̃ ends within nH blocks with c, the run reaches pc 3984 with
    `Core2In` for the decoded key, mPrime = 0 ‖ |ctx| ‖ ctx ‖ M, x = the fields of z, h the hint rows. -/
def PreSpec (X : Env6) : Prop :=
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
          hr c)

/-! ## Composition -/


theorem wordN_digit (f : Nat → Nat) (off : Nat) : ∀ (k : Nat), (∀ i, i < k → f (off + i) < 256) →
    ∀ j, j < k → wordN k f off / 256 ^ (k - 1 - j) % 256 = f (off + j) := by
  intro k
  induction k with
  | zero => intro _ j hj; omega
  | succ k ih =>
    intro hf j hj
    rw [wordN_succ]
    have hb := hf k (by omega)
    by_cases hjk : j = k
    · subst hjk
      rw [show j + 1 - 1 - j = 0 by omega, Nat.pow_zero, Nat.div_one]
      omega
    · rw [show k + 1 - 1 - j = (k - 1 - j) + 1 by omega, Nat.pow_succ', ← Nat.div_div_eq_div_mul,
        show (wordN k f off * 256 + f (off + k)) / 256 = wordN k f off by omega]
      exact ih (fun i hi => hf i (by omega)) j (by omega)

/-- signature[0:32] is the calldata word at its offset (big-endian). -/
theorem ct_word (E : Env3) (so : Nat) :
    (argB E so 2420).take 32 = EthMLDSA.wordBytes (cdword E.toEnv.cd (4 + so + 32)) := by
  unfold argB EthMLDSA.wordBytes
  rw [← List.map_take, List.take_range, show min 32 2420 = 32 from rfl]
  apply List.map_congr_left
  intro i hi
  have hi' := List.mem_range.mp hi
  rw [cdword_eq, show 31 - i = 32 - 1 - i by omega,
    wordN_digit _ _ 32 (fun i _ => UInt8.toNat_lt _) i hi', UInt8.ofNat_toNat]

theorem argB_length (E : Env3) (off n : Nat) : (argB E off n).length = n := by simp [argB]

/-- The final hash from a `FinState`. -/
theorem final_of (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256) (wP pk mP so sel : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F trp L : Nat) (tr mPr w : Bytes)
    (h : FinState mem F pk trp mP L wP tr mPr w) :
    RunEnd6 X ⟨2887, finStack wP pk mP so sel S, mem, rds⟩ buf
      (.ret (wbytes (if EthMLDSA.wordBytes (cdword X.E.toEnv.cd so) = finHash X.keccak tr mPr w then 1 else 0))) :=
  final_run X C hk wP mP pk 2420 so sel S mem rds buf F trp L tr mPr w h.fp h.tp h.trl h.trb h.mpl h.mpb h.wl h.wb
    h.h1 h.h2 h.h3 h.h4 h.h6 h.h7 h.h5 (by decide)

/-- **`verify(bytes,bytes,bytes,bytes)` accepts as `contractCore` says**, from the two open stage obligations
    (`PreSpec`, `Core2Run`) and the final hash (proved): for a well-formed call with a 2420-byte signature, a
    20-byte key handle whose account holds `0x00 ‖ keyBlob key`, ctx ≤ 255, and `contractCore` on the calldata's
    bytes answering b (the SampleInBall stream cut after nH blocks), the frame returns the ABI word of b. -/
theorem verify4_accept_of (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256) (P : PreSpec X)
    (G : Core2Run X) (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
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
        obtain ⟨mem1, buf1, S1, F, pk, mP, L, zp, cp, hm, sel, r1, I1⟩ := P'.2 hr nH c hh hg' hsm
        obtain ⟨mem2, F2, wP, r2, I2⟩ := G S1 mem1 rds buf1 F pk mP L zp cp hm (4 + so + 32) sel key _ _ hr c I1
        have r3 := final_of X C hk wP pk mP (4 + so + 32) sel S1 mem2 rds buf1 F2 _ L _ _ _ I2
        rw [← ct_word] at r3
        rw [← hb']
        simp only [decide_eq_true_eq]
        exact run6_end (run6_trans r1 r2) r3

/-- With the kernels (`KernelSpecs`, lot L21d) and the glue of `dilithiumCore2DotPacked` (`Core2Glue`). -/
theorem verify4_accept_of_kernels (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (KS : KernelSpecs X.E) (G : Core2Glue X) (P : PreSpec X)
    (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl = 20) (hc : cl ≤ 255) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (nH : Nat) (b : Bool)
    (hb : contractCore X.keccak nH key (mPrime (argB X.E co cl) (argB X.E mo ml)) (argB X.E so 2420) = some b)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes (if b then 1 else 0))) :=
  verify4_accept_of X C hk P (G KS) po mo so co pl ml sl cl A hs hp hc key K nH b hb S mem rds buf

/-- **ETH ML-DSA-44 on the bytecode** (`verify(bytes,bytes,bytes,bytes)`), from the open stage obligations:
    for a key handle whose account holds the expanded key of pk (`expandNoble` at the Keccak PRNG), whenever the
    ETH verification (`EthMLDSA.Verify`, the FIPS 204 algorithm with the Keccak PRNG as XOF) of the calldata's
    message, signature and context gives a verdict b, the frame returns the ABI word of b; when the context has
    more than 255 bytes, it reverts and neither ETH ML-DSA nor FIPS 204 gives a verdict (L20f). -/
theorem ethVerify_correct_of (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256) (P : PreSpec X)
    (G : Core2Run X) (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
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
    exact verify4_accept_of X C hk P G po mo so co pl ml sl cl A hs hp hc key K nH b hv S mem rds buf
  · exfalso
    have := (same_reject_ctx .l44 X.keccak pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl)
      (by rw [argB_length]; omega) b).1
    exact this ⟨nG, nH, hv⟩

/-- With the kernels (`KernelSpecs`, lot L21d) and the glue of `dilithiumCore2DotPacked` (`Core2Glue`). -/
theorem ethVerify_correct_of_kernels (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (KS : KernelSpecs X.E) (G : Core2Glue X) (P : PreSpec X)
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
  ethVerify_correct_of X C hk P (G KS) po mo so co pl ml sl cl A hs hp key K pk nG nH hpk hkey enough S mem rds buf

end L21c
