"""Writes MLDSA/KS/Wire/Expand65.lean and Expand87.lean from the proof of Expand44.lean, with the
level constants of Wire/Paths.lean: python3 tools/wire_expand_gen.py 65 87 (--check: compare)."""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
NEG64="0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc0"
NEG32="0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0"
M160="0xffffffffffffffffffffffffffffffffffffffff"
NOT7="0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8"
LV={
 "65": dict(L="l65", code=2, k=6, l=5, m=4, mask=0x3fffffff, LEN=0x67c5, TBASE=0x83e0, TEND=0x9ca0, N=0x94e0, P5B=0x9d00),
 "87": dict(L="l87", code=3, k=8, l=7, m=7, mask=0xffffffffffffff, LEN=0xb848, TBASE=0xef20, TEND=0x11020, N=0x10860, P5B=0x11080),
}
def gen(tag):
    d=LV[tag]; L=d["L"]; k=d["k"]; l=d["l"]; m=d["m"]; nA=k*l; n23=nA+7
    LEN=d["LEN"]; TB=d["TBASE"]; TE=d["TEND"]; N=d["N"]; P5B=d["P5B"]
    TR=69+m; PT=TR+64; PA=PT+736*k
    MASK=d["mask"]; SH=256-8*m
    HB=[64*d["code"]]+list(MASK.to_bytes(m,"big"))
    HBs="["+", ".join(hex(b) for b in HB)+"]"
    assert LEN==1+m+64+736*(k+nA)
    assert TE==TB+1056*k and TB==0x820+1056*nA and N==1056*(nA+k)+96
    assert N == 1056*nA+1056*k+32+64
    size=68+32*((LEN+31)//32)
    v=f"v{tag}"; h=f"h{tag}"
    hm=f"((wand {h} {M160}) % 2^256)"; vm=f"((wand {v} {M160}) % 2^256)"
    return f'''/- SPDX-License-Identifier: MIT
   expandKey on the bytecode, explicit ML-DSA-{tag} wire keys (as Expand44.lean for ML-DSA-44):
   the run from pc 0 to RETURN (`run{tag}`), the returned bytes (`out{tag}`), the decoding of `Wire.lean`
   on the same bytes (`decode{tag}`, `ser{tag}`) and the statement `expandKey{tag}_explicit`.
   Written by an L6 template from Expand44.lean; the level constants are those of Wire/Paths.lean. -/
import MLDSA.KS.Wire.Expand44

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem cdword_mask{m}_{tag} (cd : Nat → UInt8) (a : Nat) :
    wshr {SH} (wshl 8 (cdword cd a)) = wordN {m} (fun x => (cd x).toNat) (a + 1) := by
  have hc := (cd a).toNat_lt
  have hM := wordN_lt {m} (fun x => (cd x).toNat) (a + 1) (fun i _ => (cd _).toNat_lt)
  have hR := wordN_lt {31-m} (fun x => (cd x).toNat) (a + (1 + {m})) (fun i _ => (cd _).toNat_lt)
  have h1 : wordN 1 (fun x => (cd x).toNat) a = (cd a).toNat := by simp [wordN]
  rw [cdword_eq, show (32 : Nat) = 1 + {m} + {31-m} from rfl, wordN_add, wordN_add, h1]
  unfold wshr wshl W
  rw [if_pos (by decide), if_pos (by decide)]
  simp only [Nat.reducePow] at *
  omega

/-- The calldata of `expandKey(bytes)` with an ML-DSA-{tag} explicit key of mode 0 and full mask. -/
structure CD{tag} (E : Env3) : Prop where
  head : ∀ i, i < 68 → (E.toEnv.cd i).toNat = (expandHead {hex(LEN)}).getD i 0
  size : E.cdsize = {size}
  value : E.callvalue = 0
  hdr : ∀ i, i < {1+m} → (E.toEnv.cd (68 + i)).toNat = ({HBs} : List Nat).getD i 0

/-- The memory that expandKey returns from, on the explicit path of ML-DSA-{tag}. -/
def mem{tag} (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 : Nat) : Nat → Nat :=
  wAExit_mem E (polysMem E.toEnv.cd (polysMem E.toEnv.cd (writeMem (mstore (mstore (mstore (mstore (mstore (mstore (mstore
    (mstore (mstore (mstore (mstore mem 64 128) 64 224) 128 (wand v44 {M160})) 160 (wand v65 {M160})) 192
    (wand v87 {M160})) 64 320) 224 (wand h44 {M160})) 256 (wand h65 {M160})) 288
    (wand h87 {M160})) 64 {hex(P5B)}) {hex(TE)} 64) {hex(TE+32)} ((List.range 64).map fun i => (E.toEnv.cd ({TR} + i)).toNat))
    {hex(TB)} {PT} {k}) 0x820 ({PT} + 736 * {k}) {nA}) {hex(N)} 0x820

theorem run{tag} (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (D : CD{tag} E)
    (hv : wand {v} {M160} ≠ 0) :
    RunEnd E ⟨0, S, mem, rds⟩ buf
      (.ret (readMem (mem{tag} E mem v44 v65 v87 h44 h65 h87) (wadd 0x820 {NEG64}) (wadd 64 {hex(N)}))) := by
  have c0 : cdword E.toEnv.cd 0 = 0xf7c01dce00000000000000000000000000000000000000000000000000000000 := by
    rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have c4 : cdword E.toEnv.cd 4 = 32 := by rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have c36 : cdword E.toEnv.cd 36 = {hex(LEN)} := by rw [cdword_head _ _ _ (by decide) D.head]; decide +kernel
  have w36 : wadd 4 32 = 36 := by decide +kernel
  have b0 : (E.toEnv.cd 68).toNat = {HB[0]} := D.hdr 0 (by decide)
  have hmk : wordN {m} (fun x => (E.toEnv.cd x).toNat) 69 = {hex(MASK)} := by
    rw [wordN_congr {m} _ (fun x => ({HBs} : List Nat).getD (x - 68) 0) 69 (fun i hi => by
      show (E.toEnv.cd (69 + i)).toNat = _
      rw [show 69 + i = 68 + (1 + i) by omega, D.hdr (1 + i) (by omega)]
      congr 1; omega)]
    decide +kernel
  have s0 := wExp{tag}_0 E v44 v65 v87 h44 h65 h87 C S mem rds buf
    (by rw [D.size]; decide +kernel) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel)
    (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) (by rw [c0]; decide +kernel) D.value
    (by rw [D.size]; decide +kernel) (by rw [c4]; decide +kernel) (by rw [c4, D.size]; decide +kernel)
    (by rw [c4, w36, c36]; decide +kernel) (by rw [c4, w36, c36, D.size]; decide +kernel)
  rw [c4, w36, c36, c0, show wadd 36 32 = 68 by decide +kernel,
    show wshr 224 0xf7c01dce00000000000000000000000000000000000000000000000000000000 = 0xf7c01dce by
      decide +kernel] at s0
  have s1 := wExp{tag}_1 E v44 v65 v87 h44 h65 h87 C 68 0xf7c01dce S (mstore mem 64 128) rds buf
    (by rw [rd_same]) (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [if_pos (by decide), cdword_byte0, b0]; decide +kernel)
    (by rw [cdword_mask{m}_{tag}, hmk])
    (by rw [show wand {v} {M160} % 2^256 = wand {v} {M160} from Nat.mod_eq_of_lt (by unfold wand; exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)), if_neg hv]; decide +kernel)
    (by decide +kernel)
  rw [show wadd (wadd 1 (wadd 68 {m})) 64 = {PT} by decide +kernel, show wadd 1 (wadd 68 {m}) = {TR} by decide +kernel] at s1
  exact run_end s0 (run_end s1 (run_end
    (t1_loop E v44 v65 v87 h44 h65 h87 C {hex(TE)} {l} 320 {k} _ 68 {hex(LEN)} {n23} 300 _ {hex(N)} 0x820 0xf7c01dce S
      rds buf (by decide) {k} {hex(TB)} {PT} _ (by decide) (by decide))
    (run_end (wT1Exit E v44 v65 v87 h44 h65 h87 C {hex(TE)} {hex(TE)} {l} ({PT} + 736 * {k}) 320 {k}
      {hm} 68 {hex(LEN)} {n23} 300 {vm} {hex(N)} 0x820 0xf7c01dce S _ rds buf (by decide))
    (run_end (a_loop E v44 v65 v87 h44 h65 h87 C {n23} {l} 320 {k} {hm} 68 {hex(LEN)} 300
      {vm} {hex(N)} 0x820 0xf7c01dce {nA} S rds buf (by decide +kernel)
      (by
        intro f hf
        rw [show wsub 256 (wand {n23} {NOT7}) = {SH} by decide +kernel, cdword_mask{m}_{tag}, hmk]
        revert f; decide)
      {nA} 0 0x820 ({PT} + 736 * {k}) _ (by decide) (by decide) (by decide) (by decide))
    (wAExit E v44 v65 v87 h44 h65 h87 C {n23} {l} (0x820 + 1056 * {nA}) 320 {k} {hm} (0 + {nA})
      68 {hex(LEN)} ({PT} + 736 * {k} + 736 * {nA}) {vm} {hex(N)} 0x820 0xf7c01dce S _ rds buf
      (by decide +kernel) (by decide +kernel))))))

theorem out{tag} (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 : Nat) :
    readMem (mem{tag} E mem v44 v65 v87 h44 h65 h87) (wadd 0x820 {NEG64}) (wadd 64 {hex(N)}) =
      wbytes 32 ++ (wbytes {hex(N)} ++ (polysBytes E.toEnv.cd ({PT} + 736 * {k}) {nA} ++ (polysBytes E.toEnv.cd {PT} {k} ++
        (wbytes 64 ++ (List.range 64).map fun i => (E.toEnv.cd ({TR} + i)).toNat)))) := by
  unfold mem{tag} wAExit_mem
  rw [show wadd 0x820 {NEG64} = 0x7e0 by decide +kernel, show wadd 0x820 {NEG32} = 0x800 by decide +kernel,
    show wadd 64 {hex(N)} = 32 + (32 + ({1056*nA} + ({1056*k} + (32 + 64)))) by decide +kernel]
  simp only [mstore_wm, polysMem_eq]
  rw [readMem_add, readMem_add, readMem_add, readMem_add, readMem_add]
  simp only [Nat.reduceAdd, Nat.reduceMul]
  simp (disch := simp only [wbytes_length, polysBytes_length, List.length_map, List.length_range,
      Nat.reduceMul, Nat.reduceAdd, Nat.reduceLeDiff, Nat.le_refl, or_true, true_or, Nat.reduceEqDiff])
    only [readMem_exact3, readMem_disj]

/-- The key that the explicit ML-DSA-{tag} wire key at 68 in the calldata decodes to. -/
def key{tag} (cd : Nat → UInt8) : Key :=
  ⟨Wire.toMatrix (Wire.rows .{L} (wPolys cd {PA} {nA})), ((wPolys cd {PT} {k}).map List.toArray).toArray,
    cdBytes cd {TR} 64⟩

theorem decode{tag} (H : Xof) (cd : Nat → UInt8) (hh : cdBytes cd 68 {1+m} = Wire.headerBytes .{L} false {hex(MASK)}) :
    Wire.decode H (cdBytes cd 68 {LEN}) = .ok (.{L}, key{tag} cd) := by
  have hw : cdBytes cd 68 {LEN} = Wire.headerBytes .{L} false {hex(MASK)} ++ ([] ++ (cdBytes cd {TR} 64 ++
      (((List.range {k}).flatMap fun i => cdBytes cd ({PT} + 736 * i) 736) ++
      (((List.range {nA}).flatMap fun i => cdBytes cd ({PA} + 736 * i) 736) ++ [])))) := by
    rw [show ({LEN} : Nat) = {1+m} + (64 + (736 * {k} + 736 * {nA})) from rfl, cdBytes_add, cdBytes_add, cdBytes_add,
      cdBytes_flat, cdBytes_flat, hh, List.nil_append, List.append_nil]
  unfold Wire.decode
  rw [hw, Wire.header_bytes _ _ _ _ (by decide)]
  dsimp only [Wire.andThen]
  unfold Wire.seed
  rw [if_pos (by decide)]
  dsimp only
  rw [List.nil_append, Wire.take_append _ _ 64 (cdBytes_length _ _ _),
    show Level.{L}.k * Level.{L}.l = {nA} from rfl, show Level.{L}.k = {k} from rfl]
  dsimp only
  rw [many_poly23 cd {PT} {k} _ (fun f r _ => by simp)]
  dsimp only
  rw [many_poly23 cd {PA} {nA} _ (fun f r hf => by
    unfold Wire.polyA
    rw [if_pos (by have := Wire.full_bit {nA} f hf; simpa using this)])]
  simp only [List.length_nil, if_true]
  rfl

theorem partA{tag} (cd : Nat → UInt8) :
    ((key{tag} cd).a.toList.flatMap fun row => row.toList.flatMap serializePoly) =
      (List.range {nA}).flatMap fun f => serializePoly (Wire.fields23 32 (cdBytes cd ({PA} + 736 * f) 736)).toArray := by
  have := flat2 (fun f => serializePoly (Wire.fields23 32 (cdBytes cd ({PA} + 736 * f) 736)).toArray) {l} {k}
  rw [← this]
  simp only [key{tag}, Wire.toMatrix, Wire.rows, List.toList_toArray, List.flatMap_map, List.map_map]
  apply MLDSA.FIPS204.flatMap_congr
  intro i hi
  simp only [Function.comp_apply, List.toList_toArray, List.flatMap_map, show Level.{L}.l = {l} from rfl]
  apply MLDSA.FIPS204.flatMap_congr
  intro j hj
  have hi' : i < {k} := List.mem_range.mp hi
  have hj' := List.mem_range.mp hj
  simp only [wPolys]
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
  rfl

theorem partT{tag} (cd : Nat → UInt8) :
    (key{tag} cd).t.toList.flatMap serializePoly =
      (List.range {k}).flatMap fun i => serializePoly (Wire.fields23 32 (cdBytes cd ({PT} + 736 * i) 736)).toArray := by
  simp only [key{tag}, wPolys, List.toList_toArray, List.map_map, List.flatMap_map]
  rfl

theorem ser{tag} (cd : Nat → UInt8) :
    (serialize (key{tag} cd)).map UInt8.toNat =
      polysBytes cd ({PT} + 736 * {k}) {nA} ++ (polysBytes cd {PT} {k} ++
        (wbytes 64 ++ (List.range 64).map fun i => (cd ({TR} + i)).toNat)) := by
  unfold serialize
  rw [partA{tag}, partT{tag}]
  simp only [List.map_append, List.map_flatMap, wordBE_bytes, List.append_assoc]
  rfl

theorem ser{tag}_length (cd : Nat → UInt8) : (serialize (key{tag} cd)).length = {hex(N)} := by
  rw [← List.length_map (f := UInt8.toNat), ser{tag}]
  simp only [List.length_append, polysBytes_length, wbytes_length, List.length_map, List.length_range]

/-- **expandKey, explicit ML-DSA-{tag} keys.** As `expandKey44_explicit`: a call `expandKey(wire)` with a
    wire key of mode 0 at level {tag} whose mask names every polynomial of Â returns the ABI encoding of
    `B`, where `Wire.expand H wire = .ok (.{L}, B)`. -/
theorem expandKey{tag}_explicit (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (H : Xof) (wire : Bytes)
    (D : ExpandCall E wire) (hlen : wire.length = {LEN})
    (hhead : wire.take {1+m} = Wire.headerBytes .{L} false {hex(MASK)})
    (hv : wand {v} {M160} ≠ 0) :
    ∃ B, Wire.expand H wire = .ok (.{L}, B) ∧
      RunEnd E ⟨0, S, mem, rds⟩ buf (.ret (wbytes 32 ++ (wbytes B.length ++ B.map UInt8.toNat))) := by
  have hbn : ∀ i, i < {1+m} → ((Wire.headerBytes .{L} false {hex(MASK)}).getD i 0).toNat = ({HBs} : List Nat).getD i 0 := by
    decide
  have hb : ∀ i, i < {1+m} → (E.toEnv.cd (68 + i)).toNat = ({HBs} : List Nat).getD i 0 := by
    intro i hi
    have e : wire.getD i 0 = (wire.take {1+m}).getD i 0 := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
    rw [D.body i (by omega), e, hhead, hbn i hi]
  have DL : CD{tag} E := ⟨by rw [← hlen]; exact D.head, by rw [D.size, hlen], D.value, hb⟩
  have hw := cdBytes_wire E.toEnv.cd wire D.body
  rw [hlen] at hw
  have hh : cdBytes E.toEnv.cd 68 {1+m} = Wire.headerBytes .{L} false {hex(MASK)} := by
    rw [← hhead, ← hw, show ({LEN} : Nat) = {1+m} + {LEN-1-m} from rfl, cdBytes_add,
      List.take_left' (cdBytes_length _ _ _)]
  refine ⟨serialize (key{tag} E.toEnv.cd), ?_, ?_⟩
  · unfold Wire.expand
    rw [← hw, decode{tag} H E.toEnv.cd hh]
  · have r := run{tag} E v44 v65 v87 h44 h65 h87 C S mem rds buf DL hv
    rw [out{tag}, ← ser{tag}] at r
    rw [ser{tag}_length]
    exact r

end MLDSA.KS.Wire
'''
bad = 0
for tag in [a for a in sys.argv[1:] if a != "--check"] or ["65", "87"]:
    dst = ROOT / f"MLDSA/KS/Wire/Expand{tag}.lean"
    if "--check" in sys.argv:
        if not dst.exists() or dst.read_text() != gen(tag):
            print(f"{dst.name}: differs"); bad = 1
    else:
        dst.write_text(gen(tag))
if "--check" in sys.argv:
    print("wire_expand_gen: " + ("FAIL" if bad else "all files match"))
    sys.exit(bad)
