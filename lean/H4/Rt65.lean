/- SPDX-License-Identifier: MIT
   Derived from MLDSA/KS/Deploy/RtCode.lean.
   The code hypotheses of the proof of DFQ65X2 (host, challenge stage, tail) for a frame that runs the image
   I0, and those of the kernels, in the frames of the calls of DFQ65X2H to itself: the kernels are at the same
   place in the two contracts. -/
import H4.Glue
import H4.Kern
import H4.V65X2
import H4.W65
import MLDSA.KS.Deploy.RtCode
import MLDSA.KS.Deploy.RtInv
set_option autoImplicit false

set_option linter.deprecated false
set_option maxRecDepth 100000

namespace MLDSA.KS.H4.V65X2
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.H4.Sim
open MLDSA.KS.Host (HostCode KernelCode)
open MLDSA.KS.Rec (RecCode)
open MLDSA.KS.Q (cdOfL)
open MLDSA.KS.Deploy (codeAt_append push32_len dispX_bytes)

theorem jdI {I : Img} {F : Nat → Nat} {E : Env3} (h : I.Ok F E) (L : List Nat) (hL : L.all I.jd = true) :
    ∀ d ∈ L, E.toEnv.jd d = true := fun d hd => h.jd d (List.all_eq_true.mp hL d hd)

section
variable {F : Nat → Nat} {E : Env3} (h0 : I0.Ok F E) (hb : ∀ p, E.toEnv.code p < 256)
include h0

include hb in
/-- The host of DFQ65X2. -/
theorem hostCode (h1 : F 0 < 2 ^ 256) (h2 : F 1 < 2 ^ 256) (h3 : F 2 < 2 ^ 256) (h4 : F 3 < 2 ^ 256) :
    HostCode E (F 0) (F 1) (F 2) (F 3) where
  implLt := h1
  helperLt := h2
  hashLt := h3
  fwLt := h4
  i0 := push_img h0 hb 0 0 (by decide)
  i152 := push_img h0 hb 152 1 (by decide)
  i448 := push_img h0 hb 448 1 (by decide)
  i482 := push_img h0 hb 482 2 (by decide)
  i793 := push_img h0 hb 793 1 (by decide)
  i827 := push_img h0 hb 827 2 (by decide)
  i21963 := push_img h0 hb 21963 1 (by decide)
  i21996 := push_img h0 hb 21996 3 (by decide)
  a := codeAt_img h0 33 Host.hA (by decide +kernel)
  b := codeAt_img h0 699 Host.hB (by decide +kernel)
  c := codeAt_img h0 826 Host.hC (by decide +kernel)
  d := codeAt_img h0 860 Host.hD (by decide +kernel)
  e := codeAt_img h0 21557 Host.hE (by decide +kernel)
  f := codeAt_img h0 22029 Host.hF (by decide +kernel)
  g := codeAt_img h0 22951 Host.hG (by decide +kernel)
  h := codeAt_img h0 283 Host.hH (by decide +kernel)
  i := codeAt_img h0 481 Host.hI (by decide +kernel)
  j := codeAt_img h0 515 Host.hJ (by decide +kernel)
  k := codeAt_img h0 85 Host.hK (by decide +kernel)
  l := codeAt_img h0 185 Host.hL (by decide +kernel)
  m := codeAt_img h0 593 Host.hM (by decide +kernel)
  n := codeAt_img h0 22086 Host.hN (by decide +kernel)
  o := codeAt_img h0 22915 Host.hO (by decide +kernel)
  p := codeAt_img h0 22998 Host.hP (by decide +kernel)
  q := codeAt_img h0 24048 Host.hQ (by decide +kernel)
  r := codeAt_img h0 22409 Host.hR (by decide +kernel)
  s := codeAt_img h0 23490 Host.hS (by decide +kernel)
  jd := jdI h0 Host.hostJD (by decide +kernel)
  jt := h0.jd 22241 (by decide +kernel)
  jk := h0.jd 22289 (by decide +kernel)

include hb in
/-- The challenge stage of DFQ65X2 in the deployed runtime, with the terminal kernel T. -/
theorem recCode : RecCode E (F 4) where
  a := codeAt_img h0 22241 Rec.recA (by decide +kernel)
  imm := push_img h0 hb 22351 4 (by decide)
  t := codeAt_img h0 22384 Rec.recT (by decide +kernel)
  b := codeAt_img h0 22435 Rec.recB (by decide +kernel)
  c := codeAt_img h0 23082 Rec.recC (by decide +kernel)
  jd := jdI h0 Rec.recJD (by decide +kernel)
  jt := h0.jd 13182 (by decide +kernel)

theorem glue : CodeAt E.toEnv.code 13182 Q.glueBX := codeAt_img h0 13182 _ (by decide +kernel)

theorem inv : CodeAt E.toEnv.code 13745 (MLDSA.KS.Q.invCode 3360) := by
  rw [Deploy.invCode_split]
  exact codeAt_img h0 13745 _ (by decide +kernel)

theorem gjd : ∀ t ∈ ([13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745] : List Nat), E.toEnv.jd t = true :=
  jdI h0 _ (by decide +kernel)

end

/-- The jump destinations of the kernels. -/
def KJ0 : List Nat := [1036, 4857, 11030, 11039, 11068, 12002, 12342, 12470, 12514, 12558, 12602, 12646, 12690, 12697, 12720, 12738, 12756, 12774, 12792, 12810, 12817, 12849, 12857, 12865, 12873, 12881, 12889, 12897, 12905, 12913, 12921, 12929, 12937, 12945, 12953, 12961, 12969, 12977, 12985, 12993, 13001, 13009, 13017, 13025, 13033, 13041, 13049, 13057, 13065, 13073, 13081, 13089, 13097, 13100, 13125, 13154, 13163, 13173]

def KJ : List Nat := 1016 :: KJ0

/-- The kernels in the image of DFQ65X2. -/
def IK : Img := { N := I0.N, n := I0.n, win := [(33, 39), (1016, 13182)], J := KJ, any := false, im := [(0, 0)], nf := 5 }

/-- The frame of a call of DFQ65X2H to itself, seen as a frame of the kernels of DFQ65X2. -/
abbrev oldK (G : Env3) : Env3 := oldKern G 1016 0x54 0x35 KJ0

theorem ik_ok {F : Nat → Nat} {G : Env3} (h : I1.Ok F G) : IK.Ok F (oldK G) := by
  have w1 : winEq I0 I1 33 39 = true := by decide +kernel
  have w2 : winEq I0 I1 1016 1033 = true := by decide +kernel
  have w3 : winEq I0 I1 1035 13182 = true := by decide +kernel
  have hc : ∀ a b, I1.has a b = true → winEq I0 I1 a b = true → ∀ p, a ≤ p → p < b → p ≠ 39 → p ≠ 1033 → p ≠ 1034 →
      (oldK G).toEnv.code p = natCode I0.N I0.n p := by
    intro a b h1 h2 p h3 h4 h5 h6 h7
    show oldCode _ _ _ _ _ = _
    rw [oldCode, if_neg h5, if_neg h6, if_neg h7, h.code p (I1.has_mono _ _ _ _ h1 h3 h4), winEq_sound h2 p h3 h4]
  refine ⟨?_, ?_, ?_⟩
  · intro p hp
    simp only [Img.has, IK, List.any_cons, List.any_nil, Bool.or_false, Bool.or_eq_true, Bool.and_eq_true, Nat.ble_eq] at hp
    show _ = natCode I0.N I0.n p
    by_cases e1 : p = 1033
    · subst e1; exact (show natCode I0.N I0.n 1033 = 0x54 by decide +kernel).symm
    by_cases e2 : p = 1034
    · subst e2; exact (show natCode I0.N I0.n 1034 = 0x35 by decide +kernel).symm
    rcases hp with hp | hp
    · exact hc 33 39 (by decide) w1 p hp.1 (by omega) (by omega) e1 e2
    · by_cases h3 : p < 1033
      · exact hc 1016 1033 (by decide) w2 p hp.1 h3 (by omega) e1 e2
      · exact hc 1035 13182 (by decide) w3 p (by omega) (by omega) (by omega) e1 e2
  · intro d hd
    have : (IK.J.all fun d => Nat.beq d 1016 || (Nat.ble 1036 d && KJ0.any (Nat.beq d))) = true := by decide +kernel
    have hd : KJ.any (Nat.beq d) = true := by simpa [Img.jd, IK] using hd
    obtain ⟨x, h1, h2⟩ := List.any_eq_true.mp hd
    rw [Nat.eq_of_beq_eq_true h2]
    exact List.all_eq_true.mp this x h1
  · intro e he
    obtain rfl := List.mem_singleton.mp he
    obtain ⟨a, b⟩ := h.imm (0, 0) (by decide)
    refine ⟨a, ?_⟩
    rw [← b]
    apply wordN_congr'
    intro i hi
    show oldCode _ _ _ _ _ = _
    rw [oldCode, if_neg (by omega), if_neg (by omega), if_neg (by omega)]

theorem byte_img {I : Img} {F : Nat → Nat} {E : Env3} (h : I.Ok F E) (p v : Nat) (hv : (I.has p (p + 1) && Nat.beq (natCode I.N I.n p) v) = true) :
    E.toEnv.code p = v := by
  rw [Bool.and_eq_true] at hv
  rw [h.code p hv.1]
  exact Nat.eq_of_beq_eq_true hv.2

section
variable {F : Nat → Nat} {E : Env3} (h1 : IK.Ok F E) (hb : ∀ p, E.toEnv.code p < 256)
include h1 hb

theorem dispX (hself : E.self = F 0) (hsl : F 0 < 2 ^ 256) : Dec.DispX E where
  self := hself ▸ hsl
  head := by
    rw [dispX_bytes, hself]
    apply codeAt_append
    · exact push_img h1 hb 0 0 (by decide)
    · rw [push32_len]; exact codeAt_img h1 (33) ((assemble [Op.other 0x30, Op.other 0x14, Op.push 2 1016]).map UInt8.toNat) (by decide +kernel)
  headJ := byte_img h1 (38) 0x57 (by decide +kernel)
  selD := h1.jd _ (by decide +kernel)
  selJ := byte_img h1 (1016) 0x5b (by decide +kernel)
  sel := codeAt_img h1 (1017) ((assemble Dec.selX).map UInt8.toNat) (by decide +kernel)
  selI := byte_img h1 (1031) 0x57 (by decide +kernel)
  kerD := h1.jd _ (by decide +kernel)
  kerJ := byte_img h1 (1036) 0x5b (by decide +kernel)

theorem respCode : Dec.RespCode E 1037 where
  entry := codeAt_img h1 (1037) ((assemble (Dec.entryOps 1037)).map UInt8.toNat) (by decide +kernel)
  entryJ := byte_img h1 (1037 + 8) 0x57 (by decide +kernel)
  dec := codeAt_img h1 (1037 + 9) (Dec.decB) (by decide +kernel)
  push := codeAt_img h1 (1037 + 3816) ((assemble [Op.push 2 (1037 + 9993)]).map UInt8.toNat) (by decide +kernel)
  pushJ := byte_img h1 (1037 + 3819) 0x57 (by decide +kernel)
  bodyJ := byte_img h1 (1037 + 3820) 0x5b (by decide +kernel)
  body := codeAt_img h1 (1037 + 3821) (Fwd.bodyB) (by decide +kernel)
  bodyR := byte_img h1 (1037 + 9992) 0xf3 (by decide +kernel)
  rejJ := byte_img h1 (1037 + 9993) 0x5b (by decide +kernel)
  rejD := h1.jd _ (by decide +kernel)
  rej := codeAt_img h1 (1037 + 9994) ((assemble Dec.rejectOps).map UInt8.toNat) (by decide +kernel)
  rejR := byte_img h1 (1037 + 10001) 0xf3 (by decide +kernel)

theorem drawCode : Dec.DrawCode E 1037 where
  entry := codeAt_img h1 (1037) ((assemble (Dec.entryOps 1037)).map UInt8.toNat) (by decide +kernel)
  entryJ := byte_img h1 (1037 + 8) 0x57 (by decide +kernel)
  otherD := h1.jd _ (by decide +kernel)
  otherJ := byte_img h1 (1037 + 10002) 0x5b (by decide +kernel)
  hint := codeAt_img h1 (1037 + 10003) ((assemble (Dec.sizeOps 93 (1037 + 11305))).map UInt8.toNat) (by decide +kernel)
  hintJ := byte_img h1 (1037 + 10010) 0x57 (by decide +kernel)
  draw := codeAt_img h1 (1037 + 10011) ((assemble (Dec.sizeOps 160 (1037 + 10031))).map UInt8.toNat) (by decide +kernel)
  drawJ := byte_img h1 (1037 + 10018) 0x57 (by decide +kernel)
  recD := h1.jd _ (by decide +kernel)
  recJ := byte_img h1 (1037 + 10031) 0x5b (by decide +kernel)
  path := codeAt_img h1 (1037 + 10032) (Dec.drawB) (by decide +kernel)
  liftJ := byte_img h1 (1037 + 10965) 0x5b (by decide +kernel)
  lift := codeAt_img h1 (1037 + 10966) (Fwd.liftB) (by decide +kernel)
  liftP := codeAt_img h1 (1037 + 11301) ([0x61, (1037 + 3820) / 256, (1037 + 3820) % 256, 0x56]) (by decide +kernel)
  bodyD := h1.jd _ (by decide +kernel)
  bodyJ := byte_img h1 (1037 + 3820) 0x5b (by decide +kernel)
  body := codeAt_img h1 (1037 + 3821) (Fwd.bodyB) (by decide +kernel)
  bodyR := byte_img h1 (1037 + 9992) 0xf3 (by decide +kernel)

theorem hintEntry : Hint.HintEntry E 1037 where
  entry := codeAt_img h1 (1037) ((assemble (Dec.entryOps 1037)).map UInt8.toNat) (by decide +kernel)
  entryJ := byte_img h1 (1037 + 8) 0x57 (by decide +kernel)
  otherD := h1.jd _ (by decide +kernel)
  otherJ := byte_img h1 (1037 + 10002) 0x5b (by decide +kernel)
  hint := codeAt_img h1 (1037 + 10003) ((assemble (Dec.sizeOps 93 (1037 + 11305))).map UInt8.toNat) (by decide +kernel)
  hintJ := byte_img h1 (1037 + 10010) 0x57 (by decide +kernel)

/-- The forward kernel of DFQ65X2 in a frame of a call of the contract to itself. -/
theorem kernelCode (hself : E.self = F 0) (hsl : F 0 < 2 ^ 256) : Host.KernelCode E where
  disp := dispX h1 hb hself hsl
  resp := respCode h1 hb
  draw := drawCode h1 hb
  entry := hintEntry h1 hb
  hint := codeAt_img h1 (1037 + 11305) (Hint.hintBX) (by decide +kernel)
  dests := fun _ hp => jdI h1 (Hint.hintDests.map (1037 + ·)) (by decide +kernel) _ (List.mem_map_of_mem hp)

/-- The raw path of the forward kernel of DFQ65X2 in a frame of a call of the contract to itself. -/
theorem rawCode : Dec.RawCode E 1037 where
  entry := codeAt_img h1 (1037) ((assemble (Dec.entryOps 1037)).map UInt8.toNat) (by decide +kernel)
  entryJ := byte_img h1 (1037 + 8) 0x57 (by decide +kernel)
  otherD := h1.jd _ (by decide +kernel)
  otherJ := byte_img h1 (1037 + 10002) 0x5b (by decide +kernel)
  hint := codeAt_img h1 (1037 + 10003) ((assemble (Dec.sizeOps 93 (1037 + 11305))).map UInt8.toNat) (by decide +kernel)
  hintJ := byte_img h1 (1037 + 10010) 0x57 (by decide +kernel)
  draw := codeAt_img h1 (1037 + 10011) ((assemble (Dec.sizeOps 160 (1037 + 10031))).map UInt8.toNat) (by decide +kernel)
  drawJ := byte_img h1 (1037 + 10018) 0x57 (by decide +kernel)
  raw := codeAt_img h1 (1037 + 10019) ((assemble (Dec.rawOps 1037)).map UInt8.toNat) (by decide +kernel)
  rawJ := byte_img h1 (1037 + 10030) 0x56 (by decide +kernel)
  liftD := h1.jd _ (by decide +kernel)
  liftJ := byte_img h1 (1037 + 10965) 0x5b (by decide +kernel)
  lift := codeAt_img h1 (1037 + 10966) (Fwd.liftB) (by decide +kernel)
  liftP := codeAt_img h1 (1037 + 11301) ([0x61, (1037 + 3820) / 256, (1037 + 3820) % 256, 0x56]) (by decide +kernel)
  bodyD := h1.jd _ (by decide +kernel)
  bodyJ := byte_img h1 (1037 + 3820) 0x5b (by decide +kernel)
  body := codeAt_img h1 (1037 + 3821) (Fwd.bodyB) (by decide +kernel)
  bodyR := byte_img h1 (1037 + 9992) 0xf3 (by decide +kernel)

end

/-- The frames of the calls of the contract to itself: `cal K` runs the runtime of DFQ65X2H on the calldata K, and
    the call returns the bytes that this frame returns. -/
structure SelfH (F : Nat → Nat) (E : Env3) (cal : List Nat → Env3) : Prop where
  cd : ∀ K, (cal K).toEnv.cd = cdOfL K
  size : ∀ K, (cal K).cdsize = K.length
  ok : ∀ K, I1.Ok F (cal K)
  lt : ∀ K p, (cal K).toEnv.code p < 256
  self : ∀ K, (cal K).self = F 0
  ret : ∀ K B m', Reach3 (cal K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call (F 3) K = some B ∧ ∀ v ∈ B, v < 256

theorem disp {F : Nat → Nat} {G : Env3} (h : I1.Ok F G) : DispH G.toEnv.code 1016 := by
  constructor
  case h0 => exact (h.imm (0, 0) (by decide)).1
  case hp => decide
  all_goals (rw [h.code _ (by decide)]; decide +kernel)

/-- The kernels answer as those of DFQ65X2. -/
theorem selfCall {F : Nat → Nat} {E : Env3} {cal : List Nat → Env3} (X : SelfH F E cal) (hsl : F 0 < 2 ^ 256) :
    Host.SelfCall E (F 3) fun K => oldK (cal K) where
  cd := X.cd
  size := X.size
  code K := kernelCode (ik_ok (X.ok K)) (fun p => by
    show oldCode _ _ _ _ _ < _
    unfold oldCode
    split
    · decide
    split
    · decide
    split
    · decide
    · exact X.lt K p) (X.self K) hsl
  ret K B m' h := by
    obtain ⟨n, h⟩ := h
    refine X.ret K B m' ⟨n, kern_ret (cal K) 1016 0x54 0x35 KJ0 (disp (X.ok K)) ?_ (by decide) (by decide) B n 0 m' _ rfl h⟩
    have : I1.jd 1016 = true ∧ KJ0.all I1.jd = true := by decide +kernel
    intro d hd
    rcases hd with rfl | hd
    · exact (X.ok K).jd _ this.1
    · exact (X.ok K).jd _ (List.all_eq_true.mp this.2 d hd)

theorem selfRaw {F : Nat → Nat} {E : Env3} {cal : List Nat → Env3} (X : SelfH F E cal) (K : List Nat) :
    Dec.RawCode (oldK (cal K)) 1037 :=
  rawCode (ik_ok (X.ok K)) (fun p => by
    show oldCode _ _ _ _ _ < _
    unfold oldCode
    split
    · decide
    split
    · decide
    split
    · decide
    · exact X.lt K p)

end MLDSA.KS.H4.V65X2
