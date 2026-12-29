/- SPDX-License-Identifier: MIT
   L19c: the creation frame of L3 (MLDSA/KS/Deploy/Model.lean) with BYTE and MSTORE8, and CREATE in the world
   model of L15 with that frame.

   The constructors of the generic verifiers ZKNOX_dilithium{,65,87} (solc 0.8.30) rebuild their two kernels in
   memory with BYTE (0x1a) and MSTORE8 (0x53), which L3's model does not have: there the frame fails at the first
   BYTE (pc 20,177 of the 65 init code), so an L15 `Deployed` of these init codes is impossible. `xstep` is L3's
   `gstep FI` with these two instructions added (BYTE: byte i of x, big-endian, 0 for i ≥ 32; MSTORE8: the low byte
   of v at a); every other instruction is L3's (`xstep_other`).

   World: `createWX`, `ctxDX`, `DeployedX` are L15's `createW`, `ctxD`, `Deployed` with this frame (`ReturnsX`). -/
import L15.World
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy

/-- BYTE and MSTORE8, then every other instruction as L3's model. -/
def xbody (C : Ctx) (s : St (Nat → Nat)) (o : Nat) : Res (Nat → Nat) :=
  if o = 0x1a then
    match s.stack with
    | i :: x :: t => .run ⟨s.pc + 1, (if i < 32 then x / 256 ^ (31 - i) % 256 else 0) :: t, s.mem, s.made⟩
    | _ => .fail
  else if o = 0x53 then
    match s.stack with
    | a :: v :: t => .run ⟨s.pc + 1, t, writeMem s.mem a [v % 256], s.made⟩
    | _ => .fail
  else gbody FI C s o

/-- One instruction of the creation frame. -/
def xstep (C : Ctx) : Res (Nat → Nat) → Res (Nat → Nat)
  | .run s => xbody C s (C.code s.pc)
  | r => r

def xrun (C : Ctx) : Nat → Res (Nat → Nat) → Res (Nat → Nat)
  | 0, r => r
  | n + 1, r => xrun C n (xstep C r)

/-- Every instruction other than BYTE and MSTORE8 is a step of L3's model. -/
theorem xstep_other (C : Ctx) (s : St (Nat → Nat)) (h1 : C.code s.pc ≠ 0x1a) (h2 : C.code s.pc ≠ 0x53) :
    xstep C (.run s) = gstep FI C (.run s) := by
  show xbody C s (C.code s.pc) = (if true = true then gbody FI C s (C.code s.pc) else .fail)
  unfold xbody
  rw [if_neg h1, if_neg h2, if_pos rfl]

/-- The frame ends with RETURN (or STOP): its output and the accounts that it created. -/
def ReturnsX (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) : Prop := ∃ n, xrun C n start = .ret out made

theorem xrun_add (C : Ctx) (a b : Nat) (r : Res (Nat → Nat)) : xrun C (a + b) r = xrun C b (xrun C a r) := by
  induction a generalizing r with
  | zero => simp [xrun]
  | succ a ih => rw [Nat.add_right_comm, xrun, xrun, ih]

theorem xrun_halted (C : Ctx) (n : Nat) (r : Res (Nat → Nat)) (h : Halted r) : xrun C n r = r := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [xrun]
    cases r with
    | run s => exact absurd h id
    | _ => exact ih

/-- Reaching a state. -/
def ReachX (C : Ctx) (r r' : Res (Nat → Nat)) : Prop := ∃ n, xrun C n r = r'

theorem reachX_refl (C : Ctx) (r : Res (Nat → Nat)) : ReachX C r r := ⟨0, rfl⟩

theorem reachX_trans {C : Ctx} {a b c : Res (Nat → Nat)} (h1 : ReachX C a b) (h2 : ReachX C b c) : ReachX C a c := by
  obtain ⟨n, hn⟩ := h1
  obtain ⟨m, hm⟩ := h2
  exact ⟨n + m, by rw [xrun_add, hn, hm]⟩

theorem reachX_step {C : Ctx} {a b : Res (Nat → Nat)} (h : xstep C a = b) : ReachX C a b := ⟨1, h⟩

theorem reachX_halted_unique {C : Ctx} {a b c : Res (Nat → Nat)} (h1 : ReachX C a b) (h2 : ReachX C a c)
    (hb : Halted b) (hc : Halted c) : b = c := by
  obtain ⟨n, hn⟩ := h1
  obtain ⟨m, hm⟩ := h2
  rcases Nat.le_total n m with h | h
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [xrun_add, hn, xrun_halted C k b hb] at hm
    exact hm
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [xrun_add, hm, xrun_halted C k c hc] at hn
    exact hn.symm

/-- A frame returns at most one output. -/
theorem returnsX_unique {C : Ctx} {o1 o2 : List Nat} {m1 m2 : List (Nat × List Nat)} (h1 : ReturnsX C o1 m1)
    (h2 : ReturnsX C o2 m2) : o1 = o2 ∧ m1 = m2 := by
  have := reachX_halted_unique h1 h2 trivial trivial
  injection this with a b
  exact ⟨a, b⟩

/-! CREATE in the world model of L15, with this frame. -/

open Classical in
/-- CREATE in world w with k frames left (L15's `createW` with `ReturnsX`). -/
noncomputable def createWX (X : L15.Ext) (w : L15.World) : Nat → Nat → Nat → List Nat → Option (Nat × List Nat)
  | 0, _, _, _ => none
  | k + 1, self, v, I =>
    if (w (X.newAddr self I)).code ≠ [] ∨ X.newAddr self I = self then none
    else if h : ∃ c made, ReturnsX (L15.mkCtx X w (createWX X w k) (X.newAddr self I) I v) c made then
      some (X.newAddr self I, Classical.choose h)
    else none

/-- The creation frame of a creation transaction. -/
noncomputable def ctxDX (X : L15.Ext) (w : L15.World) (s : Nat) (init : List Nat) (v : Nat) : Ctx :=
  L15.mkCtx X w (createWX X w 1024) s init v

/-- **The creation transaction** from `creator` with init code `init` and value v created s and led from w to w'
    (L15's `Deployed`, with BYTE and MSTORE8 in the frame). -/
structure DeployedX (X : L15.Ext) (w : L15.World) (creator : Nat) (init : List Nat) (v : Nat) (s : Nat)
    (w' : L15.World) : Prop where
  addr : s = X.newAddr creator init
  fresh : (w s).code = []
  ran : ∃ out made, ReturnsX (ctxDX X w s init v) out made ∧ w' = L15.install w s out made

/-- A CREATE of the world whose init code returns c (and nothing else) at a fresh address gives c. -/
theorem createWX_of (X : L15.Ext) (w : L15.World) (k self v : Nat) (I c : List Nat)
    (hfree : (w (X.newAddr self I)).code = []) (hne : X.newAddr self I ≠ self)
    (hr : ∀ C : Ctx, C.code = codeOf I → C.size = I.length → C.value = v → ∃ made, ReturnsX C c made)
    (hu : ∀ C : Ctx, C.code = codeOf I → C.size = I.length → C.value = v → ∀ c' made, ReturnsX C c' made → c' = c) :
    createWX X w (k + 1) self v I = some (X.newAddr self I, c) := by
  have hx : ∃ c made, ReturnsX (L15.mkCtx X w (createWX X w k) (X.newAddr self I) I v) c made := by
    obtain ⟨made, h⟩ := hr (L15.mkCtx X w (createWX X w k) (X.newAddr self I) I v) rfl rfl rfl
    exact ⟨c, made, h⟩
  simp only [createWX]
  rw [if_neg (by rw [not_or]; exact ⟨fun h => h hfree, hne⟩), dif_pos hx]
  obtain ⟨made, hm⟩ := Classical.choose_spec hx
  rw [hu (L15.mkCtx X w (createWX X w k) (X.newAddr self I) I v) rfl rfl rfl _ made hm]

end L19c
