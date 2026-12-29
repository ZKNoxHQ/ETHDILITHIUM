/- SPDX-License-Identifier: MIT
   L22f: the reject paths of the legacy ZKNOX_dilithium_sstore2 on its pinned runtime, from pc 0 to RETURN / REVERT,
   for every calldata that the ABI decoder of Solidity accepts (`EAbi3`, `EAbi4` of L19f, which are statements
   about the calldata only, so they are shared with ZKNOX_ethdilithium):

   * `verify(bytes,bytes32,bytes)` with a signature of length ≠ 2420, or of length 2420 with a key handle of length
     ≠ 20: returns the word 0xffffffff‖0^28 (`verify3_badsig`, `verify3_badpk`; the second differs from
     ZKNOX_ethdilithium, which reverts there);
   * `verify(bytes,bytes,bytes,bytes)`, whose four arguments are `bytes memory` (copied to memory by the ABI decoder
     `abi_decode_bytes_memory` at pc 577, four calls, free pointer P symbolic): with a signature of length ≠ 2420
     it reverts (`verify4_badsig`); with a 2420-byte signature and a key handle of length ≠ 20 it reverts
     (`verify4_badpk`). Both need `E.cdsize < 2^32` (`hsz`), which keeps the four allocations under 2^64 (solc's
     panic check on the free pointer); calldata of 4 GiB costs more than 2^34 gas, far above any block gas limit;
   * calldata shorter than 4 bytes, or an unknown selector: revert with empty data (`short_reverts`,
     `badsel_reverts`).

   The decoder runs (`dec_call`) are the generated piece `dec` (L22f/Paths.lean) with its four hypotheses
   discharged from the calldata bounds; `dec_free`, `dec_len`, `dec_frame` read the memory it leaves. The
   agreement with FIPS 204 (the specification answers `false` / has no verdict there) is in L22f/Spec.lean. -/
import L22f.Paths
import L19f.Reject
import MLDSA.KS.Wire.VBase
set_option autoImplicit false

namespace L22f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire
open L19f (EAbi3 EAbi4 hb_short hb_sel hb_nsel hb_head wsub_ne read_word)

/-! ### Arithmetic of the allocation -/

/-- The free pointer after one `bytes memory` of length l allocated at P: length word + bytes rounded up. -/
def nf (P l : Nat) : Nat := P + 32 + ceil32 l

theorem ceil32_mul (l : Nat) : ceil32 l % 32 = 0 := by unfold ceil32; omega

theorem ceil32_le (l : Nat) : ceil32 l ≤ l + 31 := by unfold ceil32; omega

theorem ceil32_ge (l : Nat) : l ≤ ceil32 l := by unfold ceil32; omega

theorem rnd_l (l : Nat) (hl : l < 2^64) :
    wand 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 (wadd 31 l) = ceil32 l := by
  unfold wand ceil32
  rw [Nat.and_comm, Rec.wadd_small 31 l (by omega), and_not31 _ (by omega), Nat.add_comm 31 l]

theorem rnd_32 (l : Nat) (hl : l < 2^64) :
    wand (wadd (wadd 32 (wand 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 (wadd 31 l))) 31)
      0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 =
      32 + ceil32 l := by
  rw [rnd_l l hl]
  have h1 := ceil32_le l
  have h2 := ceil32_mul l
  unfold wand
  rw [Rec.wadd_small 32 _ (by omega), Rec.wadd_small _ 31 (by omega), and_not31 _ (by omega)]
  omega

theorem new_free (P l : Nat) (hl : l < 2^64) (h : nf P l < 2^64) :
    wadd P (wand (wadd (wadd 32 (wand 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 (wadd 31 l))) 31)
      0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0) =
      nf P l := by
  rw [rnd_32 l hl, Rec.wadd_small _ _ (by unfold nf at h; omega)]
  unfold nf; omega

/-! ### The decoder -/

variable (E : Env3)

/-- **One call of `abi_decode_bytes_memory`** (pc 577 → return address `ret`): the argument whose offset word is
    at `hd` (offset o, length l, inside the calldata) is allocated at the free pointer P. -/
theorem dec_call (C : LCode E) (hd o l ret y3 P : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (ho : cdword E.toEnv.cd hd = o) (hl : cdword E.toEnv.cd (4 + o) = l) (hsz : E.cdsize < 2^64)
    (hb : 4 + o + 32 + l ≤ E.cdsize) (hP : wordAt mem 64 = P) (hPb : nf P l < 2^64) (hjd : ret ∈ legJD) :
    Run E ⟨577, wadd 4 (cdword E.toEnv.cd hd) :: E.cdsize :: ret :: y3 :: S, mem, rds⟩ buf
      ⟨ret, P :: y3 :: S, dec_mem E mem (wadd 4 (cdword E.toEnv.cd hd)) P, rds⟩ buf := by
  obtain ⟨_, a2, a3, _⟩ := MLDSA.KS.Host.abi_arg E hd o l ho hl hsz hb
  have w1 : wadd 4 (cdword E.toEnv.cd hd) = 4 + o := by rw [ho, Rec.wadd_small 4 o (by omega)]
  have hl' : cdword E.toEnv.cd (wadd 4 (cdword E.toEnv.cd hd)) = l := by rw [w1, hl]
  have s := dec E C (wadd 4 (cdword E.toEnv.cd hd)) E.cdsize ret y3 P S mem rds buf hP a2 a3 ?_ ?_
  · exact run_trans s (run_jump E 606 ret _ _ _ _ (C.byte 606 0x56 (by decide +kernel)) (C.jd ret hjd))
  · rw [hl', new_free P l (by omega) hPb]
    have : ¬ (0xffffffffffffffff < nf P l) := by omega
    have : ¬ (nf P l < P) := by unfold nf; omega
    simp only [*, if_false]
    rfl
  · rw [hl', w1, Rec.wadd_small _ 32 (by omega), Rec.wadd_small _ l (by omega), if_neg (by omega)]

theorem dec_mem_eq (mem : Nat → Nat) (hd o l P : Nat) (ho : cdword E.toEnv.cd hd = o)
    (hl : cdword E.toEnv.cd (4 + o) = l) (hsz : E.cdsize < 2^64) (hb : 4 + o + 32 + l ≤ E.cdsize)
    (hPb : nf P l < 2^64) :
    dec_mem E mem (wadd 4 (cdword E.toEnv.cd hd)) P =
      mstore (writeMem (mstore (mstore mem 64 (nf P l)) P l) (P + 32)
        ((List.range l).map fun i => (E.toEnv.cd ((4 + o + 32) + i)).toNat)) (P + l + 32) 0 := by
  have w1 : wadd 4 (cdword E.toEnv.cd hd) = 4 + o := by rw [ho, Rec.wadd_small 4 o (by omega)]
  unfold dec_mem
  rw [w1, hl, new_free P l (by omega) hPb, Rec.wadd_small P 32 (by unfold nf at hPb; omega),
    Rec.wadd_small P l (by unfold nf at hPb; have := ceil32_ge l; omega),
    Rec.wadd_small (P + l) 32 (by unfold nf at hPb; have := ceil32_ge l; omega),
    Rec.wadd_small (4 + o) 32 (by omega)]

/-- The free pointer after the call. -/
theorem dec_free (mem : Nat → Nat) (hd o l P : Nat) (ho : cdword E.toEnv.cd hd = o)
    (hl : cdword E.toEnv.cd (4 + o) = l) (hsz : E.cdsize < 2^64) (hb : 4 + o + 32 + l ≤ E.cdsize)
    (hPb : nf P l < 2^64) (h96 : 96 ≤ P) :
    wordAt (dec_mem E mem (wadd 4 (cdword E.toEnv.cd hd)) P) 64 = nf P l := by
  rw [dec_mem_eq E mem hd o l P ho hl hsz hb hPb, rd_ne _ _ _ _ (by omega),
    rd_wm _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_same, Nat.mod_eq_of_lt (by omega)]

/-- The length word of the allocated bytes. -/
theorem dec_len (mem : Nat → Nat) (hd o l P : Nat) (ho : cdword E.toEnv.cd hd = o)
    (hl : cdword E.toEnv.cd (4 + o) = l) (hsz : E.cdsize < 2^64) (hb : 4 + o + 32 + l ≤ E.cdsize)
    (hPb : nf P l < 2^64) :
    wordAt (dec_mem E mem (wadd 4 (cdword E.toEnv.cd hd)) P) P = l := by
  rw [dec_mem_eq E mem hd o l P ho hl hsz hb hPb, rd_ne _ _ _ _ (by omega),
    rd_wm _ _ _ _ (by omega), rd_same, Nat.mod_eq_of_lt (by omega)]

/-- Words below the allocation (and off the free-pointer word) are kept. -/
theorem dec_frame (mem : Nat → Nat) (hd o l P a : Nat) (ho : cdword E.toEnv.cd hd = o)
    (hl : cdword E.toEnv.cd (4 + o) = l) (hsz : E.cdsize < 2^64) (hb : 4 + o + 32 + l ≤ E.cdsize)
    (hPb : nf P l < 2^64) (ha : a + 32 ≤ P) (h64 : a + 32 ≤ 64 ∨ 96 ≤ a) :
    wordAt (dec_mem E mem (wadd 4 (cdword E.toEnv.cd hd)) P) a = wordAt mem a := by
  rw [dec_mem_eq E mem hd o l P ho hl hsz hb hPb, rd_ne _ _ _ _ (by omega),
    rd_wm _ _ _ _ (by simp only [List.length_map, List.length_range]; omega), rd_ne _ _ _ _ (by omega),
    rd_ne _ _ _ _ (by omega)]

/-! ### The four decoder calls of verify(bytes,bytes,bytes,bytes) -/

/-- The memory after the four decoder calls: pk at 128, m at P1, signature at P2, ctx at P3. -/
def mem4 (mem : Nat → Nat) (P1 P2 P3 : Nat) : Nat → Nat :=
  dec_mem E (dec_mem E (dec_mem E (dec_mem E (mstore mem 64 128) (wadd 4 (cdword E.toEnv.cd 4)) 128)
    (wadd 4 (cdword E.toEnv.cd 36)) P1) (wadd 4 (cdword E.toEnv.cd 68)) P2) (wadd 4 (cdword E.toEnv.cd 100)) P3

/-- From pc 0 to the fourth return of the decoder (792): the four `bytes memory` arguments are allocated at
    128, P1 = nf 128 pl, P2 = nf P1 ml, P3 = nf P2 sl; the length words of the key handle and of the signature
    are at 128 and P2. -/
theorem verify4_args (po mo so co pl ml sl cl : Nat) (C : LCode E) (A : EAbi4 E po mo so co pl ml sl cl)
    (hsz : E.cdsize < 2^32) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf
      ⟨792, nf (nf (nf 128 pl) ml) sl :: nf 128 pl :: nf (nf 128 pl) ml :: 128 :: 798 :: 816 ::
        wshr 224 (cdword E.toEnv.cd 0) :: S,
        mem4 E mem (nf 128 pl) (nf (nf 128 pl) ml) (nf (nf (nf 128 pl) ml) sl), rds⟩ buf ∧
      wordAt (mem4 E mem (nf 128 pl) (nf (nf 128 pl) ml) (nf (nf (nf 128 pl) ml) sl))
        (nf (nf 128 pl) ml) = sl ∧
      wordAt (mem4 E mem (nf 128 pl) (nf (nf 128 pl) ml) (nf (nf (nf 128 pl) ml) sl)) 128 = pl := by
  have hz := A.size
  have := A.pob; have := A.mob; have := A.sob; have := A.cob
  obtain ⟨a1, _, _, _⟩ := MLDSA.KS.Host.abi_arg E 4 po pl A.hpo A.hpl A.size (by omega)
  obtain ⟨m1, _, _, _⟩ := MLDSA.KS.Host.abi_arg E 36 mo ml A.hmo A.hml A.size (by omega)
  obtain ⟨b1, _, _, _⟩ := MLDSA.KS.Host.abi_arg E 68 so sl A.hso A.hsl A.size (by omega)
  obtain ⟨c1, _, _, _⟩ := MLDSA.KS.Host.abi_arg E 100 co cl A.hco A.hcl A.size (by omega)
  have hP1 := ceil32_le pl
  have hP2 := ceil32_le ml
  have hP3 := ceil32_le sl
  have hP4 := ceil32_le cl
  have g1 := ceil32_ge pl
  have g2 := ceil32_ge ml
  have g3 := ceil32_ge sl
  have b1' : nf 128 pl < 2^64 := by unfold nf; omega
  have b2' : nf (nf 128 pl) ml < 2^64 := by unfold nf; omega
  have b3' : nf (nf (nf 128 pl) ml) sl < 2^64 := by unfold nf; omega
  have b4' : nf (nf (nf (nf 128 pl) ml) sl) cl < 2^64 := by unfold nf; omega
  have r0 := e4A0 E C S mem rds buf (hb_short _ (by have := A.head; omega)) (hb_nsel _ _ _ A.sel (by decide))
    (hb_sel _ _ A.sel) A.value (hb_head _ 128 (by decide) (by have := A.head; omega) hz) a1
  have d0 := dec_call E C 4 po pl 686 (wshr 224 (cdword E.toEnv.cd 0)) 128 S (mstore mem 64 128) rds buf A.hpo A.hpl hz (by omega) (rd_same _ _ _)
    b1' (by decide)
  have f1 := dec_free E (mstore mem 64 128) 4 po pl 128 A.hpo A.hpl hz (by omega) b1' (by decide)
  have r1 := e4A1 E C 128 (wshr 224 (cdword E.toEnv.cd 0)) S
    (dec_mem E (mstore mem 64 128) (wadd 4 (cdword E.toEnv.cd 4)) 128) rds buf m1
  have d1 := dec_call E C 36 mo ml 718 128 _ (wshr 224 (cdword E.toEnv.cd 0) :: S) _ rds buf A.hmo A.hml hz
    (by omega) f1 b2' (by decide)
  have f2 := dec_free E (dec_mem E (mstore mem 64 128) (wadd 4 (cdword E.toEnv.cd 4)) 128) 36 mo ml (nf 128 pl) A.hmo A.hml hz (by omega) b2' (by unfold nf; omega)
  have r2 := e4A2 E C (nf 128 pl) 128 (wshr 224 (cdword E.toEnv.cd 0)) S
    (dec_mem E (dec_mem E (mstore mem 64 128) (wadd 4 (cdword E.toEnv.cd 4)) 128) (wadd 4 (cdword E.toEnv.cd 36))
      (nf 128 pl)) rds buf b1
  have d2 := dec_call E C 68 so sl 751 128 _ (nf 128 pl :: wshr 224 (cdword E.toEnv.cd 0) :: S) _ rds buf A.hso
    A.hsl hz (by omega) f2 b3' (by decide)
  have f3 := dec_free E (dec_mem E (dec_mem E (mstore mem 64 128) (wadd 4 (cdword E.toEnv.cd 4)) 128) (wadd 4 (cdword E.toEnv.cd 36))
      (nf 128 pl)) 68 so sl (nf (nf 128 pl) ml) A.hso A.hsl hz (by omega) b3' (by unfold nf; omega)
  have r3 := e4A3 E C (nf (nf 128 pl) ml) 128 (nf 128 pl) (wshr 224 (cdword E.toEnv.cd 0)) S
    (dec_mem E (dec_mem E (dec_mem E (mstore mem 64 128) (wadd 4 (cdword E.toEnv.cd 4)) 128)
      (wadd 4 (cdword E.toEnv.cd 36)) (nf 128 pl)) (wadd 4 (cdword E.toEnv.cd 68)) (nf (nf 128 pl) ml)) rds buf c1
  have d3 := dec_call E C 100 co cl 792 (nf 128 pl) _
    (nf (nf 128 pl) ml :: 128 :: 798 :: 816 :: wshr 224 (cdword E.toEnv.cd 0) :: S) _
    rds buf A.hco A.hcl hz (by omega) f3 b4' (by decide)
  refine ⟨run_trans r0 (run_trans d0 (run_trans r1 (run_trans d1 (run_trans r2 (run_trans d2 (run_trans r3 d3)))))),
    ?_, ?_⟩
  · unfold mem4
    rw [dec_frame E _ 100 co cl _ _ A.hco A.hcl hz (by omega) b4' (by unfold nf; omega) (by unfold nf; omega)]
    exact dec_len E _ 68 so sl _ A.hso A.hsl hz (by omega) b3'
  · unfold mem4
    rw [dec_frame E _ 100 co cl _ 128 A.hco A.hcl hz (by omega) b4' (by unfold nf; omega) (by omega),
      dec_frame E _ 68 so sl _ 128 A.hso A.hsl hz (by omega) b3' (by unfold nf; omega) (by omega),
      dec_frame E _ 36 mo ml _ 128 A.hmo A.hml hz (by omega) b2' (by unfold nf; omega) (by omega)]
    exact dec_len E (mstore mem 64 128) 4 po pl 128 A.hpo A.hpl hz (by omega) b1'

/-! ### The reject paths -/

variable (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)

/-- **verify(bytes,bytes,bytes,bytes), signature length ≠ 2420**: revert ("invalid signature length"). -/
theorem verify4_badsig (po mo so co pl ml sl cl : Nat) (C : LCode E) (A : EAbi4 E po mo so co pl ml sl cl)
    (hsz : E.cdsize < 2^32) (hs : sl ≠ 2420) : ∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d) := by
  obtain ⟨r, hsl, _⟩ := verify4_args E po mo so co pl ml sl cl C A hsz S mem rds buf
  exact ⟨_, run_end r (e4Len E C _ _ _ _ _ S _ rds buf (by rw [hsl, if_neg hs]; decide))⟩

/-- **verify(bytes,bytes,bytes,bytes), a 2420-byte signature, key handle length ≠ 20**: revert ("invalid public
    key length"). -/
theorem verify4_badpk (po mo so co pl ml sl cl : Nat) (C : LCode E) (A : EAbi4 E po mo so co pl ml sl cl)
    (hsz : E.cdsize < 2^32) (hs : sl = 2420) (hp : pl ≠ 20) : ∃ d, RunEnd E ⟨0, S, mem, rds⟩ buf (.rev d) := by
  obtain ⟨r, hsl, hpl⟩ := verify4_args E po mo so co pl ml sl cl C A hsz S mem rds buf
  exact ⟨_, run_end r (e4Pk E C _ _ _ _ _ S _ rds buf (by rw [hsl, if_pos hs]; decide)
    (by rw [hpl, if_neg hp]; decide))⟩

/-- **verify(bytes,bytes32,bytes), signature length ≠ 2420**: the frame returns 0xffffffff‖0^28. -/
theorem verify3_badsig (po so pl sl : Nat) (C : LCode E) (A : EAbi3 E po so pl sl) (hs : sl ≠ 2420) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes (0xffffffff * 2^224))) := by
  have hz := A.size
  have := A.sob
  have := A.pob
  obtain ⟨a1, a2, a3, a4⟩ := MLDSA.KS.Host.abi_arg E 4 po pl A.hpo A.hpl A.size (by have := A.pob; omega)
  obtain ⟨b1, b2, b3, b4⟩ := MLDSA.KS.Host.abi_arg E 68 so sl A.hso A.hsl A.size (by have := A.sob; omega)
  have r := e3Len E C S mem rds buf (hb_short _ (by have := A.head; omega)) (hb_sel _ _ A.sel) A.value
    (hb_head _ 96 (by decide) (by have := A.head; omega) hz) a1 a2 a3 a4 b1 b2 b3 b4
    (by rw [A.hso, Rec.wadd_small 4 so (by omega), A.hsl]
        exact wsub_ne _ _ (by have := A.sob; omega) (by decide) hs)
  rwa [read_word _ _ _ (by decide)] at r

/-- **verify(bytes,bytes32,bytes), a 2420-byte signature, key handle length ≠ 20**: the frame returns
    0xffffffff‖0^28 (no revert, unlike ZKNOX_ethdilithium). -/
theorem verify3_badpk (po so pl sl : Nat) (C : LCode E) (A : EAbi3 E po so pl sl) (hs : sl = 2420) (hp : pl ≠ 20) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes (0xffffffff * 2^224))) := by
  have hz := A.size
  have := A.sob
  have := A.pob
  obtain ⟨a1, a2, a3, a4⟩ := MLDSA.KS.Host.abi_arg E 4 po pl A.hpo A.hpl A.size (by have := A.pob; omega)
  obtain ⟨b1, b2, b3, b4⟩ := MLDSA.KS.Host.abi_arg E 68 so sl A.hso A.hsl A.size (by have := A.sob; omega)
  have r := e3Pk E C S mem rds buf (hb_short _ (by have := A.head; omega)) (hb_sel _ _ A.sel) A.value
    (hb_head _ 96 (by decide) (by have := A.head; omega) hz) a1 a2 a3 a4 b1 b2 b3 b4
    (by rw [A.hso, Rec.wadd_small 4 so (by omega), A.hsl, hs]; rfl)
    (by rw [A.hpo, Rec.wadd_small 4 po (by omega), A.hpl]
        exact wsub_ne _ _ (by decide) (by have := A.pob; omega) (Ne.symm hp))
  rwa [read_word _ _ _ (by decide)] at r

/-- Calldata shorter than 4 bytes: revert with empty data. -/
theorem short_reverts (C : LCode E) (h : E.cdsize < 4) : RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  have r := eShort E C S mem rds buf (by rw [if_pos h]; rfl)
  simpa [readMem] using r

/-- A selector of no function (not verify ×2, not setKey): revert with empty data. -/
theorem badsel_reverts (C : LCode E) (h4 : 4 ≤ E.cdsize) (h3 : MLDSA.KS.Dec.selector E.toEnv.cd ≠ 0x24ad318)
    (h4' : MLDSA.KS.Dec.selector E.toEnv.cd ≠ 0x67874cf) (hk : MLDSA.KS.Dec.selector E.toEnv.cd ≠ 0x218ebfa3) :
    RunEnd E ⟨0, S, mem, rds⟩ buf (.rev []) := by
  unfold MLDSA.KS.Dec.selector at h3 h4' hk
  have r := eSel E C S mem rds buf (hb_short _ h4) (by rw [if_neg (Ne.symm h3)]) (by rw [if_neg (Ne.symm h4')])
    (by rw [if_neg (Ne.symm hk)])
  simpa [readMem] using r

end L22f
