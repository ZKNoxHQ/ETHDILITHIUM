/- SPDX-License-Identifier: MIT
   The code hypotheses of the proof of DFQ65G3 (host and tail) for a frame that runs the image I0s (the runtime without
   its tail, for the host) or I0 (for the tail), and those of the kernels in the frames of the calls of DFQ65G3H to
   itself. The kernels of DFQ65G3H are 91 bytes after those of DFQ65G3 (H4/K65G3Fwd.lean). -/
import H4.Glue
import H4.V65G3
import H4.K65G3Fwd
import MLDSA.KS.Deploy.RtCode
import MLDSA.KS.Deploy.RtInv
set_option autoImplicit false

set_option linter.deprecated false
set_option maxRecDepth 200000

namespace MLDSA.KS.H4.V65G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.H4.Sim MLDSA.KS.Fwd
open MLDSA.KS.Q (cdOfL)
open MLDSA.KS.Deploy (codeAt_append push32_len)

theorem jdI {I : Img} {F : Nat → Nat} {E : Env3} (h : I.Ok F E) (L : List Nat) (hL : L.all I.jd = true) :
    ∀ d ∈ L, E.toEnv.jd d = true := fun d hd => h.jd d (List.all_eq_true.mp hL d hd)

section
variable {F : Nat → Nat} {E : Env3} (h0 : I0s.Ok F E) (hb : ∀ p, E.toEnv.code p < 256)
include h0

include hb in
/-- The host of DFQ65G3, without its tail. -/
theorem hostCode (h1 : F 0 < 2 ^ 256) (h2 : F 2 < 2 ^ 256) : Host.HostCodeT E (F 0) (F 2) where
  implLt := h1
  helperLt := h2
  i0 := push_img h0 hb 0 0 (by decide)
  i61606 := push_img h0 hb 61606 2 (by decide)
  a := codeAt_img h0 33 Host.tA (by decide +kernel)
  e := codeAt_img h0 61200 Host.tE (by decide +kernel)
  n := codeAt_img h0 61639 Host.tN (by decide +kernel)
  jd := jdI h0 Host.hostJDT (by decide +kernel)
  jt := h0.jd 61846 (by decide +kernel)
  jk := h0.jd 61930 (by decide +kernel)

theorem jtail : E.toEnv.jd 52846 = true := h0.jd 52846 (by decide +kernel)

end

section
variable {F : Nat → Nat} {E : Env3} (h0 : I0.Ok F E)
include h0

theorem glue : CodeAt E.toEnv.code 52846 Q.glueBG3 := codeAt_img h0 52846 _ (by decide +kernel)

theorem inv : CodeAt E.toEnv.code 53388 (Q.invCode 3296) := codeAt_img h0 53388 _ (by decide +kernel)

theorem gjd : ∀ t ∈ ([52949, 53012, 53075, 53138, 53201, 53264, 53364, 53388] : List Nat), E.toEnv.jd t = true := jdI h0 _ (by decide +kernel)

end

/-- The frames of the calls of the contract to itself: `cal K` runs the runtime of DFQ65G3H on the calldata K, and
    the call returns the bytes that this frame returns. -/
structure SelfH (F : Nat → Nat) (E : Env3) (cal : List Nat → Env3) : Prop where
  cd : ∀ K, (cal K).toEnv.cd = cdOfL K
  size : ∀ K, (cal K).cdsize = K.length
  ok : ∀ K, I1.Ok F (cal K)
  lt : ∀ K p, (cal K).toEnv.code p < 256
  self : ∀ K, (cal K).self = F 0
  ret : ∀ K B m', Reach3 (cal K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call (F 2) K = some B ∧ ∀ v ∈ B, v < 256

theorem dispH_bytes (a : Nat) : (assemble (G87.dispH a)).map UInt8.toNat =
    (assemble [Op.push 32 a]).map UInt8.toNat ++ [0x80, 0x30, 0x14, 0x61, 0x03, 0x7d] := by
  simp only [G87.dispH, assemble, List.flatMap_cons, List.flatMap_nil, List.map_append, List.append_nil]
  rfl

/-- The forward kernels of DFQ65G3H in a frame of a call of the contract to itself. -/
theorem kernelCode {F : Nat → Nat} {E : Env3} (h1 : I1.Ok F E) (hb : ∀ p, E.toEnv.code p < 256)
    (hself : E.self = F 0) (hsl : F 0 < 2 ^ 256) : Host.KernelCodeH65 E where
  disp :=
    { self := hself ▸ hsl
      head := by
        rw [dispH_bytes, hself]
        refine codeAt_append _ 0 _ _ (push_img h1 hb 0 0 (by decide)) ?_
        rw [push32_len]
        exact codeAt_img h1 33 _ (by decide +kernel)
      headJ := by rw [h1.code _ (by decide)]; decide +kernel
      selD := h1.jd _ (by decide +kernel)
      selJ := by rw [h1.code _ (by decide)]; decide +kernel
      sel := codeAt_img h1 894 _ (by decide +kernel)
      selI := by rw [h1.code _ (by decide)]; decide +kernel
      kerD := h1.jd _ (by decide +kernel)
      kerJ := by rw [h1.code _ (by decide)]; decide +kernel }
  code := by
    constructor <;> first
      | exact codeAt_img h1 _ _ (by decide +kernel)
      | exact h1.jd _ (by decide +kernel)
      | (rw [h1.code _ (by decide)]; decide +kernel)
  hint := codeAt_img h1 _ _ (by decide +kernel)
  dests := fun p hp => by
    have : (Hint.hintDests.all fun p => I1.jd (40792 + p)) = true := by decide +kernel
    exact h1.jd _ (List.all_eq_true.mp this p hp)

/-- The kernels answer as those of DFQ65G3. -/
theorem selfCall {F : Nat → Nat} {E : Env3} {cal : List Nat → Env3} (X : SelfH F E cal) (hsl : F 0 < 2 ^ 256) :
    Host.SelfCallH65 E (F 2) cal where
  cd := X.cd
  size := X.size
  code K := kernelCode (X.ok K) (X.lt K) (X.self K) hsl
  ret := X.ret

end MLDSA.KS.H4.V65G3
