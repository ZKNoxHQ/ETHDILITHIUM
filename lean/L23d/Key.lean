/- SPDX-License-Identifier: MIT
   L23d: the key pointer words of the zero-copy key (`KeyWords`, from L22a's `dTab`) give L22c's `Core2Lo` and
   `KeyContig`; copies of L22a's `front_run` / `dec_accept` that carry them to pc 4425 / pc 2790. -/
import L22a.Compose
import L22c.Spec
set_option autoImplicit false

namespace L23d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f
open L21c L22a

/-- The pointer words of `PubKey memory` at pk = 0x5ca0 (aHat at 0x58e0, its rows at 0x5980 + 160 i, the
    polynomial Â[i][j] at 832 + 4384 i + 1056 j in the blob; t1 at 0x5c00, its polynomials at 0x4860 + 1056 i). -/
def KeyWords (mem : Nat → Nat) : Prop :=
  wordAt mem 0x5ca0 = 0x58e0 ∧ wordAt mem (0x5ca0 + 64) = 0x5c00 ∧
    (∀ i, i < 4 → wordAt mem (0x58e0 + 32 + 32 * i) = 0x5980 + 160 * i) ∧
    (∀ i j, i < 4 → j < 4 → wordAt mem (0x5980 + 160 * i + 32 + 32 * j) = 832 + 4384 * i + 1056 * j) ∧
    (∀ i, i < 4 → wordAt mem (0x5c00 + 32 + 32 * i) = 0x4860 + 1056 * i)

theorem keyWords_dTab (E : Env3) (mem : Nat → Nat) (y0 : Nat) : KeyWords (dTab E mem y0) := by
  refine ⟨dTab_w23712 E mem y0, dTab_w23776 E mem y0, fun i hi => ?_, fun i j hi hj => ?_, fun i hi => ?_⟩
  · rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl | rfl | rfl | rfl
    · exact dTab_w22784 E mem y0
    · exact dTab_w22816 E mem y0
    · exact dTab_w22848 E mem y0
    · exact dTab_w22880 E mem y0
  · rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl | rfl | rfl | rfl <;>
    rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 by omega) with rfl | rfl | rfl | rfl
    · exact dTab_w22944 E mem y0
    · exact dTab_w22976 E mem y0
    · exact dTab_w23008 E mem y0
    · exact dTab_w23040 E mem y0
    · exact dTab_w23104 E mem y0
    · exact dTab_w23136 E mem y0
    · exact dTab_w23168 E mem y0
    · exact dTab_w23200 E mem y0
    · exact dTab_w23264 E mem y0
    · exact dTab_w23296 E mem y0
    · exact dTab_w23328 E mem y0
    · exact dTab_w23360 E mem y0
    · exact dTab_w23424 E mem y0
    · exact dTab_w23456 E mem y0
    · exact dTab_w23488 E mem y0
    · exact dTab_w23520 E mem y0
  · rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl | rfl | rfl | rfl
    · exact dTab_w23584 E mem y0
    · exact dTab_w23616 E mem y0
    · exact dTab_w23648 E mem y0
    · exact dTab_w23680 E mem y0

theorem keyWords_fr {mem mem' : Nat → Nat} (K : KeyWords mem) (h : ∀ y, 0x58e0 ≤ y → y < 0x5d00 → mem' y = mem y) :
    KeyWords mem' := by
  obtain ⟨k1, k2, k3, k4, k5⟩ := K
  have w : ∀ a, 0x58e0 ≤ a → a + 32 ≤ 0x5d00 → wordAt mem' a = wordAt mem a := fun a h1 h2 =>
    wordAt_fr _ _ _ (fun y h3 h4 => h y (by omega) (by omega))
  refine ⟨by rw [w _ (by omega) (by omega)]; exact k1, by rw [w _ (by omega) (by omega)]; exact k2,
    fun i hi => by rw [w _ (by omega) (by omega)]; exact k3 i hi,
    fun i j hi hj => by rw [w _ (by omega) (by omega)]; exact k4 i j hi hj,
    fun i hi => by rw [w _ (by omega) (by omega)]; exact k5 i hi⟩

/-- `KeyWords` gives L22c's `Core2Lo` and `KeyContig` at pk = 0x5ca0. -/
theorem lo_contig_of (mem : Nat → Nat) (K : KeyWords mem) : L22c.Core2Lo mem 0x5ca0 ∧ L22c.KeyContig mem 0x5ca0 := by
  obtain ⟨k1, k2, k3, k4, k5⟩ := K
  refine ⟨⟨?_, fun i hi => ?_, fun i j hi hj => ?_, ?_, fun i hi => ?_⟩, fun i j hi hj => ?_⟩
  · rw [k1]; decide
  · rw [k1, k3 i hi]; omega
  · rw [k1, k3 i hi, k4 i j hi hj]; omega
  · rw [k2]; decide
  · rw [k2, k5 i hi]; omega
  · rw [k1, k3 i hi, k4 i j hi hj, show 0x5980 + 160 * i + 32 = 0x5980 + 160 * i + 32 + 32 * 0 by omega,
      k4 i 0 hi (by decide)]
    omega

/-- L22a's `front_run` (copy) with the key pointer words (`KeyWords`) at pc 4425. **pc 0 → pc 4425**: for a well-formed call with |ctx| ≤ 255 and calldata < 2^30 bytes whose key handle holds
    the blob of a reduced key. -/
theorem front_runX (X : Env6) (C : ECode X.E) (po mo so co pl ml sl cl : Nat) (A : EAbi4 X.E po mo so co pl ml sl cl)
    (hs : sl = 2420) (hp : pl = 20) (hc : cl ≤ 255) (hsz : X.E.cdsize < 2 ^ 30) (key : Key)
    (K : KeyCode X (keyPtr X.E po) key) (hkl : KeyLt key) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) :
    ∃ M4 : Nat → Nat, Run6 X ⟨0, S, mem, rds⟩ buf
      ⟨4425, wadd (4 + so + 32) 0x920 :: 0xdac :: 0xac1 :: (4 + so + 32) :: 0x974 :: 0x5d00 :: 0x5ca0 :: 0x974 ::
        (4 + so + 32) :: 0x6a1 :: 486 :: 504 :: wshr 224 (cdword X.E.toEnv.cd 0) :: S, M4, rds⟩ buf ∧
      KeyIn M4 0x5ca0 0x5d00 key ∧ wordAt M4 64 = mpP cl ml + 128 ∧ wordAt M4 0x5d00 = 2 + cl + ml ∧
      readMem M4 0x5d20 (2 + cl + ml) = (mPrime (argB X.E co cl) (argB X.E mo ml)).map UInt8.toNat ∧
      KeyWords M4 := by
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
        rw [L22a.wadd_s _ _ (by omega)]; unfold wor
        rw [if_neg (by omega), if_neg (by omega)]; rfl)
  rw [dA_mem_eq _ _ _ _ _ _ _ hc hml] at r1
  refine ⟨_, run6_trans (run6_trans (run6_of_run X r0)
    (run6_extsize_eq X 2050 2051 rfl _ _ hxs _ _ rds buf (C.byte 2050 0x3b (by decide +kernel)))) (run6_of_run X r1),
    ?_, ?_, ?_, ?_, ?_⟩
  · exact (keyIn_dTab X.E _ (keyPtr X.E po) key hcode g hkl).frame
      (fun y h1 h2 => dAc_lo X.E _ _ _ _ _ _ hc hml y h1 h2)
  · exact dAc_fp X.E _ _ _ _ _ _ hc hml
  · exact dAc_L X.E _ _ _ _ _ _ hc hml
  · exact dAc_mp X.E _ _ _ _ _ _ hc hml _ _ rfl rfl
  · exact keyWords_fr (keyWords_dTab X.E _ _) (fun y h1 h2 => dAc_lo X.E _ _ _ _ _ _ hc hml y (by omega) h2)

section
variable (X : Env6) (C : ECode X.E) (H : HintRun X.E) (Z : ZRun X.E) (po mo so co pl ml sl cl : Nat)
  (A : EAbi4 X.E po mo so co pl ml sl cl) (hs : sl = 2420) (hp : pl = 20) (hc : cl ≤ 255)
  (hsz : X.E.cdsize < 2 ^ 30) (key : Key) (K : KeyCode X (keyPtr X.E po) key) (hkl : KeyLt key)
  (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)

include C H Z A hs hp hc hsz K hkl in
/-- L22a's `dec_accept` (copy) with pk = 0x5ca0 and `KeyWords` at pc 2790. -/
theorem dec_acceptX (hr : Rows)
    (hh : hintsNoble .l44 (indices .l44 (argB X.E so 2420)) (counts .l44 (argB X.E so 2420)) = some hr)
    (hg : goodN .l44 (fields .l44 (argB X.E so 2420)) = true) :
    ∃ (mem' : Nat → Nat) (buf' S' : List Nat) (F mP L zp hm ctp sel : Nat),
      Run6 X ⟨0, S, mem, rds⟩ buf ⟨2790, sampleStack zp ctp hm mP 0x5ca0 (4 + so + 32) sel S', mem', rds⟩ buf' ∧
      SampleIn mem' F 0x5ca0 mP L zp hm ctp key (mPrime (argB X.E co cl) (argB X.E mo ml))
        (fields .l44 (argB X.E so 2420)) hr ((argB X.E so 2420).take 32) ∧ KeyWords mem' := by
  have hsob := A.sob
  have hmob := A.mob
  have hml : ml < 2 ^ 30 := by omega
  have hsl : 4 + so + 32 + 2420 ≤ X.E.cdsize := by rw [hs] at hsob; omega
  obtain ⟨M4, r1, KI, hfp, hL, hmp, KW⟩ := front_runX X C po mo so co pl ml sl cl A hs hp hc hsz key K hkl S mem rds buf
  have hb := mpP_bounds cl ml
  obtain ⟨mem5, buf5, ok, r2, hfp5, fr5, _, hsome⟩ := H C (4 + so + 32) (mpP cl ml + 128) _ M4 rds buf hsl hsz
    hfp (by omega) (by omega)
  rw [argB_sigAt] at hh hg
  obtain ⟨hok, hmask⟩ := hsome hr hh
  have r3 := dZ X.E C (mpP cl ml + 128) ok (4 + so + 32) (4 + so + 32) (wshr 224 (cdword X.E.toEnv.cd 0)) S mem5 rds
    buf5 (by rw [if_neg hok])
  obtain ⟨mem6, buf6, b, r4, hfp6, fr6, hb0, hz⟩ := Z C (4 + so + 32) (mpP cl ml + 128) (mpP cl ml + 128 + 128) _ mem5
    rds buf5 hsl hsz hfp5 (by omega) (by omega)
  have hbn : b ≠ 0 := fun e => by have := hb0.mp e; rw [hg] at this; cases this
  obtain ⟨zl, zr⟩ := hz hg
  -- the abbreviations of the layout
  have r5 := dT X.E C (mpP cl ml + 128) (mpP cl ml + 128 + 128) b (4 + so + 32) (wshr 224 (cdword X.E.toEnv.cd 0)) S
    mem6 rds buf6 (by rw [if_neg hbn])
    (by rw [hfp6, L22a.wadd_s _ _ (by omega)]; unfold wor; rw [if_neg (by omega), if_neg (by omega)]; rfl)
    (by rw [L22a.wadd_s _ _ (by omega), if_neg (by omega)])
  rw [hfp6, L22a.wadd_s (mpP cl ml + 128 + 128 + 0x6540) 64 (by omega), L22a.wadd_s (mpP cl ml + 128 + 128 + 0x6540) 32 (by omega),
    L22a.wadd_s (mpP cl ml + 128 + 128 + 0x6540 + 32) 32 (by omega)] at r5
  refine ⟨_, buf6, S, mpP cl ml + 128 + 128 + 0x6540 + 64, 0x5d00, 2 + cl + ml, mpP cl ml + 128 + 128,
    mpP cl ml + 128, mpP cl ml + 128 + 128 + 0x6540, wshr 224 (cdword X.E.toEnv.cd 0),
    run6_trans (run6_trans (run6_trans (run6_trans r1 (run6_of_run X r2)) (run6_of_run X r3)) (run6_of_run X r4))
      (run6_of_run X r5), ?_⟩
  -- the memory at 2790 agrees with mem6 below ctp, with mem5 below Z, with M4 below M
  generalize hP : mpP cl ml = P at *
  have f7 : ∀ y, 96 ≤ y → y < P + 128 + 128 + 0x6540 →
      (mstore (writeMem (mstore (mstore mem6 64 (P + 128 + 128 + 0x6540 + 64)) (P + 128 + 128 + 0x6540) 32)
        (P + 128 + 128 + 0x6540 + 32) ((List.range 32).map fun i => (X.E.toEnv.cd (4 + so + 32 + i)).toNat))
        (P + 128 + 128 + 0x6540 + 32 + 32) 0) y = mem6 y := by
    intro y h1 h2
    rw [mstore_app_out _ _ _ _ (by omega), wm_range_out _ _ _ _ _ (by omega), mstore_app_out _ _ _ _ (by omega),
      mstore_app_out _ _ _ _ (by omega)]
  have f75 : ∀ y, 96 ≤ y → y < P + 128 + 128 → _ := fun y h1 h2 => (f7 y h1 (by omega)).trans (fr6 y h1 h2)
  have f754 : ∀ y, 96 ≤ y → y < P + 128 → _ := fun y h1 h2 => (f75 y h1 (by omega)).trans (fr5 y h1 h2)
  have KI7 := KI.frame (fun y h1 h2 => f754 y h1 (by omega))
  have KW7 := keyWords_fr KW (fun y h1 h2 => f754 y (by omega) (by omega))
  refine ⟨?_, KW7⟩
  obtain ⟨aP, tP, lo, trl, trb, trB, pkB, klt⟩ := KI7
  refine ⟨?_, ⟨aP, tP, lo, trl, trb, trB, pkB, klt, ?_, ?_, ⟨by decide, by omega⟩, fun i k hi hk => ?_, by omega, ?_,
    fun j hj => ?_, by omega⟩, ?_, ?_, by omega, by omega⟩
  · -- the free pointer
    rw [rd_ne _ _ _ _ (by omega), rd_wm _ _ _ _ (by simp only [List.length_map, List.length_range]; omega),
      rd_ne _ _ _ _ (by omega), rd_same]
    exact Nat.mod_eq_of_lt (by omega)
  · rw [wordAt_fr _ _ _ (fun y h1 h2 => f754 y (by omega) (by omega))]; exact hL
  · rw [show (0x5d00 : Nat) + 32 = 0x5d20 from rfl, readMem_fr _ _ _ _ (fun y h1 h2 => f754 y (by omega) (by omega))]
    exact hmp
  · rw [wordAt_fr _ _ _ (fun y h1 h2 => f75 y (by omega) (by omega))]; exact hmask i k hi hk
  · rw [wordAt_fr _ _ _ (fun y h1 h2 => f7 y (by omega) (by omega))]; exact zl
  · obtain ⟨z1, z2⟩ := zr j hj
    refine ⟨?_, packed_fr _ _ _ _ (fun y h1 h2 => f7 y (by omega) (by omega)) z2⟩
    rw [wordAt_fr _ _ _ (fun y h1 h2 => f7 y (by omega) (by omega))]; exact z1
  · -- c~: length word
    rw [rd_ne _ _ _ _ (by omega), rd_wm _ _ _ _ (by simp only [List.length_map, List.length_range]; omega), rd_same]
  · -- c~: bytes
    rw [rm_mstore_out _ _ _ _ _ (by omega), rm_wm_exact _ _ _ _ (by simp only [List.length_map, List.length_range])]
    unfold argB
    rw [← List.map_take, List.take_range, show min 32 2420 = 32 from rfl, List.map_map]
    rfl

end

end L23d
