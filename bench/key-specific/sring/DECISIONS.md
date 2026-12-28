# sring decisions

## ADR-KSS-001: words of coefficients 64 apart, one MULMOD per matrix entry

Status: proposed, experimental (2026-12-24).

Context. `DFQ44G3` pays a terminal call (33,051 gas) and a slab (49,370). An experiment of this work that is not in the tree multiplied quartets of consecutive coefficients modulo X^4 - zeta: one MULMOD and one MUL per entry, 54,370 gas for its two slabs, a key of 97,952 bytes in two contracts, 390,865.04 gas per verification on `78d1298`.

Decision. A word holds coefficients v, v + 64, v + 128 and v + 192 on four lanes of 56 bits. With Z = X^64 it is an element of S = Z_q[Z]/(Z^4 + 1), the same ring for every word, and a matrix entry is one MULMOD modulo 2^224 + 1.

Consequences. One key contract of 1,280 constants of 28 bytes. The four fields of a word come from four regions of a response: the decoder is transposed (ADR-KSS-006). The polynomial ring is S[X]/(X^64 - Z), so six of the eight layers of the NTT remain as a transform over S.

Alternatives. Consecutive coefficients with a twist to X^4 + 1: the twist scales each lane by its own constant. Lanes of 63 bits: the fields of the decoder, the draws of the challenge and the bytes of w1 lose their byte alignment.

## ADR-KSS-002: roots of unity that are powers of Z

Status: proposed, experimental (2026-12-24).

Context. The first builds of this layout evaluated at rho eta^n with eta a scalar 64th root of unity. A block of eight words then needs 22 products by constants and 8 phases per pass, because a product by a scalar root is a product. Forward kernel 10,796 gas per polynomial, inverse 14,559 per row, 379,476.04 gas per verification.

Decision. Evaluate at rho^(8 n + 1) = rho Y^n with Y = rho^8, so Y^8 = Z. With n = n0 + 8 n1 and v = v0 + 8 v1, Y^(n v) = Y^(n0 v0) Z^(n0 v1) Z^(n1 v0): both transforms of length eight have root Z, and a product by Z rotates the lanes. A transform runs on the sums of products as they are, with twelve butterflies and five MULMOD by 2^56, 2^112 or 2^168. The twist rho^v and the twiddle Y^(n0 v0) are the only products by constants.

Consequences. 16 products by constants per block of eight and per pair of passes, against 44; 1,152 phases per verification against 1,280. Forward kernel 9,036 gas per polynomial, inverse 10,785 per row. The twiddle is an element of S. The four values of a point belong to four different indices n1 (`smath.POINT`); the key compiler follows the table.

Alternatives. Scalar roots: measured above. Transforms of length four with roots 1, Z^2: three levels of products and phases. Length sixteen: no sixteenth root among the rotations.

## ADR-KSS-003: the first transform of the inverse runs in the key contract

Status: proposed, experimental (2026-12-24).

Context. A transform in Z accepts sums that are not reduced. The key contract ends with one phase per row word, and the inverse begins with the transform over n1, which has no twiddle before it.

Decision. The key contract applies that transform to its sums R before the phase and returns D_(n0,u) = sum over n1 of R_(n0 + 8 n1) Z^(-n1 u). The inverse kernel starts at the twiddle.

Consequences. The tail has no product, phase or butterfly for that transform. The key contract costs 43,131 gas before memory against 36,108 without the transform, and 53,046 bytes against 47,879 (inline form). A sum that is phased holds 40 products: 0.449 of 2^56 for any key.

Alternatives. The same transform in the tail on the residues, exact in S, for the same gas and a key contract without it: the twiddle then multiplies coefficients up to 8 q and the interval analysis of the second transform reaches the whole lane.

## ADR-KSS-004: sign, lift and bias of the sums that are not reduced

Status: proposed, experimental (2026-12-24).

Context. A rotation by MULMOD needs a nonnegative integer: a difference that wraps modulo 2^256 changes by 2^32 modulo 2^224 + 1. Five sums are rotated in a transform and three of them are differences of products. A phase needs every lane of its sum in a window of 2^56.

Decision. Negate, in their constants, the products of inputs 5, 6 and 7 of every transform. Add 2 (2^224 + 1) to input 1 (10 in the key contract, whose inputs are sums of five products). Let the other differences wrap: their lanes below bit 224 do not change. Add the lane bias to input 0, which reaches the eight outputs without rotation.

Consequences. Two additions of a resident constant per transform. `Sum.rot` asserts the sign of every rotated sum and `smath.bias` the window of every phase.

Alternatives. A multiple of 2^224 + 1 on each rotated difference: three additions more. A second rotation by the negated power where a difference remains: a MULMOD more.

## ADR-KSS-005: Plantard on four lanes, residues one lane up

Status: proposed, experimental (2026-12-24).

Context. Every product level is a MULMOD modulo 2^224 + 1, which mixes the lanes with carries of the size of a lane of the input.

Decision. Multipliers c = b q^-1 mod 2^56 with b = -w 2^56 mod q on each lane. A phase is `AND` with bits 23 to 55 of each lane, `MUL` by q, `AND` with the 23 bits above each lane: the residue of lane k sits at bit 56 (k + 1). Every consumer of a phase is a MULMOD whose constant holds 2^-56.

Consequences. 20 gas per phase, no shift, no modulus other than 2^224 + 1. The carries between lanes are units of q in the sum: `Sum` bounds them from the size of the lane sums, after each MULMOD.

Alternatives. Residues in place by a shift of 56 bits: 6 gas more per phase. MULMOD by q 2^168 modulo 2^224 - 1: the same gas as the shift.

## ADR-KSS-006: decoder of the responses, challenge by draws

Status: proposed, experimental (2026-12-24).

Context. A word takes one 18-bit field from each of four regions of 144 bytes, and the bytes of a field arrive reversed in a loaded word.

Decision. For 18 bytes of the four regions, three windows of seven bytes assembled by four overlapping stores; three loads two bytes apart and three masks gather the bytes of each field. Range check by an addition and a subtraction that raise guard bits, accumulated in four residents. The field gamma1 - z is lifted by q - gamma1 so that it stands for -z and the key holds no offset. The challenge is the draw record of `Draw44S.sol` replayed on 7-byte slots; after a SampleInBall refill a loop converts the natural polynomial.

Consequences. 4,793 gas per response, 3,493 for the challenge with its outputs. The refill path is covered by `check.py` only: a draw that needs more than 128 bytes of SHAKE256 output does not occur in the suite.

Alternatives. Offsets per point and row in the key contract instead of the lift: 7.4 KB more key. Transform of the challenge by a call, as `DFQ44G3`: 11,609 gas.

## ADR-KSS-007: index of Decompose from a product that is not reduced

Status: proposed, experimental (2026-12-24).

Context. After the last phase a word still needs its factor Y^-k, then Decompose.

Decision. N = MULMOD(y, Y^-k) is not reduced. With r the coefficient, lane * q = r 2^56 + G, and a constant DELTA brings G into [-2^56 / 88, 0) for every lane of every word. Then floor(88 (lane + DELTA) / 2^56) is the index f of the half-step of r, 87 for r = 0, and w1 = (((f xor h) + 1) >> 1) mod 44.

Consequences. No phase after the untwist: four operations per word after the MULMOD. The window is asserted for the eight multipliers (`inv.untwist_consts`); the rows of `check.py` sit on both sides of every boundary.

Alternatives. A phase, then Decompose on residues as `DFX44G3`.

## ADR-KSS-008: order of the instructions, copies of the inputs

Status: proposed, experimental (2026-12-24).

Context. The scheduler places the operands of one instruction at a time. For the same instructions of the forward kernel a first order gave 10,412 gas.

Decision. `zdft8` orders its instructions for the stack: the operation that consumes the operands of a butterfly comes second and finds the operand it subtracts on top; an output pair is emitted when its second operand is made; a product that follows an addition or a phase takes its modulus under the operands. The forward kernel copies its 64 input words and the caller pops them.

Consequences. 9,035 gas for the forward kernel. A butterfly costs 15 gas, a product by a constant 14 on a copy and 17 on the value on top of the stack.

Alternatives. A search over orders: not written.

## ADR-KSS-009: two forms of the key contract

Status: proposed, experimental (2026-12-24).

Context. The transform of ADR-KSS-003 is repeated 32 times in the key contract, and a byte of contract costs gas at creation.

Decision. Keep both forms. `inline` (`DFS44G3`): straight-line code. `compact` (`DFS44G3C`): one copy of the transform, called for each pair (class, row).

Consequences. Inline 363,468.04 gas per verification and 82,340,331.56 per key; compact 364,140.04 and 74,008,630.56. The inline form pays back after 12,399 verifications of one key. Each form has its implementation, because the host checks the size of the key contract.

Alternatives. One implementation that accepts both sizes: a comparison more in the host.
