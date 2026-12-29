/- SPDX-License-Identifier: MIT
   DFQ44X2H from the decode stage to the return, for a signature that the decode stage accepts and a challenge
   that the sampler draws. The contract returns the success word exactly when the 600 bytes after the signature
   are the hint and c̃ is the hash of FIPS 204. -/
import L4e.ShakeM
import H4.D44X2
import H4.H65
import H4.W44
import MLDSA.KS.Host.ShakeLink
set_option autoImplicit false

namespace MLDSA.KS.H4.V44X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.H44 (kHint44 kPoly44 AtTail44 Pre44 pretail44)
open MLDSA.KS.L5e (ZRange44 zcoef44 idxOf44 cntOf44)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb keccakF PermEnv tapeN rm_of_getD)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt)

set_option maxRecDepth 100000

/-- The frame of a call of `verify` of DFQ44X2H and what it finds around it. `F 0`: the contract itself, `F 1`: the helper
    of the hinted hash, `F 2`: its code hash, `F 3`: the kernels (the contract itself), `F 4`: the terminal kernel.

    The helper answers a 32-byte input with 136 bytes of SHAKE256, an 800-byte state with its Keccak permutation, and
    w1 ‖ hint ‖ transcript as `Out65` says. The three key contracts are those of DFQ44X2 (`HostEnv44`). -/
structure HEnv44 (E : Env3) (xs : Nat → Nat) (key : Key) (F : Nat → Nat) (cal : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) : Prop where
  code : I1.Ok F E
  codeEnd : ∀ p, 23964 ≤ p → E.toEnv.code p ≠ 0x3b
  lt : ∀ i, i < 5 → F i < 2^256
  self : SelfH F E cal
  helperHash : E.codehash (F 1) = F 2
  shake : ∀ I, I.length = 32 → E.toEnv.call (F 1) I = some (shakeM I)
  perm : PermEnv E (F 1) keccakF
  hint : ∀ w H T : List Nat, w.length = 768 → H.length = 600 → 66 ≤ T.length → T.length < 128 → (∀ v ∈ w, v < 256) → (∀ v ∈ H, v < 256) →
    (∀ v ∈ T, v < 256) → ∃ out, E.toEnv.call (F 1) (w ++ H ++ T) = some out ∧ Out65 (shakeP keccakF T 64 ++ w) H out
  term : ∀ I, I.length = 10240 → E.toEnv.call (F 4) I = runCode QT44.termImage I
  termNe : F 4 ≠ F 1
  root : E.sload 0 = addr 0
  rootSize : xs (addr 0) = 18026
  addrLt : ∀ cc, addr cc < 2^256
  addrNe : ∀ cc, cc < 3 → addr cc ≠ F 1
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 2 → ∀ i, i < 32 → E.extcode (addr 0) (17898 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (17898 + 64 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (addr cc) I =
    runCode (S44.slabCode key (L5c.first44 cc) (L5c.nq44 cc) (L5c.st44 cc) ++ dir cc) I

/-- The memory after the copy of the addresses and of tr. -/
def k2 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  let m := writeMem (mstore mem 2336 (E.sload 0)) 2368 ((List.range 128).map fun i => E.extcode (E.sload 0) (17898 + i))
  writeMem m 15680 (readMem m 2432 64)

/-- The copy of the key: from 21863 to 21900. -/
theorem key_run {F : Nat → Nat} {E : Env3} (h : I1.Ok F E) (xs : Nat → Nat) (hx : xs (E.sload 0) = 18026) (sg y : Nat) (h5 : F 5 = sg)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ r' b', Run5 E xs ⟨21863, 953 :: 11520 :: F 3 :: F 1 :: sg :: y :: R, mem, rds⟩ buf
      ⟨21900, 11520 :: F 3 :: F 1 :: sg :: y :: R, k2 E mem, r'⟩ b' := by
  let ρ0 : Nat → Nat := fun i => if i = 6 then F 3 else if i = 7 then F 1 else if i = 8 then y else F i
  have e0 : ∀ i, i < I1.nf → ρ0 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  obtain ⟨ρ, m', r', b1, ⟨e1, rfl, rfl, rfl⟩, w1⟩ := walk_run (T := R)
    (Q := fun ρ m r b => vals ρ [.v 9, .c 18026, .v 9, .c 11520, .v 6, .v 7, .v 5, .v 8] =
      [E.sload 0, 18026, E.sload 0, 11520, F 3, F 1, sg, y] ∧ m = mem ∧ r = rds ∧ b = buf)
    h _ _ _ _ _ _ _ _ wS1_ok (by decide) (bdB_iff (by decide)) ρ0 mem rds buf e0 (by play [wS1, ρ0, h5])
  have e5 : vals ρ0 [.c 953, .c 11520, .v 6, .v 7, .v 5, .v 8] = [953, 11520, F 3, F 1, sg, y] := by
    simp only [vals, List.map_cons, List.map_nil, Sl.val, ρ0, if_true, Nat.reduceEqDiff, if_false, h5]
  rw [e1, e5] at w1
  have w2 := run5_extsize E xs 21870 21871 rfl (E.sload 0) ([18026, E.sload 0, 11520, F 3, F 1, sg, y] ++ R) m' r' b1
    (by rw [h.code _ (by decide)]; decide +kernel)
  rw [hx] at w2
  let ρ1 : Nat → Nat := fun i => if i = 6 then F 3 else if i = 7 then F 1 else if i = 8 then y else
    if i = 9 then 18026 else if i = 10 then E.sload 0 else F i
  have e2 : ∀ i, i < I1.nf → ρ1 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ1]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  have x : wsub 18026 18026 = 0 := by decide
  obtain ⟨ρ', m2, r2, b2, ⟨e3, rfl⟩, w3⟩ := walk_run (T := R)
    (Q := fun ρ m _ _ => vals ρ [.c 11520, .v 6, .v 7, .v 5, .v 8] = [11520, F 3, F 1, sg, y] ∧ m = k2 E m')
    h _ _ _ _ _ _ _ _ wS2_ok (by decide) (bdB_iff (by decide)) ρ1 m' r' b1 e2 (by play [wS2, ρ1, h5, x, k2])
  rw [e3] at w3
  have e4 : vals ρ1 [.v 9, .c 18026, .v 10, .c 11520, .v 6, .v 7, .v 5, .v 8] = [18026, 18026, E.sload 0, 11520, F 3, F 1, sg, y] := by
    simp only [vals, List.map_cons, List.map_nil, Sl.val, ρ1, if_true, Nat.reduceEqDiff, if_false, h5]
  rw [e4] at w3
  exact ⟨r2, b2, run5_trans (run5_trans (run5_of_run E xs w1) w2) (run5_of_run E xs w3)⟩

attribute [local irreducible] mstore writeMem readMem

theorem k2_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    (∀ a, k2 E mem a < 256) ∧
    (∀ i, i < 32 → k2 E mem (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 128 → k2 E mem (2368 + i) = E.extcode (E.sload 0) (17898 + i)) ∧
    (∀ i, i < 64 → k2 E mem (15680 + i) = E.extcode (E.sload 0) (17898 + 64 + i)) ∧
    ∀ a, (a < 2336 ∨ 2496 ≤ a) → (a < 15680 ∨ 15744 ≤ a) → k2 E mem a = mem a := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · simp only [k2]
    apply Rec.wm_lt _ _ _ _ (Rec.rm_lt _ _ _ ?_)
    · apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
    · apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
  · intro i hi
    simp only [k2]
    memr
  · intro i hi
    simp only [k2]
    memr
  · intro i hi
    simp only [k2]
    memr
    exact congrArg _ (by omega)
  · intro a h1 h2
    simp only [k2]
    memr

theorem cdB_len (E : Env3) (a n : Nat) : (cdB E a n).length = n := by simp [cdB]

theorem cdB_lt (E : Env3) (a n : Nat) : ∀ v ∈ cdB E a n, v < 256 := by
  intro v h
  obtain ⟨i, -, rfl⟩ := List.mem_map.mp h
  exact (E.toEnv.cd _).toNat_lt

theorem rm_lst (o : List Nat) (n : Nat) (h : n ≤ o.length) : readMem (fun x => o.getD x 0) 0 n = o.take n := by
  apply rm_of_getD _ _ _ _ (by rw [List.length_take]; omega)
  intro i hi
  rw [Nat.zero_add, Host.getD_take' _ _ _ _ hi]

/-- The first word of the answer of the helper is the word of c̃. -/
theorem word_ct (E : Env3) (sg : Nat) (out : List Nat) (hl : out.length = 96) (hb : ∀ v ∈ out, v < 256) :
    wordAt (fun x => out.getD x 0) 0 = cdword E.toEnv.cd sg ↔ cdB E sg 32 = out.take 32 := by
  have b1 : ∀ x, (fun x => out.getD x 0) x < 256 := fun x => by
    show out.getD x 0 < 256
    rw [List.getD_eq_getElem?_getD]
    cases h : out[x]? with
    | none => decide
    | some v => exact hb v (List.mem_of_getElem? h)
  have b2 : ∀ a, (fun a => (E.toEnv.cd a).toNat) a < 256 := fun a => (E.toEnv.cd a).toNat_lt
  have e1 : readMem (fun x => out.getD x 0) 0 32 = out.take 32 := rm_lst out 32 (by omega)
  have e2 : readMem (fun a => (E.toEnv.cd a).toNat) sg 32 = cdB E sg 32 := by simp only [readMem, cdB]
  constructor
  · intro h
    rw [← e2, ← e1, rm_wb _ b2, rm_wb _ b1, h]
    rfl
  · intro h
    rw [← e1, ← e2, rm_wb _ b1, rm_wb _ b2] at h
    have := congrArg (fun l : List Nat => wordAt (fun x => (l ++ []).getD x 0) 0) h
    rw [wb_word _ (Rec.wordAt_lt _ _ b1), wb_word _ (Rec.wordAt_lt _ _ b2)] at this
    exact this.symm

/-- What DFQ44X2H does from the challenge stage, for a challenge c that the sampler draws. -/
theorem stage44 {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8}
    (X : HEnv44 E xs key F cal addr dir) (sg : Nat) (h5 : F 5 = sg) (hsg : sg < 2^64) (T : List Nat) (hT1 : 66 ≤ T.length) (hT2 : T.length < 128)
    (hTb : ∀ v ∈ T, v < 256) (hTr : ∀ i, i < 64 → T.getD i 0 = (key.tr.getD i 0).toNat)
    {ow bw : Nat} (okbad : wordBytes ow ≠ wordBytes bw)
    {z : Nat → Poly} {h : Rows} {c : Nat → Nat} (n : Nat)
    (hc : sampleNoble .l44 (sgnOf (tapeN shakeM keccakF n (cdB E sg 32))) ((tapeN shakeM keccakF n (cdB E sg 32)).drop 8) = some c)
    (hw : (w1B key z h c).length = 768) (R : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256)
    (hmask : ∀ r, r < 4 → ∀ k, (wordAt mem (3200 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hblk : ∀ j, j < 4 → BlockOK (z j) (readMem mem (3328 + 2048 * j) 2048))
    (hct : ∀ i, i < 32 → mem (11552 + i) = (E.toEnv.cd (sg + i)).toNat) (h32 : wordAt mem 11520 = 32)
    (hfp : 15680 + T.length ≤ wordAt mem 64) (hfp2 : wordAt mem 64 < 2^32) (htl : wordAt mem 15648 = T.length)
    (hTm : ∀ i, 64 ≤ i → i < T.length → mem (15680 + i) = T.getD i 0) (hok : wordAt mem 2272 = ow) (hbad : wordAt mem 2304 = bw)
    (r1 : Nat) (b1 : List Nat) :
    RunEnd E ⟨21900, 11520 :: F 3 :: F 1 :: sg :: R, k2 E mem, r1⟩ b1
      (.ret (if cdB E (sg + 2420) 600 = hint65 (shakeP keccakF T 64 ++ w1B key z h c) ∧
          cdB E sg 32 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 32
        then wordBytes ow else wordBytes bw)) := by
  have hF := X.lt
  have h1 := X.code
  obtain ⟨hM, kroot, kdir, ktr, kfr⟩ := k2_read E mem hmem (by rw [X.root]; exact X.codeBytes)
  generalize hM2 : k2 E mem = M2 at *
  have kw : ∀ a, a + 32 ≤ 2336 ∨ 2496 ≤ a → a + 32 ≤ 15680 → wordAt M2 a = wordAt mem a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a fun j hj => kfr _ (by omega) (Or.inl (by omega))
  intro g
  have h0 := old_ok F hF E E.toEnv.call
  have hb0 := mkCode_lt I0 F
  -- the challenge stage of the old code
  have P : Pre44 (E0 F E) shakeM (F 0) (F 1) (F 2) (F 3) (F 4) _ :=
    { host := hostCode h0 hb0 (hF 0 (by decide)) (hF 1 (by decide)) (hF 2 (by decide)) (hF 3 (by decide))
      stage := recCode h0 hb0
      tLt := hF 4 (by decide)
      self := { selfCall X.self (hF 0 (by decide)) with }
      shake := X.shake
      shakeLen := Host.M.shakeM_length
      shakeBytes := Host.M.shakeM_lt }
  have Y : PermEnv (E0 F E) (F 1) keccakF := ⟨X.perm.perm, X.perm.lanes, X.perm.cdz⟩
  have ct2 : readMem M2 11552 32 = cdB E sg 32 := by
    apply rm_of_getD _ _ _ _ (cdB_len _ _ _)
    intro i hi
    rw [kfr _ (by omega) (by omega), hct i hi]
    simp [cdB, List.getD_eq_getElem?_getD, hi]
  have e64 : wordAt M2 64 = wordAt mem 64 := kw _ (by omega) (by omega)
  obtain ⟨MC, g1, b2, old, AT⟩ := pretail44 shakeM (E0 F E) (F 0) (F 1) (F 2) (F 3) (F 4) _ P keccakF Y sg _ n c hc
    [] M2 r1 b1 hM ct2 (by rw [kw _ (by omega) (by omega)]; exact h32) (by rw [e64]; omega) (by rw [e64]; exact hfp2) 0
  -- the challenge stage of DFQ44X2H
  have rel : RelC St.G.D St.G.W St.G.nf F [] R St.st ⟨22040, 11520 :: F 3 :: F 1 :: sg :: [], M2, r1⟩ b1
      ⟨21900, 11520 :: F 3 :: F 1 :: sg :: R, M2, r1⟩ b1 := by
    refine ⟨fun i => if i = 6 then F 3 else if i = 7 then F 1 else F i, ?_, rfl, rfl, ?_, ?_, fun _ => ⟨rfl, rfl⟩, rfl, ?_⟩
    · intro i hi
      have hi : i < 6 := hi
      dsimp only
      rw [if_neg (by omega), if_neg (by omega)]
    · subst h5; rfl
    · subst h5; rfl
    · intro e he
      obtain rfl := List.mem_singleton.mp he
      exact (kw _ (by omega) (by omega)).trans h32
  obtain ⟨c', hc', S1, g2, b3, q1, q2, -⟩ := sim_to1 (envD hF h1 St.G rfl rfl (by decide)) St.ok St.okst rfl rel
    (show stopT St.G.stops 13267 ≠ none by decide) (show 22040 ≠ 13267 by decide) old (by
      intro c' hc' hex S0' b0' S1' b1' q
      obtain rfl := List.mem_singleton.mp (exits St.ex_ok hc' hex)
      obtain ⟨σ, hF6, p0, -, a0, -⟩ := q
      obtain ⟨pp, ss, mm, rr⟩ := S0'
      dsimp only at p0 a0
      subst p0
      rw [a0]
      exact noBack (envN hF E NbS.G rfl rfl (by decide)) NbS.ok NbS.okst rfl
        (fun _ => ⟨σ, hF6, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩)
        (show stopT NbS.G.stops 13267 ≠ none by decide) (by rfl)) g
  have hex : c'.ex = true := by
    have h : (St.G.Cs.all fun c => c.ex || !Nat.beq c.p0 13267) = true := by decide +kernel
    have h := List.all_eq_true.mp h c' hc'
    obtain ⟨-, -, p0, -⟩ := q2
    have p0 : 13267 = c'.p0 := p0
    rw [← p0, Bool.or_eq_true] at h
    exact h.resolve_right (by decide)
  obtain rfl := List.mem_singleton.mp (exits St.ex_ok hc' hex)
  obtain ⟨σ, hF6, -, p1, a0, a1, a2, a3, -⟩ := q2
  obtain ⟨pp, ss, M1, rr⟩ := S1
  dsimp only at p1 a0 a1 a2 a3
  subst p1
  obtain ⟨rfl, -⟩ := a2 rfl
  obtain ⟨a3, a5⟩ := a3
  have sg0 : F 5 < 2^256 := by omega
  have a5 : wordAt M1 2432 = F 5 := by
    have := a5 _ (List.mem_singleton.mpr rfl)
    have e : σ 5 = F 5 := hF6 5 (by decide)
    have this : wordAt M1 2432 = σ 5 % 2^256 := this
    rw [this, e, Nat.mod_eq_of_lt sg0]
  have a3 : ∀ a, (a < 2432 ∨ 2464 ≤ a) → M1 a = MC a := a3
  -- the memory at the tail
  have fr : ∀ a, 2240 ≤ a → a < 11520 ∨ 15616 ≤ a ∧ a < wordAt mem 64 → MC a = M2 a := fun a h1 h2 => AT.frame a h1 (by rw [e64]; exact h2)
  have frw : ∀ a, 2240 ≤ a → a + 32 ≤ 11520 ∨ 15616 ≤ a ∧ a + 32 ≤ wordAt mem 64 → wordAt MC a = wordAt M2 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a fun j hj => fr _ (by omega) (by omega)
  have hS : ∀ cc, cc < 3 → wordAt MC (2336 + 32 * cc) = addr cc := by
    intro cc hcc
    rw [frw _ (by omega) (by omega)]
    apply Rec.wordAt_bytes _ _ _ (X.addrLt cc)
    intro i hi
    cases cc with
    | zero => rw [kroot i hi, X.root]
    | succ n =>
      rw [show 2336 + 32 * (n + 1) + i = 2368 + (32 * n + i) by omega, kdir _ (by omega), X.root, ← Nat.add_assoc]
      exact X.dirAddr n (by omega) i hi
  have TL : Tl0 E F key z h dir c MC ow bw :=
    { lt := AT.lt
      term := AT.term
      helper := AT.helper
      block := AT.block
      z := fun j hj => by
        rw [rm_ext MC mem _ (3328 + 2048 * j) _ (fun i _ => (fr _ (by omega) (by omega)).trans (kfr _ (by omega) (by omega)))]
        exact hblk j hj
      mask := fun r hr k _ => by rw [frw _ (by omega) (by omega), kw _ (by omega) (by omega)]; exact hmask r hr k
      slab := fun cc hcc I => by rw [hS cc hcc]; exact X.slab cc hcc I
      slabNe := fun cc hcc => by rw [hS cc hcc]; exact X.addrNe cc hcc
      ok := by rw [frw _ (by omega) (by omega), kw _ (by omega) (by omega)]; exact hok
      bad := by rw [frw _ (by omega) (by omega), kw _ (by omega) (by omega)]; exact hbad }
  obtain ⟨S, m, r, g3, b4, q3, m1, m2, m3, m4, m5, m6, m7⟩ := tail_w1 hF h1 X.termNe X.term TL okbad hw a3 a5 sg0 ss g2 b3
  -- the last hash
  have m7' : ∀ a, 15648 ≤ a → a < 15680 + T.length → m a = M2 a := fun a h1 h2 =>
    (m7 a h1 (by omega)).trans (fr a (by omega) (Or.inr ⟨by omega, by omega⟩))
  have mT : readMem m 15680 T.length = T := by
    apply rm_of_getD _ _ _ _ rfl
    intro i hi
    rw [m7' _ (by omega) (by omega)]
    rcases Nat.lt_or_ge i 64 with h | h
    · rw [ktr i h, X.root, X.dirTr i h, hTr i h]
    · rw [kfr _ (by omega) (by omega)]; exact hTm i h hi
  have hwb : ∀ v ∈ w1B key z h c, v < 256 := by
    intro v hv
    obtain ⟨r, -, hv⟩ := List.mem_flatMap.mp hv
    obtain ⟨u, -, rfl⟩ := List.mem_map.mp hv
    exact u.toNat_lt
  obtain ⟨out, call, OUT⟩ := X.hint _ (cdB E (sg + 2420) 600) T hw (cdB_len _ _ _) hT1 hT2 hwb (cdB_lt _ _ _) hTb
  obtain ⟨g4, b5, q4⟩ := lastH h1 S m r b4 sg T.length (m2.trans h5) (by omega)
    (by rw [Rec.wordAt_congr m M2 15648 (fun j hj => m7' _ (by omega) (by omega)), kw _ (by omega) (by omega)]; exact htl) (by omega)
    out OUT.len (by rw [m3, m1, mT]; exact call) g3
  refine ⟨g4, b5, reach4_trans q1 (reach4_trans q3 ?_)⟩
  rw [m4, AT.ct, m5, m6] at q4
  have tk : cdB E (sg + 2420) 600 = hint65 (shakeP keccakF T 64 ++ w1B key z h c) →
      out.take 32 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 32 := by
    intro hh
    rw [show shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 32 = _ from (Host.squeeze_take _ 32 48 (by decide)).symm]
    have l : (squeeze (absorb keccakF (shakeP keccakF T 64 ++ w1B key z h c)) 48).length = 48 := Host.squeeze_length _ _
    apply List.ext_getElem? 
    intro i
    by_cases hi : i < 32
    · have := OUT.digest hh i (by omega)
      rw [List.getElem?_take_of_lt hi, List.getElem?_take_of_lt hi]
      rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by rw [OUT.len]; omega)] at this
      rw [List.getElem?_eq_getElem (by rw [OUT.len]; omega), List.getElem?_eq_getElem (by omega)]
      refine congrArg some (this.trans ?_)
      show ((squeeze _ 48)[i]?).getD 0 = _
      rw [List.getElem?_eq_getElem (by omega)]
      rfl
    · rw [List.getElem?_eq_none (by rw [List.length_take]; omega), List.getElem?_eq_none (by rw [List.length_take]; omega)]
  have e : (wordAt (fun x => out.getD x 0) 64 = 0 ∧ wordAt (fun x => out.getD x 0) 0 = cdword (E0 F E).toEnv.cd sg) ↔
      (cdB E (sg + 2420) 600 = hint65 (shakeP keccakF T 64 ++ w1B key z h c) ∧
          cdB E sg 32 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 32) := by
    rw [OUT.differ]
    constructor
    · rintro ⟨a, b⟩
      exact ⟨a, ((word_ct E sg out OUT.len OUT.lt).mp b).trans (tk a)⟩
    · rintro ⟨a, b⟩
      exact ⟨a, (word_ct E sg out OUT.len OUT.lt).mpr (b.trans (tk a).symm)⟩
  by_cases hh : cdB E (sg + 2420) 600 = hint65 (shakeP keccakF T 64 ++ w1B key z h c) ∧
          cdB E sg 32 = shakeP keccakF (shakeP keccakF T 64 ++ w1B key z h c) 32
  · rw [if_pos hh]; rw [if_pos (e.mpr hh)] at q4; exact q4
  · rw [if_neg hh]; rw [if_neg (fun x => hh (e.mp x))] at q4; exact q4

end MLDSA.KS.H4.V44X2
