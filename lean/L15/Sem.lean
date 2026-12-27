/- SPDX-License-Identifier: MIT
   L15: generic facts about the frame models, used by the world model.

   * `withCall E Q`: the frame E with its calls answered by Q. `step5_congr`: one instruction of Evm5
     (L5f: Evm4 with EXTCODESIZE) reads the calls only at a STATICCALL, through the query
     (address, input) of the state; two frames that differ only in their calls step alike when they
     agree on that query.
   * `reach5_ret_unique`: a run of Evm5 returns at most one output.
   * `reach4_ret_bytes`: in a frame whose calls answer bytes and whose EXTCODECOPY reads bytes, the
     output returned by a run of Evm4 is a list of bytes (L9's invariant, with the return data).
   * `exec_reach3`: a code on which the straight-line model `exec` returns o returns o in the pc-based
     model Evm3, in any frame that runs that code with that calldata. -/
import L5f.Evm5
import L9.MemBytes
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5

/-! Frames that differ only in their calls. -/

/-- The frame E with its calls answered by Q. -/
def withCall (E : Env3) (Q : Nat → List Nat → Option (List Nat)) : Env3 :=
  { E with toEnv := { E.toEnv with call := Q } }

/-- The call that a STATICCALL at state s makes: the address and the input bytes. -/
def query (s : St) : Option (Nat × List Nat) :=
  match s.stack with
  | _ :: a :: ao :: an :: _ :: _ :: _ => some (a, readMem s.mem ao an)
  | _ => none

/-- Q and Q' agree on the call that the state s makes. -/
def AgreeAt (Q Q' : Nat → List Nat → Option (List Nat)) (s : St) : Prop :=
  ∀ a I, query s = some (a, I) → Q a I = Q' a I

theorem decodeByte_other (o b : Nat) (h : decodeByte o = .other b) : b = o := by
  unfold decodeByte at h
  split at h
  · cases h
  · split at h
    · cases h
    · split at h <;> (cases h) <;> rfl

theorem ctl_congr (E : Env) (Q : Nat → List Nat → Option (List Nat)) (s : St) (b : Nat)
    (h : b = 0xfa → AgreeAt E.call Q s) : ctl { E with call := Q } s b = ctl E s b := by
  unfold ctl
  by_cases hb : b = 0xfa
  · have hq := h hb
    simp only [hb, if_false, if_true, show (0xfa : Nat) ≠ 0x5b by decide, show (0xfa : Nat) ≠ 0x56 by decide,
      show (0xfa : Nat) ≠ 0x57 by decide, show (0xfa : Nat) ≠ 0x5a by decide, show (0xfa : Nat) ≠ 0x15 by decide,
      show (0xfa : Nat) ≠ 0x3d by decide, show (0xfa : Nat) ≠ 0x5e by decide]
    split
    · rename_i g a ao an ro rn st hst
      have := hq a (readMem s.mem ao an) (by unfold query; rw [hst])
      rw [← this]
    · rfl
  · simp only [hb, if_false]

theorem step2_congr (E : Env) (Q : Nat → List Nat → Option (List Nat)) (s : St)
    (h : E.code s.pc = 0xfa → AgreeAt E.call Q s) : step2 { E with call := Q } (.run s) = step2 E (.run s) := by
  unfold step2
  simp only
  split
  · rfl
  · split
    · rename_i b hb
      exact ctl_congr E Q s b (fun e => h (by rw [← decodeByte_other _ _ hb, e]))
    · rfl
    · rfl

theorem rdNext_congr (E : Env) (Q : Nat → List Nat → Option (List Nat)) (s : St) (buf : List Nat)
    (h : E.code s.pc = 0xfa → AgreeAt E.call Q s) : rdNext { E with call := Q } s buf = rdNext E s buf := by
  unfold rdNext
  by_cases hc : E.code s.pc = 0xfa
  · have hq := h hc
    simp only [hc, if_true]
    split
    · rename_i g a ao an ro rn st hst
      rw [hq a (readMem s.mem ao an) (by unfold query; rw [hst])]
    · rfl
  · simp only [hc, if_false]

theorem step3_congr (E : Env3) (Q : Nat → List Nat → Option (List Nat)) (s : St) (m : Nat)
    (h : E.toEnv.code s.pc = 0xfa → AgreeAt E.toEnv.call Q s) :
    step3 (withCall E Q) (.run s, m) = step3 E (.run s, m) := by
  have e : ext (withCall E Q) s m (E.toEnv.code s.pc) = ext E s m (E.toEnv.code s.pc) := rfl
  unfold step3
  show (match ext (withCall E Q) s m (E.toEnv.code s.pc) with
    | some r => r
    | none => (step2 { E.toEnv with call := Q } (.run s), msizeAfter (E.toEnv.code s.pc) s.stack m)) = _
  rw [e, step2_congr E.toEnv Q s h]
  rfl

theorem step4_congr (E : Env3) (Q : Nat → List Nat → Option (List Nat)) (s : St) (m : Nat) (buf : List Nat)
    (h : E.toEnv.code s.pc = 0xfa → AgreeAt E.toEnv.call Q s) :
    step4 (withCall E Q) ((.run s, m), buf) = step4 E ((.run s, m), buf) := by
  show (if E.toEnv.code s.pc = 0x3e then _ else if E.toEnv.code s.pc = 0x53 then _ else
    (step3 (withCall E Q) (.run s, m), rdNext { E.toEnv with call := Q } s buf)) = step4 E ((.run s, m), buf)
  rw [step3_congr E Q s m h, rdNext_congr E.toEnv Q s buf h]
  rfl

/-- **One instruction of Evm5 reads the calls only at the query of the state.** -/
theorem step5_congr (E : Env3) (Q : Nat → List Nat → Option (List Nat)) (xs : Nat → Nat) (s : St) (m : Nat)
    (buf : List Nat) (h : E.toEnv.code s.pc = 0xfa → AgreeAt E.toEnv.call Q s) :
    step5 (withCall E Q) xs ((.run s, m), buf) = step5 E xs ((.run s, m), buf) := by
  show (if E.toEnv.code s.pc = 0x3b then _ else step4 (withCall E Q) ((.run s, m), buf)) = _
  rw [step4_congr E Q s m buf h]
  rfl

/-! Determinism of Evm5. -/

theorem reach5_end_unique (E : Env3) (xs : Nat → Nat) (a : (Res × Nat) × List Nat) (r1 r2 : Res) (m1 m2 : Nat)
    (b1 b2 : List Nat) (h1 : Reach5 E xs a ((r1, m1), b1)) (h2 : Reach5 E xs a ((r2, m2), b2))
    (e1 : Halted5 r1) (e2 : Halted5 r2) : r1 = r2 := by
  obtain ⟨n1, f1⟩ := h1
  obtain ⟨n2, f2⟩ := h2
  rcases Nat.le_total n1 n2 with h | h
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [runN5_add, f1, runN5_halted E xs r1 m1 b1 e1] at f2
    exact congrArg (fun x => x.1.1) f2
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [runN5_add, f2, runN5_halted E xs r2 m2 b2 e2] at f1
    exact (congrArg (fun x => x.1.1) f1).symm

theorem reach5_ret_unique (E : Env3) (xs : Nat → Nat) (a : (Res × Nat) × List Nat) (B B' : List Nat)
    (m m' : Nat) (b b' : List Nat) (h1 : Reach5 E xs a ((.ret B, m), b)) (h2 : Reach5 E xs a ((.ret B', m'), b')) :
    B = B' := by
  have := reach5_end_unique E xs a _ _ m m' b b' h1 h2 trivial trivial
  cases this
  rfl

/-- The start of a frame: pc 0, empty stack, zero memory, no return data. -/
def start5 : (Res × Nat) × List Nat := ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])

/-- A run of Evm3 that returns is a run of Evm5 (for any code sizes). -/
theorem reach5_of_reach3 (E : Env3) (xs : Nat → Nat) (B : List Nat) (m' : Nat)
    (h : Reach3 E (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m')) : ∃ m'' b, Reach5 E xs start5 ((.ret B, m''), b) := by
  obtain ⟨buf', h4⟩ := reach4_of_reach3 E _ _ [] h (by simp)
  exact ⟨m', buf', reach5_of_reach4 E xs _ _ h4 (by simp)⟩

/-- A run of Evm4 that returns is a run of Evm5. -/
theorem reach5_of_reach4' (E : Env3) (xs : Nat → Nat) (B : List Nat) (m' : Nat) (b' : List Nat)
    (h : Reach4 E start5 ((.ret B, m'), b')) : Reach5 E xs start5 ((.ret B, m'), b') :=
  reach5_of_reach4 E xs _ _ h (by simp)

/-! Return data of bytes. -/

/-- Memory of bytes and return data of bytes. -/
def MemB4 (x : (Res × Nat) × List Nat) : Prop := L9.MemB x.1 ∧ ∀ v ∈ x.2, v < 256

theorem step4_b (E : Env3) (hE : L9.ByteEnv E) (x : (Res × Nat) × List Nat) (hx : MemB4 x) : MemB4 (step4 E x) := by
  obtain ⟨⟨r, m⟩, buf⟩ := x
  obtain ⟨hr, hb⟩ := hx
  cases r with
  | run s =>
    have hm : ∀ a, s.mem a < 256 := hr
    have hb' : ∀ v ∈ buf, v < 256 := hb
    unfold step4
    dsimp only
    by_cases h1 : E.toEnv.code s.pc = 0x3e
    · rw [if_pos h1]
      match hst : s.stack with
      | d :: off :: n :: st =>
        dsimp only
        by_cases h2 : off + n ≤ buf.length
        · rw [if_pos h2]
          exact ⟨L9.writeMem_b _ _ _ hm (fun v hv => hb' v (List.mem_of_mem_drop (List.mem_of_mem_take hv))), hb'⟩
        · rw [if_neg h2]; exact ⟨trivial, hb'⟩
      | [] => exact ⟨trivial, hb'⟩
      | [_] => exact ⟨trivial, hb'⟩
      | [_, _] => exact ⟨trivial, hb'⟩
    · rw [if_neg h1]
      by_cases h3 : E.toEnv.code s.pc = 0x53
      · rw [if_pos h3]
        match hst : s.stack with
        | a :: v :: st =>
          dsimp only
          exact ⟨L9.writeMem_b _ _ _ hm (fun w hw => by
            rw [List.mem_singleton] at hw; rw [hw]; exact Nat.mod_lt _ (by decide)), hb'⟩
        | [] => exact ⟨trivial, hb'⟩
        | [_] => exact ⟨trivial, hb'⟩
      · rw [if_neg h3]
        refine ⟨L9.step3_b E hE (.run s, m) hm, ?_⟩
        show ∀ v ∈ rdNext E.toEnv s buf, v < 256
        unfold rdNext
        split
        · split
          · rename_i g a ao an ro rn st hst
            cases hc : E.toEnv.call a (readMem s.mem ao an) with
            | none => simp
            | some o => exact fun v hv => hE.call _ _ o hc v (by simpa using hv)
          · exact hb'
        · exact hb'
  | ret B => exact ⟨hr, hb⟩
  | rev B => exact ⟨hr, hb⟩
  | fail => exact ⟨hr, hb⟩

theorem runN4_b (E : Env3) (hE : L9.ByteEnv E) : ∀ n (x : (Res × Nat) × List Nat), MemB4 x → MemB4 (runN4 E n x)
  | 0, _, h => h
  | n + 1, x, h => runN4_b E hE n _ (step4_b E hE x h)

/-- **A returned output of Evm4 is a list of bytes** in a frame whose calls answer bytes. -/
theorem reach4_ret_bytes (E : Env3) (hE : L9.ByteEnv E) (B : List Nat) (m' : Nat) (b' : List Nat)
    (h : Reach4 E start5 ((.ret B, m'), b')) : ∀ v ∈ B, v < 256 := by
  obtain ⟨n, hn⟩ := h
  have := runN4_b E hE n start5 ⟨fun _ => show (0 : Nat) < 256 by decide, fun v hv => by simp [start5] at hv⟩
  rw [hn] at this
  exact this.1

/-! The straight-line model inside Evm3. -/

/-- The opcodes that `ext` (Evm3) runs. -/
def extOps : List Nat := [0x59, 0x36, 0x30, 0x14, 0x10, 0x11, 0x19, 0x1a, 0x04, 0x37, 0x34, 0x12, 0x3f, 0x54, 0x3c,
  0xe6, 0xe7, 0xe8]

theorem ext_none (E : Env3) (s : St) (m o : Nat) (h : o ∉ extOps) : ext E s m o = none := by
  simp only [extOps, List.mem_cons, List.not_mem_nil, or_false, not_or] at h
  obtain ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, h14, h15, h16, h17⟩ := h
  unfold ext
  rw [if_neg h0, if_neg h1, if_neg h2, if_neg h3, if_neg h4, if_neg h5, if_neg h6, if_neg h7, if_neg h8,
    if_neg h9, if_neg h10, if_neg h11, if_neg h12, if_neg h13, if_neg h14, if_neg h15, if_neg h16, if_neg h17]

theorem extOps_other : ∀ o ∈ extOps, decodeByte o = .other o := by decide

theorem step_ne_ret (cd : Nat → UInt8) (st : List Nat) (mem : Nat → Nat) (op : Op) (o : List Nat) (hop : op ≠ .ret) :
    step cd (.running ⟨st, mem⟩) op ≠ .returned o := by
  intro h
  cases op <;> rcases st with _ | ⟨a, _ | ⟨b, _ | ⟨c, t⟩⟩⟩ <;> simp [step] at h hop <;> (try split at h) <;> (try cases h) <;> (try split at h) <;> (try cases h)

theorem step_returned (cd : Nat → UInt8) (st : List Nat) (mem : Nat → Nat) (op : Op) (o : List Nat)
    (h : step cd (.running ⟨st, mem⟩) op = .returned o) :
    op = .ret ∧ ∃ a n rest, st = a :: n :: rest ∧ o = readMem mem a n := by
  by_cases hop : op = .ret
  · subst hop
    rcases st with _ | ⟨a, _ | ⟨n, t⟩⟩ <;> simp [step] at h
    exact ⟨rfl, a, n, t, rfl, by rw [← h]; rfl⟩
  · exact absurd h (step_ne_ret cd st mem op o hop)

theorem step_running (cd : Nat → UInt8) (st : List Nat) (mem : Nat → Nat) (op : Op) (s' : State)
    (h : step cd (.running ⟨st, mem⟩) op = .running s') : op ≠ .ret ∧ ∀ b, op ≠ .other b := by
  refine ⟨?_, ?_⟩
  · rintro rfl
    rcases st with _ | ⟨a, _ | ⟨n, t⟩⟩ <;> simp [step] at h
  · rintro b rfl
    simp [step] at h

theorem run_failed' (cd : Nat → UInt8) : ∀ prog : List Op, run cd prog .failed = .failed
  | [] => rfl
  | _ :: prog => run_failed' cd prog

theorem run_returned' (cd : Nat → UInt8) (o : List Nat) : ∀ prog : List Op, run cd prog (.returned o) = .returned o
  | [] => rfl
  | _ :: prog => run_returned' cd o prog

theorem getD_drop_cons (c rest : List UInt8) (b : UInt8) (pc : Nat) (h : c.drop pc = b :: rest) (i : Nat) :
    c.getD (pc + i) 0 = (b :: rest).getD i 0 := by
  rw [← h, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_drop]

theorem drop_succ_of (c rest : List UInt8) (b : UInt8) (pc : Nat) (h : c.drop pc = b :: rest) :
    c.drop (pc + 1) = rest := by
  rw [← List.drop_drop, h]
  rfl

/-- The decoded program of the code from pc, run by `exec`, is run by Evm3 from pc. -/
theorem dec_reach3 (F : Env3) (c : List UInt8) (hc : ∀ p, F.toEnv.code p = (c.getD p 0).toNat) :
    ∀ (f pc : Nat) (st : List Nat) (mem : Nat → Nat) (rds m : Nat) (o : List Nat),
    run F.toEnv.cd (decode f (c.drop pc)) (.running ⟨st, mem⟩) = .returned o →
    ∃ m', Reach3 F (.run ⟨pc, st, mem, rds⟩, m) (.ret o, m') := by
  intro f
  induction f with
  | zero =>
    intro pc st mem rds m o h
    simp only [decode, run, List.foldl_nil] at h
    cases h
  | succ f ih =>
    intro pc st mem rds m o h
    cases hL : c.drop pc with
    | nil => rw [hL] at h; simp only [decode, run, List.foldl_nil] at h; cases h
    | cons b rest =>
      rw [hL] at h
      have hpc : F.toEnv.code pc = b.toNat := by
        rw [hc, show pc = pc + 0 from rfl, getD_drop_cons c rest b pc hL 0]; rfl
      have hrest := drop_succ_of c rest b pc hL
      simp only [decode] at h
      by_cases hp : 0x5f ≤ b.toNat ∧ b.toNat ≤ 0x7f
      · rw [if_pos hp] at h
        simp only [run, List.foldl_cons, step] at h
        have hn : b.toNat ∉ extOps := by
          simp only [extOps, List.mem_cons, List.not_mem_nil, or_false]; omega
        generalize hw : b.toNat - 0x5f = w at h
        have hword : wordN w F.toEnv.code (pc + 1) =
            big (rest.take w ++ List.replicate (w - (rest.take w).length) 0) := by
          have hl : (rest.take w ++ List.replicate (w - (rest.take w).length) 0).length = w := by
            simp only [List.length_append, List.length_take, List.length_replicate]; omega
          have key := wordN_code F.toEnv.code (rest.take w ++ List.replicate (w - (rest.take w).length) 0) (pc + 1)
            (by
              intro i hi
              rw [hl] at hi
              rw [hc, Nat.add_assoc, getD_drop_cons c rest b pc hL (1 + i), Nat.add_comm 1 i, List.getD_cons_succ]
              have hL2 : (rest.take w ++ List.replicate (w - (rest.take w).length) 0).getD i 0 = rest.getD i 0 := by
                by_cases hir : i < rest.length
                · rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by rw [List.length_take]; omega),
                    List.getElem?_take, if_pos hi, ← List.getD_eq_getElem?_getD]
                · have h1 : rest.getD i 0 = 0 := by
                    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by omega)]; rfl
                  rw [h1, List.getD_eq_getElem?_getD, List.getElem?_append_right (by rw [List.length_take]; omega),
                    List.getElem?_replicate]
                  split <;> rfl
              rw [hL2])
          rw [hl] at key
          exact key
        have e3 : step3 F (.run ⟨pc, st, mem, rds⟩, m) =
            (.run ⟨pc + 1 + w, big (rest.take w ++ List.replicate (w - (rest.take w).length) 0) :: st, mem, rds⟩,
              msizeAfter (F.toEnv.code pc) st m) := by
          unfold step3
          simp only
          rw [ext_none F _ m _ (by rw [hpc]; exact hn)]
          simp only [step2]
          rw [hpc, if_pos hp, hw, hword]
        have hdrop : c.drop (pc + 1 + w) = rest.drop w := by rw [← List.drop_drop, hrest]
        obtain ⟨m', hm'⟩ := ih (pc + 1 + w) _ mem rds (msizeAfter (F.toEnv.code pc) st m) o (by rw [hdrop]; exact h)
        exact ⟨m', reach3_trans (reach3_step e3) hm'⟩
      · rw [if_neg hp] at h
        simp only [run, List.foldl_cons] at h
        cases hs : step F.toEnv.cd (.running ⟨st, mem⟩) (decodeByte b.toNat) with
        | failed =>
          rw [hs, show List.foldl (step F.toEnv.cd) Result.failed (decode f rest) = Result.failed from
            run_failed' _ _] at h
          cases h
        | returned o' =>
          rw [hs, show List.foldl (step F.toEnv.cd) (Result.returned o') (decode f rest) = Result.returned o' from
            run_returned' _ _ _] at h
          cases h
          obtain ⟨hop, a, n, rest', rfl, rfl⟩ := step_returned _ _ _ _ _ hs
          have hn : b.toNat ∉ extOps := fun hm => by
            have := extOps_other _ hm
            rw [hop] at this
            cases this
          refine ⟨msizeAfter (F.toEnv.code pc) (a :: n :: rest') m, reach3_step ?_⟩
          unfold step3
          simp only
          rw [ext_none F _ m _ (by rw [hpc]; exact hn)]
          simp only [step2]
          rw [hpc, if_neg hp, hop]
        | running s' =>
          rw [hs] at h
          obtain ⟨hr, ho⟩ := step_running _ _ _ _ _ hs
          have hn : b.toNat ∉ extOps := fun hm => by
            have := extOps_other _ hm
            exact ho _ this
          have e3 : step3 F (.run ⟨pc, st, mem, rds⟩, m) =
              (.run ⟨pc + 1, s'.stack, s'.mem, rds⟩, msizeAfter (F.toEnv.code pc) st m) := by
            unfold step3
            simp only
            rw [ext_none F _ m _ (by rw [hpc]; exact hn)]
            simp only [step2]
            rw [hpc, if_neg hp]
            split
            · rename_i b' hb'; exact absurd hb' (ho b')
            · rename_i hb'; exact absurd hb' hr
            · rw [hs]
          obtain ⟨m', hm'⟩ := ih (pc + 1) s'.stack s'.mem rds (msizeAfter (F.toEnv.code pc) st m) o
            (by rw [hrest]; exact h)
          exact ⟨m', reach3_trans (reach3_step e3) hm'⟩

/-- **`exec` inside Evm3**: if `exec` returns o on the code c and calldata of the frame F, which runs c,
    then the run of F from its start returns o. -/
theorem exec_reach3 (F : Env3) (c : List UInt8) (hc : ∀ p, F.toEnv.code p = (c.getD p 0).toNat) (o : List Nat)
    (h : exec c F.toEnv.cd = .returned o) : ∃ m', Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret o, m') := by
  unfold exec at h
  exact dec_reach3 F c hc c.length 0 [] (fun _ => 0) 0 0 o (by rw [List.drop_zero]; exact h)

end L15
