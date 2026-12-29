/- SPDX-License-Identifier: MIT
   L22b: the `PreSample` half of L21c's open obligation `PreSpec` (L22a's split at pc 2790, L22b/Split.lean), from
   the bytecode (`sample_run`, L22b/Entry.lean), for every frame whose calldata reads as 0 past CALLDATASIZE.

   Why the calldata hypothesis: `sampleInBallKeccakPacked` allocates the challenge with `new uint256[](64)`, which
   solc zeroes with CALLDATACOPY(F + 32, CALLDATASIZE, 0x800) (pc 3877). The frame model (`Env3`) lets the calldata
   function `cd` take any value past `cdsize`; the EVM reads zeros there. Without `cdz` the array may start
   non-zero and the bytecode's challenge then differs from SampleIn's, so `PreSample` (and L21c's `PreSpec`, which
   quantifies over all `Env6` with `EAbi4`) cannot hold for such frames: the hypothesis is necessary, and it holds
   for every frame of the EVM (and for the frames `envOf` of L19f, whose calldata is a list read with default 0). -/
import L22b.Entry
import L22b.Split
set_option autoImplicit false

namespace L22b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f L21c

/-- **L22b, `PreSample`**: from pc 2790 with `SampleIn`, when SampleIn on the Keccak stream of c̃ (cut after nH
    blocks) gives c, the run reaches pc 3984 with `Core2In` (c packed at the old free pointer). -/
theorem preSample (X : Env6) (cdz : ∀ i, X.E.cdsize ≤ i → X.E.toEnv.cd i = 0) : PreSample X := by
  intro C _ S mem rds buf F pk mP L zp hm ctp so sel key mPr x h ct nH c I hs
  have D := I.dec
  have h1 := D.mpB
  have h2 := D.hmB
  have h3 := D.zB
  have h4 := I.ctF
  have h5 := I.FB
  obtain ⟨mem', r, hpk, hfp', hfr⟩ := sample_run X C cdz S mem rds buf F zp ctp hm mP pk so sel ct nH c I.fp I.ctl
    I.ctb (by omega) I.ctF (by omega) hs
  exact ⟨mem', buf, S, F + 0x820, F, r,
    core2In_of_sampleIn I (fun y h1 h2 => hfr y h1 (by omega)) _ _ hfp' (Nat.le_refl _) (by omega) (by omega) c hpk⟩

/-- With L22a's half (`PreDecode`), L22a's corrected `PreSpecK` (L21c's `PreSpec` with a reduced key and
    calldata below 2^30 bytes) for every frame whose calldata reads as 0 past CALLDATASIZE. -/
theorem preSpecK_of_decode (X : Env6) (hk : ∀ x, X.keccak x < 2 ^ 256)
    (cdz : ∀ i, X.E.cdsize ≤ i → X.E.toEnv.cd i = 0) (D : PreDecode X) : PreSpecK X :=
  preSpecK_of_sample X hk D (preSample X cdz)

end L22b
