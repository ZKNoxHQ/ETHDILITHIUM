/- SPDX-License-Identifier: MIT
   The answers of the four helpers of the hinted hash as answers of a CALL: when the account at `a` runs the code of a
   helper, the hypotheses on the hinted hash that the verifiers use (`hint`, `hint1` and `hint2` of `HEnv44`, `HEnv65` and
   `HEnv87`) hold. No property of Keccak is assumed: the helpers compute it. -/
import H4.Run65x
import H4.Run65g
import H4.Run87x
import H4.Run87g
import L4e.ShakeM
import MLDSA.KS.Q.Tail
import MLDSA.KS.Host.Ctx800
import MLDSA.KS.Host.ShakeLink
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host
open MLDSA.KS.Q (wordBytes)

/-- The account at `a` runs the code `N` of `n` bytes, as seen from the frame E: `hf K` is the frame of a call with the
    calldata K, and the call returns the bytes that this frame returns. K is a list of numbers, the calldata holds their
    low bytes. -/
structure HelperAt (E : Env3) (a N n : Nat) (J : List Nat) (hf : List Nat → Env3) : Prop where
  code : ∀ K, HCode (hf K) N n J
  cd : ∀ K, K.length < 2^32 → Cd (hf K) (K.map (· % 256))
  ret : ∀ K B, K.length < 2^32 → RunEnd (hf K) ⟨0, [], fun _ => 0, 0⟩ [] (.ret B) → E.toEnv.call a K = some B

theorem HelperAt.cdb {E : Env3} {a N n : Nat} {J : List Nat} {hf : List Nat → Env3} (X : HelperAt E a N n J hf) (K : List Nat)
    (hb : ∀ v ∈ K, v < 256) (hl : K.length < 2^32) : Cd (hf K) K := by
  have h := X.cd K hl
  rwa [Helper.map_mod_of_bytes K hb] at h

theorem app_lt {a b : List Nat} (ha : ∀ v ∈ a, v < 256) (hb : ∀ v ∈ b, v < 256) : ∀ v ∈ a ++ b, v < 256 := fun v h =>
  (List.mem_append.mp h).elim (ha v) (hb v)

theorem wb_bytes (x : Nat) : ∀ v ∈ wordBytes x, v < 256 := by
  intro v h
  obtain ⟨i, -, rfl⟩ := List.mem_map.mp h
  exact Nat.mod_lt _ (by decide)

theorem absorbN_lt : ∀ (n : Nat) (S : Nat → Nat) (I : List Nat) (i : Nat), absorbN keccakF n S I i < 2^64 := by
  intro n
  induction n with
  | zero => intro S I i; exact keccakF_lt _ _
  | succ n ih => intro S I i; exact ih _ _ _

theorem absorbK_lt (T : List Nat) : ∀ i, absorb keccakF T i < 2^64 := absorbN_lt _ _ _

/-- What the helpers of 44 and 65 answer. -/
def Hint65 (E : Env3) (a : Nat) : Prop :=
  ∀ w H T : List Nat, w.length = 768 → H.length = 600 → 66 ≤ T.length → T.length < 128 → (∀ v ∈ w, v < 256) → (∀ v ∈ H, v < 256) →
    (∀ v ∈ T, v < 256) → ∃ out, E.toEnv.call a (w ++ H ++ T) = some out ∧ Out65 (shakeP keccakF T 64 ++ w) H out

theorem hint65_of {E : Env3} {a N n : Nat} {J : List Nat} {hf : List Nat → Env3} (X : HelperAt E a N n J hf)
    {B : List Blk} {J' K' : List Nat} {pb pe r1 r2 re : Nat} (V : ∀ G : Env3, HCode G N n J → V65 G B J' K' pb pe r1 r2 re) : Hint65 E a := by
  intro w H T hw hH hT1 hT2 hwb hHb hTb
  have hb := app_lt (app_lt hwb hHb) hTb
  have hl : (w ++ H ++ T).length < 2^32 := by rw [List.length_append, List.length_append]; omega
  obtain ⟨out, h, O⟩ := run65 (hf _) B J' K' pb pe r1 r2 re (V _ (X.code _)) w H T hw hH ⟨hT1, hT2⟩ hwb hHb hTb (X.cdb _ hb hl) 0 [] (fun _ => 0)
    (fun _ => by decide)
  exact ⟨out, X.ret _ _ hl h, O⟩

/-- The hypothesis `hint` on helper65x.hex (DFQ44X2H and DFQ65X2H). -/
theorem hint65x {E : Env3} {a : Nat} {hf : List Nat → Env3} (X : HelperAt E a X65x.N X65x.size X65x.dests hf) : Hint65 E a := hint65_of X X65x.v65

/-- The hypothesis `hint` on helper65g.hex (DFS44G3H and DFQ65G3H). -/
theorem hint65g {E : Env3} {a : Nat} {hf : List Nat → Env3} (X : HelperAt E a X65g.N X65g.size X65g.dests hf) : Hint65 E a := hint65_of X X65g.v65

/-- What the helpers of 87 answer to the first call. -/
def Hint87a (E : Env3) (a : Nat) : Prop :=
  ∀ tg s H T : List Nat, tg.length = 32 → tg.getD 0 0 = 1 → (∀ v ∈ tg, v < 256) → s.length = 64 → H.length = 600 → T.length < 128 →
    (∀ v ∈ s, v < 256) → (∀ v ∈ H, v < 256) → (∀ v ∈ T, v < 256) →
    ∃ out, E.toEnv.call a (tg ++ s ++ H ++ T) = some out ∧ Out87a (absorb keccakF T) H s out

/-- What the helpers of 87 answer to the second call. -/
def Hint87b (E : Env3) (a : Nat) : Prop :=
  ∀ tg w H X T s : List Nat, tg.length = 32 → tg.getD 0 0 = 2 → (∀ v ∈ tg, v < 256) → w.length = 1024 → H.length = 600 → X.length = 800 →
    (∀ v ∈ w, v < 256) → (∀ v ∈ H, v < 256) → (∀ v ∈ X, v < 256) → St4 (fun x => X.getD x 0) 0 (mid87 (absorb keccakF T) H s) →
    ∃ out, E.toEnv.call a (tg ++ w ++ H ++ X) = some out ∧ Out87b (shakeP keccakF T 64 ++ w) H out

section
variable {E : Env3} {a N n : Nat} {J : List Nat} {hf : List Nat → Env3} (X : HelperAt E a N n J hf)
  {B : List Blk} {J' K' : List Nat} (V : ∀ G : Env3, HCode G N n J → V87 G B J' K')
include X V

theorem hint87a_of : Hint87a E a := by
  intro tg s H T h1 h2 h3 hs hH hT hsb hHb hTb
  have hb := app_lt (app_lt (app_lt h3 hsb) hHb) hTb
  have hl : (tg ++ s ++ H ++ T).length < 2^32 := by simp only [List.length_append]; omega
  obtain ⟨out, h, O⟩ := run87a (hf _) B J' K' (V _ (X.code _)) tg s H T h1 h2 hs hH hT hsb hTb (X.cdb _ hb hl) 0 [] (fun _ => 0) (fun _ => by decide)
  exact ⟨out, X.ret _ _ hl h, O⟩

theorem hint87b_of : Hint87b E a := by
  intro tg w H Y T s h1 h2 h3 hw hH hY hwb hHb hYb hS
  have hb := app_lt (app_lt (app_lt h3 hwb) hHb) hYb
  have hl : (tg ++ w ++ H ++ Y).length < 2^32 := by simp only [List.length_append]; omega
  obtain ⟨out, h, O⟩ := run87b (hf _) B J' K' (V _ (X.code _)) tg w H Y h1 h2 hw hH hY hwb hHb (absorb keccakF T) (absorbK_lt T) s hS
    (X.cdb _ hb hl) 0 [] (fun _ => 0) (fun _ => by decide)
  exact ⟨out, X.ret _ _ hl h, O⟩

/-- 64 bytes alone: the first 136 bytes of SHAKE256. -/
theorem shake87_of (I : List Nat) (h : I.length = 64) : E.toEnv.call a I = some (Host.M.shakeM I) :=
  X.ret _ _ (by omega) (run87e (hf _) B J' K' (V _ (X.code _)) (I.map (· % 256)) (by rw [List.length_map, h]) (Helper.map_mod_bytes I)
    (X.cd _ (by omega)) 0 [])

end

end MLDSA.KS.H4
