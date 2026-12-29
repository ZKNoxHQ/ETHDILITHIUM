/- SPDX-License-Identifier: MIT
   L22b: a copy (snapshot of /home/user/w29-L22a/L22a/Split.lean, lot L22a, written in parallel) of the interface
   at pc 2790 between L22a (pc 0 → 2790) and this lot (pc 2790 → 3984), in namespace L22b so that this lot builds
   on its own (definitions and proofs by L22a; L22a's header follows). At the merge this file can be dropped for
   L22a/Split.lean: L22b/Sample.lean only uses its names (`PreSample`, `SampleIn`, `core2In_of_sampleIn`,
   `PreDecode`, `PreSpecK`, `preSpecK_of_sample`). -/
/-   L22a: the split of L21c's open obligation `PreSpec` (pc 0 → pc 3984 of the pinned runtime of
   ZKNOX_ethdilithium, L21c/Accept.lean) at pc 2790, the entry of the inlined `sampleInBallKeccakPacked`:

   * `PreDecode X` (lot L22a): pc 0 → pc 2790 (ABI, key read, ctx ≤ 255, mPrime, `dilithiumCore1DotCalldata`:
     hint parser and z unpack with the norm check, the slice `signature[0:32]` copied to a `bytes memory`, the
     `tau <= 64` check), or the false word on a bad hint encoding / a z coefficient out of bound;
   * `PreSample X` (lot L22b): pc 2790 → pc 3984 (`sampleInBallKeccakPacked`: KECCAK256 2806, 2816, refills 3199,
     the packed challenge allocated at the free pointer, then the call of `dilithiumCore2DotPacked`).

   The intermediate state at pc 2790 (stack `sampleStack`, memory `SampleIn`) was read off the bytecode and a
   concrete run (tools/l21c_trace.py), e.g. calldata (pk handle, m = "mm", sig with z = 0 and no hint, ctx = "c"):
     pc 2790: stack zp=0x5e40, ctp=0xc380, hm=0x5dc0, mP=0x5d00, pk=0x5ca0, 2420, so+36=0x124, 1697, 486, 504, sel;
              free pointer 0xc3c0 = ctp + 64; `bytes memory` c̃ at ctp (length 32, then the 32 bytes);
     pc 3984: stack pk zp cp=0xc3c0 hm 2887 32 2917 948 mP pk 3019 2420 3025 3031 so+36 1697 486 504 sel;
              free pointer 0xcbe0 = cp + 0x820.
   Between the two pcs the code writes only the scratch words [0, 64), the free pointer word [64, 96) and memory
   at or above the free pointer of pc 2790 (the 2080-byte challenge array); `core2In_of_sampleIn` turns
   `SampleIn` plus the facts that sampleInBall establishes into L21c's `Core2In`.

   FINDING: L21c's `PreSpec X` cannot hold for a frame X that holds a key blob and a calldata with a decodable
   signature: it quantifies over every `key` with `KeyCode X ptr key`, but the blob only fixes the `compact` words
   modulo 2^256, so some such key has a coefficient ≥ q, and `Core2In.key_lt` (and the exact words of `KeyPoly`)
   fail for it; also `Core2In.FB` fails for messages of 2^32 bytes or more. `PreSpecK` adds the two missing
   hypotheses (`KeyLt key`, calldata < 2^30 bytes); `preSpecK_of_sample : PreDecode X → PreSample X → PreSpecK X`,
   and `verify4_accept_ofK` / `ethVerify_correct_ofK` are L21c's composition theorems re-proved with `PreSpecK`. -/
import L21c.Accept
set_option autoImplicit false

namespace L22b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f
open L21c

/-- The stack at pc 2790 (`so` is the calldata offset of the signature's bytes, `4 + so + 32` of the ABI). -/
def sampleStack (zp ctp hm mP pk so sel : Nat) (S : List Nat) : List Nat :=
  zp :: ctp :: hm :: mP :: pk :: 2420 :: so :: 1697 :: 486 :: 504 :: sel :: S

/-- The part of `Core2In` that the decoding establishes (key, mPrime, hint masks, z), with the lower bounds of the
    key pointers (every byte these facts read lies in [96, ctp), `DecIn.frame`). -/
structure DecIn (mem : Nat → Nat) (pk mP L zp hm ctp : Nat) (key : Key) (mPr : Bytes) (x : Nat) (h : Rows) :
    Prop where
  aP : wordAt mem pk + 160 ≤ mP ∧ wordAt mem (wordAt mem pk) = 4 ∧
    ∀ i, i < 4 → KeyRow mem (wordAt mem (wordAt mem pk + 32 + 32 * i)) key i ∧
      wordAt mem (wordAt mem pk + 32 + 32 * i) + 160 ≤ mP ∧
      ∀ j, j < 4 → wordAt mem (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j) + 1056 ≤ mP
  tP : wordAt mem (pk + 64) + 160 ≤ mP ∧ wordAt mem (wordAt mem (pk + 64)) = 4 ∧
    ∀ i, i < 4 → KeyPoly mem (wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i)) (key.t.getD i #[]) ∧
      wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i) + 1056 ≤ mP
  lo : 96 ≤ wordAt mem pk ∧ 96 ≤ wordAt mem (pk + 64) ∧
    ∀ i, i < 4 → 96 ≤ wordAt mem (wordAt mem pk + 32 + 32 * i) ∧
      96 ≤ wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i) ∧
      ∀ j, j < 4 → 96 ≤ wordAt mem (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j)
  trl : wordAt mem (wordAt mem (pk + 32)) = 64
  trb : readMem mem (wordAt mem (pk + 32) + 32) 64 = key.tr.map UInt8.toNat
  trB : 96 ≤ wordAt mem (pk + 32) ∧ wordAt mem (pk + 32) + 96 ≤ mP
  pkB : 96 ≤ pk ∧ pk + 96 ≤ mP
  key_lt : (∀ i j k, i < 4 → j < 4 → k < 256 → ((key.a.getD i #[]).getD j #[]).getD k 0 < q) ∧
    (∀ i k, i < 4 → k < 256 → (key.t.getD i #[]).getD k 0 < q)
  mpl : wordAt mem mP = L
  mpb : readMem mem (mP + 32) L = mPr.map UInt8.toNat
  mpB : 96 ≤ mP ∧ mP + 32 + L ≤ hm
  hmb : ∀ i k, i < 4 → k < 256 → (wordAt mem (hm + 32 * i)).testBit k = (h[i]?.getD (fun _ => false)) k
  hmB : hm + 128 ≤ zp
  zl : wordAt mem zp = 4
  zr : ∀ j, j < 4 → wordAt mem (zp + 32 + 32 * j) = zp + 2176 + 4096 * j ∧
    Packed mem (zp + 2176 + 4096 * j) (fun k => q + 131072 - fieldN 18 x (256 * j + k))
  zB : zp + 0x6540 ≤ ctp

/-- **The memory at pc 2790**: the free pointer F, the decoded data (`DecIn`, below ctp), c̃ as a 32-byte
    `bytes memory` at ctp (length word, then the bytes `ct`), ctp + 64 ≤ F, and room for the challenge array and
    the kernels' scratch (the bound that `Core2In.FB` asks for at pc 3984, with the 0x820 bytes of the
    challenge array). -/
structure SampleIn (mem : Nat → Nat) (F pk mP L zp hm ctp : Nat) (key : Key) (mPr : Bytes) (x : Nat) (h : Rows)
    (ct : Bytes) : Prop where
  fp : wordAt mem 64 = F
  dec : DecIn mem pk mP L zp hm ctp key mPr x h
  ctl : wordAt mem ctp = 32
  ctb : readMem mem (ctp + 32) 32 = ct.map UInt8.toNat
  ctF : ctp + 64 ≤ F
  FB : F + 0x21000 + L < 2 ^ 32

/-- **Obligation of lot L22b** (pc 2790 → pc 3984): from `SampleIn` with c̃ = `ct`, when SampleIn on the Keccak
    stream of `ct` (cut after nH blocks) ends with c, the run reaches the entry of `dilithiumCore2DotPacked` with
    `Core2In` (the challenge packed at some cp). -/
def PreSample (X : Env6) : Prop :=
  ECode X.E → (∀ x, X.keccak x < 2 ^ 256) →
  ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (F pk mP L zp hm ctp so sel : Nat) (key : Key)
    (mPr : Bytes) (x : Nat) (h : Rows) (ct : Bytes) (nH : Nat) (c : Poly),
    SampleIn mem F pk mP L zp hm ctp key mPr x h ct →
    sampleNoble .l44 (signs (stream X.keccak nH ct)) (draws (stream X.keccak nH ct)) = some c →
    ∃ (mem' : Nat → Nat) (buf' S' : List Nat) (F' cp : Nat),
      Run6 X ⟨2790, sampleStack zp ctp hm mP pk so sel S, mem, rds⟩ buf
        ⟨3984, core2Stack pk zp cp hm mP so sel S', mem', rds⟩ buf' ∧
      Core2In mem' F' pk mP L zp cp hm key mPr x h c

/-- The reject condition of `contractCore` on the decoding (bad hint encoding, or z out of bound). -/
def DecReject (sig : Bytes) : Prop :=
  hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = none ∨
    ∃ hr, hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr ∧ goodN .l44 (fields .l44 sig) = false

/-- The coefficients of the key are reduced (below q). `Core2In.key_lt` asks for this, and so does the exact
    word equality of `KeyRow`/`KeyPoly`: the blob holds only `compact` words modulo 2^256, so `KeyCode X ptr key`
    does not determine `key` (adding 2^32 to the last coefficient of a word gives the same blob). -/
def KeyLt (key : Key) : Prop :=
  (∀ i j k, i < 4 → j < 4 → k < 256 → ((key.a.getD i #[]).getD j #[]).getD k 0 < q) ∧
    (∀ i k, i < 4 → k < 256 → (key.t.getD i #[]).getD k 0 < q)

/-- **Obligation of lot L22a** (pc 0 → pc 2790): for a well-formed `verify(bytes,bytes,bytes,bytes)` call
    (2420-byte signature, 20-byte key handle whose account holds the key blob of a reduced key, ctx ≤ 255,
    calldata < 2^30 bytes): on a bad hint encoding or a z coefficient out of bound the frame returns the false
    word; otherwise the run reaches pc 2790 with `SampleIn` for the decoded key, mPrime = 0 ‖ |ctx| ‖ ctx ‖ M,
    x = the fields of z, the hint rows, and ct = signature[0:32]. -/
def PreDecode (X : Env6) : Prop :=
  ∀ (C : ECode X.E) (po mo so co pl ml sl cl : Nat), EAbi4 X.E po mo so co pl ml sl cl → sl = 2420 → pl = 20 →
    cl ≤ 255 → X.E.cdsize < 2 ^ 30 → ∀ (key : Key), KeyCode X (keyPtr X.E po) key → KeyLt key →
    ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (DecReject (argB X.E so 2420) → RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes 0))) ∧
    (∀ (hr : Rows),
      hintsNoble .l44 (indices .l44 (argB X.E so 2420)) (counts .l44 (argB X.E so 2420)) = some hr →
      goodN .l44 (fields .l44 (argB X.E so 2420)) = true →
      ∃ (mem' : Nat → Nat) (buf' S' : List Nat) (F pk mP L zp hm ctp sel : Nat),
        Run6 X ⟨0, S, mem, rds⟩ buf ⟨2790, sampleStack zp ctp hm mP pk (4 + so + 32) sel S', mem', rds⟩ buf' ∧
        SampleIn mem' F pk mP L zp hm ctp key (mPrime (argB X.E co cl) (argB X.E mo ml))
          (fields .l44 (argB X.E so 2420)) hr ((argB X.E so 2420).take 32))

/-- L21c's `PreSpec` with the two hypotheses it misses: the key is reduced (`KeyLt`; without it `PreSpec X` fails
    for every frame X that holds a key blob and a calldata with a decodable signature, see `KeyLt`) and the
    calldata has less than 2^30 bytes (without it `Core2In.FB` fails for long messages). -/
def PreSpecK (X : Env6) : Prop :=
  ∀ (C : ECode X.E) (po mo so co pl ml sl cl : Nat), EAbi4 X.E po mo so co pl ml sl cl → sl = 2420 → pl = 20 →
    cl ≤ 255 → X.E.cdsize < 2 ^ 30 → ∀ (key : Key), KeyCode X (keyPtr X.E po) key → KeyLt key →
    ∀ (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (DecReject (argB X.E so 2420) → RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes 0))) ∧
    (∀ (hr : Rows) (nH : Nat) (c : Poly),
      hintsNoble .l44 (indices .l44 (argB X.E so 2420)) (counts .l44 (argB X.E so 2420)) = some hr →
      goodN .l44 (fields .l44 (argB X.E so 2420)) = true →
      sampleNoble .l44 (signs (stream X.keccak nH ((argB X.E so 2420).take 32)))
        (draws (stream X.keccak nH ((argB X.E so 2420).take 32))) = some c →
      ∃ (mem' : Nat → Nat) (buf' S' : List Nat) (F pk mP L zp cp hm sel : Nat),
        Run6 X ⟨0, S, mem, rds⟩ buf ⟨3984, core2Stack pk zp cp hm mP (4 + so + 32) sel S', mem', rds⟩ buf' ∧
        Core2In mem' F pk mP L zp cp hm key (mPrime (argB X.E co cl) (argB X.E mo ml)) (fields .l44 (argB X.E so 2420))
          hr c)

/-- **The split**: the two halves give `PreSpecK`. -/
theorem preSpecK_of_sample (X : Env6) (hk : ∀ x, X.keccak x < 2 ^ 256) (D : PreDecode X) (P : PreSample X) :
    PreSpecK X := by
  intro C po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf
  have D' := D C po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf
  refine ⟨D'.1, fun hr nH c hh hg hsm => ?_⟩
  obtain ⟨mem1, buf1, S1, F, pk, mP, L, zp, hm, ctp, sel, r1, I1⟩ := D'.2 hr hh hg
  obtain ⟨mem2, buf2, S2, F2, cp, r2, I2⟩ :=
    P C hk S1 mem1 rds buf1 F pk mP L zp hm ctp (4 + so + 32) sel key _ _ hr _ nH c I1 hsm
  exact ⟨mem2, buf2, S2, F2, pk, mP, L, zp, cp, hm, sel, run6_trans r1 r2, I2⟩

/-- **`verify(bytes,bytes,bytes,bytes)` accepts as `contractCore` says** (L21c's `verify4_accept_of` with
    `PreSpecK` for `PreSpec`, hence the hypotheses `KeyLt key` and calldata < 2^30 bytes). -/
theorem verify4_accept_ofK (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256) (P : PreSpecK X)
    (G : Core2Run X) (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl = 20) (hc : cl ≤ 255) (hsz : X.E.cdsize < 2 ^ 30) (key : Key) (K : KeyCode X (keyPtr X.E po) key)
    (hkl : KeyLt key) (nH : Nat) (b : Bool)
    (hb : contractCore X.keccak nH key (mPrime (argB X.E co cl) (argB X.E mo ml)) (argB X.E so 2420) = some b)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes (if b then 1 else 0))) := by
  have P' := P C po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf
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

/-- **ETH ML-DSA-44 on the bytecode** (L21c's `ethVerify_correct_of` with `PreSpecK`): with the kernels' glue
    `Core2Run`, a reduced expanded key and calldata < 2^30 bytes, every verdict b of `EthMLDSA.Verify` is
    returned as the ABI word of b; ctx > 255 reverts with no verdict (L20f). -/
theorem ethVerify_correct_ofK (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256) (P : PreSpecK X)
    (G : Core2Run X) (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl = 20) (hsz : X.E.cdsize < 2 ^ 30) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (hkl : KeyLt key)
    (pk : Bytes) (nG nH : Nat)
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
    exact verify4_accept_ofK X C hk P G po mo so co pl ml sl cl A hs hp hc hsz key K hkl nH b hv S mem rds buf
  · exfalso
    have := (same_reject_ctx .l44 X.keccak pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl)
      (by rw [argB_length]; omega) b).1
    exact this ⟨nG, nH, hv⟩

/-- With the kernels (`KernelSpecs`, lot L21d) and the glue of `dilithiumCore2DotPacked` (`Core2Glue`). -/
theorem ethVerify_correct_ofK_kernels (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (KS : KernelSpecs X.E) (G : Core2Glue X) (D : PreDecode X) (P : PreSample X)
    (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl = 20) (hsz : X.E.cdsize < 2 ^ 30) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (hkl : KeyLt key)
    (pk : Bytes) (nG nH : Nat)
    (hpk : pk.length = 1312) (hkey : expandNoble .l44 (xof X.keccak nG nH) pk = some key)
    (enough : FIPS204.Enough .l44 (xof X.keccak nG nH) pk (argB X.E so 2420))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∀ b, EthMLDSA.Verify .l44 X.keccak nG nH pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) = some b →
      RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes (if b then 1 else 0)))) ∧
    (255 < cl → (∃ d, RunEnd6 X ⟨0, S, mem, rds⟩ buf (.rev d)) ∧
      ∀ b, ¬ EthMLDSA.Verdict .l44 X.keccak pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) b ∧
        ¬ FIPS204.Verdict .l44 pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl) b) :=
  ethVerify_correct_ofK X C hk (preSpecK_of_sample X hk D P) (G KS) po mo so co pl ml sl cl A hs hp hsz key K hkl pk
    nG nH hpk hkey enough S mem rds buf

/-! ## From `SampleIn` to `Core2In` (for lot L22b) -/

theorem wordAt_fr (m m' : Nat → Nat) (a : Nat) (h : ∀ y, a ≤ y → y < a + 32 → m' y = m y) :
    wordAt m' a = wordAt m a := by
  rw [MLDSA.KS.Rec.wordAt_congr m' m a (fun j hj => h (a + j) (by omega) (by omega))]

theorem readMem_fr (m m' : Nat → Nat) (a n : Nat) (h : ∀ y, a ≤ y → y < a + n → m' y = m y) :
    readMem m' a n = readMem m a n := by
  unfold readMem
  apply List.map_congr_left
  intro i hi
  exact h (a + i) (by omega) (by have := List.mem_range.mp hi; omega)

theorem keyPoly_fr (m m' : Nat → Nat) (p : Nat) (a : Array Nat) (h : ∀ y, p ≤ y → y < p + 1056 → m' y = m y)
    (hp : KeyPoly m p a) : KeyPoly m' p a := by
  refine ⟨?_, fun w hw => ?_⟩
  · rw [wordAt_fr m m' p (fun y h1 h2 => h y h1 (by omega))]; exact hp.1
  · rw [wordAt_fr m m' _ (fun y h1 h2 => h y (by omega) (by omega))]; exact hp.2 w hw

theorem packed_fr (m m' : Nat → Nat) (p : Nat) (f : Nat → Nat) (h : ∀ y, p ≤ y → y < p + 2080 → m' y = m y)
    (hp : Packed m p f) : Packed m' p f := by
  refine ⟨?_, fun k hk => ?_⟩
  · rw [wordAt_fr m m' p (fun y h1 h2 => h y h1 (by omega))]; exact hp.1
  · rw [wordAt_fr m m' _ (fun y h1 h2 => h y (by omega) (by omega))]
    exact hp.2 k hk

/-- `DecIn` only reads memory in [96, ctp). -/
theorem DecIn.frame {mem mem' : Nat → Nat} {pk mP L zp hm ctp : Nat} {key : Key} {mPr : Bytes} {x : Nat} {h : Rows}
    (D : DecIn mem pk mP L zp hm ctp key mPr x h) (hf : ∀ y, 96 ≤ y → y < ctp → mem' y = mem y) :
    DecIn mem' pk mP L zp hm ctp key mPr x h := by
  obtain ⟨⟨a1, a2, a3⟩, ⟨t1, t2, t3⟩, ⟨l1, l2, l3⟩, trl, trb, ⟨tb1, tb2⟩, ⟨pb1, pb2⟩, klt, mpl, mpb, ⟨mb1, mb2⟩, hmb,
    hmB, zl, zr, zB⟩ := D
  have hHM : hm + 128 ≤ ctp := by omega
  have hMP : mP ≤ ctp := by omega
  -- the words of the pk struct
  have ePk : wordAt mem' pk = wordAt mem pk := wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have ePk32 : wordAt mem' (pk + 32) = wordAt mem (pk + 32) :=
    wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have ePk64 : wordAt mem' (pk + 64) = wordAt mem (pk + 64) :=
    wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have eA : wordAt mem' (wordAt mem pk) = wordAt mem (wordAt mem pk) :=
    wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have eT : wordAt mem' (wordAt mem (pk + 64)) = wordAt mem (wordAt mem (pk + 64)) :=
    wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have eAi : ∀ i, i < 4 → wordAt mem' (wordAt mem pk + 32 + 32 * i) = wordAt mem (wordAt mem pk + 32 + 32 * i) :=
    fun i hi => wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have eTi : ∀ i, i < 4 →
      wordAt mem' (wordAt mem (pk + 64) + 32 + 32 * i) = wordAt mem (wordAt mem (pk + 64) + 32 + 32 * i) :=
    fun i hi => wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  have eAij : ∀ i, i < 4 → ∀ j, j < 4 →
      wordAt mem' (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j) =
        wordAt mem (wordAt mem (wordAt mem pk + 32 + 32 * i) + 32 + 32 * j) := by
    intro i hi j hj
    have := (a3 i hi).2.1
    have := (l3 i hi).1
    exact wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))
  refine ⟨⟨?_, ?_, fun i hi => ?_⟩, ⟨?_, ?_, fun i hi => ?_⟩, ⟨?_, ?_, fun i hi => ?_⟩, ?_, ?_, ⟨?_, ?_⟩, ⟨pb1, pb2⟩,
    klt, ?_, ?_, ⟨mb1, mb2⟩, fun i k hi hk => ?_, hmB, ?_, fun j hj => ?_, zB⟩
  · rw [ePk]; exact a1
  · rw [ePk, eA]; exact a2
  · rw [ePk, eAi i hi]
    obtain ⟨⟨r1, r2⟩, r3, r4⟩ := a3 i hi
    have lo3 := l3 i hi
    refine ⟨⟨?_, fun j hj => ?_⟩, r3, fun j hj => ?_⟩
    · rw [wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact r1
    · rw [eAij i hi j hj]
      have := r4 j hj
      have := lo3.2.2 j hj
      exact keyPoly_fr _ _ _ _ (fun y h1 h2 => hf y (by omega) (by omega)) (r2 j hj)
    · rw [eAij i hi j hj]; exact r4 j hj
  · rw [ePk64]; exact t1
  · rw [ePk64, eT]; exact t2
  · rw [ePk64, eTi i hi]
    obtain ⟨r1, r2⟩ := t3 i hi
    have := (l3 i hi).2.1
    exact ⟨keyPoly_fr _ _ _ _ (fun y h1 h2 => hf y (by omega) (by omega)) r1, r2⟩
  · rw [ePk]; exact l1
  · rw [ePk64]; exact l2
  · rw [ePk, eAi i hi, ePk64, eTi i hi]
    refine ⟨(l3 i hi).1, (l3 i hi).2.1, fun j hj => ?_⟩
    rw [eAij i hi j hj]; exact (l3 i hi).2.2 j hj
  · rw [ePk32, wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact trl
  · rw [ePk32, readMem_fr _ _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact trb
  · rw [ePk32]; exact tb1
  · rw [ePk32]; exact tb2
  · rw [wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact mpl
  · rw [readMem_fr _ _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact mpb
  · rw [wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact hmb i k hi hk
  · rw [wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact zl
  · obtain ⟨z1, z2⟩ := zr j hj
    refine ⟨?_, packed_fr _ _ _ _ (fun y h1 h2 => hf y (by omega) (by omega)) z2⟩
    rw [wordAt_fr _ _ _ (fun y h1 h2 => hf y (by omega) (by omega))]; exact z1

/-- **`Core2In` at pc 3984 from `SampleIn` at pc 2790**: when the memory is unchanged on [96, ctp + 64) (the
    sampling writes only scratch, the free pointer word and the new challenge array at or above the old free
    pointer F), the free pointer is F', and the challenge is packed at cp with F ≤ cp, cp + 2080 ≤ F' and
    F' ≤ F + 0x820 + 0x800 (slack), `Core2In` holds. -/
theorem core2In_of_sampleIn {mem mem' : Nat → Nat} {F pk mP L zp hm ctp : Nat} {key : Key} {mPr : Bytes} {x : Nat}
    {h : Rows} {ct : Bytes} (I : SampleIn mem F pk mP L zp hm ctp key mPr x h ct)
    (hf : ∀ y, 96 ≤ y → y < ctp + 64 → mem' y = mem y) (F' cp : Nat) (hfp : wordAt mem' 64 = F') (hcp : F ≤ cp)
    (hc : cp + 2080 ≤ F') (hF : F' ≤ F + 0x1000) (c : Poly) (hpk : Packed mem' cp c) :
    Core2In mem' F' pk mP L zp cp hm key mPr x h c := by
  have D := I.dec.frame (fun y h1 h2 => hf y h1 (by omega))
  have := I.ctF
  have := I.FB
  have := I.dec.zB
  exact ⟨hfp, D.aP, D.tP, D.trl, D.trb, D.trB, D.pkB, D.key_lt, D.mpl, D.mpb, D.mpB, D.hmb, D.hmB, D.zl, D.zr,
    by omega, hpk, hc, by omega⟩

end L22b
