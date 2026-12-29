/- SPDX-License-Identifier: MIT
   L23b: the init code of DFQ65G3 as the devnet sends it: the 64,172 bytes of artifacts/DFQ65G3.bin followed by a
   tag (HegotaDevnet a5d1ca3, contracts/script/Tagged.sol: every creation of the deploy scripts appends
   `DEPLOY_TAG`, default "ZKNOXHegotaPocv24", to the init code).

   `initT tag`: the code function of that init code (the artifact below 64,172, the tag after it, 0 past its end).
   `g3Bin`: the artifact as a list of bytes (`codeOf g3Bin = L3c.G3.initCode`, length 64,172);
   `codeOf_tagged`: `codeOf (L ++ tag) = initT tag` for every list L with the artifact's code and length.
   `codeBytes_initT`: the bytes that the constructor copies (CODECOPY(0xa0, 45, TOP)) do not reach the tag. -/
import L3c.Deploy
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L23b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy

/-- Length of artifacts/DFQ65G3.bin: the 45-byte constructor and the 64,127-byte runtime. -/
def binLen : Nat := 45 + L3c.G3.TOP

theorem binLen_eq : binLen = 64172 := rfl

/-- The init code of DFQ65G3 followed by the bytes `tag`. -/
def initT (tag : List Nat) : Nat → Nat := fun p => if p < binLen then L3c.G3.initCode p else tag.getD (p - binLen) 0

/-- The devnet's default tag, "ZKNOXHegotaPocv24" (ASCII). -/
def devTag : List Nat := "ZKNOXHegotaPocv24".toList.map Char.toNat

theorem devTag_eq : devTag = [0x5a, 0x4b, 0x4e, 0x4f, 0x58, 0x48, 0x65, 0x67, 0x6f, 0x74, 0x61, 0x50, 0x6f, 0x63,
    0x76, 0x32, 0x34] := by decide

theorem devTag_length : devTag.length = 17 := by rw [devTag_eq]; rfl

/-- The artifact DFQ65G3.bin as a list of bytes. -/
def g3Bin : List Nat := (List.range binLen).map L3c.G3.initCode

theorem g3Bin_length : g3Bin.length = binLen := by simp [g3Bin]

theorem initCode_past (p : Nat) (h : binLen ≤ p) : L3c.G3.initCode p = 0 := by
  unfold L3c.G3.initCode L3c.initG
  rw [if_neg (by unfold binLen at h; omega)]
  unfold L3c.imgB
  rw [if_neg (by unfold binLen at h; omega)]

theorem codeOf_g3Bin : codeOf g3Bin = L3c.G3.initCode := by
  funext p
  unfold codeOf g3Bin
  by_cases hp : p < binLen
  · rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]; rfl
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by simp; omega), initCode_past p (by omega)]; rfl

/-- **The tagged init code**: any list with the artifact's code and length, followed by a tag. -/
theorem codeOf_tagged (L tag : List Nat) (hL : codeOf L = L3c.G3.initCode) (hlen : L.length = binLen) :
    codeOf (L ++ tag) = initT tag := by
  funext p
  unfold codeOf initT
  by_cases hp : p < binLen
  · rw [if_pos hp, List.getD_eq_getElem?_getD, List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD]
    exact congrFun hL p
  · rw [if_neg hp, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), hlen,
      ← List.getD_eq_getElem?_getD]

/-- The constructor's CODECOPY(0xa0, 45, TOP) reads the artifact only. -/
theorem codeBytes_initT (tag : List Nat) :
    codeBytes (initT tag) 0x2d L3c.G3.TOP = codeBytes L3c.G3.initCode 0x2d L3c.G3.TOP := by
  unfold codeBytes
  apply List.map_congr_left
  intro i hi
  have hi' : i < L3c.G3.TOP := List.mem_range.mp hi
  unfold initT
  rw [if_pos (by unfold binLen; omega)]

end L23b
