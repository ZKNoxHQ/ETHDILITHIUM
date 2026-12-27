/- SPDX-License-Identifier: MIT
   Soundness of the symbolic instruction step against `Evm3.step1`. -/
import MLDSA.KS.Helper.Words

namespace MLDSA.KS.Helper
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Bits

/-- Bit P of the memory, eight bits per byte, the highest first. -/
def bitM (mem : Nat → Nat) (P : Nat) : Bool := (mem (P / 8)).testBit (7 - P % 8)

def MemOK (ρ : Nat → Bool) (mem : Nat → Nat) (ms : List Seg) : Prop :=
  (∀ a, mem a < 256) ∧ SegsOK ρ (bitM mem) 0 ms

def WordsOK (ρ : Nat → Bool) : List Nat → List Word → Prop
  | [], [] => True
  | x :: xs, w :: ws => WordOK ρ x w ∧ WordsOK ρ xs ws
  | _, _ => False

def StOK (ρ : Nat → Bool) (st : List Nat) (mem : Nat → Nat) (s : SState) : Prop :=
  WordsOK ρ st s.stack ∧ MemOK ρ mem s.mem

def CtxOK (ρ : Nat → Bool) (E : Env3) (C : SCtx) : Prop :=
  (∀ n, C.cdsize = some n → E.cdsize = n) ∧ ∀ a w, C.cdW a = some w → WordOK ρ (cdword E.toEnv.cd a) w

theorem wbit_wordAt (mem : Nat → Nat) (hm : ∀ a, mem a < 256) (a p : Nat) (hp : p < 256) :
    wbit (wordAt mem a) p = bitM mem (8 * a + p) := by
  unfold wbit bitM
  rw [wordAt_eq, testBit_wordN 32 mem a _ (fun j _ => hm _), if_pos (by omega)]
  congr 2 <;> omega

theorem loadM_ok (ρ : Nat → Bool) (mem : Nat → Nat) (ms : List Seg) (hm : MemOK ρ mem ms) (a : Nat)
    (ha : 8 * a + 256 ≤ wlen ms) : WordOK ρ (wordAt mem a) (loadM ms a) := by
  obtain ⟨d1, d2⟩ := dropS_ok ρ _ ms (8 * a) 0 hm.2 (by omega)
  obtain ⟨t1, t2⟩ := takeS_ok ρ _ _ 256 _ d1
  rw [d2, Nat.min_eq_left (by omega)] at t2
  obtain ⟨r1, r2⟩ := rotW_ok ρ (bitM mem) (wbit (wordAt mem a)) (64 - (8 * a) % 64) _ (0 + 8 * a) 0 (by omega)
    (fun i hi => by rw [t2] at hi; simp only [Nat.zero_add]; rw [wbit_wordAt mem hm.1 a i hi]) t1
  obtain ⟨m1, m2⟩ := mergeS_ok ρ _ _ 0 r1
  exact ⟨word_lt mem hm.1 a, by unfold loadM; rw [m2, r2, t2], m1⟩

theorem bitM_mstore (mem : Nat → Nat) (a v P : Nat) (hv : v < 2 ^ 256) :
    bitM (mstore mem a v) P = if 8 * a ≤ P ∧ P < 8 * a + 256 then wbit v (P - 8 * a) else bitM mem P := by
  unfold bitM mstore
  by_cases h : 8 * a ≤ P ∧ P < 8 * a + 256
  · rw [if_pos (by omega), if_pos h]
    unfold wbit
    rw [show (256 : Nat) = 2 ^ 8 by rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, ← Nat.shiftRight_eq_div_pow,
      Nat.testBit_shiftRight, show decide (7 - P % 8 < 8) = true by simp; omega, Bool.true_and]
    congr 1; omega
  · rw [if_neg (by omega), if_neg h]

theorem storeM_ok (ρ : Nat → Bool) (mem : Nat → Nat) (ms : List Seg) (hm : MemOK ρ mem ms) (a v : Nat) (w : Word)
    (hw : WordOK ρ v w) (ha : 8 * a + 256 ≤ wlen ms) :
    MemOK ρ (mstore mem a v) (storeM ms a w) ∧ wlen (storeM ms a w) = wlen ms := by
  have hb := fun P => bitM_mstore mem a v P hw.1
  obtain ⟨t1, t2⟩ := takeS_ok ρ _ ms (8 * a) 0 hm.2
  rw [Nat.min_eq_left (by omega)] at t2
  obtain ⟨d1, d2⟩ := dropS_ok ρ _ ms (8 * a + 256) 0 hm.2 ha
  obtain ⟨r1, r2⟩ := rotW_ok ρ (wbit v) (bitM (mstore mem a v)) ((8 * a) % 64) w 0 (0 + wlen (takeS (8 * a) ms))
    (by rw [t2]; omega) (fun i hi => by rw [hw.2.1] at hi; rw [t2, hb, if_pos (by omega)]; congr 1; omega) hw.2.2
  have g1 : SegsOK ρ (bitM (mstore mem a v)) 0 (takeS (8 * a) ms) :=
    segsOK_congr ρ _ _ _ 0 (fun i hi => by rw [t2] at hi; rw [hb, if_neg (by omega)]) t1
  have g3 : SegsOK ρ (bitM (mstore mem a v)) (0 + wlen (takeS (8 * a) ms ++ rotW (8 * a % 64) w))
      (dropS (8 * a + 256) ms) := by
    rw [wlen_append, t2, r2, hw.2.1, show 0 + (8 * a + 256) = 0 + (8 * a + 256) from rfl]
    exact segsOK_congr ρ _ _ _ _ (fun i hi => by rw [hb, if_neg (by omega)]) d1
  have ha' := (segsOK_append ρ _ _ _ 0).mpr ⟨(segsOK_append ρ _ _ _ 0).mpr ⟨g1, r1⟩, g3⟩
  obtain ⟨m1, m2⟩ := mergeS_ok ρ _ _ 0 ha'
  refine ⟨⟨fun x => mstore_lt mem a v x (hm.1 x), m1⟩, ?_⟩
  unfold storeM
  rw [m2, wlen_append, wlen_append, t2, r2, d2, hw.2.1]; omega

theorem wordsOK_get (ρ : Nat → Bool) : ∀ (xs : List Nat) (ws : List Word) (k : Nat) (w : Word),
    WordsOK ρ xs ws → ws[k]? = some w → ∃ x, xs[k]? = some x ∧ WordOK ρ x w
  | [], [], _, _, _, h => by simp at h
  | x :: xs, v :: ws, 0, w, ⟨h1, _⟩, h => by simp at h; subst h; exact ⟨x, rfl, h1⟩
  | _ :: xs, _ :: ws, k + 1, w, ⟨_, h2⟩, h => by simpa using wordsOK_get ρ xs ws k w h2 (by simpa using h)
  | [], _ :: _, _, _, h, _ | _ :: _, [], _, _, h, _ => by simp [WordsOK] at h

theorem wordsOK_set (ρ : Nat → Bool) : ∀ (xs : List Nat) (ws : List Word) (k x : Nat) (w : Word),
    WordsOK ρ xs ws → WordOK ρ x w → WordsOK ρ (xs.set k x) (ws.set k w)
  | [], [], _, _, _, _, _ => trivial
  | _ :: xs, _ :: ws, 0, x, w, ⟨_, h2⟩, hw => ⟨hw, h2⟩
  | y :: xs, v :: ws, k + 1, x, w, ⟨h1, h2⟩, hw => ⟨h1, wordsOK_set ρ xs ws k x w h2 hw⟩
  | [], _ :: _, _, _, _, h, _ | _ :: _, [], _, _, _, h, _ => by simp [WordsOK] at h

theorem ok256_eq (r r' : Word) (h : ok256 r = some r') : r' = r := by
  unfold ok256 at h; split at h <;> simp_all

theorem wordsOK_cons (ρ : Nat → Bool) (st : List Nat) (a : Word) (ws : List Word) (h : WordsOK ρ st (a :: ws)) :
    ∃ x xs, st = x :: xs ∧ WordOK ρ x a ∧ WordsOK ρ xs ws := by
  match st, h with
  | x :: xs, ⟨h1, h2⟩ => exact ⟨x, xs, rfl, h1, h2⟩

theorem boolW_ok (ρ : Nat → Bool) (b : Bool) : WordOK ρ (if b then 1 else 0) (boolW b) :=
  constW_ok ρ _ (by split <;> decide)

theorem wsub_lt (x y : Nat) : wsub x y < 2 ^ 256 := Nat.mod_lt _ (by decide)

theorem wmod_lt (x y : Nat) (hx : x < 2 ^ 256) : wmod x y < 2 ^ 256 := by
  unfold wmod; split
  · decide
  · exact Nat.lt_of_le_of_lt (Nat.mod_le _ _) hx

/-- One instruction: the concrete step runs and its state is described by the symbolic one. -/
theorem sStep_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (hC : CtxOK ρ E C) (op : Op) (s s' : SState)
    (st : List Nat) (mem : Nat → Nat) (hs : StOK ρ st mem s) (h : sStep C s op = some s') :
    ∃ st' mem', StOK ρ st' mem' s' ∧ ∀ m, ∃ m', step1 E (.running ⟨st, mem⟩, m) op = (.running ⟨st', mem'⟩, m') := by
  obtain ⟨hst, hmem⟩ := hs
  obtain ⟨S, M⟩ := s
  simp only at hst hmem
  unfold sStep at h
  dsimp only at h
  split at h
  next _ _ _ v =>
    split at h
    · cases h
      exact ⟨v :: st, mem, ⟨⟨constW_ok ρ v (by assumption), hst⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
    · cases h
  next _ _ k =>
    split at h
    · next hk =>
      obtain ⟨b, hb, rfl⟩ := Option.map_eq_some_iff.1 h
      obtain ⟨x, hx, hxb⟩ := wordsOK_get ρ st S (k-1) b hst hb
      refine ⟨x :: st, mem, ⟨⟨hxb, hst⟩, hmem⟩, fun m => ⟨m, ?_⟩⟩
      simp only [step1, step, if_pos hk, hx, msOp]
    · cases h
  next k a rest =>
    split at h
    · next hk =>
      obtain ⟨b, hb, rfl⟩ := Option.map_eq_some_iff.1 h
      obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a rest hst
      obtain ⟨y, hy, hyb⟩ := wordsOK_get ρ xs rest (k-1) b hxs hb
      refine ⟨y :: xs.set (k-1) x, mem, ⟨⟨hyb, wordsOK_set ρ xs rest (k-1) x a hxs hxa⟩, hmem⟩, fun m => ⟨m, ?_⟩⟩
      have : (x :: xs)[k]? = some y := by
        obtain ⟨j, rfl⟩ : ∃ j, k = j + 1 := ⟨k - 1, by omega⟩
        simpa using hy
      simp only [step1, step, if_pos hk, this, msOp]
    · cases h
  next a S =>
    cases h
    obtain ⟨x, xs, rfl, _, hxs⟩ := wordsOK_cons ρ st a S hst
    exact ⟨xs, mem, ⟨hxs, hmem⟩, fun m => ⟨m, rfl⟩⟩
  next a b S =>
    obtain ⟨r, hr, rfl⟩ := Option.map_eq_some_iff.1 h
    obtain ⟨r0, h0, h1⟩ := Option.bind_eq_some_iff.1 hr
    have := ok256_eq _ _ h1; subst this
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
    obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
    exact ⟨wadd x y :: ys, mem, ⟨⟨addS_ok ρ x y a b r hxa hyb h0, hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
  next a b S =>
    obtain ⟨r, hr, rfl⟩ := Option.map_eq_some_iff.1 h
    obtain ⟨r0, h0, h1⟩ := Option.bind_eq_some_iff.1 hr
    have := ok256_eq _ _ h1; subst this
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
    obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
    exact ⟨wmul x y :: ys, mem, ⟨⟨mulS_ok ρ x y a b r hxa hyb h0, hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
  next a b S =>
    split at h
    · next u v hu hv =>
      cases h
      obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
      obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
      rw [← val_eq ρ x u a hxa hu, ← val_eq ρ y v b hyb hv]
      exact ⟨wsub x y :: ys, mem, ⟨⟨constW_ok ρ _ (wsub_lt x y), hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
    · cases h
  next a b S =>
    split at h
    · next u v hu hv =>
      cases h
      obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
      obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
      rw [← val_eq ρ x u a hxa hu, ← val_eq ρ y v b hyb hv]
      exact ⟨wmod x y :: ys, mem, ⟨⟨constW_ok ρ _ (wmod_lt x y hxa.1), hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
    · cases h
  next a b S =>
    obtain ⟨r, hr, rfl⟩ := Option.map_eq_some_iff.1 h
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
    obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
    refine ⟨wand x y :: ys, mem, ⟨⟨zipW_ok ρ cand (· && ·) (fun σ a b x y => cand_ok σ a b x y) x y _
      (Nat.and_lt_two_pow _ hyb.1) (fun i _ => by simp) a b r hxa hyb hr, hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
  next a b S =>
    obtain ⟨r, hr, rfl⟩ := Option.map_eq_some_iff.1 h
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
    obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
    refine ⟨wor x y :: ys, mem, ⟨⟨zipW_ok ρ cor (· || ·) (fun σ a b x y => cor_ok σ a b x y) x y _
      (Nat.or_lt_two_pow hxa.1 hyb.1) (fun i _ => by simp) a b r hxa hyb hr, hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
  next a b S =>
    obtain ⟨r, hr, rfl⟩ := Option.map_eq_some_iff.1 h
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
    obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
    refine ⟨wxor x y :: ys, mem, ⟨⟨zipW_ok ρ cxor (· ^^ ·) (fun σ a b x y => cxor_ok σ a b x y) x y _
      (Nat.xor_lt_two_pow hxa.1 hyb.1) (fun i _ => by simp) a b r hxa hyb hr, hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
  next a b S =>
    obtain ⟨n, hn, h2⟩ := Option.bind_eq_some_iff.1 h
    obtain ⟨r, hr, rfl⟩ := Option.map_eq_some_iff.1 h2
    have := ok256_eq _ _ hr; subst this
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
    obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
    rw [← val_eq ρ x n a hxa hn]
    exact ⟨wshl x y :: ys, mem, ⟨⟨wshlS_ok ρ x y b hyb, hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
  next a b S =>
    obtain ⟨n, hn, h2⟩ := Option.bind_eq_some_iff.1 h
    obtain ⟨r, hr, rfl⟩ := Option.map_eq_some_iff.1 h2
    have := ok256_eq _ _ hr; subst this
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
    obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
    rw [← val_eq ρ x n a hxa hn]
    exact ⟨wshr x y :: ys, mem, ⟨⟨wshrS_ok ρ x y b hyb, hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
  next a S =>
    obtain ⟨n, hn, h2⟩ := Option.bind_eq_some_iff.1 h
    obtain ⟨w, hw, rfl⟩ := Option.map_eq_some_iff.1 h2
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
    rw [← val_eq ρ x n a hxa hn] at hw
    exact ⟨cdword E.toEnv.cd x :: xs, mem, ⟨⟨hC.2 x w hw, hxs⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
  next a S =>
    obtain ⟨n, hn, h2⟩ := Option.bind_eq_some_iff.1 h
    split at h2
    · next hl =>
      obtain ⟨r, hr, rfl⟩ := Option.map_eq_some_iff.1 h2
      have := ok256_eq _ _ hr; subst this
      obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
      rw [← val_eq ρ x n a hxa hn] at hl ⊢
      exact ⟨wordAt mem x :: xs, mem, ⟨⟨loadM_ok ρ mem M hmem x hl, hxs⟩, hmem⟩, fun m => ⟨_, rfl⟩⟩
    · cases h2
  next a b S =>
    obtain ⟨n, hn, h2⟩ := Option.bind_eq_some_iff.1 h
    split at h2
    · next hl =>
      cases h2
      obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
      obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
      rw [← val_eq ρ x n a hxa hn] at hl ⊢
      exact ⟨ys, mstore mem x y, ⟨hys, (storeM_ok ρ mem M hmem x y b hyb hl).1⟩, fun m => ⟨_, rfl⟩⟩
    · cases h2
  next a S =>
    cases h
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
    exact ⟨(2^256 - 1 - x) :: xs, mem, ⟨⟨not_ok ρ x a hxa, hxs⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
  next =>
    obtain ⟨n, hn, h2⟩ := Option.bind_eq_some_iff.1 h
    split at h2
    · next hl =>
      cases h2
      refine ⟨E.cdsize :: st, mem, ⟨⟨?_, hst⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
      rw [hC.1 n hn]; exact constW_ok ρ _ hl
    · cases h2
  next a b S =>
    split at h
    · next u v hu hv =>
      cases h
      obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
      obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
      rw [← val_eq ρ x u a hxa hu, ← val_eq ρ y v b hyb hv]
      refine ⟨(if x = y then 1 else 0) :: ys, mem, ⟨⟨?_, hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
      have := boolW_ok ρ (x == y); simpa using this
    · cases h
  next a b S =>
    split at h
    · next u v hu hv =>
      cases h
      obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
      obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
      rw [← val_eq ρ x u a hxa hu, ← val_eq ρ y v b hyb hv]
      refine ⟨(if x < y then 1 else 0) :: ys, mem, ⟨⟨?_, hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
      have := boolW_ok ρ (decide (x < y)); simpa using this
    · cases h
  next a b S =>
    split at h
    · next u v hu hv =>
      cases h
      obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
      obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
      rw [← val_eq ρ x u a hxa hu, ← val_eq ρ y v b hyb hv]
      refine ⟨(if y < x then 1 else 0) :: ys, mem, ⟨⟨?_, hys⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
      have := boolW_ok ρ (decide (y < x)); simpa using this
    · cases h
  next a S =>
    obtain ⟨u, hu, rfl⟩ := Option.map_eq_some_iff.1 h
    obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
    rw [← val_eq ρ x u a hxa hu]
    refine ⟨(if x = 0 then 1 else 0) :: xs, mem, ⟨⟨?_, hxs⟩, hmem⟩, fun m => ⟨m, rfl⟩⟩
    have := boolW_ok ρ (x == 0); simpa using this
  next => cases h

/-- A straight-line run. -/
theorem sRun_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (hC : CtxOK ρ E C) :
    ∀ (P : List Op) (s s' : SState) (st : List Nat) (mem : Nat → Nat), StOK ρ st mem s → sRun C P s = some s' →
    ∃ st' mem', StOK ρ st' mem' s' ∧ ∀ m, ∃ m', run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')
  | [], s, s', st, mem, hs, h => by
    cases h; exact ⟨st, mem, hs, fun m => ⟨m, rfl⟩⟩
  | op :: P, s, s', st, mem, hs, h => by
    obtain ⟨s1, h1, h2⟩ := Option.bind_eq_some_iff.1 h
    obtain ⟨st1, mem1, hs1, hr1⟩ := sStep_ok ρ E C hC op s s1 st mem hs h1
    obtain ⟨st2, mem2, hs2, hr2⟩ := sRun_ok ρ E C hC P s1 s' st1 mem1 hs1 h2
    refine ⟨st2, mem2, hs2, fun m => ?_⟩
    obtain ⟨m1, e1⟩ := hr1 m
    obtain ⟨m2, e2⟩ := hr2 m1
    exact ⟨m2, by simp only [run1, List.foldl_cons]; rw [e1]; exact e2⟩

end MLDSA.KS.Helper
