/- SPDX-License-Identifier: MIT
   What the slab terminal returns (slab 1.3.0): the records read back from
   its final memory, and their values given the forward kernel interface.

   A lane is MULMOD(16K, word, q·2^H). With the four limbs of K and of the
   word at a pitch of 64 bits, the products of weight at least 3 are
   multiples of 2^H and the others stay below the byte boundary under H
   (ktOK). The result is then the low products plus 2^H times a residue
   modulo q, and that residue is 2^j·phi times the output of the DFX
   terminal (`record_z`, `record_c`): the slab key constants carry the
   inverse factors. -/
import MLDSA.KS.Q.Terminal

namespace MLDSA.KS.QTerm
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Term (root sigma bound inOff tv inWord tvq tvq_lt lane beta tv_eq termOK termOK_all sumR
  ForwardOut term_transform)

/-! Reading the records back. -/

def relOffs : List Nat :=
  [0, 8, 14, 20, 26, 175, 32, 40, 46, 52, 58, 160, 64, 72, 78, 84, 90, 143, 96, 104, 110, 116, 122, 128]

theorem relStores_offs (K w : Nat → Nat) (c : Nat) (m : Nat → Nat) :
    (relStores K w c m).map (·.1) = relOffs := rfl

theorem range_split (n : Nat) : ∀ N, n < N → ∃ X, List.range N = List.range n ++ n :: X ∧ ∀ x ∈ X, n < x := by
  intro N hN
  induction N with
  | zero => omega
  | succ m ih =>
    by_cases h : n = m
    · subst h; exact ⟨[], by simp [List.range_succ], by simp⟩
    · obtain ⟨X, hX, hgt⟩ := ih (by omega)
      refine ⟨X ++ [m], by rw [List.range_succ, hX]; simp, ?_⟩
      intro x hx
      rcases List.mem_append.mp hx with h' | h'
      · exact hgt x h'
      · simp only [List.mem_cons, List.mem_nil_iff, or_false] at h'; omega

theorem later_addr (cd : Nat → UInt8) (n : Nat) (X : List Nat) (hX : ∀ x ∈ X, n < x) (p : Nat × Nat)
    (hp : p ∈ allStores cd X) : recA n + 207 ≤ p.1 := by
  simp only [allStores, List.mem_flatMap] at hp
  obtain ⟨n', hn', h⟩ := hp
  simp only [stores, List.mem_map] at h
  obtain ⟨y, _, rfl⟩ := h
  have := hX n' hn'
  show recA n + 207 ≤ recA n' + y.1
  unfold recA; omega

/-- Bytes [o, o + k) of record n, from the store (a, V) that covers them last. -/
theorem read_rec (cd : Nat → UInt8) (n : Nat) (hn : n < 64) (i o k a V : Nat)
    (hc : covers relOffs i o k = true) (hok : o + k ≤ 207)
    (hget : (relStores (kP n) (ldW cd n) (cdword cd (inOff n 5)) md).getD i (0, 0) = (a, V)) :
    wordN k (termMem cd) (recA n + o) = V / 256 ^ (a + 32 - o - k) % 256 ^ k := by
  obtain ⟨X, hX, hgt⟩ := range_split n 64 hn
  unfold termMem
  rw [hX]
  have e : allStores cd (List.range n ++ n :: X) = allStores cd (List.range n) ++
      (relStores (kP n) (ldW cd n) (cdword cd (inOff n 5)) md).map (fun p => (recA n + p.1, p.2)) ++
      allStores cd X := by
    simp only [allStores, List.flatMap_append, List.flatMap_cons, stores, List.append_assoc]
  rw [e]
  have h := read_idx (mstoreAll (fun _ => 0) (allStores cd (List.range n))) (recA n)
    (relStores (kP n) (ldW cd n) (cdword cd (inOff n 5)) md) [] (allStores cd X) i o k
    (by rw [relStores_offs]; exact hc)
    (fun p hp => Or.inr (by have := later_addr cd n X hgt p hp; omega))
  rw [hget] at h
  rw [← h, List.nil_append, ← mstoreAll_append, ← List.append_assoc]

theorem z_pieces (f : Nat → Nat) (a : Nat) :
    wordN 32 f a = wordN 8 f a * 256^24 + wordN 6 f (a + 8) * 256^18 + wordN 6 f (a + 14) * 256^12 +
      wordN 6 f (a + 20) * 256^6 + wordN 6 f (a + 26) := by
  have e1 := wordN_add 8 24 f a
  have e2 := wordN_add 6 18 f (a + 8)
  have e3 := wordN_add 6 12 f (a + 14)
  have e4 := wordN_add 6 6 f (a + 20)
  simp only [Nat.add_assoc, Nat.reduceAdd] at e1 e2 e3 e4
  rw [show (32 : Nat) = 8 + 24 by rfl, e1, e2, e3, e4]
  have p1 : (256 : Nat)^24 = 256^18 * 256^6 := by decide
  have p2 : (256 : Nat)^18 = 256^12 * 256^6 := by decide
  have p3 : (256 : Nat)^12 = 256^6 * 256^6 := by decide
  generalize wordN 8 f a = x0
  generalize wordN 6 f (a + 8) = x1
  generalize wordN 6 f (a + 14) = x2
  generalize wordN 6 f (a + 20) = x3
  generalize wordN 6 f (a + 26) = x4
  omega

/-- The Z word as its five stored pieces. -/
def zLanes (k : Nat) (w : Nat → Nat) : Nat :=
  wmulmod k (w 0) (md 0) / 256^24 % 256^8 * 256^24 + wmulmod k (w 1) (md 1) / 256^26 % 256^6 * 256^18 +
  wmulmod k (w 2) (md 2) / 256^26 % 256^6 * 256^12 + wmulmod k (w 3) (md 3) / 256^26 % 256^6 * 256^6 +
  wmulmod k (w 4) (md 4) / 256^26 % 256^6

theorem zv_read (cd : Nat → UInt8) (n idx : Nat) (hn : n < 64) (hi : idx < 4) :
    wordN 32 (termMem cd) (zA n idx) = zLanes (kP n idx) (ldW cd n) := by
  rcases (show idx = 0 ∨ idx = 1 ∨ idx = 2 ∨ idx = 3 by omega) with rfl | rfl | rfl | rfl
  · show wordN 32 (termMem cd) (recA n + 64) = _
    rw [z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 12 64 8 64 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 13 72 6 72 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 14 78 6 78 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 15 84 6 84 _ (by decide +kernel) (by decide) rfl
    have r4 := read_rec cd n hn 16 90 6 90 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3 r4
    rw [r0, r1, r2, r3, r4]
    unfold zLanes
    simp only [Nat.add_assoc]
  · show wordN 32 (termMem cd) (recA n + 0) = _
    rw [z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 0 0 8 0 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 1 8 6 8 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 2 14 6 14 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 3 20 6 20 _ (by decide +kernel) (by decide) rfl
    have r4 := read_rec cd n hn 4 26 6 26 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3 r4
    rw [r0, r1, r2, r3, r4]
    unfold zLanes
    simp only [Nat.add_assoc]
  · show wordN 32 (termMem cd) (recA n + 96) = _
    rw [z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 18 96 8 96 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 19 104 6 104 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 20 110 6 110 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 21 116 6 116 _ (by decide +kernel) (by decide) rfl
    have r4 := read_rec cd n hn 22 122 6 122 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3 r4
    rw [r0, r1, r2, r3, r4]
    unfold zLanes
    simp only [Nat.add_assoc]
  · show wordN 32 (termMem cd) (recA n + 32) = _
    rw [z_pieces]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r0 := read_rec cd n hn 6 32 8 32 _ (by decide +kernel) (by decide) rfl
    have r1 := read_rec cd n hn 7 40 6 40 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 8 46 6 46 _ (by decide +kernel) (by decide) rfl
    have r3 := read_rec cd n hn 9 52 6 52 _ (by decide +kernel) (by decide) rfl
    have r4 := read_rec cd n hn 10 58 6 58 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub] at r0 r1 r2 r3 r4
    rw [r0, r1, r2, r3, r4]
    unfold zLanes
    simp only [Nat.add_assoc]

/-- Offset of the pair word of parity odd. -/
def pOff : Nat → Nat
  | 0 => 143 | _ => 175

/-- A challenge lane: MULMOD by q·2^196, then SHR 196. -/
def cLane (cd : Nat → UInt8) (n idx : Nat) : Nat := wshr 196 (wmulmod (cdword cd (inOff n 5)) (kP n idx) (md 0))

theorem pair_split (f : Nat → Nat) (a : Nat) :
    wordN 32 f a = wordN 17 f a * 256^15 + wordN 15 f (a + 17) := wordN_add 17 15 f a

theorem pair_read (cd : Nat → UInt8) (n odd : Nat) (hn : n < 64) (ho : odd < 2) :
    wordN 32 (termMem cd) (recA n + pOff odd) =
      cLane cd n (odd + 2) % 256^17 * 256^15 + cLane cd n odd % 256^15 := by
  rcases (show odd = 0 ∨ odd = 1 by omega) with rfl | rfl
  · show wordN 32 (termMem cd) (recA n + 143) = _
    rw [pair_split]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r1 := read_rec cd n hn 23 143 17 128 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 17 160 15 143 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub, Nat.pow_zero, Nat.div_one] at r1 r2
    rw [r1, r2]
    rfl
  · show wordN 32 (termMem cd) (recA n + 175) = _
    rw [pair_split]
    simp only [Nat.add_assoc, Nat.reduceAdd]
    have r1 := read_rec cd n hn 11 175 17 160 _ (by decide +kernel) (by decide) rfl
    have r2 := read_rec cd n hn 5 192 15 175 _ (by decide +kernel) (by decide) rfl
    simp only [Nat.reduceAdd, Nat.reduceSub, Nat.pow_zero, Nat.div_one] at r1 r2
    rw [r1, r2]
    rfl

/-! The value of a lane. -/

def phi (k : Nat) : Nat := phiTab.getD k 0

/-- Weights of the four lanes of a word in the residue of its product by K. -/
def uW (K : Nat) : Nat → Nat
  | 0 => lane K 3
  | 1 => lane K 2 + 2^64 * lane K 3
  | 2 => lane K 1 + 2^64 * lane K 2 + 2^64 * 2^64 * lane K 3
  | _ => lane K 0 + 2^64 * lane K 1 + 2^64 * 2^64 * lane K 2 + 2^64 * 2^64 * 2^64 * lane K 3

/-- Bound of the products below 2^192, for lanes at most 1. -/
def lowK (K : Nat) : Nat :=
  lane K 0 + 2^64 * (lane K 0 + lane K 1) + 2^64 * 2^64 * (lane K 0 + lane K 1 + lane K 2)

/-- Table checks of quartet n: the lanes stay below 2^48, the products
    below 2^192 stay below 2^188, and the weights of the multiplier are phi
    times those of the root of the DFX terminal. -/
def ktOK (n : Nat) : Bool :=
  decide (bound n < 2^48) &&
  (List.range 4).all fun idx =>
    let K := kT n idx
    decide (K < 2^256) && decide (bound n * lowK K < 2^188) &&
    (List.range 4).all fun l => decide (uW K l % q = phi (4*n + idx) * beta (root n idx) l % q)

set_option maxRecDepth 100000 in
theorem ktOK_all : ∀ n, n < 64 → ktOK n = true := by decide +kernel

theorem prod_split3 (k0 k1 k2 k3 l0 l1 l2 l3 b : Nat) :
    (k0 + b*k1 + b*b*k2 + b*b*b*k3) * (l0 + b*l1 + b*b*l2 + b*b*b*l3) =
      (l0*k0 + b*(l0*k1 + l1*k0) + b*b*(l0*k2 + l1*k1 + l2*k0)) +
      b*b*b*(l0*k3 + l1*(k2 + b*k3) + l2*(k1 + b*k2 + b*b*k3) + l3*(k0 + b*k1 + b*b*k2 + b*b*b*k3)) := by
  simp only [Nat.add_mul, Nat.mul_add]; ac_rfl

/-- Residue part of K·W: the products of weight at least 3. -/
def uSum (K W : Nat) : Nat :=
  lane W 0 * uW K 0 + lane W 1 * uW K 1 + lane W 2 * uW K 2 + lane W 3 * uW K 3

/-- The products of weight at most 2. -/
def lowSum (K W : Nat) : Nat :=
  lane W 0 * lane K 0 + 2^64 * (lane W 0 * lane K 1 + lane W 1 * lane K 0) +
    2^64 * 2^64 * (lane W 0 * lane K 2 + lane W 1 * lane K 1 + lane W 2 * lane K 0)

theorem kw_split (K W : Nat) (hK : K < 2^256) (hW : W < 2^256) :
    K * W = lowSum K W + 2^64 * 2^64 * 2^64 * uSum K W := by
  have eK : K = lane K 0 + 2^64*lane K 1 + 2^64*2^64*lane K 2 + 2^64*2^64*2^64*lane K 3 := by
    simp only [lane]; omega
  have eW : W = lane W 0 + 2^64*lane W 1 + 2^64*2^64*lane W 2 + 2^64*2^64*2^64*lane W 3 := by
    simp only [lane]; omega
  unfold lowSum uSum
  simp only [uW]
  generalize lane K 0 = k0 at *; generalize lane K 1 = k1 at *
  generalize lane K 2 = k2 at *; generalize lane K 3 = k3 at *
  generalize lane W 0 = l0 at *; generalize lane W 1 = l1 at *
  generalize lane W 2 = l2 at *; generalize lane W 3 = l3 at *
  subst eK; subst eW
  exact prod_split3 k0 k1 k2 k3 l0 l1 l2 l3 (2^64)

theorem lowSum_le (K W bd : Nat) (hb : ∀ l, l < 4 → lane W l ≤ bd) : lowSum K W ≤ bd * lowK K := by
  have h0 := hb 0 (by decide); have h1 := hb 1 (by decide); have h2 := hb 2 (by decide)
  have p (i m : Nat) (hi : lane W i ≤ bd) : lane W i * lane K m ≤ bd * lane K m := Nat.mul_le_mul_right _ hi
  have a1 := p 0 0 h0; have a2 := p 0 1 h0; have a3 := p 1 0 h1
  have a4 := p 0 2 h0; have a5 := p 1 1 h1; have a6 := p 2 0 h2
  unfold lowSum lowK
  simp only [Nat.mul_add, Nat.mul_left_comm bd]
  generalize lane W 0 * lane K 0 = x1 at *; generalize lane W 0 * lane K 1 = x2 at *
  generalize lane W 1 * lane K 0 = x3 at *; generalize lane W 0 * lane K 2 = x4 at *
  generalize lane W 1 * lane K 1 = x5 at *; generalize lane W 2 * lane K 0 = x6 at *
  generalize bd * lane K 0 = y0 at *; generalize bd * lane K 1 = y1 at *; generalize bd * lane K 2 = y2 at *
  omega

/-- A product reduced modulo q·M: what is below M stays, what is above is reduced modulo q. -/
theorem split_mod (L M x : Nat) (hL : L < M) : (L + M * x) % (8380417 * M) = L + M * (x % 8380417) := by
  have hr : x % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have e : L + M * x = (L + M * (x % 8380417)) + (8380417 * M) * (x / 8380417) := by
    have hx : M * x = M * (8380417 * (x / 8380417) + x % 8380417) := by rw [Nat.div_add_mod]
    rw [hx, Nat.mul_add, ← Nat.mul_assoc, Nat.mul_comm M 8380417]
    omega
  rw [e, Nat.add_mul_mod_self_left]
  apply Nat.mod_eq_of_lt
  have h1 : M * (x % 8380417) ≤ M * 8380416 := Nat.mul_le_mul_left _ (by omega)
  generalize M * (x % 8380417) = y at *
  omega

theorem lane_gen (K W c MH G MB R bd : Nat) (hc : c * (2^64 * 2^64 * 2^64) = MH * G) (hM : MH = MB * R)
    (hMB : 0 < MB) (hR : 0 < R) (hK : K < 2^256) (hW : W < 2^256) (hb : ∀ l, l < 4 → lane W l ≤ bd)
    (hlow : c * (bd * lowK K) < MB) :
    (c * (K * W)) % (8380417 * MH) / MB = R * ((G * uSum K W) % 8380417) := by
  have hl : c * lowSum K W < MB :=
    Nat.lt_of_le_of_lt (Nat.mul_le_mul_left c (lowSum_le K W bd hb)) hlow
  have hMH : MB ≤ MH := by rw [hM]; exact Nat.le_mul_of_pos_right _ hR
  rw [kw_split K W hK hW, Nat.mul_add, ← Nat.mul_assoc c, hc, Nat.mul_assoc MH,
    split_mod _ _ _ (Nat.lt_of_lt_of_le hl hMH), hM, Nat.mul_assoc MB, Nat.add_mul_div_left _ _ hMB,
    Nat.div_eq_of_lt hl, Nat.zero_add]

theorem nmul_cong (a u v : Nat) (h : u % q = v % q) : (a * u) % q = (a * v) % q := by
  rw [Nat.mul_mod, h, ← Nat.mul_mod]

theorem nadd_cong (a a' b b' : Nat) (h1 : a % q = a' % q) (h2 : b % q = b' % q) :
    (a + b) % q = (a' + b') % q := by
  rw [Nat.add_mod, h1, h2, ← Nat.add_mod]

/-- The output of the DFX terminal as a sum over the lanes. -/
theorem tvq_lanes (n idx W : Nat) (hn : n < 64) (hi : idx < 4) (hW : W < 2^256)
    (hb : ∀ l, l < 4 → lane W l ≤ bound n) :
    tvq n idx W = (lane W 0 * beta (root n idx) 0 + lane W 1 * beta (root n idx) 1 +
      lane W 2 * beta (root n idx) 2 + lane W 3 * beta (root n idx) 3) % q := by
  have chk := termOK_all n hn
  simp only [termOK, List.all_eq_true, List.mem_range, Bool.and_eq_true, decide_eq_true_eq] at chk
  obtain ⟨⟨hr, hs⟩, _⟩ := chk idx hi
  unfold tvq
  generalize root n idx = r at hr hs ⊢
  have hle (l m : Nat) (hl : l < 4) : lane W l * lane r m ≤ lane r m * bound n := by
    rw [Nat.mul_comm]; exact Nat.mul_le_mul_left _ (hb l hl)
  have := hle 0 0 (by decide); have := hle 0 1 (by decide); have := hle 0 2 (by decide)
  have := hle 0 3 (by decide); have := hle 1 0 (by decide); have := hle 1 1 (by decide)
  have := hle 1 2 (by decide); have := hle 2 0 (by decide); have := hle 2 1 (by decide)
  have := hle 3 0 (by decide)
  simp only [sumR, Nat.add_mul] at hs
  exact tv_eq r W hr hW (by omega) (by omega) (by omega) (by omega)

/-- The residue of a product by the multiplier is phi times the DFX output. -/
theorem uSum_mod (n idx W : Nat) (hn : n < 64) (hi : idx < 4) (hW : W < 2^256)
    (hb : ∀ l, l < 4 → lane W l ≤ bound n) :
    uSum (kT n idx) W % q = (phi (4*n + idx) * tvq n idx W) % q := by
  have chk := ktOK_all n hn
  simp only [ktOK, List.all_eq_true, List.mem_range, Bool.and_eq_true, decide_eq_true_eq] at chk
  obtain ⟨_, hu⟩ := chk.2 idx hi
  rw [tvq_lanes n idx W hn hi hW hb]
  have e : phi (4*n + idx) * (lane W 0 * beta (root n idx) 0 + lane W 1 * beta (root n idx) 1 +
      lane W 2 * beta (root n idx) 2 + lane W 3 * beta (root n idx) 3) =
      lane W 0 * (phi (4*n + idx) * beta (root n idx) 0) + lane W 1 * (phi (4*n + idx) * beta (root n idx) 1) +
      lane W 2 * (phi (4*n + idx) * beta (root n idx) 2) + lane W 3 * (phi (4*n + idx) * beta (root n idx) 3) := by
    simp only [Nat.mul_add, Nat.mul_left_comm (phi (4*n + idx))]
  rw [nmul_cong _ _ _ (Nat.mod_mod _ _), e]
  unfold uSum
  exact nadd_cong _ _ _ _ (nadd_cong _ _ _ _ (nadd_cong _ _ _ _ (nmul_cong _ _ _ (hu 0 (by decide)))
    (nmul_cong _ _ _ (hu 1 (by decide)))) (nmul_cong _ _ _ (hu 2 (by decide))))
    (nmul_cong _ _ _ (hu 3 (by decide)))

/-! Records, given the forward kernel interface. -/

/-- Kronecker word of the slab layout: column j at bit 49(4 - j). -/
def kron49 (f : Nat → Nat) : Nat := f 4 + 2^49 * f 3 + 2^98 * f 2 + 2^147 * f 1 + 2^196 * f 0

/-- Factor 2^j of lane j of a Z word. -/
def gainZ : Nat → Nat
  | 0 => 1 | 1 => 2 | 2 => 4 | 3 => 8 | _ => 16

theorem cdword_lt256 (cd : Nat → UInt8) (off : Nat) : cdword cd off < 2^256 := by
  have := wordN_lt 32 (fun a => (cd a).toNat) off (fun i _ => (cd (off + i)).toNat_lt)
  exact Nat.lt_of_lt_of_le this (by decide)

theorem word_small (W bd : Nat) (hW : W < 2^256) (hb : lane W 3 ≤ bd) (hbd : bd < 2^48) : W < 2^240 := by
  simp only [lane] at hb; omega

/-- A word loaded two bytes late, when its two top bytes and those of the next word are zero. -/
theorem cdword_shift2 (cd : Nat → UInt8) (a : Nat) (h1 : cdword cd a < 2^240)
    (h2 : cdword cd (a + 32) < 2^240) : cdword cd (a + 2) = cdword cd a * 2^16 := by
  rw [cdword_eq] at h1 h2 ⊢
  rw [cdword_eq]
  have e1 := wordN_add 2 30 (fun x => (cd x).toNat) a
  have e2 := wordN_add 30 2 (fun x => (cd x).toNat) (a + 2)
  have e3 := wordN_add 2 30 (fun x => (cd x).toNat) (a + 32)
  have b (k off : Nat) : wordN k (fun x => (cd x).toNat) off < 256^k :=
    wordN_lt k _ off (fun i _ => (cd (off + i)).toNat_lt)
  have l30 := b 30 (a + 2)
  have l30' := b 30 (a + 32 + 2)
  simp only [Nat.reduceAdd, Nat.add_assoc] at e1 e2 e3 l30'
  generalize wordN 32 (fun x => (cd x).toNat) a = X at *
  generalize wordN 32 (fun x => (cd x).toNat) (a + 2) = Y at *
  generalize wordN 32 (fun x => (cd x).toNat) (a + 32) = Z at *
  generalize wordN 30 (fun x => (cd x).toNat) (a + 2) = M at *
  generalize wordN 30 (fun x => (cd x).toNat) (a + 34) = M' at *
  generalize wordN 2 (fun x => (cd x).toNat) a = t0 at *
  generalize wordN 2 (fun x => (cd x).toNat) (a + 32) = t1 at *
  omega

section
variable (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOut cd u)
include hf

theorem fw_small (n j : Nat) (hn : n < 64) (hj : j < 6) : inWord cd n j < 2^240 := by
  have chk := ktOK_all n hn
  simp only [ktOK, Bool.and_eq_true, decide_eq_true_eq] at chk
  exact word_small _ _ (cdword_lt256 cd _) (hf.bounded j n 3 hj hn (by decide)) chk.1

/-- The response words loaded two bytes late are the forward words shifted by 16 bits. -/
theorem ldW_shift (n j : Nat) (hn : n < 64) (h1 : 1 ≤ j) (h4 : j ≤ 4) : ldW cd n j = inWord cd n j * 2^16 := by
  have hnext : cdword cd (inOff n j + 32) < 2^240 := by
    by_cases h : n < 63
    · have := fw_small cd u hf (n + 1) j (by omega) (by omega)
      rw [show inOff n j + 32 = inOff (n + 1) j by unfold inOff; omega]; exact this
    · have := fw_small cd u hf 0 (j + 1) (by omega) (by omega)
      rw [show inOff n j + 32 = inOff 0 (j + 1) by unfold inOff; omega]; exact this
  have hs := cdword_shift2 cd (inOff n j) (fw_small cd u hf n j hn (by omega)) hnext
  rcases (show j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 by omega) with rfl | rfl | rfl | rfl <;> exact hs

end

/-- Lane 0: no shift, modulus q·2^196, read from bit 192. -/
theorem lane_v0 (K W bd : Nat) (hK : K < 2^256) (hW : W < 2^256) (hb : ∀ l, l < 4 → lane W l ≤ bd)
    (hlow : bd * lowK K < 2^188) :
    wmulmod (16 * K) W (md 0) / 256^24 % 256^8 = 16 * ((1 * uSum K W) % 8380417) := by
  have h := lane_gen K W 16 (2^196) 1 (2^192) 16 bd (by decide) (by decide) (by decide) (by decide) hK hW hb
    (by generalize bd * lowK K = x at *; omega)
  have hr : (1 * uSum K W) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  unfold wmulmod; rw [md.eq_1]
  rw [if_neg (by decide), Nat.mul_assoc 16 K W, show (256 : Nat)^24 = 2^192 by decide, h]
  generalize (1 * uSum K W) % 8380417 = r at *
  omega

/-- Lanes 1 to 4: the word is shifted by 16 bits, modulus q·2^H, read from bit 208. -/
theorem lane_vj (K W bd MH G R : Nat) (hc : 16 * 2^16 * (2^64 * 2^64 * 2^64) = MH * G) (hM : MH = 2^208 * R)
    (hR : 0 < R) (hR8 : R ≤ 8) (hK : K < 2^256) (hW : W < 2^256) (hb : ∀ l, l < 4 → lane W l ≤ bd)
    (hlow : bd * lowK K < 2^188) :
    (16 * K * (W * 2^16)) % (8380417 * MH) / 256^26 % 256^6 = R * ((G * uSum K W) % 8380417) := by
  have h := lane_gen K W (16 * 2^16) MH G (2^208) R bd hc hM (by decide) hR hK hW hb
    (by generalize bd * lowK K = x at *; omega)
  have hr : (G * uSum K W) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have e : 16 * K * (W * 2^16) = 16 * 2^16 * (K * W) := by
    rw [Nat.mul_assoc 16 K, ← Nat.mul_assoc K W, Nat.mul_comm (K * W), ← Nat.mul_assoc]
  rw [e, show (256 : Nat)^26 = 2^208 by decide, h]
  have : R * ((G * uSum K W) % 8380417) ≤ 8 * 8380416 :=
    Nat.mul_le_mul hR8 (by omega)
  generalize R * ((G * uSum K W) % 8380417) = y at *
  omega

/-- The Z word in terms of the residues of the five lanes. -/
theorem zLanes_val (K bd : Nat) (w W : Nat → Nat) (hK : K < 2^256) (hlow : bd * lowK K < 2^188)
    (hW : ∀ j, j < 5 → W j < 2^256) (hb : ∀ j, j < 5 → ∀ l, l < 4 → lane (W j) l ≤ bd)
    (h0 : w 0 = W 0) (hs : ∀ j, 1 ≤ j → j ≤ 4 → w j = W j * 2^16) :
    zLanes (16 * K) w = kron49 (fun j => (gainZ j * uSum K (W j)) % 8380417) := by
  unfold zLanes
  rw [h0, hs 1 (by decide) (by decide), hs 2 (by decide) (by decide), hs 3 (by decide) (by decide),
    hs 4 (by decide) (by decide)]
  rw [lane_v0 K (W 0) bd hK (hW 0 (by decide)) (hb 0 (by decide)) hlow]
  have m (j : Nat) : md j ≠ 0 := by
    rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ 4 ≤ j by omega) with rfl | rfl | rfl | rfl | h
    · decide
    · decide
    · decide
    · decide
    · have : md j = 8380417 * 2^208 := by
        unfold md; split <;> first | omega | rfl
      rw [this]; decide
  have v1 := lane_vj K (W 1) bd (2^211) 2 8 (by decide) (by decide) (by decide) (by decide) hK
    (hW 1 (by decide)) (hb 1 (by decide)) hlow
  have v2 := lane_vj K (W 2) bd (2^210) 4 4 (by decide) (by decide) (by decide) (by decide) hK
    (hW 2 (by decide)) (hb 2 (by decide)) hlow
  have v3 := lane_vj K (W 3) bd (2^209) 8 2 (by decide) (by decide) (by decide) (by decide) hK
    (hW 3 (by decide)) (hb 3 (by decide)) hlow
  have v4 := lane_vj K (W 4) bd (2^208) 16 1 (by decide) (by decide) (by decide) (by decide) hK
    (hW 4 (by decide)) (hb 4 (by decide)) hlow
  have u1 : wmulmod (16 * K) (W 1 * 2^16) (md 1) = (16 * K * (W 1 * 2^16)) % (8380417 * 2^211) := by
    unfold wmulmod; rw [if_neg (m 1)]; rfl
  have u2 : wmulmod (16 * K) (W 2 * 2^16) (md 2) = (16 * K * (W 2 * 2^16)) % (8380417 * 2^210) := by
    unfold wmulmod; rw [if_neg (m 2)]; rfl
  have u3 : wmulmod (16 * K) (W 3 * 2^16) (md 3) = (16 * K * (W 3 * 2^16)) % (8380417 * 2^209) := by
    unfold wmulmod; rw [if_neg (m 3)]; rfl
  have u4 : wmulmod (16 * K) (W 4 * 2^16) (md 4) = (16 * K * (W 4 * 2^16)) % (8380417 * 2^208) := by
    unfold wmulmod; rw [if_neg (m 4)]; rfl
  rw [u1, u2, u3, u4, v1, v2, v3, v4]
  unfold kron49
  simp only [gainZ]
  have r0 : (1 * uSum K (W 0)) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have r1 : (2 * uSum K (W 1)) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have r2 : (4 * uSum K (W 2)) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have r3 : (8 * uSum K (W 3)) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  have r4 : (16 * uSum K (W 4)) % 8380417 < 8380417 := Nat.mod_lt _ (by decide)
  generalize (1 * uSum K (W 0)) % 8380417 = a0 at *
  generalize (2 * uSum K (W 1)) % 8380417 = a1 at *
  generalize (4 * uSum K (W 2)) % 8380417 = a2 at *
  generalize (8 * uSum K (W 3)) % 8380417 = a3 at *
  generalize (16 * uSum K (W 4)) % 8380417 = a4 at *
  omega

/-- The canonical values carried by the records: lane j of the Z word of
    coefficient k is 2^j·phi k times response j, the pair words carry phi
    times the challenge. -/
theorem record_z (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOut cd u) (n idx : Nat)
    (hn : n < 64) (hi : idx < 4) :
    wordN 32 (termMem cd) (zA n idx) =
      kron49 (fun j => gainZ j * (phi (4*n + idx) * (transformE false (u j)).getD (4*n + idx) 0) % q) := by
  have chk := ktOK_all n hn
  simp only [ktOK, List.all_eq_true, List.mem_range, Bool.and_eq_true, decide_eq_true_eq] at chk
  obtain ⟨⟨hK, hlow⟩, _⟩ := chk.2 idx hi
  rw [zv_read cd n idx hn hi]
  show zLanes (16 * kT n idx) (ldW cd n) = _
  rw [zLanes_val (kT n idx) (bound n) (ldW cd n) (inWord cd n) hK hlow (fun j _ => cdword_lt256 cd _)
    (fun j hj l hl => hf.bounded j n l (by omega) hn hl) rfl
    (fun j h1 h4 => ldW_shift cd u hf n j hn h1 h4)]
  have key (j : Nat) (hj : j < 5) : (gainZ j * uSum (kT n idx) (inWord cd n j)) % 8380417 =
      gainZ j * (phi (4*n + idx) * (transformE false (u j)).getD (4*n + idx) 0) % q := by
    have h := uSum_mod n idx (inWord cd n j) hn hi (cdword_lt256 cd _)
      (fun l hl => hf.bounded j n l (by omega) hn hl)
    rw [term_transform cd u hf j n idx (by omega) hn hi] at h
    exact nmul_cong _ _ _ h
  unfold kron49
  dsimp only
  rw [key 0 (by decide), key 1 (by decide), key 2 (by decide), key 3 (by decide), key 4 (by decide)]

/-- The challenge coefficient k as the terminal leaves it. -/
def cPhi (u : Nat → Poly) (k : Nat) : Nat := phi k * (transformE false (u 5)).getD k 0 % q

theorem cLane_val (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOut cd u) (n idx : Nat) (hn : n < 64)
    (hi : idx < 4) : cLane cd n idx = cPhi u (4*n + idx) := by
  have chk := ktOK_all n hn
  simp only [ktOK, List.all_eq_true, List.mem_range, Bool.and_eq_true, decide_eq_true_eq] at chk
  obtain ⟨⟨hK, hlow⟩, _⟩ := chk.2 idx hi
  have hW := cdword_lt256 cd (inOff n 5)
  have hb : ∀ l, l < 4 → lane (cdword cd (inOff n 5)) l ≤ bound n := fun l hl => hf.bounded 5 n l (by decide) hn hl
  have h := lane_gen (kT n idx) (cdword cd (inOff n 5)) 16 (2^196) 1 (2^196) 1 (bound n) (by decide) (by decide)
    (by decide) (by decide) hK hW hb (by generalize bound n * lowK (kT n idx) = x at *; omega)
  have hm := uSum_mod n idx (cdword cd (inOff n 5)) hn hi hW hb
  have ht := term_transform cd u hf 5 n idx (by decide) hn hi
  unfold cLane wshr wmulmod kP; rw [md.eq_1]
  rw [if_pos (by decide), if_neg (by decide),
    show cdword cd (inOff n 5) * (16 * kT n idx) = 16 * (kT n idx * cdword cd (inOff n 5)) by
      rw [Nat.mul_left_comm, Nat.mul_comm (cdword cd (inOff n 5))], h, Nat.one_mul, Nat.one_mul]
  unfold cPhi
  rw [show (8380417 : Nat) = q from rfl, hm]
  show phi (4*n + idx) * tvq n idx (inWord cd n 5) % q = _
  rw [ht]

theorem record_c (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOut cd u) (n odd : Nat) (hn : n < 64)
    (ho : odd < 2) :
    wordN 32 (termMem cd) (recA n + pOff odd) = cPhi u (4*n + odd) + 2^120 * cPhi u (4*n + (odd + 2)) := by
  rw [pair_read cd n odd hn ho, cLane_val cd u hf n (odd + 2) hn (by omega),
    cLane_val cd u hf n odd hn (by omega)]
  have a : cPhi u (4*n + odd) < q := Nat.mod_lt _ (by decide)
  have b : cPhi u (4*n + (odd + 2)) < q := Nat.mod_lt _ (by decide)
  generalize cPhi u (4*n + odd) = x at *
  generalize cPhi u (4*n + (odd + 2)) = y at *
  unfold q at a b
  omega

end MLDSA.KS.QTerm
