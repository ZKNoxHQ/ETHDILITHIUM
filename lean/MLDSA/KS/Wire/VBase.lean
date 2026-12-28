/- SPDX-License-Identifier: MIT
   L6b: what `verify(bytes,bytes32,bytes)` of the wire front end needs on top of L6.

   * Evm5 (KECCAK256): a run of Evm4 inside a run of Evm5 (`run5_of_run`, from Wire/Evm5.lean), the end of
     a run of Evm5 is unique (`reach5_end_unique`).
   * STATICCALL that fails (`run_call_fail`): the oracle answers `none`, the frame gets 0, no return data.
   * `verifyInput`: the calldata of `verify(bytes,bytes32,bytes)` in canonical ABI form, as the front end
     writes it for the verifier.
   * `VerifyCall`: the calldata of a call `verify(wire, digest, sig)` of the front end.
   * `replyOut`, `VerifierCall`: the verifier of a level as a hypothesis, in the style of `HelperCall`
     (L2) and `SelfCall`: its answer to `verify(pk, hash, signature)` is the answer `walletCall` of
     nist-lean (MLDSA/Interface.lean) at fixed XOF budgets and phase parameters: the ABI word of the
     returned `bytes4` for `.code c`, a revert otherwise. `walletCall = none` (the finite tapes of the model
     are exhausted) is a failed call. -/
import MLDSA.KS.Wire.VPaths
import MLDSA.KS.Wire.Evm5
import MLDSA.KS.Wire.Expand44
import MLDSA.Interface

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-! ### Evm5: one end, and Evm4 pieces inside -/

theorem runN5_halted (X : Env5) (n : Nat) (r : Res) (m : Nat) (buf : List Nat) (h : Halted r) :
    runN5 X n ((r, m), buf) = ((r, m), buf) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [runN5]
    have e : step5 X ((r, m), buf) = ((r, m), buf) := by
      cases r with
      | run s => exact absurd h (by simp [Halted])
      | _ => rfl
    rw [e, ih]

/-- Two ends of the same run of Evm5 are equal. -/
theorem reach5_end_unique (X : Env5) (a : (Res × Nat) × List Nat) (r1 r2 : Res) (m1 m2 : Nat) (b1 b2 : List Nat)
    (h1 : Reach5 X a ((r1, m1), b1)) (h2 : Reach5 X a ((r2, m2), b2)) (e1 : Halted r1) (e2 : Halted r2) :
    r1 = r2 := by
  obtain ⟨n1, f1⟩ := h1
  obtain ⟨n2, f2⟩ := h2
  have g1 : runN5 X (n1 + n2) a = ((r1, m1), b1) := by rw [runN5_add, f1, runN5_halted X n2 r1 m1 b1 e1]
  have g2 : runN5 X (n1 + n2) a = ((r2, m2), b2) := by
    rw [Nat.add_comm, runN5_add, f2, runN5_halted X n1 r2 m2 b2 e2]
  have := g1.symm.trans g2
  exact congrArg (fun x => x.1.1) this

/-- A frame of Evm5 has one result: two results of `RunEnd5` from the same state are equal. -/
theorem end5_unique {X : Env5} {a : St} {ba : List Nat} {r1 r2 : Res} (h1 : RunEnd5 X a ba r1)
    (h2 : RunEnd5 X a ba r2) (e1 : Halted r1) (e2 : Halted r2) : r1 = r2 := by
  obtain ⟨m1, b1, f1⟩ := h1 0
  obtain ⟨m2, b2, f2⟩ := h2 0
  exact reach5_end_unique X _ r1 r2 m1 m2 b1 b2 f1 f2 e1 e2

/-- A STATICCALL that fails: 0 on the stack, no return data. -/
theorem run_call_fail (E : Env3) (pc pc' : Nat) (hpc : pc + 1 = pc') (g a ao an ro rn : Nat) (st : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (h : E.toEnv.code pc = 0xfa)
    (hc : E.toEnv.call a (readMem mem ao an) = none) :
    Run E ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩ buf ⟨pc', 0 :: st, mem, 0⟩ [] := by
  subst hpc
  intro m
  refine ⟨grow (grow m ao an) ro rn, reach4_step ?_⟩
  have e3 : step3 E (.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩, m) =
      (.run ⟨pc + 1, 0 :: st, mem, 0⟩, grow (grow m ao an) ro rn) := by
    simp only [step3, ext, h]
    simp only [step2, h, ctl, decodeByte, hc]
    rfl
  have e : step4 E ((.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩, m), buf) =
      (step3 E (.run ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩, m),
        rdNext E.toEnv ⟨pc, g :: a :: ao :: an :: ro :: rn :: st, mem, rds⟩ buf) := by
    simp only [step4]
    rw [if_neg (by rw [h]; decide), if_neg (by rw [h]; decide)]
  rw [e, e3]
  simp only [rdNext, h, if_true, hc, Option.getD_none]

/-! ### Words -/

theorem and_not31 (x : Nat) (hx : x < 2^256) :
    x &&& 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = x / 32 * 32 := by
  have hm : (0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 : Nat) = (2^251 - 1) * 2^5 := by
    decide
  rw [hm]
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, show x / 32 * 32 = x / 2^5 * 2^5 by rfl]
  rw [Nat.testBit_mul_two_pow, Nat.testBit_mul_two_pow]
  by_cases h5 : 5 ≤ i
  · simp only [h5, decide_true, Bool.true_and, Nat.testBit_two_pow_sub_one, Nat.testBit_div_two_pow]
    rw [show i - 5 + 5 = i by omega]
    by_cases h : i - 5 < 251
    · simp [h]
    · simp only [h, decide_false, Bool.and_false]
      have : x < 2^i := Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by omega))
      rw [Nat.testBit_lt_two_pow this]
  · simp [h5]

/-- `and(add(s, 31), not(31))`: the length s rounded up to a multiple of 32. -/
theorem pad_eq (s : Nat) (hs : s < 2^64) :
    wand (wadd s 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = ceil32 s := by
  unfold wand ceil32
  rw [wadd_of_lt _ _ (by omega), and_not31 _ (by omega)]

theorem wand160 (v : Nat) (h : v < 2^160) : wand v 0xffffffffffffffffffffffffffffffffffffffff = v := by
  unfold wand
  rw [show (0xffffffffffffffffffffffffffffffffffffffff : Nat) = 2^160 - 1 by decide, Nat.and_two_pow_sub_one_eq_mod,
    Nat.mod_eq_of_lt h]

theorem wslt_small' (a b : Nat) (ha : a < 2^255) (hb : b < 2^255) : wslt a b = if a < b then 1 else 0 := by
  unfold wslt sint
  rw [if_pos ha, if_pos hb]
  by_cases h : a < b
  · rw [if_pos (by exact_mod_cast h), if_pos h]
  · rw [if_neg (by exact_mod_cast h), if_neg h]

/-- The bytes of a word read from the calldata. -/
theorem wbytes_cdword (cd : Nat → UInt8) (a : Nat) :
    wbytes (cdword cd a) = (List.range 32).map fun j => (cd (a + j)).toNat := by
  unfold wbytes
  apply List.map_congr_left
  intro j hj
  have hj' := List.mem_range.mp hj
  rw [cdword_eq]
  exact Q.wordN_byte _ a (fun x => (cd x).toNat_lt) 32 j hj'

/-- A word given by its 32 bytes. -/
theorem wordN_wbytes (f : Nat → Nat) (a w : Nat) (hw : w < 2^256) (h : ∀ i, i < 32 → f (a + i) = (wbytes w).getD i 0) :
    wordN 32 f a = w := by
  have e : ∀ k, k ≤ 32 → wordN k f a = w / 256 ^ (32 - k) := by
    intro k
    induction k with
    | zero => intro _; simp only [wordN, List.range_zero, List.foldl_nil, Nat.sub_zero]; rw [Nat.div_eq_of_lt (by simpa using hw)]
    | succ k ih =>
      intro hk
      rw [wordN_succ, ih (by omega), h k (by omega)]
      simp only [wbytes, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (show k < 32 by omega),
        Option.map_some, Option.getD_some]
      rw [show 32 - k = (32 - (k + 1)) + 1 by omega, show 31 - k = 32 - (k + 1) by omega, Nat.pow_succ,
        ← Nat.div_div_eq_div_mul]
      generalize w / 256 ^ (32 - (k + 1)) = X
      omega
  have := e 32 (Nat.le_refl _)
  simpa using this

theorem cdword_of (cd : Nat → UInt8) (a w : Nat) (hw : w < 2^256)
    (h : ∀ i, i < 32 → (cd (a + i)).toNat = (wbytes w).getD i 0) : cdword cd a = w := by
  rw [cdword_eq]; exact wordN_wbytes _ a w hw h

theorem wbytes_inj (a b : Nat) (ha : a < 2^256) (hb : b < 2^256) (h : wbytes a = wbytes b) : a = b := by
  have := wordN_wbytes (fun i => (wbytes a).getD i 0) 0 a ha (fun i _ => by simp)
  have h2 := wordN_wbytes (fun i => (wbytes a).getD i 0) 0 b hb (fun i _ => by rw [h]; simp)
  omega

theorem xor_eq_zero' (a b : Nat) (h : a ^^^ b = 0) : a = b := by
  apply Nat.eq_of_testBit_eq
  intro i
  have := congrArg (fun x => x.testBit i) h
  simp only [Nat.testBit_xor, Nat.zero_testBit] at this
  cases ha : a.testBit i <;> cases hb : b.testBit i <;> simp_all

/-! ### Reading memory regions -/

theorem readMem_sub (m : Nat → Nat) (d : Nat) (L : List Nat) (a k : Nat) (h1 : d ≤ a) (h2 : a + k ≤ d + L.length) :
    readMem (writeMem m d L) a k = (L.drop (a - d)).take k := by
  apply List.ext_getElem
  · simp [readMem]; omega
  · intro i h3 h4
    simp only [readMem, List.length_map, List.length_range, List.length_take, List.length_drop] at h3 h4
    simp only [readMem, writeMem, List.getElem_map, List.getElem_range, List.getElem_take, List.getElem_drop]
    rw [if_pos (by omega), List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    simp only [Option.getD_some]
    congr 1; omega

/-- The signature region of the call frame: its length word, its bytes and the zeros of the last word. -/
theorem readMem_sig (M : Nat → Nat) (b s : Nat) (sigB : List Nat) (hl : sigB.length = s) :
    readMem (writeMem (mstore (mstore M b s) (b + ceil32 s) 0) (b + 32) sigB) b (32 + ceil32 s) =
      wbytes s ++ (sigB ++ List.replicate (ceil32 s - s) 0) := by
  have hc1 : s ≤ ceil32 s := by unfold ceil32; omega
  have hc2 : ceil32 s < s + 32 := by unfold ceil32; omega
  apply List.ext_getElem
  · simp [readMem, wbytes_length, hl]; omega
  · intro i h3 h4
    have hl3 : i < 32 + ceil32 s := by simpa [readMem] using h3
    simp only [readMem, List.getElem_map, List.getElem_range]
    unfold writeMem mstore
    by_cases hA : b + 32 ≤ b + i ∧ b + i < b + 32 + sigB.length
    · rw [if_pos hA, List.getElem_append_right (by rw [wbytes_length]; omega),
        List.getElem_append_left (by rw [wbytes_length]; omega), List.getD_eq_getElem?_getD,
        List.getElem?_eq_getElem (by omega)]
      simp only [Option.getD_some, wbytes_length]
      congr 1; omega
    · rw [if_neg hA]
      by_cases hB : b + ceil32 s ≤ b + i ∧ b + i < b + ceil32 s + 32
      · rw [if_pos hB, Nat.zero_div, Nat.zero_mod]
        by_cases hi : i < 32
        · -- s = 0: the zero word is the length word
          have hs : s = 0 := by unfold ceil32 at *; omega
          rw [List.getElem_append_left (by rw [wbytes_length]; omega)]
          simp [wbytes, hs]
        · rw [List.getElem_append_right (by rw [wbytes_length]; omega),
            List.getElem_append_right (by rw [wbytes_length]; omega)]
          simp
      · rw [if_neg hB]
        have hi : i < 32 := by omega
        rw [if_pos (by omega), List.getElem_append_left (by rw [wbytes_length]; omega)]
        simp only [wbytes, List.getElem_map, List.getElem_range]
        rw [show b + 31 - (b + i) = 31 - i by omega]

/-! ### The call of the verifier -/

/-- The calldata of `verify(bytes pk, bytes32 hash, bytes signature)` in canonical ABI form: selector, the
    offsets 96 and 128 + |pk| (pk has a length multiple of 32), the hash, pk, the signature and the zeros of
    its last word. This is what the front end hands to the verifier. -/
def verifyInput (blob dig sig : List Nat) : List Nat :=
  [0x02, 0x4a, 0xd3, 0x18] ++ (wbytes 96 ++ (dig ++ (wbytes (128 + blob.length) ++ (wbytes blob.length ++
    (blob ++ (wbytes sig.length ++ (sig ++ List.replicate (ceil32 sig.length - sig.length) 0)))))))

/-- The return data of a verifier on an answer of `walletCall`: the ABI word of `bytes4` for `.code c`;
    every other answer reverts. -/
def replyOut : Reply → Option (List Nat)
  | .code c => some (wbytes (c.toNat * 2^224))
  | _ => none

/-- **The verifier of level p at address v, as a hypothesis** (in the style of `HelperCall`, L2, and
    `SelfCall`): its answer to `verify(pk, hash, signature)` is `walletCall` of nist-lean at the budgets
    x, y of SHAKE and the phase parameters err, a, b. A budget too small for the model (`walletCall = none`)
    is a failed call. The generic verifiers (Verity images) are not proven here: this is the interface
    that their proof has to give. -/
structure VerifierCall (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob : Bytes) (digest : Digest) (sig : Bytes),
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall p (fips x y) blob digest sig err a b).bind replyOut

/-- The calldata of a call `verify(wire, digest, sig)` of the front end, canonical ABI encoding: selector,
    offset 96, the digest, the offset of the signature, the key and its zeros, the signature; no value. -/
structure VerifyCall (E : Env3) (wire : Bytes) (digest : Digest) (sig : Bytes) : Prop where
  sel : ∀ i, i < 4 → (E.toEnv.cd i).toNat = ([0x02, 0x4a, 0xd3, 0x18] : List Nat).getD i 0
  off : ∀ i, i < 32 → (E.toEnv.cd (4 + i)).toNat = (wbytes 96).getD i 0
  dig : ∀ i, i < 32 → E.toEnv.cd (36 + i) = digest.val.getD i 0
  soff : ∀ i, i < 32 → (E.toEnv.cd (68 + i)).toNat = (wbytes (128 + ceil32 wire.length)).getD i 0
  len : ∀ i, i < 32 → (E.toEnv.cd (100 + i)).toNat = (wbytes wire.length).getD i 0
  body : ∀ i, i < wire.length → E.toEnv.cd (132 + i) = wire.getD i 0
  slen : ∀ i, i < 32 → (E.toEnv.cd (132 + ceil32 wire.length + i)).toNat = (wbytes sig.length).getD i 0
  sbody : ∀ i, i < sig.length → E.toEnv.cd (164 + ceil32 wire.length + i) = sig.getD i 0
  size : E.cdsize = 164 + ceil32 wire.length + ceil32 sig.length
  value : E.callvalue = 0

theorem cd_sel (cd : Nat → UInt8) (h : ∀ i, i < 4 → (cd i).toNat = ([0x02, 0x4a, 0xd3, 0x18] : List Nat).getD i 0) :
    wshr 224 (cdword cd 0) = 0x24ad318 := by
  have hl := wordN_lt 28 (fun x => (cd x).toNat) 4 (fun i _ => (cd _).toNat_lt)
  have e4 : wordN 4 (fun x => (cd x).toNat) 0 = 0x24ad318 := by
    rw [wordN_succ, wordN_succ, wordN_succ, wordN_succ]
    simp only [wordN, List.range_zero, List.foldl_nil, Nat.zero_add]
    rw [h 0 (by decide), h 1 (by decide), h 2 (by decide), h 3 (by decide)]
    decide
  unfold wshr
  rw [if_pos (by decide), cdword_eq, show (32:Nat) = 4 + 28 from rfl, wordN_add, e4]
  simp only [Nat.zero_add, Nat.reducePow] at *
  omega

theorem digest_bytes (cd : Nat → UInt8) (digest : Digest) (h : ∀ i, i < 32 → cd (36 + i) = digest.val.getD i 0) :
    wbytes (cdword cd 36) = digest.val.map UInt8.toNat := by
  rw [wbytes_cdword]
  apply List.ext_getElem
  · simp [digest.property]
  · intro i h1 h2
    simp only [List.getElem_map, List.getElem_range]
    rw [h i (by simpa using h1), List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by simpa using h2)]
    rfl

theorem cdBytes_sig (cd : Nat → UInt8) (a : Nat) (sig : Bytes) (h : ∀ i, i < sig.length → cd (a + i) = sig.getD i 0) :
    ((List.range sig.length).map fun i => (cd (a + i)).toNat) = sig.map UInt8.toNat := by
  apply List.ext_getElem
  · simp
  · intro i h1 h2
    simp only [List.getElem_map, List.getElem_range]
    rw [h i (by simpa using h1), List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by simpa using h2)]
    rfl

end MLDSA.KS.Wire
