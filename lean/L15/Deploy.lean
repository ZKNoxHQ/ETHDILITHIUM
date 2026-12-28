/- SPDX-License-Identifier: MIT
   L15: the creation transaction in the world model.

   * `made_create`: an account listed by a run of a creation frame (`made`) was answered by the frame's
     CREATE (the only instruction that adds to the list).
   * `install_*`: the codes of the world after a creation transaction.
   * `ByteList`: a list of bytes; `codesOf_install_self`, `codesOf_install_made`: the installed codes read back.
   * `kept_code`: a code that a world holds is still there in a later world (`CodeKept`). -/
import L15.Calls
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy MLDSA.KS.Q

/-! The accounts made by a creation frame. -/

/-- Every listed account was answered by CREATE. -/
def MadeOK (C : Ctx) (made : List (Nat × List Nat)) : Prop := ∀ p ∈ made, ∃ v I, C.create v I = some p

def ResOK (C : Ctx) : Deploy.Res (Nat → Nat) → Prop
  | .run s => MadeOK C s.made
  | .ret _ made => MadeOK C made
  | _ => True

theorem ctl_ok (C : Ctx) (s : Deploy.St (Nat → Nat)) (o : Nat) (h : MadeOK C s.made) : ResOK C (Deploy.ctl FI C s o) := by
  unfold Deploy.ctl
  split <;> (try split) <;> (try split) <;> (try exact h) <;> (try trivial)
  all_goals first
    | exact h
    | trivial
    | (rename_i hc
       intro p hp
       rcases List.mem_cons.mp hp with rfl | hp
       · exact ⟨_, _, hc⟩
       · exact h p hp)
    | skip

theorem gstep_ok (C : Ctx) (r : Deploy.Res (Nat → Nat)) (h : ResOK C r) : ResOK C (Deploy.gstep FI C r) := by
  cases r with
  | run s =>
    show ResOK C (if FI.okC s.pc 1 then gbody FI C s (C.code s.pc) else .fail)
    show ResOK C (gbody FI C s (C.code s.pc))
    unfold gbody
    split
    · exact h
    · split
      · exact h
      · exact ctl_ok C s _ h
  | ret out made => exact h
  | rev out => trivial
  | fail => trivial

theorem grun_ok (C : Ctx) : ∀ n (r : Deploy.Res (Nat → Nat)), ResOK C r → ResOK C (Deploy.grun FI C n r)
  | 0, _, h => h
  | n + 1, r, h => grun_ok C n _ (gstep_ok C r h)

/-- **The accounts that a creation frame lists were made by its CREATE.** -/
theorem made_create (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (h : Returns C out made) :
    MadeOK C made := by
  obtain ⟨n, hn⟩ := h
  have := grun_ok C n Deploy.start (fun p hp => by simp at hp)
  rw [hn] at this
  exact this

/-- A CREATE of the world makes an account that had no code and is not the creator. -/
theorem createW_fresh (X : Ext) (w : World) (k self v : Nat) (I : List Nat) (p : Nat × List Nat)
    (h : createW X w k self v I = some p) : (w p.1).code = [] ∧ p.1 ≠ self := by
  cases k with
  | zero => cases h
  | succ k =>
    simp only [createW] at h
    split at h
    · cases h
    · rename_i hfree
      rw [not_or] at hfree
      split at h
      · injection h with h
        subst h
        exact ⟨by simpa using hfree.1, hfree.2⟩
      · cases h

theorem deployed_made (X : Ext) (w : World) (s : Nat) (init : List Nat) (v : Nat) (out : List Nat)
    (made : List (Nat × List Nat)) (h : Returns (ctxD X w s init v) out made) :
    ∀ p ∈ made, (w p.1).code = [] ∧ p.1 ≠ s := by
  intro p hp
  obtain ⟨v', I, hc⟩ := made_create _ out made h p hp
  exact createW_fresh X w 1024 s v' I p hc

/-! The installed codes. -/

/-- A list of bytes. -/
def ByteList (l : List Nat) : Prop := ∀ v ∈ l, v < 256

theorem map_toNat_ofNat (l : List Nat) (h : ByteList l) : (l.map UInt8.ofNat).map UInt8.toNat = l := by
  rw [List.map_map]
  conv => rhs; rw [← List.map_id l]
  apply List.map_congr_left
  intro x hx
  show (UInt8.ofNat x).toNat = x
  rw [u8, Nat.mod_eq_of_lt (h x hx)]

theorem install_self (w : World) (s : Nat) (out : List Nat) (made : List (Nat × List Nat)) :
    (install w s out made s).code = out.map UInt8.ofNat := by
  unfold install
  rw [if_pos rfl]

theorem install_one (w : World) (s : Nat) (out : List Nat) (T : Nat) (c : List Nat) (hT : T ≠ s) :
    (install w s out [(T, c)] T).code = c.map UInt8.ofNat := by
  unfold install
  rw [if_neg hT]
  simp

theorem install_other (w : World) (s : Nat) (out : List Nat) (made : List (Nat × List Nat)) (a : Nat) (ha : a ≠ s)
    (hm : ∀ p ∈ made, p.1 ≠ a) : install w s out made a = w a := by
  unfold install
  rw [if_neg ha]
  have : made.find? (fun p => p.1 == a) = none := by
    rw [List.find?_eq_none]
    intro p hp
    simpa using hm p hp
  rw [this]

theorem kept_code (w w' : World) (hk : CodeKept w w') (a : Nat) (h : (w a).code ≠ []) : codesOf w' a = codesOf w a := by
  unfold codesOf
  rw [hk a h]

theorem hashW_kept (X : Ext) (w w' : World) (hk : CodeKept w w') (a : Nat) (h : (w a).code ≠ []) :
    hashW X w' a = hashW X w a := by
  unfold hashW
  rw [hk a h, kept_code w w' hk a h]

theorem ne_nil_of_codes (w : World) (a : Nat) (c : List Nat) (h : codesOf w a = c) (hc : c ≠ []) : (w a).code ≠ [] := by
  intro e
  apply hc
  rw [← h]
  unfold codesOf
  rw [e]
  rfl

end L15
