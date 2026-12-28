#!/usr/bin/env python3
"""L5k: writes L5k/Decode87.lean (the decode stage of DFQ87X2; proof text produced with loops over the
   seven polynomial calls). --check compares the output with the committed file.
   Run from the root of the repository."""
import sys
# writes L5k/Decode87.lean (hand-written proof text, produced with loops)
N = 7
OUTA = [0xe60 + 0x800 * j for j in range(7)]      # output address of poly j
MSA = [0x2fa0 + 640 * j for j in range(7)]         # selector mstore of poly j
INA = [0x2fbc + 640 * j for j in range(7)]         # input address of poly j
L = []
A = L.append
A('''/- SPDX-License-Identifier: MIT
   The decode stage of the host of DFQ87X2 (`decode` of tail/DFQ87X2.sol, bytes [21637, 22097) of the
   runtime with the marker test at [21599, 21637)): the eight calls of the forward kernel (port of
   L5f/H44Decode.lean).

   The host copies the hint section of the signature (its last 115 bytes, from byte 4512) to 3424, puts
   the selector word in front and calls the kernel on these 115 bytes (`kHint87`); then it copies the
   first 4,544 bytes of the signature to 12160 and calls the kernel on each of the seven polynomials of
   the response behind the four selector bytes (`kPoly87`, 644 bytes). A call returns 256 or 2,048 bytes,
   or the 32-byte word 1 when the kernel rejects its input.

   The hint decoder of the kernel (runtime [12514, 15507)) is proved by lot L5i in parallel; its
   correctness enters here as the hypothesis `Hint87Spec`, in the shape of `L5e.dfq44x2_hints_noble`.

   decode_reject87: when the hint section or one polynomial is rejected, the frame returns the failure
   word 0xffffffff, left aligned.
   decode_accept87: otherwise the stage reaches 22097 with the eight mask words at 3424, the seven forward
   blocks at 3680 + 2048 j, the 64 bytes of c̃ at 18048 behind their length word at 18016, and the rest of
   the memory unchanged outside [64, 96) and [3424, 18112). -/
import L5k.Entry87
import MLDSA.KS.Host.Decode
import L5g.Resp87
import L5g.Draw87

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (FAILW rm_of_getD getD_range_map map_lt cdc_lt take_lt wordBytes_length wordBytes_getD rm_mstore
  wordAt_wb bt_idx cd_idx sel_bytes cdOfL_out fail_ret marker)
open MLDSA.KS.Dec (bt selector zcoef)
open MLDSA.KS.L5g (ZRange87 Disp87 Kern87)

/-- The 75 index bytes of the hint section in the calldata of the hint call. -/
def idxOf87 (cd : Nat → UInt8) : List UInt8 := Hint.slice cd 32 75

/-- The eight running counts. -/
def cntOf87 (cd : Nat → UInt8) : List UInt8 := Hint.slice cd 107 8

/-- The correctness of the hint decoder of the forward kernel of DFQ87X2, called with the selector and
    115 bytes of calldata (32 bytes of selector word, then the 83 bytes of the hint section): if Noble's
    hint decoder accepts the section, the call returns 256 bytes whose word r carries the hint bits of
    row r; otherwise it returns the word 1. This is the statement of `L5e.dfq44x2_hints_noble` at level
    .l87 (eight rows, ω = 75); the hint decoder is lot L5i's, so it is a hypothesis here. The calldata
    is zero past its end (an extra antecedent, which a call of the contract by itself satisfies). -/
def Hint87Spec : Prop :=
  ∀ (E : Env3), Disp87 E → Kern87 E.toEnv → (∀ p, p ∈ hint87JD → E.toEnv.jd p = true) →
    selector E.toEnv.cd = 0xface6501 → E.cdsize = 115 → (∀ i, 115 ≤ i → E.toEnv.cd i = 0) →
    ∀ (mem : Nat → Nat) (rds : Nat),
      (∀ h, hintsNoble .l87 (idxOf87 E.toEnv.cd) (cntOf87 E.toEnv.cd) = some h →
        ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 256 ∧
          ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
      (hintsNoble .l87 (idxOf87 E.toEnv.cd) (cntOf87 E.toEnv.cd) = none →
        ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m'))

/-- The code of the forward kernel in a call frame: dispatch, kernel bytes and the jump destinations
    of the response, draw and hint paths, at their places in the runtime of DFQ87X2. -/
structure KernelCode87 (E : Env3) : Prop where
  disp : Disp87 E
  kern : Kern87 E.toEnv
  rj : E.toEnv.jd 11003 = true
  dj : E.toEnv.jd 11041 = true
  hd : ∀ p, p ∈ hint87JD → E.toEnv.jd p = true

/-- The calls of the contract by itself. `callee K` is the frame of a call with calldata K: it runs
    the code of the kernel, and a call of `fw` returns the bytes that a run of this frame returns. -/
structure SelfCall87 (E : Env3) (fw : Nat) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, KernelCode87 (callee K)
  ret : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call fw K = some B ∧ ∀ v ∈ B, v < 256

/-- The selector word of a kernel call. -/
abbrev SELW : Nat := 0xface650100000000000000000000000000000000000000000000000000000000

/-- The calldata of the hint call: the selector word, then the 83 bytes of the hint section, which
    starts at byte 4544 of the signature. `sg` is the calldata offset of the signature. -/
def kHint87 (cd : Nat → UInt8) (sg : Nat) : List Nat :=
  (List.range 115).map fun i => if i < 32 then bt i SELW else (cd (sg + 4512 + i)).toNat

/-- The calldata of the call for polynomial j of the response: the four selector bytes, then its 640
    bytes, which start at byte 64 + 640 j of the signature. -/
def kPoly87 (cd : Nat → UInt8) (sg j : Nat) : List Nat :=
  (List.range 644).map fun i => if i < 4 then bt (28 + i) 0xface6501 else (cd (sg + 60 + 640 * j + i)).toNat

theorem kHint87_len (cd : Nat → UInt8) (sg : Nat) : (kHint87 cd sg).length = 115 := by simp [kHint87]

theorem kPoly87_len (cd : Nat → UInt8) (sg j : Nat) : (kPoly87 cd sg j).length = 644 := by simp [kPoly87]

theorem kHint87_lt (cd : Nat → UInt8) (sg : Nat) : ∀ v ∈ kHint87 cd sg, v < 256 := by
  apply map_lt
  intro i
  split
  · exact Rec.bt_lt _ _
  · exact UInt8.toNat_lt _

theorem kPoly87_lt (cd : Nat → UInt8) (sg j : Nat) : ∀ v ∈ kPoly87 cd sg j, v < 256 := by
  apply map_lt
  intro i
  split
  · exact Rec.bt_lt _ _
  · exact UInt8.toNat_lt _

theorem kHint87_sel (cd : Nat → UInt8) (sg : Nat) : selector (cdOfL (kHint87 cd sg)) = 0xface6501 := by
  have e : cdword (cdOfL (kHint87 cd sg)) 0 = SELW := by
    show wordAt (fun a => (cdOfL (kHint87 cd sg) a).toNat) 0 = SELW
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    show (cdOfL (kHint87 cd sg) (0 + j)).toNat = _
    rw [Nat.zero_add, Rec.cdOfL_toNat _ (kHint87_lt cd sg)]
    unfold kHint87
    rw [getD_range_map 115 _ j (by omega), if_pos hj]
  show wshr 224 (cdword (cdOfL (kHint87 cd sg)) 0) = 0xface6501
  rw [e]
  decide

theorem kPoly87_sel (cd : Nat → UInt8) (sg j : Nat) : selector (cdOfL (kPoly87 cd sg j)) = 0xface6501 := by
  show wshr 224 (wordAt (fun a => (cdOfL (kPoly87 cd sg j) a).toNat) 0) = 0xface6501
  rw [sel_bytes _ (fun x => UInt8.toNat_lt _)]
  have e : wordN 4 (fun a => (cdOfL (kPoly87 cd sg j) a).toNat) 0 = wordN 4 (fun i => bt (28 + i) 0xface6501) 0 := by
    apply wordN_congr
    intro i hi
    show (cdOfL (kPoly87 cd sg j) (0 + i)).toNat = bt (28 + (0 + i)) 0xface6501
    rw [Nat.zero_add, Rec.cdOfL_toNat _ (kPoly87_lt cd sg j)]
    unfold kPoly87
    rw [getD_range_map 644 _ i (by omega), if_pos hi]
  rw [e]
  decide

/-- The call of the kernel on the hint section. -/
theorem call_hint87 (HS : Hint87Spec) (E : Env3) (fw : Nat) (callee : List Nat → Env3) (SC : SelfCall87 E fw callee)
    (sg : Nat) :
    (∀ h, hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = some h →
      ∃ B, E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B ∧ B.length = 256 ∧ (∀ v ∈ B, v < 256) ∧
        ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = none →
      E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some (wordBytes 1)) := by
  have K := SC.code (kHint87 E.toEnv.cd sg)
  obtain ⟨r1, r2⟩ := HS (callee (kHint87 E.toEnv.cd sg)) K.disp K.kern K.hd
    (by rw [SC.cd]; exact kHint87_sel _ _) (by rw [SC.size]; exact kHint87_len _ _)
    (fun i hi => by rw [SC.cd]; exact cdOfL_out _ i (by rw [kHint87_len]; exact hi)) (fun _ => 0) 0
  rw [SC.cd] at r1 r2
  constructor
  · intro h hh
    obtain ⟨B, ⟨m', hB⟩, hl, hbits⟩ := r1 h hh
    obtain ⟨c, hb⟩ := SC.ret _ B m' hB
    exact ⟨B, c, hl, hb, hbits⟩
  · intro hn
    obtain ⟨m', hB⟩ := r2 hn
    exact (SC.ret _ _ m' hB).1

/-- The call of the kernel on polynomial j of the response. -/
theorem call_poly87 (E : Env3) (fw : Nat) (callee : List Nat → Env3) (SC : SelfCall87 E fw callee) (sg j : Nat) :
    (ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j)) →
      ∃ B, E.toEnv.call fw (kPoly87 E.toEnv.cd sg j) = some B ∧ BlockOK (zcoef (cdOfL (kPoly87 E.toEnv.cd sg j))) B ∧
        ∀ v ∈ B, v < 256) ∧
    (¬ ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j)) → E.toEnv.call fw (kPoly87 E.toEnv.cd sg j) = some (wordBytes 1)) := by
  have K := SC.code (kPoly87 E.toEnv.cd sg j)
  obtain ⟨r1, r2⟩ := L5g.dfq87x2_response (callee (kPoly87 E.toEnv.cd sg j)) K.disp K.kern K.rj
    (by rw [SC.cd]; exact kPoly87_sel _ _ _) (by rw [SC.size]; exact kPoly87_len _ _ _)
    (fun i hi => by rw [SC.cd]; exact cdOfL_out _ i (by rw [kPoly87_len]; exact hi)) (fun _ => 0) 0
  rw [SC.cd] at r1 r2
  constructor
  · intro hz
    obtain ⟨B, m', hB, hok⟩ := r1 hz
    obtain ⟨c, hb⟩ := SC.ret _ B m' hB
    exact ⟨B, c, hok, hb⟩
  · intro hz
    obtain ⟨m', hB⟩ := r2 hz
    exact (SC.ret _ _ m' hB).1

/-! The memory before each call, as the writes of the path. -/

abbrev cdc (E : Env3) (n off : Nat) : List Nat := (List.range n).map fun i => (E.toEnv.cd (off + i)).toNat

abbrev d0 (E : Env3) (sg : Nat) (mem : Nat → Nat) : Nat → Nat :=
  mstore (writeMem mem 0xd60 (cdc E 115 (wadd sg 0x11a0))) 0xd60 SELW
abbrev d1 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 : List Nat) : Nat → Nat :=
  mstore (writeMem (writeMem (d0 E sg mem) 0xd60 (o0.take 256)) 0x2f80 (cdc E 0x11c0 sg)) 0x2fa0 0xface6501
''')
def outs(k):
    return " ".join(f"o{i}" for i in range(k))
for j in range(2, 8):
    A(f"abbrev d{j} (E : Env3) (sg : Nat) (mem : Nat → Nat) ({outs(j)} : List Nat) : Nat → Nat :=")
    A(f"  mstore (writeMem (d{j-1} E sg mem {outs(j-1)}) {hex(OUTA[j-2])} (o{j-1}.take 0x800)) {hex(MSA[j-1])} 0xface6501")
A("abbrev d8 (E : Env3) (sg : Nat) (mem : Nat → Nat) (o0 o1 o2 o3 o4 o5 o6 o7 : List Nat) : Nat → Nat :=")
A("  mstore (writeMem (mstore (writeMem (d7 E sg mem o0 o1 o2 o3 o4 o5 o6) 0x3e60 (o7.take 0x800)) 64 0x8fa0) 0x4680")
A("    (cdc E 64 sg)) 0x4660 64")
A('''
/-- Closes a read of calldata bytes or selector bytes up to the arithmetic of the index. -/
macro "idx87" : tactic => `(tactic| first | exact bt_idx _ _ _ (by omega) | exact cd_idx _ _ _ (by omega))

/-- The input of the hint call. -/
theorem in0 (E : Env3) (sg : Nat) (hsg : sg < 2^64) (mem : Nat → Nat) :
    readMem (d0 E sg mem) 0xd60 115 = kHint87 E.toEnv.cd sg := by
  apply rm_of_getD _ _ _ _ (kHint87_len _ _)
  intro i hi
  unfold kHint87
  rw [getD_range_map 115 _ i hi]
  simp only [d0, cdc]
  by_cases h : i < 32
  · rw [if_pos h]; memr
  · rw [if_neg h, Rec.wadd_small sg 0x11a0 (by omega)]; memr
''')
for j in range(1, 8):
    ds = ", ".join(f"d{k}" for k in range(j, 0, -1))
    A(f"theorem in{j} (E : Env3) (sg : Nat) (mem : Nat → Nat) ({outs(j)} : List Nat) :")
    A(f"    readMem (d{j} E sg mem {outs(j)}) {hex(INA[j-1])} 644 = kPoly87 E.toEnv.cd sg {j-1} := by")
    A(f"  apply rm_of_getD _ _ _ _ (kPoly87_len _ _ _)")
    A(f"  intro i hi")
    A(f"  unfold kPoly87")
    A(f"  rw [getD_range_map 644 _ i hi]")
    A(f"  simp only [{ds}, cdc]")
    A(f"  by_cases h : i < 4")
    A(f"  · rw [if_pos h]; memr; idx87")
    A(f"  · rw [if_neg h]; memr; idx87")
    A("")
A('''/-! The paths, on the inputs and outputs of the calls. -/

/-- The stack at the decode stage. -/
abbrev dstk (sg fw y2 y3 y4 y5 : Nat) (S : List Nat) : List Nat :=
  sg :: fw :: 0x5651 :: y2 :: y3 :: y4 :: 953 :: 0xfdb52ce7 :: y5 :: S
''')
def callarg(j):
    # the argument for call j (0 = hint) inside a piece application
    if j == 0:
        return "(by show E.toEnv.call fw (readMem (d0 E sg mem) 0xd60 115) = _; rw [in0 E sg hsg mem]; exact c0)"
    return (f"(by show E.toEnv.call fw (readMem (d{j} E sg mem {' '.join('B'+str(i) for i in range(j))}) {hex(INA[j-1])} 644) = _; "
            f"rw [in{j} E sg mem {' '.join('B'+str(i) for i in range(j))}]; exact c{j})")
def callargR(j):
    return callarg(j).replace(f"exact c{j})", "exact cr)")
HYP = ["(c0 : E.toEnv.call fw (kHint87 E.toEnv.cd sg) = some B0) (l0 : B0.length = 256)"] + \
      [f"(c{j} : E.toEnv.call fw (kPoly87 E.toEnv.cd sg {j-1}) = some B{j}) (l{j} : B{j}.length = 2048)" for j in range(1, 8)]
for k in range(8):
    Bs = " ".join(f"B{i}" for i in range(k))
    A(f"theorem rej{k} (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)")
    A(f"    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)" +
      (f" ({Bs} : List Nat)" if k else ""))
    for j in range(k):
        A("    " + HYP[j])
    tgt = "(kHint87 E.toEnv.cd sg)" if k == 0 else f"(kPoly87 E.toEnv.cd sg {k-1})"
    A(f"    (cr : E.toEnv.call fw {tgt} = some (wordBytes 1)) :")
    A(f"    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by")
    A(f"  have r := pReject{k} E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf {Bs} (wordBytes 1)")
    for j in range(k):
        A(f"    {callarg(j)} (by rw [l{j}]; decide)")
    A(f"    {callargR(k)}")
    A(f"    (by decide) (by decide) (by decide) (marker _)")
    A(f"  rw [fail_ret] at r")
    A(f"  exact r")
    A("")
Bs8 = " ".join(f"B{i}" for i in range(8))
A(f"/-- The eight calls accepted: the path to 22097. -/")
A(f"theorem decode_path87 (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T) (sg : Nat)")
A(f"    (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)")
A(f"    ({Bs8} : List Nat)")
for j in range(8):
    A("    " + HYP[j] + (" :" if j == 7 else ""))
A(f"    Run E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf")
A(f"      ⟨22097, 0x4660 :: y2 :: y3 :: y4 :: 953 :: 0xfdb52ce7 :: y5 :: S, d8 E sg mem {Bs8}, 2048⟩ B7 := by")
A(f"  have r := pDecode E impl helper hash fw T C sg fw y2 y3 y4 y5 S mem rds buf {Bs8}")
for j in range(8):
    A(f"    {callarg(j)} (by rw [l{j}]; decide)")
A(f"  rw [l7] at r")
A(f"  exact r")
A("")
A('''/-! The memory after the eight calls. -/

attribute [local irreducible] mstore writeMem readMem
''')
A(f"theorem d8_lt (E : Env3) (sg : Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) ({Bs8} : List Nat)")
A("    " + " ".join(f"(b{i} : ∀ v ∈ B{i}, v < 256)" for i in range(4)))
A("    " + " ".join(f"(b{i} : ∀ v ∈ B{i}, v < 256)" for i in range(4, 8)) + f" : ∀ a, d8 E sg mem {Bs8} a < 256 := by")
A("  simp only [d8, d7, d6, d5, d4, d3, d2, d1, d0, cdc]")
A('''  repeat (first
    | exact hmem
    | apply Rec.mstore_lt
    | apply Rec.wm_lt
    | apply cdc_lt
    | (apply take_lt; assumption))
''')
A(f"/-- The free pointer after the decode stage: the decode reserves its arena up to 0x8fa0. -/")
A(f"theorem d8_fp (E : Env3) (sg : Nat) (mem : Nat → Nat) ({Bs8} : List Nat) :")
A(f"    wordAt (d8 E sg mem {Bs8}) 64 = 0x8fa0 := by")
A('''  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  simp only [d8]
  memr
''')
A(f"/-- The length word of c̃, 64, is at 18016. -/")
A(f"theorem d8_len (E : Env3) (sg : Nat) (mem : Nat → Nat) ({Bs8} : List Nat) :")
A(f"    wordAt (d8 E sg mem {Bs8}) 18016 = 64 :=")
A(f"  Rec.wordAt_mstore _ _ _ (by decide)")
A("")
A(f"/-- The mask words, the seven blocks and c̃ in the memory after the eight calls, and the memory that")
A(f"    the stage leaves unchanged. -/")
A(f"theorem d8_read (E : Env3) (sg : Nat) (mem : Nat → Nat) ({Bs8} : List Nat) (l0 : B0.length = 256)")
A("    " + " ".join(f"(l{j} : B{j}.length = 2048)" for j in range(1, 8)) + " :")
A(f"    (∀ i, i < 256 → d8 E sg mem {Bs8} (3424 + i) = B0.getD i 0) ∧")
for j in range(1, 8):
    A(f"    readMem (d8 E sg mem {Bs8}) {3680 + 2048*(j-1)} 2048 = B{j} ∧")
A(f"    (∀ i, i < 64 → d8 E sg mem {Bs8} (18048 + i) = (E.toEnv.cd (sg + i)).toNat) ∧")
A(f"    ∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3424 ∨ 18112 ≤ a) → d8 E sg mem {Bs8} a = mem a := by")
A("  refine ⟨?_, " + ", ".join(f"rm_of_getD _ _ _ _ l{j} ?_" for j in range(1, 8)) + ", ?_, ?_⟩")
A("  all_goals intro i hi")
A("  all_goals simp only [d8, d7, d6, d5, d4, d3, d2, d1, d0, cdc]")
for _ in range(9):
    A("  · memr")
A("  · intro h2; memr")
A("")
# decode_reject
A(f"/-- A rejected hint section or a rejected polynomial: the frame returns the failure word. -/")
A(f"theorem decode_reject87 (HS : Hint87Spec) (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)")
A(f"    (callee : List Nat → Env3) (SC : SelfCall87 E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)")
A(f"    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)")
A(f"    (h : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = none ∨")
A(f"      ∃ j, j < 7 ∧ ¬ ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j))) :")
A(f"    RunEnd E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by")
A(f"  obtain ⟨hh1, hh2⟩ := call_hint87 HS E fw callee SC sg")
A(f"  have P := fun j => call_poly87 E fw callee SC sg j")
A(f"  cases hn : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) with")
A(f"  | none => exact rej0 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf (hh2 hn)")
A(f"  | some hr =>")
A(f"    obtain ⟨B0, c0, l0, -, -⟩ := hh1 hr hn")
ind = "    "
for j in range(7):
    A(f"{ind}by_cases z{j} : ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg {j}))")
    A(f"{ind}· obtain ⟨B{j+1}, c{j+1}, ok{j+1}, -⟩ := (P {j}).1 z{j}")
    ind += "  "
# all accepted: contradiction
A(f"{ind}exfalso")
A(f"{ind}rcases h with h | ⟨j, hj, hz⟩")
A(f"{ind}· rw [hn] at h; cases h")
A(f"{ind}· have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 := by omega")
A(f"{ind}  rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl")
for j in range(7):
    A(f"{ind}  · exact hz z{j}")
for j in range(6, -1, -1):
    ind = ind[:-2]
    Bs = " ".join(f"B{i}" for i in range(j + 1))
    cs = " ".join(["c0 l0"] + [f"c{i} ok{i}.1" for i in range(1, j + 1)])
    A(f"{ind}· exact rej{j+1} E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf {Bs} {cs}")
    A(f"{ind}    ((P {j}).2 z{j})")
A("")
# decode_accept
A(f"/-- The hint section and the seven polynomials accepted: the stage reaches 22097 with the mask words,")
A(f"    the forward blocks and c̃ in place. -/")
A(f"theorem decode_accept87 (HS : Hint87Spec) (E : Env3) (impl helper hash fw T : Nat) (C : HostCode87 E impl helper hash fw T)")
A(f"    (callee : List Nat → Env3) (SC : SelfCall87 E fw callee) (sg : Nat) (hsg : sg < 2^64) (y2 y3 y4 y5 : Nat)")
A(f"    (S : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (hr : Rows)")
A(f"    (hn : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = some hr)")
A(f"    (hz : ∀ j, j < 7 → ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j))) :")
A(f"    ∃ M o, Run E ⟨21637, dstk sg fw y2 y3 y4 y5 S, mem, rds⟩ buf")
A(f"        ⟨22097, 0x4660 :: y2 :: y3 :: y4 :: 953 :: 0xfdb52ce7 :: y5 :: S, M, 2048⟩ o ∧")
A(f"      (∀ a, M a < 256) ∧")
A(f"      (∀ r, r < 8 → ∀ k, (wordAt M (3424 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧")
A(f"      (∀ j, j < 7 → BlockOK (zcoef (cdOfL (kPoly87 E.toEnv.cd sg j))) (readMem M (3680 + 2048 * j) 2048)) ∧")
A(f"      (∀ i, i < 64 → M (18048 + i) = (E.toEnv.cd (sg + i)).toNat) ∧")
A(f"      (∀ a, (a < 64 ∨ 96 ≤ a) → (a < 3424 ∨ 18112 ≤ a) → M a = mem a) ∧ wordAt M 64 = 0x8fa0 ∧")
A(f"      wordAt M 18016 = 64 := by")
A(f"  obtain ⟨B0, c0, l0, b0, hbits⟩ := (call_hint87 HS E fw callee SC sg).1 hr hn")
for j in range(1, 8):
    A(f"  obtain ⟨B{j}, c{j}, ok{j}, b{j}⟩ := (call_poly87 E fw callee SC sg {j-1}).1 (hz {j-1} (by omega))")
A(f"  obtain ⟨m0, r1, r2, r3, r4, r5, r6, r7, mc, fr⟩ := d8_read E sg mem {Bs8} l0 " + " ".join(f"ok{j}.1" for j in range(1, 8)))
A(f"  refine ⟨d8 E sg mem {Bs8}, B7,")
A(f"    decode_path87 E impl helper hash fw T C sg hsg y2 y3 y4 y5 S mem rds buf {Bs8} c0 l0 " + " ".join(f"c{j} ok{j}.1" for j in range(1, 8)) + ",")
A(f"    d8_lt E sg mem hmem {Bs8} " + " ".join(f"b{j}" for j in range(8)) + f", ?_, ?_, mc, fr, d8_fp E sg mem {Bs8},")
A(f"    d8_len E sg mem {Bs8}⟩")
A(f"  · intro r hr8 k")
A(f"    have e : wordAt (d8 E sg mem {Bs8}) (3424 + 32 * r) = wordN 32 (fun x => B0.getD x 0) (32 * r) := by")
A(f"      rw [wordAt_eq]")
A(f"      apply wordN_shift")
A(f"      intro i hi")
A(f"      rw [show 3424 + 32 * r + i = 3424 + (32 * r + i) by omega]")
A(f"      exact m0 _ (by omega)")
A(f"    rw [e]")
A(f"    exact hbits r hr8 k")
A(f"  · intro j hj")
A(f"    have : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 := by omega")
A(f"    rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl")
for j in range(7):
    A(f"    · rw [show 3680 + 2048 * {j} = {3680 + 2048*j} from rfl, r{j+1}]; exact ok{j+1}")
A("")
A("end MLDSA.KS.H87")
A("")
text = "\n".join(L)
path = 'L5k/Decode87.lean'
if '--check' in sys.argv[1:]:
    if open(path).read() != text:
        sys.exit('L5k/Decode87.lean differs from the output of tools/l5k_decode_gen.py')
    print('decode stage: match')
else:
    open(path, 'w').write(text)
