/- SPDX-License-Identifier: MIT
   L17d: the closing code of the generic ML-DSA-87 matrix kernel IS KS's ML-DSA-87 inverse kernel.

   Byte comparison (tools/l17d_gen.py, and here in the kernel): the kernel's tail from byte 19233 to its end (5338
   bytes, L17b `mtail87`) is the committed KS ML-DSA-87 inverse kernel (`kernels.committed_inverse(87)`, L5d
   `hdr87 ++ trs87 ++ tail87`, 5345 bytes) without its seven PUSH0, with
   * every CALLDATALOAD of an input window (`PUSH2 a; CALLDATALOAD`, a = 24 + 32n) turned into MLOAD
     (L12c `mOps`): the windows are the memory the dot groups leave;
   * the hint mask read with CALLDATALOAD at 24640 instead of 2072 (the matrix calldata layout).
   Nothing else differs (`mtail87_split`, `decide +kernel`).

   Static facts used by the run (all `decide`):
   * `wf_trs87`: in the transform every window is loaded before any store overlaps it (L12c `wf`);
   * `tailA87`, `tailB87` (the tail around the hint load) have no CALLDATALOAD;
   * no NOT after the header (`noNot_rest`);
   * `depth_body87`: the transform and the tail never reach below the six header constants (`depthOK`). -/
import L17b.Matrix87
import L5d.Kernel87
import L12c.Sim
import L17d.EvmN
import L17d.Floor
set_option autoImplicit false

namespace L17d
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.L5d

/-- The header of the matrix tail: KS's `hdr87` without its seven PUSH0 (two NOT). -/
def hdrM87 : List Op := hdr87.drop 7

/-- The tail of KS's kernel before its hint-mask load. -/
def tailA87 : List Op := tail87.take 11

/-- The tail of KS's kernel after its hint-mask load. -/
def tailB87 : List Op := tail87.drop 13

/-- The tail of the matrix kernel: KS's with the hint mask read at 24640. -/
def tailM87 : List Op := tailA87 ++ ([.push 2 24640, .cdl] ++ tailB87)

/-- The addresses of the 64 input windows. -/
def winL87 : List Nat := (List.range 64).map fun n => 24 + 32 * n

set_option maxRecDepth 200000 in
theorem tail87_hint : tail87 = tailA87 ++ ([.push 2 2072, .cdl] ++ tailB87) := by decide +kernel

set_option maxRecDepth 200000 in
/-- **The matrix kernel's closing code is KS's ML-DSA-87 inverse kernel** (windows by MLOAD, mask at 24640). -/
theorem mtail87_split : L17b.mtail87 = hdrM87 ++ (L12c.mOps trs87 ++ tailM87) := by decide +kernel

set_option maxRecDepth 200000 in
theorem wf_trs87 : L12c.wf trs87 none winL87 = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem nocdl_tail87 : (∀ op ∈ tailA87, op ≠ .cdl) ∧ (∀ op ∈ tailB87, op ≠ .cdl) := by decide +kernel

set_option maxRecDepth 200000 in
theorem noNot_rest : noNot (L12c.mOps trs87 ++ tailM87) = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem depth_body87 : depthOK (trs87 ++ tail87) 6 = true := by decide +kernel

theorem hdrStk87_split : hdrStk87 = hdrStk87.take 6 ++ [0, 0, 0, 0, 0, 0, 0] := by decide

end L17d
