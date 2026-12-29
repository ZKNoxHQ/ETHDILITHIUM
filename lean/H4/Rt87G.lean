/- SPDX-License-Identifier: MIT
   The code hypotheses of the proof of DFQ87G3 (host and tail) for a frame that runs the image I0s (the runtime without
   its tail, for the host) or I0 (for the tail), and those of the kernels in the frames of the calls of DFQ87G3H to
   itself. The kernels of DFQ87G3H are 91 bytes after those of DFQ87G3 (H4/K87G3Fwd.lean). -/
import H4.Glue
import H4.V87G3
import H4.K87G3Fwd
import L18e.Refill
import L18f.TailS
import L14b.RtCode87
set_option autoImplicit false

set_option linter.deprecated false
set_option maxRecDepth 200000

namespace MLDSA.KS.H4.V87G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.H4.Sim MLDSA.KS.Fwd
open MLDSA.KS.Q (cdOfL)
open _root_.L14b (codeAt_append push32_len)
open L18b (HostCode87G hostJD)

theorem jdI {I : Img} {F : Nat → Nat} {E : Env3} (h : I.Ok F E) (L : List Nat) (hL : L.all I.jd = true) :
    ∀ d ∈ L, E.toEnv.jd d = true := fun d hd => h.jd d (List.all_eq_true.mp hL d hd)

section
variable {F : Nat → Nat} {E : Env3} (h0 : I0s.Ok F E) (hb : ∀ p, E.toEnv.code p < 256)
include h0

include hb in
/-- The host of DFQ87G3, without its tail. -/
theorem hostCode (h1 : F 0 < 2 ^ 256) (h2 : F 2 < 2 ^ 256) (h4 : F 3 < 2 ^ 256) (h5 : F 4 < 2 ^ 256) :
    HostCode87G E (F 0) (F 2) (F 3) (F 4) where
  implLt := h1
  helperLt := h2
  fwLt := h4
  tLt := h5
  i0 := push_img h0 hb 0 0 (by decide)
  i57337 := push_img h0 hb 57337 2 (by decide)
  i57370 := push_img h0 hb 57370 3 (by decide)
  i57772 := push_img h0 hb 57772 4 (by decide)
  a := codeAt_img h0 33 L18b.hA (by decide +kernel)
  e := codeAt_img h0 56858 L18b.hE (by decide +kernel)
  f := codeAt_img h0 57403 L18b.hF (by decide +kernel)
  n := codeAt_img h0 57805 L18b.hN (by decide +kernel)
  l := codeAt_img h0 58506 L18b.hL (by decide +kernel)
  w := codeAt_img h0 58914 L18b.hW (by decide +kernel)
  jd := jdI h0 hostJD (by decide +kernel)
  jtail := h0.jd 50815 (by decide +kernel)

end

section
variable {F : Nat → Nat} {E : Env3} (h0 : I0.Ok F E)
include h0

theorem glue : CodeAt E.toEnv.code 50815 L18d.glueG3 := codeAt_img h0 50815 _ (by decide +kernel)

theorem inv : CodeAt E.toEnv.code 51503 L18d.invCodeG := codeAt_img h0 51503 _ (by decide +kernel)

theorem gjd : ∀ t ∈ L18d.jdG 50815, E.toEnv.jd t = true := jdI h0 _ (by decide +kernel)

end

/-- The frames of the calls of the contract to itself: `cal K` runs the runtime of DFQ87G3H on the calldata K, and
    the call returns the bytes that this frame returns. -/
structure SelfH (F : Nat → Nat) (E : Env3) (cal : List Nat → Env3) : Prop where
  cd : ∀ K, (cal K).toEnv.cd = cdOfL K
  size : ∀ K, (cal K).cdsize = K.length
  ok : ∀ K, I1.Ok F (cal K)
  lt : ∀ K p, (cal K).toEnv.code p < 256
  self : ∀ K, (cal K).self = F 0
  ret : ∀ K B m', Reach3 (cal K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call (F 3) K = some B ∧ ∀ v ∈ B, v < 256

theorem dispH_bytes (a : Nat) : (assemble (G87.dispH a)).map UInt8.toNat =
    (assemble [Op.push 32 a]).map UInt8.toNat ++ [0x80, 0x30, 0x14, 0x61, 0x03, 0x7d] := by
  simp only [G87.dispH, assemble, List.flatMap_cons, List.flatMap_nil, List.map_append, List.append_nil]
  rfl

/-- The forward kernels of DFQ87G3H in a frame of a call of the contract to itself. -/
theorem kernelCode {F : Nat → Nat} {E : Env3} (h1 : I1.Ok F E) (hb : ∀ p, E.toEnv.code p < 256)
    (hself : E.self = F 0) (hsl : F 0 < 2 ^ 256) : G87.Disp87G E ∧ G87.Kern87G3 E.toEnv :=
  ⟨{ self := hself ▸ hsl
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
     kerJ := by rw [h1.code _ (by decide)]; decide +kernel },
   { code := codeAt_img h1 35869 _ (by decide +kernel)
     jd := fun p hp => jdI h1 _ (by decide +kernel) p hp }⟩

/-- The code of the kernels of DFQ87G3H in a frame. -/
def KC (G : Env3) : Prop := G87.Disp87G G ∧ G87.Kern87G3 G.toEnv

theorem fwdSpec : L18b.FwdSpec87G KC where
  hint F h hsel hsz _ mem rds := G87.fwd87g3_hints_noble F h.1 h.2 hsel hsz mem rds
  resp F h hsel hsz hz mem rds := G87.fwd87g3_resp F h.1 h.2 hsel hsz hz mem rds
  draw F h hsel hsz js ss hrec mem rds hmem := G87.fwd87g3_draw F h.1 h.2 hsel hsz js ss hrec mem rds hmem

theorem fwdRaw : L18e.FwdRaw87G KC :=
  fun E h hsel h1 h2 h3 c hc hraw mem rds => G87.fwd87g3_raw E h.1 h.2 hsel h1 h2 h3 c hc hraw mem rds

/-- The kernels answer as those of DFQ87G3. -/
theorem selfCall {F : Nat → Nat} {E : Env3} {cal : List Nat → Env3} (X : SelfH F E cal) (hsl : F 0 < 2 ^ 256) :
    L18b.SelfCall87G E (F 3) KC cal where
  cd := X.cd
  size := X.size
  code K := kernelCode (X.ok K) (X.lt K) (X.self K) hsl
  ret := X.ret

end MLDSA.KS.H4.V87G3
