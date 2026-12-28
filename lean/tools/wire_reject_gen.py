#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L6b: writes MLDSA/KS/Wire/Reject44.lean, Reject65.lean and Reject87.lean, the reject paths of `_expand` on the
bytecode by level (mode above 1 or zero verifier; explicit header with a key of another length), from the entry
of `_expand` (pc 4625) with the wire key at any offset of the calldata. The level constants are those of
Wire/VPaths.lean. Run from the root of the Lake project (--check: compare instead of writing)."""
import sys
from pathlib import Path

ROOT = Path.cwd()
M160 = "0xffffffffffffffffffffffffffffffffffffffff"
NOT7 = "0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8"
LV = {"44": dict(L="l44", code=1, k=4, l=4, m=2, mask=0xffff),
      "65": dict(L="l65", code=2, k=6, l=5, m=4, mask=0x3fffffff),
      "87": dict(L="l87", code=3, k=8, l=7, m=7, mask=0xffffffffffffff)}


def gen(tag):
    d = LV[tag]
    L, c, k, l, m, MASK = d["L"], d["code"], d["k"], d["l"], d["m"], d["mask"]
    nA = k * l
    LEN = 1 + m + 64 + 736 * (k + nA)
    T1 = 1 + m + 64
    TB = 0x820 + 1056 * nA
    TE = TB + 1056 * k
    N = 1056 * (nA + k) + 96
    N23 = nA + 7
    SH = 256 - 8 * m
    HB = [64 * c] + list(MASK.to_bytes(m, "big"))
    HBs = "[" + ", ".join(hex(b) for b in HB) + "]"
    v, h = f"v{tag}", f"h{tag}"
    hm = f"((wand {h} {M160}) % 2^256)"
    if tag == "44":
        mask_rw = "rw [cdword_mask2, hb1, hb2]"
        hmk = """  have hb1 : (E.toEnv.cd (off + 1)).toNat = 0xff := hb 1 (by decide)
  have hb2 : (E.toEnv.cd (off + 2)).toNat = 0xff := hb 2 (by decide)"""
    else:
        mask_rw = f"rw [cdword_mask{m}_{tag}, hmk]"
        hmk = f"""  have hmk : wordN {m} (fun x => (E.toEnv.cd x).toNat) (off + 1) = {hex(MASK)} := by
    rw [wordN_shift, wordN_congr {m} _ (fun x => ({HBs} : List Nat).getD x 0) 1 (fun i hi => hb (1 + i) (by omega))]
    decide +kernel"""
    return f'''/- SPDX-License-Identifier: MIT
   L6b: the reject paths of `_expand` on the bytecode at the level of ML-DSA-{tag}, from the entry of `_expand`
   (pc 4625) with the wire key at `off` in the calldata (68 for expandKey, 132 for verify). Written by
   tools/wire_reject_gen.py; the level constants are those of Wire/VPaths.lean.

   * `rej_mode{tag}_at`: a key of this level whose mode is above 1, or a zero verifier: `BadWireKey()`.
   * `rej_len{tag}_at`, `rej_end{tag}_at`: a key with the header of an explicit key of this level (mode 0,
     full mask) and another length than {LEN} bytes: `BadWireKey()` (t1 ends past the key, or the key does not
     end with its last polynomial). -/
import MLDSA.KS.Wire.RejCommon

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem lev{tag}_at (cd : Nat → UInt8) (off : Nat) (wire : Bytes) (K : KeyAt cd off wire) (b : UInt8) (rest : Bytes)
    (hw : wire = b :: rest) (hb : b.toNat / 64 = {c}) :
    wmul (wshr 6 (if 0 < 32 then cdword cd off / 256 ^ (31 - 0) % 256 else 0))
      (if (if wire.length = 0 then 1 else 0) = 0 then 1 else 0) = {c} := by
  have hl : wire.length ≠ 0 := by rw [hw]; simp
  rw [byte0_at cd off wire K b rest hw, if_neg hl, if_pos rfl]
  unfold wshr wmul W
  rw [if_pos (by decide), show b.toNat / 2^6 = {c} from hb]
  all_goals decide

theorem hv{tag}m (v : Nat) (hv : v < 2^160) : (wand v {M160}) % 2^256 = v := by
  rw [wand160 _ hv]; exact Nat.mod_eq_of_lt (by omega)

/-- From the entry of `_expand`: a key of the level of ML-DSA-{tag} with a mode above 1, or a zero verifier
    `{v}`, reverts with `BadWireKey()`. -/
theorem rej_mode{tag}_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire) (b : UInt8) (rest : Bytes) (hw : wire = b :: rest)
    (hb : b.toNat / 64 = {c}) (hm : b.toNat % 64 > 1 ∨ {v} = 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have h63 : wand (if 0 < 32 then cdword E.toEnv.cd off / 256 ^ (31 - 0) % 256 else 0) 63 = b.toNat % 64 := by
    rw [byte0_at _ off wire K b rest hw]
    unfold wand
    rw [show (63 : Nat) = 2^6 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]
  have r := wRejMode{tag} E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev{tag}_at _ off wire K b rest hw hb)
    (by rw [hv{tag}m _ C.{v}Lt, h63]; (repeat' split) <;> first | decide | omega)
  rw [badKey_mem] at r
  exact r

theorem hdr{tag}_at (cd : Nat → UInt8) (off : Nat) (wire : Bytes) (K : KeyAt cd off wire)
    (hh : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)}) :
    ∀ i, i < {1 + m} → (cd (off + i)).toNat = ({HBs} : List Nat).getD i 0 := by
  have hbn : ∀ i, i < {1 + m} → ((Wire.headerBytes .{L} false {hex(MASK)}).getD i 0).toNat = ({HBs} : List Nat).getD i 0 := by
    decide
  intro i hi
  have hl : i < wire.length := by
    have := congrArg List.length hh
    simp only [List.length_take] at this
    have h2 : (Wire.headerBytes .{L} false {hex(MASK)}).length = {1 + m} := by decide
    omega
  have e : wire.getD i 0 = (wire.take {1 + m}).getD i 0 := by
    simp only [List.getD_eq_getElem?_getD, List.getElem?_take, hi, if_true]
  rw [K i hl, e, hh, hbn i hi]

theorem hdr{tag}_cons (wire : Bytes) (hh : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)}) :
    ∃ b rest, wire = b :: rest ∧ b.toNat = {64 * c} := by
  cases wire with
  | nil => exact absurd hh (by decide)
  | cons b rest =>
    refine ⟨b, rest, rfl, ?_⟩
    have e : ((b :: rest).take {1 + m}).getD 0 0 = b := rfl
    rw [hh] at e
    rw [← e]; decide

/-- From the entry of `_expand`: a key with the header of an explicit ML-DSA-{tag} key (mode 0, full mask) whose
    t1 ends past its end reverts with `BadWireKey()`. -/
theorem rej_len{tag}_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire)
    (hh : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)}) (hn : wire.length < {T1 + 736 * k})
    (hoff : off < 2^32) (hv : {v} ≠ 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have hb := hdr{tag}_at _ off wire K hh
  obtain ⟨b, rest, hw, hb0⟩ := hdr{tag}_cons wire hh
{hmk}
  have r := wRejLen{tag} E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev{tag}_at _ off wire K b rest hw (by rw [hb0]))
    (by rw [byte0_at _ off wire K b rest hw, hb0]; decide)
    (by {mask_rw})
    (by rw [hv{tag}m _ C.{v}Lt, if_neg hv]; decide)
    (by rw [wadd_of_lt off {m} (by omega), wadd_of_lt 1 (off + {m}) (by omega), wadd_of_lt {736 * k} (1 + (off + {m})) (by omega),
      wadd_of_lt ({736 * k} + (1 + (off + {m}))) 64 (by omega), wadd_of_lt off wire.length (by omega)]; (repeat' split) <;> first | decide | omega)
  rw [badKey_mem] at r
  exact r

/-- From the entry of `_expand`: a key with the header of an explicit ML-DSA-{tag} key (mode 0, full mask) that
    holds t1 and whose length is not {LEN} reverts with `BadWireKey()` after the loops. -/
theorem rej_end{tag}_at (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (off : Nat) (wire : Bytes) (y2 y3 y4 y5 : Nat) (S : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : wordAt M 64 = 128) (K : KeyAt E.toEnv.cd off wire)
    (hh : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)}) (hn : {T1 + 736 * k} ≤ wire.length)
    (hne : wire.length ≠ {LEN}) (hoff : off + wire.length < 2^32) (hv : {v} ≠ 0) :
    RunEnd E ⟨4625, off :: wire.length :: y2 :: y3 :: y4 :: y5 :: S, M, rds⟩ buf (.rev badKeyOut) := by
  have hb := hdr{tag}_at _ off wire K hh
  obtain ⟨b, rest, hw, hb0⟩ := hdr{tag}_cons wire hh
{hmk}
  have s := wExpS{tag} E v44 v65 v87 h44 h65 h87 C off wire.length y2 y3 y4 y5 S M rds buf hM
    (lev{tag}_at _ off wire K b rest hw (by rw [hb0]))
    (by rw [byte0_at _ off wire K b rest hw, hb0]; decide)
    (by {mask_rw})
    (by rw [hv{tag}m _ C.{v}Lt, if_neg hv]; decide)
    (by rw [wadd_of_lt off {m} (by omega), wadd_of_lt 1 (off + {m}) (by omega), wadd_of_lt {736 * k} (1 + (off + {m})) (by omega),
      wadd_of_lt ({736 * k} + (1 + (off + {m}))) 64 (by omega), wadd_of_lt off wire.length (by omega)]; (repeat' split) <;> first | decide | omega)
  rw [show wadd (wadd 1 (wadd off {m})) 64 = off + {T1} by
    rw [wadd_of_lt off {m} (by omega), wadd_of_lt 1 (off + {m}) (by omega), wadd_of_lt (1 + (off + {m})) 64 (by omega)]; omega,
    hv{tag}m _ C.{v}Lt] at s
  have r := run_end s (run_end (t1_loop E v44 v65 v87 h44 h65 h87 C {hex(TE)} {l} 320 {k} {hm} off wire.length {N23} y4 {v}
      {hex(N)} 0x820 y5 S rds buf (by decide) {k} {hex(TB)} (off + {T1}) _ (by decide) (by omega))
    (run_end (wT1Exit E v44 v65 v87 h44 h65 h87 C {hex(TE)} {hex(TE)} {l} (off + {T1} + 736 * {k}) 320 {k} {hm} off wire.length
      {N23} y4 {v} {hex(N)} 0x820 y5 S _ rds buf (by decide))
    (run_end (a_loop E v44 v65 v87 h44 h65 h87 C {N23} {l} 320 {k} {hm} off wire.length y4 {v} {hex(N)} 0x820 y5 {nA} S rds buf
      (by decide +kernel)
      (by
        intro f hf
        rw [show wsub 256 (wand {N23} {NOT7}) = {SH} by decide +kernel]
        {mask_rw}
        revert f; decide)
      {nA} 0 0x820 (off + {T1} + 736 * {k}) _ (by decide) (by decide) (by decide) (by omega))
    (wRejEnd E v44 v65 v87 h44 h65 h87 C {N23} {l} (0x820 + 1056 * {nA}) 320 {k} {hm} (0 + {nA}) off wire.length
      (off + {T1} + 736 * {k} + 736 * {nA}) y4 {v} {hex(N)} 0x820 y5 S _ rds buf (by decide +kernel)
      (by
        rw [wadd_of_lt off wire.length (by omega)]
        intro h0; unfold wxor at h0; have := xor_eq_zero' _ _ h0; omega)))))
  rw [badKey_mem] at r
  exact r

/-- The model refuses the keys of `rej_len{tag}_at` and `rej_end{tag}_at`. -/
theorem rej_explicit{tag}_model (H : Xof) (wire : Bytes)
    (hh : wire.take {1 + m} = Wire.headerBytes .{L} false {hex(MASK)}) (hne : wire.length ≠ {LEN}) :
    ∀ v, Wire.decode H wire ≠ .ok v := by
  intro v hd
  have := Wire.decode_explicit_length H .{L} wire (by exact hh) v hd
  exact hne (by rw [this]; rfl)

end MLDSA.KS.Wire
'''


bad = 0
for tag in ("44", "65", "87"):
    dst = ROOT / f"MLDSA/KS/Wire/Reject{tag}.lean"
    text = gen(tag)
    if "--check" in sys.argv:
        if not dst.exists() or dst.read_text() != text:
            print(f"{dst.relative_to(ROOT)}: differs")
            bad = 1
    else:
        dst.write_text(text)
if "--check" in sys.argv:
    print("wire_reject_gen: " + ("DIFFERENT" if bad else "all files match"))
    sys.exit(bad)
print("wrote Reject44.lean, Reject65.lean, Reject87.lean")
