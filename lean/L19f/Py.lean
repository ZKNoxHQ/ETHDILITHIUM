/- SPDX-License-Identifier: MIT
   L19f: the class `Keccak256PRNG` of pythonref/dilithium_py/keccak_prng/keccak_prng_wrapper.py (ZKNoxHQ main
   9ddb195) as a state machine, and the proof that its reads are consecutive slices of `EthMLDSA.stream`.

   Python: after `flip`, `state` = Keccak-256(input), `counter` = 0, `out_buffer_len` = `out_buffer_pos` = 0.
   `extract(length)` first copies min(length, len − pos) bytes of the pending block, then, while bytes are missing,
   computes block = Keccak-256(state ‖ struct.pack(">Q", counter)), copies min(missing, 32) of its bytes, sets
   pos to that number and increments the counter. `PyPrng`, `fill` and `extract` below are this code; `pyRead`
   chains several `extract`s (the reads of `_h`, `sample_in_ball` and `rejection_sample_ntt_poly`).

   `extract_spec`: from a state that has delivered `off` bytes, `extract len` returns the bytes off, …, off+len−1 of
   the infinite stream (byte k = byte k mod 32 of block k / 32). `pyRead_stream`: the bytes of any sequence of
   reads from `flip input` are a prefix of `EthMLDSA.stream kec n input` for every n with enough blocks: the
   finite stream of the specification is exactly the output of the Python PRNG. -/
import L19f.Spec
set_option autoImplicit false

namespace L19f.EthMLDSA
open MLDSA

/-- The fields of `Keccak256PRNG` after `flip` (the input buffer is no longer read). -/
structure PyPrng where
  st : Bytes
  counter : Nat
  outBuf : Bytes
  outLen : Nat
  pos : Nat

/-- `flip()` after `inject(input)`. -/
def flip (kec : List Nat → Nat) (input : Bytes) : PyPrng := ⟨state kec input, 0, [], 0, 0⟩

/-- The `while offset < length` loop of `extract`, with `need` bytes missing. -/
def fill (kec : List Nat → Nat) : Nat → PyPrng → Bytes × PyPrng
  | 0, s => ([], s)
  | need + 1, s =>
    let blk := block kec s.st s.counter
    let t := min (need + 1) 32
    let r := fill kec (need + 1 - t) { s with outBuf := blk, outLen := 32, pos := t, counter := s.counter + 1 }
    (blk.take t ++ r.1, r.2)
termination_by need => need
decreasing_by omega

/-- `extract(length)`. -/
def extract (kec : List Nat → Nat) (s : PyPrng) (len : Nat) : Bytes × PyPrng :=
  if s.pos < s.outLen then
    let tc := min len (s.outLen - s.pos)
    let out := (s.outBuf.drop s.pos).take tc
    let s1 := { s with pos := s.pos + tc }
    if tc = len then (out, s1)
    else
      let r := fill kec (len - tc) s1
      (out ++ r.1, r.2)
  else fill kec len s

/-- Successive `read(l)` for the lengths of `ls`: the bytes, concatenated, and the final state. -/
def pyRead (kec : List Nat → Nat) : List Nat → PyPrng → Bytes × PyPrng
  | [], s => ([], s)
  | l :: ls, s =>
    let r := extract kec s l
    let r' := pyRead kec ls r.2
    (r.1 ++ r'.1, r'.2)

/-- Byte k of the infinite output stream of state `st`. -/
def sbyte (kec : List Nat → Nat) (st : Bytes) (k : Nat) : UInt8 := (block kec st (k / 32)).getD (k % 32) 0

/-- The PRNG `s` has delivered exactly `off` bytes. -/
def Inv (kec : List Nat → Nat) (s : PyPrng) (off : Nat) : Prop :=
  (s.counter = 0 ∧ s.outLen = 0 ∧ off = 0) ∨
  (0 < s.counter ∧ s.outLen = 32 ∧ s.outBuf = block kec s.st (s.counter - 1) ∧ s.pos ≤ 32 ∧
    off = 32 * (s.counter - 1) + s.pos)

theorem take_drop_range (l : Bytes) (p t : Nat) (h : p + t ≤ l.length) :
    (l.drop p).take t = (List.range t).map fun i => l.getD (p + i) 0 := by
  apply List.ext_getElem
  · simp; omega
  · intro i h1 h2
    simp only [List.length_map, List.length_range] at h2
    simp only [List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    rfl

theorem range_add_map {α : Type} (f : Nat → α) (a b : Nat) :
    (List.range (a + b)).map f = (List.range a).map f ++ (List.range b).map fun i => f (a + i) := by
  rw [List.range_add, List.map_append, List.map_map]
  rfl

theorem fill_zero (kec : List Nat → Nat) (s : PyPrng) : fill kec 0 s = ([], s) := by
  rw [fill]

theorem fill_spec (kec : List Nat → Nat) : ∀ (need : Nat) (s : PyPrng) (off : Nat),
    off = 32 * s.counter → Inv kec s off →
    (fill kec need s).1 = (List.range need).map (fun i => sbyte kec s.st (off + i)) ∧
    Inv kec (fill kec need s).2 (off + need) ∧ (fill kec need s).2.st = s.st := by
  intro need
  induction need using Nat.strongRecOn with
  | ind need ih =>
    intro s off hoff hinv
    cases need with
    | zero =>
      rw [fill_zero]
      refine ⟨rfl, ?_, rfl⟩
      simpa using hinv
    | succ n =>
      rw [fill]
      dsimp only
      have hbl := block_length kec s.st s.counter
      by_cases ht : n + 1 ≤ 32
      · have hm : min (n + 1) 32 = n + 1 := Nat.min_eq_left ht
        rw [hm, Nat.sub_self, fill_zero, List.append_nil]
        refine ⟨?_, ?_, rfl⟩
        · rw [show (block kec s.st s.counter).take (n + 1)
              = ((block kec s.st s.counter).drop 0).take (n + 1) by simp,
            take_drop_range _ 0 (n + 1) (by omega)]
          apply List.map_congr_left
          intro i hi
          rw [List.mem_range] at hi
          unfold sbyte
          rw [show (off + i) / 32 = s.counter by omega, show (off + i) % 32 = 0 + i by omega]
        · right
          refine ⟨by dsimp only; omega, rfl, by dsimp only; rw [Nat.add_sub_cancel], by dsimp only; omega,
            by dsimp only; omega⟩
      · have hm : min (n + 1) 32 = 32 := Nat.min_eq_right (by omega)
        rw [hm]
        have ih' := ih (n + 1 - 32) (by omega)
          { s with outBuf := block kec s.st s.counter, outLen := 32, pos := 32, counter := s.counter + 1 } (off + 32)
          (by dsimp only; omega)
          (by right; refine ⟨by dsimp only; omega, rfl, by dsimp only; rw [Nat.add_sub_cancel], by dsimp only; omega,
            by dsimp only; omega⟩)
        obtain ⟨h1, h2, h3⟩ := ih'
        refine ⟨?_, ?_, h3⟩
        · rw [h1, show (block kec s.st s.counter).take 32 = ((block kec s.st s.counter).drop 0).take 32 by simp,
            take_drop_range _ 0 32 (by omega)]
          conv => rhs; rw [show n + 1 = 32 + (n + 1 - 32) by omega, range_add_map]
          congr 1
          · apply List.map_congr_left
            intro i hi
            rw [List.mem_range] at hi
            unfold sbyte
            rw [show (off + i) / 32 = s.counter by omega, show (off + i) % 32 = 0 + i by omega]
          · apply List.map_congr_left
            intro i _
            dsimp only
            rw [Nat.add_assoc]
        · rw [show off + 32 + (n + 1 - 32) = off + (n + 1) by omega] at h2
          exact h2

theorem extract_spec (kec : List Nat → Nat) (s : PyPrng) (off len : Nat) (hinv : Inv kec s off) :
    (extract kec s len).1 = (List.range len).map (fun i => sbyte kec s.st (off + i)) ∧
    Inv kec (extract kec s len).2 (off + len) ∧ (extract kec s len).2.st = s.st := by
  unfold extract
  by_cases hp : s.pos < s.outLen
  · rw [if_pos hp]
    rcases hinv with ⟨_, h0, _⟩ | ⟨hc, h32, hbuf, hpos, hoff⟩
    · omega
    have hbl := block_length kec s.st (s.counter - 1)
    have hout : ∀ tc, s.pos + tc ≤ 32 →
        (s.outBuf.drop s.pos).take tc = (List.range tc).map (fun i => sbyte kec s.st (off + i)) := by
      intro tc htc
      rw [take_drop_range _ _ _ (by rw [hbuf, hbl]; exact htc)]
      apply List.map_congr_left
      intro i hi
      rw [List.mem_range] at hi
      unfold sbyte
      rw [hbuf, show (off + i) / 32 = s.counter - 1 by omega, show (off + i) % 32 = s.pos + i by omega]
    dsimp only
    by_cases hl : min len (s.outLen - s.pos) = len
    · rw [if_pos hl]
      refine ⟨by rw [hl]; exact hout len (by omega), ?_, rfl⟩
      right
      refine ⟨hc, h32, hbuf, by simp; omega, by simp; omega⟩
    · rw [if_neg hl]
      have htc : min len (s.outLen - s.pos) = 32 - s.pos := by omega
      rw [htc]
      obtain ⟨f1, f2, f3⟩ := fill_spec kec (len - (32 - s.pos)) { s with pos := s.pos + (32 - s.pos) }
        (off + (32 - s.pos)) (by simp; omega)
        (by right; refine ⟨hc, h32, hbuf, by simp; omega, by simp; omega⟩)
      refine ⟨?_, ?_, f3⟩
      · dsimp only
        rw [f1, hout _ (by omega)]
        conv => rhs; rw [show len = (32 - s.pos) + (len - (32 - s.pos)) by omega, range_add_map]
        congr 1
        apply List.map_congr_left
        intro i _
        dsimp only
        rw [Nat.add_assoc]
      · rw [show off + len = off + (32 - s.pos) + (len - (32 - s.pos)) by omega]
        exact f2
  · rw [if_neg hp]
    apply fill_spec kec len s off _ hinv
    rcases hinv with ⟨h0, _, h1⟩ | ⟨hc, h32, _, hpos, hoff⟩
    · rw [h0, h1]
    · omega

theorem pyRead_spec (kec : List Nat → Nat) : ∀ (ls : List Nat) (s : PyPrng) (off : Nat), Inv kec s off →
    (pyRead kec ls s).1 = (List.range ls.sum).map (fun i => sbyte kec s.st (off + i)) ∧
    Inv kec (pyRead kec ls s).2 (off + ls.sum) ∧ (pyRead kec ls s).2.st = s.st := by
  intro ls
  induction ls with
  | nil =>
    intro s off h
    refine ⟨rfl, ?_, rfl⟩
    simpa [pyRead] using h
  | cons l ls ih =>
    intro s off h
    obtain ⟨e1, e2, e3⟩ := extract_spec kec s off l h
    obtain ⟨r1, r2, r3⟩ := ih (extract kec s l).2 (off + l) e2
    simp only [pyRead, List.sum_cons]
    refine ⟨?_, ?_, ?_⟩
    · rw [e1, r1, e3, range_add_map]
      congr 1
      apply List.map_congr_left
      intro i _
      rw [Nat.add_assoc]
    · rw [← Nat.add_assoc]; exact r2
    · rw [r3, e3]

theorem stream_length (kec : List Nat → Nat) (n : Nat) (input : Bytes) : (stream kec n input).length = 32 * n := by
  induction n with
  | zero => simp [stream]
  | succ n ih =>
    have e : stream kec (n + 1) input = stream kec n input ++ block kec (state kec input) n := by
      simp [stream, List.range_succ, List.flatMap_append]
    rw [e, List.length_append, ih, block_length]
    omega

/-- Byte k of the finite stream is byte k of the infinite one. -/
theorem stream_getD (kec : List Nat → Nat) (input : Bytes) : ∀ (n k : Nat), k < 32 * n →
    (stream kec n input).getD k 0 = sbyte kec (state kec input) k := by
  intro n
  induction n with
  | zero => intro k h; omega
  | succ n ih =>
    intro k hk
    have e : stream kec (n + 1) input = stream kec n input ++ block kec (state kec input) n := by
      simp [stream, List.range_succ, List.flatMap_append]
    rw [e]
    by_cases hlt : k < 32 * n
    · rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by rw [stream_length]; exact hlt),
        ← List.getD_eq_getElem?_getD]
      exact ih k hlt
    · rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by rw [stream_length]; omega), stream_length,
        ← List.getD_eq_getElem?_getD]
      unfold sbyte
      rw [show k / 32 = n by omega, show k % 32 = k - 32 * n by omega]

/-- **The Python PRNG reads the stream of the specification.** Any sequence of reads from `flip input` returns
    the first bytes of `EthMLDSA.stream kec n input` (for every n with enough blocks). -/
theorem pyRead_stream (kec : List Nat → Nat) (input : Bytes) (ls : List Nat) (n : Nat) (hn : ls.sum ≤ 32 * n) :
    (pyRead kec ls (flip kec input)).1 = (stream kec n input).take ls.sum := by
  have h0 : Inv kec (flip kec input) 0 := Or.inl ⟨rfl, rfl, rfl⟩
  have e : (stream kec n input).take ls.sum = ((stream kec n input).drop 0).take ls.sum := by simp
  rw [(pyRead_spec kec ls _ 0 h0).1, e, take_drop_range _ 0 ls.sum (by rw [stream_length]; omega)]
  apply List.map_congr_left
  intro i hi
  rw [List.mem_range] at hi
  rw [stream_getD kec input n (0 + i) (by omega)]
  rfl

/-- `_h(input, ℓ)` (`Keccak256PRNG(); inject; flip; read(ℓ)`) is `EthMLDSA.read`. -/
theorem py_h (kec : List Nat → Nat) (input : Bytes) (len : Nat) :
    (extract kec (flip kec input) len).1 = read kec input len := by
  have := pyRead_stream kec input [len] ((len + 31) / 32) (by simp; omega)
  simp only [pyRead, List.append_nil, List.sum_cons, List.sum_nil, Nat.add_zero] at this
  rw [this]
  rfl

end L19f.EthMLDSA
