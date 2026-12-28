# Independent verifier conformance corpus

Run from the repository root with Node 24, Python 3.12 and solc 0.8.30. Use the project's locked JavaScript dependencies.

```bash
(cd js && npm ci --ignore-scripts)
python -m pip install pyrevm==0.3.7 eth-abi eth-utils pycryptodome
python bench/mldsa/negative/run.py > negative-results.json
```

The runner compiles the three production verifiers and [test adapters](Components.sol) with the release settings, deploys them to isolated pyrevm machines and uses the existing Keccak helper. The compiler targets Osaka. The runner uses Cancun for the supported instruction subset and checks return values and revert data only. It reports no gas estimates. All generated vectors and compiled binaries reside in a temporary directory. The JSON includes a SHA-256 digest of each deterministic input stream.

[The generator](cases.mjs) uses five deterministic public test key pairs per level, separate from the KAT corpus. Its oracle is the public `verify` method of unmodified `@noble/post-quantum@0.5.4`, in pure mode. Noble receives the compact public key. The EVM receives that key's expansion using the project adapter. Test seeds are public and unsuitable for any other use.

## Scope of the checks

- Sign and verify all 256 allowed context lengths. Modify message and context data, then move one byte from the context into the message while preserving their concatenation.
- Sweep all 136 residues of the SHAKE256 input length, including 799, 800 and 801 total bytes. Check longer messages through 8,193 bytes. Reject each signature with another well-formed expanded key.
- Change one bit in every byte position of one signature per level. Test boundary indices and strict norm thresholds in each response polynomial.
- Test hint ordering, repeated indices across and within rows, decreasing and oversized counts, maximum weight, and nonzero padding. Independently compare every accepted EVM hint mask with a scalar decoder, even when the final signature fails. Check the first verification stage separately so near-boundary acceptance cannot be hidden by a final digest mismatch.
- Exercise both verify overloads on 32-byte contextless inputs. Check the exact success selector and the four-byte failure code. Include 100 additional signed wallet digests per level, each with a wrong-key and a wrong-message case.
- For each expanded key header, including the final tr header, modify each of its 32 bytes separately. Both verification paths must revert with `BadPubKeyBlob()`. Check that `setKey` preserves its documented length-only behavior.
- Independently check the inherited 48- and 64-byte memory challenge comparison at every bit position, with a dirty unused tail at 48 bytes and a grid of mismatched or unsupported lengths.

## Reading the counters

Each `noble_cases` count includes calls with deliberately invalid lengths. A signature of incorrect length returns false in Noble, reverts with `InvalidSignatureLength()` in the FIPS overload and produces the failure selector in the wallet overload. Context lengths above 255 throw in Noble and revert with `ContextTooLong()` on-chain. Expanded-key errors are checked separately because Noble has no equivalent expanded-key ABI.

`wallet-*` counts are additional calls on a subset of the FIPS cases. `mask-*`, `stage-*` and `norm-*` describe intermediate checks and overlap. Do not add these counters to the number of oracle inputs. Passing these tests establishes agreement on a finite corpus.
