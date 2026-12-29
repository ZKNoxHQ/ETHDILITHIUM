/- SPDX-License-Identifier: MIT
   L22a: from pc 0 to pc 4425 (entry of `_parseHintCalldata44`) on the accept path of
   `verify(bytes,bytes,bytes,bytes)` (`front_run`): L20f's `e4Ctx0` (pc 0 → EXTCODESIZE), EXTCODESIZE, the piece
   `dA` (key read, context check not taken, mPrime, `verifyInternal`, `dilithiumCore1DotCalldata`); the memory
   there holds the decoded key (`KeyIn`), mPrime at 0x5d00, and the free pointer is `mpP cl ml + 128`. -/
import L22a.Front
import L20f.KeyRead
set_option autoImplicit false

namespace L22a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f
open L21c

theorem mpP_eq (cl ml : Nat) (hcl : cl ≤ 255) (hml : ml < 2 ^ 30) :
    wadd 0x5d00 (wand (wadd (wsub (wadd (wadd (wadd 0x5d20 cl) ml) 2) 0x5d00) 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0) = mpP cl ml := by
  unfold mpP
  rw [wadd_s 0x5d20 cl (by omega), wadd_s _ ml (by omega), wadd_s _ 2 (by omega), wsub_s _ _ (by omega) (by omega),
    wadd_s _ 31 (by omega), show 0x5d20 + cl + ml + 2 - 0x5d00 + 31 = 65 + cl + ml by omega, wand_mask _ (by omega),
    wadd_s _ _ (by omega)]

theorem mpP_bounds (cl ml : Nat) : 0x5d20 + 2 + cl + ml ≤ mpP cl ml ∧ mpP cl ml ≤ 0x5d00 + 65 + cl + ml := by
  unfold mpP; omega

/-- **pc 0 → pc 4425**: for a well-formed call with |ctx| ≤ 255 and calldata < 2^30 bytes whose key handle holds
    the blob of a reduced key. -/
theorem front_run (X : Env6) (C : ECode X.E) (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl)
    (hs : sl = 2420) (hp : pl = 20) (hc : cl ≤ 255) (hsz : X.E.cdsize < 2 ^ 30) (key : Key)
    (K : KeyCode X (keyPtr X.E po) key) (hkl : KeyLt key) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    ∃ M4 : Nat → Nat, Run6 X ⟨0, S, mem, rds⟩ buf
      ⟨4425, wadd (4 + so + 32) 0x920 :: 0xdac :: 0xac1 :: (4 + so + 32) :: 0x974 :: 0x5d00 :: 0x5ca0 :: 0x974 ::
        (4 + so + 32) :: 0x6a1 :: 486 :: 504 :: wshr 224 (cdword X.E.toEnv.cd 0) :: S, M4, rds⟩ buf ∧
      KeyIn M4 0x5ca0 0x5d00 key ∧ wordAt M4 64 = mpP cl ml + 128 ∧ wordAt M4 0x5d00 = 2 + cl + ml ∧
      readMem M4 0x5d20 (2 + cl + ml) = (mPrime (argB X.E co cl) (argB X.E mo ml)).map UInt8.toNat := by
  have hz := A.size
  have := A.sob
  have := A.pob
  have := A.cob
  have := A.mob
  have hml : ml < 2 ^ 30 := by omega
  obtain ⟨a1, a2, a3, a4⟩ := MLDSA.KS.Host.abi_arg X.E 4 po pl A.hpo A.hpl A.size (by omega)
  obtain ⟨m1, m2, m3, m4⟩ := MLDSA.KS.Host.abi_arg X.E 36 mo ml A.hmo A.hml A.size (by omega)
  obtain ⟨b1, b2, b3, b4⟩ := MLDSA.KS.Host.abi_arg X.E 68 so sl A.hso A.hsl A.size (by omega)
  obtain ⟨c1, c2, c3, c4⟩ := MLDSA.KS.Host.abi_arg X.E 100 co cl A.hco A.hcl A.size (by omega)
  have r0 := e4Ctx0 X.E C S mem rds buf (hb_short _ (by have := A.head; omega)) (hb_nsel _ _ _ A.sel (by decide))
    (hb_sel _ _ A.sel) A.value (hb_head _ 128 (by decide) (by have := A.head; omega) hz)
    a1 a2 a3 a4 m1 m2 m3 m4 b1 b2 b3 b4 c1 c2 c3 c4
    (by rw [A.hso, Rec.wadd_small 4 so (by omega), A.hsl, hs]; rfl)
    (by rw [A.hpo, Rec.wadd_small 4 po (by omega), A.hpl, hp]; rfl)
  rw [A.hpo, A.hmo, A.hso, A.hco, Rec.wadd_small 4 po (by omega), Rec.wadd_small 4 mo (by omega),
    Rec.wadd_small 4 so (by omega), Rec.wadd_small 4 co (by omega), A.hml, A.hsl, A.hcl,
    Rec.wadd_small (4 + po) 32 (by omega), Rec.wadd_small (4 + mo) 32 (by omega),
    Rec.wadd_small (4 + so) 32 (by omega), Rec.wadd_small (4 + co) 32 (by omega), hs] at r0
  have hcode := K.code
  have hxs := K.size
  have g := K.tr
  have r1 := dA X.E C (keyPtr X.E po) ml (4 + co + 32) cl (4 + so + 32) (4 + mo + 32) (wshr 224 (cdword X.E.toEnv.cd 0))
    S (mstore (mstore (mstore (mstore (mstore (mstore (mstore (mstore (mstore mem 64 128) 64 224) 128 96) 160 96) 192 96)
      64 320) 224 96) 256 96) 288 96) rds buf (kw1 _ key g hcode) (kw33 _ key g hcode) (kw65 _ key g hcode) (kw129 _ key g hcode) (kw161 _ key g hcode) (kw193 _ key g hcode) (kw225 _ key g hcode) (kw257 _ key g hcode) (kw289 _ key g hcode) (kw321 _ key g hcode) (kw353 _ key g hcode) (kw385 _ key g hcode) (kw417 _ key g hcode) (kw449 _ key g hcode) (kw481 _ key g hcode) (kw1537 _ key g hcode) (kw2593 _ key g hcode) (kw3649 _ key g hcode) (kw4705 _ key g hcode) (kw4737 _ key g hcode) (kw4769 _ key g hcode) (kw4801 _ key g hcode) (kw4833 _ key g hcode) (kw4865 _ key g hcode) (kw5921 _ key g hcode) (kw6977 _ key g hcode) (kw8033 _ key g hcode) (kw9089 _ key g hcode) (kw9121 _ key g hcode) (kw9153 _ key g hcode) (kw9185 _ key g hcode) (kw9217 _ key g hcode) (kw9249 _ key g hcode) (kw10305 _ key g hcode) (kw11361 _ key g hcode) (kw12417 _ key g hcode) (kw13473 _ key g hcode) (kw13505 _ key g hcode) (kw13537 _ key g hcode) (kw13569 _ key g hcode) (kw13601 _ key g hcode) (kw13633 _ key g hcode) (kw14689 _ key g hcode) (kw15745 _ key g hcode) (kw16801 _ key g hcode) (kw17857 _ key g hcode) (kw17985 _ key g hcode) (kw18017 _ key g hcode) (kw18049 _ key g hcode) (kw18081 _ key g hcode) (kw18113 _ key g hcode) (kw18145 _ key g hcode) (kw18177 _ key g hcode) (kw19233 _ key g hcode) (kw20289 _ key g hcode) (kw21345 _ key g hcode)
    (by rw [rd_ne _ _ _ _ (by decide), rd_ne _ _ _ _ (by decide), rd_ne _ _ _ _ (by decide), rd_same])
    (by rw [if_neg (by omega)])
    (by rw [mpP_eq cl ml hc hml]; have := mpP_bounds cl ml; unfold wor
        rw [if_neg (by omega), if_neg (by omega)]; rfl)
    (by rw [mpP_eq cl ml hc hml, Nat.mod_eq_of_lt (by have := mpP_bounds cl ml; omega)]
        have := mpP_bounds cl ml
        rw [wadd_s _ _ (by omega)]; unfold wor
        rw [if_neg (by omega), if_neg (by omega)]; rfl)
  rw [dA_mem_eq _ _ _ _ _ _ _ hc hml] at r1
  refine ⟨_, run6_trans (run6_trans (run6_of_run X r0)
    (run6_extsize_eq X 2050 2051 rfl _ _ hxs _ _ rds buf (C.byte 2050 0x3b (by decide +kernel)))) (run6_of_run X r1),
    ?_, ?_, ?_, ?_⟩
  · exact (keyIn_dTab X.E _ (keyPtr X.E po) key hcode g hkl).frame
      (fun y h1 h2 => dAc_lo X.E _ _ _ _ _ _ hc hml y h1 h2)
  · exact dAc_fp X.E _ _ _ _ _ _ hc hml
  · exact dAc_L X.E _ _ _ _ _ _ hc hml
  · exact dAc_mp X.E _ _ _ _ _ _ hc hml _ _ rfl rfl

end L22a
