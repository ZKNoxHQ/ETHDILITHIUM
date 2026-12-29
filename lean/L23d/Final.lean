/- SPDX-License-Identifier: MIT
   L23d: the composition. `PreSpecXK` (L22c's `PreSpecX` with the calldata bound and `KeyLt`, the hypotheses of
   L22a's `PreDecode`) from L22a (decoding, with `ZRun` proved here), L22b (sampling) and the key pointer words;
   `ArithOK` from L22d/L22e; the glue of L22c. The one remaining hypothesis is L22a's `HintRun`. -/
import L23d.ZRun
import L23d.Key
import L23d.Arith
import L22b.Sample
import L22c.Final
set_option autoImplicit false

namespace L23d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f L21c
open L22a L22c

/-- L22c's `PreSpecX` under the two hypotheses of L22a's `PreDecode`: calldata below 2^30 bytes and a reduced
    key (`KeyLt`). -/
def PreSpecXK (X : Env6) : Prop :=
  ∀ (C : ECode X.E) (po mo so co pl ml sl cl : Nat), EAbi4 X.E po mo so co pl ml sl cl → sl = 2420 → pl = 20 →
    cl ≤ 255 → X.E.cdsize < 2 ^ 30 → ∀ (key : Key), KeyCode X (keyPtr X.E po) key → KeyLt key →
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

/-- **`PreSpecXK` from `HintRun`** (and calldata reading 0 past CALLDATASIZE, for L22b's sampling). -/
theorem preSpecXK_of (X : Env6) (cdz : ∀ i, X.E.cdsize ≤ i → X.E.toEnv.cd i = 0) (H : HintRun X.E) :
    PreSpecXK X := by
  intro C po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf
  refine ⟨fun hrej => dec_reject X C H (zRun X.E) po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf hrej,
    fun hr nH c hh hg hsm => ?_⟩
  obtain ⟨mem1, buf1, S1, F, mP, L, zp, hm, ctp, sel, r1, I1, KW1⟩ :=
    dec_acceptX X C H (zRun X.E) po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf hr hh hg
  have D := I1.dec
  have h1 := D.mpB
  have h2 := D.hmB
  have h3 := D.zB
  have h4 := I1.ctF
  have h5 := I1.FB
  have h6 := D.pkB
  obtain ⟨mem', r, hpk, hfp', hfr⟩ := L22b.sample_run X C cdz S1 mem1 rds buf1 F zp ctp hm mP 0x5ca0 (4 + so + 32) sel
    _ nH c I1.fp I1.ctl I1.ctb (by omega) I1.ctF (by omega) hsm
  obtain ⟨lo, ct⟩ := lo_contig_of mem' (keyWords_fr KW1 (fun y h1 h2 => hfr y (by omega) (by omega)))
  exact ⟨mem', buf1, S1, F + 0x820, 0x5ca0, mP, L, zp, F, hm, sel, run6_trans r1 r,
    core2In_of_sampleIn I1 (fun y h1 h2 => hfr y h1 (by omega)) _ _ hfp' (Nat.le_refl _) (by omega) (by omega) c hpk,
    lo, ct⟩

/-- (L22c's `verify4_accept_of_EC`, copy, with `PreSpecXK`.) **`verify(bytes,bytes,bytes,bytes)` accepts as `contractCore` says**, from `PreSpecXK` and the glue under the
    `Core2Lo` / `KeyContig` / c < q hypotheses (`Core2RunEC`). -/
theorem verify4_accept_XK (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256) (P : PreSpecXK X)
    (G : Core2RunEC X) (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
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
        obtain ⟨mem1, buf1, S1, F, pk, mP, L, zp, cp, hm, sel, r1, I1, Lo1, KC1⟩ := P'.2 hr nH c hh hg' hsm
        obtain ⟨mem2, F2, wP, r2, I2⟩ := G S1 mem1 rds buf1 F pk mP L zp cp hm (4 + so + 32) sel key _ _ hr c I1 Lo1
          KC1 (fun k _ => sample_lt44 _ _ c hsm k)
        have r3 := final_of X C hk wP pk mP (4 + so + 32) sel S1 mem2 rds buf1 F2 _ L _ _ _ I2
        rw [← ct_word] at r3
        rw [← hb']
        simp only [decide_eq_true_eq]
        exact run6_end (run6_trans r1 r2) r3

/-- (L22c's `ethVerify_correct_of_EC`, copy.) **ETH ML-DSA-44 on the bytecode**, from `PreSpecXK` and `Core2RunEC` (as L21c's `ethVerify_correct_of`). -/
theorem ethVerify_correct_XK (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256) (P : PreSpecXK X)
    (G : Core2RunEC X) (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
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
    exact verify4_accept_XK X C hk P G po mo so co pl ml sl cl A hs hp hc hsz key K hkl nH b hv S mem rds buf
  · exfalso
    have := (same_reject_ctx .l44 X.keccak pk (argB X.E mo ml) (argB X.E so 2420) (argB X.E co cl)
      (by rw [argB_length]; omega) b).1
    exact this ⟨nG, nH, hv⟩


/-- **ETH ML-DSA-44 on the ZKNOX_ethdilithium bytecode, from `HintRun`** (`_parseHintCalldata44`, the one
    remaining obligation): for a well-formed `verify(bytes,bytes,bytes,bytes)` call (2420-byte signature, 20-byte
    key handle whose account holds the blob of the reduced key `key` expanded from pk, calldata below 2^30 bytes
    and reading 0 past CALLDATASIZE, Keccak budget `Enough`), every verdict b of `EthMLDSA.Verify` (ctx ≤ 255) is
    returned as the ABI word of b; for ctx > 255 the call reverts and there is no verdict. -/
theorem ethVerify_correct_of_hint (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (cdz : ∀ i, X.E.cdsize ≤ i → X.E.toEnv.cd i = 0) (H : HintRun X.E)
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
  ethVerify_correct_XK X C hk (preSpecXK_of X cdz H) (core2RunEC_of_arith X C (arithOK X.E)) po mo so co pl ml sl cl
    A hs hp hsz key K hkl pk nG nH hpk hkey enough S mem rds buf

end L23d
