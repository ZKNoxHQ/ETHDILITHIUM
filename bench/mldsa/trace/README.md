# Cross-checking the EVM against Noble 0.5.4

Run from the root with Node 24, Python 3.12 and solc 0.8.30. The JavaScript dependencies come from the project's lockfile. Solidity compilation and EVM execution take place locally.

```bash
(cd js && npm ci --ignore-scripts)
python -m pip install pyrevm==0.3.7 eth-utils eth-abi pycryptodome
python bench/mldsa/trace/compare.py
```

For a smoke test, append `--count 1` to the last command. To print the first public test case for each level with the Noble intermediates, use `node bench/mldsa/trace/noble.mjs --examples`. The output is one JSON array with hexadecimal byte strings and 256 signed challenge coefficients per case. The generator only reads the repository's public test vectors.

## Scope of the comparison

The test calls the original `@noble/post-quantum/ml-dsa.js` verifier and a copy instrumented in memory. It checks version 0.5.4 and the SHA-256 digests of the distributed ML-DSA, CRYSTALS and utility modules. Each hook must match exactly once. It copies mutable arrays before the next operation changes them. Both JavaScript versions must give the expected result.

The Python driver uses pyrevm with Cancun semantics on the Solidity 0.8.30 via-IR Osaka build. The verifier constructor binds the real Keccak-f helper and creates both arithmetic kernels. Tests use the addresses of those deployed kernels. No new entry points are added to any production contract.

| Stage | Comparison |
|---|---|
| Key expansion | Unpack the front-end blob and compare every A and transformed t1 coefficient and tr with Noble. |
| Parsing | Call the Solidity response and hint decoders. Compare each lazy z lane and each bit of all hint masks. |
| Challenge | Call the in-place sampler and compare all coefficients modulo q. |
| Forward transform | Compare all 128 packed 192-bit words per polynomial with Noble’s NTT. Check both the fused signature path and the raw 2,048-byte entry. The 8-byte overlap prefix in each 3,080-byte result is ignored. |
| Matrix product | Capture even and odd accumulators before the first inverse butterflies and compare each lane modulo q with the Noble residual. |
| Inverse | Subtract the full-width phase bias, then compare each raw fixed-point phase with the Noble inverse coefficient. Check the phase error bound and recover the same residue by rounding. |
| Hint and w1 | Compare each unpacked high part and the concatenated bytes returned by the complete matrix kernels. |
| SHAKE and verdict | Compare tr concatenated with the encoded message, mu and the final challenge. Call the unmodified public verifier and also check the wallet selector on the dedicated 32-byte cases. |

The fused matrix code exposes no public intermediate stages. A test-only copy of its straight-line prefix duplicates the two stack values into unused memory above 0x1000 for each quartet and returns those observations. The driver requires 64 matching opcode sequences and rejects memory reads and branches in this prefix. A second copy returns the raw inverse phases at the generated phase boundary. Both probes are local to the test EVM. The complete matrix kernel is run independently for every row. The transcript harness reconstructs SHAKE inputs with the repository's transcript and sponge routines.

## Cases per parameter set

The default run has 315 cases per level. Each of 100 original KATs is tested as supplied, with a modified message, and with one altered challenge bit cycling through every challenge byte. Eleven additional signatures cover empty inputs, 255-byte contexts, SHAKE absorb lengths 135/136/137 and 799/800/801, the 32-byte wallet route and long messages. Three modified contexts and one modified wallet digest complete the corpus.

Every case reaches the final comparison. Earlier failures such as malformed hint encodings and out-of-range responses belong to the separate decoder and rejection tests. These traces give executable, finite evidence for the implementation and are independent of the symbolic Lean proofs.
