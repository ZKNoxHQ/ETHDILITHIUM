/- SPDX-License-Identifier: MIT
   Runs of a program given as blocks: a table of straight-line pieces, each ended by a JUMP, a JUMPI or
   the JUMPDEST of the next one. `exec` follows the constant jumps from one abstract state to a stop
   address; a test of the calldata size takes the side that the caller gives, and the run holds for the
   calldata sizes that agree with these sides. -/
import H4.Sx
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q

/-- `ops` from `pc` on, then the instruction of opcode `ctl` at `pc + len`. -/
structure Blk where
  pc : Nat
  len : Nat
  ctl : Nat
  ops : List Op

/-- Code given as one number: byte `p` of `n`. -/
def natCode (N n : Nat) (p : Nat) : Nat := N / 256 ^ (n - 1 - p) % 256

/-- The bytes of a list of instructions as one number. -/
def opNat (acc : Nat) : Op → Nat
  | .push w v => Nat.add (Nat.mul (Nat.add (Nat.mul acc 256) (Nat.add 0x5f w)) (Nat.pow 256 w)) v
  | op => Nat.add (Nat.mul acc 256) ((enc op).headD 0).toNat

def opsNat : Nat → List Op → Nat
  | acc, [] => acc
  | acc, op :: P => opsNat (opNat acc op) P

def opLen : Op → Nat
  | .push w _ => Nat.add 1 w
  | _ => 1

def opsLen : Nat → List Op → Nat
  | acc, [] => acc
  | acc, op :: P => opsLen (Nat.add acc (opLen op)) P

def plainB : Op → Bool
  | .push w v => Nat.ble w 32 && Nat.blt v (Nat.pow 256 w)
  | .dup k => Nat.ble 1 k && Nat.ble k 16
  | .swap k => Nat.ble 1 k && Nat.ble k 16
  | .ret => false
  | .other b => Nat.blt b 256
  | _ => true

/-- The block is in the code `N` of `n` bytes: one division and one comparison. -/
def blkOK (N n : Nat) (b : Blk) : Bool :=
  b.ops.all plainB && Nat.beq (opsLen 0 b.ops) b.len && Nat.blt (Nat.add b.pc b.len) n && Nat.blt b.ctl 256 &&
  Nat.beq (Nat.mod (Nat.div N (Nat.pow 256 (Nat.sub (Nat.sub n (Nat.add b.pc b.len)) 1)))
      (Nat.pow 256 (Nat.add b.len 1)))
    (Nat.add (Nat.mul (opsNat 0 b.ops) 256) b.ctl)

theorem plainB_ok (op : Op) (h : plainB op = true) : Plain3 op := by
  cases op with
  | push w v =>
    simp only [plainB, Bool.and_eq_true] at h
    exact Or.inl ⟨⟨Nat.le_of_ble_eq_true h.1, Nat.blt_eq.mp h.2⟩, rfl⟩
  | dup k =>
    simp only [plainB, Bool.and_eq_true] at h
    exact Or.inl ⟨⟨Nat.le_of_ble_eq_true h.1, Nat.le_of_ble_eq_true h.2⟩, rfl⟩
  | swap k =>
    simp only [plainB, Bool.and_eq_true] at h
    exact Or.inl ⟨⟨Nat.le_of_ble_eq_true h.1, Nat.le_of_ble_eq_true h.2⟩, rfl⟩
  | ret => cases h
  | other b => exact Or.inr ⟨b, rfl, Nat.blt_eq.mp h⟩
  | _ => exact Or.inl ⟨trivial, rfl⟩

def bigN (l : List Nat) : Nat := l.foldl (fun acc b => acc * 256 + b) 0

theorem bigN_foldl (init : Nat) (l : List Nat) : l.foldl (fun acc b => acc * 256 + b) init = init * 256 ^ l.length + bigN l := by
  induction l generalizing init with
  | nil => simp [bigN]
  | cons b l ih =>
    simp only [List.foldl_cons, bigN]
    rw [ih, ih (0 * 256 + b), List.length_cons, Nat.pow_succ, Nat.add_mul, Nat.mul_assoc, Nat.mul_comm 256,
      Nat.zero_mul, Nat.zero_add]
    omega

theorem bigN_append (a b : List Nat) : bigN (a ++ b) = bigN a * 256 ^ b.length + bigN b := by
  rw [bigN, List.foldl_append, bigN_foldl]; rfl

theorem bigN_lt (l : List Nat) (h : ∀ v ∈ l, v < 256) : bigN l < 256 ^ l.length := by
  induction l with
  | nil => simp [bigN]
  | cons b l ih =>
    have := ih (fun v hv => h v (by simp [hv]))
    have hb := h b (by simp)
    rw [show b :: l = [b] ++ l from rfl, bigN_append, List.length_append, Nat.pow_add]
    have : bigN [b] = b := by simp [bigN]
    rw [this, show [b].length = 1 from rfl, Nat.pow_one]
    calc b * 256 ^ l.length + bigN l < b * 256 ^ l.length + 256 ^ l.length := by omega
      _ = (b + 1) * 256 ^ l.length := by rw [Nat.add_mul, Nat.one_mul]
      _ ≤ _ := Nat.mul_le_mul_right _ hb

theorem bigN_getD (l : List Nat) (h : ∀ v ∈ l, v < 256) (i : Nat) (hi : i < l.length) :
    bigN l / 256 ^ (l.length - 1 - i) % 256 = l.getD i 0 := by
  have e : l = l.take i ++ ([l.getD i 0] ++ l.drop (i + 1)) := by
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi]
    simp
  have hl : (l.drop (i + 1)).length = l.length - 1 - i := by simp; omega
  have h2 := bigN_lt (l.drop (i + 1)) (fun v hv => h v (List.mem_of_mem_drop hv))
  have hv : l.getD i 0 < 256 := by
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi]; exact h _ (List.getElem_mem hi)
  rw [hl] at h2
  generalize hx : l.getD i 0 = x at *
  have s : bigN l = (bigN (l.take i) * 256 + x) * 256 ^ (l.length - 1 - i) + bigN (l.drop (i + 1)) := by
    conv => lhs; rw [e]
    rw [bigN_append, bigN_append, List.length_append, hl, Nat.pow_add, show [x].length = 1 from rfl, Nat.pow_one,
      show bigN [x] = x by simp [bigN], Nat.add_mul, Nat.mul_assoc, Nat.add_assoc]
  rw [s, Nat.mul_comm _ (256 ^ _), Nat.mul_add_div (Nat.pow_pos (by decide)), Nat.div_eq_of_lt h2, Nat.add_zero,
    Nat.mul_comm, Nat.mul_add_mod, Nat.mod_eq_of_lt hv]

theorem be_bigN (w v : Nat) (h : v < 256 ^ w) : bigN ((be w v).map UInt8.toNat) = v := by
  have : ∀ l : List UInt8, bigN (l.map UInt8.toNat) = Evm.big l := by
    intro l; simp only [bigN, Evm.big, List.foldl_map]
  rw [this, big_be, Nat.mod_eq_of_lt h]

theorem opNat_eq (acc : Nat) (op : Op) (h : plainB op = true) :
    opNat acc op = acc * 256 ^ (enc op).length + bigN ((enc op).map UInt8.toNat) ∧ opLen op = (enc op).length := by
  cases op with
  | push w v =>
    simp only [plainB, Bool.and_eq_true] at h
    have h1 := Nat.le_of_ble_eq_true h.1
    have h2 : v < 256 ^ w := Nat.blt_eq.mp h.2
    constructor
    · show (acc * 256 + (0x5f + w)) * 256 ^ w + v = _
      simp only [enc, List.map_cons, List.length_cons, be_length]
      rw [show (UInt8.ofNat (0x5f + w)).toNat :: (be w v).map UInt8.toNat
        = [(UInt8.ofNat (0x5f + w)).toNat] ++ (be w v).map UInt8.toNat from rfl, bigN_append, be_bigN w v h2,
        List.length_map, be_length, u8, Nat.mod_eq_of_lt (show 0x5f + w < 256 by omega), Nat.pow_succ]
      simp only [bigN, List.foldl, Nat.zero_mul, Nat.zero_add, Nat.add_mul, Nat.mul_assoc, Nat.mul_comm 256]
      omega
    · show 1 + w = _
      simp [enc, be_length, Nat.add_comm]
  | dup k => exact ⟨by simp [opNat, enc, bigN], rfl⟩
  | swap k => exact ⟨by simp [opNat, enc, bigN], rfl⟩
  | other k => exact ⟨by simp [opNat, enc, bigN], rfl⟩
  | _ => exact ⟨by simp [opNat, enc, bigN], rfl⟩

theorem opsNat_eq (P : List Op) (h : ∀ op ∈ P, plainB op = true) : ∀ acc n,
    opsNat acc P = acc * 256 ^ (assemble P).length + bigN ((assemble P).map UInt8.toNat) ∧
      opsLen n P = n + (assemble P).length := by
  induction P with
  | nil => intro acc n; simp [opsNat, opsLen, assemble, bigN]
  | cons op P ih =>
    intro acc n
    obtain ⟨e1, e2⟩ := opNat_eq acc op (h op (by simp))
    obtain ⟨i1, i2⟩ := ih (fun o ho => h o (by simp [ho])) (opNat acc op) (Nat.add n (opLen op))
    have ha : assemble (op :: P) = enc op ++ assemble P := rfl
    rw [ha]
    constructor
    · show opsNat (opNat acc op) P = _
      rw [i1, e1, List.length_append, List.map_append, bigN_append, List.length_map, Nat.pow_add, Nat.add_mul,
        Nat.mul_assoc, Nat.add_assoc]
    · show opsLen (Nat.add n (opLen op)) P = _
      rw [i2, List.length_append, ← e2]
      show n + opLen op + _ = _
      omega

theorem natCode_at (N n : Nat) (b : Blk) (h : blkOK N n b = true) (code : Nat → Nat)
    (hc : ∀ p, p < n → code p = natCode N n p) :
    CodeAt code b.pc ((assemble b.ops).map UInt8.toNat) ∧ code (b.pc + b.len) = b.ctl ∧
      (assemble b.ops).length = b.len ∧ ∀ op ∈ b.ops, Plain3 op := by
  simp only [blkOK, Bool.and_eq_true, List.all_eq_true] at h
  obtain ⟨⟨⟨⟨h1, h2⟩, h3⟩, h4⟩, h5⟩ := h
  have h2 := Nat.eq_of_beq_eq_true h2
  have h3 : b.pc + b.len < n := Nat.blt_eq.mp h3
  have h4 := Nat.blt_eq.mp h4
  have h5 := Nat.eq_of_beq_eq_true h5
  obtain ⟨e1, e2⟩ := opsNat_eq b.ops h1 0 0
  rw [Nat.zero_mul, Nat.zero_add] at e1
  rw [Nat.zero_add] at e2
  have hl : (assemble b.ops).length = b.len := by rw [← e2, h2]
  let L := (assemble b.ops).map UInt8.toNat ++ [b.ctl]
  have hL : L.length = b.len + 1 := by simp [L, hl]
  have hb : ∀ v ∈ L, v < 256 := by
    intro v hv
    simp only [L, List.mem_append, List.mem_map, List.mem_singleton] at hv
    rcases hv with ⟨u, _, rfl⟩ | rfl
    · exact UInt8.toNat_lt u
    · exact h4
  have hN : bigN L = N / 256 ^ (n - (b.pc + b.len) - 1) % 256 ^ (b.len + 1) := by
    show bigN ((assemble b.ops).map UInt8.toNat ++ [b.ctl]) = _
    rw [bigN_append, ← e1]
    simp only [bigN, List.foldl, Nat.zero_mul, Nat.zero_add, List.length_cons, List.length_nil, Nat.pow_one]
    exact h5.symm
  have key : ∀ i, i < b.len + 1 → code (b.pc + i) = L.getD i 0 := by
    intro i hi
    rw [hc _ (by omega), ← bigN_getD L hb i (by omega), hN, hL, natCode]
    have e : n - 1 - (b.pc + i) = (n - (b.pc + b.len) - 1) + (b.len + 1 - 1 - i) := by omega
    rw [e, Nat.pow_add, ← Nat.div_div_eq_div_mul]
    generalize N / 256 ^ (n - (b.pc + b.len) - 1) = X
    have e2 : b.len + 1 = (b.len + 1 - 1 - i) + (i + 1) := by omega
    generalize b.len + 1 - 1 - i = k at *
    rw [e2, Nat.pow_add, Nat.mod_mul_right_div_self, Nat.mod_mod_of_dvd _ (by
      rw [Nat.pow_succ]; exact Nat.dvd_mul_left _ _)]
  refine ⟨?_, ?_, hl, fun op ho => plainB_ok op (h1 op ho)⟩
  · intro i hi
    have hi' : i < b.len := by rw [← hl]; simpa using hi
    rw [key i (by omega)]
    simp only [L]
    rw [List.getD_eq_getElem?_getD, List.getElem?_append_left hi, List.getD_eq_getElem?_getD]
  · rw [key b.len (by omega)]
    simp only [L]
    rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp [hl])]
    simp [hl]

/-! Runs. -/

def find (pc : Nat) : List Blk → Option Blk
  | [] => none
  | b :: B => match Nat.beq pc b.pc with
    | true => some b
    | false => find pc B

theorem find_mem (pc : Nat) (B : List Blk) (b : Blk) (h : find pc B = some b) : b ∈ B ∧ b.pc = pc := by
  induction B with
  | nil => cases h
  | cons c B ih =>
    unfold find at h
    split at h
    · rename_i hp; cases h; exact ⟨by simp, (Nat.eq_of_beq_eq_true hp).symm⟩
    · exact ⟨by simp [(ih h).1], (ih h).2⟩

def memN (d : Nat) : List Nat → Bool
  | [] => false
  | x :: L => Nat.beq d x || memN d L

theorem memN_mem (d : Nat) (L : List Nat) (h : memN d L = true) : d ∈ L := by
  induction L with
  | nil => cases h
  | cons x L ih =>
    simp only [memN, Bool.or_eq_true] at h
    rcases h with h | h
    · rw [Nat.eq_of_beq_eq_true h]; simp
    · simp [ih h]

/-- The side of a JUMPI, the sides left, and the test that the run assumes. -/
def side (v : V) (br : List Bool) (H : List (Tst × Bool)) : Option (Bool × List Bool × List (Tst × Bool)) :=
  match v with
  | .c n => match Nat.beq n 0 with
    | true => some (false, br, H)
    | false => some (true, br, H)
  | .t b => match br with
    | s :: br => some (s, br, (b, s) :: H)
    | [] => none
  | _ => none

/-- State of a run: the address, always that of a JUMPDEST or of the start of a block, the stack, the
    memory, the sides still to take, the tests assumed. -/
structure XS where
  pc : Nat
  a : List V × Mem
  br : List Bool
  hyp : List (Tst × Bool)

/-- One block, from its first instruction. Any other last instruction, such as RETURN, is not executed. -/
def block (B : List Blk) (J : List Nat) (x : XS) : Option XS :=
  match find x.pc B with
  | none => none
  | some b => match srun b.ops x.a with
    | none => none
    | some (st, M) =>
      match Nat.beq b.ctl 0x5b with
      | true => some ⟨Nat.add b.pc b.len, (st, M), x.br, x.hyp⟩
      | false => match Nat.beq b.ctl 0x56 with
        | true => match st with
          | .c d :: st => match memN d J with
            | true => some ⟨d, (st, M), x.br, x.hyp⟩
            | false => none
          | _ => none
        | false => match Nat.beq b.ctl 0x57 with
          | true => match st with
            | .c d :: v :: st => match side v x.br x.hyp with
              | some (true, br, H) => match memN d J with
                | true => some ⟨d, (st, M), br, H⟩
                | false => none
              | some (false, br, H) => some ⟨Nat.add (Nat.add b.pc b.len) 1, (st, M), br, H⟩
              | none => none
            | _ => none
          | false => some ⟨Nat.add b.pc b.len, (st, M), x.br, x.hyp⟩

/-- Blocks up to the address `stop`. A block that starts at a JUMPDEST is found one byte after it. -/
def exec (B : List Blk) (J : List Nat) (stop : Nat) : Nat → XS → Option XS
  | 0, _ => none
  | f + 1, x => match block B J x with
    | none => none
    | some y => match Nat.beq y.pc stop with
      | true => some y
      | false => match memN y.pc J with
        | true => exec B J stop f ⟨Nat.add y.pc 1, y.a, y.br, y.hyp⟩
        | false => exec B J stop f y

/-- The blocks and the jump destinations are in the code of the frame. -/
structure Has (E : Env3) (B : List Blk) (J : List Nat) : Prop where
  blk : ∀ b ∈ B, CodeAt E.toEnv.code b.pc ((assemble b.ops).map UInt8.toNat) ∧ E.toEnv.code (b.pc + b.len) = b.ctl ∧
    (assemble b.ops).length = b.len ∧ ∀ op ∈ b.ops, Plain3 op
  jd : ∀ d ∈ J, E.toEnv.jd d = true ∧ E.toEnv.code d = 0x5b

def Assume (z : Nat) (H : List (Tst × Bool)) : Prop := ∀ p ∈ H, p.1.holds z = p.2

theorem side_sound (σ : Nat → Nat) (z : Nat) (v : V) (br br' : List Bool) (H H' : List (Tst × Bool)) (s : Bool)
    (h : side v br H = some (s, br', H')) (ha : Assume z H') :
    Assume z H ∧ (s = true → v.val σ z ≠ 0) ∧ (s = false → v.val σ z = 0) := by
  unfold side at h
  split at h
  · rename_i n
    split at h
    · rename_i hn; cases h
      exact ⟨ha, (fun h => by cases h), fun _ => Nat.eq_of_beq_eq_true hn⟩
    · rename_i hn; cases h
      exact ⟨ha, fun _ => Nat.ne_of_beq_eq_false hn, (fun h => by cases h)⟩
  · rename_i b
    split at h
    · rename_i s' br1
      cases h
      have hb : b.holds z = s := ha (b, s) (by simp)
      refine ⟨fun p hp => ha p (by simp [hp]), fun hs => ?_, fun hs => ?_⟩
      · show (if b.holds z then 1 else 0) ≠ 0
        rw [hb, hs]; decide
      · show (if b.holds z then 1 else 0) = 0
        rw [hb, hs]; rfl
    · cases h
  · cases h

theorem seg_run4 (E : Env3) (P : List Op) (hP : ∀ op ∈ P, Plain3 op) (pc : Nat)
    (hc : CodeAt E.toEnv.code pc ((assemble P).map UInt8.toNat)) (st st' : List Nat) (mem mem' : Nat → Nat)
    (rds : Nat) (buf : List Nat)
    (h : ∀ m, ∃ m', run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')) :
    Run E ⟨pc, st, mem, rds⟩ buf ⟨pc + (assemble P).length, st', mem', rds⟩ buf := by
  intro m
  obtain ⟨m', hr⟩ := h m
  exact ⟨m', P.length, seg4_run E P hP pc st mem rds m st' mem' m' buf hc hr⟩

/-- One block of the abstract run is a run of the model. -/
theorem block_sound (E : Env3) (B : List Blk) (J : List Nat) (C : Has E B J) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256)
    (S : List Nat) (rds : Nat) (buf : List Nat) (x y : XS) (h : block B J x = some y) (ha : Assume E.cdsize y.hyp)
    (st : List Nat) (m : Nat → Nat) (H : SR E m0 S x.a st m) :
    Assume E.cdsize x.hyp ∧ ∃ st' m', Run E ⟨x.pc, st, m, rds⟩ buf ⟨y.pc, st', m', rds⟩ buf ∧ SR E m0 S y.a st' m' ∧
      (memN y.pc J = true → E.toEnv.code y.pc = 0x5b) := by
  have jj : ∀ d, memN d J = true → E.toEnv.code d = 0x5b := fun d hd => (C.jd d (memN_mem d J hd)).2
  unfold block at h
  split at h
  · cases h
  rename_i b hb
  obtain ⟨hbm, hbp⟩ := find_mem _ _ _ hb
  obtain ⟨c1, c2, c3, c4⟩ := C.blk b hbm
  split at h
  · cases h
  rename_i st1 M hs
  obtain ⟨s1, m1, r1, H1⟩ := srun_all E m0 hm0 S b.ops _ _ hs st m H
  have R1 := seg_run4 E b.ops c4 b.pc c1 st s1 m m1 rds buf r1
  rw [c3, hbp] at R1
  rw [hbp] at c2
  obtain ⟨hst, hM⟩ := H1
  simp only at hst hM
  split at h
  · cases h
    simp only at ha ⊢
    refine ⟨ha, s1, m1, ?_, ⟨hst, hM⟩, jj _⟩
    show Run E _ _ ⟨b.pc + b.len, _, _, _⟩ _
    rw [hbp]; exact R1
  split at h
  · rename_i hc
    have hc := Nat.eq_of_beq_eq_true hc
    split at h
    · split at h
      · rename_i d st2 _ hd
        cases h
        subst hst
        exact ⟨ha, _, m1, run_trans R1 (run_jump E _ d _ m1 rds buf (by rw [c2, hc]) (C.jd d (memN_mem d J hd)).1),
          ⟨rfl, hM⟩, jj _⟩
      · cases h
    · cases h
  split at h
  · rename_i hc
    have hc := Nat.eq_of_beq_eq_true hc
    split at h
    · rename_i d v st2
      subst hst
      split at h
      · rename_i br H' hv
        split at h
        · rename_i hd
          cases h
          obtain ⟨a1, a2, _⟩ := side_sound (sig E.toEnv.cd m0) E.cdsize v _ _ _ _ _ hv ha
          exact ⟨a1, _, m1, run_trans R1 (run_jumpi_yes E _ d _ _ m1 rds buf (by rw [c2, hc]) (a2 rfl)
            (C.jd d (memN_mem d J hd)).1), ⟨rfl, hM⟩, jj _⟩
        · cases h
      · rename_i br H' hv
        cases h
        obtain ⟨a1, _, a2⟩ := side_sound (sig E.toEnv.cd m0) E.cdsize v _ _ _ _ _ hv ha
        refine ⟨a1, _, m1, run_trans R1 (run_jumpi_no E _ _ ?_ d _ _ m1 rds buf (by rw [c2, hc]) (a2 rfl)),
          ⟨rfl, hM⟩, jj _⟩
        show _ = b.pc + b.len + 1
        rw [hbp]
      · cases h
    · cases h
  · cases h
    refine ⟨ha, s1, m1, ?_, ⟨hst, hM⟩, jj _⟩
    show Run E _ _ ⟨b.pc + b.len, _, _, _⟩ _
    rw [hbp]; exact R1

/-- **The abstract run is a run of the model**, for the calldata sizes that agree with the sides taken. -/
theorem exec_sound (E : Env3) (B : List Blk) (J : List Nat) (C : Has E B J) (m0 : Nat → Nat) (hm0 : ∀ x, m0 x < 256)
    (S : List Nat) (rds : Nat) (buf : List Nat) (stop : Nat) : ∀ (f : Nat) (x y : XS), exec B J stop f x = some y →
    Assume E.cdsize y.hyp → ∀ (st : List Nat) (m : Nat → Nat), SR E m0 S x.a st m →
    Assume E.cdsize x.hyp ∧ y.pc = stop ∧ ∃ st' m', Run E ⟨x.pc, st, m, rds⟩ buf ⟨stop, st', m', rds⟩ buf ∧
      SR E m0 S y.a st' m' := by
  intro f
  induction f with
  | zero => intro x y h; cases h
  | succ f ih =>
    intro x y h ha st m H
    unfold exec at h
    split at h
    · cases h
    rename_i y1 hb
    split at h
    · rename_i hp
      cases h
      have hp := Nat.eq_of_beq_eq_true hp
      obtain ⟨a1, s1, m1, R, H1, _⟩ := block_sound E B J C m0 hm0 S rds buf x y hb ha st m H
      rw [hp] at R
      exact ⟨a1, hp, s1, m1, R, H1⟩
    split at h
    · rename_i hj
      have a1 : Assume E.cdsize y1.hyp := by have := exec_hyp E.cdsize B J stop f _ y h ha; exact this
      obtain ⟨a0, s1, m1, R, H1, hd⟩ := block_sound E B J C m0 hm0 S rds buf x y1 hb a1 st m H
      obtain ⟨_, e, s2, m2, R2, H2⟩ := ih _ y h ha s1 m1 H1
      exact ⟨a0, e, s2, m2, run_trans R (run_trans (run_jumpdest E y1.pc _ rfl s1 m1 rds buf (hd hj)) R2), H2⟩
    · have a1 : Assume E.cdsize y1.hyp := by have := exec_hyp E.cdsize B J stop f _ y h ha; exact this
      obtain ⟨a0, s1, m1, R, H1, _⟩ := block_sound E B J C m0 hm0 S rds buf x y1 hb a1 st m H
      obtain ⟨_, e, s2, m2, R2, H2⟩ := ih _ y h ha s1 m1 H1
      exact ⟨a0, e, s2, m2, run_trans R R2, H2⟩
where
  /-- The tests only accumulate. -/
  side_hyp (z : Nat) (v : V) (br br' : List Bool) (H H' : List (Tst × Bool)) (s : Bool)
      (h : side v br H = some (s, br', H')) (ha : Assume z H') : Assume z H :=
    (side_sound (fun _ => 0) z v br br' H H' s h ha).1
  block_hyp (z : Nat) (B : List Blk) (J : List Nat) (x y : XS) (h : block B J x = some y) (ha : Assume z y.hyp) :
      Assume z x.hyp := by
    unfold block at h
    split at h
    · cases h
    split at h
    · cases h
    split at h
    · cases h; exact ha
    split at h
    · split at h
      · split at h
        · cases h; exact ha
        · cases h
      · cases h
    split at h
    · split at h
      · split at h
        · rename_i hv
          split at h
          · cases h; exact side_hyp z _ _ _ _ _ _ hv ha
          · cases h
        · rename_i hv
          cases h; exact side_hyp z _ _ _ _ _ _ hv ha
        · cases h
      · cases h
    · cases h; exact ha
  exec_hyp (z : Nat) (B : List Blk) (J : List Nat) (stop : Nat) : ∀ (f : Nat) (x y : XS), exec B J stop f x = some y →
      Assume z y.hyp → Assume z x.hyp
    | 0, _, _, h, _ => by cases h
    | f + 1, x, y, h, ha => by
      unfold exec at h
      split at h
      · cases h
      rename_i y1 hb
      apply block_hyp z B J x y1 hb
      split at h
      · cases h; exact ha
      split at h
      · have := exec_hyp z B J stop f _ y h ha; exact this
      · have := exec_hyp z B J stop f _ y h ha; exact this

end MLDSA.KS.H4
