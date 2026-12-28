/- SPDX-License-Identifier: MIT
   L15: a world-level model of the EVM: accounts, message calls, CREATE and its persistence.

   **Accounts.** A world maps an address to an account: its code (bytes) and its storage. EXTCODEHASH
   of an account is `kec` of its code (0 for an account without code); `kec` (KECCAK256) is abstract, a
   function below 2^256 (`Ext`); so is the address that CREATE derives (`Ext.newAddr`).

   **Message calls.** `frame X w Q a I v` is the frame of a call of account a of world w with input I
   and value v: it runs the code of a (with the EVM's JUMPDEST analysis `isJD`), its calldata is I and
   its size |I|, SLOAD reads the storage of a, EXTCODECOPY/EXTCODESIZE/EXTCODEHASH read the accounts of
   w, and its STATICCALLs are answered by Q. A frame runs in Evm5 (L5f: Evm4 with EXTCODESIZE).

   Two oracles answer the calls, both by running the callee's frame, with a depth bound (1024 in the
   frames of a transaction):
   * `callI` (ideal): a call of a with input I returns what the run of the frame of a returns
     (`retOf`: the output of a RETURN; none if the frame reverts, fails or does not stop);
   * `callG` (bounded): the same, except that a frame which asks for a call with an input of
     `MAXCD = 2^32` bytes or more is **outside the model** (`none`), and so is a frame one of whose
     callees is outside the model. The memory that such a call reads costs more gas than a block holds.

   `WRet X w a I v B`: the transaction that calls a with input I and value v returns B in the bounded
   model; `WOut X w a I v`: its run leaves the model (some frame asks for a call of ≥ 2^32 bytes).

   `callG_callI`: a bounded call that stays in the model has the answer of the ideal call.
   `wtop_sim`: the run of a transaction in the bounded model leaves the model or is, step by step, the
   run of the ideal frame (with any answers to calls of ≥ 2^32 bytes).

   **CREATE.** `mkCtx` is the creation frame of the deployment model (`Deploy.Ctx`) in world w: code
   and size of the init code, EXTCODEHASH of w, `kec`, and the CREATE of `createW`: at the address
   `newAddr self I`, which must have no code and differ from the creator (EIP-684), the init code I runs
   in a creation frame of the same world; its RETURN output is the code of the new account.
   `Deployed X w creator init v s w'`: the creation transaction from `creator` with init code `init` and
   value v created s (`newAddr creator init`, which had no code), its constructor returned, and w' is w
   with s holding the returned code and each account created by the constructor holding its code
   (`install`). `CodeKept w w'`: no code changes between w and w' (later transactions add accounts and
   write storage, but code is immutable). -/
import L15.Sem
import MLDSA.KS.Deploy.World
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy MLDSA.KS.Q

/-! Accounts. -/

/-- An account: its code and its storage. -/
structure Acct where
  code : List UInt8
  stor : Nat → Nat

/-- A world: the account at each address. -/
abbrev World := Nat → Acct

/-- The world outside the accounts: KECCAK256 (abstract, below 2^256) and the address of a creation
    (abstract, nonzero, below 2^160) from the creator and the init code. -/
structure Ext where
  kec : List Nat → Nat
  kecLt : ∀ l, kec l < 2 ^ 256
  newAddr : Nat → List Nat → Nat
  newPos : ∀ a I, 0 < newAddr a I
  newLt : ∀ a I, newAddr a I < 2 ^ 160

/-- The codes of a world, as lists of numbers (the `Codes` of L3b). -/
def codesOf (w : World) : Codes := fun a => (w a).code.map UInt8.toNat

/-- A code as a function of the position (0 past its end). -/
def codeFn (c : List UInt8) : Nat → Nat := fun p => (c.getD p 0).toNat

/-- EXTCODEHASH: the keccak of the code, 0 for an account without code. -/
def hashW (X : Ext) (w : World) (a : Nat) : Nat := if (w a).code = [] then 0 else X.kec (codesOf w a)

/-- EXTCODESIZE. -/
def xsW (w : World) : Nat → Nat := fun b => (w b).code.length

/-- The largest input of a call in the bounded model (exclusive). -/
def MAXCD : Nat := 2 ^ 32

/-! Message calls. -/

/-- The frame of a call of account a of world w, with input I and value v, whose calls are answered by Q. -/
def frame (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat) (v : Nat) :
    Env3 :=
  { toEnv := { code := codeFn (w a).code, jd := isJD (codeFn (w a).code), cd := cdOfL I, gas := 0, call := Q },
    cdsize := I.length, self := a, callvalue := v, sload := (w a).stor, codehash := hashW X w,
    extcode := fun b i => ((w b).code.getD i 0).toNat }

open Classical in
/-- What a frame returns (Evm5, from its start): the output of RETURN, none otherwise. -/
noncomputable def retOf (E : Env3) (xs : Nat → Nat) : Option (List Nat) :=
  if h : ∃ B m b, Reach5 E xs start5 ((.ret B, m), b) ∧ ∀ v ∈ B, v < 256 then some (Classical.choose h) else none

/-- The ideal calls of world w, with k frames left: the callee's frame runs (with its own calls at depth
    k - 1); no call at depth 0. -/
noncomputable def callI (X : Ext) (w : World) : Nat → Nat → List Nat → Option (List Nat)
  | 0, _, _ => none
  | k + 1, a, I => retOf (frame X w (callI X w k) a I 0) (xsW w)

/-! The bounded model. -/

/-- The state s asks for a call that is outside the model: an input of `MAXCD` bytes or more, or a
    callee outside the model (`Ov`). -/
def Over (E : Env3) (Ov : Nat → List Nat → Prop) (s : St) : Prop :=
  E.toEnv.code s.pc = 0xfa ∧ ∃ a I, query s = some (a, I) ∧ (MAXCD ≤ I.length ∨ Ov a I)

open Classical in
/-- One instruction in the bounded model: none once the run is outside the model. -/
noncomputable def gstep (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) :
    Option ((Res × Nat) × List Nat) → Option ((Res × Nat) × List Nat)
  | none => none
  | some ((.run s, m), buf) => if Over E Ov s then none else some (step5 E xs ((.run s, m), buf))
  | some x => some x

noncomputable def grun (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) :
    Nat → Option ((Res × Nat) × List Nat) → Option ((Res × Nat) × List Nat)
  | 0, x => x
  | n + 1, x => grun E xs Ov n (gstep E xs Ov x)

open Classical in
/-- The outcome of a frame in the bounded model: none if its run leaves the model, `some (some B)` if it
    returns B, `some none` otherwise. -/
noncomputable def outG (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) : Option (Option (List Nat)) :=
  if ∃ n, grun E xs Ov n (some start5) = none then none
  else if h : ∃ B m b n, grun E xs Ov n (some start5) = some ((.ret B, m), b) ∧ ∀ v ∈ B, v < 256 then
    some (some (Classical.choose h))
  else some none

/-- The bounded calls of world w, with k frames left. -/
noncomputable def callG (X : Ext) (w : World) : Nat → Nat → List Nat → Option (Option (List Nat))
  | 0, _, _ => some none
  | k + 1, a, I => outG (frame X w (fun b J => (callG X w k b J).join) a I 0) (xsW w) (fun b J => callG X w k b J = none)

/-- The frame of a transaction that calls a with input I and value v (bounded model). -/
noncomputable def topG (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) : Env3 :=
  frame X w (fun b J => (callG X w 1024 b J).join) a I v

/-- The frame of a transaction in the ideal model. -/
noncomputable def topI (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) : Env3 :=
  frame X w (callI X w 1024) a I v

/-- The callees outside the model, for the frame of a transaction. -/
def topOv (X : Ext) (w : World) : Nat → List Nat → Prop := fun b J => callG X w 1024 b J = none

/-- **The transaction returns B** (bounded model). -/
def WRet (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) (B : List Nat) : Prop :=
  ∃ n m b, grun (topG X w a I v) (xsW w) (topOv X w) n (some start5) = some ((.ret B, m), b)

/-- **The transaction leaves the model**: some frame asks for a call of 2^32 bytes or more. -/
def WOut (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) : Prop :=
  ∃ n, grun (topG X w a I v) (xsW w) (topOv X w) n (some start5) = none

/-! The bounded model inside the ideal one. -/

theorem grun_none (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) : ∀ n, grun E xs Ov n none = none
  | 0 => rfl
  | n + 1 => grun_none E xs Ov n

theorem withCall_frame (X : Ext) (w : World) (Q Q' : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v : Nat) : withCall (frame X w Q a I v) Q' = frame X w Q' a I v := rfl

/-- **Simulation**: if Q' agrees with the calls of E on every call inside the model, the bounded run of E
    has left the model or is the run of `withCall E Q'`. -/
theorem grun_sim (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) (Q' : Nat → List Nat → Option (List Nat))
    (hQ : ∀ a I, I.length < MAXCD → ¬ Ov a I → E.toEnv.call a I = Q' a I) :
    ∀ n x, grun E xs Ov n (some x) = none ∨ grun E xs Ov n (some x) = some (runN5 (withCall E Q') xs n x) := by
  intro n
  induction n with
  | zero => intro x; exact Or.inr rfl
  | succ n ih =>
    intro x
    obtain ⟨⟨r, m⟩, buf⟩ := x
    cases r with
    | run s =>
      show grun E xs Ov n (gstep E xs Ov (some ((.run s, m), buf))) = none ∨
        grun E xs Ov n (gstep E xs Ov (some ((.run s, m), buf))) = some (runN5 (withCall E Q') xs n
          (step5 (withCall E Q') xs ((.run s, m), buf)))
      by_cases ho : Over E Ov s
      · left
        simp only [gstep, if_pos ho]
        exact grun_none E xs Ov n
      · simp only [gstep, if_neg ho]
        rw [step5_congr E Q' xs s m buf (fun hc a I hq => ?_)]
        · exact ih _
        · refine Classical.byContradiction fun hne => ho ⟨hc, a, I, hq, ?_⟩
          refine Classical.byContradiction fun hn => ?_
          rw [not_or] at hn
          exact hne (hQ a I (by have := hn.1; unfold MAXCD at this ⊢; omega) hn.2)
    | ret B =>
      have e1 : grun E xs Ov (n + 1) (some ((.ret B, m), buf)) = grun E xs Ov n (some ((.ret B, m), buf)) := rfl
      have e2 : runN5 (withCall E Q') xs (n + 1) ((.ret B, m), buf) = runN5 (withCall E Q') xs n ((.ret B, m), buf) := rfl
      rw [e1, e2]
      exact ih _
    | rev B =>
      have e1 : grun E xs Ov (n + 1) (some ((.rev B, m), buf)) = grun E xs Ov n (some ((.rev B, m), buf)) := rfl
      have e2 : runN5 (withCall E Q') xs (n + 1) ((.rev B, m), buf) = runN5 (withCall E Q') xs n ((.rev B, m), buf) := rfl
      rw [e1, e2]
      exact ih _
    | fail =>
      have e1 : grun E xs Ov (n + 1) (some ((.fail, m), buf)) = grun E xs Ov n (some ((.fail, m), buf)) := rfl
      have e2 : runN5 (withCall E Q') xs (n + 1) ((.fail, m), buf) = runN5 (withCall E Q') xs n ((.fail, m), buf) := rfl
      rw [e1, e2]
      exact ih _

/-- Bounded calls that stay in the model answer as the ideal ones. -/
theorem callG_callI (X : Ext) (w : World) :
    ∀ k a I, (∀ B, callG X w k a I = some (some B) → callI X w k a I = some B) ∧
      (callG X w k a I = some none → callI X w k a I = none) := by
  intro k
  induction k with
  | zero => intro a I; exact ⟨fun B h => by simp [callG] at h, fun _ => rfl⟩
  | succ k ih =>
    intro a I
    -- the bounded frame and the ideal frame differ only in their calls
    have hQ : ∀ b J, J.length < MAXCD → ¬ (callG X w k b J = none) →
        (frame X w (fun b J => (callG X w k b J).join) a I 0).toEnv.call b J = callI X w k b J := by
      intro b J _ hJ
      show (callG X w k b J).join = callI X w k b J
      cases hc : callG X w k b J with
      | none => exact absurd hc hJ
      | some o =>
        cases o with
        | none => rw [(ih b J).2 hc]; rfl
        | some B => rw [(ih b J).1 B hc]; rfl
    have S := grun_sim _ (xsW w) (fun b J => callG X w k b J = none) (callI X w k) hQ
    rw [withCall_frame] at S
    refine ⟨fun B h => ?_, fun h => ?_⟩
    · simp only [callG, outG] at h
      split at h
      · cases h
      · rename_i hno
        split at h
        · rename_i hx
          injection h with h
          injection h with h
          obtain ⟨m, b, n, hn, hB⟩ := Classical.choose_spec hx
          rw [h] at hn hB
          have hr : runN5 (frame X w (callI X w k) a I 0) (xsW w) n start5 = ((.ret B, m), b) := by
            rcases S n start5 with e | e
            · rw [hn] at e; cases e
            · rw [hn] at e; injection e with e; exact e.symm
          show retOf _ _ = some B
          have hx' : ∃ B m b, Reach5 (frame X w (callI X w k) a I 0) (xsW w) start5 ((.ret B, m), b) ∧
              ∀ v ∈ B, v < 256 := ⟨B, m, b, ⟨n, hr⟩, hB⟩
          unfold retOf
          rw [dif_pos hx']
          obtain ⟨m0, b0, h0, -⟩ := Classical.choose_spec hx'
          rw [reach5_ret_unique _ _ _ _ _ _ _ _ _ h0 ⟨n, hr⟩]
        · cases h
    · simp only [callG, outG] at h
      split at h
      · cases h
      · rename_i hno
        split at h
        · cases h
        · rename_i hnr
          show retOf _ _ = none
          unfold retOf
          rw [dif_neg]
          rintro ⟨B, m, b, ⟨n, hr⟩, hB⟩
          rcases S n start5 with e | e
          · exact hno ⟨n, e⟩
          · rw [hr] at e
            exact hnr ⟨B, m, b, n, e, hB⟩

/-- **A transaction in the bounded model** leaves the model or runs as the ideal frame with calls Q',
    for any Q' that answers the calls of fewer than 2^32 bytes as the ideal model. -/
theorem wtop_sim (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) (Q' : Nat → List Nat → Option (List Nat))
    (hQ' : ∀ b J, J.length < MAXCD → Q' b J = callI X w 1024 b J) :
    ∀ n, grun (topG X w a I v) (xsW w) (topOv X w) n (some start5) = none ∨
      grun (topG X w a I v) (xsW w) (topOv X w) n (some start5) = some (runN5 (frame X w Q' a I v) (xsW w) n start5) := by
  have hQ : ∀ b J, J.length < MAXCD → ¬ topOv X w b J → (topG X w a I v).toEnv.call b J = Q' b J := by
    intro b J hl hJ
    show (callG X w 1024 b J).join = Q' b J
    rw [hQ' b J hl]
    cases hc : callG X w 1024 b J with
    | none => exact absurd hc hJ
    | some o =>
      cases o with
      | none => rw [(callG_callI X w 1024 b J).2 hc]; rfl
      | some B => rw [(callG_callI X w 1024 b J).1 B hc]; rfl
  intro n
  have := grun_sim (topG X w a I v) (xsW w) (topOv X w) Q' hQ n start5
  rwa [show withCall (topG X w a I v) Q' = frame X w Q' a I v from rfl] at this

/-- **Soundness transfer**: a transaction that returns B in the bounded model returns B in the ideal frame
    with calls Q'. -/
theorem wret_ideal (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) (Q' : Nat → List Nat → Option (List Nat))
    (hQ' : ∀ b J, J.length < MAXCD → Q' b J = callI X w 1024 b J) (B : List Nat) (h : WRet X w a I v B) :
    ∃ m b, Reach5 (frame X w Q' a I v) (xsW w) start5 ((.ret B, m), b) := by
  obtain ⟨n, m, b, hn⟩ := h
  rcases wtop_sim X w a I v Q' hQ' n with e | e
  · rw [hn] at e; cases e
  · rw [hn] at e; injection e with e; exact ⟨m, b, n, e.symm⟩

/-- **Completeness transfer**: a run of the ideal frame with calls Q' that returns B is a run of the bounded
    model that returns B, unless the bounded run leaves the model. -/
theorem ideal_wret (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) (Q' : Nat → List Nat → Option (List Nat))
    (hQ' : ∀ b J, J.length < MAXCD → Q' b J = callI X w 1024 b J) (B : List Nat) (m : Nat) (b : List Nat)
    (h : Reach5 (frame X w Q' a I v) (xsW w) start5 ((.ret B, m), b)) : WRet X w a I v B ∨ WOut X w a I v := by
  obtain ⟨n, hn⟩ := h
  rcases wtop_sim X w a I v Q' hQ' n with e | e
  · exact Or.inr ⟨n, e⟩
  · rw [hn] at e; exact Or.inl ⟨n, m, b, e⟩

/-! CREATE. -/

/-- The creation frame of the deployment model in world w: init code `init` at address `self`, value v,
    CREATE answered by `cr self`. -/
def mkCtx (X : Ext) (w : World) (cr : Nat → Nat → List Nat → Option (Nat × List Nat)) (self : Nat)
    (init : List Nat) (v : Nat) : Ctx :=
  { code := codeOf init, size := init.length, self := self, value := v, codehash := hashW X w, kec := X.kec,
    create := cr self }

open Classical in
/-- CREATE in world w with k frames left: the init code I runs at `newAddr self I` (no code there, not the
    creator); its output is the code of the new account. -/
noncomputable def createW (X : Ext) (w : World) : Nat → Nat → Nat → List Nat → Option (Nat × List Nat)
  | 0, _, _, _ => none
  | k + 1, self, v, I =>
    if (w (X.newAddr self I)).code ≠ [] ∨ X.newAddr self I = self then none
    else if h : ∃ c made, Returns (mkCtx X w (createW X w k) (X.newAddr self I) I v) c made then
      some (X.newAddr self I, Classical.choose h)
    else none

/-- The creation frame of a creation transaction. -/
noncomputable def ctxD (X : Ext) (w : World) (s : Nat) (init : List Nat) (v : Nat) : Ctx :=
  mkCtx X w (createW X w 1024) s init v

/-- The creations of world w are those of the deployment model (`CreateOK`). -/
theorem createOK_mk (X : Ext) (w : World) (k : Nat) (self : Nat) (init : List Nat) (v : Nat) :
    CreateOK (mkCtx X w (createW X w k) self init v) := by
  intro v' I a c h
  cases k with
  | zero => cases h
  | succ k =>
    change createW X w (k + 1) self v' I = some (a, c) at h
    simp only [createW] at h
    split at h
    · cases h
    · rename_i hfree
      by_cases hx : ∃ c made, Returns (mkCtx X w (createW X w k) (X.newAddr self I) I v') c made
      · rw [dif_pos hx] at h
        injection h with h
        injection h with ha hc
        subst ha hc
        refine ⟨X.newPos _ _, X.newLt _ _, Or.inl ?_, _, rfl, rfl, Classical.choose_spec hx⟩
        rw [not_or] at hfree
        show hashW X w _ = 0
        unfold hashW
        rw [if_pos (by simpa using hfree.1)]
      · rw [dif_neg hx] at h
        cases h

/-- The world after a creation transaction: s holds `out`, each created account its code. -/
def install (w : World) (s : Nat) (out : List Nat) (made : List (Nat × List Nat)) : World := fun a =>
  if a = s then { code := out.map UInt8.ofNat, stor := (w a).stor }
  else match made.find? (fun p => p.1 == a) with
    | some p => { code := p.2.map UInt8.ofNat, stor := (w a).stor }
    | none => w a

/-- **The creation transaction** from `creator` with init code `init` and value v created s and led from
    w to w'. -/
structure Deployed (X : Ext) (w : World) (creator : Nat) (init : List Nat) (v : Nat) (s : Nat) (w' : World) : Prop where
  addr : s = X.newAddr creator init
  fresh : (w s).code = []
  ran : ∃ out made, Returns (ctxD X w s init v) out made ∧ w' = install w s out made

/-- No code changes from w to w' (code is immutable; later transactions add accounts and write storage). -/
def CodeKept (w w' : World) : Prop := ∀ a, (w a).code ≠ [] → (w' a).code = (w a).code

theorem codeKept_refl (w : World) : CodeKept w w := fun _ _ => rfl

end L15
