/- SPDX-License-Identifier: MIT
   L20f: the key read of `verify(bytes,bytes,bytes,bytes)` of ZKNOX_ethdilithium and the context check after it,
   in the frame model Evm6 (L20f/Evm6.lean).

   `readPubKeyPacked(pointer)` (src/ZKNOX_dilithium_core_packed.sol) takes EXTCODESIZE of the pointer, copies
   its code from byte 1 on with EXTCODECOPY and walks the ABI encoding of the key blob (three offsets, the
   4 × 4 polynomials of Â, tr, the 4 polynomials of t̂), checking each offset and length; only then does
   `verify` test `ctx.length > 255`. `verify4_ctx`: for a well-formed call (`EAbi4`, L19f) with a 2420-byte
   signature, a 20-byte key handle whose account holds `0x00 ‖ keyBlob key` (what `setKey` stores, L19f
   `sstore2_code`) and a context of more than 255 bytes, the frame reverts. The run is the generated pieces
   `e4Ctx0` (pc 0 → EXTCODESIZE, Evm4) and `e4Ctx1` (after EXTCODESIZE → REVERT, Evm4, with the code words that
   the walk reads as hypotheses), joined by EXTCODESIZE (`run6_extsize`); the code words come from the layout
   of the blob (`kw<o>`, L20f/KeyWords.lean). `verify4_ctx_spec`: the specification answers `false` there. -/
import L20f.Paths
import L20f.KeyWords
import L20f.Evm6
import L19f.Reject
set_option autoImplicit false

namespace L20f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA

/-- The SSTORE2 pointer of the key handle `pk` of a call whose first argument is at offset `po`:
    `shr(96, calldataload(pk.offset))`. -/
def keyPtr (E : Env3) (po : Nat) : Nat := wshr 96 (cdword E.toEnv.cd (4 + po + 32))

/-- The account of the key handle holds `0x00 ‖ keyBlob key`: its size and its bytes. -/
structure KeyCode (X : Env6) (ptr : Nat) (key : Key) : Prop where
  tr : key.tr.length = 64
  size : X.xs ptr = 22401
  code : ∀ j, X.E.extcode ptr j = (0 :: keyBlob key).getD j 0

theorem keyBlob_length (key : Key) (htr : key.tr.length = 64) : (keyBlob key).length = 22400 := by
  rw [keyBlob_eq]
  unfold enc3
  simp only [List.length_append, wbytes_length]
  rw [encBytes_len _ (by rw [enc1_len, aE_len]), enc1_len, aE_len, encBytes_len _ (by rw [List.length_map, htr]),
    List.length_map, htr, encBytes_len _ (by rw [enc1_len, tE_len]), enc1_len, tE_len]

/-- **Non-vacuity of `KeyCode`**: the frame whose accounts all hold `0x00 ‖ keyBlob key`, with their sizes. -/
def keyFrame (E : Env3) (key : Key) : Env6 where
  E := { E with extcode := fun _ j => (0 :: keyBlob key).getD j 0 }
  xs := fun _ => (0 :: keyBlob key).length
  keccak := fun _ => 0
  create := fun _ _ => none

theorem keyCode_keyFrame (E : Env3) (key : Key) (htr : key.tr.length = 64) (ptr : Nat) :
    KeyCode (keyFrame E key) ptr key :=
  ⟨htr, by show (0 :: keyBlob key).length = 22401; rw [List.length_cons, keyBlob_length key htr], fun _ => rfl⟩

theorem run6_extsize_eq (X : Env6) (pc pc' : Nat) (hpc : pc + 1 = pc') (a v : Nat) (hv : X.xs a = v) (st : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (h : X.E.toEnv.code pc = 0x3b) :
    Run6 X ⟨pc, a :: st, mem, rds⟩ buf ⟨pc', v :: st, mem, rds⟩ buf := by
  rw [← hv]
  exact run6_extsize X pc pc' hpc a st mem rds buf h

variable (X : Env6) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)

/-- **verify(bytes,bytes,bytes,bytes), context longer than 255 bytes**: with a 2420-byte signature and a 20-byte
    key handle whose account holds a key blob, the frame reverts (after reading the key). -/
theorem verify4_ctx (po mo so co pl ml sl cl : Nat) (C : ECode X.E) (A : EAbi4 X.E po mo so co pl ml sl cl)
    (hs : sl = 2420) (hp : pl = 20) (hc : 255 < cl) (key : Key) (K : KeyCode X (keyPtr X.E po) key) :
    ∃ d, RunEnd6 X ⟨0, S, mem, rds⟩ buf (.rev d) := by
  have hz := A.size
  have := A.sob
  have := A.pob
  have := A.cob
  obtain ⟨a1, a2, a3, a4⟩ := MLDSA.KS.Host.abi_arg X.E 4 po pl A.hpo A.hpl A.size (by have := A.pob; omega)
  obtain ⟨m1, m2, m3, m4⟩ := MLDSA.KS.Host.abi_arg X.E 36 mo ml A.hmo A.hml A.size (by have := A.mob; omega)
  obtain ⟨b1, b2, b3, b4⟩ := MLDSA.KS.Host.abi_arg X.E 68 so sl A.hso A.hsl A.size (by have := A.sob; omega)
  obtain ⟨c1, c2, c3, c4⟩ := MLDSA.KS.Host.abi_arg X.E 100 co cl A.hco A.hcl A.size (by have := A.cob; omega)
  have r0 := e4Ctx0 X.E C S mem rds buf (hb_short _ (by have := A.head; omega)) (hb_nsel _ _ _ A.sel (by decide))
    (hb_sel _ _ A.sel) A.value (hb_head _ 128 (by decide) (by have := A.head; omega) hz)
    a1 a2 a3 a4 m1 m2 m3 m4 b1 b2 b3 b4 c1 c2 c3 c4
    (by rw [A.hso, Rec.wadd_small 4 so (by omega), A.hsl, hs]; rfl)
    (by rw [A.hpo, Rec.wadd_small 4 po (by omega), A.hpl, hp]; rfl)
  have hptr : wshr 96 (cdword X.E.toEnv.cd (wadd (wadd 4 (cdword X.E.toEnv.cd 4)) 32)) = keyPtr X.E po := by
    rw [A.hpo, Rec.wadd_small 4 po (by omega), Rec.wadd_small (4 + po) 32 (by omega)]
    rfl
  have hcl : cdword X.E.toEnv.cd (wadd 4 (cdword X.E.toEnv.cd 100)) = cl := by
    rw [A.hco, Rec.wadd_small 4 co (by omega), A.hcl]
  have hcode := K.code
  have hxs := K.size
  rw [← hptr] at hcode hxs
  have g := K.tr
  refine ⟨_, run6_end (run6_trans (run6_of_run X r0)
    (run6_extsize_eq X 2050 2051 rfl _ _ hxs _ _ rds buf (C.byte 2050 0x3b (by decide +kernel)))) (end6_of_end X (by simp) (e4Ctx1 X.E C _ _ _ _ _ _ _ _ S _ rds buf
    (kw1 _ key g hcode) (kw33 _ key g hcode) (kw65 _ key g hcode) (kw129 _ key g hcode) (kw161 _ key g hcode)
    (kw193 _ key g hcode) (kw225 _ key g hcode) (kw257 _ key g hcode) (kw289 _ key g hcode) (kw321 _ key g hcode)
    (kw353 _ key g hcode) (kw385 _ key g hcode) (kw417 _ key g hcode) (kw449 _ key g hcode) (kw481 _ key g hcode)
    (kw1537 _ key g hcode) (kw2593 _ key g hcode) (kw3649 _ key g hcode) (kw4705 _ key g hcode)
    (kw4737 _ key g hcode) (kw4769 _ key g hcode) (kw4801 _ key g hcode) (kw4833 _ key g hcode)
    (kw4865 _ key g hcode) (kw5921 _ key g hcode) (kw6977 _ key g hcode) (kw8033 _ key g hcode)
    (kw9089 _ key g hcode) (kw9121 _ key g hcode) (kw9153 _ key g hcode) (kw9185 _ key g hcode)
    (kw9217 _ key g hcode) (kw9249 _ key g hcode) (kw10305 _ key g hcode) (kw11361 _ key g hcode)
    (kw12417 _ key g hcode) (kw13473 _ key g hcode) (kw13505 _ key g hcode) (kw13537 _ key g hcode)
    (kw13569 _ key g hcode) (kw13601 _ key g hcode) (kw13633 _ key g hcode) (kw14689 _ key g hcode)
    (kw15745 _ key g hcode) (kw16801 _ key g hcode) (kw17857 _ key g hcode) (kw17985 _ key g hcode)
    (kw18017 _ key g hcode) (kw18049 _ key g hcode) (kw18081 _ key g hcode) (kw18113 _ key g hcode)
    (kw18145 _ key g hcode) (kw18177 _ key g hcode) (kw19233 _ key g hcode) (kw20289 _ key g hcode)
    (kw21345 _ key g hcode) ?_ ?_))⟩
  · rw [rd_ne _ _ _ _ (by decide), rd_ne _ _ _ _ (by decide), rd_ne _ _ _ _ (by decide), rd_same]
  · rw [hcl, if_pos hc]
    decide

/-- The specification on the same inputs: on a context of more than 255 bytes neither the ETH verification nor
    FIPS 204 gives a verdict (Verify is `none`: an error, not an accepted signature), whatever the key, message,
    signature and Keccak function; the contract reverts. -/
theorem verify4_ctx_spec (po mo so co pl ml sl cl : Nat) (C : ECode X.E) (A : EAbi4 X.E po mo so co pl ml sl cl)
    (hs : sl = 2420) (hp : pl = 20) (key : Key) (K : KeyCode X (keyPtr X.E po) key)
    (kec : List Nat → Nat) (pk M sig ctx : Bytes) (hctx : ctx.length = cl) (hc : 255 < cl) :
    (∃ d, RunEnd6 X ⟨0, S, mem, rds⟩ buf (.rev d)) ∧
      ∀ b, ¬ EthMLDSA.Verdict .l44 kec pk M sig ctx b ∧ ¬ FIPS204.Verdict .l44 pk M sig ctx b :=
  ⟨verify4_ctx X S mem rds buf po mo so co pl ml sl cl C A hs hp hc key K,
    EthMLDSA.same_reject_ctx .l44 kec pk M sig ctx (by omega)⟩

end L20f
