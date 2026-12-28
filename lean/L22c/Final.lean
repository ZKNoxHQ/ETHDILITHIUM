/- SPDX-License-Identifier: MIT
   L22c: the final theorems. `writePhaseHint44` is discharged from the bytecode (`wpRun`), so the accept theorems of
   `verify(bytes,bytes,bytes,bytes)` need only L21d's `ArithOK` and `PreSpecX` (L21c's `PreSpec` with `Core2Lo` and
   `KeyContig` at pc 3984). Also the glue alone: `core2RunE_of_kernels` (L21c's interface) and
   `core2RunEC_of_arith` (L21d's). Non-vacuity witnesses for the new hypotheses: `core2Lo_keyContig_witness`
   (a memory with both layouts), `wpRun_premises` (the premises of `WpRun` are satisfiable). -/
import L22c.Join
import L22c.WpLoop
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f L21c

/-- **The glue of `dilithiumCore2DotPacked` (pc 3984 → 2887) from L21c's kernel interface**, under `Core2Lo` and
    c < q (L21c's `Core2Glue` is not provable as stated: see L22c/REPORT). -/
theorem core2RunE_of_kernels (X : Env6) (C : ECode X.E) (KS : KernelSpecs X.E) : Core2RunE X :=
  core2RunE_of X C KS (wpRun X.E C)

/-- **The glue from L21d's arithmetic obligation**, under `Core2Lo`, `KeyContig` and c < q. -/
theorem core2RunEC_of_arith (X : Env6) (C : ECode X.E) (hA : L21d.ArithOK X.E) : Core2RunEC X :=
  core2RunEC_of X C (L21d.kernelSpecs X.E C hA) (wpRun X.E C)

/-- **`verify(bytes,bytes,bytes,bytes)` accepts as `contractCore` says, from `ArithOK` and `PreSpecX`.** -/
theorem verify4_accept_of_arith (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (hA : L21d.ArithOK X.E) (P : PreSpecX X)
    (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420)
    (hp : pl = 20) (hc : cl ≤ 255) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (nH : Nat) (b : Bool)
    (hb : contractCore X.keccak nH key (mPrime (argB X.E co cl) (argB X.E mo ml)) (argB X.E so 2420) = some b)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd6 X ⟨0, S, mem, rds⟩ buf (.ret (wbytes (if b then 1 else 0))) :=
  verify4_accept_of_arith_wp X C hk hA (wpRun X.E C) P po mo so co pl ml sl cl A hs hp hc key K nH b hb S mem rds buf

/-- **ETH ML-DSA-44 on the ZKNOX_ethdilithium bytecode, from `ArithOK` and `PreSpecX`.** -/
theorem ethVerify_correct_of_arith (X : Env6) (C : ECode X.E) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (hA : L21d.ArithOK X.E) (P : PreSpecX X)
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
  ethVerify_correct_of_arith_wp X C hk hA (wpRun X.E C) P po mo so co pl ml sl cl A hs hp key K pk nG nH hpk hkey
    enough S mem rds buf

/-! ## Non-vacuity -/

/-- A memory with the key layout of `readPubKeyPacked`: pk at 1000, Â's row table at 2000 (all rows at 3000, key
    polynomials at 5000 + 1056 j), t1's table at 4000 (polynomials at 6000). -/
def layMem : Nat → Nat :=
  let m := fun _ : Nat => (0 : Nat)
  let m := mstore m 1000 2000
  let m := mstore m 1064 4000
  let m := mstore m 2032 3000
  let m := mstore m 2064 3000
  let m := mstore m 2096 3000
  let m := mstore m 2128 3000
  let m := mstore m 3032 5000
  let m := mstore m 3064 6056
  let m := mstore m 3096 7112
  let m := mstore m 3128 8168
  let m := mstore m 4032 6000
  let m := mstore m 4064 6000
  let m := mstore m 4096 6000
  mstore m 4128 6000

theorem core2Lo_keyContig_witness : Core2Lo layMem 1000 ∧ KeyContig layMem 1000 := by
  refine ⟨⟨by decide +kernel, by decide +kernel, ?_, by decide +kernel, by decide +kernel⟩, ?_⟩
  · intro i j hi hj
    rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl | rfl | rfl | rfl <;>
      rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 by omega) with rfl | rfl | rfl | rfl <;> decide +kernel
  · intro i j hi hj
    rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl | rfl | rfl | rfl <;>
      rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 by omega) with rfl | rfl | rfl | rfl <;> decide +kernel

theorem foldl_zero (l : List Nat) : l.foldl (fun acc _ => acc * 256 + 0) 0 = 0 := by
  induction l with
  | nil => rfl
  | cons x xs ih => simpa [List.foldl] using ih

theorem wordAt_zero (y : Nat) : wordAt (fun _ => 0) y = 0 := foldl_zero _

/-- The premises of `WpRun` are satisfiable (so `wpRun` is not vacuous): a row of zero phases at 64 (length word 64),
    r = 0, output at 4096. -/
theorem wpRun_premises : ∃ (mem : Nat → Nat) (row out i : Nat) (r : Nat → Nat),
    wordAt mem row = 64 ∧
    (∀ k, k < 256 → r k < q ∧ PhaseLane (lane (wordAt mem (row + 32 + 32 * (k / 4))) (k % 4)) (r k)) ∧
    64 ≤ row ∧ row + 2080 < 2 ^ 32 ∧ i < 4 ∧ out + 32 + 192 * i + 224 < 2 ^ 32 ∧
    Disj (out + 32 + 192 * i) 224 (row + 32) 2048 := by
  refine ⟨mstore (fun _ => 0) 64 64, 64, 4096, 0, fun _ => 0, by decide +kernel, ?_, by decide, by decide, by decide,
    by decide, Or.inr (by decide)⟩
  intro k hk
  have h0 : wordAt (mstore (fun _ => 0) 64 64) (64 + 32 + 32 * (k / 4)) = 0 := by
    rw [L21d.wordAt_ext _ (fun _ => 0) _ (fun x h1 _ => L21d.mstore_out _ _ _ x (Or.inr (by omega)))]
    exact wordAt_zero _
  rw [h0]
  refine ⟨show (0 : Nat) < q by decide, 0, by decide, by decide, ?_⟩
  unfold lane; simp

end L22c
