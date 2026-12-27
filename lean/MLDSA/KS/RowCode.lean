/- SPDX-License-Identifier: MIT
   The bytecode of one key-specific ML-DSA-65 row contract.

   `rowProg` reproduces the generator `build(True)` of
   bench/key-specific/kronecker/precompose.py. The 4 · 64 matrix words
   and 2 · 64 challenge words are the patched PUSH28 and PUSH11
   immediates. `template_eq` checks the generated image against the
   committed template, with all patches at zero. `row_exec` executes the
   decoded bytes for every key constant and every calldata. -/
import MLDSA.KS.Evm
import MLDSA.KS.Verify
import MLDSA.KS.Template

namespace MLDSA.KS.Row
open MLDSA MLDSA.KS MLDSA.KS.Evm

def offWidth (off : Nat) : Nat := if off = 0 then 0 else if off < 256 then 1 else 2
def pushOff (off : Nat) : Op := .push (offWidth off) off

def header : List Op := [.push 1 128, .push 23 bias, .push 3 q, .push 24 keep, .push 1 207]
def footer : List Op := [.push 2 2072, .push 0 0, .ret]

/-- One quartet. A r is the 28-byte matrix word of position 4n+r and
    T odd the 11-byte challenge word of positions 4n+odd and 4n+odd+2. -/
def quartetOps (n : Nat) (A T : Nat → Nat) : List Op :=
  [.dup 3,
   .push 11 (T 1), .push 2 (15400 + 48*n + 24*1), .cdl, .mul, .dup 4, .and,
   .push 28 (A 3), .push 2 (7208 + 32*(4*n+3)), .cdl, .mul, .dup 4, .shr, .dup 8, .shl, .add,
   .push 28 (A 1), .push 2 (7208 + 32*(4*n+1)), .cdl, .mul, .dup 4, .shr, .add,
   .push 11 (T 0), .push 2 (15400 + 48*n + 24*0), .cdl, .mul, .dup 5, .and,
   .push 28 (A 2), .push 2 (7208 + 32*(4*n+2)), .cdl, .mul, .dup 5, .shr, .dup 9, .shl, .add,
   .push 28 (A 0), .push 2 (7208 + 32*(4*n+0)), .cdl, .mul, .dup 5, .shr, .add,
   .dup 6, .dup 3, .dup 3, .add,
   .dup 8, .dup 2, .push 19 (kk n).1, .mul, .mod, pushOff (32*n+24), .mstore,
   .push 19 (kk n).2.1, .mul, .mod, pushOff (32*n+16), .mstore,
   .dup 7, .add, .sub, .dup 5, .dup 2, .mod, pushOff (32*n+8), .mstore,
   .push 19 (kk n).2.2, .mul, .mod, pushOff (32*n), .mstore]

def rowProg (A T : Nat → Nat → Nat) : List Op :=
  header ++ ((List.range 64).reverse.flatMap fun n => quartetOps n (A n) (T n)) ++ footer

/-- Deployed runtime of a row, before the optional key directory. -/
def rowImage (A T : Nat → Nat → Nat) : List UInt8 := assemble (rowProg A T)

/-! Semantics. -/

def regs : List Nat := [207, keep, q, bias, 128]

def zwords (cd : Nat → UInt8) (n r : Nat) : Nat := cdword cd (7208 + 32*(4*n+r))
def cwords (cd : Nat → UInt8) (n odd : Nat) : Nat := cdword cd (15400 + 48*n + 24*odd)

def store4 (m : Nat → Nat) (n : Nat) (o : Nat × Nat × Nat × Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore m (32*n+24) o.1) (32*n+16) o.2.2.1) (32*n+8) o.2.1) (32*n) o.2.2.2

/-- Memory after all quartets, in the order of the program (n = 63 first). -/
def rowMem (o : Nat → Nat × Nat × Nat × Nat) : Nat → Nat :=
  (List.range 64).reverse.foldl (fun m n => store4 m n (o n)) (fun _ => 0)

def rowBytes (o : Nat → Nat × Nat × Nat × Nat) : List Nat :=
  (List.range 2072).map fun i => rowMem o (0 + i)

/-! The quartet with abstract register values. Keeping the five registers
    as variables lets the kernel check the execution without evaluating
    word operations on symbolic arguments. -/
def pairR (x207 xkeep x128 : Nat) (t cw aHi zHi aLo zLo : Nat) : Nat :=
  wadd (wshr x207 (wmul zLo aLo))
    (wadd (wshl x128 (wshr x207 (wmul zHi aHi))) (wand xkeep (wmul cw t)))

def quartetR (x207 xkeep xq xbias x128 : Nat) (ka tp zw cw : Nat → Nat) (k : Nat × Nat × Nat) :
    Nat × Nat × Nat × Nat :=
  let p1 := pairR x207 xkeep x128 (tp 1) (cw 1) (ka 3) (zw 3) (ka 1) (zw 1)
  let p0 := pairR x207 xkeep x128 (tp 0) (cw 0) (ka 2) (zw 2) (ka 0) (zw 0)
  let s := wadd p0 p1
  let d := wsub (wadd xbias p0) p1
  (wmod (wmul k.1 s) xq, wmod d xq, wmod (wmul k.2.1 s) xq, wmod (wmul k.2.2 d) xq)

theorem quartetR_eq (ka tp zw cw : Nat → Nat) (k : Nat × Nat × Nat) :
    quartetR 207 keep q bias 128 ka tp zw cw k = quartetW ka tp zw cw k := rfl

theorem quartet_run (cd : Nat → UInt8) (n : Nat) (A T : Nat → Nat) (m : Nat → Nat)
    (x207 xkeep xq xbias x128 : Nat) :
    run cd (quartetOps n A T) (.running ⟨[x207, xkeep, xq, xbias, x128], m⟩) =
      .running ⟨[x207, xkeep, xq, xbias, x128],
        store4 m n (quartetR x207 xkeep xq xbias x128 A T (zwords cd n) (cwords cd n) (kk n))⟩ := rfl

theorem quartets_run (cd : Nat → UInt8) (A T : Nat → Nat → Nat) (ns : List Nat) (m : Nat → Nat) :
    run cd (ns.flatMap fun n => quartetOps n (A n) (T n)) (.running ⟨regs, m⟩) =
      .running ⟨regs, ns.foldl (fun m n =>
        store4 m n (quartetW (A n) (T n) (zwords cd n) (cwords cd n) (kk n))) m⟩ := by
  induction ns generalizing m with
  | nil => rfl
  | cons n ns ih =>
    rw [List.flatMap_cons, run_append]
    unfold regs
    rw [quartet_run, quartetR_eq]
    exact ih _

theorem row_run (cd : Nat → UInt8) (A T : Nat → Nat → Nat) :
    run cd (rowProg A T) (.running ⟨[], fun _ => 0⟩) =
      .returned (rowBytes fun n => quartetW (A n) (T n) (zwords cd n) (cwords cd n) (kk n)) := by
  unfold rowProg
  rw [run_append, run_append]
  have hh : run cd header (.running ⟨[], fun _ => 0⟩) = .running ⟨regs, fun _ => 0⟩ := rfl
  rw [hh, quartets_run]
  rfl

def plainB : Op → Bool
  | .push w v => decide (w ≤ 32) && decide (v < 256 ^ w)
  | .dup k => decide (1 ≤ k) && decide (k ≤ 16)
  | .swap k => decide (1 ≤ k) && decide (k ≤ 16)
  | .other _ => false
  | _ => true

theorem plain_of (op : Op) (h : plainB op = true) : Plain op := by
  cases op <;> simp_all [plainB, Plain]

theorem quartet_plain (n : Nat) (hn : n < 64) (A T : Nat → Nat)
    (hA : ∀ r, r < 4 → A r < 2^224) (hT : ∀ odd, odd < 2 → T odd < 2^88) :
    ∀ op ∈ quartetOps n A T, Plain op := by
  have hc := constOK_all n hn
  simp only [constOK, Bool.and_eq_true, decide_eq_true_eq, and_assoc] at hc
  have a0 := hA 0 (by decide); have a1 := hA 1 (by decide)
  have a2 := hA 2 (by decide); have a3 := hA 3 (by decide)
  have t0 := hT 0 (by decide); have t1 := hT 1 (by decide)
  intro op hop
  apply plain_of
  have off (x : Nat) (hx : x < 65536) : plainB (pushOff x) = true := by
    simp only [pushOff, offWidth, plainB]
    split
    · simp_all
    · split <;> simp <;> omega
  simp only [quartetOps, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|
    rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|
    rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl
  all_goals first
    | rfl
    | exact off _ (by omega)
    | (simp only [plainB, decide_eq_true_eq, Bool.and_eq_true]; omega)

theorem row_plain (A T : Nat → Nat → Nat)
    (hA : ∀ n r, n < 64 → r < 4 → A n r < 2^224) (hT : ∀ n odd, n < 64 → odd < 2 → T n odd < 2^88) :
    ∀ op ∈ rowProg A T, Plain op := by
  intro op hop
  simp only [rowProg, List.mem_append, List.mem_flatMap, List.mem_reverse, List.mem_range] at hop
  rcases hop with (h | ⟨n, hn, h⟩) | h
  · simp only [header, List.mem_cons, List.mem_nil_iff, or_false] at h
    rcases h with rfl|rfl|rfl|rfl|rfl <;> apply plain_of <;> decide
  · exact quartet_plain n hn _ _ (fun r hr => hA n r hn hr) (fun o ho => hT n o hn ho) op h
  · simp only [footer, List.mem_cons, List.mem_nil_iff, or_false] at h
    rcases h with rfl|rfl|rfl <;> apply plain_of <;> decide

/-- Execution of the deployed bytes, for all immediates and all calldata.
    `rest` stands for the directory and tr appended to the root row. -/
theorem row_exec (A T : Nat → Nat → Nat) (cd : Nat → UInt8) (rest : List UInt8)
    (hA : ∀ n r, n < 64 → r < 4 → A n r < 2^224) (hT : ∀ n odd, n < 64 → odd < 2 → T n odd < 2^88) :
    exec (rowImage A T ++ rest) cd =
      .returned (rowBytes fun n => quartetW (A n) (T n) (zwords cd n) (cwords cd n) (kk n)) :=
  exec_assemble _ _ _ _ (row_plain A T hA hT) (row_run cd A T)

/-! Rows compiled from a key. -/

theorem kronA_lt (a : Nat → Nat) (h : ∀ i, i < 5 → a i < 2^23) : kronA a < 2^224 := by
  have h0 := h 0 (by decide); have h1 := h 1 (by decide); have h2 := h 2 (by decide)
  have h3 := h 3 (by decide); have h4 := h 4 (by decide)
  unfold kronA
  generalize a 0 = x0 at *; generalize a 1 = x1 at *; generalize a 2 = x2 at *
  generalize a 3 = x3 at *; generalize a 4 = x4 at *
  omega

theorem rowA_lt (key : Key) (i n r : Nat) : rowA key i n r < 2^224 := by
  unfold rowA compA
  apply kronA_lt
  intro j _
  exact Nat.lt_of_lt_of_le (Nat.mod_lt _ (by decide)) (by decide)

theorem rowT_lt (key : Key) (i n odd : Nat) : rowT key i n odd < 2^88 := by
  unfold rowT compT
  have h1 := Nat.mod_lt ((q - keyT key i n odd % q) * scale n odd) (show 0 < q by decide)
  have h2 := Nat.mod_lt ((q - keyT key i n (odd+2) % q) * scale n (odd+2)) (show 0 < q by decide)
  unfold q at *; omega

theorem wordAt_lt (f : Nat → Nat) (off : Nat) (hf : ∀ a, f a < 256) : wordAt f off < 2^256 := by
  have gen (k : Nat) : (List.range k).foldl (fun acc i => acc * 256 + f (off + i)) 0 < 256^k := by
    induction k with
    | zero => simp
    | succ k ih =>
      rw [List.range_succ, List.foldl_append, List.foldl_cons, List.foldl_nil, Nat.pow_succ]
      have := hf (off + k); omega
  exact gen 32

theorem cdword_lt (cd : Nat → UInt8) (off : Nat) : cdword cd off < W :=
  wordAt_lt _ _ (fun a => (cd a).toNat_lt)

theorem rowBytes_congr (o o' : Nat → Nat × Nat × Nat × Nat) (h : ∀ n, n < 64 → o n = o' n) :
    rowBytes o = rowBytes o' := by
  have gen (ns : List Nat) (hn : ∀ n ∈ ns, n < 64) (m : Nat → Nat) :
      ns.foldl (fun m n => store4 m n (o n)) m = ns.foldl (fun m n => store4 m n (o' n)) m := by
    induction ns generalizing m with
    | nil => rfl
    | cons n ns ih =>
      simp only [List.foldl_cons]
      rw [h n (hn n (by simp))]
      exact ih (fun k hk => hn k (by simp [hk])) _
  unfold rowBytes rowMem
  rw [gen _ (fun n hn => by simpa using hn)]

/-- Calldata layout produced by the host and the terminal kernel. -/
structure Layout (cd : Nat → UInt8) (z : Vec) (c : Array Nat) : Prop where
  resp : ∀ n r, n < 64 → r < 4 → zwords cd n r = kronZ (respZ z n r)
  chal : ∀ n odd, n < 64 → odd < 2 → cwords cd n odd % 2^192 = chalW c n odd

theorem quartetW_congr (ka tp zw zw' cw : Nat → Nat) (k : Nat × Nat × Nat)
    (h : ∀ r, r < 4 → zw r = zw' r) : quartetW ka tp zw cw k = quartetW ka tp zw' cw k := by
  unfold quartetW
  rw [h 0 (by decide), h 1 (by decide), h 2 (by decide), h 3 (by decide)]

/-- The deployed row of a registered key returns the quartet outputs of the
    model, for every calldata with the expected response and challenge words. -/
theorem row_exec_spec (key : Key) (z : Vec) (c : Array Nat) (i : Nat) (cd : Nat → UInt8)
    (rest : List UInt8) (hz : ∀ j k, (z.getD j #[]).getD k 0 < q) (hc : Canonical c)
    (hl : Layout cd z c) :
    exec (rowImage (rowA key i) (rowT key i) ++ rest) cd = .returned (rowBytes (quartetOut key z c i)) := by
  have hx := row_exec (rowA key i) (rowT key i) cd rest (fun n r _ _ => rowA_lt key i n r)
    (fun n o _ _ => rowT_lt key i n o)
  refine hx.trans (congrArg Result.returned (rowBytes_congr _ _ ?_))
  intro n hn
  · have hin (cw : Nat → Nat) (hw : ∀ odd, odd < 2 → cw odd < W ∧ cw odd % 2^192 = chalW c n odd) :
        Inputs (respZ z n) (chalC c n) cw := by
      refine ⟨fun r col _ _ => hz _ _, fun r _ => hc _, fun odd ho => (hw odd ho).1, fun odd ho => ?_⟩
      rw [(hw odd ho).2]; rfl
    have hv : ∀ r, r < 4 →
        ((dotEvm (matrixInput .l65 key z i (4*n+r)) (c.getD (4*n+r) 0)
          ((key.t.getD i #[]).getD (4*n+r) 0) : Nat) : Int) % (q : Int) =
        ((dot5 (keyA key i n r) (respZ z n r) : Nat) - (keyT key i n r : Int) * chalC c n r) % (q : Int) :=
      fun r _ => dotEvm_cong _ _ _ _
    have e1 := quartet_eq n hn (keyA key i n) (keyT key i n) (respZ z n) (chalC c n) (cwords cd n) _
      (hin _ (fun odd ho => ⟨cdword_lt _ _, hl.chal n odd hn ho⟩)) hv
    have e2 := quartet_eq n hn (keyA key i n) (keyT key i n) (respZ z n) (chalC c n) (chalW c n) _
      (hin _ (fun odd ho => ⟨by
        have := hc (4*n+odd); have := hc (4*n+(odd+2)); unfold chalW chalC W q at *; omega, by
        have := hc (4*n+odd); have := hc (4*n+(odd+2)); unfold chalW chalC q at *; omega⟩)) hv
    unfold quartetOut rowA rowT
    rw [quartetW_congr _ _ _ (fun r => kronZ (respZ z n r)) _ _ (fun r hr => hl.resp n r hn hr)]
    exact e1.trans e2.symm

/-! The committed template. -/

def zero2 : Nat → Nat → Nat := fun _ _ => 0

/-- Template bytes in program order. -/
def templateB : List Nat :=
  headerB ++ ((List.range 64).reverse.flatMap fun n => quartetB.getD n []) ++ footerB

set_option maxRecDepth 20000 in
theorem quartet_template : ∀ n, n < 64 →
    (assemble (quartetOps n (zero2 n) (zero2 n))).map UInt8.toNat = quartetB.getD n [] := by
  decide +kernel

/-- The generated program with all key immediates at zero is byte for byte
    the template of pre.json. The deployed rows patch exactly those
    immediates (checked against the JavaScript compiler by tools/ks_check.py). -/
theorem template_eq : (rowImage zero2 zero2).map UInt8.toNat = templateB := by
  unfold rowImage rowProg templateB assemble
  simp only [List.flatMap_append, List.map_append]
  have hh : (header.flatMap enc).map UInt8.toNat = headerB := by decide +kernel
  have hf : (footer.flatMap enc).map UInt8.toNat = footerB := by decide +kernel
  have hm : ((List.flatMap (fun n => quartetOps n (zero2 n) (zero2 n)) (List.range 64).reverse).flatMap
      enc).map UInt8.toNat = (List.range 64).reverse.flatMap fun n => quartetB.getD n [] := by
    rw [List.flatMap_assoc, List.map_flatMap]
    have gen (ns : List Nat) (h : ∀ n ∈ ns, n < 64) :
        ns.flatMap (fun n => ((quartetOps n (zero2 n) (zero2 n)).flatMap enc).map UInt8.toNat) =
        ns.flatMap (fun n => quartetB.getD n []) := by
      induction ns with
      | nil => rfl
      | cons n ns ih =>
        simp only [List.flatMap_cons]
        have := quartet_template n (h n (by simp))
        unfold assemble at this
        rw [this, ih (fun k hk => h k (by simp [hk]))]
    exact gen _ (fun n hn => by simpa using hn)
  rw [hh, hf, hm]

/-! Output layout. Quartet n occupies the 32-byte window [32n+24, 32n+56),
    read by the shared inverse kernel with CALLDATALOAD at 24 + 32n. From
    the most significant lane: position 4n+3, 4n+1, 4n+2, then 4n. -/

def laneOf (o : Nat × Nat × Nat × Nat) (l : Nat) : Nat :=
  match l with
  | 0 => o.2.2.2
  | 1 => o.2.1
  | 2 => o.2.2.1
  | _ => o.1

def outByte (o : Nat → Nat × Nat × Nat × Nat) (a : Nat) : Nat :=
  if a < 24 then 0
  else (laneOf (o ((a - 24) / 32)) ((a - 24) % 32 / 8) / 256 ^ (7 - (a - 24) % 32 % 8)) % 256

def Small (o : Nat × Nat × Nat × Nat) : Prop :=
  o.1 < 2^64 ∧ o.2.1 < 2^64 ∧ o.2.2.1 < 2^64 ∧ o.2.2.2 < 2^64

private theorem high_zero (v e : Nat) (hv : v < 2^64) (he : 8 ≤ e) : (v / 256 ^ e) % 256 = 0 := by
  have : 2^64 ≤ 256 ^ e := by
    calc 2^64 = 256^8 := by decide
      _ ≤ 256^e := Nat.pow_le_pow_right (by decide) he
  rw [Nat.div_eq_of_lt (by omega)]

theorem store4_out (m : Nat → Nat) (n : Nat) (o : Nat × Nat × Nat × Nat) (a : Nat) :
    store4 m n o a =
      if 32*n ≤ a ∧ a < 32*n + 32 then (o.2.2.2 / 256 ^ (32*n + 31 - a)) % 256
      else if 32*n+8 ≤ a ∧ a < 32*n + 40 then (o.2.1 / 256 ^ (32*n + 39 - a)) % 256
      else if 32*n+16 ≤ a ∧ a < 32*n + 48 then (o.2.2.1 / 256 ^ (32*n + 47 - a)) % 256
      else if 32*n+24 ≤ a ∧ a < 32*n + 56 then (o.1 / 256 ^ (32*n + 55 - a)) % 256
      else m a := by
  unfold store4 mstore
  simp only [show 32*n+8+31 = 32*n+39 by omega, show 32*n+16+31 = 32*n+47 by omega,
    show 32*n+24+31 = 32*n+55 by omega, show 32*n+8+32 = 32*n+40 by omega,
    show 32*n+16+32 = 32*n+48 by omega, show 32*n+24+32 = 32*n+56 by omega]

theorem store4_window (m : Nat → Nat) (n : Nat) (o : Nat → Nat × Nat × Nat × Nat) (a : Nat)
    (_hs : Small (o n)) (h1 : 32*n + 24 ≤ a) (h2 : a < 32*n + 56) :
    store4 m n (o n) a = outByte o a := by
  obtain ⟨b, rfl⟩ : ∃ b, a = b + 24 := ⟨a - 24, by omega⟩
  rw [store4_out]
  unfold outByte
  rw [if_neg (show ¬ (b + 24 < 24) by omega), Nat.add_sub_cancel]
  have hq : b / 32 = n := by omega
  rw [hq]
  by_cases b0 : b < 32*n + 8
  · rw [if_pos (show 32*n ≤ b + 24 ∧ b + 24 < 32*n + 32 by omega), show b % 32 / 8 = 0 by omega]
    simp only [laneOf]; congr 3; omega
  · rw [if_neg (show ¬ (32*n ≤ b + 24 ∧ b + 24 < 32*n + 32) by omega)]
    by_cases b1 : b < 32*n + 16
    · rw [if_pos (show 32*n+8 ≤ b + 24 ∧ b + 24 < 32*n + 40 by omega), show b % 32 / 8 = 1 by omega]
      simp only [laneOf]; congr 3; omega
    · rw [if_neg (show ¬ (32*n+8 ≤ b + 24 ∧ b + 24 < 32*n + 40) by omega)]
      by_cases b2 : b < 32*n + 24
      · rw [if_pos (show 32*n+16 ≤ b + 24 ∧ b + 24 < 32*n + 48 by omega), show b % 32 / 8 = 2 by omega]
        simp only [laneOf]; congr 3; omega
      · rw [if_neg (show ¬ (32*n+16 ≤ b + 24 ∧ b + 24 < 32*n + 48) by omega),
          if_pos (show 32*n+24 ≤ b + 24 ∧ b + 24 < 32*n + 56 by omega), show b % 32 / 8 = 3 by omega]
        simp only [laneOf]; congr 3; omega

theorem store4_other (m : Nat → Nat) (n : Nat) (o : Nat × Nat × Nat × Nat) (a : Nat)
    (h : 32*n + 56 ≤ a) : store4 m n o a = m a := by
  rw [store4_out]
  rw [if_neg (show ¬ (32*n ≤ a ∧ a < 32*n + 32) by omega),
    if_neg (show ¬ (32*n+8 ≤ a ∧ a < 32*n + 40) by omega),
    if_neg (show ¬ (32*n+16 ≤ a ∧ a < 32*n + 48) by omega),
    if_neg (show ¬ (32*n+24 ≤ a ∧ a < 32*n + 56) by omega)]

private theorem range_rev_succ (k : Nat) : (List.range (k+1)).reverse = k :: (List.range k).reverse := by
  simp [List.range_succ]

theorem fold_window (o : Nat → Nat × Nat × Nat × Nat) (hs : ∀ n, n < 64 → Small (o n)) :
    ∀ k, k ≤ 64 → ∀ m : Nat → Nat, (∀ a, 32*k + 24 ≤ a → a < 2072 → m a = outByte o a) →
      ∀ a, 24 ≤ a → a < 2072 →
        (List.range k).reverse.foldl (fun m n => store4 m n (o n)) m a = outByte o a := by
  intro k
  induction k with
  | zero => intro _ m hm a h1 h2; exact hm a (by omega) h2
  | succ k ih =>
    intro hk m hm a h1 h2
    rw [range_rev_succ, List.foldl_cons]
    apply ih (by omega) _ _ a h1 h2
    intro b hb1 hb2
    by_cases hb : 32*k + 56 ≤ b
    · rw [store4_other _ _ _ _ hb]; exact hm b (by omega) hb2
    · exact store4_window m k o b (hs k (by omega)) hb1 (by omega)

/-- Byte layout of the 2,072 returned bytes. -/
theorem rowBytes_eq (o : Nat → Nat × Nat × Nat × Nat) (hs : ∀ n, n < 64 → Small (o n)) :
    rowBytes o = (List.range 2072).map (outByte o) := by
  unfold rowBytes
  apply List.map_congr_left
  intro a ha
  simp only [List.mem_range] at ha
  rw [Nat.zero_add]
  by_cases h : a < 24
  · unfold rowMem
    rw [show (64 : Nat) = 63 + 1 by rfl, List.range_succ_eq_map, List.reverse_cons, List.foldl_append,
      List.foldl_cons, List.foldl_nil, store4_out]
    rw [if_pos (show 32*0 ≤ a ∧ a < 32*0 + 32 by omega), high_zero _ _ (hs 0 (by decide)).2.2.2 (by omega)]
    unfold outByte; rw [if_pos h]
  · exact fold_window o hs 64 (by decide) _ (fun a h1 h2 => absurd h2 (by omega)) a (by omega) ha

theorem quartetW_small (ka tp zw cw : Nat → Nat) (k : Nat × Nat × Nat) :
    Small (quartetW ka tp zw cw k) := by
  unfold quartetW wmod Small
  simp only [show q ≠ 0 by decide, if_false]
  refine ⟨?_, ?_, ?_, ?_⟩ <;> exact Nat.lt_of_lt_of_le (Nat.mod_lt _ (by decide)) (by decide)

/-- Interface of the shared inverse kernel: byte j of window n. -/
theorem row_exec_layout (key : Key) (z : Vec) (c : Array Nat) (i : Nat) (cd : Nat → UInt8)
    (rest : List UInt8) (hz : ∀ j k, (z.getD j #[]).getD k 0 < q) (hc : Canonical c)
    (hl : Layout cd z c) :
    exec (rowImage (rowA key i) (rowT key i) ++ rest) cd =
      .returned ((List.range 2072).map (outByte (quartetOut key z c i))) := by
  rw [row_exec_spec key z c i cd rest hz hc hl, rowBytes_eq]
  intro n _; unfold quartetOut; exact quartetW_small _ _ _ _ _

end MLDSA.KS.Row
