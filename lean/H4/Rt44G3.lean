/- SPDX-License-Identifier: MIT
   The code hypotheses of the proof of DFS44G3 (host and tail) for a frame that runs the image I0s (the runtime without
   its tail, for the host) or I0 (for the tail), and those of the hint decoder in the frames of the calls of DFS44G3H to
   itself. The decoder of DFS44G3H is 91 bytes after that of DFS44G3 (H4/K44G3Kern.lean). -/
import H4.Glue
import H4.V44G3
import H4.K44G3Kern
import L16k.HintRt
import H4.W44G
set_option autoImplicit false

set_option linter.deprecated false
set_option maxRecDepth 200000

namespace MLDSA.KS.H4.V44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim
open MLDSA.KS.Q (cdOfL wordBytes)
open MLDSA.KS.Dec (sizeOps size_plain size_run)
open MLDSA.KS.L5e (HintAcc44 HintOut44 idxOf44 cntOf44 noble_of_acc44)
open MLDSA.KS.H44 (kHint44 kHint44_len kHint44_sel)
open L16d.H (HintCall)
open L16k (r3_seg)

theorem jdI {I : Img} {F : Nat → Nat} {E : Env3} (h : I.Ok F E) (L : List Nat) (hL : L.all I.jd = true) :
    ∀ d ∈ L, E.toEnv.jd d = true := fun d hd => h.jd d (List.all_eq_true.mp hL d hd)

/-- The host of DFS44G3, without its tail. -/
theorem hostCode {F : Nat → Nat} {E : Env3} (h0 : I0s.Ok F E) (hb : ∀ p, E.toEnv.code p < 256) (h1 : F 0 < 2 ^ 256)
    (h2 : F 2 < 2 ^ 256) (h3 : F 3 < 2^256) : L16d.H.HCode E (F 0) (F 2) (F 3) 53110 53046 where
  implLt := h1
  helperLt := h2
  fwLt := h3
  kszLt := by decide
  kofLt := by decide
  i0 := push_img h0 hb 0 0 (by decide)
  i48626 := push_img h0 hb 48626 2 (by decide)
  i48663 := push_img h0 hb 48663 3 (by decide)
  w48712 := codeAt_img h0 48712 _ (by decide +kernel)
  w48722 := codeAt_img h0 48722 _ (by decide +kernel)
  a := codeAt_img h0 33 _ (by decide +kernel)
  e := codeAt_img h0 48416 _ (by decide +kernel)
  f := codeAt_img h0 48659 _ (by decide +kernel)
  g := codeAt_img h0 48696 _ (by decide +kernel)
  h := codeAt_img h0 48715 _ (by decide +kernel)
  n := codeAt_img h0 48725 _ (by decide +kernel)
  jd := jdI h0 L16d.H.hostJD (by decide +kernel)
  jtail := h0.jd 19049 (by decide +kernel)

section
variable {F : Nat → Nat} {E : Env3} (h0 : I0.Ok F E)
include h0

theorem tcode : L16g.T.TCode E where
  jd := jdI h0 L16g.T.tailJD (by decide +kernel)
  c0 := codeAt_img h0 _ _ (by decide +kernel)
  c1 := codeAt_img h0 _ _ (by decide +kernel)
  c2 := codeAt_img h0 _ _ (by decide +kernel)
  c3 := codeAt_img h0 _ _ (by decide +kernel)
  c4 := codeAt_img h0 _ _ (by decide +kernel)
  c5 := codeAt_img h0 _ _ (by decide +kernel)
  c6 := codeAt_img h0 _ _ (by decide +kernel)
  c7 := codeAt_img h0 _ _ (by decide +kernel)
  c8 := codeAt_img h0 _ _ (by decide +kernel)
  c9 := codeAt_img h0 _ _ (by decide +kernel)
  c10 := codeAt_img h0 _ _ (by decide +kernel)
  c11 := codeAt_img h0 _ _ (by decide +kernel)
  c12 := codeAt_img h0 _ _ (by decide +kernel)

theorem code44 : L16b.Code44 E where
  guard := codeAt_img h0 _ _ (by decide +kernel)
  differs := codeAt_img h0 _ _ (by decide +kernel)
  kern := codeAt_img h0 _ _ (by decide +kernel)
  jdDiffers := h0.jd 23199 (by decide +kernel)

theorem inv : CodeAt E.toEnv.code 39897 L16c.invB := codeAt_img h0 _ _ (by decide +kernel)

end

/-- The frames of the calls of the contract to itself: `cal K` runs the runtime of DFS44G3H on the calldata K, and
    the call returns the bytes that this frame returns. -/
structure SelfH (F : Nat → Nat) (E : Env3) (cal : List Nat → Env3) : Prop where
  cd : ∀ K, (cal K).toEnv.cd = cdOfL K
  size : ∀ K, (cal K).cdsize = K.length
  ok : ∀ K, I1.Ok F (cal K)
  lt : ∀ K p, (cal K).toEnv.code p < 256
  self : ∀ K, (cal K).self = F 0
  ret : ∀ K B m', Reach3 (cal K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call (F 3) K = some B ∧ ∀ v ∈ B, v < 256

def d0 : List Op := [.dup 1, .other 48, .other 20, .push 2 893]
def d1 : List Op := [.push 0 0, .cdl, .push 1 224, .shr, .dup 1, .push 4 0xface6501, .other 20, .push 2 1211]

/-- A straight piece of the code of an image. -/
theorem seg_img {E : Env3} (P : List Op) (pc n : Nat)
    (hk : seg3OK P = true ∧ (assemble P).length = n) (hc : CodeAt E.toEnv.code pc ((assemble P).map UInt8.toNat))
    (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (st' : List Nat) (mem' : Nat → Nat) (m' : Nat)
    (hr : run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Reach3 E (.run ⟨pc, st, mem, rds⟩, m) (.run ⟨pc + n, st', mem', rds⟩, m') := by
  have := reach3_seg E P (seg3OK_sound _ hk.1) pc st mem rds m st' mem' m' hc hr
  rwa [hk.2] at this

/-- From the first byte of the runtime to the hint decoder. -/
theorem hint_dispatch {F : Nat → Nat} {E : Env3} (h1 : I1.Ok F E) (hb : ∀ p, E.toEnv.code p < 256) (hsl : F 0 < 2^256)
    (hself : E.self = F 0) (hsel : wshr 224 (cdword E.toEnv.cd 0) = 0xface6501) (hsz : E.cdsize = 116) (mem : Nat → Nat) (rds m : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, m) (.run ⟨18404, [0xface6501, F 0], mem, rds⟩, m) := by
  have cb : ∀ p v, I1.has p (p + 1) = true → natCode I1.N I1.n p = v → E.toEnv.code p = v := fun p v h e => (h1.code p h).trans e
  have hP : ∀ op ∈ [Op.push 32 (F 0)], Plain3 op := by
    intro op ho
    simp only [List.mem_singleton] at ho
    subst ho
    exact Or.inl ⟨⟨Nat.le_refl _, hsl⟩, rfl⟩
  have s := reach3_seg E [Op.push 32 (F 0)] hP 0 [] mem rds m [F 0] mem m (push_img h1 hb 0 0 (by decide)) rfl
  rw [show (0 : Nat) + (assemble [Op.push 32 (F 0)]).length = 33 by simp [assemble, enc, Evm.be_length]] at s
  replace s := reach3_trans s (seg_img d0 33 6 (by decide) (codeAt_img h1 _ _ (by decide +kernel)) _ _ _ _
    (893 :: (if E.self = F 0 then 1 else 0) :: F 0 :: []) mem m rfl)
  replace s := reach3_trans s (reach3_step (st3_jumpi_yes E 39 893 _ _ _ _ _
    (cb _ _ (by decide) (by decide +kernel)) (by rw [hself, if_pos rfl]; decide) (h1.jd 893 (by decide))))
  replace s := reach3_trans s (reach3_step (st3_jumpdest E 893 _ _ _ _ (cb _ _ (by decide) (by decide +kernel))))
  replace s := reach3_trans s (seg_img d1 894 15 (by decide) (codeAt_img h1 _ _ (by decide +kernel)) _ _ _ _
    (1211 :: (if 0xface6501 = (wshr 224 (cdword E.toEnv.cd 0)) then 1 else 0) :: (wshr 224 (cdword E.toEnv.cd 0)) :: F 0 :: []) mem m rfl)
  replace s := reach3_trans s (reach3_step (st3_jumpi_yes E 909 1211 _ _ _ _ _
    (cb _ _ (by decide) (by decide +kernel)) (by rw [hsel]; decide) (h1.jd 1211 (by decide))))
  replace s := reach3_trans s (reach3_step (st3_jumpdest E 1211 _ _ _ _ (cb _ _ (by decide) (by decide +kernel))))
  have s4 := reach3_seg E (sizeOps 116 18403) (size_plain _ _ (by decide) (by decide)) (1211 + 1)
    [wshr 224 (cdword E.toEnv.cd 0), F 0] mem rds m _ _ m (codeAt_img h1 _ _ (by decide +kernel)) (size_run E _ _ _ mem m)
  rw [show (assemble (sizeOps 116 18403)).length = 7 from rfl, if_pos hsz.symm] at s4
  replace s := reach3_trans s s4
  replace s := reach3_trans s (reach3_step (st3_jumpi_yes E (1211 + 1 + 7) 18403 1 _ mem rds m
    (cb _ _ (by decide) (by decide +kernel)) (by decide) (h1.jd 18403 (by decide))))
  replace s := reach3_trans s (reach3_step (st3_jumpdest E 18403 _ _ _ _ (cb _ _ (by decide) (by decide +kernel))))
  rw [hsel] at s
  exact s

/-- The hint parser of DFS44G3H, by its calls to itself. -/
theorem hintCall {F : Nat → Nat} {E : Env3} {cal : List Nat → Env3} (X : SelfH F E cal) (hsl : F 0 < 2 ^ 256) (sg : Nat) :
    HintCall E (F 3) sg := by
  generalize hK : kHint44 E.toEnv.cd sg = K
  have h1 := X.ok K
  have H : K44G3.HintCode44 (cal K) := ⟨codeAt_img h1 _ _ (by decide +kernel), jdI h1 _ (by decide +kernel)⟩
  have ecd : (cal K).toEnv.cd = cdOfL (kHint44 E.toEnv.cd sg) := by rw [X.cd, hK]
  have hsz : (cal K).cdsize = 116 := by rw [X.size, ← hK, kHint44_len]
  have d := hint_dispatch h1 (X.lt K) hsl (X.self K) (by rw [ecd]; exact kHint44_sel _ _) hsz (fun _ => 0) 0 0
  obtain ⟨r1, r2⟩ := K44G3.hints44_from (cal K) H hsz [0xface6501, F 0] (fun _ => 0) 0
  obtain ⟨r1, r2⟩ := noble_of_acc44 (cal K).toEnv.cd
    (fun B => ∃ m', Reach3 (cal K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m'))
    (∃ m', Reach3 (cal K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret (wordBytes 1), m'))
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', reach3_trans d hB⟩, ho⟩)
    (fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩)
  exact L16k.hintCall_of_frame E (cal K) (F 3) sg ecd (fun B m' h => by rw [hK]; exact X.ret K B m' h) r1 r2

end MLDSA.KS.H4.V44G3
